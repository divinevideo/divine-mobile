// ABOUTME: Tests for DmSendFlightScope, DmSendFlightTarget and its bounds: a
// ABOUTME: sent picture flies to its bubble and fades into it as it lands.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_send_flight.dart';

void main() {
  group(DmSendFlightScope, () {
    const from = Rect.fromLTWH(0, 0, 40, 40);
    late GlobalKey<DmSendFlightScopeState> scopeKey;
    late ValueNotifier<bool> showTarget;

    setUp(() {
      scopeKey = GlobalKey<DmSendFlightScopeState>();
      showTarget = ValueNotifier(false);
    });

    tearDown(() => showTarget.dispose());

    Future<void> pumpScope(
      WidgetTester tester, {
      bool reduceMotion = false,
    }) => tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reduceMotion),
          child: child!,
        ),
        home: DmSendFlightScope(
          key: scopeKey,
          child: Align(
            alignment: Alignment.bottomRight,
            child: ValueListenableBuilder<bool>(
              valueListenable: showTarget,
              builder: (_, show, _) => show
                  ? const DmSendFlightTarget(
                      flightKey: 'clip:1',
                      child: SizedBox.square(
                        dimension: 100,
                        child: Text('bubble'),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );

    void launch() => scopeKey.currentState!.launch(
      key: 'clip:1',
      from: from,
      picture: const Text('picture'),
    );

    double bubbleOpacity(WidgetTester tester) => _opacityOf(tester, 'bubble');

    testWidgets('flies the picture to its bubble, which shows once it lands', (
      tester,
    ) async {
      await pumpScope(tester);

      launch();
      showTarget.value = true;
      await tester.pump();
      expect(bubbleOpacity(tester), equals(0));
      expect(find.text('picture'), findsOneWidget);

      await tester.pump(DmSendFlightScopeState.flightDuration ~/ 2);
      final halfway = tester.getTopLeft(find.text('picture'));
      expect(halfway.dx, greaterThan(from.left));
      expect(halfway.dy, greaterThan(from.top));

      await tester.pumpAndSettle();
      expect(find.text('picture'), findsNothing);
      expect(bubbleOpacity(tester), equals(1));
    });

    testWidgets('flies to a bubble that showed before the picture left', (
      tester,
    ) async {
      await pumpScope(tester);
      showTarget.value = true;
      await tester.pump();
      expect(bubbleOpacity(tester), equals(1));

      launch();
      await tester.pump();
      expect(bubbleOpacity(tester), equals(0));
      expect(find.text('picture'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.text('picture'), findsNothing);
      expect(bubbleOpacity(tester), equals(1));
    });

    testWidgets('keeps the bubble hidden until the picture covers it', (
      tester,
    ) async {
      await pumpScope(tester);
      launch();
      showTarget.value = true;
      await tester.pump();

      // Almost there: a bubble showing now would sit beside the picture.
      await tester.pump(DmSendFlightScopeState.flightDuration * 0.85);
      expect(
        tester.getRect(find.text('picture')),
        isNot(equals(tester.getRect(find.byType(DmSendFlightTarget)))),
      );
      expect(bubbleOpacity(tester), equals(0));
      expect(_opacityOf(tester, 'picture'), equals(1));

      await tester.pumpAndSettle();
    });

    testWidgets(
      'shows the bubble under the picture where it lands, then fades the '
      'picture away',
      (tester) async {
        await pumpScope(tester);
        launch();
        showTarget.value = true;
        await tester.pump();

        await tester.pump(
          DmSendFlightScopeState.flightDuration +
              const Duration(milliseconds: 1),
        );
        expect(
          tester.getRect(find.text('picture')),
          equals(tester.getRect(find.byType(DmSendFlightTarget))),
        );
        expect(bubbleOpacity(tester), equals(1));
        expect(_opacityOf(tester, 'picture'), greaterThan(0.9));

        await tester.pump(DmSendFlightScopeState.landingDuration ~/ 2);
        expect(bubbleOpacity(tester), equals(1));
        expect(_opacityOf(tester, 'picture'), inExclusiveRange(0, 1));

        await tester.pumpAndSettle();
        expect(find.text('picture'), findsNothing);
        expect(bubbleOpacity(tester), equals(1));
      },
    );

    testWidgets('fades the picture where it waits when no bubble shows', (
      tester,
    ) async {
      await pumpScope(tester);

      launch();
      await tester.pump();
      expect(find.text('picture'), findsOneWidget);

      await tester.pump(DmSendFlightScopeState.arrivalTimeout);
      await tester.pumpAndSettle();
      expect(find.text('picture'), findsNothing);
    });

    testWidgets('shows a bubble at once that no picture flies to', (
      tester,
    ) async {
      await pumpScope(tester);

      showTarget.value = true;
      await tester.pump();

      expect(bubbleOpacity(tester), equals(1));
      // The window for a picture to follow closes without one.
      await tester.pump(DmSendFlightScopeState.earlyArrivalWindow);
      expect(bubbleOpacity(tester), equals(1));
    });

    testWidgets('ends the flight when its bubble goes before it lands', (
      tester,
    ) async {
      await pumpScope(tester);
      launch();
      showTarget.value = true;
      await tester.pump();

      await tester.pump(DmSendFlightScopeState.flightDuration ~/ 4);
      showTarget.value = false;
      await tester.pump();
      await tester.pump();

      expect(find.text('picture'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('flies nothing under reduced motion', (tester) async {
      await pumpScope(tester, reduceMotion: true);

      launch();
      showTarget.value = true;
      await tester.pump();

      expect(find.text('picture'), findsNothing);
      expect(bubbleOpacity(tester), equals(1));
    });
  });

  group('a message row', () {
    late GlobalKey<DmSendFlightScopeState> scopeKey;
    late ValueNotifier<bool> showRow;

    setUp(() {
      scopeKey = GlobalKey<DmSendFlightScopeState>();
      showRow = ValueNotifier(false);
    });

    tearDown(() => showRow.dispose());

    Future<void> pumpThread(WidgetTester tester) => tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: DmSendFlightScope(
          key: scopeKey,
          child: Align(
            alignment: Alignment.bottomRight,
            child: ValueListenableBuilder<bool>(
              valueListenable: showRow,
              builder: (_, show, _) => show
                  ? const DmSendFlightTarget(
                      flightKey: 'message:hi',
                      canShowFirst: false,
                      child: SizedBox(
                        width: 120,
                        height: 60,
                        child: Text('hi'),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );

    Size rowSize(WidgetTester tester) =>
        tester.getSize(find.byType(DmSendFlightTarget));

    testWidgets('opens up from the bottom when it was just sent', (
      tester,
    ) async {
      await pumpThread(tester);

      scopeKey.currentState!.launch(key: 'message:hi');
      showRow.value = true;
      await tester.pump();
      await tester.pump(DmSendFlightScopeState.flightDuration ~/ 3);

      expect(rowSize(tester).height, inExclusiveRange(0, 60));
      expect(rowSize(tester).width, equals(120));
      expect(_opacityOf(tester, 'hi'), inExclusiveRange(0, 1));

      await tester.pumpAndSettle();
      expect(rowSize(tester), equals(const Size(120, 60)));
      expect(_opacityOf(tester, 'hi'), equals(1));
    });

    testWidgets('shows a row that was not just sent as it is', (tester) async {
      await pumpThread(tester);

      showRow.value = true;
      await tester.pump();

      expect(rowSize(tester), equals(const Size(120, 60)));
      expect(_opacityOf(tester, 'hi'), equals(1));
    });

    testWidgets('leaves a row on screen as it is when one like it is sent', (
      tester,
    ) async {
      await pumpThread(tester);
      showRow.value = true;
      await tester.pump();

      scopeKey.currentState!.launch(key: 'message:hi');
      await tester.pump();
      await tester.pump(DmSendFlightScopeState.flightDuration ~/ 3);

      expect(rowSize(tester), equals(const Size(120, 60)));

      await tester.pump(DmSendFlightScopeState.arrivalTimeout);
      await tester.pumpAndSettle();
    });
  });

  group(DmSendFlightTarget, () {
    testWidgets('lays its child out as without it', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DmSendFlightScope(
            child: Align(
              alignment: Alignment.bottomRight,
              child: DmSendFlightTarget(
                flightKey: 'video',
                child: SizedBox(width: 100, height: 80),
              ),
            ),
          ),
        ),
      );

      expect(
        tester.getSize(find.byType(DmSendFlightTarget)),
        equals(const Size(100, 80)),
      );
    });

    testWidgets('just shows its child without a scope above', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DmSendFlightTarget(flightKey: 'video', child: Text('bubble')),
        ),
      );

      expect(find.text('bubble'), findsOneWidget);
      expect(_opacityOf(tester, 'bubble'), equals(1));
    });
  });

  group(DmSendFlightBounds, () {
    testWidgets('hides a picture where it passes above them', (tester) async {
      final scopeKey = GlobalKey<DmSendFlightScopeState>();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DmSendFlightScope(
            key: scopeKey,
            child: const Column(
              children: [
                SizedBox(height: 100, child: Text('app bar')),
                Expanded(
                  child: DmSendFlightBounds(
                    radius: 32,
                    child: SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      scopeKey.currentState!.launch(
        key: 'video',
        from: const Rect.fromLTWH(0, 500, 40, 40),
        picture: const Text('picture'),
      );
      await tester.pump();

      final clip = tester
          .widgetList<ClipRRect>(
            find.ancestor(
              of: find.text('picture'),
              matching: find.byType(ClipRRect),
            ),
          )
          .singleWhere((clip) => clip.clipper != null);
      final bounds = clip.clipper!.getClip(Size.zero);
      expect(bounds.top, equals(100));
      expect(bounds.bottom, equals(600));
      expect(bounds.tlRadius, equals(const Radius.circular(32)));
      expect(bounds.blRadius, equals(Radius.zero));

      await tester.pump(DmSendFlightScopeState.arrivalTimeout);
      await tester.pumpAndSettle();
    });
  });
}

/// How opaque the nearest fade above [text] draws it.
double _opacityOf(WidgetTester tester, String text) {
  double? opacity;
  tester.element(find.text(text)).visitAncestorElements((ancestor) {
    switch (ancestor.widget) {
      case FadeTransition(opacity: final fade):
        opacity = fade.value;
        return false;
      case Opacity(opacity: final value):
        opacity = value;
        return false;
    }
    return true;
  });
  return opacity!;
}
