// oh-my-message 화면 앱: omm 웹 화면을 자체 창(WKWebView)으로 띄움. 빌드: build.sh
// 권한이 필요한 서버(omm serve)는 별도 에이전트 앱이 띄움 → 이 앱은 다시 빌드해도 권한이 풀리지 않음.
// 보기 메뉴: 글자 크기 ⌘+ ⌘- ⌘0(pageZoom, UserDefaults에 저장)
// 화면(JS)이 보내는 신호: opacity(창 투명도), drag(상단 빈 곳을 눌러 창 끌기), zoom(상단 더블클릭)
import Cocoa
import WebKit

let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "oh-my-message"
func arg(_ name: String) -> String? {
    guard let i = CommandLine.arguments.firstIndex(of: name), i + 1 < CommandLine.arguments.count else { return nil }
    return CommandLine.arguments[i + 1]
}
// 에이전트 이름은 고정(화면 앱 이름을 바꿔도 권한이 유지되게)
let agentURL = URL(fileURLWithPath: NSHomeDirectory() + "/Library/Application Support/oh-my-message/oh-my-message Agent.app")

final class AppDelegate: NSObject, NSApplicationDelegate, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    var window: NSWindow!
    var web: WKWebView!
    var dragFrom: NSPoint?  // 창 끌기 중 마지막 마우스 위치(화면 좌표)
    // 보통은 omm serve(8765). --port 8766 --open <방 키> --panel 은 데모 서버(omm demo)에 붙여 README 스크린샷을 찍을 때 씀:
    // 그때는 에이전트를 띄우지 않고, 창 위치·웹 저장소를 따로 써서 평소 앱 상태를 건드리지 않음
    let port = arg("--port").flatMap(Int.init) ?? 8765
    lazy var url: URL = {
        var c = URLComponents(string: "http://127.0.0.1:\(port)/")!
        c.queryItems = [URLQueryItem(name: "app", value: "1")] + [("open", arg("--open")), ("panel", CommandLine.arguments.contains("--panel") ? "1" : nil)]
            .compactMap { k, v in v.map { URLQueryItem(name: k, value: $0) } }
        return c.url!
    }()
    var isDemo: Bool { port != 8765 }

    func applicationDidFinishLaunching(_ n: Notification) {
        if let a = arg("--appearance") { NSApp.appearance = NSAppearance(named: a == "light" ? .aqua : .darkAqua) }  // 스크린샷용
        if !isDemo { startAgent() }
        let cfg = WKWebViewConfiguration()
        if isDemo { cfg.websiteDataStore = .nonPersistent() }
        cfg.userContentController.add(self, name: "omm")
        web = WKWebView(frame: .zero, configuration: cfg)
        web.navigationDelegate = self
        web.uiDelegate = self
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1200, height: 800),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                          backing: .buffered, defer: false)
        // 전체 화면 대신 최대화: 전체 화면은 별도 데스크톱이라 카톡 창("모든 데스크톱")이 없어 카톡을 읽고 보낼 수 없음
        window.collectionBehavior = [.fullScreenNone]
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.title = appName
        window.isReleasedWhenClosed = false
        window.contentView = web
        window.center()
        window.setFrameAutosaveName(isDemo ? "demo" : "main")
        window.makeKeyAndOrderFront(nil)
        buildMenu()
        if !isDemo, let z = UserDefaults.standard.object(forKey: "pageZoom") as? Double { web.pageZoom = CGFloat(z) }
        web.load(URLRequest(url: url))
        NSApp.activate(ignoringOtherApps: true)
        // 화면이 "drag"를 보낸 뒤 마우스를 끄는 동안 창을 옮김(웹뷰가 제목줄 영역까지 덮어서 macOS 기본 끌기가 안 됨)
        NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDragged, .leftMouseUp]) { [weak self] event in
            guard let self = self, let from = self.dragFrom else { return event }
            if event.type == .leftMouseUp { self.dragFrom = nil; return event }
            let now = NSEvent.mouseLocation
            var origin = self.window.frame.origin
            origin.x += now.x - from.x
            origin.y += now.y - from.y
            self.window.setFrameOrigin(origin)
            self.dragFrom = now
            return nil
        }
    }

    func startAgent() {
        guard FileManager.default.fileExists(atPath: agentURL.path) else { return }
        let c = NSWorkspace.OpenConfiguration()
        c.activates = false
        c.addsToRecentItems = false
        NSWorkspace.shared.openApplication(at: agentURL, configuration: c) { _, _ in }
    }

    func userContentController(_ uc: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let type = body["type"] as? String else { return }
        switch type {
        case "opacity":
            if let v = body["value"] as? Double { window.alphaValue = CGFloat(min(1, max(0.2, v))) }
        case "drag":
            if NSEvent.pressedMouseButtons & 1 == 1 { dragFrom = NSEvent.mouseLocation }
        case "zoom":
            window.zoom(nil)
        default:
            break
        }
    }

    // 서버가 아직 안 떴으면 에이전트를 다시 깨우고 잠시 후 다시 시도
    func webView(_ w: WKWebView, didFailProvisionalNavigation nav: WKNavigation!, withError e: Error) {
        if !isDemo { startAgent() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { w.load(URLRequest(url: self.url)) }
    }

    // <input type=file>(사진·파일 첨부)용 파일 선택 창
    func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        panel.canChooseDirectories = false
        panel.beginSheetModal(for: window) { result in completionHandler(result == .OK ? panel.urls : nil) }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { false }

    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows f: Bool) -> Bool {
        window.makeKeyAndOrderFront(nil)
        return true
    }

    @objc func reload() { web.load(URLRequest(url: url)) }

    // 글자 크기(⌘+ ⌘- ⌘0): 화면 전체를 확대·축소하고 다음 실행에도 유지
    func setZoom(_ z: CGFloat) {
        web.pageZoom = min(2, max(0.6, (z * 10).rounded() / 10))
        if !isDemo { UserDefaults.standard.set(Double(web.pageZoom), forKey: "pageZoom") }
    }
    @objc func zoomIn() { setZoom(web.pageZoom + 0.1) }
    @objc func zoomOut() { setZoom(web.pageZoom - 0.1) }
    @objc func actualSize() { setZoom(1) }

    func buildMenu() {
        let bar = NSMenu()
        func sub(_ title: String, _ items: [(String, Selector?, String)]) {
            let holder = NSMenuItem()
            let m = NSMenu(title: title)
            for (t, a, k) in items {
                if a == nil { m.addItem(.separator()) } else { m.addItem(withTitle: t, action: a, keyEquivalent: k) }
            }
            holder.submenu = m
            bar.addItem(holder)
        }
        sub(appName, [("Hide " + appName, #selector(NSApplication.hide(_:)), "h"), ("", nil, ""),
                      ("Quit " + appName, #selector(NSApplication.terminate(_:)), "q")])
        sub("Edit", [("Undo", Selector(("undo:")), "z"), ("Redo", Selector(("redo:")), "Z"), ("", nil, ""),
                     ("Cut", #selector(NSText.cut(_:)), "x"), ("Copy", #selector(NSText.copy(_:)), "c"),
                     ("Paste", #selector(NSText.paste(_:)), "v"), ("Select All", #selector(NSText.selectAll(_:)), "a")])
        sub("View", [("Reload", #selector(reload), "r"), ("", nil, ""), ("Actual Size", #selector(actualSize), "0"),
                     ("Zoom In", #selector(zoomIn), "="), ("Zoom Out", #selector(zoomOut), "-")])
        let plus = NSMenuItem(title: "Zoom In", action: #selector(zoomIn), keyEquivalent: "+")  // ⌘⇧= 도 확대(보이지 않는 항목)
        plus.isHidden = true
        plus.allowsKeyEquivalentWhenHidden = true
        bar.items.first { $0.submenu?.title == "View" }?.submenu?.addItem(plus)
        sub("Window", [("Close", #selector(NSWindow.performClose(_:)), "w"),
                       ("Minimize", #selector(NSWindow.performMiniaturize(_:)), "m"),
                       ("Zoom", #selector(NSWindow.performZoom(_:)), "")])
        NSApp.mainMenu = bar
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
