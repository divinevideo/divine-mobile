// ABOUTME: Tests the verify dashboard cubit — loading links with verdicts,
// ABOUTME: degrading when the verifier is down, and unlinking.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/blocs/verify/verify_cubit.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:verifier_client/verifier_client.dart';

class _MockIdentityClaimsRepository extends Mock
    implements IdentityClaimsRepository {}

class _RecordingObserver extends BlocObserver {
  final errors = <Object>[];

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    errors.add(error);
    super.onError(bloc, error, stackTrace);
  }
}

const _pubkey =
    '1111111111111111111111111111111111111111111111111111111111111111';

const _github = IdentityClaim(
  pubkey: _pubkey,
  platform: 'github',
  identity: 'octocat',
  proof: 'abc',
);
const _twitter = IdentityClaim(
  pubkey: _pubkey,
  platform: 'twitter',
  identity: 'jack',
  proof: IdentityClaim.oauthProof,
);

const _platforms = [
  VerifierPlatform(key: 'github', label: 'GitHub', supported: true),
  VerifierPlatform(key: 'twitter', label: 'Twitter / X', supported: true),
  VerifierPlatform(key: 'mastodon', label: 'Mastodon', supported: true),
];

/// The verifier's own `/platforms` order, which carries no display meaning.
const _allPlatformsInVerifierOrder = [
  VerifierPlatform(key: 'github', label: 'GitHub', supported: true),
  VerifierPlatform(key: 'twitter', label: 'Twitter / X', supported: true),
  VerifierPlatform(key: 'mastodon', label: 'Mastodon', supported: true),
  VerifierPlatform(key: 'telegram', label: 'Telegram', supported: true),
  VerifierPlatform(key: 'bluesky', label: 'Bluesky', supported: true),
  VerifierPlatform(key: 'discord', label: 'Discord', supported: true),
  VerifierPlatform(key: 'tiktok', label: 'TikTok', supported: true),
];

void main() {
  group(VerifyCubit, () {
    late _MockIdentityClaimsRepository repository;

    setUpAll(() {
      registerFallbackValue(_github);
    });

    setUp(() {
      repository = _MockIdentityClaimsRepository();
      when(() => repository.supportedPlatforms()).thenAnswer(
        (_) async => _platforms,
      );
      when(() => repository.claimsWithVerdicts(any())).thenAnswer(
        (_) async => const IdentityClaimStatus(
          claims: [_github, _twitter],
          verifiedKeys: {'github:octocat'},
          verifierReachable: true,
        ),
      );
      when(() => repository.removeClaim(any())).thenAnswer((_) async => []);
    });

    var accessReads = <bool>[];
    late ConfirmationAccess accessAnswer;
    Object? accessError;

    setUp(() {
      accessReads = [];
      accessAnswer = ConfirmationAccess.hasNot;
      accessError = null;
    });

    Future<ConfirmationAccess> readAccess({bool refresh = false}) async {
      accessReads.add(refresh);
      if (accessError != null) throw accessError!;
      return accessAnswer;
    }

    VerifyCubit build({
      bool confirmationSignIn = false,
      bool simulateConfirmationRequirement = false,
    }) => VerifyCubit(
      repository: repository,
      pubkey: _pubkey,
      confirmationSignIn: confirmationSignIn,
      readConfirmationAccess: readAccess,
      simulateConfirmationRequirement: simulateConfirmationRequirement,
    );

    // A verifier whose Twitter sign-in needs Divine Confirmation.
    void gateTwitter() {
      when(() => repository.supportedPlatforms()).thenAnswer(
        (_) async => const [
          VerifierPlatform(key: 'github', label: 'GitHub', supported: true),
          VerifierPlatform(
            key: 'twitter',
            label: 'Twitter / X',
            supported: true,
            signinRequires: SigninRequirement.confirmation,
          ),
        ],
      );
    }

    // The dashboard showing a Twitter sign-in that lapsed for want of
    // Divine Confirmation.
    VerifyState readyState() => VerifyState(
      status: VerifyStatus.ready,
      claims: const [_github, _twitter],
      verifiedKeys: const {'github:octocat'},
      platforms: const [
        VerifierPlatform(
          key: 'twitter',
          label: 'Twitter / X',
          supported: true,
          signinRequires: SigninRequirement.confirmation,
        ),
      ],
      signInCodes: const {'twitter:jack': SignInLapse.needsConfirmation},
    );

    group('refreshQuietly', () {
      blocTest<VerifyCubit, VerifyState>(
        'never emits loading, re-reads the verdicts and skips the '
        'remembered access answer',
        build: () => build(confirmationSignIn: true),
        seed: readyState,
        setUp: () {
          when(() => repository.claimsWithVerdicts(any())).thenAnswer(
            (_) async => const IdentityClaimStatus(
              claims: [_github, _twitter],
              verifiedKeys: {'github:octocat', 'twitter:jack'},
              verifierReachable: true,
            ),
          );
          accessAnswer = ConfirmationAccess.has;
        },
        act: (cubit) => cubit.refreshQuietly(),
        expect: () => [
          isA<VerifyState>()
              .having((s) => s.status, 'status', VerifyStatus.ready)
              .having(
                (s) => s.verifiedKeys,
                'verified',
                contains('twitter:jack'),
              )
              .having((s) => s.signInCodes, 'codes', isEmpty),
          isA<VerifyState>()
              .having((s) => s.status, 'status', VerifyStatus.ready)
              .having(
                (s) => s.confirmationAccess,
                'access',
                ConfirmationAccess.has,
              ),
        ],
        verify: (_) => expect(accessReads, equals([true])),
      );

      blocTest<VerifyCubit, VerifyState>(
        'keeps the list, reports the failure and still asks for access '
        'afresh when the read fails',
        build: () => build(confirmationSignIn: true),
        seed: readyState,
        setUp: () {
          when(
            () => repository.claimsWithVerdicts(any()),
          ).thenThrow(StateError('relay down'));
          accessAnswer = ConfirmationAccess.has;
        },
        errors: () => [isA<StateError>()],
        act: (cubit) => cubit.refreshQuietly(),
        expect: () => [
          isA<VerifyState>()
              .having((s) => s.status, 'status', VerifyStatus.ready)
              .having((s) => s.claims, 'claims', [_github, _twitter])
              .having((s) => s.error, 'error', VerifyError.load)
              .having((s) => s.errorAttempt, 'attempt', 1),
          isA<VerifyState>()
              .having((s) => s.claims, 'claims', [_github, _twitter])
              .having(
                (s) => s.confirmationAccess,
                'access',
                ConfirmationAccess.has,
              ),
        ],
        verify: (_) => expect(accessReads, equals([true])),
      );

      test('an unlink made while it runs stays unlinked', () async {
        final cubit = build(confirmationSignIn: true)..emit(readyState());
        addTearDown(cubit.close);
        final read = Completer<IdentityClaimStatus>();
        when(
          () => repository.claimsWithVerdicts(any()),
        ).thenAnswer((_) => read.future);

        final refresh = cubit.refreshQuietly();
        await cubit.removeClaim(_twitter);
        // The slow read started before the unlink and still has the row.
        read.complete(
          const IdentityClaimStatus(
            claims: [_github, _twitter],
            verifiedKeys: {'github:octocat', 'twitter:jack'},
            verifierReachable: true,
          ),
        );
        await refresh;

        expect(cubit.state.claims, equals([_github]));
        expect(cubit.state.verifiedKeys, isNot(contains('twitter:jack')));
        // The access answer is still taken afresh.
        expect(accessReads, equals([true]));
      });

      test('a link made while it runs stays linked', () async {
        const mastodon = IdentityClaim(
          pubkey: _pubkey,
          platform: 'mastodon',
          identity: 'alice',
          proof: 'https://mastodon.social/@alice/1',
        );
        final cubit = build(confirmationSignIn: true)..emit(readyState());
        addTearDown(cubit.close);
        final read = Completer<IdentityClaimStatus>();
        when(
          () => repository.claimsWithVerdicts(any()),
        ).thenAnswer((_) => read.future);

        final refresh = cubit.refreshQuietly();
        cubit.claimLinked(mastodon);
        expect(cubit.state.claims, contains(mastodon));
        // The slow read started before the link and has no row for it.
        read.complete(
          const IdentityClaimStatus(
            claims: [_github, _twitter],
            verifiedKeys: {'github:octocat', 'twitter:jack'},
            verifierReachable: true,
          ),
        );
        await refresh;

        expect(cubit.state.claims, equals([_github, _twitter, mastodon]));
        expect(cubit.state.isVerified(mastodon), isTrue);
        // The access answer is still taken afresh.
        expect(accessReads, equals([true]));
      });

      blocTest<VerifyCubit, VerifyState>(
        'loads in full when the list is not showing yet',
        build: () => build(confirmationSignIn: true),
        act: (cubit) => cubit.refreshQuietly(),
        expect: () => [
          isA<VerifyState>().having(
            (s) => s.status,
            'status',
            VerifyStatus.loading,
          ),
          isA<VerifyState>().having(
            (s) => s.status,
            'status',
            VerifyStatus.ready,
          ),
        ],
      );
    });

    group('rereadConfirmationAccess', () {
      blocTest<VerifyCubit, VerifyState>(
        'takes the remembered answer without asking afresh',
        build: () => build(confirmationSignIn: true),
        seed: readyState,
        setUp: () => accessAnswer = ConfirmationAccess.has,
        act: (cubit) => cubit.rereadConfirmationAccess(),
        expect: () => [
          isA<VerifyState>().having(
            (s) => s.confirmationAccess,
            'access',
            ConfirmationAccess.has,
          ),
        ],
        verify: (_) => expect(accessReads, equals([false])),
      );
    });

    group('load', () {
      blocTest<VerifyCubit, VerifyState>(
        'reads access when the flag is on and a platform requires it',
        build: () => build(confirmationSignIn: true),
        setUp: gateTwitter,
        act: (cubit) => cubit.load(),
        verify: (cubit) {
          expect(accessReads, equals([false]));
          expect(cubit.state.confirmationAccess, ConfirmationAccess.hasNot);
        },
      );

      blocTest<VerifyCubit, VerifyState>(
        'makes no access read with the flag off',
        build: build,
        setUp: gateTwitter,
        act: (cubit) => cubit.load(),
        verify: (cubit) {
          expect(accessReads, isEmpty);
          expect(cubit.state.confirmationAccess, ConfirmationAccess.unknown);
        },
      );

      blocTest<VerifyCubit, VerifyState>(
        'makes no access read when no platform requires it',
        build: () => build(confirmationSignIn: true),
        act: (cubit) => cubit.load(),
        verify: (_) => expect(accessReads, isEmpty),
      );

      blocTest<VerifyCubit, VerifyState>(
        'skips the remembered answer when asked to refresh it',
        build: () => build(confirmationSignIn: true),
        setUp: gateTwitter,
        act: (cubit) => cubit.load(refreshAccess: true),
        verify: (_) => expect(accessReads, equals([true])),
      );

      group('with the requirement simulated', () {
        // A verifier with its requirement off: it names none.
        setUp(() {
          when(() => repository.supportedPlatforms()).thenAnswer(
            (_) async => const [
              VerifierPlatform(
                key: 'github',
                label: 'GitHub',
                supported: true,
                oauth: false,
              ),
              VerifierPlatform(
                key: 'twitter',
                label: 'Twitter / X',
                supported: true,
                oauth: true,
              ),
            ],
          );
        });

        blocTest<VerifyCubit, VerifyState>(
          'marks the platforms whose sign-in is on and reads access',
          build: () => build(
            confirmationSignIn: true,
            simulateConfirmationRequirement: true,
          ),
          act: (cubit) => cubit.load(),
          verify: (cubit) {
            expect(
              cubit.state.platforms.map((p) => (p.key, p.signinRequires)),
              equals([
                ('github', null),
                ('twitter', SigninRequirement.confirmation),
              ]),
            );
            expect(accessReads, equals([false]));
            expect(cubit.state.confirmationAccess, ConfirmationAccess.hasNot);
          },
        );

        blocTest<VerifyCubit, VerifyState>(
          "leaves the verifier's answer as it is when off",
          build: () => build(confirmationSignIn: true),
          act: (cubit) => cubit.load(),
          verify: (cubit) {
            expect(
              cubit.state.platforms.map((p) => (p.key, p.signinRequires)),
              equals([('github', null), ('twitter', null)]),
            );
            expect(accessReads, isEmpty);
          },
        );
      });

      blocTest<VerifyCubit, VerifyState>(
        'makes no access read for a proof-only platform that names a '
        'requirement',
        build: () => build(confirmationSignIn: true),
        setUp: () {
          when(() => repository.supportedPlatforms()).thenAnswer(
            (_) async => const [
              VerifierPlatform(
                key: 'github',
                label: 'GitHub',
                supported: true,
                oauth: false,
                signinRequires: SigninRequirement.confirmation,
              ),
            ],
          );
        },
        act: (cubit) => cubit.load(),
        verify: (_) => expect(accessReads, isEmpty),
      );

      blocTest<VerifyCubit, VerifyState>(
        'counts a reader that throws as unknown',
        build: () => build(confirmationSignIn: true),
        setUp: () {
          gateTwitter();
          accessError = StateError('signer unavailable');
        },
        act: (cubit) => cubit.load(),
        verify: (cubit) {
          expect(accessReads, hasLength(1));
          expect(cubit.state.status, VerifyStatus.ready);
          expect(cubit.state.confirmationAccess, ConfirmationAccess.unknown);
        },
      );

      test('shows the list before the access read answers', () async {
        gateTwitter();
        final access = Completer<ConfirmationAccess>();
        final cubit = VerifyCubit(
          repository: repository,
          pubkey: _pubkey,
          confirmationSignIn: true,
          readConfirmationAccess: ({bool refresh = false}) => access.future,
        );
        addTearDown(cubit.close);

        final load = cubit.load();
        await pumpEventQueue();

        // The access read is still out, and the list is already showing.
        expect(cubit.state.status, VerifyStatus.ready);
        expect(cubit.state.claims, equals([_github, _twitter]));
        expect(cubit.state.confirmationAccess, ConfirmationAccess.unknown);

        access.complete(ConfirmationAccess.hasNot);
        await load;

        expect(cubit.state.status, VerifyStatus.ready);
        expect(cubit.state.confirmationAccess, ConfirmationAccess.hasNot);
      });

      blocTest<VerifyCubit, VerifyState>(
        'emits the claims with their verdicts',
        build: build,
        act: (cubit) => cubit.load(),
        expect: () => [
          isA<VerifyState>().having(
            (s) => s.status,
            'status',
            VerifyStatus.loading,
          ),
          isA<VerifyState>()
              .having((s) => s.status, 'status', VerifyStatus.ready)
              .having((s) => s.claims, 'claims', [_github, _twitter])
              .having((s) => s.verifiedKeys, 'verifiedKeys', {
                'github:octocat',
              })
              .having((s) => s.platforms, 'platforms', _platforms),
        ],
      );

      blocTest<VerifyCubit, VerifyState>(
        'carries why a sign-in stopped counting',
        build: build,
        setUp: () {
          when(() => repository.claimsWithVerdicts(any())).thenAnswer(
            (_) async => const IdentityClaimStatus(
              claims: [_github, _twitter],
              verifiedKeys: {'github:octocat'},
              verifierReachable: true,
              signInCodes: {'twitter:jack': SignInLapse.expired},
            ),
          );
        },
        act: (cubit) => cubit.load(),
        verify: (cubit) {
          expect(
            cubit.state.signInLapse(_twitter),
            equals(SignInLapse.expired),
          );
          expect(cubit.state.signInLapse(_github), isNull);
        },
      );

      blocTest<VerifyCubit, VerifyState>(
        'offers only the platforms that have no link yet',
        build: build,
        act: (cubit) => cubit.load(),
        verify: (cubit) {
          expect(
            cubit.state.linkablePlatforms.map((p) => p.key),
            equals(['mastodon']),
          );
        },
      );

      blocTest<VerifyCubit, VerifyState>(
        'lists one-tap platforms before the proof-post ones',
        build: build,
        setUp: () {
          when(() => repository.supportedPlatforms()).thenAnswer(
            (_) async => _allPlatformsInVerifierOrder,
          );
          when(() => repository.claimsWithVerdicts(any())).thenAnswer(
            (_) async => const IdentityClaimStatus(
              claims: [],
              verifiedKeys: {},
              verifierReachable: true,
            ),
          );
        },
        act: (cubit) => cubit.load(),
        verify: (cubit) {
          expect(
            cubit.state.linkablePlatforms.map((p) => p.key),
            equals([
              'twitter',
              'bluesky',
              'tiktok',
              'discord',
              'telegram',
              'mastodon',
              'github',
            ]),
          );
        },
      );

      blocTest<VerifyCubit, VerifyState>(
        'lists platforms with sign-in on before those the verifier has off',
        build: build,
        setUp: () {
          when(() => repository.supportedPlatforms()).thenAnswer(
            (_) async => const [
              VerifierPlatform(key: 'github', label: 'GitHub', supported: true),
              VerifierPlatform(
                key: 'twitter',
                label: 'Twitter / X',
                supported: true,
                oauth: false,
              ),
              VerifierPlatform(
                key: 'tiktok',
                label: 'TikTok',
                supported: true,
                oauth: false,
              ),
              VerifierPlatform(
                key: 'bluesky',
                label: 'Bluesky',
                supported: true,
                oauth: true,
              ),
              VerifierPlatform(
                key: 'mastodon',
                label: 'Mastodon',
                supported: true,
              ),
            ],
          );
          when(() => repository.claimsWithVerdicts(any())).thenAnswer(
            (_) async => const IdentityClaimStatus(
              claims: [],
              verifiedKeys: {},
              verifierReachable: true,
            ),
          );
        },
        act: (cubit) => cubit.load(),
        verify: (cubit) {
          expect(
            cubit.state.linkablePlatforms.map((p) => p.key),
            equals(['bluesky', 'twitter', 'tiktok', 'mastodon', 'github']),
          );
        },
      );

      blocTest<VerifyCubit, VerifyState>(
        'puts a platform the order does not name last, in arrival order',
        build: build,
        setUp: () {
          when(() => repository.supportedPlatforms()).thenAnswer(
            (_) async => const [
              VerifierPlatform(key: 'zeta', label: 'Zeta', supported: true),
              VerifierPlatform(key: 'github', label: 'GitHub', supported: true),
              VerifierPlatform(key: 'alpha', label: 'Alpha', supported: true),
            ],
          );
          when(() => repository.claimsWithVerdicts(any())).thenAnswer(
            (_) async => const IdentityClaimStatus(
              claims: [],
              verifiedKeys: {},
              verifierReachable: true,
            ),
          );
        },
        act: (cubit) => cubit.load(),
        verify: (cubit) {
          expect(
            cubit.state.linkablePlatforms.map((p) => p.key),
            equals(['github', 'zeta', 'alpha']),
          );
        },
      );

      blocTest<VerifyCubit, VerifyState>(
        'fails when the claims cannot be read',
        build: build,
        setUp: () {
          when(
            () => repository.claimsWithVerdicts(any()),
          ).thenThrow(StateError('no relays'));
        },
        act: (cubit) => cubit.load(),
        expect: () => [
          isA<VerifyState>().having(
            (s) => s.status,
            'status',
            VerifyStatus.loading,
          ),
          isA<VerifyState>()
              .having((s) => s.status, 'status', VerifyStatus.failure)
              .having((s) => s.error, 'error', VerifyError.load),
        ],
        errors: () => [isA<StateError>()],
      );

      blocTest<VerifyCubit, VerifyState>(
        'still lists the links when the platform list fails',
        build: build,
        setUp: () {
          when(
            () => repository.supportedPlatforms(),
          ).thenThrow(const VerifierNetworkException('offline'));
        },
        act: (cubit) => cubit.load(),
        verify: (cubit) {
          expect(cubit.state.status, equals(VerifyStatus.ready));
          expect(cubit.state.claims, hasLength(2));
          expect(cubit.state.platforms, isEmpty);
        },
        errors: () => [isA<VerifierNetworkException>()],
      );

      blocTest<VerifyCubit, VerifyState>(
        'ignores a second load while one is in flight',
        build: build,
        act: (cubit) async {
          final first = cubit.load();
          await cubit.load();
          await first;
        },
        verify: (_) {
          verify(() => repository.claimsWithVerdicts(any())).called(1);
        },
      );

      test(
        'returns quietly when closed before the claim read completes',
        () async {
          final claims = Completer<IdentityClaimStatus>();
          when(
            () => repository.claimsWithVerdicts(any()),
          ).thenAnswer((_) => claims.future);
          final cubit = build();

          final load = cubit.load();
          await pumpEventQueue();
          await cubit.close();
          claims.complete(
            const IdentityClaimStatus(
              claims: [_github],
              verifiedKeys: {'github:octocat'},
              verifierReachable: true,
            ),
          );

          await load;
        },
      );
    });

    group('claimLinked', () {
      blocTest<VerifyCubit, VerifyState>(
        'shows the new link without waiting on a relay reread',
        build: build,
        act: (cubit) async {
          await cubit.load();
          cubit.claimLinked(
            const IdentityClaim(
              pubkey: _pubkey,
              platform: 'mastodon',
              identity: 'alice',
              proof: 'https://mastodon.social/@alice/1',
            ),
          );
        },
        verify: (cubit) {
          expect(cubit.state.claims, hasLength(3));
          expect(cubit.state.claims.last.platform, equals('mastodon'));
          expect(cubit.state.isVerified(cubit.state.claims.last), isTrue);
          // Only the connect flow's own publish updates the list.
          verify(() => repository.claimsWithVerdicts(any())).called(1);
        },
      );

      blocTest<VerifyCubit, VerifyState>(
        'replaces a re-linked account rather than listing it twice',
        build: build,
        act: (cubit) async {
          await cubit.load();
          cubit.claimLinked(
            const IdentityClaim(
              pubkey: _pubkey,
              platform: 'github',
              identity: 'octocat',
              proof: 'newproof',
            ),
          );
        },
        verify: (cubit) {
          expect(cubit.state.claims, hasLength(2));
          expect(cubit.state.claims.last.proof, equals('newproof'));
        },
      );

      blocTest<VerifyCubit, VerifyState>(
        'drops the platform from the add list once it is linked',
        build: build,
        act: (cubit) async {
          await cubit.load();
          cubit.claimLinked(
            const IdentityClaim(
              pubkey: _pubkey,
              platform: 'mastodon',
              identity: 'alice',
              proof: 'p',
            ),
          );
        },
        verify: (cubit) {
          expect(cubit.state.linkablePlatforms, isEmpty);
        },
      );

      blocTest<VerifyCubit, VerifyState>(
        'drops the account a sign-in again replaced under another handle',
        build: build,
        act: (cubit) async {
          await cubit.load();
          cubit.claimLinked(
            const IdentityClaim(
              pubkey: _pubkey,
              platform: 'twitter',
              identity: 'jack_renamed',
              proof: IdentityClaim.oauthProof,
            ),
            replacing: _twitter,
          );
        },
        verify: (cubit) {
          expect(
            cubit.state.claims.map(VerifyState.keyOf),
            equals(['github:octocat', 'twitter:jack_renamed']),
          );
        },
      );
    });

    group('claimLinked after a sign-in lapsed', () {
      const bluesky = IdentityClaim(
        pubkey: _pubkey,
        platform: 'bluesky',
        identity: 'alice.bsky.social',
        proof: IdentityClaim.oauthProof,
      );

      setUp(() {
        when(() => repository.claimsWithVerdicts(any())).thenAnswer(
          (_) async => const IdentityClaimStatus(
            claims: [_github, _twitter, bluesky],
            verifiedKeys: {'github:octocat'},
            verifierReachable: true,
            signInCodes: {
              'twitter:jack': SignInLapse.expired,
              'bluesky:alice.bsky.social': SignInLapse.accountChanged,
            },
          ),
        );
      });

      blocTest<VerifyCubit, VerifyState>(
        'clears the lapse of the link a sign-in again renewed',
        build: build,
        act: (cubit) async {
          await cubit.load();
          // Renewing under the same handle replaces nothing, so the screen
          // passes no `replacing`.
          cubit.claimLinked(_twitter);
        },
        verify: (cubit) {
          expect(
            cubit.state.signInCodes,
            equals({'bluesky:alice.bsky.social': SignInLapse.accountChanged}),
          );
        },
      );

      blocTest<VerifyCubit, VerifyState>(
        'clears the lapse of the account it replaced under another handle',
        build: build,
        act: (cubit) async {
          await cubit.load();
          cubit.claimLinked(
            const IdentityClaim(
              pubkey: _pubkey,
              platform: 'twitter',
              identity: 'jack_renamed',
              proof: IdentityClaim.oauthProof,
            ),
            replacing: _twitter,
          );
        },
        verify: (cubit) {
          expect(
            cubit.state.signInCodes,
            equals({'bluesky:alice.bsky.social': SignInLapse.accountChanged}),
          );
        },
      );
    });

    group('removeClaim', () {
      blocTest<VerifyCubit, VerifyState>(
        'drops the row without waiting on a relay reread',
        build: build,
        act: (cubit) async {
          await cubit.load();
          await cubit.removeClaim(_twitter);
        },
        verify: (cubit) {
          expect(cubit.state.claims, equals([_github]));
          expect(cubit.state.removingKey, isNull);
        },
      );

      blocTest<VerifyCubit, VerifyState>(
        'drops the verdict along with the claim',
        build: build,
        act: (cubit) async {
          await cubit.load();
          await cubit.removeClaim(_github);
        },
        verify: (cubit) {
          expect(cubit.state.verifiedKeys, isEmpty);
        },
      );

      blocTest<VerifyCubit, VerifyState>(
        'drops why its sign-in stopped counting along with the claim',
        build: build,
        setUp: () {
          when(() => repository.claimsWithVerdicts(any())).thenAnswer(
            (_) async => const IdentityClaimStatus(
              claims: [_github, _twitter],
              verifiedKeys: {'github:octocat'},
              verifierReachable: true,
              signInCodes: {'twitter:jack': SignInLapse.expired},
            ),
          );
        },
        act: (cubit) async {
          await cubit.load();
          await cubit.removeClaim(_twitter);
        },
        verify: (cubit) {
          expect(cubit.state.signInCodes, isEmpty);
        },
      );

      blocTest<VerifyCubit, VerifyState>(
        'keeps the row when the unlink does not land',
        build: build,
        setUp: () {
          when(() => repository.removeClaim(any())).thenThrow(
            const IdentityClaimPublishException('no relay confirmed'),
          );
        },
        act: (cubit) async {
          await cubit.load();
          await cubit.removeClaim(_twitter);
        },
        verify: (cubit) {
          expect(cubit.state.claims, hasLength(2));
          expect(cubit.state.error, equals(VerifyError.remove));
          expect(cubit.state.removingKey, isNull);
        },
        errors: () => [isA<IdentityClaimPublishException>()],
      );

      blocTest<VerifyCubit, VerifyState>(
        'separates an unreadable link list from a failed unlink',
        build: build,
        setUp: () {
          when(() => repository.removeClaim(any())).thenThrow(
            const IdentityClaimReadException('relays went quiet'),
          );
        },
        act: (cubit) async {
          await cubit.load();
          await cubit.removeClaim(_twitter);
        },
        verify: (cubit) {
          expect(cubit.state.error, equals(VerifyError.linksUnreadable));
          // The row stays: nothing was published, so nothing was unlinked.
          expect(cubit.state.claims, hasLength(2));
        },
        errors: () => [isA<IdentityClaimReadException>()],
      );

      blocTest<VerifyCubit, VerifyState>(
        'keeps which relay left the links unread, until the next failure',
        build: build,
        act: (cubit) async {
          await cubit.load();
          when(() => repository.removeClaim(any())).thenThrow(
            const IdentityClaimReadException(
              'a relay went quiet',
              gap: RelaysUnanswered(['wss://silent.example']),
            ),
          );
          await cubit.removeClaim(_twitter);
          expect(
            cubit.state.relayGap,
            equals(const RelaysUnanswered(['wss://silent.example'])),
          );

          when(
            () => repository.removeClaim(any()),
          ).thenThrow(const IdentityClaimPublishException('nope'));
          await cubit.removeClaim(_twitter);
        },
        verify: (cubit) {
          expect(cubit.state.error, equals(VerifyError.remove));
          expect(cubit.state.relayGap, isNull);
        },
        errors: () => [
          isA<IdentityClaimReadException>(),
          isA<IdentityClaimPublishException>(),
        ],
      );

      test('forgets the last failure once the next unlink starts', () async {
        when(() => repository.removeClaim(any())).thenThrow(
          const IdentityClaimReadException(
            'a relay went quiet',
            gap: RelaysUnanswered(['wss://silent.example']),
          ),
        );
        final cubit = build();
        addTearDown(cubit.close);
        await cubit.load();
        await cubit.removeClaim(_twitter);
        expect(cubit.state.error, equals(VerifyError.linksUnreadable));
        final removed = Completer<List<List<String>>>();
        when(() => repository.removeClaim(any())).thenAnswer(
          (_) => removed.future,
        );

        final remove = cubit.removeClaim(_twitter);

        expect(cubit.state.error, isNull);
        expect(cubit.state.relayGap, isNull);

        removed.complete(const []);
        await remove;
      });

      blocTest<VerifyCubit, VerifyState>(
        'ignores a second unlink while one is in flight',
        build: build,
        act: (cubit) async {
          await cubit.load();
          final first = cubit.removeClaim(_github);
          await cubit.removeClaim(_twitter);
          await first;
        },
        verify: (_) {
          verify(() => repository.removeClaim(any())).called(1);
        },
      );

      test('returns quietly when closed before the unlink completes', () async {
        final removed = Completer<List<List<String>>>();
        when(() => repository.removeClaim(any())).thenAnswer(
          (_) => removed.future,
        );
        final cubit = build();
        addTearDown(() async {
          if (!cubit.isClosed) await cubit.close();
        });
        await cubit.load();

        final remove = cubit.removeClaim(_twitter);
        await pumpEventQueue();
        await cubit.close();
        removed.complete(const []);

        await remove;
      });

      test('logs why the unlink failed after the page was left', () async {
        final observer = _RecordingObserver();
        final previousObserver = Bloc.observer;
        Bloc.observer = observer;
        addTearDown(() => Bloc.observer = previousObserver);
        final unlink = Completer<List<List<String>>>();
        when(() => repository.removeClaim(any())).thenAnswer(
          (_) => unlink.future,
        );
        final cubit = build();
        await cubit.load();

        final remove = cubit.removeClaim(_twitter);
        await cubit.close();
        unlink.completeError(
          const IdentityClaimReadException('relays went quiet'),
        );
        await remove;

        expect(observer.errors, [isA<IdentityClaimReadException>()]);
      });
    });

    test('reports an unreachable verifier instead of "not verified"', () async {
      when(() => repository.claimsWithVerdicts(any())).thenAnswer(
        (_) async => const IdentityClaimStatus(
          claims: [_github],
          verifiedKeys: {},
          verifierReachable: false,
        ),
      );
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.verifierReachable, isFalse);
      expect(cubit.state.isVerified(_github), isFalse);
    });
  });

  group(VerifyState, () {
    group('canRenewConfirmation', () {
      VerifyState state({
        Set<String> verifiedKeys = const {},
        Map<String, SignInLapse> signInCodes = const {
          'twitter:jack': SignInLapse.needsConfirmation,
        },
        String? removingKey,
      }) => VerifyState(
        status: VerifyStatus.ready,
        claims: const [_twitter],
        verifiedKeys: verifiedKeys,
        platforms: _platforms,
        signInCodes: signInCodes,
        removingKey: removingKey,
      );

      bool renews(VerifyState s, {bool flagOn = true, bool oauth = true}) =>
          s.canRenewConfirmation(
            _twitter,
            flagOn: flagOn,
            oauthUsable: oauth,
          );

      test('offers it on a link that needs Confirmation', () {
        expect(renews(state()), isTrue);
      });

      test('does not offer it with the flag off', () {
        expect(renews(state(), flagOn: false), isFalse);
      });

      test('does not offer it where sign-in is hidden', () {
        expect(renews(state(), oauth: false), isFalse);
      });

      test('does not offer it for any other reason the sign-in lapsed', () {
        for (final lapse in [
          SignInLapse.expired,
          SignInLapse.accountChanged,
        ]) {
          expect(
            renews(state(signInCodes: {'twitter:jack': lapse})),
            isFalse,
            reason: lapse.name,
          );
        }
        expect(renews(state(signInCodes: const {})), isFalse);
      });

      test('does not offer it on a link that verifies', () {
        expect(renews(state(verifiedKeys: const {'twitter:jack'})), isFalse);
      });

      test('does not offer it while an unlink is in flight', () {
        expect(renews(state(removingKey: 'github:octocat')), isFalse);
      });

      test('does not offer it on a proof-post link', () {
        const proofPost = IdentityClaim(
          pubkey: _pubkey,
          platform: 'twitter',
          identity: 'jack',
          proof: 'abc',
        );
        expect(
          state().canRenewConfirmation(
            proofPost,
            flagOn: true,
            oauthUsable: true,
          ),
          isFalse,
        );
      });
    });

    group('canSignInAgain', () {
      VerifyState state({
        Set<String> verifiedKeys = const {'github:octocat'},
        List<VerifierPlatform> platforms = _platforms,
        bool verifierReachable = true,
        Map<String, SignInLapse> signInCodes = const {
          'twitter:jack': SignInLapse.expired,
        },
      }) => VerifyState(
        status: VerifyStatus.ready,
        claims: const [_github, _twitter],
        verifiedKeys: verifiedKeys,
        platforms: platforms,
        verifierReachable: verifierReachable,
        signInCodes: signInCodes,
      );

      test('offers it on a sign-in link the verifier says expired', () {
        expect(state().canSignInAgain(_twitter), isTrue);
      });

      test('offers it on a sign-in link whose handle changed account', () {
        expect(
          state(
            signInCodes: const {'twitter:jack': SignInLapse.accountChanged},
          ).canSignInAgain(_twitter),
          isTrue,
        );
      });

      test('does not offer it on a link that needs Confirmation', () {
        // Renewing restores that link; signing in again would not.
        expect(
          state(
            signInCodes: const {'twitter:jack': SignInLapse.needsConfirmation},
          ).canSignInAgain(_twitter),
          isFalse,
        );
      });

      test('does not offer it when the verifier gave no sign-in reason', () {
        // Unverified for some other reason, or by a verifier older than the
        // reason codes: signing in again is not known to help.
        expect(
          state(signInCodes: const {}).canSignInAgain(_twitter),
          isFalse,
        );
      });

      test('does not offer it on a link that verifies', () {
        expect(
          state(
            verifiedKeys: const {'github:octocat', 'twitter:jack'},
          ).canSignInAgain(_twitter),
          isFalse,
        );
      });

      test('does not offer it on a proof-post link', () {
        // On a platform with sign-in on, and under the key of a lapsed
        // sign-in, so only the proof tells it apart.
        const proofPost = IdentityClaim(
          pubkey: _pubkey,
          platform: 'twitter',
          identity: 'jack',
          proof: '1234567890',
        );
        expect(state().canSignInAgain(proofPost), isFalse);
      });

      test('does not offer it where the verifier has sign-in off', () {
        expect(
          state(
            platforms: const [
              VerifierPlatform(
                key: 'twitter',
                label: 'Twitter / X',
                supported: true,
                oauth: false,
              ),
            ],
          ).canSignInAgain(_twitter),
          isFalse,
        );
      });

      test('does not offer it on a platform the verifier no longer lists', () {
        expect(
          state(platforms: const []).canSignInAgain(_twitter),
          isFalse,
        );
      });

      test('offers it while another link could not be checked', () {
        // The lapse is the verifier's answer about this link alone, so an
        // outage on some other platform does not make it unknown.
        expect(
          state(verifierReachable: false).canSignInAgain(_twitter),
          isTrue,
        );
      });
    });

    group('signInLapse', () {
      test('finds the lapse whatever the case of the handle', () {
        const mixedCase = IdentityClaim(
          pubkey: _pubkey,
          platform: 'Twitter',
          identity: 'Jack',
          proof: IdentityClaim.oauthProof,
        );
        final state = VerifyState(
          claims: const [mixedCase],
          signInCodes: const {'twitter:jack': SignInLapse.accountChanged},
        );

        expect(
          state.signInLapse(mixedCase),
          equals(SignInLapse.accountChanged),
        );
      });

      test('gives none for a proof-post link under a lapsed key', () {
        // The verifier can send a sign-in code for a proof-post claim on a
        // sign-in platform; only a sign-in link reads it.
        const proofPost = IdentityClaim(
          pubkey: _pubkey,
          platform: 'twitter',
          identity: 'jack',
          proof: '1234567890',
        );
        final state = VerifyState(
          claims: const [proofPost],
          signInCodes: const {'twitter:jack': SignInLapse.accountChanged},
        );

        expect(state.signInLapse(proofPost), isNull);
      });
    });
  });
}
