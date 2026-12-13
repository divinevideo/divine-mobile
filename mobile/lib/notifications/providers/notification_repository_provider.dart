// ABOUTME: Riverpod provider that constructs NotificationRepository
// ABOUTME: with all dependencies (API client, profile repo, DAO, auth).

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:http/http.dart' as http;
import 'package:notification_repository/notification_repository.dart';
import 'package:openvine/features/chat/chat_mention_providers.dart';
import 'package:openvine/notifications/providers/announcement_providers.dart';
import 'package:openvine/notifications/services/announcement_store.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/app_version_provider.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/provider_detached_future.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/nip98_auth_service.dart';
import 'package:openvine/services/nip98_http_client.dart';
import 'package:openvine/utils/relay_url_utils.dart';
import 'package:unified_logger/unified_logger.dart';

/// Riverpod provider that creates and exposes a [NotificationRepository].
///
/// Bridges the BLoC-based notification system into the existing Riverpod
/// dependency graph so the BLoC can be constructed in a ConsumerWidget.
///
/// Returns `null` when the [ProfileRepository] is not yet available
/// (e.g. during early auth when the NostrClient hasn't been initialised).
final notificationRepositoryProvider = Provider<NotificationRepository?>((ref) {
  final environmentConfig = ref.watch(currentEnvironmentProvider);
  final nostrService = ref.watch(nostrServiceProvider);
  final notificationsBaseUrl = resolvePinnedApiBaseUrlFromRelays(
    configuredRelays: nostrService.configuredRelays,
    fallbackBaseUrl: relayWsToHttpBase(environmentConfig.relayUrl),
  );
  final profileRepository = ref.watch(profileRepositoryProvider);

  // ProfileRepository is nullable during early auth. Return null so the
  // page can show a loading state until deps are ready.
  if (profileRepository == null) return null;

  final nip98AuthService = ref.watch(nip98AuthServiceProvider);
  final httpClient = Nip98HttpClient(
    inner: http.Client(),
    authService: nip98AuthService,
    trustedOrigin: Uri.parse(notificationsBaseUrl),
  );
  ref.onDispose(httpClient.close);
  final funnelcakeApiClient = FunnelcakeApiClient(
    baseUrl: notificationsBaseUrl,
    httpClient: httpClient,
    appVersion: ref.watch(appVersionProvider),
  );
  // The close aborts any request in flight; disposing stops it retrying.
  ref.onDispose(funnelcakeApiClient.dispose);
  // Route public video metadata enrichment through the Fastly-cached API
  // host (`api.divine.video`) rather than the uncached relay host, while
  // keeping per-account disposal isolation on account switches (#10291).
  final videoMetadataHttpClient = ref.watch(
    instrumentedHttpClientFactoryProvider,
  )();
  ref.onDispose(videoMetadataHttpClient.close);
  final videoMetadataApiClient = FunnelcakeApiClient(
    baseUrl: environmentConfig.apiBaseUrl,
    httpClient: videoMetadataHttpClient,
    appVersion: ref.watch(appVersionProvider),
  );
  ref.onDispose(videoMetadataApiClient.dispose);
  final db = ref.watch(databaseProvider);
  final authService = ref.watch(authServiceProvider);
  final userPubkey = authService.currentPublicKeyHex ?? '';

  final writes = ref.watch(accountStateWriteBarrierProvider);
  late Future<void> Function() close;
  final sessions = ref.watch(announcementSessionsProvider);
  final announcements = userPubkey.isEmpty
      ? null
      : AnnouncementsRepository(
          endpoint: ref.watch(announcementCatalogEndpointProvider),
          httpClient: ref.watch(announcementHttpClientFactoryProvider)(),
          store: SharedPreferencesAnnouncementStore(
            prefs: ref.watch(sharedPreferencesProvider),
            owner: userPubkey,
          ),
          platform: kIsWeb ? 'web' : defaultTargetPlatform.name.toLowerCase(),
          appVersion: ref.watch(appVersionProvider),
        );
  if (announcements != null) {
    sessions.register(userPubkey, announcements);
    unawaited(
      announcements
          .initialize()
          .then((_) => announcements.refresh())
          .catchError((Object error) {
            Log.warning(
              'Announcement catalog unavailable',
              name: 'Announcements',
            );
            return false;
          }),
    );
    ref.onDispose(() => unawaited(sessions.release(userPubkey, announcements)));
  }

  final repository = NotificationRepository(
    announcementsRepository: announcements,
    localNotifications: ref.watch(chatMentionRepositoryProvider),
    funnelcakeApiClient: funnelcakeApiClient,
    videoMetadataApiClient: videoMetadataApiClient,
    profileRepository: profileRepository,
    notificationsDao: db.notificationsDao,
    userPubkey: userPubkey,
    onAccountCreated: (owner, stop) {
      close = owner.isEmpty ? stop : writes.register(owner, stop);
    },
    readStateDao: ref.watch(databaseProvider).accountSyncDao,
    pendingReadPreferences: ref.watch(sharedPreferencesProvider),
    // Engine-backed blocked-author filter.
    blockFilter: createBlockedAuthorFilter(ref),
    authHeadersProvider: (url, method, {body}) async {
      final httpMethod = HttpMethod.parse(method) ?? HttpMethod.get;
      // Forward the request body so the NIP-98 `payload` tag hashes the
      // bytes the request actually sends — without this the server 401s
      // with `payload hash mismatch` and mark-read silently rolls back.
      final token = await nip98AuthService.createAuthToken(
        url: url,
        method: httpMethod,
        payload: body,
      );
      if (token == null) {
        throw const Nip98AuthException(
          'Unable to sign notifications request',
          code: 'token_unavailable',
        );
      }
      return {'Authorization': token.authorizationHeader};
    },
  );
  // Retain the exact owner drain across provider disposal. Erasure joins it;
  // outstanding HTTP/signer requests never hold up the local storage barrier.
  ref.onDispose(() {
    runProviderDetached(
      close(),
      'close notification reads',
      logName: 'NotificationRepository',
    );
  });
  return repository;
});
