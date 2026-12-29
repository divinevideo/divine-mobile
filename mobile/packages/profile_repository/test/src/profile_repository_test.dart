import 'dart:async';
import 'dart:convert';

// Hide Drift table class to avoid collision with ProfileStats domain model.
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
import 'package:unified_logger/unified_logger.dart';

import '../support/current_version_answers.dart';

class MockNostrClient extends Mock implements NostrClient {
  MockNostrClient() {
    when(() => defaultRelayUrl).thenReturn('wss://divine.example');
    // A relay search finds nobody unless a test stubs a result.
    when(
      () => queryUsers(
        any(),
        limit: any(named: 'limit'),
        timeout: any(named: 'timeout'),
      ),
    ).thenAnswer((_) async => []);
  }
}

class MockEvent extends Mock implements Event {
  @override
  DateTime get createdAtDateTime =>
      DateTime.fromMillisecondsSinceEpoch(createdAt * 1000, isUtc: true);

  @override
  List<List<String>> get tags => const [];
}

class MockUserProfilesDao extends Mock implements UserProfilesDao {
  MockUserProfilesDao() {
    // The cache is empty unless a test stubs profiles.
    when(getAllProfiles).thenAnswer((_) async => []);
  }
}

Future<Map<String, UserProfile>> _batchUpsertResult(
  Invocation invocation,
) async {
  final profiles = invocation.positionalArguments.single as List<UserProfile>;
  return {for (final profile in profiles) profile.pubkey: profile};
}

class MockHttpClient extends Mock implements Client {}

class MockProfileStatsDao extends Mock implements ProfileStatsDao {}

class MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

class MockVanishedProfilesDao extends Mock implements VanishedProfilesDao {}

class MockIdentityEventsDao extends Mock implements IdentityEventsDao {}

/// Injected endpoints for the username tests.
///
/// Deliberately not the production hosts: these tests must prove the
/// repository uses the *injected* endpoints, which a production literal
/// cannot distinguish from the default. Distinct per backend so a call site
/// that reads the wrong one fails loudly.
const _testNameServer = 'https://names.test.example';
const _testKeycastNip05 = 'https://login.test.example/.well-known/nostr.json';

void main() {
  group('ProfileRepository', () {
    late MockNostrClient mockNostrClient;
    late ProfileRepository profileRepository;
    late MockEvent mockProfileEvent;
    late MockUserProfilesDao mockUserProfilesDao;
    late MockHttpClient mockHttpClient;

    const testPubkey =
        'a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2';
    const otherPubkey =
        'b1b2c3d4e5f6b1b2c3d4e5f6b1b2c3d4e5f6b1b2c3d4e5f6b1b2c3d4e5f6b1b2';
    const testEventId =
        'f1e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2';

    /// Stubs the relays' answer to the read a profile save starts from.
    void stubRawRelayRead(CurrentVersionRead read) {
      when(
        () => mockNostrClient.readCurrentVersion(
          kind: 0,
          pubkey: any(named: 'pubkey'),
          extraRelays: any(named: 'extraRelays'),
        ),
      ).thenAnswer((_) async => read);
    }

    /// Every relay answers the raw Kind 0 read, and the newest version is
    /// [mockProfileEvent], which is what a publish seed reads.
    void stubRelaysServeProfileEvent() =>
        stubRawRelayRead(CurrentVersionFound(mockProfileEvent));

    setUpAll(() {
      registerFallbackValue(<String, dynamic>{});
      registerFallbackValue(
        UserProfile(
          pubkey: 'pubkey',
          rawData: const {},
          createdAt: DateTime(2026),
          eventId: 'eventId',
        ),
      );
      registerFallbackValue(Uri.parse('https://example.com'));
      registerFallbackValue(<Filter>[]);
      registerFallbackValue(Duration.zero);
      registerFallbackValue(<List<String>>[]);
    });

    setUp(() {
      UserProfile? storedProfile;
      mockNostrClient = MockNostrClient();
      mockProfileEvent = MockEvent();
      mockUserProfilesDao = MockUserProfilesDao();
      mockHttpClient = MockHttpClient();
      profileRepository = ProfileRepository(
        nostrClient: mockNostrClient,
        userProfilesDao: mockUserProfilesDao,
        httpClient: mockHttpClient,
        nameServerBaseUrl: _testNameServer,
        keycastNip05Url: _testKeycastNip05,
      );

      // The publish seed falls back to the signing key when the caller
      // supplies no `currentProfile`, so this getter is on the save path.
      when(() => mockNostrClient.publicKey).thenReturn(testPubkey);

      // Default mock event setup
      when(() => mockProfileEvent.kind).thenReturn(0);
      when(() => mockProfileEvent.pubkey).thenReturn(testPubkey);
      when(() => mockProfileEvent.createdAt).thenReturn(1704067200);
      when(() => mockProfileEvent.id).thenReturn(testEventId);
      when(() => mockProfileEvent.content).thenReturn(
        jsonEncode({
          'display_name': 'Test User',
          'about': 'A test bio',
          'picture': 'https://example.com/avatar.png',
          'nip05': 'test@example.com',
        }),
      );

      when(
        () => mockNostrClient.fetchProfile(testPubkey),
      ).thenAnswer((_) async => mockProfileEvent);
      when(
        () => mockNostrClient.fetchProfile(
          testPubkey,
          useCache: any(named: 'useCache'),
        ),
      ).thenAnswer((_) async => mockProfileEvent);

      // Default stub for parallel indexer queries.
      when(
        () => mockNostrClient.queryEvents(
          any(),
          tempRelays: any(named: 'tempRelays'),
          useCache: any(named: 'useCache'),
        ),
      ).thenAnswer((_) async => <Event>[]);

      when(
        () => mockNostrClient.sendProfileAwaitOk(
          profileContent: any(named: 'profileContent'),
        ),
      ).thenAnswer((_) async => PublishSuccess(event: mockProfileEvent));
      when(() => mockUserProfilesDao.getProfile(any())).thenAnswer((
        invocation,
      ) async {
        final pubkey = invocation.positionalArguments.first as String;
        if (storedProfile?.pubkey == pubkey) {
          return storedProfile;
        }
        return null;
      });
      when(() => mockUserProfilesDao.upsertProfile(any())).thenAnswer((
        invocation,
      ) async {
        storedProfile = invocation.positionalArguments.first as UserProfile;
      });
    });

    /// Helper to create a current profile with given content
    Future<UserProfile> createCurrentProfile(
      Map<String, dynamic> content,
    ) async {
      when(() => mockProfileEvent.content).thenReturn(jsonEncode(content));
      return (await profileRepository.fetchFreshProfile(pubkey: testPubkey))!;
    }

    /// Makes the relay report no Kind 0 for [testPubkey], so a publish that
    /// supplies no `currentProfile` resolves to an empty seed.
    void stubNoRelayProfile() {
      when(
        () => mockNostrClient.fetchProfile(testPubkey),
      ).thenAnswer((_) async => null);
      when(
        () => mockNostrClient.fetchProfile(
          testPubkey,
          useCache: any(named: 'useCache'),
        ),
      ).thenAnswer((_) async => null);
      stubRawRelayRead(const CurrentVersionAbsent());
    }

    group('getCachedProfile', () {
      test('returns cached profile when it exists', () async {
        final profile = UserProfile.fromNostrEvent(mockProfileEvent);
        when(
          () => mockUserProfilesDao.getProfile(any()),
        ).thenAnswer((_) async => profile);

        final result = await profileRepository.getCachedProfile(
          pubkey: testPubkey,
        );

        expect(result, isNotNull);
        expect(result!.pubkey, equals(testPubkey));
        expect(result.displayName, equals('Test User'));

        verify(() => mockUserProfilesDao.getProfile(any())).called(1);
        verifyNever(() => mockNostrClient.fetchProfile(any()));
      });

      test('returns null when no cached profile exists', () async {
        final result = await profileRepository.getCachedProfile(
          pubkey: testPubkey,
        );

        expect(result, isNull);

        verify(() => mockUserProfilesDao.getProfile(any())).called(1);
        verifyNever(() => mockNostrClient.fetchProfile(any()));
      });
    });

    group('getCachedProfiles', () {
      test('returns the cached profiles in a single query', () async {
        final profile = UserProfile.fromNostrEvent(mockProfileEvent);
        when(
          () => mockUserProfilesDao.getProfilesByPubkeys(any()),
        ).thenAnswer((_) async => [profile]);

        final result = await profileRepository.getCachedProfiles(
          pubkeys: [testPubkey, 'uncached-pubkey'],
        );

        expect(result, equals([profile]));
        verify(
          () => mockUserProfilesDao.getProfilesByPubkeys([
            testPubkey,
            'uncached-pubkey',
          ]),
        ).called(1);
        verifyNever(() => mockNostrClient.fetchProfile(any()));
      });

      test('does not hit the database for an empty pubkey list', () async {
        final result = await profileRepository.getCachedProfiles(pubkeys: []);

        expect(result, isEmpty);
        verifyNever(() => mockUserProfilesDao.getProfilesByPubkeys(any()));
      });
    });

    group('cacheProfile', () {
      test('delegates to userProfilesDao.upsertProfile', () async {
        final profile = UserProfile.fromNostrEvent(mockProfileEvent);

        await profileRepository.cacheProfile(profile);

        verify(() => mockUserProfilesDao.upsertProfile(profile)).called(1);
      });

      test('does not infer confirmed missing from relay absence', () async {
        when(
          () => mockNostrClient.fetchProfile(testPubkey),
        ).thenAnswer((_) async => null);
        when(
          () => mockNostrClient.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) async => <Event>[]);
        await profileRepository.fetchFreshProfile(pubkey: testPubkey);
        expect(profileRepository.isConfirmedMissing(testPubkey), isFalse);
      });
    });

    group('deleteCachedProfile', () {
      test('delegates to userProfilesDao.deleteProfile', () async {
        when(
          () => mockUserProfilesDao.deleteProfile(any()),
        ).thenAnswer((_) async => 1);

        final result = await profileRepository.deleteCachedProfile(
          pubkey: testPubkey,
        );

        expect(result, equals(1));
        verify(() => mockUserProfilesDao.deleteProfile(testPubkey)).called(1);
      });

      test('returns 0 when profile does not exist', () async {
        when(
          () => mockUserProfilesDao.deleteProfile(any()),
        ).thenAnswer((_) async => 0);

        final result = await profileRepository.deleteCachedProfile(
          pubkey: testPubkey,
        );

        expect(result, equals(0));
      });

      test('does not mark pubkey as confirmed missing on delete', () async {
        final profile = UserProfile.fromNostrEvent(mockProfileEvent);
        await profileRepository.cacheProfile(profile);
        when(
          () => mockUserProfilesDao.deleteProfile(any()),
        ).thenAnswer((_) async => 1);

        await profileRepository.deleteCachedProfile(pubkey: testPubkey);

        expect(profileRepository.isConfirmedMissing(testPubkey), isFalse);
      });
    });

    group('watchProfile', () {
      test('emits profile from DAO stream', () async {
        final profile = UserProfile.fromNostrEvent(mockProfileEvent);
        when(
          () => mockUserProfilesDao.watchProfile(any()),
        ).thenAnswer((_) => Stream.value(profile));

        final stream = profileRepository.watchProfile(pubkey: testPubkey);

        await expectLater(stream, emits(equals(profile)));
        verify(() => mockUserProfilesDao.watchProfile(testPubkey)).called(1);
      });

      test('emits null when no cached profile exists', () async {
        when(
          () => mockUserProfilesDao.watchProfile(any()),
        ).thenAnswer((_) => Stream.value(null));

        final stream = profileRepository.watchProfile(pubkey: testPubkey);

        await expectLater(stream, emits(isNull));
      });

      test('emits updates when profile changes', () async {
        final profile1 = UserProfile.fromNostrEvent(mockProfileEvent);
        when(() => mockProfileEvent.content).thenReturn(
          jsonEncode({'display_name': 'Updated User', 'about': 'Updated bio'}),
        );
        final profile2 = UserProfile.fromNostrEvent(mockProfileEvent);

        when(
          () => mockUserProfilesDao.watchProfile(any()),
        ).thenAnswer((_) => Stream.fromIterable([profile1, profile2]));

        final stream = profileRepository.watchProfile(pubkey: testPubkey);

        await expectLater(
          stream,
          emitsInOrder([
            isA<UserProfile>().having(
              (p) => p.displayName,
              'displayName',
              equals('Test User'),
            ),
            isA<UserProfile>().having(
              (p) => p.displayName,
              'displayName',
              equals('Updated User'),
            ),
          ]),
        );
      });
    });

    group('watchProfileStats', () {
      late MockProfileStatsDao mockProfileStatsDao;
      late ProfileRepository profileRepository;

      setUp(() {
        mockProfileStatsDao = MockProfileStatsDao();
        profileRepository = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          profileStatsDao: mockProfileStatsDao,
        );
      });

      test('maps ProfileStatRow to ProfileStats domain model', () async {
        final row = ProfileStatRow(
          pubkey: testPubkey,
          videoCount: 5,
          followerCount: 100,
          followingCount: 50,
          totalViews: 1000,
          totalLikes: 200,
          cachedAt: DateTime(2026),
        );
        when(
          () => mockProfileStatsDao.watchStats(any()),
        ).thenAnswer((_) => Stream.value(row));

        final stream = profileRepository.watchProfileStats(pubkey: testPubkey);

        await expectLater(
          stream,
          emits(
            equals(
              ProfileStats(
                pubkey: testPubkey,
                videoCount: 5,
                totalLikes: 200,
                followers: 100,
                following: 50,
                totalViews: 1000,
                lastUpdated: DateTime(2026),
              ),
            ),
          ),
        );
      });

      test(
        'suppresses repeated rows but retains changed and missing stats',
        () async {
          final first = ProfileStatRow(
            pubkey: testPubkey,
            totalViews: 1000,
            cachedAt: DateTime(2026),
          );
          final changed = ProfileStatRow(
            pubkey: testPubkey,
            totalViews: 2000,
            cachedAt: DateTime(2026),
          );
          when(() => mockProfileStatsDao.watchStats(testPubkey)).thenAnswer(
            (_) => Stream.fromIterable([first, first, changed, null, null]),
          );
          await expectLater(
            profileRepository.watchProfileStats(pubkey: testPubkey),
            emitsInOrder([
              isA<ProfileStats>().having(
                (stats) => stats.totalViews,
                'views',
                1000,
              ),
              isA<ProfileStats>().having(
                (stats) => stats.totalViews,
                'views',
                2000,
              ),
              isNull,
              emitsDone,
            ]),
          );
        },
      );

      test('emits null when no stats exist', () async {
        when(
          () => mockProfileStatsDao.watchStats(any()),
        ).thenAnswer((_) => Stream.value(null));

        final stream = profileRepository.watchProfileStats(pubkey: testPubkey);

        await expectLater(stream, emits(isNull));
      });

      test(
        'defaults video and like counts while flagging unknown totals',
        () async {
          final row = ProfileStatRow(
            pubkey: testPubkey,
            cachedAt: DateTime(2026),
          );
          when(
            () => mockProfileStatsDao.watchStats(any()),
          ).thenAnswer((_) => Stream.value(row));

          final stream = profileRepository.watchProfileStats(
            pubkey: testPubkey,
          );

          await expectLater(
            stream,
            emits(
              isA<ProfileStats>()
                  .having((s) => s.videoCount, 'videoCount', equals(0))
                  .having((s) => s.totalLikes, 'totalLikes', equals(0))
                  // Follower counts stay null: FollowRepository owns them, and
                  // "not written yet" must stay distinguishable from a genuine
                  // zero so the profile header can show a placeholder instead
                  // of a wrong count.
                  .having((s) => s.followers, 'followers', isNull)
                  .having((s) => s.following, 'following', isNull)
                  .having((s) => s.totalViews, 'totalViews', equals(0))
                  .having(
                    (s) => s.hasKnownTotalViews,
                    'hasKnownTotalViews',
                    isFalse,
                  ),
            ),
          );
        },
      );

      test('returns empty stream when ProfileStatsDao not injected', () async {
        final repoWithoutStats = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
        );

        final stream = repoWithoutStats.watchProfileStats(pubkey: testPubkey);

        await expectLater(stream, emitsDone);
      });
    });

    group('getCachedProfileStats', () {
      late MockProfileStatsDao mockProfileStatsDao;
      late ProfileRepository profileRepository;

      setUp(() {
        mockProfileStatsDao = MockProfileStatsDao();
        profileRepository = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          profileStatsDao: mockProfileStatsDao,
        );
      });

      test('maps a cached row to the ProfileStats domain model', () async {
        final cachedAt = DateTime.now();
        final row = ProfileStatRow(
          pubkey: testPubkey,
          videoCount: 5,
          followerCount: 100,
          followingCount: 50,
          totalViews: 1000,
          totalLikes: 200,
          cachedAt: cachedAt,
        );
        when(
          () => mockProfileStatsDao.getStatsRaw(any()),
        ).thenAnswer((_) async => row);

        final stats = await profileRepository.getCachedProfileStats(
          pubkey: testPubkey,
        );

        expect(
          stats,
          equals(
            ProfileStats(
              pubkey: testPubkey,
              videoCount: 5,
              totalLikes: 200,
              followers: 100,
              following: 50,
              totalViews: 1000,
              lastUpdated: cachedAt,
            ),
          ),
        );
      });

      test('returns null when no row is cached', () async {
        when(
          () => mockProfileStatsDao.getStatsRaw(any()),
        ).thenAnswer((_) async => null);

        expect(
          await profileRepository.getCachedProfileStats(pubkey: testPubkey),
          isNull,
        );
      });

      test('does not delete an expired row while checking the cache', () async {
        final row = ProfileStatRow(
          pubkey: testPubkey,
          totalViews: 1000,
          cachedAt: DateTime.now().subtract(const Duration(minutes: 6)),
        );
        when(
          () => mockProfileStatsDao.getStatsRaw(any()),
        ).thenAnswer((_) async => row);

        expect(
          await profileRepository.getCachedProfileStats(pubkey: testPubkey),
          isNull,
        );
        verify(() => mockProfileStatsDao.getStatsRaw(testPubkey)).called(1);
        verifyNever(() => mockProfileStatsDao.getStats(testPubkey));
      });

      test('treats a fresh follower-only row as a cache miss', () async {
        final row = ProfileStatRow(
          pubkey: testPubkey,
          followerCount: 100,
          followingCount: 50,
          cachedAt: DateTime.now(),
        );
        when(
          () => mockProfileStatsDao.getStatsRaw(any()),
        ).thenAnswer((_) async => row);

        expect(
          await profileRepository.getCachedProfileStats(pubkey: testPubkey),
          isNull,
        );
      });

      test(
        'returns null without querying when no stats DAO is injected',
        () async {
          final repoWithoutStats = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
          );

          expect(
            await repoWithoutStats.getCachedProfileStats(pubkey: testPubkey),
            isNull,
          );
        },
      );
    });

    group('readFreshProfile', () {
      test('reports a raw Kind 0 every relay answered as conclusive', () async {
        stubRelaysServeProfileEvent();

        final read = await profileRepository.readFreshProfile(
          pubkey: testPubkey,
          requireRawKind0: true,
        );

        expect(read.profile?.pubkey, testPubkey);
        expect(read.conclusive, isTrue);
      });

      test('reports a miss every relay answered as conclusive', () async {
        stubRawRelayRead(const CurrentVersionAbsent());

        final read = await profileRepository.readFreshProfile(
          pubkey: testPubkey,
          requireRawKind0: true,
        );

        expect(read.profile, isNull);
        expect(read.conclusive, isTrue);
      });

      test('reports a timed-out miss as inconclusive', () async {
        stubRawRelayRead(oneRelaySilent);

        final read = await profileRepository.readFreshProfile(
          pubkey: testPubkey,
          requireRawKind0: true,
        );

        expect(read.profile, isNull);
        expect(read.conclusive, isFalse);
      });

      for (final recovers in [true, false]) {
        test(
          recovers
              ? 'retries an inconclusive raw read and returns the fresh profile'
              : 'bounds retries and leaves an exhausted raw read inconclusive',
          () async {
            var attempts = 0;
            when(
              () => mockNostrClient.readCurrentVersion(
                kind: 0,
                pubkey: any(named: 'pubkey'),
                extraRelays: any(named: 'extraRelays'),
              ),
            ).thenAnswer((_) async {
              attempts++;
              if (recovers && attempts == 2) {
                return CurrentVersionFound(mockProfileEvent);
              }
              throw Exception('socket closed');
            });

            final read = await profileRepository.readFreshProfile(
              pubkey: testPubkey,
              requireRawKind0: true,
              rawKind0RetryDelays: const [Duration.zero],
            );

            expect(attempts, 2);
            expect(read.conclusive, recovers);
            if (recovers) {
              expect(read.profile?.displayName, 'Test User');
            } else {
              expect(read.profile, isNull);
            }
          },
        );
      }

      test('does not ask again when a relay stayed silent', () async {
        stubRawRelayRead(oneRelaySilent);

        final read = await profileRepository.readFreshProfile(
          pubkey: testPubkey,
          requireRawKind0: true,
          rawKind0RetryDelays: const [Duration.zero],
        );

        expect(read, (profile: null, conclusive: false));
        verify(
          () => mockNostrClient.readCurrentVersion(
            kind: 0,
            pubkey: testPubkey,
          ),
        ).called(1);
      });

      test('reports a miss with no relay connected as inconclusive', () async {
        stubRawRelayRead(noRelayAnswered);

        final read = await profileRepository.readFreshProfile(
          pubkey: testPubkey,
          requireRawKind0: true,
        );

        expect(read.profile, isNull);
        expect(read.conclusive, isFalse);
      });
    });

    group('readRawProfileFromRelays', () {
      const relayUrl = 'wss://relay.example.test';

      void stubRelayRead({
        List<Event> events = const [],
        bool timedOut = false,
        bool noRelays = false,
      }) {
        when(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            tempRelays: any(named: 'tempRelays'),
            relayTypes: any(named: 'relayTypes'),
            useCache: any(named: 'useCache'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenAnswer(
          (_) async => (events: events, timedOut: timedOut, noRelays: noRelays),
        );
      }

      test('asks every connected relay, settled and uncached', () async {
        stubRelayRead(events: [mockProfileEvent]);

        final read = await profileRepository.readRawProfileFromRelays(
          pubkey: testPubkey,
        );

        expect(read.profile?.pubkey, testPubkey);
        expect(read.conclusive, isTrue);
        final filters =
            verify(
                  () => mockNostrClient.queryEventsDetailed(
                    captureAny(),
                    // ignore: avoid_redundant_argument_values, pins the default
                    tempRelays: null,
                    // ignore: avoid_redundant_argument_values, pins the default
                    relayTypes: RelayType.all,
                    useCache: false,
                    requireAllRelaysSettled: true,
                  ),
                ).captured.single
                as List<Filter>;
        expect(filters.single.kinds, [0]);
        expect(filters.single.authors, [testPubkey]);
      });

      test('asks only the named relay when given one', () async {
        stubRelayRead(events: [mockProfileEvent]);

        final read = await profileRepository.readRawProfileFromRelays(
          pubkey: testPubkey,
          onlyRelayUrl: relayUrl,
        );

        expect(read.profile?.pubkey, testPubkey);
        expect(read.conclusive, isTrue);
        verify(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            tempRelays: [relayUrl],
            relayTypes: [RelayType.temp],
            useCache: false,
            requireAllRelaysSettled: true,
          ),
        ).called(1);
      });

      test('reports a miss the relays answered as conclusive', () async {
        stubRelayRead();

        final read = await profileRepository.readRawProfileFromRelays(
          pubkey: testPubkey,
          onlyRelayUrl: relayUrl,
        );

        expect(read.profile, isNull);
        expect(read.conclusive, isTrue);
      });

      test(
        'reports what a timed-out read saw, marked inconclusive',
        () async {
          stubRelayRead(events: [mockProfileEvent], timedOut: true);

          final read = await profileRepository.readRawProfileFromRelays(
            pubkey: testPubkey,
          );

          expect(read.profile?.pubkey, testPubkey);
          expect(read.conclusive, isFalse);
        },
      );

      test('reports a read no relay took as inconclusive', () async {
        stubRelayRead(noRelays: true);

        final read = await profileRepository.readRawProfileFromRelays(
          pubkey: testPubkey,
        );

        expect(read.profile, isNull);
        expect(read.conclusive, isFalse);
      });

      test('reports a failed read as inconclusive', () async {
        when(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            tempRelays: any(named: 'tempRelays'),
            relayTypes: any(named: 'relayTypes'),
            useCache: any(named: 'useCache'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenThrow(Exception('socket closed'));

        final read = await profileRepository.readRawProfileFromRelays(
          pubkey: testPubkey,
          onlyRelayUrl: relayUrl,
        );

        expect(read.profile, isNull);
        expect(read.conclusive, isFalse);
      });

      test('never looks up a blocked account', () async {
        final blocking = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          blockFilter: (pubkey) => pubkey == testPubkey,
        );

        final read = await blocking.readRawProfileFromRelays(
          pubkey: testPubkey,
          onlyRelayUrl: relayUrl,
        );

        expect(read.profile, isNull);
        expect(read.conclusive, isFalse);
        verifyNever(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            tempRelays: any(named: 'tempRelays'),
            relayTypes: any(named: 'relayTypes'),
            useCache: any(named: 'useCache'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        );
      });
    });

    group('fetchFreshProfile', () {
      /// Stubs both relay and indexer to return nothing, so tests that
      /// only care about one layer can focus on that.
      void stubAllSourcesMiss() {
        when(
          () => mockNostrClient.fetchProfile(testPubkey),
        ).thenAnswer((_) async => null);
        when(
          () => mockNostrClient.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) async => <Event>[]);
      }

      test('fetches from relay and caches profile', () async {
        final result = await profileRepository.fetchFreshProfile(
          pubkey: testPubkey,
        );

        expect(result, isNotNull);
        expect(result!.pubkey, equals(testPubkey));
        expect(result.displayName, equals('Test User'));
        expect(result.about, equals('A test bio'));

        verify(() => mockNostrClient.fetchProfile(testPubkey)).called(1);
        verify(() => mockUserProfilesDao.upsertProfile(result)).called(1);
      });

      test('returns null when all sources return no profile', () async {
        stubAllSourcesMiss();

        final result = await profileRepository.fetchFreshProfile(
          pubkey: testPubkey,
        );

        expect(result, isNull);

        verify(() => mockNostrClient.fetchProfile(testPubkey)).called(1);
        verifyNever(() => mockUserProfilesDao.upsertProfile(any()));
      });

      test(
        'leaves missing indeterminate when all relay sources miss',
        () async {
          stubAllSourcesMiss();

          await profileRepository.fetchFreshProfile(pubkey: testPubkey);

          expect(profileRepository.isConfirmedMissing(testPubkey), isFalse);
        },
      );

      test(
        'rechecks sources after an indeterminate miss',
        () async {
          stubAllSourcesMiss();

          // First call hits all sources without treating absence as proof.
          final firstResult = await profileRepository.fetchFreshProfile(
            pubkey: testPubkey,
          );
          expect(firstResult, isNull);
          expect(profileRepository.isConfirmedMissing(testPubkey), isFalse);

          // Second call — explicit fetch should clear the stale marker
          // and try the sources again.
          when(
            () => mockNostrClient.fetchProfile(testPubkey),
          ).thenAnswer((_) async => mockProfileEvent);

          final secondResult = await profileRepository.fetchFreshProfile(
            pubkey: testPubkey,
          );

          expect(secondResult, isNotNull);
          expect(secondResult!.pubkey, equals(testPubkey));
          expect(profileRepository.isConfirmedMissing(testPubkey), isFalse);
          verify(() => mockNostrClient.fetchProfile(testPubkey)).called(2);
          verify(() => mockUserProfilesDao.upsertProfile(any())).called(1);
        },
      );

      test('deduplicates concurrent calls for the same pubkey', () async {
        final results = await Future.wait([
          profileRepository.fetchFreshProfile(pubkey: testPubkey),
          profileRepository.fetchFreshProfile(pubkey: testPubkey),
          profileRepository.fetchFreshProfile(pubkey: testPubkey),
        ]);

        // All return the same profile
        for (final r in results) {
          expect(r?.pubkey, equals(testPubkey));
        }
        // Only one relay call
        verify(() => mockNostrClient.fetchProfile(testPubkey)).called(1);
      });

      group('with Funnelcake API', () {
        late MockFunnelcakeApiClient mockFunnelcakeClient;
        late MockProfileStatsDao mockProfileStatsDao;
        late ProfileRepository repoWithFunnelcake;

        setUp(() {
          mockFunnelcakeClient = MockFunnelcakeApiClient();
          mockProfileStatsDao = MockProfileStatsDao();
          when(
            () => mockProfileStatsDao.upsertStats(
              pubkey: any(named: 'pubkey'),
              videoCount: any(named: 'videoCount'),
              followerCount: any(named: 'followerCount'),
              followingCount: any(named: 'followingCount'),
              totalViews: any(named: 'totalViews'),
              totalLikes: any(named: 'totalLikes'),
            ),
          ).thenAnswer((_) async {});
          repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            profileStatsDao: mockProfileStatsDao,
          );
        });

        test('uses Funnelcake REST API first when available', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getUserProfile(testPubkey),
          ).thenAnswer(
            (_) async => UserProfileFound(
              profile: UserProfileData.fromJson(testPubkey, const {
                'display_name': 'REST User',
                'name': 'restuser',
                'picture': 'https://example.com/pic.png',
              }),
            ),
          );

          final result = await repoWithFunnelcake.fetchFreshProfile(
            pubkey: testPubkey,
          );

          expect(result, isNotNull);
          expect(result!.displayName, equals('REST User'));
          verify(
            () => mockFunnelcakeClient.getUserProfile(testPubkey),
          ).called(1);
          // Should NOT fall through to relay
          verifyNever(() => mockNostrClient.fetchProfile(testPubkey));
          verify(() => mockUserProfilesDao.upsertProfile(any())).called(1);
        });

        test(
          'display raw read skips REST and accepts a partial relay answer',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            stubRawRelayRead(oneRelaySilent);
            final result = await repoWithFunnelcake.fetchRawProfileForDisplay(
              pubkey: testPubkey,
            );
            expect(result?.eventId, testEventId);
            verify(
              () => mockNostrClient.fetchProfile(testPubkey, useCache: false),
            ).called(1);
            verifyNever(() => mockFunnelcakeClient.getUserProfile(any()));
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
            expect(
              await repoWithFunnelcake.fetchFreshProfile(
                pubkey: testPubkey,
                requireRawKind0: true,
              ),
              isNull,
            );
          },
        );

        test('concurrent display raw reads share one relay fetch', () async {
          final connected = Completer<Event?>();
          final indexer = Completer<List<Event>>();
          when(
            () => mockNostrClient.fetchProfile(testPubkey, useCache: false),
          ).thenAnswer((_) => connected.future);
          when(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: false,
            ),
          ).thenAnswer((_) => indexer.future);

          final first = repoWithFunnelcake.fetchRawProfileForDisplay(
            pubkey: testPubkey,
          );
          final second = repoWithFunnelcake.fetchRawProfileForDisplay(
            pubkey: testPubkey,
          );
          connected.complete(mockProfileEvent);
          final results = await Future.wait([first, second]);

          expect(results.map((profile) => profile?.eventId), [
            testEventId,
            testEventId,
          ]);
          verify(
            () => mockNostrClient.fetchProfile(testPubkey, useCache: false),
          ).called(1);
          verify(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: false,
            ),
          ).called(1);
          indexer.complete([]);
          await pumpEventQueue();
        });

        test(
          'late display source invariant is logged after an early result',
          () async {
            final indexer = Completer<List<Event>>();
            when(
              () => mockNostrClient.queryEvents(
                any(),
                tempRelays: any(named: 'tempRelays'),
                useCache: false,
              ),
            ).thenAnswer((_) => indexer.future);
            final result = await repoWithFunnelcake.fetchRawProfileForDisplay(
              pubkey: testPubkey,
            );
            expect(result?.eventId, testEventId);

            final invariant = StateError('late display source invariant');
            final stackTrace = StackTrace.current;
            indexer.completeError(invariant, stackTrace);
            await pumpEventQueue();

            final captured = LogCaptureService().getRecentLogs().where(
              (entry) =>
                  entry.message == 'Late raw profile display source failed' &&
                  entry.error == invariant.toString(),
            );
            expect(captured, hasLength(1));
            final entry = captured.single;
            expect(entry.name, 'ProfileRepository.fetchRawProfileForDisplay');
            expect(entry.level, LogLevel.error);
            expect(
              entry.stackTrace,
              contains(stackTrace.toString().split('\n').first),
            );
            expect(
              (await repoWithFunnelcake.getCachedProfile(
                pubkey: testPubkey,
              ))?.eventId,
              testEventId,
            );
          },
        );

        test('display raw read retries after a strict session miss', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
          stubRawRelayRead(const CurrentVersionAbsent());
          expect(
            await repoWithFunnelcake.fetchFreshProfile(
              pubkey: testPubkey,
              requireRawKind0: true,
            ),
            isNull,
          );
          expect(
            (await repoWithFunnelcake.fetchRawProfileForDisplay(
              pubkey: testPubkey,
            ))?.eventId,
            testEventId,
          );
        });

        test(
          'display raw read returns indexer while connected relay is pending',
          () async {
            final connected = Completer<Event?>();
            when(
              () => mockNostrClient.fetchProfile(testPubkey, useCache: false),
            ).thenAnswer((_) => connected.future);
            when(
              () => mockNostrClient.queryEvents(
                any(),
                tempRelays: any(named: 'tempRelays'),
                useCache: false,
              ),
            ).thenAnswer((_) async => [mockProfileEvent]);
            final result = await repoWithFunnelcake.fetchRawProfileForDisplay(
              pubkey: testPubkey,
            );
            expect(result?.eventId, testEventId);
            connected.complete(null);
          },
        );

        test(
          'equal REST timestamp certifies cached time and keeps metadata',
          () async {
            final timestamp = DateTime.utc(2026);
            final cached = UserProfile(
              pubkey: testPubkey,
              rawData: const {'custom': 'kept'},
              createdAt: timestamp.toLocal(),
              eventId: 'rest-$testPubkey',
            );
            await repoWithFunnelcake.cacheProfile(cached);
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getUserProfile(testPubkey),
            ).thenAnswer(
              (_) async => UserProfileFound(
                profile: UserProfileData(
                  pubkey: testPubkey,
                  createdAt: timestamp,
                ),
              ),
            );
            final result = await repoWithFunnelcake.fetchFreshProfile(
              pubkey: testPubkey,
            );
            expect(result!.hasAuthoritativeTimestamp, isTrue);
            expect(result.rawData, cached.rawData);
          },
        );

        test(
          'older REST timestamp cannot certify a different cached timestamp',
          () async {
            await repoWithFunnelcake.cacheProfile(
              UserProfile(
                pubkey: testPubkey,
                rawData: const {},
                createdAt: DateTime.utc(2027),
                eventId: 'rest-$testPubkey',
              ),
            );
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getUserProfile(testPubkey),
            ).thenAnswer(
              (_) async => UserProfileFound(
                profile: UserProfileData(
                  pubkey: testPubkey,
                  createdAt: DateTime.utc(2026),
                ),
              ),
            );
            final result = await repoWithFunnelcake.fetchFreshProfile(
              pubkey: testPubkey,
            );
            expect(result!.hasAuthoritativeTimestamp, isFalse);
          },
        );

        test(
          'display raw read upgrades an equal-timestamp REST cache',
          () async {
            await repoWithFunnelcake.cacheProfile(
              UserProfile(
                pubkey: testPubkey,
                rawData: const {},
                createdAt: mockProfileEvent.createdAtDateTime.toLocal(),
                eventId: 'rest-$testPubkey',
              ),
            );
            await repoWithFunnelcake.fetchRawProfileForDisplay(
              pubkey: testPubkey,
            );
            final cached = await repoWithFunnelcake.getCachedProfile(
              pubkey: testPubkey,
            );
            expect(cached!.eventId, testEventId);
          },
        );

        test(
          'display raw read does not swallow programming invariants',
          () async {
            when(
              () => mockNostrClient.fetchProfile(testPubkey, useCache: false),
            ).thenThrow(StateError('broken invariant'));
            await expectLater(
              repoWithFunnelcake.fetchRawProfileForDisplay(pubkey: testPubkey),
              throwsStateError,
            );
          },
        );

        test('requires relay metadata when raw Kind 0 is requested', () async {
          stubRelaysServeProfileEvent();
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getUserProfile(testPubkey),
          ).thenAnswer(
            (_) async => UserProfileFound(
              profile: UserProfileData.fromJson(testPubkey, const {
                'display_name': 'REST User',
                'name': 'restuser',
              }),
            ),
          );

          final result = await repoWithFunnelcake.fetchFreshProfile(
            pubkey: testPubkey,
            requireRawKind0: true,
          );

          expect(result, isNotNull);
          expect(result!.displayName, equals('Test User'));
          verify(
            () => mockFunnelcakeClient.getUserProfile(testPubkey),
          ).called(1);
          verify(
            () => mockNostrClient.readCurrentVersion(
              kind: 0,
              pubkey: any(named: 'pubkey'),
              extraRelays: any(named: 'extraRelays'),
            ),
          ).called(1);
        });

        test(
          'does not return cached REST profile when raw Kind 0 is requested',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getUserProfile(testPubkey),
            ).thenAnswer(
              (_) async => UserProfileFound(
                profile: UserProfileData.fromJson(testPubkey, const {
                  'display_name': 'REST User',
                  'name': 'restuser',
                }),
              ),
            );
            stubRawRelayRead(const CurrentVersionAbsent());
            when(() => mockUserProfilesDao.getProfile(testPubkey)).thenAnswer(
              (_) async => UserProfile(
                pubkey: testPubkey,
                displayName: 'Cached REST User',
                rawData: const {'display_name': 'Cached REST User'},
                createdAt: DateTime(2026),
                eventId: 'cached-rest-$testPubkey',
              ),
            );

            final result = await repoWithFunnelcake.fetchFreshProfile(
              pubkey: testPubkey,
              requireRawKind0: true,
            );

            expect(result, isNull);
          },
        );

        test(
          'does not repeat raw Kind 0 work after confirming it missing',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getUserProfile(testPubkey),
            ).thenAnswer(
              (_) async => UserProfileFound(
                profile: UserProfileData.fromJson(testPubkey, const {
                  'display_name': 'REST User',
                  'name': 'restuser',
                }),
              ),
            );
            stubRawRelayRead(const CurrentVersionAbsent());

            final first = await repoWithFunnelcake.fetchFreshProfile(
              pubkey: testPubkey,
              requireRawKind0: true,
            );
            final second = await repoWithFunnelcake.fetchFreshProfile(
              pubkey: testPubkey,
              requireRawKind0: true,
            );

            expect(first, isNull);
            expect(second, isNull);
            verify(
              () => mockFunnelcakeClient.getUserProfile(testPubkey),
            ).called(1);
            verify(
              () => mockNostrClient.readCurrentVersion(
                kind: 0,
                pubkey: any(named: 'pubkey'),
                extraRelays: any(named: 'extraRelays'),
              ),
            ).called(1);
          },
        );

        test('retries raw Kind 0 after the configured delay', () {
          fakeAsync((async) {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getUserProfile(testPubkey),
            ).thenAnswer(
              (_) async => UserProfileFound(
                profile: UserProfileData.fromJson(testPubkey, const {
                  'display_name': 'REST User',
                  'name': 'restuser',
                }),
              ),
            );

            var relayFetchCount = 0;
            when(
              () => mockNostrClient.readCurrentVersion(
                kind: 0,
                pubkey: any(named: 'pubkey'),
                extraRelays: any(named: 'extraRelays'),
              ),
            ).thenAnswer((_) async {
              relayFetchCount += 1;
              return relaysHold(
                relayFetchCount == 1 ? <Event>[] : [mockProfileEvent],
              );
            });

            UserProfile? result;
            unawaited(
              repoWithFunnelcake
                  .fetchFreshProfile(
                    pubkey: testPubkey,
                    requireRawKind0: true,
                    rawKind0RetryDelays: const [Duration(milliseconds: 5)],
                  )
                  .then((profile) => result = profile),
            );

            async.flushMicrotasks();
            expect(result, isNull);
            expect(relayFetchCount, equals(1));

            async
              ..elapse(const Duration(milliseconds: 4))
              ..flushMicrotasks();
            expect(result, isNull);
            expect(relayFetchCount, equals(1));

            async
              ..elapse(const Duration(milliseconds: 1))
              ..flushMicrotasks();
            expect(result, isNotNull);
            expect(result!.displayName, equals('Test User'));
            expect(relayFetchCount, equals(2));
          });
        });

        test('falls back to relay when Funnelcake throws', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getUserProfile(testPubkey),
          ).thenThrow(Exception('API down'));

          final result = await repoWithFunnelcake.fetchFreshProfile(
            pubkey: testPubkey,
          );

          expect(result, isNotNull);
          expect(result!.displayName, equals('Test User'));
          verify(() => mockNostrClient.fetchProfile(testPubkey)).called(1);
        });

        test(
          'falls back to relay when Funnelcake returns null (404)',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getUserProfile(testPubkey),
            ).thenAnswer((_) async => null);

            final result = await repoWithFunnelcake.fetchFreshProfile(
              pubkey: testPubkey,
            );

            expect(result, isNotNull);
            expect(result!.displayName, equals('Test User'));
            verify(() => mockNostrClient.fetchProfile(testPubkey)).called(1);
          },
        );

        group('NIP-62 vanished accounts', () {
          late MockVanishedProfilesDao mockVanishedDao;
          late MockIdentityEventsDao mockIdentityDao;
          late ProfileRepository repoWithVanishDao;

          setUp(() {
            mockVanishedDao = MockVanishedProfilesDao();
            mockIdentityDao = MockIdentityEventsDao();

            when(
              () => mockVanishedDao.markVanished(any()),
            ).thenAnswer((_) async {});
            when(
              () => mockVanishedDao.clearVanished(any()),
            ).thenAnswer((_) async => 1);
            when(
              () => mockVanishedDao.getAllPubkeys(),
            ).thenAnswer((_) async => <String>[]);
            when(
              () => mockIdentityDao.deleteEvent(any()),
            ).thenAnswer((_) async => 1);
            when(
              () => mockUserProfilesDao.deleteProfile(any()),
            ).thenAnswer((_) async => 1);
            when(
              () => mockProfileStatsDao.deleteStats(any()),
            ).thenAnswer((_) async => 1);
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);

            repoWithVanishDao = ProfileRepository(
              nostrClient: mockNostrClient,
              userProfilesDao: mockUserProfilesDao,
              httpClient: mockHttpClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              profileStatsDao: mockProfileStatsDao,
              identityEventsDao: mockIdentityDao,
              vanishedProfilesDao: mockVanishedDao,
            );
          });

          test('evicts every local trace of a vanished account', () async {
            when(
              () => mockFunnelcakeClient.getUserProfile(testPubkey),
            ).thenAnswer(
              (_) async => const UserProfileVanished(pubkey: testPubkey),
            );

            final result = await repoWithVanishDao.fetchFreshProfile(
              pubkey: testPubkey,
            );

            expect(result, isNull);
            expect(repoWithVanishDao.isVanished(testPubkey), isTrue);
            verify(
              () => mockUserProfilesDao.deleteProfile(testPubkey),
            ).called(1);
            verify(() => mockProfileStatsDao.deleteStats(testPubkey)).called(1);
            verify(() => mockIdentityDao.deleteEvent(testPubkey)).called(1);
            verify(() => mockVanishedDao.markVanished(testPubkey)).called(1);
          });

          test('never caches stats for a vanished account', () async {
            // The counters ride in on the same response that says the account
            // is gone. Writing them would leave the profile screen showing
            // "4 Following / 4 Followers" for a deleted account.
            when(
              () => mockFunnelcakeClient.getUserProfile(testPubkey),
            ).thenAnswer(
              (_) async => const UserProfileVanished(pubkey: testPubkey),
            );

            await repoWithVanishDao.fetchFreshProfile(pubkey: testPubkey);

            verifyNever(
              () => mockProfileStatsDao.upsertStats(
                pubkey: any(named: 'pubkey'),
                followerCount: any(named: 'followerCount'),
                followingCount: any(named: 'followingCount'),
                videoCount: any(named: 'videoCount'),
                totalLikes: any(named: 'totalLikes'),
                totalViews: any(named: 'totalViews'),
              ),
            );
          });

          test('does not fall back to relays for a vanished account', () async {
            when(
              () => mockFunnelcakeClient.getUserProfile(testPubkey),
            ).thenAnswer(
              (_) async => const UserProfileVanished(pubkey: testPubkey),
            );

            await repoWithVanishDao.fetchFreshProfile(pubkey: testPubkey);

            verifyNever(() => mockNostrClient.fetchProfile(any()));
            verifyNever(
              () => mockNostrClient.queryEvents(
                any(),
                tempRelays: any(named: 'tempRelays'),
                useCache: any(named: 'useCache'),
              ),
            );
          });

          test(
            'does not fall back to relays even when requireRawKind0 is set',
            () async {
              // The NotPublished branch breaks to the relay path under this
              // flag. Vanish must not, or the relay copy resurrects what was
              // just deleted.
              when(
                () => mockFunnelcakeClient.getUserProfile(testPubkey),
              ).thenAnswer(
                (_) async => const UserProfileVanished(pubkey: testPubkey),
              );

              final result = await repoWithVanishDao.fetchFreshProfile(
                pubkey: testPubkey,
                requireRawKind0: true,
              );

              expect(result, isNull);
              verifyNever(() => mockNostrClient.fetchProfile(any()));
            },
          );

          test(
            'defers a raw read when another lookup erases the account '
            'while the relay response is pending',
            () async {
              // A raw read seeds a whole-event replacement. An erased account
              // must defer the save, preserving the relay-only tags for retry.
              final relayReadStarted = Completer<void>();
              final relayRead = Completer<CurrentVersionRead>();
              when(
                () => mockFunnelcakeClient.getUserProfile(testPubkey),
              ).thenThrow(Exception('API down'));
              when(
                () => mockNostrClient.readCurrentVersion(
                  kind: 0,
                  pubkey: any(named: 'pubkey'),
                  extraRelays: any(named: 'extraRelays'),
                ),
              ).thenAnswer((_) {
                relayReadStarted.complete();
                return relayRead.future;
              });
              when(
                () => mockUserProfilesDao.getProfilesByPubkeys(any()),
              ).thenAnswer((_) async => []);
              when(
                () => mockFunnelcakeClient.getBulkProfiles(any()),
              ).thenAnswer(
                (_) async => const BulkProfilesResponse(
                  profiles: {
                    testPubkey: UserProfileVanished(pubkey: testPubkey),
                  },
                ),
              );

              final pending = repoWithVanishDao.readFreshProfile(
                pubkey: testPubkey,
                requireRawKind0: true,
              );
              await relayReadStarted.future;
              await repoWithVanishDao.fetchBatchProfiles(pubkeys: [testPubkey]);
              expect(repoWithVanishDao.isVanished(testPubkey), isTrue);
              relayRead.complete(
                relaysHold([mockProfileEvent]),
              );

              final read = await pending;
              expect(read.profile, isNull);
              expect(read.conclusive, isFalse);
            },
          );

          test(
            'returns nothing when recording the erasure fails',
            () async {
              // A failed eviction write must not send the read to the relays,
              // which still hold the account's Kind 0.
              when(
                () => mockVanishedDao.markVanished(any()),
              ).thenThrow(Exception('database is locked'));
              when(
                () => mockFunnelcakeClient.getUserProfile(testPubkey),
              ).thenAnswer(
                (_) async => const UserProfileVanished(pubkey: testPubkey),
              );

              final result = await repoWithVanishDao.fetchFreshProfile(
                pubkey: testPubkey,
              );

              expect(result, isNull);
              expect(repoWithVanishDao.isVanished(testPubkey), isTrue);
              verifyNever(() => mockNostrClient.fetchProfile(any()));
              verifyNever(
                () => mockNostrClient.queryEvents(
                  any(),
                  tempRelays: any(named: 'tempRelays'),
                  useCache: any(named: 'useCache'),
                ),
              );
            },
          );

          test('cacheProfile is a no-op for a vanished account', () async {
            // One of two guards on the relay ingestion path. Events that reach
            // this repository stop here; events that EventRouter writes
            // straight to the DAO are stopped by UserProfilesDao itself.
            when(
              () => mockFunnelcakeClient.getUserProfile(testPubkey),
            ).thenAnswer(
              (_) async => const UserProfileVanished(pubkey: testPubkey),
            );
            await repoWithVanishDao.fetchFreshProfile(pubkey: testPubkey);

            await repoWithVanishDao.cacheProfile(
              UserProfile(
                pubkey: testPubkey,
                name: 'resurrected',
                createdAt: DateTime.now(),
                eventId: 'relay-copy',
                rawData: const {},
              ),
            );

            verifyNever(() => mockUserProfilesDao.upsertProfile(any()));
          });

          test('a vanished account costs one request for the whole '
              'session', () async {
            // Eviction leaves no cached row, so every cache-miss caller takes
            // the network branch. Three autoDispose providers re-instantiate
            // per widget; without the short-circuit an inbox scroll would
            // re-run the whole eviction once per row per rebuild.
            when(
              () => mockFunnelcakeClient.getUserProfile(testPubkey),
            ).thenAnswer(
              (_) async => const UserProfileVanished(pubkey: testPubkey),
            );
            await repoWithVanishDao.fetchFreshProfile(pubkey: testPubkey);

            for (var i = 0; i < 5; i++) {
              expect(
                await repoWithVanishDao.fetchFreshProfile(pubkey: testPubkey),
                isNull,
              );
            }
            await pumpEventQueue();

            verify(
              () => mockFunnelcakeClient.getUserProfile(testPubkey),
            ).called(1);
            verify(() => mockVanishedDao.markVanished(testPubkey)).called(1);
            verify(
              () => mockUserProfilesDao.deleteProfile(testPubkey),
            ).called(1);
          });

          test('re-checks a vanish recorded in an earlier session and '
              'self-heals', () async {
            // Recovery from a wrong vanish classification must not be limited
            // to the session that recorded it — a restart hydrates the marker
            // from the durable table with no fetch behind it, and that
            // session's one re-check is what clears it.
            when(
              () => mockVanishedDao.getAllPubkeys(),
            ).thenAnswer((_) async => [testPubkey]);
            await repoWithVanishDao.loadVanishedPubkeys();
            when(
              () => mockFunnelcakeClient.getUserProfile(testPubkey),
            ).thenAnswer(
              (_) async => const UserProfileNotPublished(pubkey: testPubkey),
            );

            await repoWithVanishDao.fetchFreshProfile(pubkey: testPubkey);
            await pumpEventQueue();

            expect(repoWithVanishDao.isVanished(testPubkey), isFalse);
            verify(() => mockVanishedDao.clearVanished(testPubkey)).called(1);
          });

          test('clears a tombstone this instance never mirrored', () async {
            // Same self-heal as above, minus the hydration. The in-memory set
            // hydrates asynchronously, so a miss does not prove the durable
            // row is absent. Gating the durable delete
            // on the mirror would strand the tombstone, and UserProfilesDao
            // would then silently drop every re-cache of the recovered account.
            when(
              () => mockFunnelcakeClient.getUserProfile(testPubkey),
            ).thenAnswer(
              (_) async => const UserProfileNotPublished(pubkey: testPubkey),
            );

            expect(repoWithVanishDao.isVanished(testPubkey), isFalse);

            await repoWithVanishDao.fetchFreshProfile(pubkey: testPubkey);
            await pumpEventQueue();

            verify(() => mockVanishedDao.clearVanished(testPubkey)).called(1);
          });

          test(
            'keeps a hydrated vanish marker when durable recovery fails',
            () async {
              when(
                () => mockVanishedDao.getAllPubkeys(),
              ).thenAnswer((_) async => [testPubkey]);
              await repoWithVanishDao.loadVanishedPubkeys();
              when(
                () => mockFunnelcakeClient.getUserProfile(testPubkey),
              ).thenAnswer(
                (_) async => const UserProfileNotPublished(pubkey: testPubkey),
              );
              when(
                () => mockVanishedDao.clearVanished(testPubkey),
              ).thenThrow(Exception('storage write failed'));

              await repoWithVanishDao.fetchFreshProfile(pubkey: testPubkey);
              await pumpEventQueue();

              expect(repoWithVanishDao.isVanished(testPubkey), isTrue);
              verify(() => mockVanishedDao.clearVanished(testPubkey)).called(1);
              verifyNever(() => mockNostrClient.fetchProfile(testPubkey));
            },
          );

          test(
            'keeps an erasure that arrives during durable recovery',
            () async {
              final state = ProfileVanishState();
              final clearStarted = Completer<void>();
              final clearFinished = Completer<int>();
              final erasingApi = MockFunnelcakeApiClient();
              when(() => erasingApi.isAvailable).thenReturn(true);
              when(() => erasingApi.getUserProfile(testPubkey)).thenAnswer(
                (_) async => const UserProfileVanished(pubkey: testPubkey),
              );
              when(
                () => mockFunnelcakeClient.getUserProfile(testPubkey),
              ).thenAnswer(
                (_) async => const UserProfileNotPublished(pubkey: testPubkey),
              );
              when(() => mockVanishedDao.clearVanished(testPubkey)).thenAnswer(
                (_) {
                  clearStarted.complete();
                  return clearFinished.future;
                },
              );

              ProfileRepository repositoryFor(FunnelcakeApiClient api) =>
                  ProfileRepository(
                    nostrClient: mockNostrClient,
                    userProfilesDao: mockUserProfilesDao,
                    httpClient: mockHttpClient,
                    funnelcakeApiClient: api,
                    vanishedProfilesDao: mockVanishedDao,
                    vanishState: state,
                  );

              final recovering = repositoryFor(mockFunnelcakeClient);
              final erasing = repositoryFor(erasingApi);
              final pending = recovering.fetchFreshProfile(pubkey: testPubkey);
              await clearStarted.future;
              await erasing.fetchFreshProfile(pubkey: testPubkey);
              clearFinished.complete(1);

              expect(await pending, isNull);
              expect(recovering.isVanished(testPubkey), isTrue);
              expect(erasing.isVanished(testPubkey), isTrue);
              verify(() => mockVanishedDao.markVanished(testPubkey)).called(1);
              verifyNever(() => mockNostrClient.fetchProfile(testPubkey));
            },
          );

          test(
            'uses a live lookup that started before vanish hydration',
            () async {
              final storedPubkeys = Completer<List<String>>();
              final requestStarted = Completer<void>();
              final result = Completer<UserProfileResult?>();
              when(
                () => mockVanishedDao.getAllPubkeys(),
              ).thenAnswer((_) => storedPubkeys.future);
              when(
                () => mockFunnelcakeClient.getUserProfile(testPubkey),
              ).thenAnswer((_) {
                requestStarted.complete();
                return result.future;
              });

              final hydration = repoWithVanishDao.loadVanishedPubkeys();
              final pending = repoWithVanishDao.fetchFreshProfile(
                pubkey: testPubkey,
              );
              await requestStarted.future;
              storedPubkeys.complete([testPubkey]);
              await hydration;
              await repoWithVanishDao.fetchFreshProfile(pubkey: testPubkey);
              result.complete(
                const UserProfileNotPublished(pubkey: testPubkey),
              );
              await pending;

              expect(repoWithVanishDao.isVanished(testPubkey), isFalse);
              verify(() => mockVanishedDao.clearVanished(testPubkey)).called(1);
              verify(
                () => mockFunnelcakeClient.getUserProfile(testPubkey),
              ).called(1);
            },
          );

          test('retries local erasure after a failed durable mark', () async {
            when(
              () => mockFunnelcakeClient.getUserProfile(testPubkey),
            ).thenAnswer(
              (_) async => const UserProfileVanished(pubkey: testPubkey),
            );
            var attempts = 0;
            when(() => mockVanishedDao.markVanished(testPubkey)).thenAnswer(
              (_) async {
                if (++attempts == 1) throw Exception('storage write failed');
              },
            );

            expect(
              await repoWithVanishDao.fetchFreshProfile(pubkey: testPubkey),
              isNull,
            );
            verify(
              () => mockUserProfilesDao.deleteProfile(testPubkey),
            ).called(1);

            when(
              () => mockUserProfilesDao.getProfilesByPubkeys([testPubkey]),
            ).thenAnswer(
              (_) async => [
                UserProfile(
                  pubkey: testPubkey,
                  eventId: 'a' * 64,
                  createdAt: DateTime.utc(2024),
                  rawData: const {},
                ),
              ],
            );
            expect(
              await repoWithVanishDao.fetchBatchProfiles(pubkeys: [testPubkey]),
              isEmpty,
            );
            expect(
              await repoWithVanishDao.getCachedProfiles(pubkeys: [testPubkey]),
              isEmpty,
            );
            await pumpEventQueue();

            expect(attempts, 2);
            expect(repoWithVanishDao.isVanished(testPubkey), isTrue);
            verify(
              () => mockFunnelcakeClient.getUserProfile(testPubkey),
            ).called(1);
            verifyNever(() => mockNostrClient.fetchProfile(testPubkey));
          });

          group('watchVanishedPubkeys', () {
            test('mirrors the durable table', () async {
              when(
                () => mockVanishedDao.watchAllPubkeys(),
              ).thenAnswer((_) => Stream.value([testPubkey]));

              expect(
                await repoWithVanishDao.watchVanishedPubkeys().first,
                equals({testPubkey}),
              );
            });

            test(
              'follows later writes, so a consumer cannot go stale',
              () async {
                final controller = StreamController<List<String>>();
                addTearDown(controller.close);
                when(
                  () => mockVanishedDao.watchAllPubkeys(),
                ).thenAnswer((_) => controller.stream);

                // Subscribe before writing, then await: awaiting first would
                // deadlock, since nothing has been added yet.
                final settled = expectLater(
                  repoWithVanishDao.watchVanishedPubkeys(),
                  emitsInOrder([
                    <String>{},
                    {testPubkey},
                  ]),
                );

                controller
                  ..add([])
                  ..add([testPubkey]);

                await settled;
              },
            );

            test('emits an empty set when no dao is wired', () async {
              // Matches isVanished in the same configuration: a caller gets a
              // usable answer rather than an error.
              expect(
                await profileRepository.watchVanishedPubkeys().first,
                isEmpty,
              );
            });
          });

          test('loadVanishedPubkeys hydrates the in-memory set', () async {
            when(
              () => mockVanishedDao.getAllPubkeys(),
            ).thenAnswer((_) async => [testPubkey]);

            await repoWithVanishDao.loadVanishedPubkeys();

            expect(repoWithVanishDao.isVanished(testPubkey), isTrue);
          });

          test('a non-vanished account is not marked', () async {
            when(
              () => mockFunnelcakeClient.getUserProfile(testPubkey),
            ).thenAnswer(
              (_) async => const UserProfileNotPublished(pubkey: testPubkey),
            );

            await repoWithVanishDao.fetchFreshProfile(pubkey: testPubkey);

            expect(repoWithVanishDao.isVanished(testPubkey), isFalse);
            verifyNever(() => mockVanishedDao.markVanished(any()));
          });

          group('revalidateVanishOnce', () {
            test('discovers a vanish behind a cached profile', () async {
              // The cache-first read path short-circuits before any network
              // call, so this is the only thing that re-checks an account
              // cached before it asked to be deleted.
              final fetched = Completer<void>();
              when(
                () => mockFunnelcakeClient.getUserProfile(testPubkey),
              ).thenAnswer((_) async {
                fetched.complete();
                return const UserProfileVanished(pubkey: testPubkey);
              });

              repoWithVanishDao.revalidateVanishOnce(testPubkey);
              await fetched.future;
              await pumpEventQueue();

              expect(repoWithVanishDao.isVanished(testPubkey), isTrue);
              verify(() => mockVanishedDao.markVanished(testPubkey)).called(1);
              verify(
                () => mockUserProfilesDao.deleteProfile(testPubkey),
              ).called(1);
            });

            test('re-checks a pubkey at most once per session', () async {
              // The calling provider is autoDispose and re-runs every time a
              // row scrolls back into view; without the session set an inbox
              // scroll would fire one request per row per scroll.
              final fetched = Completer<void>();
              when(
                () => mockFunnelcakeClient.getUserProfile(testPubkey),
              ).thenAnswer((_) async {
                fetched.complete();
                return const UserProfileNotPublished(pubkey: testPubkey);
              });

              repoWithVanishDao.revalidateVanishOnce(testPubkey);
              await fetched.future;
              await pumpEventQueue();
              repoWithVanishDao.revalidateVanishOnce(testPubkey);
              await pumpEventQueue();

              verify(
                () => mockFunnelcakeClient.getUserProfile(testPubkey),
              ).called(1);
            });

            test(
              'still re-checks an already-vanished account, but only once',
              () async {
                // This is the only channel that can undo a wrong vanish
                // classification: fetchFreshProfile answers a vanished pubkey
                // from the durable marker, so nothing else reaches the
                // network for it.
                when(
                  () => mockVanishedDao.getAllPubkeys(),
                ).thenAnswer((_) async => [testPubkey]);
                await repoWithVanishDao.loadVanishedPubkeys();
                when(
                  () => mockFunnelcakeClient.getUserProfile(testPubkey),
                ).thenAnswer(
                  (_) async => const UserProfileVanished(pubkey: testPubkey),
                );

                repoWithVanishDao.revalidateVanishOnce(testPubkey);
                await pumpEventQueue();
                repoWithVanishDao.revalidateVanishOnce(testPubkey);
                await pumpEventQueue();

                verify(
                  () => mockFunnelcakeClient.getUserProfile(testPubkey),
                ).called(1);
              },
            );

            test('swallows a failed re-check', () async {
              // Fire-and-forget: an unhandled rejection here would surface as
              // an uncaught async error in the calling provider's zone.
              final fetched = Completer<void>();
              when(
                () => mockFunnelcakeClient.getUserProfile(testPubkey),
              ).thenAnswer((_) async {
                fetched.complete();
                throw StateError('relay exploded');
              });

              repoWithVanishDao.revalidateVanishOnce(testPubkey);
              await fetched.future;
              await pumpEventQueue();

              expect(repoWithVanishDao.isVanished(testPubkey), isFalse);
            });
          });
        });

        test('marks missing immediately when Funnelcake returns '
            'UserProfileNotPublished', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockProfileStatsDao.getStatsRaw(testPubkey),
          ).thenAnswer((_) async => null);
          when(
            () => mockFunnelcakeClient.getUserProfile(testPubkey),
          ).thenAnswer(
            (_) async => UserProfileNotPublished(
              pubkey: testPubkey,
              social: ProfileSocialData.fromJson(const {
                'follower_count': 12,
                'following_count': 7,
              }),
              stats: ProfileStatsData.fromJson(const {'video_count': 3}),
              engagement: ProfileEngagementData.fromJson(const {
                'total_reactions': 42,
                'total_loops': 12.6,
                'total_views': 99,
              }),
            ),
          );

          final result = await repoWithFunnelcake.fetchFreshProfile(
            pubkey: testPubkey,
          );

          expect(result, isNull);
          expect(repoWithFunnelcake.isConfirmedMissing(testPubkey), isTrue);
          // Should NOT fall through to relay or indexer
          verifyNever(() => mockNostrClient.fetchProfile(any()));
          verifyNever(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          );
          verify(
            () => mockProfileStatsDao.upsertStats(
              pubkey: testPubkey,
              // REST social counts are cached alongside the other stats so
              // the profile header can render them without waiting on any
              // relay work (#8197).
              followerCount: 12,
              followingCount: 7,
              videoCount: 3,
              totalLikes: 42,
              totalViews: 99,
            ),
          ).called(1);
        });

        test('does not substitute loops for a real zero view count', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockProfileStatsDao.getStatsRaw(testPubkey),
          ).thenAnswer((_) async => null);
          when(
            () => mockFunnelcakeClient.getUserProfile(testPubkey),
          ).thenAnswer(
            (_) async => UserProfileNotPublished(
              pubkey: testPubkey,
              engagement: ProfileEngagementData.fromJson(const {
                'total_loops': 12.6,
                'total_views': 0,
              }),
            ),
          );

          final result = await repoWithFunnelcake.fetchFreshProfile(
            pubkey: testPubkey,
          );

          expect(result, isNull);
          expect(repoWithFunnelcake.isConfirmedMissing(testPubkey), isTrue);
          verify(
            () => mockProfileStatsDao.upsertStats(
              pubkey: testPubkey,
              followerCount: any(named: 'followerCount'),
              followingCount: any(named: 'followingCount'),
              videoCount: any(named: 'videoCount'),
              totalLikes: any(named: 'totalLikes'),
              totalViews: 0,
            ),
          ).called(1);
        });

        group('lifetime loop total', () {
          void stubEngagement(Map<String, dynamic> engagement) {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getUserProfile(testPubkey),
            ).thenAnswer(
              (_) async => UserProfileNotPublished(
                pubkey: testPubkey,
                engagement: ProfileEngagementData.fromJson(engagement),
              ),
            );
          }

          void stubCachedTotal(int? totalViews) {
            when(() => mockProfileStatsDao.getStatsRaw(testPubkey)).thenAnswer(
              (_) async => totalViews == null
                  ? null
                  : ProfileStatRow(
                      pubkey: testPubkey,
                      totalViews: totalViews,
                      cachedAt: DateTime.now(),
                    ),
            );
          }

          void verifyCachedTotal(int expected) {
            verify(
              () => mockProfileStatsDao.upsertStats(
                pubkey: testPubkey,
                followerCount: any(named: 'followerCount'),
                followingCount: any(named: 'followingCount'),
                videoCount: any(named: 'videoCount'),
                totalLikes: any(named: 'totalLikes'),
                totalViews: expected,
              ),
            ).called(1);
          }

          // `totalViews` is omitted, i.e. passed as null, which tells the DAO
          // to keep the total the row already holds.
          void verifyCachedTotalKept() {
            verify(
              () => mockProfileStatsDao.upsertStats(
                pubkey: testPubkey,
                followerCount: any(named: 'followerCount'),
                followingCount: any(named: 'followingCount'),
                videoCount: any(named: 'videoCount'),
                totalLikes: any(named: 'totalLikes'),
              ),
            ).called(1);
          }

          test('adds archived Vine loops to Divine-era views', () async {
            stubCachedTotal(null);
            stubEngagement(const {
              'total_views': 292000,
              'archived_loops': 8130000000,
            });

            await repoWithFunnelcake.fetchFreshProfile(pubkey: testPubkey);

            verifyCachedTotal(8130292000);
          });

          test('a complete total replaces a larger cached one', () async {
            stubCachedTotal(9000000000);
            stubEngagement(const {
              'total_views': 292000,
              'archived_loops': 8130000000,
            });

            await repoWithFunnelcake.fetchFreshProfile(pubkey: testPubkey);

            verifyCachedTotal(8130292000);
          });

          test('a views-only response does not shrink a seeded archived '
              'total', () async {
            // The classic Vine seed writes archived totals into this row.
            // Without `archived_loops` the response is Divine-era views only.
            stubCachedTotal(8130000000);
            stubEngagement(const {'total_views': 292000});

            await repoWithFunnelcake.fetchFreshProfile(pubkey: testPubkey);

            verifyCachedTotalKept();
          });

          test('a views-only response still raises a smaller cached '
              'total', () async {
            stubCachedTotal(50);
            stubEngagement(const {
              'total_views': 99,
              'archived_loops': null,
            });

            await repoWithFunnelcake.fetchFreshProfile(pubkey: testPubkey);

            verifyCachedTotal(99);
          });

          test(
            'a failed view lookup does not overwrite a known total',
            () async {
              // Funnelcake reports a failed view lookup as null. The archive
              // lookup can fail independently too.
              stubCachedTotal(1000);
              stubEngagement(const {
                'total_views': null,
                'total_loops': 0,
                'archived_loops': null,
              });

              await repoWithFunnelcake.fetchFreshProfile(pubkey: testPubkey);

              verifyCachedTotalKept();
            },
          );

          test('a real zero total replaces a known total', () async {
            stubCachedTotal(1000);
            stubEngagement(const {'total_views': 0, 'archived_loops': 0});

            await repoWithFunnelcake.fetchFreshProfile(pubkey: testPubkey);

            verifyCachedTotal(0);
          });

          test('an archive-only response after a failed view lookup does '
              'not lower a known total', () async {
            // Funnelcake reports a failed view lookup as `total_views: null`
            // while its archive lookup can still succeed.
            stubCachedTotal(501000);
            stubEngagement(const {
              'total_views': null,
              'total_loops': 0,
              'archived_loops': 1000,
            });

            await repoWithFunnelcake.fetchFreshProfile(pubkey: testPubkey);

            verifyCachedTotalKept();
          });

          test('watch-duration loops standing in for a failed view lookup '
              'do not lower a known total', () async {
            // Funnelcake fetches views and watch-duration loops in separate
            // queries, so `total_loops` can survive a failed view lookup.
            stubCachedTotal(501000);
            stubEngagement(const {
              'total_views': null,
              'total_loops': 10,
              'archived_loops': 1000,
            });

            await repoWithFunnelcake.fetchFreshProfile(pubkey: testPubkey);

            verifyCachedTotalKept();
          });

          test('a failed view lookup with an archive raises a smaller cached '
              'total', () async {
            stubCachedTotal(50);
            stubEngagement(const {'total_views': null, 'archived_loops': 1000});

            await repoWithFunnelcake.fetchFreshProfile(pubkey: testPubkey);

            verifyCachedTotal(1000);
          });

          test('records a zero when no total is cached yet', () async {
            stubCachedTotal(null);
            stubEngagement(const {'total_views': 0});

            await repoWithFunnelcake.fetchFreshProfile(pubkey: testPubkey);

            verifyCachedTotal(0);
          });

          test('records nothing when both lookups failed and no total is '
              'cached yet', () async {
            stubCachedTotal(null);
            stubEngagement(const {
              'total_views': null,
              'archived_loops': null,
            });

            await repoWithFunnelcake.fetchFreshProfile(pubkey: testPubkey);

            verifyCachedTotalKept();
          });

          test('records nothing when the view lookup failed and the creator '
              'has no archive', () async {
            stubCachedTotal(null);
            stubEngagement(const {
              'total_views': null,
              'archived_loops': 0,
            });

            await repoWithFunnelcake.fetchFreshProfile(pubkey: testPubkey);

            verifyCachedTotalKept();
          });
        });

        test('does not cache an ambiguous 0/0 social response', () async {
          // `/api/users/{pubkey}/social` answers 200 for every pubkey and
          // funnelcake turns ClickHouse failures into `{0, 0}`, so a zero
          // body cannot be told apart from "never indexed" or "the summary
          // table is down". Writing it would overwrite a good baseline
          // with zeros (#8259 review).
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getUserProfile(testPubkey),
          ).thenAnswer(
            (_) async => UserProfileNotPublished(
              pubkey: testPubkey,
              social: ProfileSocialData.fromJson(const {
                'follower_count': 0,
                'following_count': 0,
              }),
              stats: ProfileStatsData.fromJson(const {'video_count': 3}),
            ),
          );

          await repoWithFunnelcake.fetchFreshProfile(pubkey: testPubkey);

          // The other stats are still cached; the counts are withheld,
          // i.e. passed as null (the default), so the DAO leaves whatever
          // baseline is already on the row untouched.
          verify(
            () => mockProfileStatsDao.upsertStats(
              pubkey: testPubkey,
              videoCount: 3,
              totalLikes: any(named: 'totalLikes'),
              totalViews: any(named: 'totalViews'),
            ),
          ).called(1);
        });

        test('does not cache an ambiguous zero video count', () async {
          // `get_user_stats` maps both a miss and a ClickHouse failure to a
          // default, so funnelcake answers 200 with `video_count: 0` when the
          // summary table is down — the same ambiguity the social counts
          // already withhold. Writing it would overwrite a good baseline
          // with a zero (#8403).
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getUserProfile(testPubkey),
          ).thenAnswer(
            (_) async => UserProfileNotPublished(
              pubkey: testPubkey,
              social: ProfileSocialData.fromJson(const {
                'follower_count': 1976,
                'following_count': 12,
              }),
              stats: ProfileStatsData.fromJson(const {'video_count': 0}),
            ),
          );

          await repoWithFunnelcake.fetchFreshProfile(pubkey: testPubkey);

          // The social counts are real and cached; the zero video count is
          // withheld, so the DAO keeps whatever baseline the row already has.
          verify(
            () => mockProfileStatsDao.upsertStats(
              pubkey: testPubkey,
              followerCount: 1976,
              followingCount: 12,
              totalLikes: any(named: 'totalLikes'),
              totalViews: any(named: 'totalViews'),
            ),
          ).called(1);
        });

        test('caches mixed social responses per field', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getUserProfile(testPubkey),
          ).thenAnswer(
            (_) async => UserProfileNotPublished(
              pubkey: testPubkey,
              social: ProfileSocialData.fromJson(const {
                'follower_count': 1976,
                'following_count': 0,
              }),
            ),
          );

          await repoWithFunnelcake.fetchFreshProfile(pubkey: testPubkey);

          verify(
            () => mockProfileStatsDao.upsertStats(
              pubkey: testPubkey,
              followerCount: 1976,
              totalLikes: any(named: 'totalLikes'),
              totalViews: any(named: 'totalViews'),
              videoCount: any(named: 'videoCount'),
            ),
          ).called(1);
        });

        test('skips Funnelcake when not available', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

          final result = await repoWithFunnelcake.fetchFreshProfile(
            pubkey: testPubkey,
          );

          expect(result, isNotNull);
          expect(result!.displayName, equals('Test User'));
          verifyNever(() => mockFunnelcakeClient.getUserProfile(any()));
          verify(() => mockNostrClient.fetchProfile(testPubkey)).called(1);
        });

        test('does not overwrite a newer locally-cached bio with stale '
            'Funnelcake data (regression: bio appears not to save)', () async {
          // Simulate: user just saved their bio. The local cache holds the
          // freshly-published profile (newer). Funnelcake returns a stale
          // profile carrying its original — older — Kind 0 timestamp
          // (profile.profile_updated). Newest-wins must keep the local copy:
          // no overwrite, and the newer local profile is returned (#3141,
          // follow-up to #3104).
          final freshlySavedProfile = UserProfile(
            pubkey: testPubkey,
            displayName: 'Test User',
            about: 'My new bio',
            rawData: const {'display_name': 'Test User', 'about': 'My new bio'},
            createdAt: DateTime.utc(2024, 1, 2), // newer — just saved
            eventId: testEventId,
          );

          // Use a fresh DAO mock so we can control getProfile return values
          // without stub-ordering issues from the outer setUp.
          final freshDao = MockUserProfilesDao();
          when(
            () => freshDao.getProfile(any()),
          ).thenAnswer((_) async => freshlySavedProfile);
          when(() => freshDao.upsertProfile(any())).thenAnswer((_) async {});

          final repo = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: freshDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            profileStatsDao: mockProfileStatsDao,
          );

          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getUserProfile(testPubkey),
          ).thenAnswer(
            (_) async => UserProfileFound(
              profile: UserProfileData.fromJson(testPubkey, const {
                'display_name': 'Test User',
                'about': '', // stale — bio not yet indexed by Funnelcake
                'profile_updated': '2024-01-01T00:00:00Z', // older
              }),
            ),
          );

          final result = await repo.fetchFreshProfile(pubkey: testPubkey);

          // The stale Funnelcake profile must NOT overwrite the newer cache.
          verifyNever(
            () => freshDao.upsertProfile(
              any(
                that: isA<UserProfile>().having(
                  (p) => p.about,
                  'about',
                  equals(''),
                ),
              ),
            ),
          );

          // Funnelcake now carries the original Kind 0 timestamp, so the
          // relay fallback is no longer needed to protect a freshly-saved
          // bio — newest-wins resolves it directly.
          verifyNever(() => mockNostrClient.fetchProfile(any()));

          // The newer local profile is returned, not the stale Funnelcake
          // copy.
          expect(result, isNotNull);
          expect(result!.about, equals('My new bio'));
        });

        test('updates an older locally-cached profile when Funnelcake has a '
            'newer one (#3141)', () async {
          // The local cache holds an older profile. Funnelcake returns a
          // newer profile carrying a newer original Kind 0 timestamp.
          // Newest-wins must upsert the Funnelcake copy and return it.
          final olderLocalProfile = UserProfile(
            pubkey: testPubkey,
            displayName: 'Old Name',
            about: 'Old bio',
            rawData: const {'display_name': 'Old Name', 'about': 'Old bio'},
            createdAt: DateTime.utc(2024), // older
            eventId: testEventId,
          );

          UserProfile? stored = olderLocalProfile;
          final freshDao = MockUserProfilesDao();
          when(
            () => freshDao.getProfile(any()),
          ).thenAnswer((_) async => stored);
          when(() => freshDao.upsertProfile(any())).thenAnswer((
            invocation,
          ) async {
            stored = invocation.positionalArguments.first as UserProfile;
          });

          final repo = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: freshDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            profileStatsDao: mockProfileStatsDao,
          );

          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getUserProfile(testPubkey),
          ).thenAnswer(
            (_) async => UserProfileFound(
              profile: UserProfileData.fromJson(testPubkey, const {
                'display_name': 'New Name',
                'about': 'New bio',
                'profile_updated': '2024-02-01T00:00:00Z', // newer
              }),
            ),
          );

          final result = await repo.fetchFreshProfile(pubkey: testPubkey);

          // The newer Funnelcake profile upgrades the cache.
          verify(
            () => freshDao.upsertProfile(
              any(
                that: isA<UserProfile>().having(
                  (p) => p.about,
                  'about',
                  equals('New bio'),
                ),
              ),
            ),
          ).called(1);

          // Resolved directly from Funnelcake; no relay fallback needed.
          verifyNever(() => mockNostrClient.fetchProfile(any()));

          expect(result, isNotNull);
          expect(result!.about, equals('New bio'));
          expect(result.displayName, equals('New Name'));
        });

        test('returns the richer local profile on a createdAt tie instead of '
            'the leaner Funnelcake copy (#3141)', () async {
          // Local cache and Funnelcake share the same Kind 0 timestamp.
          // _cacheProfileIfNewer keeps the local copy (not strictly newer),
          // so the return value must match the cache — the richer local
          // profile, not the leaner Funnelcake one that may omit fields.
          final localProfile = UserProfile(
            pubkey: testPubkey,
            displayName: 'Local Name',
            about: 'Local bio',
            rawData: const {'display_name': 'Local Name', 'about': 'Local bio'},
            createdAt: DateTime.utc(2024, 3),
            eventId: testEventId,
          );

          final freshDao = MockUserProfilesDao();
          when(
            () => freshDao.getProfile(any()),
          ).thenAnswer((_) async => localProfile);
          when(() => freshDao.upsertProfile(any())).thenAnswer((_) async {});

          final repo = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: freshDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            profileStatsDao: mockProfileStatsDao,
          );

          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getUserProfile(testPubkey),
          ).thenAnswer(
            (_) async => UserProfileFound(
              profile: UserProfileData.fromJson(testPubkey, const {
                'display_name': 'Funnelcake Name',
                'about': 'Funnelcake bio',
                'profile_updated': '2024-03-01T00:00:00Z', // tie
              }),
            ),
          );

          final result = await repo.fetchFreshProfile(pubkey: testPubkey);

          // Tie is not strictly newer — the cache is untouched.
          verifyNever(() => freshDao.upsertProfile(any()));
          // Resolved directly from the cache; no relay fallback.
          verifyNever(() => mockNostrClient.fetchProfile(any()));
          // The returned profile is the richer local copy, not Funnelcake's.
          expect(result, isNotNull);
          expect(result!.about, equals('Local bio'));
          expect(result.displayName, equals('Local Name'));
        });

        test(
          'keeps the local cache and falls through to relay when a found '
          'Funnelcake profile carries no timestamp (defensive #3141)',
          () async {
            // Funnelcake returns a found profile but omits profile_updated, so
            // UserProfileData.createdAt is null. With a local profile already
            // cached, newest-wins cannot be applied, so the conservative path
            // must run: do NOT overwrite the cache with the timestamp-less
            // copy, and fall through to the relay/indexer path so a newer
            // Kind 0 can still win.
            final localProfile = UserProfile(
              pubkey: testPubkey,
              displayName: 'Local Name',
              about: 'Local bio',
              rawData: const {
                'display_name': 'Local Name',
                'about': 'Local bio',
              },
              createdAt: DateTime.utc(2024),
              eventId: testEventId,
            );

            final freshDao = MockUserProfilesDao();
            when(
              () => freshDao.getProfile(any()),
            ).thenAnswer((_) async => localProfile);
            when(() => freshDao.upsertProfile(any())).thenAnswer((_) async {});

            final repo = ProfileRepository(
              nostrClient: mockNostrClient,
              userProfilesDao: freshDao,
              httpClient: mockHttpClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              profileStatsDao: mockProfileStatsDao,
            );

            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getUserProfile(testPubkey),
            ).thenAnswer(
              (_) async => UserProfileFound(
                profile: UserProfileData.fromJson(testPubkey, const {
                  'display_name': 'Funnelcake Name',
                  'about': 'Funnelcake bio',
                  // No profile_updated → createdAt stays null.
                }),
              ),
            );

            // Relays find nothing newer — the local cache is the fallback.
            when(
              () => mockNostrClient.fetchProfile(testPubkey),
            ).thenAnswer((_) async => null);

            final result = await repo.fetchFreshProfile(pubkey: testPubkey);

            // The timestamp-less Funnelcake copy must not overwrite the cache.
            verifyNever(() => freshDao.upsertProfile(any()));

            // The relay path must run so a newer Kind 0 can still win.
            verify(() => mockNostrClient.fetchProfile(testPubkey)).called(1);

            // Relays found nothing newer, so the local cache is returned.
            expect(result, isNotNull);
            expect(result!.about, equals('Local bio'));
          },
        );
      });

      group('indexer relay fallback', () {
        late MockEvent mockIndexerEvent;

        setUp(() {
          mockIndexerEvent = MockEvent();
          when(() => mockIndexerEvent.kind).thenReturn(0);
          when(() => mockIndexerEvent.pubkey).thenReturn(testPubkey);
          when(() => mockIndexerEvent.createdAt).thenReturn(1704067200);
          when(() => mockIndexerEvent.id).thenReturn('idx_$testEventId');
          when(() => mockIndexerEvent.content).thenReturn(
            jsonEncode({
              'display_name': 'Indexer User',
              'picture': 'https://example.com/indexer.png',
            }),
          );
        });

        test('falls back to indexer relays when relay misses', () async {
          when(
            () => mockNostrClient.fetchProfile(testPubkey),
          ).thenAnswer((_) async => null);
          when(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => [mockIndexerEvent]);

          final result = await profileRepository.fetchFreshProfile(
            pubkey: testPubkey,
          );

          expect(result, isNotNull);
          expect(result!.displayName, equals('Indexer User'));
          verify(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: false,
            ),
          ).called(1);
          verify(() => mockUserProfilesDao.upsertProfile(any())).called(1);
        });

        test('does not confirm missing from empty relay results', () async {
          when(
            () => mockNostrClient.fetchProfile(testPubkey),
          ).thenAnswer((_) async => null);
          when(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => <Event>[]);

          final result = await profileRepository.fetchFreshProfile(
            pubkey: testPubkey,
          );

          expect(result, isNull);
          expect(profileRepository.isConfirmedMissing(testPubkey), isFalse);
        });

        test('handles indexer relay timeout gracefully', () async {
          when(
            () => mockNostrClient.fetchProfile(testPubkey),
          ).thenAnswer((_) async => null);
          when(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenThrow(Exception('Indexer timeout'));

          final result = await profileRepository.fetchFreshProfile(
            pubkey: testPubkey,
          );

          expect(result, isNull);
          expect(profileRepository.isConfirmedMissing(testPubkey), isFalse);
        });

        test(
          'picks newest kind-0 event when indexer returns multiple events '
          'with older event first (regression: bio appears not to save)',
          () async {
            // Simulate: relay returns nothing, but indexer returns two kind-0
            // events for the same pubkey. The older event (stale, no bio) comes
            // first in the list. The fix must select the newest by createdAt.
            when(
              () => mockNostrClient.fetchProfile(testPubkey),
            ).thenAnswer((_) async => null);

            final olderEvent = MockEvent();
            when(() => olderEvent.kind).thenReturn(0);
            when(() => olderEvent.pubkey).thenReturn(testPubkey);
            when(() => olderEvent.createdAt).thenReturn(1704067200); // older
            when(() => olderEvent.id).thenReturn('old_$testEventId');
            when(() => olderEvent.content).thenReturn(
              jsonEncode({'display_name': 'Test User', 'about': ''}),
            );

            final newerEvent = MockEvent();
            when(() => newerEvent.kind).thenReturn(0);
            when(() => newerEvent.pubkey).thenReturn(testPubkey);
            when(() => newerEvent.createdAt).thenReturn(1704153600); // newer
            when(() => newerEvent.id).thenReturn('new_$testEventId');
            when(() => newerEvent.content).thenReturn(
              jsonEncode({
                'display_name': 'Test User',
                'about': 'My saved bio',
              }),
            );

            // Indexer returns older event first, then newer — relay ordering
            // is not guaranteed, so the repository must not trust list order.
            when(
              () => mockNostrClient.queryEvents(
                any(),
                tempRelays: any(named: 'tempRelays'),
                useCache: any(named: 'useCache'),
              ),
            ).thenAnswer((_) async => [olderEvent, newerEvent]);

            final result = await profileRepository.fetchFreshProfile(
              pubkey: testPubkey,
            );

            expect(result, isNotNull);
            expect(result!.about, equals('My saved bio'));
            verify(
              () => mockUserProfilesDao.upsertProfile(
                any(
                  that: isA<UserProfile>().having(
                    (p) => p.about,
                    'about',
                    equals('My saved bio'),
                  ),
                ),
              ),
            ).called(1);
          },
        );
      });

      group('parallel relay + indexer fetch', () {
        test('fires connected and indexer relays concurrently', () async {
          // Both sources miss — verify both are called
          when(
            () => mockNostrClient.fetchProfile(testPubkey),
          ).thenAnswer((_) async => null);
          when(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => <Event>[]);

          final result = await profileRepository.fetchFreshProfile(
            pubkey: testPubkey,
          );

          expect(result, isNull);
          verify(() => mockNostrClient.fetchProfile(testPubkey)).called(1);
          verify(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: false,
            ),
          ).called(1);
        });

        test('handles connected relay exception gracefully', () async {
          when(
            () => mockNostrClient.fetchProfile(testPubkey),
          ).thenThrow(Exception('WebSocket error'));
          when(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => <Event>[]);

          final result = await profileRepository.fetchFreshProfile(
            pubkey: testPubkey,
          );

          expect(result, isNull);
        });

        test('handles uncaught Error without hanging', () async {
          // Throw an Error (not Exception) so it escapes
          // _fetchFromConnectedRelays' catch; the safe() wrapper's
          // on Object clause handles it.
          when(
            () => mockNostrClient.fetchProfile(testPubkey),
          ).thenThrow(StateError('unexpected'));
          when(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => <Event>[]);

          final result = await profileRepository.fetchFreshProfile(
            pubkey: testPubkey,
          );

          expect(result, isNull);
        });

        test('returns relay result when indexer is slower', () async {
          final relayCompleter = Completer<Event?>();
          final indexerCompleter = Completer<List<Event>>();
          when(
            () => mockNostrClient.fetchProfile(testPubkey),
          ).thenAnswer((_) => relayCompleter.future);
          when(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) => indexerCompleter.future);

          final fetchFuture = profileRepository.fetchFreshProfile(
            pubkey: testPubkey,
          );
          relayCompleter.complete(mockProfileEvent);

          final result = await fetchFuture.timeout(
            const Duration(milliseconds: 50),
          );

          expect(result, isNotNull);
          expect(result!.displayName, equals('Test User'));

          indexerCompleter.complete(<Event>[]);
        });

        test('upgrades cached profile when slower indexer is newer', () async {
          final indexerCompleter = Completer<List<Event>>();
          // Connected relay returns older event (createdAt = 1704067200)
          when(
            () => mockNostrClient.fetchProfile(testPubkey),
          ).thenAnswer((_) async => mockProfileEvent);
          // Indexer returns newer event (createdAt = 1704153600)
          final indexerEvent = MockEvent();
          when(() => indexerEvent.kind).thenReturn(0);
          when(() => indexerEvent.pubkey).thenReturn(testPubkey);
          when(() => indexerEvent.createdAt).thenReturn(1704153600);
          when(() => indexerEvent.id).thenReturn('idx_$testEventId');
          when(
            () => indexerEvent.content,
          ).thenReturn(jsonEncode({'display_name': 'Indexer Name'}));
          when(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) => indexerCompleter.future);

          final fetchFuture = profileRepository.fetchFreshProfile(
            pubkey: testPubkey,
          );
          final firstResult = await fetchFuture.timeout(
            const Duration(milliseconds: 50),
          );

          expect(firstResult, isNotNull);
          expect(firstResult!.displayName, equals('Test User'));
          verify(
            () => mockUserProfilesDao.upsertProfile(
              any(
                that: isA<UserProfile>().having(
                  (profile) => profile.displayName,
                  'displayName',
                  equals('Test User'),
                ),
              ),
            ),
          ).called(1);

          indexerCompleter.complete([indexerEvent]);
          await Future<void>.delayed(Duration.zero);

          verify(
            () => mockUserProfilesDao.upsertProfile(
              any(
                that: isA<UserProfile>().having(
                  (profile) => profile.displayName,
                  'displayName',
                  equals('Indexer Name'),
                ),
              ),
            ),
          ).called(1);
        });

        test(
          'keeps cached relay profile when slower indexer is older',
          () async {
            final indexerCompleter = Completer<List<Event>>();
            when(
              () => mockNostrClient.fetchProfile(testPubkey),
            ).thenAnswer((_) async => mockProfileEvent);
            final indexerEvent = MockEvent();
            when(() => indexerEvent.kind).thenReturn(0);
            when(() => indexerEvent.pubkey).thenReturn(testPubkey);
            when(() => indexerEvent.createdAt).thenReturn(1703977200);
            when(() => indexerEvent.id).thenReturn('idx_old_$testEventId');
            when(
              () => indexerEvent.content,
            ).thenReturn(jsonEncode({'display_name': 'Old Indexer'}));
            when(
              () => mockNostrClient.queryEvents(
                any(),
                tempRelays: any(named: 'tempRelays'),
                useCache: any(named: 'useCache'),
              ),
            ).thenAnswer((_) => indexerCompleter.future);

            final fetchFuture = profileRepository.fetchFreshProfile(
              pubkey: testPubkey,
            );
            final firstResult = await fetchFuture.timeout(
              const Duration(milliseconds: 50),
            );

            expect(firstResult, isNotNull);
            expect(firstResult!.displayName, equals('Test User'));

            indexerCompleter.complete([indexerEvent]);
            await Future<void>.delayed(Duration.zero);

            verifyNever(
              () => mockUserProfilesDao.upsertProfile(
                any(
                  that: isA<UserProfile>().having(
                    (profile) => profile.displayName,
                    'displayName',
                    equals('Old Indexer'),
                  ),
                ),
              ),
            );
          },
        );

        test('picks newer relay profile over older indexer profile', () async {
          // Connected relay returns newer event (createdAt = 1704153600)
          final newerRelayEvent = MockEvent();
          when(() => newerRelayEvent.kind).thenReturn(0);
          when(() => newerRelayEvent.pubkey).thenReturn(testPubkey);
          when(() => newerRelayEvent.createdAt).thenReturn(1704153600);
          when(() => newerRelayEvent.id).thenReturn('new_$testEventId');
          when(
            () => newerRelayEvent.content,
          ).thenReturn(jsonEncode({'display_name': 'Relay Name'}));
          when(
            () => mockNostrClient.fetchProfile(testPubkey),
          ).thenAnswer((_) async => newerRelayEvent);
          // Indexer returns older event (createdAt = 1704067200)
          final indexerEvent = MockEvent();
          when(() => indexerEvent.kind).thenReturn(0);
          when(() => indexerEvent.pubkey).thenReturn(testPubkey);
          when(() => indexerEvent.createdAt).thenReturn(1704067200);
          when(() => indexerEvent.id).thenReturn('idx_$testEventId');
          when(
            () => indexerEvent.content,
          ).thenReturn(jsonEncode({'display_name': 'Old Indexer'}));
          when(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => [indexerEvent]);

          final result = await profileRepository.fetchFreshProfile(
            pubkey: testPubkey,
          );

          expect(result, isNotNull);
          expect(result!.displayName, equals('Relay Name'));
        });
      });
    });

    group('saveProfileEvent', () {
      setUp(stubRelaysServeProfileEvent);

      test('sends all provided fields to nostrClient and caches and returns '
          'user profile', () async {
        // No pre-existing profile anywhere, so the publish composes from the
        // provided fields alone and the only cache write is the published one.
        stubNoRelayProfile();
        when(() => mockProfileEvent.content).thenReturn(
          jsonEncode({
            'display_name': 'New Name',
            'about': 'New bio',
            'nip05': '_@newuser.divine.video',
            'picture': 'https://example.com/new.png',
          }),
        );

        final profile = await profileRepository.saveProfileEvent(
          displayName: 'New Name',
          about: 'New bio',
          username: 'newuser',
          picture: 'https://example.com/new.png',
        );

        expect(profile.displayName, equals('New Name'));
        expect(profile.about, equals('New bio'));
        expect(profile.nip05, equals('_@newuser.divine.video'));
        expect(profile.picture, equals('https://example.com/new.png'));

        verify(
          () => mockNostrClient.sendProfileAwaitOk(
            profileContent: {
              'display_name': 'New Name',
              'about': 'New bio',
              'nip05': '_@newuser.divine.video',
              'picture': 'https://example.com/new.png',
            },
          ),
        ).called(1);
        verify(() => mockUserProfilesDao.upsertProfile(profile)).called(1);
      });

      test('constructs nip05 identifier from username', () async {
        await profileRepository.saveProfileEvent(
          displayName: 'Test',
          username: 'alice',
        );

        verify(
          () => mockNostrClient.sendProfileAwaitOk(
            profileContent: {
              'display_name': 'Test',
              'nip05': '_@alice.divine.video',
            },
          ),
        ).called(1);
      });

      test('normalizes username to lowercase in nip05', () async {
        await profileRepository.saveProfileEvent(
          displayName: 'Test',
          username: 'Alice',
        );

        verify(
          () => mockNostrClient.sendProfileAwaitOk(
            profileContent: {
              'display_name': 'Test',
              'nip05': '_@alice.divine.video',
            },
          ),
        ).called(1);
      });

      test('uses external nip05 directly when provided', () async {
        when(() => mockProfileEvent.content).thenReturn(
          jsonEncode({'display_name': 'Test', 'nip05': 'alice@example.com'}),
        );

        await profileRepository.saveProfileEvent(
          displayName: 'Test',
          nip05: 'alice@example.com',
        );

        verify(
          () => mockNostrClient.sendProfileAwaitOk(
            profileContent: {
              'display_name': 'Test',
              'nip05': 'alice@example.com',
            },
          ),
        ).called(1);
      });

      test('external nip05 takes precedence over username', () async {
        when(() => mockProfileEvent.content).thenReturn(
          jsonEncode({'display_name': 'Test', 'nip05': 'alice@example.com'}),
        );

        await profileRepository.saveProfileEvent(
          displayName: 'Test',
          username: 'alice',
          nip05: 'alice@example.com',
        );

        verify(
          () => mockNostrClient.sendProfileAwaitOk(
            profileContent: {
              'display_name': 'Test',
              'nip05': 'alice@example.com',
            },
          ),
        ).called(1);
      });

      test(
        'omits unset about/picture/banner keys instead of writing nulls',
        () async {
          // This test is about never emitting null values, which is only
          // observable when there is no seed to preserve. Nothing is cached
          // and the relay has nothing, so the seed resolves to null.
          stubNoRelayProfile();

          await profileRepository.saveProfileEvent(displayName: 'Only Name');

          verify(
            () => mockNostrClient.sendProfileAwaitOk(
              profileContent: {'display_name': 'Only Name'},
            ),
          ).called(1);
        },
      );

      test('preserves the existing nip05 when neither username nor nip05 is '
          'provided', () async {
        await profileRepository.saveProfileEvent(displayName: 'Only Name');

        final captured =
            verify(
                  () => mockNostrClient.sendProfileAwaitOk(
                    profileContent: captureAny(named: 'profileContent'),
                  ),
                ).captured.single
                as Map<String, dynamic>;
        // Not passing a nip05 means "leave it alone", not "delete it" —
        // clearNip05 is the explicit removal path. Before the publish seed was
        // resolved from the signer key, a caller that supplied no
        // currentProfile silently dropped it.
        expect(captured['nip05'], 'test@example.com');
      });

      test('includes banner when provided', () async {
        when(() => mockProfileEvent.content).thenReturn(
          jsonEncode({'display_name': 'Test User', 'banner': '0x33ccbf'}),
        );

        await profileRepository.saveProfileEvent(
          displayName: 'Test User',
          banner: '0x33ccbf',
        );

        verify(
          () => mockNostrClient.sendProfileAwaitOk(
            profileContent: {'display_name': 'Test User', 'banner': '0x33ccbf'},
          ),
        ).called(1);
      });

      test('includes website when provided', () async {
        await profileRepository.saveProfileEvent(
          displayName: 'Test User',
          website: 'https://example.com',
        );

        final captured =
            verify(
                  () => mockNostrClient.sendProfileAwaitOk(
                    profileContent: captureAny(named: 'profileContent'),
                  ),
                ).captured.single
                as Map<String, dynamic>;
        expect(captured['website'], equals('https://example.com'));
      });

      test(
        'writes monetization links without dropping unrelated rawData',
        () async {
          final currentProfile = await createCurrentProfile({
            'display_name': 'Old Name',
            'custom_field': 'preserved',
            divineMonetizationLinksKey: [
              {
                'provider': 'venmo',
                'category': 'tip',
                'url': 'https://venmo.com/u/old',
                'enabled': true,
              },
            ],
          });

          await profileRepository.saveProfileEvent(
            displayName: 'New Name',
            currentProfile: currentProfile,
            monetizationLinks: const [
              MonetizationLink(
                provider: MonetizationLinkProvider.patreon,
                category: MonetizationLinkCategory.subscription,
                url: 'https://www.patreon.com/alice',
                enabled: true,
              ),
            ],
          );

          final captured =
              verify(
                    () => mockNostrClient.sendProfileAwaitOk(
                      profileContent: captureAny(named: 'profileContent'),
                    ),
                  ).captured.single
                  as Map<String, dynamic>;
          expect(captured['display_name'], 'New Name');
          expect(captured['custom_field'], 'preserved');
          expect(captured[divineMonetizationLinksKey], [
            {
              'provider': 'patreon',
              'category': 'subscription',
              'url': 'https://www.patreon.com/alice',
              'enabled': true,
            },
          ]);
        },
      );

      test(
        'replaces only the monetization providers it names and keeps the rest',
        () async {
          final currentProfile = await createCurrentProfile({
            'display_name': 'Old Name',
            divineMonetizationLinksKey: [
              {
                'provider': 'venmo',
                'category': 'tip',
                'url': 'https://venmo.com/u/old',
                'enabled': true,
              },
              {
                'provider': 'paypal',
                'category': 'tip',
                'url': 'https://paypal.me/kept',
                'enabled': true,
              },
            ],
          });

          await profileRepository.saveProfileEvent(
            displayName: 'Old Name',
            currentProfile: currentProfile,
            monetizationLinks: const [
              MonetizationLink(
                provider: MonetizationLinkProvider.cashApp,
                category: MonetizationLinkCategory.tip,
                url: r'https://cash.app/$alice',
                enabled: true,
              ),
            ],
            replacedMonetizationProviders: const {
              MonetizationLinkProvider.venmo,
              MonetizationLinkProvider.cashApp,
            },
          );

          final captured =
              verify(
                    () => mockNostrClient.sendProfileAwaitOk(
                      profileContent: captureAny(named: 'profileContent'),
                    ),
                  ).captured.single
                  as Map<String, dynamic>;
          expect(captured[divineMonetizationLinksKey], [
            {
              'provider': 'cash_app',
              'category': 'tip',
              'url': r'https://cash.app/$alice',
              'enabled': true,
            },
            {
              'provider': 'paypal',
              'category': 'tip',
              'url': 'https://paypal.me/kept',
              'enabled': true,
            },
          ]);
        },
      );

      test(
        'keeps the saved entries of providers it does not name as they are',
        () async {
          final disabledPaypal = {
            'provider': 'paypal',
            'category': 'tip',
            'url': 'https://paypal.me/kept',
            'enabled': false,
          };
          final unknownProvider = {
            'provider': 'ko_fi',
            'category': 'tip',
            'url': 'https://ko-fi.com/alice',
            'enabled': true,
          };
          final currentProfile = await createCurrentProfile({
            'display_name': 'Old Name',
            divineMonetizationLinksKey: [
              {
                'provider': 'venmo',
                'category': 'tip',
                'url': 'https://venmo.com/u/old',
                'enabled': true,
              },
              disabledPaypal,
              unknownProvider,
            ],
          });

          await profileRepository.saveProfileEvent(
            displayName: 'Old Name',
            currentProfile: currentProfile,
            monetizationLinks: const [
              MonetizationLink(
                provider: MonetizationLinkProvider.cashApp,
                category: MonetizationLinkCategory.tip,
                url: r'https://cash.app/$alice',
                enabled: true,
              ),
            ],
            replacedMonetizationProviders: const {
              MonetizationLinkProvider.venmo,
              MonetizationLinkProvider.cashApp,
            },
          );

          final captured =
              verify(
                    () => mockNostrClient.sendProfileAwaitOk(
                      profileContent: captureAny(named: 'profileContent'),
                    ),
                  ).captured.single
                  as Map<String, dynamic>;
          expect(captured[divineMonetizationLinksKey], [
            {
              'provider': 'cash_app',
              'category': 'tip',
              'url': r'https://cash.app/$alice',
              'enabled': true,
            },
            disabledPaypal,
            unknownProvider,
          ]);
        },
      );

      test('removes a named provider whose edited link is disabled', () async {
        final currentProfile = await createCurrentProfile({
          'display_name': 'Old Name',
          divineMonetizationLinksKey: [
            {
              'provider': 'venmo',
              'category': 'tip',
              'url': 'https://venmo.com/u/old',
              'enabled': true,
            },
          ],
        });

        await profileRepository.saveProfileEvent(
          displayName: 'Old Name',
          currentProfile: currentProfile,
          monetizationLinks: const [
            MonetizationLink(
              provider: MonetizationLinkProvider.venmo,
              category: MonetizationLinkCategory.tip,
              url: 'https://venmo.com/u/old',
              enabled: false,
            ),
          ],
          replacedMonetizationProviders: const {
            MonetizationLinkProvider.venmo,
          },
        );

        final captured =
            verify(
                  () => mockNostrClient.sendProfileAwaitOk(
                    profileContent: captureAny(named: 'profileContent'),
                  ),
                ).captured.single
                as Map<String, dynamic>;
        expect(captured.containsKey(divineMonetizationLinksKey), isFalse);
      });

      test(
        'replaces the saved entry of an edited provider the set leaves out',
        () async {
          final currentProfile = await createCurrentProfile({
            'display_name': 'Old Name',
            divineMonetizationLinksKey: [
              {
                'provider': 'paypal',
                'category': 'tip',
                'url': 'https://paypal.me/old',
                'enabled': true,
              },
            ],
          });

          await profileRepository.saveProfileEvent(
            displayName: 'Old Name',
            currentProfile: currentProfile,
            monetizationLinks: const [
              MonetizationLink(
                provider: MonetizationLinkProvider.paypal,
                category: MonetizationLinkCategory.tip,
                url: 'https://paypal.me/new',
                enabled: true,
              ),
            ],
            replacedMonetizationProviders: const {},
          );

          final captured =
              verify(
                    () => mockNostrClient.sendProfileAwaitOk(
                      profileContent: captureAny(named: 'profileContent'),
                    ),
                  ).captured.single
                  as Map<String, dynamic>;
          expect(captured[divineMonetizationLinksKey], [
            {
              'provider': 'paypal',
              'category': 'tip',
              'url': 'https://paypal.me/new',
              'enabled': true,
            },
          ]);
        },
      );

      test('removes monetization field when saved list is empty', () async {
        final currentProfile = await createCurrentProfile({
          'display_name': 'Old Name',
          divineMonetizationLinksKey: [
            {
              'provider': 'venmo',
              'category': 'tip',
              'url': 'https://venmo.com/u/old',
              'enabled': true,
            },
          ],
        });

        await profileRepository.saveProfileEvent(
          displayName: 'New Name',
          currentProfile: currentProfile,
          monetizationLinks: const [],
        );

        final captured =
            verify(
                  () => mockNostrClient.sendProfileAwaitOk(
                    profileContent: captureAny(named: 'profileContent'),
                  ),
                ).captured.single
                as Map<String, dynamic>;
        expect(captured.containsKey(divineMonetizationLinksKey), isFalse);
      });

      test('does not publish disabled monetization links', () async {
        final currentProfile = await createCurrentProfile({
          'display_name': 'Old Name',
        });

        await profileRepository.saveProfileEvent(
          displayName: 'New Name',
          currentProfile: currentProfile,
          monetizationLinks: const [
            MonetizationLink(
              provider: MonetizationLinkProvider.venmo,
              category: MonetizationLinkCategory.tip,
              url: 'https://venmo.com/u/alice',
              enabled: false,
            ),
          ],
        );

        final captured =
            verify(
                  () => mockNostrClient.sendProfileAwaitOk(
                    profileContent: captureAny(named: 'profileContent'),
                  ),
                ).captured.single
                as Map<String, dynamic>;
        expect(captured.containsKey(divineMonetizationLinksKey), isFalse);
      });

      group('allowVideoReuse', () {
        setUp(() {
          when(
            () => mockNostrClient.sendProfileAwaitOk(
              profileContent: any(named: 'profileContent'),
              requireDefaultRelay: true,
            ),
          ).thenAnswer((_) async => PublishSuccess(event: mockProfileEvent));
        });

        Map<String, dynamic> capturedContent() {
          return verify(
                () => mockNostrClient.sendProfileAwaitOk(
                  profileContent: captureAny(named: 'profileContent'),
                  requireDefaultRelay: any(named: 'requireDefaultRelay'),
                ),
              ).captured.single
              as Map<String, dynamic>;
        }

        test(
          'requires the default relay to accept a save that sets it',
          () async {
            final currentProfile = await createCurrentProfile({
              'display_name': 'Old Name',
            });

            await profileRepository.saveProfileEvent(
              displayName: 'Old Name',
              currentProfile: currentProfile,
              allowVideoReuse: true,
            );

            verify(
              () => mockNostrClient.sendProfileAwaitOk(
                profileContent: any(named: 'profileContent'),
                requireDefaultRelay: true,
              ),
            ).called(1);
          },
        );

        test(
          'fails when the default relay does not accept the block',
          () async {
            when(
              () => mockNostrClient.sendProfileAwaitOk(
                profileContent: any(named: 'profileContent'),
                requireDefaultRelay: true,
              ),
            ).thenAnswer((_) async => const PublishFailed());
            final currentProfile = await createCurrentProfile({
              'display_name': 'Old Name',
            });

            await expectLater(
              profileRepository.saveProfileEvent(
                displayName: 'Old Name',
                currentProfile: currentProfile,
                allowVideoReuse: false,
              ),
              throwsA(isA<ProfilePublishFailedException>()),
            );
          },
        );

        test(
          'does not require the default relay for a save that leaves it alone',
          () async {
            final currentProfile = await createCurrentProfile({
              'display_name': 'Old Name',
            });

            await profileRepository.saveProfileEvent(
              displayName: 'New Name',
              currentProfile: currentProfile,
            );

            verifyNever(
              () => mockNostrClient.sendProfileAwaitOk(
                profileContent: any(named: 'profileContent'),
                requireDefaultRelay: true,
              ),
            );
          },
        );

        test(
          'writes false without dropping unrelated rawData',
          () async {
            final currentProfile = await createCurrentProfile({
              'display_name': 'Old Name',
              'custom_field': 'preserved',
              'lud16': 'alice@example.com',
            });

            await profileRepository.saveProfileEvent(
              displayName: 'Old Name',
              currentProfile: currentProfile,
              allowVideoReuse: false,
            );

            final captured = capturedContent();
            expect(captured[divineAllowVideoReuseKey], isFalse);
            expect(captured['custom_field'], 'preserved');
            expect(captured['lud16'], 'alice@example.com');
          },
        );

        test('removes the key when reuse is allowed again', () async {
          final currentProfile = await createCurrentProfile({
            'display_name': 'Old Name',
            divineAllowVideoReuseKey: false,
          });

          await profileRepository.saveProfileEvent(
            displayName: 'Old Name',
            currentProfile: currentProfile,
            allowVideoReuse: true,
          );

          final captured = capturedContent();
          expect(captured.containsKey(divineAllowVideoReuseKey), isFalse);
        });

        test('preserves an existing value when omitted', () async {
          final currentProfile = await createCurrentProfile({
            'display_name': 'Old Name',
            divineAllowVideoReuseKey: false,
          });

          await profileRepository.saveProfileEvent(
            displayName: 'New Name',
            currentProfile: currentProfile,
          );

          final captured = capturedContent();
          expect(captured['display_name'], 'New Name');
          expect(captured[divineAllowVideoReuseKey], isFalse);
        });
      });

      test('removes website key when empty string is passed', () async {
        final currentProfile = await createCurrentProfile({
          'display_name': 'Old Name',
          'website': 'https://old.com',
        });

        await profileRepository.saveProfileEvent(
          displayName: 'New Name',
          website: '',
          currentProfile: currentProfile,
        );

        final captured =
            verify(
                  () => mockNostrClient.sendProfileAwaitOk(
                    profileContent: captureAny(named: 'profileContent'),
                  ),
                ).captured.single
                as Map<String, dynamic>;
        expect(captured.containsKey('website'), isFalse);
      });

      test('throws ProfilePublishFailedException when no relay confirms '
          '(rejection or timeout)', () async {
        // Isolate the failure path from the seed read, which legitimately
        // caches whatever the relay reports.
        stubNoRelayProfile();
        when(
          () => mockNostrClient.sendProfileAwaitOk(
            profileContent: any(named: 'profileContent'),
          ),
        ).thenAnswer((_) async => const PublishFailed());

        await expectLater(
          profileRepository.saveProfileEvent(displayName: 'Test'),
          throwsA(isA<ProfilePublishFailedException>()),
        );
        verifyNever(() => mockUserProfilesDao.upsertProfile(any()));
      });

      test(
        'throws NoRelaysConnectedException when no relays are connected',
        () async {
          // Isolate the failure path from the seed read, which legitimately
          // caches whatever the relay reports.
          stubNoRelayProfile();
          when(
            () => mockNostrClient.sendProfileAwaitOk(
              profileContent: any(named: 'profileContent'),
            ),
          ).thenAnswer((_) async => const PublishNoRelays());

          await expectLater(
            profileRepository.saveProfileEvent(displayName: 'Test'),
            throwsA(isA<NoRelaysConnectedException>()),
          );
          verifyNever(() => mockUserProfilesDao.upsertProfile(any()));
        },
      );

      group('with no currentProfile', () {
        test('seeds from the signing key instead of publishing a stripped '
            'Kind 0', () async {
          final rawKind0 = Event(
            testPubkey,
            0,
            [
              ['i', 'github:alice', 'proof'],
            ],
            jsonEncode({
              'display_name': 'Old Name',
              'name': 'alice',
              'lud16': 'alice@getalby.com',
              'bot': false,
              'custom_client_key': 'keep-me',
            }),
            createdAt: DateTime(2026).millisecondsSinceEpoch ~/ 1000,
          );
          stubRawRelayRead(CurrentVersionFound(rawKind0));
          // A non-empty rawTags seed takes the tags-carrying overload.
          when(
            () => mockNostrClient.sendProfileAwaitOk(
              profileContent: any(named: 'profileContent'),
              tags: any(named: 'tags'),
            ),
          ).thenAnswer((_) async => PublishSuccess(event: mockProfileEvent));

          // No currentProfile — previously this returned before any fetch and
          // published from an empty map, erasing everything below.
          await profileRepository.saveProfileEvent(displayName: 'New Name');

          final captured =
              verify(
                    () => mockNostrClient.sendProfileAwaitOk(
                      profileContent: captureAny(named: 'profileContent'),
                      tags: [
                        ['i', 'github:alice', 'proof'],
                      ],
                    ),
                  ).captured.single
                  as Map<String, dynamic>;
          expect(captured['display_name'], 'New Name');
          expect(captured['name'], 'alice');
          expect(captured['lud16'], 'alice@getalby.com');
          expect(captured['bot'], false);
          expect(captured['custom_client_key'], 'keep-me');
        });

        test(
          'does not consult the relay when the client has no signing key',
          () async {
            when(() => mockNostrClient.publicKey).thenReturn('');

            await profileRepository.saveProfileEvent(displayName: 'Only Name');

            verifyNever(
              () => mockNostrClient.readCurrentVersion(
                kind: 0,
                pubkey: any(named: 'pubkey'),
                extraRelays: any(named: 'extraRelays'),
              ),
            );
            verify(
              () => mockNostrClient.sendProfileAwaitOk(
                profileContent: {'display_name': 'Only Name'},
              ),
            ).called(1);
          },
        );

        test('a REST seed padded with empty-string placeholders does not '
            'outrank the raw Kind 0', () async {
          // Funnelcake models every metadata field as a non-nullable String, so
          // an absent Kind 0 key arrives as ''. Counting raw keys let that
          // padding win the richness comparison; counting meaningful keys does
          // not.
          final restSeed = UserProfile(
            pubkey: testPubkey,
            displayName: 'Wolf M. Iversen',
            rawData: const {
              'display_name': 'Wolf M. Iversen',
              'name': '',
              'about': '',
              'website': '',
              'lud16': '',
            },
            createdAt: DateTime(2026),
            eventId: 'rest-$testPubkey',
          );
          final rawKind0 = Event(
            testPubkey,
            0,
            const [],
            jsonEncode({
              'display_name': 'Wolf M. Iversen',
              'name': 'alice',
              'custom_client_key': 'keep-me',
            }),
            // Same second as the REST seed: funnelcake exposes the original
            // event timestamp, so the newer-than check cannot break the tie.
            createdAt: DateTime(2026).millisecondsSinceEpoch ~/ 1000,
          );
          stubRawRelayRead(CurrentVersionFound(rawKind0));

          await profileRepository.saveProfileEvent(
            displayName: 'Wolf M. Iversen',
            currentProfile: restSeed,
          );

          final captured =
              verify(
                    () => mockNostrClient.sendProfileAwaitOk(
                      profileContent: captureAny(named: 'profileContent'),
                    ),
                  ).captured.single
                  as Map<String, dynamic>;
          // Both are present only in the raw Kind 0. If the '' -padded REST
          // seed had won the comparison, both would be gone from the publish.
          expect(captured['name'], 'alice');
          expect(captured['custom_client_key'], 'keep-me');
        });
      });

      test(
        'a newer, sparser relay Kind 0 outranks a stale, richer local seed',
        () async {
          // A field removed on another client leaves the newest Kind 0 both
          // newer and sparser than our copy. Richness must not override
          // recency here, or the save re-publishes the deletion away.
          final staleLocalSeed = UserProfile(
            pubkey: testPubkey,
            displayName: 'Alice',
            name: 'alice',
            rawData: const {
              'display_name': 'Alice',
              'name': 'alice',
              'lud16': 'alice@getalby.com',
              'custom_client_key': 'deleted-elsewhere',
            },
            createdAt: DateTime(2026),
            eventId: 'cached-$testPubkey',
          );
          final newerSparserKind0 = Event(
            testPubkey,
            0,
            const [],
            jsonEncode({'display_name': 'Alice', 'name': 'alice'}),
            createdAt: DateTime(2026, 2).millisecondsSinceEpoch ~/ 1000,
          );
          stubRawRelayRead(CurrentVersionFound(newerSparserKind0));

          await profileRepository.saveProfileEvent(
            displayName: 'Alice',
            currentProfile: staleLocalSeed,
          );

          final captured =
              verify(
                    () => mockNostrClient.sendProfileAwaitOk(
                      profileContent: captureAny(named: 'profileContent'),
                    ),
                  ).captured.single
                  as Map<String, dynamic>;
          expect(captured.containsKey('lud16'), isFalse);
          expect(captured.containsKey('custom_client_key'), isFalse);
        },
      );

      group('with currentProfile', () {
        test('requires raw Kind 0 when resolving the publish seed', () async {
          final funnelcakeApiClient = MockFunnelcakeApiClient();
          final repository = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: funnelcakeApiClient,
          );
          when(() => funnelcakeApiClient.isAvailable).thenReturn(true);
          when(() => funnelcakeApiClient.getUserProfile(testPubkey)).thenAnswer(
            (_) async => UserProfileFound(
              profile: UserProfileData(
                pubkey: testPubkey,
                displayName: 'REST Name',
                createdAt: DateTime(2026, 1, 2),
              ),
            ),
          );

          final rawKind0 = Event(
            testPubkey,
            0,
            const [],
            jsonEncode({
              'display_name': 'Relay Name',
              'relay_only_field': 'preserved',
            }),
            createdAt: DateTime(2026, 1, 3).millisecondsSinceEpoch ~/ 1000,
          );
          stubRawRelayRead(CurrentVersionFound(rawKind0));

          await repository.saveProfileEvent(
            displayName: 'New Name',
            currentProfile: UserProfile(
              pubkey: testPubkey,
              displayName: 'Current Name',
              rawData: const {'display_name': 'Current Name'},
              createdAt: DateTime(2025),
              eventId: 'rest-$testPubkey',
            ),
          );

          final captured =
              verify(
                    () => mockNostrClient.sendProfileAwaitOk(
                      profileContent: captureAny(named: 'profileContent'),
                    ),
                  ).captured.single
                  as Map<String, dynamic>;
          expect(captured['display_name'], 'New Name');
          expect(captured['relay_only_field'], 'preserved');
        });

        test('preserves raw Kind 0 tags when republishing', () async {
          final rawTags = [
            ['i', 'github:alice', 'proof'],
            ['alt', 'profile metadata'],
          ];
          final currentProfile = UserProfile(
            pubkey: testPubkey,
            displayName: 'Old Name',
            rawData: const {'display_name': 'Old Name'},
            rawTags: rawTags,
            createdAt: DateTime(2026),
            eventId: 'kind0-$testPubkey',
          );
          when(
            () => mockNostrClient.sendProfileAwaitOk(
              profileContent: any(named: 'profileContent'),
              tags: any(named: 'tags'),
            ),
          ).thenAnswer((_) async => PublishSuccess(event: mockProfileEvent));

          await profileRepository.saveProfileEvent(
            displayName: 'New Name',
            currentProfile: currentProfile,
          );

          final captured =
              verify(
                    () => mockNostrClient.sendProfileAwaitOk(
                      profileContent: captureAny(named: 'profileContent'),
                      tags: rawTags,
                    ),
                  ).captured.single
                  as Map<String, dynamic>;
          expect(captured['display_name'], 'New Name');
        });

        test('preserves raw Kind 0 tags from the relay seed', () async {
          final rawTags = [
            ['i', 'github:alice', 'proof'],
            ['alt', 'profile metadata'],
          ];
          final rawKind0 = Event(
            testPubkey,
            0,
            rawTags,
            jsonEncode({
              'display_name': 'Relay Name',
              'relay_only_field': 'preserved',
            }),
            createdAt: DateTime(2026).millisecondsSinceEpoch ~/ 1000,
          );
          stubRawRelayRead(CurrentVersionFound(rawKind0));
          when(
            () => mockNostrClient.sendProfileAwaitOk(
              profileContent: any(named: 'profileContent'),
              tags: any(named: 'tags'),
            ),
          ).thenAnswer((_) async => PublishSuccess(event: mockProfileEvent));

          await profileRepository.saveProfileEvent(
            displayName: 'New Name',
            currentProfile: UserProfile(
              pubkey: testPubkey,
              displayName: 'Current Name',
              rawData: const {'display_name': 'Current Name'},
              createdAt: DateTime(2025),
              eventId: 'current-$testPubkey',
            ),
          );

          final captured =
              verify(
                    () => mockNostrClient.sendProfileAwaitOk(
                      profileContent: captureAny(named: 'profileContent'),
                      tags: rawTags,
                    ),
                  ).captured.single
                  as Map<String, dynamic>;
          expect(captured['display_name'], 'New Name');
          expect(captured['relay_only_field'], 'preserved');
        });

        test('preserves unrelated fields from currentProfile', () async {
          final currentProfile = await createCurrentProfile({
            'display_name': 'Old Name',
            'website': 'https://old.com',
            'lud16': 'user@wallet.com',
            'custom_field': 'preserved',
          });

          await profileRepository.saveProfileEvent(
            displayName: 'New Name',
            currentProfile: currentProfile,
          );

          verify(
            () => mockNostrClient.sendProfileAwaitOk(
              profileContent: {
                'display_name': 'New Name',
                'website': 'https://old.com',
                'lud16': 'user@wallet.com',
                'custom_field': 'preserved',
              },
            ),
          ).called(1);
        });

        test('new fields override existing fields', () async {
          final currentProfile = await createCurrentProfile({
            'display_name': 'Old Name',
            'nip05': 'old@example.com',
            'about': 'Old bio',
          });

          await profileRepository.saveProfileEvent(
            displayName: 'New Name',
            username: 'newuser',
            about: 'New bio',
            currentProfile: currentProfile,
          );

          verify(
            () => mockNostrClient.sendProfileAwaitOk(
              profileContent: {
                'display_name': 'New Name',
                'nip05': '_@newuser.divine.video',
                'about': 'New bio',
              },
            ),
          ).called(1);
        });

        test(
          'clears about/picture/banner when null is explicitly passed',
          () async {
            // The editor surface fills its form fields from the current
            // profile and then sends them as-is. A user clearing their bio,
            // avatar, or banner shows up here as `about: null` /
            // `picture: null` / `banner: null`. The repository must remove
            // those keys from the seed so the cleared values reach the
            // relays.
            final currentProfile = await createCurrentProfile({
              'display_name': 'Old Name',
              'about': 'Old bio',
              'picture': 'https://example.com/old.png',
              'banner': '0xff0000',
            });

            await profileRepository.saveProfileEvent(
              displayName: 'New Name',
              currentProfile: currentProfile,
            );

            verify(
              () => mockNostrClient.sendProfileAwaitOk(
                profileContent: {'display_name': 'New Name'},
              ),
            ).called(1);
          },
        );

        test(
          'preserves existing nip05 from rawData when clearNip05 is false',
          () async {
            final currentProfile = await createCurrentProfile({
              'display_name': 'Old Name',
              'nip05': 'alice@example.com',
            });

            await profileRepository.saveProfileEvent(
              displayName: 'New Name',
              currentProfile: currentProfile,
            );

            verify(
              () => mockNostrClient.sendProfileAwaitOk(
                profileContent: {
                  'display_name': 'New Name',
                  'nip05': 'alice@example.com',
                },
              ),
            ).called(1);
          },
        );

        test('removes nip05 from rawData when clearNip05 is true', () async {
          final currentProfile = await createCurrentProfile({
            'display_name': 'Old Name',
            'nip05': 'alice@example.com',
            'about': 'Bio',
          });

          await profileRepository.saveProfileEvent(
            displayName: 'New Name',
            about: 'Bio',
            clearNip05: true,
            currentProfile: currentProfile,
          );

          verify(
            () => mockNostrClient.sendProfileAwaitOk(
              profileContent: {'display_name': 'New Name', 'about': 'Bio'},
            ),
          ).called(1);
        });

        test('preserves nip05 of a profile opened from Funnelcake REST once '
            'the relays serve its Kind 0', () async {
          final funnelcakeProfile = UserProfile.fromUserProfileFound(
            UserProfileFound(
              profile: UserProfileData(
                pubkey: testPubkey,
                displayName: 'Old Name',
                nip05: '_@ike.divine.video',
                createdAt: DateTime.utc(2025),
              ),
            ),
          );
          final rawKind0 = Event(
            testPubkey,
            0,
            const [],
            jsonEncode({
              'display_name': 'Old Name',
              'nip05': '_@ike.divine.video',
            }),
            createdAt: DateTime.utc(2025).millisecondsSinceEpoch ~/ 1000,
          );
          Future<UserProfile> save() => profileRepository.saveProfileEvent(
            displayName: 'New Name',
            currentProfile: funnelcakeProfile,
          );

          // REST proves a Kind 0 exists that no relay serves yet.
          await expectLater(
            save(),
            throwsA(isA<ProfilePublishSeedUnavailableException>()),
          );
          stubRawRelayRead(CurrentVersionFound(rawKind0));
          await save();

          verify(
            () => mockNostrClient.sendProfileAwaitOk(
              profileContent: {
                'display_name': 'New Name',
                'nip05': '_@ike.divine.video',
              },
            ),
          ).called(1);
        });

        test('clearNip05 removes nip05 of a profile opened from Funnelcake '
            'REST', () async {
          final funnelcakeProfile = UserProfile.fromUserProfileFound(
            UserProfileFound(
              profile: UserProfileData(
                pubkey: testPubkey,
                displayName: 'Old Name',
                nip05: '_@ike.divine.video',
                createdAt: DateTime.utc(2025),
              ),
            ),
          );
          final rawKind0 = Event(
            testPubkey,
            0,
            const [],
            jsonEncode({
              'display_name': 'Old Name',
              'nip05': '_@ike.divine.video',
            }),
            createdAt: DateTime.utc(2025).millisecondsSinceEpoch ~/ 1000,
          );
          stubRawRelayRead(CurrentVersionFound(rawKind0));

          await profileRepository.saveProfileEvent(
            displayName: 'New Name',
            clearNip05: true,
            currentProfile: funnelcakeProfile,
          );

          verify(
            () => mockNostrClient.sendProfileAwaitOk(
              profileContent: {'display_name': 'New Name'},
            ),
          ).called(1);
        });

        test(
          'clearNip05 is a no-op when a new nip05 is also provided',
          () async {
            final currentProfile = await createCurrentProfile({
              'display_name': 'Old Name',
              'nip05': 'old@example.com',
            });

            when(() => mockProfileEvent.content).thenReturn(
              jsonEncode({
                'display_name': 'New Name',
                'nip05': 'new@example.com',
              }),
            );

            await profileRepository.saveProfileEvent(
              displayName: 'New Name',
              nip05: 'new@example.com',
              clearNip05: true,
              currentProfile: currentProfile,
            );

            verify(
              () => mockNostrClient.sendProfileAwaitOk(
                profileContent: {
                  'display_name': 'New Name',
                  'nip05': 'new@example.com',
                },
              ),
            ).called(1);
          },
        );

        test(
          'preserves arbitrary unknown fields when seeded from a '
          'relay-fetched Kind 0 (the load-bearing invariant from #4175)',
          () async {
            // Sets up the relay seed path: fetchProfile returns a Kind 0
            // event whose content carries fields the typed UserProfile
            // model does not know about (custom client keys, NIP-39 i
            // tags, bot, future NIPs). Editing display_name must publish
            // an event with all those fields preserved byte-identical.
            final freshContent = {
              'display_name': 'Old Name',
              'about': 'Existing bio',
              'picture': 'https://example.com/p.png',
              'banner': '0x000000',
              'nip05': 'alice@example.com',
              'lud16': 'alice@strike.me',
              'lud06': 'lnurl1abc',
              'website': 'https://alice.example',
              'bot': true,
              'i': ['github:alice', 'twitter:alice'],
              'weird_future_field': {'nested': 'value'},
            };
            final freshEvent = MockEvent();
            when(() => freshEvent.kind).thenReturn(0);
            when(() => freshEvent.pubkey).thenReturn(testPubkey);
            when(() => freshEvent.id).thenReturn('relay-event-id');
            when(
              () => freshEvent.createdAt,
            ).thenReturn(DateTime(2026, 2).millisecondsSinceEpoch ~/ 1000);
            when(() => freshEvent.content).thenReturn(jsonEncode(freshContent));
            stubRawRelayRead(CurrentVersionFound(freshEvent));

            // currentProfile from REST has sparse rawData — the relay seed
            // wins because it has more keys.
            final currentProfile = UserProfile(
              pubkey: testPubkey,
              displayName: 'Old Name',
              nip05: 'alice@example.com',
              rawData: const {
                'display_name': 'Old Name',
                'nip05': 'alice@example.com',
              },
              createdAt: DateTime(2026),
              eventId: 'rest-$testPubkey',
            );

            await profileRepository.saveProfileEvent(
              displayName: 'New Name',
              about: 'Existing bio',
              picture: 'https://example.com/p.png',
              banner: '0x000000',
              currentProfile: currentProfile,
            );

            final captured =
                verify(
                      () => mockNostrClient.sendProfileAwaitOk(
                        profileContent: captureAny(named: 'profileContent'),
                      ),
                    ).captured.single
                    as Map<String, dynamic>;

            // The user changed display_name only. Every other key should
            // be byte-identical with the relay seed.
            expect(captured['display_name'], equals('New Name'));
            for (final key in freshContent.keys) {
              if (key == 'display_name') continue;
              expect(
                captured[key],
                equals(freshContent[key]),
                reason: 'Field $key was modified by an unrelated edit',
              );
            }
            // No extra keys leaked in.
            expect(captured.keys.toSet(), equals(freshContent.keys.toSet()));
          },
        );

        test(
          'defers instead of republishing from currentProfile when the relay '
          'seed read fails',
          () async {
            // The relay copy can hold tags and keys currentProfile cannot, and
            // a Kind 0 replaces it whole, so nothing is sent without it.
            final currentProfile = await createCurrentProfile({
              'display_name': 'Old Name',
              'lud16': 'alice@strike.me',
              'website': 'https://alice.example',
            });
            when(
              () => mockNostrClient.readCurrentVersion(
                kind: 0,
                pubkey: any(named: 'pubkey'),
                extraRelays: any(named: 'extraRelays'),
              ),
            ).thenThrow(Exception('relay down'));

            await expectLater(
              profileRepository.saveProfileEvent(
                displayName: 'New Name',
                currentProfile: currentProfile,
              ),
              throwsA(isA<ProfilePublishFailedException>()),
            );
            verifyNever(
              () => mockNostrClient.sendProfileAwaitOk(
                profileContent: any(named: 'profileContent'),
                tags: any(named: 'tags'),
              ),
            );
          },
        );
      });
    });

    group('searchUsers', () {
      test('returns empty list for empty query', () async {
        // Act
        final result = await profileRepository.searchUsers(query: '');

        // Assert
        expect(result, isEmpty);
        verifyNever(
          () => mockNostrClient.queryUsers(any(), limit: any(named: 'limit')),
        );
      });

      test('returns empty list for whitespace-only query', () async {
        // Act
        final result = await profileRepository.searchUsers(query: '   ');

        // Assert
        expect(result, isEmpty);
        verifyNever(
          () => mockNostrClient.queryUsers(any(), limit: any(named: 'limit')),
        );
      });

      test('returns profiles from NostrClient', () async {
        // Arrange
        when(
          () => mockNostrClient.queryUsers('test', limit: 200),
        ).thenAnswer((_) async => [mockProfileEvent]);

        // Act
        final result = await profileRepository.searchUsers(query: 'test');

        // Assert
        expect(result, hasLength(1));
        expect(result.first.pubkey, equals(testPubkey));
        expect(result.first.displayName, equals('Test User'));
        verify(() => mockNostrClient.queryUsers('test', limit: 200)).called(1);
      });

      test('uses custom limit when provided', () async {
        // Arrange
        when(
          () => mockNostrClient.queryUsers('test', limit: 10),
        ).thenAnswer((_) async => [mockProfileEvent]);

        // Act
        final result = await profileRepository.searchUsers(
          query: 'test',
          limit: 10,
        );

        // Assert
        expect(result, hasLength(1));
        verify(() => mockNostrClient.queryUsers('test', limit: 10)).called(1);
      });

      test('excludes pubkeys hidden by the block filter', () async {
        final blockedPubkey = 'e' * 64;
        final blockedEvent = MockEvent();
        when(() => blockedEvent.kind).thenReturn(0);
        when(() => blockedEvent.pubkey).thenReturn(blockedPubkey);
        when(() => blockedEvent.createdAt).thenReturn(1704067200);
        when(() => blockedEvent.id).thenReturn('f' * 64);
        when(
          () => blockedEvent.content,
        ).thenReturn(jsonEncode({'name': 'Blocked User'}));

        when(
          () => mockNostrClient.queryUsers('test', limit: 200),
        ).thenAnswer((_) async => [mockProfileEvent, blockedEvent]);

        final filteringRepository = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          blockFilter: (pubkey) => pubkey == blockedPubkey,
        );

        final result = await filteringRepository.searchUsers(query: 'test');

        expect(result, hasLength(1));
        expect(result.first.pubkey, equals(testPubkey));
      });

      test('returns empty list when NostrClient returns empty list', () async {
        // Arrange
        when(
          () => mockNostrClient.queryUsers('unknown', limit: 200),
        ).thenAnswer((_) async => []);

        // Act
        final result = await profileRepository.searchUsers(query: 'unknown');

        // Assert
        expect(result, isEmpty);
      });

      test(
        'returns multiple profiles when NostrClient returns multiple events',
        () async {
          // Arrange
          final mockProfileEvent1 = MockEvent();
          final mockProfileEvent2 = MockEvent();
          const testPubkey1 =
              'a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2'
              'c3d4e5f6a1b2c3d4e5f6a1b2';
          const testPubkey2 =
              'b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2'
              'c3d4e5f6a1b2c3d4e5f6a1b2c3';
          const testEventId1 =
              'f1e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2'
              'd3c4b5a6f1e2d3c4b5a6f1e2';
          const testEventId2 =
              'e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2'
              'd3c4b5a6f1e2d3c4b5a6f1e2d3';

          when(() => mockProfileEvent1.kind).thenReturn(0);
          when(() => mockProfileEvent1.pubkey).thenReturn(testPubkey1);
          when(() => mockProfileEvent1.createdAt).thenReturn(1704067200);
          when(() => mockProfileEvent1.id).thenReturn(testEventId1);
          when(() => mockProfileEvent1.content).thenReturn(
            jsonEncode({
              'display_name': 'Alice Wonder',
              'about': 'A test user',
            }),
          );

          when(() => mockProfileEvent2.kind).thenReturn(0);
          when(() => mockProfileEvent2.pubkey).thenReturn(testPubkey2);
          when(() => mockProfileEvent2.createdAt).thenReturn(1704067300);
          when(() => mockProfileEvent2.id).thenReturn(testEventId2);
          when(() => mockProfileEvent2.content).thenReturn(
            jsonEncode({
              'display_name': 'Alice Smith',
              'about': 'Another user',
            }),
          );

          when(
            () => mockNostrClient.queryUsers('alice', limit: 200),
          ).thenAnswer((_) async => [mockProfileEvent1, mockProfileEvent2]);

          // Act
          final result = await profileRepository.searchUsers(query: 'alice');

          // Assert
          expect(result, hasLength(2));
          expect(result[0].displayName, equals('Alice Wonder'));
          expect(result[1].displayName, equals('Alice Smith'));
        },
      );

      test('enriches profiles missing picture from local cache', () async {
        // Arrange - search result has no picture
        final mockSearchEvent = MockEvent();
        const searchPubkey =
            'a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2'
            'c3d4e5f6a1b2c3d4e5f6a1b2';
        const searchEventId =
            'f1e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2'
            'd3c4b5a6f1e2d3c4b5a6f1e2';

        when(() => mockSearchEvent.kind).thenReturn(0);
        when(() => mockSearchEvent.pubkey).thenReturn(searchPubkey);
        when(() => mockSearchEvent.createdAt).thenReturn(1704067200);
        when(() => mockSearchEvent.id).thenReturn(searchEventId);
        when(
          () => mockSearchEvent.content,
        ).thenReturn(jsonEncode({'display_name': 'Alice'}));

        when(
          () => mockNostrClient.queryUsers('alice', limit: 200),
        ).thenAnswer((_) async => [mockSearchEvent]);

        // Cache has a profile with a picture
        when(() => mockUserProfilesDao.getProfile(searchPubkey)).thenAnswer(
          (_) async => UserProfile(
            pubkey: searchPubkey,
            displayName: 'Alice Cached',
            picture: 'https://example.com/alice.png',
            rawData: const {},
            createdAt: DateTime(2026),
            eventId: searchEventId,
          ),
        );

        // Act
        final result = await profileRepository.searchUsers(query: 'alice');

        // Assert - picture enriched from cache
        expect(result, hasLength(1));
        expect(result.first.displayName, equals('Alice'));
        expect(result.first.picture, equals('https://example.com/alice.png'));
      });

      test('does not overwrite existing picture with cached version', () async {
        // Arrange - search result already has a picture
        final mockSearchEvent = MockEvent();
        const searchPubkey =
            'a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2'
            'c3d4e5f6a1b2c3d4e5f6a1b2';
        const searchEventId =
            'f1e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2'
            'd3c4b5a6f1e2d3c4b5a6f1e2';

        when(() => mockSearchEvent.kind).thenReturn(0);
        when(() => mockSearchEvent.pubkey).thenReturn(searchPubkey);
        when(() => mockSearchEvent.createdAt).thenReturn(1704067200);
        when(() => mockSearchEvent.id).thenReturn(searchEventId);
        when(() => mockSearchEvent.content).thenReturn(
          jsonEncode({
            'display_name': 'Alice',
            'picture': 'https://example.com/fresh.png',
            'about': 'Fresh bio',
            'banner': 'https://example.com/fresh-banner.png',
          }),
        );

        when(
          () => mockNostrClient.queryUsers('alice', limit: 200),
        ).thenAnswer((_) async => [mockSearchEvent]);

        // Cache has a different (stale) picture
        when(() => mockUserProfilesDao.getProfile(searchPubkey)).thenAnswer(
          (_) async => UserProfile(
            pubkey: searchPubkey,
            picture: 'https://example.com/stale.png',
            about: 'Stale bio',
            banner: 'https://example.com/stale-banner.png',
            rawData: const {},
            createdAt: DateTime(2026),
            eventId: searchEventId,
          ),
        );

        // Act
        final result = await profileRepository.searchUsers(query: 'alice');

        // Assert - search result picture preserved, not overwritten
        expect(result, hasLength(1));
        expect(result.first.picture, equals('https://example.com/fresh.png'));
        expect(result.first.about, equals('Fresh bio'));
        expect(
          result.first.banner,
          equals('https://example.com/fresh-banner.png'),
        );
      });

      test('enriches missing and empty fields from cache', () async {
        // Arrange - search result has minimal data
        final mockSearchEvent = MockEvent();
        const searchPubkey =
            'a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2'
            'c3d4e5f6a1b2c3d4e5f6a1b2';
        const searchEventId =
            'f1e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2'
            'd3c4b5a6f1e2d3c4b5a6f1e2';

        when(() => mockSearchEvent.kind).thenReturn(0);
        when(() => mockSearchEvent.pubkey).thenReturn(searchPubkey);
        when(() => mockSearchEvent.createdAt).thenReturn(1704067200);
        when(() => mockSearchEvent.id).thenReturn(searchEventId);
        when(
          () => mockSearchEvent.content,
        ).thenReturn(
          jsonEncode({
            'display_name': 'Alice',
            'about': '',
            'picture': '',
          }),
        );

        when(
          () => mockNostrClient.queryUsers('alice', limit: 200),
        ).thenAnswer((_) async => [mockSearchEvent]);

        // Cache has complete profile
        when(() => mockUserProfilesDao.getProfile(searchPubkey)).thenAnswer(
          (_) async => UserProfile(
            pubkey: searchPubkey,
            displayName: 'Alice Cached',
            about: 'Bio from cache',
            picture: 'https://example.com/alice.png',
            nip05: 'alice@example.com',
            rawData: const {},
            createdAt: DateTime(2026),
            eventId: searchEventId,
          ),
        );

        // Act
        final result = await profileRepository.searchUsers(query: 'alice');

        // Empty search fields must not hide a richer cached profile.
        expect(result, hasLength(1));
        expect(result.first.displayName, equals('Alice'));
        expect(result.first.about, equals('Bio from cache'));
        expect(result.first.picture, equals('https://example.com/alice.png'));
        expect(result.first.nip05, equals('alice@example.com'));
      });

      test('uses profileSearchFilter when provided', () async {
        // Arrange
        final mockProfileEvent1 = MockEvent();
        final mockProfileEvent2 = MockEvent();
        const testPubkey1 =
            'a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2'
            'c3d4e5f6a1b2c3d4e5f6a1b2';
        const testPubkey2 =
            'b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2'
            'c3d4e5f6a1b2c3d4e5f6a1b2c3';
        const testEventId1 =
            'f1e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2'
            'd3c4b5a6f1e2d3c4b5a6f1e2';
        const testEventId2 =
            'e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2'
            'd3c4b5a6f1e2d3c4b5a6f1e2d3';

        when(() => mockProfileEvent1.kind).thenReturn(0);
        when(() => mockProfileEvent1.pubkey).thenReturn(testPubkey1);
        when(() => mockProfileEvent1.createdAt).thenReturn(1704067200);
        when(() => mockProfileEvent1.id).thenReturn(testEventId1);
        when(() => mockProfileEvent1.content).thenReturn(
          jsonEncode({'display_name': 'Bob Smith', 'about': 'First user'}),
        );

        when(() => mockProfileEvent2.kind).thenReturn(0);
        when(() => mockProfileEvent2.pubkey).thenReturn(testPubkey2);
        when(() => mockProfileEvent2.createdAt).thenReturn(1704067300);
        when(() => mockProfileEvent2.id).thenReturn(testEventId2);
        when(() => mockProfileEvent2.content).thenReturn(
          jsonEncode({'display_name': 'Alice Jones', 'about': 'Second user'}),
        );

        when(
          () => mockNostrClient.queryUsers('test', limit: 200),
        ).thenAnswer((_) async => [mockProfileEvent1, mockProfileEvent2]);

        // Track filter invocations
        var filterCalled = false;
        String? receivedQuery;
        List<UserProfile>? receivedProfiles;

        // Create repository with custom search filter that reverses the list
        final repoWithFilter = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          profileSearchFilter: (query, profiles) {
            filterCalled = true;
            receivedQuery = query;
            receivedProfiles = profiles;
            // Return reversed list to prove custom filter was used
            return profiles.reversed.toList();
          },
        );

        // Act
        final result = await repoWithFilter.searchUsers(query: 'test');

        // Assert
        expect(filterCalled, isTrue);
        expect(receivedQuery, equals('test'));
        expect(receivedProfiles, hasLength(2));
        // Verify the custom filter's reversal was applied
        expect(result, hasLength(2));
        expect(result[0].displayName, equals('Alice Jones'));
        expect(result[1].displayName, equals('Bob Smith'));
      });
    });

    group('searchUsersLocally', () {
      test('returns empty list when query is blank', () async {
        final result = await profileRepository.searchUsersLocally(query: '   ');

        expect(result, isEmpty);
        verifyNever(() => mockUserProfilesDao.getAllProfiles());
      });

      test('filters cached profiles and applies limit', () async {
        final cachedProfiles = [
          UserProfile(
            pubkey: testPubkey,
            displayName: 'Alice Example',
            rawData: const {},
            createdAt: DateTime(2026),
            eventId: testEventId,
          ),
          UserProfile(
            pubkey: otherPubkey,
            about: 'Talks about ALPHA builds',
            rawData: const {},
            createdAt: DateTime(2026),
            eventId: 'z' * 64,
          ),
          UserProfile(
            pubkey: 'c' * 64,
            displayName: 'Charlie',
            about: 'No match here',
            rawData: const {},
            createdAt: DateTime(2026),
            eventId: 'd' * 64,
          ),
        ];
        when(
          () => mockUserProfilesDao.getAllProfiles(),
        ).thenAnswer((_) async => cachedProfiles);

        final result = await profileRepository.searchUsersLocally(
          query: '  al  ',
          limit: 1,
        );

        expect(result, hasLength(1));
        expect(result.first.displayName, equals('Alice Example'));
        verify(() => mockUserProfilesDao.getAllProfiles()).called(1);
      });

      test('uses custom profileSearchFilter when provided', () async {
        final cachedProfiles = [
          UserProfile(
            pubkey: testPubkey,
            displayName: 'Alice Example',
            rawData: const {},
            createdAt: DateTime(2026),
            eventId: testEventId,
          ),
          UserProfile(
            pubkey: otherPubkey,
            displayName: 'Bob Example',
            rawData: const {},
            createdAt: DateTime(2026),
            eventId: 'e' * 64,
          ),
        ];
        when(
          () => mockUserProfilesDao.getAllProfiles(),
        ).thenAnswer((_) async => cachedProfiles);

        var filterCalled = false;
        final repoWithFilter = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          profileSearchFilter: (query, profiles) {
            filterCalled = true;
            expect(query, equals('alice'));
            expect(profiles, same(cachedProfiles));
            return [profiles.last];
          },
        );

        final result = await repoWithFilter.searchUsersLocally(query: 'alice');

        expect(filterCalled, isTrue);
        expect(result, hasLength(1));
        expect(result.first.displayName, equals('Bob Example'));
      });

      test('countUsersLocally returns number of cached matches', () async {
        final cachedProfiles = [
          UserProfile(
            pubkey: testPubkey,
            displayName: 'Alice Example',
            rawData: const {},
            createdAt: DateTime(2026),
            eventId: testEventId,
          ),
          UserProfile(
            pubkey: otherPubkey,
            about: 'Alice in bio only',
            rawData: const {},
            createdAt: DateTime(2026),
            eventId: 'f' * 64,
          ),
        ];
        when(
          () => mockUserProfilesDao.getAllProfiles(),
        ).thenAnswer((_) async => cachedProfiles);

        final count = await profileRepository.countUsersLocally(query: 'alice');

        expect(count, equals(2));
      });
    });

    group('searchUsers with FunnelcakeApiClient', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
      });

      test(
        'searchUsersFromApi excludes pubkeys hidden by the block filter',
        () async {
          final blockedPubkey = 'e' * 64;
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.searchProfiles(
              query: any(named: 'query'),
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
              sortBy: any(named: 'sortBy'),
              hasVideos: any(named: 'hasVideos'),
            ),
          ).thenAnswer(
            (_) async => [
              ProfileSearchResult(
                pubkey: blockedPubkey,
                displayName: 'Blocked User',
                createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
              ),
              ProfileSearchResult(
                pubkey: 'd' * 64,
                displayName: 'Visible User',
                createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
              ),
            ],
          );

          final filteringRepository = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            blockFilter: (pubkey) => pubkey == blockedPubkey,
          );

          final result = await filteringRepository.searchUsersFromApi(
            query: 'user',
          );

          expect(result, hasLength(1));
          expect(result.first.displayName, 'Visible User');
        },
      );

      test(
        'searchUsersFromApi uses Funnelcake only with server sorting',
        () async {
          // Arrange
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.searchProfiles(
              query: 'ga',
              limit: 10,
              offset: any(named: 'offset'),
              sortBy: 'followers',
              hasVideos: any(named: 'hasVideos'),
            ),
          ).thenAnswer(
            (_) async => [
              ProfileSearchResult(
                pubkey: 'd' * 64,
                displayName: 'GaryVee',
                picture: 'https://example.com/garyvee.jpg',
                createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
              ),
            ],
          );

          final repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          // Act
          final result = await repoWithFunnelcake.searchUsersFromApi(
            query: 'ga',
            limit: 10,
            sortBy: 'followers',
          );

          // Assert
          expect(result, hasLength(1));
          expect(result.first.displayName, 'GaryVee');
          expect(result.first.picture, 'https://example.com/garyvee.jpg');
          verify(
            () => mockFunnelcakeClient.searchProfiles(
              query: 'ga',
              limit: 10,
              offset: any(named: 'offset'),
              sortBy: 'followers',
              hasVideos: any(named: 'hasVideos'),
            ),
          ).called(1);
          verifyNever(
            () => mockNostrClient.queryUsers(any(), limit: any(named: 'limit')),
          );
        },
      );

      test(
        'searchUsersFromApi returns empty results when Funnelcake fails',
        () async {
          // Arrange
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.searchProfiles(
              query: 'ga',
              limit: 10,
              offset: any(named: 'offset'),
              sortBy: 'followers',
              hasVideos: any(named: 'hasVideos'),
            ),
          ).thenThrow(Exception('REST API error'));

          final repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          // Act
          final result = await repoWithFunnelcake.searchUsersFromApi(
            query: 'ga',
            limit: 10,
            sortBy: 'followers',
          );

          // Assert
          expect(result, isEmpty);
          verify(
            () => mockFunnelcakeClient.searchProfiles(
              query: 'ga',
              limit: 10,
              offset: any(named: 'offset'),
              sortBy: 'followers',
              hasVideos: any(named: 'hasVideos'),
            ),
          ).called(1);
          verifyNever(
            () => mockNostrClient.queryUsers(any(), limit: any(named: 'limit')),
          );
        },
      );

      test(
        'searchUsersFromApi returns empty when cache enrichment throws',
        () async {
          // Arrange: the REST call succeeds, then the cache lookup fails.
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.searchProfiles(
              query: 'ga',
              limit: 10,
              offset: any(named: 'offset'),
              sortBy: any(named: 'sortBy'),
              hasVideos: any(named: 'hasVideos'),
            ),
          ).thenAnswer(
            (_) async => [
              ProfileSearchResult(
                pubkey: 'd' * 64,
                displayName: 'GaryVee',
                createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
              ),
            ],
          );
          final throwingDao = MockUserProfilesDao();
          when(
            () => throwingDao.getProfile(any()),
          ).thenThrow(Exception('cache read failed'));

          final repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: throwingDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          // Act & Assert: the enrichment failure is absorbed by the same
          // fallback that covers a failed REST call, per this method's
          // documented contract. Without the `await` on _enrichFromCache the
          // future escapes the `on Exception` and this call throws instead.
          await expectLater(
            repoWithFunnelcake.searchUsersFromApi(query: 'ga', limit: 10),
            completion(isEmpty),
          );
        },
      );

      test(
        'uses Funnelcake first then WebSocket when both available',
        () async {
          // Arrange
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.searchProfiles(
              query: 'alice',
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
              sortBy: any(named: 'sortBy'),
              hasVideos: any(named: 'hasVideos'),
            ),
          ).thenAnswer(
            (_) async => [
              ProfileSearchResult(
                pubkey: 'a' * 64,
                displayName: 'Alice REST',
                createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
              ),
            ],
          );

          final mockWsEvent = MockEvent();
          when(() => mockWsEvent.kind).thenReturn(0);
          when(() => mockWsEvent.pubkey).thenReturn('b' * 64);
          when(() => mockWsEvent.createdAt).thenReturn(1704067200);
          when(() => mockWsEvent.id).thenReturn('c' * 64);
          when(
            () => mockWsEvent.content,
          ).thenReturn(jsonEncode({'display_name': 'Alice WS'}));

          when(
            () => mockNostrClient.queryUsers('alice', limit: 200),
          ).thenAnswer((_) async => [mockWsEvent]);

          final repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          // Act
          final result = await repoWithFunnelcake.searchUsers(query: 'alice');

          // Assert - both results merged
          expect(result, hasLength(2));
          expect(result.any((p) => p.displayName == 'Alice REST'), isTrue);
          expect(result.any((p) => p.displayName == 'Alice WS'), isTrue);

          verify(
            () => mockFunnelcakeClient.searchProfiles(
              query: 'alice',
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
              sortBy: any(named: 'sortBy'),
              hasVideos: any(named: 'hasVideos'),
            ),
          ).called(1);
          verify(
            () => mockNostrClient.queryUsers('alice', limit: 200),
          ).called(1);
        },
      );

      test('skips Funnelcake when not available', () async {
        // Arrange
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

        // Use 'test' as query so it matches 'Test User' display name
        when(
          () => mockNostrClient.queryUsers('test', limit: 200),
        ).thenAnswer((_) async => [mockProfileEvent]);

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        // Act
        final result = await repoWithFunnelcake.searchUsers(query: 'test');

        // Assert
        expect(result, hasLength(1));
        expect(result.first.displayName, equals('Test User'));

        verifyNever(
          () => mockFunnelcakeClient.searchProfiles(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sortBy: any(named: 'sortBy'),
            hasVideos: any(named: 'hasVideos'),
          ),
        );
        verify(() => mockNostrClient.queryUsers('test', limit: 200)).called(1);
      });

      test('continues to WebSocket when Funnelcake fails', () async {
        // Arrange
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.searchProfiles(
            query: 'test',
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sortBy: any(named: 'sortBy'),
            hasVideos: any(named: 'hasVideos'),
          ),
        ).thenThrow(Exception('REST API error'));

        // Use 'test' as query so it matches 'Test User' display name
        when(
          () => mockNostrClient.queryUsers('test', limit: 200),
        ).thenAnswer((_) async => [mockProfileEvent]);

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        // Act
        final result = await repoWithFunnelcake.searchUsers(query: 'test');

        // Assert - falls back to WebSocket results
        expect(result, hasLength(1));
        expect(result.first.displayName, equals('Test User'));
      });

      test('deduplicates results by pubkey (REST takes priority)', () async {
        // Arrange
        final samePubkey = 'd' * 64;

        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.searchProfiles(
            query: 'alice',
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sortBy: any(named: 'sortBy'),
            hasVideos: any(named: 'hasVideos'),
          ),
        ).thenAnswer(
          (_) async => [
            ProfileSearchResult(
              pubkey: samePubkey,
              displayName: 'Alice REST',
              createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
            ),
          ],
        );

        final mockWsEvent = MockEvent();
        when(() => mockWsEvent.kind).thenReturn(0);
        when(() => mockWsEvent.pubkey).thenReturn(samePubkey);
        when(() => mockWsEvent.createdAt).thenReturn(1704067200);
        when(() => mockWsEvent.id).thenReturn('e' * 64);
        when(
          () => mockWsEvent.content,
        ).thenReturn(jsonEncode({'display_name': 'Alice WS'}));

        when(
          () => mockNostrClient.queryUsers('alice', limit: 200),
        ).thenAnswer((_) async => [mockWsEvent]);

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        // Act
        final result = await repoWithFunnelcake.searchUsers(query: 'alice');

        // Assert - only one result, REST version preserved
        expect(result, hasLength(1));
        expect(result.first.displayName, equals('Alice REST'));
      });

      test('skips WebSocket on paginated request (offset > 0)', () async {
        // Arrange
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.searchProfiles(
            query: 'alice',
            limit: any(named: 'limit'),
            offset: 50,
            sortBy: 'followers',
            hasVideos: true,
          ),
        ).thenAnswer(
          (_) async => [
            ProfileSearchResult(
              pubkey: 'a' * 64,
              displayName: 'Alice Page 2',
              createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
            ),
          ],
        );

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        // Act
        final result = await repoWithFunnelcake.searchUsers(
          query: 'alice',
          offset: 50,
          sortBy: 'followers',
          hasVideos: true,
        );

        // Assert
        expect(result, hasLength(1));
        expect(result.first.displayName, equals('Alice Page 2'));

        // WebSocket should NOT have been called for offset > 0
        verifyNever(
          () => mockNostrClient.queryUsers(any(), limit: any(named: 'limit')),
        );
      });

      test('skips client-side filter when sortBy is set', () async {
        // Arrange
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.searchProfiles(
            query: 'alice',
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sortBy: 'followers',
            hasVideos: any(named: 'hasVideos'),
          ),
        ).thenAnswer(
          (_) async => [
            ProfileSearchResult(
              pubkey: 'a' * 64,
              displayName: 'Alice REST',
              createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
            ),
          ],
        );

        when(
          () => mockNostrClient.queryUsers('alice', limit: 200),
        ).thenAnswer((_) async => []);

        var filterCalled = false;
        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
          profileSearchFilter: (query, profiles) {
            filterCalled = true;
            return profiles;
          },
        );

        // Act
        await repoWithFunnelcake.searchUsers(
          query: 'alice',
          sortBy: 'followers',
        );

        // Assert - filter should NOT be called when sortBy is set
        expect(filterCalled, isFalse);
      });

      test(
        'preserves Phase 1 REST results when Phase 2 WebSocket throws',
        () async {
          // Arrange
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.searchProfiles(
              query: 'alice',
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
              sortBy: any(named: 'sortBy'),
              hasVideos: any(named: 'hasVideos'),
            ),
          ).thenAnswer(
            (_) async => [
              ProfileSearchResult(
                pubkey: 'a' * 64,
                displayName: 'Alice REST',
                createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
              ),
            ],
          );

          // Phase 2 WebSocket throws
          when(
            () => mockNostrClient.queryUsers('alice', limit: 200),
          ).thenThrow(StateError('WebSocket connection failed'));

          final repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          // Act
          final result = await repoWithFunnelcake.searchUsers(query: 'alice');

          // Assert - Phase 1 results preserved despite Phase 2 failure
          expect(result, hasLength(1));
          expect(result.first.displayName, equals('Alice REST'));
        },
      );

      test('returns empty list when both phases fail', () async {
        // Arrange
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.searchProfiles(
            query: 'alice',
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sortBy: any(named: 'sortBy'),
            hasVideos: any(named: 'hasVideos'),
          ),
        ).thenThrow(Exception('REST API error'));

        when(
          () => mockNostrClient.queryUsers('alice', limit: 200),
        ).thenThrow(Exception('WebSocket error'));

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        // Act
        final result = await repoWithFunnelcake.searchUsers(query: 'alice');

        // Assert - empty list, no crash
        expect(result, isEmpty);
      });
    });

    group('server-sort fallback ranking', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;
      late ProfileRepository repoWithFunnelcake;

      const pk18Videos =
          'a18b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b18';
      const pk4Videos =
          'a04b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b04';
      const pk1Video =
          'a01b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b01';
      const pkCachedVine =
          'a99b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b99';

      List<ProfileSearchResult> resultsInServerOrder({int followerCount = 0}) =>
          [
            ProfileSearchResult(
              pubkey: pk1Video,
              displayName: 'Lauren One',
              createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
              followerCount: followerCount,
              videoCount: 1,
            ),
            ProfileSearchResult(
              pubkey: pk18Videos,
              displayName: 'Lauren Eighteen',
              createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
              followerCount: followerCount,
              videoCount: 18,
            ),
            ProfileSearchResult(
              pubkey: pk4Videos,
              displayName: 'Lauren Four',
              createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
              followerCount: followerCount,
              videoCount: 4,
            ),
          ];

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );
        when(
          () => mockUserProfilesDao.getAllProfiles(),
        ).thenAnswer((_) async => []);
        when(
          () => mockNostrClient.queryUsers(
            any(),
            limit: any(named: 'limit'),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer((_) async => []);
        // Nobody holds the names these tests search for.
        when(
          () => mockHttpClient.get(any()),
        ).thenAnswer((_) async => Response('{"names":{}}', 200));
      });

      void stubRestResults(List<ProfileSearchResult> results) {
        when(
          () => mockFunnelcakeClient.searchProfiles(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sortBy: any(named: 'sortBy'),
            hasVideos: any(named: 'hasVideos'),
          ),
        ).thenAnswer((_) async => results);
      }

      ProfileSearchResult restProfile(
        String pubkey,
        String name, {
        int followerCount = 0,
      }) => ProfileSearchResult(
        pubkey: pubkey,
        name: name,
        createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
        followerCount: followerCount,
        videoCount: 0,
      );

      test('a relevance search keeps the server order', () async {
        // The cache lists pk18Videos first; the server ranks it second.
        when(() => mockUserProfilesDao.getAllProfiles()).thenAnswer(
          (_) async => [
            UserProfile(
              pubkey: pk18Videos,
              name: 'lauren',
              createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
              eventId: 'kind0-$pk18Videos',
              rawData: const {},
            ),
          ],
        );
        stubRestResults([
          restProfile(pk1Video, 'lauren'),
          restProfile(pk18Videos, 'lauren', followerCount: 10000),
        ]);

        final result = await repoWithFunnelcake
            .searchUsersProgressive(
              query: 'lauren',
              sortBy: profileSearchSortRelevance,
            )
            .last;

        expect(result.profiles.map((p) => p.pubkey), [pk1Video, pk18Videos]);
      });

      test(
        'a relevance search yields the server order when the server answers '
        'with profiles the cache already listed',
        () async {
          UserProfile cached(String pubkey) => UserProfile(
            pubkey: pubkey,
            name: 'lauren',
            createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
            eventId: 'kind0-$pubkey',
            rawData: const {},
          );
          when(
            () => mockUserProfilesDao.getAllProfiles(),
          ).thenAnswer((_) async => [cached(pk18Videos), cached(pk1Video)]);
          stubRestResults([
            restProfile(pk1Video, 'lauren'),
            restProfile(pk18Videos, 'lauren'),
          ]);

          final snapshots = await repoWithFunnelcake
              .searchUsersProgressive(
                query: 'lauren',
                sortBy: profileSearchSortRelevance,
              )
              .toList();

          final answered = snapshots.where(
            (s) =>
                !s.isComplete &&
                s.sources[SearchSource.funnelcakeApi] is SearchSourceSuccess,
          );
          expect(answered, isNotEmpty);
          expect(answered.first.profiles.map((p) => p.pubkey), [
            pk1Video,
            pk18Videos,
          ]);
        },
      );

      test(
        'a relevance search without a REST page orders the cache and NIP-50 '
        'matches by relevance',
        () async {
          when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer(
            (_) async => const BulkProfilesResponse(profiles: {}),
          );
          when(() => mockUserProfilesDao.getAllProfiles()).thenAnswer(
            (_) async => [
              UserProfile(
                pubkey: pkCachedVine,
                name: 'laurence',
                createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
                eventId: 'kind0-$pkCachedVine',
                rawData: const {},
              ),
            ],
          );
          when(() => mockProfileEvent.content).thenReturn(
            jsonEncode({'display_name': 'lauren'}),
          );
          when(
            () => mockNostrClient.queryUsers(
              any(),
              limit: any(named: 'limit'),
              timeout: any(named: 'timeout'),
            ),
          ).thenAnswer((_) async => [mockProfileEvent]);
          when(
            () => mockFunnelcakeClient.searchProfiles(
              query: any(named: 'query'),
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
              sortBy: any(named: 'sortBy'),
              hasVideos: any(named: 'hasVideos'),
            ),
          ).thenThrow(Exception('search unavailable'));

          final result = await repoWithFunnelcake
              .searchUsersProgressive(
                query: 'lauren',
                sortBy: profileSearchSortRelevance,
              )
              .last;

          expect(result.profiles.map((p) => p.pubkey), [
            testPubkey,
            pkCachedVine,
          ]);
        },
      );

      test(
        'a relevance search keeps a prefix match the server listed first '
        'ahead of an exact match',
        () async {
          stubRestResults([
            restProfile(pk18Videos, 'laurence', followerCount: 10000),
            restProfile(pk1Video, 'lauren'),
          ]);

          final result = await repoWithFunnelcake
              .searchUsersProgressive(
                query: 'lauren',
                sortBy: profileSearchSortRelevance,
              )
              .last;

          expect(result.profiles.map((p) => p.pubkey), [pk18Videos, pk1Video]);
        },
      );

      test(
        'a relevance search moves followed profiles up, but not past an exact '
        'match',
        () async {
          stubRestResults([
            restProfile(pk1Video, 'laurence'),
            restProfile(pk4Videos, 'lauren b'),
            restProfile(pk18Videos, 'lauren'),
            restProfile(pkCachedVine, 'laurent'),
          ]);

          final result = await repoWithFunnelcake
              .searchUsersProgressive(
                query: 'lauren',
                sortBy: profileSearchSortRelevance,
                boostPubkeys: {pk4Videos, pkCachedVine},
              )
              .last;

          expect(result.profiles.map((p) => p.pubkey), [
            pk4Videos,
            pk1Video,
            pk18Videos,
            pkCachedVine,
          ]);
        },
      );

      test(
        'a relevance search moves a followed exact match ahead of the run '
        'before it, but not past another exact match',
        () async {
          stubRestResults([
            restProfile(pk4Videos, 'laurence'),
            restProfile(pk1Video, 'lauren'),
            restProfile(pkCachedVine, 'lauren b'),
            restProfile(pk18Videos, 'lauren'),
          ]);

          final result = await repoWithFunnelcake
              .searchUsersProgressive(
                query: 'lauren',
                sortBy: profileSearchSortRelevance,
                boostPubkeys: {pk18Videos},
              )
              .last;

          expect(result.profiles.map((p) => p.pubkey), [
            pk4Videos,
            pk1Video,
            pk18Videos,
            pkCachedVine,
          ]);
        },
      );

      test(
        'a relevance search for an @-handle keeps profiles named as the bare '
        'username',
        () async {
          stubRestResults([
            restProfile(pk1Video, 'lauren', followerCount: 500),
            ProfileSearchResult(
              pubkey: pk4Videos,
              name: 'someone',
              nip05: '_@lauren.divine.video',
              createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
            ),
          ]);

          final result = await repoWithFunnelcake
              .searchUsersProgressive(
                query: '@lauren',
                sortBy: profileSearchSortRelevance,
              )
              .last;

          expect(result.profiles.map((p) => p.pubkey), [pk1Video, pk4Videos]);
        },
      );

      test(
        'a relevance search keeps a followed partial match below a root '
        'NIP-05 that names the query',
        () async {
          stubRestResults([
            ProfileSearchResult(
              pubkey: pk1Video,
              name: 'someone',
              nip05: '_@lauren.divine.video',
              createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
            ),
            restProfile(pk4Videos, 'lauren b'),
          ]);

          final result = await repoWithFunnelcake
              .searchUsersProgressive(
                query: 'lauren',
                sortBy: profileSearchSortRelevance,
                boostPubkeys: {pk4Videos},
              )
              .last;

          expect(result.profiles.map((p) => p.pubkey), [pk1Video, pk4Videos]);
        },
      );

      test('searchUsersProgressive ranks by video count when a followers sort '
          'is a no-op', () async {
        stubRestResults(resultsInServerOrder());

        final emissions = await repoWithFunnelcake
            .searchUsersProgressive(query: 'lauren', sortBy: 'followers')
            .toList();

        final pubkeys = emissions.last.profiles.map((p) => p.pubkey).toList();
        expect(pubkeys, [pk18Videos, pk4Videos, pk1Video]);
      });

      test(
        'searchUsersProgressive puts an exact name ahead of popularity',
        () async {
          stubRestResults([
            ProfileSearchResult(
              pubkey: pk18Videos,
              displayName: 'Alice Archive',
              createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
              followerCount: 10000,
              videoCount: 18,
            ),
            ProfileSearchResult(
              pubkey: pk1Video,
              name: 'alice',
              displayName: 'Exact Account',
              createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
              followerCount: 1,
              videoCount: 1,
            ),
          ]);

          final result = await repoWithFunnelcake
              .searchUsersProgressive(query: 'alice', sortBy: 'followers')
              .last;

          expect(result.profiles.first.pubkey, pk1Video);
        },
      );

      test(
        'searchUsersProgressive keeps an exact match ahead of followed '
        'partial matches',
        () async {
          ProfileSearchResult followed(String pubkey, String name) =>
              ProfileSearchResult(
                pubkey: pubkey,
                name: name,
                createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
                followerCount: 500,
                videoCount: 5,
              );
          stubRestResults([
            followed(pk18Videos, 'alice_b'),
            followed(pk4Videos, 'alice_c'),
            followed(pkCachedVine, 'alice_d'),
            ProfileSearchResult(
              pubkey: pk1Video,
              name: 'alice',
              createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
              followerCount: 1,
              videoCount: 1,
            ),
          ]);

          final result = await repoWithFunnelcake
              .searchUsersProgressive(
                query: 'alice',
                sortBy: 'followers',
                boostPubkeys: {pk18Videos, pk4Videos, pkCachedVine},
              )
              .last;

          expect(result.profiles.map((profile) => profile.pubkey), [
            pk1Video,
            pk18Videos,
            pk4Videos,
            pkCachedVine,
          ]);
        },
      );

      test(
        'searchUsersProgressive puts the account whose npub was pasted first',
        () async {
          const pkPasted =
              'b01b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b'
              '2c3d4e5f6a1b2c3d4e5f6a1b';
          stubRestResults([
            ProfileSearchResult(
              pubkey: pk18Videos,
              displayName: 'Popular Account',
              createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
              followerCount: 10000,
              videoCount: 18,
            ),
            ProfileSearchResult(
              pubkey: pkPasted,
              displayName: 'Pasted Account',
              createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
              followerCount: 1,
              videoCount: 1,
            ),
          ]);

          final result = await repoWithFunnelcake
              .searchUsersProgressive(
                query: Nip19.encodePubKey(pkPasted).toUpperCase(),
                sortBy: 'followers',
              )
              .last;

          expect(result.profiles.first.pubkey, pkPasted);
        },
      );

      for (final serverRevision in [
        DateTime(2025),
        DateTime(2026),
        DateTime(2027),
        null,
      ]) {
        test(
          'progressive search uses actual profile revision $serverRevision',
          () async {
            final cached = UserProfile(
              pubkey: pkCachedVine,
              displayName: 'Sam From Contacts',
              createdAt: DateTime(2026),
              eventId: 'a' * 64,
              rawData: const {},
            );
            when(
              () => mockUserProfilesDao.getAllProfiles(),
            ).thenAnswer((_) async => [cached]);
            stubRestResults([
              ProfileSearchResult(
                pubkey: pkCachedVine,
                displayName: 'Renamed Account',
                createdAt: serverRevision,
              ),
            ]);
            final result = await repoWithFunnelcake
                .searchUsersProgressive(query: 'sam', sortBy: 'followers')
                .last;
            if (serverRevision != null &&
                serverRevision.isBefore(cached.createdAt)) {
              expect(result.profiles.single.displayName, 'Sam From Contacts');
            } else {
              expect(result.profiles, isEmpty);
            }
          },
        );
      }

      test(
        'progressive search keeps server follower and video counts on a newer '
        'cached revision',
        () async {
          final cached = UserProfile(
            pubkey: pkCachedVine,
            displayName: 'Sam From Contacts',
            createdAt: DateTime(2026),
            eventId: 'a' * 64,
            rawData: const {},
          );
          when(
            () => mockUserProfilesDao.getAllProfiles(),
          ).thenAnswer((_) async => [cached]);
          stubRestResults([
            ProfileSearchResult(
              pubkey: pk1Video,
              displayName: 'Sam Newcomer',
              createdAt: DateTime(2026),
              followerCount: 10,
              videoCount: 1,
            ),
            ProfileSearchResult(
              pubkey: pkCachedVine,
              displayName: 'Sam Old Name',
              createdAt: DateTime(2025),
              followerCount: 500,
              videoCount: 40,
            ),
          ]);

          final result = await repoWithFunnelcake
              .searchUsersProgressive(query: 'sam', sortBy: 'followers')
              .last;

          final kept = result.profiles.first;
          expect(kept.pubkey, pkCachedVine);
          expect(kept.displayName, 'Sam From Contacts');
          expect(kept.restFollowerCount, 500);
          expect(kept.restVideoCount, 40);
        },
      );

      test(
        'progressive search preserves cleared server media fields',
        () async {
          final cached = UserProfile(
            pubkey: pkCachedVine,
            name: 'sam',
            picture: 'https://example.com/old-avatar.jpg',
            banner: 'https://example.com/old-banner.jpg',
            createdAt: DateTime(2025),
            eventId: 'a' * 64,
            rawData: const {},
          );
          when(
            () => mockUserProfilesDao.getAllProfiles(),
          ).thenAnswer((_) async => [cached]);
          when(
            () => mockUserProfilesDao.getProfile(pkCachedVine),
          ).thenAnswer((_) async => cached);
          stubRestResults([
            ProfileSearchResult(
              pubkey: pkCachedVine,
              name: 'sam',
              createdAt: DateTime(2026),
            ),
          ]);
          final result = await repoWithFunnelcake
              .searchUsersProgressive(query: 'sam', sortBy: 'followers')
              .last;
          expect(result.profiles.single.picture, isNull);
          expect(result.profiles.single.banner, isNull);
        },
      );

      for (final eventId in [
        '',
        'rest-$pkCachedVine',
        'rest-bulk-$pkCachedVine',
        'classic-viner-seed-$pkCachedVine',
        'invalid',
        'z' * 64,
      ]) {
        test(
          'progressive search ignores noncanonical cached event ID ($eventId)',
          () async {
            final cached = UserProfile(
              pubkey: pkCachedVine,
              displayName: 'Sam From Contacts',
              createdAt: DateTime(2027),
              eventId: eventId,
              rawData: const {},
            );
            when(
              () => mockUserProfilesDao.getAllProfiles(),
            ).thenAnswer((_) async => [cached]);
            stubRestResults([
              ProfileSearchResult(
                pubkey: pkCachedVine,
                displayName: 'Renamed Account',
                createdAt: DateTime(2026),
              ),
            ]);
            final result = await repoWithFunnelcake
                .searchUsersProgressive(query: 'sam', sortBy: 'followers')
                .last;
            expect(result.profiles, isEmpty);
          },
        );
      }

      for (final clearedName in <String?>[null, '']) {
        test(
          'progressive search does not restore cleared server names '
          '($clearedName) from cache',
          () async {
            final cached = UserProfile(
              pubkey: pkCachedVine,
              name: 'sam',
              displayName: 'Sam From Contacts',
              createdAt: DateTime(2025),
              eventId: 'a' * 64,
              rawData: const {},
            );
            when(
              () => mockUserProfilesDao.getAllProfiles(),
            ).thenAnswer((_) async => [cached]);
            when(
              () => mockUserProfilesDao.getProfile(pkCachedVine),
            ).thenAnswer((_) async => cached);
            stubRestResults([
              ProfileSearchResult(
                pubkey: pkCachedVine,
                name: clearedName,
                displayName: clearedName,
                nip05: clearedName,
                createdAt: DateTime(2026),
              ),
            ]);
            final result = await repoWithFunnelcake
                .searchUsersProgressive(query: 'sam', sortBy: 'followers')
                .last;
            expect(result.profiles, isEmpty);
          },
        );
      }

      test('progressive search keeps identity matches and drops bio-only '
          'server hits', () async {
        stubRestResults([
          ProfileSearchResult(
            pubkey: pk18Videos,
            displayName: 'Unrelated Account',
            about: 'A friend of Sam',
            createdAt: DateTime(2026),
            followerCount: 1000,
          ),
          ProfileSearchResult(
            pubkey: pk1Video,
            displayName: 'Sam Newcomer',
            createdAt: DateTime(2026),
            followerCount: 1,
          ),
        ]);

        final emissions = await repoWithFunnelcake
            .searchUsersProgressive(query: 'sam', sortBy: 'followers')
            .toList();

        for (final emission in emissions) {
          expect(emission.profiles.map((p) => p.pubkey), [pk1Video]);
        }
      });

      test(
        'reports REST pagination independently of merged profile count',
        () async {
          stubRestResults(resultsInServerOrder());
          when(() => mockUserProfilesDao.getAllProfiles()).thenAnswer(
            (_) async => [
              UserProfile(
                pubkey: pkCachedVine,
                displayName: 'Lauren Cached',
                createdAt: DateTime(2026),
                eventId: 'cached',
                rawData: const {},
              ),
            ],
          );

          final result = await repoWithFunnelcake
              .searchUsersProgressive(
                query: 'lauren',
                limit: 3,
                offset: 10,
                sortBy: 'followers',
              )
              .last;

          expect(result.nextRestOffset, 13);
          expect(result.restHasMore, isTrue);
        },
      );

      test('searchUsersProgressive breaks a real follower-count tie by '
          'video count', () async {
        stubRestResults(resultsInServerOrder(followerCount: 100));

        final emissions = await repoWithFunnelcake
            .searchUsersProgressive(query: 'lauren', sortBy: 'followers')
            .toList();

        final pubkeys = emissions.last.profiles.map((p) => p.pubkey).toList();
        expect(pubkeys, [pk18Videos, pk4Videos, pk1Video]);
      });

      test('searchUsers ranks mixed follower-signal pages without leaving the '
          'zero-follower remainder in server order', () async {
        stubRestResults([
          ProfileSearchResult(
            pubkey: pk1Video,
            displayName: 'Lauren One',
            createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
            followerCount: 0,
            videoCount: 1,
          ),
          ProfileSearchResult(
            pubkey: pk4Videos,
            displayName: 'Lauren Four',
            createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
            followerCount: 25,
            videoCount: 4,
          ),
          ProfileSearchResult(
            pubkey: pk18Videos,
            displayName: 'Lauren Eighteen',
            createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
            followerCount: 0,
            videoCount: 18,
          ),
        ]);

        final result = await repoWithFunnelcake.searchUsers(
          query: 'lauren',
          sortBy: 'followers',
        );

        expect(result.map((p) => p.pubkey).toList(), [
          pk4Videos,
          pk18Videos,
          pk1Video,
        ]);
      });

      test(
        'searchUsers ranks by video count when a followers sort is a no-op',
        () async {
          stubRestResults(resultsInServerOrder());

          final result = await repoWithFunnelcake.searchUsers(
            query: 'lauren',
            sortBy: 'followers',
          );

          expect(result.map((p) => p.pubkey).toList(), [
            pk18Videos,
            pk4Videos,
            pk1Video,
          ]);
        },
      );

      test('searchUsersFromApi ranks by video count when a followers sort is a '
          'no-op', () async {
        stubRestResults(resultsInServerOrder());

        final result = await repoWithFunnelcake.searchUsersFromApi(
          query: 'lauren',
          sortBy: 'followers',
        );

        expect(result.map((p) => p.pubkey).toList(), [
          pk18Videos,
          pk4Videos,
          pk1Video,
        ]);
      });
    });

    group('isExactSearchMatch', () {
      final pubkey = 'c' * 64;
      final profile = UserProfile(
        pubkey: pubkey,
        name: 'alice',
        nip05: 'ally@example.com',
        createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
        eventId: 'event-$pubkey',
        rawData: const {},
      );

      test('matches a name regardless of case and surrounding space', () {
        expect(
          ProfileRepository.isExactSearchMatch(profile, '  Alice '),
          isTrue,
        );
      });

      test('matches the NIP-05 name and a pasted npub', () {
        expect(ProfileRepository.isExactSearchMatch(profile, 'ally'), isTrue);
        expect(
          ProfileRepository.isExactSearchMatch(
            profile,
            Nip19.encodePubKey(pubkey),
          ),
          isTrue,
        );
      });

      test('does not match a prefix', () {
        expect(ProfileRepository.isExactSearchMatch(profile, 'ali'), isFalse);
      });

      test('matches a Divine username form as the bare username', () {
        for (final query in [
          '@alice',
          'alice@divine.video',
          'Alice.divine.video',
        ]) {
          expect(
            ProfileRepository.isExactSearchMatch(profile, query),
            isTrue,
            reason: query,
          );
        }
      });

      test('matches the name a root NIP-05 stands for', () {
        final rootClaim = profile.copyWith(
          name: 'someone',
          nip05: '_@alice.divine.video',
        );

        expect(
          ProfileRepository.isExactSearchMatch(rootClaim, 'alice'),
          isTrue,
        );
        expect(ProfileRepository.isExactSearchMatch(rootClaim, '_'), isFalse);
      });
    });

    group('searchUsersProgressive username owner', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;
      late ProfileRepository repository;

      final ownerPubkey = 'f' * 64;
      final impostorPubkey = 'e' * 64;
      final ownerResult = ProfileSearchResult(
        pubkey: ownerPubkey,
        name: 'AC555',
        displayName: 'AC555',
        nip05: '_@alice.divine.video',
        createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
        followerCount: 315,
        videoCount: 136,
      );
      final impostorResult = ProfileSearchResult(
        pubkey: impostorPubkey,
        name: 'alice',
        displayName: 'Alice',
        nip05: '_@alice.divine.video',
        createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
        followerCount: 0,
        videoCount: 21,
      );
      final directoryUri = Uri.parse(
        '$_testNameServer/.well-known/nostr.json?name=alice',
      );

      void stubDirectory(Object? body, {int statusCode = 200}) {
        when(
          () => mockHttpClient.get(directoryUri),
        ).thenAnswer((_) async => Response(jsonEncode(body), statusCode));
      }

      void stubOwnerHoldsAlice() => stubDirectory({
        'names': {'alice': ownerPubkey},
      });

      Future<List<ProfileSearchResult>> discoverySearch() =>
          mockFunnelcakeClient.searchProfiles(
            query: 'alice.divine.video',
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sortBy: any(named: 'sortBy'),
            hasVideos: any(named: 'hasVideos'),
          );

      void stubDiscovery(List<ProfileSearchResult> results) {
        when(discoverySearch).thenAnswer((_) async => results);
      }

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.searchProfiles(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sortBy: any(named: 'sortBy'),
            hasVideos: any(named: 'hasVideos'),
          ),
        ).thenAnswer((_) async => [impostorResult]);
        when(
          () => mockUserProfilesDao.getAllProfiles(),
        ).thenAnswer((_) async => []);
        when(
          () => mockNostrClient.queryUsers(
            any(),
            limit: any(named: 'limit'),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer((_) async => []);
        repository = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
          nameServerBaseUrl: _testNameServer,
        );
      });

      test('pins the owner that people search lists for its handle', () async {
        stubOwnerHoldsAlice();
        stubDiscovery([impostorResult, ownerResult]);

        final emissions = await repository
            .searchUsersProgressive(query: 'alice', sortBy: 'followers')
            .toList();

        expect(emissions, isNotEmpty);
        for (final emission in emissions) {
          expect(emission.usernameOwnerPubkey, ownerPubkey);
          expect(emission.profiles.map((p) => p.pubkey), [
            ownerPubkey,
            impostorPubkey,
          ]);
        }
        expect(emissions.last.profiles.first.restFollowerCount, 315);
      });

      test(
        'keeps the fields the server cleared on a discovered owner',
        () async {
          stubOwnerHoldsAlice();
          when(() => mockUserProfilesDao.getProfile(ownerPubkey)).thenAnswer(
            (_) async => UserProfile(
              pubkey: ownerPubkey,
              name: 'AC555',
              picture: 'https://example.com/old-avatar.jpg',
              createdAt: DateTime(2025),
              eventId: 'a' * 64,
              rawData: const {},
            ),
          );
          stubDiscovery([
            ProfileSearchResult(
              pubkey: ownerPubkey,
              name: 'AC555',
              nip05: '_@alice.divine.video',
              createdAt: DateTime(2026),
            ),
          ]);

          final result = await repository
              .searchUsersProgressive(query: 'alice', sortBy: 'followers')
              .last;

          expect(result.profiles.first.pubkey, ownerPubkey);
          expect(result.profiles.first.picture, isNull);
        },
      );

      UserProfile localOwner(DateTime revision) => UserProfile(
        pubkey: ownerPubkey,
        displayName: 'Alice Chan',
        picture: 'https://example.com/old-avatar.jpg',
        createdAt: revision,
        eventId: 'a' * 64,
        rawData: const {},
      );

      test('replaces an older local copy of the owner', () async {
        stubOwnerHoldsAlice();
        when(
          () => mockUserProfilesDao.getAllProfiles(),
        ).thenAnswer((_) async => [localOwner(DateTime(2025))]);
        stubDiscovery([
          ProfileSearchResult(
            pubkey: ownerPubkey,
            name: 'AC555',
            displayName: 'AC555',
            nip05: '_@alice.divine.video',
            createdAt: DateTime(2026),
          ),
        ]);

        final result = await repository
            .searchUsersProgressive(query: 'alice', sortBy: 'followers')
            .last;

        final owner = result.profiles.first;
        expect(owner.pubkey, ownerPubkey);
        expect(owner.displayName, 'AC555');
        expect(owner.picture, isNull);
      });

      test(
        'keeps a newer local copy of the owner with server counts',
        () async {
          stubOwnerHoldsAlice();
          when(
            () => mockUserProfilesDao.getAllProfiles(),
          ).thenAnswer((_) async => [localOwner(DateTime(2027))]);
          stubDiscovery([
            ProfileSearchResult(
              pubkey: ownerPubkey,
              name: 'AC555',
              displayName: 'AC555',
              nip05: '_@alice.divine.video',
              createdAt: DateTime(2026),
              followerCount: 315,
              videoCount: 136,
            ),
          ]);

          final result = await repository
              .searchUsersProgressive(query: 'alice', sortBy: 'followers')
              .last;

          final owner = result.profiles.first;
          expect(owner.pubkey, ownerPubkey);
          expect(owner.displayName, 'Alice Chan');
          expect(owner.restFollowerCount, 315);
          expect(owner.restVideoCount, 136);
        },
      );

      test(
        'takes the owner from the REST page without searching again',
        () async {
          stubOwnerHoldsAlice();
          when(
            () => mockFunnelcakeClient.searchProfiles(
              query: 'alice',
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
              sortBy: any(named: 'sortBy'),
              hasVideos: any(named: 'hasVideos'),
            ),
          ).thenAnswer((_) async => [impostorResult, ownerResult]);

          final result = await repository
              .searchUsersProgressive(query: 'alice', sortBy: 'followers')
              .last;

          expect(result.usernameOwnerPubkey, ownerPubkey);
          expect(result.profiles.first.pubkey, ownerPubkey);
          verifyNever(discoverySearch);
        },
      );

      test('does not pin an owner that people search hides', () async {
        stubOwnerHoldsAlice();
        stubDiscovery([impostorResult]);

        final result = await repository
            .searchUsersProgressive(query: 'alice', sortBy: 'followers')
            .last;

        expect(result.usernameOwnerPubkey, isNull);
        expect(result.profiles.map((p) => p.pubkey), [impostorPubkey]);
        verify(discoverySearch).called(1);
      });

      test('pins the owner when its visible identity does not match', () async {
        stubOwnerHoldsAlice();
        stubDiscovery([
          ProfileSearchResult(
            pubkey: ownerPubkey,
            name: 'AC555',
            nip05: 'ac@elsewhere.example',
            createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
          ),
        ]);

        final result = await repository
            .searchUsersProgressive(query: 'alice', sortBy: 'followers')
            .last;

        expect(result.profiles.first.pubkey, ownerPubkey);
      });

      test('pins the owner without a server sort', () async {
        stubOwnerHoldsAlice();
        stubDiscovery([ownerResult]);

        final result = await repository
            .searchUsersProgressive(query: 'alice')
            .last;

        expect(result.profiles.map((p) => p.pubkey), [
          ownerPubkey,
          impostorPubkey,
        ]);
      });

      test('drops a blocked owner', () async {
        stubOwnerHoldsAlice();
        stubDiscovery([ownerResult]);
        final blockingRepository = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
          nameServerBaseUrl: _testNameServer,
          blockFilter: (pubkey) => pubkey == ownerPubkey,
        );

        final result = await blockingRepository
            .searchUsersProgressive(query: 'alice', sortBy: 'followers')
            .last;

        expect(result.profiles.map((p) => p.pubkey), [impostorPubkey]);
      });

      test('yields the pin when REST adds nothing new', () async {
        stubOwnerHoldsAlice();
        when(() => mockUserProfilesDao.getAllProfiles()).thenAnswer(
          (_) async => [
            UserProfile(
              pubkey: ownerPubkey,
              displayName: 'Alice Chan',
              createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
              eventId: 'a' * 64,
              rawData: const {},
            ),
          ],
        );
        when(
          () => mockFunnelcakeClient.searchProfiles(
            query: 'alice',
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sortBy: any(named: 'sortBy'),
            hasVideos: any(named: 'hasVideos'),
          ),
        ).thenAnswer((_) async => [ownerResult]);

        final emissions = await repository
            .searchUsersProgressive(query: 'alice', sortBy: 'followers')
            .toList();

        expect(
          emissions.where(
            (e) => !e.isComplete && e.usernameOwnerPubkey == ownerPubkey,
          ),
          hasLength(1),
        );
      });

      for (final (description, query) in [
        ('an @-handle', '@alice'),
        ('a Divine address', 'alice@divine.video'),
        ('a Divine root NIP-05', '_@alice.divine.video'),
        ('a Divine subdomain', 'Alice.divine.video'),
      ]) {
        test('reads the username from $description', () async {
          stubOwnerHoldsAlice();
          stubDiscovery([ownerResult]);

          final result = await repository
              .searchUsersProgressive(query: query, sortBy: 'followers')
              .last;

          expect(result.usernameOwnerPubkey, ownerPubkey);
          verify(() => mockHttpClient.get(directoryUri)).called(1);
        });
      }

      for (final (description, query) in [
        ('a phrase', 'alice chan'),
        ('another domain', 'alice@example.com'),
        ('a complete npub', Nip19.encodePubKey(ownerPubkey)),
      ]) {
        test('does not ask the name server about $description', () async {
          await repository
              .searchUsersProgressive(query: query, sortBy: 'followers')
              .toList();

          verifyNever(() => mockHttpClient.get(any()));
        });
      }

      test('does not ask the name server for a later page', () async {
        await repository
            .searchUsersProgressive(
              query: 'alice',
              offset: 50,
              sortBy: 'followers',
            )
            .toList();

        verifyNever(() => mockHttpClient.get(any()));
      });

      test('does not ask the name server for a video-only search', () async {
        await repository
            .searchUsersProgressive(
              query: 'alice',
              sortBy: 'followers',
              hasVideos: true,
            )
            .toList();

        verifyNever(() => mockHttpClient.get(any()));
      });

      test(
        'does not ask the name server when people search is unavailable',
        () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

          await repository
              .searchUsersProgressive(query: 'alice', sortBy: 'followers')
              .toList();

          verifyNever(() => mockHttpClient.get(any()));
        },
      );

      for (final (description, body, statusCode) in [
        ('a free name', {'names': <String, Object>{}}, 200),
        (
          'a malformed owner key',
          {
            'names': {'alice': 'xyz'},
          },
          200,
        ),
        ('a body without names', {'error': 'nope'}, 200),
        ('a non-object body', <Object>[], 200),
        (
          'a server error',
          {
            'names': {'alice': 'f' * 64},
          },
          500,
        ),
      ]) {
        test('searches without an owner for $description', () async {
          stubDirectory(body, statusCode: statusCode);
          stubDiscovery([ownerResult]);

          final result = await repository
              .searchUsersProgressive(query: 'alice', sortBy: 'followers')
              .last;

          expect(result.usernameOwnerPubkey, isNull);
          expect(result.profiles.map((p) => p.pubkey), [impostorPubkey]);
          verifyNever(discoverySearch);
        });
      }

      test('searches without an owner when the name server fails', () async {
        when(
          () => mockHttpClient.get(directoryUri),
        ).thenThrow(ClientException('offline'));

        final result = await repository
            .searchUsersProgressive(query: 'alice', sortBy: 'followers')
            .last;

        expect(result.usernameOwnerPubkey, isNull);
        expect(result.profiles.map((p) => p.pubkey), [impostorPubkey]);
      });

      test(
        'searches without an owner when the discovery check fails',
        () async {
          stubOwnerHoldsAlice();
          when(discoverySearch).thenThrow(const FunnelcakeException('down'));

          final result = await repository
              .searchUsersProgressive(query: 'alice', sortBy: 'followers')
              .last;

          expect(result.usernameOwnerPubkey, isNull);
          expect(result.profiles.map((p) => p.pubkey), [impostorPubkey]);
        },
      );

      test('stops waiting for a name server that does not answer', () {
        fakeAsync((async) {
          when(
            () => mockHttpClient.get(directoryUri),
          ).thenAnswer((_) => Completer<Response>().future);
          List<ProgressiveSearchResult>? emissions;
          unawaited(
            repository
                .searchUsersProgressive(query: 'alice', sortBy: 'followers')
                .toList()
                .then((value) => emissions = value),
          );

          async.elapse(const Duration(seconds: 2));
          expect(emissions, isNull);
          async.elapse(const Duration(seconds: 1));

          expect(emissions, isNotNull);
          expect(emissions!.last.usernameOwnerPubkey, isNull);
          expect(emissions!.last.profiles.map((p) => p.pubkey), [
            impostorPubkey,
          ]);
        });
      });

      test('stops when cancelled while the name server answers', () async {
        final directory = Completer<Response>();
        when(
          () => mockHttpClient.get(directoryUri),
        ).thenAnswer((_) => directory.future);
        stubDiscovery([ownerResult]);
        final token = SearchCancellationToken('owner-lookup');
        final emissions = repository
            .searchUsersProgressive(
              query: 'alice',
              sortBy: 'followers',
              cancellationToken: token,
            )
            .toList();
        await pumpEventQueue();

        token.cancel();
        directory.complete(
          Response(
            jsonEncode({
              'names': {'alice': ownerPubkey},
            }),
            200,
          ),
        );

        expect(await emissions, isEmpty);
        verifyNever(discoverySearch);
      });

      test('stops when cancelled during the discovery check', () async {
        stubOwnerHoldsAlice();
        final discovery = Completer<List<ProfileSearchResult>>();
        when(discoverySearch).thenAnswer((_) => discovery.future);
        final token = SearchCancellationToken('owner-discovery');
        final emissions = repository
            .searchUsersProgressive(
              query: 'alice',
              sortBy: 'followers',
              cancellationToken: token,
            )
            .toList();
        await pumpEventQueue();

        token.cancel();
        discovery.complete([ownerResult]);

        expect(await emissions, isEmpty);
      });
    });

    group('searchUsersProgressive', () {
      test('logs privacy-safe terminal source diagnostics', () async {
        await LogCaptureService().clearAllLogs();
        const privateName = 'Private Search Identity';
        const privatePicture = 'https://identity.example/avatar.jpg';
        final cachedProfile = UserProfile(
          pubkey: testPubkey,
          displayName: privateName,
          picture: privatePicture,
          rawData: const {
            'display_name': privateName,
            'picture': privatePicture,
          },
          createdAt: DateTime(2026),
          eventId: testEventId,
        );
        when(
          () => mockUserProfilesDao.getAllProfiles(),
        ).thenAnswer((_) async => [cachedProfile]);
        when(
          () => mockNostrClient.queryUsers(
            privateName,
            limit: 200,
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer((_) async => []);

        await profileRepository
            .searchUsersProgressive(query: privateName)
            .toList();

        final messages = LogCaptureService()
            .getRecentLogs()
            .map((entry) => entry.message)
            .toList();
        final summary = messages.singleWhere(
          (message) => message.startsWith('Search summary:'),
        );
        expect(summary, contains('total=1'));
        expect(summary, contains('local=success(count=1,latencyMs='));
        expect(summary, contains('api=skipped'));
        expect(summary, contains('relay=success(count=0,latencyMs='));
        expect(messages.join('\n'), isNot(contains(privateName)));
        expect(messages.join('\n'), isNot(contains(privatePicture)));
      });

      test('returns empty stream for empty query', () async {
        final results = await profileRepository
            .searchUsersProgressive(query: '')
            .toList();

        expect(results, isEmpty);
      });

      test('returns empty stream for whitespace-only query', () async {
        final results = await profileRepository
            .searchUsersProgressive(query: '   ')
            .toList();

        expect(results, isEmpty);
      });

      test(
        'applies search and block filters once to bounded local candidates',
        () async {
          final included = UserProfile(
            pubkey: testPubkey,
            displayName: 'Included',
            rawData: const {},
            createdAt: DateTime(2026),
            eventId: testEventId,
          );
          final blocked = UserProfile(
            pubkey: otherPubkey,
            displayName: 'Blocked',
            rawData: const {},
            createdAt: DateTime(2026),
            eventId: 'e' * 64,
          );
          final repository = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            localProfileSearch: (query, limit) async {
              expect(query, 'test');
              expect(limit, 200);
              return [included, blocked];
            },
            profileSearchFilter: (_, profiles) => profiles,
            blockFilter: (pubkey) => pubkey == otherPubkey,
          );

          final emissions = await repository
              .searchUsersProgressive(query: 'test')
              .toList();

          expect(emissions.first.profiles, [included]);
        },
      );

      test(
        'decodes a full npub query to hex for the bounded local search',
        () async {
          final npub = Nip19.encodePubKey(testPubkey);
          String? receivedTerm;
          final repository = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            localProfileSearch: (query, limit) async {
              receivedTerm = query;
              return [];
            },
          );

          await repository.searchUsersProgressive(query: npub).toList();

          expect(receivedTerm, testPubkey);
        },
      );

      test(
        'leaves an undecodable npub-length query untouched for local search',
        () async {
          // 63 chars, starts with npub1, but 'o' is outside the bech32
          // charset so it cannot decode.
          final invalid = 'npub1${'o' * 58}';
          String? receivedTerm;
          final repository = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            localProfileSearch: (query, limit) async {
              receivedTerm = query;
              return [];
            },
          );

          await repository.searchUsersProgressive(query: invalid).toList();

          expect(receivedTerm, invalid);
        },
      );

      test(
        'passes a non-npub query to the local identity lookup unchanged',
        () async {
          String? receivedQuery;
          final repository = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            localProfileSearch: (query, limit) async {
              receivedQuery = query;
              return [];
            },
          );

          await repository.searchUsersProgressive(query: 'npub1short').toList();

          expect(receivedQuery, 'npub1short');
        },
      );

      test('emits available sources progressively', () async {
        // Arrange - local cache has a profile
        final cachedProfile = UserProfile(
          pubkey: testPubkey,
          displayName: 'Test User',
          rawData: const {'display_name': 'Test User'},
          createdAt: DateTime(2026),
          eventId: testEventId,
        );
        when(
          () => mockUserProfilesDao.getAllProfiles(),
        ).thenAnswer((_) async => [cachedProfile]);

        // Remote NIP-50 returns a different profile
        final mockRemoteEvent = MockEvent();
        when(() => mockRemoteEvent.kind).thenReturn(0);
        when(() => mockRemoteEvent.pubkey).thenReturn(otherPubkey);
        when(() => mockRemoteEvent.createdAt).thenReturn(1704067200);
        when(() => mockRemoteEvent.id).thenReturn('e' * 64);
        when(
          () => mockRemoteEvent.content,
        ).thenReturn(jsonEncode({'display_name': 'Test Remote'}));

        when(
          () => mockNostrClient.queryUsers(
            'test',
            limit: 200,
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer((_) async => [mockRemoteEvent]);

        // Act
        final emissions = await profileRepository
            .searchUsersProgressive(query: 'test')
            .toList();

        expect(emissions.length, greaterThanOrEqualTo(2));
        expect(emissions.first.isComplete, isFalse);
        expect(emissions.first.profiles, hasLength(1));
        // Either source can finish first; each snapshot reports its own
        // completed source while the other may still be pending.
        final localSnapshot = emissions.firstWhere(
          (result) =>
              result.sources[SearchSource.localCache] is SearchSourceSuccess,
        );
        expect(
          localSnapshot.profiles.map((p) => p.pubkey),
          contains(testPubkey),
        );
        expect(
          emissions.last.profiles.map((p) => p.pubkey),
          unorderedEquals([testPubkey, otherPubkey]),
        );
        expect(emissions.last.isComplete, isTrue);
      });

      test('skips local phase when offset > 0', () async {
        // Arrange
        when(
          () => mockNostrClient.queryUsers(any(), limit: any(named: 'limit')),
        ).thenAnswer((_) async => [mockProfileEvent]);

        // Act
        final emissions = await profileRepository
            .searchUsersProgressive(query: 'test', offset: 10)
            .toList();

        // Assert - only one emission (no local phase)
        expect(emissions, hasLength(1));
        expect(
          emissions.single.sources[SearchSource.localCache],
          isA<SearchSourceSkipped>(),
        );
        expect(
          emissions.single.sources[SearchSource.nip50Relay],
          isA<SearchSourceSkipped>(),
        );

        // NIP-50 should NOT be called for offset > 0
        verifyNever(
          () => mockNostrClient.queryUsers(any(), limit: any(named: 'limit')),
        );
      });

      test('yields relay results when local cache is empty', () async {
        // Arrange - empty local cache
        when(
          () => mockUserProfilesDao.getAllProfiles(),
        ).thenAnswer((_) async => []);

        when(
          () => mockNostrClient.queryUsers(
            'test',
            limit: 200,
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer((_) async => [mockProfileEvent]);

        // Act
        final emissions = await profileRepository
            .searchUsersProgressive(query: 'test')
            .toList();

        expect(emissions.last.isComplete, isTrue);
        for (final result in emissions) {
          expect(result.profiles.map((p) => p.pubkey), [testPubkey]);
        }
      });

      group('with FunnelcakeApiClient', () {
        late MockFunnelcakeApiClient mockFunnelcakeClient;

        setUp(() {
          mockFunnelcakeClient = MockFunnelcakeApiClient();
          // Nobody holds the names these tests search for.
          when(
            () => mockHttpClient.get(any()),
          ).thenAnswer((_) async => Response('{"names":{}}', 200));
        });

        test('cancelling REST suppresses results', () async {
          final rest = Completer<List<ProfileSearchResult>>();
          final token = SearchCancellationToken('test-search');
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.searchProfiles(
              query: any(named: 'query'),
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
              sortBy: any(named: 'sortBy'),
              hasVideos: any(named: 'hasVideos'),
            ),
          ).thenAnswer((_) => rest.future);
          final repository = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final resultFuture = repository
              .searchUsersProgressive(
                query: 'test',
                cancellationToken: token,
              )
              .toList();
          await Future<void>.delayed(Duration.zero);
          token.cancel();
          rest.complete([
            const ProfileSearchResult(
              pubkey: testPubkey,
              displayName: 'Test REST result',
            ),
          ]);

          expect(await resultFuture, isEmpty);
        });

        test('continues when REST fails and yields WS results', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.searchProfiles(
              query: 'test',
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
              sortBy: any(named: 'sortBy'),
              hasVideos: any(named: 'hasVideos'),
            ),
          ).thenThrow(Exception('REST API error'));

          when(
            () => mockUserProfilesDao.getAllProfiles(),
          ).thenAnswer((_) async => []);

          when(
            () => mockNostrClient.queryUsers(
              'test',
              limit: 200,
              timeout: any(named: 'timeout'),
            ),
          ).thenAnswer((_) async => [mockProfileEvent]);

          final repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repoWithFunnelcake
              .searchUsersProgressive(query: 'test')
              .last;

          expect(result.profiles, hasLength(1));
          expect(result.profiles.first.pubkey, equals(testPubkey));
          expect(
            result.sources[SearchSource.funnelcakeApi],
            isA<SearchSourceFailed>(),
          );
        });

        test('uses custom profileSearchFilter when no server sort', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

          when(
            () => mockUserProfilesDao.getAllProfiles(),
          ).thenAnswer((_) async => []);

          final mockWsEvent = MockEvent();
          when(() => mockWsEvent.kind).thenReturn(0);
          when(() => mockWsEvent.pubkey).thenReturn('a' * 64);
          when(() => mockWsEvent.createdAt).thenReturn(1704067200);
          when(() => mockWsEvent.id).thenReturn('b' * 64);
          when(
            () => mockWsEvent.content,
          ).thenReturn(jsonEncode({'display_name': 'Alice Test'}));

          when(
            () => mockNostrClient.queryUsers(
              'test',
              limit: 200,
              timeout: any(named: 'timeout'),
            ),
          ).thenAnswer((_) async => [mockWsEvent]);

          var filterCalled = false;
          final repoWithFilter = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            profileSearchFilter: (query, profiles) {
              filterCalled = true;
              return profiles;
            },
          );

          await repoWithFilter.searchUsersProgressive(query: 'test').last;

          expect(filterCalled, isTrue);
        });

        test(
          'skips client-side filter on final yield when sortBy is set',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.searchProfiles(
                query: 'alice',
                limit: any(named: 'limit'),
                offset: any(named: 'offset'),
                sortBy: 'followers',
                hasVideos: any(named: 'hasVideos'),
              ),
            ).thenAnswer(
              (_) async => [
                ProfileSearchResult(
                  pubkey: 'a' * 64,
                  displayName: 'Alice REST',
                  createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
                ),
              ],
            );

            when(
              () => mockNostrClient.queryUsers(
                'alice',
                limit: 200,
                timeout: any(named: 'timeout'),
              ),
            ).thenAnswer((_) async => []);

            when(
              () => mockUserProfilesDao.getAllProfiles(),
            ).thenAnswer((_) async => []);

            // Track filter calls with their context
            var finalYieldFilterCalled = false;
            final repoWithFunnelcake = ProfileRepository(
              nostrClient: mockNostrClient,
              userProfilesDao: mockUserProfilesDao,
              httpClient: mockHttpClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              profileSearchFilter: (query, profiles) {
                // The filter may be called by searchUsersLocally (local phase),
                // but should NOT be called by _applyFilter when sortBy is set.
                // If called with non-empty profiles it means the final yield
                // is filtering — which it shouldn't with server sort.
                if (profiles.isNotEmpty) finalYieldFilterCalled = true;
                return profiles;
              },
            );

            // Act
            final result = await repoWithFunnelcake
                .searchUsersProgressive(query: 'alice', sortBy: 'followers')
                .last;

            // Assert - final yield preserves server order, filter not called
            // on non-empty results
            expect(result.profiles, hasLength(1));
            expect(result.profiles.first.displayName, equals('Alice REST'));
            expect(finalYieldFilterCalled, isFalse);
          },
        );
      });

      group('with boostPubkeys', () {
        late MockFunnelcakeApiClient mockFunnelcakeClient;

        // Three distinct 64-char hex pubkeys.
        final pubA = 'a' * 64;
        final pubB = 'b' * 64;
        final pubC = 'c' * 64;

        ProfileSearchResult restResult(String pubkey, String name) {
          return ProfileSearchResult(
            pubkey: pubkey,
            displayName: name,
            createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
          );
        }

        setUp(() {
          mockFunnelcakeClient = MockFunnelcakeApiClient();
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          // Nobody holds the names these tests search for.
          when(
            () => mockHttpClient.get(any()),
          ).thenAnswer((_) async => Response('{"names":{}}', 200));
          when(
            () => mockUserProfilesDao.getAllProfiles(),
          ).thenAnswer((_) async => []);
          when(
            () => mockNostrClient.queryUsers(
              any(),
              limit: any(named: 'limit'),
              timeout: any(named: 'timeout'),
            ),
          ).thenAnswer((_) async => []);
        });

        test(
          'promotes boosted pubkeys to the front on the initial page',
          () async {
            when(
              () => mockFunnelcakeClient.searchProfiles(
                query: 'liz',
                limit: any(named: 'limit'),
                offset: any(named: 'offset'),
                sortBy: any(named: 'sortBy'),
                hasVideos: any(named: 'hasVideos'),
              ),
            ).thenAnswer(
              (_) async => [
                restResult(pubA, 'Liz Zoe'),
                restResult(pubB, 'Liz Bea'),
                restResult(pubC, 'Liz Maya'),
              ],
            );

            final repo = ProfileRepository(
              nostrClient: mockNostrClient,
              userProfilesDao: mockUserProfilesDao,
              httpClient: mockHttpClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repo
                .searchUsersProgressive(
                  query: 'liz',
                  sortBy: 'followers',
                  boostPubkeys: {pubB},
                )
                .last;

            expect(
              result.profiles.map((p) => p.displayName).toList(),
              equals(['Liz Bea', 'Liz Zoe', 'Liz Maya']),
            );
          },
        );

        test(
          'preserves server-relative order within each boost group',
          () async {
            when(
              () => mockFunnelcakeClient.searchProfiles(
                query: 'test',
                limit: any(named: 'limit'),
                offset: any(named: 'offset'),
                sortBy: any(named: 'sortBy'),
                hasVideos: any(named: 'hasVideos'),
              ),
            ).thenAnswer(
              (_) async => [
                restResult(pubA, 'Test A'), // boosted
                restResult(pubB, 'Test B'), // not boosted
                restResult(pubC, 'Test C'), // boosted
                restResult('d' * 64, 'Test D'), // not boosted
              ],
            );

            final repo = ProfileRepository(
              nostrClient: mockNostrClient,
              userProfilesDao: mockUserProfilesDao,
              httpClient: mockHttpClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repo
                .searchUsersProgressive(
                  query: 'test',
                  sortBy: 'followers',
                  boostPubkeys: {pubA, pubC},
                )
                .last;

            expect(
              result.profiles.map((p) => p.displayName).toList(),
              equals(['Test A', 'Test C', 'Test B', 'Test D']),
            );
          },
        );

        test('is a no-op when the boost set is empty', () async {
          when(
            () => mockFunnelcakeClient.searchProfiles(
              query: 'test',
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
              sortBy: any(named: 'sortBy'),
              hasVideos: any(named: 'hasVideos'),
            ),
          ).thenAnswer(
            (_) async => [
              restResult(pubA, 'Test Zoe'),
              restResult(pubB, 'Test Maya'),
            ],
          );

          final repo = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo
              .searchUsersProgressive(
                query: 'test',
                sortBy: 'followers',
                boostPubkeys: const <String>{},
              )
              .last;

          expect(
            result.profiles.map((p) => p.displayName).toList(),
            equals(['Test Zoe', 'Test Maya']),
          );
        });

        test('is a no-op when boostPubkeys is null', () async {
          when(
            () => mockFunnelcakeClient.searchProfiles(
              query: 'test',
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
              sortBy: any(named: 'sortBy'),
              hasVideos: any(named: 'hasVideos'),
            ),
          ).thenAnswer(
            (_) async => [
              restResult(pubA, 'Test Zoe'),
              restResult(pubB, 'Test Maya'),
            ],
          );

          final repo = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo
              .searchUsersProgressive(query: 'test', sortBy: 'followers')
              .last;

          expect(
            result.profiles.map((p) => p.displayName).toList(),
            equals(['Test Zoe', 'Test Maya']),
          );
        });

        test('is a no-op when no result is in the boost set', () async {
          when(
            () => mockFunnelcakeClient.searchProfiles(
              query: 'test',
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
              sortBy: any(named: 'sortBy'),
              hasVideos: any(named: 'hasVideos'),
            ),
          ).thenAnswer(
            (_) async => [
              restResult(pubA, 'Test Zoe'),
              restResult(pubB, 'Test Maya'),
            ],
          );

          final repo = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo
              .searchUsersProgressive(
                query: 'test',
                sortBy: 'followers',
                boostPubkeys: {'f' * 64},
              )
              .last;

          expect(
            result.profiles.map((p) => p.displayName).toList(),
            equals(['Test Zoe', 'Test Maya']),
          );
        });
      });

      group('source provenance', () {
        late MockFunnelcakeApiClient mockFunnelcakeClient;

        setUp(() {
          mockFunnelcakeClient = MockFunnelcakeApiClient();
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          // Nobody holds the names these tests search for.
          when(
            () => mockHttpClient.get(any()),
          ).thenAnswer((_) async => Response('{"names":{}}', 200));
        });

        test(
          'records local and REST success and skips relays when REST answers',
          () async {
            when(
              () => mockUserProfilesDao.getAllProfiles(),
            ).thenAnswer((_) async => []);
            when(
              () => mockFunnelcakeClient.searchProfiles(
                query: 'test',
                limit: any(named: 'limit'),
                offset: any(named: 'offset'),
                sortBy: any(named: 'sortBy'),
                hasVideos: any(named: 'hasVideos'),
              ),
            ).thenAnswer(
              (_) async => [
                ProfileSearchResult(
                  pubkey: 'a' * 64,
                  displayName: 'REST User',
                  createdAt: DateTime.fromMillisecondsSinceEpoch(
                    1700000000000,
                  ),
                ),
              ],
            );

            final repo = ProfileRepository(
              nostrClient: mockNostrClient,
              userProfilesDao: mockUserProfilesDao,
              httpClient: mockHttpClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repo
                .searchUsersProgressive(query: 'test')
                .last;

            expect(
              result.sources[SearchSource.localCache],
              isA<SearchSourceSuccess>(),
            );
            expect(
              result.sources[SearchSource.funnelcakeApi],
              isA<SearchSourceSuccess>(),
            );
            expect(
              result.sources[SearchSource.nip50Relay],
              isA<SearchSourceSkipped>(),
            );
            expect(result.isComplete, isTrue);
            verifyNever(
              () => mockNostrClient.queryUsers(
                any(),
                limit: any(named: 'limit'),
                timeout: any(named: 'timeout'),
              ),
            );
          },
        );

        test(
          'records SearchSourceFailed(other) when local cache throws',
          () async {
            when(
              () => mockUserProfilesDao.getAllProfiles(),
            ).thenThrow(StateError('db down'));
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
            when(
              () => mockNostrClient.queryUsers(
                'test',
                limit: 200,
                timeout: any(named: 'timeout'),
              ),
            ).thenAnswer((_) async => []);

            final repo = ProfileRepository(
              nostrClient: mockNostrClient,
              userProfilesDao: mockUserProfilesDao,
              httpClient: mockHttpClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repo
                .searchUsersProgressive(query: 'test')
                .last;

            final localStatus = result.sources[SearchSource.localCache];
            expect(localStatus, isA<SearchSourceFailed>());
            expect(
              (localStatus! as SearchSourceFailed).reason,
              SearchSourceFailureReason.other,
            );
          },
        );

        test('records SearchSourceFailed(network) when REST throws', () async {
          when(
            () => mockUserProfilesDao.getAllProfiles(),
          ).thenAnswer((_) async => []);
          when(
            () => mockFunnelcakeClient.searchProfiles(
              query: 'test',
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
              sortBy: any(named: 'sortBy'),
              hasVideos: any(named: 'hasVideos'),
            ),
          ).thenThrow(Exception('connection refused'));
          when(
            () => mockNostrClient.queryUsers(
              'test',
              limit: 200,
              timeout: any(named: 'timeout'),
            ),
          ).thenAnswer((_) async => []);

          final repo = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.searchUsersProgressive(query: 'test').last;

          final apiStatus = result.sources[SearchSource.funnelcakeApi];
          expect(apiStatus, isA<SearchSourceFailed>());
          expect(
            (apiStatus! as SearchSourceFailed).reason,
            SearchSourceFailureReason.network,
          );
        });

        test(
          'records SearchSourceFailed(timeout) when NIP-50 times out',
          () async {
            when(
              () => mockUserProfilesDao.getAllProfiles(),
            ).thenAnswer((_) async => []);
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
            when(
              () => mockNostrClient.queryUsers(
                'test',
                limit: 200,
                timeout: any(named: 'timeout'),
              ),
            ).thenAnswer((_) async {
              // Sleep past the 5 s NIP-50 timeout so .timeout() fires.
              await Future<void>.delayed(const Duration(seconds: 6));
              return <Event>[];
            });

            final repo = ProfileRepository(
              nostrClient: mockNostrClient,
              userProfilesDao: mockUserProfilesDao,
              httpClient: mockHttpClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repo
                .searchUsersProgressive(query: 'test')
                .last;

            final relayStatus = result.sources[SearchSource.nip50Relay];
            expect(relayStatus, isA<SearchSourceFailed>());
            expect(
              (relayStatus! as SearchSourceFailed).reason,
              SearchSourceFailureReason.timeout,
            );
            verify(
              () => mockNostrClient.queryUsers(
                'test',
                limit: 200,
                timeout: const Duration(milliseconds: 4500),
              ),
            ).called(1);
          },
          timeout: const Timeout(Duration(seconds: 10)),
        );

        test(
          'records failures across all sources when everything fails',
          () async {
            when(
              () => mockUserProfilesDao.getAllProfiles(),
            ).thenAnswer((_) async => []);
            when(
              () => mockFunnelcakeClient.searchProfiles(
                query: 'test',
                limit: any(named: 'limit'),
                offset: any(named: 'offset'),
                sortBy: any(named: 'sortBy'),
                hasVideos: any(named: 'hasVideos'),
              ),
            ).thenThrow(Exception('REST down'));
            when(
              () => mockNostrClient.queryUsers(
                'test',
                limit: 200,
                timeout: any(named: 'timeout'),
              ),
            ).thenThrow(StateError('WS down'));

            final repo = ProfileRepository(
              nostrClient: mockNostrClient,
              userProfilesDao: mockUserProfilesDao,
              httpClient: mockHttpClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repo
                .searchUsersProgressive(query: 'test')
                .last;

            expect(result.profiles, isEmpty);
            expect(
              result.sources[SearchSource.localCache],
              isA<SearchSourceSuccess>(), // empty local is still "success"
            );
            expect(
              result.sources[SearchSource.funnelcakeApi],
              isA<SearchSourceFailed>(),
            );
            expect(
              result.sources[SearchSource.nip50Relay],
              isA<SearchSourceFailed>(),
            );
            expect(result.isComplete, isTrue);
          },
        );

        test(
          'records SearchSourceSkipped for funnelcake when unavailable',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
            when(
              () => mockUserProfilesDao.getAllProfiles(),
            ).thenAnswer((_) async => []);
            when(
              () => mockNostrClient.queryUsers(
                'test',
                limit: 200,
                timeout: any(named: 'timeout'),
              ),
            ).thenAnswer((_) async => []);

            final repo = ProfileRepository(
              nostrClient: mockNostrClient,
              userProfilesDao: mockUserProfilesDao,
              httpClient: mockHttpClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repo
                .searchUsersProgressive(query: 'test')
                .last;

            expect(
              result.sources[SearchSource.funnelcakeApi],
              isA<SearchSourceSkipped>(),
            );
          },
        );
      });
    });

    group('exceptions', () {
      test('ProfilePublishFailedException has message and toString', () {
        const e = ProfilePublishFailedException('test');

        expect(e.message, equals('test'));
        expect(e.toString(), contains('test'));
      });

      test('ProfileRepositoryException handles null message', () {
        const e = ProfileRepositoryException();

        expect(e.message, isNull);
        expect(e.toString(), contains('ProfileRepositoryException'));
      });

      test('NoRelaysConnectedException has message and toString', () {
        const e = NoRelaysConnectedException('no relays');

        expect(e.message, equals('no relays'));
        expect(e.toString(), equals('NoRelaysConnectedException: no relays'));
      });
    });

    group('lookupUsernameByPubkey', () {
      const pubkey =
          '156dd13a1f8a488037fa1b43ad934a5e58644a1d6e1ad6697a02c2e93b8b013b';

      test('returns DivineUsernameFound when found', () async {
        when(() => mockHttpClient.get(any())).thenAnswer(
          (_) => Future.value(
            Response(
              '{"ok":true,"found":true,"name":"Alice","canonical":"alice"}',
              200,
            ),
          ),
        );

        final result = await profileRepository.lookupUsernameByPubkey(
          pubkeyHex: pubkey,
        );

        expect(result, isA<DivineUsernameFound>());
        final found = result as DivineUsernameFound;
        expect(found.name, 'Alice');
        expect(found.canonical, 'alice');
      });

      test('returns DivineUsernameNotFound for a confirmed miss', () async {
        when(() => mockHttpClient.get(any())).thenAnswer(
          (_) => Future.value(Response('{"ok":true,"found":false}', 200)),
        );

        final result = await profileRepository.lookupUsernameByPubkey(
          pubkeyHex: pubkey,
        );

        expect(result, isA<DivineUsernameNotFound>());
      });

      test('returns DivineUsernameUnknown for a 400 response', () async {
        when(() => mockHttpClient.get(any())).thenAnswer(
          (_) => Future.value(
            Response('{"ok":false,"error":"Invalid pubkey format"}', 400),
          ),
        );

        final result = await profileRepository.lookupUsernameByPubkey(
          pubkeyHex: pubkey,
        );

        expect(result, isA<DivineUsernameUnknown>());
      });

      test('returns DivineUsernameUnknown on network exception', () async {
        when(() => mockHttpClient.get(any())).thenThrow(Exception('socket'));

        final result = await profileRepository.lookupUsernameByPubkey(
          pubkeyHex: pubkey,
        );

        expect(result, isA<DivineUsernameUnknown>());
      });

      test(
        'returns DivineUsernameUnknown on a wrong-shaped 200 body',
        () async {
          when(
            () => mockHttpClient.get(any()),
          ).thenAnswer((_) => Future.value(Response('123', 200)));

          final result = await profileRepository.lookupUsernameByPubkey(
            pubkeyHex: pubkey,
          );

          expect(result, isA<DivineUsernameUnknown>());
        },
      );
    });

    group('claimUsername', () {
      test('returns UsernameClaimSuccess when response is 200', () async {
        when(
          () => mockNostrClient.createNip98AuthHeader(
            url: any(named: 'url'),
            method: any(named: 'method'),
            payload: any(named: 'payload'),
          ),
        ).thenAnswer((_) => Future.value('authHeader'));
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) => Future.value(Response('body', 200)));

        final usernameClaimResult = await profileRepository.claimUsername(
          username: 'username',
        );
        expect(usernameClaimResult, equals(const UsernameClaimSuccess()));
      });

      test('returns UsernameClaimSuccess when response is 201', () async {
        when(
          () => mockNostrClient.createNip98AuthHeader(
            url: any(named: 'url'),
            method: any(named: 'method'),
            payload: any(named: 'payload'),
          ),
        ).thenAnswer((_) => Future.value('authHeader'));
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) => Future.value(Response('body', 201)));

        final usernameClaimResult = await profileRepository.claimUsername(
          username: 'username',
        );
        expect(usernameClaimResult, equals(const UsernameClaimSuccess()));
      });

      test('returns UsernameClaimReserved when response is 403', () async {
        when(
          () => mockNostrClient.createNip98AuthHeader(
            url: any(named: 'url'),
            method: any(named: 'method'),
            payload: any(named: 'payload'),
          ),
        ).thenAnswer((_) => Future.value('authHeader'));
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) => Future.value(Response('body', 403)));

        final usernameClaimResult = await profileRepository.claimUsername(
          username: 'username',
        );
        expect(usernameClaimResult, equals(const UsernameClaimReserved()));
      });

      test('returns UsernameClaimTaken when response is 409', () async {
        when(
          () => mockNostrClient.createNip98AuthHeader(
            url: any(named: 'url'),
            method: any(named: 'method'),
            payload: any(named: 'payload'),
          ),
        ).thenAnswer((_) => Future.value('authHeader'));
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) => Future.value(Response('body', 409)));

        final usernameClaimResult = await profileRepository.claimUsername(
          username: 'username',
        );
        expect(usernameClaimResult, equals(const UsernameClaimTaken()));
      });

      test('returns UsernameClaimError when response is unexpected', () async {
        when(
          () => mockNostrClient.createNip98AuthHeader(
            url: any(named: 'url'),
            method: any(named: 'method'),
            payload: any(named: 'payload'),
          ),
        ).thenAnswer((_) => Future.value('authHeader'));
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) => Future.value(Response('body', 500)));

        final usernameClaimResult = await profileRepository.claimUsername(
          username: 'username',
        );
        expect(
          usernameClaimResult,
          isA<UsernameClaimError>().having(
            (e) => e.message,
            'message',
            'Unexpected response: 500',
          ),
        );
      });

      test('returns UsernameClaimNetworkError on network exception', () async {
        when(
          () => mockNostrClient.createNip98AuthHeader(
            url: any(named: 'url'),
            method: any(named: 'method'),
            payload: any(named: 'payload'),
          ),
        ).thenAnswer((_) => Future.value('authHeader'));
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenThrow(ClientException('network exception'));

        final usernameClaimResult = await profileRepository.claimUsername(
          username: 'username',
        );
        expect(usernameClaimResult, isA<UsernameClaimNetworkError>());
      });

      test(
        'returns UsernameClaimError when nip98 auth header is null',
        () async {
          when(
            () => mockNostrClient.createNip98AuthHeader(
              url: any(named: 'url'),
              method: any(named: 'method'),
              payload: any(named: 'payload'),
            ),
          ).thenAnswer((_) => Future.value());

          final usernameClaimResult = await profileRepository.claimUsername(
            username: 'username',
          );
          expect(
            usernameClaimResult,
            isA<UsernameClaimError>().having(
              (e) => e.message,
              'message',
              'Nip98 authorization failed',
            ),
          );

          verifyNever(() => mockHttpClient.post(any()));
        },
      );

      // The signer can throw rather than return null — a Keycast RPC error or
      // timeout does, on a fully keyed account. Nothing between here and the
      // signer catches, and this method's own handler is `on Exception`, so
      // without local containment the throw left claimUsername entirely.
      test('returns UsernameClaimError when the signer throws', () async {
        when(
          () => mockNostrClient.createNip98AuthHeader(
            url: any(named: 'url'),
            method: any(named: 'method'),
            payload: any(named: 'payload'),
          ),
        ).thenThrow(StateError('no signer'));

        final usernameClaimResult = await profileRepository.claimUsername(
          username: 'username',
        );

        expect(
          usernameClaimResult,
          isA<UsernameClaimError>().having(
            (e) => e.message,
            'message',
            'Signing failed',
          ),
        );

        // The request never left the device, so no name was claimed.
        verifyNever(() => mockHttpClient.post(any()));
      });

      test(
        'sends lowercase username in payload for mixed-case input',
        () async {
          final expectedPayload = jsonEncode({'name': 'testuser'});
          when(
            () => mockNostrClient.createNip98AuthHeader(
              url: any(named: 'url'),
              method: any(named: 'method'),
              payload: any(named: 'payload'),
            ),
          ).thenAnswer((_) => Future.value('authHeader'));
          when(
            () => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            ),
          ).thenAnswer((_) => Future.value(Response('body', 200)));

          final result = await profileRepository.claimUsername(
            username: 'TestUser',
          );

          expect(result, equals(const UsernameClaimSuccess()));
          verify(
            () => mockHttpClient.post(
              Uri.parse('$_testNameServer/api/username/claim'),
              headers: any(named: 'headers'),
              body: expectedPayload,
            ),
          ).called(1);
        },
      );

      test(
        'returns validation error for too-short username before request',
        () async {
          final result = await profileRepository.claimUsername(username: 'ab');

          expect(
            result,
            isA<UsernameClaimInvalidFormat>().having(
              (e) => e.failure,
              'failure',
              DivineUsernameValidationFailure.invalidLength,
            ),
          );
          verifyNever(
            () => mockNostrClient.createNip98AuthHeader(
              url: any(named: 'url'),
              method: any(named: 'method'),
              payload: any(named: 'payload'),
            ),
          );
          verifyNever(
            () => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            ),
          );
        },
      );

      test('returns server error message when claim returns 400 '
          'with JSON error body', () async {
        when(
          () => mockNostrClient.createNip98AuthHeader(
            url: any(named: 'url'),
            method: any(named: 'method'),
            payload: any(named: 'payload'),
          ),
        ).thenAnswer((_) => Future.value('authHeader'));
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer(
          (_) => Future.value(
            Response('{"error": "Name server rejected claim"}', 400),
          ),
        );

        final result = await profileRepository.claimUsername(
          username: 'validuser',
        );

        expect(
          result,
          isA<UsernameClaimError>().having(
            (e) => e.message,
            'message',
            'Name server rejected claim',
          ),
        );
      });

      test('returns error with default message when server returns '
          'non-200 with unparseable body', () async {
        when(
          () => mockNostrClient.createNip98AuthHeader(
            url: any(named: 'url'),
            method: any(named: 'method'),
            payload: any(named: 'payload'),
          ),
        ).thenAnswer((_) => Future.value('authHeader'));
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) => Future.value(Response('not json at all', 400)));

        final result = await profileRepository.claimUsername(
          username: 'baduser',
        );

        expect(
          result,
          isA<UsernameClaimError>().having(
            (e) => e.message,
            'message',
            'Invalid username format',
          ),
        );
      });

      test(
        'returns UsernameClaimNetworkError when the POST exceeds the timeout',
        () {
          fakeAsync((async) {
            when(
              () => mockNostrClient.createNip98AuthHeader(
                url: any(named: 'url'),
                method: any(named: 'method'),
                payload: any(named: 'payload'),
              ),
            ).thenAnswer((_) => Future.value('authHeader'));
            when(
              () => mockHttpClient.post(
                any(),
                headers: any(named: 'headers'),
                body: any(named: 'body'),
              ),
            ).thenAnswer((_) async {
              // Simulates an unresponsive name server: never resolves within
              // the repository's _nameServerHttpTimeout (10s).
              await Future<void>.delayed(const Duration(minutes: 5));
              return Response('unused', 200);
            });

            UsernameClaimResult? result;
            unawaited(
              profileRepository
                  .claimUsername(username: 'username')
                  .then((r) => result = r),
            );

            // Below the 10s repository timeout — call still pending.
            async
              ..elapse(const Duration(seconds: 9))
              ..flushMicrotasks();
            expect(result, isNull);

            // Crosses the 10s repository timeout.
            async
              ..elapse(const Duration(seconds: 2))
              ..flushMicrotasks();
            expect(result, isA<UsernameClaimNetworkError>());
          });
        },
      );
    });

    group('UsernameClaimResult', () {
      test('UsernameClaimError toString returns formatted message', () {
        const error = UsernameClaimError('test error');
        expect(error.toString(), equals('UsernameClaimError(test error)'));
      });
    });

    group('checkUsernameAvailability', () {
      // Helper: stub name-server check endpoint
      void stubNameServerCheck(
        String username, {
        bool available = true,
        String? reason,
        String? code,
        int statusCode = 200,
      }) {
        when(
          () => mockHttpClient.get(
            Uri.parse('$_testNameServer/api/username/check/$username'),
          ),
        ).thenAnswer(
          (_) async => Response(
            jsonEncode({
              'available': available,
              'reason': ?reason,
              'code': ?code,
            }),
            statusCode,
          ),
        );
      }

      // Helper: stub keycast NIP-05 endpoint
      void stubKeycastCheck(
        String username, {
        bool taken = false,
        int statusCode = 200,
      }) {
        when(
          () => mockHttpClient.get(
            Uri.parse(
              '$_testKeycastNip05'
              '?name=$username',
            ),
          ),
        ).thenAnswer(
          (_) async => Response(
            jsonEncode({
              'names': taken ? {username: 'pubkey123'} : <String, dynamic>{},
            }),
            statusCode,
          ),
        );
      }

      test(
        'returns UsernameAvailable when both servers say available',
        () async {
          stubNameServerCheck('newuser');
          stubKeycastCheck('newuser');

          final result = await profileRepository.checkUsernameAvailability(
            username: 'newuser',
          );

          expect(result, equals(const UsernameAvailable()));
        },
      );

      test(
        'returns UsernameTaken when name-server says not available',
        () async {
          stubNameServerCheck('takenuser', available: false);

          final result = await profileRepository.checkUsernameAvailability(
            username: 'takenuser',
          );

          expect(result, equals(const UsernameTaken()));
        },
      );

      test('returns UsernameTaken when name-server says available but '
          'keycast has it', () async {
        stubNameServerCheck('keycastuser');
        stubKeycastCheck('keycastuser', taken: true);

        final result = await profileRepository.checkUsernameAvailability(
          username: 'keycastuser',
        );

        expect(result, equals(const UsernameTaken()));
      });

      test('returns UsernameAvailable when keycast is unreachable '
          'but name-server says available', () async {
        stubNameServerCheck('testuser');
        when(
          () => mockHttpClient.get(
            Uri.parse(
              '$_testKeycastNip05'
              '?name=testuser',
            ),
          ),
        ).thenThrow(Exception('Connection timeout'));

        final result = await profileRepository.checkUsernameAvailability(
          username: 'testuser',
        );

        // Keycast failure is non-blocking
        expect(result, equals(const UsernameAvailable()));
      });

      test('returns UsernameInvalidFormat for names with dots', () async {
        final result = await profileRepository.checkUsernameAvailability(
          username: 'mr.',
        );

        expect(result, isA<UsernameInvalidFormat>());
      });

      test('returns UsernameInvalidFormat for too-short names', () async {
        final result = await profileRepository.checkUsernameAvailability(
          username: 'ab',
        );

        expect(
          result,
          isA<UsernameInvalidFormat>().having(
            (e) => e.failure,
            'failure',
            DivineUsernameValidationFailure.invalidLength,
          ),
        );
        verifyNever(
          () => mockHttpClient.get(
            Uri.parse('$_testNameServer/api/username/check/ab'),
          ),
        );
      });

      test(
        'returns UsernameInvalidFormat for names with underscores',
        () async {
          final result = await profileRepository.checkUsernameAvailability(
            username: 'my_name',
          );

          expect(result, isA<UsernameInvalidFormat>());
        },
      );

      test(
        'returns UsernameInvalidFormat for names starting with hyphen',
        () async {
          final result = await profileRepository.checkUsernameAvailability(
            username: '-alice',
          );

          expect(result, isA<UsernameInvalidFormat>());
        },
      );

      test(
        'returns UsernameInvalidFormat for names ending with hyphen',
        () async {
          final result = await profileRepository.checkUsernameAvailability(
            username: 'alice-',
          );

          expect(result, isA<UsernameInvalidFormat>());
        },
      );

      test('returns UsernameCheckError when name-server returns 500', () async {
        when(
          () => mockHttpClient.get(
            Uri.parse('$_testNameServer/api/username/check/testuser'),
          ),
        ).thenAnswer((_) async => Response('Server error', 500));

        final result = await profileRepository.checkUsernameAvailability(
          username: 'testuser',
        );

        expect(
          result,
          isA<UsernameCheckError>().having(
            (e) => e.message,
            'message',
            'Server returned status 500',
          ),
        );
      });

      test('returns UsernameCheckError on network exception', () async {
        when(
          () => mockHttpClient.get(
            Uri.parse('$_testNameServer/api/username/check/testuser'),
          ),
        ).thenThrow(Exception('Connection timeout'));

        final result = await profileRepository.checkUsernameAvailability(
          username: 'testuser',
        );

        expect(
          result,
          isA<UsernameCheckError>().having(
            (e) => e.message,
            'message',
            'Network error: Exception: Connection timeout',
          ),
        );
      });

      test('normalizes username to lowercase', () async {
        stubNameServerCheck('alice');
        stubKeycastCheck('alice');

        final result = await profileRepository.checkUsernameAvailability(
          username: 'Alice',
        );

        expect(result, equals(const UsernameAvailable()));

        verify(
          () => mockHttpClient.get(
            Uri.parse('$_testNameServer/api/username/check/alice'),
          ),
        ).called(1);
      });

      // --- code field tests ---

      test('returns $UsernameReserved when code is reserved', () async {
        stubNameServerCheck(
          'admin',
          available: false,
          code: 'reserved',
          reason: 'Username is reserved',
        );
        final result = await profileRepository.checkUsernameAvailability(
          username: 'admin',
        );
        expect(result, isA<UsernameReserved>());
      });

      test('returns $UsernameBurned when code is burned', () async {
        stubNameServerCheck(
          'badname',
          available: false,
          code: 'burned',
          reason: 'Username has been burned',
        );
        final result = await profileRepository.checkUsernameAvailability(
          username: 'badname',
        );
        expect(result, isA<UsernameBurned>());
      });

      test('returns $UsernameTaken when code is taken', () async {
        stubNameServerCheck(
          'alice',
          available: false,
          code: 'taken',
          reason: 'Username is already taken',
        );
        final result = await profileRepository.checkUsernameAvailability(
          username: 'alice',
        );
        expect(result, isA<UsernameTaken>());
      });

      test(
        'returns $UsernameTaken when code is pending_confirmation',
        () async {
          stubNameServerCheck(
            'pending',
            available: false,
            code: 'pending_confirmation',
            reason: 'Username is pending confirmation',
          );
          final result = await profileRepository.checkUsernameAvailability(
            username: 'pending',
          );
          expect(result, isA<UsernameTaken>());
        },
      );

      test(
        'returns $UsernameInvalidFormat when code is invalid_format',
        () async {
          stubNameServerCheck(
            'bad..name',
            available: false,
            code: 'invalid_format',
            reason: 'Contains consecutive dots',
          );
          final result = await profileRepository.checkUsernameAvailability(
            username: 'bad..name',
          );
          expect(result, isA<UsernameInvalidFormat>());
        },
      );

      test('returns $UsernameInvalidFormat without a client failure '
          'when the server rejects the format', () async {
        stubNameServerCheck('bad', available: false, code: 'invalid_format');
        final result = await profileRepository.checkUsernameAvailability(
          username: 'bad',
        );
        expect(result, isA<UsernameInvalidFormat>());
        expect((result as UsernameInvalidFormat).failure, isNull);
      });

      test('returns $UsernameTaken when code field is missing', () async {
        stubNameServerCheck(
          'mystery',
          available: false,
          reason: 'Something unexpected',
        );
        final result = await profileRepository.checkUsernameAvailability(
          username: 'mystery',
        );
        expect(result, isA<UsernameTaken>());
      });

      test('returns UsernameAvailable when name is taken but pubkey matches '
          'current user (admin-assigned)', () async {
        // Simulate the name-server returning pubkey for an active name
        when(
          () => mockHttpClient.get(
            Uri.parse('$_testNameServer/api/username/check/vipuser'),
          ),
        ).thenAnswer(
          (_) async => Response(
            jsonEncode({
              'ok': true,
              'available': false,
              'status': 'active',
              'pubkey': testPubkey,
              'reason': 'Username is already taken',
            }),
            200,
          ),
        );

        final result = await profileRepository.checkUsernameAvailability(
          username: 'vipuser',
          currentUserPubkey: testPubkey,
        );

        expect(result, equals(const UsernameAvailable()));
      });

      test('returns UsernameTaken when name is taken and pubkey does not match '
          'current user', () async {
        when(
          () => mockHttpClient.get(
            Uri.parse('$_testNameServer/api/username/check/vipuser'),
          ),
        ).thenAnswer(
          (_) async => Response(
            jsonEncode({
              'ok': true,
              'available': false,
              'status': 'active',
              'pubkey': otherPubkey,
              'reason': 'Username is already taken',
            }),
            200,
          ),
        );

        final result = await profileRepository.checkUsernameAvailability(
          username: 'vipuser',
          currentUserPubkey: testPubkey,
        );

        expect(result, equals(const UsernameTaken()));
      });

      test('returns UsernameTaken when name is taken and no currentUserPubkey '
          'provided (backwards compatible)', () async {
        when(
          () => mockHttpClient.get(
            Uri.parse('$_testNameServer/api/username/check/vipuser'),
          ),
        ).thenAnswer(
          (_) async => Response(
            jsonEncode({
              'ok': true,
              'available': false,
              'status': 'active',
              'pubkey': testPubkey,
              'reason': 'Username is already taken',
            }),
            200,
          ),
        );

        final result = await profileRepository.checkUsernameAvailability(
          username: 'vipuser',
        );

        expect(result, equals(const UsernameTaken()));
      });

      test('returns UsernameCheckError when the GET exceeds the timeout', () {
        fakeAsync((async) {
          when(
            () => mockHttpClient.get(
              Uri.parse('$_testNameServer/api/username/check/testuser'),
            ),
          ).thenAnswer((_) async {
            // Simulates an unresponsive name server: never resolves within
            // the repository's _nameServerHttpTimeout (10s).
            await Future<void>.delayed(const Duration(minutes: 5));
            return Response('unused', 200);
          });

          UsernameAvailabilityResult? result;
          unawaited(
            profileRepository
                .checkUsernameAvailability(username: 'testuser')
                .then((r) => result = r),
          );

          async
            ..elapse(const Duration(seconds: 9))
            ..flushMicrotasks();
          expect(result, isNull);

          async
            ..elapse(const Duration(seconds: 2))
            ..flushMicrotasks();
          expect(
            result,
            isA<UsernameCheckError>().having(
              (e) => e.message,
              'message',
              contains('TimeoutException'),
            ),
          );
        });
      });
    });

    group('UsernameAvailabilityResult', () {
      test('UsernameCheckError toString returns formatted message', () {
        const error = UsernameCheckError('test error');
        expect(error.toString(), equals('UsernameCheckError(test error)'));
      });
    });

    group('getUserProfileFromApi', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
      });

      test('returns UserProfileFound on success', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(() => mockFunnelcakeClient.getUserProfile(testPubkey)).thenAnswer(
          (_) async => UserProfileFound(
            profile: UserProfileData.fromJson(testPubkey, const {
              'display_name': 'Test User',
              'picture': 'https://example.com/avatar.png',
            }),
          ),
        );

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repoWithFunnelcake.getUserProfileFromApi(
          pubkey: testPubkey,
        );

        expect(result, isA<UserProfileFound>());
        expect(
          (result! as UserProfileFound).profile.displayName,
          equals('Test User'),
        );
        verify(() => mockFunnelcakeClient.getUserProfile(testPubkey)).called(1);
      });

      test('returns null when client is not available', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repoWithFunnelcake.getUserProfileFromApi(
          pubkey: testPubkey,
        );

        expect(result, isNull);
        verifyNever(() => mockFunnelcakeClient.getUserProfile(any()));
      });

      test('returns null when client is null', () async {
        final result = await profileRepository.getUserProfileFromApi(
          pubkey: testPubkey,
        );

        expect(result, isNull);
      });

      test('propagates FunnelcakeApiException', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(() => mockFunnelcakeClient.getUserProfile(any())).thenThrow(
          const FunnelcakeApiException(
            message: 'Server error',
            statusCode: 500,
            url: 'https://example.com/api/users',
          ),
        );

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        expect(
          () => repoWithFunnelcake.getUserProfileFromApi(pubkey: testPubkey),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });

      test('propagates FunnelcakeTimeoutException', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getUserProfile(any()),
        ).thenThrow(const FunnelcakeTimeoutException());

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        expect(
          () => repoWithFunnelcake.getUserProfileFromApi(pubkey: testPubkey),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });
    });

    group('batched profile stats', () {
      late AppDatabase database;
      late MockFunnelcakeApiClient api;
      late ProfileRepository repository;

      setUp(() {
        database = AppDatabase.test(NativeDatabase.memory());
        api = MockFunnelcakeApiClient();
        when(() => api.isAvailable).thenReturn(true);
        repository = ProfileRepository(
          nostrClient: mockNostrClient,
          httpClient: mockHttpClient,
          userProfilesDao: database.userProfilesDao,
          profileStatsDao: database.profileStatsDao,
          funnelcakeApiClient: api,
        );
      });

      tearDown(() async {
        await database.close();
      });

      test('fetchBatchProfiles persists videoCount to profile_stats', () async {
        when(() => api.getBulkProfiles([testPubkey])).thenAnswer(
          (_) async => BulkProfilesResponse(
            profiles: {
              testPubkey: UserProfileFound(
                profile: UserProfileData.fromJson(testPubkey, const {
                  'name': 'Creator',
                }),
                stats: ProfileStatsData.fromJson(const {'video_count': 42}),
              ),
            },
          ),
        );

        final profiles = await repository.fetchBatchProfiles(
          pubkeys: [testPubkey],
        );

        expect(profiles[testPubkey]!.name, 'Creator');
        expect(
          (await database.profileStatsDao.getStatsRaw(testPubkey))!.videoCount,
          42,
        );
      });

      test(
        'refreshStatsForPubkeys chunks 250 pubkeys into 3 requests',
        () async {
          final pubkeys = List.generate(
            250,
            (i) => i.toRadixString(16).padLeft(64, '0'),
          );
          final requests = <List<String>>[];
          when(() => api.getBulkProfiles(any())).thenAnswer((invocation) async {
            final keys = invocation.positionalArguments.single as List<String>;
            requests.add(List.of(keys));
            return BulkProfilesResponse(
              profiles: {
                for (final key in keys)
                  key: UserProfileFound(
                    profile: UserProfileData.fromJson(key, const {
                      'name': 'Creator',
                    }),
                    stats: ProfileStatsData.fromJson(const {'video_count': 7}),
                  ),
              },
            );
          });

          await repository.refreshStatsForPubkeys(pubkeys);

          expect(requests.map((keys) => keys.length), [100, 100, 50]);
          expect(requests.expand((keys) => keys), orderedEquals(pubkeys));
          for (final key in pubkeys) {
            expect(
              (await database.profileStatsDao.getStatsRaw(key))!.videoCount,
              7,
            );
          }
        },
      );

      test(
        'successful missing stats cache unknown values without erasing counts',
        () async {
          await database.profileStatsDao.upsertStats(
            pubkey: testPubkey,
            videoCount: 12,
          );
          when(() => api.getBulkProfiles(any())).thenAnswer(
            (_) async => const BulkProfilesResponse(profiles: {}),
          );
          await repository.refreshStatsForPubkeys([testPubkey, otherPubkey]);
          expect(
            (await database.profileStatsDao.getStatsRaw(
              testPubkey,
            ))!.videoCount,
            12,
          );
          final missing = await database.profileStatsDao.getStatsRaw(
            otherPubkey,
          );
          expect(missing, isNotNull);
          expect(missing!.videoCount, isNull);
          expect(missing.followerCount, isNull);
        },
      );

      test('refreshStatsForPubkeys skips empty inputs', () async {
        await repository.refreshStatsForPubkeys([]);
        verifyNever(() => api.getBulkProfiles(any()));
      });

      test('refreshStatsForPubkeys tolerates unavailable API', () async {
        when(() => api.isAvailable).thenReturn(false);
        await repository.refreshStatsForPubkeys([testPubkey]);
        expect(await database.profileStatsDao.getStatsRaw(testPubkey), isNull);
        verifyNever(() => api.getBulkProfiles(any()));
      });

      test('refreshStatsForPubkeys propagates API errors', () async {
        when(() => api.getBulkProfiles(any())).thenThrow(
          const FunnelcakeTimeoutException(),
        );

        await expectLater(
          repository.refreshStatsForPubkeys([testPubkey]),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
        expect(await database.profileStatsDao.getStatsRaw(testPubkey), isNull);
      });

      test(
        'refreshStatsForPubkeys caches unpublished stats and skips vanished',
        () async {
          when(() => api.getBulkProfiles(any())).thenAnswer(
            (_) async => BulkProfilesResponse(
              profiles: {
                testPubkey: UserProfileNotPublished(
                  pubkey: testPubkey,
                  stats: ProfileStatsData.fromJson(const {'video_count': 5}),
                ),
                otherPubkey: const UserProfileVanished(pubkey: otherPubkey),
              },
            ),
          );

          await repository.refreshStatsForPubkeys([testPubkey, otherPubkey]);

          expect(
            (await database.profileStatsDao.getStatsRaw(
              testPubkey,
            ))!.videoCount,
            5,
          );
          expect(
            await database.profileStatsDao.getStatsRaw(otherPubkey),
            isNull,
          );
        },
      );
    });

    group('getBulkProfilesFromApi', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
      });

      test('returns BulkProfilesResponse on success', () async {
        final testResponse = BulkProfilesResponse(
          profiles: {
            testPubkey: UserProfileFound(
              profile: UserProfileData.fromJson(testPubkey, const {
                'display_name': 'Test User',
                'picture': 'https://example.com/avatar.png',
              }),
            ),
          },
        );

        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getBulkProfiles([testPubkey]),
        ).thenAnswer((_) async => testResponse);

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repoWithFunnelcake.getBulkProfilesFromApi([
          testPubkey,
        ]);

        expect(result, isNotNull);
        expect(result!.profiles, hasLength(1));
        expect(result.profiles[testPubkey], isNotNull);
        verify(
          () => mockFunnelcakeClient.getBulkProfiles([testPubkey]),
        ).called(1);
      });

      test('returns null when client is not available', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repoWithFunnelcake.getBulkProfilesFromApi([
          testPubkey,
        ]);

        expect(result, isNull);
        verifyNever(() => mockFunnelcakeClient.getBulkProfiles(any()));
      });

      test('returns null when client is null', () async {
        final result = await profileRepository.getBulkProfilesFromApi([
          testPubkey,
        ]);

        expect(result, isNull);
      });

      test('propagates FunnelcakeApiException', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenThrow(
          const FunnelcakeApiException(
            message: 'Server error',
            statusCode: 500,
            url: 'https://example.com/api/users/bulk',
          ),
        );

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        expect(
          () => repoWithFunnelcake.getBulkProfilesFromApi([testPubkey]),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });

      test('propagates FunnelcakeTimeoutException', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getBulkProfiles(any()),
        ).thenThrow(const FunnelcakeTimeoutException());

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        expect(
          () => repoWithFunnelcake.getBulkProfilesFromApi([testPubkey]),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });
    });

    group('getSocialCounts', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
      });

      test('returns SocialCounts when client is available', () async {
        const expectedCounts = SocialCounts(
          pubkey: testPubkey,
          followerCount: 42,
          followingCount: 10,
        );

        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getSocialCounts(testPubkey),
        ).thenAnswer((_) async => expectedCounts);

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repoWithFunnelcake.getSocialCounts(testPubkey);

        expect(result, isNotNull);
        expect(result!.followerCount, 42);
        expect(result.followingCount, 10);
        verify(
          () => mockFunnelcakeClient.getSocialCounts(testPubkey),
        ).called(1);
      });

      test('returns null when client is null', () async {
        final result = await profileRepository.getSocialCounts(testPubkey);

        expect(result, isNull);
      });

      test('returns null when client is not available', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repoWithFunnelcake.getSocialCounts(testPubkey);

        expect(result, isNull);
        verifyNever(() => mockFunnelcakeClient.getSocialCounts(any()));
      });

      test('passes pubkey to client correctly', () async {
        // Uses the sibling otherPubkey constant defined in the parent group.
        const expectedCounts = SocialCounts(
          pubkey: otherPubkey,
          followerCount: 5,
          followingCount: 3,
        );

        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getSocialCounts(otherPubkey),
        ).thenAnswer((_) async => expectedCounts);

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repoWithFunnelcake.getSocialCounts(otherPubkey);

        expect(result, isNotNull);
        verify(
          () => mockFunnelcakeClient.getSocialCounts(otherPubkey),
        ).called(1);
        verifyNever(() => mockFunnelcakeClient.getSocialCounts(testPubkey));
      });

      test('propagates FunnelcakeApiException', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(() => mockFunnelcakeClient.getSocialCounts(any())).thenThrow(
          const FunnelcakeApiException(
            message: 'Server error',
            statusCode: 500,
            url: 'https://example.com/api/users/$testPubkey/social',
          ),
        );

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        expect(
          () => repoWithFunnelcake.getSocialCounts(testPubkey),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });
    });

    group('fetchBatchProfiles', () {
      const testPubkey2 =
          'b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3';
      const testPubkey3 =
          'c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4';

      late MockFunnelcakeApiClient mockFunnelcakeClient;

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();

        registerFallbackValue(<UserProfile>[]);
      });

      test('returns empty map for empty pubkeys', () async {
        final result = await profileRepository.fetchBatchProfiles(pubkeys: []);
        expect(result, isEmpty);
      });

      test('returns all from cache when all are cached', () async {
        final cached = UserProfile(
          pubkey: testPubkey,
          displayName: 'Cached',
          rawData: const {},
          createdAt: DateTime(2026),
          eventId: 'cached-event',
        );
        when(
          () => mockUserProfilesDao.getProfilesByPubkeys([testPubkey]),
        ).thenAnswer((_) async => [cached]);

        final result = await profileRepository.fetchBatchProfiles(
          pubkeys: [testPubkey],
        );

        expect(result, hasLength(1));
        expect(result[testPubkey]?.displayName, equals('Cached'));
        verifyNever(() => mockNostrClient.fetchProfile(any()));
      });

      test('filters blocked profiles when all results are cached', () async {
        final blocked = UserProfile(
          pubkey: testPubkey,
          displayName: 'Blocked Cached',
          rawData: const {},
          createdAt: DateTime(2026),
          eventId: 'blocked-cached-event',
        );
        final allowed = UserProfile(
          pubkey: testPubkey2,
          displayName: 'Allowed Cached',
          rawData: const {},
          createdAt: DateTime(2026),
          eventId: 'allowed-cached-event',
        );
        when(
          () => mockUserProfilesDao.getProfilesByPubkeys([
            testPubkey,
            testPubkey2,
          ]),
        ).thenAnswer((_) async => [blocked, allowed]);

        final repoWithBlockFilter = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          blockFilter: (pubkey) => pubkey == testPubkey,
        );

        final result = await repoWithBlockFilter.fetchBatchProfiles(
          pubkeys: [testPubkey, testPubkey2],
        );

        expect(result.containsKey(testPubkey), isFalse);
        expect(result[testPubkey2]?.displayName, equals('Allowed Cached'));
        verifyNever(() => mockNostrClient.fetchProfile(any()));
      });

      test(
        'returns uncached blocked profiles when the block filter is bypassed',
        () async {
          when(
            () => mockUserProfilesDao.getProfilesByPubkeys([testPubkey]),
          ).thenAnswer((_) async => []);
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getBulkProfiles([testPubkey]),
          ).thenAnswer(
            (_) async => BulkProfilesResponse(
              profiles: {
                testPubkey: UserProfileFound(
                  profile: UserProfileData.fromJson(testPubkey, const {
                    'display_name': 'Blocked API User',
                  }),
                ),
              },
            ),
          );
          when(
            () => mockUserProfilesDao.upsertProfiles(any()),
          ).thenAnswer(_batchUpsertResult);

          final repoWithBlockFilter = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            blockFilter: (pubkey) => pubkey == testPubkey,
          );

          final result = await repoWithBlockFilter.fetchBatchProfiles(
            pubkeys: [testPubkey],
            ignoreBlockFilter: true,
          );

          expect(result[testPubkey]?.displayName, equals('Blocked API User'));
          verifyNever(() => mockNostrClient.fetchProfile(any()));
        },
      );

      test('fetches uncached from Funnelcake API', () async {
        when(
          () => mockUserProfilesDao.getProfilesByPubkeys(any()),
        ).thenAnswer((_) async => []);
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer(
          (_) async => BulkProfilesResponse(
            profiles: {
              testPubkey: UserProfileFound(
                profile: UserProfileData.fromJson(testPubkey, const {
                  'display_name': 'API User',
                  'picture': 'https://example.com/pic.jpg',
                }),
              ),
            },
          ),
        );
        when(
          () => mockUserProfilesDao.upsertProfiles(any()),
        ).thenAnswer(_batchUpsertResult);

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repoWithFunnelcake.fetchBatchProfiles(
          pubkeys: [testPubkey],
        );

        expect(result, hasLength(1));
        expect(result[testPubkey]?.displayName, equals('API User'));
        verify(() => mockUserProfilesDao.upsertProfiles(any())).called(1);
      });

      test('falls back to relay for pubkeys not in cache or API', () async {
        final relayEvent = MockEvent();
        when(() => relayEvent.kind).thenReturn(0);
        when(() => relayEvent.pubkey).thenReturn(testPubkey);
        when(() => relayEvent.createdAt).thenReturn(1704067200);
        when(() => relayEvent.id).thenReturn(testEventId);
        when(
          () => relayEvent.content,
        ).thenReturn(jsonEncode({'display_name': 'Relay User'}));

        when(
          () => mockUserProfilesDao.getProfilesByPubkeys(any()),
        ).thenAnswer((_) async => []);
        when(
          () => mockNostrClient.fetchProfile(testPubkey),
        ).thenAnswer((_) async => relayEvent);
        when(
          () => mockNostrClient.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) async => <Event>[]);
        when(
          () => mockUserProfilesDao.upsertProfiles(any()),
        ).thenAnswer(_batchUpsertResult);

        final result = await profileRepository.fetchBatchProfiles(
          pubkeys: [testPubkey],
        );

        expect(result, hasLength(1));
        expect(result[testPubkey]?.displayName, equals('Relay User'));
      });

      test('combines cache, API, and relay results', () async {
        final cachedProfile = UserProfile(
          pubkey: testPubkey,
          displayName: 'Cached',
          rawData: const {},
          createdAt: DateTime(2026),
          eventId: 'cached-event',
        );

        when(
          () => mockUserProfilesDao.getProfilesByPubkeys(any()),
        ).thenAnswer((_) async => [cachedProfile]);
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer(
          (_) async => BulkProfilesResponse(
            profiles: {
              testPubkey2: UserProfileFound(
                profile: UserProfileData.fromJson(testPubkey2, const {
                  'display_name': 'API User',
                }),
              ),
            },
          ),
        );

        final relayEvent = MockEvent();
        when(() => relayEvent.kind).thenReturn(0);
        when(() => relayEvent.pubkey).thenReturn(testPubkey3);
        when(() => relayEvent.createdAt).thenReturn(1704067200);
        when(() => relayEvent.id).thenReturn(
          'd4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5',
        );
        when(
          () => relayEvent.content,
        ).thenReturn(jsonEncode({'display_name': 'Relay User'}));

        when(
          () => mockNostrClient.fetchProfile(testPubkey3),
        ).thenAnswer((_) async => relayEvent);
        when(
          () => mockNostrClient.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) async => <Event>[]);
        when(
          () => mockUserProfilesDao.upsertProfiles(any()),
        ).thenAnswer(_batchUpsertResult);

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repoWithFunnelcake.fetchBatchProfiles(
          pubkeys: [testPubkey, testPubkey2, testPubkey3],
        );

        expect(result, hasLength(3));
        expect(result[testPubkey]?.displayName, equals('Cached'));
        expect(result[testPubkey2]?.displayName, equals('API User'));
        expect(result[testPubkey3]?.displayName, equals('Relay User'));
      });

      test('handles API failure gracefully and falls back to relay', () async {
        final relayEvent = MockEvent();
        when(() => relayEvent.kind).thenReturn(0);
        when(() => relayEvent.pubkey).thenReturn(testPubkey);
        when(() => relayEvent.createdAt).thenReturn(1704067200);
        when(() => relayEvent.id).thenReturn(testEventId);
        when(
          () => relayEvent.content,
        ).thenReturn(jsonEncode({'display_name': 'Relay Fallback'}));

        when(
          () => mockUserProfilesDao.getProfilesByPubkeys(any()),
        ).thenAnswer((_) async => []);
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenThrow(
          const FunnelcakeApiException(
            message: 'Server error',
            statusCode: 500,
            url: 'https://example.com',
          ),
        );
        when(
          () => mockNostrClient.fetchProfile(testPubkey),
        ).thenAnswer((_) async => relayEvent);
        when(
          () => mockNostrClient.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) async => <Event>[]);
        when(
          () => mockUserProfilesDao.upsertProfiles(any()),
        ).thenAnswer(_batchUpsertResult);

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repoWithFunnelcake.fetchBatchProfiles(
          pubkeys: [testPubkey],
        );

        expect(result, hasLength(1));
        expect(result[testPubkey]?.displayName, equals('Relay Fallback'));
      });

      test('handles relay failure gracefully with partial results', () async {
        when(
          () => mockUserProfilesDao.getProfilesByPubkeys(any()),
        ).thenAnswer((_) async => []);
        when(
          () => mockNostrClient.fetchProfile(testPubkey),
        ).thenThrow(Exception('Relay error'));
        // Step 4 indexer fallback also calls queryEvents
        when(
          () => mockNostrClient.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) async => <Event>[]);

        final result = await profileRepository.fetchBatchProfiles(
          pubkeys: [testPubkey],
        );

        expect(result, isEmpty);
        expect(profileRepository.isConfirmedMissing(testPubkey), isFalse);
      });

      test(
        'handles uncaught relay Error gracefully with partial results',
        () async {
          final relayEvent = MockEvent();
          when(() => relayEvent.kind).thenReturn(0);
          when(() => relayEvent.pubkey).thenReturn(testPubkey2);
          when(() => relayEvent.createdAt).thenReturn(1704067200);
          when(() => relayEvent.id).thenReturn('relay_$testEventId');
          when(
            () => relayEvent.content,
          ).thenReturn(jsonEncode({'display_name': 'Relay User'}));

          when(
            () => mockUserProfilesDao.getProfilesByPubkeys(any()),
          ).thenAnswer((_) async => []);
          when(
            () => mockNostrClient.fetchProfile(testPubkey),
          ).thenThrow(StateError('Relay crashed'));
          when(
            () => mockNostrClient.fetchProfile(testPubkey2),
          ).thenAnswer((_) async => relayEvent);
          when(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => <Event>[]);
          when(
            () => mockUserProfilesDao.upsertProfiles(any()),
          ).thenAnswer(_batchUpsertResult);

          final result = await profileRepository.fetchBatchProfiles(
            pubkeys: [testPubkey, testPubkey2],
          );

          expect(result, hasLength(1));
          expect(result[testPubkey2]?.displayName, equals('Relay User'));
        },
      );

      test('falls back to indexer relay when step 3 returns nothing', () async {
        final indexerEvent = MockEvent();
        when(() => indexerEvent.kind).thenReturn(0);
        when(() => indexerEvent.pubkey).thenReturn(testPubkey);
        when(() => indexerEvent.createdAt).thenReturn(1704067200);
        when(() => indexerEvent.id).thenReturn(testEventId);
        when(
          () => indexerEvent.content,
        ).thenReturn(jsonEncode({'display_name': 'Indexer User'}));

        when(
          () => mockUserProfilesDao.getProfilesByPubkeys(any()),
        ).thenAnswer((_) async => []);
        // Step 3 returns null (no result)
        when(
          () => mockNostrClient.fetchProfile(testPubkey),
        ).thenAnswer((_) async => null);
        // Step 4 indexer fallback returns the profile
        when(
          () => mockNostrClient.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) async => [indexerEvent]);
        when(
          () => mockUserProfilesDao.upsertProfiles(any()),
        ).thenAnswer(_batchUpsertResult);

        final result = await profileRepository.fetchBatchProfiles(
          pubkeys: [testPubkey],
        );

        expect(result, hasLength(1));
        expect(result[testPubkey]?.displayName, equals('Indexer User'));
      });

      test('handles indexer relay failure gracefully', () async {
        when(
          () => mockUserProfilesDao.getProfilesByPubkeys(any()),
        ).thenAnswer((_) async => []);
        // Step 3 returns null
        when(
          () => mockNostrClient.fetchProfile(testPubkey),
        ).thenAnswer((_) async => null);
        // Step 4 indexer fallback throws
        when(
          () => mockNostrClient.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        ).thenThrow(Exception('Indexer error'));

        final result = await profileRepository.fetchBatchProfiles(
          pubkeys: [testPubkey],
        );

        expect(result, isEmpty);
        expect(profileRepository.isConfirmedMissing(testPubkey), isFalse);
      });

      test(
        'skips relay fallback for UserProfileNotPublished entries',
        () async {
          when(
            () => mockUserProfilesDao.getProfilesByPubkeys(any()),
          ).thenAnswer((_) async => []);
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer(
            (_) async => const BulkProfilesResponse(
              profiles: {
                testPubkey: UserProfileNotPublished(pubkey: testPubkey),
              },
            ),
          );

          final repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repoWithFunnelcake.fetchBatchProfiles(
            pubkeys: [testPubkey],
          );

          expect(result, isEmpty);
          expect(repoWithFunnelcake.isConfirmedMissing(testPubkey), isTrue);
          verifyNever(() => mockNostrClient.fetchProfile(any()));
          verifyNever(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          );
          verifyNever(() => mockUserProfilesDao.upsertProfiles(any()));
        },
      );

      test(
        'distinguishes confirmed absence from an omitted bulk result',
        () async {
          when(
            () => mockUserProfilesDao.getProfilesByPubkeys(any()),
          ).thenAnswer((_) async => []);
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer(
            (_) async => const BulkProfilesResponse(
              profiles: {
                testPubkey: UserProfileNotPublished(pubkey: testPubkey),
              },
            ),
          );
          when(
            () => mockNostrClient.fetchProfile(testPubkey2),
          ).thenAnswer((_) async => null);
          when(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => <Event>[]);

          final repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repoWithFunnelcake.fetchBatchProfiles(
            pubkeys: [testPubkey, testPubkey2],
          );

          expect(result, isEmpty);
          expect(repoWithFunnelcake.isConfirmedMissing(testPubkey), isTrue);
          expect(repoWithFunnelcake.isConfirmedMissing(testPubkey2), isFalse);
        },
      );

      test(
        'processes real profiles alongside UserProfileNotPublished entries',
        () async {
          when(
            () => mockUserProfilesDao.getProfilesByPubkeys(any()),
          ).thenAnswer((_) async => []);
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer(
            (_) async => BulkProfilesResponse(
              profiles: {
                testPubkey: UserProfileFound(
                  profile: UserProfileData.fromJson(testPubkey, const {
                    'display_name': 'Real User',
                  }),
                ),
                testPubkey2: const UserProfileNotPublished(pubkey: testPubkey2),
              },
            ),
          );
          when(
            () => mockUserProfilesDao.upsertProfiles(any()),
          ).thenAnswer(_batchUpsertResult);

          final repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repoWithFunnelcake.fetchBatchProfiles(
            pubkeys: [testPubkey, testPubkey2],
          );

          expect(result, hasLength(1));
          expect(result[testPubkey]?.displayName, equals('Real User'));
          expect(result.containsKey(testPubkey2), isFalse);
          verifyNever(() => mockNostrClient.fetchProfile(any()));
        },
      );

      test(
        'clears a stale confirmed-missing mark once a batch resolves the '
        'profile',
        () async {
          when(
            () => mockUserProfilesDao.getProfilesByPubkeys(any()),
          ).thenAnswer((_) async => []);
          when(
            () => mockUserProfilesDao.upsertProfiles(any()),
          ).thenAnswer(_batchUpsertResult);
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);

          var bulkCall = 0;
          when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer((
            _,
          ) async {
            bulkCall++;
            if (bulkCall == 1) {
              return const BulkProfilesResponse(
                profiles: {
                  testPubkey: UserProfileNotPublished(pubkey: testPubkey),
                },
              );
            }
            return BulkProfilesResponse(
              profiles: {
                testPubkey: UserProfileFound(
                  profile: UserProfileData.fromJson(testPubkey, const {
                    'display_name': 'Now Published',
                  }),
                ),
              },
            );
          });

          final repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          await repoWithFunnelcake.fetchBatchProfiles(pubkeys: [testPubkey]);
          expect(repoWithFunnelcake.isConfirmedMissing(testPubkey), isTrue);

          final second = await repoWithFunnelcake.fetchBatchProfiles(
            pubkeys: [testPubkey],
          );

          // The batch just resolved and cached a profile for this pubkey, so
          // the earlier absence verdict no longer describes the latest fetch.
          expect(second[testPubkey]?.displayName, equals('Now Published'));
          expect(repoWithFunnelcake.isConfirmedMissing(testPubkey), isFalse);
        },
      );

      test('evicts a vanished entry and skips relay fallback', () async {
        // The batch path is a second way into the cache, so it has to evict
        // on its own, and has to drop the pubkey from `remaining` or the
        // relay fallback below refills what was just deleted.
        final mockVanishedDao = MockVanishedProfilesDao();
        when(
          () => mockVanishedDao.markVanished(any()),
        ).thenAnswer((_) async {});
        when(
          () => mockUserProfilesDao.getProfilesByPubkeys(any()),
        ).thenAnswer((_) async => []);
        when(
          () => mockUserProfilesDao.deleteProfile(any()),
        ).thenAnswer((_) async => 1);
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer(
          (_) async => const BulkProfilesResponse(
            profiles: {testPubkey: UserProfileVanished(pubkey: testPubkey)},
          ),
        );

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
          vanishedProfilesDao: mockVanishedDao,
        );

        final result = await repoWithFunnelcake.fetchBatchProfiles(
          pubkeys: [testPubkey],
        );

        expect(result, isEmpty);
        expect(repoWithFunnelcake.isVanished(testPubkey), isTrue);
        expect(repoWithFunnelcake.isConfirmedMissing(testPubkey), isTrue);
        verify(() => mockVanishedDao.markVanished(testPubkey)).called(1);
        verify(() => mockUserProfilesDao.deleteProfile(testPubkey)).called(1);
        verifyNever(() => mockNostrClient.fetchProfile(any()));
        verifyNever(
          () => mockNostrClient.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        );
        verifyNever(() => mockUserProfilesDao.upsertProfiles(any()));
      });

      test('drops a known-vanished pubkey before the bulk request', () async {
        // Eviction leaves no cached row, so without this the pubkey rides in
        // every bulk request an inbox or feed prefetch makes and re-runs the
        // eviction each time.
        final mockVanishedDao = MockVanishedProfilesDao();
        when(
          mockVanishedDao.getAllPubkeys,
        ).thenAnswer((_) async => [testPubkey]);
        when(
          () => mockVanishedDao.markVanished(testPubkey),
        ).thenAnswer((_) async {});
        when(
          () => mockUserProfilesDao.deleteProfile(testPubkey),
        ).thenAnswer((_) async => 0);
        when(
          () => mockUserProfilesDao.getProfilesByPubkeys(any()),
        ).thenAnswer((_) async => []);
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getUserProfile(testPubkey),
        ).thenAnswer(
          (_) async => const UserProfileVanished(pubkey: testPubkey),
        );

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
          vanishedProfilesDao: mockVanishedDao,
        );
        await repoWithFunnelcake.loadVanishedPubkeys();

        final result = await repoWithFunnelcake.fetchBatchProfiles(
          pubkeys: [testPubkey],
        );

        expect(result, isEmpty);
        verifyNever(() => mockFunnelcakeClient.getBulkProfiles(any()));
        verifyNever(() => mockNostrClient.fetchProfile(any()));
      });

      test('does not batch-write when nothing was fetched', () async {
        final cached = UserProfile(
          pubkey: testPubkey,
          displayName: 'Cached',
          rawData: const {},
          createdAt: DateTime(2026),
          eventId: 'cached-event',
        );
        when(
          () => mockUserProfilesDao.getProfilesByPubkeys([testPubkey]),
        ).thenAnswer((_) async => [cached]);

        await profileRepository.fetchBatchProfiles(pubkeys: [testPubkey]);

        verifyNever(() => mockUserProfilesDao.upsertProfiles(any()));
      });

      test('picks newest profile per pubkey across sources', () async {
        // Connected relay returns older profile
        final olderEvent = MockEvent();
        when(() => olderEvent.kind).thenReturn(0);
        when(() => olderEvent.pubkey).thenReturn(testPubkey);
        when(() => olderEvent.createdAt).thenReturn(1704067200);
        when(() => olderEvent.id).thenReturn(testEventId);
        when(
          () => olderEvent.content,
        ).thenReturn(jsonEncode({'display_name': 'Old Name'}));

        // Indexer returns newer profile for same pubkey
        final newerEvent = MockEvent();
        when(() => newerEvent.kind).thenReturn(0);
        when(() => newerEvent.pubkey).thenReturn(testPubkey);
        when(() => newerEvent.createdAt).thenReturn(1704153600);
        when(() => newerEvent.id).thenReturn('newer_$testEventId');
        when(
          () => newerEvent.content,
        ).thenReturn(jsonEncode({'display_name': 'New Name'}));

        when(
          () => mockUserProfilesDao.getProfilesByPubkeys(any()),
        ).thenAnswer((_) async => []);
        when(
          () => mockNostrClient.fetchProfile(testPubkey),
        ).thenAnswer((_) async => olderEvent);
        when(
          () => mockNostrClient.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) async => [newerEvent]);
        when(
          () => mockUserProfilesDao.upsertProfiles(any()),
        ).thenAnswer(_batchUpsertResult);

        final result = await profileRepository.fetchBatchProfiles(
          pubkeys: [testPubkey],
        );

        expect(result, hasLength(1));
        expect(result[testPubkey]?.displayName, equals('New Name'));
      });

      test(
        'sends a single bulk API request for exactly maxBulkBatchSize '
        'uncached pubkeys',
        () async {
          final pubkeys = List.generate(
            ProfileApiCache.maxBulkBatchSize,
            (i) => i.toRadixString(16).padLeft(64, '0'),
          );
          final requestedBatches = <List<String>>[];

          when(
            () => mockUserProfilesDao.getProfilesByPubkeys(any()),
          ).thenAnswer((_) async => []);
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer((
            invocation,
          ) async {
            final batch = invocation.positionalArguments.first as List<String>;
            requestedBatches.add(batch);
            return BulkProfilesResponse(
              profiles: {
                for (final pk in batch)
                  pk: UserProfileFound(
                    profile: UserProfileData.fromJson(pk, {
                      'display_name': 'User $pk',
                    }),
                  ),
              },
            );
          });
          when(
            () => mockUserProfilesDao.upsertProfiles(any()),
          ).thenAnswer(_batchUpsertResult);

          final repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repoWithFunnelcake.fetchBatchProfiles(
            pubkeys: pubkeys,
          );

          expect(requestedBatches, hasLength(1));
          expect(
            requestedBatches.single,
            hasLength(ProfileApiCache.maxBulkBatchSize),
          );
          expect(result, hasLength(ProfileApiCache.maxBulkBatchSize));
          verifyNever(() => mockNostrClient.fetchProfile(any()));
          verifyNever(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          );
        },
      );

      test(
        'chunks uncached pubkeys larger than maxBulkBatchSize and merges '
        'results',
        () async {
          final pubkeys = List.generate(
            250,
            (i) => i.toRadixString(16).padLeft(64, '0'),
          );
          final requestedBatches = <List<String>>[];

          when(
            () => mockUserProfilesDao.getProfilesByPubkeys(any()),
          ).thenAnswer((_) async => []);
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer((
            invocation,
          ) async {
            final batch = invocation.positionalArguments.first as List<String>;
            requestedBatches.add(batch);
            return BulkProfilesResponse(
              profiles: {
                for (final pk in batch)
                  pk: UserProfileFound(
                    profile: UserProfileData.fromJson(pk, {
                      'display_name': 'API $pk',
                    }),
                  ),
              },
            );
          });
          when(
            () => mockUserProfilesDao.upsertProfiles(any()),
          ).thenAnswer(_batchUpsertResult);

          final repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repoWithFunnelcake.fetchBatchProfiles(
            pubkeys: pubkeys,
          );

          expect(requestedBatches.map((b) => b.length).toList(), [
            100,
            100,
            50,
          ]);
          expect(result, hasLength(250));
          for (final pk in pubkeys) {
            expect(result[pk]?.displayName, equals('API $pk'));
          }
          verifyNever(() => mockNostrClient.fetchProfile(any()));
          verifyNever(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          );
          final upserted =
              verify(
                    () => mockUserProfilesDao.upsertProfiles(captureAny()),
                  ).captured.single
                  as List<UserProfile>;
          expect(upserted, hasLength(250));
        },
      );

      test(
        'deduplicates pubkeys before chunking against maxBulkBatchSize',
        () async {
          final unique = List.generate(
            80,
            (i) => i.toRadixString(16).padLeft(64, '0'),
          );
          final duplicated = [...unique, ...unique];
          final requestedBatches = <List<String>>[];

          when(
            () => mockUserProfilesDao.getProfilesByPubkeys(any()),
          ).thenAnswer((_) async => []);
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer((
            invocation,
          ) async {
            final batch = invocation.positionalArguments.first as List<String>;
            requestedBatches.add(batch);
            return BulkProfilesResponse(
              profiles: {
                for (final pk in batch)
                  pk: UserProfileFound(
                    profile: UserProfileData.fromJson(pk, {
                      'display_name': 'Dedup $pk',
                    }),
                  ),
              },
            );
          });
          when(
            () => mockUserProfilesDao.upsertProfiles(any()),
          ).thenAnswer(_batchUpsertResult);

          final repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repoWithFunnelcake.fetchBatchProfiles(
            pubkeys: duplicated,
          );

          expect(requestedBatches, hasLength(1));
          expect(requestedBatches.single, equals(unique));
          expect(result, hasLength(80));
        },
      );

      test(
        'bounds concurrent bulk chunk requests for large batches',
        () async {
          final pubkeys = List.generate(
            500,
            (i) => i.toRadixString(16).padLeft(64, '0'),
          );
          var inFlight = 0;
          var peakInFlight = 0;
          final requestedSizes = <int>[];

          when(
            () => mockUserProfilesDao.getProfilesByPubkeys(any()),
          ).thenAnswer((_) async => []);
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer((
            invocation,
          ) async {
            inFlight++;
            if (inFlight > peakInFlight) peakInFlight = inFlight;
            await Future<void>.microtask(() {});
            final batch = invocation.positionalArguments.first as List<String>;
            requestedSizes.add(batch.length);
            inFlight--;
            return BulkProfilesResponse(
              profiles: {
                for (final pk in batch)
                  pk: UserProfileFound(
                    profile: UserProfileData.fromJson(pk, {
                      'display_name': 'Large $pk',
                    }),
                  ),
              },
            );
          });
          when(
            () => mockUserProfilesDao.upsertProfiles(any()),
          ).thenAnswer(_batchUpsertResult);

          final repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repoWithFunnelcake.fetchBatchProfiles(
            pubkeys: pubkeys,
          );

          expect(requestedSizes, [100, 100, 100, 100, 100]);
          expect(peakInFlight, equals(4));
          expect(result, hasLength(500));
          verifyNever(() => mockNostrClient.fetchProfile(any()));
        },
      );

      test(
        'retains successful chunks and falls back to relays only for failed '
        'chunk',
        () async {
          final pubkeys = List.generate(
            250,
            (i) => i.toRadixString(16).padLeft(64, '0'),
          );
          final failedChunkPubkeys = pubkeys.sublist(100, 200).toSet();
          final relayRequested = <String>[];

          when(
            () => mockUserProfilesDao.getProfilesByPubkeys(any()),
          ).thenAnswer((_) async => []);
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer((
            invocation,
          ) async {
            final batch = invocation.positionalArguments.first as List<String>;
            if (failedChunkPubkeys.contains(batch.first)) {
              throw const FunnelcakeApiException(
                message: 'Server error',
                statusCode: 500,
                url: 'https://api.divine.video/api/users/bulk',
              );
            }
            return BulkProfilesResponse(
              profiles: {
                for (final pk in batch)
                  pk: UserProfileFound(
                    profile: UserProfileData.fromJson(pk, {
                      'display_name': 'REST $pk',
                    }),
                  ),
              },
            );
          });
          when(() => mockNostrClient.fetchProfile(any())).thenAnswer((
            invocation,
          ) async {
            final pk = invocation.positionalArguments.first as String;
            relayRequested.add(pk);
            final event = MockEvent();
            when(() => event.kind).thenReturn(0);
            when(() => event.pubkey).thenReturn(pk);
            when(() => event.createdAt).thenReturn(1704067200);
            when(() => event.id).thenReturn('relay_$pk');
            when(
              () => event.content,
            ).thenReturn(jsonEncode({'display_name': 'Relay $pk'}));
            return event;
          });
          when(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => <Event>[]);
          when(
            () => mockUserProfilesDao.upsertProfiles(any()),
          ).thenAnswer(_batchUpsertResult);

          final repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repoWithFunnelcake.fetchBatchProfiles(
            pubkeys: pubkeys,
          );

          expect(result, hasLength(250));
          expect(relayRequested.toSet(), equals(failedChunkPubkeys));
          for (final pk in pubkeys) {
            final expectedPrefix = failedChunkPubkeys.contains(pk)
                ? 'Relay '
                : 'REST ';
            expect(result[pk]?.displayName, equals('$expectedPrefix$pk'));
          }
        },
      );

      test(
        'keeps dispatching remaining chunks after a 429 rate limit so only '
        'the failed chunk falls back to relays',
        () async {
          final pubkeys = List.generate(
            500,
            (i) => i.toRadixString(16).padLeft(64, '0'),
          );
          final chunk0First = pubkeys[0];
          final dispatchedBatches = <List<String>>[];
          final relayRequested = <String>[];
          final releaseOtherChunks = Completer<void>();
          final waveStarted = Completer<void>();

          when(
            () => mockUserProfilesDao.getProfilesByPubkeys(any()),
          ).thenAnswer((_) async => []);
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer((
            invocation,
          ) async {
            final batch = invocation.positionalArguments.first as List<String>;
            dispatchedBatches.add(batch);
            if (dispatchedBatches.length == 4 && !waveStarted.isCompleted) {
              waveStarted.complete();
            }
            if (batch.first == chunk0First) {
              throw const FunnelcakeApiException(
                message: 'Too Many Requests',
                statusCode: 429,
                url: 'https://api.divine.video/api/users/bulk',
              );
            }
            await releaseOtherChunks.future;
            return BulkProfilesResponse(
              profiles: {
                for (final pk in batch)
                  pk: UserProfileFound(
                    profile: UserProfileData.fromJson(pk, {
                      'display_name': 'REST $pk',
                    }),
                  ),
              },
            );
          });
          when(() => mockNostrClient.fetchProfile(any())).thenAnswer((
            invocation,
          ) async {
            final pk = invocation.positionalArguments.first as String;
            relayRequested.add(pk);
            return null;
          });
          when(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => <Event>[]);
          when(
            () => mockUserProfilesDao.upsertProfiles(any()),
          ).thenAnswer(_batchUpsertResult);

          final repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final resultFuture = repoWithFunnelcake.fetchBatchProfiles(
            pubkeys: pubkeys,
          );
          await waveStarted.future;
          await pumpEventQueue();
          releaseOtherChunks.complete();
          final result = await resultFuture;

          // All 5 chunks are dispatched so a 429 on chunk 0 does not push
          // chunk 4 into unbatched per-pubkey relay queries.
          expect(dispatchedBatches, hasLength(5));
          // Chunks 1..4 (400 pubkeys) succeed from REST.
          expect(result, hasLength(400));
          // Only chunk 0 (failed with 429) falls back to relays.
          expect(relayRequested, hasLength(100));
          expect(
            relayRequested.toSet(),
            equals(pubkeys.sublist(0, 100).toSet()),
          );
        },
      );

      test(
        'keeps storing later rows and chunks after a stats write fails, and '
        'keeps a later erased account away from relays',
        () async {
          final pubkeys = List.generate(
            102,
            (i) => i.toRadixString(16).padLeft(64, '0'),
          );
          final failing = pubkeys[0];
          final laterInChunk = pubkeys[1];
          final vanished = pubkeys[100];
          final laterChunk = pubkeys[101];
          final mockStatsDao = MockProfileStatsDao();
          final mockVanishedDao = MockVanishedProfilesDao();

          when(
            () => mockUserProfilesDao.getProfilesByPubkeys(any()),
          ).thenAnswer((_) async => []);
          when(
            () => mockUserProfilesDao.upsertProfiles(any()),
          ).thenAnswer(_batchUpsertResult);
          when(
            () => mockUserProfilesDao.deleteProfile(any()),
          ).thenAnswer((_) async => 1);
          when(
            () => mockVanishedDao.markVanished(any()),
          ).thenAnswer((_) async {});
          when(
            () => mockVanishedDao.clearVanished(any()),
          ).thenAnswer((_) async => 0);
          when(
            () => mockStatsDao.deleteStats(any()),
          ).thenAnswer((_) async => 1);
          when(
            () => mockStatsDao.upsertStats(
              pubkey: any(named: 'pubkey'),
              videoCount: any(named: 'videoCount'),
              followerCount: any(named: 'followerCount'),
              followingCount: any(named: 'followingCount'),
              totalViews: any(named: 'totalViews'),
              totalLikes: any(named: 'totalLikes'),
            ),
          ).thenAnswer((invocation) async {
            if (invocation.namedArguments[#pubkey] == failing) {
              throw Exception('database is locked');
            }
          });
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer((
            invocation,
          ) async {
            final batch = invocation.positionalArguments.first as List<String>;
            return BulkProfilesResponse(
              profiles: {
                for (final pk in batch)
                  pk: pk == vanished
                      ? UserProfileVanished(pubkey: pk)
                      : UserProfileFound(
                          profile: UserProfileData.fromJson(pk, {
                            'display_name': 'REST $pk',
                          }),
                          social: const ProfileSocialData(
                            followerCount: 5,
                            followingCount: 3,
                          ),
                        ),
              },
            );
          });
          when(() => mockNostrClient.fetchProfile(any())).thenAnswer((
            invocation,
          ) async {
            final pk = invocation.positionalArguments.first as String;
            final event = MockEvent();
            when(() => event.kind).thenReturn(0);
            when(() => event.pubkey).thenReturn(pk);
            when(() => event.createdAt).thenReturn(1704067200);
            when(() => event.id).thenReturn('relay_$pk');
            when(
              () => event.content,
            ).thenReturn(jsonEncode({'display_name': 'Relay $pk'}));
            return event;
          });
          when(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => <Event>[]);

          final repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            profileStatsDao: mockStatsDao,
            funnelcakeApiClient: mockFunnelcakeClient,
            vanishedProfilesDao: mockVanishedDao,
          );

          final result = await repoWithFunnelcake.fetchBatchProfiles(
            pubkeys: pubkeys,
          );

          expect(result[failing]?.displayName, equals('Relay $failing'));
          expect(
            result[laterInChunk]?.displayName,
            equals('REST $laterInChunk'),
          );
          expect(result[laterChunk]?.displayName, equals('REST $laterChunk'));
          expect(result.containsKey(vanished), isFalse);
          expect(repoWithFunnelcake.isVanished(vanished), isTrue);
          verify(() => mockVanishedDao.markVanished(vanished)).called(1);
          verify(() => mockNostrClient.fetchProfile(failing)).called(1);
          verifyNever(() => mockNostrClient.fetchProfile(laterInChunk));
          verifyNever(() => mockNostrClient.fetchProfile(vanished));
          verifyNever(() => mockNostrClient.fetchProfile(laterChunk));
        },
      );

      test(
        'keeps an erased account away from relays when recording its '
        'eviction fails',
        () async {
          final vanished = 'a' * 64;
          final mockVanishedDao = MockVanishedProfilesDao();

          when(
            () => mockUserProfilesDao.getProfilesByPubkeys(any()),
          ).thenAnswer((_) async => []);
          when(
            () => mockUserProfilesDao.upsertProfiles(any()),
          ).thenAnswer(_batchUpsertResult);
          when(
            () => mockVanishedDao.markVanished(any()),
          ).thenAnswer((_) async => throw Exception('database is locked'));
          when(
            () => mockUserProfilesDao.deleteProfile(vanished),
          ).thenAnswer((_) async => 1);
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer(
            (_) async => BulkProfilesResponse(
              profiles: {vanished: UserProfileVanished(pubkey: vanished)},
            ),
          );
          when(() => mockNostrClient.fetchProfile(any())).thenAnswer((
            invocation,
          ) async {
            final pk = invocation.positionalArguments.first as String;
            final event = MockEvent();
            when(() => event.kind).thenReturn(0);
            when(() => event.pubkey).thenReturn(pk);
            when(() => event.createdAt).thenReturn(1704067200);
            when(() => event.id).thenReturn('relay_$pk');
            when(
              () => event.content,
            ).thenReturn(jsonEncode({'display_name': 'Relay $pk'}));
            return event;
          });
          when(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => <Event>[]);

          final repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            vanishedProfilesDao: mockVanishedDao,
          );

          final result = await repoWithFunnelcake.fetchBatchProfiles(
            pubkeys: [vanished],
          );

          expect(result, isEmpty);
          expect(repoWithFunnelcake.isVanished(vanished), isTrue);
          verify(() => mockVanishedDao.markVanished(vanished)).called(1);
          verify(() => mockUserProfilesDao.deleteProfile(vanished)).called(1);
          verifyNever(() => mockNostrClient.fetchProfile(any()));
          verifyNever(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          );
        },
      );

      test(
        'keeps dispatching chunks after a chunk fails with a server error',
        () async {
          final pubkeys = List.generate(
            500,
            (i) => i.toRadixString(16).padLeft(64, '0'),
          );
          final chunk0First = pubkeys[0];
          final dispatchedBatches = <List<String>>[];
          final relayRequested = <String>[];
          final releaseOtherChunks = Completer<void>();
          final waveStarted = Completer<void>();

          when(
            () => mockUserProfilesDao.getProfilesByPubkeys(any()),
          ).thenAnswer((_) async => []);
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer((
            invocation,
          ) async {
            final batch = invocation.positionalArguments.first as List<String>;
            dispatchedBatches.add(batch);
            if (dispatchedBatches.length == 4 && !waveStarted.isCompleted) {
              waveStarted.complete();
            }
            if (batch.first == chunk0First) {
              throw const FunnelcakeApiException(
                message: 'Server error',
                statusCode: 500,
                url: 'https://api.divine.video/api/users/bulk',
              );
            }
            await releaseOtherChunks.future;
            return BulkProfilesResponse(
              profiles: {
                for (final pk in batch)
                  pk: UserProfileFound(
                    profile: UserProfileData.fromJson(pk, {
                      'display_name': 'REST $pk',
                    }),
                  ),
              },
            );
          });
          when(() => mockNostrClient.fetchProfile(any())).thenAnswer((
            invocation,
          ) async {
            relayRequested.add(invocation.positionalArguments.first as String);
            return null;
          });
          when(
            () => mockNostrClient.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => <Event>[]);
          when(
            () => mockUserProfilesDao.upsertProfiles(any()),
          ).thenAnswer(_batchUpsertResult);

          final repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final resultFuture = repoWithFunnelcake.fetchBatchProfiles(
            pubkeys: pubkeys,
          );
          await waveStarted.future;
          await pumpEventQueue();
          releaseOtherChunks.complete();
          final result = await resultFuture;

          // The worker that saw the 500 continues to chunk 4, so only chunk 0
          // falls back.
          expect(dispatchedBatches, hasLength(5));
          expect(result, hasLength(400));
          expect(
            relayRequested.toSet(),
            equals(pubkeys.sublist(0, 100).toSet()),
          );
        },
      );

      test('ignores bulk rows for pubkeys it did not request', () async {
        final requested = 'a' * 64;
        final unrequestedFound = 'd' * 64;
        final unrequestedVanished = 'e' * 64;
        final mockVanishedDao = MockVanishedProfilesDao();

        when(
          () => mockVanishedDao.markVanished(any()),
        ).thenAnswer((_) async {});
        when(
          () => mockVanishedDao.clearVanished(any()),
        ).thenAnswer((_) async => 0);
        when(
          () => mockUserProfilesDao.getProfilesByPubkeys(any()),
        ).thenAnswer((_) async => []);
        when(
          () => mockUserProfilesDao.deleteProfile(any()),
        ).thenAnswer((_) async => 1);
        when(
          () => mockUserProfilesDao.upsertProfiles(any()),
        ).thenAnswer(_batchUpsertResult);
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer(
          (_) async => BulkProfilesResponse(
            profiles: {
              for (final pk in [requested, unrequestedFound])
                pk: UserProfileFound(
                  profile: UserProfileData.fromJson(pk, {
                    'display_name': 'REST $pk',
                  }),
                ),
              unrequestedVanished: UserProfileVanished(
                pubkey: unrequestedVanished,
              ),
            },
          ),
        );

        final repoWithFunnelcake = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          funnelcakeApiClient: mockFunnelcakeClient,
          vanishedProfilesDao: mockVanishedDao,
        );

        final result = await repoWithFunnelcake.fetchBatchProfiles(
          pubkeys: [requested],
        );

        expect(result.keys, equals([requested]));
        expect(repoWithFunnelcake.isVanished(unrequestedVanished), isFalse);
        verifyNever(() => mockVanishedDao.markVanished(unrequestedVanished));
        final cached =
            verify(
                  () => mockUserProfilesDao.upsertProfiles(captureAny()),
                ).captured.single
                as List<UserProfile>;
        expect(cached.map((profile) => profile.pubkey), equals([requested]));
      });

      test(
        "reads each chunk's rows only for the pubkeys that chunk requested",
        () async {
          final pubkeys = List.generate(
            101,
            (i) => i.toRadixString(16).padLeft(64, '0'),
          );
          final firstChunk = pubkeys.sublist(0, 100);
          final erased = pubkeys[100];
          final mockVanishedDao = MockVanishedProfilesDao();

          when(
            () => mockVanishedDao.markVanished(any()),
          ).thenAnswer((_) async {});
          when(
            () => mockVanishedDao.clearVanished(any()),
          ).thenAnswer((_) async => 0);
          when(
            () => mockUserProfilesDao.getProfilesByPubkeys(any()),
          ).thenAnswer((_) async => []);
          when(
            () => mockUserProfilesDao.deleteProfile(any()),
          ).thenAnswer((_) async => 1);
          when(
            () => mockUserProfilesDao.upsertProfiles(any()),
          ).thenAnswer(_batchUpsertResult);
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer((
            invocation,
          ) async {
            final batch = invocation.positionalArguments.first as List<String>;
            if (batch.contains(erased)) {
              return BulkProfilesResponse(
                profiles: {erased: UserProfileVanished(pubkey: erased)},
              );
            }
            // The first chunk's answer also carries a row for a pubkey that
            // belongs to the second chunk.
            return BulkProfilesResponse(
              profiles: {
                for (final pk in [...batch, erased])
                  pk: UserProfileFound(
                    profile: UserProfileData.fromJson(pk, {
                      'display_name': 'REST $pk',
                    }),
                  ),
              },
            );
          });

          final repoWithFunnelcake = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            vanishedProfilesDao: mockVanishedDao,
          );

          final result = await repoWithFunnelcake.fetchBatchProfiles(
            pubkeys: pubkeys,
          );

          expect(result.keys, unorderedEquals(firstChunk));
          expect(repoWithFunnelcake.isVanished(erased), isTrue);
          verify(() => mockVanishedDao.markVanished(erased)).called(1);
          verifyNever(() => mockVanishedDao.clearVanished(erased));
        },
      );

      test(
        'keeps an erasure learned by a second repository during a batch',
        () async {
          final database = AppDatabase.test(NativeDatabase.memory());
          addTearDown(database.close);
          final pubkeys = List.generate(
            101,
            (i) => (i + 10).toRadixString(16).padLeft(64, '0'),
          );
          final erased = pubkeys.first;
          final releaseSibling = Completer<void>();
          final siblingRequested = Completer<void>();
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer((
            invocation,
          ) async {
            final batch = invocation.positionalArguments.first as List<String>;
            if (batch.length == 1 && batch.single.toLowerCase() == erased) {
              return BulkProfilesResponse(
                profiles: {erased: UserProfileVanished(pubkey: erased)},
              );
            }
            if (batch.contains(pubkeys.last)) {
              siblingRequested.complete();
              await releaseSibling.future;
            }
            return BulkProfilesResponse(
              profiles: {
                for (final pubkey in batch)
                  pubkey.toLowerCase(): UserProfileFound(
                    profile: UserProfileData.fromJson(
                      pubkey.toLowerCase(),
                      const {'name': 'Creator'},
                    ),
                  ),
              },
            );
          });
          final vanishState = ProfileVanishState();
          ProfileRepository repository() => ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: database.userProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            vanishedProfilesDao: database.vanishedProfilesDao,
            vanishState: vanishState,
          );
          final batchReader = repository();
          final singleReader = repository();
          final pending = batchReader.fetchBatchProfiles(
            pubkeys: [
              pubkeys.first,
              pubkeys[1].toUpperCase(),
              ...pubkeys.skip(2),
            ],
          );
          await siblingRequested.future;
          final erasedResult = await singleReader.fetchBatchProfiles(
            pubkeys: [erased],
          );
          expect(erasedResult, isEmpty);
          releaseSibling.complete();
          final profiles = await pending;

          expect(profiles.containsKey(erased), isFalse);
          expect(profiles, hasLength(100));
          expect(profiles.containsKey(pubkeys[1]), isTrue);
          expect(await database.vanishedProfilesDao.isVanished(erased), isTrue);
        },
      );

      test(
        'a pending single lookup preserves a newer erasure from another repo',
        () async {
          final database = AppDatabase.test(NativeDatabase.memory());
          addTearDown(database.close);
          final api = MockFunnelcakeApiClient();
          when(() => api.isAvailable).thenReturn(true);
          final state = ProfileVanishState();
          final profileCache = ProfileApiCache(client: api);
          addTearDown(profileCache.dispose);
          final key = 'a' * 64;
          final lookupStarted = Completer<void>();
          final releaseLookup = Completer<void>();
          when(() => api.getUserProfile(key)).thenAnswer((_) async {
            lookupStarted.complete();
            await releaseLookup.future;
            return UserProfileFound(
              profile: UserProfileData.fromJson(key, const {
                'name': 'Old display',
              }),
            );
          });
          when(() => api.getBulkProfiles(any())).thenAnswer(
            (_) async => BulkProfilesResponse(
              profiles: {key: UserProfileVanished(pubkey: key)},
            ),
          );
          ProfileRepository repository() => ProfileRepository(
            nostrClient: MockNostrClient(),
            userProfilesDao: database.userProfilesDao,
            httpClient: MockHttpClient(),
            funnelcakeApiClient: api,
            profileApiCache: profileCache,
            vanishedProfilesDao: database.vanishedProfilesDao,
            vanishState: state,
          );
          final read = repository();
          final write = repository();
          await Future.wait([
            read.loadVanishedPubkeys(),
            write.loadVanishedPubkeys(),
          ]);
          final pending = read.fetchFreshProfile(pubkey: key);
          await lookupStarted.future;
          expect(await write.fetchBatchProfiles(pubkeys: [key]), isEmpty);
          expect(write.isVanished(key), isTrue);
          expect(read.isVanished(key), isTrue);
          expect(await database.vanishedProfilesDao.isVanished(key), isTrue);
          releaseLookup.complete();
          final result = await pending;
          expect(
            [
              write.isVanished(key),
              read.isVanished(key),
              await database.vanishedProfilesDao.isVanished(key),
              (await database.userProfilesDao.getProfile(key)) == null,
              result == null,
            ],
            [true, true, true, true, true],
          );
        },
      );

      test(
        'an erasure recheck cannot use an older bulk response',
        () async {
          final database = AppDatabase.test(NativeDatabase.memory());
          addTearDown(database.close);
          final api = MockFunnelcakeApiClient();
          when(() => api.isAvailable).thenReturn(true);
          final state = ProfileVanishState();
          final profileCache = ProfileApiCache(client: api);
          addTearDown(profileCache.dispose);
          final key = 'a' * 64;
          final lookupStarted = Completer<void>();
          final releaseLookup = Completer<void>();
          var calls = 0;
          when(() => api.getBulkProfiles(any())).thenAnswer((_) async {
            calls++;
            if (calls > 1) {
              return BulkProfilesResponse(
                profiles: {key: UserProfileVanished(pubkey: key)},
              );
            }
            lookupStarted.complete();
            await releaseLookup.future;
            return BulkProfilesResponse(
              profiles: {
                key: UserProfileFound(
                  profile: UserProfileData.fromJson(key, const {
                    'name': 'Old display',
                  }),
                ),
              },
            );
          });
          ProfileRepository repository() => ProfileRepository(
            nostrClient: MockNostrClient(),
            userProfilesDao: database.userProfilesDao,
            httpClient: MockHttpClient(),
            funnelcakeApiClient: api,
            profileApiCache: profileCache,
            vanishedProfilesDao: database.vanishedProfilesDao,
            vanishState: state,
          );
          final read = repository();
          final write = repository();
          await Future.wait([
            read.loadVanishedPubkeys(),
            write.loadVanishedPubkeys(),
          ]);
          final pending = read.fetchBatchProfiles(pubkeys: [key]);
          await lookupStarted.future;
          expect(await write.fetchBatchProfiles(pubkeys: [key]), isEmpty);
          expect(write.isVanished(key), isTrue);
          expect(read.isVanished(key), isTrue);
          expect(await database.vanishedProfilesDao.isVanished(key), isTrue);
          expect(await read.fetchFreshProfile(pubkey: key), isNull);
          releaseLookup.complete();
          final result = await pending;
          await pumpEventQueue();
          expect(
            [
              write.isVanished(key),
              read.isVanished(key),
              await database.vanishedProfilesDao.isVanished(key),
              (await database.userProfilesDao.getProfile(key)) == null,
              result.isEmpty,
            ],
            [true, true, true, true, true],
          );
        },
      );

      test('preserves an erasure learned before a raw profile retry', () async {
        final database = AppDatabase.test(NativeDatabase.memory());
        addTearDown(database.close);
        final api = MockFunnelcakeApiClient();
        final nostr = MockNostrClient();
        when(() => api.isAvailable).thenReturn(true);
        final state = ProfileVanishState();
        final profileCache = ProfileApiCache(client: api);
        addTearDown(profileCache.dispose);
        final key = 'a' * 64;
        final lookupStarted = Completer<void>();
        final releaseLookup = Completer<void>();
        final relayStarted = Completer<void>();
        final releaseRelay = Completer<void>();
        registerFallbackValue(<Filter>[]);
        var relayCount = 0;
        when(
          () => nostr.readCurrentVersion(
            kind: 0,
            pubkey: any(named: 'pubkey'),
            extraRelays: any(named: 'extraRelays'),
          ),
        ).thenAnswer((_) async {
          relayCount++;
          if (relayCount == 1) {
            relayStarted.complete();
            await releaseRelay.future;
          }
          return const CurrentVersionAbsent();
        });
        when(
          () => nostr.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: false,
          ),
        ).thenAnswer((_) async => []);
        var calls = 0;
        when(() => api.getUserProfile(key)).thenAnswer((_) async => null);
        when(() => api.getBulkProfiles(any())).thenAnswer((_) async {
          if (++calls > 1) {
            return BulkProfilesResponse(
              profiles: {key: UserProfileVanished(pubkey: key)},
            );
          }
          lookupStarted.complete();
          await releaseLookup.future;
          return BulkProfilesResponse(
            profiles: {
              key: UserProfileFound(
                profile: UserProfileData.fromJson(key, const {
                  'name': 'Old display',
                }),
              ),
            },
          );
        });
        ProfileRepository repository() => ProfileRepository(
          nostrClient: nostr,
          userProfilesDao: database.userProfilesDao,
          httpClient: MockHttpClient(),
          funnelcakeApiClient: api,
          profileApiCache: profileCache,
          vanishedProfilesDao: database.vanishedProfilesDao,
          vanishState: state,
        );
        final read = repository();
        final write = repository();
        await Future.wait([
          read.loadVanishedPubkeys(),
          write.loadVanishedPubkeys(),
        ]);
        final raw = read.readFreshProfile(
          pubkey: key,
          requireRawKind0: true,
          rawKind0RetryDelays: const [Duration.zero],
        );
        await relayStarted.future.timeout(const Duration(seconds: 5));
        final pending = read.fetchBatchProfiles(pubkeys: [key]);
        await lookupStarted.future;
        expect(await write.fetchBatchProfiles(pubkeys: [key]), isEmpty);
        expect(write.isVanished(key), isTrue);
        expect(read.isVanished(key), isTrue);
        expect(await database.vanishedProfilesDao.isVanished(key), isTrue);
        releaseRelay.complete();
        await pumpEventQueue();
        releaseLookup.complete();
        final result = await pending;
        await raw;
        expect(
          [
            write.isVanished(key),
            read.isVanished(key),
            await database.vanishedProfilesDao.isVanished(key),
            (await database.userProfilesDao.getProfile(key)) == null,
            result.isEmpty,
          ],
          [true, true, true, true, true],
        );
      });

      for (final firstChunk in ['found', 'omitted', 'failed']) {
        test(
          'keeps an account erased while a slower chunk waits ($firstChunk)',
          () async {
            final pubkeys = List.generate(
              101,
              (i) => i.toRadixString(16).padLeft(64, '0'),
            );
            final erased = pubkeys.first;
            final secondChunkStarted = Completer<void>();
            final releaseSecondChunk = Completer<void>();
            final mockVanishedDao = MockVanishedProfilesDao();

            when(
              () => mockVanishedDao.markVanished(any()),
            ).thenAnswer((_) async {});
            when(
              () => mockVanishedDao.clearVanished(any()),
            ).thenAnswer((_) async => 0);
            when(
              () => mockUserProfilesDao.getProfilesByPubkeys(any()),
            ).thenAnswer((_) async => []);
            when(
              () => mockUserProfilesDao.deleteProfile(any()),
            ).thenAnswer((_) async => 1);
            when(
              () => mockUserProfilesDao.upsertProfiles(any()),
            ).thenAnswer(_batchUpsertResult);
            final staleEvent = MockEvent();
            when(() => staleEvent.kind).thenReturn(0);
            when(() => staleEvent.pubkey).thenReturn(erased);
            when(() => staleEvent.createdAt).thenReturn(1704067200);
            when(() => staleEvent.id).thenReturn('relay_$erased');
            when(
              () => staleEvent.content,
            ).thenReturn(jsonEncode({'display_name': 'Stale Relay Profile'}));
            when(
              () => mockNostrClient.fetchProfile(any()),
            ).thenAnswer((_) async => null);
            when(
              () => mockNostrClient.fetchProfile(erased),
            ).thenAnswer((_) async => staleEvent);
            when(
              () => mockNostrClient.queryEvents(
                any(),
                tempRelays: any(named: 'tempRelays'),
                useCache: any(named: 'useCache'),
              ),
            ).thenAnswer((_) async => <Event>[]);
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(() => mockFunnelcakeClient.getBulkProfiles(any())).thenAnswer((
              invocation,
            ) async {
              final batch =
                  invocation.positionalArguments.first as List<String>;
              // The single fetch that runs while the batch waits learns the
              // account was erased.
              if (batch.length == 1 && batch.single == erased) {
                return BulkProfilesResponse(
                  profiles: {erased: UserProfileVanished(pubkey: erased)},
                );
              }
              if (!batch.contains(erased)) {
                secondChunkStarted.complete();
                await releaseSecondChunk.future;
              } else if (firstChunk == 'failed') {
                throw Exception('REST chunk failed');
              }
              return BulkProfilesResponse(
                profiles: {
                  for (final pk in batch)
                    if (firstChunk != 'omitted' || pk != erased)
                      pk: UserProfileFound(
                        profile: UserProfileData.fromJson(pk, {
                          'display_name': 'REST $pk',
                        }),
                      ),
                },
              );
            });

            final repoWithFunnelcake = ProfileRepository(
              nostrClient: mockNostrClient,
              userProfilesDao: mockUserProfilesDao,
              httpClient: mockHttpClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              vanishedProfilesDao: mockVanishedDao,
            );

            final pending = repoWithFunnelcake.fetchBatchProfiles(
              pubkeys: pubkeys,
            );
            await secondChunkStarted.future;
            await pumpEventQueue();
            final single = await repoWithFunnelcake.fetchBatchProfiles(
              pubkeys: [erased],
            );
            expect(single, isEmpty);
            releaseSecondChunk.complete();
            final result = await pending;

            expect(result.containsKey(pubkeys.last), isTrue);
            expect(result, hasLength(firstChunk == 'failed' ? 1 : 100));
            expect(result.containsKey(erased), isFalse);
            expect(repoWithFunnelcake.isVanished(erased), isTrue);
            verifyNever(() => mockVanishedDao.clearVanished(erased));
            verifyNever(() => mockNostrClient.fetchProfile(erased));
            final cached = verify(
              () => mockUserProfilesDao.upsertProfiles(captureAny()),
            ).captured.expand((call) => call as List<UserProfile>);
            expect(
              cached.map((profile) => profile.pubkey),
              isNot(contains(erased)),
            );
          },
        );
      }

      test(
        'marks an erasure from a finished chunk while a slower chunk waits',
        () async {
          final database = AppDatabase.test(NativeDatabase.memory());
          addTearDown(database.close);
          final api = MockFunnelcakeApiClient();
          final nostr = MockNostrClient();
          final pubkeys = List.generate(
            101,
            (i) => (i + 10).toRadixString(16).padLeft(64, '0'),
          );
          final erased = pubkeys.first;
          final siblingRequested = Completer<void>();
          final releaseSibling = Completer<void>();
          final staleEvent = MockEvent();
          when(() => staleEvent.kind).thenReturn(0);
          when(() => staleEvent.pubkey).thenReturn(erased);
          when(() => staleEvent.createdAt).thenReturn(1704067200);
          when(() => staleEvent.id).thenReturn('relay_$erased');
          when(
            () => staleEvent.content,
          ).thenReturn(jsonEncode({'display_name': 'Stale Relay Profile'}));
          when(() => nostr.fetchProfile(any())).thenAnswer((_) async => null);
          when(
            () => nostr.fetchProfile(erased),
          ).thenAnswer((_) async => staleEvent);
          when(
            () => nostr.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => <Event>[]);
          when(() => api.isAvailable).thenReturn(true);
          when(() => api.getBulkProfiles(any())).thenAnswer((invocation) async {
            final batch = invocation.positionalArguments.first as List<String>;
            // The overlapping lookup's own REST call fails, so only the
            // relays could answer it.
            if (batch.length == 1 && batch.single == erased) {
              throw Exception('REST failed');
            }
            if (batch.contains(pubkeys.last)) {
              siblingRequested.complete();
              await releaseSibling.future;
            }
            return BulkProfilesResponse(
              profiles: {
                for (final pubkey in batch)
                  pubkey: pubkey == erased
                      ? UserProfileVanished(pubkey: pubkey)
                      : UserProfileFound(
                          profile: UserProfileData.fromJson(pubkey, const {
                            'name': 'Creator',
                          }),
                        ),
              },
            );
          });
          final repository = ProfileRepository(
            nostrClient: nostr,
            userProfilesDao: database.userProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: api,
            vanishedProfilesDao: database.vanishedProfilesDao,
          );

          final pending = repository.fetchBatchProfiles(pubkeys: pubkeys);
          await siblingRequested.future;
          await pumpEventQueue();
          final overlapping = await repository.fetchBatchProfiles(
            pubkeys: [erased],
          );

          expect(overlapping, isEmpty);
          expect(repository.isVanished(erased), isTrue);
          expect(await database.vanishedProfilesDao.isVanished(erased), isTrue);
          expect(await database.userProfilesDao.getProfile(erased), isNull);
          verifyNever(() => nostr.fetchProfile(erased));
          releaseSibling.complete();
          final profiles = await pending;
          expect(profiles, hasLength(100));
          expect(profiles.containsKey(erased), isFalse);
          expect(await database.vanishedProfilesDao.isVanished(erased), isTrue);
        },
      );

      test(
        'a slow sibling chunk cannot overwrite a newer cached profile',
        () async {
          final database = AppDatabase.test(NativeDatabase.memory());
          addTearDown(database.close);
          final api = MockFunnelcakeApiClient();
          final pubkeys = List.generate(
            101,
            (i) => (i + 10).toRadixString(16).padLeft(64, '0'),
          );
          final pubkey = pubkeys.first;
          final siblingRequested = Completer<void>();
          final releaseSibling = Completer<void>();
          when(() => api.isAvailable).thenReturn(true);
          when(() => api.getBulkProfiles(any())).thenAnswer((invocation) async {
            final batch = invocation.positionalArguments.first as List<String>;
            if (batch.contains(pubkeys.last)) {
              siblingRequested.complete();
              await releaseSibling.future;
            }
            return BulkProfilesResponse(
              profiles: {
                for (final key in batch)
                  key: UserProfileFound(
                    profile: UserProfileData.fromJson(key, const {
                      'name': 'Older projection',
                      'profile_updated': '2024-01-01T00:00:00Z',
                    }),
                  ),
              },
            );
          });
          final repository = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: database.userProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: api,
            vanishedProfilesDao: database.vanishedProfilesDao,
          );
          final pending = repository.fetchBatchProfiles(pubkeys: pubkeys);
          await siblingRequested.future;
          await database.userProfilesDao.upsertProfile(
            UserProfile(
              pubkey: pubkey,
              eventId: 'a'.padLeft(64, 'a'),
              name: 'Newer raw profile',
              createdAt: DateTime.utc(2024, 2),
              rawData: const {'name': 'Newer raw profile'},
            ),
          );
          releaseSibling.complete();
          final results = await pending;

          expect(results[pubkey]?.name, 'Newer raw profile');
          expect(
            (await database.userProfilesDao.getProfile(pubkey))?.name,
            'Newer raw profile',
          );
        },
      );

      test(
        'keeps raw metadata over an overlapping untimed single REST read',
        () async {
          final database = AppDatabase.test(NativeDatabase.memory());
          addTearDown(database.close);
          final api = MockFunnelcakeApiClient();
          final relay = MockNostrClient();
          final relayStarted = Completer<void>();
          final relayResult = Completer<Event?>();
          when(() => relay.fetchProfile(testPubkey)).thenAnswer((_) {
            relayStarted.complete();
            return relayResult.future;
          });
          when(
            () => relay.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => []);
          when(() => api.isAvailable).thenReturn(true);
          when(() => api.getUserProfile(testPubkey)).thenAnswer(
            (_) async => UserProfileFound(
              profile: UserProfileData.fromJson(
                testPubkey,
                const {'name': 'Untimestamped projection'},
              ),
            ),
          );
          final rawRepository = ProfileRepository(
            nostrClient: relay,
            userProfilesDao: database.userProfilesDao,
            httpClient: mockHttpClient,
          );
          final restRepository = ProfileRepository(
            nostrClient: relay,
            userProfilesDao: database.userProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: api,
          );
          final event = MockEvent();
          when(() => event.kind).thenReturn(0);
          when(() => event.pubkey).thenReturn(testPubkey);
          when(() => event.createdAt).thenReturn(1704067200);
          when(() => event.id).thenReturn('a' * 64);
          when(() => event.content).thenReturn('{"name":"Raw relay profile"}');

          final pending = rawRepository.fetchBatchProfiles(
            pubkeys: [testPubkey],
          );
          await relayStarted.future;
          await restRepository.fetchFreshProfile(pubkey: testPubkey);
          relayResult.complete(event);

          expect((await pending)[testPubkey]?.name, 'Raw relay profile');
          expect(
            (await database.userProfilesDao.getProfile(testPubkey))?.name,
            'Raw relay profile',
          );
        },
      );

      for (final hasLiveProfile in [false, true]) {
        test(
          'recovery drops stranded profile rows (live=$hasLiveProfile)',
          () async {
            final database = AppDatabase.test(NativeDatabase.memory());
            addTearDown(database.close);
            final dao = database.userProfilesDao;
            await dao.upsertProfile(
              UserProfile(
                pubkey: testPubkey,
                eventId: 'a' * 64,
                name: 'Old local profile',
                createdAt: DateTime.utc(2024),
                rawData: const {'name': 'Old local profile'},
              ),
            );
            final unaffected = 'b' * 64;
            await dao.upsertProfile(
              UserProfile(
                pubkey: unaffected,
                eventId: 'c' * 64,
                createdAt: DateTime.utc(2024),
                rawData: const {},
              ),
            );
            await database.vanishedProfilesDao.markVanished(testPubkey);
            final api = MockFunnelcakeApiClient();
            when(() => api.isAvailable).thenReturn(true);
            when(() => api.getUserProfile(testPubkey)).thenAnswer(
              (_) async => hasLiveProfile
                  ? UserProfileFound(
                      profile: UserProfileData.fromJson(
                        testPubkey,
                        const {'name': 'Live projection'},
                      ),
                    )
                  : const UserProfileNotPublished(pubkey: testPubkey),
            );
            final restarted = ProfileRepository(
              nostrClient: mockNostrClient,
              userProfilesDao: dao,
              httpClient: mockHttpClient,
              vanishedProfilesDao: database.vanishedProfilesDao,
              funnelcakeApiClient: api,
            );

            expect(
              await restarted.getCachedProfiles(pubkeys: [testPubkey]),
              isEmpty,
            );
            expect(
              await restarted.getCachedProfile(pubkey: testPubkey),
              isNull,
            );
            expect(
              await restarted.watchProfile(pubkey: testPubkey).first,
              isNull,
            );
            final liveName = hasLiveProfile ? 'Live projection' : null;
            final fresh = await restarted.fetchFreshProfile(pubkey: testPubkey);
            expect(fresh?.name, liveName);
            expect(
              (await restarted.getCachedProfile(pubkey: testPubkey))?.name,
              liveName,
            );
            expect(
              await database.vanishedProfilesDao.isVanished(testPubkey),
              isFalse,
            );
            expect(
              await restarted.getCachedProfile(pubkey: unaffected),
              isNotNull,
            );
          },
        );
      }

      test(
        'marks an erasure in a single chunk before earlier rows finish writing',
        () async {
          final database = AppDatabase.test(NativeDatabase.memory());
          addTearDown(database.close);
          final api = MockFunnelcakeApiClient();
          final nostr = MockNostrClient();
          final vanishedDao = MockVanishedProfilesDao();
          final found = 'd' * 64;
          final erased = 'a' * 64;
          final writeStarted = Completer<void>();
          final releaseWrite = Completer<void>();
          when(() => vanishedDao.markVanished(any())).thenAnswer((_) async {});
          when(
            () => vanishedDao.clearVanished(any()),
          ).thenAnswer((_) async => 0);
          // Step 2 writes the found row first; hold that write.
          when(() => vanishedDao.clearVanished(found)).thenAnswer((_) async {
            writeStarted.complete();
            await releaseWrite.future;
            return 0;
          });
          final staleEvent = MockEvent();
          when(() => staleEvent.kind).thenReturn(0);
          when(() => staleEvent.pubkey).thenReturn(erased);
          when(() => staleEvent.createdAt).thenReturn(1704067200);
          when(() => staleEvent.id).thenReturn('relay_$erased');
          when(
            () => staleEvent.content,
          ).thenReturn(jsonEncode({'display_name': 'Stale Relay Profile'}));
          when(
            () => nostr.fetchProfile(erased),
          ).thenAnswer((_) async => staleEvent);
          when(
            () => nostr.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => <Event>[]);
          when(() => api.isAvailable).thenReturn(true);
          when(() => api.getBulkProfiles(any())).thenAnswer((invocation) async {
            final batch = invocation.positionalArguments.first as List<String>;
            // The overlapping lookup's own REST call fails, so only the
            // relays could answer it.
            if (batch.length == 1) throw Exception('REST failed');
            return BulkProfilesResponse(
              profiles: {
                found: UserProfileFound(
                  profile: UserProfileData.fromJson(found, const {
                    'name': 'Creator',
                  }),
                ),
                erased: UserProfileVanished(pubkey: erased),
              },
            );
          });
          final repository = ProfileRepository(
            nostrClient: nostr,
            userProfilesDao: database.userProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: api,
            vanishedProfilesDao: vanishedDao,
          );

          final pending = repository.fetchBatchProfiles(
            pubkeys: [found, erased],
          );
          await writeStarted.future;
          final overlapping = await repository.fetchBatchProfiles(
            pubkeys: [erased],
          );

          expect(overlapping, isEmpty);
          expect(repository.isVanished(erased), isTrue);
          expect(await database.userProfilesDao.getProfile(erased), isNull);
          verifyNever(() => nostr.fetchProfile(erased));
          releaseWrite.complete();
          final profiles = await pending;
          expect(profiles.keys, [found]);
          verify(() => vanishedDao.markVanished(erased)).called(1);
        },
      );

      test(
        'drops a relay profile for an account erased while relays answer',
        () async {
          final database = AppDatabase.test(NativeDatabase.memory());
          addTearDown(database.close);
          final api = MockFunnelcakeApiClient();
          final nostr = MockNostrClient();
          final key = 'a' * 64;
          final relayStarted = Completer<void>();
          final releaseRelay = Completer<void>();
          final relayEvent = MockEvent();
          when(() => relayEvent.kind).thenReturn(0);
          when(() => relayEvent.pubkey).thenReturn(key);
          when(() => relayEvent.createdAt).thenReturn(1704067200);
          when(() => relayEvent.id).thenReturn('relay_$key');
          when(
            () => relayEvent.content,
          ).thenReturn(jsonEncode({'display_name': 'Stale Relay Profile'}));
          when(() => nostr.fetchProfile(key)).thenAnswer((_) async {
            relayStarted.complete();
            await releaseRelay.future;
            return relayEvent;
          });
          when(
            () => nostr.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => <Event>[]);
          when(() => api.isAvailable).thenReturn(true);
          var calls = 0;
          // The first lookup gets no row and falls back to relays; the second
          // learns the account was erased while those relays are answering.
          when(() => api.getBulkProfiles(any())).thenAnswer(
            (_) async => BulkProfilesResponse(
              profiles: {
                if (++calls > 1) key: UserProfileVanished(pubkey: key),
              },
            ),
          );
          final repository = ProfileRepository(
            nostrClient: nostr,
            userProfilesDao: database.userProfilesDao,
            httpClient: mockHttpClient,
            funnelcakeApiClient: api,
            vanishedProfilesDao: database.vanishedProfilesDao,
          );

          final pending = repository.fetchBatchProfiles(pubkeys: [key]);
          await relayStarted.future;
          expect(await repository.fetchBatchProfiles(pubkeys: [key]), isEmpty);
          expect(repository.isVanished(key), isTrue);
          releaseRelay.complete();
          final profiles = await pending;

          expect(profiles.containsKey(key), isFalse);
          expect(await database.userProfilesDao.getProfile(key), isNull);
        },
      );
    });

    group('block filter', () {
      const blockedPubkey =
          'dddddddddddddddddddddddddddddddd'
          'dddddddddddddddddddddddddddddddd';

      test(
        'filters blocked users from searchUsersProgressive results',
        () async {
          final blockedProfile = UserProfile(
            pubkey: blockedPubkey,
            displayName: 'Blocked User',
            rawData: const {'display_name': 'Blocked User'},
            createdAt: DateTime(2026),
            eventId: 'evt_blocked',
          );
          final allowedProfile = UserProfile(
            pubkey: testPubkey,
            displayName: 'Allowed User',
            rawData: const {'display_name': 'Allowed User'},
            createdAt: DateTime(2026),
            eventId: testEventId,
          );

          when(
            () => mockUserProfilesDao.getAllProfiles(),
          ).thenAnswer((_) async => [blockedProfile, allowedProfile]);

          when(
            () => mockNostrClient.queryUsers(any(), limit: any(named: 'limit')),
          ).thenAnswer((_) async => []);

          final repoWithBlockFilter = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            blockFilter: (pubkey) => pubkey == blockedPubkey,
          );

          final emissions = await repoWithBlockFilter
              .searchUsersProgressive(query: 'user')
              .toList();

          // Every emission should exclude the blocked profile.
          for (final result in emissions) {
            expect(
              result.profiles.map((p) => p.pubkey),
              isNot(contains(blockedPubkey)),
            );
          }

          // The allowed profile should be present in the last emission.
          expect(emissions.last.profiles, hasLength(1));
          expect(emissions.last.profiles.first.pubkey, equals(testPubkey));
        },
      );

      test('returns all profiles when blockFilter is null', () async {
        final profile1 = UserProfile(
          pubkey: blockedPubkey,
          displayName: 'User One',
          rawData: const {'display_name': 'User One'},
          createdAt: DateTime(2026),
          eventId: 'evt_one',
        );
        final profile2 = UserProfile(
          pubkey: testPubkey,
          displayName: 'User Two',
          rawData: const {'display_name': 'User Two'},
          createdAt: DateTime(2026),
          eventId: testEventId,
        );

        when(
          () => mockUserProfilesDao.getAllProfiles(),
        ).thenAnswer((_) async => [profile1, profile2]);

        when(
          () => mockNostrClient.queryUsers(any(), limit: any(named: 'limit')),
        ).thenAnswer((_) async => []);

        // Default profileRepository has no blockFilter.
        final emissions = await profileRepository
            .searchUsersProgressive(query: 'user')
            .toList();

        expect(emissions.last.profiles, hasLength(2));
      });

      test('filters blocked users from searchUsersLocally results', () async {
        const blockedPubkey =
            'dddddddddddddddddddddddddddddddd'
            'dddddddddddddddddddddddddddddddd';
        final blockedProfile = UserProfile(
          pubkey: blockedPubkey,
          displayName: 'Blocked User',
          rawData: const {'display_name': 'Blocked User'},
          createdAt: DateTime(2026),
          eventId: 'evt_blocked_local',
        );
        final allowedProfile = UserProfile(
          pubkey: testPubkey,
          displayName: 'Allowed User',
          rawData: const {'display_name': 'Allowed User'},
          createdAt: DateTime(2026),
          eventId: testEventId,
        );

        when(
          () => mockUserProfilesDao.getAllProfiles(),
        ).thenAnswer((_) async => [blockedProfile, allowedProfile]);

        final repoWithBlockFilter = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          blockFilter: (pubkey) => pubkey == blockedPubkey,
        );

        final result = await repoWithBlockFilter.searchUsersLocally(
          query: 'user',
        );

        expect(result.map((p) => p.pubkey), isNot(contains(blockedPubkey)));
        expect(result, hasLength(1));
        expect(result.first.pubkey, equals(testPubkey));
      });

      test(
        'filters blocked users from bounded identity search results',
        () async {
          final blockedProfile = UserProfile(
            pubkey: blockedPubkey,
            displayName: 'Blocked User',
            rawData: const {'display_name': 'Blocked User'},
            createdAt: DateTime(2026),
            eventId: 'evt_blocked_identity',
          );
          final allowedProfile = UserProfile(
            pubkey: testPubkey,
            displayName: 'Allowed User',
            rawData: const {'display_name': 'Allowed User'},
            createdAt: DateTime(2026),
            eventId: testEventId,
          );
          final repoWithBlockFilter = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            blockFilter: (pubkey) => pubkey == blockedPubkey,
            localProfileSearch: (query, limit) async => [
              blockedProfile,
              allowedProfile,
            ],
          );

          final result = await repoWithBlockFilter
              .searchCachedProfilesByIdentity(
                query: 'user',
                limit: 10,
              );

          expect(result.map((profile) => profile.pubkey), [testPubkey]);
        },
      );

      test('fetchFreshProfile returns null for a blocked pubkey', () async {
        const blockedPubkey =
            'dddddddddddddddddddddddddddddddd'
            'dddddddddddddddddddddddddddddddd';

        final repoWithBlockFilter = ProfileRepository(
          nostrClient: mockNostrClient,
          userProfilesDao: mockUserProfilesDao,
          httpClient: mockHttpClient,
          blockFilter: (pubkey) => pubkey == blockedPubkey,
        );

        final result = await repoWithBlockFilter.fetchFreshProfile(
          pubkey: blockedPubkey,
        );

        expect(result, isNull);
        verifyNever(() => mockNostrClient.fetchProfile(any()));
      });

      test(
        'fetchBatchProfiles excludes blocked pubkeys from map result',
        () async {
          const blockedPubkey =
              'dddddddddddddddddddddddddddddddd'
              'dddddddddddddddddddddddddddddddd';

          final blockedEvent = MockEvent();
          when(() => blockedEvent.kind).thenReturn(0);
          when(() => blockedEvent.pubkey).thenReturn(blockedPubkey);
          when(() => blockedEvent.createdAt).thenReturn(1704067200);
          when(() => blockedEvent.id).thenReturn(
            'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
          );
          when(
            () => blockedEvent.content,
          ).thenReturn('{"display_name":"Blocked Batch User"}');

          when(
            () => mockUserProfilesDao.getProfilesByPubkeys(any()),
          ).thenAnswer((_) async => []);

          when(
            () => mockNostrClient.fetchProfile(blockedPubkey),
          ).thenAnswer((_) async => blockedEvent);
          when(
            () => mockNostrClient.fetchProfile(testPubkey),
          ).thenAnswer((_) async => mockProfileEvent);

          when(
            () => mockUserProfilesDao.upsertProfiles(any()),
          ).thenAnswer(_batchUpsertResult);

          final repoWithBlockFilter = ProfileRepository(
            nostrClient: mockNostrClient,
            userProfilesDao: mockUserProfilesDao,
            httpClient: mockHttpClient,
            blockFilter: (pubkey) => pubkey == blockedPubkey,
          );

          final result = await repoWithBlockFilter.fetchBatchProfiles(
            pubkeys: [blockedPubkey, testPubkey],
          );

          expect(result.containsKey(blockedPubkey), isFalse);
          expect(result.containsKey(testPubkey), isTrue);
        },
      );
    });
  });
}
