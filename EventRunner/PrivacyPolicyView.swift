import SwiftUI
import WebKit

/// 隐私政策页面。
///
/// 内容托管在 GitHub Pages，App 内用系统 WebView 直接加载；
/// 右上角提供"在 Safari 中打开"，方便用户分享或用系统浏览器查看。
struct PrivacyPolicyView: View {
    let url: URL

    @State private var isLoading = true

    @Environment(\.openURL) private var openURL

    var body: some View {
        ZStack {
            // 兜底底色：页面首帧画出来之前不要闪白，深色模式下也不会刺眼。
            // 网页本身带 prefers-color-scheme 深色配色，白/黑都和它对得上。
            Color(.systemBackground)

            WebPageView(url: url, isLoading: $isLoading)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            if isLoading {
                ProgressView()
            }
        }
        .navigationTitle("privacy.title")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    openURL(url)
                } label: {
                    Image(systemName: "safari")
                }
                .accessibilityLabel("privacy.openSafari")
            }
        }
    }
}

/// 极简 WKWebView 包装：只加载一个已知 URL，不需要更多能力。
///
/// 关键点：**不把 WKWebView 直接交给 SwiftUI**。
/// WKWebView 的固有尺寸会跟着页面加载进度变化（页面还没出来时接近 0），
/// 直接用会让这一页在转场时先按半屏高度布局、加载完再跳一次——
/// 表现就是"先卡一下半屏，然后再进入"。
/// 外面套一层没有固有尺寸的普通容器视图，布局就只由导航栈给的尺寸决定，不会跳。
///
/// 另外，WKWebView 自带的边缘滑动手势必须关掉——它会和导航栈的返回手势抢边缘，
/// 导致滑动滑出页面时卡顿。详见 makeUIView 里的注释。
struct WebPageView: UIViewRepresentable {
    let url: URL
    @Binding var isLoading: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(isLoading: $isLoading)
    }

    func makeUIView(context: Context) -> UIView {
        let container = UIView()
        container.backgroundColor = .clear
        container.clipsToBounds = true

        let webView = WKWebView(frame: container.bounds)
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]

        // 关掉 WKWebView 自带的边缘滑动返回/前进手势。
        //
        // 它和导航栈的 interactivePop 手势抢同一条屏幕边缘：两套手势识别器
        // 共用同一个坐标系，又没有优先级协商，用户手指刚落下时互相打断，
        // 表现就是"滑出页面时卡一下"（WebKit 侧也有相关记录：#324512）。
        // 本页根本没有可前进的历史，这个手势在这里没有意义，直接关掉。
        webView.allowsBackForwardNavigationGestures = false

        // 页面自己会画不透明底色（CSS 里带 prefers-color-scheme），所以 WebView
        // 也走不透明合成：少一层透明混合，转场时每帧的合成开销更小。
        webView.isOpaque = true
        webView.backgroundColor = .systemBackground
        webView.scrollView.backgroundColor = .systemBackground

        // 边缘回弹会和边缘手势互相打断（iOS 15.4+ 还有 touchcancel 误触发的问题），
        // 静态政策页也不需要回弹效果。
        webView.scrollView.bounces = false
        // 标签栏显隐会改变安全区；若让系统自动补内边距，滑动过程中内容会跳一下。
        webView.scrollView.contentInsetAdjustmentBehavior = .never

        webView.navigationDelegate = context.coordinator

        context.coordinator.webView = webView
        context.coordinator.loadedURL = url
        container.addSubview(webView)
        webView.load(URLRequest(url: url))
        return container
    }

    func updateUIView(_ container: UIView, context: Context) {
        guard let webView = context.coordinator.webView,
              context.coordinator.loadedURL != url
        else { return }
        // 只在目标地址真的变了时重载；不能用 webView.url 比较——
        // 服务器重定向后两者会不一致，会造成反复重载。
        context.coordinator.loadedURL = url
        webView.load(URLRequest(url: url))
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var webView: WKWebView?
        var loadedURL: URL?
        private var isLoading: Binding<Bool>

        init(isLoading: Binding<Bool>) {
            self.isLoading = isLoading
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            isLoading.wrappedValue = true
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            isLoading.wrappedValue = false
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            isLoading.wrappedValue = false
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            isLoading.wrappedValue = false
        }
    }
}

/// WebKit 预热。
///
/// App 刚启动时 WebKit 的 WebContent 进程还没起来，第一次创建 WKWebView 要
/// 同步等它握手，这段主线程阻塞会让第一次打开隐私政策时转场明显停顿
/// （症状就是"每次重启后第一次点进去会卡一下"）。
///
/// 这里先建一个实例并让它加载一段空 HTML——只有真正发起一次加载，
/// WebContent 进程才会被拉起来，光建实例是不够的。全程不发任何网络请求。
/// 实例留着不释放，进程就会一直热着；代价是一个空闲的 WebView 内存。
@MainActor
enum WebKitWarmUp {
    private static var warm: WKWebView?

    static func run() {
        guard warm == nil else { return }
        let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 1, height: 1))
        webView.loadHTMLString("<html><body></body></html>", baseURL: nil)
        warm = webView
    }
}
