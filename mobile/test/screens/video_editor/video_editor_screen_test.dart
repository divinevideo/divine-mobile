import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/video_editor/video_editor_screen.dart';
import 'package:openvine/ui/adaptive_layout.dart';

void main() {
  group('editorRecorderRoute', () {
    const editorKey = Key('editor');
    const recorderKey = Key('recorder');

    Future<void> pushRecorder(WidgetTester tester) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ColoredBox(key: editorKey, color: Color(0xFFFFFFFF)),
        ),
      );
      navigatorKey.currentState!.push<bool>(
        editorRecorderRoute(
          const ColoredBox(key: recorderKey, color: Color(0xFF000000)),
        ),
      );
    }

    testWidgets('fades the recorder in while it slides up over the editor', (
      tester,
    ) async {
      await pushRecorder(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final fade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.byKey(recorderKey),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(fade.opacity.value, allOf(greaterThan(0), lessThan(1)));
      expect(tester.getTopLeft(find.byKey(recorderKey)).dy, greaterThan(0));
    });

    testWidgets('stays open when tapped above the recorder still sliding up', (
      tester,
    ) async {
      await pushRecorder(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.getTopLeft(find.byKey(recorderKey)).dy, greaterThan(20));

      await tester.tapAt(const Offset(20, 10));
      await tester.pumpAndSettle();

      expect(find.byKey(recorderKey), findsOneWidget);
    });

    testWidgets('keeps painting the editor while the recorder fades in', (
      tester,
    ) async {
      await pushRecorder(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byKey(recorderKey), findsOneWidget);
      expect(find.byKey(editorKey), findsOneWidget);
    });

    testWidgets('stops painting the editor once the recorder covers it', (
      tester,
    ) async {
      await pushRecorder(tester);
      await tester.pumpAndSettle();

      expect(find.byKey(recorderKey), findsOneWidget);
      expect(find.byKey(editorKey), findsNothing);
      expect(find.byKey(editorKey, skipOffstage: false), findsOneWidget);
    });

    testWidgets('keeps the recorder in portrait over a sideways editor', (
      tester,
    ) async {
      await pushRecorder(tester);
      await tester.pumpAndSettle();

      expect(
        find.ancestor(
          of: find.byKey(recorderKey),
          matching: find.byType(PortraitOrientationLock),
        ),
        findsOneWidget,
      );
    });
  });
}
