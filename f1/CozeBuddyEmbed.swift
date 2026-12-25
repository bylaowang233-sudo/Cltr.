import SwiftUI
import WebKit

// MARK: - 扣子 WebView 共享进程池（杂志页与日记 YUAN 共用，利于连接与缓存）

private enum CozeWKProcessPool {
    static let shared = WKProcessPool()
}

// MARK: - YUAN（扣子发布页 · 替代原 Speak to Yuan 本地 / API 对话）

private enum YuanWebChat {
    /// 扣子发布站点（AI 助手对话页）
    static let pageURL = URL(string: "https://hmxtbyvf86.coze.site/")!
    static let navigationTitle = "YUAN"
    static let tagline = "你的毒舌损友AI助手"
}

// MARK: - 单例 WebView（预热 + 复用，减少首次打开等待）

private final class YuanWebViewStore {
    static let shared = YuanWebViewStore()

    private let navigationDelegate = ExternalLinkNavigationDelegate()
    private var _webView: WKWebView?
    private var hasStartedMainPageLoad = false

    var webView: WKWebView {
        if let existing = _webView { return existing }
        let config = WKWebViewConfiguration()
        config.processPool = CozeWKProcessPool.shared
        config.allowsInlineMediaPlayback = true
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = navigationDelegate
        webView.isOpaque = false
        webView.backgroundColor = UIColor.systemBackground
        webView.scrollView.backgroundColor = UIColor.systemBackground
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        _webView = webView
        return webView
    }

    /// 日记页出现时调用：提前创建 WebView 并开始加载，点击 YUAN 时页面往往已就绪或已在加载中。
    func warmUp() {
        startMainPageLoadIfNeeded()
    }

    func startMainPageLoadIfNeeded() {
        guard !hasStartedMainPageLoad else { return }
        hasStartedMainPageLoad = true
        webView.load(URLRequest(url: YuanWebChat.pageURL))
    }
}

final class ExternalLinkNavigationDelegate: NSObject, WKNavigationDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard navigationAction.navigationType == .linkActivated,
              let url = navigationAction.request.url
        else {
            decisionHandler(.allow)
            return
        }
        let host = url.host?.lowercased() ?? ""
        if host.hasSuffix(".dev.coze.site") || host.hasSuffix(".coze.site") || host.hasSuffix(".coze.cn") || host == "coze.cn" || host == "www.coze.cn" {
            decisionHandler(.allow)
            return
        }
        UIApplication.shared.open(url)
        decisionHandler(.cancel)
    }
}

// MARK: - 首页杂志链（按 URL 池化 WKWebView，预热后再次打开更快）

private final class MagazinePooledPage {
    let webView: WKWebView
    private let navigationDelegate = ExternalLinkNavigationDelegate()

    init(url: URL) {
        let config = WKWebViewConfiguration()
        config.processPool = CozeWKProcessPool.shared
        config.allowsInlineMediaPlayback = true
        let wv = WKWebView(frame: .zero, configuration: config)
        wv.navigationDelegate = navigationDelegate
        wv.isOpaque = false
        wv.backgroundColor = UIColor.systemBackground
        wv.scrollView.backgroundColor = UIColor.systemBackground
        wv.scrollView.contentInsetAdjustmentBehavior = .never
        webView = wv
        wv.load(URLRequest(url: url))
    }
}

private final class MagazineWebViewPool {
    static let shared = MagazineWebViewPool()
    private var pages: [String: MagazinePooledPage] = [:]

    func webView(for url: URL) -> WKWebView {
        let key = url.absoluteString
        if let existing = pages[key] { return existing.webView }
        let page = MagazinePooledPage(url: url)
        pages[key] = page
        return page.webView
    }

    func prefetch(_ url: URL) {
        _ = webView(for: url)
    }
}

struct CozePublishedPageWebView: UIViewRepresentable {
    let url: URL

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIView {
        let container = UIView()
        container.backgroundColor = .clear
        let wv = MagazineWebViewPool.shared.webView(for: url)
        context.coordinator.attach(webView: wv, to: container)
        return container
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        let wv = MagazineWebViewPool.shared.webView(for: url)
        if wv.superview !== uiView {
            context.coordinator.attach(webView: wv, to: uiView)
        }
    }

    final class Coordinator {
        func attach(webView: WKWebView, to container: UIView) {
            webView.removeFromSuperview()
            container.addSubview(webView)
            webView.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                webView.topAnchor.constraint(equalTo: container.topAnchor),
                webView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
                webView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                webView.trailingAnchor.constraint(equalTo: container.trailingAnchor)
            ])
        }
    }
}

/// 首页右上角：当前戒断模式对应的扣子杂志页全屏（顶栏为戒色/戒烟/戒酒，与日记 YUAN 助手区分）
struct ModeYuanAssistantBrowserView: View {
    let url: URL
    /// 顶栏标题：戒色 / 戒烟 / 戒酒
    let magazineNavigationTitle: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            CozePublishedPageWebView(url: url)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(magazineNavigationTitle)
                .navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(.automatic, for: .navigationBar)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("关闭") { dismiss() }
                    }
                }
        }
    }
}

// MARK: - WebView（日记预热 · 固定 hmxt 页）

private struct YuanCozeWebView: UIViewRepresentable {

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIView {
        let container = UIView()
        container.backgroundColor = .clear
        context.coordinator.attach(webView: YuanWebViewStore.shared.webView, to: container)
        YuanWebViewStore.shared.startMainPageLoadIfNeeded()
        return container
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        let container = uiView
        let wv = YuanWebViewStore.shared.webView
        if wv.superview !== container {
            context.coordinator.attach(webView: wv, to: container)
        }
    }

    final class Coordinator {
        func attach(webView: WKWebView, to container: UIView) {
            webView.removeFromSuperview()
            container.addSubview(webView)
            webView.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                webView.topAnchor.constraint(equalTo: container.topAnchor),
                webView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
                webView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                webView.trailingAnchor.constraint(equalTo: container.trailingAnchor)
            ])
        }
    }
}

// MARK: - 全屏

struct CozeBuddyFullScreenView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            YuanCozeWebView()
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(YuanWebChat.navigationTitle)
                .navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(.automatic, for: .navigationBar)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("关闭") { dismiss() }
                    }
                }
        }
    }
}

// MARK: - 日记内入口卡片

struct CozeBuddyJournalCard: View {
    @Environment(\.modeAccentColor) private var modeAccentColor
    @State private var isPresentingFullScreen = false

    var body: some View {
        Button {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                isPresentingFullScreen = true
            }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .font(.title2)
                        .foregroundStyle(modeAccentColor)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(YuanWebChat.navigationTitle)
                            .font(.headline.bold())
                            .foregroundStyle(.primary)
                        Text(YuanWebChat.tagline)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(modeAccentColor)
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "arrow.up.right.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }

                Text("在应用内打开 YUAN 对话页")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(modeAccentColor)
            }
            .padding()
            .background(Color(uiColor: .secondarySystemBackground))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal)
        .accessibilityHint("打开 YUAN 对话")
        .onAppear {
            YuanWebViewStore.shared.warmUp()
        }
        .fullScreenCover(isPresented: $isPresentingFullScreen) {
            CozeBuddyFullScreenView()
        }
    }
}

/// 供日记页等在展示 YUAN 入口之前预热 WebView，加快首次打开全屏页。
enum YuanAssistantLaunch {
    static func prepare() {
        YuanWebViewStore.shared.warmUp()
    }
}

/// 预热首页杂志扣子页（当前模式 + 其它模式错峰），缩短全屏打开等待。
enum MagazineCozeWebWarmup {
    static func prefetch(for mode: AddictionMode) {
        MagazineWebViewPool.shared.prefetch(mode.config.yuanAssistantURL)
    }

    @MainActor
    static func prefetchOtherModes(excluding current: AddictionMode) {
        Task { @MainActor in
            for mode in AddictionMode.allCases where mode != current {
                prefetch(for: mode)
                await Task.yield()
            }
        }
    }
}
