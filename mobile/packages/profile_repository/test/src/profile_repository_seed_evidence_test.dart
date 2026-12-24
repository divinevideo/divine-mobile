// ABOUTME: Pins what ProfileRepository carries from one profile read to later
// ABOUTME: loads and saves: the versions REST and relays have shown, reads
// ABOUTME: still in flight, and rows in the cache.

import 'dart:async';
import 'dart:convert';

import 'package:db_client/db_client.dart' hide Filter, ProfileStats;
import 'package:drift/native.dart';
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

typedef _RelayRead = ({List<Event> events, bool timedOut, bool noRelays});

void main() {
  group('ProfileRepository seed evidence', () {
    final pubkey = 'a' * 64;
    const nothing = (events: <Event>[], timedOut: false, noRelays: false);

    Event kind0(
      int createdAt,
      String name, {
      List<List<String>> tags = const [
        ['client', 'Divine'],
      ],
    }) => Event(
      pubkey,
      0,
      tags,
      jsonEncode({'display_name': name}),
      createdAt: createdAt,
    );

    final older = kind0(1790000000, 'Older');
    final newer = kind0(1790000100, 'Newer');

    late AppDatabase db;
    late _MockNostrClient client;
    late _MockFunnelcakeApiClient api;
    late ProfileRepository repository;
    late List<({Map<String, dynamic> content, List<List<String>> tags})> sent;
    late bool relaysAccept;

    setUpAll(() => registerFallbackValue(<Filter>[]));

    void relaysAnswer(FutureOr<_RelayRead> Function() read) => when(
      () => client.queryEventsDetailed(
        any(),
        useCache: any(named: 'useCache'),
        requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
      ),
    ).thenAnswer((_) async => read());

    _RelayRead serving(Event event) =>
        (events: [event], timedOut: false, noRelays: false);

    void relaysServe(Event event) => relaysAnswer(() => serving(event));

    void indexersAnswer(Future<List<Event>> Function() read) => when(
      () => client.queryEvents(
        any(),
        tempRelays: any(named: 'tempRelays'),
        useCache: any(named: 'useCache'),
      ),
    ).thenAnswer((_) => read());

    void restServes(Event event) =>
        when(() => api.getUserProfile(pubkey)).thenAnswer(
          (_) async => UserProfileFound(
            profile: UserProfileData.fromJson(pubkey, {
              ...jsonDecode(event.content) as Map<String, dynamic>,
              'profile_updated': event.createdAtDateTime.toIso8601String(),
            }),
          ),
        );

    void restReturnsNothing() => when(
      () => api.getUserProfile(pubkey),
    ).thenAnswer((_) async => null);

    setUp(() {
      db = AppDatabase.test(NativeDatabase.memory());
      client = _MockNostrClient();
      api = _MockFunnelcakeApiClient();
      repository = ProfileRepository(
        nostrClient: client,
        userProfilesDao: db.userProfilesDao,
        httpClient: _MockHttpClient(),
        funnelcakeApiClient: api,
        pendingProfileSavesDao: db.pendingProfileSavesDao,
      );
      when(() => client.publicKey).thenReturn(pubkey);
      when(() => api.isAvailable).thenReturn(true);
      restReturnsNothing();
      indexersAnswer(() async => <Event>[]);
      sent = [];
      relaysAccept = true;
      when(
        () => client.sendProfileAwaitOk(
          profileContent: any(named: 'profileContent'),
          tags: any(named: 'tags'),
          requireDefaultRelay: any(named: 'requireDefaultRelay'),
          createdAt: any(named: 'createdAt'),
        ),
      ).thenAnswer((invocation) async {
        final content =
            invocation.namedArguments[#profileContent] as Map<String, dynamic>;
        final tags =
            invocation.namedArguments[#tags] as List<List<String>>? ?? const [];
        sent.add((content: content, tags: tags));
        if (!relaysAccept) return const PublishFailed();
        return PublishSuccess(
          event: Event(pubkey, 0, tags, jsonEncode(content)),
        );
      });
    });

    tearDown(() async => db.close());

    Future<UserProfile> settingsSave({UserProfile? currentProfile}) =>
        repository.saveProfileEvent(
          displayName: 'Ignored',
          nip05: 'alice@example.com',
          currentProfile: currentProfile ?? UserProfile.fromNostrEvent(older),
          useLatestProfileFields: true,
        );

    Future<UserProfile> fullSave() => repository.saveProfileEvent(
      displayName: 'Edited',
      currentProfile: UserProfile.fromNostrEvent(older),
    );

    /// A save that reads [event] from the relays and is then refused, so the
    /// repository knows of a version the relays can stop serving.
    Future<void> refuseSaveOver(Event event) async {
      relaysServe(event);
      relaysAccept = false;
      await expectLater(
        fullSave(),
        throwsA(isA<ProfilePublishFailedException>()),
      );
      expect(sent, hasLength(1));
      sent.clear();
      relaysAccept = true;
    }

    final waits = throwsA(isA<ProfilePublishSeedUnavailableException>());

    group('readProfileForSettingsSave', () {
      test('is not confirmed when REST shows a newer profile elsewhere while '
          'the relays are read', () async {
        restServes(older);
        final reading = Completer<void>();
        final relayAnswer = Completer<_RelayRead>();
        relaysAnswer(() {
          reading.complete();
          return relayAnswer.future;
        });
        final loading = repository.readProfileForSettingsSave(pubkey: pubkey);
        await reading.future;
        // The profile screen refreshes meanwhile.
        restServes(newer);
        await repository.fetchFreshProfile(pubkey: pubkey);
        relayAnswer.complete(serving(older));

        final read = await loading;
        expect(read.profile?.displayName, 'Older');
        expect(read.conclusive, isFalse);
      });

      test('is not confirmed by relays that answer empty after a save read a '
          'profile from them', () async {
        await refuseSaveOver(newer);
        relaysAnswer(() => nothing);

        expect(
          await repository.readProfileForSettingsSave(pubkey: pubkey),
          (profile: null, conclusive: false),
        );
      });

      test('does not share a read in flight that ignores REST', () async {
        when(() => api.getUserProfile(pubkey)).thenAnswer(
          (_) async => UserProfileFound(
            profile: UserProfileData.fromJson(pubkey, const {
              'display_name': 'Undated',
            }),
          ),
        );
        final relayAnswer = Completer<_RelayRead>();
        relaysAnswer(() => relayAnswer.future);
        final plain = repository.readFreshProfile(
          pubkey: pubkey,
          requireRawKind0: true,
        );
        await pumpEventQueue();
        final loading = repository.readProfileForSettingsSave(pubkey: pubkey);
        await pumpEventQueue();
        relayAnswer.complete(nothing);

        expect(await plain, (profile: null, conclusive: true));
        expect((await loading).conclusive, isFalse);
      });

      test('caches the newer REST profile it saw', () async {
        await repository.cacheProfile(UserProfile.fromNostrEvent(older));
        restServes(newer);
        relaysServe(older);

        await repository.readProfileForSettingsSave(pubkey: pubkey);

        final cached = await repository.getCachedProfile(pubkey: pubkey);
        expect(cached?.displayName, 'Newer');
      });
    });

    group('saveProfileEvent', () {
      test('keeps waiting for the version an earlier save read, however often '
          'the relays serve an older one', () async {
        await refuseSaveOver(newer);
        relaysServe(older);

        await expectLater(fullSave(), waits);
        await expectLater(fullSave(), waits);
        expect(sent, isEmpty);
      });

      test('a settings save waits for a version REST showed before the client '
          'knew its key', () async {
        when(() => client.publicKey).thenReturn('');
        restServes(newer);
        await repository.fetchFreshProfile(pubkey: pubkey);
        when(() => client.publicKey).thenReturn(pubkey);
        restServes(older);
        relaysServe(older);

        await expectLater(settingsSave(), waits);
        expect(sent, isEmpty);
      });

      test('waits for an indexer when the connected relays serve nothing, and '
          'keeps the tags of its copy', () async {
        await refuseSaveOver(newer);
        relaysAnswer(() => nothing);
        final indexerAnswer = Completer<List<Event>>();
        indexersAnswer(() => indexerAnswer.future);

        final saving = fullSave();
        await pumpEventQueue();
        indexerAnswer.complete([newer]);
        await saving;

        expect(sent.single.tags, newer.tags);
      });

      test('does not share a read in flight that skips the indexer', () async {
        await refuseSaveOver(newer);
        final relayAnswer = Completer<_RelayRead>();
        relaysAnswer(() => relayAnswer.future);
        final indexerAnswer = Completer<List<Event>>();
        indexersAnswer(() => indexerAnswer.future);

        final plain = repository.readFreshProfile(
          pubkey: pubkey,
          requireRawKind0: true,
        );
        final saving = fullSave();
        await pumpEventQueue();
        relayAnswer.complete(serving(older));
        await plain;
        await pumpEventQueue();
        indexerAnswer.complete([newer]);
        await saving;

        expect(sent, hasLength(1));
      });

      test(
        'asks the relays again after a settings load found no profile',
        () async {
          relaysAnswer(() => nothing);
          expect(
            await repository.readProfileForSettingsSave(pubkey: pubkey),
            (profile: null, conclusive: true),
          );
          // The creator then publishes a first profile on another device.
          final elsewhere = kind0(
            1790000100,
            'Elsewhere',
            tags: const [
              ['i', 'vine:1111111111111111111'],
              ['client', 'Divine'],
            ],
          );
          relaysServe(elsewhere);

          await repository.saveProfileEvent(displayName: 'Edited');

          expect(sent.single.tags, elsewhere.tags);
        },
      );

      test('a settings save keeps the profile the screen loaded over an old '
          'REST row with a made-up date', () async {
        // An earlier app version dated this undated REST row at fetch time.
        await db.userProfilesDao.upsertProfile(
          UserProfile(
            pubkey: pubkey,
            displayName: 'Old REST row',
            rawData: const {'display_name': 'Old REST row'},
            createdAt: newer.createdAtDateTime.add(const Duration(days: 30)),
            eventId: 'rest-$pubkey',
          ),
        );
        restServes(older);
        relaysServe(older);

        await settingsSave(currentProfile: UserProfile.fromNostrEvent(newer));

        expect(sent.single.content['display_name'], 'Newer');
      });

      test('a full save goes out when REST returns nothing and a newer profile '
          'is cached from it', () async {
        restServes(newer);
        await repository.fetchFreshProfile(pubkey: pubkey);
        restReturnsNothing();
        relaysServe(older);
        // Control: a settings save takes its fields from the seed, so it waits.
        await expectLater(settingsSave(), waits);
        expect(sent, isEmpty);

        await fullSave();

        expect(sent.single.content['display_name'], 'Edited');
      });
    });

    group('drivePendingSave', () {
      test('leaves a save queued during a failing one alone', () async {
        await repository.enqueuePendingSave(
          PendingProfileSave(pubkey: pubkey, displayName: 'First'),
          claimConfirmed: true,
        );
        final reading = Completer<void>();
        final relayAnswer = Completer<_RelayRead>();
        relaysAnswer(() {
          reading.complete();
          return relayAnswer.future;
        });
        relaysAccept = false;
        final driving = repository.drivePendingSave(pubkey);
        await reading.future;
        await repository.enqueuePendingSave(
          PendingProfileSave(pubkey: pubkey, displayName: 'Second'),
          claimConfirmed: true,
        );
        relayAnswer.complete(serving(newer));

        expect(await driving, PendingSaveDriveOutcome.retryableFailure);
        expect(sent.single.content['display_name'], 'First');
        final queued = await repository.getPendingSave(pubkey);
        expect(
          PendingProfileSave.decode(queued!.payloadJson).displayName,
          'Second',
        );
      });

      test(
        'publishes over a newer profile another client saved without tags',
        () async {
          // The NIP-05 screen opened on the tagged version, and the cache row
          // it left has no tags.
          await repository.cacheProfile(UserProfile.fromNostrEvent(older));
          await repository.enqueuePendingSave(
            PendingProfileSave(
              pubkey: pubkey,
              displayName: 'Older',
              nip05: 'alice@example.com',
              useLatestProfileFields: true,
              openingTaggedProfileCreatedAt: older.createdAtDateTime,
              knownProfileCreatedAt: older.createdAtDateTime,
            ),
            claimConfirmed: true,
          );
          relaysServe(kind0(1790000100, 'Other client', tags: const []));

          expect(
            await repository.drivePendingSave(pubkey),
            PendingSaveDriveOutcome.confirmed,
          );
          expect(sent.single.content['display_name'], 'Other client');
        },
      );
    });

    group('deleteCachedProfile', () {
      test('forgets the version REST showed', () async {
        restServes(newer);
        await repository.fetchFreshProfile(pubkey: pubkey);
        restServes(older);
        relaysServe(older);
        // Control: until the eviction, that version holds a save back.
        await expectLater(settingsSave(), waits);
        expect(sent, isEmpty);

        await repository.deleteCachedProfile(pubkey: pubkey);
        await settingsSave();

        expect(sent, hasLength(1));
      });
    });
  });
}
