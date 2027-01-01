import 'package:badge_repository/badge_repository.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart' show RelaysUnanswered;
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/blocs/badges/badge_detail_cubit.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/repositories/badge_claimant_rules.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_pubkeys.dart';

class _MockBadgeRepository extends Mock implements BadgeRepository {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

void main() {
  group(BadgeDetailCubit, () {
    late _MockBadgeRepository repository;
    late _MockContentBlocklistRepository contentBlocklistRepository;

    setUpAll(() {
      registerFallbackValue(const BadgeCoordinate(pubkey: '', identifier: ''));
      registerFallbackValue(BadgeAwardViewData(award: _award()));
    });

    setUp(() {
      repository = _MockBadgeRepository();
      contentBlocklistRepository = _MockContentBlocklistRepository();
    });

    BadgeDetailCubit buildCubit({BadgeClaimantRules? claimantRules}) =>
        BadgeDetailCubit(
          repository: repository,
          contentBlocklistRepository: contentBlocklistRepository,
          coordinate: _coordinate,
          claimantRules: claimantRules,
        );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'load emits loading then the loaded badge',
      setUp: () {
        when(
          () => repository.loadViewerDetail(any()),
        ).thenAnswer((_) async => _detail(definition: _definition()));
      },
      build: buildCubit,
      act: (cubit) => cubit.load(),
      expect: () => [
        isA<BadgeDetailState>().having(
          (state) => state.status,
          'status',
          BadgeDetailStatus.loading,
        ),
        isA<BadgeDetailState>()
            .having((state) => state.status, 'status', BadgeDetailStatus.loaded)
            .having(
              (state) => state.detail?.definition?.name,
              'name',
              'Scene Stealer',
            )
            .having((state) => state.isMissing, 'isMissing', isFalse),
      ],
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'load flags a badge with no definition event as missing',
      setUp: () {
        when(
          () => repository.loadViewerDetail(any()),
        ).thenAnswer((_) async => _detail());
      },
      build: buildCubit,
      act: (cubit) => cubit.load(),
      skip: 1,
      expect: () => [
        isA<BadgeDetailState>().having(
          (state) => state.isMissing,
          'isMissing',
          isTrue,
        ),
      ],
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'load emits failure when the lookup throws',
      setUp: () {
        when(
          () => repository.loadViewerDetail(any()),
        ).thenThrow(Exception('relay unavailable'));
      },
      build: buildCubit,
      act: (cubit) => cubit.load(),
      skip: 1,
      expect: () => [
        isA<BadgeDetailState>().having(
          (state) => state.status,
          'status',
          BadgeDetailStatus.failure,
        ),
      ],
      errors: () => [isA<Exception>()],
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'award publishes for the given recipients without reloading',
      setUp: () {
        when(
          () => repository.awardBadge(
            coordinate: any(named: 'coordinate'),
            recipientPubkeys: any(named: 'recipientPubkeys'),
          ),
        ).thenAnswer((_) async => _award());
        when(
          () => repository.loadViewerDetail(any()),
        ).thenAnswer((_) async => _detail(definition: _definition()));
      },
      build: buildCubit,
      act: (cubit) => cubit.award([_pubkey(2)]),
      expect: () => [
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.awarding,
        ),
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.completed,
        ),
      ],
      verify: (_) {
        verify(
          () => repository.awardBadge(
            coordinate: _coordinate,
            recipientPubkeys: [_pubkey(2)],
          ),
        ).called(1);
        // The award screen pops the moment this completes, and reloading
        // first would read a detail the route throws away.
        verifyNever(() => repository.loadViewerDetail(any()));
      },
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'award reports a publish failure',
      setUp: () {
        when(
          () => repository.awardBadge(
            coordinate: any(named: 'coordinate'),
            recipientPubkeys: any(named: 'recipientPubkeys'),
          ),
        ).thenThrow(Exception('no relay accepted'));
      },
      build: buildCubit,
      act: (cubit) => cubit.award([_pubkey(2)]),
      skip: 1,
      expect: () => [
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.failure,
        ),
      ],
      errors: () => [isA<Exception>()],
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'acceptAward pins the viewer award then reloads',
      setUp: () {
        when(() => repository.acceptAward(any())).thenAnswer((_) async {});
        when(() => repository.loadViewerDetail(any())).thenAnswer(
          (_) async => _detail(
            definition: _definition(),
            viewerAward: BadgeAwardViewData(award: _award()),
          ),
        );
      },
      build: buildCubit,
      act: (cubit) async {
        await cubit.load();
        await cubit.acceptAward();
      },
      skip: 2,
      expect: () => [
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.accepting,
        ),
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.completed,
        ),
      ],
      verify: (_) => verify(() => repository.acceptAward(any())).called(1),
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'removeAward unpins the viewer award then reloads',
      setUp: () {
        when(() => repository.removeAward(any())).thenAnswer((_) async {});
        when(
          () => repository.loadViewerDetail(any()),
        ).thenAnswer(
          (_) async => _detail(
            definition: _definition(),
            viewerAward: BadgeAwardViewData(award: _award(), isAccepted: true),
          ),
        );
      },
      build: buildCubit,
      act: (cubit) async {
        await cubit.load();
        await cubit.removeAward();
      },
      skip: 2,
      expect: () => [
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.removing,
        ),
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.completed,
        ),
      ],
      verify: (_) => verify(() => repository.removeAward(any())).called(1),
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'revokeAward takes the badge back then reloads the recipients',
      setUp: () {
        when(
          () => repository.revokeAward(
            coordinate: any(named: 'coordinate'),
            recipientPubkey: any(named: 'recipientPubkey'),
          ),
        ).thenAnswer((_) async {});
        when(
          () => repository.loadViewerDetail(any()),
        ).thenAnswer((_) async => _detail(definition: _definition()));
      },
      build: buildCubit,
      act: (cubit) async {
        await cubit.load();
        await cubit.revokeAward(_pubkey(2));
      },
      skip: 2,
      expect: () => [
        isA<BadgeDetailState>()
            .having(
              (state) => state.actionStatus,
              'actionStatus',
              BadgeDetailActionStatus.revoking,
            )
            // Only the row being revoked reports work, not every row.
            .having(
              (state) => state.isRevoking(_pubkey(2)),
              'isRevoking(target)',
              isTrue,
            )
            .having(
              (state) => state.isRevoking(_pubkey(3)),
              'isRevoking(other)',
              isFalse,
            ),
        // Its own outcome, not the shared `completed`: the detail screen
        // announces a revoke, and stays quiet for the rest.
        isA<BadgeDetailState>()
            .having(
              (state) => state.actionStatus,
              'actionStatus',
              BadgeDetailActionStatus.revoked,
            )
            // The settled action stops reporting work without a second emit
            // to clear the target.
            .having(
              (state) => state.isRevoking(_pubkey(2)),
              'isRevoking(target)',
              isFalse,
            ),
      ],
      verify: (_) {
        verify(
          () => repository.revokeAward(
            coordinate: _coordinate,
            recipientPubkey: _pubkey(2),
          ),
        ).called(1);
        verify(() => repository.loadViewerDetail(_coordinate)).called(2);
      },
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'revokeAward reports a refused deletion with deletion guidance',
      setUp: () {
        when(
          () => repository.revokeAward(
            coordinate: any(named: 'coordinate'),
            recipientPubkey: any(named: 'recipientPubkey'),
          ),
        ).thenThrow(
          const BadgePublishException(
            'rejected',
            eventKind: EventKind.eventDeletion,
            outcome: PublishOutcome(
              eventId: 'deadbeef',
              acceptedBy: [],
              rejectedBy: {'wss://relay.divine.video': 'delete not authorized'},
              noResponseFrom: [],
            ),
          ),
        );
      },
      build: buildCubit,
      act: (cubit) => cubit.revokeAward(_pubkey(2)),
      skip: 1,
      expect: () => [
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.deleteRejected,
        ),
      ],
      errors: () => [isA<BadgePublishException>()],
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'revokeAward reports a refused replacement as a generic failure',
      setUp: () {
        when(
          () => repository.revokeAward(
            coordinate: any(named: 'coordinate'),
            recipientPubkey: any(named: 'recipientPubkey'),
          ),
        ).thenThrow(
          const BadgePublishException(
            'rejected',
            eventKind: EventKind.badgeAward,
            outcome: PublishOutcome(
              eventId: 'deadbeef',
              acceptedBy: [],
              rejectedBy: {'wss://relay.divine.video': 'award not authorized'},
              noResponseFrom: [],
            ),
          ),
        );
      },
      build: buildCubit,
      act: (cubit) => cubit.revokeAward(_pubkey(2)),
      skip: 1,
      expect: () => [
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.failure,
        ),
      ],
      errors: () => [isA<BadgePublishException>()],
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'revokeAward reports a publish that no relay answered as a failure',
      setUp: () {
        when(
          () => repository.revokeAward(
            coordinate: any(named: 'coordinate'),
            recipientPubkey: any(named: 'recipientPubkey'),
          ),
        ).thenThrow(
          const BadgePublishException(
            'no relay responded',
            outcome: PublishOutcome(
              eventId: 'deadbeef',
              acceptedBy: [],
              rejectedBy: {},
              noResponseFrom: ['wss://relay.divine.video'],
            ),
          ),
        );
      },
      build: buildCubit,
      act: (cubit) => cubit.revokeAward(_pubkey(2)),
      skip: 1,
      expect: () => [
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.failure,
        ),
      ],
      errors: () => [isA<BadgePublishException>()],
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'revokeAward reports an incomplete award read as a failure instead of '
      'revoked',
      setUp: () {
        when(
          () => repository.revokeAward(
            coordinate: any(named: 'coordinate'),
            recipientPubkey: any(named: 'recipientPubkey'),
          ),
        ).thenThrow(
          const BadgeReadIncompleteException(
            'Badge awards could not be fully loaded',
          ),
        );
      },
      build: buildCubit,
      act: (cubit) => cubit.revokeAward(_pubkey(2)),
      skip: 1,
      expect: () => [
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.failure,
        ),
      ],
      errors: () => [isA<BadgeReadIncompleteException>()],
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'blockClaimants blocks the resolved pubkeys without reloading',
      setUp: () {
        when(
          () => contentBlocklistRepository.blockUsers(any()),
        ).thenAnswer((_) async => true);
      },
      build: buildCubit,
      act: (cubit) => cubit.blockClaimants({_pubkey(2), _pubkey(3)}),
      expect: () => [
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.blockingClaimants,
        ),
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.completed,
        ),
      ],
      verify: (_) {
        verify(
          () => contentBlocklistRepository.blockUsers({_pubkey(2), _pubkey(3)}),
        ).called(1);
        verifyNever(() => repository.loadViewerDetail(any()));
      },
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'blockClaimants reports a batch block failure',
      setUp: () {
        when(
          () => contentBlocklistRepository.blockUsers(any()),
        ).thenThrow(Exception('prefs failed'));
      },
      build: buildCubit,
      act: (cubit) => cubit.blockClaimants({_pubkey(2)}),
      skip: 1,
      expect: () => [
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.failure,
        ),
      ],
      errors: () => [isA<Exception>()],
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'blockClaimants does nothing for an empty set',
      build: buildCubit,
      act: (cubit) => cubit.blockClaimants(const {}),
      expect: () => <BadgeDetailState>[],
      verify: (_) =>
          verifyNever(() => contentBlocklistRepository.blockUsers(any())),
    );

    group('blockClaimants with badge rules', () {
      final alice = testPubkeyFromSeed(2);
      final isReportedAsCrash = predicate<Object>(
        (error) => asReportableError(error, context: 'test') != null,
        'is reported as a crash',
      );
      late bool isCurrent;
      late BadgeClaimantRules rules;

      setUp(() async {
        SharedPreferences.setMockInitialValues({});
        isCurrent = true;
        rules = BadgeClaimantRules(
          owner: testPubkeyFromSeed(1),
          preferences: await SharedPreferences.getInstance(),
          blocks: contentBlocklistRepository,
          isCurrent: () => isCurrent,
          loadClaimants: repository.loadClaimantPubkeys,
        );
      });

      test(
        'opting in blocks current claimants and respects an unblock',
        () async {
          final bob = testPubkeyFromSeed(3);
          when(
            () => contentBlocklistRepository.dmHiddenPubkeysForAccount(any()),
          ).thenReturn(const <String>{});
          when(
            () => contentBlocklistRepository.blockUsers(any()),
          ).thenAnswer((_) async => true);
          when(
            () => repository.loadClaimantPubkeys(any()),
          ).thenAnswer((_) async => {alice, bob});
          final cubit = buildCubit(claimantRules: rules);
          addTearDown(cubit.close);

          await cubit.blockClaimants({alice}, includeFuture: true);
          verify(() => contentBlocklistRepository.blockUsers({alice}))
              .called(1);
          expect(cubit.ruleEnabled, isTrue);

          // Nobody is hidden, as if Alice was unblocked by hand. Bob is new.
          await rules.refresh();
          verify(() => contentBlocklistRepository.blockUsers({bob})).called(1);
        },
      );

      test(
        'a rule that is on respects an unblock after a hand block',
        () async {
          when(
            () => contentBlocklistRepository.dmHiddenPubkeysForAccount(any()),
          ).thenReturn(const <String>{});
          when(
            () => contentBlocklistRepository.blockUsers(any()),
          ).thenAnswer((_) async => true);
          when(
            () => repository.loadClaimantPubkeys(any()),
          ).thenAnswer((_) async => {alice});
          await rules.enable(_coordinate, alreadyHandled: const {});
          final cubit = buildCubit(claimantRules: rules);
          addTearDown(cubit.close);

          await cubit.blockClaimants({alice});
          await rules.refresh();

          verify(() => contentBlocklistRepository.blockUsers({alice}))
              .called(1);
        },
      );

      test('blocking current claimants alone turns no rule on', () async {
        when(
          () => contentBlocklistRepository.blockUsers(any()),
        ).thenAnswer((_) async => true);
        final cubit = buildCubit(claimantRules: rules);
        addTearDown(cubit.close);

        await cubit.blockClaimants({alice});

        verify(() => contentBlocklistRepository.blockUsers({alice})).called(1);
        expect(rules.enabled, isEmpty);
      });

      blocTest<BadgeDetailCubit, BadgeDetailState>(
        'an account change while blocking is not reported as a crash',
        setUp: () {
          when(
            () => contentBlocklistRepository.blockUsers(any()),
          ).thenAnswer((_) async {
            isCurrent = false;
            return false;
          });
        },
        build: () => buildCubit(claimantRules: rules),
        act: (cubit) => cubit.blockClaimants({alice}, includeFuture: true),
        skip: 1,
        expect: () => [
          isA<BadgeDetailState>().having(
            (state) => state.actionStatus,
            'actionStatus',
            BadgeDetailActionStatus.failure,
          ),
        ],
        errors: () => [isNot(isReportedAsCrash)],
      );

      blocTest<BadgeDetailCubit, BadgeDetailState>(
        'blocks nobody after an account change, without reporting a crash',
        setUp: () => isCurrent = false,
        build: () => buildCubit(claimantRules: rules),
        act: (cubit) => cubit.blockClaimants({alice}),
        skip: 1,
        expect: () => [
          isA<BadgeDetailState>().having(
            (state) => state.actionStatus,
            'actionStatus',
            BadgeDetailActionStatus.failure,
          ),
        ],
        errors: () => [isNot(isReportedAsCrash)],
        verify: (_) =>
            verifyNever(() => contentBlocklistRepository.blockUsers(any())),
      );
    });

    test('only eligible claimants count toward a batch block', () async {
      when(
        () => repository.loadClaimantPubkeys(any()),
      ).thenAnswer((_) async => {_pubkey(2), kModerationPubkeyHex, ''});

      final cubit = buildCubit();
      addTearDown(cubit.close);

      expect(await cubit.loadClaimantPubkeys(), {_pubkey(2)});
      verify(() => repository.loadClaimantPubkeys(_coordinate)).called(1);
    });

    test(
      'loadClaimantPubkeys propagates BadgeReadIncompleteException for retry',
      () async {
        when(() => repository.loadClaimantPubkeys(any())).thenAnswer(
          (_) async => throw const BadgeReadIncompleteException(
            'Badge holder profiles could not be fully loaded',
          ),
        );

        final cubit = buildCubit();
        addTearDown(cubit.close);

        await expectLater(
          cubit.loadClaimantPubkeys(),
          throwsA(isA<BadgeReadIncompleteException>()),
        );
      },
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'deleteBadge publishes the request and does not reload',
      setUp: () {
        when(() => repository.deleteBadge(any())).thenAnswer((_) async {});
      },
      build: buildCubit,
      act: (cubit) => cubit.deleteBadge(),
      expect: () => [
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.deleting,
        ),
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.deleted,
        ),
      ],
      verify: (_) {
        verify(() => repository.deleteBadge(_coordinate)).called(1);
        verifyNever(() => repository.loadViewerDetail(any()));
      },
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'deleteBadge reports a failed request',
      setUp: () {
        when(
          () => repository.deleteBadge(any()),
        ).thenThrow(Exception('no relay accepted'));
      },
      build: buildCubit,
      act: (cubit) => cubit.deleteBadge(),
      skip: 1,
      expect: () => [
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.failure,
        ),
      ],
      errors: () => [isA<Exception>()],
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'deleteBadge separates an outright relay refusal from other failures',
      setUp: () {
        when(() => repository.deleteBadge(any())).thenThrow(
          const BadgePublishException(
            'rejected',
            outcome: PublishOutcome(
              eventId: 'deadbeef',
              acceptedBy: [],
              rejectedBy: {'wss://relay.divine.video': 'delete not authorized'},
              noResponseFrom: [],
            ),
          ),
        );
      },
      build: buildCubit,
      act: (cubit) => cubit.deleteBadge(),
      skip: 1,
      expect: () => [
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.deleteRejected,
        ),
      ],
      errors: () => [isA<BadgePublishException>()],
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'deleteBadge reports a publish that no relay answered as a failure',
      setUp: () {
        when(() => repository.deleteBadge(any())).thenThrow(
          const BadgePublishException(
            'no relay responded',
            outcome: PublishOutcome(
              eventId: 'deadbeef',
              acceptedBy: [],
              rejectedBy: {},
              noResponseFrom: ['wss://relay.divine.video'],
            ),
          ),
        );
      },
      build: buildCubit,
      act: (cubit) => cubit.deleteBadge(),
      skip: 1,
      expect: () => [
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.failure,
        ),
      ],
      errors: () => [isA<BadgePublishException>()],
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'deleteBadge reports an incomplete award read as a failure instead of '
      'deleted',
      setUp: () {
        when(() => repository.deleteBadge(any())).thenThrow(
          const BadgeReadIncompleteException(
            'Badge awards could not be fully loaded',
          ),
        );
      },
      build: buildCubit,
      act: (cubit) => cubit.deleteBadge(),
      skip: 1,
      expect: () => [
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.failure,
        ),
      ],
      errors: () => [isA<BadgeReadIncompleteException>()],
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'acceptAward does nothing when the viewer has no award',
      build: buildCubit,
      act: (cubit) => cubit.acceptAward(),
      expect: () => <BadgeDetailState>[],
      verify: (_) => verifyNever(() => repository.acceptAward(any())),
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'removeAward does nothing when the viewer has no award',
      build: buildCubit,
      act: (cubit) => cubit.removeAward(),
      expect: () => <BadgeDetailState>[],
      verify: (_) => verifyNever(() => repository.removeAward(any())),
    );

    group('while a relay keeps the badge list from being read', () {
      const gap = RelaysUnanswered(['wss://relay.example.com']);
      const refusal = BadgeWriteRefusedException('unanswered', gap: gap);

      blocTest<BadgeDetailCubit, BadgeDetailState>(
        'acceptAward knows which one, until a refresh',
        setUp: () {
          when(() => repository.acceptAward(any())).thenThrow(refusal);
          when(
            () => repository.loadViewerDetail(any()),
          ).thenAnswer((_) async => _detail(definition: _definition()));
        },
        build: buildCubit,
        seed: () => BadgeDetailState(
          coordinate: _coordinate,
          status: BadgeDetailStatus.loaded,
          detail: _detail(viewerAward: BadgeAwardViewData(award: _award())),
        ),
        act: (cubit) async {
          await cubit.acceptAward();
          await cubit.refresh();
        },
        skip: 1,
        expect: () => [
          isA<BadgeDetailState>()
              .having(
                (state) => state.actionStatus,
                'actionStatus',
                BadgeDetailActionStatus.failure,
              )
              .having((state) => state.relayGap, 'relayGap', gap),
          isA<BadgeDetailState>()
              .having(
                (state) => state.actionStatus,
                'actionStatus',
                BadgeDetailActionStatus.idle,
              )
              .having((state) => state.relayGap, 'relayGap', isNull),
        ],
        errors: () => [refusal],
      );

      blocTest<BadgeDetailCubit, BadgeDetailState>(
        'the next action forgets it',
        setUp: () {
          when(
            () => repository.deleteBadge(any()),
          ).thenThrow(Exception('publish failed'));
        },
        build: buildCubit,
        seed: () => const BadgeDetailState(
          coordinate: _coordinate,
          actionStatus: BadgeDetailActionStatus.failure,
          relayGap: gap,
        ),
        act: (cubit) => cubit.deleteBadge(),
        verify: (cubit) {
          expect(cubit.state.actionStatus, BadgeDetailActionStatus.failure);
          expect(cubit.state.relayGap, isNull);
        },
        errors: () => [isA<Exception>()],
      );

      blocTest<BadgeDetailCubit, BadgeDetailState>(
        'acceptAward forgets it when the next try fails for another reason',
        setUp: () {
          when(
            () => repository.acceptAward(any()),
          ).thenThrow(Exception('publish failed'));
        },
        build: buildCubit,
        seed: () => BadgeDetailState(
          coordinate: _coordinate,
          actionStatus: BadgeDetailActionStatus.failure,
          detail: _detail(viewerAward: BadgeAwardViewData(award: _award())),
          relayGap: gap,
        ),
        act: (cubit) => cubit.acceptAward(),
        verify: (cubit) {
          expect(cubit.state.actionStatus, BadgeDetailActionStatus.failure);
          expect(cubit.state.relayGap, isNull);
        },
        errors: () => [isA<Exception>()],
      );

      blocTest<BadgeDetailCubit, BadgeDetailState>(
        'removeAward knows which one',
        setUp: () {
          when(() => repository.removeAward(any())).thenThrow(refusal);
        },
        build: buildCubit,
        seed: () => BadgeDetailState(
          coordinate: _coordinate,
          detail: _detail(viewerAward: BadgeAwardViewData(award: _award())),
        ),
        act: (cubit) => cubit.removeAward(),
        verify: (cubit) {
          expect(cubit.state.actionStatus, BadgeDetailActionStatus.failure);
          expect(cubit.state.relayGap, gap);
        },
        errors: () => [refusal],
      );

      // The award is already taken back when the pin is refused, so "nothing
      // was changed" would be wrong.
      blocTest<BadgeDetailCubit, BadgeDetailState>(
        'revokeAward reports a plain failure',
        setUp: () {
          when(
            () => repository.revokeAward(
              coordinate: any(named: 'coordinate'),
              recipientPubkey: any(named: 'recipientPubkey'),
            ),
          ).thenThrow(refusal);
        },
        build: buildCubit,
        act: (cubit) => cubit.revokeAward(_pubkey(2)),
        verify: (cubit) {
          expect(cubit.state.actionStatus, BadgeDetailActionStatus.failure);
          expect(cubit.state.relayGap, isNull);
        },
        errors: () => [refusal],
      );
    });

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'refresh clears a previous action failure',
      setUp: () {
        when(
          () => repository.loadViewerDetail(any()),
        ).thenAnswer((_) async => _detail(definition: _definition()));
      },
      build: buildCubit,
      seed: () => const BadgeDetailState(
        coordinate: _coordinate,
        status: BadgeDetailStatus.loaded,
        actionStatus: BadgeDetailActionStatus.failure,
      ),
      act: (cubit) => cubit.refresh(),
      expect: () => [
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.idle,
        ),
      ],
    );

    blocTest<BadgeDetailCubit, BadgeDetailState>(
      'refresh leaves an in-flight action status alone',
      setUp: () {
        when(
          () => repository.loadViewerDetail(any()),
        ).thenAnswer((_) async => _detail(definition: _definition()));
      },
      build: buildCubit,
      seed: () => const BadgeDetailState(
        coordinate: _coordinate,
        status: BadgeDetailStatus.loaded,
        actionStatus: BadgeDetailActionStatus.deleting,
      ),
      act: (cubit) => cubit.refresh(),
      // `deleting` is what `isBusy` reads to disable delete, accept, and
      // remove. A pull to refresh landing mid-publish must not re-enable them.
      expect: () => [
        isA<BadgeDetailState>().having(
          (state) => state.actionStatus,
          'actionStatus',
          BadgeDetailActionStatus.deleting,
        ),
      ],
    );
  });
}

const _coordinate = BadgeCoordinate(
  pubkey: '0000000000000000000000000000000000000000000000000000000000000065',
  identifier: 'scene-stealer',
);

BadgeDetailData _detail({
  Nip58BadgeDefinition? definition,
  BadgeAwardViewData? viewerAward,
}) {
  return BadgeDetailData(
    coordinate: _coordinate,
    definition: definition,
    recipients: const [],
    isOwner: true,
    viewerAward: viewerAward,
  );
}

Nip58BadgeDefinition _definition() {
  return Nip58BadgeDefinition(
    event: _event(kind: EventKind.badgeDefinition),
    coordinate: _coordinate.value,
    dTag: _coordinate.identifier,
    name: 'Scene Stealer',
  );
}

Nip58BadgeAward _award() {
  return Nip58BadgeAward(
    event: _event(kind: EventKind.badgeAward),
    definitionCoordinate: _coordinate.value,
    recipientPubkeys: [_pubkey(2)],
  );
}

Event _event({required int kind}) {
  return Event.fromJson({
    'id': '1'.padLeft(64, '0'),
    'pubkey': _pubkey(1),
    'created_at': 1000,
    'kind': kind,
    'tags': <List<String>>[],
    'content': '',
    'sig': '',
  });
}

String _pubkey(int seed) => (seed + 100).toRadixString(16).padLeft(64, '0');
