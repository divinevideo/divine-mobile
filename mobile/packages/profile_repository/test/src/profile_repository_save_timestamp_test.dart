// ABOUTME: Tests the created_at a profile save is published with.
// ABOUTME: Relays keep the newest Kind 0, so a save must be newer than the
// ABOUTME: version it replaces, even when this device's clock is slow (#12335).

import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:db_client/db_client.dart' hide Filter;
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

class _MockNostrClient extends Mock implements NostrClient {
  _MockNostrClient() {
    // The indexer read can only add a copy, so it answers nothing here and
    // the connected read alone decides each case.
    when(
      () => queryEvents(
        any(),
        tempRelays: any(named: 'tempRelays'),
        useCache: any(named: 'useCache'),
      ),
    ).thenAnswer((_) async => []);
  }
}

class _MockHttpClient extends Mock implements Client {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

void main() {
  group('saveProfileEvent created_at', () {
    final pubkey = 'a' * 64;
    final now = DateTime.utc(2026, 12, 22, 12);
    final nowSeconds = now.millisecondsSinceEpoch ~/ 1000;

    late AppDatabase db;
    late _MockNostrClient client;
    late ProfileRepository repository;
    late UserProfile savedProfile;

    setUpAll(() => registerFallbackValue(<Filter>[]));

    setUp(() {
      db = AppDatabase.test(NativeDatabase.memory());
      client = _MockNostrClient();
      repository = ProfileRepository(
        nostrClient: client,
        userProfilesDao: db.userProfilesDao,
        httpClient: _MockHttpClient(),
        indexerRelays: const [],
      );
      when(() => client.publicKey).thenReturn(pubkey);
    });

    tearDown(() async => db.close());

    Event kind0(int createdAt, {List<List<String>> tags = const []}) => Event(
      pubkey,
      EventKind.metadata,
      tags,
      jsonEncode({'display_name': 'Before'}),
      createdAt: createdAt,
    );

    /// Saves a profile while the relays hold [relayCopy], and returns what the
    /// save was published with.
    Future<({int? createdAt, bool requireDefaultRelay})> save({
      required Event? relayCopy,
      Event? additionalRelayCopy,
      UserProfile? currentProfile,
      String displayName = 'After',
      bool? allowVideoReuse,
      bool useLatestProfileFields = false,
    }) async {
      when(
        () => client.queryEventsDetailed(
          any(),
          useCache: any(named: 'useCache'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).thenAnswer(
        (_) async => (
          events: [?relayCopy, ?additionalRelayCopy],
          timedOut: false,
          noRelays: false,
        ),
      );
      when(
        () => client.sendProfileAwaitOk(
          profileContent: any(named: 'profileContent'),
          tags: any(named: 'tags'),
          requireDefaultRelay: any(named: 'requireDefaultRelay'),
          createdAt: any(named: 'createdAt'),
        ),
      ).thenAnswer((invocation) async {
        final createdAt = invocation.namedArguments[#createdAt] as int?;
        return PublishSuccess(
          event: Event(
            pubkey,
            EventKind.metadata,
            invocation.namedArguments[#tags] as List<List<String>>,
            jsonEncode(invocation.namedArguments[#profileContent]),
            createdAt: createdAt ?? nowSeconds,
          ),
        );
      });

      savedProfile = await withClock(
        Clock.fixed(now),
        () => repository.saveProfileEvent(
          displayName: displayName,
          currentProfile: currentProfile,
          allowVideoReuse: allowVideoReuse,
          useLatestProfileFields: useLatestProfileFields,
        ),
      );

      final [requireDefaultRelay as bool, createdAt as int?] = verify(
        () => client.sendProfileAwaitOk(
          profileContent: any(named: 'profileContent'),
          tags: any(named: 'tags'),
          requireDefaultRelay: captureAny(named: 'requireDefaultRelay'),
          createdAt: captureAny(named: 'createdAt'),
        ),
      ).captured;
      return (createdAt: createdAt, requireDefaultRelay: requireDefaultRelay);
    }

    test('is left to the client for a first profile', () async {
      expect(
        await save(relayCopy: null),
        equals((createdAt: null, requireDefaultRelay: false)),
      );
    });

    test('is left to the client when the replaced version is older', () async {
      expect(
        await save(relayCopy: kind0(nowSeconds - 1)),
        equals((createdAt: null, requireDefaultRelay: false)),
      );
    });

    test('is one second past a version from the same second', () async {
      expect(
        await save(relayCopy: kind0(nowSeconds)),
        equals((createdAt: nowSeconds + 1, requireDefaultRelay: false)),
      );
    });

    test('is one second past a replaced version that has tags', () async {
      expect(
        await save(
          relayCopy: kind0(
            nowSeconds,
            tags: const [
              ['client', 'Another App'],
            ],
          ),
        ),
        equals((createdAt: nowSeconds + 1, requireDefaultRelay: false)),
      );
    });

    test('is one second past a local copy newer than the relay one', () async {
      expect(
        await save(
          relayCopy: kind0(nowSeconds - 60),
          currentProfile: UserProfile.fromNostrEvent(kind0(nowSeconds + 5)),
        ),
        equals((createdAt: nowSeconds + 6, requireDefaultRelay: false)),
      );
    });

    test(
      'is one second past the last save while the relay serves an older copy',
      () async {
        final relayCopy = kind0(nowSeconds - 60);
        final currentProfile = UserProfile.fromNostrEvent(relayCopy);
        await save(relayCopy: relayCopy, currentProfile: currentProfile);

        expect(
          await save(relayCopy: relayCopy, currentProfile: currentProfile),
          equals((createdAt: nowSeconds + 1, requireDefaultRelay: false)),
        );
      },
    );

    test(
      'preserves the last accepted save while relays return stale data',
      () async {
        final relayCopy = kind0(
          nowSeconds - 60,
          tags: const [
            ['i', 'example:creator'],
          ],
        );
        final staleProfile = UserProfile.fromNostrEvent(relayCopy);
        await save(
          relayCopy: relayCopy,
          currentProfile: staleProfile,
          allowVideoReuse: false,
        );
        expect(savedProfile.allowsVideoReuse, isFalse);

        await save(
          relayCopy: relayCopy,
          currentProfile: staleProfile,
          displayName: 'New name',
        );
        expect(savedProfile.allowsVideoReuse, isFalse);
        expect(savedProfile.displayName, 'New name');
        expect(savedProfile.rawTags, relayCopy.tags);
        expect(
          savedProfile.createdAt.millisecondsSinceEpoch ~/ 1000,
          nowSeconds + 1,
        );

        await save(
          relayCopy: relayCopy,
          currentProfile: staleProfile,
          allowVideoReuse: true,
          useLatestProfileFields: true,
        );
        expect(savedProfile.allowsVideoReuse, isTrue);
        expect(savedProfile.displayName, 'New name');
        expect(savedProfile.rawTags, relayCopy.tags);
        expect(
          savedProfile.createdAt.millisecondsSinceEpoch ~/ 1000,
          nowSeconds + 2,
        );
      },
    );

    test(
      'restores raw tags from the accepted save when using the cache',
      () async {
        final relayCopy = kind0(
          nowSeconds - 60,
          tags: const [
            ['i', 'example:creator'],
          ],
        );
        await save(relayCopy: relayCopy);
        // The DAO preserves the accepted timestamp and content but has no tags.
        final cached = await repository.getCachedProfile(pubkey: pubkey);
        expect(cached!.rawTags, isEmpty);

        expect(
          await save(relayCopy: relayCopy, currentProfile: cached),
          equals((createdAt: nowSeconds + 1, requireDefaultRelay: false)),
        );
        expect(savedProfile.rawTags, relayCopy.tags);
      },
    );

    test('uses a newer relay profile instead of the accepted save', () async {
      final relayCopy = kind0(nowSeconds - 60);
      await save(relayCopy: relayCopy, allowVideoReuse: false);
      final newerRelayCopy = kind0(nowSeconds + 5);

      expect(
        await save(
          relayCopy: newerRelayCopy,
          currentProfile: savedProfile,
          useLatestProfileFields: true,
        ),
        equals((createdAt: nowSeconds + 6, requireDefaultRelay: false)),
      );
      expect(savedProfile.allowsVideoReuse, isTrue);
      expect(savedProfile.displayName, 'Before');
    });

    test(
      'does not restore tags removed from the newer relay profile',
      () async {
        final staleProfile = UserProfile.fromNostrEvent(
          kind0(
            nowSeconds - 60,
            tags: const [
              ['i', 'example:creator'],
            ],
          ),
        );
        expect(
          await save(
            relayCopy: kind0(nowSeconds + 5),
            currentProfile: staleProfile,
          ),
          equals((createdAt: nowSeconds + 6, requireDefaultRelay: false)),
        );
        expect(savedProfile.rawTags, isEmpty);
      },
    );

    test('reuses a confirmed tagless save even when the relay lags', () async {
      final taggedRelayCopy = kind0(
        nowSeconds - 60,
        tags: const [
          ['i', 'example:creator'],
        ],
      );
      final staleProfile = UserProfile.fromNostrEvent(taggedRelayCopy);
      await save(
        relayCopy: kind0(nowSeconds + 5),
        currentProfile: staleProfile,
      );
      expect(savedProfile.rawTags, isEmpty);

      expect(
        await save(relayCopy: taggedRelayCopy, currentProfile: staleProfile),
        equals((createdAt: nowSeconds + 7, requireDefaultRelay: false)),
      );
      expect(savedProfile.rawTags, isEmpty);
    });

    for (final (competingName, competingWins) in [
      ('New name', true),
      ('Creator 12', false),
    ]) {
      test('same-timestamp relay event wins by ID: $competingWins', () async {
        final initial = Event(
          pubkey,
          EventKind.metadata,
          const [],
          jsonEncode({
            'display_name': 'Before',
            'name': 'Creator',
            'bot': true,
            'custom_client_key': 'old',
          }),
          createdAt: nowSeconds - 60,
        );
        final staleProfile = UserProfile.fromNostrEvent(initial);
        await save(relayCopy: initial, currentProfile: staleProfile);
        final accepted = savedProfile;
        final competing = Event(
          pubkey,
          EventKind.metadata,
          const [],
          jsonEncode({
            'display_name': competingName,
            divineAllowVideoReuseKey: false,
          }),
          createdAt: nowSeconds,
        );
        expect(competing.id.compareTo(accepted.eventId) < 0, competingWins);

        await save(relayCopy: competing, currentProfile: staleProfile);
        expect(savedProfile.allowsVideoReuse, !competingWins);
        expect(
          savedProfile.rawData.containsKey('custom_client_key'),
          !competingWins,
        );
        expect(
          savedProfile.createdAt.millisecondsSinceEpoch ~/ 1000,
          nowSeconds + 1,
        );
      });
    }

    test('uses the lower ID when relays return tied profiles', () async {
      final events = [
        kind0(nowSeconds),
        Event(
          pubkey,
          EventKind.metadata,
          const [],
          jsonEncode({
            'display_name': 'Different name',
            divineAllowVideoReuseKey: false,
          }),
          createdAt: nowSeconds,
        ),
      ]..sort((first, second) => second.id.compareTo(first.id));

      await save(
        relayCopy: events.first,
        additionalRelayCopy: events.last,
        useLatestProfileFields: true,
      );
      expect(
        savedProfile.rawData,
        UserProfile.fromNostrEvent(events.last).rawData,
      );
      expect(
        savedProfile.createdAt.millisecondsSinceEpoch ~/ 1000,
        nowSeconds + 1,
      );
    });

    test('serializes overlapping saves so both edits survive', () async {
      final relayCopy = kind0(nowSeconds);
      final initial = UserProfile.fromNostrEvent(relayCopy);
      when(
        () => client.queryEventsDetailed(
          any(),
          useCache: any(named: 'useCache'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).thenAnswer(
        (_) async => (events: [relayCopy], timedOut: false, noRelays: false),
      );
      final firstStarted = Completer<void>();
      final releaseFirst = Completer<void>();
      final published = <Event>[];
      when(
        () => client.sendProfileAwaitOk(
          profileContent: any(named: 'profileContent'),
          tags: any(named: 'tags'),
          requireDefaultRelay: any(named: 'requireDefaultRelay'),
          createdAt: any(named: 'createdAt'),
        ),
      ).thenAnswer((invocation) async {
        final event = Event(
          pubkey,
          EventKind.metadata,
          invocation.namedArguments[#tags] as List<List<String>>,
          jsonEncode(invocation.namedArguments[#profileContent]),
          createdAt: invocation.namedArguments[#createdAt] as int?,
        );
        published.add(event);
        if (published.length == 1) {
          firstStarted.complete();
          await releaseFirst.future;
        }
        return PublishSuccess(event: event);
      });

      await withClock(Clock.fixed(now), () async {
        final first = repository.saveProfileEvent(
          displayName: 'New name',
          currentProfile: initial,
        );
        await firstStarted.future;
        final second = repository.saveProfileEvent(
          displayName: initial.displayName!,
          currentProfile: initial,
          allowVideoReuse: false,
          useLatestProfileFields: true,
        );
        await pumpEventQueue();
        final publishedBeforeConfirmation = published.length;
        releaseFirst.complete();
        final [firstSaved, secondSaved] = await Future.wait([first, second]);

        expect(publishedBeforeConfirmation, 1);
        expect(
          firstSaved.createdAt.millisecondsSinceEpoch ~/ 1000,
          nowSeconds + 1,
        );
        expect(
          secondSaved.createdAt.millisecondsSinceEpoch ~/ 1000,
          nowSeconds + 2,
        );
        expect(secondSaved.displayName, 'New name');
        expect(secondSaved.allowsVideoReuse, isFalse);
      });
    });

    for (final (phoneClock, relayCopyAge) in [
      ('right', 60),
      ('two minutes behind the relay', -120),
    ]) {
      test(
        'no save passes one still being signed, phone clock $phoneClock',
        () {
          fakeAsync((async) {
            var onRelay = kind0(nowSeconds - relayCopyAge);
            final initial = UserProfile.fromNostrEvent(onRelay);
            when(
              () => client.queryEventsDetailed(
                any(),
                useCache: any(named: 'useCache'),
                requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
              ),
            ).thenAnswer(
              (_) async =>
                  (events: [onRelay], timedOut: false, noRelays: false),
            );
            final signature = Completer<void>();
            var sends = 0;
            when(
              () => client.sendProfileAwaitOk(
                profileContent: any(named: 'profileContent'),
                requireDefaultRelay: any(named: 'requireDefaultRelay'),
                createdAt: any(named: 'createdAt'),
              ),
            ).thenAnswer((invocation) async {
              final event = Event(
                pubkey,
                EventKind.metadata,
                const [],
                jsonEncode(invocation.namedArguments[#profileContent]),
                createdAt:
                    invocation.namedArguments[#createdAt] as int? ??
                    clock.now().millisecondsSinceEpoch ~/ 1000,
              );
              sends++;
              if (sends == 1) await signature.future;
              // Relays answer OK to a version they drop (NIP-01).
              if (event.createdAt > onRelay.createdAt ||
                  (event.createdAt == onRelay.createdAt &&
                      event.id.compareTo(onRelay.id) < 0)) {
                onRelay = event;
              }
              return PublishSuccess(event: event);
            });
            Future<UserProfile> blockRemixes() => repository.saveProfileEvent(
              displayName: initial.displayName!,
              currentProfile: initial,
              allowVideoReuse: false,
              useLatestProfileFields: true,
            );

            UserProfile? renamed;
            unawaited(
              repository
                  .saveProfileEvent(
                    displayName: 'New name',
                    currentProfile: initial,
                  )
                  .then((saved) => renamed = saved),
            );
            Object? waitingError;
            unawaited(
              blockRemixes().then<void>(
                (_) {},
                onError: (Object error) => waitingError = error,
              ),
            );

            async.elapse(const Duration(seconds: 59));
            expect(waitingError, isNull);
            async.elapse(const Duration(seconds: 1));
            expect(waitingError, isA<ProfilePublishSeedUnavailableException>());

            UserProfile? retried;
            unawaited(blockRemixes().then((saved) => retried = saved));
            async.elapse(const Duration(seconds: 1));
            expect(sends, equals(1));

            signature.complete();
            async.flushMicrotasks();
            expect(renamed?.displayName, equals('New name'));
            expect(retried?.allowsVideoReuse, isFalse);
            final winner = UserProfile.fromNostrEvent(onRelay);
            expect(winner.displayName, equals('New name'));
            expect(winner.allowsVideoReuse, isFalse);
          }, initialTime: now);
        },
      );
    }

    test('a REST copy of the last save does not replace it', () async {
      final relayCopy = kind0(nowSeconds - 60);
      await save(relayCopy: relayCopy, allowVideoReuse: false);
      final restCopy = UserProfile.fromUserProfileFound(
        UserProfileFound(
          profile: UserProfileData(
            pubkey: pubkey,
            displayName: 'After',
            createdAt: savedProfile.createdAt,
          ),
        ),
      );

      await save(relayCopy: relayCopy, currentProfile: restCopy);
      expect(savedProfile.allowsVideoReuse, isFalse);
    });

    group('when Funnelcake is ahead of the relays', () {
      late _MockFunnelcakeApiClient api;

      setUp(() {
        api = _MockFunnelcakeApiClient();
        when(() => api.isAvailable).thenReturn(true);
        when(
          () => api.getUserProfile(pubkey),
        ).thenAnswer((_) async => UserProfileNotPublished(pubkey: pubkey));
        repository = ProfileRepository(
          nostrClient: client,
          userProfilesDao: db.userProfilesDao,
          httpClient: _MockHttpClient(),
          funnelcakeApiClient: api,
          indexerRelays: const [],
        );
      });

      void funnelcakeServes(DateTime createdAt) {
        when(() => api.getUserProfile(pubkey)).thenAnswer(
          (_) async => UserProfileFound(
            profile: UserProfileData(
              pubkey: pubkey,
              displayName: 'After',
              createdAt: createdAt,
            ),
          ),
        );
      }

      for (final (relays, relayCopy) in [
        ('serve an older copy', kind0(nowSeconds - 60)),
        ('serve no copy', null),
      ]) {
        test('builds on the last save while the relays $relays', () async {
          await save(relayCopy: relayCopy, allowVideoReuse: false);
          funnelcakeServes(savedProfile.createdAt);

          await save(relayCopy: relayCopy, displayName: 'New name');
          expect(savedProfile.displayName, equals('New name'));
          expect(savedProfile.allowsVideoReuse, isFalse);
        });
      }

      test('defers when Funnelcake is ahead of the last save too', () async {
        final relayCopy = kind0(nowSeconds - 60);
        await save(relayCopy: relayCopy);
        funnelcakeServes(savedProfile.createdAt.add(const Duration(days: 1)));

        await expectLater(
          save(relayCopy: relayCopy, displayName: 'New name'),
          throwsA(isA<ProfilePublishSeedUnavailableException>()),
        );
      });

      test('reads the relays again after they missed the last save', () async {
        await save(relayCopy: null);
        funnelcakeServes(savedProfile.createdAt);
        await expectLater(
          repository.saveProfileEvent(
            displayName: 'Cancelled',
            shouldPublish: () => false,
          ),
          throwsA(isA<ProfileSaveCancelledException>()),
        );

        final fromAnotherDevice = kind0(
          nowSeconds + 5,
          tags: const [
            ['client', 'Another App'],
          ],
        );
        await save(relayCopy: fromAnotherDevice, displayName: 'New name');
        expect(savedProfile.rawTags, equals(fromAnotherDevice.tags));
      });
    });

    test('deleting the cached profile forgets the last save', () async {
      await save(relayCopy: kind0(nowSeconds), allowVideoReuse: false);
      expect(savedProfile.allowsVideoReuse, isFalse);

      await repository.deleteCachedProfile(pubkey: pubkey);
      await save(relayCopy: null);
      expect(savedProfile.rawData, equals({'display_name': 'After'}));
    });

    test(
      'up to 30 seconds ahead does not wait for the default relay',
      () async {
        expect(
          await save(relayCopy: kind0(nowSeconds + 29)),
          equals((createdAt: nowSeconds + 30, requireDefaultRelay: false)),
        );
      },
    );

    test('further ahead needs the default relay to accept it', () async {
      expect(
        await save(relayCopy: kind0(nowSeconds + 30)),
        equals((createdAt: nowSeconds + 31, requireDefaultRelay: true)),
      );
    });
  });
}
