// ABOUTME: Regression tests for the cache-backed own-followers and
// ABOUTME: own-following streams before the client's key cache fills (#8321).

import 'package:cache_sync/cache_sync.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../cache_sync/test/fake_cache_dao.dart';

class _MockNostrClient extends Mock implements NostrClient {}

/// Records every cache key read or written, so a test can see which account
/// a cache-backed stream addressed.
class _RecordingCacheDao extends FakeCacheDao {
  final touchedKeys = <String>[];

  @override
  Future<CacheEntry?> readEntry(String key) {
    touchedKeys.add(key);
    return super.readEntry(key);
  }

  @override
  Future<void> write({
    required String key,
    required String payload,
    Duration? ttl,
  }) {
    touchedKeys.add(key);
    return super.write(key: key, payload: payload, ttl: ttl);
  }
}

/// Answers follower counts locally and records whose count was asked for, so
/// the test never reaches the REST, relay and indexer count sources.
class _CountRecordingFollowRepository extends FollowRepository {
  _CountRecordingFollowRepository({required super.nostrClient})
    : super(indexerRelayUrls: const []);

  final followerCountRequests = <String>[];

  @override
  Future<int> getFollowerCount(String pubkey) async {
    followerCountRequests.add(pubkey);
    return 0;
  }
}

/// A point on secp256k1, so it is a key an account can own.
const _ownerPubkey =
    'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';

/// The error a read of the signed-in user's own follow graph reports when no
/// account's key can be resolved.
final TypeMatcher<Exception> _ownerUnavailable = isA<Exception>().having(
  (error) => error.toString(),
  'logged reason',
  contains('no signed-in account'),
);

/// Listens until the stream has settled and returns what it delivered.
///
/// Cancels rather than awaiting the end, so a stream that waits for a key
/// cannot hang the test.
Future<({List<CacheResult<T>> results, List<Object> errors})> _settle<T>(
  Stream<CacheResult<T>> stream,
) async {
  final results = <CacheResult<T>>[];
  final errors = <Object>[];
  final subscription = stream.listen(results.add, onError: errors.add);
  await pumpEventQueue();
  await subscription.cancel();
  return (results: results, errors: errors);
}

void main() {
  group(FollowRepository, () {
    late _RecordingCacheDao dao;
    late _MockNostrClient nostrClient;
    late List<Filter> sentFilters;
    late _CountRecordingFollowRepository repository;

    setUpAll(() {
      registerFallbackValue(<Filter>[]);
      registerFallbackValue(Duration.zero);
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      dao = _RecordingCacheDao();
      await CacheSync.init(dao: dao);
      nostrClient = _MockNostrClient();
      sentFilters = <Filter>[];
      when(() => nostrClient.queryEvents(any())).thenAnswer((invocation) async {
        sentFilters.addAll(
          invocation.positionalArguments.first as List<Filter>,
        );
        return <Event>[];
      });
      when(
        () => nostrClient.readEvents(
          any(),
          useCache: any(named: 'useCache'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer((invocation) async {
        sentFilters.addAll(
          invocation.positionalArguments.first as List<Filter>,
        );
        return const QueryResult(
          events: <Event>[],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
          confirmedExhaustive: true,
        );
      });
      repository = _CountRecordingFollowRepository(nostrClient: nostrClient);
    });

    /// The window between the app handing this client to its repositories
    /// and the client's `initialize()` filling the key cache: the cached read
    /// is empty, and the signer cannot produce a key yet either.
    void stubOwnerKeyNotYetCached() {
      when(() => nostrClient.publicKey).thenReturn('');
      when(() => nostrClient.hasKeys).thenReturn(false);
      when(() => nostrClient.resolvePublicKey()).thenAnswer((_) async => null);
    }

    void stubOwnerKeyCached() {
      when(() => nostrClient.publicKey).thenReturn(_ownerPubkey);
      when(() => nostrClient.hasKeys).thenReturn(true);
      when(
        () => nostrClient.resolvePublicKey(),
      ).thenAnswer((_) async => _ownerPubkey);
    }

    /// The signer already holds the key, but nothing has refreshed the
    /// client's cache from it yet. Resolving fills the cache, as the real
    /// client does.
    void stubOwnerKeyOnlyFromSigner() {
      var cached = '';
      when(() => nostrClient.publicKey).thenAnswer((_) => cached);
      when(() => nostrClient.hasKeys).thenAnswer((_) => cached.isNotEmpty);
      when(() => nostrClient.resolvePublicKey()).thenAnswer((_) async {
        cached = _ownerPubkey;
        return _ownerPubkey;
      });
    }

    group('watchMyFollowingCached', () {
      test(
        'preserves the owner cache when no relay can answer at startup',
        () async {
          stubOwnerKeyOnlyFromSigner();
          const key = '$_ownerPubkey:my_following';
          final cached = FollowingSnapshot(pubkeys: ['d' * 64], count: 1);
          await dao.write(key: key, payload: cached.toJson());
          when(
            () => nostrClient.readEvents(
              any(),
              useCache: false,
              requireAllRelaysSettled: true,
              timeout: any(named: 'timeout'),
            ),
          ).thenAnswer(
            (_) async =>
                const QueryResult(events: [], endedBy: QueryEnd.noRelay),
          );

          final settled = await _settle(repository.watchMyFollowingCached());

          expect(settled.results, hasLength(1));
          expect(settled.results.single.isLive, isFalse);
          expect(settled.results.single.data.pubkeys, cached.pubkeys);
          expect(settled.errors, [
            isA<Exception>().having(
              (error) => error.toString(),
              'reason',
              contains('noRelay'),
            ),
          ]);
          expect(dao.rawRead(key), cached.toJson());
        },
      );

      test(
        'does not read or write the account-less ":my_following" entry '
        'while the owner key is not cached yet',
        () async {
          stubOwnerKeyNotYetCached();

          await _settle(repository.watchMyFollowingCached());

          expect(dao.touchedKeys, isNot(contains(':my_following')));
        },
      );

      test(
        'does not query relays for a contact list with an empty author '
        'while the owner key is not cached yet',
        () async {
          stubOwnerKeyNotYetCached();

          await _settle(repository.watchMyFollowingCached());

          expect(
            sentFilters.map((filter) => filter.authors),
            everyElement(isNot(contains(''))),
          );
        },
      );

      test('reports an error rather than ending silently '
          'while the owner key is not cached yet', () async {
        stubOwnerKeyNotYetCached();

        await expectLater(
          repository.watchMyFollowingCached(),
          emitsInOrder([emitsError(_ownerUnavailable), emitsDone]),
        );
      });

      test(
        "reads the owner's contact list under the key the signer resolves "
        'while the key cache is still empty',
        () async {
          stubOwnerKeyOnlyFromSigner();

          await _settle(repository.watchMyFollowingCached());

          expect(dao.touchedKeys, contains('$_ownerPubkey:my_following'));
          expect(dao.touchedKeys, isNot(contains(':my_following')));
        },
      );

      test(
        "reads the owner's contact list under the owner's key "
        'once the key is cached',
        () async {
          stubOwnerKeyCached();

          final settled = await _settle(repository.watchMyFollowingCached());

          expect(dao.touchedKeys, contains('$_ownerPubkey:my_following'));
          expect(
            sentFilters.map((filter) => filter.authors),
            contains(equals([_ownerPubkey])),
          );
          expect(
            settled.results.where((result) => result.isLive),
            hasLength(1),
          );
        },
      );
    });

    group('watchMyFollowersCached', () {
      test(
        'does not read or write the account-less ":my_followers" entry '
        'while the owner key is not cached yet',
        () async {
          stubOwnerKeyNotYetCached();

          await _settle(repository.watchMyFollowersCached());

          expect(dao.touchedKeys, isNot(contains(':my_followers')));
        },
      );

      test(
        'does not ask for the follower count of an empty owner '
        'while the owner key is not cached yet',
        () async {
          stubOwnerKeyNotYetCached();

          await _settle(repository.watchMyFollowersCached());

          expect(repository.followerCountRequests, isNot(contains('')));
        },
      );

      test('reports an error rather than ending silently '
          'while the owner key is not cached yet', () async {
        stubOwnerKeyNotYetCached();

        await expectLater(
          repository.watchMyFollowersCached(),
          emitsInOrder([emitsError(_ownerUnavailable), emitsDone]),
        );
      });

      test(
        "reads the owner's followers under the key the signer resolves "
        'while the key cache is still empty',
        () async {
          stubOwnerKeyOnlyFromSigner();

          await _settle(repository.watchMyFollowersCached());

          expect(dao.touchedKeys, contains('$_ownerPubkey:my_followers'));
          expect(repository.followerCountRequests, equals([_ownerPubkey]));
        },
      );

      test(
        "reads the owner's followers under the owner's key "
        'once the key is cached',
        () async {
          stubOwnerKeyCached();

          final settled = await _settle(repository.watchMyFollowersCached());

          expect(dao.touchedKeys, contains('$_ownerPubkey:my_followers'));
          expect(repository.followerCountRequests, equals([_ownerPubkey]));
          expect(
            settled.results.where((result) => result.isLive),
            hasLength(1),
          );
        },
      );
    });

    group('watchMyFollowers', () {
      test('ends without a snapshot or a query '
          'while the owner key is not cached yet', () async {
        stubOwnerKeyNotYetCached();

        await expectLater(repository.watchMyFollowers(), emitsDone);
        expect(repository.followerCountRequests, isEmpty);
        expect(sentFilters, isEmpty);
      });
    });

    group('getMyFollowerCount', () {
      test(
        'returns zero without querying when the signer has no key',
        () async {
          stubOwnerKeyNotYetCached();

          final count = await repository.getMyFollowerCount();

          expect(count, isZero);
          expect(repository.followerCountRequests, isEmpty);
        },
      );
    });

    group('streamMyFollowers', () {
      test('reports an error rather than an empty follower list '
          'while the owner key is not cached yet', () async {
        stubOwnerKeyNotYetCached();

        await expectLater(
          repository.streamMyFollowers(),
          emitsInOrder([
            emitsError(_ownerUnavailable),
            emitsDone,
          ]),
        );
        expect(sentFilters, isEmpty);
      });

      test(
        'asks for the followers of the owner the signer resolves '
        'while the key cache is still empty',
        () async {
          stubOwnerKeyOnlyFromSigner();

          await repository.streamMyFollowers().drain<void>();

          expect(
            sentFilters.map((filter) => filter.p),
            contains(equals([_ownerPubkey])),
          );
        },
      );
    });
  });
}
