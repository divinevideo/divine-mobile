// ABOUTME: Drives the browser's Keycast provider chooser with a one-use PKCE
// ABOUTME: verifier. Only AuthService may persist the resulting session.

import 'package:keycast_flutter/keycast_flutter.dart';

/// One browser window, owned by the screen that opened it.
abstract interface class SignInWindow {
  /// Returns null when the person closes the window.
  Future<Uri?> authorize(Uri url);
  void close();
}

/// Keycast hosts both provider SDKs on its own origin. The Flutter web app
/// receives only an authorization code, never the provider's credentials.
class HostedSignInRepository {
  const HostedSignInRepository({
    required KeycastOAuth client,
    required SignInWindow Function() openWindow,
  }) : _client = client,
       _openWindow = openWindow;

  final KeycastOAuth _client;
  final SignInWindow Function() _openWindow;

  /// Open synchronously from the tap, before even the first storage read.
  SignInWindow openWindow() => _openWindow();

  Future<KeycastSession?> signIn(
    SignInWindow window, {
    required void Function() ensureCurrent,
  }) async {
    final state = Pkce.generateVerifier();
    final (url, verifier) = await _client.getAuthorizationUrl(
      defaultRegister: false,
      // Always let the person choose, even on a shared browser.
      prompt: 'login',
    );
    final authorization = Uri.parse(url);
    ensureCurrent();
    final callback = await window.authorize(
      authorization.replace(
        queryParameters: {...authorization.queryParameters, 'state': state},
      ),
    );
    if (callback == null) return null;
    ensureCurrent();
    final params = callback.queryParametersAll;
    final redirect = Uri.parse(_client.config.redirectUri);
    if (callback.origin != redirect.origin ||
        callback.path != redirect.path ||
        callback.hasFragment ||
        params['state']?.length != 1 ||
        params['state']!.single != state ||
        params.containsKey('error') ||
        params['code']?.length != 1 ||
        params['code']!.single.isEmpty) {
      throw const FormatException('Invalid sign-in response');
    }
    final tokens = await _client.exchangeCode(
      code: params['code']!.single,
      verifier: verifier,
      persistSession: false,
    );
    return KeycastSession.fromTokenResponse(tokens);
  }
}
