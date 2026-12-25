// ABOUTME: Pins that a profile save goes out from a phone whose stored profile
// ABOUTME: came from the API on app 1.0.15 or older (#12342).

import 'dart:async';
import 'dart:convert';
import 'dart:io';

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

void main() {
  group('ProfileRepository with a persisted REST profile', () {
    const pubkey =
        'a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2';
    const relayTags = [
      ['client', 'Divine'],
    ];
    const storedFields = {'display_name': 'Before', 'about': 'Bio'};
    const authorization = 'Nostr test-auth';
    const defaultRelay = 'wss://relay.example.com';
    const relayReadTimeout = Duration(seconds: 4);
    final versionUri = Uri.parse(
      'https://api.example.com/api/users/$pubkey/profile-version',
    );
    final publishedAt = DateTime.utc(2026, 3);
    final loadedAt = DateTime.utc(2026, 8);

    late Directory directory;
    late AppDatabase db;
    late _MockNostrClient client;
    late _MockFunnelcakeApiClient api;
    late ProfileRepository repository;

    setUpAll(() {
      registerFallbackValue(<Filter>[]);
    });

    Event relayProfile({
      required DateTime createdAt,
      required Map<String, Object> content,
      List<List<String>> tags = relayTags,
    }) => Event(
      pubkey,
      0,
      tags,
      jsonEncode(content),
      createdAt: createdAt.millisecondsSinceEpoch ~/ 1000,
    );

    void stubDefaultRelay(List<Event> events) {
      when(
        () => client.queryEventsDetailed(
          any(),
          tempRelays: [defaultRelay],
          relayTypes: const [RelayType.temp],
          useCache: false,
          requireAllRelaysSettled: true,
        ),
      ).thenAnswer((invocation) async {
        final filters = invocation.positionalArguments.single as List<Filter>;
        final limit = filters.single.limit;
        return (
          events: limit == null ? events : events.take(limit).toList(),
          timedOut: false,
          noRelays: false,
        );
      });
    }

    void stubRelayProfile(Event event) {
      when(
        () => client.queryEventsDetailed(
          any(),
          useCache: any(named: 'useCache'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).thenAnswer(
        (_) async => (events: [event], timedOut: false, noRelays: false),
      );
      when(
        () => client.readCurrentVersion(
          kind: 0,
          pubkey: pubkey,
          extraRelays: [defaultRelay],
          timeout: relayReadTimeout,
        ),
      ).thenAnswer((_) async => CurrentVersionFound(event));
      stubDefaultRelay([event]);
    }

    Future<void> openWithCachedProfile({
      required DateTime? apiTimestamp,
      Map<String, Object> relayContent = storedFields,
      Map<String, Object> cachedContent = storedFields,
      List<List<String>> tags = relayTags,
      DateTime? relayTimestamp,
      String? cachedEventId,
    }) async {
      directory = Directory.systemTemp.createTempSync('old_rest_cache');
      final file = File('${directory.path}/app.db');

      final oldInstall = AppDatabase.test(NativeDatabase(file));
      await oldInstall.userProfilesDao.upsertProfile(
        UserProfile(
          pubkey: pubkey,
          eventId: cachedEventId ?? 'rest-$pubkey',
          name: cachedContent['name'] as String?,
          displayName: cachedContent['display_name'] as String?,
          about: 'Bio',
          lud16: cachedContent['lud16'] as String?,
          rawData: cachedContent,
          createdAt: loadedAt,
        ),
      );
      await oldInstall.close();

      db = AppDatabase.test(NativeDatabase(file));
      client = _MockNostrClient();
      api = _MockFunnelcakeApiClient();
      when(() => api.isAvailable).thenReturn(true);
      when(() => api.getUserProfile(pubkey)).thenAnswer(
        (_) async => UserProfileFound(
          profile: UserProfileData(
            pubkey: pubkey,
            name: cachedContent['name'] as String?,
            displayName: cachedContent['display_name'] as String?,
            about: 'Bio',
            createdAt: apiTimestamp,
          ),
        ),
      );
      when(
        () => api.currentProfileVersionUri(pubkey: pubkey),
      ).thenReturn(versionUri);
      when(
        () => client.createNip98AuthHeader(
          url: versionUri.toString(),
          method: 'GET',
        ),
      ).thenAnswer((_) async => authorization);
      repository = ProfileRepository(
        nostrClient: client,
        userProfilesDao: db.userProfilesDao,
        funnelcakeApiClient: api,
        httpClient: _MockHttpClient(),
        pendingProfileSavesDao: db.pendingProfileSavesDao,
      );
      when(() => client.publicKey).thenReturn(pubkey);
      when(() => client.defaultRelayUrl).thenReturn(defaultRelay);
      when(
        () => client.isUserRemovedRelay(defaultRelay),
      ).thenAnswer((_) async => false);
      when(
        () => client.queryEvents(
          any(),
          tempRelays: any(named: 'tempRelays'),
          useCache: any(named: 'useCache'),
        ),
      ).thenAnswer((_) async => <Event>[]);
      final event = relayProfile(
        createdAt: relayTimestamp ?? publishedAt,
        content: relayContent,
        tags: tags,
      );
      stubRelayProfile(event);
      when(
        () => api.getCurrentProfileVersion(
          pubkey: pubkey,
          authorization: authorization,
        ),
      ).thenAnswer((_) async => event.id);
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
    }

    Future<void> queueDisplayNameEdit() async {
      await repository.enqueuePendingSave(
        const PendingProfileSave(
          pubkey: pubkey,
          displayName: 'After',
          about: 'Bio',
        ),
        claimConfirmed: true,
      );
    }

    Future<void> expectDeferredEdit() async {
      expect(
        await repository.drivePendingSave(pubkey),
        PendingSaveDriveOutcome.retryableFailure,
      );
      verifyNever(
        () => client.sendProfileAwaitOk(
          profileContent: any(named: 'profileContent'),
          tags: any(named: 'tags'),
          requireDefaultRelay: any(named: 'requireDefaultRelay'),
        ),
      );
      expect(await repository.getPendingSave(pubkey), isNotNull);
    }

    Future<void> expectConfirmedEdit({
      Map<String, Object> extraFields = const {},
      List<List<String>> tags = relayTags,
    }) async {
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
        ...extraFields,
        'display_name': 'After',
        'about': 'Bio',
      });
      expect(published.last, tags);
      expect(await repository.getPendingSave(pubkey), isNull);
    }

    tearDown(() async {
      await db.close();
      directory.deleteSync(recursive: true);
    });

    test(
      'recovers a late legacy load after rejected relay ingestion',
      () async {
        // 1.0.15 was still installed when this profile was loaded, even
        // after a newer release existed. Later relay ingestion updated the
        // cache's last-fetched time without replacing the misdated row.
        await openWithCachedProfile(apiTimestamp: publishedAt);
        await db.userProfilesDao.upsertProfile(
          UserProfile.fromNostrEvent(
            relayProfile(createdAt: publishedAt, content: storedFields),
          ),
        );
        await queueDisplayNameEdit();

        await expectConfirmedEdit();
        verify(
          () => api.getCurrentProfileVersion(
            pubkey: pubkey,
            authorization: authorization,
          ),
        ).called(1);
      },
    );

    test(
      'keeps an edit queued when REST already saw a newer revision',
      () async {
        await openWithCachedProfile(
          apiTimestamp: loadedAt,
          relayContent: const {...storedFields, 'lud16': 'old@example.com'},
        );
        await queueDisplayNameEdit();

        await expectDeferredEdit();
        verifyNever(
          () => api.getCurrentProfileVersion(
            pubkey: pubkey,
            authorization: authorization,
          ),
        );
        final cached = await repository.getCachedProfile(pubkey: pubkey);
        expect(cached?.createdAt.isAtSameMomentAs(loadedAt), isTrue);
        expect(cached?.lud16, isNull);

        stubRelayProfile(
          relayProfile(createdAt: loadedAt, content: storedFields),
        );
        await expectConfirmedEdit();
      },
    );

    test(
      'keeps an edit queued when REST saw a newer revision with equal fields',
      () async {
        // A change to tags alone leaves every field REST exposes the same, so
        // only the API date shows that the relay copy is behind.
        await openWithCachedProfile(apiTimestamp: loadedAt);
        await queueDisplayNameEdit();

        await expectDeferredEdit();
        verifyNever(
          () => api.getCurrentProfileVersion(
            pubkey: pubkey,
            authorization: authorization,
          ),
        );
      },
    );

    test(
      'defers when the authoritative ID differs despite equal fields',
      () async {
        await openWithCachedProfile(apiTimestamp: publishedAt);
        when(
          () => api.getCurrentProfileVersion(
            pubkey: pubkey,
            authorization: authorization,
          ),
        ).thenAnswer((_) async => 'b' * 64);
        await queueDisplayNameEdit();

        await expectDeferredEdit();
      },
    );

    test(
      'defers when a newer revision is cached while the check is pending',
      () async {
        // An indexer can cache a newer Kind 0 after the connected read
        // returned, while Funnelcake still confirms the older one.
        await openWithCachedProfile(apiTimestamp: publishedAt);
        final older = relayProfile(
          createdAt: publishedAt,
          content: storedFields,
        );
        when(
          () => api.getCurrentProfileVersion(
            pubkey: pubkey,
            authorization: authorization,
          ),
        ).thenAnswer((_) async {
          await db.userProfilesDao.upsertProfile(
            UserProfile.fromNostrEvent(
              relayProfile(
                createdAt: DateTime.utc(2026, 9),
                content: const {...storedFields, 'lud16': 'new@example.com'},
              ),
            ),
          );
          return older.id;
        });
        await queueDisplayNameEdit();

        await expectDeferredEdit();
      },
    );

    test('defers when the projected fields disagree', () async {
      await openWithCachedProfile(
        apiTimestamp: publishedAt,
        relayContent: const {...storedFields, 'lud16': 'old@example.com'},
      );
      await queueDisplayNameEdit();

      await expectDeferredEdit();
    });

    test('defers when Funnelcake cannot confirm a current version', () async {
      await openWithCachedProfile(apiTimestamp: publishedAt);
      when(
        () => api.getCurrentProfileVersion(
          pubkey: pubkey,
          authorization: authorization,
        ),
      ).thenThrow(const FunnelcakeException('Profile version unavailable'));
      await queueDisplayNameEdit();

      await expectDeferredEdit();
    });

    test(
      'defers a tagless relay copy when the API reports a newer date',
      () async {
        await openWithCachedProfile(
          apiTimestamp: loadedAt,
          relayContent: {...storedFields, 'bot': true},
          tags: const [],
        );
        await queueDisplayNameEdit();

        await expectDeferredEdit();
      },
    );

    test(
      'defers when only the relay date exceeds the cached load date',
      () async {
        await openWithCachedProfile(
          apiTimestamp: DateTime.utc(2026, 10),
          relayTimestamp: DateTime.utc(2026, 9),
        );
        await queueDisplayNameEdit();

        await expectDeferredEdit();
      },
    );

    test('defers after the default relay was removed by the user', () async {
      await openWithCachedProfile(apiTimestamp: publishedAt);
      when(
        () => client.isUserRemovedRelay(defaultRelay),
      ).thenAnswer((_) async => true);
      await queueDisplayNameEdit();

      await expectDeferredEdit();
      verifyNever(
        () => client.readCurrentVersion(
          kind: 0,
          pubkey: pubkey,
          extraRelays: [defaultRelay],
          timeout: relayReadTimeout,
        ),
      );
    });

    test(
      'keeps the signed profile when an equal-date API copy is richer',
      () async {
        await openWithCachedProfile(
          apiTimestamp: loadedAt,
          relayTimestamp: loadedAt,
          cachedContent: {...storedFields, 'lud16': 'old@example.com'},
        );
        await queueDisplayNameEdit();

        await expectConfirmedEdit();
      },
    );

    for (final loserFirst in [true, false]) {
      test(
        'uses the signed winner over dated REST (loser first: $loserFirst)',
        () async {
          await openWithCachedProfile(apiTimestamp: loadedAt);
          final rivals = [
            relayProfile(
              createdAt: loadedAt,
              content: {'display_name': 'Before', 'custom': 'first'},
              tags: const [
                ['client', 'first'],
              ],
            ),
            relayProfile(
              createdAt: loadedAt,
              content: {'display_name': 'Before', 'custom': 'second'},
              tags: const [
                ['client', 'second'],
              ],
            ),
          ]..sort((first, second) => first.id.compareTo(second.id));
          final winner = rivals.first;
          final arrivals = loserFirst ? rivals.reversed.toList() : rivals;
          when(
            () => client.queryEventsDetailed(
              any(),
              useCache: false,
              requireAllRelaysSettled: true,
            ),
          ).thenAnswer((invocation) async {
            // Match the client, which applies the filter limit across the
            // timestamp-ordered events from all relays before returning them.
            final filters =
                invocation.positionalArguments.single as List<Filter>;
            final limit = filters.single.limit;
            return (
              events: limit == null ? arrivals : arrivals.take(limit).toList(),
              timedOut: false,
              noRelays: false,
            );
          });
          final datedRestProfile = UserProfile.fromUserProfileFound(
            UserProfileFound(
              profile: UserProfileData(
                pubkey: pubkey,
                displayName: 'Before',
                about: 'Bio',
                lud16: 'old@example.com',
                createdAt: loadedAt,
              ),
            ),
          );

          await repository.saveProfileEvent(
            displayName: 'After',
            about: 'Bio',
            currentProfile: datedRestProfile,
          );

          final fields = jsonDecode(winner.content) as Map<String, dynamic>;
          verify(
            () => client.sendProfileAwaitOk(
              profileContent: {
                'display_name': 'After',
                'about': 'Bio',
                'custom': fields['custom'],
              },
              tags: winner.tags,
            ),
          ).called(1);
        },
      );
    }

    for (final relayHasWinner in [true, false]) {
      test(
        'requires the signed tie winner on relay (served: $relayHasWinner)',
        () async {
          final rivals = [
            relayProfile(
              createdAt: loadedAt,
              content: {
                ...storedFields,
                'custom': 'first',
              },
            ),
            relayProfile(
              createdAt: loadedAt,
              content: {
                ...storedFields,
                'lud16': 'old@example.com',
                'custom': 'second',
              },
            ),
          ]..sort((first, second) => first.id.compareTo(second.id));
          final cached = relayHasWinner ? rivals.last : rivals.first;
          final relay = relayHasWinner ? rivals.first : rivals.last;
          final cachedFields = Map<String, Object>.from(
            jsonDecode(cached.content) as Map<String, dynamic>,
          );
          await openWithCachedProfile(
            apiTimestamp: loadedAt,
            cachedContent: cachedFields,
            cachedEventId: cached.id,
          );
          stubRelayProfile(relay);
          await queueDisplayNameEdit();

          if (relayHasWinner) {
            final relayFields = Map<String, Object>.from(
              jsonDecode(relay.content) as Map<String, dynamic>,
            );
            await expectConfirmedEdit(extraFields: relayFields);
          } else {
            await expectDeferredEdit();
          }
        },
      );
    }

    test(
      'keeps deferring after the cache receives an older signed revision',
      () async {
        final relayDate = DateTime.utc(2026, 9);
        await openWithCachedProfile(
          apiTimestamp: DateTime.utc(2026, 10),
          relayTimestamp: relayDate,
        );
        final relay = relayProfile(createdAt: relayDate, content: storedFields);
        final indexer = Completer<List<Event>>();
        when(
          () => client.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) => indexer.future);
        await queueDisplayNameEdit();

        await expectDeferredEdit();
        final cached = repository
            .watchProfile(pubkey: pubkey)
            .firstWhere((profile) => profile?.eventId == relay.id);
        indexer.complete([relay]);
        expect((await cached)?.eventId, relay.id);

        await expectDeferredEdit();

        when(
          () => client.queryEventsDetailed(
            any(),
            useCache: false,
            requireAllRelaysSettled: true,
          ),
        ).thenAnswer(
          (_) async => (events: <Event>[], timedOut: false, noRelays: false),
        );
        when(
          () => client.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) async => <Event>[]);

        await expectDeferredEdit();
      },
    );

    test(
      'defers after a newer dated REST projection reaches the cache',
      () async {
        await openWithCachedProfile(apiTimestamp: publishedAt);
        final original = relayProfile(
          createdAt: publishedAt,
          content: storedFields,
        );
        when(
          () => api.getCurrentProfileVersion(
            pubkey: pubkey,
            authorization: authorization,
          ),
        ).thenAnswer((_) async {
          await db.userProfilesDao.upsertProfile(
            UserProfile.fromUserProfileFound(
              UserProfileFound(
                profile: UserProfileData(
                  pubkey: pubkey,
                  displayName: 'Before',
                  about: 'Bio',
                  lud16: 'new@example.com',
                  createdAt: DateTime.utc(2026, 9),
                ),
              ),
            ),
          );
          return original.id;
        });
        await queueDisplayNameEdit();

        await expectDeferredEdit();
      },
    );

    test('defers when a newer REST row races a matching relay', () async {
      await openWithCachedProfile(
        apiTimestamp: loadedAt,
        relayTimestamp: loadedAt,
      );
      final relay = relayProfile(createdAt: loadedAt, content: storedFields);
      when(
        () => client.queryEventsDetailed(
          any(),
          useCache: false,
          requireAllRelaysSettled: true,
        ),
      ).thenAnswer((_) async {
        await db.userProfilesDao.upsertProfile(
          UserProfile.fromUserProfileFound(
            UserProfileFound(
              profile: UserProfileData(
                pubkey: pubkey,
                displayName: 'Before',
                about: 'Bio',
                lud16: 'new@example.com',
                createdAt: DateTime.utc(2026, 9),
              ),
            ),
          ),
        );
        return (events: [relay], timedOut: false, noRelays: false);
      });
      await queueDisplayNameEdit();

      await expectDeferredEdit();
    });

    test('preserves custom fields from a confirmed tagless revision', () async {
      await openWithCachedProfile(
        apiTimestamp: publishedAt,
        relayContent: {...storedFields, 'bot': true},
        tags: const [],
      );
      await queueDisplayNameEdit();

      await expectConfirmedEdit(extraFields: {'bot': true}, tags: const []);
    });

    test(
      'recovers a dated caller profile when Drift has a legacy row',
      () async {
        await openWithCachedProfile(apiTimestamp: publishedAt);
        final relay = relayProfile(
          createdAt: publishedAt,
          content: storedFields,
        );

        final saved = await repository.saveProfileEvent(
          displayName: 'After',
          about: 'Bio',
          currentProfile: UserProfile.fromNostrEvent(relay),
        );

        expect(saved.displayName, 'After');
        expect(saved.rawTags, relayTags);
      },
    );

    test('keeps a confirmed tagless revision tagless', () async {
      await openWithCachedProfile(apiTimestamp: publishedAt, tags: const []);
      final older = relayProfile(
        createdAt: publishedAt.subtract(const Duration(seconds: 1)),
        content: storedFields,
      );

      final saved = await repository.saveProfileEvent(
        displayName: 'After',
        about: 'Bio',
        currentProfile: UserProfile.fromNostrEvent(older),
      );

      expect(saved.displayName, 'After');
      expect(saved.rawTags, isEmpty);
    });

    test('defers when the strict relay read throws an exception', () async {
      await openWithCachedProfile(apiTimestamp: publishedAt);
      when(
        () => client.readCurrentVersion(
          kind: 0,
          pubkey: pubkey,
          extraRelays: [defaultRelay],
          timeout: relayReadTimeout,
        ),
      ).thenAnswer(
        (_) async => throw const SocketException('Relay unavailable'),
      );
      await queueDisplayNameEdit();

      await expectDeferredEdit();
    });

    test('matches the server projection of a camel-case profile', () async {
      const projected = {'name': 'handle', 'about': 'Bio'};
      const alias = {'displayName': 'Before'};
      await openWithCachedProfile(
        apiTimestamp: publishedAt,
        cachedContent: projected,
        relayContent: {...projected, ...alias},
      );
      await queueDisplayNameEdit();

      await expectConfirmedEdit(extraFields: {'name': 'handle', ...alias});
    });

    for (final loserFirst in [true, false]) {
      test(
        'confirms the default relay tie winner (loser first: $loserFirst)',
        () async {
          await openWithCachedProfile(apiTimestamp: publishedAt);
          final rivals = [
            relayProfile(
              createdAt: publishedAt,
              content: storedFields,
              tags: const [
                ['client', 'first'],
              ],
            ),
            relayProfile(
              createdAt: publishedAt,
              content: storedFields,
              tags: const [
                ['client', 'second'],
              ],
            ),
          ]..sort((first, second) => first.id.compareTo(second.id));
          final winner = rivals.first;
          stubRelayProfile(winner);
          stubDefaultRelay(loserFirst ? rivals.reversed.toList() : rivals);
          when(
            () => api.getCurrentProfileVersion(
              pubkey: pubkey,
              authorization: authorization,
            ),
          ).thenAnswer((_) async => winner.id);
          await queueDisplayNameEdit();

          await expectConfirmedEdit(tags: winner.tags);
        },
      );
    }

    test(
      'defers if the default relay no longer serves the stored ID',
      () async {
        await openWithCachedProfile(apiTimestamp: publishedAt);
        stubDefaultRelay(const []);
        await queueDisplayNameEdit();

        await expectDeferredEdit();
      },
    );

    test(
      'retries when the initial relay read found no signed revision',
      () async {
        await openWithCachedProfile(apiTimestamp: null);
        when(
          () => client.queryEventsDetailed(
            any(),
            useCache: false,
            requireAllRelaysSettled: true,
          ),
        ).thenAnswer(
          (_) async => (events: <Event>[], timedOut: false, noRelays: false),
        );
        await queueDisplayNameEdit();

        await expectDeferredEdit();

        stubRelayProfile(
          relayProfile(createdAt: publishedAt, content: storedFields),
        );
        await expectConfirmedEdit();
      },
    );

    test('defers if a live relay returns a newer revision', () async {
      await openWithCachedProfile(apiTimestamp: publishedAt);
      final live = relayProfile(createdAt: loadedAt, content: storedFields);
      when(
        () => client.readCurrentVersion(
          kind: 0,
          pubkey: pubkey,
          extraRelays: [defaultRelay],
          timeout: relayReadTimeout,
        ),
      ).thenAnswer((_) async => CurrentVersionFound(live));
      await queueDisplayNameEdit();

      await expectDeferredEdit();
    });

    for (final scenario in [
      (
        description: 'a cache upgrade',
        revisionDate: DateTime.utc(2026, 9),
        shouldCache: true,
      ),
      (
        description: 'a timestamp below the legacy load date',
        revisionDate: DateTime.utc(2026, 7),
        shouldCache: false,
      ),
      (
        description: 'the same timestamp and a lower event ID',
        revisionDate: publishedAt,
        shouldCache: false,
      ),
    ]) {
      test(
        'defers after a newer indexer result with ${scenario.description}',
        () async {
          await openWithCachedProfile(apiTimestamp: publishedAt);
          final original = relayProfile(
            createdAt: publishedAt,
            content: storedFields,
          );
          final newer = relayProfile(
            createdAt: scenario.revisionDate,
            content: {...storedFields, 'custom': 'keep this'},
          );
          if (scenario.revisionDate == publishedAt) {
            expect(newer.id.compareTo(original.id), isNegative);
          }
          final indexer = Completer<List<Event>>();
          when(
            () => client.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) => indexer.future);
          final versionRequested = Completer<void>();
          final version = Completer<String?>();
          when(
            () => api.getCurrentProfileVersion(
              pubkey: pubkey,
              authorization: authorization,
            ),
          ).thenAnswer((_) {
            versionRequested.complete();
            return version.future;
          });
          await queueDisplayNameEdit();

          final save = repository.drivePendingSave(pubkey);
          await versionRequested.future;
          indexer.complete([original, newer]);
          await pumpEventQueue();
          final cached = await repository.getCachedProfile(pubkey: pubkey);
          expect(
            cached?.eventId,
            scenario.shouldCache ? newer.id : 'rest-$pubkey',
          );
          version.complete(original.id);

          expect(await save, PendingSaveDriveOutcome.retryableFailure);
          verifyNever(
            () => client.sendProfileAwaitOk(
              profileContent: any(named: 'profileContent'),
              tags: any(named: 'tags'),
              requireDefaultRelay: any(named: 'requireDefaultRelay'),
            ),
          );
          expect(await repository.getPendingSave(pubkey), isNotNull);
        },
      );
    }

    test(
      'defers when the signer cannot authenticate the version check',
      () async {
        await openWithCachedProfile(apiTimestamp: publishedAt);
        when(
          () => client.createNip98AuthHeader(
            url: versionUri.toString(),
            method: 'GET',
          ),
        ).thenAnswer((_) async => null);
        await queueDisplayNameEdit();

        await expectDeferredEdit();
      },
    );

    test(
      'asks the relays again after a deferred save found no Kind 0',
      () async {
        await openWithCachedProfile(apiTimestamp: null);
        when(
          () => client.queryEventsDetailed(
            any(),
            useCache: any(named: 'useCache'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenAnswer(
          (_) async => (events: <Event>[], timedOut: false, noRelays: false),
        );
        await queueDisplayNameEdit();
        await expectDeferredEdit();

        await db.userProfilesDao.deleteProfile(pubkey);
        stubRelayProfile(
          relayProfile(createdAt: publishedAt, content: storedFields),
        );
        await expectConfirmedEdit();
      },
    );

    test('confirms the relay copy after an earlier read found none', () async {
      await openWithCachedProfile(apiTimestamp: null);
      final relay = relayProfile(createdAt: publishedAt, content: storedFields);
      var served = <Event>[];
      when(
        () => client.queryEventsDetailed(
          any(),
          useCache: any(named: 'useCache'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).thenAnswer(
        (_) async => (events: served, timedOut: false, noRelays: false),
      );
      stubDefaultRelay([relay]);
      expect(
        await repository.fetchFreshProfile(
          pubkey: pubkey,
          requireRawKind0: true,
        ),
        isNull,
      );

      served = [relay];
      await queueDisplayNameEdit();
      await expectConfirmedEdit();
    });

    test(
      'sees a newer indexer result although another read was already running',
      () async {
        await openWithCachedProfile(apiTimestamp: publishedAt);
        final original = relayProfile(
          createdAt: publishedAt,
          content: storedFields,
        );
        // Dated below the legacy load date, so the cache refuses it.
        final newer = relayProfile(
          createdAt: DateTime.utc(2026, 7),
          content: {...storedFields, 'custom': 'keep this'},
        );
        final relays = Completer<void>();
        when(
          () => client.queryEventsDetailed(
            any(),
            useCache: any(named: 'useCache'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenAnswer((_) async {
          await relays.future;
          return (events: [original], timedOut: false, noRelays: false);
        });
        stubDefaultRelay([original]);
        final indexer = Completer<List<Event>>();
        when(
          () => client.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) => indexer.future);
        final versionRequested = Completer<void>();
        final version = Completer<String?>();
        when(
          () => api.getCurrentProfileVersion(
            pubkey: pubkey,
            authorization: authorization,
          ),
        ).thenAnswer((_) {
          versionRequested.complete();
          return version.future;
        });
        await queueDisplayNameEdit();

        final otherRead = repository.fetchFreshProfile(
          pubkey: pubkey,
          requireRawKind0: true,
        );
        final save = repository.drivePendingSave(pubkey);
        await pumpEventQueue();
        relays.complete();
        await versionRequested.future;
        indexer.complete([original, newer]);
        await pumpEventQueue();
        version.complete(original.id);

        expect(await save, PendingSaveDriveOutcome.retryableFailure);
        expect((await otherRead)?.eventId, original.id);
        expect(await repository.getPendingSave(pubkey), isNotNull);
      },
    );

    group('readProfileForEditing', () {
      test('takes the relay copy when the cached fields match it', () async {
        await openWithCachedProfile(apiTimestamp: publishedAt);

        final read = await repository.readProfileForEditing(pubkey: pubkey);

        expect(read.conclusive, isTrue);
        expect(read.profile?.rawTags, relayTags);
      });
    });

    group('readProfileForSettingsSave', () {
      Future<UserProfile> saveSettings() => repository.saveProfileEvent(
        displayName: 'Ignored',
        nip05: 'alice@example.com',
        useLatestProfileFields: true,
      );

      test(
        'a settings save waits when REST shows a newer profile, which the '
        'cache refuses, while the relays answer',
        () async {
          await openWithCachedProfile(apiTimestamp: publishedAt);
          final relay = relayProfile(
            createdAt: publishedAt,
            content: storedFields,
          );
          final asked = Completer<void>();
          final answer = Completer<void>();
          when(
            () => client.queryEventsDetailed(
              any(),
              useCache: any(named: 'useCache'),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            ),
          ).thenAnswer((_) async {
            if (!asked.isCompleted) asked.complete();
            await answer.future;
            return (events: [relay], timedOut: false, noRelays: false);
          });
          stubDefaultRelay([relay]);
          final saving = expectLater(
            saveSettings(),
            throwsA(isA<ProfilePublishSeedUnavailableException>()),
          );
          await asked.future;

          when(() => api.getUserProfile(pubkey)).thenAnswer(
            (_) async => UserProfileFound(
              profile: UserProfileData(
                pubkey: pubkey,
                displayName: 'Newer',
                createdAt: DateTime.utc(2026, 5),
              ),
            ),
          );
          await repository.fetchFreshProfile(pubkey: pubkey);
          final cached = await repository.getCachedProfile(pubkey: pubkey);
          expect(cached?.displayName, 'Before');
          answer.complete();

          await saving;
        },
      );

      test(
        'returns the confirmed relay copy a settings save builds on',
        () async {
          const customFields = {...storedFields, 'bot': true};
          await openWithCachedProfile(
            apiTimestamp: publishedAt,
            relayContent: customFields,
          );

          final read = await repository.readProfileForSettingsSave(
            pubkey: pubkey,
          );

          expect(read.conclusive, isTrue);
          expect(read.profile?.rawData, customFields);
          expect(read.profile?.rawTags, relayTags);
          expect((await saveSettings()).rawData, {
            ...customFields,
            'nip05': 'alice@example.com',
          });
        },
      );

      for (final (:description, :arrange) in [
        (
          description: 'the projected fields disagree',
          arrange: () => openWithCachedProfile(
            apiTimestamp: publishedAt,
            relayContent: const {...storedFields, 'lud16': 'old@example.com'},
          ),
        ),
        (
          description: 'Funnelcake cannot confirm a current version',
          arrange: () async {
            await openWithCachedProfile(apiTimestamp: publishedAt);
            when(
              () => api.getCurrentProfileVersion(
                pubkey: pubkey,
                authorization: authorization,
              ),
            ).thenThrow(const FunnelcakeException('unavailable'));
          },
        ),
        (
          description: 'no relay holds a Kind 0',
          arrange: () async {
            await openWithCachedProfile(apiTimestamp: null);
            when(
              () => client.queryEventsDetailed(
                any(),
                useCache: any(named: 'useCache'),
                requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
              ),
            ).thenAnswer(
              (_) async =>
                  (events: <Event>[], timedOut: false, noRelays: false),
            );
          },
        ),
      ]) {
        test('is unfinished, as a settings save is deferred, when '
            '$description', () async {
          await arrange();

          expect(
            await repository.readProfileForSettingsSave(pubkey: pubkey),
            (profile: null, conclusive: false),
          );
          await expectLater(
            saveSettings(),
            throwsA(isA<ProfilePublishSeedUnavailableException>()),
          );
        });
      }
    });
  });
}
