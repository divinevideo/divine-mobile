// ABOUTME: Tests for the supporter halo and wings: they move in steps of the
// ABOUTME: shared stepper and hold still in the background or under muted
// ABOUTME: tickers.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/ambient_motion_stepper.dart';
import 'package:openvine/widgets/profile/supporter_halo_wings.dart';
import 'package:visibility_detector/visibility_detector.dart';

void main() {
  group(SupporterHaloWings, () {
    late Duration visibilityInterval;

    setUp(() {
      final visibility = VisibilityDetectorController.instance;
      visibilityInterval = visibility.updateInterval;
      visibility.updateInterval = Duration.zero;
    });

    tearDown(() {
      VisibilityDetectorController.instance.updateInterval = visibilityInterval;
    });

    Widget buildHalo({bool tickersEnabled = true}) {
      return MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Center(
          child: TickerMode(
            enabled: tickersEnabled,
            child: const SupporterHaloWings(
              avatarSize: 144,
              avatar: SizedBox.square(dimension: 144),
            ),
          ),
        ),
      );
    }

    Matrix4 wingPose(WidgetTester tester) => tester
        .widget<Transform>(
          find
              .ancestor(
                of: find.image(
                  const AssetImage('assets/supporter/wing_left.png'),
                ),
                matching: find.byType(Transform),
              )
              .first,
        )
        .transform;

    void moveAppTo(WidgetTester tester, List<AppLifecycleState> states) =>
        states.forEach(tester.binding.handleAppLifecycleStateChanged);

    testWidgets('moves the wings once per step and asks for no frame '
        'in between', (tester) async {
      await tester.pumpWidget(buildHalo());
      await tester.pump(const Duration(milliseconds: 500));
      final before = wingPose(tester);

      // Between steps nothing is due: a display-rate ticker would already
      // have asked for the next frame here.
      expect(tester.binding.hasScheduledFrame, isFalse);

      await tester.binding.delayed(ambientMotionLongestStepGap);
      expect(tester.binding.hasScheduledFrame, isTrue);
      await tester.pump();

      expect(wingPose(tester), isNot(equals(before)));
    });

    testWidgets('holds still while the app is in the background', (
      tester,
    ) async {
      await tester.pumpWidget(buildHalo());
      await tester.pump(const Duration(milliseconds: 500));
      final parts = tester.elementList(
        find.descendant(
          of: find.byType(SupporterHaloWings),
          matching: find.byType(AnimatedBuilder),
        ),
      );
      expect(parts, isNotEmpty);

      moveAppTo(tester, const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        // The view can go away while the engine stays up.
        AppLifecycleState.detached,
      ]);
      await tester.binding.delayed(const Duration(seconds: 1));
      // No frames are drawn in the background, so a halo still stepping
      // shows as parts waiting to rebuild.
      expect(parts.where((part) => part.dirty), isEmpty);

      moveAppTo(tester, const [AppLifecycleState.resumed]);
      await tester.pump();
      await tester.binding.delayed(ambientMotionLongestStepGap);
      expect(tester.binding.hasScheduledFrame, isTrue);
    });

    testWidgets('holds still while scrolled out of view', (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SizedBox(
            height: 400,
            // Not a ListView: it would unmount the halo once it scrolled
            // away, and this test is about a halo that stays mounted.
            child: SingleChildScrollView(
              controller: scroll,
              child: const Column(
                children: [
                  SupporterHaloWings(
                    avatarSize: 144,
                    avatar: SizedBox.square(dimension: 144),
                  ),
                  SizedBox(height: 2000),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.binding.delayed(ambientMotionLongestStepGap);
      expect(tester.binding.hasScheduledFrame, isTrue);
      await tester.pump();

      scroll.jumpTo(1000);
      await tester.pump();
      await tester.pump();
      await tester.binding.delayed(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(tester.binding.hasScheduledFrame, isFalse);

      scroll.jumpTo(0);
      await tester.pump();
      await tester.pump();
      await tester.binding.delayed(ambientMotionLongestStepGap);
      expect(tester.binding.hasScheduledFrame, isTrue);
    });

    testWidgets('holds still while tickers are muted', (tester) async {
      await tester.pumpWidget(buildHalo(tickersEnabled: false));
      await tester.pump();
      final before = wingPose(tester);

      await tester.binding.delayed(const Duration(seconds: 1));
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(wingPose(tester), equals(before));

      await tester.pumpWidget(buildHalo());
      await tester.pump(const Duration(milliseconds: 500));
      expect(wingPose(tester), isNot(equals(before)));
    });
  });
}
