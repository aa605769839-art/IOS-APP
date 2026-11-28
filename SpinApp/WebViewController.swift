import UIKit
import WebKit

/// 私频（暖邻社区）iOS 壳：把线上 H5 装进 WKWebView。
///
/// 与 Android 版行为对齐：
///  - 站内链接留在应用内，外部链接 / tel / mailto 交给系统
///  - 左边缘右滑返回（allowsBackForwardNavigationGestures），对应 Android 的返回键
///  - 加载指示 + 断网重试页，避免停在白屏
///  - 网页里的 <input type="file"> 由 WKWebView 原生接管，可选相册/拍照
final class WebViewController: UIViewController {

    private static let homeURLString = "http://121.40.49.180/elder-community/"
    private static let innerHost = "121.40.49.180"

    private let cream = UIColor(red: 0.961, green: 0.941, blue: 0.906, alpha: 1)
    private let copper = UIColor(red: 0.663, green: 0.455, blue: 0.231, alpha: 1)
    private let ink = UIColor(red: 0.141, green: 0.110, blue: 0.086, alpha: 1)

    private var webView: WKWebView!
    private let spinner = UIActivityIndicatorView(style: .medium)
    private var retryPanel: UIView!

    override var preferredStatusBarStyle: UIStatusBarStyle {
        if #available(iOS 13.0, *) { return .darkContent }
        return .default
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = cream

        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.allowsAirPlayForMediaPlayback = false

        webView = WKWebView(frame: .zero, configuration: config)
        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.isOpaque = false
        webView.backgroundColor = cream
        webView.scrollView.backgroundColor = cream

        spinner.translatesAutoresizingMaskIntoConstraints = false
        spinner.color = copper
        spinner.hidesWhenStopped = true

        retryPanel = makeRetryPanel()
        retryPanel.translatesAutoresizingMaskIntoConstraints = false
        retryPanel.isHidden = true

        view.addSubview(webView)
        view.addSubview(spinner)
        view.addSubview(retryPanel)

        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            webView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            spinner.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            spinner.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 140),

            retryPanel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            retryPanel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            retryPanel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            retryPanel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32),
        ])

        loadHome()
    }

    // MARK: - 加载

    private func loadHome() {
        guard let url = URL(string: Self.homeURLString) else { return }
        retryPanel.isHidden = true
        spinner.startAnimating()
        webView.load(URLRequest(url: url))
    }

    private func makeRetryPanel() -> UIView {
        let box = UIStackView()
        box.axis = .vertical
        box.alignment = .center
        box.spacing = 14

        let title = UILabel()
        title.text = "网络好像不太顺畅"
        title.font = .systemFont(ofSize: 20, weight: .semibold)
        title.textColor = ink
        title.textAlignment = .center

        let hint = UILabel()
        hint.text = "检查一下网络，然后点下面重新打开"
        hint.font = .systemFont(ofSize: 15)
        hint.textColor = UIColor(red: 0.549, green: 0.506, blue: 0.471, alpha: 1)
        hint.textAlignment = .center
        hint.numberOfLines = 0

        let button = UIButton(type: .system)
        button.setTitle("重新打开", for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        button.setTitleColor(.white, for: .normal)
        button.backgroundColor = copper
        button.layer.cornerRadius = 24
        button.contentEdgeInsets = UIEdgeInsets(top: 12, left: 36, bottom: 12, right: 36)
        button.addTarget(self, action: #selector(handleRetry), for: .touchUpInside)

        box.addArrangedSubview(title)
        box.addArrangedSubview(hint)
        box.addArrangedSubview(button)
        box.setCustomSpacing(28, after: hint)
        return box
    }

    @objc private func handleRetry() {
        loadHome()
    }
}

// MARK: - 导航

extension WebViewController: WKNavigationDelegate {

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }
        let scheme = (url.scheme ?? "").lowercased()

        if scheme == "http" || scheme == "https" {
            if url.host == Self.innerHost {
                decisionHandler(.allow)
            } else {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
                decisionHandler(.cancel)
            }
            return
        }

        if scheme == "tel" || scheme == "mailto" {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
            decisionHandler(.cancel)
            return
        }

        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        spinner.startAnimating()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        spinner.stopAnimating()
        retryPanel.isHidden = true
    }

    func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        spinner.stopAnimating()
        let nsError = error as NSError
        // -999：被后续导航取消，不算失败
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled { return }
        retryPanel.isHidden = false
    }
}

// MARK: - 新窗口 / 文件选择

extension WebViewController: WKUIDelegate {

    /// target="_blank" 的链接：不开新窗口，直接在当前 WebView 里打开
    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if navigationAction.targetFrame == nil {
            webView.load(navigationAction.request)
        }
        return nil
    }
}
