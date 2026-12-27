// ABOUTME: Tests that a list page keeps its place behind the player opened
// ABOUTME: from it, and is not built before it first shows.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/list_playback_layers.dart';

void main() {
  group(ListPlaybackLayers, () {
    Widget buildSubject({required bool isPlaying}) => Directionality(
      textDirection: TextDirection.ltr,
      child: ListPlaybackLayers(
        list: ListView.builder(
          itemExtent: 100,
          itemCount: 100,
          itemBuilder: (_, index) => Text('Row $index'),
        ),
        player: isPlaying ? const Text('Player') : null,
      ),
    );

    testWidgets('returns to where the list was scrolled', (tester) async {
      await tester.pumpWidget(buildSubject(isPlaying: false));
      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(find.text('Row 20'), findsOneWidget);

      await tester.pumpWidget(buildSubject(isPlaying: true));
      expect(find.text('Player'), findsOneWidget);
      expect(find.text('Row 20'), findsNothing);

      await tester.pumpWidget(buildSubject(isPlaying: false));
      expect(find.text('Player'), findsNothing);
      expect(find.text('Row 20'), findsOneWidget);
      expect(find.text('Row 0'), findsNothing);
    });

    testWidgets('keeps a hero of the hidden list out of a route change', (
      tester,
    ) async {
      final navigator = GlobalKey<NavigatorState>();
      Widget app({required bool isPlaying}) => MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        navigatorKey: navigator,
        home: ListPlaybackLayers(
          list: const Hero(tag: 'message', child: Text('List')),
          player: isPlaying
              ? const Hero(tag: 'message', child: Text('Player'))
              : null,
        ),
      );
      await tester.pumpWidget(app(isPlaying: false));
      await tester.pumpWidget(app(isPlaying: true));

      navigator.currentState!.push(
        PageRouteBuilder<void>(pageBuilder: (_, _, _) => const Text('Next')),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Next'), findsOneWidget);
    });

    testWidgets('builds the list only once a page that opens in its player '
        'leaves it', (tester) async {
      await tester.pumpWidget(buildSubject(isPlaying: true));
      expect(find.byType(ListView, skipOffstage: false), findsNothing);

      await tester.pumpWidget(buildSubject(isPlaying: false));
      expect(find.text('Row 0'), findsOneWidget);
    });
  });
}
