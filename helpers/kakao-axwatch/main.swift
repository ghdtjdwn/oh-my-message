// 카카오톡 창 감시·숨기기 도우미 (메시지 내용은 읽지 않음)
//   kakao-axwatch            열린 채팅창에 메시지 줄이 늘면 "change\t<알림>\t<창 제목>"을 한 줄씩 출력(서버가 그 방만 다시 읽는 신호).
//                            채팅창마다 대화 목록(AXTable)의 줄 수 변화만 감시함. 앱 전체의 값 변경·요소 생성 알림은
//                            움직이는 이모티콘 하나로도 초당 몇 번씩 와서 카톡 접근성 응답을 10배 넘게 느리게 만들었음.
//                            ~/.cache/oh-my-message/park-windows 파일이 있으면 카톡 창을 숨겨 둠:
//                            사용자가 카톡으로 가면(Dock 클릭·⌘Tab) 창을 원래 자리로 꺼내고, oh-my-message로 돌아오면 다시 숨김.
//   kakao-axwatch park       지금 열린 카톡 창을 모두 화면 밖으로 옮기고 끝냄
//   kakao-axwatch unpark     카톡 창을 화면 안으로 되돌리고 끝냄(메인 창은 방 목록을 읽을 수 있게)
//   kakao-axwatch show-main     메인 창이 닫혀 있으면 Window → Chats로 다시 띄움(숨기기 중이면 화면 밖에)
//   kakao-axwatch signed-in     로그인 창이 떠 있으면(로그아웃 상태) 종료 코드 1
//   kakao-axwatch has <제목>    제목이 정확히 같은 카톡 창이 열려 있으면 종료 코드 0
//   kakao-axwatch close <제목>  제목이 정확히 같은 카톡 창을 닫고, 닫힐 때까지(최대 1초) 기다림(같은 이름 방 고르기용)
//   kakao-axwatch scroll-up <제목> <줄 수>  그 채팅창의 대화 목록을 맨 위로 올려 카톡이 이전 대화를 더 불러오게 함(줄 수가 될 때까지,
//                            한 번에 50줄쯤). 끝나면 맨 아래로 되돌림(불러온 줄은 남음). 마지막 줄 수를 출력
//   kakao-axwatch close <제목> --unless-focused  카톡이 맨 앞이고 그 창이 카톡의 포커스 창이면(사용자가 방금 알림을 눌러 연 방) 닫지 않고
//                            "kept"를 출력
//   kakao-axwatch close-search  메인 창의 채팅 검색칸에 검색어가 남아 있으면 검색을 닫음(검색 버튼을 다시 누름). 닫았으면 "closed" 출력.
//                            검색어가 남아 있으면 방 목록이 걸러져 있어 openkakao가 방을 열지 못함(chat_list_filtered)
//   kakao-axwatch close-others [제목]  메인 창과 그 제목 창만 남기고 채팅창(대화 목록이 있는 창)을 모두 닫음. 닫은 창 제목을 한 줄씩 출력
// 화면 밖 = 주 화면 오른쪽 아래 모서리에 1px만 남김(창 관리 앱 AeroSpace와 같은 방식). 창은 살아 있어 읽기·보내기는 그대로 됨.
import ApplicationServices
import Cocoa

setvbuf(stdout, nil, _IOLBF, 0)
// 앱 전환 알림(NSWorkspace)을 받으려면 창 서버에 연결된 앱 객체가 있어야 함(Dock 아이콘은 띄우지 않음)
_ = NSApplication.shared
NSApp.setActivationPolicy(.prohibited)
guard let kakao = NSRunningApplication.runningApplications(withBundleIdentifier: "com.kakao.KakaoTalkMac").first else {
    print("error kakaotalk-not-running"); exit(1)
}
guard AXIsProcessTrusted() else { print("error accessibility-not-granted"); exit(1) }
let pid = kakao.processIdentifier
func kakaoActive() -> Bool { NSWorkspace.shared.frontmostApplication?.processIdentifier == pid }
let app = AXUIElementCreateApplication(pid)
let parkFlag = NSHomeDirectory() + "/.cache/oh-my-message/park-windows"
let posFile = URL(fileURLWithPath: NSHomeDirectory() + "/.cache/oh-my-message/kakao-window-positions.json")
let busyFlag = NSHomeDirectory() + "/.cache/oh-my-message/ax-busy"  // oh-my-message가 카톡을 조작하는 중
func automating() -> Bool { FileManager.default.fileExists(atPath: busyFlag) }

func raw(_ e: AXUIElement, _ name: String) -> CFTypeRef? {
    var v: CFTypeRef?
    return AXUIElementCopyAttributeValue(e, name as CFString, &v) == .success ? v : nil
}
func str(_ e: AXUIElement, _ name: String) -> String? { raw(e, name) as? String }
func element(_ e: AXUIElement, _ name: String) -> AXUIElement? {
    guard let v = raw(e, name), CFGetTypeID(v) == AXUIElementGetTypeID() else { return nil }
    return (v as! AXUIElement)
}

func windows() -> [AXUIElement] { (raw(app, kAXWindowsAttribute) as? [AXUIElement]) ?? [] }

func move(_ w: AXUIElement, to point: CGPoint) {
    var p = point
    if let v = AXValueCreate(.cgPoint, &p) { AXUIElementSetAttributeValue(w, kAXPositionAttribute as CFString, v) }
}

func parkPoint() -> CGPoint {
    let f = NSScreen.screens.first?.frame ?? .zero  // 접근성 좌표의 원점은 주 화면 왼쪽 위
    return CGPoint(x: f.maxX - 1, y: f.height - 1)
}

// 숨기기 전 창 위치(창 제목 → 좌표)를 기억해 두었다가 꺼낼 때 그 자리로 되돌림
func loadPositions() -> [String: [Double]] {
    (try? JSONSerialization.jsonObject(with: Data(contentsOf: posFile))) as? [String: [Double]] ?? [:]
}
func savePositions(_ p: [String: [Double]]) {
    if let d = try? JSONSerialization.data(withJSONObject: p) { try? d.write(to: posFile) }
}
func position(_ w: AXUIElement) -> CGPoint? {
    guard let v = raw(w, kAXPositionAttribute) else { return nil }
    var p = CGPoint.zero
    return AXValueGetValue(v as! AXValue, .cgPoint, &p) ? p : nil
}
func isParked(_ p: CGPoint) -> Bool { p.x >= parkPoint().x - 4 }  // macOS가 y는 화면 안쪽으로 제한하므로 x로만 판정

func park(_ w: AXUIElement) {
    // 최소화된 창은 openkakao가 쓸 수 없음(메인 창이면 방을 못 엶): 풀어서 화면 밖에 둠
    if raw(w, kAXMinimizedAttribute) as? Bool == true {
        AXUIElementSetAttributeValue(w, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
    }
    if let p = position(w), !isParked(p), let title = str(w, kAXTitleAttribute) {
        var saved = loadPositions()
        saved[title] = [Double(p.x), Double(p.y)]
        savePositions(saved)
    }
    move(w, to: parkPoint())
}

func unpark(_ w: AXUIElement, _ i: Int) {
    guard let p = position(w), isParked(p) else { return }  // 사용자가 이미 옮긴 창은 건드리지 않음
    if let title = str(w, kAXTitleAttribute), let xy = loadPositions()[title], xy.count == 2,
       !isParked(CGPoint(x: xy[0], y: xy[1])) {
        move(w, to: CGPoint(x: xy[0], y: xy[1]))
    } else {
        let f = NSScreen.screens.first?.frame ?? .zero
        move(w, to: CGPoint(x: f.width / 2 - 360 + CGFloat(i * 24), y: 90 + CGFloat(i * 24)))
    }
}

switch CommandLine.arguments.dropFirst().first {
case "park":
    windows().forEach(park); exit(0)
case "unpark":
    windows().enumerated().forEach { unpark($0.element, $0.offset) }; exit(0)
case "show-main":
    // 메인 창(방 목록)을 사용자가 닫았으면 메뉴 Window → Chats로 다시 띄우고, 숨기기 중이면 화면 밖에 둠
    let isMain = { (w: AXUIElement) in str(w, "AXIdentifier") == "Main Window" }
    if !windows().contains(where: isMain) {
        let titled = { (e: AXUIElement, names: Set<String>) -> AXUIElement? in
            ((raw(e, kAXChildrenAttribute) as? [AXUIElement]) ?? []).first { names.contains(str($0, kAXTitleAttribute) ?? "") }
        }
        if let bar = element(app, kAXMenuBarAttribute), let windowMenu = titled(bar, ["Window", "창"]),
           let menu = (raw(windowMenu, kAXChildrenAttribute) as? [AXUIElement])?.first, let chats = titled(menu, ["Chats", "채팅"]) {
            AXUIElementPerformAction(chats, kAXPressAction as CFString)
        }
        for _ in 0..<40 {
            if let w = windows().first(where: isMain) {
                if FileManager.default.fileExists(atPath: parkFlag) { park(w) }
                break
            }
            usleep(50_000)
        }
    }
    exit(windows().contains(where: isMain) ? 0 : 1)
case "signed-in":  // 로그인 창만 떠 있으면(로그아웃 상태) 종료 코드 1 (openkakao와 같은 창 제목 판정)
    let login: Set<String> = ["로그인", "Login", "Log In"]
    exit(windows().contains { login.contains((str($0, kAXTitleAttribute) ?? "").trimmingCharacters(in: .whitespaces)) } ? 1 : 0)
case "has":  // 제목이 정확히 같은 카톡 창이 열려 있으면 종료 코드 0
    let title = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : ""
    exit(windows().contains { str($0, kAXTitleAttribute) == title } ? 0 : 1)
case "close":
    let title = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : ""
    let open = { windows().filter { str($0, kAXTitleAttribute) == title } }
    if CommandLine.arguments.count > 3, CommandLine.arguments[3] == "--unless-focused", kakaoActive(),
       let focused = element(app, kAXFocusedWindowAttribute), str(focused, kAXTitleAttribute) == title {
        print("kept"); exit(0)
    }
    for w in open() {
        if let b = element(w, kAXCloseButtonAttribute) { AXUIElementPerformAction(b, kAXPressAction as CFString) }
    }
    for _ in 0..<20 {
        if open().isEmpty { break }
        usleep(50_000)
    }
    exit(0)
case "scroll-up":
    let title = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : ""
    let target = CommandLine.arguments.count > 3 ? Int(CommandLine.arguments[3]) ?? 0 : 0
    guard let w = windows().first(where: { str($0, kAXTitleAttribute) == title && str($0, "AXIdentifier") != "Main Window" }),
          let table = findTables(w).first, let area = element(table, kAXParentAttribute),
          let bar = element(area, kAXVerticalScrollBarAttribute) else { exit(1) }
    let rows = { (raw(table, kAXRowsAttribute) as? [AXUIElement])?.count ?? 0 }
    for _ in 0..<4 {
        let before = rows()
        if before >= target { break }
        AXUIElementSetAttributeValue(bar, kAXValueAttribute as CFString, 0.0 as CFNumber)
        for i in 0..<25 {  // 카톡이 이전 대화를 붙일 때까지(최대 2.5초). 1.5초에 한 번 더 올려 봄(느릴 때 '더 없음'으로 잘못 끝나지 않게)
            if rows() > before { break }
            if i == 15 { AXUIElementSetAttributeValue(bar, kAXValueAttribute as CFString, 0.0 as CFNumber) }
            usleep(100_000)
        }
        if rows() == before { break }  // 더 없음
    }
    AXUIElementSetAttributeValue(bar, kAXValueAttribute as CFString, 1.0 as CFNumber)
    print(rows())
    exit(0)
case "close-search":
    // 방 목록(AXTable) 안으로는 들어가지 않음(줄이 수백 개)
    func findAll(_ e: AXUIElement, _ role: String, _ depth: Int = 0) -> [AXUIElement] {
        let r = str(e, kAXRoleAttribute)
        if r == role { return [e] }
        if r == "AXTable" || depth >= 8 { return [] }
        return ((raw(e, kAXChildrenAttribute) as? [AXUIElement]) ?? []).flatMap { findAll($0, role, depth + 1) }
    }
    guard let main = windows().first(where: { str($0, "AXIdentifier") == "Main Window" }) else { exit(1) }
    let hasTerm = {
        findAll(main, "AXTextField").contains { !(str($0, kAXValueAttribute) ?? "").trimmingCharacters(in: .whitespaces).isEmpty }
    }
    guard hasTerm() else { exit(0) }
    guard let button = findAll(main, "AXButton").first(where: { ["검색", "Search"].contains(str($0, kAXDescriptionAttribute) ?? "") })
    else { exit(1) }
    AXUIElementPerformAction(button, kAXPressAction as CFString)
    for _ in 0..<20 {
        if !hasTerm() { print("closed"); exit(0) }
        usleep(50_000)
    }
    exit(1)
case "close-others":
    let keep = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : nil
    // 로그인·설정 같은 창은 두고, 대화 목록(AXTable)이 있는 채팅창만
    let extra = { windows().filter { str($0, "AXIdentifier") != "Main Window" && str($0, kAXTitleAttribute) != keep && !findTables($0).isEmpty } }
    for w in extra() {
        print(str(w, kAXTitleAttribute) ?? "")
        if let b = element(w, kAXCloseButtonAttribute) { AXUIElementPerformAction(b, kAXPressAction as CFString) }
    }
    for _ in 0..<20 {
        if extra().isEmpty { break }
        usleep(50_000)
    }
    exit(0)
default:
    break
}

// 채팅창의 대화 목록에 줄 수 변화 감시를 검(이미 건 목록은 건너뜀). 메인 창(방 목록)은 제외
var observer: AXObserver?
var watchedTables: [AXUIElement] = []
func findTables(_ e: AXUIElement, _ depth: Int = 0) -> [AXUIElement] {
    if str(e, kAXRoleAttribute) == "AXTable" { return [e] }
    if depth >= 6 { return [] }
    return ((raw(e, kAXChildrenAttribute) as? [AXUIElement]) ?? []).flatMap { findTables($0, depth + 1) }
}
func watchChatTables() {
    guard let obs = observer else { return }
    watchedTables.removeAll { str($0, kAXRoleAttribute) == nil }  // 사라진 목록
    for w in windows() where str(w, "AXIdentifier") != "Main Window" {
        for t in findTables(w) where !watchedTables.contains(where: { CFEqual($0, t) }) {
            if AXObserverAddNotification(obs, t, kAXRowCountChangedNotification as CFString, nil) == .success {
                watchedTables.append(t)
            }
        }
    }
}

func windowOf(_ e: AXUIElement) -> AXUIElement? {
    if let w = element(e, kAXWindowAttribute) { return w }
    return str(e, kAXRoleAttribute) == "AXWindow" ? e : nil
}

// 사용자가 카톡을 직접 쓰는 중(카톡으로 와서 창을 꺼낸 뒤 ~ 다른 앱으로 갈 때까지). 이때는 새 창을 숨기지 않음:
// oh-my-message가 뒤에서 읽는 순간에 사용자가 카톡에서 연 방이 화면 밖으로 가 버리던 문제
var userInKakao = false
func shouldPark() -> Bool {
    FileManager.default.fileExists(atPath: parkFlag) && !userInKakao && (automating() || !kakaoActive())
}
// 카톡이 앞에 오면 창을 꺼냄. oh-my-message가 카톡을 조작하는 중이면 끝날 때까지 기다렸다가 꺼냄
// (전에는 그 순간 조작 중이면 꺼내지 않고 끝나서, 카톡으로 가도 창이 안 보였음)
func unparkWhenFree(_ tries: Int = 0) {
    guard kakaoActive(), FileManager.default.fileExists(atPath: parkFlag) else { return }
    if automating() {
        // 횟수 제한 없이 기다림(큰 파일 전송은 몇 분): 사용자가 다른 앱으로 가면 위의 guard에서 끝남
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { unparkWhenFree(tries + 1) }
        return
    }
    userInKakao = true
    windows().enumerated().forEach { unpark($0.element, $0.offset) }
}

var last = [String: Date]()
var trailing = Set<String>()  // 0.4초 안에 또 바뀌어 뒤로 미룬 창
let callback: AXObserverCallback = { _, element, note, _ in
    let n = note as String
    if n == kAXWindowCreatedNotification as String { print("opened") }  // 서버: 방금 조작에서 창이 새로 열렸는지 알림
    if n == kAXWindowCreatedNotification as String, shouldPark() {
        // 새 채팅창은 메인 창 옆(숨긴 메인 창이면 화면 오른쪽 아래)에 뜨므로 생기자마자 옮기고,
        // 카톡이 직후에 위치를 다시 잡는 경우를 위해 몇 번 더 확인. 사용자가 카톡을 쓰는 중이면 그대로 둠
        park(element)
        for delay in [0.1, 0.3, 0.6] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                if let p = position(element), !isParked(p), shouldPark() { move(element, to: parkPoint()) }
            }
        }
    }
    if n == kAXWindowCreatedNotification as String {  // 새 채팅창: 내용이 그려진 뒤 대화 목록 감시
        for delay in [0.5, 2.0] { DispatchQueue.main.asyncAfter(deadline: .now() + delay) { watchChatTables() } }
    }
    guard let w = windowOf(element), let title = str(w, kAXTitleAttribute), !title.isEmpty else { return }
    let now = Date()
    if let t = last[title], now.timeIntervalSince(t) < 0.4 {  // 같은 창 이벤트는 0.4초에 한 번만
        // 버리지 않고 0.4초가 지나면 한 번 더 알림(연달아 온 마지막 메시지를 놓치지 않게)
        if trailing.insert(title).inserted {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4 - now.timeIntervalSince(t)) {
                trailing.remove(title)
                last[title] = Date()
                print("change\t\(n)\t\(title)")
            }
        }
        return
    }
    last[title] = now
    print("change\t\(n)\t\(title)")
}

guard AXObserverCreate(pid, callback, &observer) == .success, let obs = observer else { print("error observer"); exit(1) }
for n in [kAXWindowCreatedNotification, kAXTitleChangedNotification] {
    let r = AXObserverAddNotification(obs, app, n as CFString, nil)
    if r != .success && r != .notificationAlreadyRegistered { FileHandle.standardError.write("cannot observe \(n): \(r.rawValue)\n".data(using: .utf8)!) }
}
CFRunLoopAddSource(CFRunLoopGetCurrent(), AXObserverGetRunLoopSource(obs), .defaultMode)
watchChatTables()
Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { _ in watchChatTables() }  // 카톡이 목록을 새로 만든 경우
if FileManager.default.fileExists(atPath: parkFlag) && !kakaoActive() { windows().forEach(park) }
// 도우미가 다시 뜬 순간 사용자가 카톡을 쓰고 있을 수 있음(서버가 다시 뜨는 5초 사이에 카톡으로 갔거나, 쓰는 중에 서버가 시작됨):
// 숨겨진 창이 있으면 꺼냄. 카톡이 이미 앞에 있으면 Dock을 눌러도 앱 전환 알림이 오지 않아, 여기서 안 꺼내면 창이 안 보이는 채로 남음
if kakaoActive() { unparkWhenFree() }
// 사용자가 카톡으로 가면 창을 꺼내고, 다른 앱으로 가면 다시 숨김.
// 이 앱이 카톡을 잠깐 앞으로 띄우는 경우(방 열기 중)와 구분하려고 0.5초 넘게 카톡이 앞에 있을 때만 꺼냄.
NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { n in
    guard FileManager.default.fileExists(atPath: parkFlag) else { return }
    let activated = n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
    if activated?.processIdentifier == pid {
        // oh-my-message가 카톡을 조작하느라 잠깐 앞으로 온 경우는 서버가 곧 원래 앱으로 되돌리므로, 그때는 꺼내지 않게 됨
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { unparkWhenFree() }
    } else {
        userInKakao = false
        if activated?.bundleIdentifier?.hasPrefix("dev.ohmymessage.") == true {
            // oh-my-message로 돌아올 때만 숨김(다른 앱 옆에 카톡을 띄워 두고 쓰는 경우는 그대로 둠)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { if !kakaoActive() { windows().forEach(park) } }
        }
    }
}
// 카톡이 종료되면 끝냄 (서버가 다시 띄움)
NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: nil) { n in
    if (n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.processIdentifier == pid { exit(0) }
}
print("ready")
CFRunLoopRun()
