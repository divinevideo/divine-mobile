// ABOUTME: Riverpod wiring for Google and Apple sign-in: the token
// ABOUTME: service and the repository that trades its token for a session.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:openvine/features/hosted_sign_in/sign_in_window_stub.dart'
    if (dart.library.io) 'package:openvine/features/hosted_sign_in/sign_in_window_native.dart'
    if (dart.library.js_interop) 'package:openvine/features/hosted_sign_in/sign_in_window_web.dart';
import 'package:openvine/features/oauth/app_oauth_callback.dart';
import 'package:openvine/features/oauth/app_oauth_support.dart';
import 'package:openvine/providers/app_version_provider.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/repositories/hosted_sign_in_repository.dart';
import 'package:openvine/repositories/social_sign_in_repository.dart';
import 'package:openvine/services/social_identity_service.dart';

/// Google and Apple sign-in.
///
/// Watches nothing, so it is built once per app: the Google plugin may only
/// be initialized once per process.
final socialIdentityServiceProvider = Provider<SocialIdentityService>(
  (ref) => SocialIdentityService(),
);

/// Trades a Google or Apple token for a Keycast session.
final socialSignInRepositoryProvider = Provider<SocialSignInRepository>(
  (ref) => SocialSignInRepository(
    identityService: ref.watch(socialIdentityServiceProvider),
    oauthClient: ref.watch(oauthClientProvider),
    preferences: ref.watch(sharedPreferencesProvider),
    appVersion: ref.watch(appVersionProvider),
  ),
);

/// A public capability check. The response contains no user or account data.
/// Keep this separate from the cubit's dependencies so a delayed answer
/// cannot replace a running Google or Apple sign-in.
final FutureProvider<bool> hostedTikTokAvailableProvider =
    FutureProvider.autoDispose<bool>((
      ref,
    ) async {
      final config = ref.watch(oauthConfigProvider);
      final createClient = ref.watch(instrumentedHttpClientFactoryProvider);
      if (!kIsWeb && !await ref.watch(appOAuthSupportProvider.future)) {
        return false;
      }
      if (!ref.mounted || !config.serverUrl.startsWith('https://')) {
        return false;
      }
      final client = createClient();
      try {
        final response = await client
            .get(
              Uri.parse('${config.serverUrl}/api/oauth/tiktok/status'),
            )
            .timeout(const Duration(seconds: 5));
        if (response.statusCode != 200) return false;
        return switch (jsonDecode(response.body)) {
          {'enabled': true} => true,
          _ => false,
        };
      } on Exception {
        return false;
      } finally {
        client.close();
      }
    });

/// Hosted authentication shares the app's PKCE and session ownership rules.
/// A web popup returns to the caller's origin. Native uses the app link.
final hostedSignInRepositoryProvider = Provider<HostedSignInRepository?>((ref) {
  final config = ref.watch(oauthConfigProvider);
  if (kIsWeb) {
    final origin = Uri.base;
    if (origin.scheme != 'https' ||
        !(origin.host == 'app.divine.video' ||
            origin.host == 'openvine-app.pages.dev' ||
            origin.host.endsWith('.openvine-app.pages.dev'))) {
      return null;
    }
  } else if ((defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS) ||
      config.redirectUri != appOAuthCallbackUrl ||
      config.serverUrl != 'https://login.divine.video') {
    return null;
  }
  final client = KeycastOAuth(
    config: OAuthConfig(
      serverUrl: config.serverUrl,
      clientId: config.clientId,
      redirectUri: kIsWeb ? '${Uri.base.origin}/callback' : appOAuthCallbackUrl,
    ),
    httpClient: ref.watch(instrumentedHttpClientFactoryProvider)(),
  );
  ref.onDispose(client.close);
  return HostedSignInRepository(client: client, openWindow: openSignInWindow);
});
