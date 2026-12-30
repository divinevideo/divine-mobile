// ABOUTME: Tests the account-wide remix setting: strict kind 0 load, the
// ABOUTME: optimistic toggle publish, and revert-on-failure behaviour.

import 'dart:async';

import 'dart:convert';

import 'package:bloc_test/bloc_test.dart';
import 'package:db_client/db_client.dart' hide Filter;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart'
    show FunnelcakeApiClient;
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Event, Filter;
import 'package:openvine/blocs/remix_settings/remix_settings_cubit.dart';
import 'package:openvine/blocs/remix_settings/remix_settings_state.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:profile_repository/profile_repository.dart';

class _MockProfileRepository extends Mock implements ProfileRepository {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockHttpClient extends Mock implements http.Client {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

const _pubkey =
    'a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2';

const _defaultRelay = 'wss://relay.divine.test';

const _silentRelays = UnansweredProfileRelays(['wss://silent.example']);

UserProfile _profile({
  bool? allowVideoReuse,
  String pubkey = _pubkey,
  String displayName = 'Creator',
  String about = 'bio',
  DateTime? createdAt,
  String? eventId,
}) => UserProfile(
  pubkey: pubkey,
  displayName: displayName,
  about: about,
  website: 'https://creator.example',
  picture: 'https://cdn.example/p.png',
  banner: '#112233',
  rawData: {
    'display_name': displayName,
    'about': about,
    'custom_field': 'kept',
    divineAllowVideoReuseKey: ?allowVideoReuse,
  },
  createdAt: createdAt ?? DateTime(2026),
  eventId: eventId ?? 'a' * 64,
);

void main() {
  group(RemixSettingsCubit, () {
    late _MockProfileRepository repository;
    late List<UserProfile> savedProfiles;

    RemixSettingsCubit buildCubit({
      bool withRepository = true,
      String? pubkey = _pubkey,
    }) => RemixSettingsCubit(
      repository: withRepository ? repository : null,
      pubkey: pubkey,
      onProfileSaved: savedProfiles.add,
    );

    /// Answers the load's read and each save's seed read from [answer].
    void stubReadResult(Future<FreshProfileRead> Function() answer) {
      when(
        () => repository.readProfileForSettingsSave(
          pubkey: _pubkey,
          includeDefaultRelay: true,
        ),
      ).thenAnswer((_) => answer());
      when(
        () => repository.readProfileForSettingsSave(
          pubkey: _pubkey,
          includeDefaultRelay: true,
          retryDelays: const [Duration(milliseconds: 250)],
        ),
      ).thenAnswer((_) => answer());
    }

    void stubRead(Future<UserProfile?> Function() answer) => stubReadResult(
      () async => (profile: await answer(), conclusive: true),
    );

    /// Answers successive reads in order: the load first, then each save.
    void stubReads(List<FreshProfileRead> reads) {
      final pending = [...reads];
      stubReadResult(() async => pending.removeAt(0));
    }

    void stubSave(Future<UserProfile> Function(bool? allow) answer) {
      when(
        () => repository.saveProfileEvent(
          useLatestProfileFields: true,
          shouldPublish: any(named: 'shouldPublish'),
          displayName: any(named: 'displayName'),
          about: any(named: 'about'),
          website: any(named: 'website'),
          picture: any(named: 'picture'),
          banner: any(named: 'banner'),
          allowVideoReuse: any(named: 'allowVideoReuse'),
          currentProfile: any(named: 'currentProfile'),
        ),
      ).thenAnswer(
        (invocation) =>
            answer(invocation.namedArguments[#allowVideoReuse] as bool?),
      );
    }

    setUpAll(() {
      registerFallbackValue(_profile());
    });

    setUp(() {
      repository = _MockProfileRepository();
      savedProfiles = [];
    });

    group('load', () {
      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'reads the strict raw kind 0 and reflects a blocked account',
        setUp: () => stubRead(() async => _profile(allowVideoReuse: false)),
        build: buildCubit,
        act: (cubit) => cubit.load(),
        expect: () => [
          const RemixSettingsState(loadStatus: RemixSettingsLoadStatus.loading),
          const RemixSettingsState(
            loadStatus: RemixSettingsLoadStatus.ready,
            allowVideoReuse: false,
          ),
        ],
        verify: (_) => verify(
          () => repository.readProfileForSettingsSave(
            pubkey: _pubkey,
            includeDefaultRelay: true,
          ),
        ).called(1),
      );

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'allows remixing when the key is absent',
        setUp: () => stubRead(() async => _profile()),
        build: buildCubit,
        act: (cubit) => cubit.load(),
        expect: () => [
          const RemixSettingsState(loadStatus: RemixSettingsLoadStatus.loading),
          const RemixSettingsState(loadStatus: RemixSettingsLoadStatus.ready),
        ],
      );

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'loads as allowed and editable when the account has no kind 0',
        setUp: () =>
            stubReadResult(() async => (profile: null, conclusive: true)),
        build: buildCubit,
        act: (cubit) => cubit.load(),
        expect: () => [
          const RemixSettingsState(loadStatus: RemixSettingsLoadStatus.loading),
          isA<RemixSettingsState>()
              .having(
                (s) => s.loadStatus,
                'loadStatus',
                RemixSettingsLoadStatus.ready,
              )
              .having((s) => s.allowVideoReuse, 'allowVideoReuse', isTrue)
              .having((s) => s.canEdit, 'canEdit', isTrue),
        ],
      );

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'fails when the kind 0 read is inconclusive',
        setUp: () =>
            stubReadResult(() async => (profile: null, conclusive: false)),
        build: buildCubit,
        act: (cubit) => cubit.load(),
        expect: () => [
          const RemixSettingsState(loadStatus: RemixSettingsLoadStatus.loading),
          const RemixSettingsState(loadStatus: RemixSettingsLoadStatus.failure),
        ],
      );

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'fails when the read returns a profile it could not confirm',
        setUp: () => stubReadResult(
          () async => (profile: _profile(), conclusive: false),
        ),
        build: buildCubit,
        act: (cubit) => cubit.load(),
        expect: () => [
          const RemixSettingsState(loadStatus: RemixSettingsLoadStatus.loading),
          const RemixSettingsState(loadStatus: RemixSettingsLoadStatus.failure),
        ],
      );

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'fails when the profile belongs to another account',
        setUp: () => stubRead(() async => _profile(pubkey: 'b' * 64)),
        build: buildCubit,
        act: (cubit) => cubit.load(),
        expect: () => [
          const RemixSettingsState(loadStatus: RemixSettingsLoadStatus.loading),
          const RemixSettingsState(loadStatus: RemixSettingsLoadStatus.failure),
        ],
      );

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'fails and reports when the read throws',
        setUp: () => stubRead(() async => throw Exception('offline')),
        build: buildCubit,
        act: (cubit) => cubit.load(),
        errors: () => [isA<Exception>()],
        expect: () => [
          const RemixSettingsState(loadStatus: RemixSettingsLoadStatus.loading),
          const RemixSettingsState(loadStatus: RemixSettingsLoadStatus.failure),
        ],
      );

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'fails, reports and can retry when the read throws an Error',
        setUp: () {
          var reads = 0;
          stubReadResult(() async {
            if (reads++ == 0) throw StateError('broken read');
            return (
              profile: _profile(allowVideoReuse: false),
              conclusive: true,
            );
          });
        },
        build: buildCubit,
        act: (cubit) async {
          await cubit.load();
          await cubit.load();
        },
        errors: () => [
          isA<Reportable<Object>>().having(
            (r) => r.unwrap(),
            'unwrap',
            isA<StateError>(),
          ),
        ],
        expect: () => const [
          RemixSettingsState(loadStatus: RemixSettingsLoadStatus.loading),
          RemixSettingsState(loadStatus: RemixSettingsLoadStatus.failure),
          RemixSettingsState(loadStatus: RemixSettingsLoadStatus.loading),
          RemixSettingsState(
            loadStatus: RemixSettingsLoadStatus.ready,
            allowVideoReuse: false,
          ),
        ],
      );

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'names the relays that did not answer, and clears them on a retry',
        setUp: () {
          var reads = 0;
          stubReadResult(() async {
            if (++reads == 1) {
              throw const ProfileRelaysUnansweredException(_silentRelays);
            }
            return (profile: _profile(), conclusive: true);
          });
        },
        build: buildCubit,
        act: (cubit) async {
          await cubit.load();
          await cubit.load();
        },
        errors: () => [isA<ProfileRelaysUnansweredException>()],
        expect: () => const [
          RemixSettingsState(loadStatus: RemixSettingsLoadStatus.loading),
          RemixSettingsState(
            loadStatus: RemixSettingsLoadStatus.failure,
            unansweredRelays: _silentRelays,
          ),
          RemixSettingsState(loadStatus: RemixSettingsLoadStatus.loading),
          RemixSettingsState(loadStatus: RemixSettingsLoadStatus.ready),
        ],
      );

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'does nothing without a repository or signed-in account',
        build: () => buildCubit(withRepository: false),
        act: (cubit) => cubit.load(),
        expect: () => const <RemixSettingsState>[],
      );
    });

    group('setAllowVideoReuse', () {
      setUp(() => stubRead(() async => _profile()));

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'publishes the block over the current profile',
        setUp: () =>
            stubSave((allow) async => _profile(allowVideoReuse: allow)),
        build: buildCubit,
        act: (cubit) async {
          await cubit.load();
          await cubit.setAllowVideoReuse(false);
        },
        skip: 2,
        expect: () => const [
          RemixSettingsState(
            loadStatus: RemixSettingsLoadStatus.ready,
            allowVideoReuse: false,
            saveStatus: RemixSettingsSaveStatus.saving,
          ),
          RemixSettingsState(
            loadStatus: RemixSettingsLoadStatus.ready,
            allowVideoReuse: false,
          ),
        ],
        verify: (_) {
          verify(
            () => repository.saveProfileEvent(
              useLatestProfileFields: true,
              shouldPublish: any(named: 'shouldPublish'),
              displayName: 'Creator',
              about: 'bio',
              website: 'https://creator.example',
              picture: 'https://cdn.example/p.png',
              banner: '#112233',
              allowVideoReuse: false,
              currentProfile: _profile(),
            ),
          ).called(1);
          expect(savedProfiles, [_profile(allowVideoReuse: false)]);
        },
      );

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'publishes the fields of an edit made elsewhere since the load',
        setUp: () {
          final edited = _profile(
            displayName: 'Renamed',
            about: 'new bio',
            createdAt: DateTime(2026, 2),
            eventId: 'b' * 64,
          );
          stubReads([
            (profile: _profile(), conclusive: true),
            (profile: edited, conclusive: true),
          ]);
          stubSave((allow) async => _profile(allowVideoReuse: allow));
        },
        build: buildCubit,
        act: (cubit) async {
          await cubit.load();
          await cubit.setAllowVideoReuse(false);
        },
        verify: (_) => verify(
          () => repository.saveProfileEvent(
            useLatestProfileFields: true,
            shouldPublish: any(named: 'shouldPublish'),
            displayName: 'Renamed',
            about: 'new bio',
            website: 'https://creator.example',
            picture: 'https://cdn.example/p.png',
            banner: '#112233',
            allowVideoReuse: false,
            currentProfile: _profile(
              displayName: 'Renamed',
              about: 'new bio',
              createdAt: DateTime(2026, 2),
              eventId: 'b' * 64,
            ),
          ),
        ).called(1),
      );

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'publishes a first kind 0 when the account has none',
        setUp: () {
          stubReadResult(() async => (profile: null, conclusive: true));
          stubSave((allow) async => _profile(allowVideoReuse: allow));
        },
        build: buildCubit,
        act: (cubit) async {
          await cubit.load();
          await cubit.setAllowVideoReuse(false);
        },
        skip: 3,
        expect: () => const [
          RemixSettingsState(
            loadStatus: RemixSettingsLoadStatus.ready,
            allowVideoReuse: false,
          ),
        ],
        verify: (_) => verify(
          () => repository.saveProfileEvent(
            useLatestProfileFields: true,
            shouldPublish: any(named: 'shouldPublish'),
            displayName: '',
            allowVideoReuse: false,
          ),
        ).called(1),
      );

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'refuses the save and reverts when the re-read is inconclusive',
        setUp: () {
          stubReads([
            (profile: _profile(), conclusive: true),
            (profile: null, conclusive: false),
          ]);
          stubSave((allow) async => _profile(allowVideoReuse: allow));
        },
        build: buildCubit,
        act: (cubit) async {
          await cubit.load();
          await cubit.setAllowVideoReuse(false);
        },
        skip: 3,
        errors: () => [isA<Exception>()],
        expect: () => [
          isA<RemixSettingsState>()
              .having((s) => s.allowVideoReuse, 'rollback', isTrue)
              .having(
                (s) => s.saveStatus,
                'failure phase',
                RemixSettingsSaveStatus.failedRead,
              ),
        ],
        verify: (_) {
          verifyNever(
            () => repository.saveProfileEvent(
              useLatestProfileFields: true,
              shouldPublish: any(named: 'shouldPublish'),
              displayName: any(named: 'displayName'),
              about: any(named: 'about'),
              website: any(named: 'website'),
              picture: any(named: 'picture'),
              banner: any(named: 'banner'),
              allowVideoReuse: any(named: 'allowVideoReuse'),
              currentProfile: any(named: 'currentProfile'),
            ),
          );
          expect(savedProfiles, isEmpty);
        },
      );

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'can save after an inconclusive read without reloading the screen',
        setUp: () {
          stubReads([
            (profile: _profile(), conclusive: true),
            (profile: null, conclusive: false),
            (profile: _profile(about: 'new bio'), conclusive: true),
          ]);
          stubSave((allow) async => _profile(allowVideoReuse: allow));
        },
        build: buildCubit,
        act: (cubit) async {
          await cubit.load();
          await cubit.setAllowVideoReuse(false);
          expect(cubit.state.saveStatus, RemixSettingsSaveStatus.failedRead);
          await cubit.setAllowVideoReuse(false);
        },
        errors: () => [isA<Exception>()],
        verify: (cubit) {
          expect(cubit.state.allowVideoReuse, isFalse);
          expect(cubit.state.saveStatus, RemixSettingsSaveStatus.idle);
          verify(
            () => repository.readProfileForSettingsSave(
              pubkey: _pubkey,
              includeDefaultRelay: true,
              retryDelays: const [Duration(milliseconds: 250)],
            ),
          ).called(2);
          verify(
            () => repository.saveProfileEvent(
              useLatestProfileFields: true,
              shouldPublish: any(named: 'shouldPublish'),
              displayName: 'Creator',
              about: 'new bio',
              website: 'https://creator.example',
              picture: 'https://cdn.example/p.png',
              banner: '#112233',
              allowVideoReuse: false,
              currentProfile: _profile(about: 'new bio'),
            ),
          ).called(1);
        },
      );

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'refuses to publish when the save read belongs to another account',
        setUp: () => stubReads([
          (profile: _profile(), conclusive: true),
          (profile: _profile(pubkey: 'd' * 64), conclusive: true),
        ]),
        build: buildCubit,
        act: (cubit) async {
          await cubit.load();
          await cubit.setAllowVideoReuse(false);
        },
        skip: 3,
        errors: () => [isA<Exception>()],
        expect: () => const [
          RemixSettingsState(
            loadStatus: RemixSettingsLoadStatus.ready,
            saveStatus: RemixSettingsSaveStatus.failedRead,
          ),
        ],
        verify: (_) => verifyNever(
          () => repository.saveProfileEvent(
            useLatestProfileFields: true,
            shouldPublish: any(named: 'shouldPublish'),
            displayName: any(named: 'displayName'),
            about: any(named: 'about'),
            website: any(named: 'website'),
            picture: any(named: 'picture'),
            banner: any(named: 'banner'),
            allowVideoReuse: any(named: 'allowVideoReuse'),
            currentProfile: any(named: 'currentProfile'),
          ),
        ),
      );

      test('does not publish if closed during the save read', () async {
        final read = Completer<FreshProfileRead>();
        final cubit = buildCubit();
        await cubit.load();
        stubReadResult(() => read.future);
        final save = cubit.setAllowVideoReuse(false);
        await cubit.close();
        read.complete((profile: _profile(), conclusive: true));
        await save;

        verifyNever(
          () => repository.saveProfileEvent(
            useLatestProfileFields: true,
            shouldPublish: any(named: 'shouldPublish'),
            displayName: any(named: 'displayName'),
            about: any(named: 'about'),
            website: any(named: 'website'),
            picture: any(named: 'picture'),
            banner: any(named: 'banner'),
            allowVideoReuse: any(named: 'allowVideoReuse'),
            currentProfile: any(named: 'currentProfile'),
          ),
        );
      });

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'reverts the switch when the publish is rejected',
        setUp: () => stubSave(
          (_) async => throw const ProfilePublishFailedException('rejected'),
        ),
        build: buildCubit,
        act: (cubit) async {
          await cubit.load();
          await cubit.setAllowVideoReuse(false);
        },
        skip: 3,
        errors: () => [isA<ProfilePublishFailedException>()],
        expect: () => const [
          RemixSettingsState(
            loadStatus: RemixSettingsLoadStatus.ready,
            saveStatus: RemixSettingsSaveStatus.failedPublish,
          ),
        ],
        verify: (_) => expect(savedProfiles, isEmpty),
      );

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'reports a failed read when the save is held back without a relay to '
        'name',
        setUp: () => stubSave(
          (_) async =>
              throw const ProfilePublishSeedUnavailableException('deferred'),
        ),
        build: buildCubit,
        act: (cubit) async {
          await cubit.load();
          await cubit.setAllowVideoReuse(false);
        },
        skip: 3,
        errors: () => [isA<ProfilePublishSeedUnavailableException>()],
        expect: () => const [
          RemixSettingsState(
            loadStatus: RemixSettingsLoadStatus.ready,
            saveStatus: RemixSettingsSaveStatus.failedRead,
          ),
        ],
      );

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'names the network when no relays are connected',
        setUp: () => stubSave(
          (_) async => throw const NoRelaysConnectedException('offline'),
        ),
        build: buildCubit,
        act: (cubit) async {
          await cubit.load();
          await cubit.setAllowVideoReuse(false);
        },
        skip: 3,
        errors: () => [isA<NoRelaysConnectedException>()],
        expect: () => const [
          RemixSettingsState(
            loadStatus: RemixSettingsLoadStatus.ready,
            saveStatus: RemixSettingsSaveStatus.failedNoRelays,
          ),
        ],
      );

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'names the relays that kept the save from reading the profile, and '
        'clears them on the next try',
        setUp: () {
          var reads = 0;
          stubReadResult(() async {
            if (++reads == 2) {
              throw const ProfileRelaysUnansweredException(_silentRelays);
            }
            return (profile: _profile(), conclusive: true);
          });
          stubSave((allow) async => _profile(allowVideoReuse: allow));
        },
        build: buildCubit,
        act: (cubit) async {
          await cubit.load();
          await cubit.setAllowVideoReuse(false);
          await cubit.setAllowVideoReuse(false);
        },
        skip: 3,
        errors: () => [isA<ProfileRelaysUnansweredException>()],
        expect: () => const [
          RemixSettingsState(
            loadStatus: RemixSettingsLoadStatus.ready,
            saveStatus: RemixSettingsSaveStatus.failedRelaysUnanswered,
            unansweredRelays: _silentRelays,
          ),
          RemixSettingsState(
            loadStatus: RemixSettingsLoadStatus.ready,
            allowVideoReuse: false,
            saveStatus: RemixSettingsSaveStatus.saving,
          ),
          RemixSettingsState(
            loadStatus: RemixSettingsLoadStatus.ready,
            allowVideoReuse: false,
          ),
        ],
      );

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'names the network when no relay answers the read before the save',
        setUp: () {
          var reads = 0;
          stubReadResult(() async {
            if (++reads == 2) throw const NoRelaysConnectedException('offline');
            return (profile: _profile(), conclusive: true);
          });
        },
        build: buildCubit,
        act: (cubit) async {
          await cubit.load();
          await cubit.setAllowVideoReuse(false);
        },
        skip: 3,
        errors: () => [isA<NoRelaysConnectedException>()],
        expect: () => const [
          RemixSettingsState(
            loadStatus: RemixSettingsLoadStatus.ready,
            saveStatus: RemixSettingsSaveStatus.failedNoRelays,
          ),
        ],
      );

      blocTest<RemixSettingsCubit, RemixSettingsState>(
        'ignores a flip before the stored answer is known',
        build: buildCubit,
        act: (cubit) => cubit.setAllowVideoReuse(false),
        expect: () => const <RemixSettingsState>[],
        verify: (_) => verifyNever(
          () => repository.saveProfileEvent(
            useLatestProfileFields: true,
            shouldPublish: any(named: 'shouldPublish'),
            displayName: any(named: 'displayName'),
            allowVideoReuse: any(named: 'allowVideoReuse'),
            currentProfile: any(named: 'currentProfile'),
          ),
        ),
      );

      test('drops a late publish result after close', () async {
        final publish = Completer<UserProfile>();
        stubSave((_) => publish.future);
        final cubit = buildCubit();
        await cubit.load();

        final pending = cubit.setAllowVideoReuse(false);
        expect(cubit.state.saveStatus, RemixSettingsSaveStatus.saving);
        await cubit.close();
        publish.complete(_profile(allowVideoReuse: false));
        await pending;

        expect(cubit.state.saveStatus, RemixSettingsSaveStatus.saving);
        expect(savedProfiles, isEmpty);
      });
    });

    group('with a profile repository that publishes the save', () {
      late AppDatabase db;
      late _MockNostrClient client;
      late ProfileRepository profileRepository;

      RemixSettingsCubit buildPublishingCubit() => RemixSettingsCubit(
        repository: profileRepository,
        pubkey: _pubkey,
        onProfileSaved: savedProfiles.add,
      );

      /// Answers every read of the current kind 0 from the relays on the
      /// account's list and the default relay, which a remix save must reach.
      void stubKind0(Future<CurrentVersionRead> Function() answer) {
        when(
          () => client.readCurrentVersion(
            kind: 0,
            pubkey: _pubkey,
            extraRelays: const [_defaultRelay],
          ),
        ).thenAnswer((_) => answer());
      }

      /// Answers a save that must reach the default relay with [result].
      void stubDefaultRelayPublish(PublishResult Function(Event) result) {
        when(
          () => client.sendProfileAwaitOk(
            profileContent: any(named: 'profileContent'),
            tags: any(named: 'tags'),
            requireDefaultRelay: true,
          ),
        ).thenAnswer(
          (invocation) async => result(
            Event(
              _pubkey,
              0,
              invocation.namedArguments[#tags] as List<List<String>>,
              jsonEncode(invocation.namedArguments[#profileContent]),
            ),
          ),
        );
      }

      setUpAll(() {
        registerFallbackValue(<Filter>[]);
      });

      setUp(() {
        db = AppDatabase.test(NativeDatabase.memory());
        client = _MockNostrClient();
        profileRepository = ProfileRepository(
          nostrClient: client,
          userProfilesDao: db.userProfilesDao,
          httpClient: _MockHttpClient(),
        );
        when(() => client.publicKey).thenReturn(_pubkey);
        when(() => client.defaultRelayUrl).thenReturn(_defaultRelay);
        // Every relay answers, and none holds a kind 0 for the account.
        stubKind0(() async => const CurrentVersionAbsent());
        when(
          () => client.queryEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) async => <Event>[]);
        // Another relay accepting is enough for a save that need not reach
        // the default relay.
        when(
          () => client.sendProfileAwaitOk(
            profileContent: any(named: 'profileContent'),
          ),
        ).thenAnswer(
          (invocation) async => PublishSuccess(
            event: Event(
              _pubkey,
              0,
              const [],
              jsonEncode(invocation.namedArguments[#profileContent]),
            ),
          ),
        );
      });

      tearDown(() => db.close());

      test(
        'names a relay that goes silent once the repository reads again',
        () async {
          final event = Event(
            _pubkey,
            0,
            const [],
            '{"display_name":"Creator"}',
          );
          var reads = 0;
          stubKind0(
            () async => ++reads >= 3
                ? CurrentVersionFailed(
                    noRelay: false,
                    answeredRelays: const [_defaultRelay],
                    unansweredRelays: _silentRelays.urls,
                  )
                : CurrentVersionFound(event),
          );
          final cubit = buildPublishingCubit();
          addTearDown(cubit.close);
          await cubit.load();

          await cubit.setAllowVideoReuse(false);

          expect(
            cubit.state,
            const RemixSettingsState(
              loadStatus: RemixSettingsLoadStatus.ready,
              saveStatus: RemixSettingsSaveStatus.failedRelaysUnanswered,
              unansweredRelays: _silentRelays,
            ),
          );
          expect(savedProfiles, isEmpty);
          verifyNever(
            () => client.sendProfileAwaitOk(
              profileContent: any(named: 'profileContent'),
              tags: any(named: 'tags'),
              requireDefaultRelay: any(named: 'requireDefaultRelay'),
              createdAt: any(named: 'createdAt'),
            ),
          );
        },
      );

      test('preserves profile details from the newer publish seed', () async {
        final earlier = Event(
          _pubkey,
          0,
          const [],
          '{"display_name":"Creator","about":"Old bio","picture":"old"}',
          createdAt: 1790000000,
        );
        final later = Event(
          _pubkey,
          0,
          const [],
          '{"display_name":"New name","about":"New bio"}',
          createdAt: 1790000001,
        );
        var reads = 0;
        stubKind0(
          () async => CurrentVersionFound(++reads <= 2 ? earlier : later),
        );
        stubDefaultRelayPublish((event) => PublishSuccess(event: event));
        final cubit = buildPublishingCubit();
        addTearDown(cubit.close);
        await cubit.load();

        await cubit.setAllowVideoReuse(false);

        expect(savedProfiles.single.displayName, 'New name');
        expect(savedProfiles.single.about, 'New bio');
        expect(savedProfiles.single.picture, isNull);
        expect(savedProfiles.single.allowsVideoReuse, isFalse);
      });

      test('does not publish after close during the repository read', () async {
        final event = Event(_pubkey, 0, const [], '{"display_name":"Creator"}');
        final started = Completer<void>();
        final finish = Completer<void>();
        var reads = 0;
        stubKind0(() async {
          if (++reads == 3) {
            started.complete();
            await finish.future;
          }
          return CurrentVersionFound(event);
        });
        final cubit = buildPublishingCubit();
        addTearDown(cubit.close);
        await cubit.load();
        final save = cubit.setAllowVideoReuse(false);
        await started.future;
        await cubit.close();
        finish.complete();
        await save;

        verifyNever(
          () => client.sendProfileAwaitOk(
            profileContent: any(named: 'profileContent'),
            tags: any(named: 'tags'),
            requireDefaultRelay: any(named: 'requireDefaultRelay'),
            createdAt: any(named: 'createdAt'),
          ),
        );
      });

      test('preserves fields and tags removed on the newer profile', () async {
        final earlier = Event(
          _pubkey,
          0,
          [
            ['i', 'example:user'],
          ],
          '{"name":"creator","display_name":"Creator"}',
          createdAt: 1790000000,
        );
        final later = Event(
          _pubkey,
          0,
          const [],
          '{"name":"creator"}',
          createdAt: 1790000001,
        );
        var reads = 0;
        stubKind0(
          () async => CurrentVersionFound(++reads <= 2 ? earlier : later),
        );
        stubDefaultRelayPublish((event) => PublishSuccess(event: event));
        final cubit = buildPublishingCubit();
        addTearDown(cubit.close);
        await cubit.load();

        await cubit.setAllowVideoReuse(false);

        expect(savedProfiles.single.rawData, {
          'name': 'creator',
          divineAllowVideoReuseKey: false,
        });
        expect(savedProfiles.single.rawTags, isEmpty);
      });

      test('keeps a profile first published after the setting loads', () async {
        stubDefaultRelayPublish((event) => PublishSuccess(event: event));
        final cubit = buildPublishingCubit();
        addTearDown(cubit.close);
        await cubit.load();

        final firstProfile = Event(
          _pubkey,
          0,
          const [],
          '{"display_name":"Creator","about":"New bio"}',
          createdAt: 1700000000,
        );
        stubKind0(() async => CurrentVersionFound(firstProfile));

        await cubit.setAllowVideoReuse(false);

        expect(savedProfiles.single.displayName, 'Creator');
        expect(savedProfiles.single.about, 'New bio');
        expect(savedProfiles.single.allowsVideoReuse, isFalse);
      });

      test('seeds a first kind 0 from the cached profile, not empty '
          'fields', () async {
        await db.userProfilesDao.upsertProfile(_profile());
        stubDefaultRelayPublish((event) => PublishSuccess(event: event));
        final cubit = buildPublishingCubit();
        addTearDown(cubit.close);
        await cubit.load();

        await cubit.setAllowVideoReuse(false);

        expect(savedProfiles.single.displayName, 'Creator');
        expect(savedProfiles.single.about, 'bio');
        expect(savedProfiles.single.rawData['custom_field'], 'kept');
        expect(savedProfiles.single.allowsVideoReuse, isFalse);
      });

      test(
        'reverts the switch when only a relay other than the default one '
        'accepts the save',
        () async {
          stubDefaultRelayPublish((_) => const PublishFailed());
          final cubit = buildPublishingCubit();
          addTearDown(cubit.close);
          await cubit.load();
          expect(cubit.state.allowVideoReuse, isTrue);

          await cubit.setAllowVideoReuse(false);

          expect(
            cubit.state,
            const RemixSettingsState(
              loadStatus: RemixSettingsLoadStatus.ready,
              saveStatus: RemixSettingsSaveStatus.failedPublish,
            ),
          );
          expect(savedProfiles, isEmpty);
        },
      );

      test(
        'keeps the switch when the default relay accepts the save',
        () async {
          stubDefaultRelayPublish((event) => PublishSuccess(event: event));
          final cubit = buildPublishingCubit();
          addTearDown(cubit.close);
          await cubit.load();

          await cubit.setAllowVideoReuse(false);

          expect(
            cubit.state,
            const RemixSettingsState(
              loadStatus: RemixSettingsLoadStatus.ready,
              allowVideoReuse: false,
            ),
          );
          expect(savedProfiles.single.allowsVideoReuse, isFalse);
        },
      );

      test(
        'saves a newer profile only a slower indexer still serves',
        () async {
          Event kind0(String name, int createdAt) => Event(
            _pubkey,
            0,
            const [],
            '{"display_name":"$name"}',
            createdAt: createdAt,
          );
          final newer = kind0('Newer', 1790000100);
          final api = _MockFunnelcakeApiClient();
          when(() => api.isAvailable).thenReturn(true);
          when(() => api.getUserProfile(_pubkey)).thenAnswer(
            (_) async => UserProfileFound(
              profile: UserProfileData.fromJson(_pubkey, {
                'display_name': 'Newer',
                'profile_updated': DateTime.fromMillisecondsSinceEpoch(
                  1790000100 * 1000,
                  isUtc: true,
                ).toIso8601String(),
              }),
            ),
          );
          profileRepository = ProfileRepository(
            nostrClient: client,
            userProfilesDao: db.userProfilesDao,
            httpClient: _MockHttpClient(),
            funnelcakeApiClient: api,
          );
          await db.userProfilesDao.upsertProfile(
            UserProfile.fromNostrEvent(newer),
          );
          stubKind0(
            () async => CurrentVersionFound(kind0('Older', 1790000000)),
          );
          when(
            () => client.queryEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async {
            // The account's own relays have long answered by now.
            await pumpEventQueue();
            return [newer];
          });
          stubDefaultRelayPublish((event) => PublishSuccess(event: event));
          final cubit = buildPublishingCubit();
          addTearDown(cubit.close);
          await cubit.load();
          expect(cubit.state.loadStatus, RemixSettingsLoadStatus.ready);

          await cubit.setAllowVideoReuse(false);

          expect(cubit.state.saveStatus, RemixSettingsSaveStatus.idle);
          expect(savedProfiles.single.displayName, 'Newer');
          expect(savedProfiles.single.allowsVideoReuse, isFalse);
        },
      );

      test(
        'fails to load while REST has a profile no relay on the list serves',
        () async {
          // A save would wait for the relays to serve this profile, so the
          // screen must not offer a switch that cannot be saved.
          final api = _MockFunnelcakeApiClient();
          when(() => api.isAvailable).thenReturn(true);
          when(() => api.getUserProfile(_pubkey)).thenAnswer(
            (_) async => UserProfileFound(
              profile: UserProfileData.fromJson(_pubkey, const {
                'display_name': 'Creator',
              }),
            ),
          );
          profileRepository = ProfileRepository(
            nostrClient: client,
            userProfilesDao: db.userProfilesDao,
            httpClient: _MockHttpClient(),
            funnelcakeApiClient: api,
          );
          final cubit = buildPublishingCubit();
          addTearDown(cubit.close);

          await cubit.load();

          expect(cubit.state.loadStatus, RemixSettingsLoadStatus.failure);
        },
      );
    });
  });
}
