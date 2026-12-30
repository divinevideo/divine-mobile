import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/utils/when_widgets_unlocked.dart';

void main() {
  group('whenWidgetsUnlocked', () {
    testWidgets('runs the change at once between frames', (tester) async {
      var hasRun = false;
      whenWidgetsUnlocked(() => hasRun = true);
      expect(hasRun, isTrue);
    });

    testWidgets('waits for the end of a frame that is being built', (
      tester,
    ) async {
      final log = <String>[];
      await tester.pumpWidget(
        Builder(
          builder: (_) {
            whenWidgetsUnlocked(() => log.add('change'));
            log.add('built');
            return const SizedBox.shrink();
          },
        ),
      );
      expect(log, ['built', 'change']);
    });
  });
}
