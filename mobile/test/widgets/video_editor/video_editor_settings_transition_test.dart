// ABOUTME: Tests for VideoEditorSettingsTransition: the switch between a
// ABOUTME: sub-editor's picker and its settings, and the settings' cascade.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_editor/video_editor_settings_panel.dart';
import 'package:openvine/widgets/video_editor/video_editor_settings_transition.dart';

void main() {
  group(VideoEditorSettingsTransition, () {
    late ScrollController pickerController;
    late FocusNode pickerFocus;
    late FocusNode settingsFocus;
    late int pickerTaps;
    late bool? pickerTickersEnabled;

    setUp(() {
      pickerController = ScrollController();
      pickerFocus = FocusNode();
      settingsFocus = FocusNode();
      pickerTaps = 0;
      pickerTickersEnabled = null;
    });

    tearDown(() {
      pickerController.dispose();
      pickerFocus.dispose();
      settingsFocus.dispose();
    });

    Widget buildWidget({
      required bool showsSettings,
      bool reduceMotion = false,
    }) {
      return MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Directionality(
          textDirection: .ltr,
          child: VideoEditorSettingsTransition(
            showsSettings: showsSettings,
            picker: Builder(
              builder: (context) {
                pickerTickersEnabled = TickerMode.valuesOf(context).enabled;
                return GestureDetector(
                  behavior: .opaque,
                  onTap: () => pickerTaps++,
                  child: Focus(
                    focusNode: pickerFocus,
                    child: ListView(
                      controller: pickerController,
                      children: [
                        for (var i = 0; i < 50; i++)
                          SizedBox(height: 50, child: Text('Item $i')),
                      ],
                    ),
                  ),
                );
              },
            ),
            settings: Focus(
              focusNode: settingsFocus,
              child: const Column(
                children: [
                  VideoEditorSettingsEntrance(order: 0, child: Text('Header')),
                  VideoEditorSettingsEntrance(order: 3, child: Text('Card')),
                ],
              ),
            ),
          ),
        ),
      );
    }

    /// The opacity the [VideoEditorSettingsEntrance] around [text] gives it,
    /// the nearest of the [Opacity]s above it.
    double opacityOf(WidgetTester tester, String text) => tester
        .widget<Opacity>(
          find
              .ancestor(of: find.text(text), matching: find.byType(Opacity))
              .first,
        )
        .opacity;

    group('switching', () {
      testWidgets('shows the settings in place of the picker, and the picker '
          'again once they close', (tester) async {
        await tester.pumpWidget(buildWidget(showsSettings: false));

        expect(find.text('Item 0'), findsOneWidget);
        expect(find.text('Header'), findsNothing);

        await tester.pumpWidget(buildWidget(showsSettings: true));
        await tester.pumpAndSettle();

        expect(find.text('Header'), findsOneWidget);
        expect(find.text('Item 0'), findsNothing);

        await tester.pumpWidget(buildWidget(showsSettings: false));
        await tester.pumpAndSettle();

        expect(find.text('Item 0'), findsOneWidget);
        expect(find.text('Header'), findsNothing);
      });

      testWidgets('brings the picker back scrolled to where it was left', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(showsSettings: false));
        pickerController.jumpTo(400);
        await tester.pump();

        await tester.pumpWidget(buildWidget(showsSettings: true));
        await tester.pumpAndSettle();
        await tester.pumpWidget(buildWidget(showsSettings: false));
        await tester.pumpAndSettle();

        expect(pickerController.offset, 400);
        expect(find.text('Item 8'), findsOneWidget);
      });

      testWidgets("pauses the picker's tickers while the settings show", (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(showsSettings: false));
        expect(pickerTickersEnabled, isTrue);

        await tester.pumpWidget(buildWidget(showsSettings: true));
        await tester.pumpAndSettle();

        expect(pickerTickersEnabled, isFalse);

        await tester.pumpWidget(buildWidget(showsSettings: false));
        await tester.pumpAndSettle();

        expect(pickerTickersEnabled, isTrue);
      });

      testWidgets('takes no taps on the picker once the settings are on '
          'their way', (tester) async {
        await tester.pumpWidget(buildWidget(showsSettings: false));
        await tester.tap(find.text('Item 2'));
        expect(pickerTaps, 1);

        await tester.pumpWidget(buildWidget(showsSettings: true));
        // The motion starts the frame after the settings are built.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));
        expect(find.text('Item 2'), findsOneWidget);
        await tester.tap(find.text('Item 2'), warnIfMissed: false);

        expect(pickerTaps, 1);
      });

      testWidgets('leaves the side it is leaving out of semantics', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(showsSettings: false));
        expect(find.semantics.byLabel('Item 0'), findsOne);

        await tester.pumpWidget(buildWidget(showsSettings: true));
        // The motion starts the frame after the settings are built.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));
        expect(find.text('Item 0'), findsOneWidget);
        expect(find.semantics.byLabel('Item 0'), findsNothing);

        await tester.pumpAndSettle();
        final header = find.semantics.byLabel(RegExp('Header'));
        expect(header, findsOne);
        await tester.pumpWidget(buildWidget(showsSettings: false));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));
        expect(find.text('Header'), findsOneWidget);
        expect(header, findsNothing);
      });

      testWidgets('keeps the keyboard focus to the side the switch is heading '
          'to', (tester) async {
        await tester.pumpWidget(buildWidget(showsSettings: false));
        pickerFocus.requestFocus();
        await tester.pump();
        expect(pickerFocus.hasFocus, isTrue);

        await tester.pumpWidget(buildWidget(showsSettings: true));
        await tester.pump();
        expect(pickerFocus.hasFocus, isFalse);

        await tester.pumpAndSettle();
        pickerFocus.requestFocus();
        settingsFocus.requestFocus();
        await tester.pump();
        expect(pickerFocus.canRequestFocus, isFalse);
        expect(settingsFocus.hasFocus, isTrue);

        await tester.pumpWidget(buildWidget(showsSettings: false));
        await tester.pump();
        expect(settingsFocus.hasFocus, isFalse);
        expect(pickerFocus.canRequestFocus, isTrue);
      });

      testWidgets('starts the motion from the picker however long the frame '
          'building the settings takes', (tester) async {
        await tester.pumpWidget(buildWidget(showsSettings: false));

        await tester.pumpWidget(buildWidget(showsSettings: true));
        // The next frame comes late, as after a slow build.
        await tester.pump(const Duration(milliseconds: 120));

        expect(opacityOf(tester, 'Item 0'), 1);
        expect(opacityOf(tester, 'Header'), 0);

        await tester.pump(const Duration(milliseconds: 50));

        expect(opacityOf(tester, 'Item 0'), lessThan(1));
      });

      testWidgets('turns round to the picker when toggled back halfway', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(showsSettings: false));
        pickerController.jumpTo(200);
        await tester.pump();

        await tester.pumpWidget(buildWidget(showsSettings: true));
        // The motion starts the frame after the settings are built.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expect(find.text('Header'), findsOneWidget);
        expect(opacityOf(tester, 'Header'), greaterThan(0));

        await tester.pumpWidget(buildWidget(showsSettings: false));
        await tester.pumpAndSettle();

        expect(find.text('Header'), findsNothing);
        expect(find.text('Item 4'), findsOneWidget);
        expect(pickerController.offset, 200);
      });

      testWidgets('keeps its speed when toggled back halfway', (tester) async {
        await tester.pumpWidget(buildWidget(showsSettings: false));
        await tester.pumpWidget(buildWidget(showsSettings: true));
        // The motion starts the frame after the settings are built.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        final before = opacityOf(tester, 'Header');

        await tester.pumpWidget(buildWidget(showsSettings: false));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 10));

        // Still on its way in, slowing down before it turns round.
        expect(opacityOf(tester, 'Header'), greaterThan(before));
      });

      testWidgets('switches at once under reduced motion', (tester) async {
        await tester.pumpWidget(
          buildWidget(showsSettings: false, reduceMotion: true),
        );

        await tester.pumpWidget(
          buildWidget(showsSettings: true, reduceMotion: true),
        );

        expect(tester.hasRunningAnimations, isFalse);
        expect(find.text('Item 0'), findsNothing);
        expect(opacityOf(tester, 'Header'), 1);
        expect(opacityOf(tester, 'Card'), 1);

        await tester.pumpWidget(
          buildWidget(showsSettings: false, reduceMotion: true),
        );

        expect(tester.hasRunningAnimations, isFalse);
        expect(find.text('Header'), findsNothing);
        expect(find.text('Item 0'), findsOneWidget);
      });
    });

    group(VideoEditorSettingsEntrance, () {
      testWidgets('brings the parts of the settings in one after another', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(showsSettings: false));

        await tester.pumpWidget(buildWidget(showsSettings: true));
        // The motion starts the frame after the settings are built.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));

        final header = opacityOf(tester, 'Header');
        expect(header, greaterThan(0));
        expect(opacityOf(tester, 'Card'), lessThan(header));

        await tester.pumpAndSettle();

        expect(opacityOf(tester, 'Header'), 1);
        expect(opacityOf(tester, 'Card'), 1);
      });

      testWidgets('brings in the header, then each card of a '
          '$VideoEditorSettingsPanel', (tester) async {
        Widget buildPanel({required bool showsSettings}) => MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoEditorSettingsTransition(
              showsSettings: showsSettings,
              picker: const SizedBox.expand(),
              settings: VideoEditorSettingsPanel(
                title: 'Title',
                onBack: () {},
                children: const [Text('First'), Text('Second')],
              ),
            ),
          ),
        );
        await tester.pumpWidget(buildPanel(showsSettings: false));

        await tester.pumpWidget(buildPanel(showsSettings: true));
        // The motion starts the frame after the settings are built.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));

        final first = opacityOf(tester, 'First');
        expect(first, lessThan(opacityOf(tester, 'Title')));
        expect(opacityOf(tester, 'Second'), lessThan(first));
      });

      testWidgets('shows its part as it is outside a transition', (
        tester,
      ) async {
        await tester.pumpWidget(
          const Directionality(
            textDirection: .ltr,
            child: VideoEditorSettingsEntrance(order: 2, child: Text('Card')),
          ),
        );

        expect(find.text('Card'), findsOneWidget);
        expect(
          find.ancestor(of: find.text('Card'), matching: find.byType(Opacity)),
          findsNothing,
        );
      });
    });
  });
}
