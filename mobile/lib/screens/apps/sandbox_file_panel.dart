// ABOUTME: Dart side of the native open-panel hook that routes a sandboxed
// ABOUTME: WKWebView's file inputs (iOS, macOS) through the stripping picker.

import 'package:flutter/services.dart';
import 'package:openvine/screens/apps/sandbox_image_selection.dart';
import 'package:unified_logger/unified_logger.dart';

/// How the native side handles a sandboxed web view's file inputs.
enum SandboxFilePanelMode {
  /// The open panel is routed through [SandboxFilePanel.selectFiles]
  /// (iOS 18.4+ and macOS).
  picker,

  /// iOS before 18.4 has no open-panel hook, so WebKit's own panel would
  /// run. The sandbox must not load its page.
  unsupported,

  /// Nothing was installed. The sandbox must not load its page.
  unavailable,
}

/// Answers a [SandboxOpenPanelRequest] with the paths of the files to hand to
/// the page.
typedef SandboxFileSelector = Future<List<String>> Function(
  SandboxOpenPanelRequest request,
);

/// Routes the file inputs of one sandboxed `WKWebView` through
/// [selectFiles] instead of WebKit's own panel, which hands the page the
/// original photo with its GPS and device metadata (#9074).
///
/// [attach] asks the native side to wrap the web view's `WKUIDelegate`; it
/// then calls `openPanel` on this web view's own channel whenever the page
/// activates a file input.
class SandboxFilePanel {
  /// Creates a panel for the web view identified by [webViewId].
  SandboxFilePanel({
    required this.webViewId,
    required SandboxFileSelector selectFiles,
  }) : _selectFiles = selectFiles,
       _panelChannel = MethodChannel('$channelName/$webViewId');

  /// The channel that installs and removes the native hook. Each web view's
  /// `openPanel` calls arrive on `'$channelName/<webViewId>'`.
  static const channelName = 'co.openvine/nostr_sandbox_file_panel';

  static const MethodChannel _channel = MethodChannel(channelName);

  /// The `webview_flutter` identifier of the sandboxed `WKWebView`.
  final int webViewId;

  final SandboxFileSelector _selectFiles;
  final MethodChannel _panelChannel;

  /// Installs the native hook. Call before the page loads.
  Future<SandboxFilePanelMode> attach() async {
    _panelChannel.setMethodCallHandler(_handlePanelCall);
    try {
      final mode = await _channel.invokeMethod<String>('attach', {
        'webViewId': webViewId,
      });
      return switch (mode) {
        'picker' => SandboxFilePanelMode.picker,
        'unsupported' => SandboxFilePanelMode.unsupported,
        _ => SandboxFilePanelMode.unavailable,
      };
    } on PlatformException catch (error, stackTrace) {
      _logUnavailable(error, stackTrace);
      return SandboxFilePanelMode.unavailable;
    } on MissingPluginException catch (error, stackTrace) {
      _logUnavailable(error, stackTrace);
      return SandboxFilePanelMode.unavailable;
    }
  }

  /// Stops answering the web view's open panel and removes the native hook.
  Future<void> detach() async {
    _panelChannel.setMethodCallHandler(null);
    try {
      await _channel.invokeMethod<void>('detach', {'webViewId': webViewId});
    } on PlatformException catch (error, stackTrace) {
      _logDetachFailure(error, stackTrace);
    } on MissingPluginException catch (error, stackTrace) {
      _logDetachFailure(error, stackTrace);
    }
  }

  Future<Object?> _handlePanelCall(MethodCall call) async {
    if (call.method != 'openPanel') {
      throw MissingPluginException('No handler for ${call.method}');
    }
    return _selectFiles(SandboxOpenPanelRequest.fromArguments(call.arguments));
  }

  void _logUnavailable(Object error, StackTrace stackTrace) {
    Log.warning(
      'Sandbox file panel hook unavailable for web view $webViewId',
      name: 'SandboxFilePanel',
      category: LogCategory.ui,
      error: error,
      stackTrace: stackTrace,
    );
  }

  void _logDetachFailure(Object error, StackTrace stackTrace) {
    Log.warning(
      'Sandbox file panel detach failed for web view $webViewId',
      name: 'SandboxFilePanel',
      category: LogCategory.ui,
      error: error,
      stackTrace: stackTrace,
    );
  }
}
