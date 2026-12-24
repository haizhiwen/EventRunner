import SwiftUI
import WebKit

/// 隐私政策页面。
///
/// 内容托管在 GitHub Pages，App 内用系统 WebView 直接加载；
/// 右上角提供"在 Safari 中打开"，方便用户分享或用系统浏览器查看。
struct PrivacyPolicyView: View {
    let url: URL

    @Environment(\.openURL) private var openURL

    var body: some View {
        WebPageView(url: url)
            .navigationTitle("隐私政策")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        openURL(url)
                    } label: {
                        Image(systemName: "safari")
                    }
                    .accessibilityLabel("在 Safari 中打开")
                }
            }
    }
}

/// 极简 WKWebView 包装：只加载一个已知 URL，不需要更多能力。
struct WebPageView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView(frame: .zero)
        webView.allowsBackForwardNavigationGestures = true
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}
}
