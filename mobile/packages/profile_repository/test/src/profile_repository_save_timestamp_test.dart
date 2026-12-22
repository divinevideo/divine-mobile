// ABOUTME: Tests the created_at a profile save is published with.
// ABOUTME: Relays keep the newest Kind 0, so a save must be newer than the
// ABOUTME: version it replaces, even when this device's clock is slow (#12335).

import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:db_client/db_client.dart' hide Filter;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:profile_repository/profile_repository.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockHttpClient extends Mock implements Client {}

void main() {
  group('saveProfileEvent created_at', () {
    final pubkey = 'a' * 64;
    final now = DateTime.utc(2026, 12, 22, 12);
    final nowSeconds = now.millisecondsSinceEpoch ~/ 1000;

    late AppDatabase db;
    late _MockNostrClient client;
    late ProfileRepository repository;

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
      UserProfile? currentProfile,
    }) async {
      when(
        () => client.queryEventsDetailed(
          any(),
          useCache: any(named: 'useCache'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).thenAnswer(
        (_) async => (
          events: [?relayCopy],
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
        return PublishSuccess(event: kind0(createdAt ?? nowSeconds));
      });

      await withClock(
        Clock.fixed(now),
        () => repository.saveProfileEvent(
          displayName: 'After',
          currentProfile: currentProfile,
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
