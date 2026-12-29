// ABOUTME: Pins that a profile save never replaces a newer Kind 0 held by a
// ABOUTME: relay on the user's list that did not answer (#12336).

import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:db_client/db_client.dart' hide Filter, ProfileStats;
import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:http/http.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:profile_repository/profile_repository.dart';

import '../support/scripted_relays.dart';

class _MockHttpClient extends Mock implements Client {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

const _key = '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12';
const _divineUrl = 'wss://divine.example';
const _otherUrl = 'wss://other.example';

void main() {
  group('ProfileRepository.saveProfileEvent', () {
    final pubkey = getPublicKey(_key);

    Event kind0(int createdAt, Map<String, dynamic> content) => Event(
      pubkey,
      0,
      [
        ['client', 'Divine'],
      ],
      jsonEncode(content),
      createdAt: createdAt,
    )..sign(_key);

    final older = kind0(1790000000, {
      'display_name': 'Alice',
      'lud16': 'old@example.com',
    });
    final newest = kind0(1790000100, {
      'display_name': 'Alice',
      'lud16': 'new@example.com',
      divineAllowVideoReuseKey: false,
    });

    late AppDatabase db;
    late _MockFunnelcakeApiClient api;

    setUp(() {
      db = AppDatabase.test(NativeDatabase.memory());
      api = _MockFunnelcakeApiClient();
      when(() => api.isAvailable).thenReturn(false);
    });

    tearDown(() async => db.close());

    /// Runs [body] with a repository over [relays], on a fake clock: a silent
    /// relay is only named after 10 s.
    void withRepository(
      List<ScriptedRelay> relays,
      Future<void> Function(ProfileRepository repository) body, {
      bool listsDivine = true,
    }) => fakeAsync((async) {
      Future<void> run() async {
        final client = await scriptedClient(
          _key,
          relays,
          listsDivine: listsDivine,
        );
        await body(
          ProfileRepository(
            nostrClient: client,
            userProfilesDao: db.userProfilesDao,
            httpClient: _MockHttpClient(),
            funnelcakeApiClient: api,
            pendingProfileSavesDao: db.pendingProfileSavesDao,
            indexerRelays: const [],
          ),
        );
        await client.dispose();
      }

      var finished = false;
      (Object, StackTrace)? failure;
      unawaited(
        run().then<void>(
          (_) => finished = true,
          onError: (Object error, StackTrace stackTrace) =>
              failure = (error, stackTrace),
        ),
      );
      async.elapse(const Duration(minutes: 2));
      if (failure case (final error, final stackTrace)?) {
        Error.throwWithStackTrace(error, stackTrace);
      }
      expect(finished, isTrue, reason: 'a relay held the test up');
    });

    void expectKeepsNewestFields(ScriptedRelay relay) {
      final content =
          jsonDecode(relay.profile!.content) as Map<String, dynamic>;
      expect(content['lud16'], 'new@example.com');
      expect(content[divineAllowVideoReuseKey], isFalse);
    }

    Matcher throwsUnanswered(ScriptedRelay relay) => throwsA(
      isA<ProfileRelaysUnansweredException>().having(
        (error) => error.relays,
        'relays',
        UnansweredProfileRelays(
          [relay.url],
          includesDefaultRelay: relay.url == _divineUrl,
        ),
      ),
    );

    Future<UserProfile> blockRemixes(ProfileRepository repository) =>
        repository.saveProfileEvent(
          displayName: 'Ignored',
          currentProfile: UserProfile.fromNostrEvent(older),
          allowVideoReuse: false,
          useLatestProfileFields: true,
        );

    final saves = <String, Future<UserProfile> Function(ProfileRepository)>{
      'Edit Profile': (repository) => repository.saveProfileEvent(
        displayName: 'Alice B',
        currentProfile: UserProfile.fromNostrEvent(older),
      ),
      'support links': (repository) => repository.saveProfileEvent(
        displayName: 'Ignored',
        currentProfile: UserProfile.fromNostrEvent(older),
        monetizationLinks: const [],
        replacedMonetizationProviders: const {},
        useLatestProfileFields: true,
      ),
      'NIP-05': (repository) => repository.saveProfileEvent(
        displayName: 'Ignored',
        nip05: 'alice@example.com',
        currentProfile: UserProfile.fromNostrEvent(older),
        useLatestProfileFields: true,
      ),
    };

    for (final MapEntry(key: name, value: save) in saves.entries) {
      for (final behavior in [
        RelayBehavior.unreachable,
        RelayBehavior.silent,
      ]) {
        for (final divineHasNewest in [true, false]) {
          final holder = divineHasNewest ? "Divine's" : 'the other';
          test('$name keeps the newest profile when $holder relay holds it '
              'and is ${behavior.name}', () {
            final divine = ScriptedRelay(
              _divineUrl,
              events: [if (divineHasNewest) newest else older],
              behavior: divineHasNewest ? behavior : RelayBehavior.answering,
            );
            final other = ScriptedRelay(
              _otherUrl,
              events: [if (divineHasNewest) older else newest],
              behavior: divineHasNewest ? RelayBehavior.answering : behavior,
            );
            final missing = divineHasNewest ? divine : other;
            final answering = divineHasNewest ? other : divine;

            withRepository([divine, other], (repository) async {
              await expectLater(save(repository), throwsUnanswered(missing));
              expect(answering.profile?.id, older.id);

              // Once it answers again, the save goes out on top of its version.
              missing.behavior = RelayBehavior.answering;
              await save(repository);
              expectKeepsNewestFields(divine);
              expectKeepsNewestFields(other);
            });
          });
        }
      }

      test('$name builds on the newest profile when every relay answers', () {
        final divine = ScriptedRelay(_divineUrl, events: [newest]);
        final other = ScriptedRelay(_otherUrl, events: [older]);

        withRepository([divine, other], (repository) async {
          await save(repository);

          expectKeepsNewestFields(divine);
          expectKeepsNewestFields(other);
        });
      });
    }

    test('says that no relay is connected when none answers', () {
      final divine = ScriptedRelay(
        _divineUrl,
        events: [newest],
        behavior: RelayBehavior.unreachable,
      );
      final other = ScriptedRelay(
        _otherUrl,
        events: [older],
        behavior: RelayBehavior.silent,
      );

      withRepository([divine, other], (repository) async {
        await expectLater(
          blockRemixes(repository),
          throwsA(isA<NoRelaysConnectedException>()),
        );
        expect(divine.profile?.id, newest.id);
        expect(other.profile?.id, older.id);
      });
    });

    group("when Divine's relay is not on the user's list", () {
      test('a remix save waits for it, because it publishes there', () {
        final divine = ScriptedRelay(
          _divineUrl,
          events: [newest],
          behavior: RelayBehavior.unreachable,
        );
        final other = ScriptedRelay(_otherUrl, events: [older]);

        withRepository([divine, other], listsDivine: false, (repository) async {
          await expectLater(
            repository.readProfileForSettingsSave(
              pubkey: pubkey,
              includeDefaultRelay: true,
            ),
            throwsUnanswered(divine),
          );
          await expectLater(blockRemixes(repository), throwsUnanswered(divine));
          expect(other.profile?.id, older.id);

          divine.behavior = RelayBehavior.answering;
          await blockRemixes(repository);
          expectKeepsNewestFields(divine);
          expectKeepsNewestFields(other);
        });
      });

      test('a remix save does not join a read that skipped it', () {
        final divine = ScriptedRelay(_divineUrl, events: [newest]);
        final other = ScriptedRelay(_otherUrl, events: [older]);

        withRepository([divine, other], listsDivine: false, (repository) async {
          final load = repository.readProfileForSettingsSave(pubkey: pubkey);
          final save = blockRemixes(repository);
          await load;
          await save;

          expectKeepsNewestFields(divine);
          expectKeepsNewestFields(other);
        });
      });

      test('any other save goes out without it and leaves its copy alone', () {
        final divine = ScriptedRelay(
          _divineUrl,
          events: [newest],
          behavior: RelayBehavior.unreachable,
        );
        final other = ScriptedRelay(_otherUrl, events: [older]);

        withRepository([divine, other], listsDivine: false, (repository) async {
          final saved = await saves['Edit Profile']!(repository);

          expect(other.profile?.id, saved.eventId);
          expect(divine.profile?.id, newest.id);
        });
      });

      test('a save stamped far ahead waits for it, because it publishes there '
          'too', () {
        // This device's clock is an hour behind the one that saved last.
        final ahead = clock.now().millisecondsSinceEpoch ~/ 1000 + 3600;
        final olderAhead = kind0(ahead, {
          'display_name': 'Alice',
          'lud16': 'old@example.com',
        });
        final newestAhead = kind0(ahead + 60, {
          'display_name': 'Alice',
          'lud16': 'new@example.com',
          divineAllowVideoReuseKey: false,
        });
        final divine = ScriptedRelay(
          _divineUrl,
          events: [newestAhead],
          behavior: RelayBehavior.unreachable,
        );
        final other = ScriptedRelay(_otherUrl, events: [olderAhead]);

        withRepository([divine, other], listsDivine: false, (repository) async {
          Future<UserProfile> save() => repository.saveProfileEvent(
            displayName: 'Alice B',
            currentProfile: UserProfile.fromNostrEvent(olderAhead),
          );

          await expectLater(save(), throwsUnanswered(divine));
          expect(other.profile?.id, olderAhead.id);

          divine.behavior = RelayBehavior.answering;
          await save();
          expectKeepsNewestFields(divine);
          expectKeepsNewestFields(other);
        });
      });
    });

    for (final MapEntry(key: name, value: save) in saves.entries) {
      test('$name names the silent relay when the API has a newer profile', () {
        final divine = ScriptedRelay(_divineUrl, events: [older]);
        final other = ScriptedRelay(
          _otherUrl,
          events: [newest],
          behavior: RelayBehavior.silent,
        );
        when(() => api.isAvailable).thenReturn(true);
        when(() => api.getUserProfile(pubkey)).thenAnswer(
          (_) async => UserProfileFound(
            profile: UserProfileData.fromJson(pubkey, const {
              'display_name': 'Alice',
              'profile_updated': '2026-10-01T00:00:00Z',
            }),
          ),
        );

        withRepository([divine, other], (repository) async {
          await expectLater(save(repository), throwsUnanswered(other));
          expect(divine.profile?.id, older.id);
        });
      });
    }

    Future<UnansweredProfileRelays?> remembered() async {
      final row = await db.pendingProfileSavesDao.get(pubkey);
      return PendingProfileSave.decode(row!.payloadJson).unansweredRelays;
    }

    test('a queued save remembers the relay until another failure', () {
      final divine = ScriptedRelay(_divineUrl, events: [older]);
      final other = ScriptedRelay(
        _otherUrl,
        events: [newest],
        behavior: RelayBehavior.unreachable,
      );

      withRepository([divine, other], (repository) async {
        await repository.enqueuePendingSave(
          PendingProfileSave(pubkey: pubkey, displayName: 'Alice B'),
          claimConfirmed: true,
        );
        expect(
          await repository.drivePendingSave(pubkey),
          PendingSaveDriveOutcome.retryableFailure,
        );
        expect(
          await remembered(),
          const UnansweredProfileRelays([_otherUrl]),
        );

        divine.behavior = RelayBehavior.unreachable;
        expect(
          await repository.drivePendingSave(pubkey),
          PendingSaveDriveOutcome.retryableFailure,
        );
        expect(await remembered(), isNull);
      });
    });

    test('a queued save forgets the relay once it answers', () {
      final divine = ScriptedRelay(_divineUrl, events: [older]);
      final other = ScriptedRelay(
        _otherUrl,
        events: [older],
        behavior: RelayBehavior.unreachable,
      );

      withRepository([divine, other], (repository) async {
        await repository.enqueuePendingSave(
          PendingProfileSave(
            pubkey: pubkey,
            displayName: 'Alice B',
            knownProfileCreatedAt: newest.createdAtDateTime,
          ),
          claimConfirmed: true,
        );
        await repository.drivePendingSave(pubkey);
        expect(await remembered(), const UnansweredProfileRelays([_otherUrl]));

        // Every relay answers now, but none serves the newer known version.
        other.behavior = RelayBehavior.answering;
        expect(
          await repository.drivePendingSave(pubkey),
          PendingSaveDriveOutcome.retryableFailure,
        );
        expect(await remembered(), isNull);
      });
    });

    test('a queued save forgets the relay after an unexpected error', () {
      final divine = ScriptedRelay(_divineUrl, events: [older]);
      final other = ScriptedRelay(
        _otherUrl,
        events: [newest],
        behavior: RelayBehavior.unreachable,
      );

      withRepository([divine, other], (repository) async {
        await repository.enqueuePendingSave(
          PendingProfileSave(pubkey: pubkey, displayName: 'Alice B'),
          claimConfirmed: true,
        );
        await repository.drivePendingSave(pubkey);
        expect(
          await remembered(),
          const UnansweredProfileRelays([_otherUrl]),
        );

        when(() => api.isAvailable).thenThrow(StateError('broken'));
        await expectLater(
          repository.drivePendingSave(pubkey),
          throwsStateError,
        );
        expect(await remembered(), isNull);
      });
    });

    test('a first save asks again after a read that found no profile', () {
      final divine = ScriptedRelay(_divineUrl);
      final other = ScriptedRelay(_otherUrl);

      withRepository([divine, other], (repository) async {
        expect(
          await repository.fetchFreshProfile(
            pubkey: pubkey,
            requireRawKind0: true,
          ),
          isNull,
        );

        // Published from another device before this one saves.
        other.events.add(newest);
        await repository.saveProfileEvent(displayName: 'Alice B');

        expectKeepsNewestFields(divine);
        expectKeepsNewestFields(other);
      });
    });
  });
}
