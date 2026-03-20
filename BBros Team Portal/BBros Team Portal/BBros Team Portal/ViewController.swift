
                            import UIKit
                            import WebKit
                            import Network

                            final class ViewController: UIViewController, WKNavigationDelegate, WKUIDelegate {

                                // MARK: - UI
                                private let webView = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
                                private let menuScrollView = UIScrollView()
                                private let menuStackView = UIStackView()
                                private var backButton: UIBarButtonItem!
                                private let loadingIndicator = UIActivityIndicatorView(style: .medium)
                                private let refreshControl = UIRefreshControl()

                                // MARK: - Loading Overlay
                                private let loadingOverlay = UIView()
                                private let loadingLogoView = UIImageView()
                                private let loadingSpinner = UIActivityIndicatorView(style: .large)

                                // MARK: - Offline Overlay
                                private let offlineOverlay = UIView()
                                private let offlineTitle = UILabel()
                                private let offlineBody = UILabel()
                                private let offlineButton = UIButton(type: .system)

                                // MARK: - Network Monitor
                                private let monitor = NWPathMonitor()
                                private let monitorQueue = DispatchQueue(label: "bbros.net.monitor")
                                private var isOnline = true

                                // MARK: - Theme
                                private let menuColor = UIColor(hex: "#147C80")

                                // MARK: - Menu URLs (EDIT THESE)
                                private let menuItems: [(title: String, url: String)] = [
                                    ("Home",     "https://brookshirebrothers.my.site.com/TeamMemberPortal/"),
                                    ("Benefits",  "https://brookshirebrothers.my.site.com/TeamMemberPortal/b1e2n0e9fi1t9s1"),
                                    ("Payroll", "https://brookshirebrothers.my.site.com/TeamMemberPortal/p2a0y2r5o1l2l09"),
                                    ("Tools",      "https://brookshirebrothers.my.site.com/TeamMemberPortal/e1m9p2l1o1y2e0e9-t2o0o2l5s"),
                                    ("Pharmacy",  "https://brookshirebrothers.my.site.com/TeamMemberPortal/p1h9a2r1m1acy"),
                                    ("Documents",  "https://brookshirebrothers.my.site.com/TeamMemberPortal/d1o9c2u1m1e9n2t1s"),
                                    ("News",  "https://brookshirebrothers.my.site.com/TeamMemberPortal/t1e9a2m1-m2e0m2b5er-n6e9w0s"),
                                    ("Help",     "https://brookshirebrothers.my.site.com/TeamMemberPortal/c1o9n2t1act/f1a9q2")
                                ]

                                // MARK: - Lifecycle
                                override func viewDidLoad() {
                                    super.viewDidLoad()

                                    view.backgroundColor = .systemBackground
                                    title = "BBros Team Portal"

                                    setupNavBackButton()
                                    setupNavLoadingIndicator()
                                    setupWebView()
                                    setupPullToRefresh()
                                    setupBottomMenu()
                                    setupOfflineOverlay()
                                    setupLoadingOverlay()
                                    layoutViews()
                                    startNetworkMonitor()

                                    load(urlString: menuItems.first?.url)
                                }

                                deinit {
                                    monitor.cancel()
                                }

                                // MARK: - Setup

                                private func setupWebView() {
                                    if let prefs = webView.configuration.defaultWebpagePreferences {
                                        prefs.allowsContentJavaScript = true
                                        prefs.preferredContentMode = .mobile
                                    }

                                    webView.navigationDelegate = self
                                    webView.uiDelegate = self
                                    webView.allowsBackForwardNavigationGestures = true
                                    webView.scrollView.contentInsetAdjustmentBehavior = .never

                                    webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
                                }

                                private func setupPullToRefresh() {
                                    refreshControl.addTarget(self, action: #selector(pulledToRefresh), for: .valueChanged)
                                    webView.scrollView.refreshControl = refreshControl
                                }

                                private func setupNavBackButton() {
                                    backButton = UIBarButtonItem(
                                        image: UIImage(systemName: "chevron.left"),
                                        style: .plain,
                                        target: self,
                                        action: #selector(backTapped)
                                    )
                                    navigationItem.leftBarButtonItem = backButton
                                    updateBackButtonState()
                                }

                                private func setupNavLoadingIndicator() {
                                    loadingIndicator.hidesWhenStopped = true
                                    navigationItem.rightBarButtonItem = UIBarButtonItem(customView: loadingIndicator)
                                }

                                private func setupBottomMenu() {
                                    menuScrollView.showsHorizontalScrollIndicator = false
                                    menuScrollView.alwaysBounceHorizontal = true
                                    menuScrollView.backgroundColor = menuColor

                                    menuStackView.axis = .horizontal
                                    menuStackView.alignment = .center
                                    menuStackView.distribution = .fill
                                    menuStackView.spacing = 20

                                    menuScrollView.addSubview(menuStackView)
                                    menuStackView.translatesAutoresizingMaskIntoConstraints = false

                                    NSLayoutConstraint.activate([
                                        menuStackView.centerXAnchor.constraint(equalTo: menuScrollView.centerXAnchor),
                                        menuStackView.topAnchor.constraint(equalTo: menuScrollView.topAnchor),
                                        menuStackView.bottomAnchor.constraint(equalTo: menuScrollView.bottomAnchor),
                                        menuStackView.leadingAnchor.constraint(greaterThanOrEqualTo: menuScrollView.leadingAnchor, constant: 12),
                                        menuStackView.trailingAnchor.constraint(lessThanOrEqualTo: menuScrollView.trailingAnchor, constant: -12),
                                        menuStackView.heightAnchor.constraint(equalTo: menuScrollView.heightAnchor)
                                    ])

                                    for (index, item) in menuItems.enumerated() {
                                        let button = UIButton(type: .system)
                                        button.setTitle(item.title, for: .normal)
                                        button.setTitleColor(.white, for: .normal)
                                        button.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
                                        button.backgroundColor = .clear
                                        button.contentEdgeInsets = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
                                        button.tag = index
                                        button.addTarget(self, action: #selector(menuTapped(_:)), for: .touchUpInside)
                                        menuStackView.addArrangedSubview(button)
                                    }
                                }

                                private func setupOfflineOverlay() {
                                    offlineOverlay.backgroundColor = .systemBackground
                                    offlineOverlay.isHidden = true

                                    offlineTitle.text = "You’re Offline"
                                    offlineTitle.font = .systemFont(ofSize: 24, weight: .bold)
                                    offlineTitle.textAlignment = .center

                                    offlineBody.text = "Please reconnect to Wi-Fi or cellular, then tap Retry."
                                    offlineBody.font = .systemFont(ofSize: 16, weight: .regular)
                                    offlineBody.textColor = .secondaryLabel
                                    offlineBody.numberOfLines = 0
                                    offlineBody.textAlignment = .center

                                    offlineButton.setTitle("Retry", for: .normal)
                                    offlineButton.setTitleColor(.white, for: .normal)
                                    offlineButton.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
                                    offlineButton.backgroundColor = menuColor
                                    offlineButton.layer.cornerRadius = 12
                                    offlineButton.contentEdgeInsets = UIEdgeInsets(top: 12, left: 24, bottom: 12, right: 24)
                                    offlineButton.addTarget(self, action: #selector(retryTapped), for: .touchUpInside)

                                    let stack = UIStackView(arrangedSubviews: [offlineTitle, offlineBody, offlineButton])
                                    stack.axis = .vertical
                                    stack.alignment = .center
                                    stack.spacing = 14

                                    offlineOverlay.addSubview(stack)
                                    stack.translatesAutoresizingMaskIntoConstraints = false

                                    NSLayoutConstraint.activate([
                                        stack.centerXAnchor.constraint(equalTo: offlineOverlay.centerXAnchor),
                                        stack.centerYAnchor.constraint(equalTo: offlineOverlay.centerYAnchor),
                                        stack.leadingAnchor.constraint(greaterThanOrEqualTo: offlineOverlay.leadingAnchor, constant: 24),
                                        stack.trailingAnchor.constraint(lessThanOrEqualTo: offlineOverlay.trailingAnchor, constant: -24),
                                        offlineButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 140)
                                    ])
                                }

                                private func setupLoadingOverlay() {
                                    loadingOverlay.backgroundColor = .white
                                    loadingOverlay.isHidden = false

                                    loadingLogoView.image = UIImage(named: "BBrosBLogo")
                                    loadingLogoView.contentMode = .scaleAspectFit

                                    loadingSpinner.color = menuColor
                                    loadingSpinner.hidesWhenStopped = true

                                    loadingOverlay.addSubview(loadingLogoView)
                                    loadingOverlay.addSubview(loadingSpinner)

                                    loadingLogoView.translatesAutoresizingMaskIntoConstraints = false
                                    loadingSpinner.translatesAutoresizingMaskIntoConstraints = false

                                    NSLayoutConstraint.activate([
                                        loadingLogoView.centerXAnchor.constraint(equalTo: loadingOverlay.centerXAnchor),
                                        loadingLogoView.centerYAnchor.constraint(equalTo: loadingOverlay.centerYAnchor, constant: -20),
                                        loadingLogoView.widthAnchor.constraint(equalToConstant: 140),
                                        loadingLogoView.heightAnchor.constraint(equalToConstant: 140),

                                        loadingSpinner.centerXAnchor.constraint(equalTo: loadingOverlay.centerXAnchor),
                                        loadingSpinner.topAnchor.constraint(equalTo: loadingLogoView.bottomAnchor, constant: 20)
                                    ])
                                }

                                private func layoutViews() {
                                    view.addSubview(webView)
                                    view.addSubview(menuScrollView)
                                    view.addSubview(offlineOverlay)
                                    view.addSubview(loadingOverlay)

                                    webView.translatesAutoresizingMaskIntoConstraints = false
                                    menuScrollView.translatesAutoresizingMaskIntoConstraints = false
                                    offlineOverlay.translatesAutoresizingMaskIntoConstraints = false
                                    loadingOverlay.translatesAutoresizingMaskIntoConstraints = false

                                    NSLayoutConstraint.activate([
                                        menuScrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                                        menuScrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                                        menuScrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
                                        menuScrollView.heightAnchor.constraint(equalToConstant: 56),

                                        webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
                                        webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                                        webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                                        webView.bottomAnchor.constraint(equalTo: menuScrollView.topAnchor),

                                        offlineOverlay.topAnchor.constraint(equalTo: webView.topAnchor),
                                        offlineOverlay.leadingAnchor.constraint(equalTo: webView.leadingAnchor),
                                        offlineOverlay.trailingAnchor.constraint(equalTo: webView.trailingAnchor),
                                        offlineOverlay.bottomAnchor.constraint(equalTo: webView.bottomAnchor),

                                        loadingOverlay.topAnchor.constraint(equalTo: webView.topAnchor),
                                        loadingOverlay.leadingAnchor.constraint(equalTo: webView.leadingAnchor),
                                        loadingOverlay.trailingAnchor.constraint(equalTo: webView.trailingAnchor),
                                        loadingOverlay.bottomAnchor.constraint(equalTo: webView.bottomAnchor)
                                    ])
                                }

                                // MARK: - Network

                                private func startNetworkMonitor() {
                                    monitor.pathUpdateHandler = { [weak self] path in
                                        guard let self else { return }

                                        let onlineNow = path.status == .satisfied

                                        DispatchQueue.main.async {
                                            self.isOnline = onlineNow
                                            self.offlineOverlay.isHidden = onlineNow

                                            if onlineNow, self.refreshControl.isRefreshing {
                                                self.refreshControl.endRefreshing()
                                            }
                                        }
                                    }
                                    monitor.start(queue: monitorQueue)
                                }

                                // MARK: - Actions

                                @objc private func pulledToRefresh() {
                                    guard isOnline else {
                                        refreshControl.endRefreshing()
                                        offlineOverlay.isHidden = false
                                        return
                                    }

                                    webView.reload()
                                }

                                @objc private func retryTapped() {
                                    guard isOnline else { return }

                                    offlineOverlay.isHidden = true

                                    if let currentURL = webView.url?.absoluteString {
                                        load(urlString: currentURL)
                                    } else {
                                        load(urlString: menuItems.first?.url)
                                    }
                                }

                                @objc private func backTapped() {
                                    if webView.canGoBack {
                                        webView.goBack()
                                    }
                                }

                                @objc private func menuTapped(_ sender: UIButton) {
                                    let item = menuItems[sender.tag]
                                    load(urlString: item.url)
                                }

                                private func load(urlString: String?) {
                                    guard let s = urlString, let url = URL(string: s) else { return }
                                    webView.load(URLRequest(url: url))
                                }

                                private func updateBackButtonState() {
                                    backButton.isEnabled = webView.canGoBack
                                }

                                // MARK: - WKNavigationDelegate

                                func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
                                    loadingIndicator.startAnimating()
                                    loadingOverlay.isHidden = false
                                    loadingSpinner.startAnimating()
                                    updateBackButtonState()
                                }

                                func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
                                    loadingIndicator.stopAnimating()
                                    updateBackButtonState()

                                    if refreshControl.isRefreshing {
                                        refreshControl.endRefreshing()
                                    }

                                    loadingSpinner.stopAnimating()

                                    UIView.animate(withDuration: 0.25) {
                                        self.loadingOverlay.alpha = 0
                                    } completion: { _ in
                                        self.loadingOverlay.isHidden = true
                                        self.loadingOverlay.alpha = 1
                                    }
                                }

                                func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
                                    loadingIndicator.stopAnimating()
                                    updateBackButtonState()

                                    if refreshControl.isRefreshing {
                                        refreshControl.endRefreshing()
                                    }

                                    loadingSpinner.stopAnimating()
                                    loadingOverlay.isHidden = true
                                    loadingOverlay.alpha = 1

                                    print("Navigation failed: \(error.localizedDescription)")
                                }

                                func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
                                    loadingIndicator.stopAnimating()
                                    updateBackButtonState()

                                    if refreshControl.isRefreshing {
                                        refreshControl.endRefreshing()
                                    }

                                    loadingSpinner.stopAnimating()
                                    loadingOverlay.isHidden = true
                                    loadingOverlay.alpha = 1

                                    print("Provisional navigation failed: \(error.localizedDescription)")
                                }

                                // MARK: - WKUIDelegate
                                // Forces popups / target=_blank links into the same webview
                                func webView(_ webView: WKWebView,
                                             createWebViewWith configuration: WKWebViewConfiguration,
                                             for navigationAction: WKNavigationAction,
                                             windowFeatures: WKWindowFeatures) -> WKWebView? {

                                    if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
                                        webView.load(URLRequest(url: url))
                                    }
                                    return nil
                                }
                            }

                            // MARK: - Hex Color Helper
                            extension UIColor {
                                convenience init(hex: String) {
                                    var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
                                    hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")

                                    var rgb: UInt64 = 0
                                    Scanner(string: hexSanitized).scanHexInt64(&rgb)

                                    let r = CGFloat((rgb & 0xFF0000) >> 16) / 255.0
                                    let g = CGFloat((rgb & 0x00FF00) >> 8) / 255.0
                                    let b = CGFloat(rgb & 0x0000FF) / 255.0

                                    self.init(red: r, green: g, blue: b, alpha: 1.0)
                                }
                            }
