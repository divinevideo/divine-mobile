// ABOUTME: Pins that a profile save goes out from a phone whose stored profile
// ABOUTME: came from the API on app 1.0.15 or older (#12342).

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
      required Map<String, String> content,
    }) => Event(
      pubkey,
      0,
      relayTags,
      jsonEncode(content),
      createdAt: createdAt.millisecondsSinceEpoch ~/ 1000,
    );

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
    }

    Future<void> openWithCachedProfile({
      required DateTime apiTimestamp,
      Map<String, String> relayContent = storedFields,
    }) async {
      directory = Directory.systemTemp.createTempSync('old_rest_cache');
      final file = File('${directory.path}/app.db');

      final oldInstall = AppDatabase.test(NativeDatabase(file));
      await oldInstall.userProfilesDao.upsertProfile(
        UserProfile(
          pubkey: pubkey,
          eventId: 'rest-$pubkey',
          displayName: 'Before',
          about: 'Bio',
          rawData: storedFields,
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
            displayName: 'Before',
            about: 'Bio',
            createdAt: apiTimestamp,
          ),
        ),
      );
      when(() => api.currentProfileVersionUri(pubkey: pubkey)).thenReturn(
        versionUri,
      );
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
      when(
        () => client.queryEvents(
          any(),
          tempRelays: any(named: 'tempRelays'),
          useCache: any(named: 'useCache'),
        ),
      ).thenAnswer((_) async => <Event>[]);
      final event = relayProfile(createdAt: publishedAt, content: relayContent);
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

    Future<void> expectConfirmedEdit() async {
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
      expect(published.first, {'display_name': 'After', 'about': 'Bio'});
      expect(published.last, relayTags);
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
  });
}
