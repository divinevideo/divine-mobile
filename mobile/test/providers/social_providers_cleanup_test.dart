// ABOUTME: Regression tests for account cleanup provider wiring.
// ABOUTME: Ensures destructive cleanup reaches the live Hive upload store.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:db_client/db_client.dart' hide Filter;
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/relay/query_result.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:openvine/constants/hive_box_names.dart';
import 'package:openvine/models/account_deletion_attempt.dart';
import 'package:openvine/models/authentication_source.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/known_account.dart';
import 'package:openvine/notifications/services/announcement_store.dart';
import 'package:openvine/providers/account_deletion_recovery_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/followed_people_lists_providers.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/permissions_providers.dart';
import 'package:openvine/providers/personal_event_cache_clear_provider.dart';
import 'package:openvine/providers/preferences_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/providers/sound_library_service_provider.dart';
import 'package:openvine/providers/upload_media_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/providers/wallet_providers.dart';
import 'package:openvine/services/background_activity_manager.dart';
import 'package:openvine/services/clip_library_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/divine_host_filter_service.dart';
import 'package:openvine/services/dm_video_store.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/gallery_save_service.dart';
import 'package:openvine/services/saved_sounds_service.dart';
import 'package:openvine/services/seen_videos_service.dart';
import 'package:openvine/services/sound_library_service.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:openvine/services/video_provenance_filter_service.dart';
import 'package:openvine/startup/startup_phases.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:people_lists_repository/people_lists_repository.dart';
import 'package:permissions_service/permissions_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:upload_repository/upload_repository.dart' as hive_model;

import '../helpers/proofmode_folders.dart';
import '../helpers/test_helpers.dart';
import '../mocks/mock_path_provider_platform.dart';

class _MockDmRepository extends Mock implements DmRepository {}

class _MockBlossomUploadService extends Mock implements BlossomUploadService {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockPermissionsService extends Mock implements PermissionsService {}

const _pubkeyA =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _pubkeyB =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
final String _npubA = NostrKeyUtils.encodePubKey(_pubkeyA);
const _reactionIdA =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
const _reactionIdB =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
const _dmConversationId =
    'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
const _dmTargetMessageId =
    'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff';
const _dmSecondTargetMessageId =
    '1111111111111111111111111111111111111111111111111111111111111111';
const _pendingReactionId =
    '2222222222222222222222222222222222222222222222222222222222222222';
const _pendingDeletionId =
    '3333333333333333333333333333333333333333333333333333333333333333';
const _legacyNullConversationId =
    '4444444444444444444444444444444444444444444444444444444444444444';
const _pubkeyQ =
    '6666666666666666666666666666666666666666666666666666666666666666';

Event _personalEvent(String pubkey, int createdAt) => Event(
  pubkey,
  34236,
  const [
    ['d', 'video'],
  ],
  '',
  createdAt: createdAt,
)..sig = 'f' * 128;

/// A database whose queued-view delete fails, as a damaged table would.
class _QueuedViewDeleteFailingDatabase extends AppDatabase {
  _QueuedViewDeleteFailingDatabase(super.e) : super.test();

  late final _failingDao = _DeleteFailingPendingViewEventsDao(this);

  @override
  PendingViewEventsDao get pendingViewEventsDao => _failingDao;
}

class _DeleteFailingPendingViewEventsDao extends PendingViewEventsDao {
  _DeleteFailingPendingViewEventsDao(super.attachedDatabase);

  @override
  Future<int> deleteAllForUser(String userPubkey) =>
      Future.error(StateError('database disk image is malformed'));
}

void main() {
  group(userDataCleanupServiceProvider, () {
    late AppDatabase db;
    late SharedPreferences prefs;
    late _MockDmRepository dmRepository;
    late _MockBlossomUploadService blossomUploadService;
    late UploadManager uploadManager;
    late Directory tempDir;
    late PathProviderPlatform originalPathProviderInstance;
    late ProviderContainer container;
    FollowRepository? activeFollowerRepository;

    setUpAll(() async {
      await initializeServiceTestEnvironment();
    });

    setUp(() async {
      activeFollowerRepository = null;
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      db = AppDatabase.test(NativeDatabase.memory());
      dmRepository = _MockDmRepository();
      blossomUploadService = _MockBlossomUploadService();
      when(() => dmRepository.stopListening()).thenAnswer((_) async {});
      when(
        () => blossomUploadService.isBlossomEnabled(),
      ).thenAnswer((_) async => false);

      tempDir = await Directory.systemTemp.createTemp(
        'social_cleanup_uploads_',
      );
      originalPathProviderInstance = PathProviderPlatform.instance;
      final mockPathProvider = MockPathProviderPlatform()
        ..setTemporaryPath(tempDir.path)
        ..setApplicationDocumentsPath('${tempDir.path}/documents')
        ..setApplicationSupportPath('${tempDir.path}/support')
        ..setApplicationCachePath('${tempDir.path}/cache');
      PathProviderPlatform.instance = mockPathProvider;
      await TestHelpers.initHiveHome();
      // Without this, UploadInitializationHelper's static _cachedBox short-
      // circuits initialize() past Hive.openBox entirely, so this suite can
      // inherit a previous suite's box -- and the non-destructive test below
      // then asserts on rows it never wrote.
      await TestHelpers.cleanupHiveBox(HiveBoxNames.pendingUploads);
      // UserDataCleanupService clears push preferences through the Hive-backed
      // store, so this suite also owns the notifications box it opens.
      await TestHelpers.cleanupHiveBox(HiveBoxNames.notifications);
      // Account deletion clears the departing account's followed people
      // lists, which opens their box as well.
      await TestHelpers.cleanupHiveBox(HiveBoxNames.peopleLists);

      uploadManager = UploadManager(
        backgroundActivityManager: BackgroundActivityManager(),
        blossomService: blossomUploadService,
        currentNostrPubkey: _pubkeyB,
        scopeUploadsToCurrentUser: true,
      );
      await uploadManager.initialize();
      expect(
        uploadManager.pendingUploads,
        isEmpty,
        reason: 'setUp must hand each test an empty pending_uploads box',
      );

      container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
          dmRepositoryProvider.overrideWithValue(dmRepository),
          followRepositoryProvider.overrideWith(
            (ref) => activeFollowerRepository!,
          ),
          openVineImageCacheClearProvider.overrideWithValue(() async {}),
          uploadManagerProvider.overrideWithValue(uploadManager),
          soundLibraryServiceProvider.overrideWith((ref) async {
            // Cleanup exercises custom storage, independently of bundled assets.
            final service = SoundLibraryService();
            await service.loadCustomSounds();
            return service;
          }),
          gallerySaveServiceProvider.overrideWithValue(
            GallerySaveService(
              permissionsService: _MockPermissionsService(),
              copyRoot: () => Directory('${tempDir.path}/gallery_copies'),
            ),
          ),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      uploadManager.dispose();
      await db.close();
      PathProviderPlatform.instance = originalPathProviderInstance;
      try {
        await TestHelpers.cleanupHiveBox(HiveBoxNames.pendingUploads);
        await TestHelpers.cleanupHiveBox(HiveBoxNames.notifications);
        await TestHelpers.cleanupHiveBox(HiveBoxNames.peopleLists);
      } finally {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      }
    });

    Future<Box<dynamic>> seedPeopleLists(Iterable<String> owners) async {
      final box = await Hive.openBox<dynamic>(HiveBoxNames.peopleLists);
      final cache = LocalPeopleListsCache(openBox: () async => box);
      final stamp = DateTime.utc(2020);
      for (final owner in owners) {
        await cache.putList(
          ownerPubkey: owner,
          list: model.UserList(
            id: 'crew:local',
            name: 'Crew',
            pubkeys: const [_pubkeyQ],
            createdAt: stamp,
            updatedAt: stamp,
          ),
          receivedAt: stamp,
        );
        await cache.markDeleted(
          ownerPubkey: owner,
          listId: 'gone:local',
          deletedAt: stamp,
        );
      }
      expect(box.length, 2 * owners.length);
      return box;
    }

    test('a pending owner sync cannot restore a list after removal', () async {
      registerFallbackValue(<Filter>[]);
      registerFallbackValue(Duration.zero);
      final box = await seedPeopleLists([_pubkeyA, _pubkeyB]);
      final started = Completer<void>();
      final reply = Completer<void>();
      final client = _MockNostrClient();
      when(
        () => client.queryEventsDetailed(
          any(),
          useCache: false,
          requireAllRelaysSettled: true,
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer((_) async {
        if (!started.isCompleted) started.complete();
        await reply.future;
        return (
          events: [
            Event(_pubkeyA, Nip51PeopleListCodec.kind, const [
              ['d', 'late'],
              ['title', 'Late'],
              ['p', _pubkeyB],
            ], ''),
          ],
          timedOut: false,
          noRelays: false,
        );
      });
      final previous = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      final repository = PeopleListsRepositoryImpl(
        nostrClient: client,
        cache: LocalPeopleListsCache(openBox: () async => box),
        followedListsStore: previous.read(followedPeopleListsStoreProvider),
        followedListsWriteCoordinator: previous.read(
          followedPeopleListsWriteCoordinatorProvider,
        ),
      );
      final writes = <bool>[];
      final listener = box
          .watch(key: 'list:$_pubkeyA:late')
          .listen(
            (event) => writes.add(event.deleted),
          );
      addTearDown(listener.cancel);
      final sync = repository.syncOwner(ownerPubkey: _pubkeyA);
      await started.future;
      previous.dispose();

      // Removal completes without waiting for the in-flight relay read.
      await clearOwnedPeopleLists(
        container.read(followedPeopleListsWriteCoordinatorProvider),
        _pubkeyA,
      );
      reply.complete();
      await sync;
      // A picker may dispatch another edit on the departing repository
      // as soon as its previous operation finishes.
      final next = await repository.addPubkey(
        ownerPubkey: _pubkeyA,
        listId: 'late',
        pubkey: _pubkeyB,
      );
      expect(next.status, PeopleListPublishStatus.failed);
      await expectLater(
        repository.syncOwner(ownerPubkey: _pubkeyA),
        throwsA(isA<PublicPeopleListReadUnavailableException>()),
      );
      await pumpEventQueue();

      expect(writes, isEmpty);
      expect(
        box.keys,
        unorderedEquals([
          'list:$_pubkeyB:crew:local',
          'deleted:$_pubkeyB:gone:local',
        ]),
      );

      final returning = PeopleListsRepositoryImpl(
        nostrClient: client,
        cache: LocalPeopleListsCache(openBox: () async => box),
        followedListsStore: container.read(followedPeopleListsStoreProvider),
        followedListsWriteCoordinator: container.read(
          followedPeopleListsWriteCoordinatorProvider,
        ),
      );
      await returning.syncOwner(ownerPubkey: _pubkeyA);
      expect(box.containsKey('list:$_pubkeyA:late'), isTrue);
    });

    test(
      'removal finishes without waiting for a stuck publish and blocks late '
      'cache writes',
      () async {
        registerFallbackValue(
          Event(_pubkeyA, Nip51PeopleListCodec.kind, const [], ''),
        );
        final box = await seedPeopleLists([_pubkeyA, _pubkeyB]);
        final publishStarted = Completer<void>();
        final publishReply = Completer<PublishOutcome>();
        final client = _MockNostrClient();
        when(() => client.publishEventAwaitOk(any())).thenAnswer((invocation) {
          publishStarted.complete();
          return publishReply.future;
        });
        final previous = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        final repository = PeopleListsRepositoryImpl(
          nostrClient: client,
          cache: LocalPeopleListsCache(openBox: () async => box),
          followedListsStore: previous.read(followedPeopleListsStoreProvider),
          followedListsWriteCoordinator: previous.read(
            followedPeopleListsWriteCoordinatorProvider,
          ),
        );

        // Simulate an unanswered external signer during a list mutation.
        final create = repository.createList(
          ownerPubkey: _pubkeyA,
          name: 'Late',
        );
        await publishStarted.future;
        previous.dispose();

        // Account removal must complete immediately without waiting for signing.
        await clearOwnedPeopleLists(
          container.read(followedPeopleListsWriteCoordinatorProvider),
          _pubkeyA,
        );
        expect(
          box.keys,
          unorderedEquals([
            'list:$_pubkeyB:crew:local',
            'deleted:$_pubkeyB:gone:local',
          ]),
        );

        // Even if the signer/relay responds later, no cache row is restored.
        publishReply.complete(
          const PublishOutcome(
            eventId: 'late-event-id',
            acceptedBy: ['wss://relay.example'],
            rejectedBy: {},
            noResponseFrom: [],
          ),
        );
        await create;
        await pumpEventQueue();

        expect(
          box.keys,
          unorderedEquals([
            'list:$_pubkeyB:crew:local',
            'deleted:$_pubkeyB:gone:local',
          ]),
        );
      },
    );

    test('sweeps people lists only for accounts no longer on device', () async {
      final box = await seedPeopleLists([_pubkeyA, _pubkeyB, _pubkeyQ]);
      final subscription = container.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      final cleanup = subscription.read();
      await cleanup.sweepRowsOfUnknownAccounts();
      expect(box.length, 6);
      await prefs.setString(kKnownAccountsKey, 'unreadable');
      await cleanup.sweepRowsOfUnknownAccounts();
      expect(box.length, 6);
      await prefs.setString(
        kKnownAccountsKey,
        jsonEncode([
          KnownAccount(
            pubkeyHex: _pubkeyA,
            authSource: AuthenticationSource.importedKeys,
            addedAt: DateTime.utc(2026),
            lastUsedAt: DateTime.utc(2026),
          ).toJson(),
        ]),
      );
      await prefs.setString('current_user_pubkey_hex', _pubkeyB);
      await cleanup.sweepRowsOfUnknownAccounts();
      expect(
        box.keys,
        unorderedEquals([
          for (final owner in [_pubkeyA, _pubkeyB]) ...[
            'list:$owner:crew:local',
            'deleted:$owner:gone:local',
          ],
        ]),
      );
    });

    for (final removal in ['switch', 'erase', 'forget']) {
      test('DM push tickets respect owner during $removal', () async {
        for (final owner in [_pubkeyA, _pubkeyB]) {
          await db.dmPushTicketsDao.store(
            ownerPubkey: owner,
            peerPubkey: '3' * 64,
            direction: DmPushTicketDirection.issued,
            ticket: '1' * 64,
            updatedAt: 1,
          );
        }
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        await subscription.read().onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: removal == 'erase',
          forgetAccount: removal == 'forget',
        );
        Future<List<DmPushTicketRow>> ticketsOf(String owner) =>
            db.dmPushTicketsDao.ticketsFor(
              ownerPubkey: owner,
              direction: DmPushTicketDirection.issued,
            );
        expect(
          await ticketsOf(_pubkeyA),
          removal == 'switch' ? hasLength(1) : isEmpty,
        );
        expect(await ticketsOf(_pubkeyB), hasLength(1));
      });

      test('owned lists and tombstones respect $removal', () async {
        final box = await seedPeopleLists([_pubkeyA, _pubkeyB]);
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        await subscription.read().onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: removal == 'erase',
          forgetAccount: removal == 'forget',
        );
        expect(
          box.keys,
          unorderedEquals([
            if (removal == 'switch') ...[
              'list:$_pubkeyA:crew:local',
              'deleted:$_pubkeyA:gone:local',
            ],
            'list:$_pubkeyB:crew:local',
            'deleted:$_pubkeyB:gone:local',
          ]),
        );
      });

      test('profile visits respect owner during $removal', () async {
        final visitedAt = DateTime(2026, 12, 16);
        for (final owner in [_pubkeyA, _pubkeyB]) {
          await db.profileVisitsDao.recordVisit(
            ownerPubkey: owner,
            profilePubkey: '3' * 64,
            visitedAt: visitedAt,
          );
        }
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        await subscription.read().onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: removal == 'erase',
          forgetAccount: removal == 'forget',
        );
        Future<DateTime?> visitOf(String owner) => db.profileVisitsDao
            .lastVisit(ownerPubkey: owner, profilePubkey: '3' * 64);
        expect(
          await visitOf(_pubkeyA),
          removal == 'switch' ? visitedAt : isNull,
        );
        expect(await visitOf(_pubkeyB), visitedAt);
      });

      test('account sync journals respect owner during $removal', () async {
        for (final owner in [_pubkeyA, _pubkeyB]) {
          await db.accountSyncDao.writeState(owner, 'dm', {
            'entries': {'tuple': 'null'},
          });
          await db.accountSyncDao.writeNotificationReads(
            owner,
            {'raw'},
            {'raw'},
            {
              'group': ['raw'],
            },
          );
        }
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        await subscription.read().onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: removal == 'erase',
          forgetAccount: removal == 'forget',
        );
        final kept = removal == 'switch';
        expect(
          await db.accountSyncDao.readState(_pubkeyA, 'dm'),
          kept ? isNotEmpty : isEmpty,
        );
        expect(
          await db.accountSyncDao.readNotificationReads(_pubkeyA),
          kept ? isNotEmpty : isEmpty,
        );
        expect(
          await db.accountSyncDao.readNotificationMembers(_pubkeyA),
          kept ? isNotEmpty : isEmpty,
        );
        expect(await db.accountSyncDao.readState(_pubkeyB, 'dm'), isNotEmpty);
        expect(
          await db.accountSyncDao.readNotificationReads(_pubkeyB),
          isNotEmpty,
        );
      });
    }
    group('announcement seen state', () {
      for (final scope in [
        (delete: false, forget: false),
        (delete: true, forget: false),
        (delete: false, forget: true),
      ]) {
        test('retains on switch, clears on removal ($scope)', () async {
          final departing = SharedPreferencesAnnouncementStore(
            prefs: prefs,
            owner: _pubkeyA,
          );
          final staying = SharedPreferencesAnnouncementStore(
            prefs: prefs,
            owner: _pubkeyB,
          );
          await departing.writeSeen(['announcement:seen-a']);
          await staying.writeSeen(['announcement:seen-b']);
          expect(await departing.readSeen(), ['announcement:seen-a']);
          final subscription = container.listen(
            userDataCleanupServiceProvider,
            (_, _) {},
          );
          addTearDown(subscription.close);
          await subscription.read().onDatabaseCleanup!(
            userPubkey: _pubkeyA,
            deleteUserData: scope.delete,
            forgetAccount: scope.forget,
          );
          expect(
            await departing.readSeen(),
            scope.delete || scope.forget ? isEmpty : ['announcement:seen-a'],
          );
          expect(await staying.readSeen(), ['announcement:seen-b']);
        });
      }
    });

    test(
      'destructive cleanup removes only the departing account people-list '
      'follows, and the copies held for them',
      () async {
        final store = container.read(followedPeopleListsStoreProvider);
        final cache = LocalPeopleListsCache(
          openBox: () => Hive.openBox<dynamic>(HiveBoxNames.peopleLists),
        );
        final stamp = DateTime.utc(2026);
        model.UserList listOf(String id) => model.UserList(
          id: id,
          name: id,
          pubkeys: const [_pubkeyB],
          createdAt: stamp,
          updatedAt: stamp,
        );
        await store.add(
          viewerPubkey: _pubkeyA,
          ref: const FollowedPeopleListRef(
            ownerPubkey: _pubkeyB,
            listId: 'leaving',
          ),
        );
        await cache.putFollowedCopy(
          viewerPubkey: _pubkeyA,
          ownerPubkey: _pubkeyB,
          list: listOf('leaving'),
        );
        await store.add(
          viewerPubkey: _pubkeyB,
          ref: const FollowedPeopleListRef(
            ownerPubkey: _pubkeyA,
            listId: 'staying',
          ),
        );
        await cache.putFollowedCopy(
          viewerPubkey: _pubkeyB,
          ownerPubkey: _pubkeyA,
          list: listOf('staying'),
        );

        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        await subscription.read().onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: true,
        );

        expect(await store.read(viewerPubkey: _pubkeyA), isEmpty);
        expect(await cache.readFollowedCopies(viewerPubkey: _pubkeyA), isEmpty);
        expect(await store.read(viewerPubkey: _pubkeyB), hasLength(1));
        expect(
          (await cache.readFollowedCopies(
            viewerPubkey: _pubkeyB,
          )).map((followed) => followed.list.id),
          equals(['staying']),
        );
      },
    );

    test('an account switch keeps the people-list follows', () async {
      final store = container.read(followedPeopleListsStoreProvider);
      const followed = FollowedPeopleListRef(
        ownerPubkey: _pubkeyB,
        listId: 'kept',
      );
      await store.add(viewerPubkey: _pubkeyA, ref: followed);

      final subscription = container.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      await subscription.read().onDatabaseCleanup!(userPubkey: _pubkeyA);

      expect(await store.read(viewerPubkey: _pubkeyA), equals([followed]));
    });

    test(
      'destructive cleanup purges Hive uploads for the departing user',
      () async {
        await db.pendingUploadsDao.upsertUpload(
          model.PendingUpload.create(
            localVideoPath: '/tmp/a.mp4',
            nostrPubkey: _pubkeyA,
          ),
        );
        await db.pendingUploadsDao.upsertUpload(
          model.PendingUpload.create(
            localVideoPath: '/tmp/b.mp4',
            nostrPubkey: _pubkeyB,
          ),
        );
        final box = Hive.box<hive_model.PendingUpload>('pending_uploads');
        final a1 = hive_model.PendingUpload.create(
          localVideoPath: '/tmp/a1.mp4',
          nostrPubkey: _pubkeyA,
        );
        final a2 = hive_model.PendingUpload.create(
          localVideoPath: '/tmp/a2.mp4',
          nostrPubkey: _pubkeyA,
        );
        final b1 = hive_model.PendingUpload.create(
          localVideoPath: '/tmp/b1.mp4',
          nostrPubkey: _pubkeyB,
        );
        await box.put(a1.id, a1);
        await box.put(a2.id, a2);
        await box.put(b1.id, b1);

        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        final service = subscription.read();

        expect(service.onDatabaseCleanup, isNotNull);
        await service.onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: true,
        );

        expect(
          await db.pendingUploadsDao.getAllUploads(ownerPubkey: _pubkeyA),
          isEmpty,
        );
        final remainingDriftUploads = await db.pendingUploadsDao.getAllUploads(
          ownerPubkey: _pubkeyB,
        );
        expect(remainingDriftUploads, hasLength(1));
        expect(box.get(a1.id), isNull);
        expect(box.get(a2.id), isNull);
        expect(box.get(b1.id), isNotNull);
      },
    );

    test(
      'account switch clears the departing owner my_followers rows and keeps the other owner',
      () async {
        final checkpoints = MyFollowersSyncState();
        await checkpoints.stampFull(_pubkeyA, 123);
        await checkpoints.stampFullAttempt(_pubkeyA, 456);
        await checkpoints.stampFull(_pubkeyB, 789);
        await checkpoints.stampFullAttempt(_pubkeyB, 900);
        await db.myFollowersDao.upsertAll(
          ownerPubkey: _pubkeyA,
          followers: [(pubkey: _reactionIdA, followedAt: 100)],
          seenAt: 200,
        );
        await db.myFollowersDao.upsertAll(
          ownerPubkey: _pubkeyB,
          followers: [(pubkey: _reactionIdB, followedAt: 150)],
          seenAt: 200,
        );
        expect(await db.myFollowersDao.followersOf(_pubkeyA), [
          (pubkey: _reactionIdA, followedAt: 100),
        ]);
        expect(await db.myFollowersDao.followersOf(_pubkeyB), [
          (pubkey: _reactionIdB, followedAt: 150),
        ]);
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);

        await subscription.read().onDatabaseCleanup!(userPubkey: _pubkeyA);

        expect(await checkpoints.read(_pubkeyA), (
          full: null,
          incremental: null,
          attempt: null,
          fullAttempt: null,
        ));
        expect(await checkpoints.read(_pubkeyB), (
          full: 789,
          incremental: 789,
          attempt: 900,
          fullAttempt: 900,
        ));
        expect(await db.myFollowersDao.followersOf(_pubkeyA), isEmpty);
        expect(await db.myFollowersDao.followersOf(_pubkeyB), [
          (pubkey: _reactionIdB, followedAt: 150),
        ]);
      },
    );

    for (final incremental in [false, true]) {
      test(
        'cleanup rejects a late ${incremental ? 'incremental' : 'full'} '
        'follower response before auth identity changes',
        () async {
          registerFallbackValue(<Filter>[]);
          final client = _MockNostrClient();
          when(() => client.publicKey).thenReturn(_pubkeyA);
          when(() => client.hasKeys).thenReturn(true);
          final started = Completer<void>();
          final response = Completer<List<Event>>();
          when(() => client.queryEvents(any())).thenAnswer((_) {
            if (!started.isCompleted) started.complete();
            return response.future;
          });
          when(() => client.readEvents(any(), requireAllRelaysSettled: true))
              .thenAnswer((_) async {
                if (!started.isCompleted) started.complete();
                return QueryResult(
                  events: await response.future,
                  endedBy: QueryEnd.complete,
                );
              });
          final repository = FollowRepository(
            nostrClient: client,
            myFollowersDao: db.myFollowersDao,
            indexerRelayUrls: const [],
            nowSeconds: () => 1700000000,
          );
          addTearDown(repository.dispose);
          activeFollowerRepository = repository;
          container.read(followRepositoryProvider);
          final checkpoints = MyFollowersSyncState();
          if (incremental) await checkpoints.stampFull(_pubkeyA, 1699999000);
          final sync = repository.syncMyFollowers();
          await started.future;
          final subscription = container.listen(
            userDataCleanupServiceProvider,
            (_, _) {},
          );
          addTearDown(subscription.close);
          await subscription.read().onDatabaseCleanup!(userPubkey: _pubkeyA);
          // The old signer remains usable throughout cleanup. It must not
          // authorize a late read to restore deleted rows or preferences.
          expect(client.publicKey, _pubkeyA);
          response.complete([
            Event(
              _pubkeyB,
              EventKind.contactList,
              [
                ['p', _pubkeyA],
              ],
              '',
              createdAt: 1699999900,
            ),
          ]);
          await sync;
          expect(await db.myFollowersDao.followersOf(_pubkeyA), isEmpty);
          expect(await checkpoints.read(_pubkeyA), (
            full: null,
            incremental: null,
            attempt: null,
            fullAttempt: null,
          ));
          await repository.syncMyFollowers();
          expect(await db.myFollowersDao.followersOf(_pubkeyA), isEmpty);
        },
      );
    }

    test(
      'follower cache cleanup failure does not skip account history cleanup',
      () async {
        await db.seenVideosDao.markSeenBatch([
          const SeenVideoRow(
            videoId: _reactionIdA,
            firstSeenAt: 100,
            lastSeenAt: 100,
          ),
        ]);
        await db.customStatement('DROP TABLE my_followers');
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        await subscription.read().onDatabaseCleanup!(userPubkey: _pubkeyA);
        expect(await db.seenVideosDao.getAll(), isEmpty);
      },
    );

    test(
      'destructive account deletion reports follower cache cleanup failure',
      () async {
        await db.customStatement('DROP TABLE my_followers');
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        await expectLater(
          subscription.read().onDatabaseCleanup!(
            userPubkey: _pubkeyA,
            deleteUserData: true,
          ),
          throwsA(isA<SqliteException>()),
        );
      },
    );

    test(
      'deleting an inactive account clears its my_followers rows and keeps the active account',
      () async {
        final checkpoints = MyFollowersSyncState();
        await checkpoints.stampFull(_pubkeyA, 123);
        await checkpoints.stampFull(_pubkeyB, 789);
        await db.myFollowersDao.upsertAll(
          ownerPubkey: _pubkeyA,
          followers: [(pubkey: _reactionIdA, followedAt: 100)],
          seenAt: 200,
        );
        await db.myFollowersDao.upsertAll(
          ownerPubkey: _pubkeyB,
          followers: [(pubkey: _reactionIdB, followedAt: 150)],
          seenAt: 200,
        );
        expect(await db.myFollowersDao.followersOf(_pubkeyA), [
          (pubkey: _reactionIdA, followedAt: 100),
        ]);
        expect((await checkpoints.read(_pubkeyA)).full, 123);
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);

        await subscription.read().onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: true,
          preserveActiveSession: true,
        );

        expect(await db.myFollowersDao.followersOf(_pubkeyA), isEmpty);
        expect(await checkpoints.read(_pubkeyA), (
          full: null,
          incremental: null,
          attempt: null,
          fullAttempt: null,
        ));
        expect(await db.myFollowersDao.followersOf(_pubkeyB), [
          (pubkey: _reactionIdB, followedAt: 150),
        ]);
        expect((await checkpoints.read(_pubkeyB)).full, 789);
      },
    );

    test(
      'an account switch clears the departing account watch history',
      () async {
        // seen_videos has no owner column, so whatever is in it belongs to
        // whoever was last signed in. It also drives feed dedup, so inheriting
        // it hides videos the incoming account has never seen (#8314).
        await db.seenVideosDao.markSeenBatch([
          SeenVideoRow(
            videoId: _reactionIdA,
            firstSeenAt: DateTime.now().millisecondsSinceEpoch,
            lastSeenAt: DateTime.now().millisecondsSinceEpoch,
          ),
        ]);
        expect(
          await db.seenVideosDao.getAll(),
          hasLength(1),
          reason:
              'the departing account must actually have watch history, '
              'otherwise this test passes on an empty table',
        );

        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        final service = subscription.read();

        await service.onDatabaseCleanup!(userPubkey: _pubkeyA);

        expect(await db.seenVideosDao.getAll(), isEmpty);
      },
    );

    group('a sign-out whose DM cleanup fails (#8587)', () {
      // Watch history has no owner column: whatever survives the sign-out is
      // read as the next account's own.
      Future<void> seedDepartingWatchHistory() async {
        final now = DateTime.now().millisecondsSinceEpoch;
        await db.seenVideosDao.markSeenBatch([
          SeenVideoRow(
            videoId: _reactionIdA,
            firstSeenAt: now,
            lastSeenAt: now,
          ),
        ]);
        expect(await db.seenVideosDao.getAll(), hasLength(1));
      }

      UserDataCleanupService readService() {
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        return subscription.read();
      }

      test('still clears the shared stores when DM listening cannot be '
          'stopped', () async {
        await seedDepartingWatchHistory();
        when(
          () => dmRepository.stopListening(),
        ).thenThrow(StateError('relay subscription close failed'));
        final service = readService();
        container.read(dmRepositoryProvider);

        await service.clearUserSpecificData(
          reason: 'explicit_logout',
          userPubkey: _pubkeyA,
        );

        expect(await db.seenVideosDao.getAll(), isEmpty);
      });

      test('still clears the shared stores when the DM tables cannot be '
          'cleared', () async {
        await seedDepartingWatchHistory();
        await db.customStatement('DROP TABLE direct_messages');

        await readService().clearUserSpecificData(
          reason: 'explicit_logout',
          userPubkey: _pubkeyA,
        );

        expect(await db.seenVideosDao.getAll(), isEmpty);
      });

      test(
        'a failed account switch still stops at its first failure',
        () async {
          await seedDepartingWatchHistory();
          await db.customStatement('DROP TABLE direct_messages');

          await expectLater(
            readService().clearUserSpecificData(
              reason: 'identity_change',
              isIdentityChange: true,
              userPubkey: _pubkeyA,
            ),
            throwsA(isA<UserDataCleanupException>()),
          );

          expect(await db.seenVideosDao.getAll(), hasLength(1));
        },
      );
    });

    test('onSharedStoresCleanup tries every store and reports the first '
        'failure (#8587)', () async {
      var preferenceResets = 0;
      final failing = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
          dmRepositoryProvider.overrideWithValue(dmRepository),
          openVineImageCacheClearProvider.overrideWithValue(() async {}),
          seenVideosClearProvider.overrideWithValue(
            () async => throw StateError('watch history unavailable'),
          ),
          accountScopedPreferenceServicesResetProvider.overrideWithValue(
            () async => preferenceResets++,
          ),
        ],
      );
      addTearDown(failing.dispose);
      final subscription = failing.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);

      await expectLater(
        subscription.read().onSharedStoresCleanup!(),
        throwsA(isA<StateError>()),
      );
      expect(preferenceResets, 1);
    });

    group('onDepartedAccountDmCleanup (#8587)', () {
      test("deletes only the departed account's DM rows", () async {
        for (final (id, owner) in [
          ('dm-a', _pubkeyA),
          ('dm-b', _pubkeyB),
        ]) {
          final inserted = await db.directMessagesDao.insertMessage(
            id: id,
            conversationId: _dmConversationId,
            senderPubkey: _pubkeyB,
            content: 'kept until its owner signs out',
            createdAt: 1700000000,
            giftWrapId: 'wrap-$id',
            ownerPubkey: owner,
          );
          expect(inserted, isTrue);
        }
        await db.conversationsDao.upsertConversation(
          id: _dmConversationId,
          participantPubkeys: _pubkeyB,
          isGroup: false,
          createdAt: 1700000000,
          lastMessageTimestamp: 1700000000,
          ownerPubkey: _pubkeyA,
        );
        for (final owner in [_pubkeyA, _pubkeyB]) {
          await db.pendingGiftWrapsDao.recordFailedDecrypt(
            giftWrapId: 'pending-$owner',
            ownerPubkey: owner,
            rawJson: '{}',
            createdAt: 1700000000,
          );
          await db.processedGiftWrapsDao.record(
            giftWrapId: 'processed-$owner',
            ownerPubkey: owner,
          );
          await db.dmReactionsDao.upsertIncoming(
            id: 'reaction-$owner',
            conversationId: _dmConversationId,
            targetMessageId: 'dm-a',
            targetMessageAuthor: _pubkeyB,
            reactorPubkey: _pubkeyB,
            emoji: '😂',
            createdAt: 1700000000,
            giftWrapId: 'reaction-wrap-$owner',
            ownerPubkey: owner,
          );
        }
        // An unpublished own reaction is the outgoing queue, not a cache.
        await db.dmReactionsDao.insertOwnReactionSuperseding(
          placeholderId: 'queued-reaction',
          conversationId: _dmConversationId,
          targetMessageId: 'dm-a',
          targetMessageAuthor: _pubkeyB,
          reactorPubkey: _pubkeyA,
          emoji: '😂',
          createdAt: 1700000000,
          ownerPubkey: _pubkeyA,
          rumorEventJson: '{"id":"queued-reaction"}',
        );
        await DmSyncState(prefs).markHistoryDrainComplete(_pubkeyA);
        expect(DmSyncState(prefs).historyDrainComplete(_pubkeyA), isTrue);
        final now = DateTime.now().millisecondsSinceEpoch;
        await db.seenVideosDao.markSeenBatch([
          SeenVideoRow(
            videoId: _reactionIdA,
            firstSeenAt: now,
            lastSeenAt: now,
          ),
        ]);
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        container.read(dmRepositoryProvider);

        await subscription.read().onDepartedAccountDmCleanup!(_pubkeyA);

        final owners = [
          for (final row in await db.select(db.directMessages).get())
            row.ownerPubkey,
        ];
        expect(owners, [_pubkeyB]);
        expect(await db.pendingGiftWrapsDao.countForOwner(_pubkeyA), 0);
        expect(await db.pendingGiftWrapsDao.countForOwner(_pubkeyB), 1);
        expect(
          [
            for (final row in await db.select(db.processedGiftWraps).get())
              row.ownerPubkey,
          ],
          [_pubkeyB],
        );
        expect(
          [
            for (final row in await db.select(db.dmMessageReactions).get())
              row.id,
          ],
          unorderedEquals(['reaction-$_pubkeyB', 'queued-reaction']),
        );
        // Deleted rows under a kept cursor would never download again.
        expect(DmSyncState(prefs).historyDrainComplete(_pubkeyA), isFalse);
        // Its conversation keeps its read state and the IDs of the messages
        // it lost, as on any sign-out.
        final conversation = (await db.select(db.conversations).get()).single;
        expect(conversation.ownerPubkey, _pubkeyA);
        expect(conversation.lastReadTimestamp, 1700000000);
        expect(jsonDecode(conversation.retainedMessageIds!), ['dm-a']);
        expect(await db.seenVideosDao.getAll(), hasLength(1));
        verifyNever(() => dmRepository.stopListening());
      });
    });

    group('a queued delete for everyone (#9772)', () {
      /// The retractions the sender still sees in the thread: the queue.
      const queued = ['r-pending', 'r-unconfirmed', 'r-blocked'];

      Future<void> insert(
        String id, {
        required String sender,
        required String? owner,
      }) async {
        final inserted = await db.directMessagesDao.insertMessage(
          id: id,
          conversationId: _dmConversationId,
          senderPubkey: sender,
          content: 'message $id',
          createdAt: 1700000000,
          giftWrapId: 'wrap-$id-$owner',
          ownerPubkey: owner,
        );
        expect(inserted, isTrue);
      }

      Future<void> retract(String id, {String? owner = _pubkeyA}) async {
        final queuedRow = await db.directMessagesDao.markMessageDeletionPending(
          id,
          deletionRumorJson: '{"kind":5,"e":"$id"}',
          ownerPubkey: owner,
        );
        expect(queuedRow, isTrue);
      }

      /// Account A's DM rows in every state a switch has to tell apart, and
      /// one row of account B's.
      Future<void> seed() async {
        for (final id in [
          ...queued,
          'r-sent',
          'own-message',
        ]) {
          await insert(id, sender: _pubkeyA, owner: _pubkeyA);
        }
        await insert('from-peer', sender: _pubkeyB, owner: _pubkeyA);
        await insert('r-legacy', sender: _pubkeyA, owner: '');
        await insert('b-message', sender: _pubkeyA, owner: _pubkeyB);
        for (final id in [...queued, 'r-sent']) {
          await retract(id);
        }
        await retract('r-legacy', owner: '');
        final dao = db.directMessagesDao;
        expect(
          await dao.markMessageDeletionUnconfirmed(
            'r-unconfirmed',
            ownerPubkey: _pubkeyA,
          ),
          isTrue,
        );
        expect(
          await dao.markMessageDeletionBlocked(
            'r-blocked',
            restoreToThread: true,
            ownerPubkey: _pubkeyA,
          ),
          isTrue,
        );
        expect(
          await dao.markMessageDeletionSent('r-sent', ownerPubkey: _pubkeyA),
          isTrue,
        );
        await db.conversationsDao.upsertConversation(
          id: _dmConversationId,
          participantPubkeys: jsonEncode([_pubkeyA, _pubkeyB]),
          isGroup: false,
          createdAt: 1700000000,
          lastMessageTimestamp: 1700000000,
          ownerPubkey: _pubkeyA,
        );
        expect(
          [
            for (final row in await dao.getRetryableOwnMessageDeletions(
              ownerPubkey: _pubkeyA,
            ))
              row.id,
          ],
          unorderedEquals(['r-pending', 'r-unconfirmed', 'r-legacy']),
          reason: 'precondition: the retry sweep has work for account A',
        );
      }

      Future<List<DirectMessageRow>> rowsOwnedBy(String owner) async => [
        for (final row in await db.select(db.directMessages).get())
          if (row.ownerPubkey == owner) row,
      ];

      /// [unattributedLeft] is the departed-account path, which never touches
      /// unattributed rows because another session may be live (#8587).
      Future<void> expectQueueKeptForA({bool unattributedLeft = false}) async {
        final kept = await rowsOwnedBy(_pubkeyA);
        expect(
          [for (final row in kept) row.id],
          unorderedEquals(queued),
          reason:
              "the leaving account's queued retractions are its only copy "
              'of the kind-5 it still has to send',
        );
        for (final row in kept) {
          expect(row.deletionRumorJson, equals('{"kind":5,"e":"${row.id}"}'));
        }
        expect(
          [
            for (final row
                in await db.directMessagesDao.getRetryableOwnMessageDeletions(
                  ownerPubkey: _pubkeyA,
                ))
              row.id,
          ],
          unorderedEquals([
            'r-pending',
            'r-unconfirmed',
            if (unattributedLeft) 'r-legacy',
          ]),
        );
        expect(
          [for (final row in await rowsOwnedBy('')) row.id],
          unattributedLeft ? equals(['r-legacy']) : isEmpty,
          reason: 'an unattributed row never crosses an account boundary',
        );
        expect(
          [for (final row in await rowsOwnedBy(_pubkeyB)) row.id],
          equals(['b-message']),
        );
      }

      test('survives a plain account switch', () async {
        await seed();
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);

        await subscription.read().onDatabaseCleanup!(userPubkey: _pubkeyA);

        await expectQueueKeptForA();
      });

      test('survives a sign-out finished at a later sign-in', () async {
        await seed();
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);

        await subscription.read().onDepartedAccountDmCleanup!(_pubkeyA);

        await expectQueueKeptForA(unattributedLeft: true);
      });

      test('is swept once the account is no longer on the device', () async {
        await seed();
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        await subscription.read().onDatabaseCleanup!(userPubkey: _pubkeyA);
        expect(
          [for (final row in await rowsOwnedBy(_pubkeyA)) row.id],
          unorderedEquals(queued),
          reason: 'precondition: the switch kept the queue',
        );
        await prefs.setString(
          kKnownAccountsKey,
          jsonEncode([
            KnownAccount(
              pubkeyHex: _pubkeyB,
              authSource: AuthenticationSource.importedKeys,
              addedAt: DateTime.utc(2026),
              lastUsedAt: DateTime.utc(2026),
            ).toJson(),
          ]),
        );
        await prefs.setString('current_user_pubkey_hex', _pubkeyB);

        await subscription.read().sweepRowsOfUnknownAccounts();

        expect(await rowsOwnedBy(_pubkeyA), isEmpty);
        expect(
          [for (final row in await rowsOwnedBy(_pubkeyB)) row.id],
          equals(['b-message']),
        );
      });

      for (final removal in ['erase', 'forget']) {
        test('goes with the account on $removal', () async {
          await seed();
          final subscription = container.listen(
            userDataCleanupServiceProvider,
            (_, _) {},
          );
          addTearDown(subscription.close);

          await subscription.read().onDatabaseCleanup!(
            userPubkey: _pubkeyA,
            deleteUserData: removal == 'erase',
            forgetAccount: removal == 'forget',
          );

          expect(await rowsOwnedBy(_pubkeyA), isEmpty);
          expect(
            [for (final row in await rowsOwnedBy(_pubkeyB)) row.id],
            equals(['b-message']),
          );
        });
      }
    });

    test(
      'an account switch clears live watch history before it can be saved',
      () async {
        final oldMetrics = SeenVideoMetrics(
          videoId: _reactionIdA,
          firstSeenAt: DateTime.now(),
          lastSeenAt: DateTime.now(),
        );
        await prefs.setString(
          SeenVideosService.seenVideosMetricsStorageKey,
          jsonEncode([oldMetrics.toJson()]),
        );
        final seenVideos = container.read(seenVideosServiceProvider);
        await seenVideos.initialize();
        expect(seenVideos.hasSeenVideo(_reactionIdA), isTrue);

        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        await subscription.read().onDatabaseCleanup!(userPubkey: _pubkeyA);

        expect(seenVideos.hasSeenVideo(_reactionIdA), isFalse);
        await seenVideos.recordVideoView(_reactionIdB);
        expect(
          prefs.getString(SeenVideosService.seenVideosMetricsStorageKey),
          isNot(contains(_reactionIdA)),
        );
      },
    );

    test(
      'an account switch resets the live Divine-host filter in place',
      () async {
        await prefs.setBool(
          DivineHostFilterService.showDivineHostedOnlyStorageKey,
          false,
        );
        final hostFilterSubscription = container.listen(
          divineHostFilterServiceProvider,
          (_, _) {},
        );
        addTearDown(hostFilterSubscription.close);
        final departingService = hostFilterSubscription.read();
        expect(departingService.showDivineHostedOnly, isFalse);
        var notifications = 0;
        departingService.addListener(() => notifications++);

        final cleanupSubscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(cleanupSubscription.close);
        await cleanupSubscription.read().clearUserSpecificData(
          isIdentityChange: true,
          userPubkey: _pubkeyA,
        );

        final incomingService = container.read(divineHostFilterServiceProvider);
        expect(incomingService, same(departingService));
        expect(incomingService.showDivineHostedOnly, isTrue);
        expect(notifications, equals(1));
      },
    );

    test(
      'an account switch resets the live provenance filter in place',
      () async {
        await prefs.setBool(
          VideoProvenanceFilterService.showVerifiedOnlyStorageKey,
          true,
        );
        final provenanceFilter = container.read(
          videoProvenanceFilterServiceProvider,
        );
        expect(provenanceFilter.showVerifiedOnly, isTrue);
        var notifications = 0;
        provenanceFilter.addListener(() => notifications++);

        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        await subscription.read().clearUserSpecificData(
          isIdentityChange: true,
          userPubkey: _pubkeyA,
        );

        expect(
          container.read(videoProvenanceFilterServiceProvider),
          same(provenanceFilter),
        );
        expect(provenanceFilter.showVerifiedOnly, isFalse);
        expect(notifications, equals(1));
      },
    );

    test('an account switch resets the live content filter in place', () async {
      final contentFilter = container.read(contentFilterServiceProvider);
      await contentFilter.initialized;
      await contentFilter.setPreference(
        ContentLabel.spoiler,
        ContentFilterPreference.hide,
      );
      expect(
        contentFilter.getPreference(ContentLabel.spoiler),
        ContentFilterPreference.hide,
      );
      var notifications = 0;
      contentFilter.addListener(() => notifications++);

      final subscription = container.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      await subscription.read().clearUserSpecificData(
        isIdentityChange: true,
        userPubkey: _pubkeyA,
      );

      expect(container.read(contentFilterServiceProvider), same(contentFilter));
      expect(
        contentFilter.getPreference(ContentLabel.spoiler),
        ContentFilterPreference.warn,
      );
      expect(notifications, equals(1));
    });

    test('account switch resets the live content language', () async {
      final language = container.read(languagePreferenceServiceProvider);
      await language.initialize();
      await language.setContentLanguage('es');
      expect(language.declaredContentLanguage, 'es');
      var notifications = 0;
      language.addListener(() => notifications++);

      final subscription = container.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      await subscription.read().clearUserSpecificData(
        isIdentityChange: true,
        userPubkey: _pubkeyA,
      );

      expect(container.read(languagePreferenceServiceProvider), same(language));
      expect(language.declaredContentLanguage, isNull);
      expect(notifications, equals(1));
    });

    test('account switch preserves owner-scoped personal events', () async {
      await db.personalEventsDao.upsertPersonalEvent(
        _personalEvent(_pubkeyA, 1700000000),
      );
      await db.personalEventsDao.upsertPersonalEvent(
        _personalEvent(_pubkeyB, 1700000001),
      );
      final subscription = container.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);

      await subscription.read().clearUserSpecificData(
        isIdentityChange: true,
        userPubkey: _pubkeyA,
      );

      expect(await db.personalEventsDao.countForOwner(_pubkeyA), 1);
      expect(await db.personalEventsDao.countForOwner(_pubkeyB), 1);
    });

    test("direct clear removes only the requested owner's events", () async {
      await db.personalEventsDao.upsertPersonalEvent(
        _personalEvent(_pubkeyA, 1700000000),
      );
      await db.personalEventsDao.upsertPersonalEvent(
        _personalEvent(_pubkeyB, 1700000001),
      );
      expect(await db.personalEventsDao.countForOwner(_pubkeyA), 1);
      expect(await db.personalEventsDao.countForOwner(_pubkeyB), 1);

      await container.read(personalEventCacheClearProvider)(_pubkeyA);

      expect(await db.personalEventsDao.countForOwner(_pubkeyA), 0);
      expect(await db.personalEventsDao.countForOwner(_pubkeyB), 1);
    });

    test('clears every account when there is no departing pubkey', () async {
      await db.personalEventsDao.upsertPersonalEvent(
        _personalEvent(_pubkeyA, 1700000000),
      );
      await db.personalEventsDao.upsertPersonalEvent(
        _personalEvent(_pubkeyB, 1700000001),
      );
      expect(await db.personalEventsDao.countForOwner(_pubkeyB), 1);

      await container.read(personalEventCacheClearProvider)(null);

      expect(await db.personalEventsDao.countForOwner(_pubkeyA), 0);
      expect(await db.personalEventsDao.countForOwner(_pubkeyB), 0);
    });

    test(
      'destructive cleanup purges only the departing user personal events',
      () async {
        await db.personalEventsDao.upsertPersonalEvent(
          _personalEvent(_pubkeyA, 1700000000),
        );
        await db.personalEventsDao.upsertPersonalEvent(
          _personalEvent(_pubkeyB, 1700000001),
        );
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);

        await subscription.read().onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: true,
        );

        expect(await db.personalEventsDao.countForOwner(_pubkeyA), 0);
        expect(await db.personalEventsDao.countForOwner(_pubkeyB), 1);
      },
    );

    test(
      'destructive cleanup stops when personal-event cleanup fails',
      () async {
        final failure = StateError('cache cleanup failed');
        container.dispose();
        container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
            dmRepositoryProvider.overrideWithValue(dmRepository),
            openVineImageCacheClearProvider.overrideWithValue(() async {}),
            uploadManagerProvider.overrideWithValue(uploadManager),
            personalEventCacheClearProvider.overrideWithValue((_) async {
              throw failure;
            }),
          ],
        );
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);

        await expectLater(
          subscription.read().onDatabaseCleanup!(
            userPubkey: _pubkeyA,
            deleteUserData: true,
          ),
          throwsA(same(failure)),
        );
      },
    );

    test('account switch resets the live audio-sharing consent', () async {
      final audio = container.read(audioSharingPreferenceServiceProvider);
      await audio.setAudioSharingEnabled(true);
      expect(audio.isAudioSharingEnabled, isTrue);

      final subscription = container.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      await subscription.read().clearUserSpecificData(
        isIdentityChange: true,
        userPubkey: _pubkeyA,
      );

      expect(
        container
            .read(audioSharingPreferenceServiceProvider)
            .isAudioSharingEnabled,
        isFalse,
      );
    });

    test('account switch resets the live custom sound library', () async {
      final sounds = await container.read(soundLibraryServiceProvider.future);
      await sounds.addCustomSound(
        model.VineSound(
          id: 'departing-sound',
          title: 'Custom sound',
          assetPath: '/local/sound.mp3',
          duration: const Duration(seconds: 2),
        ),
      );
      expect(sounds.customSounds, hasLength(1));
      expect(
        jsonDecode(prefs.getString(SoundLibraryService.customSoundsStorageKey)!)
            as List<dynamic>,
        hasLength(1),
      );

      final subscription = container.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      await subscription.read().clearUserSpecificData(
        isIdentityChange: true,
        userPubkey: _pubkeyA,
      );

      final incoming = await container.read(soundLibraryServiceProvider.future);
      expect(incoming, same(sounds));
      expect(incoming.customSounds, isEmpty);
      expect(
        prefs.containsKey(SoundLibraryService.customSoundsStorageKey),
        isFalse,
      );
      final reloaded = SoundLibraryService();
      await reloaded.loadCustomSounds();
      expect(reloaded.customSounds, isEmpty);
    });

    test("deleting an account drops only that account's queued work", () async {
      // These rows carry an owner and are filtered by it at flush, so they
      // never leaked into another account. They were simply never deleted
      // when their owner was removed (#8314). The assertion that matters is
      // the second one: the surviving account keeps its queue.
      Future<void> enqueueFor(String pubkey, String suffix) async {
        await db.pendingViewEventsDao.enqueue(
          PendingViewEvent(
            id: 'view_$suffix',
            videoId: _reactionIdA,
            videoPubkey: _pubkeyB,
            userPubkey: pubkey,
            watchDurationMs: 1000,
            trafficSource: 'feed',
            status: PendingViewEventStatus.pending,
            createdAt: DateTime.now(),
          ),
        );
        await db.pendingProductEventsDao.enqueue(
          PendingProductEvent(
            id: 'product_$suffix',
            eventName: 'video_view',
            payloadJson: '{}',
            status: PendingProductEventStatus.pending,
            createdAt: DateTime.now(),
            ownerPubkey: pubkey,
          ),
        );
      }

      await enqueueFor(_pubkeyA, 'a');
      await enqueueFor(_pubkeyB, 'b');

      final subscription = container.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      final service = subscription.read();

      await service.onDatabaseCleanup!(
        userPubkey: _pubkeyA,
        deleteUserData: true,
      );

      expect(await db.pendingViewEventsDao.getById('view_a'), isNull);
      expect(await db.pendingProductEventsDao.getById('product_a'), isNull);
      expect(
        await db.pendingViewEventsDao.getById('view_b'),
        isNotNull,
        reason: "the surviving account's queued views must be untouched",
      );
      expect(
        await db.pendingProductEventsDao.getById('product_b'),
        isNotNull,
        reason:
            "the surviving account's queued product events must be "
            'untouched',
      );
    });

    test(
      "deleting an account drops only that account's Concord room data",
      () async {
        // Concord rows hold the account's signed seals and its unsent outbox,
        // so they must not outlive the account. A plain switch keeps them,
        // like the DM tables.
        for (final pubkey in [_pubkeyA, _pubkeyB]) {
          await db.concordStoreDao.put(
            account: pubkey,
            scope: 'wss://relay.example/general',
            key: 'sealed',
            value: '{}',
          );
        }
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        final service = subscription.read();

        await service.onDatabaseCleanup!(userPubkey: _pubkeyA);
        expect(
          await db.concordStoreDao.get(
            account: _pubkeyA,
            scope: 'wss://relay.example/general',
            key: 'sealed',
          ),
          isNotNull,
          reason: 'a plain switch keeps the room data',
        );

        await service.onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: true,
        );
        expect(
          await db.concordStoreDao.get(
            account: _pubkeyA,
            scope: 'wss://relay.example/general',
            key: 'sealed',
          ),
          isNull,
        );
        expect(
          await db.concordStoreDao.get(
            account: _pubkeyB,
            scope: 'wss://relay.example/general',
            key: 'sealed',
          ),
          isNotNull,
          reason: "the surviving account's room data must be untouched",
        );
      },
    );

    test(
      'deleting an account clears only its sound request workflow',
      () async {
        for (final owner in [_pubkeyA, _pubkeyB]) {
          await db.soundRequestStateDao.writeAccount(owner, {
            'jobs': {'pending': '{}'},
          });
        }
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        final service = subscription.read();
        await service.onDatabaseCleanup!(userPubkey: _pubkeyA);
        expect(
          await db.soundRequestStateDao.readAccount(_pubkeyA),
          hasLength(1),
        );
        await service.onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: true,
        );
        expect(await db.soundRequestStateDao.readAccount(_pubkeyA), isEmpty);
        expect(
          await db.soundRequestStateDao.readAccount(_pubkeyB),
          hasLength(1),
        );
      },
    );

    test('non-destructive cleanup preserves pending uploads', () async {
      final subscription = container.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      final service = subscription.read();

      expect(service.onDatabaseCleanup, isNotNull);
      await service.onDatabaseCleanup!(userPubkey: _pubkeyA);

      expect(
        Hive.box<hive_model.PendingUpload>('pending_uploads').values,
        isEmpty,
      );
    });

    PendingReport reportFor(String id, String pubkey) => PendingReport(
      reportId: id,
      userPubkey: pubkey,
      eventJson: '{}',
      zendeskPayload: '{}',
      createdAt: DateTime.utc(2026),
    );

    test(
      'destructive cleanup purges the departing user pending reports (#8053)',
      () async {
        await db.pendingReportsDao.enqueue(reportFor('ra', _pubkeyA));
        await db.pendingReportsDao.enqueue(reportFor('rb', _pubkeyB));

        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        final service = subscription.read();

        expect(service.onDatabaseCleanup, isNotNull);
        await service.onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: true,
        );

        expect(await db.pendingReportsDao.getById('ra'), isNull);
        expect(
          await db.pendingReportsDao.getById('rb'),
          isNotNull,
          reason: 'only the departing account queue is purged',
        );
      },
    );

    ScheduledPost scheduledPostFor(String eventId, String pubkey) =>
        ScheduledPost(
          eventId: eventId,
          ownerPubkey: pubkey,
          draftId: 'draft-$eventId',
          kind: 34236,
          signedEventJson: '{}',
          publishAt: 1790000000,
          createdAt: DateTime.utc(2026),
        );

    test(
      "destructive cleanup purges the departing user's scheduled posts",
      () async {
        await db.scheduledPostsDao.enqueue(scheduledPostFor('sa', _pubkeyA));
        await db.scheduledPostsDao.enqueue(scheduledPostFor('sb', _pubkeyB));

        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        final service = subscription.read();

        expect(service.onDatabaseCleanup, isNotNull);
        await service.onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: true,
        );

        expect(
          await db.scheduledPostsDao.getById('sa'),
          isNull,
          reason: "the removed account's signed events must not linger",
        );
        expect(
          await db.scheduledPostsDao.getById('sb'),
          isNotNull,
          reason: "another account's scheduled posts are untouched",
        );
      },
    );

    test('non-destructive cleanup preserves scheduled posts', () async {
      await db.scheduledPostsDao.enqueue(scheduledPostFor('sa', _pubkeyA));

      final subscription = container.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      final service = subscription.read();

      expect(service.onDatabaseCleanup, isNotNull);
      await service.onDatabaseCleanup!(userPubkey: _pubkeyA);

      expect(
        await db.scheduledPostsDao.getById('sa'),
        isNotNull,
        reason: 'the relay still holds the post; signing back in shows it',
      );
    });

    Future<void> saveCaptionStyleFor(String id, String? pubkey) =>
        db.savedCaptionStylesDao.upsertStyle(
          id: id,
          name: 'Intro',
          style: '{}',
          createdAt: DateTime.utc(2026),
          ownerPubkey: pubkey,
        );

    test(
      "destructive cleanup drops only the departing user's saved caption "
      'styles (#7742)',
      () async {
        await saveCaptionStyleFor('style_a', _pubkeyA);
        await saveCaptionStyleFor('style_b', _pubkeyB);

        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        final service = subscription.read();

        await service.onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: true,
        );

        final remaining = await db.savedCaptionStylesDao.getStyles();
        expect(remaining.map((row) => row.id), ['style_b']);
      },
    );

    test('a plain account switch keeps saved caption styles (#7742)', () async {
      await saveCaptionStyleFor('style_a', _pubkeyA);

      final subscription = container.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      final service = subscription.read();

      await service.onDatabaseCleanup!(userPubkey: _pubkeyA);

      final remaining = await db.savedCaptionStylesDao.getStyles();
      expect(remaining.map((row) => row.id), ['style_a']);
    });

    test('sign-in claims ownerless saved caption styles (#7742)', () async {
      await saveCaptionStyleFor('style_legacy', null);
      await saveCaptionStyleFor('style_b', _pubkeyB);

      final subscription = container.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      final service = subscription.read();

      expect(service.onClaimLegacyRows, isNotNull);
      await service.onClaimLegacyRows!(_pubkeyA);

      final claimed = await db.savedCaptionStylesDao.getStyles(
        ownerPubkey: _pubkeyA,
      );
      expect(claimed.map((row) => row.id), ['style_legacy']);
      expect(claimed.single.ownerPubkey, _pubkeyA);
    });

    Future<void> saveTitleStyleFor(String id, String? pubkey) =>
        db.savedTitleStylesDao.upsertStyle(
          id: id,
          name: 'Intro',
          style: '{}',
          createdAt: DateTime.utc(2026),
          ownerPubkey: pubkey,
        );

    test(
      "destructive cleanup drops only the departing user's saved title "
      'styles (#7742)',
      () async {
        await saveTitleStyleFor('title_a', _pubkeyA);
        await saveTitleStyleFor('title_b', _pubkeyB);

        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        final service = subscription.read();

        await service.onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: true,
        );

        final remaining = await db.savedTitleStylesDao.getStyles();
        expect(remaining.map((row) => row.id), ['title_b']);
      },
    );

    test('a plain account switch keeps saved title styles (#7742)', () async {
      await saveTitleStyleFor('title_a', _pubkeyA);

      final subscription = container.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      final service = subscription.read();

      await service.onDatabaseCleanup!(userPubkey: _pubkeyA);

      final remaining = await db.savedTitleStylesDao.getStyles();
      expect(remaining.map((row) => row.id), ['title_a']);
    });

    test('sign-in claims ownerless saved title styles (#7742)', () async {
      await saveTitleStyleFor('title_legacy', null);
      await saveTitleStyleFor('title_b', _pubkeyB);

      final subscription = container.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      final service = subscription.read();

      expect(service.onClaimLegacyRows, isNotNull);
      await service.onClaimLegacyRows!(_pubkeyA);

      final claimed = await db.savedTitleStylesDao.getStyles(
        ownerPubkey: _pubkeyA,
      );
      expect(claimed.map((row) => row.id), ['title_legacy']);
      expect(claimed.single.ownerPubkey, _pubkeyA);
    });

    Future<void> saveEffectStyleFor(String id, String? pubkey) =>
        db.savedEffectStylesDao.upsertStyle(
          id: id,
          name: 'Retro',
          style: '{}',
          createdAt: DateTime.utc(2026),
          ownerPubkey: pubkey,
        );

    test(
      "destructive cleanup drops only the departing user's saved effect "
      'styles (#11695)',
      () async {
        await saveEffectStyleFor('effects_a', _pubkeyA);
        await saveEffectStyleFor('effects_b', _pubkeyB);

        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        final service = subscription.read();

        await service.onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: true,
        );

        final remaining = await db.savedEffectStylesDao.getStyles();
        expect(remaining.map((row) => row.id), ['effects_b']);
      },
    );

    test('a plain account switch keeps saved effect styles (#11695)', () async {
      await saveEffectStyleFor('effects_a', _pubkeyA);

      final subscription = container.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      final service = subscription.read();

      await service.onDatabaseCleanup!(userPubkey: _pubkeyA);

      final remaining = await db.savedEffectStylesDao.getStyles();
      expect(remaining.map((row) => row.id), ['effects_a']);
    });

    test('sign-in claims ownerless saved effect styles (#11695)', () async {
      await saveEffectStyleFor('effects_legacy', null);
      await saveEffectStyleFor('effects_b', _pubkeyB);

      final subscription = container.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      final service = subscription.read();

      expect(service.onClaimLegacyRows, isNotNull);
      await service.onClaimLegacyRows!(_pubkeyA);

      final claimed = await db.savedEffectStylesDao.getStyles(
        ownerPubkey: _pubkeyA,
      );
      expect(claimed.map((row) => row.id), ['effects_legacy']);
      expect(claimed.single.ownerPubkey, _pubkeyA);
    });

    test('non-destructive cleanup preserves pending reports (#8053)', () async {
      await db.pendingReportsDao.enqueue(reportFor('ra', _pubkeyA));

      final subscription = container.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      final service = subscription.read();

      expect(service.onDatabaseCleanup, isNotNull);
      await service.onDatabaseCleanup!(userPubkey: _pubkeyA);

      expect(
        await db.pendingReportsDao.getById('ra'),
        isNotNull,
        reason: 'a plain switch must not drop an undelivered report',
      );
    });

    test(
      'database cleanup stops existing dm listener through cycle-safe port',
      () async {
        final fakeAuthProvider = Provider<Object>((ref) {
          ref.watch(userDataCleanupServiceProvider);
          return Object();
        });
        final cycleContainer = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
            openVineImageCacheClearProvider.overrideWithValue(() async {}),
            uploadManagerProvider.overrideWithValue(uploadManager),
            dmRepositoryProvider.overrideWith((ref) {
              ref.watch(fakeAuthProvider);
              return dmRepository;
            }),
          ],
        );
        addTearDown(cycleContainer.dispose);

        final cleanupSubscription = cycleContainer.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(cleanupSubscription.close);
        cycleContainer.read(dmRepositoryProvider);

        final service = cleanupSubscription.read();
        expect(service.onDatabaseCleanup, isNotNull);
        await service.onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: true,
        );

        verify(() => dmRepository.stopListening()).called(1);
      },
    );

    test('named account deletion preserves the active dm listener', () async {
      final subscription = container.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);

      await subscription.read().deleteAccountData(
        _pubkeyA,
        userNpub: _npubA,
        preserveActiveSession: true,
      );

      verifyNever(() => dmRepository.stopListening());
    });

    test(
      'signed-out account deletion clears device-wide media state',
      () async {
        var imageCacheClears = 0;
        final cleanupContainer = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
            dmRepositoryProvider.overrideWithValue(dmRepository),
            openVineImageCacheClearProvider.overrideWithValue(() async {
              imageCacheClears++;
            }),
            uploadManagerProvider.overrideWithValue(uploadManager),
          ],
        );
        addTearDown(cleanupContainer.dispose);
        final subscription = cleanupContainer.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        cleanupContainer.read(dmRepositoryProvider);

        await subscription.read().deleteAccountData(
          _pubkeyA,
          userNpub: _npubA,
          preserveActiveSession: false,
        );

        expect(imageCacheClears, 1);
        expect(
          cleanupContainer.read(adultMediaAccessRevocationVersionProvider),
          1,
        );
        verify(() => dmRepository.stopListening()).called(1);
      },
    );

    test('named account deletion propagates database failures', () async {
      final failureContainer = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
          dmRepositoryProvider.overrideWithValue(dmRepository),
          openVineImageCacheClearProvider.overrideWithValue(() async {}),
          accountUploadsStopProvider.overrideWithValue((_) async => const []),
          pendingUploadOwnerCleanupProvider.overrideWithValue(
            (_) async => throw StateError('delete failed'),
          ),
        ],
      );
      addTearDown(failureContainer.dispose);
      final subscription = failureContainer.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      final service = subscription.read();

      await expectLater(
        service.deleteAccountData(
          _pubkeyA,
          userNpub: _npubA,
          preserveActiveSession: true,
        ),
        throwsA(isA<StateError>()),
      );
    });

    test(
      'database cleanup does not build dm repository just to stop it',
      () async {
        var dmRepositoryBuilt = false;
        final fakeAuthProvider = Provider<Object>((ref) {
          ref.watch(userDataCleanupServiceProvider);
          return Object();
        });
        final cycleContainer = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
            openVineImageCacheClearProvider.overrideWithValue(() async {}),
            uploadManagerProvider.overrideWithValue(uploadManager),
            dmRepositoryProvider.overrideWith((ref) {
              dmRepositoryBuilt = true;
              ref.watch(fakeAuthProvider);
              return dmRepository;
            }),
          ],
        );
        addTearDown(cycleContainer.dispose);

        final cleanupSubscription = cycleContainer.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(cleanupSubscription.close);

        final service = cleanupSubscription.read();
        expect(service.onDatabaseCleanup, isNotNull);
        await service.onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: true,
        );

        expect(dmRepositoryBuilt, isFalse);
        verifyNever(() => dmRepository.stopListening());
      },
    );

    Future<void> seedDmReaction({
      required String id,
      required String ownerPubkey,
    }) {
      return db.dmReactionsDao.upsertIncoming(
        id: id,
        conversationId: _dmConversationId,
        targetMessageId: _dmTargetMessageId,
        targetMessageAuthor: _pubkeyB,
        reactorPubkey: _pubkeyB,
        emoji: '😂',
        createdAt: 1_700_000_000,
        giftWrapId: id,
        ownerPubkey: ownerPubkey,
      );
    }

    Future<void> seedPendingOwnReaction({
      required String id,
      required String targetMessageId,
    }) async {
      await db.dmReactionsDao.insertOwnReactionSuperseding(
        placeholderId: id,
        conversationId: _dmConversationId,
        targetMessageId: targetMessageId,
        targetMessageAuthor: _pubkeyB,
        reactorPubkey: _pubkeyA,
        emoji: '😂',
        createdAt: 1_700_000_000,
        ownerPubkey: _pubkeyA,
        rumorEventJson: '{"id":"$id"}',
      );
    }

    Future<void> seedPendingOwnDeletion({
      required String id,
      required String targetMessageId,
    }) async {
      await seedPendingOwnReaction(id: id, targetMessageId: targetMessageId);
      await db.dmReactionsDao.markOwnDeletionPending(
        id: id,
        ownerPubkey: _pubkeyA,
        deletionRumorJson: '{"kind":5}',
      );
    }

    test(
      'destructive cleanup purges dm reactions for the departing user',
      () async {
        await seedDmReaction(id: _reactionIdA, ownerPubkey: _pubkeyA);
        await seedDmReaction(id: _reactionIdB, ownerPubkey: _pubkeyB);
        await seedPendingOwnReaction(
          id: _pendingReactionId,
          targetMessageId: _dmTargetMessageId,
        );
        await seedPendingOwnDeletion(
          id: _pendingDeletionId,
          targetMessageId: _dmSecondTargetMessageId,
        );

        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        final service = subscription.read();

        expect(service.onDatabaseCleanup, isNotNull);
        await service.onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: true,
        );

        expect(
          await db.dmReactionsDao.getById(
            id: _reactionIdA,
            ownerPubkey: _pubkeyA,
          ),
          isNull,
        );
        expect(
          await db.dmReactionsDao.getById(
            id: _pendingReactionId,
            ownerPubkey: _pubkeyA,
          ),
          isNull,
        );
        expect(
          await db.dmReactionsDao.getById(
            id: _pendingDeletionId,
            ownerPubkey: _pubkeyA,
          ),
          isNull,
        );
        expect(
          await db.dmReactionsDao.getById(
            id: _reactionIdB,
            ownerPubkey: _pubkeyB,
          ),
          isNotNull,
        );
      },
    );

    test(
      'non-destructive cleanup preserves retryable outgoing dm reactions',
      () async {
        await seedDmReaction(id: _reactionIdA, ownerPubkey: _pubkeyA);
        await seedPendingOwnReaction(
          id: _pendingReactionId,
          targetMessageId: _dmTargetMessageId,
        );
        await seedPendingOwnDeletion(
          id: _pendingDeletionId,
          targetMessageId: _dmSecondTargetMessageId,
        );

        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        final service = subscription.read();

        expect(service.onDatabaseCleanup, isNotNull);
        await service.onDatabaseCleanup!(userPubkey: _pubkeyA);

        expect(
          await db.dmReactionsDao.getById(
            id: _reactionIdA,
            ownerPubkey: _pubkeyA,
          ),
          isNull,
        );
        expect(
          await db.dmReactionsDao.getById(
            id: _pendingReactionId,
            ownerPubkey: _pubkeyA,
          ),
          isNotNull,
        );
        final deletion = await db.dmReactionsDao.getById(
          id: _pendingDeletionId,
          ownerPubkey: _pubkeyA,
        );
        expect(deletion, isNotNull);
        expect(deletion!.publishStatus, equals('deletion_pending'));
      },
    );

    group('dismissal account lifetime', () {
      final conversationId = '9' * 64;

      Future<void> rebuild(String owner) =>
          db.conversationsDao.upsertConversation(
            id: conversationId,
            participantPubkeys: jsonEncode([_pubkeyA, _pubkeyB]),
            isGroup: false,
            createdAt: 100,
            lastMessageTimestamp: 100,
            ownerPubkey: owner,
            isRead: false,
          );

      Future<bool> dismissed(String owner) async =>
          (await db.conversationsDao.getConversation(
            conversationId,
            ownerPubkey: owner,
          ))!.isDismissed;

      test(
        'sign-out, switch and removal from the device retain dismissal '
        'through history recovery',
        () async {
          await rebuild(_pubkeyA);
          await db.conversationsDao.setDismissed(
            conversationId,
            ownerPubkey: _pubkeyA,
            dismissed: true,
          );
          final subscription = container.listen(
            userDataCleanupServiceProvider,
            (_, _) {},
          );
          addTearDown(subscription.close);
          final cleanup = subscription.read().onDatabaseCleanup!;

          // Ordinary sign-out keeps the conversation row, dismissed and read
          // (#10276), and replayed history leaves it dismissed.
          await cleanup(userPubkey: _pubkeyA);
          final kept = (await db.conversationsDao.getConversation(
            conversationId,
            ownerPubkey: _pubkeyA,
          ))!;
          expect(kept.isDismissed, isTrue);
          expect(kept.isRead, isTrue);
          await rebuild(_pubkeyA);
          expect(await dismissed(_pubkeyA), isTrue);

          // Removing the account from the device deletes the cached row;
          // the account-lifetime marker restores dismissal on replay.
          await cleanup(userPubkey: _pubkeyA, forgetAccount: true);
          expect(
            await db.conversationsDao.getConversation(
              conversationId,
              ownerPubkey: _pubkeyA,
            ),
            isNull,
          );
          await rebuild(_pubkeyA);
          expect(await dismissed(_pubkeyA), isTrue);

          // Switch away, use a different account with the same conversation id,
          // then return and replay the first account's history.
          await cleanup(userPubkey: _pubkeyA);
          await rebuild(_pubkeyB);
          expect(await dismissed(_pubkeyB), isFalse);
          await cleanup(userPubkey: _pubkeyB);
          await rebuild(_pubkeyA);
          expect(await dismissed(_pubkeyA), isTrue);
        },
      );

      test(
        'explicit local-account deletion clears only that owner’s dismissal',
        () async {
          for (final owner in [_pubkeyA, _pubkeyB]) {
            await rebuild(owner);
            await db.conversationsDao.setDismissed(
              conversationId,
              ownerPubkey: owner,
              dismissed: true,
            );
          }
          final subscription = container.listen(
            userDataCleanupServiceProvider,
            (_, _) {},
          );
          addTearDown(subscription.close);
          await subscription.read().onDatabaseCleanup!(
            userPubkey: _pubkeyA,
            deleteUserData: true,
          );
          await rebuild(_pubkeyA);
          expect(await dismissed(_pubkeyA), isFalse);
          expect(await dismissed(_pubkeyB), isTrue);
        },
      );
    });

    // The removal tombstone is what keeps a removed conversation from being
    // rebuilt by relay replay (#7804). It is the one DM table deliberately
    // NOT wiped on a plain sign-out, so these two cases pin the gate: move
    // the clear out of the `deleteUserData` branch and every tombstone dies
    // on logout, silently regressing #7804 on the next history drain.
    test('non-destructive cleanup preserves removal tombstones', () async {
      await db.removedConversationsDao.record(
        conversationId: _dmConversationId,
        ownerPubkey: _pubkeyA,
        removedAt: 1700000000,
      );

      final subscription = container.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      final service = subscription.read();

      expect(service.onDatabaseCleanup, isNotNull);
      await service.onDatabaseCleanup!(userPubkey: _pubkeyA);

      expect(
        await db.removedConversationsDao.removedAtFor(
          conversationId: _dmConversationId,
          ownerPubkey: _pubkeyA,
        ),
        1700000000,
      );
    });

    test('destructive cleanup purges removal tombstones', () async {
      await db.removedConversationsDao.record(
        conversationId: _dmConversationId,
        ownerPubkey: _pubkeyA,
        removedAt: 1700000000,
      );
      await db.removedConversationsDao.record(
        conversationId: _dmConversationId,
        ownerPubkey: _pubkeyB,
        removedAt: 1700000000,
      );

      final subscription = container.listen(
        userDataCleanupServiceProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      final service = subscription.read();

      expect(service.onDatabaseCleanup, isNotNull);
      await service.onDatabaseCleanup!(
        userPubkey: _pubkeyA,
        deleteUserData: true,
      );

      expect(
        await db.removedConversationsDao.removedAtFor(
          conversationId: _dmConversationId,
          ownerPubkey: _pubkeyA,
        ),
        isNull,
      );
      // Owner-scoped: the other account's tombstone must survive.
      expect(
        await db.removedConversationsDao.removedAtFor(
          conversationId: _dmConversationId,
          ownerPubkey: _pubkeyB,
        ),
        1700000000,
      );
    });

    // The ids of messages removed with a conversation settle later retractions
    // of them (#8179). Like the tombstone they outlive a plain sign-out, so a
    // retraction that drains after the user signs back in is still settled.
    group('removed message ids', () {
      const messageIdA =
          'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
      const messageIdB =
          'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff';

      Future<void> seedRemovedMessage({
        required String messageId,
        required String ownerPubkey,
      }) async {
        final inserted = await db.directMessagesDao.insertMessage(
          id: messageId,
          conversationId: _dmConversationId,
          senderPubkey: _pubkeyB,
          content: 'removed with its conversation',
          createdAt: 1700000000,
          giftWrapId: 'wrap-$messageId',
          ownerPubkey: ownerPubkey,
        );
        expect(inserted, isTrue, reason: 'the fixture row must really exist');
        await db.removedMessageIdsDao.captureForConversations(
          conversationIds: [_dmConversationId],
          ownerPubkey: ownerPubkey,
          removedAt: 1700000001,
        );
      }

      test('non-destructive cleanup preserves them', () async {
        await seedRemovedMessage(messageId: messageIdA, ownerPubkey: _pubkeyA);

        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        final service = subscription.read();

        expect(service.onDatabaseCleanup, isNotNull);
        await service.onDatabaseCleanup!(userPubkey: _pubkeyA);

        expect(
          await db.removedMessageIdsDao.contains(
            rumorId: messageIdA,
            ownerPubkey: _pubkeyA,
          ),
          isTrue,
        );
      });

      test('destructive cleanup purges that owner only', () async {
        await seedRemovedMessage(messageId: messageIdA, ownerPubkey: _pubkeyA);
        await seedRemovedMessage(messageId: messageIdB, ownerPubkey: _pubkeyB);

        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        final service = subscription.read();

        expect(service.onDatabaseCleanup, isNotNull);
        await service.onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: true,
        );

        expect(
          await db.removedMessageIdsDao.contains(
            rumorId: messageIdA,
            ownerPubkey: _pubkeyA,
          ),
          isFalse,
        );
        expect(
          await db.removedMessageIdsDao.contains(
            rumorId: messageIdB,
            ownerPubkey: _pubkeyB,
          ),
          isTrue,
          reason: "the other account's ids must survive",
        );
      });
    });

    group('#7325 owner-scoped DM cleanup', () {
      Future<void> seedDm({
        required String messageId,
        required String conversationId,
        String? ownerPubkey,
      }) async {
        await db.conversationsDao.upsertConversation(
          id: conversationId,
          participantPubkeys: _pubkeyA,
          isGroup: false,
          createdAt: 1700000000,
          ownerPubkey: ownerPubkey,
        );
        await db.directMessagesDao.insertMessage(
          id: messageId,
          conversationId: conversationId,
          senderPubkey: _pubkeyA,
          content: 'hello',
          createdAt: 1700000000,
          giftWrapId: 'gw-$messageId',
          ownerPubkey: ownerPubkey,
        );
      }

      Future<int> dmCountFor(String? owner) async {
        final row = await db
            .customSelect(
              owner == null
                  ? 'SELECT COUNT(*) c FROM direct_messages '
                        'WHERE owner_pubkey IS NULL'
                  : 'SELECT COUNT(*) c FROM direct_messages '
                        'WHERE owner_pubkey = ?',
              variables: owner == null ? const [] : [Variable<String>(owner)],
            )
            .getSingle();
        return row.data['c']! as int;
      }

      Future<int> conversationCountFor(String? owner) async {
        final row = await db
            .customSelect(
              owner == null
                  ? 'SELECT COUNT(*) c FROM conversations '
                        'WHERE owner_pubkey IS NULL'
                  : 'SELECT COUNT(*) c FROM conversations '
                        'WHERE owner_pubkey = ?',
              variables: owner == null ? const [] : [Variable<String>(owner)],
            )
            .getSingle();
        return row.data['c']! as int;
      }

      UserDataCleanupService readService() {
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        return subscription.read();
      }

      test("a plain switch keeps the other account's DM history", () async {
        await seedDm(
          messageId: _dmTargetMessageId,
          conversationId: _dmConversationId,
          ownerPubkey: _pubkeyA,
        );
        await seedDm(
          messageId: _dmSecondTargetMessageId,
          conversationId: _reactionIdB,
          ownerPubkey: _pubkeyB,
        );

        // The two gift-wrap tables ride the same cleanup path. Their
        // ownerPubkey is non-nullable (pending) / claimed (processed), so a
        // scoped delete must be exhaustive for A and inert for B.
        await db.pendingGiftWrapsDao.recordFailedDecrypt(
          giftWrapId: 'gw-a',
          ownerPubkey: _pubkeyA,
          rawJson: '{}',
          createdAt: 1700000000,
        );
        await db.pendingGiftWrapsDao.recordFailedDecrypt(
          giftWrapId: 'gw-b',
          ownerPubkey: _pubkeyB,
          rawJson: '{}',
          createdAt: 1700000000,
        );
        await db.processedGiftWrapsDao.record(
          giftWrapId: 'pw-a',
          ownerPubkey: _pubkeyA,
        );
        await db.processedGiftWrapsDao.record(
          giftWrapId: 'pw-b',
          ownerPubkey: _pubkeyB,
        );

        await readService().onDatabaseCleanup!(userPubkey: _pubkeyA);

        expect(await dmCountFor(_pubkeyA), 0);
        // The conversation row stays: it carries A's read state, which a
        // re-download cannot restore on its own (#10276).
        expect(await conversationCountFor(_pubkeyA), 1);
        expect(await dmCountFor(_pubkeyB), 1);
        expect(await conversationCountFor(_pubkeyB), 1);
        expect(await db.pendingGiftWrapsDao.countForOwner(_pubkeyA), 0);
        expect(await db.pendingGiftWrapsDao.countForOwner(_pubkeyB), 1);
        expect(
          await db.processedGiftWrapsDao.count(),
          1,
          reason: "only B's processed-wrap row should survive",
        );
      });

      test(
        'named deletion preserves other owners and unattributed DM rows',
        () async {
          await seedDm(
            messageId: _dmTargetMessageId,
            conversationId: _dmConversationId,
            ownerPubkey: _pubkeyA,
          );
          await seedDm(
            messageId: _dmSecondTargetMessageId,
            conversationId: _reactionIdB,
            ownerPubkey: _pubkeyB,
          );
          await seedDm(
            messageId: _pendingDeletionId,
            conversationId: _reactionIdA,
            ownerPubkey: '',
          );
          await seedDm(
            messageId: _pendingReactionId,
            conversationId: _legacyNullConversationId,
          );
          expect(await dmCountFor(''), 2);
          expect(await conversationCountFor(''), 2);
          expect(await dmCountFor(null), 0);
          expect(await conversationCountFor(null), 0);

          await readService().deleteAccountData(
            _pubkeyA,
            userNpub: _npubA,
            preserveActiveSession: true,
          );

          expect(await dmCountFor(_pubkeyA), 0);
          expect(await dmCountFor(_pubkeyB), 1);
          expect(await dmCountFor(''), 2);
          expect(await dmCountFor(null), 0);
          expect(await conversationCountFor(_pubkeyA), 0);
          expect(await conversationCountFor(_pubkeyB), 1);
          expect(await conversationCountFor(''), 2);
          expect(await conversationCountFor(null), 0);
        },
      );

      test(
        'a known-owner switch deletes NULL and empty-owner DM rows',
        () async {
          await seedDm(
            messageId: _dmTargetMessageId,
            conversationId: _dmConversationId,
          );
          await seedDm(
            messageId: _dmSecondTargetMessageId,
            conversationId: _reactionIdB,
            ownerPubkey: '',
          );

          await readService().onDatabaseCleanup!(userPubkey: _pubkeyA);
          expect(await dmCountFor(null), 0);
          expect(await dmCountFor(''), 0);
          expect(await conversationCountFor(null), 0);
          expect(await conversationCountFor(''), 0);
        },
      );

      test('an unknown leaving user deletes only ambiguous DM rows', () async {
        await seedDm(
          messageId: _dmTargetMessageId,
          conversationId: _dmConversationId,
          ownerPubkey: _pubkeyA,
        );
        await seedDm(
          messageId: _dmSecondTargetMessageId,
          conversationId: _reactionIdB,
        );
        await seedDm(
          messageId: _pendingDeletionId,
          conversationId: _reactionIdA,
          ownerPubkey: '',
        );

        await readService().onDatabaseCleanup!();

        expect(await dmCountFor(_pubkeyA), 1);
        expect(await conversationCountFor(_pubkeyA), 1);
        expect(await dmCountFor(null), 0);
        expect(await dmCountFor(''), 0);
        expect(await conversationCountFor(null), 0);
        expect(await conversationCountFor(''), 0);
      });

      test("only the leaving account's DM sync cursors are cleared", () async {
        final syncState = DmSyncState(prefs);
        await syncState.recordSeen(_pubkeyA, createdAt: 1700000000);
        await syncState.recordSeen(_pubkeyB, createdAt: 1700000000);
        await syncState.markHistoryDrainComplete(_pubkeyA);
        await syncState.markHistoryDrainComplete(_pubkeyB);

        await readService().clearUserSpecificData(
          reason: 'test_identity_change',
          isIdentityChange: true,
          userPubkey: _pubkeyA,
        );

        expect(syncState.newestSyncedAt(_pubkeyA), isNull);
        expect(syncState.historyDrainComplete(_pubkeyA), isFalse);
        expect(
          syncState.newestSyncedAt(_pubkeyB),
          isNotNull,
          reason: 'the other account must keep its cursor',
        );
        expect(syncState.historyDrainComplete(_pubkeyB), isTrue);
      });
    });

    group('#10276 conversations kept across an account boundary', () {
      Future<void> seedConversation({
        required String id,
        required String? ownerPubkey,
        required int lastMessageAt,
        required bool isRead,
      }) => db.conversationsDao.upsertConversation(
        id: id,
        participantPubkeys: '["$_pubkeyA","$_pubkeyB"]',
        isGroup: false,
        createdAt: 1700000000,
        lastMessageContent: 'hello',
        lastMessageTimestamp: lastMessageAt,
        lastMessageSenderPubkey: _pubkeyB,
        isRead: isRead,
        ownerPubkey: ownerPubkey,
      );

      Future<ConversationRow> conversationOf(String id, String owner) async =>
          (await db.conversationsDao.getAllConversations(
            ownerPubkey: owner,
          )).singleWhere((row) => row.id == id && row.ownerPubkey == owner);

      Future<int> conversationCountFor(String owner) async =>
          (await db.conversationsDao.getAllConversations(
            ownerPubkey: owner,
          )).where((row) => row.ownerPubkey == owner).length;

      UserDataCleanupService readService() {
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        return subscription.read();
      }

      /// Three read states for the leaving account A, one row for B, and one
      /// unattributed legacy row.
      Future<void> seedBoundary() async {
        await seedConversation(
          id: 'conv_marked_read',
          ownerPubkey: _pubkeyA,
          lastMessageAt: 1700000300,
          isRead: false,
        );
        await db.conversationsDao.markAsRead(
          'conv_marked_read',
          ownerPubkey: _pubkeyA,
        );
        // Read only because A sent the last message: no cursor yet.
        await seedConversation(
          id: 'conv_replied_last',
          ownerPubkey: _pubkeyA,
          lastMessageAt: 1700000400,
          isRead: true,
        );
        await seedConversation(
          id: 'conv_unread',
          ownerPubkey: _pubkeyA,
          lastMessageAt: 1700000500,
          isRead: false,
        );
        await db.conversationsDao.applyReadCursor(
          'conv_unread',
          1700000100,
          ownerPubkey: _pubkeyA,
        );
        await db.directMessagesDao.insertMessage(
          id: _dmTargetMessageId,
          conversationId: 'conv_marked_read',
          senderPubkey: _pubkeyB,
          content: 'hello',
          createdAt: 1700000300,
          giftWrapId: 'gw-$_dmTargetMessageId',
          ownerPubkey: _pubkeyA,
        );
        await seedConversation(
          id: 'conv_b',
          ownerPubkey: _pubkeyB,
          lastMessageAt: 1700000300,
          isRead: true,
        );
        await seedConversation(
          id: _legacyNullConversationId,
          ownerPubkey: '',
          lastMessageAt: 1700000300,
          isRead: true,
        );
      }

      test(
        "a plain switch keeps the leaving account's conversations and "
        'records their read state in the cursor',
        () async {
          await seedBoundary();

          await readService().onDatabaseCleanup!(userPubkey: _pubkeyA);

          expect(await conversationCountFor(_pubkeyA), 3);
          final repliedLast = await conversationOf(
            'conv_replied_last',
            _pubkeyA,
          );
          expect(repliedLast.isRead, isTrue);
          expect(repliedLast.lastReadTimestamp, 1700000400);
          final markedRead = await conversationOf(
            'conv_marked_read',
            _pubkeyA,
          );
          expect(markedRead.lastReadTimestamp, 1700000300);
          final unread = await conversationOf('conv_unread', _pubkeyA);
          expect(unread.isRead, isFalse);
          expect(unread.lastReadTimestamp, 1700000100);
          expect(
            await db.directMessagesDao.getMessagesForConversation(
              'conv_marked_read',
              ownerPubkey: _pubkeyA,
            ),
            isEmpty,
            reason: 'messages still re-download; only conversations stay',
          );
          expect(await conversationCountFor(_pubkeyB), 1);
          expect(await conversationCountFor(''), 0);
        },
      );

      test(
        'removing the account from the device deletes its conversations',
        () async {
          await seedBoundary();

          await readService().onDatabaseCleanup!(
            userPubkey: _pubkeyA,
            forgetAccount: true,
          );

          expect(await conversationCountFor(_pubkeyA), 0);
          expect(await conversationCountFor(_pubkeyB), 1);
        },
      );

      test('deleting the account deletes its conversations', () async {
        await seedBoundary();

        await readService().onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: true,
        );

        expect(await conversationCountFor(_pubkeyA), 0);
        expect(await conversationCountFor(_pubkeyB), 1);
      });

      test(
        'a sign-out that removes the keys passes that on to the database '
        'cleanup',
        () async {
          await seedBoundary();

          await readService().clearUserSpecificData(
            reason: 'explicit_logout',
            userPubkey: _pubkeyA,
            forgetAccount: true,
          );

          expect(await conversationCountFor(_pubkeyA), 0);
        },
      );

      group('accounts the device no longer knows', () {
        const forgottenPubkey =
            'f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0';

        Future<void> rememberAccounts(List<String> pubkeys) => prefs.setString(
          kKnownAccountsKey,
          jsonEncode([
            for (final pubkey in pubkeys)
              KnownAccount(
                pubkeyHex: pubkey,
                authSource: AuthenticationSource.importedKeys,
                addedAt: DateTime.utc(2026),
                lastUsedAt: DateTime.utc(2026),
              ).toJson(),
          ]),
        );

        test(
          "an account cleanup deletes a forgotten account's kept "
          'conversations',
          () async {
            await seedBoundary();
            await seedConversation(
              id: 'conv_forgotten',
              ownerPubkey: forgottenPubkey,
              lastMessageAt: 1700000300,
              isRead: true,
            );
            await rememberAccounts([_pubkeyA, _pubkeyB]);

            await readService().clearUserSpecificData(
              reason: 'explicit_logout',
              userPubkey: _pubkeyB,
            );

            expect(await conversationCountFor(forgottenPubkey), 0);
            expect(await conversationCountFor(_pubkeyA), 3);
          },
        );

        test('the sweep also runs once when the app starts', () async {
          await seedConversation(
            id: 'conv_forgotten',
            ownerPubkey: forgottenPubkey,
            lastMessageAt: 1700000300,
            isRead: true,
          );
          await seedConversation(
            id: 'conv_known',
            ownerPubkey: _pubkeyA,
            lastMessageAt: 1700000300,
            isRead: true,
          );
          await rememberAccounts([_pubkeyA]);

          readService();
          for (var i = 0; i < 20; i++) {
            if (await conversationCountFor(forgottenPubkey) == 0) break;
            await pumpEventQueue();
          }

          expect(await conversationCountFor(forgottenPubkey), 0);
          expect(await conversationCountFor(_pubkeyA), 1);
        });
      });

      group('returning to the account', () {
        late Map<String, Event> rumorByWrapId;

        setUpAll(() {
          registerFallbackValue(Duration.zero);
        });

        setUp(() {
          rumorByWrapId = <String, Event>{};
        });

        /// A real [DmRepository] session for A over the suite's database. The
        /// returned controller stands in for the relay.
        Future<(DmRepository, StreamController<Event>)>
        startSessionForA() async {
          final nostrClient = _MockNostrClient();
          final relay = StreamController<Event>();
          addTearDown(relay.close);
          when(() => nostrClient.connectedRelayCount).thenReturn(1);
          when(() => nostrClient.configuredRelayCount).thenReturn(1);
          when(
            () => nostrClient.readEvents(
              any(),
              subscriptionId: any(named: 'subscriptionId'),
              useCache: any(named: 'useCache'),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            ),
          ).thenAnswer(
            (_) async => const QueryResult(
              events: [],
              endedBy: QueryEnd.complete,
              answeredNetworkRelayCount: 1,
            ),
          );
          when(
            () => nostrClient.queryEvents(
              any(),
              subscriptionId: any(named: 'subscriptionId'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => const <Event>[]);
          when(
            () => nostrClient.queryEventsDetailed(
              any(),
              subscriptionId: any(named: 'subscriptionId'),
              useCache: any(named: 'useCache'),
              tempRelays: any(named: 'tempRelays'),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
              acceptRelayClosedWhenOthersAnswered: any(
                named: 'acceptRelayClosedWhenOthersAnswered',
              ),
              timeout: any(named: 'timeout'),
            ),
          ).thenAnswer(
            (_) async =>
                (events: const <Event>[], timedOut: false, noRelays: false),
          );
          when(() => nostrClient.unsubscribe(any())).thenAnswer((_) async {});
          when(
            () => nostrClient.subscribe(
              any(),
              subscriptionId: any(named: 'subscriptionId'),
              tempRelays: any(named: 'tempRelays'),
              targetRelays: any(named: 'targetRelays'),
              onStoredEventsStart: any(named: 'onStoredEventsStart'),
              onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
            ),
          ).thenAnswer((invocation) {
            // The relay feeds gift wraps, so only the DM read gets it; the
            // deletions read stays open and quiet, since ending it would
            // also end the DM read.
            final filters =
                invocation.positionalArguments.first as List<Filter>;
            final readsGiftWraps = filters.any(
              (f) => f.kinds?.contains(EventKind.giftWrap) ?? false,
            );
            return readsGiftWraps
                ? relay.stream
                : StreamController<Event>().stream;
          });

          final repository = DmRepository(
            nostrClient: nostrClient,
            directMessagesDao: db.directMessagesDao,
            conversationsDao: db.conversationsDao,
            processedGiftWrapsDao: db.processedGiftWrapsDao,
            userPubkey: _pubkeyA,
            syncState: DmSyncState(prefs),
            signer: LocalNostrSigner('7' * 64),
            rumorDecryptor: (_, giftWrap) async => rumorByWrapId[giftWrap.id],
            nip04Decryptor: (_, ciphertext) async => ciphertext,
          );
          await repository.startListening();
          addTearDown(repository.stopListening);
          return (repository, relay);
        }

        /// Delivers a kind-14 rumor from [sender] to [recipient] in a gift
        /// wrap addressed to A, and waits until its message row exists.
        Future<void> deliver(
          StreamController<Event> relay, {
          required String wrapId,
          required String rumorId,
          required String sender,
          required String recipient,
          required int at,
        }) async {
          rumorByWrapId[wrapId] = Event.fromJson({
            'id': rumorId,
            'pubkey': sender,
            'created_at': at,
            'kind': EventKind.privateDirectMessage,
            'tags': [
              ['p', recipient],
            ],
            'content': 'hello at $at',
            'sig': '',
          });
          relay.add(
            Event.fromJson({
              'id': wrapId,
              'pubkey': sender,
              'created_at': at,
              'kind': EventKind.giftWrap,
              'tags': [
                ['p', _pubkeyA],
              ],
              'content': 'wrapped-$wrapId',
              'sig': '',
            }),
          );
          for (var i = 0; i < 50; i++) {
            if (await db.directMessagesDao.hasGiftWrap(
              wrapId,
              ownerPubkey: _pubkeyA,
            )) {
              return;
            }
            await pumpEventQueue();
          }
          fail('wrap $wrapId was never stored');
        }

        test(
          're-downloaded chats keep the read state they had when A left, '
          'without the history drain',
          () async {
            final withB = DmRepository.computeConversationId([
              _pubkeyA,
              _pubkeyB,
            ]);
            final withQ = DmRepository.computeConversationId([
              _pubkeyA,
              _pubkeyQ,
            ]);

            final (firstSession, firstRelay) = await startSessionForA();
            await deliver(
              firstRelay,
              wrapId: 'b' * 64,
              rumorId: 'ab' * 32,
              sender: _pubkeyB,
              recipient: _pubkeyA,
              at: 1700000300,
            );
            await firstSession.markConversationAsRead(withB);
            // Q's chat is read only because A answered last.
            await deliver(
              firstRelay,
              wrapId: 'c' * 64,
              rumorId: 'ac' * 32,
              sender: _pubkeyQ,
              recipient: _pubkeyA,
              at: 1700000350,
            );
            await deliver(
              firstRelay,
              wrapId: 'd' * 64,
              rumorId: 'ad' * 32,
              sender: _pubkeyA,
              recipient: _pubkeyQ,
              at: 1700000400,
            );
            expect(
              (await conversationOf(withQ, _pubkeyA)).isRead,
              isTrue,
              reason: 'A replied last, so the chat starts out read',
            );
            await firstSession.stopListening();

            await readService().onDatabaseCleanup!(userPubkey: _pubkeyA);

            final (secondSession, secondRelay) = await startSessionForA();
            // Startup maintenance rebuilds previews from messages. A's messages
            // are gone, and the kept rows must keep their last-message stamp.
            await secondSession.getConversations();
            expect(
              (await conversationOf(withB, _pubkeyA)).lastMessageTimestamp,
              1700000300,
            );
            // The re-download holds no read marker and misses A's reply.
            await deliver(
              secondRelay,
              wrapId: 'b' * 64,
              rumorId: 'ab' * 32,
              sender: _pubkeyB,
              recipient: _pubkeyA,
              at: 1700000300,
            );
            await deliver(
              secondRelay,
              wrapId: 'c' * 64,
              rumorId: 'ac' * 32,
              sender: _pubkeyQ,
              recipient: _pubkeyA,
              at: 1700000350,
            );

            expect((await conversationOf(withB, _pubkeyA)).isRead, isTrue);
            expect((await conversationOf(withQ, _pubkeyA)).isRead, isTrue);
            expect(await secondSession.watchUnreadCount().first, 0);

            // A message B sent while A was away is still new.
            await deliver(
              secondRelay,
              wrapId: 'e' * 64,
              rumorId: 'ae' * 32,
              sender: _pubkeyB,
              recipient: _pubkeyA,
              at: 1700000600,
            );
            expect((await conversationOf(withB, _pubkeyA)).isRead, isFalse);
          },
        );

        test(
          'a chat A dismissed stays dismissed when its history is '
          're-downloaded, and a newer message brings it back unread',
          () async {
            final withB = DmRepository.computeConversationId([
              _pubkeyA,
              _pubkeyB,
            ]);
            final (firstSession, firstRelay) = await startSessionForA();
            await deliver(
              firstRelay,
              wrapId: 'b' * 64,
              rumorId: 'ab' * 32,
              sender: _pubkeyB,
              recipient: _pubkeyA,
              at: 1700000300,
            );
            await firstSession.setConversationDismissed(
              withB,
              dismissed: true,
            );
            await firstSession.stopListening();

            await readService().onDatabaseCleanup!(userPubkey: _pubkeyA);

            final (secondSession, secondRelay) = await startSessionForA();
            await secondSession.getConversations();
            // The kept row is dismissed, so this replay is ingested as a
            // possibly-new message; the dismissal's known ids keep it set.
            await deliver(
              secondRelay,
              wrapId: 'b' * 64,
              rumorId: 'ab' * 32,
              sender: _pubkeyB,
              recipient: _pubkeyA,
              at: 1700000300,
            );
            final replayed = await conversationOf(withB, _pubkeyA);
            expect(replayed.isDismissed, isTrue);
            expect(replayed.isRead, isTrue);
            expect(await secondSession.watchUnreadCount().first, 0);

            await deliver(
              secondRelay,
              wrapId: 'e' * 64,
              rumorId: 'ae' * 32,
              sender: _pubkeyB,
              recipient: _pubkeyA,
              at: 1700000600,
            );
            final restored = await conversationOf(withB, _pubkeyA);
            expect(restored.isDismissed, isFalse);
            expect(restored.isRead, isFalse);
          },
        );

        test(
          'dismissing a retained chat recognizes replay at its boundary',
          () async {
            final withB = DmRepository.computeConversationId([
              _pubkeyA,
              _pubkeyB,
            ]);
            final (firstSession, firstRelay) = await startSessionForA();
            for (final suffix in ['b', 'c']) {
              await deliver(
                firstRelay,
                wrapId: suffix * 64,
                rumorId: 'a$suffix' * 32,
                sender: _pubkeyB,
                recipient: _pubkeyA,
                at: 1700000300,
              );
            }
            await firstSession.stopListening();
            await readService().onDatabaseCleanup!(userPubkey: _pubkeyA);
            expect(
              await db.directMessagesDao.getMessagesForConversation(
                withB,
                ownerPubkey: _pubkeyA,
              ),
              isEmpty,
            );

            final (secondSession, _) = await startSessionForA();
            await secondSession.getConversations();
            await db.conversationsDao.setDismissed(
              withB,
              ownerPubkey: _pubkeyA,
              dismissed: true,
            );
            // A second leave before any history returns must retain the IDs.
            await secondSession.stopListening();
            await readService().onDatabaseCleanup!(userPubkey: _pubkeyA);
            final (thirdSession, thirdRelay) = await startSessionForA();
            await thirdSession.getConversations();
            for (final suffix in ['b', 'c']) {
              await deliver(
                thirdRelay,
                wrapId: suffix * 64,
                rumorId: 'a$suffix' * 32,
                sender: _pubkeyB,
                recipient: _pubkeyA,
                at: 1700000300,
              );
              final row = await conversationOf(withB, _pubkeyA);
              expect(row.isDismissed, isTrue);
              expect(row.isRead, isTrue);
            }

            // A genuinely new ID in that same second still restores unread.
            await deliver(
              thirdRelay,
              wrapId: 'd' * 64,
              rumorId: 'ad' * 32,
              sender: _pubkeyB,
              recipient: _pubkeyA,
              at: 1700000300,
            );
            final restored = await conversationOf(withB, _pubkeyA);
            expect(restored.isDismissed, isFalse);
            expect(restored.isRead, isFalse);
          },
        );

        test(
          'a chat that was unread when A left is still unread when an older '
          'message is re-downloaded first',
          () async {
            final withB = DmRepository.computeConversationId([
              _pubkeyA,
              _pubkeyB,
            ]);
            final (firstSession, firstRelay) = await startSessionForA();
            await deliver(
              firstRelay,
              wrapId: 'b' * 64,
              rumorId: 'ab' * 32,
              sender: _pubkeyB,
              recipient: _pubkeyA,
              at: 1700000300,
            );
            await firstSession.markConversationAsRead(withB);
            await deliver(
              firstRelay,
              wrapId: 'e' * 64,
              rumorId: 'ae' * 32,
              sender: _pubkeyB,
              recipient: _pubkeyA,
              at: 1700000500,
            );
            expect((await conversationOf(withB, _pubkeyA)).isRead, isFalse);
            await firstSession.stopListening();

            await readService().onDatabaseCleanup!(userPubkey: _pubkeyA);

            final (secondSession, secondRelay) = await startSessionForA();
            await secondSession.getConversations();
            // Only the message A had read comes back; the unread one is
            // outside the re-download window.
            await deliver(
              secondRelay,
              wrapId: 'b' * 64,
              rumorId: 'ab' * 32,
              sender: _pubkeyB,
              recipient: _pubkeyA,
              at: 1700000300,
            );

            expect((await conversationOf(withB, _pubkeyA)).isRead, isFalse);
            expect(await secondSession.watchUnreadCount().first, 1);
          },
        );
      });
    });

    group('queued views of an account leaving the device (#10290)', () {
      // A queued kind 22236 view is signed and published by its own account's
      // next session. An account the device will never sign in as again can
      // never send it, and a re-import of the same key would publish views
      // the user meant to take off the device.
      const forgottenPubkey =
          'f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0';

      UserDataCleanupService readService() {
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        return subscription.read();
      }

      Future<void> queueViewFor(String pubkey) =>
          db.pendingViewEventsDao.enqueue(
            PendingViewEvent(
              id: 'view_$pubkey',
              videoId: _reactionIdA,
              videoPubkey: _pubkeyB,
              userPubkey: pubkey,
              watchDurationMs: 1000,
              trafficSource: 'feed',
              status: PendingViewEventStatus.pending,
              createdAt: DateTime.now(),
            ),
          );

      Future<bool> hasQueuedView(String pubkey) async =>
          await db.pendingViewEventsDao.getById('view_$pubkey') != null;

      Future<void> rememberAccounts(List<String> pubkeys) => prefs.setString(
        kKnownAccountsKey,
        jsonEncode([
          for (final pubkey in pubkeys)
            KnownAccount(
              pubkeyHex: pubkey,
              authSource: AuthenticationSource.importedKeys,
              addedAt: DateTime.utc(2026),
              lastUsedAt: DateTime.utc(2026),
            ).toJson(),
        ]),
      );

      test('a plain switch keeps them for the account to send later', () async {
        await queueViewFor(_pubkeyA);

        await readService().onDatabaseCleanup!(userPubkey: _pubkeyA);

        expect(await hasQueuedView(_pubkeyA), isTrue);
      });

      test('removing the account from the device deletes them', () async {
        await queueViewFor(_pubkeyA);
        await queueViewFor(_pubkeyB);

        await readService().onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          forgetAccount: true,
        );

        expect(await hasQueuedView(_pubkeyA), isFalse);
        expect(await hasQueuedView(_pubkeyB), isTrue);
      });

      test(
        'a failed delete does not skip the rest of the removal cleanup',
        () async {
          // Leftover rows are swept with the account later; the steps after
          // this one clear device-wide stores and have no second chance.
          final failingDb = _QueuedViewDeleteFailingDatabase(
            NativeDatabase.memory(),
          );
          addTearDown(failingDb.close);
          final failingContainer = ProviderContainer(
            overrides: [
              databaseProvider.overrideWithValue(failingDb),
              sharedPreferencesProvider.overrideWithValue(prefs),
              dmRepositoryProvider.overrideWithValue(dmRepository),
              openVineImageCacheClearProvider.overrideWithValue(() async {}),
              uploadManagerProvider.overrideWithValue(uploadManager),
            ],
          );
          addTearDown(failingContainer.dispose);
          final subscription = failingContainer.listen(
            userDataCleanupServiceProvider,
            (_, _) {},
          );
          addTearDown(subscription.close);
          await prefs.setInt('dm.newestSyncedAt.$_pubkeyA', 1700000000);
          expect(DmSyncState(prefs).newestSyncedAt(_pubkeyA), isNotNull);

          await subscription.read().onDatabaseCleanup!(
            userPubkey: _pubkeyA,
            forgetAccount: true,
          );

          expect(DmSyncState(prefs).newestSyncedAt(_pubkeyA), isNull);
        },
      );

      test(
        "an account cleanup deletes a forgotten account's queued views",
        () async {
          // Start the service first: its launch sweep finds no known list
          // yet and skips, so only the cleanup's own sweep can delete below.
          final service = readService();
          await pumpEventQueue();
          await queueViewFor(forgottenPubkey);
          await queueViewFor(_pubkeyA);
          await rememberAccounts([_pubkeyA, _pubkeyB]);

          await service.clearUserSpecificData(
            reason: 'explicit_logout',
            userPubkey: _pubkeyB,
          );

          expect(await hasQueuedView(forgottenPubkey), isFalse);
          expect(await hasQueuedView(_pubkeyA), isTrue);
        },
      );

      test('the launch sweep deletes them too', () async {
        await queueViewFor(forgottenPubkey);
        await queueViewFor(_pubkeyA);
        await rememberAccounts([_pubkeyA]);

        readService();
        for (var i = 0; i < 20; i++) {
          if (!await hasQueuedView(forgottenPubkey)) break;
          await pumpEventQueue();
        }

        expect(await hasQueuedView(forgottenPubkey), isFalse);
        expect(await hasQueuedView(_pubkeyA), isTrue);
      });
    });

    group('kept video DMs', () {
      const forgottenPubkey =
          'f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0';

      File keptVideoOf(String owner) => File(
        '${tempDir.path}/cache/${DmVideoStore.dirName}/$owner/clip.mp4',
      )..createSync(recursive: true);

      UserDataCleanupService readCleanupService() {
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        return subscription.read();
      }

      test('launch removes gallery copies a killed save left behind', () async {
        final copies = Directory('${tempDir.path}/gallery_copies');
        File('${copies.path}/left/Divine_1.mov')
          ..createSync(recursive: true)
          ..writeAsBytesSync([9, 9, 9]);
        final deleted = Completer<void>();
        final watcher = tempDir.watch(events: FileSystemEvent.delete).listen((
          event,
        ) {
          if (event.path == copies.path && !deleted.isCompleted) {
            deleted.complete();
          }
        });
        addTearDown(watcher.cancel);

        readCleanupService();
        await deleted.future.timeout(
          const Duration(seconds: 5),
          onTimeout: () => fail('the leftover copies were never removed'),
        );

        expect(copies.existsSync(), isFalse);
      });

      test('launch removes obsolete decrypted playback clips only', () async {
        final legacy = Directory('${tempDir.path}/dm_video_playback')
          ..createSync();
        File('${legacy.path}/clip.mp4').writeAsBytesSync([1, 2, 3]);
        final unrelated = File('${tempDir.path}/unrelated.mp4')
          ..writeAsBytesSync([4, 5, 6]);
        final deleted = Completer<void>();
        final watcher = tempDir.watch(events: FileSystemEvent.delete).listen((
          event,
        ) {
          if (event.path == legacy.path && !deleted.isCompleted) {
            deleted.complete();
          }
        });
        addTearDown(watcher.cancel);

        readCleanupService();
        await deleted.future.timeout(const Duration(seconds: 5));

        expect(legacy.existsSync(), isFalse);
        expect(unrelated.existsSync(), isTrue);
      });

      test(
        'persisted identity without a live store does not suppress expiry',
        () async {
          await prefs.setString('current_user_pubkey_hex', _pubkeyA);
          final active = keptVideoOf(_pubkeyA);
          final inactive = keptVideoOf(_pubkeyB);
          final old = DateTime.now().subtract(const Duration(days: 31));
          active.setLastModifiedSync(old);
          inactive.setLastModifiedSync(old);

          await readCleanupService().onKeptDmVideoSweep!({_pubkeyA, _pubkeyB});

          expect(active.existsSync(), isFalse);
          expect(inactive.existsSync(), isFalse);
        },
      );

      test("removing an account deletes only that account's videos", () async {
        final removed = keptVideoOf(_pubkeyA);
        final staying = keptVideoOf(_pubkeyB);

        await readCleanupService().onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          forgetAccount: true,
        );

        expect(removed.existsSync(), isFalse);
        expect(staying.existsSync(), isTrue);
      });

      test("deleting an account deletes that account's videos", () async {
        final deleted = keptVideoOf(_pubkeyA);

        await readCleanupService().onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          deleteUserData: true,
        );

        expect(deleted.existsSync(), isFalse);
      });

      test("an account switch keeps the departing account's videos", () async {
        final kept = keptVideoOf(_pubkeyA);

        await readCleanupService().onDatabaseCleanup!(userPubkey: _pubkeyA);

        expect(kept.existsSync(), isTrue);
      });

      test(
        'the launch sweep deletes the videos of an account the device no '
        'longer knows',
        () async {
          final forgotten = keptVideoOf(forgottenPubkey);
          final known = keptVideoOf(_pubkeyA);
          await prefs.setString(
            kKnownAccountsKey,
            jsonEncode([
              KnownAccount(
                pubkeyHex: _pubkeyA,
                authSource: AuthenticationSource.importedKeys,
                addedAt: DateTime.utc(2026),
                lastUsedAt: DateTime.utc(2026),
              ).toJson(),
            ]),
          );

          readCleanupService();
          for (var i = 0; i < 20 && forgotten.existsSync(); i++) {
            await pumpEventQueue();
          }

          expect(forgotten.existsSync(), isFalse);
          expect(known.existsSync(), isTrue);
        },
      );
    });

    group('Together parts', () {
      File partOf(String owner) => File(
        '${tempDir.path}/documents/collab_rooms/$owner/'
        '0123456789abcdef0123456789abcdef/part.mp4',
      )..createSync(recursive: true);

      Future<void> cleanUp({
        bool forgetAccount = false,
        bool deleteUserData = false,
      }) {
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        return subscription.read().onDatabaseCleanup!(
          userPubkey: _pubkeyA,
          forgetAccount: forgetAccount,
          deleteUserData: deleteUserData,
        );
      }

      for (final removal in ['forget', 'erase']) {
        test(
          "go with the account on $removal, and only that account's",
          () async {
            final removed = partOf(_pubkeyA);
            final staying = partOf(_pubkeyB);

            await cleanUp(
              forgetAccount: removal == 'forget',
              deleteUserData: removal == 'erase',
            );

            expect(removed.existsSync(), isFalse);
            expect(staying.existsSync(), isTrue);
          },
        );
      }

      test('stay through an account switch', () async {
        final kept = partOf(_pubkeyA);

        await cleanUp();

        expect(kept.existsSync(), isTrue);
      });
    });

    group('recordings and sounds (#9704)', () {
      /// Files that only the clips, My Sounds or a waiting upload of [owner]
      /// name, and the ProofMode folder of the recording.
      Future<List<FileSystemEntity>> seedFilesOf(String owner) async {
        final documents = Directory('${tempDir.path}/documents');
        File write(String name) => File('${documents.path}/$name')
          ..createSync(recursive: true)
          ..writeAsStringSync(name);

        final recording = write('VID_$owner.mp4');
        await ClipLibraryService(
          clipsDao: db.clipsDao,
          draftsDao: db.draftsDao,
          clipCategoriesDao: db.clipCategoriesDao,
          ownerPubkey: owner,
        ).saveClip(
          DivineVideoClip(
            id: 'clip_$owner',
            video: EditorVideo.file(recording),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime(2026),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          ),
        );
        final sound = write('library_audio_imports/$owner.m4a');
        await SavedSoundsService(
          prefs,
          pubkeyHex: owner,
          documentsPath: documents.path,
        ).saveSound(
          model.AudioEvent.fromLocalImport(
            id: 'local_import_$owner',
            filePath: sound.path,
            createdAt: 1790000000,
            title: 'Sound',
            mimeType: 'audio/mp4',
          ),
        );
        final render = write('stop_motion_$owner.mp4');
        final upload = hive_model.PendingUpload.create(
          localVideoPath: render.path,
          nostrPubkey: owner,
        );
        await Hive.box<hive_model.PendingUpload>(
          HiveBoxNames.pendingUploads,
        ).put(upload.id, upload);

        return [
          recording,
          ProofModeFolders(
            documents: documents,
            support: Directory('${tempDir.path}/support'),
          ).prove(recording),
          sound,
          render,
        ];
      }

      List<String> left(List<FileSystemEntity> files) => [
        for (final file in files)
          if (file.existsSync()) file.path,
      ];

      UserDataCleanupService cleanupServiceOf(ProviderContainer container) {
        final subscription = container.listen(
          userDataCleanupServiceProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        return subscription.read();
      }

      /// Stores the receipt a device keeps for a deletion that it asked for.
      Future<void> askToDelete(
        String owner, {
        AccountDeletionAttemptStatus status = .completed,
      }) => container
          .read(submittedAccountDeletionAttemptProvider.notifier)
          .record(
            pubkeyHex: owner,
            attempt: AccountDeletionAttempt(id: 'attempt', status: status),
            vanishEventId: 'f' * 64,
          );

      /// The app deletes the signed-in account through a sign-out, and any
      /// other one while the active session goes on.
      Future<void> deleteAccount(
        UserDataCleanupService service, {
        required bool isSignedIn,
      }) async {
        await prefs.setString(
          'current_user_pubkey_hex',
          isSignedIn ? _pubkeyA : _pubkeyB,
        );
        if (isSignedIn) {
          await service.clearUserSpecificData(
            userPubkey: _pubkeyA,
            deleteUserData: true,
            forgetAccount: true,
          );
        } else {
          await service.deleteAccountData(
            _pubkeyA,
            userNpub: _npubA,
            preserveActiveSession: true,
          );
        }
      }

      for (final isSignedIn in [true, false]) {
        final account = isSignedIn
            ? 'the signed-in account'
            : 'another account';

        test("go when $account is deleted, and only that account's", () async {
          final deleted = await seedFilesOf(_pubkeyA);
          final staying = await seedFilesOf(_pubkeyB);
          await askToDelete(_pubkeyA);

          await deleteAccount(
            cleanupServiceOf(container),
            isSignedIn: isSignedIn,
          );

          expect(left(deleted), isEmpty);
          expect(left(staying), hasLength(staying.length));
        });

        test('go with the retry when deleting $account failed first', () async {
          final deleted = await seedFilesOf(_pubkeyA);
          await askToDelete(_pubkeyA);
          var isWalletLocked = true;
          final retryContainer = ProviderContainer(
            overrides: [
              databaseProvider.overrideWithValue(db),
              sharedPreferencesProvider.overrideWithValue(prefs),
              dmRepositoryProvider.overrideWithValue(dmRepository),
              openVineImageCacheClearProvider.overrideWithValue(() async {}),
              uploadManagerProvider.overrideWithValue(uploadManager),
              walletAccountCleanupProvider.overrideWithValue((_) async {
                if (isWalletLocked) throw StateError('wallet file locked');
              }),
            ],
          );
          addTearDown(retryContainer.dispose);
          final service = cleanupServiceOf(retryContainer);
          await expectLater(
            deleteAccount(service, isSignedIn: isSignedIn),
            throwsA(anything),
          );
          isWalletLocked = false;

          await deleteAccount(service, isSignedIn: isSignedIn);

          expect(left(deleted), isEmpty);
        });
      }

      test(
        'go with the retry when they could not be looked up first',
        () async {
          final deleted = await seedFilesOf(_pubkeyA);
          await askToDelete(_pubkeyA);
          final service = cleanupServiceOf(container);
          final paths = PathProviderPlatform.instance;
          // Without a documents folder path_provider throws.
          PathProviderPlatform.instance = MockPathProviderPlatform()
            ..setTemporaryPath(tempDir.path)
            ..setApplicationSupportPath('${tempDir.path}/support')
            ..setApplicationCachePath('${tempDir.path}/cache');
          await expectLater(
            deleteAccount(service, isSignedIn: true),
            throwsA(isA<UserDataCleanupException>()),
          );
          PathProviderPlatform.instance = paths;

          await deleteAccount(service, isSignedIn: true);

          expect(left(deleted), isEmpty);
        },
      );

      test('go with the retry when the uploads could not be read '
          'first', () async {
        final deleted = await seedFilesOf(_pubkeyA);
        await askToDelete(_pubkeyA);
        // A deletion that goes on at launch can come before the first open.
        final unopenedUploads = UploadManager(
          backgroundActivityManager: BackgroundActivityManager(),
          blossomService: blossomUploadService,
        );
        addTearDown(unopenedUploads.dispose);
        final launchContainer = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
            dmRepositoryProvider.overrideWithValue(dmRepository),
            openVineImageCacheClearProvider.overrideWithValue(() async {}),
            uploadManagerProvider.overrideWithValue(unopenedUploads),
          ],
        );
        addTearDown(launchContainer.dispose);
        final service = cleanupServiceOf(launchContainer);
        final box = Hive.box<hive_model.PendingUpload>(
          HiveBoxNames.pendingUploads,
        );
        final stored = File(box.path!);
        await box.close();
        // Hive cannot open a box, or create a new one, where a folder is.
        final aside = stored.renameSync('${stored.path}.aside');
        final inTheWay = Directory(stored.path)..createSync();
        await expectLater(
          deleteAccount(service, isSignedIn: true),
          throwsA(isA<UserDataCleanupException>()),
        );
        expect(left(deleted), hasLength(deleted.length));
        inTheWay.deleteSync();
        aside.renameSync(stored.path);

        await deleteAccount(service, isSignedIn: true);

        expect(left(deleted), isEmpty);
      });

      test('that cannot be deleted do not stop the deletion and go with the '
          'next start', () async {
        final deleted = await seedFilesOf(_pubkeyA);
        await askToDelete(_pubkeyA);
        final documents = Directory('${tempDir.path}/documents');
        Directory('${documents.path}/transition_frames').createSync();
        Process.runSync('chmod', ['555', documents.path]);
        addTearDown(() => Process.runSync('chmod', ['755', documents.path]));

        await deleteAccount(cleanupServiceOf(container), isSignedIn: true);

        expect(left(deleted), isNotEmpty);
        expect(await db.clipsDao.getAllClips(ownerPubkey: _pubkeyA), isEmpty);

        Process.runSync('chmod', ['755', documents.path]);
        await retryUndeletedAccountFiles(container);

        expect(left(deleted), isEmpty);
      }, skip: !Platform.isMacOS && !Platform.isLinux);

      test('stay on a device that did not ask for the deletion', () async {
        final kept = await seedFilesOf(_pubkeyA);

        await deleteAccount(cleanupServiceOf(container), isSignedIn: true);

        expect(left(kept), hasLength(kept.length));
        expect(await db.clipsDao.getAllClips(ownerPubkey: _pubkeyA), isEmpty);
      });

      // The request was cancelled on another device, which asked again later.
      test('stay when the request of this device is not the one that '
          'finished', () async {
        final kept = await seedFilesOf(_pubkeyA);
        await askToDelete(_pubkeyA, status: .recoverable);

        await deleteAccount(cleanupServiceOf(container), isSignedIn: true);

        expect(left(kept), hasLength(kept.length));
        expect(await db.clipsDao.getAllClips(ownerPubkey: _pubkeyA), isEmpty);
      });

      test('stay on a device that asked to delete another account', () async {
        final kept = await seedFilesOf(_pubkeyA);
        await askToDelete(_pubkeyB);

        await deleteAccount(cleanupServiceOf(container), isSignedIn: true);

        expect(left(kept), hasLength(kept.length));
        expect(await db.clipsDao.getAllClips(ownerPubkey: _pubkeyA), isEmpty);
      });

      test('stay with the clip in a draft of another account', () async {
        final deleted = await seedFilesOf(_pubkeyA);
        await askToDelete(_pubkeyA);
        final take = File('${tempDir.path}/documents/take.mp4')
          ..writeAsStringSync('take');
        DraftStorageService storageOf(String owner) => DraftStorageService(
          draftsDao: db.draftsDao,
          clipsDao: db.clipsDao,
          ownerPubkey: owner,
        );
        await storageOf(_pubkeyA).saveDraft(
          DivineVideoDraft.create(
            id: 'draft',
            clips: [
              DivineVideoClip(
                id: 'take',
                video: EditorVideo.file(take),
                duration: const Duration(seconds: 2),
                recordedAt: DateTime(2026),
                targetAspectRatio: .vertical,
                originalAspectRatio: 9 / 16,
              ),
            ],
            title: 'draft',
            description: '',
            hashtags: const {},
            selectedApproach: 'video',
          ),
        );
        // Sign-in claims ownerless drafts and clips in two steps, so they can
        // end up with different owners.
        await db.customStatement('UPDATE drafts SET owner_pubkey = ?', [
          _pubkeyB,
        ]);

        await deleteAccount(cleanupServiceOf(container), isSignedIn: true);

        expect(left(deleted), isEmpty);
        final draft = (await storageOf(_pubkeyB).getAllDrafts()).single;
        expect(draft.clips.single.video?.file?.path, take.path);
        expect(take.existsSync(), isTrue);
      });

      group('previews of transitions', () {
        late File preview;

        setUp(() async {
          preview = File('${tempDir.path}/documents/transition_seams/seam.mp4')
            ..createSync(recursive: true);
          await prefs.setString('current_user_pubkey_hex', _pubkeyA);
        });

        test('go when the account signs out after asking', () async {
          await askToDelete(_pubkeyA, status: .processing);

          await cleanupServiceOf(
            container,
          ).clearUserSpecificData(userPubkey: _pubkeyA);

          expect(preview.existsSync(), isFalse);
        });

        test('go when DM listening cannot be stopped at that '
            'sign-out', () async {
          await askToDelete(_pubkeyA, status: .processing);
          when(
            () => dmRepository.stopListening(),
          ).thenThrow(StateError('relay subscription close failed'));
          container.read(dmRepositoryProvider);

          await cleanupServiceOf(
            container,
          ).clearUserSpecificData(userPubkey: _pubkeyA);

          expect(preview.existsSync(), isFalse);
        });

        test('go when the signed-in account is deleted', () async {
          await askToDelete(_pubkeyA);

          await deleteAccount(cleanupServiceOf(container), isSignedIn: true);

          expect(preview.existsSync(), isFalse);
        });

        test('stay for the editor of another signed-in account', () async {
          await askToDelete(_pubkeyA);

          await deleteAccount(cleanupServiceOf(container), isSignedIn: false);

          expect(preview.existsSync(), isTrue);
        });

        test('stay through a sign-out without a request', () async {
          await cleanupServiceOf(
            container,
          ).clearUserSpecificData(userPubkey: _pubkeyA);

          expect(preview.existsSync(), isTrue);
        });
      });

      for (final (leaving, isIdentityChange, forgetAccount) in [
        ('an account switch', true, false),
        ('a sign-out', false, false),
        ('removing the account from the device', false, true),
      ]) {
        test('stay through $leaving', () async {
          final kept = await seedFilesOf(_pubkeyA);
          await askToDelete(_pubkeyA);
          await prefs.setString('current_user_pubkey_hex', _pubkeyA);

          await cleanupServiceOf(container).clearUserSpecificData(
            userPubkey: _pubkeyA,
            isIdentityChange: isIdentityChange,
            forgetAccount: forgetAccount,
          );

          expect(left(kept), hasLength(kept.length));
        });
      }
    });

    group('Cashu wallet local store', () {
      test(
        'runs wallet cleanup only on permanent account deletion, not switch '
        'or forget',
        () async {
          final cleanedPubkeys = <String>[];
          final walletContainer = ProviderContainer(
            overrides: [
              databaseProvider.overrideWithValue(db),
              sharedPreferencesProvider.overrideWithValue(prefs),
              dmRepositoryProvider.overrideWithValue(dmRepository),
              openVineImageCacheClearProvider.overrideWithValue(() async {}),
              uploadManagerProvider.overrideWithValue(uploadManager),
              walletAccountCleanupProvider.overrideWithValue(
                (pubkey) async => cleanedPubkeys.add(pubkey),
              ),
            ],
          );
          addTearDown(walletContainer.dispose);
          final subscription = walletContainer.listen(
            userDataCleanupServiceProvider,
            (_, _) {},
          );
          addTearDown(subscription.close);
          final cleanup = subscription.read().onDatabaseCleanup!;

          await cleanup(userPubkey: _pubkeyA);
          await cleanup(userPubkey: _pubkeyA, forgetAccount: true);
          expect(
            cleanedPubkeys,
            isEmpty,
            reason:
                'account switch and forget must keep the local wallet intact',
          );

          await cleanup(userPubkey: _pubkeyA, deleteUserData: true);
          expect(cleanedPubkeys, [_pubkeyA]);
        },
      );

      test(
        'propagates wallet cleanup failures during permanent account deletion',
        () async {
          final walletContainer = ProviderContainer(
            overrides: [
              databaseProvider.overrideWithValue(db),
              sharedPreferencesProvider.overrideWithValue(prefs),
              dmRepositoryProvider.overrideWithValue(dmRepository),
              openVineImageCacheClearProvider.overrideWithValue(() async {}),
              uploadManagerProvider.overrideWithValue(uploadManager),
              walletAccountCleanupProvider.overrideWithValue(
                (_) async => throw StateError('wallet file locked'),
              ),
            ],
          );
          addTearDown(walletContainer.dispose);
          final subscription = walletContainer.listen(
            userDataCleanupServiceProvider,
            (_, _) {},
          );
          addTearDown(subscription.close);

          await expectLater(
            subscription.read().onDatabaseCleanup!(
              userPubkey: _pubkeyA,
              deleteUserData: true,
            ),
            throwsA(isA<StateError>()),
          );
        },
      );
    });
  });
}
