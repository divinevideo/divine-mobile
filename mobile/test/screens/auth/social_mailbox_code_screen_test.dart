// ABOUTME: Tests for the Google/Apple sign-in code step: submitting the
// ABOUTME: emailed code, a rejected code, and leaving the step.

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keycast_flutter/keycast_flutter.dart' show SocialProvider;
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/social_sign_in/social_sign_in_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/repositories/social_sign_in_repository.dart';
import 'package:openvine/screens/auth/social_mailbox_code_screen.dart';
import 'package:openvine/services/auth_service.dart';

class _MockSocialSignInCubit extends MockCubit<SocialSignInState>
    implements SocialSignInCubit {}

class _MockPendingAuthAttempt extends Mock implements PendingAuthAttempt {}

class _FakeMailboxChallenge extends Fake implements SocialMailboxChallenge {
  @override
  SocialProvider get provider => SocialProvider.google;
}

final AppLocalizations _l10n = lookupAppLocalizations(const Locale('en'));

void main() {
  group(SocialMailboxCodeScreen, () {
    late _MockSocialSignInCubit cubit;
    final step = SocialMailboxStep(
      challenge: _FakeMailboxChallenge(),
      attempt: _MockPendingAuthAttempt(),
    );

    SocialSignInState codeState({
      SocialSignInStatus status = SocialSignInStatus.awaitingMailboxCode,
      bool rejected = false,
    }) => SocialSignInState(
      availableProviders: const [SocialProvider.google],
      status: status,
      activeProvider: SocialProvider.google,
      mailboxStep: step,
      mailboxCodeRejected: rejected,
    );

    setUp(() {
      cubit = _MockSocialSignInCubit();
      when(() => cubit.submitMailboxCode(any())).thenAnswer((_) async {});
    });

    /// Opens the code step over a placeholder screen, as the scope does.
    Future<void> pumpCodeStep(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: VineTheme.theme,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => SocialMailboxCodeScreen.show(context, cubit),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      // Not pumpAndSettle: the button's spinner never settles while the
      // code is checked.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    group('renders', () {
      testWidgets('the explanation and no error before a code is tried', (
        tester,
      ) async {
        when(() => cubit.state).thenReturn(codeState());

        await pumpCodeStep(tester);

        expect(find.text(_l10n.authSocialMailboxCodeTitle), findsOneWidget);
        expect(find.text(_l10n.authSocialMailboxCodeBody), findsOneWidget);
        expect(find.text(_l10n.authSocialMailboxCodeInvalid), findsNothing);
      });

      testWidgets('an error under the field once Keycast rejected the code', (
        tester,
      ) async {
        when(() => cubit.state).thenReturn(codeState(rejected: true));

        await pumpCodeStep(tester);

        expect(find.text(_l10n.authSocialMailboxCodeInvalid), findsOneWidget);
      });

      testWidgets('a spinner and a locked field while the code is checked', (
        tester,
      ) async {
        when(() => cubit.state).thenReturn(
          codeState(status: SocialSignInStatus.confirmingMailboxCode),
        );

        await pumpCodeStep(tester);

        final button = tester.widget<DivineButton>(find.byType(DivineButton));
        expect(button.isLoading, isTrue);
        expect(
          tester
              .widget<DivineAuthTextField>(find.byType(DivineAuthTextField))
              .enabled,
          isFalse,
        );
      });
    });

    group('interactions', () {
      testWidgets('submits the typed code from the button', (tester) async {
        when(() => cubit.state).thenReturn(codeState());

        await pumpCodeStep(tester);
        await tester.enterText(
          find.byType(DivineAuthTextField),
          '482913',
        );
        await tester.pump();
        await tester.tap(find.text(_l10n.authSocialMailboxCodeSubmit));

        verify(() => cubit.submitMailboxCode('482913')).called(1);
      });

      testWidgets('keeps only the digits of a pasted code', (tester) async {
        when(() => cubit.state).thenReturn(codeState());

        await pumpCodeStep(tester);
        await tester.enterText(
          find.byType(DivineAuthTextField),
          '482 913',
        );
        await tester.pump();
        await tester.tap(find.text(_l10n.authSocialMailboxCodeSubmit));

        verify(() => cubit.submitMailboxCode('482913')).called(1);
      });

      testWidgets('cannot submit before all six digits are in', (
        tester,
      ) async {
        when(() => cubit.state).thenReturn(codeState());

        await pumpCodeStep(tester);
        await tester.enterText(
          find.byType(DivineAuthTextField),
          '48291',
        );
        await tester.pump();

        expect(
          tester.widget<DivineButton>(find.byType(DivineButton)).onPressed,
          isNull,
        );
        await tester.tap(find.text(_l10n.authSocialMailboxCodeSubmit));
        verifyNever(() => cubit.submitMailboxCode(any()));
      });

      for (final pasted in ['4829130', '48a2913']) {
        testWidgets('does not rewrite a mangled paste "$pasted" into a code', (
          tester,
        ) async {
          when(() => cubit.state).thenReturn(codeState());

          await pumpCodeStep(tester);
          await tester.enterText(find.byType(DivineAuthTextField), pasted);
          await tester.pump();

          expect(find.text(pasted), findsOneWidget);
          expect(
            tester.widget<DivineButton>(find.byType(DivineButton)).onPressed,
            isNull,
          );
          await tester.testTextInput.receiveAction(TextInputAction.done);
          verifyNever(() => cubit.submitMailboxCode(any()));
        });
      }

      testWidgets('ignores the keyboard action before all six digits are in', (
        tester,
      ) async {
        when(() => cubit.state).thenReturn(codeState());

        await pumpCodeStep(tester);
        await tester.enterText(find.byType(DivineAuthTextField), '48291');
        await tester.testTextInput.receiveAction(TextInputAction.done);

        verifyNever(() => cubit.submitMailboxCode(any()));
      });

      testWidgets('submits the typed code from the keyboard', (tester) async {
        when(() => cubit.state).thenReturn(codeState());

        await pumpCodeStep(tester);
        await tester.enterText(
          find.byType(DivineAuthTextField),
          '482913',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);

        verify(() => cubit.submitMailboxCode('482913')).called(1);
      });

      testWidgets('drops the paused sign-in when the person goes back', (
        tester,
      ) async {
        when(() => cubit.state).thenReturn(codeState());

        await pumpCodeStep(tester);
        await tester.tap(find.bySemanticsLabel(_l10n.commonBack));
        await tester.pumpAndSettle();

        expect(find.byType(SocialMailboxCodeScreen), findsNothing);
        verify(() => cubit.cancelMailboxCode()).called(1);
      });
      testWidgets('stays open when the person goes back while the code is '
          'checked', (tester) async {
        when(() => cubit.state).thenReturn(
          codeState(status: SocialSignInStatus.confirmingMailboxCode),
        );

        await pumpCodeStep(tester);
        await tester.tap(find.bySemanticsLabel(_l10n.commonBack));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(find.byType(SocialMailboxCodeScreen), findsOneWidget);
        verifyNever(() => cubit.cancelMailboxCode());
      });
    });

    group('accessibility', () {
      testWidgets('announces a rejected code', (tester) async {
        whenListen(
          cubit,
          Stream.value(codeState(rejected: true)),
          initialState: codeState(),
        );

        await pumpCodeStep(tester);

        expect(
          tester.takeAnnouncements().map((a) => a.message),
          contains(_l10n.authSocialMailboxCodeInvalid),
        );
      });
    });

    group('navigation', () {
      testWidgets('closes itself once the sign-in leaves the code step', (
        tester,
      ) async {
        whenListen(
          cubit,
          Stream.value(
            const SocialSignInState(
              availableProviders: [SocialProvider.google],
              status: SocialSignInStatus.failed,
              activeProvider: SocialProvider.google,
              failureReason: SocialSignInFailureReason.rateLimited,
            ),
          ),
          initialState: codeState(),
        );

        await pumpCodeStep(tester);

        expect(find.byType(SocialMailboxCodeScreen), findsNothing);
        expect(find.text('open'), findsOneWidget);
      });
    });
  });
}
