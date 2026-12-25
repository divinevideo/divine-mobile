// ABOUTME: Tests for the replace and remove buttons floating over the selected
// ABOUTME: cell of the split-screen layout

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_editor/split_screen_layout/split_screen_cell_actions.dart';

void main() {
  group(SplitScreenCellActions, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    const frame = Size(270, 480);
    late int replaced;
    late int removed;

    setUp(() {
      replaced = 0;
      removed = 0;
    });

    Future<void> pump(
      WidgetTester tester,
      Rect cell, {
      bool isWindow = false,
      bool isHidden = false,
    }) => tester.pumpWidget(
      MaterialApp(
        theme: VineTheme.theme,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Align(
          alignment: .topLeft,
          child: SizedBox.fromSize(
            size: frame,
            child: Stack(
              children: [
                SplitScreenCellActions(
                  cell: cell,
                  frame: frame,
                  isWindow: isWindow,
                  isHidden: isHidden,
                  onReplace: () => replaced++,
                  onRemove: () => removed++,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    Finder replace() =>
        find.bySemanticsLabel(l10n.videoEditorLayoutReplaceClipLabel);
    Finder remove() =>
        find.bySemanticsLabel(l10n.videoEditorLayoutRemoveClipLabel);

    testWidgets('replaces and removes the clip', (tester) async {
      await pump(tester, Offset.zero & frame);

      await tester.tap(replace());
      expect((replaced, removed), (1, 0));
      await tester.tap(remove());
      expect((replaced, removed), (1, 1));
    });

    testWidgets('replaces and removes the clip with the keyboard', (
      tester,
    ) async {
      await pump(tester, Offset.zero & frame);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect((replaced, removed), (1, 0));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect((replaced, removed), (1, 1));
    });

    testWidgets('puts the buttons side by side in a wide cell and one above '
        'the other in a narrow one', (tester) async {
      await pump(tester, const Rect.fromLTWH(0, 240, 270, 240));
      expect(tester.getCenter(remove()).dy, tester.getCenter(replace()).dy);

      await pump(tester, const Rect.fromLTWH(67.5, 0, 67.5, 480));
      expect(tester.getCenter(remove()).dx, tester.getCenter(replace()).dx);
      expect(
        tester.getCenter(remove()).dy,
        greaterThan(tester.getCenter(replace()).dy),
      );
    });

    for (final (corner, cell) in [
      ('top left', const Rect.fromLTWH(11, 11, 76, 76)),
      ('bottom right', const Rect.fromLTWH(183, 393, 76, 76)),
    ]) {
      testWidgets('puts full-size buttons next to a small $corner window, '
          'inside the frame', (tester) async {
        await pump(tester, cell, isWindow: true);

        for (final button in [replace(), remove()]) {
          final rect = tester.getRect(button);
          expect(rect.size, const Size.square(48));
          expect(rect.overlaps(cell), isFalse);
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.top, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(frame.width));
          expect(rect.bottom, lessThanOrEqualTo(frame.height));
        }
      });
    }

    testWidgets('leaves a cell they would cover whole free to tap', (
      tester,
    ) async {
      // The top left of three over one, in a square video on a small phone.
      const cell = Rect.fromLTWH(20, 20, 55, 55);
      await pump(tester, cell);

      for (final button in [replace(), remove()]) {
        final rect = tester.getRect(button);
        expect(rect.size, const Size.square(48));
        expect(rect.overlaps(cell), isFalse);
      }
    });

    testWidgets('takes no taps while hidden', (tester) async {
      await pump(tester, Offset.zero & frame);
      final button = tester.getCenter(replace());

      await pump(tester, Offset.zero & frame, isHidden: true);
      await tester.pumpAndSettle();
      await tester.tapAt(button);

      expect(replaced, 0);
      expect(
        find.semantics.byLabel(l10n.videoEditorLayoutReplaceClipLabel),
        findsNothing,
      );
    });
  });
}
