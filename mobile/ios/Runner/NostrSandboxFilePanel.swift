#if os(iOS)
  import Flutter
#elseif os(macOS)
  import FlutterMacOS
#endif
import WebKit
import webview_flutter_wkwebview

/// Routes a sandboxed app's file inputs through Dart, which hands the page
/// only images stripped of GPS and device metadata (#9074).
///
/// Without an open-panel delegate, WebKit on iOS runs Safari's file panel and
/// passes the page the original photo, metadata included; on macOS it treats
/// every file input as cancelled. `webview_flutter_wkwebview` exposes no hook,
/// so `attach` wraps the plugin's own `WKUIDelegate` in a
/// `NostrSandboxFilePanelDelegate`. iOS before 18.4 has no open-panel
/// callback in the public API, so the sandbox suppresses ordinary file-input
/// activation with a document-start script on those versions.
///
/// Shared with the macOS Runner, which compiles this file from here.
final class NostrSandboxFilePanelPlugin: NSObject {
  /// Installs (`attach`) and removes (`detach`) the hook. Each web view's
  /// `openPanel` calls go to Dart on `"\(channelName)/<webViewId>"`.
  static let channelName = "co.openvine/nostr_sandbox_file_panel"

  typealias FileRequester = (
    _ webViewId: Int64,
    _ allowsMultipleSelection: Bool,
    _ allowsDirectories: Bool,
    _ completion: @escaping ([URL]?) -> Void
  ) -> Void

  /// Suppresses clicks and picker calls for ordinary file inputs on systems
  /// without the open-panel callback. WebKit still owns the picker on those
  /// systems.
  static let refuseFileInputsScript = """
    (function () {
      if (window.__divineFileInputsRefused) { return; }
      Object.defineProperty(window, '__divineFileInputsRefused', { value: true });
      var proto = HTMLInputElement.prototype;
      function isFileInput(element) {
        return element instanceof HTMLInputElement &&
          String(element.type).toLowerCase() === 'file';
      }
      function fileInputFor(target) {
        if (isFileInput(target)) { return target; }
        var label = target && target.closest ? target.closest('label') : null;
        return label && isFileInput(label.control) ? label.control : null;
      }
      window.addEventListener('click', function (event) {
        if (fileInputFor(event.target)) {
          event.preventDefault();
          event.stopImmediatePropagation();
        }
      }, true);
      var click = proto.click;
      proto.click = function () {
        if (isFileInput(this)) { return; }
        return click.apply(this, arguments);
      };
      var showPicker = proto.showPicker;
      if (showPicker) {
        proto.showPicker = function () {
          if (isFileInput(this)) {
            throw new DOMException(
              'File inputs are unavailable in this app', 'NotAllowedError');
          }
          return showPicker.apply(this, arguments);
        };
      }
    })();
    """

  /// Whether this OS calls `webView(_:runOpenPanelWith:...)`: iOS 18.4 and
  /// later, and every supported macOS.
  static var systemHasOpenPanelHook: Bool {
    if #available(iOS 18.4, *) {
      return true
    }
    return false
  }

  private let resolveWebView: (Int64) -> WKWebView?
  private let requestFiles: FileRequester
  private let openPanelHookAvailable: Bool
  private var delegates: [Int64: NostrSandboxFilePanelDelegate] = [:]

  init(
    resolveWebView: @escaping (Int64) -> WKWebView?,
    requestFiles: @escaping FileRequester,
    openPanelHookAvailable: Bool = NostrSandboxFilePanelPlugin.systemHasOpenPanelHook
  ) {
    self.resolveWebView = resolveWebView
    self.requestFiles = requestFiles
    self.openPanelHookAvailable = openPanelHookAvailable
  }

  /// Registers the channel. Call after the generated plugins are registered,
  /// so `FWFWebViewFlutterWKWebViewExternalAPI` can find the web views.
  static func setup(
    messenger: FlutterBinaryMessenger,
    pluginRegistry: FlutterPluginRegistry
  ) {
    let plugin = NostrSandboxFilePanelPlugin(
      resolveWebView: { [weak pluginRegistry] webViewId in
        guard let pluginRegistry else { return nil }
        return FWFWebViewFlutterWKWebViewExternalAPI.webView(
          forIdentifier: webViewId,
          withPluginRegistry: pluginRegistry
        )
      },
      requestFiles: { webViewId, allowsMultipleSelection, allowsDirectories, completion in
        FlutterMethodChannel(
          name: "\(channelName)/\(webViewId)",
          binaryMessenger: messenger
        ).invokeMethod(
          "openPanel",
          arguments: [
            "allowsMultipleSelection": allowsMultipleSelection,
            "allowsDirectories": allowsDirectories,
          ]
        ) { result in
          // A FlutterError, a missing handler or an empty list all mean
          // Cancel: the page gets no file rather than an unstripped one.
          guard let paths = result as? [String], !paths.isEmpty else {
            completion(nil)
            return
          }
          completion(paths.map { URL(fileURLWithPath: $0) })
        }
      }
    )
    FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        plugin.handle(call, result: result)
      }
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard
      let args = call.arguments as? [String: Any],
      let webViewId = args["webViewId"] as? Int64
    else {
      result(FlutterError(
        code: "INVALID_ARGUMENT",
        message: "webViewId (Int64) required",
        details: nil
      ))
      return
    }

    switch call.method {
    case "attach":
      guard let mode = attach(webViewId: webViewId) else {
        result(FlutterError(
          code: "WEBVIEW_NOT_FOUND",
          message: "No WKWebView found for identifier \(webViewId)",
          details: nil
        ))
        return
      }
      result(mode)
    case "detach":
      detach(webViewId: webViewId)
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Takes over the web view's file inputs. Returns `"picker"` when its open
  /// panel now asks Dart for files, `"refused"` when the document-start
  /// fallback was installed, and `nil` when there is no such web view.
  func attach(webViewId: Int64) -> String? {
    guard let webView = resolveWebView(webViewId) else { return nil }

    guard openPanelHookAvailable else {
      webView.configuration.userContentController.addUserScript(
        WKUserScript(
          source: Self.refuseFileInputsScript,
          injectionTime: .atDocumentStart,
          forMainFrameOnly: false
        )
      )
      return "refused"
    }

    if delegates[webViewId] == nil {
      let requestFiles = self.requestFiles
      let delegate = NostrSandboxFilePanelDelegate(forwardingTo: webView.uiDelegate) {
        allowsMultipleSelection, allowsDirectories, completion in
        requestFiles(webViewId, allowsMultipleSelection, allowsDirectories, completion)
      }
      delegates[webViewId] = delegate
      webView.uiDelegate = delegate
    }
    return "picker"
  }

  /// Gives the web view its own delegate back. The refusal script, where one
  /// was installed, stays until the web view is torn down.
  func detach(webViewId: Int64) {
    guard let delegate = delegates.removeValue(forKey: webViewId) else { return }
    // The web view may already be gone by the time Dart tears down.
    guard let webView = resolveWebView(webViewId), webView.uiDelegate === delegate
    else { return }
    webView.uiDelegate = delegate.wrapped
  }
}

/// Answers WebKit's open panel by asking for files, and forwards every other
/// `WKUIDelegate` callback (JavaScript dialogs, new windows, media
/// permissions) to the delegate it wraps.
final class NostrSandboxFilePanelDelegate: NSObject, WKUIDelegate {
  typealias Request = (
    _ allowsMultipleSelection: Bool,
    _ allowsDirectories: Bool,
    _ completion: @escaping ([URL]?) -> Void
  ) -> Void

  /// webview_flutter's own delegate, which its instance manager keeps alive.
  private(set) weak var wrapped: WKUIDelegate?
  private let request: Request

  init(forwardingTo wrapped: WKUIDelegate?, request: @escaping Request) {
    self.wrapped = wrapped
    self.request = request
  }

  override func responds(to aSelector: Selector!) -> Bool {
    super.responds(to: aSelector) || (wrapped?.responds(to: aSelector) ?? false)
  }

  override func forwardingTarget(for aSelector: Selector!) -> Any? {
    super.responds(to: aSelector) ? nil : wrapped
  }

  @available(iOS 18.4, *)
  func webView(
    _ webView: WKWebView,
    runOpenPanelWith parameters: WKOpenPanelParameters,
    initiatedByFrame frame: WKFrameInfo,
    completionHandler: @escaping ([URL]?) -> Void
  ) {
    openPanel(
      allowsMultipleSelection: parameters.allowsMultipleSelection,
      allowsDirectories: parameters.allowsDirectories,
      completion: completionHandler
    )
  }

  /// Asks for files and answers WebKit exactly once, as it requires.
  func openPanel(
    allowsMultipleSelection: Bool,
    allowsDirectories: Bool,
    completion: @escaping ([URL]?) -> Void
  ) {
    var answered = false
    request(allowsMultipleSelection, allowsDirectories) { urls in
      guard !answered else { return }
      answered = true
      completion(urls)
    }
  }
}
