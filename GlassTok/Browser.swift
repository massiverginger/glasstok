import SwiftUI
import WebKit

/// Hält die eine WKWebView, in der das echte TikTok läuft (Login bleibt gespeichert).
@MainActor
final class Browser: NSObject, ObservableObject, WKNavigationDelegate, WKUIDelegate {
    @Published var loading = true
    @Published var canGoBack = false

    private(set) var web: WKWebView!
    private var backObs: NSKeyValueObservation?

    private let base = "https://www.tiktok.com"
    private let mobileUA = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Mobile/15E148 Safari/604.1"
    private let desktopUA = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Safari/605.1.15"

    // Einstellungen (gleiche Keys wie @AppStorage in SettingsView)
    private var desktop: Bool { UserDefaults.standard.bool(forKey: "desktop") }
    private var theme: Bool { UserDefaults.standard.object(forKey: "theme") as? Bool ?? true }
    private var hideBanners: Bool { UserDefaults.standard.object(forKey: "hideBanners") as? Bool ?? true }

    override init() {
        super.init()
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.websiteDataStore = .default()

        let w = WKWebView(frame: .zero, configuration: config)
        w.isOpaque = false
        w.backgroundColor = .black
        w.scrollView.backgroundColor = .black
        w.scrollView.contentInsetAdjustmentBehavior = .never
        w.allowsBackForwardNavigationGestures = true
        w.navigationDelegate = self
        w.uiDelegate = self
        web = w

        backObs = w.observe(\.canGoBack, options: [.new]) { [weak self] wv, _ in
            Task { @MainActor in self?.canGoBack = wv.canGoBack }
        }

        installScripts()
        w.customUserAgent = desktop ? desktopUA : mobileUA
        go("/foryou")
    }

    func go(_ path: String) {
        guard let url = URL(string: base + path) else { return }
        web.load(URLRequest(url: url))
    }

    func back() { if web.canGoBack { web.goBack() } }

    /// Einstellungen übernehmen und neu laden.
    func apply() {
        installScripts()
        web.customUserAgent = desktop ? desktopUA : mobileUA
        web.reload()
    }

    func logout() {
        Task {
            await WKWebsiteDataStore.default().removeData(
                ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(),
                modifiedSince: .distantPast)
            go("/foryou")
        }
    }

    private func installScripts() {
        let ucc = web.configuration.userContentController
        ucc.removeAllUserScripts()
        var js = ""
        if theme { js += Inject.style(Inject.glassCSS, id: "gt-glass") }
        if hideBanners { js += Inject.style(Inject.bannerCSS, id: "gt-banner") + Inject.bannerJS }
        guard !js.isEmpty else { return }
        ucc.addUserScript(WKUserScript(source: js, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
    }

    // MARK: Navigation

    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 preferences: WKWebpagePreferences) async -> (WKNavigationActionPolicy, WKWebpagePreferences) {
        let scheme = navigationAction.request.url?.scheme?.lowercased() ?? ""
        // tiktok://, snssdk… usw. blocken, damit nicht die TikTok-App aufgeht
        if !["http", "https", "about", "blob", "data"].contains(scheme) {
            return (.cancel, preferences)
        }
        preferences.preferredContentMode = desktop ? .desktop : .mobile
        // "allow ohne App-Link": verhindert, dass Universal Links in die TikTok-App springen
        let policy = WKNavigationActionPolicy(rawValue: WKNavigationActionPolicy.allow.rawValue + 2) ?? .allow
        return (policy, preferences)
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) { loading = true }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { loading = false }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { loading = false }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { loading = false }

    // Popups (z. B. Login-Fenster) im selben View öffnen
    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil { webView.load(navigationAction.request) }
        return nil
    }
}

struct WebView: UIViewRepresentable {
    let web: WKWebView
    func makeUIView(context: Context) -> WKWebView { web }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
