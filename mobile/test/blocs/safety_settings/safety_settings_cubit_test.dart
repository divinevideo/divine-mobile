// ABOUTME: Unit tests for SafetySettingsCubit — initial snapshot, the three
// ABOUTME: toggle cascades, labeler add/remove, unblock, and the blocklist
// ABOUTME: stream subscription that drives reactive blocked-user refreshes.

import 'dart:async';

import 'package:badge_repository/badge_repository.dart';
import 'package:bloc/bloc.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/safety_settings/safety_settings_cubit.dart';
import 'package:openvine/blocs/safety_settings/safety_settings_state.dart';
import 'package:openvine/repositories/badge_claimant_rules.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/divine_host_filter_service.dart';
import 'package:openvine/services/dm_video_blur_preference_service.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/services/video_provenance_filter_service.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_pubkeys.dart';

class _MockAgeVerificationService extends Mock
    implements AgeVerificationService {}

class _RefusingPreferences extends Mock implements SharedPreferences {}

class _MockContentFilterService extends Mock implements ContentFilterService {}

class _MockVideoEventService extends Mock implements VideoEventService {}

class _MockDivineHostFilterService extends Mock
    implements DivineHostFilterService {}

class _MockVideoProvenanceFilterService extends Mock
    implements VideoProvenanceFilterService {}

class _MockModerationLabelService extends Mock
    implements ModerationLabelService {}

class _MockFollowRepository extends Mock implements FollowRepository {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _RecordingObserver extends BlocObserver {
  final errors = <Object>[];

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    errors.add(error);
    super.onError(bloc, error, stackTrace);
  }
}

void main() {
  group(SafetySettingsCubit, () {
    late _MockAgeVerificationService ageService;
    late _MockContentFilterService filterService;
    late _MockVideoEventService videoEventService;
    late _MockDivineHostFilterService divineHostFilterService;
    late _MockVideoProvenanceFilterService provenanceFilterService;
    late _MockModerationLabelService moderationLabelService;
    late _MockFollowRepository followRepository;
    late _MockContentBlocklistRepository blocklistRepository;
    late StreamController<ContentPolicyState> blocklistStream;

    setUp(() {
      ageService = _MockAgeVerificationService();
      filterService = _MockContentFilterService();
      videoEventService = _MockVideoEventService();
      divineHostFilterService = _MockDivineHostFilterService();
      provenanceFilterService = _MockVideoProvenanceFilterService();
      when(() => provenanceFilterService.showVerifiedOnly).thenReturn(false);
      moderationLabelService = _MockModerationLabelService();
      followRepository = _MockFollowRepository();
      blocklistRepository = _MockContentBlocklistRepository();
      blocklistStream = StreamController<ContentPolicyState>.broadcast();

      when(() => ageService.isAdultContentVerified).thenReturn(false);
      when(() => ageService.isMatureContentVerified).thenReturn(false);

      when(
        () => divineHostFilterService.showDivineHostedOnly,
      ).thenReturn(true);

      when(
        () => moderationLabelService.isFollowingModerationEnabled,
      ).thenReturn(false);
      when(() => moderationLabelService.customLabelers).thenReturn(<String>{});

      when(() => followRepository.followingPubkeys).thenReturn(const []);

      when(
        () => blocklistRepository.runtimeBlockedUsers,
      ).thenReturn(<String>{});
      when(
        () => blocklistRepository.stateStream,
      ).thenAnswer((_) => blocklistStream.stream);
    });

    tearDown(() async {
      await blocklistStream.close();
    });

    void stubSettingsInitialization() {
      when(ageService.initialize).thenAnswer((_) async {});
      when(() => ageService.isAwaitingAccountStatus).thenReturn(false);
      when(() => moderationLabelService.ensureLoaded())
          .thenAnswer((_) async {});
    }

    SafetySettingsCubit buildCubit({
      bool isAdultContentLocked = false,
      DmVideoBlurPreferenceService? dmVideoBlurPreferenceService,
      BadgeClaimantRules? claimantRules,
    }) => SafetySettingsCubit(
      ageVerificationService: ageService,
      contentFilterService: filterService,
      videoEventService: videoEventService,
      divineHostFilterService: divineHostFilterService,
      provenanceFilterService: provenanceFilterService,
      moderationLabelService: moderationLabelService,
      followRepository: followRepository,
      contentBlocklistRepository: blocklistRepository,
      isAdultContentLocked: isAdultContentLocked,
      dmVideoBlurPreferenceService: dmVideoBlurPreferenceService,
      claimantRules: claimantRules,
    );

    blocTest<SafetySettingsCubit, SafetySettingsState>(
      'load() surfaces that the account status is not known yet',
      setUp: () {
        stubSettingsInitialization();
        when(() => ageService.isAwaitingAccountStatus).thenReturn(true);
      },
      build: buildCubit,
      act: (cubit) => cubit.load(),
      verify: (cubit) => expect(cubit.state.isAwaitingAccountStatus, isTrue),
    );

    blocTest<SafetySettingsCubit, SafetySettingsState>(
      'load() surfaces isAdultContentLocked for a protected minor',
      setUp: () {
        stubSettingsInitialization();
      },
      build: () => buildCubit(isAdultContentLocked: true),
      act: (cubit) => cubit.load(),
      expect: () => [
        isA<SafetySettingsState>().having(
          (s) => s.status,
          'status',
          SafetySettingsStatus.loading,
        ),
        isA<SafetySettingsState>()
            .having((s) => s.status, 'status', SafetySettingsStatus.ready)
            .having((s) => s.isAdultContentLocked, 'locked', true),
      ],
    );

    blocTest<SafetySettingsCubit, SafetySettingsState>(
      'setAgeVerified is a no-op when adult content is locked',
      build: () => buildCubit(isAdultContentLocked: true),
      act: (cubit) => cubit.setAgeVerified(true),
      verify: (_) {
        verifyNever(() => ageService.setMatureContentVerified(true));
      },
    );

    blocTest<SafetySettingsCubit, SafetySettingsState>(
      'marks age verification web-managed on Apple storefronts and ignores '
      'setAgeVerified(false)',
      setUp: () {
        debugUsesWebOnlyNsfwControlsOverride = true;
        stubSettingsInitialization();
        when(() => ageService.isAdultContentVerified).thenReturn(true);
        when(() => ageService.isMatureContentVerified).thenReturn(true);
      },
      tearDown: () => debugUsesWebOnlyNsfwControlsOverride = null,
      build: buildCubit,
      act: (cubit) async {
        await cubit.load();
        await cubit.setAgeVerified(false);
      },
      expect: () => [
        const SafetySettingsState(),
        isA<SafetySettingsState>()
            .having((s) => s.status, 'status', SafetySettingsStatus.ready)
            .having((s) => s.isAgeVerified, 'isAgeVerified', true)
            .having(
              (s) => s.isAgeVerificationManagedOnWeb,
              'isAgeVerificationManagedOnWeb',
              true,
            ),
      ],
      verify: (_) {
        verifyNever(() => ageService.setMatureContentVerified(any()));
      },
    );

    blocTest<SafetySettingsCubit, SafetySettingsState>(
      'load snapshots all settings and emits ready',
      setUp: () {
        stubSettingsInitialization();

        when(() => ageService.isAdultContentVerified).thenReturn(true);
        when(() => ageService.isMatureContentVerified).thenReturn(true);
        when(
          () => moderationLabelService.isFollowingModerationEnabled,
        ).thenReturn(true);
        when(
          () => divineHostFilterService.showDivineHostedOnly,
        ).thenReturn(false);
        when(
          () => moderationLabelService.customLabelers,
        ).thenReturn({'labeler_a'});
        when(
          () => blocklistRepository.runtimeBlockedUsers,
        ).thenReturn({'blocked_a', 'blocked_b'});
      },
      build: buildCubit,
      act: (cubit) => cubit.load(),
      expect: () => [
        const SafetySettingsState(),
        isA<SafetySettingsState>()
            .having((s) => s.status, 'status', SafetySettingsStatus.ready)
            .having((s) => s.isAgeVerified, 'isAgeVerified', true)
            .having(
              (s) => s.isPeopleIFollowEnabled,
              'isPeopleIFollowEnabled',
              true,
            )
            .having(
              (s) => s.showDivineHostedOnly,
              'showDivineHostedOnly',
              false,
            )
            .having(
              (s) => s.customLabelers,
              'customLabelers',
              {'labeler_a'},
            )
            .having(
              (s) => s.blockedUsers,
              'blockedUsers',
              {'blocked_a', 'blocked_b'},
            ),
      ],
      verify: (_) {
        verify(ageService.initialize).called(1);
        verify(() => moderationLabelService.ensureLoaded()).called(1);
        verifyNever(() => moderationLabelService.initialize());
      },
    );

    blocTest<SafetySettingsCubit, SafetySettingsState>(
      'setAgeVerified(true) unlocks adult categories and emits',
      seed: () => const SafetySettingsState(status: SafetySettingsStatus.ready),
      setUp: () {
        when(() => ageService.setMatureContentVerified(true))
            .thenAnswer((_) async => true);
        when(filterService.unlockAdultCategories).thenAnswer((_) async {});
      },
      build: buildCubit,
      act: (cubit) => cubit.setAgeVerified(true),
      expect: () => [
        isA<SafetySettingsState>().having(
          (s) => s.isAgeVerified,
          'isAgeVerified',
          true,
        ),
      ],
      verify: (_) {
        verify(() => ageService.setMatureContentVerified(true)).called(1);
        verify(filterService.unlockAdultCategories).called(1);
        verifyNever(filterService.lockAdultCategories);
        verifyNever(videoEventService.filterAdultContentFromExistingVideos);
      },
    );

    blocTest<SafetySettingsCubit, SafetySettingsState>(
      'setAgeVerified(false) locks adult categories and filters existing feed',
      seed: () => const SafetySettingsState(
        status: SafetySettingsStatus.ready,
        isAgeVerified: true,
      ),
      setUp: () {
        when(() => ageService.setMatureContentVerified(false))
            .thenAnswer((_) async => true);
        when(filterService.lockAdultCategories).thenAnswer((_) async {});
        when(videoEventService.filterAdultContentFromExistingVideos)
            .thenReturn(0);
      },
      build: buildCubit,
      act: (cubit) => cubit.setAgeVerified(false),
      expect: () => [
        isA<SafetySettingsState>().having(
          (s) => s.isAgeVerified,
          'isAgeVerified',
          false,
        ),
      ],
      verify: (_) {
        verify(() => ageService.setMatureContentVerified(false)).called(1);
        verify(filterService.lockAdultCategories).called(1);
        verify(
          videoEventService.filterAdultContentFromExistingVideos,
        ).called(1);
        verifyNever(filterService.unlockAdultCategories);
      },
    );

    blocTest<SafetySettingsCubit, SafetySettingsState>(
      'setAgeVerified reverts without unlocking when account binding is lost',
      seed: () => const SafetySettingsState(status: SafetySettingsStatus.ready),
      setUp: () {
        when(
          () => ageService.setMatureContentVerified(true),
        ).thenAnswer((_) async => false);
      },
      build: buildCubit,
      act: (cubit) => cubit.setAgeVerified(true),
      expect: () => [
        isA<SafetySettingsState>().having(
          (s) => s.isAgeVerified,
          'optimistic isAgeVerified',
          true,
        ),
        isA<SafetySettingsState>().having(
          (s) => s.isAgeVerified,
          'restored isAgeVerified',
          false,
        ),
      ],
      verify: (_) {
        verifyNever(filterService.unlockAdultCategories);
        verifyNever(filterService.lockAdultCategories);
      },
    );

    blocTest<SafetySettingsCubit, SafetySettingsState>(
      'setShowDivineHostedOnly persists and emits',
      seed: () => const SafetySettingsState(status: SafetySettingsStatus.ready),
      setUp: () {
        when(() => divineHostFilterService.setShowDivineHostedOnly(false))
            .thenAnswer((_) async {});
      },
      build: buildCubit,
      act: (cubit) => cubit.setShowDivineHostedOnly(false),
      expect: () => [
        isA<SafetySettingsState>().having(
          (s) => s.showDivineHostedOnly,
          'showDivineHostedOnly',
          false,
        ),
      ],
      verify: (_) {
        verify(
          () => divineHostFilterService.setShowDivineHostedOnly(false),
        ).called(1);
      },
    );

    blocTest<SafetySettingsCubit, SafetySettingsState>(
      'setPeopleIFollowEnabled passes the current followed-pubkeys list',
      seed: () => const SafetySettingsState(status: SafetySettingsStatus.ready),
      setUp: () {
        when(
          () => moderationLabelService.setFollowingModerationEnabled(
            true,
            followedPubkeys: ['follow_a', 'follow_b'],
          ),
        ).thenAnswer((_) async {});

        when(
          () => followRepository.followingPubkeys,
        ).thenReturn(['follow_a', 'follow_b']);
      },
      build: buildCubit,
      act: (cubit) => cubit.setPeopleIFollowEnabled(true),
      expect: () => [
        isA<SafetySettingsState>().having(
          (s) => s.isPeopleIFollowEnabled,
          'isPeopleIFollowEnabled',
          true,
        ),
      ],
      verify: (_) {
        verify(
          () => moderationLabelService.setFollowingModerationEnabled(
            true,
            followedPubkeys: ['follow_a', 'follow_b'],
          ),
        ).called(1);
      },
    );

    test('setPeopleIFollowEnabled flips the toggle before the sync '
        'completes', () async {
      final sync = Completer<void>();
      when(
        () => moderationLabelService.setFollowingModerationEnabled(
          any(),
          followedPubkeys: any(named: 'followedPubkeys'),
        ),
      ).thenAnswer((_) => sync.future);
      final cubit = buildCubit();
      addTearDown(cubit.close);

      final pending = cubit.setPeopleIFollowEnabled(true);
      expect(cubit.state.isPeopleIFollowEnabled, isTrue);

      sync.complete();
      await pending;
      expect(cubit.state.isPeopleIFollowEnabled, isTrue);
    });

    test('setPeopleIFollowEnabled reverts the toggle when the sync '
        'fails', () async {
      when(
        () => moderationLabelService.setFollowingModerationEnabled(
          any(),
          followedPubkeys: any(named: 'followedPubkeys'),
        ),
      ).thenThrow(Exception('relay unreachable'));
      final cubit = buildCubit();
      addTearDown(cubit.close);

      await cubit.setPeopleIFollowEnabled(true);

      expect(cubit.state.isPeopleIFollowEnabled, isFalse);
    });

    blocTest<SafetySettingsCubit, SafetySettingsState>(
      'addLabeler trims input, converts npub to hex, and re-reads labelers',
      seed: () => const SafetySettingsState(status: SafetySettingsStatus.ready),
      setUp: () {
        when(() => moderationLabelService.addLabeler('new_hex_pubkey'))
            .thenAnswer((_) async {});

        // A raw hex pubkey passes through npubToHexOrNull → trimmed input.
        when(
          () => moderationLabelService.customLabelers,
        ).thenReturn({'new_hex_pubkey'});
      },
      build: buildCubit,
      act: (cubit) => cubit.addLabeler('  new_hex_pubkey  '),
      expect: () => [
        isA<SafetySettingsState>().having(
          (s) => s.customLabelers,
          'customLabelers',
          {'new_hex_pubkey'},
        ),
      ],
      verify: (_) {
        verify(
          () => moderationLabelService.addLabeler('new_hex_pubkey'),
        ).called(1);
      },
    );

    blocTest<SafetySettingsCubit, SafetySettingsState>(
      'addLabeler ignores empty input without calling the service',
      seed: () => const SafetySettingsState(status: SafetySettingsStatus.ready),
      build: buildCubit,
      act: (cubit) => cubit.addLabeler('   '),
      expect: () => const <SafetySettingsState>[],
      verify: (_) {
        verifyNever(() => moderationLabelService.addLabeler(any()));
      },
    );

    blocTest<SafetySettingsCubit, SafetySettingsState>(
      'removeLabeler delegates and re-reads labelers',
      seed: () => const SafetySettingsState(
        status: SafetySettingsStatus.ready,
        customLabelers: {'a', 'b'},
      ),
      setUp: () {
        when(() => moderationLabelService.removeLabeler('b'))
            .thenAnswer((_) async {});

        when(() => moderationLabelService.customLabelers).thenReturn({'a'});
      },
      build: buildCubit,
      act: (cubit) => cubit.removeLabeler('b'),
      expect: () => [
        isA<SafetySettingsState>().having(
          (s) => s.customLabelers,
          'customLabelers',
          {'a'},
        ),
      ],
      verify: (_) {
        verify(() => moderationLabelService.removeLabeler('b')).called(1);
      },
    );

    blocTest<SafetySettingsCubit, SafetySettingsState>(
      'unblockUser delegates and re-reads blocked users',
      seed: () => const SafetySettingsState(
        status: SafetySettingsStatus.ready,
        blockedUsers: {'a', 'b'},
      ),
      setUp: () {
        when(() => blocklistRepository.unblockUser('b'))
            .thenAnswer((_) async => true);

        when(
          () => blocklistRepository.runtimeBlockedUsers,
        ).thenReturn({'a'});
      },
      build: buildCubit,
      act: (cubit) => cubit.unblockUser('b'),
      expect: () => [
        isA<SafetySettingsState>().having(
          (s) => s.blockedUsers,
          'blockedUsers',
          {'a'},
        ),
      ],
      verify: (_) {
        verify(() => blocklistRepository.unblockUser('b')).called(1);
      },
    );

    blocTest<SafetySettingsCubit, SafetySettingsState>(
      'blocklist stateStream tick refreshes blockedUsers',
      setUp: () {
        stubSettingsInitialization();
      },
      build: buildCubit,
      act: (cubit) async {
        await cubit.load();
        when(
          () => blocklistRepository.runtimeBlockedUsers,
        ).thenReturn({'newly_blocked'});
        blocklistStream.add(ContentPolicyState.empty());
        await pumpEventQueue();
      },
      // Sequence: initial state → loading → ready → stream tick refresh.
      expect: () => [
        const SafetySettingsState(),
        isA<SafetySettingsState>().having(
          (s) => s.status,
          'status',
          SafetySettingsStatus.ready,
        ),
        isA<SafetySettingsState>().having(
          (s) => s.blockedUsers,
          'blockedUsers',
          {'newly_blocked'},
        ),
      ],
    );

    group('setBlurDmVideoPreviews', () {
      test(
        'an older refused save cannot roll back a newer saved choice',
        () async {
          final prefs = _RefusingPreferences();
          final saves = <Completer<bool>>[];
          when(() => prefs.getBool(any())).thenReturn(null);
          when(() => prefs.setBool(any(), any())).thenAnswer((_) {
            if (saves.length == 3) return Future.value(true);
            final save = Completer<bool>();
            saves.add(save);
            return save.future;
          });
          final service = DmVideoBlurPreferenceService(
            prefs,
            account: 'a' * 64,
          );
          addTearDown(service.dispose);
          final cubit = buildCubit(dmVideoBlurPreferenceService: service);
          addTearDown(cubit.close);

          final oldResult = cubit.setBlurDmVideoPreviews(true);
          final newerSaves = Future.wait([
            cubit.setBlurDmVideoPreviews(false),
            cubit.setBlurDmVideoPreviews(true),
          ]);
          // Refused while both newer saves are still in flight.
          saves.first.complete(false);
          await oldResult;

          expect(service.blurVideoPreviews, isTrue);
          expect(cubit.state.blurDmVideoPreviews, isTrue);
          saves[1].complete(true);
          saves[2].complete(true);
          await newerSaves;
        },
      );

      final account = 'a' * 64;
      late SharedPreferences prefs;
      late DmVideoBlurPreferenceService service;

      setUp(() async {
        SharedPreferences.setMockInitialValues({
          DmVideoBlurPreferenceService.storageKey(account): true,
        });
        prefs = await SharedPreferences.getInstance();
      });

      blocTest<SafetySettingsCubit, SafetySettingsState>(
        "load reads the signed-in account's stored choice",
        setUp: stubSettingsInitialization,
        build: () => buildCubit(
          dmVideoBlurPreferenceService: DmVideoBlurPreferenceService(
            prefs,
            account: account,
          ),
        ),
        act: (cubit) => cubit.load(),
        skip: 1,
        expect: () => [
          isA<SafetySettingsState>().having(
            (s) => s.blurDmVideoPreviews,
            'blurDmVideoPreviews',
            isTrue,
          ),
        ],
      );

      blocTest<SafetySettingsCubit, SafetySettingsState>(
        'emits the new choice and stores it for the account',
        build: () {
          service = DmVideoBlurPreferenceService(prefs, account: 'b' * 64);
          return buildCubit(dmVideoBlurPreferenceService: service);
        },
        act: (cubit) => cubit.setBlurDmVideoPreviews(true),
        expect: () => [
          isA<SafetySettingsState>().having(
            (s) => s.blurDmVideoPreviews,
            'blurDmVideoPreviews',
            isTrue,
          ),
        ],
        verify: (_) {
          expect(service.blurVideoPreviews, isTrue);
          expect(
            DmVideoBlurPreferenceService(
              prefs,
              account: 'b' * 64,
            ).blurVideoPreviews,
            isTrue,
          );
        },
      );

      blocTest<SafetySettingsCubit, SafetySettingsState>(
        'turns the switch back when the choice cannot be saved',
        build: () {
          final refusing = _RefusingPreferences();
          when(() => refusing.getBool(any())).thenReturn(null);
          when(
            () => refusing.setBool(any(), any()),
          ).thenAnswer((_) async => false);
          return buildCubit(
            dmVideoBlurPreferenceService: DmVideoBlurPreferenceService(
              refusing,
              account: account,
            ),
          );
        },
        act: (cubit) => cubit.setBlurDmVideoPreviews(true),
        expect: () => [
          isA<SafetySettingsState>().having(
            (s) => s.blurDmVideoPreviews,
            'blurDmVideoPreviews',
            isTrue,
          ),
          isA<SafetySettingsState>().having(
            (s) => s.blurDmVideoPreviews,
            'blurDmVideoPreviews',
            isFalse,
          ),
        ],
        errors: () => [isA<DmVideoBlurPreferenceSaveException>()],
      );

      blocTest<SafetySettingsCubit, SafetySettingsState>(
        'does nothing when no account is signed in',
        build: buildCubit,
        act: (cubit) => cubit.setBlurDmVideoPreviews(true),
        expect: () => <SafetySettingsState>[],
      );
    });

    group('refreshAgeVerification', () {
      blocTest<SafetySettingsCubit, SafetySettingsState>(
        'shows the 18+ confirmation once the account status is known',
        setUp: () {
          when(() => ageService.isAdultContentVerified).thenReturn(true);
          when(() => ageService.isMatureContentVerified).thenReturn(true);
          when(() => ageService.isAwaitingAccountStatus).thenReturn(false);
        },
        build: buildCubit,
        seed: () => const SafetySettingsState(
          status: SafetySettingsStatus.ready,
          isAwaitingAccountStatus: true,
        ),
        act: (cubit) => cubit.refreshAgeVerification(),
        expect: () => const [
          SafetySettingsState(
            status: SafetySettingsStatus.ready,
            isAgeVerified: true,
          ),
        ],
      );

      blocTest<SafetySettingsCubit, SafetySettingsState>(
        'clears the 18+ confirmation while the account status is unknown',
        setUp: () {
          when(() => ageService.isAwaitingAccountStatus).thenReturn(true);
        },
        build: buildCubit,
        seed: () => const SafetySettingsState(
          status: SafetySettingsStatus.ready,
          isAgeVerified: true,
        ),
        act: (cubit) => cubit.refreshAgeVerification(),
        expect: () => const [
          SafetySettingsState(
            status: SafetySettingsStatus.ready,
            isAwaitingAccountStatus: true,
          ),
        ],
      );
    });

    group('checkAccountStatus', () {
      const awaiting = SafetySettingsState(
        status: SafetySettingsStatus.ready,
        isAwaitingAccountStatus: true,
      );

      blocTest<SafetySettingsCubit, SafetySettingsState>(
        'shows the check as busy until it ends without an answer',
        setUp: () {
          when(() => ageService.isAwaitingAccountStatus).thenReturn(true);
          when(ageService.askForAccountStatus).thenAnswer((_) async {});
        },
        build: buildCubit,
        seed: () => awaiting,
        act: (cubit) async => expect(await cubit.checkAccountStatus(), isTrue),
        expect: () => const [
          SafetySettingsState(
            status: SafetySettingsStatus.ready,
            isAwaitingAccountStatus: true,
            isCheckingAccountStatus: true,
          ),
          awaiting,
        ],
        verify: (_) => verify(ageService.askForAccountStatus).called(1),
      );

      blocTest<SafetySettingsCubit, SafetySettingsState>(
        'shows a verified adult their 18+ confirmation once Keycast answers',
        setUp: () {
          var answered = false;
          when(
            () => ageService.isAwaitingAccountStatus,
          ).thenAnswer((_) => !answered);
          when(
            () => ageService.isAdultContentVerified,
          ).thenAnswer((_) => answered);
          when(
            () => ageService.isMatureContentVerified,
          ).thenAnswer((_) => answered);
          when(ageService.askForAccountStatus).thenAnswer((_) async {
            answered = true;
          });
        },
        build: buildCubit,
        seed: () => awaiting,
        act: (cubit) async => expect(await cubit.checkAccountStatus(), isFalse),
        expect: () => const [
          SafetySettingsState(
            status: SafetySettingsStatus.ready,
            isAwaitingAccountStatus: true,
            isCheckingAccountStatus: true,
          ),
          SafetySettingsState(
            status: SafetySettingsStatus.ready,
            isAgeVerified: true,
          ),
        ],
      );

      blocTest<SafetySettingsCubit, SafetySettingsState>(
        'marks web-confirmed 18+ as managed on web after Keycast answers on '
        'an Apple storefront',
        setUp: () {
          debugUsesWebOnlyNsfwControlsOverride = true;
          var answered = false;
          when(
            () => ageService.isAwaitingAccountStatus,
          ).thenAnswer((_) => !answered);
          when(
            () => ageService.isAdultContentVerified,
          ).thenAnswer((_) => answered);
          when(
            () => ageService.isMatureContentVerified,
          ).thenAnswer((_) => answered);
          when(ageService.askForAccountStatus).thenAnswer((_) async {
            answered = true;
          });
        },
        tearDown: () => debugUsesWebOnlyNsfwControlsOverride = null,
        build: buildCubit,
        seed: () => awaiting,
        act: (cubit) async => expect(await cubit.checkAccountStatus(), isFalse),
        expect: () => const [
          SafetySettingsState(
            status: SafetySettingsStatus.ready,
            isAwaitingAccountStatus: true,
            isCheckingAccountStatus: true,
          ),
          SafetySettingsState(
            status: SafetySettingsStatus.ready,
            isAgeVerified: true,
            isAgeVerificationManagedOnWeb: true,
          ),
        ],
      );

      blocTest<SafetySettingsCubit, SafetySettingsState>(
        'keeps 18+ unticked when Keycast answers that the account is a '
        'protected minor',
        setUp: () {
          var answered = false;
          when(
            () => ageService.isAwaitingAccountStatus,
          ).thenAnswer((_) => !answered);
          // A protected minor is never verified, whatever was saved before.
          when(() => ageService.isAdultContentVerified).thenReturn(false);
          when(ageService.askForAccountStatus).thenAnswer((_) async {
            answered = true;
          });
        },
        build: buildCubit,
        seed: () => awaiting,
        act: (cubit) async => expect(await cubit.checkAccountStatus(), isFalse),
        verify: (cubit) {
          expect(cubit.state.isAgeVerified, isFalse);
          expect(cubit.state.isCheckingAccountStatus, isFalse);
        },
      );

      blocTest<SafetySettingsCubit, SafetySettingsState>(
        'never shows 18+ as confirmed while the status is still unknown',
        setUp: () {
          when(() => ageService.isAwaitingAccountStatus).thenReturn(true);
          when(() => ageService.isAdultContentVerified).thenReturn(false);
          when(ageService.askForAccountStatus).thenAnswer((_) async {});
        },
        build: buildCubit,
        seed: () => awaiting,
        act: (cubit) => cubit.checkAccountStatus(),
        verify: (cubit) => expect(cubit.state.isAgeVerified, isFalse),
      );

      blocTest<SafetySettingsCubit, SafetySettingsState>(
        'asks once when tapped again while a check runs',
        setUp: () {
          when(() => ageService.isAwaitingAccountStatus).thenReturn(true);
          final pending = Completer<void>();
          when(
            ageService.askForAccountStatus,
          ).thenAnswer((_) => pending.future);
        },
        build: buildCubit,
        seed: () => awaiting,
        act: (cubit) {
          unawaited(cubit.checkAccountStatus());
          unawaited(cubit.checkAccountStatus());
        },
        verify: (_) => verify(ageService.askForAccountStatus).called(1),
      );

      blocTest<SafetySettingsCubit, SafetySettingsState>(
        'does not ask when the status is already known',
        setUp: () {
          when(() => ageService.isAwaitingAccountStatus).thenReturn(false);
        },
        build: buildCubit,
        seed: () => const SafetySettingsState(
          status: SafetySettingsStatus.ready,
        ),
        act: (cubit) async => expect(await cubit.checkAccountStatus(), isFalse),
        expect: () => <SafetySettingsState>[],
        verify: (_) => verifyNever(ageService.askForAccountStatus),
      );

      blocTest<SafetySettingsCubit, SafetySettingsState>(
        'stops showing the check as busy when asking fails',
        setUp: () {
          when(() => ageService.isAwaitingAccountStatus).thenReturn(true);
          when(
            ageService.askForAccountStatus,
          ).thenAnswer((_) async => throw StateError('no session'));
        },
        build: buildCubit,
        seed: () => awaiting,
        act: (cubit) async => expect(await cubit.checkAccountStatus(), isTrue),
        expect: () => const [
          SafetySettingsState(
            status: SafetySettingsStatus.ready,
            isAwaitingAccountStatus: true,
            isCheckingAccountStatus: true,
          ),
          awaiting,
        ],
        errors: () => [isA<StateError>()],
      );
    });

    group('closed mid-flight', () {
      test('checkAccountStatus drops its result after close', () async {
        when(() => ageService.isAwaitingAccountStatus).thenReturn(true);
        final pending = Completer<void>();
        when(ageService.askForAccountStatus).thenAnswer((_) => pending.future);

        final cubit = buildCubit();
        final checking = cubit.checkAccountStatus();
        await cubit.close();
        pending.complete();

        await expectLater(checking, completion(isFalse));
      });

      test('refreshAgeVerification does nothing after close', () async {
        when(() => ageService.isAwaitingAccountStatus).thenReturn(false);
        final cubit = buildCubit();
        await cubit.close();

        expect(cubit.refreshAgeVerification, returnsNormally);
      });

      test('setPeopleIFollowEnabled drops a rollback after close', () async {
        final toggle = Completer<void>();
        when(
          () => moderationLabelService.setFollowingModerationEnabled(
            any(),
            followedPubkeys: any(named: 'followedPubkeys'),
          ),
        ).thenAnswer((_) => toggle.future);

        final cubit = buildCubit();
        final toggling = cubit.setPeopleIFollowEnabled(true);
        await cubit.close();
        toggle.completeError(Exception('relay fan-out failed'));

        await expectLater(toggling, completes);
        // The optimistic emit landed before close; the rollback is dropped.
        expect(cubit.state.isPeopleIFollowEnabled, isTrue);
      });

      test('unblockUser drops its refresh after close', () async {
        final unblock = Completer<bool>();
        when(
          () => blocklistRepository.unblockUser(any()),
        ).thenAnswer((_) => unblock.future);

        final cubit = buildCubit();
        final unblocking = cubit.unblockUser('blocked_pubkey');
        await cubit.close();
        unblock.complete(true);

        await expectLater(unblocking, completes);
      });

      test(
        'load does not subscribe to the blocklist stream after close',
        () async {
          final ensureLoaded = Completer<void>();
          when(ageService.initialize).thenAnswer((_) async {});
          when(
            () => moderationLabelService.ensureLoaded(),
          ).thenAnswer((_) => ensureLoaded.future);

          final cubit = buildCubit();
          final loading = cubit.load();
          await cubit.close();
          ensureLoaded.complete();

          await expectLater(loading, completes);
          // A subscription created here would outlive close() entirely, since
          // close() already ran past its cancel.
          expect(blocklistStream.hasListener, isFalse);
        },
      );

      test('load does not subscribe when it resumes inside close', () async {
        when(ageService.initialize).thenAnswer((_) async {});
        final ensureLoaded = Completer<void>();
        when(
          () => moderationLabelService.ensureLoaded(),
        ).thenAnswer((_) => ensureLoaded.future);

        final cubit = buildCubit();
        final loading = cubit.load();

        // The service resolves on the same turn the user leaves the screen,
        // so load()'s resume is queued ahead of close()'s continuation.
        // Awaiting the cancel before super.close() yielded a microtask there,
        // and load() ran in it with isClosed still false — subscribing past
        // the cancel and leaking both the cubit and the subscription.
        ensureLoaded.complete();
        final closing = cubit.close();
        await closing;

        await expectLater(loading, completes);
        expect(blocklistStream.hasListener, isFalse);
      });
    });

    group('stopBadgeRule', () {
      final badge = BadgeCoordinate(
        pubkey: testPubkeyFromSeed(2),
        identifier: 'night-owl',
      );

      /// A rule that is on, in storage that refuses to forget it.
      BadgeClaimantRules unremovableRule() {
        final preferences = _RefusingPreferences();
        when(() => preferences.get(any())).thenReturn('{"${badge.value}":[]}');
        when(() => preferences.remove(any())).thenAnswer((_) async => false);
        when(preferences.reload).thenAnswer((_) async {});
        return BadgeClaimantRules(
          owner: testPubkeyFromSeed(1),
          preferences: preferences,
          blocks: blocklistRepository,
          isCurrent: () => true,
          loadClaimants: (_) async => <String>{},
        );
      }

      blocTest<SafetySettingsCubit, SafetySettingsState>(
        'keeps the rule and reports a failed removal',
        build: () => buildCubit(claimantRules: unremovableRule()),
        seed: () => SafetySettingsState(badgeRules: {badge}),
        act: (cubit) async => expect(await cubit.stopBadgeRule(badge), isFalse),
        expect: () => <SafetySettingsState>[],
        errors: () => [isA<StateError>()],
      );

      test('reports a failed removal after the screen is gone', () async {
        final previousObserver = Bloc.observer;
        final observer = _RecordingObserver();
        Bloc.observer = observer;
        addTearDown(() => Bloc.observer = previousObserver);
        final cubit = buildCubit(claimantRules: unremovableRule());

        final removal = cubit.stopBadgeRule(badge);
        await cubit.close();

        expect(await removal, isFalse);
        expect(observer.errors, hasLength(1));
      });
    });
  });
}
