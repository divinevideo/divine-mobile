// ABOUTME: A provider outage must not remove or interrupt native sign-in.
// ABOUTME: Covers the device and server checks before showing hosted login.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:openvine/features/hosted_sign_in/sign_in_window_native.dart';
import 'package:openvine/features/oauth/app_oauth_callback.dart';
import 'package:openvine/features/oauth/app_oauth_support.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/providers/social_sign_in_providers.dart';

void main() {
  group('Hosted sign-in availability', () {
    Future<bool> offered(
      String body, {
      bool supported = true,
      int status = 200,
    }) async {
      final container = ProviderContainer(
        overrides: [
          oauthConfigProvider.overrideWithValue(
            const OAuthConfig(
              serverUrl: 'https://login.example',
              clientId: 'fixture',
              redirectUri: appOAuthCallbackUrl,
            ),
          ),
          appOAuthSupportProvider.overrideWith((ref) async => supported),
          instrumentedHttpClientFactoryProvider.overrideWithValue(
            () => MockClient((request) async {
              expect(supported, isTrue);
              expect(
                request.url.toString(),
                'https://login.example/api/oauth/tiktok/status',
              );
              expect(request.headers.containsKey('Authorization'), isFalse);
              return http.Response(body, status);
            }),
          ),
        ],
      );
      addTearDown(container.dispose);
      return container.read(hostedTikTokAvailableProvider.future);
    }

    test('offers only an explicitly enabled provider', () async {
      expect(await offered('{"enabled":true}'), isTrue);
      expect(await offered('{"enabled":false}'), isFalse);
      expect(await offered('{"enabled":"true"}'), isFalse);
      expect(await offered('<html>'), isFalse);
      expect(await offered('{"enabled":true}', status: 503), isFalse);
      expect(await offered('{"enabled":true}', supported: false), isFalse);
    });
  });

  group(NativeSignInWindow, () {
    test('discards late completions after the owner closes', () async {
      final response = Completer<Uri?>();
      final window = NativeSignInWindow(launch: (_) => response.future);
      final request = window.authorize(Uri.https('login.example', '/'));
      window.close();
      response.complete(Uri.parse(appOAuthCallbackUrl));
      expect(await request, isNull);
    });

    test('forwards a returned URI to the PKCE repository', () async {
      final callback = Uri.parse('$appOAuthCallbackUrl?code=example');
      final window = NativeSignInWindow(launch: (_) async => callback);
      expect(await window.authorize(Uri.https('login.example', '/')), callback);
    });
  });
}
