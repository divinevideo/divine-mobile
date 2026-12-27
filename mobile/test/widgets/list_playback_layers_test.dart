// ABOUTME: Tests that a list page keeps its place behind the player opened
// ABOUTME: from it, and is not built before it first shows.

import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/list_playback_layers.dart';

/// Counts the frames an animation of the list runs for.
class _Animation extends StatefulWidget {
  const _Animation({required this.onTick});

  final VoidCallback onTick;

  @override
  State<_Animation> createState() => _AnimationState();
}

class _AnimationState extends State<_Animation>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) => widget.onTick());

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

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

    testWidgets('keeps keyboard focus out of the hidden list', (tester) async {
      final control = FocusNode();
      addTearDown(control.dispose);
      Future<void> pumpAndFocus({required bool isPlaying}) async {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: ListPlaybackLayers(
              list: Focus(focusNode: control, child: const Text('Control')),
              player: isPlaying ? const Text('Player') : null,
            ),
          ),
        );
        control.requestFocus();
        await tester.pump();
      }

      await pumpAndFocus(isPlaying: false);
      expect(control.hasFocus, isTrue);

      await pumpAndFocus(isPlaying: true);
      expect(control.hasFocus, isFalse);

      await pumpAndFocus(isPlaying: false);
      expect(control.hasFocus, isTrue);
    });

    testWidgets('pauses the animations of the hidden list', (tester) async {
      var ticks = 0;
      Future<int> ticksWhile({required bool isPlaying}) async {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: ListPlaybackLayers(
              list: _Animation(onTick: () => ticks++),
              player: isPlaying ? const Text('Player') : null,
            ),
          ),
        );
        final before = ticks;
        for (var frame = 0; frame < 5; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        return ticks - before;
      }

      expect(await ticksWhile(isPlaying: false), greaterThan(0));
      expect(await ticksWhile(isPlaying: true), 0);
      expect(await ticksWhile(isPlaying: false), greaterThan(0));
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
