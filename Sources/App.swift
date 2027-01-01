import SwiftUI
import WebKit

@main
struct ZaloDuoApp: App {
    var body: some Scene {
        WindowGroup { WebView().ignoresSafeArea(.keyboard) }
    }
}

struct WebView: UIViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()          // giữ đăng nhập
        config.allowsInlineMediaPlayback = true
        config.defaultWebpagePreferences.preferredContentMode = .desktop

        // Bố cục Zalo Web cần chiều ngang rộng, thu vừa màn hình
        let js = """
        var m = document.querySelector('meta[name=viewport]') || document.createElement('meta');
        m.name = 'viewport';
        m.content = 'width=900, user-scalable=yes';
        document.head.appendChild(m);
        """
        config.userContentController.addUserScript(
            WKUserScript(source: js, injectionTime: .atDocumentEnd, forMainFrameOnly: true))

        let web = WKWebView(frame: .zero, configuration: config)
        web.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/27.0 Safari/605.1.15"
        web.navigationDelegate = context.coordinator
        web.uiDelegate = context.coordinator
        web.load(URLRequest(url: URL(string: "https://chat.zalo.me")!))
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate {
        private var file: URL?

        // Liên kết mở cửa sổ mới: Zalo ở lại trong app, còn lại mở Safari
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = action.request.url {
                if url.host?.hasSuffix("zalo.me") == true { webView.load(action.request) }
                else if ["http", "https"].contains(url.scheme ?? "") { UIApplication.shared.open(url) }
            }
            return nil
        }

        // Tải tệp đính kèm
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            decisionHandler(action.shouldPerformDownload ? .download : .allow)
        }
        func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
            download.delegate = self
        }
        func download(_ download: WKDownload, decideDestinationUsing response: URLResponse,
                      suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(suggestedFilename)
            try? FileManager.default.removeItem(at: url)
            file = url
            completionHandler(url)
        }
        func downloadDidFinish(_ download: WKDownload) {
            guard let file,
                  let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                  let root = scene.windows.first?.rootViewController else { return }
            let sheet = UIActivityViewController(activityItems: [file], applicationActivities: nil)
            sheet.popoverPresentationController?.sourceView = root.view
            root.present(sheet, animated: true)
        }
    }
}
