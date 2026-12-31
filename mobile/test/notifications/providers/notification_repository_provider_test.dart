// ABOUTME: Tests the lifecycle wiring of notificationRepositoryProvider.
// ABOUTME: Pins that disposing the account container stops its REST retries.

import 'dart:async';
import 'dart:convert';

import 'package:cache_sync/cache_sync.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart';
import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as models;
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/features/chat/chat_mention_providers.dart';
import 'package:openvine/features/chat/chat_mention_repository.dart';
import 'package:openvine/models/environment_config.dart';
import 'package:openvine/notifications/providers/announcement_providers.dart';
import 'package:openvine/notifications/providers/notification_repository_provider.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/app_version_provider.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/account_state_write_barrier.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/nip98_auth_service.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockChatMentionRepository extends Mock
    implements ChatMentionRepository {}

class _MockCacheDao extends Mock implements CacheDao {}

class _MockProfileRepository extends Mock implements ProfileRepository {}

class _MockNip98AuthService extends Mock implements Nip98AuthService {}

class _FakeNip98Token extends Fake implements Nip98Token {
  @override
  String get authorizationHeader => 'Nostr test-token';
}

class _MockAppDatabase extends Mock implements AppDatabase {}

class _MockNotificationsDao extends Mock implements NotificationsDao {}

class _MockAccountSyncDao extends Mock implements AccountSyncDao {}

class _MockAuthService extends Mock implements AuthService {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockContentPolicyEngine extends Mock implements ContentPolicyEngine {}

/// Holds its first request open; anything after that fails the way a closed
/// IOClient does, before any I/O.
class _CountingClient extends http.BaseClient {
  final firstSend = Completer<http.StreamedResponse>();
  int sends = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    sends++;
    if (sends == 1) return firstSend.future;
    throw http.ClientException(
      'HTTP request failed. Client is already closed.',
    );
  }
}

class _HeldProviderReadStateDao extends AccountSyncDao {
  _HeldProviderReadStateDao(super.attachedDatabase);
  Completer<void>? gate;
  Completer<void>? entered;
  @override
  Future<void> writeNotificationReads(
    String owner,
    Set<String> read,
    Set<String> pending,
    Map<String, List<String>> members,
  ) async {
    if (!(entered?.isCompleted ?? true)) entered!.complete();
    await gate?.future;
    await super.writeNotificationReads(owner, read, pending, members);
  }
}

void main() {
  setUpAll(() {
    registerFallbackValue(HttpMethod.get);
  });

  group('notificationRepositoryProvider', () {
    late SharedPreferences preferences;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
      final cache = _MockCacheDao();
      when(() => cache.readEntry(any())).thenAnswer((_) async => null);
      when(
        () => cache.write(
          key: any(named: 'key'),
          payload: any(named: 'payload'),
          ttl: any(named: 'ttl'),
        ),
      ).thenAnswer((_) async {});
      await CacheSync.init(dao: cache);
    });
    const ownerPubkey =
        'a1b2c3d4e5f6789012345678901234567890abcdef1234567890123456789012';
    const actorPubkey =
        'b2c3d4e5f6789012345678901234567890abcdef1234567890123456789012a1';
    const videoEventId =
        'c3d4e5f6789012345678901234567890abcdef1234567890123456789012ab12';

    ProviderContainer createContainer({
      NotificationsDao? cacheDao,
      AccountSyncDao? accountDao,
      AccountStateWriteBarrier? writeBarrier,
      http.Client? announcementClient,
      ChatMentionRepository? mentions,
    }) {
      final nostrClient = _MockNostrClient();
      when(() => nostrClient.configuredRelays).thenReturn(<String>[]);

      // Held open so the enrichment that requested the stats never resumes:
      // this test pins only how often that request is sent.
      final profileRepository = _MockProfileRepository();
      when(
        () => profileRepository.fetchBatchProfiles(
          pubkeys: any(named: 'pubkeys'),
        ),
      ).thenAnswer((_) => Completer<Map<String, models.UserProfile>>().future);

      // A cached like makes the new repository look up its video's stats.
      final dao = _MockNotificationsDao();
      when(
        () => dao.getAllNotifications(
          limit: any(named: 'limit'),
          ownerPubkey: any(named: 'ownerPubkey'),
        ),
      ).thenAnswer(
        (_) async => [
          NotificationRow(
            id: 'cached-like',
            type: 'like',
            fromPubkey: actorPubkey,
            targetEventId: videoEventId,
            hasCommentTarget: false,
            timestamp: 1760000000,
            isRead: false,
            cachedAt: DateTime(2026, 10),
            ownerPubkey: ownerPubkey,
          ),
        ],
      );
      final database = _MockAppDatabase();
      when(() => database.notificationsDao).thenReturn(cacheDao ?? dao);
      final readState = _MockAccountSyncDao();
      when(() => database.accountSyncDao).thenReturn(accountDao ?? readState);
      when(() => readState.readNotificationReads(ownerPubkey))
          .thenAnswer((_) async => []);
      when(() => readState.readNotificationMembers(ownerPubkey))
          .thenAnswer((_) async => []);
      when(
        () =>
            readState.writeNotificationReads(ownerPubkey, any(), any(), any()),
      ).thenAnswer((_) async {});

      final authService = _MockAuthService();
      when(() => authService.currentPublicKeyHex).thenReturn(ownerPubkey);

      final nip98AuthService = _MockNip98AuthService();
      when(
        () => nip98AuthService.createAuthToken(
          url: any(named: 'url'),
          method: any(named: 'method'),
          payload: any(named: 'payload'),
        ),
      ).thenAnswer((_) async => _FakeNip98Token());

      final container = ProviderContainer(
        overrides: [
          backgroundChatMentionsProvider.overrideWithValue(mentions),
          if (writeBarrier != null)
            accountStateWriteBarrierProvider.overrideWithValue(writeBarrier),
          sharedPreferencesProvider.overrideWithValue(preferences),
          announcementHttpClientFactoryProvider.overrideWithValue(
            () =>
                announcementClient ??
                MockClient((_) async => http.Response('', 503)),
          ),
          currentEnvironmentProvider.overrideWithValue(
            EnvironmentConfig.production,
          ),
          nostrServiceProvider.overrideWithValue(nostrClient),
          profileRepositoryProvider.overrideWithValue(profileRepository),
          nip98AuthServiceProvider.overrideWithValue(nip98AuthService),
          databaseProvider.overrideWithValue(database),
          authServiceProvider.overrideWithValue(authService),
          contentBlocklistRepositoryProvider.overrideWithValue(
            _MockContentBlocklistRepository(),
          ),
          contentPolicyEngineProvider.overrideWithValue(
            _MockContentPolicyEngine(),
          ),
          appVersionProvider.overrideWithValue('1.0.0'),
          // Built inside each test's http.runWithClient, like http.Client().
          instrumentedHttpClientFactoryProvider.overrideWithValue(
            http.Client.new,
          ),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test("serves the active account's room mentions as its local source", () {
      final mentions = _MockChatMentionRepository();
      final repository = createContainer(
        mentions: mentions,
      ).read(notificationRepositoryProvider)!;
      expect(repository.localNotifications, same(mentions));
    });

    test('names senders through the profile repository', () async {
      final container = createContainer();
      container.read(notificationRepositoryProvider);
      await pumpEventQueue();

      verify(
        () => container
            .read(profileRepositoryProvider)!
            .fetchBatchProfiles(pubkeys: [actorPubkey]),
      ).called(1);
    });

    group('account write barrier', () {
      for (final disposeFirst in [false, true]) {
        test(
          'owner erasure joins held local writes after disposal: $disposeFirst',
          () async {
            final database = AppDatabase.test(NativeDatabase.memory());
            final dao = _HeldProviderReadStateDao(database);
            final barrier = AccountStateWriteBarrier();
            final container = createContainer(
              cacheDao: database.notificationsDao,
              accountDao: dao,
              writeBarrier: barrier,
            );
            final repository = container.read(notificationRepositoryProvider)!;
            addTearDown(() async {
              await repository.close();
              await database.close();
            });
            await repository.flushPendingReadState();
            await pumpEventQueue();
            dao
              ..gate = Completer<void>()
              ..entered = Completer<void>();
            final reading = repository.markAsRead(['d' * 64]);
            await dao.entered!.future;
            if (disposeFirst) container.dispose();
            await barrier.stop('e' * 64);
            var erased = false;
            final erasing = barrier.stop(ownerPubkey).then((_) async {
              await database.accountSyncDao.clearAccount(ownerPubkey);
              erased = true;
            });
            await pumpEventQueue();
            final erasedBeforeWriteDrained = erased;
            dao.gate!.complete();
            await reading;
            await erasing;
            expect(erasedBeforeWriteDrained, isFalse);
            expect(
              await database.accountSyncDao.readNotificationReads(ownerPubkey),
              isEmpty,
            );
            expect(repository.isClosed, isTrue);
          },
        );
      }
    });
    test(
      'iOS receives platform-targeted announcements over anonymous HTTP',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final now = DateTime.now().toUtc();
        final client = MockClient((request) async {
          expect(
            request.url.toString(),
            'https://announcements.divine.video/v1/announcements',
          );
          expect(
            request.headers.keys.map((key) => key.toLowerCase()),
            isNot(contains('authorization')),
          );
          return http.Response(
            jsonEncode({
              'schemaVersion': 1,
              'announcements': [
                {
                  'id': '9cf3daa0-d982-47a9-a942-c907c223b8b5',
                  'title': 'Your profile has a home',
                  'body': 'Find your website on your profile.',
                  'publishedAt': now
                      .subtract(const Duration(minutes: 1))
                      .toIso8601String(),
                  'expiresAt': now
                      .add(const Duration(days: 1))
                      .toIso8601String(),
                  'platforms': ['ios'],
                  'minimumAppVersion': '1.0.0',
                  'learnMoreUrl': null,
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        });
        final container = createContainer(announcementClient: client);
        final repository = container.read(notificationRepositoryProvider)!;
        await repository.announcementsRepository!.refresh();
        expect(
          repository.announcementsRepository!.items.single.title,
          'Your profile has a home',
        );
      },
    );

    // An in-place account switch disposes the outgoing container while its
    // notification enrichment is still waiting on the REST API (#10291).
    test('disposing the container stops retrying a request it cut '
        'off', () {
      fakeAsync((async) {
        final container = createContainer();
        final client = _CountingClient();
        http.runWithClient(
          () => container.read(notificationRepositoryProvider),
          () => client,
        );
        async.flushMicrotasks();
        expect(client.sends, equals(1));

        container.dispose();
        client.firstSend.completeError(
          http.ClientException('Connection closed while receiving data'),
        );
        // Past every backoff a retry could wait.
        async.elapse(const Duration(seconds: 5));

        expect(client.sends, equals(1));
      });
    });

    test(
      'signs only inbox requests when both clients use the API host',
      () async {
        final requests = <http.BaseRequest>[];
        final recordingClient = MockClient((request) async {
          requests.add(request);
          if (request.url.path.contains('/notifications')) {
            return http.Response(
              jsonEncode({
                'notifications': <Object>[],
                'unread_count': 0,
                'has_more': false,
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('', 404);
        });

        final container = createContainer();
        final repository = http.runWithClient(
          () => container.read(notificationRepositoryProvider)!,
          () => recordingClient,
        );
        // Let cached-placeholder enrichment request video stats.
        await pumpEventQueue();
        // Trigger a notifications REST request.
        await repository.refresh();

        final apiBaseUrl = EnvironmentConfig.production.apiBaseUrl;
        final statsRequests = requests
            .where((request) => request.url.path.startsWith('/api/videos/'))
            .toList();
        expect(
          statsRequests.map((request) => request.url.toString()),
          equals(['$apiBaseUrl/api/videos/$videoEventId/stats']),
          reason: 'Public video metadata lookups go to apiBaseUrl only.',
        );
        expect(
          statsRequests.single.headers.keys.map((key) => key.toLowerCase()),
          isNot(contains('authorization')),
          reason: 'Public video metadata lookups carry no NIP-98 header.',
        );
        final inbox = requests.singleWhere(
          (request) =>
              request.url.path == '/api/users/$ownerPubkey/notifications',
        );
        expect(inbox.url.origin, apiBaseUrl);
        expect(inbox.headers['Authorization'], 'Nostr test-token');
        verify(
          () => container
              .read(nip98AuthServiceProvider)
              .createAuthToken(
                url: inbox.url.toString(),
                method: HttpMethod.get,
              ),
        ).called(1);
      },
    );
  });
}
