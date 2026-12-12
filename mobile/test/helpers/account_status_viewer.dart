// ABOUTME: A signed-in viewer over the real providers, with Keycast answering
// ABOUTME: through a fake HTTP client and synced settings seeded in storage.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockAuthService extends Mock implements AuthService {}

class _Session extends NostrSession {
  _Session(this._initial);

  final NostrSessionReadiness _initial;

  @override
  NostrSessionReadiness build() => _initial;
}

class _AuthStateNotifier extends CurrentAuthState {
  _AuthStateNotifier(this._initial);

  final AuthState _initial;

  @override
  AuthState build() => _initial;

  void change(AuthState next) => state = next;
}

const String _viewerPubkey = syntheticTestPubkey;

typedef KeycastHandler = Future<http.Response> Function(http.Request request);

http.Response _account({required bool verifiedMinor}) => http.Response(
  jsonEncode({
    'email': 'viewer@example.com',
    'email_verified': true,
    'public_key': _viewerPubkey,
    'verified_minor': verifiedMinor,
    'verified_minor_at': verifiedMinor ? '2026-06-30T12:00:00Z' : null,
  }),
  200,
);

http.Response protectedMinorResponse() => _account(verifiedMinor: true);

http.Response notProtectedMinorResponse() => _account(verifiedMinor: false);

/// A viewer built over the production provider graph.
class AccountStatusViewer {
  AccountStatusViewer._(
    this.container,
    this.preferences,
    this._auth,
    this._settle,
  );

  static const String pubkey = _viewerPubkey;

  /// Synced settings of an account that verified and opted into both
  /// configurable adult categories.
  static const Map<String, Object> verifiedSettings = {
    'adult_content_verified': true,
    'content_filter/nudity': 'show',
    'content_filter/sexual': 'show',
  };

  final ProviderContainer container;
  final SharedPreferences preferences;
  final _MockAuthService _auth;
  final Future<void> Function() _settle;

  int filterRefreshes = 0;
  int verificationRefreshes = 0;
  int mediaClears = 0;

  AgeVerificationService get age =>
      container.read(ageVerificationServiceProvider);
  ContentFilterService get filters =>
      container.read(contentFilterServiceProvider);
  ContentFilterPreference get nudity =>
      filters.getPreference(ContentLabel.nudity);

  /// Starts the 18+ service, as the first screen that reads it does.
  void startAgeVerification() => container.read(ageVerificationServiceProvider);

  /// Starts the content filters, as the first screen that reads them does.
  void startContentFilters() => container.read(contentFilterServiceProvider);

  /// Attaches the account's synced settings, as the app does at sign-in.
  Future<void> loadAccountSettings() async {
    container.listen(accountPreferenceSyncProvider, (_, _) {});
    await settle();
  }

  /// From here on, counts each change of the content-filter and 18+ versions,
  /// and each revocation of adult media access.
  void countRefreshes() {
    container
      ..listen(contentFilterVersionProvider, (_, _) => filterRefreshes++)
      ..listen(
        adultContentVerificationVersionProvider,
        (_, _) => verificationRefreshes++,
      )
      ..listen(
        adultMediaAccessRevocationVersionProvider,
        (_, _) => mediaClears++,
      );
  }

  /// Signs [next] in through the non-authenticated state every account swap
  /// passes through.
  Future<void> switchTo(
    String next, {
    AuthenticationSource source = AuthenticationSource.divineOAuth,
  }) async {
    setAuthState(AuthState.authenticating);
    await settle();
    when(() => _auth.currentPublicKeyHex).thenReturn(next);
    when(() => _auth.authenticationSource).thenReturn(source);
    setAuthState(AuthState.authenticated);
    await settle();
  }

  /// Moves the sign-in state without waiting for anything to react.
  void setAuthState(AuthState next) =>
      (container.read(currentAuthStateProvider.notifier) as _AuthStateNotifier)
          .change(next);

  /// Lets work that needs no time to pass finish.
  Future<void> settle() => _settle();
}

Future<void> _drainEventQueue() async {
  for (var i = 0; i < 10; i++) {
    await pumpEventQueue();
  }
}

/// Opens a viewer whose device holds [preferences] and whose account holds
/// [synced]. Nothing is read until the test does, so tests choose the order in
/// which services start.
///
/// Widget tests pass [settle], because their clock only moves when pumped.
Future<AccountStatusViewer> openAccountStatusViewer({
  required TargetPlatform platform,
  required KeycastHandler keycast,
  Map<String, Object> synced = AccountStatusViewer.verifiedSettings,
  Map<String, Object> preferences = const {},
  AuthenticationSource source = AuthenticationSource.divineOAuth,
  AuthState authState = AuthState.authenticated,
  String? token = 'token',
  List<Override> overrides = const [],
  Future<void> Function()? clearImageCache,
  Future<void> Function() settle = _drainEventQueue,
}) async {
  debugDefaultTargetPlatformOverride = platform;
  addTearDown(() => debugDefaultTargetPlatformOverride = null);
  SharedPreferences.setMockInitialValues({
    if (synced.isNotEmpty)
      'account_state_divine/preferences/v1_${_viewerPubkey}_state': jsonEncode({
        'version': 1,
        'entries': {
          for (final entry in synced.entries)
            entry.key: {'value': entry.value, 'updated_at': 1000},
        },
        'pending': false,
        'events': <Object>[],
      }),
    ...preferences,
  });
  final prefs = await SharedPreferences.getInstance();

  final client = _MockNostrClient();
  when(
    () => client.signer,
  ).thenReturn(LocalNostrSigner('1'.padLeft(64, '0')));
  final auth = _MockAuthService();
  when(() => auth.currentPublicKeyHex).thenReturn(_viewerPubkey);
  when(() => auth.authenticationSource).thenReturn(source);
  when(auth.activeAccountKeycastToken).thenAnswer((_) async => token);

  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      nostrServiceProvider.overrideWithValue(client),
      authServiceProvider.overrideWithValue(auth),
      currentAuthStateProvider.overrideWith(
        () => _AuthStateNotifier(authState),
      ),
      nostrSessionProvider.overrideWith(
        () => _Session(
          const NostrSessionReadiness.identityKnown(pubkey: _viewerPubkey),
        ),
      ),
      oauthClientProvider.overrideWithValue(
        KeycastOAuth(
          config: const OAuthConfig(
            serverUrl: 'https://login.example',
            clientId: 'test',
            redirectUri: 'divine://callback',
          ),
          storage: MemoryKeycastStorage(),
          httpClient: MockClient(keycast),
        ),
      ),
      // The provider graph still runs revocation; disk I/O belongs to the
      // cache tests, not the process-global cache shared by the CI bundle.
      openVineImageCacheClearProvider.overrideWithValue(
        clearImageCache ?? () async {},
      ),
      ...overrides,
    ],
  );
  addTearDown(() async {
    container.dispose();
    await pumpEventQueue();
  });
  return AccountStatusViewer._(container, prefs, auth, settle);
}
