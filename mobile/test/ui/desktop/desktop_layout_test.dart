// ABOUTME: Tests for where the desktop layout applies and how the tree below
// ABOUTME: learns whether it is drawn

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/ui/desktop/desktop_layout.dart';

void main() {
  group('isDesktopLayoutPlatform', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    for (final platform in [
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
    ]) {
      test('offers the desktop layout on $platform', () {
        debugDefaultTargetPlatformOverride = platform;

        expect(isDesktopLayoutPlatform, isTrue);
      });
    }

    for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
      test('keeps the large-screen layouts on $platform', () {
        debugDefaultTargetPlatformOverride = platform;

        expect(isDesktopLayoutPlatform, isFalse);
      });
    }
  });

  group('desktopLayoutFits', () {
    test('fits a window at the minimum width', () {
      expect(
        desktopLayoutFits(
          const Size(DesktopLayoutMetrics.minWindowWidth, 700),
        ),
        isTrue,
      );
    });

    test('does not fit a window one pixel narrower', () {
      expect(
        desktopLayoutFits(
          const Size(DesktopLayoutMetrics.minWindowWidth - 1, 1200),
        ),
        isFalse,
      );
    });

    test('the smallest desktop window fits the layout', () {
      expect(desktopLayoutFits(DesktopLayoutMetrics.minWindowSize), isTrue);
    });
  });

  group(DesktopLayoutScope, () {
    testWidgets('reads as inactive where no frame is above', (tester) async {
      late bool isActive;
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            isActive = DesktopLayoutScope.isActiveOf(context);
            return const SizedBox();
          },
        ),
      );

      expect(isActive, isFalse);
    });

    testWidgets('rebuilds what reads it when the layout turns on', (
      tester,
    ) async {
      final readings = <bool>[];
      final reader = Builder(
        builder: (context) {
          readings.add(DesktopLayoutScope.isActiveOf(context));
          return const SizedBox();
        },
      );

      await tester.pumpWidget(
        DesktopLayoutScope(isActive: false, child: reader),
      );
      await tester.pumpWidget(
        DesktopLayoutScope(isActive: true, child: reader),
      );

      expect(readings, equals([false, true]));
    });
  });
}
