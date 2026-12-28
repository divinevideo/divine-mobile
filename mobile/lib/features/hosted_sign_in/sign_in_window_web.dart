// ABOUTME: Opens the Keycast chooser from a user gesture and receives the
// ABOUTME: same-origin reply from web/callback.html in that exact window.

import 'dart:async';
import 'dart:js_interop';

import 'package:openvine/repositories/hosted_sign_in_repository.dart';
import 'package:web/web.dart' as web;

SignInWindow openSignInWindow() {
  final popup = web.window.open(
    'about:blank',
    '_blank',
    'popup,width=520,height=720',
  );
  if (popup == null) throw StateError('Sign-in popup blocked');
  return _BrowserSignInWindow(popup);
}

class _BrowserSignInWindow implements SignInWindow {
  _BrowserSignInWindow(this._popup);

  final web.Window _popup;
  final _result = Completer<Uri?>();

  @override
  Future<Uri?> authorize(Uri url) async {
    if (_popup.closed) return null;
    final messages = web.window.onMessage.listen((event) {
      if (event.origin != web.window.location.origin ||
          event.source != _popup ||
          _result.isCompleted) {
        return;
      }
      final data = event.data;
      if (data != null && data.isA<JSString>()) {
        final reply = Uri.tryParse((data as JSString).toDart);
        if (reply == null) {
          _result.completeError(
            const FormatException('Invalid sign-in response'),
          );
        } else {
          _result.complete(reply);
        }
      }
    });
    // Closing a cross-origin window sends no event to its opener.
    final checkClosed = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (_popup.closed && !_result.isCompleted) _result.complete(null);
    });
    try {
      _popup.location.replace(url.toString());
      return await _result.future.timeout(const Duration(minutes: 10));
    } finally {
      checkClosed.cancel();
      await messages.cancel();
      close();
    }
  }

  @override
  void close() {
    if (!_result.isCompleted) _result.complete(null);
    if (!_popup.closed) _popup.close();
  }
}
