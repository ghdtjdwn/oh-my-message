// oh-my-message 에이전트: 권한이 필요한 `omm serve`를 띄우고 지키는 백그라운드 앱(Dock 아이콘 없음).
// 손쉬운 사용·전체 디스크 접근 권한은 이 에이전트에 줌. 화면 앱은 자주 다시 빌드해도 권한이 풀리지 않게 하려고 분리함.
// 이 앱은 소스가 바뀔 때만 다시 빌드함(빌드하면 서명이 바뀌어 권한을 다시 켜야 함).
import ApplicationServices
import Cocoa

let home = NSHomeDirectory()
let port: UInt16 = 8765
var server: Process?
var stopping = false

func portOpen() -> Bool {
    let fd = socket(AF_INET, SOCK_STREAM, 0)
    guard fd >= 0 else { return false }
    defer { close(fd) }
    var addr = sockaddr_in()
    addr.sin_family = sa_family_t(AF_INET)
    addr.sin_port = port.bigEndian
    addr.sin_addr.s_addr = inet_addr("127.0.0.1")
    return withUnsafePointer(to: &addr) {
        $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) == 0 }
    }
}

func startServer() {
    if let s = server, s.isRunning { return }
    guard !stopping, !portOpen() else { return }  // 이미 다른 서버가 떠 있으면 그대로 씀
    let logURL = URL(fileURLWithPath: home + "/.cache/oh-my-message/web.log")
    try? FileManager.default.createDirectory(at: logURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    if !FileManager.default.fileExists(atPath: logURL.path) { FileManager.default.createFile(atPath: logURL.path, contents: nil) }
    let log = try? FileHandle(forWritingTo: logURL)
    log?.seekToEndOfFile()
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    p.arguments = ["python3", home + "/.local/bin/omm", "serve"]
    var env = ProcessInfo.processInfo.environment
    env["PATH"] = "\(home)/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
    p.environment = env
    p.standardOutput = log
    p.standardError = log
    // 서버가 죽으면 3초 뒤 다시 띄움(빠르게 계속 죽으면 간격을 늘림)
    p.terminationHandler = { _ in
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { startServer() }
    }
    try? p.run()
    server = p
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
// 카톡 조작에 손쉬운 사용 권한이 필요: 없으면 macOS가 설정 안내 창을 띄움
let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
_ = AXIsProcessTrustedWithOptions(opts)
signal(SIGTERM, SIG_IGN)
let term = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
term.setEventHandler {
    stopping = true
    if let p = server, p.isRunning { p.terminate() }
    exit(0)
}
term.resume()
startServer()
// 다른 서버가 쓰던 포트가 비거나 서버가 죽었으면 5초 안에 다시 띄움
let watchdog = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { _ in startServer() }
app.run()
