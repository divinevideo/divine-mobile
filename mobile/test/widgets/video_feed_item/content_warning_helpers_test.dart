// ABOUTME: Tests for content warning helper functions.
// ABOUTME: Verifies shouldShowContentWarningOverlay, contentWarningOverlayLabels,
// ABOUTME: and humanizeContentLabel behavior.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/widgets/video_feed_item/content_warning_helpers.dart';

import '../../helpers/test_provider_overrides.dart';

class _MockContentFilterService extends Mock implements ContentFilterService {}

void main() {
  group('shouldShowContentWarningOverlay', () {
    test('returns false when both label lists are empty', () {
      final result = shouldShowContentWarningOverlay(
        contentWarningLabels: [],
        warnLabels: [],
      );

      expect(result, isFalse);
    });

    test('returns false when contentWarningLabels is non-empty '
        'but warnLabels is empty', () {
      final result = shouldShowContentWarningOverlay(
        contentWarningLabels: ['violence'],
        warnLabels: [],
      );

      expect(result, isFalse);
    });

    test('returns true when warnLabels is non-empty', () {
      final result = shouldShowContentWarningOverlay(
        contentWarningLabels: [],
        warnLabels: ['nudity'],
      );

      expect(result, isTrue);
    });

    test('returns true when both lists are non-empty', () {
      final result = shouldShowContentWarningOverlay(
        contentWarningLabels: ['violence'],
        warnLabels: ['nudity'],
      );

      expect(result, isTrue);
    });
  });

  group('contentWarningOverlayLabels', () {
    test('returns warnLabels when non-empty', () {
      final result = contentWarningOverlayLabels(
        contentWarningLabels: ['violence'],
        warnLabels: ['nudity', 'drugs'],
      );

      expect(result, equals(['nudity', 'drugs']));
    });

    test('falls back to contentWarningLabels when warnLabels is empty', () {
      final result = contentWarningOverlayLabels(
        contentWarningLabels: ['violence', 'graphic-media'],
        warnLabels: [],
      );

      expect(result, equals(['violence', 'graphic-media']));
    });

    test('returns empty list when both are empty', () {
      final result = contentWarningOverlayLabels(
        contentWarningLabels: [],
        warnLabels: [],
      );

      expect(result, isEmpty);
    });
  });

  group('humanizeContentLabel', () {
    late BuildContext capturedContext;

    Future<void> pumpWithContext(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              capturedContext = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
    }

    testWidgets('maps known labels to human-readable strings', (tester) async {
      await pumpWithContext(tester);

      expect(humanizeContentLabel(capturedContext, 'nudity'), equals('Nudity'));
      expect(
        humanizeContentLabel(capturedContext, 'violence'),
        equals('Violence'),
      );
      expect(
        humanizeContentLabel(capturedContext, 'drugs'),
        equals('Drug Use'),
      );
      expect(
        humanizeContentLabel(capturedContext, 'ai-generated'),
        equals('AI-Generated'),
      );
      expect(
        humanizeContentLabel(capturedContext, 'flashing-lights'),
        equals('Flashing Lights'),
      );
    });

    testWidgets('returns generic fallback for unknown labels', (tester) async {
      await pumpWithContext(tester);

      expect(
        humanizeContentLabel(capturedContext, 'unknown-label'),
        equals('Content Warning'),
      );
    });
  });

  group(ContentWarningBlurOverlay, () {
    testWidgets('omits $BackdropFilter when useBackdropBlur is false', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ContentWarningBlurOverlay(
            labels: const ['nudity'],
            onReveal: () {},
            useBackdropBlur: false,
          ),
        ),
      );

      expect(find.byType(BackdropFilter), findsNothing);
      expect(_scrimColor(tester).a, equals(1));
    });

    testWidgets('blurs by default off the web', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ContentWarningBlurOverlay(
            labels: const ['nudity'],
            onReveal: () {},
          ),
        ),
      );

      expect(find.byType(BackdropFilter), findsOneWidget);
    });

    testWidgets('includes $BackdropFilter when useBackdropBlur is true', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ContentWarningBlurOverlay(
            labels: const ['nudity'],
            onReveal: () {},
            useBackdropBlur: true,
          ),
        ),
      );

      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(_scrimColor(tester).a, lessThan(1));
    });
  });

  group('hideContentWarningsLikeThese', () {
    late _MockContentFilterService filterService;

    setUpAll(() {
      registerFallbackValue(ContentLabel.nudity);
      registerFallbackValue(ContentFilterPreference.show);
    });

    setUp(() {
      filterService = _MockContentFilterService();
      when(filterService.initialize).thenAnswer((_) async {});
      when(
        () => filterService.setPreference(any(), any()),
      ).thenAnswer((_) async {});
    });

    Future<AppLocalizations> hideLikeThese(
      WidgetTester tester,
      List<String> labels,
    ) async {
      await tester.pumpWidget(
        testMaterialApp(
          additionalOverrides: [
            contentFilterServiceProvider.overrideWithValue(filterService),
          ],
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => GestureDetector(
                onTap: () => hideContentWarningsLikeThese(
                  context: context,
                  ref: ref,
                  labels: labels,
                ),
                child: const Text('hide similar'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('hide similar'));
      await tester.pumpAndSettle();
      return AppLocalizations.of(tester.element(find.byType(Scaffold)));
    }

    testWidgets(
      'hides Sensitive Content for a reason-less warning',
      (tester) async {
        final l10n = await hideLikeThese(tester, ['content-warning']);

        verify(
          () => filterService.setPreference(
            ContentLabel.other,
            ContentFilterPreference.hide,
          ),
        ).called(1);
        expect(
          find.text(l10n.contentWarningHiddenConfirmation),
          findsOneWidget,
        );
      },
    );

    testWidgets('hides the named category for a known label (control)', (
      tester,
    ) async {
      final l10n = await hideLikeThese(tester, ['flashing-lights']);

      verify(
        () => filterService.setPreference(
          ContentLabel.flashingLights,
          ContentFilterPreference.hide,
        ),
      ).called(1);
      expect(find.text(l10n.contentWarningHiddenConfirmation), findsOneWidget);
    });
  });
}

/// The fill of the scrim laid over the video.
Color _scrimColor(WidgetTester tester) {
  final scrim = tester.widget<DecoratedBox>(
    find
        .descendant(
          of: find.byType(ContentWarningBlurOverlay),
          matching: find.byType(DecoratedBox),
        )
        .first,
  );
  return (scrim.decoration as BoxDecoration).color!;
}
