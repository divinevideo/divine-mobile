// ABOUTME: Pins how saveProfileEvent seeds a Kind 0 republish. A save defers
// ABOUTME: rather than replace a relay copy it could not read, and a raw read
// ABOUTME: that proved nothing never sticks as "no Kind 0" for the session.

import 'dart:async';
import 'dart:convert';

import 'package:db_client/db_client.dart' hide Filter, ProfileStats;
import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:http/http.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:profile_repository/profile_repository.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockHttpClient extends Mock implements Client {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

class _MockVanishedProfilesDao extends Mock implements VanishedProfilesDao {}

typedef _RelayRead = ({List<Event> events, bool timedOut, bool noRelays});

void main() {
  group('ProfileRepository publish seed', () {
    const pubkey =
        'a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2';
    const vineId = '1111111111111111111';

    // The tag set a Vine archive import publishes on its Kind 0. None of it
    // is content, so the profile cache cannot hold it.
    final relayTags = <List<String>>[
      ['i', 'vine:$vineId'],
      ['vine_user_id', vineId],
      ['vine_username', 'ExampleViner'],
      ['origin', 'vine', vineId, 'https://vine.co/u/$vineId'],
      ['client', 'vine-archive-importer'],
      ['vine_followers', '4213'],
      ['vine_loops', '99871'],
    ];

    Event relayKind0({int createdAt = 1790000000, String name = 'Before'}) =>
        Event(
          pubkey,
          0,
          relayTags,
          jsonEncode({'name': 'exampleviner', 'display_name': name}),
          createdAt: createdAt,
        );

    Event indexerKind0({int createdAt = 1790000000}) => Event(
      pubkey,
      0,
      const [],
      jsonEncode({'display_name': 'Indexer copy'}),
      createdAt: createdAt,
    );

    const answered = (events: <Event>[], timedOut: false, noRelays: false);

    late AppDatabase db;
    late _MockNostrClient client;
    late ProfileRepository repository;

    setUpAll(() {
      registerFallbackValue(<Filter>[]);
    });

    setUp(() {
      db = AppDatabase.test(NativeDatabase.memory());
      client = _MockNostrClient();
      repository = ProfileRepository(
        nostrClient: client,
        userProfilesDao: db.userProfilesDao,
        httpClient: _MockHttpClient(),
        pendingProfileSavesDao: db.pendingProfileSavesDao,
      );
      when(() => client.publicKey).thenReturn(pubkey);
      // The indexer read can only add a copy, so it answers nothing here and
      // the connected read alone decides each case.
      when(
        () => client.queryEvents(
          any(),
          tempRelays: any(named: 'tempRelays'),
          useCache: any(named: 'useCache'),
        ),
      ).thenAnswer((_) async => <Event>[]);
      when(
        () => client.sendProfileAwaitOk(
          profileContent: any(named: 'profileContent'),
          tags: any(named: 'tags'),
          requireDefaultRelay: any(named: 'requireDefaultRelay'),
        ),
      ).thenAnswer(
        (invocation) async => PublishSuccess(
          event: Event(
            pubkey,
            0,
            invocation.namedArguments[#tags] as List<List<String>>,
            jsonEncode(invocation.namedArguments[#profileContent]),
          ),
        ),
      );
    });

    tearDown(() async => db.close());

    void stubRelayRead(Future<_RelayRead> Function() answer) {
      when(
        () => client.queryEventsDetailed(
          any(),
          useCache: any(named: 'useCache'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).thenAnswer((_) => answer());
    }

    int relayReads() => verify(
      () => client.queryEventsDetailed(
        any(),
        useCache: any(named: 'useCache'),
        requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
      ),
    ).callCount;

    /// Caches [event] the way a relay fetch does and reads it back, which is
    /// where a profile loses its tags: `user_profiles` stores none.
    Future<UserProfile> cacheAndReadBack(Event event) async {
      await repository.cacheProfile(UserProfile.fromNostrEvent(event));
      final cached = await repository.getCachedProfile(pubkey: pubkey);
      expect(cached!.eventId, equals(event.id));
      expect(cached.rawTags, isEmpty);
      return cached;
    }

    List<List<String>> publishedTags() =>
        verify(
              () => client.sendProfileAwaitOk(
                profileContent: any(named: 'profileContent'),
                tags: captureAny(named: 'tags'),
              ),
            ).captured.single
            as List<List<String>>;

    /// A repository that asks Funnelcake first, as production does, so a batch
    /// lookup can record an erasure while a read is pending.
    ProfileRepository repositoryWithApi(
      FunnelcakeApiClient api, {
      VanishedProfilesDao? vanishedProfilesDao,
    }) => ProfileRepository(
      nostrClient: client,
      userProfilesDao: db.userProfilesDao,
      httpClient: _MockHttpClient(),
      funnelcakeApiClient: api,
      vanishedProfilesDao: vanishedProfilesDao ?? db.vanishedProfilesDao,
    );

    /// Funnelcake's answer for a batch lookup of the account: erased.
    void stubBatchReportsErased(_MockFunnelcakeApiClient api) {
      when(() => api.getBulkProfiles(any())).thenAnswer(
        (_) async => const BulkProfilesResponse(
          profiles: {pubkey: UserProfileVanished(pubkey: pubkey)},
        ),
      );
    }

    void expectNoPublish() => verifyNever(
      () => client.sendProfileAwaitOk(
        profileContent: any(named: 'profileContent'),
        tags: any(named: 'tags'),
      ),
    );

    group('saveProfileEvent', () {
      test(
        'a direct settings save waits for a timestamped REST projection',
        () async {
          final projection = UserProfile.fromUserProfileFound(
            UserProfileFound(
              profile: UserProfileData.fromJson(pubkey, const {
                'display_name': 'Newer REST name',
                'profile_updated': '2026-10-01T00:00:00Z',
              }),
            ),
          );
          stubRelayRead(
            () async => (
              events: [indexerKind0(createdAt: 1789000000)],
              timedOut: false,
              noRelays: false,
            ),
          );

          await expectLater(
            repository.saveProfileEvent(
              displayName: 'Newer REST name',
              currentProfile: projection,
              useLatestProfileFields: true,
            ),
            throwsA(isA<ProfilePublishSeedUnavailableException>()),
          );
          expectNoPublish();
        },
      );

      test('a settings-only save asks the relays again after an earlier read '
          'cached a miss', () async {
        // A remix save's own read finds no Kind 0 before the creator publishes
        // one on another device.
        stubRelayRead(() async => answered);
        expect(
          await repository.fetchFreshProfile(
            pubkey: pubkey,
            requireRawKind0: true,
          ),
          isNull,
        );
        stubRelayRead(
          () async =>
              (events: [relayKind0()], timedOut: false, noRelays: false),
        );

        await repository.saveProfileEvent(
          displayName: 'Ignored',
          nip05: 'alice@example.com',
          useLatestProfileFields: true,
        );

        expect(publishedTags(), equals(relayTags));
      });

      test('a save whose read returns an older copy than the last confirmed '
          'save seeds from that save', () async {
        // The second save is stamped past the first, so it carries createdAt.
        when(
          () => client.sendProfileAwaitOk(
            profileContent: any(named: 'profileContent'),
            tags: any(named: 'tags'),
            requireDefaultRelay: any(named: 'requireDefaultRelay'),
            createdAt: any(named: 'createdAt'),
          ),
        ).thenAnswer(
          (invocation) async => PublishSuccess(
            event: Event(
              pubkey,
              0,
              invocation.namedArguments[#tags] as List<List<String>>,
              jsonEncode(invocation.namedArguments[#profileContent]),
              createdAt: invocation.namedArguments[#createdAt] as int?,
            ),
          ),
        );
        stubRelayRead(
          () async => (
            events: [relayKind0(createdAt: 1790000100, name: 'Newer')],
            timedOut: false,
            noRelays: false,
          ),
        );
        await repository.saveProfileEvent(
          displayName: 'Ignored',
          nip05: 'alice@example.com',
          useLatestProfileFields: true,
        );
        // The relays now serve the copy before both saves.
        stubRelayRead(
          () async =>
              (events: [relayKind0()], timedOut: false, noRelays: false),
        );

        await repository.saveProfileEvent(displayName: 'Edited');

        final published =
            verify(
                  () => client.sendProfileAwaitOk(
                    profileContent: captureAny(named: 'profileContent'),
                    tags: any(named: 'tags'),
                    requireDefaultRelay: any(named: 'requireDefaultRelay'),
                    createdAt: any(named: 'createdAt'),
                  ),
                ).captured.last
                as Map<String, dynamic>;
        expect(published['display_name'], 'Edited');
        expect(published['nip05'], 'alice@example.com');
      });

      test('republishes the relay copy with its tags', () async {
        final cached = await cacheAndReadBack(relayKind0());
        stubRelayRead(
          () async => (
            events: [relayKind0()],
            timedOut: false,
            noRelays: false,
          ),
        );

        await repository.saveProfileEvent(
          displayName: 'After',
          currentProfile: cached,
        );

        expect(publishedTags(), equals(relayTags));
      });

      test(
        'a settings-only save uses the newer relay profile fields',
        () async {
          final older = UserProfile.fromNostrEvent(relayKind0());
          final newer = Event(
            pubkey,
            0,
            const [],
            jsonEncode({
              'display_name': 'New display name',
              'about': 'New bio',
              'website': 'https://example.com/new',
              'picture': 'https://example.com/new.png',
              'banner': 'https://example.com/new-banner.png',
            }),
            createdAt: 1790000001,
          );
          stubRelayRead(
            () async => (events: [newer], timedOut: false, noRelays: false),
          );

          final saved = await repository.saveProfileEvent(
            displayName: 'Old display name',
            about: 'Old bio',
            website: 'https://example.com/old',
            picture: 'https://example.com/old.png',
            banner: 'https://example.com/old-banner.png',
            currentProfile: older,
            allowVideoReuse: false,
            useLatestProfileFields: true,
          );

          expect(saved.rawData, {
            ...UserProfile.fromNostrEvent(newer).rawData,
            divineAllowVideoReuseKey: false,
          });
          expect(saved.rawTags, isEmpty);
        },
      );

      test('a settings-only save defers when the newer cached profile lacks '
          'the tags the lagging relay copy carries', () async {
        final opened = UserProfile.fromNostrEvent(relayKind0());
        await cacheAndReadBack(relayKind0(createdAt: 1790000100));
        stubRelayRead(
          () async => (
            events: [relayKind0()],
            timedOut: false,
            noRelays: false,
          ),
        );

        await expectLater(
          repository.saveProfileEvent(
            displayName: 'Before',
            currentProfile: opened,
            useLatestProfileFields: true,
          ),
          throwsA(isA<ProfilePublishSeedUnavailableException>()),
        );
        expectNoPublish();
      });

      for (final relayEvents in [
        <Event>[],
        [indexerKind0(createdAt: 1789000000)],
      ]) {
        test(
          'a settings-only save protects known tags when the relay '
          '${relayEvents.isEmpty ? 'misses' : 'serves an older tagless copy'}',
          () async {
            final opened = UserProfile.fromNostrEvent(relayKind0());
            await cacheAndReadBack(relayKind0(createdAt: 1790000100));
            stubRelayRead(
              () async =>
                  (events: relayEvents, timedOut: false, noRelays: false),
            );

            await expectLater(
              repository.saveProfileEvent(
                displayName: 'Before',
                currentProfile: opened,
                useLatestProfileFields: true,
              ),
              throwsA(isA<ProfilePublishSeedUnavailableException>()),
            );
            expectNoPublish();
          },
        );
      }

      test(
        'defers instead of republishing when the relay read times out',
        () async {
          final cached = await cacheAndReadBack(relayKind0());
          stubRelayRead(
            () async => (events: <Event>[], timedOut: true, noRelays: false),
          );

          await expectLater(
            repository.saveProfileEvent(
              displayName: 'After',
              currentProfile: cached,
            ),
            throwsA(
              isA<ProfilePublishSeedUnavailableException>().having(
                (error) => error.toString(),
                'diagnostic',
                startsWith('ProfilePublishSeedUnavailableException:'),
              ),
            ),
          );
          expectNoPublish();
        },
      );

      test('defers when no relay took the read', () async {
        final cached = await cacheAndReadBack(relayKind0());
        stubRelayRead(
          () async => (events: <Event>[], timedOut: false, noRelays: true),
        );

        await expectLater(
          repository.saveProfileEvent(
            displayName: 'After',
            currentProfile: cached,
          ),
          throwsA(isA<ProfilePublishFailedException>()),
        );
        expectNoPublish();
      });

      test('defers when the relay read throws', () async {
        final cached = await cacheAndReadBack(relayKind0());
        when(
          () => client.queryEventsDetailed(
            any(),
            useCache: any(named: 'useCache'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenThrow(Exception('socket closed'));

        await expectLater(
          repository.saveProfileEvent(
            displayName: 'After',
            currentProfile: cached,
          ),
          throwsA(isA<ProfilePublishFailedException>()),
        );
        expectNoPublish();
      });

      test('defers when the relay read outlasts the save budget', () async {
        final cached = await cacheAndReadBack(relayKind0());
        fakeAsync((async) {
          stubRelayRead(() => Completer<_RelayRead>().future);
          Object? failure;
          unawaited(
            repository
                .saveProfileEvent(displayName: 'After', currentProfile: cached)
                .then<void>((_) {}, onError: (Object e) => failure = e),
          );

          async
            ..elapse(const Duration(seconds: 3, milliseconds: 999))
            ..flushMicrotasks();
          expect(failure, isNull);

          async
            ..elapse(const Duration(milliseconds: 2))
            ..flushMicrotasks();
          expect(failure, isA<ProfilePublishFailedException>());
          expectNoPublish();
        });
      });

      test(
        'defers a first save with no local copy when the read is inconclusive',
        () async {
          stubRelayRead(
            () async => (events: <Event>[], timedOut: true, noRelays: false),
          );

          await expectLater(
            repository.saveProfileEvent(displayName: 'First'),
            throwsA(isA<ProfilePublishFailedException>()),
          );
          expectNoPublish();
        },
      );

      test(
        'publishes from the local copy when every relay answered with none',
        () async {
          final cached = await cacheAndReadBack(relayKind0());
          stubRelayRead(() async => answered);

          await repository.saveProfileEvent(
            displayName: 'After',
            currentProfile: cached,
          );

          expect(publishedTags(), isEmpty);
        },
      );

      test('does not wait for a hanging indexer after connected relays confirm '
          'there is no Kind 0', () {
        final indexerRead = Completer<List<Event>>();
        when(
          () => client.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) => indexerRead.future);
        stubRelayRead(() async => answered);

        fakeAsync((async) {
          var completed = false;
          Object? failure;
          unawaited(
            repository
                .saveProfileEvent(displayName: 'First')
                .then<void>(
                  (_) => completed = true,
                  onError: (Object error) => failure = error,
                ),
          );

          async.flushMicrotasks();
          expect(completed, isTrue);
          expect(failure, isNull);
          expect(publishedTags(), isEmpty);

          indexerRead.complete(<Event>[]);
          async.flushMicrotasks();
        });
      });

      test('defers when the cached copy is newer than the relay copy but '
          'cannot carry its tags', () async {
        // The first save landed T1 and the cache holds it, tagless. The relay
        // still serves T0 because it has not indexed T1 yet.
        final cachedT1 = await cacheAndReadBack(
          relayKind0(createdAt: 1790000100, name: 'Edited once'),
        );
        stubRelayRead(
          () async => (
            events: [relayKind0()],
            timedOut: false,
            noRelays: false,
          ),
        );

        await expectLater(
          repository.saveProfileEvent(
            displayName: 'Edited twice',
            currentProfile: cachedT1,
          ),
          throwsA(isA<ProfilePublishFailedException>()),
        );
        expectNoPublish();
      });

      test(
        'waits for connected relays before choosing over an older indexer',
        () async {
          final cachedT1 = await cacheAndReadBack(
            relayKind0(createdAt: 1790000100, name: 'Edited once'),
          );
          final connectedRead = Completer<_RelayRead>();
          stubRelayRead(() => connectedRead.future);
          when(
            () => client.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => [indexerKind0()]);

          final save = repository.saveProfileEvent(
            displayName: 'Edited twice',
            currentProfile: cachedT1,
          );
          await Future<void>.delayed(Duration.zero);
          connectedRead.complete((
            events: [relayKind0()],
            timedOut: false,
            noRelays: false,
          ));

          await expectLater(
            save,
            throwsA(isA<ProfilePublishFailedException>()),
          );
          expectNoPublish();
        },
      );

      test(
        'defers when a timed-out raw read contains a partial profile',
        () async {
          final cached = await cacheAndReadBack(relayKind0());
          stubRelayRead(
            () async =>
                (events: [relayKind0()], timedOut: true, noRelays: false),
          );

          await expectLater(
            repository.saveProfileEvent(
              displayName: 'After',
              currentProfile: cached,
            ),
            throwsA(isA<ProfilePublishFailedException>()),
          );
          expectNoPublish();
        },
      );

      test('publishes a newer local copy that carries its own tags', () async {
        final inMemoryT1 = UserProfile.fromNostrEvent(
          relayKind0(createdAt: 1790000100, name: 'Edited once'),
        );
        stubRelayRead(
          () async => (
            events: [relayKind0()],
            timedOut: false,
            noRelays: false,
          ),
        );

        await repository.saveProfileEvent(
          displayName: 'Edited twice',
          currentProfile: inMemoryT1,
        );

        expect(publishedTags(), equals(relayTags));
      });

      test(
        'defers when another lookup erases the account while the save waits '
        'on Funnelcake',
        () async {
          final api = _MockFunnelcakeApiClient();
          final restStarted = Completer<void>();
          final releaseRest = Completer<void>();
          when(() => api.isAvailable).thenReturn(true);
          // The save's own answer predates the erasure the batch learns.
          when(() => api.getUserProfile(pubkey)).thenAnswer((_) async {
            restStarted.complete();
            await releaseRest.future;
            return UserProfileFound(
              profile: UserProfileData.fromJson(pubkey, const {
                'display_name': 'Before',
              }),
            );
          });
          stubBatchReportsErased(api);
          stubRelayRead(
            () async => (
              events: [relayKind0()],
              timedOut: false,
              noRelays: false,
            ),
          );
          final saving = repositoryWithApi(api);
          // Not cached, so the batch below asks Funnelcake; it carries no tags.
          final local = UserProfile(
            pubkey: pubkey,
            rawData: const {'name': 'exampleviner', 'display_name': 'Before'},
            createdAt: DateTime.fromMillisecondsSinceEpoch(1790000000 * 1000),
            eventId: relayKind0().id,
          );

          final save = saving.saveProfileEvent(
            displayName: 'After',
            currentProfile: local,
          );
          await restStarted.future;
          expect(await saving.fetchBatchProfiles(pubkeys: [pubkey]), isEmpty);
          expect(saving.isVanished(pubkey), isTrue);
          releaseRest.complete();

          await expectLater(
            save,
            throwsA(isA<ProfilePublishSeedUnavailableException>()),
          );
          expectNoPublish();
        },
      );

      test(
        'defers a save of an account already marked erased, as its retry does',
        () async {
          // The durable retry of a deferred save runs this same save, so it
          // must not publish from the tagless local copy either.
          final api = _MockFunnelcakeApiClient();
          when(() => api.isAvailable).thenReturn(true);
          stubBatchReportsErased(api);
          stubRelayRead(
            () async => (
              events: [relayKind0()],
              timedOut: false,
              noRelays: false,
            ),
          );
          final saving = repositoryWithApi(api);
          expect(await saving.fetchBatchProfiles(pubkeys: [pubkey]), isEmpty);
          expect(saving.isVanished(pubkey), isTrue);

          await expectLater(
            saving.saveProfileEvent(
              displayName: 'After',
              currentProfile: UserProfile.fromNostrEvent(indexerKind0()),
            ),
            throwsA(isA<ProfilePublishSeedUnavailableException>()),
          );
          expectNoPublish();
          verifyNever(
            () => client.queryEventsDetailed(
              any(),
              useCache: any(named: 'useCache'),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            ),
          );
        },
      );

      test(
        "defers when Funnelcake reports the account erased on the save's own "
        'read',
        () async {
          final api = _MockFunnelcakeApiClient();
          when(() => api.isAvailable).thenReturn(true);
          when(
            () => api.getUserProfile(pubkey),
          ).thenAnswer((_) async => const UserProfileVanished(pubkey: pubkey));
          stubRelayRead(
            () async => (
              events: [relayKind0()],
              timedOut: false,
              noRelays: false,
            ),
          );
          final saving = repositoryWithApi(api);

          await expectLater(
            saving.saveProfileEvent(
              displayName: 'After',
              currentProfile: UserProfile.fromNostrEvent(indexerKind0()),
            ),
            throwsA(isA<ProfilePublishSeedUnavailableException>()),
          );
          expect(saving.isVanished(pubkey), isTrue);
          expectNoPublish();
          verifyNever(
            () => client.queryEventsDetailed(
              any(),
              useCache: any(named: 'useCache'),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            ),
          );
        },
      );

      test(
        'defers without asking the relays when recording the erasure fails',
        () async {
          // The failed write must not read as a Funnelcake failure, which
          // would send the save's read to the relays and republish the
          // profile of an account Funnelcake just reported erased.
          final api = _MockFunnelcakeApiClient();
          final vanishedDao = _MockVanishedProfilesDao();
          when(() => api.isAvailable).thenReturn(true);
          when(
            () => api.getUserProfile(pubkey),
          ).thenAnswer((_) async => const UserProfileVanished(pubkey: pubkey));
          when(
            () => vanishedDao.markVanished(any()),
          ).thenThrow(Exception('database is locked'));
          stubRelayRead(
            () async => (
              events: [relayKind0()],
              timedOut: false,
              noRelays: false,
            ),
          );
          final saving = repositoryWithApi(
            api,
            vanishedProfilesDao: vanishedDao,
          );

          await expectLater(
            saving.saveProfileEvent(
              displayName: 'After',
              currentProfile: UserProfile.fromNostrEvent(indexerKind0()),
            ),
            throwsA(isA<ProfilePublishSeedUnavailableException>()),
          );
          expect(saving.isVanished(pubkey), isTrue);
          expectNoPublish();
          verifyNever(
            () => client.queryEventsDetailed(
              any(),
              useCache: any(named: 'useCache'),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            ),
          );
        },
      );
    });

    group('drivePendingSave', () {
      group('when the cache holds an undated REST profile', () {
        test('a loaded raw profile replaces it, so an older relay copy '
            'without tags cannot win the save', () async {
          final api = _MockFunnelcakeApiClient();
          when(() => api.isAvailable).thenReturn(true);
          when(() => api.getUserProfile(pubkey)).thenAnswer(
            (_) async => UserProfileFound(
              profile: UserProfileData.fromJson(pubkey, const {
                'display_name': 'Undated',
              }),
            ),
          );
          repository = ProfileRepository(
            nostrClient: client,
            userProfilesDao: db.userProfilesDao,
            httpClient: _MockHttpClient(),
            funnelcakeApiClient: api,
            pendingProfileSavesDao: db.pendingProfileSavesDao,
          );
          Event untagged(int createdAt, String name) => Event(
            pubkey,
            0,
            const [],
            jsonEncode({'display_name': name}),
            createdAt: createdAt,
          );
          final loaded = untagged(1790000100, 'Loaded');

          // A display read caches the undated REST profile first.
          await repository.fetchFreshProfile(pubkey: pubkey);
          stubRelayRead(
            () async => (events: [loaded], timedOut: false, noRelays: false),
          );
          expect(
            (await repository.readProfileForEditing(
              pubkey: pubkey,
            )).profile?.displayName,
            'Loaded',
          );
          expect(
            (await repository.getCachedProfile(pubkey: pubkey))?.eventId,
            loaded.id,
          );

          await repository.enqueuePendingSave(
            const PendingProfileSave(
              pubkey: pubkey,
              displayName: 'Loaded',
              nip05: 'alice@example.com',
              useLatestProfileFields: true,
            ),
            claimConfirmed: true,
          );
          stubRelayRead(
            () async => (
              events: [untagged(1790000000, 'Older')],
              timedOut: false,
              noRelays: false,
            ),
          );
          expect(
            await repository.drivePendingSave(pubkey),
            PendingSaveDriveOutcome.confirmed,
          );
          final published =
              verify(
                    () => client.sendProfileAwaitOk(
                      profileContent: captureAny(named: 'profileContent'),
                    ),
                  ).captured.single
                  as Map<String, dynamic>;
          expect(published['display_name'], 'Loaded');
          expect(published['nip05'], 'alice@example.com');
        });
      });

      group('when a publish fails after the relays served a newer profile', () {
        Event untagged(int createdAt, String name) => Event(
          pubkey,
          0,
          const [],
          jsonEncode({'display_name': name}),
          createdAt: createdAt,
        );
        final opening = untagged(1790000000, 'Opening');
        final newer = untagged(1790000100, 'Newer');

        void stubPublish(Future<PublishResult> Function() answer) {
          when(
            () => client.sendProfileAwaitOk(
              profileContent: any(named: 'profileContent'),
              tags: any(named: 'tags'),
              requireDefaultRelay: any(named: 'requireDefaultRelay'),
            ),
          ).thenAnswer((_) => answer());
        }

        setUp(() async {
          await repository.enqueuePendingSave(
            PendingProfileSave(
              pubkey: pubkey,
              displayName: 'Opening',
              nip05: 'alice@example.com',
              useLatestProfileFields: true,
              knownProfileCreatedAt: opening.createdAtDateTime,
            ),
            claimConfirmed: true,
          );
          stubRelayRead(
            () async => (events: [newer], timedOut: false, noRelays: false),
          );
        });

        Future<void> failFirstDrive(PublishResult failure) async {
          stubPublish(() async => failure);
          expect(
            await repository.drivePendingSave(pubkey),
            PendingSaveDriveOutcome.retryableFailure,
          );
          // The cache can evict the row that first drive wrote, which leaves
          // only what the failed save remembers.
          await db.userProfilesDao.deleteProfile(pubkey);
          stubPublish(
            () async => PublishSuccess(event: untagged(1790000200, 'Saved')),
          );
          stubRelayRead(
            () async => (events: [opening], timedOut: false, noRelays: false),
          );
        }

        int publishes() => verify(
          () => client.sendProfileAwaitOk(
            profileContent: any(named: 'profileContent'),
            tags: any(named: 'tags'),
            requireDefaultRelay: any(named: 'requireDefaultRelay'),
          ),
        ).callCount;

        test(
          'a queued retry waits for it when the relays fall back to the '
          'opening copy',
          () async {
            await failFirstDrive(const PublishFailed());
            expect(publishes(), 1);

            expect(
              await repository.drivePendingSave(pubkey),
              PendingSaveDriveOutcome.retryableFailure,
            );
            expectNoPublish();
          },
        );

        test('a queued retry still waits for it after a restart', () async {
          await failFirstDrive(const PublishFailed());
          expect(publishes(), 1);

          repository = ProfileRepository(
            nostrClient: client,
            userProfilesDao: db.userProfilesDao,
            httpClient: _MockHttpClient(),
            pendingProfileSavesDao: db.pendingProfileSavesDao,
          );
          expect(
            await repository.drivePendingSave(pubkey),
            PendingSaveDriveOutcome.retryableFailure,
          );
          expectNoPublish();

          stubRelayRead(
            () async => (events: [newer], timedOut: false, noRelays: false),
          );
          expect(
            await repository.drivePendingSave(pubkey),
            PendingSaveDriveOutcome.confirmed,
          );
          final published =
              verify(
                    () => client.sendProfileAwaitOk(
                      profileContent: captureAny(named: 'profileContent'),
                      tags: any(named: 'tags'),
                      requireDefaultRelay: any(
                        named: 'requireDefaultRelay',
                      ),
                    ),
                  ).captured.single
                  as Map<String, dynamic>;
          expect(published['display_name'], 'Newer');
          expect(published['nip05'], 'alice@example.com');
        });

        test(
          'a queued retry waits for it after the relays dropped mid-publish',
          () async {
            await failFirstDrive(const PublishNoRelays());
            expect(publishes(), 1);

            repository = ProfileRepository(
              nostrClient: client,
              userProfilesDao: db.userProfilesDao,
              httpClient: _MockHttpClient(),
              pendingProfileSavesDao: db.pendingProfileSavesDao,
            );
            expect(
              await repository.drivePendingSave(pubkey),
              PendingSaveDriveOutcome.retryableFailure,
            );
            expectNoPublish();
          },
        );

        test(
          'a direct save tapped again waits for it as well',
          () async {
            await failFirstDrive(const PublishFailed());
            expect(publishes(), 1);

            await expectLater(
              repository.saveProfileEvent(
                displayName: 'Opening',
                nip05: 'alice@example.com',
                useLatestProfileFields: true,
              ),
              throwsA(isA<ProfilePublishSeedUnavailableException>()),
            );
            expectNoPublish();
          },
        );
      });

      group('when only the cache still holds the newer Kind 0', () {
        Event kind0(
          int createdAt,
          String name, {
          List<List<String>> tags = const [],
        }) => Event(
          pubkey,
          0,
          tags,
          jsonEncode({'display_name': name}),
          createdAt: createdAt,
        );
        final older = kind0(1790000000, 'Older');

        Future<void> queueNip05Save(Event known) =>
            repository.enqueuePendingSave(
              PendingProfileSave(
                pubkey: pubkey,
                displayName: 'Ignored',
                nip05: 'alice@example.com',
                useLatestProfileFields: true,
                knownProfileCreatedAt: known.createdAtDateTime,
              ),
              claimConfirmed: true,
            );

        for (final (:description, :served) in [
          (description: 'an older one', served: [older]),
          (description: 'none', served: <Event>[]),
        ]) {
          test('a queued save builds on it when the relays serve '
              '$description', () async {
            final newer = kind0(1790000100, 'Newer');
            await cacheAndReadBack(newer);
            await queueNip05Save(newer);
            stubRelayRead(
              () async => (events: served, timedOut: false, noRelays: false),
            );

            final read = await repository.readProfileForSettingsSave(
              pubkey: pubkey,
            );
            expect(read.conclusive, isTrue);
            expect(read.profile?.displayName, 'Newer');

            expect(
              await repository.drivePendingSave(pubkey),
              PendingSaveDriveOutcome.confirmed,
            );
            final published =
                verify(
                      () => client.sendProfileAwaitOk(
                        profileContent: captureAny(named: 'profileContent'),
                        tags: any(named: 'tags'),
                        requireDefaultRelay: any(named: 'requireDefaultRelay'),
                      ),
                    ).captured.single
                    as Map<String, dynamic>;
            expect(published, {
              'display_name': 'Newer',
              'nip05': 'alice@example.com',
            });
          });
        }

        for (final restarts in [false, true]) {
          test('a queued save waits when an earlier attempt saw its tags'
              '${restarts ? ', also after a restart' : ''}', () async {
            final newer = kind0(1790000100, 'Newer', tags: relayTags);
            await queueNip05Save(older);
            stubRelayRead(
              () async => (events: [newer], timedOut: false, noRelays: false),
            );
            PublishResult publishResult = const PublishFailed();
            when(
              () => client.sendProfileAwaitOk(
                profileContent: any(named: 'profileContent'),
                tags: any(named: 'tags'),
                requireDefaultRelay: any(named: 'requireDefaultRelay'),
              ),
            ).thenAnswer((_) async => publishResult);
            expect(
              await repository.drivePendingSave(pubkey),
              PendingSaveDriveOutcome.retryableFailure,
            );
            clearInteractions(client);
            publishResult = PublishSuccess(event: kind0(1790000200, 'Saved'));
            final cached = await db.userProfilesDao.getProfile(pubkey);
            expect(cached?.displayName, 'Newer');
            expect(cached?.rawTags, isEmpty);

            if (restarts) {
              repository = ProfileRepository(
                nostrClient: client,
                userProfilesDao: db.userProfilesDao,
                httpClient: _MockHttpClient(),
                pendingProfileSavesDao: db.pendingProfileSavesDao,
              );
            }
            stubRelayRead(
              () async => (events: [older], timedOut: false, noRelays: false),
            );
            expect(
              await repository.drivePendingSave(pubkey),
              PendingSaveDriveOutcome.retryableFailure,
            );
            expectNoPublish();
          });
        }

        for (final (:description, :see) in [
          (
            description: 'the editor read',
            see: (Event newer) async {
              stubRelayRead(
                () async => (events: [newer], timedOut: false, noRelays: false),
              );
              await repository.readProfileForEditing(pubkey: pubkey);
            },
          ),
          (
            description: 'an editor read before the client knew its key',
            see: (Event newer) async {
              when(() => client.publicKey).thenReturn('');
              stubRelayRead(
                () async => (events: [newer], timedOut: false, noRelays: false),
              );
              await repository.readProfileForEditing(pubkey: pubkey);
              when(() => client.publicKey).thenReturn(pubkey);
            },
          ),
          (
            description: 'a batch read',
            see: (Event newer) async {
              when(
                () => client.fetchProfile(pubkey),
              ).thenAnswer((_) async => newer);
              await repository.fetchBatchProfiles(pubkeys: [pubkey]);
            },
          ),
        ]) {
          test('a queued save waits when $description had its tags', () async {
            final newer = kind0(1790000100, 'Newer', tags: relayTags);
            await see(newer);
            final cached = await db.userProfilesDao.getProfile(pubkey);
            expect(cached?.displayName, 'Newer');
            expect(cached?.rawTags, isEmpty);
            await queueNip05Save(newer);
            stubRelayRead(
              () async => (events: [older], timedOut: false, noRelays: false),
            );

            expect(
              await repository.drivePendingSave(pubkey),
              PendingSaveDriveOutcome.retryableFailure,
            );
            expectNoPublish();
          });
        }

        test('a save waits when a settings load sees its tags while the save '
            'reads the relays', () async {
          final newer = kind0(1790000100, 'Newer', tags: relayTags);
          // Relay ingestion writes past the repository, tags dropped.
          await db.userProfilesDao.upsertProfile(
            UserProfile.fromNostrEvent(newer),
          );
          final saveRead = Completer<_RelayRead>();
          stubRelayRead(() => saveRead.future);
          final saving = expectLater(
            repository.saveProfileEvent(
              displayName: 'Edited',
              currentProfile: await db.userProfilesDao.getProfile(pubkey),
              knownProfileCreatedAt: newer.createdAtDateTime,
            ),
            throwsA(isA<ProfilePublishSeedUnavailableException>()),
          );
          await pumpEventQueue();
          expect(relayReads(), 1);

          stubRelayRead(
            () async => (events: [newer], timedOut: false, noRelays: false),
          );
          final load = await repository.readProfileForSettingsSave(
            pubkey: pubkey,
          );
          expect(load.profile?.rawTags, relayTags);
          saveRead.complete(
            (events: [older], timedOut: false, noRelays: false),
          );

          await saving;
          expectNoPublish();
        });

        test('a hanging indexer holds back neither the settings read nor a '
            'queued save', () {
          final newer = kind0(1790000100, 'Newer');
          fakeAsync((async) {
            unawaited(cacheAndReadBack(newer));
            unawaited(queueNip05Save(newer));
            async.flushMicrotasks();
            stubRelayRead(
              () async => (events: [older], timedOut: false, noRelays: false),
            );
            when(
              () => client.queryEvents(
                any(),
                tempRelays: any(named: 'tempRelays'),
                useCache: any(named: 'useCache'),
              ),
            ).thenAnswer((_) => Completer<List<Event>>().future);

            FreshProfileRead? read;
            unawaited(
              repository
                  .readProfileForSettingsSave(pubkey: pubkey)
                  .then((value) => read = value),
            );
            async.elapse(const Duration(seconds: 6));
            expect(read?.conclusive, isTrue);
            expect(read?.profile?.displayName, 'Newer');

            PendingSaveDriveOutcome? outcome;
            unawaited(
              repository
                  .drivePendingSave(pubkey)
                  .then((value) => outcome = value),
            );
            async.elapse(const Duration(seconds: 6));
            expect(outcome, PendingSaveDriveOutcome.confirmed);
          });
        });
      });

      group(
        'when the relays settle without a profile a full save knows of',
        () {
          test('the next retry asks the relays again and publishes once they '
              'serve it', () async {
            final seen = relayKind0(createdAt: 1790000100, name: 'Seen');
            await repository.enqueuePendingSave(
              const PendingProfileSave(pubkey: pubkey, displayName: 'Edited'),
              claimConfirmed: true,
            );
            stubRelayRead(
              () async => (events: [seen], timedOut: false, noRelays: false),
            );
            when(
              () => client.sendProfileAwaitOk(
                profileContent: any(named: 'profileContent'),
                tags: any(named: 'tags'),
                requireDefaultRelay: any(named: 'requireDefaultRelay'),
              ),
            ).thenAnswer((_) async => const PublishFailed());
            expect(
              await repository.drivePendingSave(pubkey),
              PendingSaveDriveOutcome.retryableFailure,
            );

            // Every relay answers, and none has the profile.
            stubRelayRead(() async => answered);
            expect(
              await repository.drivePendingSave(pubkey),
              PendingSaveDriveOutcome.retryableFailure,
            );

            stubRelayRead(
              () async => (events: [seen], timedOut: false, noRelays: false),
            );
            when(
              () => client.sendProfileAwaitOk(
                profileContent: any(named: 'profileContent'),
                tags: any(named: 'tags'),
                requireDefaultRelay: any(named: 'requireDefaultRelay'),
              ),
            ).thenAnswer(
              (invocation) async => PublishSuccess(
                event: Event(
                  pubkey,
                  0,
                  invocation.namedArguments[#tags] as List<List<String>>,
                  jsonEncode(invocation.namedArguments[#profileContent]),
                ),
              ),
            );
            expect(
              await repository.drivePendingSave(pubkey),
              PendingSaveDriveOutcome.confirmed,
            );
            final published = verify(
              () => client.sendProfileAwaitOk(
                profileContent: captureAny(named: 'profileContent'),
                tags: captureAny(named: 'tags'),
                requireDefaultRelay: any(named: 'requireDefaultRelay'),
              ),
            ).captured;
            expect(published.last, relayTags);
            expect(
              (published[published.length - 2] as Map)['display_name'],
              'Edited',
            );
          });
        },
      );

      group('when only REST has the newest profile', () {
        late _MockFunnelcakeApiClient api;
        late Event newer;

        ProfileRepository build() => ProfileRepository(
          nostrClient: client,
          userProfilesDao: db.userProfilesDao,
          httpClient: _MockHttpClient(),
          funnelcakeApiClient: api,
          pendingProfileSavesDao: db.pendingProfileSavesDao,
        );

        void restServes(Event event) =>
            when(() => api.getUserProfile(pubkey)).thenAnswer(
              (_) async => UserProfileFound(
                profile: UserProfileData.fromJson(pubkey, {
                  ...jsonDecode(event.content) as Map<String, dynamic>,
                  'profile_updated': event.createdAtDateTime.toIso8601String(),
                }),
              ),
            );

        setUp(() {
          api = _MockFunnelcakeApiClient();
          newer = relayKind0(createdAt: 1790000100, name: 'Newer');
          when(() => api.isAvailable).thenReturn(true);
          restServes(newer);
          stubRelayRead(
            () async =>
                (events: [relayKind0()], timedOut: false, noRelays: false),
          );
          repository = build();
        });

        Future<void> enqueueNip05Save() => repository.enqueuePendingSave(
          const PendingProfileSave(
            pubkey: pubkey,
            displayName: 'Before',
            nip05: 'alice@example.com',
            useLatestProfileFields: true,
          ),
          claimConfirmed: true,
        );

        test('a retry waits when REST shows it elsewhere while the relays '
            'answer', () async {
          restServes(relayKind0());
          final asked = Completer<void>();
          final answered = Completer<void>();
          stubRelayRead(() async {
            asked.complete();
            await answered.future;
            return (events: [relayKind0()], timedOut: false, noRelays: false);
          });
          await enqueueNip05Save();
          final retrying = repository.drivePendingSave(pubkey);
          await asked.future;

          restServes(newer);
          await repository.fetchFreshProfile(pubkey: pubkey);
          answered.complete();

          expect(await retrying, PendingSaveDriveOutcome.retryableFailure);
          expectNoPublish();
        });

        test('a queued retry keeps waiting after REST goes offline', () async {
          // The save was queued before REST showed the newer profile.
          await enqueueNip05Save();
          expect(
            await repository.drivePendingSave(pubkey),
            PendingSaveDriveOutcome.retryableFailure,
          );

          when(() => api.isAvailable).thenReturn(false);
          expect(
            await repository.drivePendingSave(pubkey),
            PendingSaveDriveOutcome.retryableFailure,
          );
          expectNoPublish();
        });

        test('a queued retry keeps waiting after a restart', () async {
          await enqueueNip05Save();
          expect(
            await repository.drivePendingSave(pubkey),
            PendingSaveDriveOutcome.retryableFailure,
          );

          when(() => api.isAvailable).thenReturn(false);
          repository = build();
          expect(
            await repository.drivePendingSave(pubkey),
            PendingSaveDriveOutcome.retryableFailure,
          );
          expectNoPublish();

          stubRelayRead(
            () async => (events: [newer], timedOut: false, noRelays: false),
          );
          expect(
            await repository.drivePendingSave(pubkey),
            PendingSaveDriveOutcome.confirmed,
          );
          final published =
              verify(
                    () => client.sendProfileAwaitOk(
                      profileContent: captureAny(named: 'profileContent'),
                      tags: any(named: 'tags'),
                    ),
                  ).captured.single
                  as Map<String, dynamic>;
          expect(published['display_name'], 'Newer');
          expect(published['nip05'], 'alice@example.com');
        });

        test('a save still waits for its own REST copy after reading another '
            "account's", () async {
          // A point on the curve, unlike most hand-typed hex.
          final other = 'd' * 64;
          when(() => api.getUserProfile(other)).thenAnswer(
            (_) async => UserProfileFound(
              profile: UserProfileData.fromJson(other, {
                'display_name': 'Someone else',
                'profile_updated': newer.createdAtDateTime.toIso8601String(),
              }),
            ),
          );
          // The display read notes the newer REST copy of this account.
          await repository.fetchFreshProfile(pubkey: pubkey);
          await repository.fetchFreshProfile(pubkey: other);
          when(() => api.isAvailable).thenReturn(false);

          await expectLater(
            repository.saveProfileEvent(
              displayName: 'Before',
              currentProfile: UserProfile.fromNostrEvent(relayKind0()),
              useLatestProfileFields: true,
            ),
            throwsA(isA<ProfilePublishSeedUnavailableException>()),
          );
          expectNoPublish();
        });

        group('and it was cached before REST stopped returning it', () {
          setUp(() async {
            // An earlier session, or the profile screen's own repository.
            await build().fetchFreshProfile(pubkey: pubkey);
            when(
              () => api.getUserProfile(pubkey),
            ).thenThrow(const FunnelcakeException('offline'));
          });

          test('a queued retry waits until the relays serve it', () async {
            await enqueueNip05Save();
            expect(
              await repository.drivePendingSave(pubkey),
              PendingSaveDriveOutcome.retryableFailure,
            );
            expectNoPublish();

            stubRelayRead(
              () async => (events: [newer], timedOut: false, noRelays: false),
            );
            expect(
              await repository.drivePendingSave(pubkey),
              PendingSaveDriveOutcome.confirmed,
            );
            expect(publishedTags(), equals(relayTags));
          });

          for (final (answer, result) in <(String, UserProfileResult?)>[
            (
              'answers without a profile',
              const UserProfileNotPublished(pubkey: pubkey),
            ),
            ('does not know the account', null),
          ]) {
            test('a queued retry also waits when REST $answer', () async {
              when(
                () => api.getUserProfile(pubkey),
              ).thenAnswer((_) async => result);
              await enqueueNip05Save();

              expect(
                await repository.drivePendingSave(pubkey),
                PendingSaveDriveOutcome.retryableFailure,
              );
              expectNoPublish();
            });
          }

          for (final (relays, relayEvents) in [
            ('serve an older copy', [relayKind0()]),
            ('serve no copy', <Event>[]),
          ]) {
            test(
              'the settings read is unfinished when the relays $relays',
              () async {
                stubRelayRead(
                  () async =>
                      (events: relayEvents, timedOut: false, noRelays: false),
                );

                final read = await repository.readProfileForSettingsSave(
                  pubkey: pubkey,
                );

                expect(read.conclusive, isFalse);
              },
            );
          }

          test('a queued retry and the settings read still wait when REST '
              'answers with an older copy', () async {
            restServes(relayKind0());
            await enqueueNip05Save();

            final read = await repository.readProfileForSettingsSave(
              pubkey: pubkey,
            );
            expect(read.conclusive, isFalse);
            expect(
              await repository.drivePendingSave(pubkey),
              PendingSaveDriveOutcome.retryableFailure,
            );
            expectNoPublish();
          });

          test('a full save from Edit Profile keeps its fields when REST '
              'answers with an older copy', () async {
            restServes(relayKind0());
            final opened = await repository.readProfileForEditing(
              pubkey: pubkey,
            );
            // The form holds every field; the creator edits only the bio.
            await repository.enqueuePendingSave(
              PendingProfileSave(
                pubkey: pubkey,
                displayName: opened.profile!.displayName!,
                about: 'Edited',
              ),
              claimConfirmed: true,
            );
            stubRelayRead(
              () async => (events: [newer], timedOut: false, noRelays: false),
            );
            expect(
              await repository.drivePendingSave(pubkey),
              PendingSaveDriveOutcome.confirmed,
            );

            final published = verify(
              () => client.sendProfileAwaitOk(
                profileContent: captureAny(named: 'profileContent'),
                tags: captureAny(named: 'tags'),
              ),
            ).captured;
            expect(published.first, {
              'name': 'exampleviner',
              'display_name': 'Newer',
              'about': 'Edited',
            });
            expect(published.last, relayTags);
            expect(opened.conclusive, isFalse);
          });
        });

        test('an undated REST profile does not hold back a save the relays '
            'can seed', () async {
          when(() => api.getUserProfile(pubkey)).thenAnswer(
            (_) async => UserProfileFound(
              profile: UserProfileData.fromJson(pubkey, const {
                'display_name': 'Undated',
              }),
            ),
          );

          await repository.saveProfileEvent(
            displayName: 'Before',
            currentProfile: UserProfile.fromNostrEvent(relayKind0()),
            useLatestProfileFields: true,
          );

          verify(
            () => client.sendProfileAwaitOk(
              profileContent: any(named: 'profileContent'),
              tags: any(named: 'tags'),
            ),
          ).called(1);
        });

        test('an undated REST profile holds a save back while no connected '
            'relay serves one', () async {
          when(() => api.getUserProfile(pubkey)).thenAnswer(
            (_) async => UserProfileFound(
              profile: UserProfileData.fromJson(pubkey, const {
                'display_name': 'Undated',
              }),
            ),
          );
          stubRelayRead(() async => answered);

          await expectLater(
            repository.saveProfileEvent(
              displayName: 'Before',
              currentProfile: UserProfile.fromNostrEvent(relayKind0()),
              useLatestProfileFields: true,
            ),
            throwsA(isA<ProfilePublishSeedUnavailableException>()),
          );
          expectNoPublish();
        });

        test(
          'an older REST profile does not lower what the save knows',
          () async {
            final newest = relayKind0(createdAt: 1790000200, name: 'Newest');
            await repository.enqueuePendingSave(
              PendingProfileSave(
                pubkey: pubkey,
                displayName: 'Before',
                nip05: 'alice@example.com',
                useLatestProfileFields: true,
                knownProfileCreatedAt: newest.createdAtDateTime,
              ),
              claimConfirmed: true,
            );
            expect(
              await repository.drivePendingSave(pubkey),
              PendingSaveDriveOutcome.retryableFailure,
            );

            when(() => api.isAvailable).thenReturn(false);
            repository = build();
            stubRelayRead(
              () async => (events: [newer], timedOut: false, noRelays: false),
            );
            expect(
              await repository.drivePendingSave(pubkey),
              PendingSaveDriveOutcome.retryableFailure,
            );
            expectNoPublish();
          },
        );

        test(
          'a full profile save waits for a newer REST profile in the cache',
          () async {
            // The display read sees the newer REST profile first.
            await repository.fetchFreshProfile(pubkey: pubkey);
            await repository.enqueuePendingSave(
              const PendingProfileSave(pubkey: pubkey, displayName: 'Edited'),
              claimConfirmed: true,
            );
            stubRelayRead(
              () async => (events: <Event>[], timedOut: true, noRelays: false),
            );
            expect(
              await repository.drivePendingSave(pubkey),
              PendingSaveDriveOutcome.retryableFailure,
            );

            when(() => api.isAvailable).thenReturn(false);
            repository = build();
            stubRelayRead(
              () async =>
                  (events: [relayKind0()], timedOut: false, noRelays: false),
            );
            // The relays still serve the older tagged copy: publishing from it
            // would undo the newer profile.
            expect(
              await repository.drivePendingSave(pubkey),
              PendingSaveDriveOutcome.retryableFailure,
            );
            expectNoPublish();

            stubRelayRead(
              () async => (events: [newer], timedOut: false, noRelays: false),
            );
            expect(
              await repository.drivePendingSave(pubkey),
              PendingSaveDriveOutcome.confirmed,
            );
          },
        );

        test(
          'a direct save tapped again after REST goes offline waits',
          () async {
            final opened = UserProfile.fromNostrEvent(relayKind0());
            Future<UserProfile> save() => repository.saveProfileEvent(
              displayName: 'Before',
              currentProfile: opened,
              useLatestProfileFields: true,
            );
            await expectLater(
              save(),
              throwsA(isA<ProfilePublishSeedUnavailableException>()),
            );

            when(() => api.isAvailable).thenReturn(false);
            await expectLater(
              save(),
              throwsA(isA<ProfilePublishSeedUnavailableException>()),
            );
            expectNoPublish();
          },
        );
      });

      test(
        'queued settings save waits for relays to catch newer REST metadata',
        () async {
          final api = _MockFunnelcakeApiClient();
          repository = ProfileRepository(
            nostrClient: client,
            userProfilesDao: db.userProfilesDao,
            httpClient: _MockHttpClient(),
            funnelcakeApiClient: api,
            pendingProfileSavesDao: db.pendingProfileSavesDao,
          );
          final newer = relayKind0(createdAt: 1790000100, name: 'Newer');
          when(() => api.isAvailable).thenReturn(true);
          when(() => api.getUserProfile(pubkey)).thenAnswer(
            (_) async => UserProfileFound(
              profile: UserProfileData.fromJson(pubkey, {
                'display_name': 'Newer',
                'profile_updated': newer.createdAtDateTime.toIso8601String(),
              }),
            ),
          );
          stubRelayRead(
            () async =>
                (events: [relayKind0()], timedOut: false, noRelays: false),
          );
          expect(
            (await repository.readProfileForEditing(
              pubkey: pubkey,
            )).profile?.displayName,
            'Newer',
          );
          await repository.enqueuePendingSave(
            PendingProfileSave(
              pubkey: pubkey,
              displayName: 'Newer',
              nip05: 'alice@example.com',
              useLatestProfileFields: true,
              knownProfileCreatedAt: newer.createdAtDateTime,
            ),
            claimConfirmed: true,
          );

          expect(
            await repository.drivePendingSave(pubkey),
            PendingSaveDriveOutcome.retryableFailure,
          );
          expectNoPublish();

          // A retry cannot lose the opening timestamp when REST is offline.
          when(() => api.isAvailable).thenReturn(false);
          expect(
            await repository.drivePendingSave(pubkey),
            PendingSaveDriveOutcome.retryableFailure,
          );
          expectNoPublish();

          stubRelayRead(
            () async => (events: [newer], timedOut: false, noRelays: false),
          );
          expect(
            await repository.drivePendingSave(pubkey),
            PendingSaveDriveOutcome.confirmed,
          );
          final published =
              verify(
                    () => client.sendProfileAwaitOk(
                      profileContent: captureAny(named: 'profileContent'),
                      tags: any(named: 'tags'),
                    ),
                  ).captured.single
                  as Map<String, dynamic>;
          expect(published['display_name'], 'Newer');
          expect(published['nip05'], 'alice@example.com');
        },
      );

      for (final relayEvents in [
        <Event>[],
        [indexerKind0(createdAt: 1789000000)],
      ]) {
        test(
          'queued NIP-05 defers when the tagged opening profile is absent '
          '${relayEvents.isEmpty ? 'on relays' : 'from older relay results'}',
          () async {
            final tagged = relayKind0();
            await cacheAndReadBack(tagged);
            final payload = PendingProfileSave.fromJson({
              'pubkey': pubkey,
              'displayName': 'Before',
              'nip05': 'alice@example.com',
              'useLatestProfileFields': true,
              'openingTaggedProfileCreatedAt':
                  tagged.createdAtDateTime.millisecondsSinceEpoch,
            });
            await repository.enqueuePendingSave(payload, claimConfirmed: true);
            stubRelayRead(
              () async =>
                  (events: relayEvents, timedOut: false, noRelays: false),
            );

            expect(
              await repository.drivePendingSave(pubkey),
              PendingSaveDriveOutcome.retryableFailure,
            );
            expectNoPublish();
            expect(await db.pendingProfileSavesDao.get(pubkey), isNotNull);

            stubRelayRead(
              () async => (events: [tagged], timedOut: false, noRelays: false),
            );
            expect(
              await repository.drivePendingSave(pubkey),
              PendingSaveDriveOutcome.confirmed,
            );
            expect(publishedTags(), relayTags);
            expect(await db.pendingProfileSavesDao.get(pubkey), isNull);
          },
        );
      }

      test(
        'a queued NIP-05 save prefers raw fields over an undated REST cache',
        () async {
          final projection = UserProfile.fromUserProfileFound(
            UserProfileFound(
              profile: UserProfileData.fromJson(pubkey, const {
                'display_name': 'Stale projection',
              }),
            ),
          );
          await repository.cacheProfile(projection);
          final raw = Event(
            pubkey,
            0,
            const [],
            '{"display_name":"Raw name","custom_key":"keep"}',
            createdAt: 1704067200,
          );
          stubRelayRead(
            () async => (events: [raw], timedOut: false, noRelays: false),
          );
          await repository.enqueuePendingSave(
            const PendingProfileSave(
              pubkey: pubkey,
              displayName: 'Stale projection',
              nip05: 'alice@example.com',
              useLatestProfileFields: true,
            ),
            claimConfirmed: true,
          );

          expect(
            await repository.drivePendingSave(pubkey),
            PendingSaveDriveOutcome.confirmed,
          );
          final published =
              verify(
                    () => client.sendProfileAwaitOk(
                      profileContent: captureAny(named: 'profileContent'),
                      tags: any(named: 'tags'),
                    ),
                  ).captured.single
                  as Map<String, dynamic>;
          expect(published['display_name'], 'Raw name');
          expect(published['custom_key'], 'keep');
          expect(published['nip05'], 'alice@example.com');
        },
      );
      test('re-reads the relays on the retry after an offline failure, '
          'and keeps the tags', () async {
        await cacheAndReadBack(relayKind0());
        stubRelayRead(
          () async => (events: <Event>[], timedOut: false, noRelays: true),
        );
        await repository.enqueuePendingSave(
          const PendingProfileSave(pubkey: pubkey, displayName: 'After'),
          claimConfirmed: true,
        );

        expect(
          await repository.drivePendingSave(pubkey),
          equals(PendingSaveDriveOutcome.retryableFailure),
        );
        expectNoPublish();

        stubRelayRead(
          () async => (
            events: [relayKind0()],
            timedOut: false,
            noRelays: false,
          ),
        );
        expect(
          await repository.drivePendingSave(pubkey),
          equals(PendingSaveDriveOutcome.confirmed),
        );
        expect(publishedTags(), equals(relayTags));
      });
    });

    group('fetchFreshProfile with requireRawKind0', () {
      test('keeps the connected copy when the indexer read breaks', () async {
        when(
          () => client.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer(
          (_) => Future<List<Event>>.error(StateError('indexer read broke')),
        );
        stubRelayRead(
          () async => (
            events: [relayKind0()],
            timedOut: false,
            noRelays: false,
          ),
        );

        final fresh = await repository.fetchFreshProfile(
          pubkey: pubkey,
          requireRawKind0: true,
        );

        expect(fresh?.displayName, equals('Before'));
        verify(
          () => client.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: false,
          ),
        ).called(1);
      });

      test('upgrades the cache when a newer indexer copy arrives after the '
          'connected read', () async {
        final indexerRead = Completer<List<Event>>();
        when(
          () => client.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) => indexerRead.future);
        stubRelayRead(
          () async => (
            events: [relayKind0()],
            timedOut: false,
            noRelays: false,
          ),
        );

        final fresh = await repository.fetchFreshProfile(
          pubkey: pubkey,
          requireRawKind0: true,
        );
        expect(fresh?.displayName, equals('Before'));

        indexerRead.complete([indexerKind0(createdAt: 1790000100)]);
        await Future<void>.delayed(Duration.zero);

        final cached = await repository.getCachedProfile(pubkey: pubkey);
        expect(cached?.displayName, equals('Indexer copy'));
        expect(
          cached?.createdAt,
          equals(
            DateTime.fromMillisecondsSinceEpoch(
              1790000100 * 1000,
            ),
          ),
        );
      });

      test('asks the relays again after a read that timed out', () async {
        stubRelayRead(
          () async => (events: <Event>[], timedOut: true, noRelays: false),
        );

        final first = await repository.fetchFreshProfile(
          pubkey: pubkey,
          requireRawKind0: true,
        );
        final second = await repository.fetchFreshProfile(
          pubkey: pubkey,
          requireRawKind0: true,
        );

        expect(first, isNull);
        expect(second, isNull);
        expect(relayReads(), equals(2));
      });

      test('stops asking once every relay answered with no Kind 0', () async {
        stubRelayRead(() async => answered);

        final first = await repository.fetchFreshProfile(
          pubkey: pubkey,
          requireRawKind0: true,
        );
        final second = await repository.fetchFreshProfile(
          pubkey: pubkey,
          requireRawKind0: true,
        );

        expect(first, isNull);
        expect(second, isNull);
        expect(relayReads(), equals(1));
      });
    });

    group('readFreshProfile', () {
      test('skips relays when the REST read fails after an erasure', () async {
        final api = _MockFunnelcakeApiClient();
        final restStarted = Completer<void>();
        final releaseRest = Completer<void>();
        when(() => api.isAvailable).thenReturn(true);
        when(() => api.getUserProfile(pubkey)).thenAnswer((_) async {
          restStarted.complete();
          await releaseRest.future;
          throw Exception('REST unavailable');
        });
        stubBatchReportsErased(api);
        stubRelayRead(
          () async =>
              (events: [relayKind0()], timedOut: false, noRelays: false),
        );
        final reading = repositoryWithApi(api);

        final pending = reading.readFreshProfile(
          pubkey: pubkey,
          requireRawKind0: true,
        );
        await restStarted.future;
        expect(await reading.fetchBatchProfiles(pubkeys: [pubkey]), isEmpty);
        expect(reading.isVanished(pubkey), isTrue);
        releaseRest.complete();

        final read = await pending;
        expect(read.profile, isNull);
        expect(read.conclusive, isFalse);
        verifyNever(
          () => client.queryEventsDetailed(
            any(),
            useCache: any(named: 'useCache'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        );
      });

      test(
        'stops retrying a raw read as inconclusive once the account is erased',
        () async {
          // The remix setting's save seeds from this read, with a retry, and
          // publishes nothing when it is inconclusive.
          final api = _MockFunnelcakeApiClient();
          final relayStarted = Completer<void>();
          final releaseRelay = Completer<void>();
          when(() => api.isAvailable).thenReturn(true);
          when(() => api.getUserProfile(pubkey)).thenAnswer((_) async => null);
          stubBatchReportsErased(api);
          stubRelayRead(() async {
            relayStarted.complete();
            await releaseRelay.future;
            return (events: <Event>[], timedOut: true, noRelays: false);
          });
          final reading = repositoryWithApi(api);

          final pending = reading.readFreshProfile(
            pubkey: pubkey,
            requireRawKind0: true,
            rawKind0RetryDelays: const [Duration.zero],
          );
          await relayStarted.future;
          expect(await reading.fetchBatchProfiles(pubkeys: [pubkey]), isEmpty);
          expect(reading.isVanished(pubkey), isTrue);
          releaseRelay.complete();
          final read = await pending;

          expect(read.profile, isNull);
          expect(read.conclusive, isFalse);
          expect(relayReads(), equals(1));
        },
      );
    });

    group('readProfileForEditing', () {
      Event displayKind0() => Event(
        pubkey,
        0,
        const [],
        jsonEncode({'display_name': 'Display copy'}),
        createdAt: 1789000000,
      );

      void stubDisplayRead(Event? event) => when(
        () => client.fetchProfile(pubkey),
      ).thenAnswer((_) async => event);

      test('returns the strict read when every relay settled', () async {
        stubRelayRead(
          () async => (
            events: [relayKind0()],
            timedOut: false,
            noRelays: false,
          ),
        );
        stubDisplayRead(displayKind0());

        final read = await repository.readProfileForEditing(pubkey: pubkey);

        expect(read.conclusive, isTrue);
        expect(read.profile?.displayName, 'Before');
        verifyNever(() => client.fetchProfile(pubkey));
      });

      test(
        'returns a settled miss when the display read is also empty',
        () async {
          stubRelayRead(() async => answered);
          stubDisplayRead(null);

          final read = await repository.readProfileForEditing(pubkey: pubkey);

          expect(read, (profile: null, conclusive: true));
        },
      );

      for (final relayEvents in [
        <Event>[],
        [relayKind0()],
      ]) {
        test(
          'keeps a newer REST profile when the strict relay read '
          '${relayEvents.isEmpty ? 'misses' : 'returns an older copy'}',
          () async {
            final api = _MockFunnelcakeApiClient();
            repository = ProfileRepository(
              nostrClient: client,
              userProfilesDao: db.userProfilesDao,
              httpClient: _MockHttpClient(),
              funnelcakeApiClient: api,
            );
            when(() => api.isAvailable).thenReturn(true);
            var requests = 0;
            when(() => api.getUserProfile(pubkey)).thenAnswer((_) async {
              if (requests++ > 0) throw Exception('Second request failed');
              return UserProfileFound(
                profile: UserProfileData.fromJson(pubkey, {
                  'display_name': 'Newer REST name',
                  'profile_updated': DateTime.fromMillisecondsSinceEpoch(
                    1790000100 * 1000,
                    isUtc: true,
                  ).toIso8601String(),
                }),
              );
            });
            stubRelayRead(
              () async =>
                  (events: relayEvents, timedOut: false, noRelays: false),
            );
            final read = await repository.readProfileForEditing(pubkey: pubkey);

            expect(read.profile?.displayName, 'Newer REST name');
            expect(read.conclusive, isFalse);
            expect(requests, 1);
          },
        );
      }

      test(
        'keeps the cached raw profile over an undated REST projection',
        () async {
          final api = _MockFunnelcakeApiClient();
          repository = ProfileRepository(
            nostrClient: client,
            userProfilesDao: db.userProfilesDao,
            httpClient: _MockHttpClient(),
            funnelcakeApiClient: api,
          );
          await cacheAndReadBack(relayKind0());
          when(() => api.isAvailable).thenReturn(true);
          when(() => api.getUserProfile(pubkey)).thenAnswer(
            (_) async => UserProfileFound(
              profile: UserProfileData.fromJson(pubkey, const {
                'display_name': 'Undated REST profile',
              }),
            ),
          );
          stubRelayRead(() async => answered);

          final read = await repository.readProfileForEditing(pubkey: pubkey);

          expect(read.profile?.displayName, 'Before');
          expect(read.conclusive, isFalse);
          verify(() => api.getUserProfile(pubkey)).called(1);
        },
      );

      test(
        'keeps a display profile when connected relays settle empty',
        () async {
          stubRelayRead(() async => answered);
          stubDisplayRead(displayKind0());

          final read = await repository.readProfileForEditing(pubkey: pubkey);

          expect(read.profile?.displayName, 'Display copy');
          expect(read.conclusive, isFalse);
        },
      );

      test(
        'rechecks a miss when another device has since created a profile',
        () async {
          stubRelayRead(() async => answered);
          expect(
            await repository.readFreshProfile(
              pubkey: pubkey,
              requireRawKind0: true,
            ),
            (profile: null, conclusive: true),
          );

          stubRelayRead(
            () async => (
              events: [relayKind0()],
              timedOut: false,
              noRelays: false,
            ),
          );
          final read = await repository.readProfileForEditing(pubkey: pubkey);

          expect(read.profile?.displayName, 'Before');
          expect(read.conclusive, isTrue);
        },
      );

      test(
        'a settled editor miss cannot hide a new Kind 0 from Save',
        () async {
          stubRelayRead(() async => answered);
          stubDisplayRead(null);
          final cached = await cacheAndReadBack(relayKind0());
          await repository.readProfileForEditing(pubkey: pubkey);

          stubRelayRead(
            () async => (
              events: [relayKind0(createdAt: 1790000100)],
              timedOut: false,
              noRelays: false,
            ),
          );
          await repository.saveProfileEvent(
            displayName: 'Edited name',
            currentProfile: cached,
          );

          expect(publishedTags(), relayTags);
        },
      );

      test(
        'clears a memoized miss when an editor sees an already cached Kind 0',
        () async {
          stubRelayRead(() async => answered);
          await repository.readFreshProfile(
            pubkey: pubkey,
            requireRawKind0: true,
          );
          final event = relayKind0();
          // Relay ingestion writes directly to the DAO, bypassing the memo.
          await db.userProfilesDao.upsertProfile(
            UserProfile.fromNostrEvent(event),
          );
          stubRelayRead(
            () async => (events: [event], timedOut: false, noRelays: false),
          );
          await repository.readProfileForEditing(pubkey: pubkey);

          await repository.saveProfileEvent(displayName: 'Edited name');

          expect(publishedTags(), relayTags);
        },
      );

      test(
        'keeps a newer cached Kind 0 when the relays serve an older one',
        () async {
          final newer = relayKind0(createdAt: 1790000100, name: 'Newer');
          await cacheAndReadBack(newer);
          stubRelayRead(
            () async => (
              events: [relayKind0()],
              timedOut: false,
              noRelays: false,
            ),
          );

          final read = await repository.readProfileForEditing(pubkey: pubkey);

          expect(read.profile?.displayName, 'Newer');
          expect(read.conclusive, isFalse);
        },
      );

      test(
        'keeps the cached Kind 0 that wins a same-second tie by event ID',
        () async {
          final pair = [relayKind0(name: 'One'), relayKind0(name: 'Two')]
            ..sort((a, b) => a.id.compareTo(b.id));
          final [winner, loser] = pair;
          await cacheAndReadBack(winner);
          stubRelayRead(
            () async => (events: [loser], timedOut: false, noRelays: false),
          );

          final read = await repository.readProfileForEditing(pubkey: pubkey);

          expect(read.profile?.eventId, winner.id);
          expect(read.conclusive, isFalse);
        },
      );

      test(
        'a retry after an empty relay read asks again for a profile the '
        'editor opened with tags',
        () async {
          stubRelayRead(
            () async =>
                (events: [relayKind0()], timedOut: false, noRelays: false),
          );
          final opened = await repository.readProfileForEditing(pubkey: pubkey);
          expect(opened.profile?.rawTags, relayTags);
          // Every relay briefly answers with nothing.
          stubRelayRead(() async => answered);
          final cached = await repository.getCachedProfile(pubkey: pubkey);
          Future<UserProfile> save() => repository.saveProfileEvent(
            displayName: 'Edited name',
            currentProfile: cached,
            openingTaggedProfileCreatedAt: opened.profile!.createdAt,
          );
          await expectLater(
            save(),
            throwsA(isA<ProfilePublishSeedUnavailableException>()),
          );

          stubRelayRead(
            () async =>
                (events: [relayKind0()], timedOut: false, noRelays: false),
          );
          await save();

          expect(publishedTags(), relayTags);
        },
      );

      test('falls back to the display read, unsettled, when the strict read '
          'does not settle', () async {
        stubRelayRead(
          () async => (events: <Event>[], timedOut: true, noRelays: false),
        );
        stubDisplayRead(displayKind0());

        final read = await repository.readProfileForEditing(pubkey: pubkey);

        expect(read.conclusive, isFalse);
        expect(read.profile?.displayName, 'Display copy');
      });

      for (final timedOut in [false, true]) {
        test('keeps newer cached fields when the display fallback is stale '
            'after a ${timedOut ? 'timed-out' : 'settled'} raw miss', () async {
          await cacheAndReadBack(
            relayKind0(createdAt: 1790000100, name: 'Newer'),
          );
          stubRelayRead(
            () async =>
                (events: <Event>[], timedOut: timedOut, noRelays: false),
          );
          stubDisplayRead(displayKind0());

          final read = await repository.readProfileForEditing(pubkey: pubkey);
          expect(read.profile?.displayName, 'Newer');
          expect(read.conclusive, isFalse);
        });
      }

      test(
        'reports an unsettled miss when neither read finds a profile',
        () async {
          stubRelayRead(
            () async => (events: <Event>[], timedOut: true, noRelays: false),
          );
          stubDisplayRead(null);

          final read = await repository.readProfileForEditing(pubkey: pubkey);

          expect(read, (profile: null, conclusive: false));
        },
      );
    });

    group('readProfileForSettingsSave', () {
      test(
        'does not confirm a REST profile that no connected relay serves',
        () async {
          final api = _MockFunnelcakeApiClient();
          repository = ProfileRepository(
            nostrClient: client,
            userProfilesDao: db.userProfilesDao,
            httpClient: _MockHttpClient(),
            funnelcakeApiClient: api,
          );
          when(() => api.isAvailable).thenReturn(true);
          when(() => api.getUserProfile(pubkey)).thenAnswer(
            (_) async => UserProfileFound(
              profile: UserProfileData.fromJson(pubkey, const {
                'display_name': 'Undated',
              }),
            ),
          );
          stubRelayRead(() async => answered);

          final read = await repository.readProfileForSettingsSave(
            pubkey: pubkey,
          );

          expect(read.conclusive, isFalse);
        },
      );

      test(
        'does not confirm a relay copy older than one seen this session',
        () async {
          final api = _MockFunnelcakeApiClient();
          repository = ProfileRepository(
            nostrClient: client,
            userProfilesDao: db.userProfilesDao,
            httpClient: _MockHttpClient(),
            funnelcakeApiClient: api,
          );
          when(() => api.isAvailable).thenReturn(true);
          when(() => api.getUserProfile(pubkey)).thenAnswer(
            (_) async => UserProfileFound(
              profile: UserProfileData.fromJson(pubkey, {
                'display_name': 'Newer',
                'profile_updated': relayKind0(
                  createdAt: 1790000100,
                ).createdAtDateTime.toIso8601String(),
              }),
            ),
          );
          stubRelayRead(
            () async =>
                (events: [relayKind0()], timedOut: false, noRelays: false),
          );
          // A display read notes the newer REST copy; then REST goes away.
          await repository.fetchFreshProfile(pubkey: pubkey);
          when(() => api.isAvailable).thenReturn(false);

          final read = await repository.readProfileForSettingsSave(
            pubkey: pubkey,
          );

          expect(read.conclusive, isFalse);
        },
      );

      test('asks the relays again after an earlier confirmed miss', () async {
        stubRelayRead(() async => answered);
        expect(
          await repository.readFreshProfile(
            pubkey: pubkey,
            requireRawKind0: true,
          ),
          (profile: null, conclusive: true),
        );
        stubRelayRead(
          () async =>
              (events: [relayKind0()], timedOut: false, noRelays: false),
        );
        // A plain raw read still trusts the miss it remembered.
        expect(
          await repository.readFreshProfile(
            pubkey: pubkey,
            requireRawKind0: true,
          ),
          (profile: null, conclusive: true),
        );

        final read = await repository.readProfileForSettingsSave(
          pubkey: pubkey,
        );

        expect(read.conclusive, isTrue);
        expect(read.profile?.displayName, 'Before');
      });
    });

    group('right after a save this repository confirmed', () {
      const remixingOff = {
        'name': 'exampleviner',
        'display_name': 'Before',
        divineAllowVideoReuseKey: false,
      };

      late _MockFunnelcakeApiClient api;
      late bool relaysAccept;
      final published = <Event>[];

      ProfileRepository build() => ProfileRepository(
        nostrClient: client,
        userProfilesDao: db.userProfilesDao,
        httpClient: _MockHttpClient(),
        funnelcakeApiClient: api,
        pendingProfileSavesDao: db.pendingProfileSavesDao,
      );

      setUp(() {
        api = _MockFunnelcakeApiClient();
        when(() => api.isAvailable).thenReturn(true);
        when(
          () => api.getUserProfile(pubkey),
        ).thenAnswer(
          (_) async => const UserProfileNotPublished(pubkey: pubkey),
        );
        repository = build();
        relaysAccept = true;
        published.clear();
        // A second save is stamped past the first, so it carries createdAt.
        when(
          () => client.sendProfileAwaitOk(
            profileContent: any(named: 'profileContent'),
            tags: any(named: 'tags'),
            requireDefaultRelay: any(named: 'requireDefaultRelay'),
            createdAt: any(named: 'createdAt'),
          ),
        ).thenAnswer((invocation) async {
          if (!relaysAccept) return const PublishFailed();
          final event = Event(
            pubkey,
            0,
            invocation.namedArguments[#tags] as List<List<String>>,
            jsonEncode(invocation.namedArguments[#profileContent]),
            createdAt: invocation.namedArguments[#createdAt] as int?,
          );
          published.add(event);
          return PublishSuccess(event: event);
        });
      });

      Future<UserProfile> saveRemixing({required bool allowed}) =>
          repository.saveProfileEvent(
            displayName: 'Ignored',
            allowVideoReuse: allowed,
            useLatestProfileFields: true,
          );

      void restServes(DateTime createdAt) =>
          when(() => api.getUserProfile(pubkey)).thenAnswer(
            (_) async => UserProfileFound(
              profile: UserProfileData.fromJson(pubkey, {
                'display_name': 'Before',
                'profile_updated': createdAt.toIso8601String(),
              }),
            ),
          );

      Future<UserProfile> firstSave() async {
        stubRelayRead(
          () async =>
              (events: [relayKind0()], timedOut: false, noRelays: false),
        );
        final saved = await saveRemixing(allowed: false);
        expect(saved.rawData, equals(remixingOff));
        return saved;
      }

      for (final (relays, relayEvents) in [
        ('still serve the copy it replaced', [relayKind0()]),
        ('serve no copy', <Event>[]),
      ]) {
        test('another settings save builds on it when REST shows it and the '
            'relays $relays', () async {
          restServes((await firstSave()).createdAt);
          stubRelayRead(
            () async => (events: relayEvents, timedOut: false, noRelays: false),
          );

          final saved = await repository.saveProfileEvent(
            displayName: 'Ignored',
            nip05: 'alice@example.com',
            useLatestProfileFields: true,
          );

          expect(
            saved.rawData,
            equals({...remixingOff, 'nip05': 'alice@example.com'}),
          );
          expect(saved.rawTags, equals(relayTags));
        });

        test('the settings read returns it when the relays $relays', () async {
          final first = await firstSave();
          stubRelayRead(
            () async => (events: relayEvents, timedOut: false, noRelays: false),
          );

          expect(
            await repository.readProfileForSettingsSave(pubkey: pubkey),
            (profile: first, conclusive: true),
          );
          restServes(first.createdAt);
          expect(
            await repository.readProfileForSettingsSave(pubkey: pubkey),
            (profile: first, conclusive: true),
          );
        });
      }

      test('another save does not wait for a hanging indexer', () {
        fakeAsync((async) {
          late UserProfile first;
          unawaited(firstSave().then((saved) => first = saved));
          async.flushMicrotasks();
          restServes(first.createdAt);
          // A display read notes the REST timestamp; then REST goes away.
          unawaited(repository.fetchFreshProfile(pubkey: pubkey));
          async.flushMicrotasks();
          when(() => api.isAvailable).thenReturn(false);
          when(
            () => client.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) => Completer<List<Event>>().future);

          UserProfile? second;
          unawaited(
            saveRemixing(allowed: true).then((saved) => second = saved),
          );
          async.flushMicrotasks();

          expect(second?.allowsVideoReuse, isTrue);
        });
      });

      test('another settings save builds on it when it shares a read that '
          'began before it', () async {
        stubRelayRead(
          () async =>
              (events: [indexerKind0()], timedOut: false, noRelays: false),
        );
        // A display read notes a newer REST profile; then REST goes away and
        // the cache evicts the row.
        restServes(DateTime.utc(2026, 10));
        await repository.fetchFreshProfile(pubkey: pubkey);
        await db.userProfilesDao.deleteProfile(pubkey);
        when(() => api.isAvailable).thenReturn(false);
        final indexer = Completer<List<Event>>();
        when(
          () => client.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) => indexer.future);

        // The settings load has the relays' answer and waits for the indexer
        // while an Edit Profile save is confirmed.
        final load = repository.readProfileForSettingsSave(pubkey: pubkey);
        await pumpEventQueue();
        await repository.saveProfileEvent(displayName: 'Edited');
        final second = saveRemixing(allowed: false);
        await pumpEventQueue();
        // One read for the load, one for the first save, none for the second.
        expect(relayReads(), equals(2));
        indexer.complete([]);

        expect((await second).displayName, equals('Edited'));
        await load;
      });

      test(
        'another settings save still waits for a newer REST profile',
        () async {
          final first = await firstSave();
          restServes(first.createdAt.add(const Duration(seconds: 1)));

          await expectLater(
            saveRemixing(allowed: true),
            throwsA(isA<ProfilePublishSeedUnavailableException>()),
          );
        },
      );

      test('another settings save still waits for a newer REST profile seen '
          'before REST went away', () async {
        final first = await firstSave();
        restServes(first.createdAt.add(const Duration(seconds: 1)));
        await repository.fetchFreshProfile(pubkey: pubkey);
        when(() => api.isAvailable).thenReturn(false);

        await expectLater(
          saveRemixing(allowed: true),
          throwsA(isA<ProfilePublishSeedUnavailableException>()),
        );
      });

      test('another full save still waits for a newer relay copy that a failed '
          'one read', () async {
        void relaysServe(Event event) => stubRelayRead(
          () async => (events: [event], timedOut: false, noRelays: false),
        );
        relaysServe(relayKind0());
        await repository.saveProfileEvent(displayName: 'Edited');
        relaysServe(relayKind0(createdAt: published.single.createdAt + 100));
        relaysAccept = false;
        await expectLater(
          repository.saveProfileEvent(displayName: 'Edited again'),
          throwsA(isA<ProfilePublishFailedException>()),
        );

        relaysServe(relayKind0());
        relaysAccept = true;
        await expectLater(
          repository.saveProfileEvent(displayName: 'Edited again'),
          throwsA(isA<ProfilePublishSeedUnavailableException>()),
        );
      });

      test('a queued settings save that failed still waits for it after a '
          'restart without the cached profile', () async {
        await firstSave();
        await repository.enqueuePendingSave(
          const PendingProfileSave(
            pubkey: pubkey,
            displayName: 'Ignored',
            nip05: 'alice@example.com',
            useLatestProfileFields: true,
          ),
          claimConfirmed: true,
        );
        relaysAccept = false;
        expect(
          await repository.drivePendingSave(pubkey),
          PendingSaveDriveOutcome.retryableFailure,
        );

        relaysAccept = true;
        await repository.deleteCachedProfile(pubkey: pubkey);
        repository = build();
        expect(
          await repository.drivePendingSave(pubkey),
          PendingSaveDriveOutcome.retryableFailure,
        );
        expect(published, hasLength(1));

        stubRelayRead(
          () async =>
              (events: [published.single], timedOut: false, noRelays: false),
        );
        expect(
          await repository.drivePendingSave(pubkey),
          PendingSaveDriveOutcome.confirmed,
        );
        expect(
          jsonDecode(published.last.content),
          equals({...remixingOff, 'nip05': 'alice@example.com'}),
        );
      });

      test('the settings read still needs every relay to answer', () async {
        await firstSave();
        stubRelayRead(
          () async => (events: [relayKind0()], timedOut: true, noRelays: false),
        );

        expect(
          await repository.readProfileForSettingsSave(pubkey: pubkey),
          (profile: null, conclusive: false),
        );
      });
    });

    group('when only an indexer still serves the newer copy this device '
        'cached', () {
      late Event newer;
      late Completer<List<Event>> indexer;

      setUp(() async {
        newer = relayKind0(createdAt: 1790000100, name: 'Newer');
        await cacheAndReadBack(newer);
        stubRelayRead(
          () async =>
              (events: [relayKind0()], timedOut: false, noRelays: false),
        );
        when(
          () => client.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) => (indexer = Completer<List<Event>>()).future);
      });

      Future<FreshProfileRead> readWhenIndexerServes(List<Event> events) async {
        final reading = repository.readProfileForSettingsSave(pubkey: pubkey);
        await pumpEventQueue();
        indexer.complete(events);
        return reading;
      }

      test('the settings read waits for the indexer', () async {
        final read = await readWhenIndexerServes([newer]);

        expect(read.conclusive, isTrue);
        expect(read.profile?.rawTags, equals(relayTags));
        expect(read.profile?.displayName, equals('Newer'));
      });

      test(
        'the settings read is unfinished when the indexer lost it',
        () async {
          final read = await readWhenIndexerServes([]);

          expect(read.conclusive, isFalse);
        },
      );

      test('a save from the older copy waits for the indexer', () async {
        final saving = repository.saveProfileEvent(
          displayName: 'Ignored',
          currentProfile: UserProfile.fromNostrEvent(relayKind0()),
          useLatestProfileFields: true,
        );
        await pumpEventQueue();
        indexer.complete([newer]);

        expect((await saving).displayName, equals('Newer'));
        expect(publishedTags(), equals(relayTags));
      });

      test(
        'a save from the newer copy does not wait for the indexer',
        () async {
          final saved = await repository.saveProfileEvent(
            displayName: 'Ignored',
            currentProfile: UserProfile.fromNostrEvent(newer),
            useLatestProfileFields: true,
          );

          expect(saved.displayName, equals('Newer'));
          expect(publishedTags(), equals(relayTags));
        },
      );

      test('the settings read and a save take the cached copy when the relay '
          'copy has no tags to lose', () async {
        // REST never served this copy, so its outage holds nothing back.
        final api = _MockFunnelcakeApiClient();
        when(() => api.isAvailable).thenReturn(true);
        when(
          () => api.getUserProfile(pubkey),
        ).thenThrow(const FunnelcakeException('offline'));
        repository = repositoryWithApi(api);
        stubRelayRead(
          () async =>
              (events: [indexerKind0()], timedOut: false, noRelays: false),
        );
        final read = await readWhenIndexerServes([]);
        expect(read.conclusive, isTrue);
        expect(read.profile?.displayName, equals('Newer'));

        // This indexer never answers, and the save does not wait for it.
        final saved = await repository.saveProfileEvent(
          displayName: 'Ignored',
          currentProfile: read.profile,
          useLatestProfileFields: true,
        );
        expect(saved.displayName, equals('Newer'));
      });
    });

    group('when only an indexer still serves the known newer copy', () {
      test('a save waits for the indexer instead of racing it', () async {
        final newer = relayKind0(createdAt: 1790000100, name: 'Newer');
        // A first save reads the newer copy, so it becomes known, and fails.
        stubRelayRead(
          () async => (events: [newer], timedOut: false, noRelays: false),
        );
        when(
          () => client.sendProfileAwaitOk(
            profileContent: any(named: 'profileContent'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => const PublishFailed());
        await expectLater(
          repository.saveProfileEvent(
            displayName: 'Edited',
            currentProfile: UserProfile.fromNostrEvent(relayKind0()),
          ),
          throwsA(isA<ProfilePublishFailedException>()),
        );

        // Now the connected relays serve the older copy, and only a slow
        // indexer still has the newer one.
        stubRelayRead(
          () async =>
              (events: [relayKind0()], timedOut: false, noRelays: false),
        );
        final indexer = Completer<List<Event>>();
        when(
          () => client.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) => indexer.future);
        when(
          () => client.sendProfileAwaitOk(
            profileContent: any(named: 'profileContent'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer(
          (invocation) async => PublishSuccess(
            event: Event(
              pubkey,
              0,
              const [],
              jsonEncode(invocation.namedArguments[#profileContent]),
            ),
          ),
        );

        final saving = repository.saveProfileEvent(
          displayName: 'Edited',
          currentProfile: UserProfile.fromNostrEvent(relayKind0()),
        );
        await pumpEventQueue();
        indexer.complete([newer]);
        await saving;

        final published =
            verify(
                  () => client.sendProfileAwaitOk(
                    profileContent: captureAny(named: 'profileContent'),
                    tags: any(named: 'tags'),
                  ),
                ).captured.last
                as Map<String, dynamic>;
        expect(published['display_name'], 'Edited');
      });

      test('the settings read waits for the indexer too', () async {
        final newer = relayKind0(createdAt: 1790000100, name: 'Newer');
        stubRelayRead(
          () async => (events: [newer], timedOut: false, noRelays: false),
        );
        when(
          () => client.sendProfileAwaitOk(
            profileContent: any(named: 'profileContent'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => const PublishFailed());
        await expectLater(
          repository.saveProfileEvent(
            displayName: 'Edited',
            currentProfile: UserProfile.fromNostrEvent(relayKind0()),
          ),
          throwsA(isA<ProfilePublishFailedException>()),
        );
        stubRelayRead(
          () async =>
              (events: [relayKind0()], timedOut: false, noRelays: false),
        );
        final indexer = Completer<List<Event>>();
        when(
          () => client.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) => indexer.future);

        final reading = repository.readProfileForSettingsSave(pubkey: pubkey);
        await pumpEventQueue();
        indexer.complete([newer]);
        final read = await reading;

        expect(read.conclusive, isTrue);
        expect(read.profile?.createdAt, newer.createdAtDateTime);
      });

      test(
        'a settings save waits for it after a load that did, when only REST '
        'dated the newer copy',
        () async {
          final newer = relayKind0(createdAt: 1790000100, name: 'Newer');
          final api = _MockFunnelcakeApiClient();
          repository = ProfileRepository(
            nostrClient: client,
            userProfilesDao: db.userProfilesDao,
            httpClient: _MockHttpClient(),
            funnelcakeApiClient: api,
          );
          when(() => api.isAvailable).thenReturn(true);
          when(() => api.getUserProfile(pubkey)).thenAnswer(
            (_) async => UserProfileFound(
              profile: UserProfileData.fromJson(pubkey, {
                'display_name': 'Newer',
                'profile_updated': newer.createdAtDateTime.toIso8601String(),
              }),
            ),
          );
          // The connected relays serve the older copy.
          stubRelayRead(
            () async =>
                (events: [relayKind0()], timedOut: false, noRelays: false),
          );
          // A display read notes the newer REST timestamp.
          await repository.fetchFreshProfile(pubkey: pubkey);
          // From here only a slow indexer serves the newer copy.
          late Completer<List<Event>> indexer;
          when(
            () => client.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) => (indexer = Completer<List<Event>>()).future);

          final loading = repository.readProfileForSettingsSave(
            pubkey: pubkey,
          );
          await pumpEventQueue();
          indexer.complete([newer]);
          final loaded = await loading;
          expect(loaded.conclusive, isTrue);
          expect(loaded.profile?.createdAt, newer.createdAtDateTime);

          final saving = repository.saveProfileEvent(
            displayName: 'Ignored',
            currentProfile: loaded.profile,
            useLatestProfileFields: true,
          );
          await pumpEventQueue();
          indexer.complete([newer]);
          await saving;

          final published =
              verify(
                    () => client.sendProfileAwaitOk(
                      profileContent: captureAny(named: 'profileContent'),
                      tags: any(named: 'tags'),
                      requireDefaultRelay: any(named: 'requireDefaultRelay'),
                    ),
                  ).captured.last
                  as Map<String, dynamic>;
          expect(published['display_name'], 'Newer');
        },
      );
    });
  });
}
