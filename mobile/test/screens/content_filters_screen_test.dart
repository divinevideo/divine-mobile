// ABOUTME: Widget tests for ContentFiltersScreen — verifies the loaded
// ABOUTME: category controls, the age-gate banner, that tapping a segment
// ABOUTME: persists the preference through ContentFilterService, and that a
// ABOUTME: failed load or save is observed instead of escaping unhandled.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/screens/content_filters_screen.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';

import '../helpers/go_router.dart';
import '../helpers/scroll.dart';
import '../helpers/test_provider_overrides.dart';

class _MockContentFilterService extends Mock implements ContentFilterService {}

class _MockAgeVerificationService extends Mock
    implements AgeVerificationService {}

class _RecordingCrashReporter implements CrashReporter {
  final recordedErrors = <Object>[];

  @override
  Future<void> setCustomKey(String key, Object value) async {}

  @override
  void log(String message) {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    String? reason,
  }) async {
    recordedErrors.add(error);
  }
}

/// The button for one choice in a category's row, found by its icon.
Finder _choice(Finder row, DivineIconName icon) => find.descendant(
  of: row,
  matching: find.byWidgetPredicate(
    (widget) => widget is DivineIcon && widget.icon == icon,
  ),
);

void main() {
  setUpAll(() {
    registerFallbackValue(ContentLabel.nudity);
    registerFallbackValue(ContentFilterPreference.show);
  });

  group(ContentFiltersScreen, () {
    late _MockContentFilterService filterService;
    late _MockAgeVerificationService ageService;

    setUp(() {
      filterService = _MockContentFilterService();
      ageService = _MockAgeVerificationService();
      when(filterService.initialize).thenAnswer((_) async {});
      when(
        () => filterService.getPreference(any()),
      ).thenReturn(ContentFilterPreference.show);
      when(
        () => filterService.setPreference(any(), any()),
      ).thenAnswer((_) async {});
      when(ageService.initialize).thenAnswer((_) async {});
      when(() => ageService.isAdultContentVerified).thenReturn(false);
      when(() => ageService.isMatureContentVerified).thenReturn(false);
    });

    Widget buildSubject({bool isProtectedMinor = false}) => testMaterialApp(
      additionalOverrides: [
        contentFilterServiceProvider.overrideWithValue(filterService),
        ageVerificationServiceProvider.overrideWithValue(ageService),
        isProtectedMinorProvider.overrideWithValue(isProtectedMinor),
      ],
      home: const ContentFiltersScreen(),
    );

    AppLocalizations l10nOf(WidgetTester tester) =>
        AppLocalizations.of(tester.element(find.byType(ContentFiltersScreen)));

    testWidgets('renders the category groups once loaded', (tester) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      final l10n = l10nOf(tester);
      expect(_sectionHeader(l10n.contentFiltersAdultContent), findsOneWidget);
      expect(_sectionHeader(l10n.contentFiltersViolenceGore), findsNothing);
      expect(_sectionHeader(l10n.contentFiltersSubstances), findsOneWidget);
      // The list is lazy and the last group starts below the fold.
      await tester.scrollUntilVisible(
        _sectionHeader(l10n.contentFiltersOther),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(_sectionHeader(l10n.contentFiltersOther), findsOneWidget);
    });

    testWidgets('hides categories that are always filtered out', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      final l10n = l10nOf(tester);
      expect(find.text(l10n.contentLabelPornography), findsNothing);
      expect(find.text(l10n.contentLabelGraphicMedia), findsNothing);
      expect(find.text(l10n.contentLabelViolence), findsNothing);
      expect(find.text(l10n.contentLabelSelfHarm), findsNothing);
      expect(find.text(l10n.contentLabelHateSpeech), findsNothing);
      expect(find.text(l10n.contentLabelHarassment), findsNothing);
      expect(find.text(l10n.contentLabelAiGenerated), findsNothing);
      expect(find.text(l10n.contentLabelDeepfake), findsNothing);
      expect(find.text(l10n.contentLabelSpam), findsNothing);
      expect(find.text(l10n.contentLabelScam), findsNothing);
    });

    testWidgets('moves gambling under Other while substances stay visible', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      final l10n = l10nOf(tester);
      expect(find.text(l10n.contentLabelAlcohol), findsOneWidget);
      expect(find.text(l10n.contentLabelTobacco), findsOneWidget);
      expect(find.text(l10n.contentLabelDrugUse), findsOneWidget);

      await tester.scrollUntilVisible(find.text(l10n.contentLabelGambling), 80);
      await tester.pumpAndSettle();

      expect(_sectionHeader(l10n.contentFiltersOther), findsOneWidget);
      expect(find.text(l10n.contentLabelGambling), findsOneWidget);
      expect(
        tester.getTopLeft(_sectionHeader(l10n.contentFiltersOther)).dy,
        lessThan(tester.getTopLeft(find.text(l10n.contentLabelGambling)).dy),
      );
    });

    testWidgets('shows the age-gate banner when not verified', (tester) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(
        find.text(l10nOf(tester).contentFiltersAgeGateTitle),
        findsOneWidget,
      );
    });

    testWidgets('shows the filter key instead of asking a protected minor to '
        'confirm their age', (tester) async {
      await tester.pumpWidget(buildSubject(isProtectedMinor: true));
      await tester.pumpAndSettle();

      final l10n = l10nOf(tester);
      expect(find.text(l10n.contentFiltersAgeGateTitle), findsNothing);
      expect(find.text(l10n.contentFiltersShowDescription), findsOneWidget);
      final row = find.byKey(
        ValueKey('content-filter-${ContentLabel.nudity.value}'),
      );
      await scrollUntilTappable(tester, row, 80);
      expect(_choice(row, DivineIconName.eye), findsNothing);
    });

    testWidgets(
      'locks alcohol tobacco drug use profanity and gambling when not verified',
      (tester) async {
        when(
          () => filterService.getPreference(ContentLabel.alcohol),
        ).thenReturn(ContentFilterPreference.hide);
        when(
          () => filterService.getPreference(ContentLabel.tobacco),
        ).thenReturn(ContentFilterPreference.hide);
        when(
          () => filterService.getPreference(ContentLabel.profanity),
        ).thenReturn(ContentFilterPreference.hide);
        when(
          () => filterService.getPreference(ContentLabel.gambling),
        ).thenReturn(ContentFilterPreference.hide);

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        Future<void> tapControlOf(ContentLabel label) async {
          final row = find.byKey(ValueKey('content-filter-${label.value}'));
          await scrollUntilTappable(tester, row, 80);
          expect(_choice(row, DivineIconName.eye), findsNothing);
          await tester.tapAt(tester.getTopRight(row) + const Offset(-40, 30));
          await tester.pump();
        }

        await tapControlOf(ContentLabel.alcohol);
        await tapControlOf(ContentLabel.tobacco);
        await tapControlOf(ContentLabel.drugs);
        await tapControlOf(ContentLabel.profanity);
        await tapControlOf(ContentLabel.gambling);

        verifyNever(() => filterService.setPreference(any(), any()));
      },
    );

    testWidgets('hides the age-gate banner when verified', (tester) async {
      when(() => ageService.isAdultContentVerified).thenReturn(true);
      when(() => ageService.isMatureContentVerified).thenReturn(true);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(
        find.text(l10nOf(tester).contentFiltersAgeGateTitle),
        findsNothing,
      );
    });

    group('on an Apple storefront', () {
      setUp(() => debugUsesWebOnlyNsfwControlsOverride = true);
      tearDown(() => debugUsesWebOnlyNsfwControlsOverride = null);

      testWidgets('explains the age gate without promising NSFW settings', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        final l10n = l10nOf(tester);
        expect(
          find.text(l10n.contentFiltersAgeGateTitle),
          findsOneWidget,
        );
        expect(
          find.text(l10n.contentFiltersWebManagedNsfwMessage),
          findsOneWidget,
        );
      });

      testWidgets('lets an adult confirmed in the app change alcohol', (
        tester,
      ) async {
        when(() => ageService.isMatureContentVerified).thenReturn(true);

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        final l10n = l10nOf(tester);
        expect(
          find.text(l10n.contentFiltersAgeGateTitle),
          findsNothing,
        );
        final row = find.byKey(
          ValueKey('content-filter-${ContentLabel.alcohol.value}'),
        );
        await scrollUntilTappable(tester, row, 80);
        await tester.tap(
          _choice(row, DivineIconName.warning),
        );
        await tester.pump();

        verify(
          () => filterService.setPreference(
            ContentLabel.alcohol,
            ContentFilterPreference.warn,
          ),
        ).called(1);
      });
    });

    testWidgets('tapping a segment persists the preference via the service', (
      tester,
    ) async {
      when(() => ageService.isAdultContentVerified).thenReturn(true);
      when(() => ageService.isMatureContentVerified).thenReturn(true);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.tap(
        _choice(
          find.byKey(const ValueKey('content-filter-nudity')),
          DivineIconName.warning,
        ),
      );
      await tester.pump();

      verify(
        () => filterService.setPreference(any(), ContentFilterPreference.warn),
      ).called(1);
    });

    testWidgets('adult can choose the drug-use preference', (tester) async {
      when(() => ageService.isAdultContentVerified).thenReturn(true);
      when(() => ageService.isMatureContentVerified).thenReturn(true);
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      final row = find.byKey(const ValueKey('content-filter-drugs'));
      await scrollUntilTappable(tester, row, 80);
      await tester.tap(
        _choice(row, DivineIconName.warning),
      );
      await tester.pump();

      verify(
        () => filterService.setPreference(
          ContentLabel.drugs,
          ContentFilterPreference.warn,
        ),
      ).called(1);
    });

    testWidgets('lets anyone choose the Sensitive Content preference', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      final row = find.byKey(const ValueKey('content-filter-content-warning'));
      await scrollUntilTappable(tester, row, 80);
      expect(
        find.descendant(
          of: row,
          matching: find.text(l10nOf(tester).contentLabelSensitiveContent),
        ),
        findsOneWidget,
      );
      await tester.tap(
        _choice(row, DivineIconName.eyeSlash),
      );
      await tester.pump();

      verify(
        () => filterService.setPreference(
          ContentLabel.other,
          ContentFilterPreference.hide,
        ),
      ).called(1);
    });

    testWidgets('announces each choice as a selectable button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      when(() => ageService.isAdultContentVerified).thenReturn(true);
      when(() => ageService.isMatureContentVerified).thenReturn(true);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      final l10n = l10nOf(tester);
      final row = find.byKey(const ValueKey('content-filter-nudity'));
      expect(
        find.descendant(
          of: row,
          matching: find.bySemanticsLabel(l10n.contentLabelNudity),
        ),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(_choice(row, DivineIconName.eye)),
        isSemantics(
          label: l10n.contentFiltersShow,
          isButton: true,
          isSelected: true,
          isInMutuallyExclusiveGroup: true,
          hasEnabledState: true,
          isEnabled: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('announces a locked filter as disabled with its value', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      when(
        () => filterService.getPreference(ContentLabel.nudity),
      ).thenReturn(ContentFilterPreference.hide);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      final l10n = l10nOf(tester);
      expect(
        tester.getSemantics(find.text(l10n.contentLabelNudity)),
        isSemantics(
          label: '${l10n.contentLabelNudity}\n${l10n.contentFiltersFilterOut}',
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      handle.dispose();
    });

    testWidgets('unlocks the filters after the age is confirmed elsewhere', (
      tester,
    ) async {
      final router = MockGoRouter();
      when(() => router.push<Object?>(any())).thenAnswer((_) async {
        when(() => ageService.isAdultContentVerified).thenReturn(true);
        when(() => ageService.isMatureContentVerified).thenReturn(true);
        return null;
      });
      await tester.pumpWidget(
        MockGoRouterProvider(goRouter: router, child: buildSubject()),
      );
      await tester.pumpAndSettle();

      final l10n = l10nOf(tester);
      await tester.tap(
        find.text(
          l10n.contentFiltersAgeGateOpenSettings(
            l10n.settingsContentSafetyTitle,
          ),
        ),
      );
      await tester.pumpAndSettle();

      verify(
        () => router.push<Object?>(
          SettingsSearchItem.safetySettingsAgeConfirmation.location,
        ),
      ).called(1);
      expect(find.text(l10n.contentFiltersAgeGateTitle), findsNothing);
      expect(
        _choice(
          find.byKey(const ValueKey('content-filter-nudity')),
          DivineIconName.eye,
        ),
        findsOneWidget,
      );
    });

    group('async failures', () {
      late CrashReporter originalReporter;
      late _RecordingCrashReporter reporter;

      setUp(() {
        originalReporter = detachedFailureReporter;
        reporter = _RecordingCrashReporter();
        detachedFailureReporter = reporter;
      });

      tearDown(() {
        detachedFailureReporter = originalReporter;
      });

      testWidgets('reports a programming error thrown while loading', (
        tester,
      ) async {
        when(
          ageService.initialize,
        ).thenAnswer((_) => Future<void>.error(StateError('load invariant')));

        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(reporter.recordedErrors, hasLength(1));
        expect(
          reporter.recordedErrors.single,
          isA<Reportable<Object>>().having(
            (r) => r.unwrap(),
            'unwrap',
            isA<StateError>(),
          ),
        );
      });

      testWidgets('reports a programming error thrown while saving', (
        tester,
      ) async {
        when(() => ageService.isAdultContentVerified).thenReturn(true);
        when(() => ageService.isMatureContentVerified).thenReturn(true);
        when(
          () => filterService.setPreference(any(), any()),
        ).thenAnswer((_) => Future<void>.error(StateError('save invariant')));

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await tester.tap(
          _choice(
            find.byKey(const ValueKey('content-filter-nudity')),
            DivineIconName.warning,
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(reporter.recordedErrors, hasLength(1));
        expect(
          reporter.recordedErrors.single,
          isA<Reportable<Object>>().having(
            (r) => r.unwrap(),
            'unwrap',
            isA<StateError>(),
          ),
        );
      });
    });
  });
}

Finder _sectionHeader(String title) =>
    find.widgetWithText(DivineSectionHeader, title);
