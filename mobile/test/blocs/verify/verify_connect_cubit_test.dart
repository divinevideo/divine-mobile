// ABOUTME: Tests linking one platform — proof post and OAuth — and that a
// ABOUTME: claim is published only once the verifier has confirmed it.

import 'dart:async';
import 'dart:math';

import 'package:analytics/analytics.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart' hide VerificationResult;
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/blocs/verify/verify_connect_cubit.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:verifier_client/verifier_client.dart' show SigninRequirement;

class _MockIdentityClaimsRepository extends Mock
    implements IdentityClaimsRepository {}

class _MockAnalyticsEventSink extends Mock implements AnalyticsEventSink {}

class _MockSignedIdentityClaim extends Mock implements SignedIdentityClaim {}

/// A source whose every byte is zero, so the start secret is 'A' x 43.
class _ZeroRandom implements Random {
  @override
  int nextInt(int max) => 0;

  @override
  double nextDouble() => 0;

  @override
  bool nextBool() => false;
}

class _RecordingCrashReporter implements CrashReporter {
  final recordedErrors = <Object>[];

  @override
  void log(String message) {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
  }) async {
    recordedErrors.add(error);
  }

  @override
  Future<void> setCustomKey(String key, Object value) async {}
}

/// Answers Confirmation access reads, and records whether each one asked for
/// a refresh.
class _AccessReader {
  /// What every read answers, unless [respond] is set.
  ConfirmationAccess answer = ConfirmationAccess.unknown;

  /// Answers a read in place of [answer], to hold or order answers.
  Future<ConfirmationAccess> Function({required bool refresh})? respond;

  /// The `refresh` argument of every read, in order.
  final reads = <bool>[];

  Future<ConfirmationAccess> call({bool refresh = false}) {
    reads.add(refresh);
    return respond?.call(refresh: refresh) ?? Future.value(answer);
  }
}

/// Hands every error the cubit reports to [onReported], closed or not:
/// `addError` itself never checks.
class _ErrorRecordingCubit extends VerifyConnectCubit {
  _ErrorRecordingCubit({
    required super.repository,
    required super.pubkey,
    required super.platform,
    required super.launchOAuth,
    required super.oauthReturnUrl,
    required super.analytics,
    required super.confirmationSignIn,
    required super.readConfirmationAccess,
    required this.onReported,
  });

  final void Function(Object error) onReported;

  @override
  void onError(Object error, StackTrace stackTrace) {
    onReported(error);
    super.onError(error, stackTrace);
  }
}

const _pubkey =
    '1111111111111111111111111111111111111111111111111111111111111111';
const _returnUrl = 'https://divine.video/app/callback';

const _github = VerifierPlatform(
  key: 'github',
  label: 'GitHub',
  supported: true,
);
const _twitter = VerifierPlatform(
  key: 'twitter',
  label: 'Twitter / X',
  supported: true,
);
const _bluesky = VerifierPlatform(
  key: 'bluesky',
  label: 'Bluesky',
  supported: true,
);
const _telegram = VerifierPlatform(
  key: 'telegram',
  label: 'Telegram',
  supported: true,
);
const _discord = VerifierPlatform(
  key: 'discord',
  label: 'Discord',
  supported: true,
);
const _youtube = VerifierPlatform(
  key: 'youtube',
  label: 'YouTube',
  supported: true,
);

const _tiktok = VerifierPlatform(
  key: 'tiktok',
  label: 'TikTok',
  supported: true,
);
const _mastodon = VerifierPlatform(
  key: 'mastodon',
  label: 'Mastodon',
  supported: true,
);

VerificationResult _result({
  required bool verified,
  String platform = 'github',
  String identity = 'octocat',
  String? code,
  String? canonicalProof,
  String? canonicalIdentity,
}) => VerificationResult(
  platform: platform,
  identity: identity,
  verified: verified,
  checkedAt: 1,
  cached: false,
  code: code,
  canonicalProof: canonicalProof,
  canonicalIdentity: canonicalIdentity,
);

void main() {
  group(VerifyConnectCubit, () {
    late _MockIdentityClaimsRepository repository;
    late _MockAnalyticsEventSink analytics;
    late _AccessReader accessReader;
    late List<Uri> launched;
    late String? startedReturnUrl;
    late String? startedCheck;
    // What the verifier sends back; the default echoes this sign-in's id.
    late Uri? Function(Uri returnUrl) answer;

    setUpAll(() {
      registerFallbackValue(
        const IdentityClaim(
          pubkey: _pubkey,
          platform: 'github',
          identity: 'octocat',
          proof: 'abc',
        ),
      );
      registerFallbackValue(_MockSignedIdentityClaim());
    });

    setUp(() {
      repository = _MockIdentityClaimsRepository();
      analytics = _MockAnalyticsEventSink();
      accessReader = _AccessReader();
      when(
        () => analytics.logEvent(
          name: any(named: 'name'),
          parameters: any(named: 'parameters'),
        ),
      ).thenAnswer((_) async {});
      launched = [];
      startedReturnUrl = null;
      startedCheck = null;
      answer = (returnUrl) => returnUrl.replace(
        queryParameters: {
          ...returnUrl.queryParameters,
          'platform': 'twitter',
          'identity': 'jack',
          'oauth_confirm': 'C' * 43,
        },
      );
      when(
        () => repository.verifyClaim(any()),
      ).thenAnswer((_) async => _result(verified: true));
      when(
        () => repository.publishClaim(
          any(),
          replacingIdentity: any(named: 'replacingIdentity'),
        ),
      ).thenAnswer((_) async => []);
      when(
        () => repository.startSignIn(
          platform: any(named: 'platform'),
          pubkey: any(named: 'pubkey'),
          returnUrl: any(named: 'returnUrl'),
          startCheck: any(named: 'startCheck'),
          handle: any(named: 'handle'),
        ),
      ).thenAnswer((invocation) async {
        startedReturnUrl = invocation.namedArguments[#returnUrl] as String;
        startedCheck = invocation.namedArguments[#startCheck] as String;
        return Uri.parse('https://provider.example/authorize?state=s');
      });
    });

    VerifyConnectCubit build(
      VerifierPlatform platform, {
      VerifyOAuthLauncher? launchOAuth,
      Random? random,
      Future<void> Function(Duration)? wait,
      String? replacingIdentity,
      bool confirmationSignIn = false,
      bool simulateConfirmationRequirement = false,
    }) => VerifyConnectCubit(
      repository: repository,
      pubkey: _pubkey,
      platform: platform,
      replacingIdentity: replacingIdentity,
      oauthReturnUrl: _returnUrl,
      analytics: analytics,
      confirmationSignIn: confirmationSignIn,
      simulateConfirmationRequirement: simulateConfirmationRequirement,
      readConfirmationAccess: accessReader.call,
      random: random ?? Random(1),
      wait: wait ?? (_) async {},
      launchOAuth:
          launchOAuth ??
          (uri) async {
            launched.add(uri);
            return answer(Uri.parse(startedReturnUrl!));
          },
    );

    // The claim published, and the identity it was told to replace.
    (IdentityClaim, String?) published() {
      final captured = verify(
        () => repository.publishClaim(
          captureAny(),
          replacingIdentity: captureAny(named: 'replacingIdentity'),
        ),
      ).captured;
      return (captured[0] as IdentityClaim, captured[1] as String?);
    }

    group('starting platform', () {
      const twitterOpen = VerifierPlatform(
        key: 'twitter',
        label: 'Twitter / X',
        supported: true,
        oauth: true,
      );
      const twitterGated = VerifierPlatform(
        key: 'twitter',
        label: 'Twitter / X',
        supported: true,
        oauth: true,
        signinRequires: SigninRequirement.confirmation,
      );

      test(
        'with the requirement simulated, starts from a gated platform',
        () async {
          final cubit = build(
            twitterOpen,
            confirmationSignIn: true,
            simulateConfirmationRequirement: true,
          );
          addTearDown(cubit.close);

          expect(cubit.state.platform, equals(twitterGated));
        },
      );
    });

    group('loadPlatform', () {
      // What the screen starts from when no platform list was loaded: sign-in
      // hidden until the verifier says.
      const twitterStandIn = VerifierPlatform(
        key: 'twitter',
        label: 'twitter',
        supported: true,
        oauth: false,
      );
      // What the repository answers when the verifier can't be asked: the
      // app's own list decides.
      const twitterFallback = VerifierPlatform(
        key: 'twitter',
        label: 'twitter',
        supported: true,
      );
      const twitterOff = VerifierPlatform(
        key: 'twitter',
        label: 'Twitter / X',
        supported: true,
        oauth: false,
      );

      group('Divine Confirmation access', () {
        const twitterGated = VerifierPlatform(
          key: 'twitter',
          label: 'Twitter / X',
          supported: true,
          oauth: true,
          signinRequires: SigninRequirement.confirmation,
        );
        const twitterOpen = VerifierPlatform(
          key: 'twitter',
          label: 'Twitter / X',
          supported: true,
          oauth: true,
        );

        setUp(() => accessReader.answer = ConfirmationAccess.hasNot);

        blocTest<VerifyConnectCubit, VerifyConnectState>(
          'reads access for a gated platform with the flag on',
          setUp: () => when(
            () => repository.platform('twitter'),
          ).thenAnswer((_) async => twitterGated),
          build: () => build(twitterStandIn, confirmationSignIn: true),
          act: (cubit) => cubit.loadPlatform(),
          expect: () => [
            isA<VerifyConnectState>()
                .having((s) => s.platform, 'platform', twitterGated)
                .having(
                  (s) => s.confirmationAccess,
                  'confirmationAccess',
                  ConfirmationAccess.unknown,
                ),
            isA<VerifyConnectState>().having(
              (s) => s.confirmationAccess,
              'confirmationAccess',
              ConfirmationAccess.hasNot,
            ),
          ],
          // Once, and from what the repository remembers.
          verify: (_) => expect(accessReader.reads, equals([false])),
        );

        blocTest<VerifyConnectCubit, VerifyConnectState>(
          'with the requirement simulated, marks the loaded platform as '
          'gated and reads access',
          setUp: () => when(
            () => repository.platform('twitter'),
          ).thenAnswer((_) async => twitterOpen),
          build: () => build(
            twitterStandIn,
            confirmationSignIn: true,
            simulateConfirmationRequirement: true,
          ),
          act: (cubit) => cubit.loadPlatform(),
          verify: (cubit) {
            expect(cubit.state.platform, equals(twitterGated));
            expect(accessReader.reads, equals([false]));
            expect(cubit.state.confirmationAccess, ConfirmationAccess.hasNot);
          },
        );

        blocTest<VerifyConnectCubit, VerifyConnectState>(
          'makes no access read with the flag off',
          setUp: () => when(
            () => repository.platform('twitter'),
          ).thenAnswer((_) async => twitterGated),
          build: () => build(twitterStandIn),
          act: (cubit) => cubit.loadPlatform(),
          expect: () => [
            isA<VerifyConnectState>()
                .having((s) => s.platform, 'platform', twitterGated)
                .having(
                  (s) => s.confirmationAccess,
                  'confirmationAccess',
                  ConfirmationAccess.unknown,
                ),
          ],
          verify: (_) => expect(accessReader.reads, isEmpty),
        );

        blocTest<VerifyConnectCubit, VerifyConnectState>(
          'makes no access read for a platform without signin_requires',
          setUp: () => when(
            () => repository.platform('twitter'),
          ).thenAnswer((_) async => twitterOpen),
          build: () => build(twitterStandIn, confirmationSignIn: true),
          act: (cubit) => cubit.loadPlatform(),
          expect: () => [
            isA<VerifyConnectState>().having(
              (s) => s.platform,
              'platform',
              twitterOpen,
            ),
          ],
          verify: (_) => expect(accessReader.reads, isEmpty),
        );

        test('still reads access while a sign-in waits', () async {
          // The platform is dropped then, but the answer is about the
          // account, and the screen needs it once that sign-in ends.
          when(
            () => repository.platform('twitter'),
          ).thenAnswer((_) async => twitterGated);
          final cubit = build(_twitter, confirmationSignIn: true);
          addTearDown(cubit.close);
          await cubit.connectWithOAuth();
          expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);

          await cubit.loadPlatform();

          expect(cubit.state.platform, equals(_twitter));
          expect(cubit.state.confirmationAccess, ConfirmationAccess.hasNot);
        });
      });

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        "takes the repository's answer for the platform",
        setUp: () => when(() => repository.platform('bluesky')).thenAnswer(
          (_) async => const VerifierPlatform(
            key: 'bluesky',
            label: 'Bluesky',
            supported: true,
            oauth: true,
          ),
        ),
        build: () => build(
          const VerifierPlatform(
            key: 'bluesky',
            label: 'bluesky',
            supported: true,
            oauth: false,
          ),
        ),
        act: (cubit) => cubit.loadPlatform(),
        expect: () => [
          isA<VerifyConnectState>()
              .having((s) => s.platform.oauth, 'oauth', isTrue)
              .having((s) => s.supportsOAuth, 'supportsOAuth', isTrue),
        ],
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'keeps sign-in hidden when the verifier has it off',
        setUp: () => when(
          () => repository.platform('twitter'),
        ).thenAnswer((_) async => twitterOff),
        build: () => build(twitterStandIn),
        act: (cubit) => cubit.loadPlatform(),
        // Pins the answer itself: the stand-in is already "off", so checking
        // only the flag would pass with the answer ignored.
        expect: () => [
          isA<VerifyConnectState>()
              .having((s) => s.platform, 'platform', twitterOff)
              .having((s) => s.supportsOAuth, 'supportsOAuth', isFalse),
        ],
      );

      test('keeps what was typed while the answer arrives', () async {
        final answer = Completer<VerifierPlatform>();
        when(
          () => repository.platform('twitter'),
        ).thenAnswer((_) => answer.future);
        final cubit = build(twitterStandIn);
        addTearDown(cubit.close);

        final loading = cubit.loadPlatform();
        cubit.proofChanged('https://x.com/jack/status/1');
        answer.complete(twitterFallback);
        await loading;

        expect(cubit.state.proof, equals('https://x.com/jack/status/1'));
        expect(cubit.state.supportsOAuth, isTrue);
      });

      test('ignores an answer that arrives after the screen closed', () async {
        final answer = Completer<VerifierPlatform>();
        when(
          () => repository.platform('twitter'),
        ).thenAnswer((_) => answer.future);
        final cubit = build(twitterStandIn);

        final loading = cubit.loadPlatform();
        await cubit.close();
        answer.complete(twitterFallback);

        await expectLater(loading, completes);
      });

      group('while an attempt is under way', () {
        // The platform the screen opened with: sign-in on, from an answer a
        // refresh then turns off.
        const twitterOn = VerifierPlatform(
          key: 'twitter',
          label: 'Twitter / X',
          supported: true,
          oauth: true,
        );

        test('keeps sign-in on while the browser is open, so its return '
            'can still be approved', () async {
          final verifierAnswer = Completer<VerifierPlatform>();
          when(
            () => repository.platform('twitter'),
          ).thenAnswer((_) => verifierAnswer.future);
          final browser = Completer<Uri?>();
          final cubit = build(twitterOn, launchOAuth: (_) => browser.future);
          addTearDown(cubit.close);

          final loading = cubit.loadPlatform();
          final signIn = cubit.connectWithOAuth();
          await pumpEventQueue();
          expect(cubit.state.status, VerifyConnectStatus.authorizing);

          verifierAnswer.complete(twitterOff);
          await loading;
          expect(cubit.state.platform, equals(twitterOn));

          browser.complete(answer(Uri.parse(startedReturnUrl!)));
          await signIn;
          expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
          expect(cubit.state.platform, equals(twitterOn));
          expect(cubit.state.supportsOAuth, isTrue);
        });

        blocTest<VerifyConnectCubit, VerifyConnectState>(
          'keeps sign-in on while the returned account waits for approval',
          setUp: () => when(
            () => repository.platform('twitter'),
          ).thenAnswer((_) async => twitterOff),
          build: () => build(twitterOn),
          act: (cubit) async {
            await cubit.connectWithOAuth();
            await cubit.loadPlatform();
          },
          skip: 2,
          expect: () => const <VerifyConnectState>[],
          verify: (cubit) {
            expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
            expect(cubit.state.platform, equals(twitterOn));
          },
        );

        test('still takes the answer while a proof post is checked', () async {
          // No sign-in to protect, and a rejected proof comes back to a form
          // that should follow the newest answer.
          final verdict = Completer<VerificationResult>();
          when(
            () => repository.verifyClaim(any()),
          ).thenAnswer((_) => verdict.future);
          when(
            () => repository.platform('twitter'),
          ).thenAnswer((_) async => twitterOff);
          final cubit = build(twitterOn);
          addTearDown(cubit.close);

          cubit.proofChanged('https://x.com/jack/status/1');
          final checking = cubit.submitProof();
          expect(cubit.state.status, VerifyConnectStatus.verifying);
          await cubit.loadPlatform();
          verdict.complete(_result(verified: false, platform: 'twitter'));
          await checking;

          expect(cubit.state.platform, equals(twitterOff));
        });
      });

      // Plain tests rather than blocTest: blocTest counts an error thrown out
      // of act as reported, which is the very thing these rule out.
      group('when the answer cannot be read', () {
        late Completer<VerifierPlatform> verifierAnswer;
        late List<Object> reported;

        setUp(() {
          verifierAnswer = Completer<VerifierPlatform>();
          when(
            () => repository.platform('twitter'),
          ).thenAnswer((_) => verifierAnswer.future);
          reported = [];
        });

        _ErrorRecordingCubit buildRecording() => _ErrorRecordingCubit(
          repository: repository,
          pubkey: _pubkey,
          platform: twitterStandIn,
          oauthReturnUrl: _returnUrl,
          analytics: analytics,
          launchOAuth: (_) async => null,
          confirmationSignIn: false,
          readConfirmationAccess: _AccessReader().call,
          onReported: reported.add,
        );

        for (final error in <Object>[
          const FormatException('not json'),
          TypeError(),
        ]) {
          test('keeps the platform it opened with and reports the '
              '${error.runtimeType}', () async {
            final cubit = buildRecording();
            addTearDown(cubit.close);

            final loading = cubit.loadPlatform();
            verifierAnswer.completeError(error);

            await expectLater(loading, completes);
            expect(cubit.state.platform, equals(twitterStandIn));
            expect(reported, equals([same(error)]));
          });

          test('reports nothing for a ${error.runtimeType} that arrives '
              'after the screen closed', () async {
            final cubit = buildRecording();

            final loading = cubit.loadPlatform();
            await cubit.close();
            verifierAnswer.completeError(error);

            await expectLater(loading, completes);
            expect(reported, isEmpty);
          });
        }
      });
    });

    group('submitProof', () {
      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'shows the reason the verifier gave rather than blaming the npub',
        setUp: () {
          when(() => repository.verifyClaim(any())).thenAnswer(
            (_) async =>
                _result(verified: false, code: 'discord_author_mismatch'),
          );
        },
        build: () => build(_discord),
        act: (cubit) async {
          cubit
            ..identityChanged('alice')
            ..proofChanged('https://discord.com/channels/1/2/3');
          await cubit.submitProof();
        },
        verify: (cubit) {
          expect(
            cubit.state.error,
            VerifyConnectError.discordAuthorMismatch,
          );
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'counts the rejection by reason, carrying nothing that identifies anyone',
        setUp: () {
          when(() => repository.verifyClaim(any())).thenAnswer(
            (_) async =>
                _result(verified: false, code: 'discord_bot_no_access'),
          );
        },
        build: () => build(_discord),
        act: (cubit) async {
          cubit
            ..identityChanged('alice')
            ..proofChanged('https://discord.com/channels/1/2/3');
          await cubit.submitProof();
        },
        verify: (_) {
          verify(
            () => analytics.logEvent(
              name: 'verify_proof_rejected',
              parameters: {
                'platform': 'discord',
                'reason': 'discord_bot_no_access',
              },
            ),
          ).called(1);
        },
      );

      group('when the verifier could not check', () {
        setUp(() {
          when(() => repository.verifyClaim(any())).thenAnswer(
            (_) async =>
                _result(verified: false, code: 'temporarily_unavailable'),
          );
        });

        Future<void> submit(VerifyConnectCubit cubit) async {
          cubit
            ..identityChanged('octocat')
            ..proofChanged('abc');
          await cubit.submitProof();
        }

        // Not a rejection: the proof may be fine, so "try again" is the right
        // next step, not "fix your post".
        blocTest<VerifyConnectCubit, VerifyConnectState>(
          'asks the person to try again',
          build: () => build(_github),
          act: submit,
          verify: (cubit) {
            expect(cubit.state.error, VerifyConnectError.verifierUnreachable);
          },
        );

        blocTest<VerifyConnectCubit, VerifyConnectState>(
          'counts it as its own outcome, not as a rejection',
          build: () => build(_github),
          act: submit,
          verify: (_) {
            verify(
              () => analytics.logEvent(
                name: 'verify_proof_unavailable',
                parameters: {'platform': 'github'},
              ),
            ).called(1);
            verifyNever(
              () => analytics.logEvent(
                name: 'verify_proof_rejected',
                parameters: any(named: 'parameters'),
              ),
            );
          },
        );

        blocTest<VerifyConnectCubit, VerifyConnectState>(
          'logs it as "could not check", not as a rejection',
          setUp: () => LogCaptureService().clearAllLogs(),
          // The capture buffer is process-global and the merged test run
          // shares one isolate, so the line must not outlive this test.
          tearDown: () => LogCaptureService().clearAllLogs(),
          build: () => build(_github),
          act: submit,
          verify: (_) {
            final logged = LogCaptureService()
                .getRecentLogs()
                .map((entry) => entry.message)
                .join('\n');
            expect(logged, contains('Verifier could not check github:octocat'));
            expect(logged, isNot(contains('Verifier rejected')));
          },
        );
      });

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'names an absent code rather than dropping the event',
        setUp: () {
          when(
            () => repository.verifyClaim(any()),
          ).thenAnswer((_) async => _result(verified: false));
        },
        build: () => build(_github),
        act: (cubit) async {
          cubit
            ..identityChanged('octocat')
            ..proofChanged('abc');
          await cubit.submitProof();
        },
        verify: (_) {
          verify(
            () => analytics.logEvent(
              name: 'verify_proof_rejected',
              parameters: {'platform': 'github', 'reason': 'none'},
            ),
          ).called(1);
        },
      );

      group('when analytics cannot record the outcome', () {
        setUp(() {
          when(
            () => analytics.logEvent(
              name: any(named: 'name'),
              parameters: any(named: 'parameters'),
            ),
          ).thenAnswer((_) async => throw StateError('analytics is down'));
        });

        blocTest<VerifyConnectCubit, VerifyConnectState>(
          'still shows the rejection',
          setUp: () {
            when(() => repository.verifyClaim(any())).thenAnswer(
              (_) async =>
                  _result(verified: false, code: 'discord_bot_no_access'),
            );
          },
          build: () => build(_discord),
          act: (cubit) async {
            cubit
              ..identityChanged('alice')
              ..proofChanged('https://discord.com/channels/1/2/3');
            await cubit.submitProof();
          },
          verify: (cubit) {
            expect(cubit.state.error, VerifyConnectError.discordBotNoAccess);
          },
        );

        blocTest<VerifyConnectCubit, VerifyConnectState>(
          'still asks the person to try again when the verifier could not '
          'check',
          setUp: () {
            when(() => repository.verifyClaim(any())).thenAnswer(
              (_) async =>
                  _result(verified: false, code: 'temporarily_unavailable'),
            );
          },
          build: () => build(_github),
          act: (cubit) async {
            cubit
              ..identityChanged('octocat')
              ..proofChanged('abc');
            await cubit.submitProof();
          },
          verify: (cubit) {
            expect(cubit.state.error, VerifyConnectError.verifierUnreachable);
          },
        );

        group('crash reporting', () {
          late CrashReporter originalReporter;
          late _RecordingCrashReporter reporter;

          setUp(() {
            originalReporter = detachedFailureReporter;
            reporter = _RecordingCrashReporter();
            detachedFailureReporter = reporter;
            when(() => repository.verifyClaim(any())).thenAnswer(
              (_) async =>
                  _result(verified: false, code: 'discord_bot_no_access'),
            );
          });

          tearDown(() => detachedFailureReporter = originalReporter);

          Future<void> submit(VerifyConnectCubit cubit) async {
            cubit
              ..identityChanged('alice')
              ..proofChanged('https://discord.com/channels/1/2/3');
            await cubit.submitProof();
            await pumpEventQueue();
          }

          // A StateError is a broken invariant in the analytics code, not an
          // outage, so it has to reach crash reporting rather than only the
          // log (.claude/rules/error_handling.md, "Detached work").
          blocTest<VerifyConnectCubit, VerifyConnectState>(
            'reports a broken invariant',
            build: () => build(_discord),
            act: submit,
            verify: (_) {
              expect(reporter.recordedErrors, hasLength(1));
              expect(
                (reporter.recordedErrors.single as Reportable<Object>).unwrap(),
                isA<StateError>(),
              );
            },
          );

          blocTest<VerifyConnectCubit, VerifyConnectState>(
            'does not report an operational failure',
            setUp: () {
              when(
                () => analytics.logEvent(
                  name: any(named: 'name'),
                  parameters: any(named: 'parameters'),
                ),
              ).thenAnswer((_) async => throw Exception('offline'));
            },
            build: () => build(_discord),
            act: submit,
            verify: (_) {
              expect(reporter.recordedErrors, isEmpty);
            },
          );
        });
      });

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'publishes the claim once the verifier confirms it',
        build: () => build(_github),
        act: (cubit) async {
          cubit
            ..identityChanged('octocat')
            ..proofChanged('https://gist.github.com/octocat/abc');
          await cubit.submitProof();
        },
        verify: (cubit) {
          expect(cubit.state.status, equals(VerifyConnectStatus.linked));
          final claim =
              verify(
                    () => repository.publishClaim(captureAny()),
                  ).captured.single
                  as IdentityClaim;
          expect(claim.platform, equals('github'));
          expect(claim.identity, equals('octocat'));
          // The pasted link is split into the id the verifier looks up.
          expect(claim.proof, equals('abc'));
          // Handed back so the dashboard can render it straight away.
          expect(cubit.state.linkedClaim, equals(claim));
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'publishes the post number the verifier returns, not the pasted link',
        setUp: () {
          when(() => repository.verifyClaim(any())).thenAnswer(
            (_) async => _result(
              verified: true,
              platform: 'tiktok',
              identity: 'alice',
              canonicalProof: '7123456789012345678',
            ),
          );
        },
        build: () => build(_tiktok),
        act: (cubit) async {
          cubit
            ..identityChanged('alice')
            ..proofChanged('https://vm.tiktok.com/ZMabc123/');
          await cubit.submitProof();
        },
        verify: (cubit) {
          // The verifier is asked about the link as pasted.
          final checked =
              verify(
                    () => repository.verifyClaim(captureAny()),
                  ).captured.single
                  as IdentityClaim;
          expect(checked.proof, equals('https://vm.tiktok.com/ZMabc123/'));

          final (claim, replacing) = published();
          // The account is the one sent, so there is no other form to drop.
          expect(replacing, isNull);
          expect(claim.pubkey, equals(_pubkey));
          expect(claim.platform, equals('tiktok'));
          expect(claim.identity, equals('alice'));
          expect(claim.proof, equals('7123456789012345678'));
          expect(cubit.state.linkedClaim, equals(claim));
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'publishes the account the verifier tidied, not the one typed',
        setUp: () {
          when(() => repository.verifyClaim(any())).thenAnswer(
            (_) async => _result(
              verified: true,
              platform: 'mastodon',
              identity: '@alice@mastodon.example',
              canonicalIdentity: 'mastodon.example/@alice',
            ),
          );
        },
        build: () => build(_mastodon),
        act: (cubit) async {
          cubit
            ..identityChanged('@alice@mastodon.example')
            ..proofChanged('110123');
          await cubit.submitProof();
        },
        verify: (cubit) {
          final (claim, replacing) = published();
          // A tag saved earlier under the form typed is replaced too.
          expect(replacing, equals('@alice@mastodon.example'));
          expect(claim.pubkey, equals(_pubkey));
          expect(claim.platform, equals('mastodon'));
          expect(claim.identity, equals('mastodon.example/@alice'));
          expect(claim.proof, equals('110123'));
          expect(cubit.state.identity, equals('mastodon.example/@alice'));
        },
      );

      // Claims that fail the server's text rules are dropped whenever the
      // identity event is read, so publishing one would leave a tag nobody
      // sees.
      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'publishes the pasted proof when the returned one is not valid',
        setUp: () {
          when(() => repository.verifyClaim(any())).thenAnswer(
            (_) async => _result(
              verified: true,
              platform: 'tiktok',
              identity: 'alice',
              canonicalProof: '7123|456',
            ),
          );
        },
        build: () => build(_tiktok),
        act: (cubit) async {
          cubit
            ..identityChanged('alice')
            ..proofChanged('https://vm.tiktok.com/ZMabc123/');
          await cubit.submitProof();
        },
        verify: (cubit) {
          final claim =
              verify(
                    () => repository.publishClaim(captureAny()),
                  ).captured.single
                  as IdentityClaim;
          expect(claim.identity, equals('alice'));
          expect(claim.proof, equals('https://vm.tiktok.com/ZMabc123/'));
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'publishes the typed account when the returned one is not valid',
        setUp: () {
          when(() => repository.verifyClaim(any())).thenAnswer(
            (_) async => _result(
              verified: true,
              platform: 'mastodon',
              identity: '@alice@mastodon.example',
              canonicalIdentity: 'mastodon.example/@al|ice',
            ),
          );
        },
        build: () => build(_mastodon),
        act: (cubit) async {
          cubit
            ..identityChanged('@alice@mastodon.example')
            ..proofChanged('110123');
          await cubit.submitProof();
        },
        verify: (cubit) {
          final claim =
              verify(
                    () => repository.publishClaim(captureAny()),
                  ).captured.single
                  as IdentityClaim;
          expect(claim.identity, equals('@alice@mastodon.example'));
          expect(claim.proof, equals('110123'));
        },
      );

      // The returned values describe one confirmed claim, so a valid account
      // is not mixed with the proof as sent.
      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'publishes the whole claim as sent when one returned value is not valid',
        setUp: () {
          when(() => repository.verifyClaim(any())).thenAnswer(
            (_) async => _result(
              verified: true,
              platform: 'mastodon',
              identity: '@alice@mastodon.example',
              canonicalIdentity: 'mastodon.example/@alice',
              canonicalProof: '110|123',
            ),
          );
        },
        build: () => build(_mastodon),
        act: (cubit) async {
          cubit
            ..identityChanged('@alice@mastodon.example')
            ..proofChanged('110123');
          await cubit.submitProof();
        },
        verify: (cubit) {
          final (claim, replacing) = published();
          // The claim as sent replaces only itself.
          expect(replacing, isNull);
          expect(claim.identity, equals('@alice@mastodon.example'));
          expect(claim.proof, equals('110123'));
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'publishes nothing when the proof does not check out',
        build: () => build(_github),
        setUp: () {
          when(
            () => repository.verifyClaim(any()),
          ).thenAnswer((_) async => _result(verified: false));
        },
        act: (cubit) async {
          cubit
            ..identityChanged('octocat')
            ..proofChanged('https://gist.github.com/octocat/abc');
          await cubit.submitProof();
        },
        verify: (cubit) {
          expect(cubit.state.error, equals(VerifyConnectError.proofRejected));
          expect(cubit.state.status, equals(VerifyConnectStatus.editing));
          verifyNever(() => repository.publishClaim(any()));
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'reports an unreachable verifier separately from a rejection',
        build: () => build(_github),
        setUp: () {
          when(
            () => repository.verifyClaim(any()),
          ).thenThrow(const VerifierNetworkException('offline'));
        },
        act: (cubit) async {
          cubit
            ..identityChanged('octocat')
            ..proofChanged('abc');
          await cubit.submitProof();
        },
        verify: (cubit) {
          expect(
            cubit.state.error,
            equals(VerifyConnectError.verifierUnreachable),
          );
        },
        errors: () => [isA<VerifierNetworkException>()],
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'surfaces a publish that no relay accepted',
        build: () => build(_github),
        setUp: () {
          when(() => repository.publishClaim(any())).thenThrow(
            const IdentityClaimPublishException('no relay confirmed'),
          );
        },
        act: (cubit) async {
          cubit
            ..identityChanged('octocat')
            ..proofChanged('abc');
          await cubit.submitProof();
        },
        verify: (cubit) {
          expect(cubit.state.error, equals(VerifyConnectError.publishFailed));
          expect(cubit.state.status, equals(VerifyConnectStatus.editing));
        },
        errors: () => [isA<IdentityClaimPublishException>()],
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'says a verified link the signer declined was not signed',
        build: () => build(_github),
        setUp: () {
          when(() => repository.publishClaim(any())).thenThrow(
            const IdentityClaimNotSignedException(
              'Could not sign the identity event',
            ),
          );
        },
        act: (cubit) async {
          cubit
            ..identityChanged('octocat')
            ..proofChanged('abc');
          await cubit.submitProof();
        },
        verify: (cubit) {
          expect(cubit.state.error, equals(VerifyConnectError.notSigned));
          expect(cubit.state.status, equals(VerifyConnectStatus.editing));
        },
        // The signer reports its own faults; a decline is the person's
        // choice, so neither is filed again here (#9340).
        errors: () => const [],
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'separates an unreadable link list from a failed publish',
        build: () => build(_github),
        setUp: () {
          when(
            () => repository.publishClaim(any()),
          ).thenThrow(
            const IdentityClaimReadException(
              'a relay went quiet',
              gap: RelaysUnanswered(['wss://silent.example']),
            ),
          );
        },
        act: (cubit) async {
          cubit
            ..identityChanged('octocat')
            ..proofChanged('abc');
          await cubit.submitProof();
        },
        verify: (cubit) {
          expect(cubit.state.error, equals(VerifyConnectError.linksUnreadable));
          expect(
            cubit.state.relayGap,
            equals(const RelaysUnanswered(['wss://silent.example'])),
          );
        },
        errors: () => [isA<IdentityClaimReadException>()],
      );

      test('forgets the last failure once the next check starts', () async {
        when(() => repository.publishClaim(any())).thenThrow(
          const IdentityClaimReadException(
            'a relay went quiet',
            gap: RelaysUnanswered(['wss://silent.example']),
          ),
        );
        final cubit = build(_github)
          ..identityChanged('octocat')
          ..proofChanged('abc');
        addTearDown(cubit.close);
        await cubit.submitProof();
        expect(cubit.state.error, equals(VerifyConnectError.linksUnreadable));
        final verdict = Completer<VerificationResult>();
        when(
          () => repository.verifyClaim(any()),
        ).thenAnswer((_) => verdict.future);

        final submit = cubit.submitProof();

        expect(cubit.state.error, isNull);
        expect(cubit.state.relayGap, isNull);

        verdict.complete(_result(verified: true));
        await submit;
      });

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'does nothing without an account name',
        build: () => build(_github),
        act: (cubit) async {
          cubit.proofChanged('abc');
          await cubit.submitProof();
        },
        verify: (_) {
          verifyNever(() => repository.verifyClaim(any()));
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'sends the id from a pasted post link, not the link',
        build: () => build(_github),
        act: (cubit) async {
          cubit.proofChanged('https://gist.github.com/octocat/abc123');
          await cubit.submitProof();
        },
        verify: (_) {
          final claim =
              verify(() => repository.verifyClaim(captureAny())).captured.single
                  as IdentityClaim;
          expect(claim.identity, equals('octocat'));
          expect(claim.proof, equals('abc123'));
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'says why a private telegram link cannot work, before asking',
        build: () => build(_telegram),
        act: (cubit) async {
          cubit.proofChanged('https://t.me/c/2812345678/42');
          // The button stays live so pressing it is what explains the problem.
          expect(cubit.state.canSubmitProof, isTrue);
          await cubit.submitProof();
        },
        verify: (cubit) {
          expect(
            cubit.state.error,
            equals(VerifyConnectError.telegramNotPublic),
          );
          verifyNever(() => repository.verifyClaim(any()));
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'accepts an empty proof for bluesky, which resolves it itself',
        build: () => build(_bluesky),
        act: (cubit) async {
          cubit.identityChanged('alice.bsky.social');
          await cubit.submitProof();
        },
        verify: (_) {
          verify(() => repository.verifyClaim(any())).called(1);
        },
      );

      test(
        'returns quietly when closed before verification completes',
        () async {
          final verified = Completer<VerificationResult>();
          when(() => repository.verifyClaim(any())).thenAnswer(
            (_) => verified.future,
          );
          final cubit = build(_github)
            ..identityChanged('octocat')
            ..proofChanged('https://gist.github.com/octocat/abc');

          final submit = cubit.submitProof();
          await pumpEventQueue();
          await cubit.close();
          verified.complete(_result(verified: true));

          await submit;
          verifyNever(() => repository.publishClaim(any()));
        },
      );

      test('returns quietly when closed before publishing completes', () async {
        final published = Completer<List<List<String>>>();
        when(() => repository.publishClaim(any())).thenAnswer(
          (_) => published.future,
        );
        final cubit = build(_github)
          ..identityChanged('octocat')
          ..proofChanged('https://gist.github.com/octocat/abc');

        final submit = cubit.submitProof();
        await pumpEventQueue();
        await cubit.close();
        published.complete(const []);

        await submit;
      });
    });

    group('connectWithOAuth', () {
      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'starts with a start check and a sign-in id, then waits for approval naming the account',
        build: () => build(_twitter, random: _ZeroRandom()),
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) {
          expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
          expect(cubit.state.signedInAccount, 'jack');
          expect(
            startedReturnUrl,
            matches(
              RegExp(
                r'^https://divine\.video/app/callback\?signin=[0-9a-f]{32}$',
              ),
            ),
          );
          // The secret from an all-zero source is 'A' x 43. The start sends
          // its hash, never the secret itself.
          expect(startedCheck, SignInSecrets.startCheckFor('A' * 43));
          expect(startedCheck, isNot('A' * 43));
          expect(
            launched,
            equals([Uri.parse('https://provider.example/authorize?state=s')]),
          );
          verifyNever(
            () => repository.signClaim(
              any(),
              confirmBinding: any(named: 'confirmBinding'),
            ),
          );
          verifyNever(() => repository.publishClaim(any()));
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'refuses a return whose sign-in id is not this one, and signs nothing',
        build: () => build(_twitter),
        setUp: () => answer = (returnUrl) => Uri.parse(
          '$_returnUrl?signin=${'0' * 32}&platform=twitter&identity=mallory'
          '&oauth_confirm=${'C' * 43}',
        ),
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) {
          expect(cubit.state.error, VerifyConnectError.oauthFailed);
          expect(cubit.state.status, VerifyConnectStatus.editing);
          expect(cubit.state.signedInAccount, isNull);
          verifyNever(
            () => repository.signClaim(
              any(),
              confirmBinding: any(named: 'confirmBinding'),
            ),
          );
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'refuses a return for another platform',
        build: () => build(_twitter),
        setUp: () => answer = (returnUrl) => returnUrl.replace(
          queryParameters: {
            ...returnUrl.queryParameters,
            'platform': 'youtube',
            'identity': 'jack',
            'oauth_confirm': 'C' * 43,
          },
        ),
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) =>
            expect(cubit.state.error, VerifyConnectError.oauthFailed),
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'refuses a Bluesky return for a handle other than the one typed',
        build: () => build(_bluesky),
        seed: () => const VerifyConnectState(
          platform: _bluesky,
          identity: '@Alice.bsky.social ',
        ),
        setUp: () => answer = (returnUrl) => returnUrl.replace(
          queryParameters: {
            ...returnUrl.queryParameters,
            'platform': 'bluesky',
            'identity': 'mallory.bsky.social',
            'oauth_confirm': 'C' * 43,
          },
        ),
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) =>
            expect(cubit.state.error, VerifyConnectError.oauthFailed),
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'accepts the typed Bluesky handle written with @, spaces or capitals, and starts with it bare',
        build: () => build(_bluesky),
        seed: () => const VerifyConnectState(
          platform: _bluesky,
          identity: '@Alice.bsky.social ',
        ),
        setUp: () => answer = (returnUrl) => returnUrl.replace(
          queryParameters: {
            ...returnUrl.queryParameters,
            'platform': 'bluesky',
            'identity': 'alice.bsky.social',
            'oauth_confirm': 'C' * 43,
          },
        ),
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) {
          expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
          verify(
            () => repository.startSignIn(
              platform: 'bluesky',
              pubkey: _pubkey,
              returnUrl: any(named: 'returnUrl'),
              startCheck: any(named: 'startCheck'),
              handle: 'Alice.bsky.social',
            ),
          ).called(1);
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'asks for the handle before starting bluesky',
        build: () => build(_bluesky),
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) {
          expect(cubit.state.error, equals(VerifyConnectError.handleRequired));
          expect(launched, isEmpty);
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'treats a return without a code as not confirmed, and publishes nothing',
        build: () => build(_twitter),
        setUp: () => answer = (returnUrl) => returnUrl.replace(
          queryParameters: {
            ...returnUrl.queryParameters,
            'platform': 'twitter',
            'identity': 'jack',
            'oauth_verified': 'true',
          },
        ),
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) {
          expect(cubit.state.error, VerifyConnectError.signInNotConfirmed);
          verifyNever(() => repository.publishClaim(any()));
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'treats an empty code as not confirmed',
        build: () => build(_twitter),
        setUp: () => answer = (returnUrl) => returnUrl.replace(
          queryParameters: {
            ...returnUrl.queryParameters,
            'platform': 'twitter',
            'identity': 'jack',
            'oauth_confirm': '',
          },
        ),
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) {
          expect(cubit.state.error, VerifyConnectError.signInNotConfirmed);
          expect(cubit.state.signedInAccount, isNull);
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'refuses a return that names no account',
        build: () => build(_twitter),
        setUp: () => answer = (returnUrl) => returnUrl.replace(
          queryParameters: {
            ...returnUrl.queryParameters,
            'platform': 'twitter',
            'identity': '',
            'oauth_confirm': 'C' * 43,
          },
        ),
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) {
          expect(cubit.state.error, equals(VerifyConnectError.oauthFailed));
          expect(cubit.state.signedInAccount, isNull);
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'treats a refused sign-in as a failure, kept out of Bloc errors',
        build: () => build(_twitter),
        setUp: () => answer = (returnUrl) => returnUrl.replace(
          queryParameters: {
            ...returnUrl.queryParameters,
            'oauth_error': 'cancelled or declined at Twitter',
          },
        ),
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) {
          expect(cubit.state.error, equals(VerifyConnectError.oauthFailed));
          expect(cubit.state.signedInAccount, isNull);
          // The sign-in reached the platform; a decline is not a sign-in that
          // cannot start, so the proof post is not offered for it.
          expect(cubit.state.signInFailedToStart, isFalse);
        },
        // Verifier refusals are expected domain outcomes. They are warning
        // logs, not Bloc errors, so they cannot be misclassified as
        // reportable StateErrors by DivineBlocObserver.
        errors: () => const [],
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'goes back to editing when the person closes the sign-in',
        build: () => build(_twitter),
        setUp: () => answer = (_) => null,
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) {
          expect(cubit.state.status, VerifyConnectStatus.editing);
          expect(cubit.state.error, isNull);
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'goes back to editing when the person cancels at the platform',
        build: () => build(_twitter),
        setUp: () => answer = (returnUrl) => returnUrl.replace(
          queryParameters: {
            ...returnUrl.queryParameters,
            'oauth_error': 'cancelled or declined at Twitter',
            'oauth_error_code': 'cancelled',
          },
        ),
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) {
          expect(cubit.state.status, VerifyConnectStatus.editing);
          expect(cubit.state.error, isNull);
          expect(cubit.state.signedInAccount, isNull);
        },
        errors: () => const [],
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'reads the cancel code only on a return that reports an error',
        build: () => build(_twitter),
        setUp: () => answer = (returnUrl) => returnUrl.replace(
          queryParameters: {
            ...returnUrl.queryParameters,
            'platform': 'twitter',
            'identity': 'jack',
            'oauth_confirm': 'C' * 43,
            'oauth_error_code': 'cancelled',
          },
        ),
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) {
          expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
          expect(cubit.state.signedInAccount, 'jack');
          expect(cubit.state.error, isNull);
        },
      );

      for (final code in [
        'provider_error',
        'failed',
        'update_required',
        'a_code_this_build_does_not_know',
      ]) {
        blocTest<VerifyConnectCubit, VerifyConnectState>(
          'treats the reason code "$code" as a failure',
          build: () => build(_twitter),
          setUp: () => answer = (returnUrl) => returnUrl.replace(
            queryParameters: {
              ...returnUrl.queryParameters,
              'oauth_error': 'could not be completed at Twitter',
              'oauth_error_code': code,
            },
          ),
          act: (cubit) => cubit.connectWithOAuth(),
          verify: (cubit) {
            expect(cubit.state.error, equals(VerifyConnectError.oauthFailed));
            expect(cubit.state.signedInAccount, isNull);
          },
          errors: () => const [],
        );
      }

      test(
        'starting again forgets the account the last sign-in named',
        () async {
          final cubit = build(_twitter);
          await cubit.connectWithOAuth();
          expect(cubit.state.signedInAccount, 'jack');

          answer = (_) => null;
          await cubit.connectWithOAuth();

          expect(cubit.state.status, VerifyConnectStatus.editing);
          expect(cubit.state.signedInAccount, isNull);
          await cubit.close();
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'never opens a browser when sign-in is not set up',
        build: () => build(_twitter),
        setUp: () => when(
          () => repository.startSignIn(
            platform: any(named: 'platform'),
            pubkey: any(named: 'pubkey'),
            returnUrl: any(named: 'returnUrl'),
            startCheck: any(named: 'startCheck'),
            handle: any(named: 'handle'),
          ),
        ).thenAnswer((_) async => null),
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) {
          expect(cubit.state.error, VerifyConnectError.oauthUnavailable);
          expect(launched, isEmpty);
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'treats sign-in as off for the platform once the verifier says so',
        build: () => build(_twitter),
        setUp: () => when(
          () => repository.startSignIn(
            platform: any(named: 'platform'),
            pubkey: any(named: 'pubkey'),
            returnUrl: any(named: 'returnUrl'),
            startCheck: any(named: 'startCheck'),
            handle: any(named: 'handle'),
          ),
        ).thenAnswer((_) async => null),
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) {
          expect(cubit.state.error, VerifyConnectError.oauthUnavailable);
          expect(cubit.state.platform.oauth, isFalse);
          expect(cubit.state.platform.supportsOAuth, isFalse);
          expect(cubit.state.platform.key, _twitter.key);
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'says the verifier is unreachable when the start request cannot get through',
        build: () => build(_twitter),
        setUp: () => when(
          () => repository.startSignIn(
            platform: any(named: 'platform'),
            pubkey: any(named: 'pubkey'),
            returnUrl: any(named: 'returnUrl'),
            startCheck: any(named: 'startCheck'),
            handle: any(named: 'handle'),
          ),
        ).thenThrow(const VerifierNetworkException('down')),
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) {
          expect(cubit.state.error, VerifyConnectError.verifierUnreachable);
          expect(launched, isEmpty);
          // A proof post needs the verifier too, so it is not offered instead.
          expect(cubit.state.signInFailedToStart, isFalse);
        },
        errors: () => [isA<VerifierNetworkException>()],
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'says the verifier is unreachable when the start request times out',
        build: () => build(_twitter),
        setUp: () => when(
          () => repository.startSignIn(
            platform: any(named: 'platform'),
            pubkey: any(named: 'pubkey'),
            returnUrl: any(named: 'returnUrl'),
            startCheck: any(named: 'startCheck'),
            handle: any(named: 'handle'),
          ),
        ).thenThrow(const VerifierTimeoutException('slow')),
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) {
          expect(cubit.state.error, VerifyConnectError.verifierUnreachable);
          expect(launched, isEmpty);
          expect(cubit.state.signInFailedToStart, isFalse);
        },
        errors: () => [isA<VerifierTimeoutException>()],
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'returns to editing when the start request fails',
        build: () => build(_twitter),
        setUp: () => when(
          () => repository.startSignIn(
            platform: any(named: 'platform'),
            pubkey: any(named: 'pubkey'),
            returnUrl: any(named: 'returnUrl'),
            startCheck: any(named: 'startCheck'),
            handle: any(named: 'handle'),
          ),
        ).thenThrow(const VerifierApiException(500, 'returned 500')),
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) {
          expect(cubit.state.error, equals(VerifyConnectError.oauthFailed));
          expect(cubit.state.status, equals(VerifyConnectStatus.editing));
          expect(launched, isEmpty);
          expect(cubit.state.signInFailedToStart, isTrue);
        },
        errors: () => [isA<VerifierApiException>()],
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'does not count a refused Bluesky start as a failed start',
        build: () => build(_bluesky),
        seed: () => const VerifyConnectState(
          platform: _bluesky,
          identity: 'alice.bsky.social',
        ),
        setUp: () => when(
          () => repository.startSignIn(
            platform: any(named: 'platform'),
            pubkey: any(named: 'pubkey'),
            returnUrl: any(named: 'returnUrl'),
            startCheck: any(named: 'startCheck'),
            handle: any(named: 'handle'),
          ),
        ).thenThrow(const VerifierApiException(400, 'unresolvable handle')),
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) {
          expect(cubit.state.error, equals(VerifyConnectError.oauthFailed));
          expect(cubit.state.status, equals(VerifyConnectStatus.editing));
          expect(launched, isEmpty);
          expect(cubit.state.signInFailedToStart, isFalse);
        },
        errors: () => [isA<VerifierApiException>()],
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'counts a refused start that took no handle as a failed start',
        build: () => build(_twitter),
        setUp: () => when(
          () => repository.startSignIn(
            platform: any(named: 'platform'),
            pubkey: any(named: 'pubkey'),
            returnUrl: any(named: 'returnUrl'),
            startCheck: any(named: 'startCheck'),
            handle: any(named: 'handle'),
          ),
        ).thenThrow(const VerifierApiException(400, 'bad return_url')),
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) {
          expect(cubit.state.error, equals(VerifyConnectError.oauthFailed));
          expect(cubit.state.status, equals(VerifyConnectStatus.editing));
          expect(launched, isEmpty);
          expect(cubit.state.signInFailedToStart, isTrue);
        },
        errors: () => [isA<VerifierApiException>()],
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'reports a browser session that threw',
        build: () => build(
          _twitter,
          launchOAuth: (_) async => throw const FormatException('bad callback'),
        ),
        act: (cubit) => cubit.connectWithOAuth(),
        verify: (cubit) {
          expect(cubit.state.error, equals(VerifyConnectError.oauthFailed));
          expect(cubit.state.signInFailedToStart, isTrue);
        },
        errors: () => [isA<FormatException>()],
      );

      test(
        'keeps a failed start on record through a retry that reaches the platform',
        () async {
          var starts = 0;
          when(
            () => repository.startSignIn(
              platform: any(named: 'platform'),
              pubkey: any(named: 'pubkey'),
              returnUrl: any(named: 'returnUrl'),
              startCheck: any(named: 'startCheck'),
              handle: any(named: 'handle'),
            ),
          ).thenAnswer((invocation) async {
            if (starts++ == 0) {
              throw const VerifierApiException(500, 'returned 500');
            }
            startedReturnUrl = invocation.namedArguments[#returnUrl] as String;
            return Uri.parse('https://provider.example/authorize?state=s');
          });
          final browser = Completer<Uri?>();
          final cubit = build(
            _twitter,
            replacingIdentity: 'jack',
            launchOAuth: (_) => browser.future,
          );
          addTearDown(cubit.close);

          await cubit.connectWithOAuth();
          expect(cubit.state.signInFailedToStart, isTrue);

          // Clearing it on the retry would hide the proof post while the
          // browser is open, and bring it back only if this attempt fails too.
          final retry = cubit.connectWithOAuth();
          await pumpEventQueue();
          expect(cubit.state.status, VerifyConnectStatus.authorizing);
          expect(cubit.state.signInFailedToStart, isTrue);

          browser.complete(answer(Uri.parse(startedReturnUrl!)));
          await retry;
          expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
          expect(cubit.state.signInFailedToStart, isTrue);
        },
      );

      test('returns quietly when closed before the browser returns', () async {
        final browser = Completer<Uri?>();
        final cubit = build(
          _twitter,
          launchOAuth: (uri) {
            launched.add(uri);
            return browser.future;
          },
        );

        final connect = cubit.connectWithOAuth();
        await pumpEventQueue();
        await cubit.close();
        browser.complete(answer(Uri.parse(startedReturnUrl!)));

        await connect;
        expect(cubit.state.status, VerifyConnectStatus.authorizing);
      });

      test(
        'logs a refused sign-in by platform and a fixed reason, not the text the return carried',
        () async {
          await LogCaptureService().clearAllLogs();
          final cubit = build(_twitter);
          answer = (returnUrl) => returnUrl.replace(
            queryParameters: {
              ...returnUrl.queryParameters,
              'oauth_error': 'cancelled or declined at Twitter',
            },
          );
          await cubit.connectWithOAuth();
          final logged = LogCaptureService()
              .getRecentLogs()
              .map((entry) => entry.message)
              .join('\n');
          expect(
            logged,
            contains('Verifier sign-in for twitter did not complete: refused'),
          );
          expect(logged, isNot(contains('cancelled or declined')));
          await cubit.close();
        },
      );

      test('never logs the return address or the code', () async {
        // Same capture other cubit tests read (divine_auth_cubit_test.dart).
        await LogCaptureService().clearAllLogs();
        final cubit = build(_twitter);
        answer = (returnUrl) => Uri.parse(
          '$_returnUrl?signin=${'0' * 32}&platform=twitter&identity=x'
          '&oauth_confirm=${'C' * 43}',
        );
        await cubit.connectWithOAuth();
        final logged = LogCaptureService()
            .getRecentLogs()
            .map((entry) => entry.message)
            .join('\n');
        expect(logged, contains('did not match the twitter sign-in'));
        expect(logged, isNot(contains('C' * 43)));
        expect(logged, isNot(contains('signin=')));
        await cubit.close();
      });
    });

    group('approveSignIn', () {
      late SignedIdentityClaim signed;
      const confirmed = SignInConfirmation(
        platform: 'twitter',
        identity: 'jack',
      );
      // The binding for start secret 'A' x 43 (an all-zero source) and code
      // 'C' x 43, worked out with Node's crypto by the shared rule whose test
      // vector signin_confirmation_test.dart pins.
      const zeroSecretBinding = 'F8UKdZkRqEKITNU-P3wPqQDvlfkyRzqqbNJ4htvVaSI';

      When<Future<SignInConfirmation>> whenConfirm() => when(
        () => repository.confirmSignIn(
          code: any(named: 'code'),
          startSecret: any(named: 'startSecret'),
          signed: any(named: 'signed'),
        ),
      );

      void expectConfirmCalls(int times) => verify(
        () => repository.confirmSignIn(
          code: any(named: 'code'),
          startSecret: any(named: 'startSecret'),
          signed: signed,
        ),
      ).called(times);

      setUp(() {
        signed = _MockSignedIdentityClaim();
        when(
          () => repository.signClaim(
            any(),
            confirmBinding: any(named: 'confirmBinding'),
          ),
        ).thenAnswer((_) async => signed);
        whenConfirm().thenAnswer((_) async => confirmed);
        when(
          () => repository.publishSignedClaim(any()),
        ).thenAnswer((_) async => []);
      });

      Future<VerifyConnectCubit> waiting({
        Future<void> Function(Duration)? wait,
        bool confirmationSignIn = false,
      }) async {
        final cubit = build(
          _twitter,
          random: _ZeroRandom(),
          wait: wait,
          confirmationSignIn: confirmationSignIn,
        );
        await cubit.connectWithOAuth();
        expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
        return cubit;
      }

      test(
        'signs with the bound value, confirms, then publishes the same event',
        () async {
          final cubit = await waiting();
          await cubit.approveSignIn();
          final binding = verify(
            () => repository.signClaim(
              captureAny(),
              confirmBinding: captureAny(named: 'confirmBinding'),
            ),
          ).captured;
          expect((binding[0] as IdentityClaim).identity, 'jack');
          expect(
            binding[1],
            SignInSecrets.confirmBindingFor('C' * 43, startedCheck!),
          );
          expect(binding[1], zeroSecretBinding);
          verifyInOrder([
            () => repository.confirmSignIn(
              code: 'C' * 43,
              startSecret: any(named: 'startSecret'),
              signed: signed,
            ),
            () => repository.publishSignedClaim(signed),
          ]);
          expect(cubit.state.status, VerifyConnectStatus.linked);
          expect(cubit.state.linkedClaim?.identity, 'jack');
          // Linked, so no account is left waiting to approve, as on the proof
          // path.
          expect(cubit.state.signedInAccount, isNull);

          // The sign-in is used up, so approving again publishes nothing more.
          await cubit.approveSignIn();
          verifyNever(() => repository.publishSignedClaim(any()));
          await cubit.close();
        },
      );

      test('confirms with the secret whose hash the start sent', () async {
        final cubit = await waiting();
        await cubit.approveSignIn();
        final sent = verify(
          () => repository.confirmSignIn(
            code: any(named: 'code'),
            startSecret: captureAny(named: 'startSecret'),
            signed: any(named: 'signed'),
          ),
        ).captured;
        expect(
          SignInSecrets.startCheckFor(sent.single as String),
          startedCheck,
        );
        expect(sent.single, 'A' * 43);
        await cubit.close();
      });

      test(
        'tries again while the verifier has not seen the sign-in yet, with the same signed event',
        () async {
          var calls = 0;
          whenConfirm().thenAnswer((_) async {
            calls++;
            if (calls < 3) {
              throw SignInConfirmException(404, SignInRefusal.notFound);
            }
            return confirmed;
          });
          final cubit = await waiting();
          await cubit.approveSignIn();
          expectConfirmCalls(3);
          verify(
            () => repository.signClaim(
              any(),
              confirmBinding: any(named: 'confirmBinding'),
            ),
          ).called(1);
          expect(cubit.state.status, VerifyConnectStatus.linked);
          await cubit.close();
        },
      );

      test('stops waiting to try again once closed', () {
        fakeAsync((async) {
          whenConfirm().thenThrow(
            SignInConfirmException(404, SignInRefusal.notFound),
          );
          // No wait passed in, so the cubit's own is the one closed.
          final cubit = VerifyConnectCubit(
            repository: repository,
            pubkey: _pubkey,
            platform: _twitter,
            oauthReturnUrl: _returnUrl,
            analytics: analytics,
            random: _ZeroRandom(),
            launchOAuth: (_) async => answer(Uri.parse(startedReturnUrl!)),
            confirmationSignIn: false,
            readConfirmationAccess: accessReader.call,
          );
          unawaited(cubit.connectWithOAuth());
          async.flushMicrotasks();
          expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);

          var finished = false;
          unawaited(cubit.approveSignIn().then((_) => finished = true));
          async.flushMicrotasks();
          expectConfirmCalls(1);

          unawaited(cubit.close());
          async.flushMicrotasks();

          // Done at once, without the two seconds passing.
          expect(finished, isTrue);
          async.elapse(const Duration(seconds: 10));
          verifyNever(() => repository.publishSignedClaim(any()));
          verifyNever(
            () => repository.confirmSignIn(
              code: any(named: 'code'),
              startSecret: any(named: 'startSecret'),
              signed: any(named: 'signed'),
            ),
          );
        });
      });

      test('waits two seconds between tries', () async {
        final waits = <Duration>[];
        whenConfirm().thenThrow(
          SignInConfirmException(404, SignInRefusal.notFound),
        );
        final cubit = await waiting(wait: (delay) async => waits.add(delay));
        await cubit.approveSignIn();
        expect(waits, List.filled(4, const Duration(seconds: 2)));
        await cubit.close();
      });

      for (final (name, failure) in <(String, Object)>[
        ('a server error', const VerifierApiException(503, 'returned 503')),
        ('a plain 500', const VerifierApiException(500, 'returned 500')),
        ('a network failure', const VerifierNetworkException('lost')),
        ('a timeout', const VerifierTimeoutException('slow')),
      ]) {
        test('tries again after $name, with the same signed event', () async {
          var calls = 0;
          whenConfirm().thenAnswer((_) async {
            calls++;
            if (calls < 3) throw failure;
            return confirmed;
          });
          final cubit = await waiting();
          await cubit.approveSignIn();
          expectConfirmCalls(3);
          expect(cubit.state.status, VerifyConnectStatus.linked);
          await cubit.close();
        });
      }

      test('does not try again after an answer below 500', () async {
        whenConfirm().thenThrow(
          const VerifierApiException(499, 'returned 499'),
        );
        final cubit = await waiting();
        await cubit.approveSignIn();
        expectConfirmCalls(1);
        expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
        expect(cubit.state.error, VerifyConnectError.verifierUnreachable);
        await cubit.close();
      });

      test('stops trying again once about ten seconds have passed', () async {
        var now = DateTime.utc(2026, 10, 14);
        await withClock(Clock(() => now), () async {
          // Each answer takes a second to arrive.
          whenConfirm().thenAnswer((_) async {
            now = now.add(const Duration(seconds: 1));
            throw SignInConfirmException(404, SignInRefusal.notFound);
          });
          final cubit = await waiting(
            wait: (delay) async => now = now.add(delay),
          );
          await cubit.approveSignIn();
          // Tries at 0, 3, 6 and 9 seconds; a fifth would start at 12.
          expectConfirmCalls(4);
          verifyNever(() => repository.publishSignedClaim(any()));
          expect(cubit.state.error, VerifyConnectError.signInNotConfirmed);
          await cubit.close();
        });
      });

      test(
        'a request that times out is not tried again past ten seconds',
        () async {
          var now = DateTime.utc(2026, 10, 14);
          await withClock(Clock(() => now), () async {
            whenConfirm().thenAnswer((_) async {
              now = now.add(const Duration(seconds: 10));
              throw const VerifierTimeoutException('slow');
            });
            final cubit = await waiting(
              wait: (delay) async => now = now.add(delay),
            );
            await cubit.approveSignIn();
            expectConfirmCalls(1);
            expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
            expect(cubit.state.error, VerifyConnectError.verifierUnreachable);
            await cubit.close();
          });
        },
      );

      test(
        'gives up after about ten seconds of not found, without publishing',
        () async {
          whenConfirm().thenThrow(
            SignInConfirmException(404, SignInRefusal.notFound),
          );
          final cubit = await waiting();
          await cubit.approveSignIn();
          expectConfirmCalls(5);
          verifyNever(() => repository.publishSignedClaim(any()));
          expect(cubit.state.error, VerifyConnectError.signInNotConfirmed);
          expect(cubit.state.status, VerifyConnectStatus.editing);
          expect(cubit.state.signedInAccount, isNull);
          await cubit.close();
        },
      );

      test(
        'keeps the approval after about ten seconds of server errors',
        () async {
          whenConfirm().thenThrow(
            const VerifierApiException(503, 'returned 503'),
          );
          final cubit = await waiting();
          await cubit.approveSignIn();
          expectConfirmCalls(5);
          verifyNever(() => repository.publishSignedClaim(any()));
          expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
          expect(cubit.state.error, VerifyConnectError.verifierUnreachable);
          expect(cubit.state.signedInAccount, 'jack');
          await cubit.close();
        },
      );

      test(
        'a final refusal is not retried, nothing is published, and the account is forgotten',
        () async {
          whenConfirm().thenThrow(
            SignInConfirmException(401, SignInRefusal.notYours),
          );
          final cubit = await waiting();
          await cubit.approveSignIn();
          expectConfirmCalls(1);
          verifyNever(() => repository.publishSignedClaim(any()));
          expect(cubit.state.error, VerifyConnectError.signInNotConfirmed);
          expect(cubit.state.status, VerifyConnectStatus.editing);
          expect(cubit.state.signedInAccount, isNull);

          // The refusal ended the sign-in, so approving again does nothing.
          await cubit.approveSignIn();
          verify(
            () => repository.signClaim(
              any(),
              confirmBinding: any(named: 'confirmBinding'),
            ),
          ).called(1);
          verifyNever(
            () => repository.confirmSignIn(
              code: any(named: 'code'),
              startSecret: any(named: 'startSecret'),
              signed: any(named: 'signed'),
            ),
          );
          await cubit.close();
        },
      );

      test(
        'a rate-limited confirmation is not retried and keeps the approval',
        () async {
          whenConfirm().thenThrow(
            SignInConfirmException(429, SignInRefusal.other),
          );
          final cubit = await waiting();
          await cubit.approveSignIn();
          expectConfirmCalls(1);
          verifyNever(() => repository.publishSignedClaim(any()));
          expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
          expect(cubit.state.error, VerifyConnectError.verifierUnreachable);
          await cubit.close();
        },
      );

      test(
        'a success that does not name the account is not retried or published',
        () async {
          whenConfirm().thenThrow(
            const VerifierApiException(200, 'no account named'),
          );
          final cubit = await waiting();
          await cubit.approveSignIn();
          expectConfirmCalls(1);
          verifyNever(() => repository.publishSignedClaim(any()));
          expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
          expect(cubit.state.error, VerifyConnectError.verifierUnreachable);
          await cubit.close();
        },
      );

      for (final (name, confirmation) in <(String, SignInConfirmation)>[
        (
          'another platform',
          const SignInConfirmation(platform: 'youtube', identity: 'jack'),
        ),
        (
          'another account',
          const SignInConfirmation(platform: 'twitter', identity: 'mallory'),
        ),
      ]) {
        test(
          'a success naming $name ends the sign-in without publishing',
          () async {
            await LogCaptureService().clearAllLogs();
            whenConfirm().thenAnswer((_) async => confirmation);
            final cubit = await waiting();
            await cubit.approveSignIn();
            expectConfirmCalls(1);
            verifyNever(() => repository.publishSignedClaim(any()));
            expect(cubit.state.status, VerifyConnectStatus.editing);
            expect(cubit.state.error, VerifyConnectError.signInNotConfirmed);
            expect(cubit.state.signedInAccount, isNull);
            final logged = LogCaptureService()
                .getRecentLogs()
                .map((entry) => entry.message)
                .join('\n');
            expect(
              logged,
              contains('Verifier confirmed another account for the twitter'),
            );
            expect(logged, isNot(contains(confirmation.identity)));

            // A resend gets the same answer, so nothing is left to approve.
            await cubit.approveSignIn();
            verify(
              () => repository.signClaim(
                any(),
                confirmBinding: any(named: 'confirmBinding'),
              ),
            ).called(1);
            verifyNever(
              () => repository.confirmSignIn(
                code: any(named: 'code'),
                startSecret: any(named: 'startSecret'),
                signed: any(named: 'signed'),
              ),
            );
            await cubit.close();
          },
        );
      }

      test('counts a success naming the account in other capitals', () async {
        whenConfirm().thenAnswer(
          (_) async =>
              const SignInConfirmation(platform: 'twitter', identity: 'JACK'),
        );
        final cubit = await waiting();
        await cubit.approveSignIn();
        verify(() => repository.publishSignedClaim(signed)).called(1);
        expect(cubit.state.status, VerifyConnectStatus.linked);
        await cubit.close();
      });

      test(
        'after a lost answer, approving again resends the identical signed event',
        () async {
          var calls = 0;
          whenConfirm().thenAnswer((_) async {
            calls++;
            if (calls <= 5) throw const VerifierNetworkException('lost');
            return confirmed;
          });
          final cubit = await waiting();
          await cubit.approveSignIn();
          expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
          expect(cubit.state.error, VerifyConnectError.verifierUnreachable);
          await cubit.approveSignIn();
          verify(
            () => repository.signClaim(
              any(),
              confirmBinding: any(named: 'confirmBinding'),
            ),
          ).called(1);
          expectConfirmCalls(6);
          expect(cubit.state.status, VerifyConnectStatus.linked);
          await cubit.close();
        },
      );

      test(
        'when publishing fails after confirming, trying again publishes without confirming again',
        () async {
          var publishes = 0;
          when(() => repository.publishSignedClaim(any())).thenAnswer((
            _,
          ) async {
            publishes++;
            if (publishes == 1) {
              throw const IdentityClaimPublishException('no relay');
            }
            return [];
          });
          final cubit = await waiting();
          await cubit.approveSignIn();
          expect(cubit.state.error, VerifyConnectError.publishFailed);
          expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
          await cubit.approveSignIn();
          expectConfirmCalls(1);
          expect(cubit.state.status, VerifyConnectStatus.linked);
          await cubit.close();
        },
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'when the signer declines, says it was not signed and keeps the approval',
        setUp: () =>
            when(
              () => repository.signClaim(
                any(),
                confirmBinding: any(named: 'confirmBinding'),
              ),
            ).thenThrow(
              const IdentityClaimNotSignedException(
                'Could not sign the identity event',
              ),
            ),
        build: () => build(_twitter, random: _ZeroRandom()),
        act: (cubit) async {
          await cubit.connectWithOAuth();
          await cubit.approveSignIn();
        },
        verify: (cubit) {
          expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
          expect(cubit.state.error, VerifyConnectError.notSigned);
          expect(cubit.state.signedInAccount, 'jack');
          verifyNever(
            () => repository.confirmSignIn(
              code: any(named: 'code'),
              startSecret: any(named: 'startSecret'),
              signed: any(named: 'signed'),
            ),
          );
        },
        // The signer reports its own faults; a decline is the person's
        // choice, so neither is filed again here (#9340).
        errors: () => const [],
      );

      test(
        'when the current links cannot be read, the approval stays and says so',
        () async {
          when(
            () => repository.signClaim(
              any(),
              confirmBinding: any(named: 'confirmBinding'),
            ),
          ).thenThrow(
            const IdentityClaimReadException(
              'no relay answered',
              gap: NoRelayAnswered(),
            ),
          );
          final cubit = await waiting();
          await cubit.approveSignIn();
          expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
          expect(cubit.state.error, VerifyConnectError.linksUnreadable);
          expect(cubit.state.relayGap, const NoRelayAnswered());

          cubit.identityChanged('someone');
          expect(cubit.state.relayGap, isNull);
          await cubit.close();
        },
      );

      test(
        'links no proof post while a signed sign-in waits, so approving again cannot drop it',
        () async {
          whenConfirm().thenThrow(const VerifierNetworkException('lost'));
          final cubit = await waiting();
          await cubit.approveSignIn();
          expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
          cubit
            ..identityChanged('jack')
            ..proofChanged('1234567890');
          expect(cubit.state.canSubmitProof, isTrue);
          await cubit.submitProof();
          verifyNever(() => repository.verifyClaim(any()));
          verifyNever(() => repository.publishClaim(any()));
          await cubit.close();
        },
      );

      test(
        'ignores cancel while approving, and finishes the link it started',
        () async {
          final confirming = Completer<SignInConfirmation>();
          whenConfirm().thenAnswer((_) => confirming.future);
          final cubit = await waiting();
          final approving = cubit.approveSignIn();
          await pumpEventQueue();
          cubit.cancelSignIn();
          expect(cubit.state.status, VerifyConnectStatus.publishing);
          expect(cubit.state.signedInAccount, 'jack');
          confirming.complete(confirmed);
          await approving;
          verify(() => repository.publishSignedClaim(signed)).called(1);
          expect(cubit.state.status, VerifyConnectStatus.linked);
          await cubit.close();
        },
      );

      test(
        'ignores a new sign-in while approving, and finishes the link it started',
        () async {
          final confirming = Completer<SignInConfirmation>();
          whenConfirm().thenAnswer((_) => confirming.future);
          final cubit = await waiting();
          final approving = cubit.approveSignIn();
          await pumpEventQueue();
          await cubit.connectWithOAuth();
          confirming.complete(confirmed);
          await approving;
          verify(
            () => repository.startSignIn(
              platform: any(named: 'platform'),
              pubkey: any(named: 'pubkey'),
              returnUrl: any(named: 'returnUrl'),
              startCheck: any(named: 'startCheck'),
              handle: any(named: 'handle'),
            ),
          ).called(1);
          verify(() => repository.publishSignedClaim(signed)).called(1);
          expect(cubit.state.status, VerifyConnectStatus.linked);
          expect(cubit.state.linkedClaim?.identity, 'jack');
          await cubit.close();
        },
      );

      test(
        'a proof link made while a sign-in waits ends the sign-in',
        () async {
          final cubit = await waiting();
          cubit
            ..identityChanged('jack')
            ..proofChanged('1234567890');
          await cubit.submitProof();
          expect(cubit.state.status, VerifyConnectStatus.linked);
          expect(cubit.state.signedInAccount, isNull);
          await cubit.approveSignIn();
          verifyNever(
            () => repository.signClaim(
              any(),
              confirmBinding: any(named: 'confirmBinding'),
            ),
          );
          await cubit.close();
        },
      );

      test('a second tap while approving signs nothing more', () async {
        final signing = Completer<SignedIdentityClaim>();
        when(
          () => repository.signClaim(
            any(),
            confirmBinding: any(named: 'confirmBinding'),
          ),
        ).thenAnswer((_) => signing.future);
        final cubit = await waiting();
        final first = cubit.approveSignIn();
        final second = cubit.approveSignIn();
        signing.complete(signed);
        await Future.wait([first, second]);
        verify(
          () => repository.signClaim(
            any(),
            confirmBinding: any(named: 'confirmBinding'),
          ),
        ).called(1);
        expect(cubit.state.status, VerifyConnectStatus.linked);
        await cubit.close();
      });

      test(
        'a proof post refused while a sign-in waits also ends the sign-in',
        () async {
          when(
            () => repository.verifyClaim(any()),
          ).thenAnswer((_) async => _result(verified: false));
          final cubit = await waiting();
          cubit
            ..identityChanged('jack')
            ..proofChanged('1234567890');
          await cubit.submitProof();
          expect(cubit.state.status, VerifyConnectStatus.editing);
          expect(cubit.state.signedInAccount, isNull);
          await cubit.approveSignIn();
          verifyNever(
            () => repository.signClaim(
              any(),
              confirmBinding: any(named: 'confirmBinding'),
            ),
          );
          await cubit.close();
        },
      );

      test('publishes nothing when closed while signing', () async {
        final signing = Completer<SignedIdentityClaim>();
        when(
          () => repository.signClaim(
            any(),
            confirmBinding: any(named: 'confirmBinding'),
          ),
        ).thenAnswer((_) => signing.future);
        final cubit = await waiting();
        final approving = cubit.approveSignIn();
        await pumpEventQueue();
        await cubit.close();
        signing.complete(signed);
        await approving;
        verifyNever(
          () => repository.confirmSignIn(
            code: any(named: 'code'),
            startSecret: any(named: 'startSecret'),
            signed: any(named: 'signed'),
          ),
        );
        verifyNever(() => repository.publishSignedClaim(any()));
      });

      test('publishes nothing when closed while confirming', () async {
        final confirming = Completer<SignInConfirmation>();
        whenConfirm().thenAnswer((_) => confirming.future);
        final cubit = await waiting();
        final approving = cubit.approveSignIn();
        await pumpEventQueue();
        await cubit.close();
        confirming.complete(confirmed);
        await approving;
        expectConfirmCalls(1);
        verifyNever(() => repository.publishSignedClaim(any()));
      });

      test('stays quiet when closed while publishing', () async {
        final publishing = Completer<List<List<String>>>();
        when(
          () => repository.publishSignedClaim(any()),
        ).thenAnswer((_) => publishing.future);
        final cubit = await waiting();
        final approving = cubit.approveSignIn();
        await pumpEventQueue();
        await cubit.close();
        publishing.complete([]);
        // Emitting after close throws, which would fail this await.
        await expectLater(approving, completes);
        expect(cubit.state.status, VerifyConnectStatus.publishing);
      });

      test(
        'publishes nothing when closed while waiting to try again',
        () async {
          final retry = Completer<void>();
          whenConfirm().thenThrow(
            SignInConfirmException(404, SignInRefusal.notFound),
          );
          final cubit = await waiting(wait: (_) => retry.future);
          final approving = cubit.approveSignIn();
          await pumpEventQueue();
          await cubit.close();
          retry.complete();
          await approving;
          expectConfirmCalls(1);
          verifyNever(() => repository.publishSignedClaim(any()));
        },
      );

      test(
        'logs a refused confirmation by platform and reason, never the code, secret or binding',
        () async {
          await LogCaptureService().clearAllLogs();
          whenConfirm().thenThrow(
            SignInConfirmException(401, SignInRefusal.notYours),
          );
          final cubit = await waiting();
          await cubit.approveSignIn();
          final logged = LogCaptureService()
              .getRecentLogs()
              .map((entry) => entry.message)
              .join('\n');
          expect(logged, contains('twitter sign-in (notYours)'));
          for (final secret in [
            'C' * 43,
            'A' * 43,
            zeroSecretBinding,
            startedCheck!,
          ]) {
            expect(logged, isNot(contains(secret)));
          }
          await cubit.close();
        },
      );

      test(
        'cancelSignIn forgets the sign-in and goes back to editing',
        () async {
          final cubit = await waiting();
          cubit.cancelSignIn();
          expect(cubit.state.status, VerifyConnectStatus.editing);
          expect(cubit.state.signedInAccount, isNull);
          await cubit.approveSignIn();
          verifyNever(
            () => repository.signClaim(
              any(),
              confirmBinding: any(named: 'confirmBinding'),
            ),
          );
          await cubit.close();
        },
      );

      group('when the verifier needs Divine Confirmation', () {
        SignInConfirmException required() =>
            SignInConfirmException(403, SignInRefusal.confirmationRequired);

        test(
          'confirmation_required with the flag on keeps the sign-in [P3]',
          () async {
            whenConfirm().thenThrow(required());
            final cubit = await waiting(confirmationSignIn: true);
            addTearDown(cubit.close);

            await cubit.approveSignIn();

            // Final for this attempt: retrying would get the same answer.
            expectConfirmCalls(1);
            verifyNever(() => repository.publishSignedClaim(any()));
            expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
            expect(cubit.state.signedInAccount, 'jack');
            expect(cubit.state.error, VerifyConnectError.confirmationRequired);
            expect(cubit.state.confirmationRefused, isTrue);
          },
        );

        test(
          'a refusal marks the platform as needing Confirmation when its '
          'list entry did not say so',
          () async {
            whenConfirm().thenThrow(required());
            final cubit = await waiting(confirmationSignIn: true);
            addTearDown(cubit.close);
            expect(cubit.state.platform.signinRequires, isNull);

            await cubit.approveSignIn();

            // So the screen offers Confirmation, not a sign-in the verifier
            // refuses the same way, once this one is cancelled.
            expect(
              cubit.state.platform.signinRequires,
              SigninRequirement.confirmation,
            );
            expect(cubit.state.platform.key, _twitter.key);
            expect(cubit.state.platform.supportsOAuth, isTrue);
          },
        );

        test(
          'confirmation_required with the flag off drops the sign-in [D3a]',
          () async {
            whenConfirm().thenThrow(required());
            final cubit = await waiting();
            addTearDown(cubit.close);

            await cubit.approveSignIn();

            expectConfirmCalls(1);
            expect(cubit.state.status, VerifyConnectStatus.editing);
            expect(cubit.state.signedInAccount, isNull);
            expect(cubit.state.error, VerifyConnectError.confirmationRequired);
            expect(cubit.state.confirmationRefused, isTrue);

            // Dropped, so approving again sends nothing.
            await cubit.approveSignIn();
            verifyNever(
              () => repository.confirmSignIn(
                code: any(named: 'code'),
                startSecret: any(named: 'startSecret'),
                signed: any(named: 'signed'),
              ),
            );
          },
        );

        test(
          'a refusal after access read has is confirmationPending [P3]',
          () async {
            whenConfirm().thenThrow(required());
            final cubit = await waiting(confirmationSignIn: true);
            addTearDown(cubit.close);

            await cubit.approveSignIn();
            expect(cubit.state.error, VerifyConnectError.confirmationRequired);

            // Back from buying: the verifier now says yes, but the gate has
            // not caught up yet.
            accessReader.answer = ConfirmationAccess.has;
            await cubit.refreshConfirmationAccess();
            await cubit.approveSignIn();
            expect(cubit.state.error, VerifyConnectError.confirmationPending);
            expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);

            // Only the first refusal after that answer: another one with no
            // new read is the plain refusal again.
            await cubit.approveSignIn();
            expect(cubit.state.error, VerifyConnectError.confirmationRequired);
          },
        );

        test(
          'confirmation_required with the flag on reads as no access, keeping '
          'the sign-in',
          () async {
            whenConfirm().thenThrow(required());
            accessReader.answer = ConfirmationAccess.has;
            final cubit = await waiting(confirmationSignIn: true);
            addTearDown(cubit.close);
            await cubit.refreshConfirmationAccess();
            final reads = accessReader.reads.length;

            await cubit.approveSignIn();

            // The refusal is the newer answer, and asks the verifier nothing.
            expect(cubit.state.confirmationAccess, ConfirmationAccess.hasNot);
            expect(accessReader.reads, hasLength(reads));
            expect(cubit.state.signedInAccount, 'jack');
            expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);

            // A later re-check that says yes restores the sign-in path.
            accessReader.answer = ConfirmationAccess.has;
            await cubit.refreshConfirmationAccess();
            expect(cubit.state.confirmationAccess, ConfirmationAccess.has);
          },
        );

        test(
          'confirmation_required with the flag off leaves access alone',
          () async {
            whenConfirm().thenThrow(required());
            final cubit = await waiting();
            addTearDown(cubit.close);

            await cubit.approveSignIn();

            expect(cubit.state.confirmationAccess, ConfirmationAccess.unknown);
          },
        );

        test(
          'an access answer asked before the refusal does not undo it',
          () async {
            whenConfirm().thenThrow(required());
            final cubit = await waiting(confirmationSignIn: true);
            addTearDown(cubit.close);
            final held = Completer<ConfirmationAccess>();
            accessReader.respond = ({required refresh}) => held.future;
            final refreshing = cubit.refreshConfirmationAccess();

            await cubit.approveSignIn();
            held.complete(ConfirmationAccess.has);
            await refreshing;

            expect(cubit.state.confirmationAccess, ConfirmationAccess.hasNot);
          },
        );

        test(
          'the no-access a refusal sets is not a read for the pending copy',
          () async {
            whenConfirm().thenThrow(required());
            final cubit = await waiting(confirmationSignIn: true);
            addTearDown(cubit.close);

            await cubit.approveSignIn();
            await cubit.approveSignIn();
            expect(cubit.state.error, VerifyConnectError.confirmationRequired);

            // A has read after the refusal still makes the next refusal the
            // pending copy, once.
            accessReader.answer = ConfirmationAccess.has;
            await cubit.refreshConfirmationAccess();
            await cubit.approveSignIn();
            expect(cubit.state.error, VerifyConnectError.confirmationPending);
            expect(cubit.state.confirmationAccess, ConfirmationAccess.hasNot);
          },
        );

        test(
          'a refusal after access read hasNot stays confirmationRequired',
          () async {
            whenConfirm().thenThrow(required());
            accessReader.answer = ConfirmationAccess.hasNot;
            final cubit = await waiting(confirmationSignIn: true);
            addTearDown(cubit.close);

            await cubit.refreshConfirmationAccess();
            await cubit.approveSignIn();

            expect(cubit.state.error, VerifyConnectError.confirmationRequired);
          },
        );

        test(
          'the kept sign-in confirms on the next approve with no new platform '
          'sign-in',
          () async {
            var calls = 0;
            whenConfirm().thenAnswer((_) async {
              calls++;
              if (calls == 1) throw required();
              return confirmed;
            });
            final cubit = await waiting(confirmationSignIn: true);
            addTearDown(cubit.close);

            await cubit.approveSignIn();
            expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
            await cubit.approveSignIn();

            expect(cubit.state.status, VerifyConnectStatus.linked);
            expect(launched, hasLength(1));
            // The same signed event goes again.
            verify(
              () => repository.signClaim(
                any(),
                confirmBinding: any(named: 'confirmBinding'),
              ),
            ).called(1);
            expectConfirmCalls(2);
            verify(() => repository.publishSignedClaim(signed)).called(1);
          },
        );

        for (final flagOn in [true, false]) {
          test(
            'confirmation_unavailable is retried inside the window, then '
            'keeps the sign-in [D3c] (flag ${flagOn ? 'on' : 'off'})',
            () async {
              final waits = <Duration>[];
              whenConfirm().thenThrow(
                SignInConfirmException(
                  503,
                  SignInRefusal.confirmationUnavailable,
                ),
              );
              final cubit = await waiting(
                wait: (delay) async => waits.add(delay),
                confirmationSignIn: flagOn,
              );
              addTearDown(cubit.close);

              await cubit.approveSignIn();

              expectConfirmCalls(5);
              expect(waits, List.filled(4, const Duration(seconds: 2)));
              verifyNever(() => repository.publishSignedClaim(any()));
              expect(
                cubit.state.error,
                VerifyConnectError.confirmationUnavailable,
              );
              expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
              expect(cubit.state.signedInAccount, 'jack');
              // Not a refusal: the verifier could not say.
              expect(cubit.state.confirmationRefused, isFalse);
            },
          );
        }

        test(
          'links the account once confirmation_unavailable clears on a retry',
          () async {
            var calls = 0;
            whenConfirm().thenAnswer((_) async {
              calls++;
              if (calls < 3) {
                throw SignInConfirmException(
                  503,
                  SignInRefusal.confirmationUnavailable,
                );
              }
              return confirmed;
            });
            final cubit = await waiting(confirmationSignIn: true);
            addTearDown(cubit.close);

            await cubit.approveSignIn();

            expectConfirmCalls(3);
            expect(cubit.state.status, VerifyConnectStatus.linked);
          },
        );

        test('an unknown refusal code still signs in again', () async {
          whenConfirm().thenThrow(
            SignInConfirmException(403, SignInRefusal.other),
          );
          final cubit = await waiting(confirmationSignIn: true);
          addTearDown(cubit.close);

          await cubit.approveSignIn();

          expectConfirmCalls(1);
          expect(cubit.state.error, VerifyConnectError.signInNotConfirmed);
          expect(cubit.state.status, VerifyConnectStatus.editing);
          expect(cubit.state.signedInAccount, isNull);
          expect(cubit.state.confirmationRefused, isFalse);
        });
      });
    });

    group('refreshConfirmationAccess', () {
      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'reads with refresh and emits the new answer',
        setUp: () => accessReader.answer = ConfirmationAccess.has,
        build: () => build(_twitter, confirmationSignIn: true),
        act: (cubit) => cubit.refreshConfirmationAccess(),
        expect: () => [
          isA<VerifyConnectState>().having(
            (s) => s.confirmationAccess,
            'confirmationAccess',
            ConfirmationAccess.has,
          ),
        ],
        verify: (_) => expect(accessReader.reads, equals([true])),
      );

      blocTest<VerifyConnectCubit, VerifyConnectState>(
        'makes no access read with the flag off',
        setUp: () => accessReader.answer = ConfirmationAccess.has,
        build: () => build(_twitter),
        act: (cubit) => cubit.refreshConfirmationAccess(),
        expect: () => const <VerifyConnectState>[],
        verify: (_) => expect(accessReader.reads, isEmpty),
      );

      test('counts a read that throws as unknown, naming no one', () async {
        await LogCaptureService().clearAllLogs();
        final cubit = build(_twitter, confirmationSignIn: true);
        addTearDown(cubit.close);
        // An answer from before, so taking unknown is visible.
        accessReader.answer = ConfirmationAccess.hasNot;
        await cubit.refreshConfirmationAccess();
        expect(cubit.state.confirmationAccess, ConfirmationAccess.hasNot);

        accessReader.respond = ({required refresh}) async =>
            throw StateError('signer for $_pubkey is gone');
        await cubit.refreshConfirmationAccess();

        expect(cubit.state.confirmationAccess, ConfirmationAccess.unknown);
        final logged = LogCaptureService()
            .getRecentLogs()
            .map((entry) => entry.message)
            .join('\n');
        expect(logged, contains('Confirmation access read failed'));
        expect(logged, isNot(contains(_pubkey)));
      });

      test('a read that throws leaves the sign-in flow working', () async {
        accessReader.respond = ({required refresh}) async =>
            throw const FormatException('bad');
        when(() => repository.platform('twitter')).thenAnswer(
          (_) async => const VerifierPlatform(
            key: 'twitter',
            label: 'Twitter / X',
            supported: true,
            oauth: true,
            signinRequires: SigninRequirement.confirmation,
          ),
        );
        final cubit = build(_twitter, confirmationSignIn: true);
        addTearDown(cubit.close);

        await cubit.loadPlatform();
        await cubit.connectWithOAuth();

        expect(cubit.state.platform.supportsOAuth, isTrue);
        expect(cubit.state.status, VerifyConnectStatus.awaitingApproval);
      });

      test('takes the newer of two overlapping refreshes', () async {
        final held = <Completer<ConfirmationAccess>>[];
        accessReader.respond = ({required refresh}) {
          final answer = Completer<ConfirmationAccess>();
          held.add(answer);
          return answer.future;
        };
        final cubit = build(_twitter, confirmationSignIn: true);
        addTearDown(cubit.close);

        final older = cubit.refreshConfirmationAccess();
        final newer = cubit.refreshConfirmationAccess();
        held[1].complete(ConfirmationAccess.has);
        await newer;
        held[0].complete(ConfirmationAccess.hasNot);
        await older;

        expect(cubit.state.confirmationAccess, ConfirmationAccess.has);
      });

      test('ignores an answer that arrives after the screen closed', () async {
        final held = Completer<ConfirmationAccess>();
        accessReader.respond = ({required refresh}) => held.future;
        final cubit = build(_twitter, confirmationSignIn: true);

        final refreshing = cubit.refreshConfirmationAccess();
        await cubit.close();
        held.complete(ConfirmationAccess.has);
        await refreshing;

        expect(cubit.state.confirmationAccess, ConfirmationAccess.unknown);
      });

      group('racing the read loadPlatform makes', () {
        const twitterGated = VerifierPlatform(
          key: 'twitter',
          label: 'Twitter / X',
          supported: true,
          oauth: true,
          signinRequires: SigninRequirement.confirmation,
        );

        // One completer per read, in the order the reads were made.
        late List<Completer<ConfirmationAccess>> held;

        setUp(() {
          held = [];
          accessReader.respond = ({required refresh}) {
            final answer = Completer<ConfirmationAccess>();
            held.add(answer);
            return answer.future;
          };
          when(
            () => repository.platform('twitter'),
          ).thenAnswer((_) async => twitterGated);
        });

        test(
          'drops an answer to a read started before the refresh, even when '
          'it lands last',
          () async {
            final cubit = build(_twitter, confirmationSignIn: true);
            addTearDown(cubit.close);

            final loading = cubit.loadPlatform();
            await pumpEventQueue();
            final refreshing = cubit.refreshConfirmationAccess();
            expect(accessReader.reads, equals([false, true]));

            held[1].complete(ConfirmationAccess.has);
            await refreshing;
            held[0].complete(ConfirmationAccess.hasNot);
            await loading;

            expect(cubit.state.confirmationAccess, ConfirmationAccess.has);
          },
        );

        test(
          'takes the refresh over a remembered answer read after it started',
          () async {
            // The repository answers a plain read from what it remembers at
            // once, while the refresh it overtook is still asking.
            final cubit = build(_twitter, confirmationSignIn: true);
            addTearDown(cubit.close);

            final refreshing = cubit.refreshConfirmationAccess();
            final loading = cubit.loadPlatform();
            await pumpEventQueue();
            expect(accessReader.reads, equals([true, false]));

            held[1].complete(ConfirmationAccess.hasNot);
            await loading;
            expect(cubit.state.confirmationAccess, ConfirmationAccess.hasNot);
            held[0].complete(ConfirmationAccess.has);
            await refreshing;

            expect(cubit.state.confirmationAccess, ConfirmationAccess.has);
          },
        );
      });
    });

    group('needsIdentityInput', () {
      test('stays out of the way when the link carries the account', () {
        final cubit = build(_telegram);
        addTearDown(cubit.close);

        // Nothing pasted yet: the link field is the only thing to fill in.
        expect(cubit.state.needsIdentityInput, isFalse);

        cubit.proofChanged('https://t.me/testdivine/2');
        expect(cubit.state.needsIdentityInput, isFalse);
        expect(cubit.state.normalizedInput.identity, equals('testdivine'));
      });

      test('appears when the pasted text is not a link we can read', () {
        final cubit = build(_telegram);
        addTearDown(cubit.close);

        cubit.proofChanged('some nonsense');

        expect(cubit.state.needsIdentityInput, isTrue);
      });

      test('stays visible after the user starts typing the account', () {
        final cubit = build(_telegram);
        addTearDown(cubit.close);

        cubit
          ..proofChanged('some nonsense')
          ..identityChanged('testdivine');

        expect(cubit.state.needsIdentityInput, isTrue);
        expect(cubit.state.canSubmitProof, isTrue);
      });

      test('always asks where the link cannot carry the account', () {
        for (final platform in [_discord, _youtube, _bluesky]) {
          final cubit = build(platform);
          addTearDown(cubit.close);

          expect(
            cubit.state.needsIdentityInput,
            isTrue,
            reason: '${platform.key} links do not name the account',
          );
        }
      });
    });

    test('trims whitespace off the inputs', () {
      final cubit = build(_github);
      addTearDown(cubit.close);

      cubit
        ..identityChanged('  octocat ')
        ..proofChanged('  abc ');

      expect(cubit.state.identity, equals('octocat'));
      expect(cubit.state.proof, equals('abc'));
    });

    group('signing in again on a linked account', () {
      late SignedIdentityClaim signed;
      // The identity the sign-in returns, which the verifier then confirms.
      late String answeredIdentity;
      // Whether the event's tag for the renewed handle is a sign-in link.
      var replacedTagIsSignIn = true;

      setUp(() {
        answeredIdentity = 'jack';
        replacedTagIsSignIn = true;
        signed = _MockSignedIdentityClaim();
        when(
          () => repository.signClaim(
            any(),
            confirmBinding: any(named: 'confirmBinding'),
            replacingIdentity: any(named: 'replacingIdentity'),
            replaceOnlySignIn: any(named: 'replaceOnlySignIn'),
          ),
        ).thenAnswer((invocation) async {
          // As the repository reports it: a key only when a tag was dropped.
          final replacing =
              invocation.namedArguments[#replacingIdentity] as String?;
          when(() => signed.replacedKey).thenReturn(
            replacing == null || !replacedTagIsSignIn
                ? null
                : 'twitter:$replacing',
          );
          return signed;
        });
        when(
          () => repository.confirmSignIn(
            code: any(named: 'code'),
            startSecret: any(named: 'startSecret'),
            signed: any(named: 'signed'),
          ),
        ).thenAnswer(
          (invocation) async => SignInConfirmation(
            platform: 'twitter',
            identity: answeredIdentity,
          ),
        );
        when(
          () => repository.publishSignedClaim(any()),
        ).thenAnswer((_) async => []);
      });

      Future<String?> replacedOnApprove(String returned) async {
        answeredIdentity = returned;
        answer = (returnUrl) => returnUrl.replace(
          queryParameters: {
            ...returnUrl.queryParameters,
            'platform': 'twitter',
            'identity': returned,
            'oauth_confirm': 'C' * 43,
          },
        );
        final cubit = build(_twitter, replacingIdentity: 'jack');
        addTearDown(cubit.close);
        await cubit.connectWithOAuth();
        await cubit.approveSignIn();
        expect(cubit.state.status, VerifyConnectStatus.linked);
        return verify(
              () => repository.signClaim(
                any(),
                confirmBinding: any(named: 'confirmBinding'),
                replacingIdentity: captureAny(named: 'replacingIdentity'),
                replaceOnlySignIn: true,
              ),
            ).captured.single
            as String?;
      }

      test('knows on its state which handle is being renewed', () {
        final cubit = build(_twitter, replacingIdentity: 'jack');
        addTearDown(cubit.close);

        expect(cubit.state.replacingIdentity, equals('jack'));
        expect(cubit.state.isReplacing, isTrue);
      });

      test('is not renewing anything on a plain connect', () {
        final cubit = build(_twitter);
        addTearDown(cubit.close);

        expect(cubit.state.replacingIdentity, isNull);
        expect(cubit.state.isReplacing, isFalse);
      });

      test('starts with the linked handle filled in', () {
        final cubit = build(_bluesky, replacingIdentity: 'alice.bsky.social');
        addTearDown(cubit.close);

        expect(cubit.state.identity, equals('alice.bsky.social'));
      });

      test('replaces the earlier link when another handle signs in', () async {
        expect(await replacedOnApprove('jack_renamed'), equals('jack'));
      });

      test('replaces nothing extra when the same handle signs in', () async {
        // Signing the same handle already replaces its own tag; naming it as
        // the one replaced too would count the new link as removed.
        expect(await replacedOnApprove('Jack'), isNull);
      });

      test('replaces nothing when opened to add a new link', () async {
        final cubit = build(_twitter);
        addTearDown(cubit.close);
        await cubit.connectWithOAuth();
        await cubit.approveSignIn();

        final replaced = verify(
          () => repository.signClaim(
            any(),
            confirmBinding: any(named: 'confirmBinding'),
            replacingIdentity: captureAny(named: 'replacingIdentity'),
            replaceOnlySignIn: any(named: 'replaceOnlySignIn'),
          ),
        ).captured.single;
        expect(replaced, isNull);
        expect(cubit.state.replacedIdentity, isNull);
      });

      test('hands back the handle it replaced once linked', () async {
        answeredIdentity = 'jack_renamed';
        answer = (returnUrl) => returnUrl.replace(
          queryParameters: {
            ...returnUrl.queryParameters,
            'platform': 'twitter',
            'identity': 'jack_renamed',
            'oauth_confirm': 'C' * 43,
          },
        );
        final cubit = build(_twitter, replacingIdentity: 'jack');
        addTearDown(cubit.close);
        await cubit.connectWithOAuth();
        await cubit.approveSignIn();

        expect(cubit.state.replacedIdentity, equals('jack'));
      });

      test(
        'hands back no replaced handle when that link was a proof post',
        () async {
          // The event's twitter:jack tag is a proof post, so the repository
          // added the new link beside it rather than replacing it.
          replacedTagIsSignIn = false;
          answeredIdentity = 'jack_renamed';
          answer = (returnUrl) => returnUrl.replace(
            queryParameters: {
              ...returnUrl.queryParameters,
              'platform': 'twitter',
              'identity': 'jack_renamed',
              'oauth_confirm': 'C' * 43,
            },
          );
          final cubit = build(_twitter, replacingIdentity: 'jack');
          addTearDown(cubit.close);
          await cubit.connectWithOAuth();
          await cubit.approveSignIn();

          expect(cubit.state.status, VerifyConnectStatus.linked);
          expect(cubit.state.replacedIdentity, isNull);
        },
      );

      test(
        'hands back no replaced handle when linked by a proof post',
        () async {
          // The proof post is for the renewed handle, so its tag takes that
          // link's place under the same key, and the dashboard redraws the
          // same row rather than dropping one.
          final cubit = build(_twitter, replacingIdentity: 'jack');
          addTearDown(cubit.close);
          cubit.proofChanged('https://x.com/jack/status/1');
          await cubit.submitProof();

          expect(cubit.state.status, VerifyConnectStatus.linked);
          expect(cubit.state.replacedIdentity, isNull);
        },
      );

      test(
        'makes a proof post for the renewed handle where sign-in never ran',
        () async {
          // iOS below 17.4 shows only the proof post, and no failed start has
          // locked the handle, so the post itself has to hold to it.
          final cubit = build(_twitter, replacingIdentity: 'jack');
          addTearDown(cubit.close);
          cubit
            ..identityChanged('other')
            ..proofChanged('https://x.com/other/status/1');
          await cubit.submitProof();

          final (claim, replacing) = published();
          expect(claim.identity, equals('jack'));
          expect(replacing, isNull);
        },
      );

      test(
        'keeps the Bluesky handle editable when the verifier refuses it',
        () async {
          // The verifier answers 400 for a handle it cannot resolve, which is
          // how a moved handle shows up: the person fixes it and signs in.
          final startedHandles = <String?>[];
          when(
            () => repository.startSignIn(
              platform: any(named: 'platform'),
              pubkey: any(named: 'pubkey'),
              returnUrl: any(named: 'returnUrl'),
              startCheck: any(named: 'startCheck'),
              handle: any(named: 'handle'),
            ),
          ).thenAnswer((invocation) async {
            startedHandles.add(invocation.namedArguments[#handle] as String?);
            throw const VerifierApiException(400, 'returned 400');
          });
          final cubit = build(_bluesky, replacingIdentity: 'alice.bsky.social');
          addTearDown(cubit.close);
          await cubit.connectWithOAuth();
          expect(cubit.state.error, VerifyConnectError.oauthFailed);
          expect(cubit.state.signInFailedToStart, isFalse);

          cubit.identityChanged('alice.example.com');
          expect(cubit.state.identity, equals('alice.example.com'));
          await cubit.connectWithOAuth();

          expect(
            startedHandles,
            equals(['alice.bsky.social', 'alice.example.com']),
          );
        },
      );

      for (final flagOn in [true, false]) {
        test(
          'a refused renewal brings back the proof post '
          '(flag ${flagOn ? 'on' : 'off'})',
          () async {
            when(
              () => repository.confirmSignIn(
                code: any(named: 'code'),
                startSecret: any(named: 'startSecret'),
                signed: any(named: 'signed'),
              ),
            ).thenThrow(
              SignInConfirmException(403, SignInRefusal.confirmationRequired),
            );
            final cubit = build(
              _bluesky,
              replacingIdentity: 'alice.bsky.social',
              confirmationSignIn: flagOn,
            );
            addTearDown(cubit.close);
            answer = (returnUrl) => returnUrl.replace(
              queryParameters: {
                ...returnUrl.queryParameters,
                'platform': 'bluesky',
                'identity': 'bob.bsky.social',
                'oauth_confirm': 'C' * 43,
              },
            );
            // Signed in under another handle, which would have replaced the
            // renewed link.
            cubit.identityChanged('bob.bsky.social');
            await cubit.connectWithOAuth();
            expect(cubit.state.renewsBySignInOnly, isTrue);
            expect(cubit.state.identityLocked, isFalse);

            await cubit.approveSignIn();

            expect(cubit.state.confirmationRefused, isTrue);
            expect(cubit.state.renewsBySignInOnly, isFalse);
            expect(cubit.state.identityLocked, isTrue);
            // The proof post is for the renewed handle, as after a sign-in
            // that failed to start.
            expect(cubit.state.identity, equals('alice.bsky.social'));
            cubit.identityChanged('carol.bsky.social');
            expect(cubit.state.identity, equals('alice.bsky.social'));
          },
        );
      }

      group('after a sign-in fails to start', () {
        // Every handle the sign-in was started with.
        late List<String?> startedHandles;

        setUp(() {
          startedHandles = [];
          when(
            () => repository.startSignIn(
              platform: any(named: 'platform'),
              pubkey: any(named: 'pubkey'),
              returnUrl: any(named: 'returnUrl'),
              startCheck: any(named: 'startCheck'),
              handle: any(named: 'handle'),
            ),
          ).thenAnswer((invocation) async {
            startedHandles.add(invocation.namedArguments[#handle] as String?);
            throw const VerifierApiException(500, 'returned 500');
          });
        });

        test(
          'makes the proof post for the renewed handle typed before it',
          () async {
            final cubit = build(_twitter, replacingIdentity: 'jack');
            addTearDown(cubit.close);
            cubit.identityChanged('other');
            await cubit.connectWithOAuth();
            expect(cubit.state.signInFailedToStart, isTrue);

            cubit.proofChanged('https://x.com/other/status/1');
            await cubit.submitProof();

            final checked =
                verify(
                      () => repository.verifyClaim(captureAny()),
                    ).captured.single
                    as IdentityClaim;
            expect(checked.identity, equals('jack'));
            final (claim, replacing) = published();
            // Same platform and handle as the renewed link, so the event
            // drops that link's tag for this one: still one link.
            expect(claim.platform, equals('twitter'));
            expect(claim.identity, equals('jack'));
            expect(claim.proof, equals('1'));
            expect(replacing, isNull);
            expect(cubit.state.linkedClaim, equals(claim));
          },
        );

        test(
          'ignores a handle changed once the proof post is offered',
          () async {
            final cubit = build(_twitter, replacingIdentity: 'jack');
            addTearDown(cubit.close);
            await cubit.connectWithOAuth();

            cubit
              ..identityChanged('other')
              ..proofChanged('https://x.com/other/status/1');
            expect(cubit.state.identity, equals('jack'));
            await cubit.submitProof();

            expect(published().$1.identity, equals('jack'));
          },
        );

        test(
          'retries the Bluesky sign-in under the renewed handle it shows',
          () async {
            final cubit = build(
              _bluesky,
              replacingIdentity: 'alice.bsky.social',
            );
            addTearDown(cubit.close);
            cubit.identityChanged('bob.bsky.social');
            await cubit.connectWithOAuth();
            expect(cubit.state.identity, equals('alice.bsky.social'));

            cubit.identityChanged('carol.bsky.social');
            await cubit.connectWithOAuth();

            expect(
              startedHandles,
              equals(['bob.bsky.social', 'alice.bsky.social']),
            );
          },
        );

        test('leaves the handle editable on a plain connect', () async {
          final cubit = build(_bluesky);
          addTearDown(cubit.close);
          cubit.identityChanged('bob.bsky.social');
          await cubit.connectWithOAuth();
          expect(cubit.state.signInFailedToStart, isTrue);

          cubit.identityChanged('carol.bsky.social');

          expect(cubit.state.identity, equals('carol.bsky.social'));
        });
      });
    });
  });
}
