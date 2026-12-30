// ABOUTME: Pins that a silent relay doesn't hold up the profile editors when
// ABOUTME: the API or another relay already has the profile (#12789).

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
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:profile_repository/profile_repository.dart';

import '../support/scripted_relays.dart';

class _MockHttpClient extends Mock implements Client {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

class _MockUserProfilesDao extends Mock implements UserProfilesDao {}

const _key = '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12';
const _divineUrl = 'wss://divine.example';
const _otherUrl = 'wss://other.example';

/// One answer of the editor read, and how long after opening it arrived.
typedef _TimedRead = ({String? name, bool conclusive, Duration after});

void main() {
  group('ProfileRepository.readProfileForEditing', () {
    final pubkey = getPublicKey(_key);

    Event kind0(int createdAt, String name) => Event(
      pubkey,
      0,
      [
        ['client', 'Divine'],
      ],
      jsonEncode({'display_name': name}),
      createdAt: createdAt,
    )..sign(_key);

    final older = kind0(1790000000, 'Older');
    final newest = kind0(1790000100, 'Newest');

    late AppDatabase db;
    late _MockFunnelcakeApiClient api;

    setUpAll(() => registerFallbackValue(UserProfile.fromNostrEvent(older)));

    setUp(() {
      db = AppDatabase.test(NativeDatabase.memory());
      api = _MockFunnelcakeApiClient();
      when(() => api.isAvailable).thenReturn(false);
    });

    tearDown(() async => db.close());

    void apiServes(Event event) {
      when(() => api.isAvailable).thenReturn(true);
      when(() => api.getUserProfile(pubkey)).thenAnswer(
        (_) async => UserProfileFound(
          profile: UserProfileData.fromJson(pubkey, {
            ...jsonDecode(event.content) as Map<String, dynamic>,
            'profile_updated': event.createdAtDateTime.toIso8601String(),
          }),
        ),
      );
    }

    /// Opens an editor over [relays] on a fake clock, on a device that already
    /// holds [cached], and returns every answer it got.
    List<_TimedRead> open(
      List<ScriptedRelay> relays, {
      Event? cached,
      UserProfilesDao? userProfilesDao,
    }) {
      final reads = <_TimedRead>[];
      fakeAsync((async) {
        var finished = false;
        unawaited(() async {
          if (cached != null) {
            await db.nostrEventsDao.upsertEvent(cached);
            await db.userProfilesDao.upsertProfile(
              UserProfile.fromNostrEvent(cached),
            );
          }
          final client = await scriptedClient(_key, relays, database: db);
          final repository = ProfileRepository(
            nostrClient: client,
            userProfilesDao: userProfilesDao ?? db.userProfilesDao,
            httpClient: _MockHttpClient(),
            funnelcakeApiClient: api,
            indexerRelays: const [],
          );
          final opened = async.elapsed;
          await for (final read in repository.readProfileForEditing(
            pubkey: pubkey,
          )) {
            reads.add((
              name: read.profile?.displayName,
              conclusive: read.conclusive,
              after: async.elapsed - opened,
            ));
          }
          await client.dispose();
          finished = true;
        }());
        async.elapse(const Duration(minutes: 1));
        expect(finished, isTrue, reason: 'a relay held the test up');
      });
      return reads;
    }

    test('fills the form from the API while a relay is silent', () {
      apiServes(newest);

      final reads = open([
        ScriptedRelay(_divineUrl, events: [older]),
        ScriptedRelay(_otherUrl, behavior: RelayBehavior.silent),
      ], cached: older);

      expect(reads.first, (
        name: 'Newest',
        conclusive: false,
        after: Duration.zero,
      ));
      expect(reads.last.name, 'Newest');
      expect(reads.last.conclusive, isFalse);
    });

    test('fills the form from a relay that answers, not from the copy on this '
        'device, while the API is down and another relay is silent', () {
      final reads = open([
        ScriptedRelay(_divineUrl, events: [newest]),
        ScriptedRelay(_otherUrl, behavior: RelayBehavior.silent),
      ], cached: older);

      expect(reads.first.name, 'Newest');
      expect(reads.first.conclusive, isFalse);
      expect(
        reads.first.after,
        lessThanOrEqualTo(const Duration(seconds: 1)),
      );
      expect(reads.last.name, 'Newest');
    });

    for (final (source, apiIsUp) in [('the API', true), ('a relay', false)]) {
      test('keeps the newer copy on this device when $source answers with an '
          'older one', () {
        if (apiIsUp) apiServes(older);

        final reads = open([
          ScriptedRelay(_divineUrl, events: [older]),
          ScriptedRelay(_otherUrl, behavior: RelayBehavior.silent),
        ], cached: newest);

        expect(reads, hasLength(2));
        expect(reads.map((read) => read.name), everyElement('Newest'));
      });
    }

    test('still gives the final answer when the early read fails', () {
      final dao = _MockUserProfilesDao();
      var lookups = 0;
      when(() => dao.getProfile(pubkey)).thenAnswer((_) async {
        if (lookups++ == 0) throw Exception('database is locked');
        return db.userProfilesDao.getProfile(pubkey);
      });
      when(() => dao.upsertProfile(any())).thenAnswer(
        (invocation) => db.userProfilesDao.upsertProfile(
          invocation.positionalArguments.single as UserProfile,
        ),
      );

      final reads = open([
        ScriptedRelay(_divineUrl, events: [newest]),
        ScriptedRelay(_otherUrl, behavior: RelayBehavior.silent),
      ], userProfilesDao: dao);

      expect(reads.single.name, 'Newest');
      expect(reads.single.conclusive, isFalse);
    });

    test('ends with the newest copy once every relay has answered', () {
      apiServes(older);

      final reads = open([
        ScriptedRelay(_divineUrl, events: [older]),
        ScriptedRelay(_otherUrl, events: [newest]),
      ]);

      expect(reads.first.name, 'Older');
      expect(reads.first.conclusive, isFalse);
      expect(reads.last.name, 'Newest');
      expect(reads.last.conclusive, isTrue);
    });
  });
}
