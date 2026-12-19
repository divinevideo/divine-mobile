// ABOUTME: Riverpod wiring for 30 Days of Divine: the NIP-98 quest client,
// ABOUTME: the account-scoped repository and the app-confirmed quest reporter.

import 'package:cache_sync/cache_sync.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/services/nip98_auth_service.dart';
import 'package:openvine/services/nip98_http_client.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:quest_repository/quest_repository.dart';
import 'package:unified_logger/unified_logger.dart';

/// Reports that the user completed [action], when it completes a quest.
///
/// Fire and forget: the report runs detached and never blocks the action.
typedef ReportQuestAction = void Function(QuestAppAction action);

/// The device's IANA time zone, which the quest service unlocks days in.
final questTimeZoneResolverProvider = Provider<QuestTimeZoneResolver>(
  (ref) =>
      () async => (await FlutterTimezone.getLocalTimezone()).identifier,
);

/// The NIP-98 quest service client, or null while
/// [FeatureFlag.thirtyDaysOfDivine] is off.
///
/// Quest requests are passive, so signing never asks a remote signer for
/// approval.
final questApiClientProvider = Provider<QuestApiClient?>((ref) {
  if (!ref.watch(isFeatureEnabledProvider(FeatureFlag.thirtyDaysOfDivine))) {
    return null;
  }
  final nip98 = ref.watch(nip98AuthServiceProvider);
  final newHttpClient = ref.watch(instrumentedHttpClientFactoryProvider);
  final client = QuestApiClient(
    httpClient: Nip98HttpClient(
      inner: newHttpClient(),
      authService: nip98,
      trustedOrigin: QuestApiClient.defaultBaseUri,
      allowUserInteraction: false,
    ),
    authorize: ({required url, required method, body}) async {
      final httpMethod = HttpMethod.parse(method);
      if (httpMethod == null) return null;
      final token = await nip98.createAuthToken(
        url: url.toString(),
        method: httpMethod,
        payload: body,
        allowUserInteraction: false,
      );
      if (token == null) return null;
      return QuestAuthorization(
        authorizationHeader: token.authorizationHeader,
        signerPubkey: token.signedEvent.pubkey,
      );
    },
  );
  ref.onDispose(client.close);
  return client;
});

final _progressCache = QuestProgressCache(
  watch: (key, ttl, fetch, toJson) => CacheSync.watchOne<QuestProgressDocument>(
    key: key,
    ttl: ttl,
    fetch: fetch,
    fromJson: QuestProgressDocument.parse,
    toJson: toJson,
  ).map((result) => (data: result.data, isLive: result.isLive)),
  write: CacheSync.write<QuestProgressDocument>,
  invalidate: CacheSync.invalidate,
);

/// The signed-in account's quest repository, or null when there is none to
/// ask for.
///
/// Null while the flag is off, while signed out, and until the account can
/// sign right now: every quest request is NIP-98 signed, and a Keycast signer
/// becomes usable after the identity is known. Rebuilt for a new account and
/// on each signer-capability change, so a consumer keyed on its identity
/// starts again with a repository that can sign.
final questRepositoryProvider = Provider<QuestRepository?>((ref) {
  final client = ref.watch(questApiClientProvider);
  final pubkey = ref.watch(
    nostrSessionProvider.select((session) => session.signedInPubkey),
  );
  if (client == null || pubkey == null) return null;
  ref.watch(currentAuthRpcCapabilityProvider);
  if (!ref.watch(authServiceProvider).canPublishNostrWritesNow) return null;
  final repository = QuestRepository(
    pubkey: pubkey,
    client: client,
    cache: _progressCache,
    resolveTimeZone: ref.watch(questTimeZoneResolverProvider),
  );
  ref.onDispose(repository.dispose);
  return repository;
});

/// Reports app-confirmed quests from wherever the matching action succeeds.
///
/// Does nothing without a [questRepositoryProvider] repository. The
/// repository decides whether the action completes an open quest, and the
/// report carries only the quest id and day.
final reportQuestActionProvider = Provider<ReportQuestAction>((ref) {
  final repository = ref.watch(questRepositoryProvider);
  return (action) {
    if (repository == null) return;
    runDetached(
      repository.reportAppAction(action),
      'report ${action.name} for 30 Days of Divine',
      logName: 'ThirtyDaysQuest',
      category: LogCategory.system,
    );
  };
});

/// Starts an action that may finish later, such as a share sheet or a send.
///
/// Call it when the action starts, and call the returned function once the
/// action is confirmed. That credits the quest only while the account that
/// started the action is still active, with the repository that exists by
/// then: a signer can become ready in between.
///
/// Watches nothing, so it lives as long as the app's root container. The
/// returned function keeps working after the page that started the action and
/// any nested scope around it are gone, and does nothing once an account
/// switch has replaced that container.
final startQuestActionProvider = Provider<ReportQuestAction Function()>(
  (ref) => () {
    final account = ref.read(authServiceProvider).currentPublicKeyHex;
    return (action) => runDetached(
      Future<void>.sync(() {
        if (!ref.mounted) return;
        if (ref.read(authServiceProvider).currentPublicKeyHex != account) {
          return;
        }
        ref.read(reportQuestActionProvider)(action);
      }),
      'credit ${action.name} for 30 Days of Divine',
      logName: 'ThirtyDaysQuest',
      category: LogCategory.system,
    );
  },
);
