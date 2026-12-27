// ABOUTME: Adapts the app's HTTPS OAuth session to the hosted Keycast chooser.
// ABOUTME: The repository checks the authorization state before exchanging a code.

import 'package:openvine/features/oauth/app_oauth_callback.dart';
import 'package:openvine/repositories/hosted_sign_in_repository.dart';

/// One native browser session. A closed owner ignores any late callback.
class NativeSignInWindow implements SignInWindow {
  NativeSignInWindow({Future<Uri?> Function(Uri)? launch})
    : _launch = launch ?? launchAppOAuth;

  final Future<Uri?> Function(Uri) _launch;
  bool _closed = false;

  @override
  Future<Uri?> authorize(Uri url) async {
    if (_closed) return null;
    final uri = await _launch(url);
    return _closed ? null : uri;
  }

  @override
  void close() => _closed = true;
}

/// Opens the system authentication session when authorization starts.
SignInWindow openSignInWindow() => NativeSignInWindow();
