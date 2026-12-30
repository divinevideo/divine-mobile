import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/support_contact/support_contact_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/minor_account_review_status.dart';
import 'package:openvine/models/protected_minor_status.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/router/providers/providers.dart';
import 'package:openvine/screens/inbox/conversation/conversation_page.dart';
import 'package:openvine/screens/minor_account_review_screen.dart';
import 'package:openvine/screens/minor_account_review_under13_screen.dart';
import 'package:openvine/screens/minor_account_review_under13_support_screen.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/bug_report_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:riverpod/misc.dart' show Override;
import 'package:unified_logger/unified_logger.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../helpers/go_router.dart';
import '../helpers/scroll.dart';
import '../helpers/url_launcher_test_double.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockMinorReviewAuthService extends Mock implements AuthService {}

typedef _NextStepCase = ({
  String description,
  SuspectedAgeBand ageBand,
  MinorReviewResolutionType resolution,
  String expectedPath,
});

void main() {
  group('MinorAccountReviewScreen incomplete logout feedback', () {
    late _MockMinorReviewAuthService authService;

    setUp(() {
      authService = _MockMinorReviewAuthService();
    });

    Future<AppLocalizations> pumpLogoutReview(
      WidgetTester tester, {
      Widget home = const MinorAccountReviewScreen(),
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ..._diagnosticOverrides(authService),
            currentMinorAccountReviewStatusProvider.overrideWith((ref) async {
              return const MinorAccountReviewStatus(
                restrictionStatus:
                    AccountRestrictionStatus.restrictedMinorReview,
                currentCase: MinorReviewCase(
                  id: 'logout-review-case',
                  state: MinorReviewCaseState.submittedForReview,
                  suspectedAgeBand: SuspectedAgeBand.age13To15,
                  allowedResolution:
                      MinorReviewResolutionType.parentVideoOrEmail,
                  instructions: MinorReviewInstructions(
                    title: 'Account review required',
                    body: 'We need parental consent information.',
                  ),
                  supportEmail: 'support@divine.video',
                ),
              );
            }),
          ],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: VineTheme.theme,
            home: home,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(
        tester.element(find.byType(MinorAccountReviewScreen)),
      );
      await scrollUntilTappable(
        tester,
        find.text(l10n.minorAccountReviewLogOut),
        200,
        scrollable: find.byType(Scrollable),
      );
      return l10n;
    }

    testWidgets('reports refusal and allows another logout attempt', (
      tester,
    ) async {
      when(() => authService.signOut()).thenAnswer(
        (_) async => throw const UserDataCleanupException('cleanup incomplete'),
      );
      final l10n = await pumpLogoutReview(tester);
      await tester.tap(find.text(l10n.minorAccountReviewLogOut));
      await tester.pumpAndSettle();

      expect(find.text(l10n.authAccountCleanupFailed), findsOneWidget);
      expect(find.byType(MinorAccountReviewScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      verify(() => authService.signOut()).called(1);

      // The floating error still covers the button after its entrance animation.
      // Let its actual display duration finish before attempting the retry.
      final snackbar = tester.widget<SnackBar>(find.byType(SnackBar));
      await tester.pump(snackbar.duration);
      await tester.pumpAndSettle();
      expect(find.text(l10n.authAccountCleanupFailed), findsNothing);
      expect(
        find.text(l10n.minorAccountReviewLogOut).hitTestable(),
        findsOneWidget,
      );

      when(() => authService.signOut()).thenAnswer((_) async {});
      await tester.tap(find.text(l10n.minorAccountReviewLogOut));
      await tester.pumpAndSettle();

      verify(() => authService.signOut()).called(1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a healthy logout leaves navigation to the auth router', (
      tester,
    ) async {
      when(() => authService.signOut()).thenAnswer((_) async {});
      final l10n = await pumpLogoutReview(tester);
      await tester.tap(find.text(l10n.minorAccountReviewLogOut));
      await tester.pumpAndSettle();

      verify(() => authService.signOut()).called(1);
      expect(find.text(l10n.authAccountCleanupFailed), findsNothing);
      expect(find.byType(MinorAccountReviewScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('reports refusal after the review screen tears down', (
      tester,
    ) async {
      final screen = ValueNotifier<Widget>(const MinorAccountReviewScreen());
      addTearDown(screen.dispose);
      final signOut = Completer<void>();
      when(() => authService.signOut()).thenAnswer((_) => signOut.future);
      final l10n = await pumpLogoutReview(
        tester,
        home: ValueListenableBuilder<Widget>(
          valueListenable: screen,
          builder: (_, child, _) => child,
        ),
      );
      await tester.tap(find.text(l10n.minorAccountReviewLogOut));
      await tester.pumpAndSettle();
      screen.value = const Scaffold(body: Text('Welcome host'));
      await tester.pumpAndSettle();
      signOut.completeError(
        const UserDataCleanupException('cleanup incomplete'),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MinorAccountReviewScreen), findsNothing);
      expect(find.text('Welcome host'), findsOneWidget);
      expect(find.text(l10n.authAccountCleanupFailed), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('MinorAccountReviewScreen', () {
    testWidgets('shows the welcome-entry family guidance copy', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MinorAccountReviewScreen(
            entryPoint: MinorAccountReviewEntryPoint.welcome,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Family guide'), findsOneWidget);
      expect(find.text("Not 16 yet? That's OK."), findsOneWidget);
      final l10n = AppLocalizations.of(
        tester.element(find.byType(MinorAccountReviewScreen)),
      );
      final welcomeBody = tester.widget<Text>(
        find.text(l10n.minorAccountReviewFamilyGuideBody),
      );
      expect(welcomeBody.style?.color, VineTheme.whiteText);
      // The family guide explains the 16+ rule; it no longer asks for an age.
      expect(find.byType(DivineButton, skipOffstage: false), findsNWidgets(2));
      await tester.scrollUntilVisible(
        find.text('More for families'),
        200,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();
      expect(find.text('More for families'), findsOneWidget);
      expect(
        find.text("Read Divine's kids policy", skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.text('Get family guides and tips', skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.text(
          'If you are 16 or older and got sent here by mistake, contact Divine support so a real person can review it.',
        ),
        findsNothing,
      );
    });

    testWidgets('welcome-entry back button pops to the previous screen', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const MinorAccountReviewScreen(
                          entryPoint: MinorAccountReviewEntryPoint.welcome,
                        ),
                      ),
                    );
                  },
                  child: const Text('Open family guide'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open family guide'));
      await tester.pumpAndSettle();

      expect(find.text('Family guide'), findsOneWidget);

      // Not tester.pageBack(): it looks for a framework `BackButton` tooltip
      // or a `CupertinoNavigationBarBackButton`, and since #8916 neither type
      // is what DiVineAppBar builds.
      await tester.tap(
        find.bySemanticsIdentifier(DiVineAppBarLeading.backButtonSemanticId),
      );
      await tester.pumpAndSettle();

      expect(find.text('Open family guide'), findsOneWidget);
      expect(find.text('Family guide'), findsNothing);
    });

    testWidgets('shows the condensed public under-13 copy', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ProviderScope(child: MinorAccountReviewUnder13Screen()),
        ),
      );

      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(
        tester.element(find.byType(MinorAccountReviewUnder13Screen)),
      );

      expect(
        find.text(l10n.minorAccountReviewUnder13PublicTitle),
        findsOneWidget,
      );
      expect(find.text(l10n.minorAccountReviewUnder13WhyTitle), findsOneWidget);
      expect(
        find.text(l10n.minorAccountReviewUnder13PublicBody),
        findsOneWidget,
      );
      expect(
        find.text(l10n.minorAccountReviewUnder13FamilyTitle),
        findsOneWidget,
      );
      expect(
        find.text(l10n.minorAccountReviewUnder13FamilyBody),
        findsOneWidget,
      );
      // Three boxes total: why / family / come-back-at-13.
      await tester.scrollUntilVisible(
        find.text(l10n.minorAccountReviewUnder13ComeBackTitle),
        200,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(l10n.minorAccountReviewUnder13ComeBackTitle),
        findsOneWidget,
      );
      expect(
        find.text(l10n.minorAccountReviewUnder13ComeBackBody),
        findsOneWidget,
      );
      expect(
        l10n.minorAccountReviewUnder13ComeBackBody,
        'Depending on the rules where you live, you may be able to come back '
        'and apply for your own account. In that case, if you’re between '
        '13 and 15, you’ll need consent from a parent or guardian.',
      );
      // The honesty / legal cards from the original four-card layout
      // stay removed.
      expect(
        find.text("Why we won't tell you to just click back"),
        findsNothing,
      );
      expect(find.text('Why the answer is still no'), findsNothing);
      // No Close button — the user exits via the app bar back arrow or
      // by closing the app themselves (iOS has no sanctioned quit API).
      expect(find.text(l10n.commonClose), findsNothing);
    });

    testWidgets('sends a 13-15 case to support, not to parent consent', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ..._diagnosticOverrides(),
            currentMinorAccountReviewStatusProvider.overrideWith((ref) async {
              return const MinorAccountReviewStatus(
                restrictionStatus:
                    AccountRestrictionStatus.restrictedMinorReview,
                currentCase: MinorReviewCase(
                  id: 'case-teen',
                  state: MinorReviewCaseState.restrictedPendingUserResponse,
                  suspectedAgeBand: SuspectedAgeBand.age13To15,
                  allowedResolution:
                      MinorReviewResolutionType.parentVideoOrEmail,
                  instructions: MinorReviewInstructions(
                    title: 'Account review required',
                    body: 'We need parental consent information.',
                  ),
                  supportEmail: 'support@divine.video',
                ),
              );
            }),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MinorAccountReviewScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Account review required'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Next step'),
        200,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();
      expect(find.text('Next step'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Open review page'),
        200,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();
      expect(find.text('Open review page'), findsOneWidget);
      final l10n = AppLocalizations.of(
        tester.element(find.byType(MinorAccountReviewScreen)),
      );
      expect(
        find.text(
          l10n.minorAccountReviewSupportReviewBody,
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      expect(
        find.text(l10n.supportContactSupport, skipOffstage: false),
        findsOneWidget,
      );
      // The support appeal is the only way on: no next-step button above it
      // leads anywhere else.
      expect(_primaryButtonLabels(tester), [l10n.supportContactSupport]);
    });

    testWidgets('shows a case waiting on the team as restricted, not closed', (
      tester,
    ) async {
      final goRouter = _pushStubbedGoRouter();
      await _pumpReview(
        tester,
        goRouter: goRouter,
        reviewCase: _reviewCase(
          ageBand: SuspectedAgeBand.age13To15,
          resolution: MinorReviewResolutionType.supportReviewOnly,
          state: MinorReviewCaseState.needsFollowUp,
        ),
      );
      final l10n = AppLocalizations.of(
        tester.element(find.byType(MinorAccountReviewScreen)),
      );

      await tester.scrollUntilVisible(
        find.text(l10n.minorAccountReviewFollowUpTitle),
        200,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.minorAccountReviewFollowUpTitle), findsOneWidget);
      expect(find.text(l10n.minorAccountReviewFollowUpBody), findsOneWidget);
      expect(
        find.text(l10n.minorAccountReviewNextStepTitle, skipOffstage: false),
        findsNothing,
      );
      expect(
        find.text(
          l10n.minorAccountReviewContentReviewBody,
          skipOffstage: false,
        ),
        findsOneWidget,
      );

      // The next step is the team's, but support stays reachable.
      await tester.scrollUntilVisible(
        find.text(l10n.supportContactSupport),
        200,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();
      expect(_primaryButtonLabels(tester), [l10n.supportContactSupport]);
    });

    testWidgets('renders the server-provided response clock states', (
      tester,
    ) async {
      final cases = <MinorReviewResponseClock, MinorReviewResponseDeadline>{
        MinorReviewResponseClock.running: MinorReviewResponseDeadline(
          clock: MinorReviewResponseClock.running,
          serverNow: DateTime.utc(2026, 8, 26, 14, 30),
          deadlineAt: DateTime.utc(2026, 9, 10, 14, 30),
        ),
        MinorReviewResponseClock.paused: MinorReviewResponseDeadline(
          clock: MinorReviewResponseClock.paused,
          pausedAt: DateTime.utc(2026, 8, 26, 14, 30),
          remainingDaysWhenPaused: 7.5,
        ),
        MinorReviewResponseClock.expired: MinorReviewResponseDeadline(
          clock: MinorReviewResponseClock.expired,
          serverNow: DateTime.utc(2026, 9, 11, 14, 30),
          deadlineAt: DateTime.utc(2026, 9, 10, 14, 30),
        ),
        MinorReviewResponseClock.notApplicable:
            const MinorReviewResponseDeadline(
              clock: MinorReviewResponseClock.notApplicable,
            ),
        MinorReviewResponseClock.unavailable:
            const MinorReviewResponseDeadline.unavailable(),
      };

      for (final entry in cases.entries) {
        await _pumpRestrictedReview(tester, entry.value);

        switch (entry.key) {
          case MinorReviewResponseClock.running:
            expect(find.text('Time to respond'), findsOneWidget);
            expect(
              find.textContaining('15 days left to respond'),
              findsOneWidget,
            );
          case MinorReviewResponseClock.paused:
            expect(find.text('Response clock paused'), findsOneWidget);
            expect(find.textContaining('About 7 days'), findsOneWidget);
          case MinorReviewResponseClock.expired:
            expect(find.text('Response deadline passed'), findsOneWidget);
            expect(find.textContaining('left to respond'), findsNothing);
          case MinorReviewResponseClock.notApplicable:
            expect(find.textContaining('left to respond'), findsNothing);
            expect(find.textContaining('Response clock'), findsNothing);
          case MinorReviewResponseClock.unavailable:
            expect(find.text('Deadline unavailable'), findsOneWidget);
            expect(find.textContaining('left to respond'), findsNothing);
        }
      }
    });

    testWidgets(
      'shows review in progress without primary CTA after submission',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ..._diagnosticOverrides(),
              currentMinorAccountReviewStatusProvider.overrideWith((ref) async {
                return const MinorAccountReviewStatus(
                  restrictionStatus:
                      AccountRestrictionStatus.restrictedMinorReview,
                  currentCase: MinorReviewCase(
                    id: 'case-reviewing',
                    state: MinorReviewCaseState.submittedForReview,
                    suspectedAgeBand: SuspectedAgeBand.age13To15,
                    allowedResolution:
                        MinorReviewResolutionType.parentVideoOrEmail,
                    instructions: MinorReviewInstructions(
                      title: 'Submission received',
                      body: 'We are reviewing this case.',
                    ),
                    supportEmail: 'support@divine.video',
                  ),
                );
              }),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: MinorAccountReviewScreen(),
            ),
          ),
        );

        await tester.pumpAndSettle();

        final l10n = AppLocalizations.of(
          tester.element(find.byType(MinorAccountReviewScreen)),
        );

        await tester.scrollUntilVisible(
          find.text('Review in progress'),
          200,
          scrollable: find.byType(Scrollable),
        );
        await tester.pumpAndSettle();
        expect(find.text('Review in progress'), findsOneWidget);
        expect(find.text('Continue', skipOffstage: false), findsNothing);
        expect(
          find.text('Parent Support Instructions', skipOffstage: false),
          findsNothing,
        );
        await tester.scrollUntilVisible(
          find.text(l10n.supportContactSupport),
          200,
          scrollable: find.byType(Scrollable),
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.supportContactSupport), findsOneWidget);
      },
    );

    testWidgets('family guide says so when no app can open a page', (
      tester,
    ) async {
      final originalPlatform = UrlLauncherPlatform.instance;
      addTearDown(() => UrlLauncherPlatform.instance = originalPlatform);
      UrlLauncherPlatform.instance = UrlLauncherTestDouble(
        launchError: PlatformException(code: 'ACTIVITY_NOT_FOUND'),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: _diagnosticOverrides(),
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MinorAccountReviewScreen(
              entryPoint: MinorAccountReviewEntryPoint.welcome,
            ),
          ),
        ),
      );
      final l10n = lookupAppLocalizations(const Locale('en'));

      final cta = find.text(l10n.minorAccountReviewKidsPolicyCta);
      await scrollUntilTappable(tester, cta, 200);
      await tester.tap(cta);
      await tester.pump();

      expect(
        find.text(l10n.supportCouldNotOpenPage('divine.video/kids')),
        findsOneWidget,
      );
    });

    // #8157: restricted minors must not be offered account portability from
    // the hard-gate screen, regardless of their suspected age band.
    testWidgets('does not offer account portability to a restricted minor', (
      tester,
    ) async {
      final originalPlatform = UrlLauncherPlatform.instance;
      final launcher = UrlLauncherTestDouble();
      UrlLauncherPlatform.instance = launcher;
      addTearDown(() => UrlLauncherPlatform.instance = originalPlatform);

      for (final ageBand in [
        SuspectedAgeBand.under13,
        SuspectedAgeBand.age13To15,
      ]) {
        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey(ageBand),
            overrides: [
              ..._diagnosticOverrides(),
              currentMinorAccountReviewStatusProvider.overrideWith((ref) async {
                return MinorAccountReviewStatus(
                  restrictionStatus:
                      AccountRestrictionStatus.restrictedMinorReview,
                  currentCase: MinorReviewCase(
                    id: 'case-reviewing',
                    state: MinorReviewCaseState.submittedForReview,
                    suspectedAgeBand: ageBand,
                    allowedResolution:
                        MinorReviewResolutionType.parentVideoOrEmail,
                    instructions: const MinorReviewInstructions(
                      title: 'Submission received',
                      body: 'We are reviewing this case.',
                    ),
                    supportEmail: 'support@divine.video',
                  ),
                );
              }),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: MinorAccountReviewScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = AppLocalizations.of(
          tester.element(find.byType(MinorAccountReviewScreen)),
        );

        await tester.scrollUntilVisible(
          find.text(l10n.minorAccountReviewLogOut),
          200,
          scrollable: find.byType(Scrollable),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('You can take your account with you', skipOffstage: false),
          findsNothing,
        );
        expect(
          find.text('Move your account', skipOffstage: false),
          findsNothing,
        );
        expect(launcher.launched, isEmpty);
      }
    });

    testWidgets("explains what happens to a restricted minor's videos", (
      tester,
    ) async {
      for (final ageBand in [
        SuspectedAgeBand.under13,
        SuspectedAgeBand.age13To15,
      ]) {
        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey(ageBand),
            overrides: [
              ..._diagnosticOverrides(),
              currentMinorAccountReviewStatusProvider.overrideWith((ref) async {
                return MinorAccountReviewStatus(
                  restrictionStatus:
                      AccountRestrictionStatus.restrictedMinorReview,
                  currentCase: MinorReviewCase(
                    id: 'case-content-disclosure',
                    state: MinorReviewCaseState.submittedForReview,
                    suspectedAgeBand: ageBand,
                    allowedResolution:
                        MinorReviewResolutionType.parentVideoOrEmail,
                    instructions: const MinorReviewInstructions(
                      title: 'Submission received',
                      body: 'We are reviewing this case.',
                    ),
                    supportEmail: 'support@divine.video',
                  ),
                );
              }),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: MinorAccountReviewScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = AppLocalizations.of(
          tester.element(find.byType(MinorAccountReviewScreen)),
        );

        await tester.scrollUntilVisible(
          find.text(l10n.minorAccountReviewContentTitle),
          200,
          scrollable: find.byType(Scrollable),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.minorAccountReviewContentTitle), findsOneWidget);
        // Only under-13 cases still close at the deadline; the others wait
        // for a moderator, so their copy must not promise a closure.
        expect(
          find.text(
            ageBand == SuspectedAgeBand.under13
                ? l10n.minorAccountReviewContentBody
                : l10n.minorAccountReviewContentReviewBody,
          ),
          findsOneWidget,
        );
      }
    });

    testWidgets('explains reconsideration through support for both age bands', (
      tester,
    ) async {
      for (final ageBand in [
        SuspectedAgeBand.under13,
        SuspectedAgeBand.age13To15,
      ]) {
        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey(ageBand),
            overrides: [
              ..._diagnosticOverrides(),
              currentMinorAccountReviewStatusProvider.overrideWith((ref) async {
                return MinorAccountReviewStatus(
                  restrictionStatus:
                      AccountRestrictionStatus.restrictedMinorReview,
                  currentCase: MinorReviewCase(
                    id: 'case-appeal-copy',
                    state: MinorReviewCaseState.submittedForReview,
                    suspectedAgeBand: ageBand,
                    allowedResolution:
                        MinorReviewResolutionType.parentVideoOrEmail,
                    instructions: const MinorReviewInstructions(
                      title: 'Submission received',
                      body: 'We are reviewing this case.',
                    ),
                    supportEmail: 'support@divine.video',
                  ),
                );
              }),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: MinorAccountReviewScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = AppLocalizations.of(
          tester.element(find.byType(MinorAccountReviewScreen)),
        );
        // #8248: outside the under-13 path the card reads the same heading and
        // body as the account status screen. The under-13 body stays its own:
        // it speaks to a parent and routes to the parent-support email screen.
        final expectedBody = ageBand == SuspectedAgeBand.under13
            ? l10n.minorAccountReviewAppealUnder13Body
            : l10n.accountAppealBody;
        final otherBody = ageBand == SuspectedAgeBand.under13
            ? l10n.accountAppealBody
            : l10n.minorAccountReviewAppealUnder13Body;

        await tester.scrollUntilVisible(
          find.text(l10n.accountAppealHeading),
          200,
          scrollable: find.byType(Scrollable),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.accountAppealHeading), findsOneWidget);
        expect(find.text(expectedBody), findsOneWidget);
        expect(find.text(otherBody), findsNothing);
        expect(find.text(l10n.supportContactSupport), findsOneWidget);
      }
    });

    // #8239: a decided case has no remaining user action, so Support Center
    // used to be returned as the primary action *and* rendered unconditionally
    // below the reconsideration card — two identical buttons straddling it.
    // The reachable states are openReported, cleared, deniedClosed and unknown.
    testWidgets('offers the support contact once on a decided case, below the '
        'reconsideration card', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ..._diagnosticOverrides(),
            currentMinorAccountReviewStatusProvider.overrideWith((ref) async {
              return const MinorAccountReviewStatus(
                restrictionStatus:
                    AccountRestrictionStatus.restrictedMinorReview,
                currentCase: MinorReviewCase(
                  id: 'case-decided',
                  state: MinorReviewCaseState.deniedClosed,
                  suspectedAgeBand: SuspectedAgeBand.age13To15,
                  allowedResolution:
                      MinorReviewResolutionType.parentVideoOrEmail,
                  instructions: MinorReviewInstructions(
                    title: 'Review complete',
                    body: 'This case is closed.',
                  ),
                  supportEmail: 'support@divine.video',
                ),
              );
            }),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MinorAccountReviewScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(
        tester.element(find.byType(MinorAccountReviewScreen)),
      );

      await tester.scrollUntilVisible(
        find.text(l10n.supportContactSupport),
        200,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.supportContactSupport), findsOneWidget);
      expect(find.text(l10n.accountAppealHeading), findsOneWidget);
    });

    testWidgets(
      'Check Again re-reads the protected-minor flag, not just the review '
      'status, so an approved teen is gated without relaunch (#176)',
      (tester) async {
        var protectedFetches = 0;
        final container = ProviderContainer(
          overrides: [
            ..._diagnosticOverrides(),
            currentMinorAccountReviewStatusProvider.overrideWith((ref) async {
              return const MinorAccountReviewStatus(
                restrictionStatus:
                    AccountRestrictionStatus.restrictedMinorReview,
                currentCase: MinorReviewCase(
                  id: 'case-reviewing',
                  state: MinorReviewCaseState.submittedForReview,
                  suspectedAgeBand: SuspectedAgeBand.age13To15,
                  allowedResolution:
                      MinorReviewResolutionType.parentVideoOrEmail,
                  instructions: MinorReviewInstructions(
                    title: 'Submission received',
                    body: 'We are reviewing this case.',
                  ),
                  supportEmail: 'support@divine.video',
                ),
              );
            }),
            protectedMinorStatusProvider.overrideWith((ref) async {
              protectedFetches++;
              return ProtectedMinorStatus.notProtected();
            }),
          ],
        );
        addTearDown(container.dispose);
        // Keep the provider active so an invalidate forces a re-fetch we can
        // count. In production isProtectedMinorProvider keeps it live app-wide,
        // so invalidating it re-reads the flag and re-applies the DM/content
        // gates without a relaunch.
        container.listen(protectedMinorStatusProvider, (_, _) {});

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: MinorAccountReviewScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(protectedFetches, 1);

        await scrollUntilTappable(
          tester,
          find.text('Check Again'),
          200,
          scrollable: find.byType(Scrollable),
        );
        await tester.tap(find.text('Check Again'));
        await tester.pumpAndSettle();

        expect(
          protectedFetches,
          2,
          reason:
              'tapping Check Again must re-read the protected-minor flag, not '
              'just the review status',
        );
      },
    );

    group('next step navigation', () {
      late MockGoRouter goRouter;
      late LogCaptureService logCapture;

      setUp(() async {
        goRouter = MockGoRouter();
        when(
          () => goRouter.push<void>(any(), extra: any(named: 'extra')),
        ).thenAnswer((_) async {});
        logCapture = LogCaptureService();
        await logCapture.clearAllLogs();
      });

      tearDown(() async {
        await logCapture.clearAllLogs();
      });

      const cases = <_NextStepCase>[
        (
          description: 'an under-13 case that only allows support email',
          ageBand: SuspectedAgeBand.under13,
          resolution: MinorReviewResolutionType.supportEmailOnly,
          expectedPath: MinorAccountReviewUnder13SupportScreen.path,
        ),
        (
          description: 'an under-13 case, even when a parent video is allowed',
          ageBand: SuspectedAgeBand.under13,
          resolution: MinorReviewResolutionType.parentVideoOrEmail,
          expectedPath: MinorAccountReviewUnder13SupportScreen.path,
        ),
        (
          description: 'a 13-15 case that only allows support email',
          ageBand: SuspectedAgeBand.age13To15,
          resolution: MinorReviewResolutionType.supportEmailOnly,
          expectedPath: MinorAccountReviewUnder13SupportScreen.path,
        ),
      ];

      for (final nextStep in cases) {
        testWidgets(
          'pushes the matching next step for ${nextStep.description}',
          (
            tester,
          ) async {
            await _pumpReview(
              tester,
              goRouter: goRouter,
              reviewCase: _reviewCase(
                ageBand: nextStep.ageBand,
                resolution: nextStep.resolution,
              ),
            );
            final l10n = AppLocalizations.of(
              tester.element(find.byType(MinorAccountReviewScreen)),
            );
            final label = l10n.minorAccountReviewParentSupportInstructions;

            await scrollUntilTappable(
              tester,
              find.text(label),
              200,
              scrollable: find.byType(Scrollable),
            );
            await tester.tap(find.text(label));
            await tester.pump();

            final pushedLocations = verify(
              () =>
                  goRouter.push<void>(captureAny(), extra: any(named: 'extra')),
            ).captured;
            expect(pushedLocations, equals([nextStep.expectedPath]));
          },
        );
      }

      testWidgets('logs a failed next step push instead of leaking it', (
        tester,
      ) async {
        when(
          () => goRouter.push<void>(any(), extra: any(named: 'extra')),
        ).thenAnswer((_) => Future<void>.error(Exception('route failed')));
        await _pumpReview(
          tester,
          goRouter: goRouter,
          reviewCase: _reviewCase(
            ageBand: SuspectedAgeBand.under13,
            resolution: MinorReviewResolutionType.supportEmailOnly,
          ),
        );
        final l10n = AppLocalizations.of(
          tester.element(find.byType(MinorAccountReviewScreen)),
        );
        final label = l10n.minorAccountReviewParentSupportInstructions;

        await scrollUntilTappable(
          tester,
          find.text(label),
          200,
          scrollable: find.byType(Scrollable),
        );
        await tester.tap(find.text(label));
        await tester.pump();

        expect(tester.takeException(), isNull);
        final logs = logCapture.getRecentLogs();
        expect(logs, hasLength(1));
        expect(logs.single.level, LogLevel.error);
        expect(logs.single.name, 'MinorAccountReviewScreen');
        expect(logs.single.category, LogCategory.ui);
        expect(
          logs.single.message,
          'Failed to open next account review step: Exception: route failed',
        );
      });
    });

    group('moderation conversation', () {
      final viewerPubkey = 'a' * 64;
      final moderatorPubkey = 'b' * 64;
      late MockGoRouter goRouter;
      late _MockAuthService authService;

      setUp(() {
        goRouter = MockGoRouter();
        authService = _MockAuthService();
        when(
          () => goRouter.push<void>(any(), extra: any(named: 'extra')),
        ).thenAnswer((_) async {});
        when(() => authService.currentPublicKeyHex).thenReturn(viewerPubkey);
      });

      Future<void> tapOpenModerationMessage(WidgetTester tester) async {
        final l10n = AppLocalizations.of(
          tester.element(find.byType(MinorAccountReviewScreen)),
        );
        await scrollUntilTappable(
          tester,
          find.text(l10n.minorAccountReviewOpenModerationMessage),
          200,
          scrollable: find.byType(Scrollable),
        );
        await tester.tap(
          find.text(l10n.minorAccountReviewOpenModerationMessage),
        );
        await tester.pump();
      }

      testWidgets('opens the conversation the case names with the moderator', (
        tester,
      ) async {
        await _pumpReview(
          tester,
          goRouter: goRouter,
          authService: authService,
          reviewCase: _reviewCase(
            ageBand: SuspectedAgeBand.age13To15,
            resolution: MinorReviewResolutionType.parentVideoOrEmail,
            moderationConversationPubkey: moderatorPubkey,
            moderationConversationId: 'conversation-named-by-case',
          ),
        );

        await tapOpenModerationMessage(tester);

        final pushed = verify(
          () => goRouter.push<void>(
            captureAny(),
            extra: captureAny(named: 'extra'),
          ),
        ).captured;
        expect(pushed, [
          ConversationPage.pathForId('conversation-named-by-case'),
          [moderatorPubkey],
        ]);
      });

      testWidgets(
        'derives the conversation from both pubkeys when the case names none',
        (tester) async {
          await _pumpReview(
            tester,
            goRouter: goRouter,
            authService: authService,
            reviewCase: _reviewCase(
              ageBand: SuspectedAgeBand.age13To15,
              resolution: MinorReviewResolutionType.parentVideoOrEmail,
              moderationConversationPubkey: moderatorPubkey,
            ),
          );

          await tapOpenModerationMessage(tester);

          final pushed = verify(
            () => goRouter.push<void>(
              captureAny(),
              extra: captureAny(named: 'extra'),
            ),
          ).captured;
          expect(pushed, [
            ConversationPage.pathForId(
              DmRepository.computeConversationId([
                viewerPubkey,
                moderatorPubkey,
              ]),
            ),
            [moderatorPubkey],
          ]);
        },
      );

      testWidgets('stays put when the signed-in pubkey is unavailable', (
        tester,
      ) async {
        when(() => authService.currentPublicKeyHex).thenReturn(null);
        await _pumpReview(
          tester,
          goRouter: goRouter,
          authService: authService,
          reviewCase: _reviewCase(
            ageBand: SuspectedAgeBand.age13To15,
            resolution: MinorReviewResolutionType.parentVideoOrEmail,
            moderationConversationPubkey: moderatorPubkey,
          ),
        );

        await tapOpenModerationMessage(tester);

        verifyNever(
          () => goRouter.push<void>(any(), extra: any(named: 'extra')),
        );
      });

      testWidgets('disables the message button when the case names no '
          'moderator', (tester) async {
        await _pumpReview(
          tester,
          goRouter: goRouter,
          authService: authService,
          reviewCase: _reviewCase(
            ageBand: SuspectedAgeBand.age13To15,
            resolution: MinorReviewResolutionType.parentVideoOrEmail,
          ),
        );
        final l10n = AppLocalizations.of(
          tester.element(find.byType(MinorAccountReviewScreen)),
        );

        await scrollUntilTappable(
          tester,
          find.text(l10n.minorAccountReviewOpenModerationMessage),
          200,
          scrollable: find.byType(Scrollable),
        );

        final button = tester.widget<DivineButton>(
          find.widgetWithText(
            DivineButton,
            l10n.minorAccountReviewOpenModerationMessage,
          ),
        );
        expect(button.onPressed, isNull);
      });
    });
    group('appeal support contact', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      testWidgets('a teen appeal opens support messages without navigating', (
        tester,
      ) async {
        final goRouter = _pushStubbedGoRouter();
        var openCalls = 0;

        await _pumpAppeal(
          tester,
          ageBand: SuspectedAgeBand.age13To15,
          goRouter: goRouter,
          openSupportMessages: () async {
            openCalls++;
            return true;
          },
        );
        await tester.tap(find.text(l10n.supportContactSupport));
        await tester.pumpAndSettle();

        expect(openCalls, equals(1));
        verifyNever(
          () => goRouter.push<void>(any(), extra: any(named: 'extra')),
        );
      });

      testWidgets(
        'a teen appeal falls back to email when messages cannot open',
        (
          tester,
        ) async {
          String? emailSubject;
          String? emailBody;
          await _pumpAppeal(
            tester,
            ageBand: SuspectedAgeBand.age13To15,
            openSupportMessages: () async => false,
            composeEmail:
                ({
                  required toEmail,
                  required subject,
                  required body,
                  sharePositionOrigin,
                }) async {
                  emailSubject = subject;
                  emailBody = body;
                },
          );
          await tester.tap(find.text(l10n.supportContactSupport));
          await tester.pumpAndSettle();

          expect(emailSubject, l10n.supportAppealEmailSubject);
          expect(
            emailBody,
            '${l10n.supportCouldNotOpenMessages}\n\n'
            '${l10n.minorAccountReviewCaseId('case-navigation')}\n\n'
            '${l10n.supportAppealEmailBody}',
          );
        },
      );

      // The app stores an empty ID when the server sends a case without one.
      for (final (situation, noCase) in [
        ('with no review case', true),
        ('for a case without an ID', false),
      ]) {
        testWidgets('an appeal email $situation has no case line', (
          tester,
        ) async {
          String? emailBody;
          await _pumpAppeal(
            tester,
            ageBand: SuspectedAgeBand.unknown,
            noCase: noCase,
            caseId: '',
            openSupportMessages: () async => false,
            composeEmail:
                ({
                  required toEmail,
                  required subject,
                  required body,
                  sharePositionOrigin,
                }) async {
                  emailBody = body;
                },
          );
          await tester.tap(find.text(l10n.supportContactSupport));
          await tester.pumpAndSettle();

          expect(
            emailBody,
            '${l10n.supportCouldNotOpenMessages}\n\n'
            '${l10n.supportAppealEmailBody}',
          );
        });
      }

      testWidgets('a teen appeal shows progress and ignores a repeated tap', (
        tester,
      ) async {
        final opening = Completer<bool>();
        var openCalls = 0;
        await _pumpAppeal(
          tester,
          ageBand: SuspectedAgeBand.age13To15,
          openSupportMessages: () {
            openCalls++;
            return opening.future;
          },
        );
        await tester.tap(find.text(l10n.supportContactSupport));
        await tester.pump();
        await tester.tap(find.text(l10n.supportContactSupport));

        expect(openCalls, equals(1));
        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);

        opening.complete(true);
        await tester.pumpAndSettle();
        expect(find.byType(DivineCircularProgressIndicator), findsNothing);
      });

      // Check Again can return a case where there was none, which adds the
      // response-clock card above the appeal. The appeal must keep its
      // in-flight open as it moves down, or a second tap starts a second one.
      testWidgets(
        'a teen appeal stays opening when a refresh moves it down',
        (tester) async {
          final opening = Completer<bool>();
          var openCalls = 0;
          await _pumpAppeal(
            tester,
            ageBand: SuspectedAgeBand.age13To15,
            caseArrivesOnRefresh: true,
            stateAfterRefresh:
                MinorReviewCaseState.restrictedPendingUserResponse,
            openSupportMessages: () {
              openCalls++;
              return opening.future;
            },
          );
          await tester.tap(find.text(l10n.supportContactSupport));
          await tester.pump();

          await tester.tap(find.text(l10n.minorAccountReviewCheckAgain));
          await tester.pump();
          await tester.pump();
          expect(
            find.text(l10n.minorAccountReviewSupportReviewBody),
            findsOneWidget,
          );

          await tester.tap(find.text(l10n.supportContactSupport));
          await tester.pump();

          expect(openCalls, equals(1));
          expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);

          opening.complete(true);
          await tester.pumpAndSettle();
        },
      );

      testWidgets(
        'an under-13 appeal goes to parent support, never messaging',
        (
          tester,
        ) async {
          final goRouter = _pushStubbedGoRouter();
          var openCalls = 0;

          // A parent-video resolution, so only the band puts this case on the
          // under-13 path; the unknown-band test below covers the resolution.
          await _pumpAppeal(
            tester,
            ageBand: SuspectedAgeBand.under13,
            allowedResolution: MinorReviewResolutionType.parentVideoOrEmail,
            goRouter: goRouter,
            openSupportMessages: () async {
              openCalls++;
              return true;
            },
          );
          await tester.tap(find.text(l10n.supportContactSupport));
          await tester.pumpAndSettle();

          expect(openCalls, isZero);
          verify(
            () => goRouter.push<void>(
              MinorAccountReviewUnder13SupportScreen.path,
              extra: any(named: 'extra'),
            ),
          ).called(1);
        },
      );

      // The appeal's under-13 push carries its own log description, so
      // #10047's next-step log test does not reach it.
      testWidgets('logs a failed under-13 appeal push instead of leaking it', (
        tester,
      ) async {
        final logCapture = LogCaptureService();
        await logCapture.clearAllLogs();
        addTearDown(logCapture.clearAllLogs);

        final goRouter = MockGoRouter();
        when(
          () => goRouter.push<void>(any(), extra: any(named: 'extra')),
        ).thenAnswer((_) => Future<void>.error(Exception('route failed')));

        await _pumpAppeal(
          tester,
          ageBand: SuspectedAgeBand.under13,
          goRouter: goRouter,
        );
        await tester.tap(find.text(l10n.supportContactSupport));
        await tester.pump();

        expect(tester.takeException(), isNull);
        final logs = logCapture.getRecentLogs();
        expect(logs, hasLength(1));
        expect(logs.single.level, equals(LogLevel.error));
        expect(logs.single.name, equals('MinorAccountReviewScreen'));
        expect(logs.single.category, equals(LogCategory.ui));
        expect(
          logs.single.message,
          equals(
            'Failed to open under-13 support instructions from the appeal: '
            'Exception: route failed',
          ),
        );
      });

      // The under-13 path is the band OR a support-email resolution. Keying the
      // appeal on the band alone would send this case into messaging as a child.
      testWidgets(
        'a support-email case with an unknown band still goes to parent support',
        (tester) async {
          final goRouter = _pushStubbedGoRouter();
          var openCalls = 0;

          await _pumpAppeal(
            tester,
            ageBand: SuspectedAgeBand.unknown,
            allowedResolution: MinorReviewResolutionType.supportEmailOnly,
            goRouter: goRouter,
            openSupportMessages: () async {
              openCalls++;
              return true;
            },
          );
          await tester.tap(find.text(l10n.supportContactSupport));
          await tester.pumpAndSettle();

          expect(openCalls, isZero);
          verify(
            () => goRouter.push<void>(
              MinorAccountReviewUnder13SupportScreen.path,
              extra: any(named: 'extra'),
            ),
          ).called(1);
        },
      );

      // The server gives an account claiming 16+ a support-review resolution:
      // its next step is asking support to review, which is the appeal.
      // "Continue" used to reach that through the Support Center menu, the
      // Report a Bug path #9176 closes.
      testWidgets(
        'a 16+ support-review case offers no Continue, only private support',
        (
          tester,
        ) async {
          final goRouter = _pushStubbedGoRouter();
          var openCalls = 0;
          await _pumpAppeal(
            tester,
            ageBand: SuspectedAgeBand.age16PlusClaimed,
            state: MinorReviewCaseState.restrictedPendingUserResponse,
            allowedResolution: MinorReviewResolutionType.supportReviewOnly,
            goRouter: goRouter,
            openSupportMessages: () async {
              openCalls++;
              return true;
            },
          );

          await tester.tap(find.text(l10n.supportContactSupport));
          await tester.pumpAndSettle();

          expect(openCalls, equals(1));
          verifyNever(
            () => goRouter.push<void>(any(), extra: any(named: 'extra')),
          );
        },
      );

      // An unrecognised or missing resolution parses to unknown. The appeal
      // button is already the right next step, so there is no Continue into
      // the Support Center menu for it either.
      testWidgets(
        'an unrecognised resolution offers no Continue, only private support',
        (
          tester,
        ) async {
          final goRouter = _pushStubbedGoRouter();
          var openCalls = 0;
          await _pumpAppeal(
            tester,
            ageBand: SuspectedAgeBand.age13To15,
            state: MinorReviewCaseState.restrictedPendingUserResponse,
            allowedResolution: MinorReviewResolutionType.unknown,
            goRouter: goRouter,
            openSupportMessages: () async {
              openCalls++;
              return true;
            },
          );

          await tester.tap(find.text(l10n.supportContactSupport));
          await tester.pumpAndSettle();

          expect(openCalls, equals(1));
          verifyNever(
            () => goRouter.push<void>(any(), extra: any(named: 'extra')),
          );
        },
      );

      // A decided case gets the appeal so the decision can be contested.
      testWidgets('a decided teen case offers the appeal', (tester) async {
        await _pumpAppeal(
          tester,
          ageBand: SuspectedAgeBand.age13To15,
          state: MinorReviewCaseState.deniedClosed,
        );

        expect(find.text(l10n.supportContactSupport), findsOneWidget);
      });

      // On the under-13 path a next step goes where the appeal goes, so it
      // would replace the appeal with first-contact parent instructions.
      testWidgets('a decided under-13 case offers the appeal, not parent '
          'instructions', (tester) async {
        await _pumpAppeal(
          tester,
          ageBand: SuspectedAgeBand.under13,
          state: MinorReviewCaseState.deniedClosed,
        );

        expect(
          find.text(l10n.minorAccountReviewParentSupportInstructions),
          findsNothing,
        );
        expect(find.text(l10n.supportContactSupport), findsOneWidget);
      });

      // An under-13 case that still needs action already offers "Parent
      // Support Instructions", which opens the same parent-support screen, so
      // a second button to it would only add a choice with no difference.
      testWidgets(
        'an under-13 case that needs action shows one button to parent support',
        (tester) async {
          await _pumpAppeal(
            tester,
            ageBand: SuspectedAgeBand.under13,
            state: MinorReviewCaseState.restrictedPendingSupportEmail,
          );

          expect(
            find.text(l10n.minorAccountReviewParentSupportInstructions),
            findsOneWidget,
          );
          expect(find.text(l10n.supportContactSupport), findsNothing);
        },
      );

      // A teen case that still needs action has no parent-consent step any
      // more: Divine Greenlight has ended, so support review is the way on.
      testWidgets('a teen case that needs action offers only support', (
        tester,
      ) async {
        await _pumpAppeal(
          tester,
          ageBand: SuspectedAgeBand.age13To15,
          state: MinorReviewCaseState.restrictedPendingUserResponse,
        );

        expect(
          find.text(l10n.minorAccountReviewSupportReviewBody),
          findsOneWidget,
        );
        expect(find.text(l10n.supportContactSupport), findsOneWidget);
      });

      // With no case the account's age is unknown. Support chat puts it in
      // front of a person who can find out; the parent-email screen would be a
      // dead end for an adult.
      testWidgets('an appeal with no review case opens support messages', (
        tester,
      ) async {
        final goRouter = _pushStubbedGoRouter();
        var openCalls = 0;

        await _pumpAppeal(
          tester,
          ageBand: SuspectedAgeBand.unknown,
          noCase: true,
          goRouter: goRouter,
          openSupportMessages: () async {
            openCalls++;
            return true;
          },
        );
        await tester.tap(find.text(l10n.supportContactSupport));
        await tester.pumpAndSettle();

        expect(openCalls, equals(1));
        verifyNever(
          () => goRouter.push<void>(any(), extra: any(named: 'extra')),
        );
      });
    });
  });
}

MinorReviewCase _reviewCase({
  required SuspectedAgeBand ageBand,
  required MinorReviewResolutionType resolution,
  String? id,
  MinorReviewCaseState state =
      MinorReviewCaseState.restrictedPendingUserResponse,
  String? moderationConversationPubkey,
  String? moderationConversationId,
}) {
  return MinorReviewCase(
    id: id ?? 'case-navigation',
    state: state,
    suspectedAgeBand: ageBand,
    allowedResolution: resolution,
    instructions: const MinorReviewInstructions(
      title: 'Account review required',
      body: 'We need parental consent information.',
    ),
    supportEmail: 'support@divine.video',
    moderationConversationPubkey: moderationConversationPubkey,
    moderationConversationId: moderationConversationId,
  );
}

Future<void> _pumpReview(
  WidgetTester tester, {
  required MockGoRouter goRouter,
  required MinorReviewCase reviewCase,
  AuthService? authService,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ..._diagnosticOverrides(authService),
        currentMinorAccountReviewStatusProvider.overrideWith((ref) async {
          return MinorAccountReviewStatus(
            restrictionStatus: AccountRestrictionStatus.restrictedMinorReview,
            currentCase: reviewCase,
          );
        }),
      ],
      child: MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MockGoRouterProvider(
          goRouter: goRouter,
          child: const MinorAccountReviewScreen(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpRestrictedReview(
  WidgetTester tester,
  MinorReviewResponseDeadline deadline,
) async {
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        ..._diagnosticOverrides(),
        currentMinorAccountReviewStatusProvider.overrideWith((ref) async {
          return MinorAccountReviewStatus(
            restrictionStatus: AccountRestrictionStatus.restrictedMinorReview,
            currentCase: MinorReviewCase(
              id: 'clock-case',
              state: MinorReviewCaseState.restrictedPendingUserResponse,
              suspectedAgeBand: SuspectedAgeBand.age13To15,
              allowedResolution: MinorReviewResolutionType.parentVideoOrEmail,
              instructions: const MinorReviewInstructions(
                title: 'Account review required',
                body: 'We need parental consent information.',
              ),
              supportEmail: 'support@divine.video',
              responseDeadline: deadline,
            ),
          );
        }),
      ],
      child: const MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MinorAccountReviewScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Pumps a restricted case, by default one awaiting moderator review, which
/// renders no primary action. [noCase] pumps a restriction with no case, in
/// which [ageBand], [caseId], [state] and [allowedResolution] are ignored.
/// Every fetch after the first returns [stateAfterRefresh] when it is given.
/// [caseArrivesOnRefresh] makes only the first fetch a restriction with no
/// case.
Future<void> _pumpAppeal(
  WidgetTester tester, {
  required SuspectedAgeBand ageBand,
  MinorReviewCaseState state = MinorReviewCaseState.submittedForReview,
  MinorReviewCaseState? stateAfterRefresh,
  MinorReviewResolutionType? allowedResolution,
  String? caseId,
  bool noCase = false,
  bool caseArrivesOnRefresh = false,
  MockGoRouter? goRouter,
  OpenSupportMessages? openSupportMessages,
  ComposeSupportEmail? composeEmail,
}) async {
  // Tall surface so the appeal button is laid out without scrolling.
  tester.view.physicalSize = const Size(1080, 3200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final app = MaterialApp(
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: MinorAccountReviewScreen(
      openSupportMessages: openSupportMessages,
      composeEmail: composeEmail,
    ),
  );

  var fetches = 0;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ..._diagnosticOverrides(),
        currentMinorAccountReviewStatusProvider.overrideWith((ref) async {
          final isFirstFetch = fetches++ == 0;
          final caseState = isFirstFetch ? state : stateAfterRefresh ?? state;
          return MinorAccountReviewStatus(
            restrictionStatus: AccountRestrictionStatus.restrictedMinorReview,
            currentCase: noCase || (caseArrivesOnRefresh && isFirstFetch)
                ? null
                : _reviewCase(
                    id: caseId,
                    ageBand: ageBand,
                    resolution:
                        allowedResolution ?? _serverResolutionFor(ageBand),
                    state: caseState,
                  ),
          );
        }),
      ],
      child: goRouter == null
          ? app
          : MockGoRouterProvider(goRouter: goRouter, child: app),
    ),
  );
  await tester.pumpAndSettle();
}

/// The resolution the server writes for each band, so a pumped case is one
/// the app can actually receive.
MinorReviewResolutionType _serverResolutionFor(SuspectedAgeBand band) =>
    switch (band) {
      SuspectedAgeBand.under13 => MinorReviewResolutionType.supportEmailOnly,
      SuspectedAgeBand.age13To15 =>
        MinorReviewResolutionType.parentVideoOrEmail,
      SuspectedAgeBand.age16PlusClaimed =>
        MinorReviewResolutionType.supportReviewOnly,
      SuspectedAgeBand.unknown => MinorReviewResolutionType.unknown,
    };

/// Labels of the built primary [DivineButton]s, top to bottom. On the review
/// screen these are the next-step action, when a case has one, and the
/// support appeal.
List<String> _primaryButtonLabels(WidgetTester tester) => tester
    .widgetList<DivineButton>(find.byType(DivineButton, skipOffstage: false))
    .where((button) => button.type == DivineButtonType.primary)
    .map((button) => button.label)
    .toList();

MockGoRouter _pushStubbedGoRouter() {
  final goRouter = MockGoRouter();
  when(
    () => goRouter.push<void>(any(), extra: any(named: 'extra')),
  ).thenAnswer((_) async {});
  return goRouter;
}

// Account review also renders the shared diagnostic tool. Keep unrelated
// support dependencies local while these tests exercise appeal/navigation.
List<Override> _diagnosticOverrides([AuthService? authService]) => [
  authServiceProvider.overrideWithValue(authService ?? _MockAuthService()),
  currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
  bugReportServiceProvider.overrideWithValue(_MockBugReportService()),
  supportRouteTrailProvider.overrideWith(_EmptySupportRouteTrail.new),
];

class _MockBugReportService extends Mock implements BugReportService {}

class _EmptySupportRouteTrail extends SupportRouteTrail {
  @override
  List<RouteType> build() => const [];
}
