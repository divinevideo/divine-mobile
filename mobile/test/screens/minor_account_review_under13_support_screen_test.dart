import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/minor_account_review_status.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/screens/minor_account_review_under13_support_screen.dart';

import '../helpers/finders.dart';
import '../helpers/go_router.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MinorAccountReviewUnder13SupportScreen', () {
    testWidgets('shows copy affordances and copies values', (tester) async {
      // Pin a tall surface so the scrollable guidance content fits and no
      // button sits at the obscured bottom edge of the default 800x600
      // viewport (flaky off-screen/ignore-pointer tap in CI).
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      String? copiedText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              copiedText =
                  (call.arguments as Map<Object?, Object?>)['text'] as String?;
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentMinorAccountReviewStatusProvider.overrideWith((ref) async {
              return const MinorAccountReviewStatus(
                restrictionStatus:
                    AccountRestrictionStatus.restrictedMinorReview,
                currentCase: MinorReviewCase(
                  id: 'case-under13',
                  state: MinorReviewCaseState.restrictedPendingSupportEmail,
                  suspectedAgeBand: SuspectedAgeBand.under13,
                  allowedResolution: MinorReviewResolutionType.supportEmailOnly,
                  instructions: MinorReviewInstructions(
                    title: 'Under-13 review',
                    body: 'Parent support is required.',
                  ),
                  supportEmail: 'support@divine.video',
                ),
              );
            }),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MinorAccountReviewUnder13SupportScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(findByTooltip('Copy support email'), findsOneWidget);
      expect(findByTooltip('Copy case ID'), findsOneWidget);

      await tester.ensureVisible(findByTooltip('Copy support email'));
      await tester.pumpAndSettle();
      await tester.tap(findByTooltip('Copy support email'));
      await tester.pumpAndSettle();

      expect(copiedText, 'support@divine.video');
    });

    testWidgets('opens email with the prepared under-13 guidance', (
      tester,
    ) async {
      // See the surface-size note above for the scrollable screen's CI size.
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      String? sentToEmail;
      String? sentSubject;
      String? sentBody;
      Rect? sentOrigin;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentMinorAccountReviewStatusProvider.overrideWith((ref) async {
              return const MinorAccountReviewStatus(
                restrictionStatus:
                    AccountRestrictionStatus.restrictedMinorReview,
                currentCase: MinorReviewCase(
                  id: 'case-under13',
                  state: MinorReviewCaseState.restrictedPendingSupportEmail,
                  suspectedAgeBand: SuspectedAgeBand.under13,
                  allowedResolution: MinorReviewResolutionType.supportEmailOnly,
                  instructions: MinorReviewInstructions(
                    title: 'Under-13 review',
                    body: 'Parent support is required.',
                  ),
                  supportEmail: 'support@divine.video',
                ),
              );
            }),
          ],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MinorAccountReviewUnder13SupportScreen(
              composeEmail:
                  ({
                    required String toEmail,
                    required String subject,
                    required String body,
                    Rect? sharePositionOrigin,
                  }) async {
                    sentToEmail = toEmail;
                    sentSubject = subject;
                    sentBody = body;
                    sentOrigin = sharePositionOrigin;
                  },
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Open email app'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open email app'));
      await tester.pumpAndSettle();

      expect(sentToEmail, 'support@divine.video');
      expect(sentSubject, 'Under-13 account review for case case-under13');
      expect(sentBody, contains('I am the parent or guardian'));
      // The composer's share-sheet fallback is refused on iPad without an
      // anchor, so the screen has to resolve one (#7506).
      expect(sentOrigin, isNotNull);
      expect(sentOrigin!.isEmpty, isFalse);
    });

    testWidgets('back to review goes to the review screen', (tester) async {
      // See the surface-size note above.
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final goRouter = MockGoRouter();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentMinorAccountReviewStatusProvider.overrideWith((ref) async {
              return const MinorAccountReviewStatus(
                restrictionStatus:
                    AccountRestrictionStatus.restrictedMinorReview,
                currentCase: MinorReviewCase(
                  id: 'case-under13',
                  state: MinorReviewCaseState.restrictedPendingSupportEmail,
                  suspectedAgeBand: SuspectedAgeBand.under13,
                  allowedResolution: MinorReviewResolutionType.supportEmailOnly,
                  instructions: MinorReviewInstructions(
                    title: 'Under-13 review',
                    body: 'Parent support is required.',
                  ),
                  supportEmail: 'support@divine.video',
                ),
              );
            }),
          ],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MockGoRouterProvider(
              goRouter: goRouter,
              child: const MinorAccountReviewUnder13SupportScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final backLabel = lookupAppLocalizations(
        const Locale('en'),
      ).minorAccountReviewBackToReview;
      await tester.ensureVisible(find.text(backLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(backLabel));
      await tester.pump();

      verify(
        () => goRouter.go('/account-review', extra: any(named: 'extra')),
      ).called(1);
      verifyNoMoreInteractions(goRouter);
    });

    // This screen is the under-13 contact path, so reaching a human is the
    // point of it. Both buttons used to be primary, which gave "Back to
    // Account Review" the same pull as the one action that contacts Divine.
    testWidgets('gives the contact action the only primary button', (
      tester,
    ) async {
      await _pumpUnder13Support(tester);

      final l10n = AppLocalizations.of(
        tester.element(find.byType(MinorAccountReviewUnder13SupportScreen)),
      );

      DivineButton buttonLabelled(String label) => tester.widget<DivineButton>(
        find.ancestor(
          of: find.text(label),
          matching: find.byType(DivineButton),
        ),
      );

      expect(
        buttonLabelled(l10n.authOpenEmailApp).type,
        DivineButtonType.primary,
      );
      expect(
        buttonLabelled(l10n.minorAccountReviewBackToReview).type,
        DivineButtonType.secondary,
      );
    });

    testWidgets('puts the contact action above the reference cards', (
      tester,
    ) async {
      await _pumpUnder13Support(tester);

      final l10n = AppLocalizations.of(
        tester.element(find.byType(MinorAccountReviewUnder13SupportScreen)),
      );

      final ctaY = tester.getTopLeft(find.text(l10n.authOpenEmailApp)).dy;
      final emailCardY = tester
          .getTopLeft(find.text(l10n.minorAccountReviewSupportEmailLabel))
          .dy;
      final caseCardY = tester
          .getTopLeft(find.text(l10n.minorAccountReviewCaseIdShortLabel))
          .dy;

      expect(ctaY, lessThan(emailCardY));
      expect(ctaY, lessThan(caseCardY));
    });

    // 375x667 is the smallest phone the iOS 16 minimum supports, and 1.3x text
    // is a common accessibility setting. With the contact action below the
    // reference cards it sat past the fold here, so reaching it meant scrolling.
    testWidgets('keeps the contact action on screen on a small phone with '
        'larger text', (tester) async {
      await _pumpUnder13Support(
        tester,
        surfaceSize: const Size(375, 667),
        textScale: 1.3,
      );

      final l10n = AppLocalizations.of(
        tester.element(find.byType(MinorAccountReviewUnder13SupportScreen)),
      );
      final cta = find.widgetWithText(DivineButton, l10n.authOpenEmailApp);

      expect(cta, findsOneWidget);
      final actionBounds = tester.getRect(cta);
      final viewportBounds = tester.getRect(find.byType(Scrollable).first);
      expect(actionBounds.top, greaterThanOrEqualTo(viewportBounds.top));
      expect(actionBounds.bottom, lessThanOrEqualTo(viewportBounds.bottom));
      expect(actionBounds.left, greaterThanOrEqualTo(viewportBounds.left));
      expect(actionBounds.right, lessThanOrEqualTo(viewportBounds.right));
    });
  });
}

Future<void> _pumpUnder13Support(
  WidgetTester tester, {
  Size surfaceSize = const Size(800, 1600),
  double textScale = 1,
}) async {
  await tester.binding.setSurfaceSize(surfaceSize);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentMinorAccountReviewStatusProvider.overrideWith((ref) async {
          return const MinorAccountReviewStatus(
            restrictionStatus: AccountRestrictionStatus.restrictedMinorReview,
            currentCase: MinorReviewCase(
              id: 'case-under13',
              state: MinorReviewCaseState.restrictedPendingSupportEmail,
              suspectedAgeBand: SuspectedAgeBand.under13,
              allowedResolution: MinorReviewResolutionType.supportEmailOnly,
              instructions: MinorReviewInstructions(
                title: 'Under-13 review',
                body: 'Parent support is required.',
              ),
              supportEmail: 'support@divine.video',
            ),
          );
        }),
      ],
      child: MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const MinorAccountReviewUnder13SupportScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
