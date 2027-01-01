import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_selection_tile.dart';

void main() {
  group(VideoMetadataSelectionTile, () {
    Widget buildWidget({
      String semanticsLabel = 'Select option',
      String labelText = 'Label',
      String value = 'Value',
      VoidCallback? onTap,
    }) {
      return MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: VideoMetadataSelectionTile(
            icon: .hourglass,
            semanticsLabel: semanticsLabel,
            labelText: labelText,
            value: value,
            onTap: onTap,
          ),
        ),
      );
    }

    testWidgets('renders $VideoMetadataSelectionTile', (tester) async {
      await tester.pumpWidget(buildWidget());

      expect(find.byType(VideoMetadataSelectionTile), findsOneWidget);
    });

    testWidgets('displays labelText in $DivineTextField', (tester) async {
      await tester.pumpWidget(buildWidget(labelText: 'Expiration'));

      expect(
        find.byWidgetPredicate(
          (w) => w is DivineTextField && w.labelText == 'Expiration',
        ),
        findsOneWidget,
      );
    });

    testWidgets('displays value as text', (tester) async {
      await tester.pumpWidget(buildWidget(value: '1 week'));

      expect(find.text('1 week'), findsOneWidget);
    });

    testWidgets('renders its icon in front of the text', (tester) async {
      await tester.pumpWidget(buildWidget(value: '1 week'));

      final icon = find.byWidgetPredicate(
        (w) => w is DivineIcon && w.icon == DivineIconName.hourglass,
      );
      expect(icon, findsOneWidget);
      expect(
        tester.getTopRight(icon).dx,
        lessThan(tester.getTopLeft(find.text('1 week')).dx),
      );
    });

    testWidgets('renders caret down icon', (tester) async {
      await tester.pumpWidget(buildWidget(onTap: () {}));

      expect(
        find.byWidgetPredicate(
          (w) => w is DivineIcon && w.icon == DivineIconName.caretDown,
        ),
        findsOneWidget,
      );
    });

    testWidgets('has semantics button with semanticsLabel', (tester) async {
      await tester.pumpWidget(
        buildWidget(semanticsLabel: 'Select expiration', onTap: () {}),
      );

      expect(
        tester.getSemantics(find.byType(VideoMetadataSelectionTile)),
        matchesSemantics(
          isButton: true,
          hasTapAction: true,
          label: 'Select expiration',
          value: 'Value',
        ),
      );
    });

    testWidgets('calls onTap when tapped', (tester) async {
      var tapped = false;
      await tester.pumpWidget(buildWidget(onTap: () => tapped = true));

      await tester.tap(find.byType(VideoMetadataSelectionTile));
      await tester.pump();

      expect(tapped, isTrue);
    });

    testWidgets('only shows the value when onTap is null', (tester) async {
      await tester.pumpWidget(buildWidget(semanticsLabel: 'Series'));

      await tester.tap(find.byType(VideoMetadataSelectionTile));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(
        find.byWidgetPredicate(
          (w) => w is DivineIcon && w.icon == DivineIconName.caretDown,
        ),
        findsNothing,
      );
      expect(
        tester.getSemantics(find.byType(VideoMetadataSelectionTile)),
        matchesSemantics(label: 'Series', value: 'Value'),
      );
    });

    testWidgets('updates displayed value when value prop changes', (
      tester,
    ) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoMetadataSelectionTile(
              key: key,
              icon: .hourglass,
              semanticsLabel: 'Select option',
              labelText: 'Label',
              value: 'Old value',
            ),
          ),
        ),
      );

      expect(find.text('Old value'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoMetadataSelectionTile(
              key: key,
              icon: .hourglass,
              semanticsLabel: 'Select option',
              labelText: 'Label',
              value: 'New value',
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('New value'), findsOneWidget);
      expect(find.text('Old value'), findsNothing);
    });
  });
}
