// ABOUTME: Tests for the Google/Apple sign-in buttons: what they offer, what a
// ABOUTME: tap does, and how a failure reaches the person.

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keycast_flutter/keycast_flutter.dart' show SocialProvider;
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/social_sign_in/social_sign_in_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/social_sign_in_providers.dart';
import 'package:openvine/repositories/social_sign_in_repository.dart';
import 'package:openvine/screens/auth/social_mailbox_code_screen.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/widgets/auth/social_sign_in_buttons.dart';

class _MockSocialSignInCubit extends MockCubit<SocialSignInState>
    implements SocialSignInCubit {}

class _MockRepository extends Mock implements SocialSignInRepository {}

class _MockAuthService extends Mock implements AuthService {}

class _MockPendingAuthAttempt extends Mock implements PendingAuthAttempt {}

class _FakeMailboxChallenge extends Fake implements SocialMailboxChallenge {
  @override
  SocialProvider get provider => SocialProvider.google;
}

final AppLocalizations _l10n = lookupAppLocalizations(const Locale('en'));

Widget _app(Widget child) => MaterialApp(
  theme: VineTheme.theme,
  localizationsDelegates: appLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

DivineButton _button(WidgetTester tester, String label) =>
    tester.widget<DivineButton>(find.widgetWithText(DivineButton, label));

void main() {
  group(SocialSignInButtons, () {
    late _MockSocialSignInCubit cubit;

    const bothProviders = SocialSignInState(
      availableProviders: [SocialProvider.apple, SocialProvider.google],
    );

    setUp(() {
      cubit = _MockSocialSignInCubit();
      when(() => cubit.offersHostedSignIn).thenReturn(false);
      when(() => cubit.signIn(any())).thenAnswer((_) async {});
    });

    setUpAll(() => registerFallbackValue(SocialProvider.google));

    Future<void> pumpButtons(
      WidgetTester tester, {
      bool enabled = true,
      bool hosted = false,
    }) => tester.pumpWidget(
      ProviderScope(
        overrides: [
          hostedTikTokAvailableProvider.overrideWith((ref) async => hosted),
        ],
        child: _app(
          BlocProvider<SocialSignInCubit>.value(
            value: cubit,
            child: SocialSignInButtons(enabled: enabled),
          ),
        ),
      ),
    );

    group('renders', () {
      testWidgets('nothing when no provider is offered', (tester) async {
        when(
          () => cubit.state,
        ).thenReturn(const SocialSignInState(availableProviders: []));

        await pumpButtons(tester);

        expect(find.byType(DivineButton), findsNothing);
      });

      testWidgets('opens the hosted chooser when TikTok is offered', (
        tester,
      ) async {
        when(() => cubit.state).thenReturn(
          const SocialSignInState(availableProviders: []),
        );
        when(() => cubit.offersHostedSignIn).thenReturn(true);
        when(cubit.signInHosted).thenAnswer((_) async {});
        await pumpButtons(tester, hosted: true);
        await tester.pumpAndSettle();
        expect(find.byType(DivineButton), findsOneWidget);
        await tester.tap(find.text(_l10n.authHostedOptions));
        verify(cubit.signInHosted).called(1);
        verifyNever(() => cubit.signIn(any()));
      });

      testWidgets('keeps native providers while hosted sign-in is off', (
        tester,
      ) async {
        when(() => cubit.state).thenReturn(bothProviders);
        when(() => cubit.offersHostedSignIn).thenReturn(true);
        await pumpButtons(tester);
        await tester.pumpAndSettle();
        expect(find.byType(DivineButton), findsNWidgets(2));
        expect(find.text(_l10n.authHostedOptions), findsNothing);
      });

      testWidgets('Apple above Google', (tester) async {
        when(() => cubit.state).thenReturn(bothProviders);

        await pumpButtons(tester);

        final apple = tester.getTopLeft(
          find.text(_l10n.authContinueWithApple),
        );
        final google = tester.getTopLeft(
          find.text(_l10n.authContinueWithGoogle),
        );
        expect(apple.dy, lessThan(google.dy));
      });

      testWidgets('a spinner on the running provider and no other taps', (
        tester,
      ) async {
        when(() => cubit.state).thenReturn(
          bothProviders.copyWith(
            status: SocialSignInStatus.inProgress,
            activeProvider: SocialProvider.google,
          ),
        );

        when(() => cubit.offersHostedSignIn).thenReturn(true);
        await pumpButtons(tester, hosted: true);
        await tester.pump();

        expect(_button(tester, _l10n.authHostedOptions).isLoading, isFalse);
        expect(_button(tester, _l10n.authHostedOptions).onPressed, isNull);
        expect(_button(tester, _l10n.authContinueWithGoogle).isLoading, isTrue);
        expect(_button(tester, _l10n.authContinueWithApple).onPressed, isNull);
      });

      testWidgets('only the hosted button spins during hosted sign-in', (
        tester,
      ) async {
        when(() => cubit.state).thenReturn(
          bothProviders.copyWith(status: SocialSignInStatus.inProgress),
        );
        when(() => cubit.offersHostedSignIn).thenReturn(true);
        await pumpButtons(tester, hosted: true);
        await tester.pump();

        expect(_button(tester, _l10n.authHostedOptions).isLoading, isTrue);
        expect(_button(tester, _l10n.authContinueWithApple).isLoading, isFalse);
        expect(
          _button(tester, _l10n.authContinueWithGoogle).isLoading,
          isFalse,
        );
      });

      testWidgets('no taps while another sign-in on the screen runs', (
        tester,
      ) async {
        when(() => cubit.state).thenReturn(bothProviders);

        await pumpButtons(tester, enabled: false);

        expect(_button(tester, _l10n.authContinueWithApple).onPressed, isNull);
        expect(_button(tester, _l10n.authContinueWithGoogle).onPressed, isNull);
      });
    });

    group('interactions', () {
      testWidgets('signs in with the tapped provider', (tester) async {
        when(() => cubit.state).thenReturn(bothProviders);

        await pumpButtons(tester);
        await tester.tap(find.text(_l10n.authContinueWithGoogle));

        verify(() => cubit.signIn(SocialProvider.google)).called(1);
      });
    });
  });

  group(SocialSignInFailureListener, () {
    late _MockSocialSignInCubit cubit;

    const bothProviders = SocialSignInState(
      availableProviders: [SocialProvider.apple, SocialProvider.google],
    );

    setUp(() => cubit = _MockSocialSignInCubit());

    testWidgets('explains a failure in a snackbar while the buttons are '
        'hidden', (tester) async {
      whenListen(
        cubit,
        Stream.value(
          bothProviders.copyWith(
            status: SocialSignInStatus.failed,
            activeProvider: SocialProvider.google,
            failureReason: SocialSignInFailureReason.accountLinkRequired,
          ),
        ),
        initialState: bothProviders,
      );

      await tester.pumpWidget(
        _app(
          BlocProvider<SocialSignInCubit>.value(
            value: cubit,
            child: const SocialSignInFailureListener(child: SizedBox()),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.text(_l10n.authSocialSignInAccountLinkRequired),
        findsOneWidget,
      );
    });
  });

  group(SocialSignInScope, () {
    late _MockRepository repository;

    setUp(() {
      repository = _MockRepository();
      when(() => repository.confirmAvailability()).thenAnswer((_) async {});
    });

    setUpAll(() => registerFallbackValue(SocialProvider.google));

    Future<void> pumpScope(WidgetTester tester, {AuthService? authService}) =>
        tester.pumpWidget(
          ProviderScope(
            overrides: [
              socialSignInRepositoryProvider.overrideWithValue(repository),
              hostedTikTokAvailableProvider.overrideWith((ref) async => false),
              authServiceProvider.overrideWithValue(
                authService ?? _MockAuthService(),
              ),
            ],
            child: _app(const SocialSignInScope(child: SocialSignInButtons())),
          ),
        );

    testWidgets('offers the providers this device supports', (tester) async {
      when(() => repository.isAvailable(any())).thenReturn(true);

      await pumpScope(tester);

      expect(find.text(_l10n.authContinueWithApple), findsOneWidget);
      expect(find.text(_l10n.authContinueWithGoogle), findsOneWidget);
    });

    testWidgets(
      'shows Apple first on iOS and Google first on Android',
      (tester) async {
        when(() => repository.isAvailable(any())).thenReturn(true);

        await pumpScope(tester);

        final appleTop = tester.getTopLeft(
          find.text(_l10n.authContinueWithApple),
        );
        final googleTop = tester.getTopLeft(
          find.text(_l10n.authContinueWithGoogle),
        );
        if (defaultTargetPlatform == TargetPlatform.iOS) {
          expect(appleTop.dy, lessThan(googleTop.dy));
        } else {
          expect(googleTop.dy, lessThan(appleTop.dy));
        }
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );

    testWidgets('adds a provider once the device confirms it', (
      tester,
    ) async {
      var confirmed = false;
      when(
        () => repository.isAvailable(SocialProvider.apple),
      ).thenReturn(true);
      when(
        () => repository.isAvailable(SocialProvider.google),
      ).thenAnswer((_) => confirmed);
      when(() => repository.confirmAvailability()).thenAnswer((_) async {
        confirmed = true;
      });

      await pumpScope(tester);
      await tester.pump();

      expect(find.text(_l10n.authContinueWithApple), findsOneWidget);
      expect(find.text(_l10n.authContinueWithGoogle), findsOneWidget);
    });

    testWidgets('offers nothing on a device that supports neither', (
      tester,
    ) async {
      when(() => repository.isAvailable(any())).thenReturn(false);

      await pumpScope(tester);

      expect(find.byType(DivineButton), findsNothing);
    });

    testWidgets('opens the code step when Keycast emails a code, '
        'and offers the buttons again after the person leaves it', (
      tester,
    ) async {
      final authService = _MockAuthService();
      when(
        authService.capturePendingAuthAttempt,
      ).thenReturn(_MockPendingAuthAttempt());
      when(authService.acceptTerms).thenAnswer((_) async {});
      when(() => repository.isAvailable(any())).thenReturn(true);
      when(
        () => repository.signIn(
          any(),
          ensureCurrent: any(named: 'ensureCurrent'),
        ),
      ).thenThrow(SocialMailboxCodeRequired(_FakeMailboxChallenge()));

      await pumpScope(tester, authService: authService);
      await tester.tap(find.text(_l10n.authContinueWithGoogle));
      await tester.pumpAndSettle();

      expect(find.byType(SocialMailboxCodeScreen), findsOneWidget);

      await tester.tap(find.bySemanticsLabel(_l10n.commonBack));
      await tester.pumpAndSettle();

      expect(find.byType(SocialMailboxCodeScreen), findsNothing);
      expect(
        _button(tester, _l10n.authContinueWithGoogle).onPressed,
        isNotNull,
      );
    });
  });

  group(socialSignInFailureMessage, () {
    test('has copy for every failure', () {
      final messages = {
        for (final reason in SocialSignInFailureReason.values)
          socialSignInFailureMessage(_l10n, reason),
      };

      expect(messages, hasLength(SocialSignInFailureReason.values.length));
      expect(messages, everyElement(isNotEmpty));
    });
  });
}
