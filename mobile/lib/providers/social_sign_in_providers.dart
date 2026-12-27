// ABOUTME: Riverpod wiring for Google and Apple sign-in: the token
// ABOUTME: service and the repository that trades its token for a session.

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:openvine/features/hosted_sign_in/sign_in_window_stub.dart'
    if (dart.library.js_interop) 'package:openvine/features/hosted_sign_in/sign_in_window_web.dart';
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
  ),
);

/// Separate from headless auth, whose app-link callback and persistent
/// storage must not be used for a browser popup.
final hostedSignInRepositoryProvider = Provider<HostedSignInRepository?>((ref) {
  if (!kIsWeb) return null;
  final origin = Uri.base;
  if (origin.scheme != 'https' ||
      !(origin.host == 'app.divine.video' ||
          origin.host == 'openvine-app.pages.dev' ||
          origin.host.endsWith('.openvine-app.pages.dev'))) {
    return null;
  }
  final config = ref.watch(oauthConfigProvider);
  final client = KeycastOAuth(
    config: OAuthConfig(
      serverUrl: config.serverUrl,
      clientId: config.clientId,
      redirectUri: '${origin.origin}/callback',
    ),
    httpClient: ref.watch(instrumentedHttpClientFactoryProvider)(),
  );
  ref.onDispose(client.close);
  return HostedSignInRepository(client: client, openWindow: openSignInWindow);
});
