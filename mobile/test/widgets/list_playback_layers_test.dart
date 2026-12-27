// ABOUTME: Tests that a list page keeps its place behind the player opened
// ABOUTME: from it, and is not built before it first shows.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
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

    testWidgets('builds the list only once a page that opens in its player '
        'leaves it', (tester) async {
      await tester.pumpWidget(buildSubject(isPlaying: true));
      expect(find.byType(ListView, skipOffstage: false), findsNothing);

      await tester.pumpWidget(buildSubject(isPlaying: false));
      expect(find.text('Row 0'), findsOneWidget);
    });
  });
}
