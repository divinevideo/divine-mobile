// ABOUTME: Widget tests for the account-deletion recovery Cubit view.
// ABOUTME: Pins localized copy and valid actions for every recovery state.

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/account_deletion_recovery/account_deletion_recovery_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/account_deletion_attempt.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/account_deletion_recovery_screen.dart';

class _MockRecoveryCubit extends MockCubit<AccountDeletionRecoveryState>
    implements AccountDeletionRecoveryCubit {}

const _recoverable = AccountDeletionAttempt(
  id: 'attempt-id',
  status: AccountDeletionAttemptStatus.recoverable,
  username: 'alice',
  usernameExpiresAt: 1787450400,
);

const _completed = AccountDeletionAttempt(
  id: 'attempt-id',
  status: AccountDeletionAttemptStatus.completed,
);

Widget _app(
  AccountDeletionRecoveryCubit cubit, {
  Stream<AccountDeletionRecoveryState>? states,
  ThemeData? theme,
  TextScaler textScaler = TextScaler.noScaling,
}) {
  if (states != null) whenListen(cubit, states);
  final router = GoRouter(
    initialLocation: AccountDeletionRecoveryScreen.path,
    routes: [
      GoRoute(
        path: AccountDeletionRecoveryScreen.path,
        builder: (_, _) => BlocProvider.value(
          value: cubit,
          child: const AccountDeletionRecoveryView(),
        ),
      ),
      GoRoute(
        path: '/home/0',
        builder: (_, _) => const Scaffold(body: Text('Home')),
      ),
      GoRoute(
        path: '/welcome',
        builder: (_, _) => const Scaffold(body: Text('Welcome')),
      ),
      GoRoute(
        path: RoutePaths.supportCenter,
        builder: (_, _) => const Scaffold(body: Text('Support center')),
      ),
    ],
  );
  return MaterialApp.router(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: textScaler),
      child: child!,
    ),
    theme: theme,
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    routerConfig: router,
  );
}

void main() {
  late _MockRecoveryCubit cubit;

  setUp(() {
    cubit = _MockRecoveryCubit();
    when(cubit.cancel).thenAnswer((_) async {});
    when(cubit.retry).thenAnswer((_) async {});
    when(cubit.signOut).thenAnswer((_) async {});
    when(cubit.switchAccount).thenAnswer((_) async => true);
    when(cubit.completeLocalCleanup).thenAnswer((_) async {});
    when(cubit.acknowledgeCompletion).thenAnswer((_) async {});
    when(() => cubit.contentDeletionUnverified).thenReturn(false);
  });

  group('renders and navigation', () {
    testWidgets('recoverable username offers only restore', (tester) async {
      when(() => cubit.state).thenReturn(
        const AccountDeletionRecoveryState(
          status: AccountDeletionRecoveryStatus.restorable,
          attempt: _recoverable,
        ),
      );
      await tester.pumpWidget(_app(cubit));

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.accountDeletionRecoveryTitle), findsOneWidget);
      expect(find.textContaining('reserved for you until'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(DivineButton, l10n.accountDeletionRestoreUsername),
      );

      verify(cubit.cancel).called(1);
      expect(
        find.widgetWithText(DivineButton, l10n.accountDeletionCancelAttempt),
        findsNothing,
      );
    });

    for (final (mode, theme, colors) in [
      ('light', VineTheme.lightTheme, VineTheme.lightColors),
      ('dark', VineTheme.theme, VineTheme.darkColors),
    ]) {
      testWidgets('account glyph uses $mode primary text', (tester) async {
        when(() => cubit.state).thenReturn(
          const AccountDeletionRecoveryState(
            status: AccountDeletionRecoveryStatus.restorable,
            attempt: _recoverable,
          ),
        );
        await tester.pumpWidget(_app(cubit, theme: theme));

        final glyph = tester.widget<DivineIcon>(
          find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon &&
                widget.icon == DivineIconName.userCircle,
          ),
        );
        expect(glyph.color, equals(colors.primaryText));
      });
    }

    testWidgets('preparing attempt without username offers cancellation', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const AccountDeletionRecoveryState(
          status: AccountDeletionRecoveryStatus.restorable,
          attempt: AccountDeletionAttempt(
            id: 'attempt-id',
            status: AccountDeletionAttemptStatus.preparing,
          ),
        ),
      );
      await tester.pumpWidget(_app(cubit));

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.accountDeletionCancelAttemptBody), findsOneWidget);
      expect(
        find.widgetWithText(DivineButton, l10n.accountDeletionCancelAttempt),
        findsOneWidget,
      );
    });

    testWidgets('cancelling attempt has no conflicting restore action', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const AccountDeletionRecoveryState(
          status: AccountDeletionRecoveryStatus.cancelInFlight,
          attempt: AccountDeletionAttempt(
            id: 'attempt-id',
            status: AccountDeletionAttemptStatus.preparing,
            operation: AccountDeletionAttemptOperation.cancelling,
            username: 'alice',
          ),
        ),
      );
      await tester.pumpWidget(_app(cubit));

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.accountDeletionCancellingBody), findsOneWidget);
      expect(
        find.widgetWithText(DivineButton, l10n.accountDeletionRestoreUsername),
        findsNothing,
      );
    });

    testWidgets('paused processing keeps support and account switch actions', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const AccountDeletionRecoveryState(
          status: AccountDeletionRecoveryStatus.processing,
          attempt: AccountDeletionAttempt(
            id: 'attempt-id',
            status: AccountDeletionAttemptStatus.processing,
          ),
          pollingPaused: true,
        ),
      );
      await tester.pumpWidget(_app(cubit));

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.accountDeletionOverdueBody), findsOneWidget);
      expect(
        find.widgetWithText(DivineButton, l10n.supportContactSupport),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(DivineButton, l10n.authUseAnotherAccount),
        findsOneWidget,
      );
    });

    testWidgets('paused submission confirmation offers recovery actions', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const AccountDeletionRecoveryState(
          status: AccountDeletionRecoveryStatus.confirmingSubmission,
          attempt: _recoverable,
          pollingPaused: true,
        ),
      );
      await tester.pumpWidget(_app(cubit));

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.accountDeletionOverdueBody), findsOneWidget);
      expect(
        find.widgetWithText(DivineButton, l10n.supportContactSupport),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(DivineButton, l10n.authUseAnotherAccount),
        findsOneWidget,
      );
    });

    const pausedStates = {
      'processing': AccountDeletionRecoveryState(
        status: AccountDeletionRecoveryStatus.processing,
        attempt: AccountDeletionAttempt(
          id: 'attempt-id',
          status: AccountDeletionAttemptStatus.processing,
        ),
        pollingPaused: true,
      ),
      'submission confirmation': AccountDeletionRecoveryState(
        status: AccountDeletionRecoveryStatus.confirmingSubmission,
        attempt: _recoverable,
        pollingPaused: true,
      ),
    };

    for (final MapEntry(key: name, value: state) in pausedStates.entries) {
      testWidgets('paused $name opens support from Contact Support', (
        tester,
      ) async {
        when(() => cubit.state).thenReturn(state);
        await tester.pumpWidget(_app(cubit));

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(
          find.widgetWithText(DivineButton, l10n.supportContactSupport),
        );
        await tester.pumpAndSettle();

        expect(find.text('Support center'), findsOneWidget);
      });

      testWidgets('paused $name switches account from Use another account', (
        tester,
      ) async {
        when(() => cubit.state).thenReturn(state);
        await tester.pumpWidget(_app(cubit));

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(
          find.widgetWithText(DivineButton, l10n.authUseAnotherAccount),
        );
        await tester.pumpAndSettle();

        verify(cubit.switchAccount).called(1);
        expect(find.text('Welcome'), findsOneWidget);
      });
    }

    testWidgets('processing remains non-cancellable', (tester) async {
      when(() => cubit.state).thenReturn(
        const AccountDeletionRecoveryState(
          status: AccountDeletionRecoveryStatus.processing,
          attempt: AccountDeletionAttempt(
            id: 'attempt-id',
            status: AccountDeletionAttemptStatus.processing,
          ),
        ),
      );
      await tester.pumpWidget(_app(cubit));

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.accountDeletionProcessingBody), findsOneWidget);
      expect(
        find.widgetWithText(DivineButton, l10n.accountDeletionRestoreUsername),
        findsNothing,
      );
      expect(
        find.widgetWithText(DivineButton, l10n.supportContactSupport),
        findsNothing,
      );
      await tester.tap(
        find.widgetWithText(DivineButton, l10n.authUseAnotherAccount),
      );
      await tester.pumpAndSettle();

      verify(cubit.switchAccount).called(1);
      expect(find.text('Welcome'), findsOneWidget);
    });

    testWidgets('cleanup failures distinguish keychain from local data', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const AccountDeletionRecoveryState(
          status: AccountDeletionRecoveryStatus.cleanupFailed,
          attempt: AccountDeletionAttempt(
            id: 'attempt-id',
            status: AccountDeletionAttemptStatus.completed,
          ),
          failure: AccountDeletionRecoveryFailure.keychainCleanup,
        ),
      );
      await tester.pumpWidget(_app(cubit));

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.deleteAccountKeyDeletionWarning), findsOneWidget);
      expect(
        find.text(l10n.deleteAccountLocalDataDeletionFailed),
        findsNothing,
      );
    });

    testWidgets('a deleted account that is still signed in is told so and '
        'offered retry and support', (tester) async {
      when(() => cubit.state).thenReturn(
        const AccountDeletionRecoveryState(
          status: AccountDeletionRecoveryStatus.cleanupFailed,
          attempt: _completed,
          failure: AccountDeletionRecoveryFailure.signOut,
        ),
      );
      await tester.pumpWidget(_app(cubit));

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(
        find.text(l10n.accountDeletionCompletedStillSignedIn),
        findsOneWidget,
      );
      expect(
        find.text(l10n.deleteAccountLocalDataDeletionFailed),
        findsNothing,
      );
      await tester.tap(find.widgetWithText(DivineButton, l10n.commonRetry));
      verify(cubit.completeLocalCleanup).called(1);
      await tester.tap(
        find.widgetWithText(DivineButton, l10n.supportContactSupport),
      );
      await tester.pumpAndSettle();
      expect(find.text('Support center'), findsOneWidget);
    });

    testWidgets('data left behind after a sign-out says the account is signed '
        'out', (tester) async {
      when(() => cubit.state).thenReturn(
        const AccountDeletionRecoveryState(
          status: AccountDeletionRecoveryStatus.cleanupFailed,
          attempt: _completed,
          failure: AccountDeletionRecoveryFailure.localDataCleanup,
        ),
      );
      await tester.pumpWidget(_app(cubit));

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(
        find.text(l10n.deleteAccountLocalDataDeletionFailed),
        findsOneWidget,
      );
      expect(
        find.text(l10n.accountDeletionCompletedStillSignedIn),
        findsNothing,
      );
    });

    testWidgets('terminal failure offers support and sign out', (tester) async {
      when(() => cubit.state).thenReturn(
        const AccountDeletionRecoveryState(
          status: AccountDeletionRecoveryStatus.terminalFailure,
          attempt: AccountDeletionAttempt(
            id: 'attempt-id',
            status: AccountDeletionAttemptStatus.terminalFailure,
            failureMessage: 'Server English must not be shown.',
          ),
        ),
      );
      await tester.pumpWidget(_app(cubit));

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.textContaining('Server English'), findsNothing);
      await tester.tap(
        find.widgetWithText(DivineButton, l10n.accountDeletionSignOut),
      );
      verify(cubit.signOut).called(1);
    });

    testWidgets('Keycast terminal failure explains deletion is incomplete', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const AccountDeletionRecoveryState(
          status: AccountDeletionRecoveryStatus.terminalFailure,
          attempt: AccountDeletionAttempt(
            id: 'attempt-id',
            status: AccountDeletionAttemptStatus.terminalFailure,
            failureCode: 'keycast_deletion_failed',
          ),
        ),
      );
      await tester.pumpWidget(_app(cubit));

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.deleteAccountServerDeletionFailed), findsOneWidget);
      expect(find.text(l10n.accountDeletionTerminalFailureBody), findsNothing);
    });

    testWidgets('fail-closed load error keeps retry and sign out reachable', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const AccountDeletionRecoveryState(
          status: AccountDeletionRecoveryStatus.loadFailed,
          failure: AccountDeletionRecoveryFailure.statusLookup,
        ),
      );
      await tester.pumpWidget(_app(cubit));

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(
        find.text(l10n.minorAccountReviewCheckingStatusTitle),
        findsOneWidget,
      );
      expect(
        find.textContaining(RegExp('delet', caseSensitive: false)),
        findsNothing,
      );
      expect(find.text(l10n.authUnexpectedError), findsOneWidget);
      expect(
        find.widgetWithText(DivineButton, l10n.commonRetry),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(DivineButton, l10n.accountDeletionSignOut),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(DivineButton, l10n.commonRetry));
      verify(cubit.retry).called(1);
      await tester.tap(
        find.widgetWithText(DivineButton, l10n.accountDeletionSignOut),
      );
      verify(cubit.signOut).called(1);
    });

    testWidgets('signer failure asks the user to sign in again', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const AccountDeletionRecoveryState(
          status: AccountDeletionRecoveryStatus.loadFailed,
          failure: AccountDeletionRecoveryFailure.signerUnavailable,
        ),
      );
      await tester.pumpWidget(_app(cubit));

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.authSessionExpired), findsOneWidget);
      expect(find.text(l10n.authUnexpectedError), findsNothing);
      expect(
        find.widgetWithText(DivineButton, l10n.commonRetry),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(DivineButton, l10n.accountDeletionSignOut),
        findsOneWidget,
      );
    });

    testWidgets(
      'sign-out failure offers one sign-out retry with generic copy',
      (tester) async {
        when(() => cubit.state).thenReturn(
          const AccountDeletionRecoveryState(
            status: AccountDeletionRecoveryStatus.signOutFailed,
          ),
        );
        when(cubit.retrySignOut).thenAnswer((_) async {});
        await tester.pumpWidget(_app(cubit));

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.authUnexpectedError), findsOneWidget);
        expect(
          find.widgetWithText(DivineButton, l10n.accountDeletionSignOut),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(DivineButton, l10n.commonRetry),
          findsNothing,
        );
        await tester.tap(
          find.widgetWithText(DivineButton, l10n.accountDeletionSignOut),
        );
        verify(cubit.retrySignOut).called(1);
      },
    );

    testWidgets('accepted deletion explains incomplete sign-out and retries', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const AccountDeletionRecoveryState(
          status: AccountDeletionRecoveryStatus.signOutFailed,
          attempt: AccountDeletionAttempt(
            id: 'accepted',
            status: AccountDeletionAttemptStatus.processing,
          ),
          failure: AccountDeletionRecoveryFailure.signOut,
        ),
      );
      when(cubit.retrySignOut).thenAnswer((_) async {});
      await tester.pumpWidget(_app(cubit));
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(
        find.text(l10n.accountDeletionProcessingSignOutFailed),
        findsOneWidget,
      );
      await tester.tap(
        find.widgetWithText(DivineButton, l10n.accountDeletionSignOut),
      );
      verify(cubit.retrySignOut).called(1);
      verifyNever(cubit.cancel);
      await tester.tap(
        find.widgetWithText(DivineButton, l10n.supportContactSupport),
      );
      await tester.pumpAndSettle();
      expect(find.text('Support center'), findsOneWidget);
      expect(cubit.state.attempt?.id, 'accepted');
      verifyNever(cubit.cancel);
    });

    testWidgets('incomplete sign-out support stays reachable at 2x text', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      when(() => cubit.state).thenReturn(
        const AccountDeletionRecoveryState(
          status: AccountDeletionRecoveryStatus.signOutFailed,
          attempt: AccountDeletionAttempt(
            id: 'accepted',
            status: AccountDeletionAttemptStatus.processing,
          ),
          failure: AccountDeletionRecoveryFailure.signOut,
        ),
      );
      await tester.pumpWidget(
        _app(cubit, textScaler: const TextScaler.linear(2)),
      );
      expect(tester.takeException(), isNull);
      final l10n = lookupAppLocalizations(const Locale('en'));
      final support = find.widgetWithText(
        DivineButton,
        l10n.supportContactSupport,
      );
      await tester.scrollUntilVisible(support, 100);
      await tester.pumpAndSettle();
      await tester.tap(support);
      await tester.pumpAndSettle();
      expect(find.text('Support center'), findsOneWidget);
      expect(cubit.state.attempt?.id, 'accepted');
      verifyNever(cubit.cancel);
    });

    testWidgets('fail-closed loading keeps sign out reachable', (tester) async {
      when(() => cubit.state).thenReturn(
        const AccountDeletionRecoveryState(
          status: AccountDeletionRecoveryStatus.loading,
        ),
      );
      await tester.pumpWidget(_app(cubit));

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(
        find.text(l10n.minorAccountReviewCheckingStatusTitle),
        findsOneWidget,
      );
      expect(
        find.textContaining(RegExp('delet', caseSensitive: false)),
        findsNothing,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(
        find.widgetWithText(DivineButton, l10n.accountDeletionSignOut),
      );
      verify(cubit.signOut).called(1);
    });

    testWidgets('resolved state returns to the feed', (tester) async {
      const initial = AccountDeletionRecoveryState(
        status: AccountDeletionRecoveryStatus.restorable,
        attempt: _recoverable,
      );
      const resolved = AccountDeletionRecoveryState(
        status: AccountDeletionRecoveryStatus.resolved,
      );
      when(() => cubit.state).thenReturn(initial);
      await tester.pumpWidget(_app(cubit, states: Stream.value(resolved)));
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('completed deletion remains visible until acknowledged', (
      tester,
    ) async {
      const processing = AccountDeletionAttempt(
        id: 'attempt-id',
        status: AccountDeletionAttemptStatus.processing,
      );
      const initial = AccountDeletionRecoveryState(
        status: AccountDeletionRecoveryStatus.processing,
        attempt: processing,
      );
      when(() => cubit.state).thenReturn(initial);
      await tester.pumpWidget(
        _app(
          cubit,
          states: Stream.value(
            const AccountDeletionRecoveryState(
              status: AccountDeletionRecoveryStatus.completed,
              attempt: processing,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.deleteAccountSuccess), findsOneWidget);
      expect(find.text('Home'), findsNothing);
      await tester.tap(
        find.widgetWithText(DivineButton, l10n.commonClose),
      );
      verify(cubit.acknowledgeCompletion).called(1);
    });

    testWidgets('an unverified content sweep never claims full deletion', (
      tester,
    ) async {
      const processing = AccountDeletionAttempt(
        id: 'attempt-id',
        status: AccountDeletionAttemptStatus.processing,
      );
      when(() => cubit.contentDeletionUnverified).thenReturn(true);
      when(() => cubit.state).thenReturn(
        const AccountDeletionRecoveryState(
          status: AccountDeletionRecoveryStatus.completed,
          attempt: processing,
        ),
      );
      await tester.pumpWidget(_app(cubit));

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(
        find.text(l10n.deleteAccountSuccessContentUnverified),
        findsOneWidget,
      );
      expect(find.text(l10n.deleteAccountSuccess), findsNothing);
    });
  });
}
