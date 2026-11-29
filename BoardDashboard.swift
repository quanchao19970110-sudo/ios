import Foundation
import SwiftUI
import WebKit

@MainActor
final class BoardDashboard: NSObject, ObservableObject, WKNavigationDelegate, WKDownloadDelegate {
    struct Export: Identifiable {
        let id = UUID()
        let url: URL
    }

    @Published private(set) var status = "等待连接"
    @Published private(set) var problem: String?
    @Published var export: Export?

    let webView = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
    private var board: URL?
    private var currentNavigation: WKNavigation?
    private var timeout: Task<Void, Never>?
    private var downloads: [ObjectIdentifier: URL] = [:]

    override init() {
        super.init()
        webView.navigationDelegate = self
        webView.allowsBackForwardNavigationGestures = true
    }

    static func boardURL(_ address: String) -> URL? {
        let fields = address.trimmingCharacters(in: .whitespacesAndNewlines)
            .split(separator: ".", omittingEmptySubsequences: false)
        guard fields.count == 4 else { return nil }
        let parts = fields.compactMap { field -> UInt8? in
            guard (1...3).contains(field.utf8.count),
                  field.utf8.allSatisfy({ (48...57).contains($0) }) else { return nil }
            return UInt8(field)
        }
        guard parts.count == 4,
              parts[0] == 10 ||
              (parts[0] == 172 && (16...31).contains(parts[1])) ||
              (parts[0] == 192 && parts[1] == 168) else { return nil }
        let host = parts.map { String($0) }.joined(separator: ".")
        return URL(string: "http://\(host)/")
    }

    func load(_ address: String) {
        timeout?.cancel()
        currentNavigation = nil
        webView.stopLoading()
        guard let url = Self.boardURL(address) else {
            fail("请输入板子的局域网 IPv4 地址，例如 192.168.4.1。")
            return
        }
        board = url
        problem = nil
        status = "正在连接 \(url.host ?? address)"
        currentNavigation = webView.load(URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData))
        timeout = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(12)) } catch { return }
            guard let self, self.currentNavigation != nil else { return }
            self.currentNavigation = nil
            self.webView.stopLoading()
            self.fail("连接超时。请确认 iPhone 已连接 P4-CAN 热点，并检查板子地址。")
        }
    }

    private func fail(_ message: String) {
        timeout?.cancel()
        status = "连接失败"
        problem = message
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard let navigation, navigation === currentNavigation else { return }
        timeout?.cancel()
        currentNavigation = nil
        status = "已连接 \(board?.host ?? "")"
        problem = nil
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        showNavigationError(navigation, error: error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        showNavigationError(navigation, error: error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        currentNavigation = nil
        fail("网页进程已退出，请重新连接。")
    }

    private func showNavigationError(_ navigation: WKNavigation?, error: Error) {
        guard let navigation, navigation === currentNavigation else { return }
        currentNavigation = nil
        fail("请检查 iPhone 的 Wi‑Fi 是否连着板子。\n\(error.localizedDescription)")
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        let url = action.request.url
        guard url?.host == board?.host, url?.scheme == "http", (url?.port ?? 80) == 80 else {
            let isBoardExport = url?.scheme == "blob" &&
                url?.absoluteString.hasPrefix("blob:http://\(board?.host ?? "")/") == true
            decisionHandler(isBoardExport && action.shouldPerformDownload ? .download : .cancel)
            return
        }
        if action.shouldPerformDownload {
            decisionHandler(.download)
        } else if action.targetFrame == nil {
            decisionHandler(.cancel)
            webView.load(action.request)
        } else {
            decisionHandler(.allow)
        }
    }

    func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse,
                 decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        if response.isForMainFrame, let http = response.response as? HTTPURLResponse,
           !(200...299).contains(http.statusCode), currentNavigation != nil {
            currentNavigation = nil
            fail("板子返回了 HTTP \(http.statusCode)。请检查地址后重试。")
            decisionHandler(.cancel)
            return
        }
        let attachment = (response.response as? HTTPURLResponse)?
            .value(forHTTPHeaderField: "Content-Disposition")?
            .lowercased().hasPrefix("attachment") == true
        decisionHandler(attachment || !response.canShowMIMEType ? .download : .allow)
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        download.delegate = self
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        download.delegate = self
    }

    func download(_ download: WKDownload, decideDestinationUsing response: URLResponse,
                  suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let name = URL(fileURLWithPath: suggestedFilename).lastPathComponent
            let url = directory.appendingPathComponent(name.isEmpty ? "P4-CAN-export" : name)
            downloads[ObjectIdentifier(download)] = url
            completionHandler(url)
        } catch {
            status = "无法保存导出文件"
            completionHandler(nil)
        }
    }

    func downloadDidFinish(_ download: WKDownload) {
        guard let url = downloads.removeValue(forKey: ObjectIdentifier(download)) else { return }
        export = Export(url: url)
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        downloads.removeValue(forKey: ObjectIdentifier(download))
        status = "导出失败"
    }
}


