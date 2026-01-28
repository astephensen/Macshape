//
//  WebView.swift
//  Macshape
//

import Combine
import SwiftUI
import UserNotifications
import WebKit

// MARK: - View Model

class WebViewModel: ObservableObject {
  @Published var canGoBack = false
  @Published var canGoForward = false
  @Published var title: String = ""

  private var titleObservation: NSKeyValueObservation?

  weak var webView: WKWebView? {
    didSet {
      titleObservation = webView?.observe(\.title, options: [.new]) { [weak self] webView, _ in
        DispatchQueue.main.async {
          self?.title = webView.title ?? ""
        }
      }
    }
  }

  func goBack() { webView?.goBack() }
  func goForward() { webView?.goForward() }
  func reload() { webView?.reload() }
}

// MARK: - WebView

struct WebView: NSViewRepresentable {
  let url: URL
  @ObservedObject var viewModel: WebViewModel

  func makeCoordinator() -> WebViewCoordinator {
    WebViewCoordinator(viewModel)
  }

  func makeNSView(context: Context) -> WKWebView {
    let config = WKWebViewConfiguration()
    config.preferences.isElementFullscreenEnabled = true
    config.websiteDataStore = .default()

    let webView = ClickThroughWebView(frame: .zero, configuration: config)
    webView.navigationDelegate = context.coordinator
    webView.uiDelegate = context.coordinator
    webView.allowsBackForwardNavigationGestures = true
    webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"

    viewModel.webView = webView
    webView.load(URLRequest(url: url))

    return webView
  }

  func updateNSView(_ webView: WKWebView, context: Context) {
    if viewModel.webView !== webView {
      viewModel.webView = webView
    }
  }
}

// MARK: - Click-Through WebView

/// Custom WKWebView that accepts first mouse clicks without requiring window activation
class ClickThroughWebView: WKWebView {
  private var isSimulatingRightClick = false

  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

  override func mouseDown(with event: NSEvent) {
    if shouldSimulateRightClick(for: event) {
      isSimulatingRightClick = true
      if let rightEvent = event.asRightMouseEvent(type: .rightMouseDown) {
        super.rightMouseDown(with: rightEvent)
      }
    } else {
      isSimulatingRightClick = false
      super.mouseDown(with: event)
    }
  }

  override func mouseDragged(with event: NSEvent) {
    if isSimulatingRightClick {
      if let rightEvent = event.asRightMouseEvent(type: .rightMouseDragged) {
        super.rightMouseDragged(with: rightEvent)
      }
    } else {
      super.mouseDragged(with: event)
    }
  }

  override func mouseUp(with event: NSEvent) {
    if isSimulatingRightClick {
      if let rightEvent = event.asRightMouseEvent(type: .rightMouseUp) {
        super.rightMouseUp(with: rightEvent)
      }
      isSimulatingRightClick = false
    } else {
      super.mouseUp(with: event)
    }
  }

  private func shouldSimulateRightClick(for event: NSEvent) -> Bool {
    UserDefaults.standard.bool(forKey: "commandClickAsRightClick") &&
      event.modifierFlags.contains(.command)
  }
}

private extension NSEvent {
  func asRightMouseEvent(type: NSEvent.EventType) -> NSEvent? {
    NSEvent.mouseEvent(
      with: type,
      location: locationInWindow,
      modifierFlags: modifierFlags.subtracting(.command),
      timestamp: timestamp,
      windowNumber: windowNumber,
      context: nil,
      eventNumber: eventNumber,
      clickCount: clickCount,
      pressure: pressure
    )
  }
}

// MARK: - Coordinator

class WebViewCoordinator: NSObject {
  fileprivate let viewModel: WebViewModel
  fileprivate let downloadDelegate = DownloadDelegate()
  fileprivate var hasAttemptedAutoLogin = false

  init(_ viewModel: WebViewModel) {
    self.viewModel = viewModel
  }
}

// MARK: - WKNavigationDelegate

extension WebViewCoordinator: WKNavigationDelegate {
  func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
    updateNavigationState(webView)
    hasAttemptedAutoLogin = false
  }

  func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
    updateNavigationState(webView)
  }

  func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
    updateNavigationState(webView)
    injectCustomStyles(webView)

    if let url = webView.url, url.absoluteString.contains("cad.onshape.com/signin") {
      attemptAutoLogin(webView)
    }
  }

  func webView(
    _ webView: WKWebView,
    decidePolicyFor navigationResponse: WKNavigationResponse,
    decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void
  ) {
    decisionHandler(navigationResponse.canShowMIMEType ? .allow : .download)
  }

  func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
    download.delegate = downloadDelegate
  }

  func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
    download.delegate = downloadDelegate
  }

  private func updateNavigationState(_ webView: WKWebView) {
    viewModel.canGoBack = webView.canGoBack
    viewModel.canGoForward = webView.canGoForward
  }

  private func injectCustomStyles(_ webView: WKWebView) {
    webView.evaluateJavaScript(Scripts.injectStyles, completionHandler: nil)
  }
}

// MARK: - WKUIDelegate

extension WebViewCoordinator: WKUIDelegate {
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

  func webView(
    _ webView: WKWebView,
    runJavaScriptAlertPanelWithMessage message: String,
    initiatedByFrame frame: WKFrameInfo,
    completionHandler: @escaping () -> Void
  ) {
    let alert = NSAlert()
    alert.messageText = message
    alert.addButton(withTitle: "OK")
    alert.runModal()
    completionHandler()
  }

  func webView(
    _ webView: WKWebView,
    runJavaScriptConfirmPanelWithMessage message: String,
    initiatedByFrame frame: WKFrameInfo,
    completionHandler: @escaping (Bool) -> Void
  ) {
    let alert = NSAlert()
    alert.messageText = message
    alert.addButton(withTitle: "OK")
    alert.addButton(withTitle: "Cancel")
    let response = alert.runModal()
    completionHandler(response == .alertFirstButtonReturn)
  }

  func webView(
    _ webView: WKWebView,
    runJavaScriptTextInputPanelWithPrompt prompt: String,
    defaultText: String?,
    initiatedByFrame frame: WKFrameInfo,
    completionHandler: @escaping (String?) -> Void
  ) {
    let alert = NSAlert()
    alert.messageText = prompt
    alert.addButton(withTitle: "OK")
    alert.addButton(withTitle: "Cancel")

    let textField = NSTextField(frame: NSRect(x: 0, y: 0, width: 200, height: 24))
    textField.stringValue = defaultText ?? ""
    alert.accessoryView = textField

    let response = alert.runModal()
    completionHandler(response == .alertFirstButtonReturn ? textField.stringValue : nil)
  }
}

// MARK: - Auto-Login

private extension WebViewCoordinator {
  func attemptAutoLogin(_ webView: WKWebView) {
    guard UserDefaults.standard.bool(forKey: "autoLoginEnabled"),
          let email = UserDefaults.standard.string(forKey: "onshapeEmail"), !email.isEmpty,
          let password = KeychainHelper.retrieve(for: "onshapePassword"), !password.isEmpty,
          !hasAttemptedAutoLogin else { return }

    hasAttemptedAutoLogin = true

    let escapedEmail = Scripts.escapeForJS(email)
    let escapedPassword = Scripts.escapeForJS(password)

    fillEmail(webView, email: escapedEmail, password: escapedPassword)
  }

  func fillEmail(_ webView: WKWebView, email: String, password: String, attempt: Int = 0) {
    let script = Scripts.fillField(
      selector: "input[name=\"username\"]",
      value: email,
      buttonSelector: ".continue-button"
    )

    webView.evaluateJavaScript(script) { [weak self] result, _ in
      guard let self else { return }

      if (result as? String) == "filled" {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
          self.fillPassword(webView, password: password)
        }
      } else if attempt < 10 {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
          self.fillEmail(webView, email: email, password: password, attempt: attempt + 1)
        }
      }
    }
  }

  func fillPassword(_ webView: WKWebView, password: String, attempt: Int = 0) {
    let script = Scripts.fillField(
      selector: "input[name=\"password\"]",
      value: password,
      buttonSelector: ".os-signin-button"
    )

    webView.evaluateJavaScript(script) { [weak self] result, _ in
      if (result as? String) != "filled", attempt < 10 {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
          self?.fillPassword(webView, password: password, attempt: attempt + 1)
        }
      }
    }
  }
}

// MARK: - Download Delegate

class DownloadDelegate: NSObject {
  fileprivate var downloadLocation: URL?
  fileprivate var wasAutomaticDownload = false

  override init() {
    super.init()
    UNUserNotificationCenter.current().delegate = self
  }
}

// MARK: - UNUserNotificationCenterDelegate

extension DownloadDelegate: UNUserNotificationCenterDelegate {
  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    completionHandler([.banner, .sound])
  }
}

// MARK: - WKDownloadDelegate

extension DownloadDelegate: WKDownloadDelegate {
  func download(
    _ download: WKDownload,
    decideDestinationUsing response: URLResponse,
    suggestedFilename: String,
    completionHandler: @escaping (URL?) -> Void
  ) {
    let defaults = UserDefaults.standard

    if defaults.bool(forKey: "automaticDownloads") {
      wasAutomaticDownload = true
      let folderURL = downloadFolderURL(from: defaults)
      let destinationURL = folderURL.appendingPathComponent(suggestedFilename)

      try? FileManager.default.removeItem(at: destinationURL)
      downloadLocation = destinationURL
      completionHandler(destinationURL)
    } else {
      wasAutomaticDownload = false
      showSavePanel(suggestedFilename: suggestedFilename, completionHandler: completionHandler)
    }
  }

  func downloadDidFinish(_ download: WKDownload) {
    guard let url = downloadLocation else { return }

    if wasAutomaticDownload {
      showDownloadNotification(for: url)
    } else {
      NSWorkspace.shared.activateFileViewerSelecting([url])
    }
  }

  func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
    DispatchQueue.main.async {
      let alert = NSAlert()
      alert.messageText = "Download Failed"
      alert.informativeText = error.localizedDescription
      alert.alertStyle = .warning
      alert.addButton(withTitle: "OK")
      alert.runModal()
    }
  }
}

// MARK: - Download Helpers

private extension DownloadDelegate {
  func downloadFolderURL(from defaults: UserDefaults) -> URL {
    if let path = defaults.string(forKey: "downloadFolderPath"), !path.isEmpty {
      return URL(fileURLWithPath: path)
    }
    return FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first!
  }

  func showSavePanel(suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
    let panel = NSSavePanel()
    panel.nameFieldStringValue = suggestedFilename
    panel.canCreateDirectories = true
    panel.directoryURL = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first

    let result = panel.runModal()
    if result == .OK, let url = panel.url {
      try? FileManager.default.removeItem(at: url)
      downloadLocation = url
      completionHandler(url)
    } else {
      completionHandler(nil)
    }
  }

  func showDownloadNotification(for url: URL) {
    let center = UNUserNotificationCenter.current()

    center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
      guard granted else { return }

      let folderPath = (url.deletingLastPathComponent().path as NSString).abbreviatingWithTildeInPath

      let content = UNMutableNotificationContent()
      content.title = "Download Complete"
      content.body = "\(url.lastPathComponent) has been downloaded to \(folderPath)"
      content.sound = .default

      let request = UNNotificationRequest(
        identifier: UUID().uuidString,
        content: content,
        trigger: nil
      )

      center.add(request)
    }
  }
}
