// ABOUTME: Saves a NIP-05 through a real ProfileRepository while the relay
// ABOUTME: copy of the profile is newer than the one the screen loaded.

import 'dart:async';
import 'dart:convert';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:db_client/db_client.dart' hide Filter, ProfileStats;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/blocs/profile_editor/profile_editor_bloc.dart';
import 'package:openvine/services/mention_resolution_service.dart';
import 'package:profile_repository/profile_repository.dart';

import '../../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockHttpClient extends Mock implements Client {}

class _MockBlossomUploadService extends Mock implements BlossomUploadService {}

class _MockMentionResolutionService extends Mock
    implements MentionResolutionService {}

void main() {
  group('$ProfileEditorBloc NIP-05 save seed', () {
    final pubkey = testPubkeyFromSeed(1);

    Event kind0(Map<String, dynamic> content, {required int createdAt}) =>
        Event(pubkey, 0, const [], jsonEncode(content), createdAt: createdAt);

    // The profile the NIP-05 screen loaded (or showed from cache).
    final loadedCopy = kind0({
      'display_name': 'Loaded name',
      'about': 'Loaded bio',
      'picture': 'https://example.com/loaded.png',
      'banner': 'https://example.com/loaded-banner.png',
    }, createdAt: 1790000000);

    // What another device has published since.
    final newerCopy = kind0({
      'display_name': 'Newer name',
      'about': 'Newer bio',
      'picture': 'https://example.com/newer.png',
      'banner': 'https://example.com/newer-banner.png',
    }, createdAt: 1790000100);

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
      when(
        () => client.queryEvents(
          any(),
          tempRelays: any(named: 'tempRelays'),
          useCache: any(named: 'useCache'),
        ),
      ).thenAnswer((_) async => <Event>[]);
      when(
        () => client.queryEventsDetailed(
          any(),
          useCache: any(named: 'useCache'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).thenAnswer(
        (_) async => (events: [newerCopy], timedOut: false, noRelays: false),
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
            const [],
            jsonEncode(invocation.namedArguments[#profileContent]),
          ),
        ),
      );
    });

    tearDown(() async => db.close());

    test('keeps the profile fields another device saved since the screen '
        'loaded', () async {
      final bloc = ProfileEditorBloc(
        profileRepository: repository,
        blossomUploadService: _MockBlossomUploadService(),
        hasExistingProfile: true,
        currentUserPubkey: pubkey,
      );
      addTearDown(bloc.close);

      bloc
        ..add(const Nip05ModeChanged(Nip05Mode.external_))
        ..add(const ExternalNip05Changed('alice@example.com'))
        ..add(
          ProfileNip05Saved(
            currentProfile: UserProfile.fromNostrEvent(loadedCopy),
          ),
        );
      await bloc.stream
          .firstWhere((state) => state.status == ProfileEditorStatus.success)
          .timeout(const Duration(seconds: 5));
      await untilCalled(
        () => client.sendProfileAwaitOk(
          profileContent: any(named: 'profileContent'),
          tags: any(named: 'tags'),
          requireDefaultRelay: any(named: 'requireDefaultRelay'),
        ),
      ).timeout(const Duration(seconds: 5));

      final content =
          verify(
                () => client.sendProfileAwaitOk(
                  profileContent: captureAny(named: 'profileContent'),
                  tags: any(named: 'tags'),
                  requireDefaultRelay: any(named: 'requireDefaultRelay'),
                ),
              ).captured.single
              as Map<String, dynamic>;
      expect(content['nip05'], 'alice@example.com');
      expect(content['display_name'], 'Newer name');
      expect(content['about'], 'Newer bio');
      expect(content['picture'], 'https://example.com/newer.png');
      expect(content['banner'], 'https://example.com/newer-banner.png');
    });

    group('when Edit Profile was seeded with a NIP-05 since removed', () {
      // newerCopy, which the relays now serve, has no NIP-05: another device
      // removed it after the cache that seeded the form.
      late ProfileEditorBloc bloc;

      setUp(() {
        bloc = ProfileEditorBloc(
          profileRepository: repository,
          blossomUploadService: _MockBlossomUploadService(),
          hasExistingProfile: true,
          currentUserPubkey: pubkey,
        );
      });

      tearDown(() => bloc.close());

      Future<Map<String, dynamic>> saveEditedBio({String? username}) async {
        bloc.add(
          ProfileSaved(
            pubkey: pubkey,
            displayName: 'Loaded name',
            about: 'Edited bio',
            username: username,
          ),
        );
        await untilCalled(
          () => client.sendProfileAwaitOk(
            profileContent: any(named: 'profileContent'),
            tags: any(named: 'tags'),
            requireDefaultRelay: any(named: 'requireDefaultRelay'),
          ),
        ).timeout(const Duration(seconds: 5));
        return verify(
              () => client.sendProfileAwaitOk(
                profileContent: captureAny(named: 'profileContent'),
                tags: any(named: 'tags'),
                requireDefaultRelay: any(named: 'requireDefaultRelay'),
              ),
            ).captured.single
            as Map<String, dynamic>;
      }

      /// Saves an edited bio in an editor seeded by [seed], and lets the editor
      /// load clear that NIP-05 while the save runs.
      Future<Map<String, dynamic>> saveWhileLoadClearsNip05(
        List<ProfileEditorEvent> seed, {
        required String username,
      }) async {
        final mentions = _MockMentionResolutionService();
        final resolved = Completer<MentionResolutionResult>();
        when(
          () => mentions.resolveTextMentions(
            rawText: any(named: 'rawText'),
            currentUserPubkey: any(named: 'currentUserPubkey'),
          ),
        ).thenAnswer((_) => resolved.future);
        final racing = ProfileEditorBloc(
          profileRepository: repository,
          blossomUploadService: _MockBlossomUploadService(),
          hasExistingProfile: true,
          currentUserPubkey: pubkey,
          mentionResolutionService: mentions,
        );
        addTearDown(racing.close);
        final finished = racing.stream.firstWhere(
          (state) =>
              state.status == ProfileEditorStatus.success ||
              state.status == ProfileEditorStatus.failure,
        );

        seed.forEach(racing.add);
        await pumpEventQueue();
        racing.add(
          ProfileSaved(
            pubkey: pubkey,
            displayName: 'Loaded name',
            about: 'Edited bio',
            username: username,
          ),
        );
        await untilCalled(
          () => mentions.resolveTextMentions(
            rawText: any(named: 'rawText'),
            currentUserPubkey: any(named: 'currentUserPubkey'),
          ),
        ).timeout(const Duration(seconds: 5));
        // The editor load settles on newerCopy, which has no NIP-05, while
        // the save is still resolving bio mentions.
        racing.add(const InitialNip05Cleared());
        await pumpEventQueue();
        resolved.complete(
          const MentionResolutionResult(
            canonicalText: 'Edited bio',
            resolvedPubkeys: [],
            unresolvedTokens: [],
          ),
        );

        expect(
          (await finished.timeout(const Duration(seconds: 5))).status,
          ProfileEditorStatus.success,
        );
        await untilCalled(
          () => client.sendProfileAwaitOk(
            profileContent: any(named: 'profileContent'),
            tags: any(named: 'tags'),
            requireDefaultRelay: any(named: 'requireDefaultRelay'),
          ),
        ).timeout(const Duration(seconds: 5));
        return verify(
              () => client.sendProfileAwaitOk(
                profileContent: captureAny(named: 'profileContent'),
                tags: any(named: 'tags'),
                requireDefaultRelay: any(named: 'requireDefaultRelay'),
              ),
            ).captured.single
            as Map<String, dynamic>;
      }

      test('does not publish an untouched external address back', () async {
        bloc
          ..add(const InitialExternalNip05Set('alice@example.com'))
          ..add(const Nip05ModeChanged(Nip05Mode.external_))
          ..add(const ExternalNip05Changed('alice@example.com'));

        final content = await saveEditedBio(username: '');

        expect(content['about'], 'Edited bio');
        expect(content.containsKey('nip05'), isFalse);
      });

      test('does not publish an untouched address with capital letters '
          'back', () async {
        bloc
          ..add(const InitialExternalNip05Set('Alice@Example.com'))
          ..add(const Nip05ModeChanged(Nip05Mode.external_))
          ..add(const ExternalNip05Changed('Alice@Example.com'));

        final content = await saveEditedBio(username: '');

        expect(content['about'], 'Edited bio');
        expect(content.containsKey('nip05'), isFalse);
      });

      test('the NIP-05 screen still publishes the address it shows', () async {
        bloc
          ..add(const InitialExternalNip05Set('alice@example.com'))
          ..add(const Nip05ModeChanged(Nip05Mode.external_))
          ..add(const ExternalNip05Changed('alice@example.com'))
          ..add(
            ProfileNip05Saved(
              currentProfile: UserProfile.fromNostrEvent(loadedCopy),
            ),
          );
        await untilCalled(
          () => client.sendProfileAwaitOk(
            profileContent: any(named: 'profileContent'),
            tags: any(named: 'tags'),
            requireDefaultRelay: any(named: 'requireDefaultRelay'),
          ),
        ).timeout(const Duration(seconds: 5));

        final content =
            verify(
                  () => client.sendProfileAwaitOk(
                    profileContent: captureAny(named: 'profileContent'),
                    tags: any(named: 'tags'),
                    requireDefaultRelay: any(named: 'requireDefaultRelay'),
                  ),
                ).captured.single
                as Map<String, dynamic>;
        expect(content['nip05'], 'alice@example.com');
      });

      test('does not publish an untouched Divine handle back', () async {
        bloc.add(const InitialUsernameSet('alice'));

        final content = await saveEditedBio(username: 'alice');

        expect(content['about'], 'Edited bio');
        expect(content.containsKey('nip05'), isFalse);
      });

      test('does not claim a seeded handle that the editor load clears while '
          'the save runs', () async {
        final content = await saveWhileLoadClearsNip05(
          const [InitialUsernameSet('alice')],
          username: 'alice',
        );

        expect(content['about'], 'Edited bio');
        expect(content.containsKey('nip05'), isFalse);
      });

      test('does not publish a seeded external address that the editor load '
          'clears while the save runs', () async {
        final content = await saveWhileLoadClearsNip05(
          const [
            InitialExternalNip05Set('alice@example.com'),
            Nip05ModeChanged(Nip05Mode.external_),
            ExternalNip05Changed('alice@example.com'),
          ],
          username: '',
        );

        expect(content['about'], 'Edited bio');
        expect(content.containsKey('nip05'), isFalse);
      });
    });

    test('waits for the loaded profile when an old REST row outranks it in the '
        'cache', () async {
      // Cached before undated REST rows were dated at the epoch: its made-up
      // current time stops the loaded raw profile from replacing it.
      await db.userProfilesDao.upsertProfile(
        UserProfile(
          pubkey: pubkey,
          displayName: 'Legacy REST',
          rawData: const {'display_name': 'Legacy REST'},
          createdAt: DateTime.now(),
          eventId: 'rest-$pubkey',
        ),
      );
      when(
        () => client.queryEventsDetailed(
          any(),
          useCache: any(named: 'useCache'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).thenAnswer(
        (_) async => (events: [loadedCopy], timedOut: false, noRelays: false),
      );
      final bloc = ProfileEditorBloc(
        profileRepository: repository,
        blossomUploadService: _MockBlossomUploadService(),
        hasExistingProfile: true,
        currentUserPubkey: pubkey,
      );
      addTearDown(bloc.close);

      bloc
        ..add(const Nip05ModeChanged(Nip05Mode.external_))
        ..add(const ExternalNip05Changed('alice@example.com'))
        ..add(
          ProfileNip05Saved(
            currentProfile: UserProfile.fromNostrEvent(newerCopy),
          ),
        );
      await untilCalled(
        () => client.queryEventsDetailed(
          any(),
          useCache: any(named: 'useCache'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).timeout(const Duration(seconds: 5));
      await pumpEventQueue();
      verifyNever(
        () => client.sendProfileAwaitOk(
          profileContent: any(named: 'profileContent'),
          tags: any(named: 'tags'),
          requireDefaultRelay: any(named: 'requireDefaultRelay'),
        ),
      );

      when(
        () => client.queryEventsDetailed(
          any(),
          useCache: any(named: 'useCache'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).thenAnswer(
        (_) async => (events: [newerCopy], timedOut: false, noRelays: false),
      );
      expect(
        await repository.drivePendingSave(pubkey),
        PendingSaveDriveOutcome.confirmed,
      );
      final content =
          verify(
                () => client.sendProfileAwaitOk(
                  profileContent: captureAny(named: 'profileContent'),
                  tags: any(named: 'tags'),
                  requireDefaultRelay: any(named: 'requireDefaultRelay'),
                ),
              ).captured.single
              as Map<String, dynamic>;
      expect(content['display_name'], 'Newer name');
      expect(content['nip05'], 'alice@example.com');
    });

    test('does not wait on the made-up time of an old REST row the screen '
        'loaded', () async {
      final bloc = ProfileEditorBloc(
        profileRepository: repository,
        blossomUploadService: _MockBlossomUploadService(),
        hasExistingProfile: true,
        currentUserPubkey: pubkey,
      );
      addTearDown(bloc.close);

      bloc
        ..add(const Nip05ModeChanged(Nip05Mode.external_))
        ..add(const ExternalNip05Changed('alice@example.com'))
        ..add(
          ProfileNip05Saved(
            currentProfile: UserProfile(
              pubkey: pubkey,
              displayName: 'Legacy REST',
              rawData: const {'display_name': 'Legacy REST'},
              createdAt: DateTime.now(),
              eventId: 'rest-$pubkey',
            ),
          ),
        );
      await untilCalled(
        () => client.sendProfileAwaitOk(
          profileContent: any(named: 'profileContent'),
          tags: any(named: 'tags'),
          requireDefaultRelay: any(named: 'requireDefaultRelay'),
        ),
      ).timeout(const Duration(seconds: 5));

      final content =
          verify(
                () => client.sendProfileAwaitOk(
                  profileContent: captureAny(named: 'profileContent'),
                  tags: any(named: 'tags'),
                  requireDefaultRelay: any(named: 'requireDefaultRelay'),
                ),
              ).captured.single
              as Map<String, dynamic>;
      expect(content['display_name'], 'Newer name');
      expect(content['nip05'], 'alice@example.com');
    });

    test('saves the NIP-05 of a profile that has no display name', () async {
      final nameless = kind0({'about': 'Newer bio'}, createdAt: 1790000100);
      when(
        () => client.queryEventsDetailed(
          any(),
          useCache: any(named: 'useCache'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).thenAnswer(
        (_) async => (events: [nameless], timedOut: false, noRelays: false),
      );
      final bloc = ProfileEditorBloc(
        profileRepository: repository,
        blossomUploadService: _MockBlossomUploadService(),
        hasExistingProfile: true,
        currentUserPubkey: pubkey,
      );
      addTearDown(bloc.close);

      bloc
        ..add(const Nip05ModeChanged(Nip05Mode.external_))
        ..add(const ExternalNip05Changed('alice@example.com'))
        ..add(
          ProfileNip05Saved(
            currentProfile: UserProfile.fromNostrEvent(nameless),
          ),
        );
      await untilCalled(
        () => client.sendProfileAwaitOk(
          profileContent: any(named: 'profileContent'),
          tags: any(named: 'tags'),
          requireDefaultRelay: any(named: 'requireDefaultRelay'),
        ),
      ).timeout(const Duration(seconds: 5));

      final content =
          verify(
                () => client.sendProfileAwaitOk(
                  profileContent: captureAny(named: 'profileContent'),
                  tags: any(named: 'tags'),
                  requireDefaultRelay: any(named: 'requireDefaultRelay'),
                ),
              ).captured.single
              as Map<String, dynamic>;
      expect(content['nip05'], 'alice@example.com');
      expect(content['about'], 'Newer bio');
      expect(content.containsKey('display_name'), isFalse);
    });
  });
}
