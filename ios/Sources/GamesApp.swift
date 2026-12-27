import SwiftUI
import WebKit

// The table: the games server runs on a thread, the host screen and the player page are one web view.
// TABLE_PORT: only for tests on a machine where 8765 is taken (the simulator shares the Mac's ports).
private let port = ProcessInfo.processInfo.environment["TABLE_PORT"] ?? "8765"
private let local = URL(string: "http://127.0.0.1:\(port)/")!
private let tmp = FileManager.default.temporaryDirectory
private let tableFile = tmp.appendingPathComponent("table").path
private let radioDir = tmp.appendingPathComponent("radio")
private let clipFile = tmp.appendingPathComponent("backspin-clip.mp3")

private func startServer() {
    let thread = Thread {
        var argv: [UnsafeMutablePointer<CChar>?] = ["games", port, "out=" + tableFile, "radio=" + radioDir.path, "clip=" + clipFile.path].map { strdup($0) }
        argv.append(nil)
        _ = games_main(Int32(argv.count - 1), &argv)
    }
    thread.stackSize = 8 << 20
    thread.start()
}

/// The address others reach: Wi-Fi (en0) or this phone's hotspot (bridge100), never mobile data.
private func address() -> String? {
    var list: UnsafeMutablePointer<ifaddrs>?
    guard getifaddrs(&list) == 0 else { return nil }
    defer { freeifaddrs(list) }
    var p = list
    while let i = p {
        let name = String(cString: i.pointee.ifa_name)
        if let a = i.pointee.ifa_addr, a.pointee.sa_family == UInt8(AF_INET), name == "en0" || name.hasPrefix("bridge") {
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            if getnameinfo(a, socklen_t(a.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0 {
                return String(cString: host)
            }
        }
        p = i.pointee.ifa_next
    }
    return nil
}

@MainActor final class Table: NSObject, ObservableObject, WKNavigationDelegate {
    @Published var onHost = true
    let web: WKWebView = {
        let c = WKWebViewConfiguration()
        c.allowsInlineMediaPlayback = true
        c.mediaTypesRequiringUserActionForPlayback = []
        return WKWebView(frame: .zero, configuration: c)
    }()
    private var timer: Timer?

    override init() {
        super.init()
        web.navigationDelegate = self
        let radio = Radio(dir: radioDir, clip: clipFile, stationList: String(cString: host_stations()))
        Task.detached { await radio.run() }
        startServer()
        showHost()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            MainActor.assumeIsolated { self.tick() }
        }
    }

    func showHost() {
        onHost = true
        web.loadHTMLString(String(cString: host_html()), baseURL: local)
    }

    private func tick() {
        guard onHost else { return }
        let url = address().map { "http://\($0):\(port)/" } ?? ""
        let qr = url.isEmpty ? "" : String(cString: host_qr(url))
        let table = (try? String(contentsOfFile: tableFile, encoding: .utf8)) ?? ""
        guard let data = try? JSONSerialization.data(withJSONObject: ["url": url, "qr": qr, "table": table]),
              let json = String(data: data, encoding: .utf8) else { return }
        web.evaluateJavaScript("window.update&&update(\(json))")
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if !onHost { web.evaluateJavaScript(String(cString: host_bar())) }
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
        let ours = action.request.url?.host == local.host
        if ours, action.navigationType == .linkActivated { onHost = false }
        decisionHandler(ours ? .allow : .cancel)   // nothing outside the table
    }
}

private struct Web: UIViewRepresentable {
    let view: WKWebView
    func makeUIView(context: Context) -> WKWebView { view }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

@main struct GamesApp: App {
    @StateObject private var table = Table()
    var body: some Scene {
        WindowGroup {
            VStack(spacing: 0) {
                if !table.onHost {
                    Button("‹ Table") { table.showHost() }.frame(maxWidth: .infinity, alignment: .leading).padding(8)
                }
                Web(view: table.web)
            }
            .preferredColorScheme(.light)
            .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        }
    }
}
