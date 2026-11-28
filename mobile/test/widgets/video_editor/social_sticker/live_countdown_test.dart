// ABOUTME: Tests the countdown that counts down every second in the player and
// ABOUTME: on the editor canvas, and how it writes the time left.

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_editor/social_sticker/live_countdown.dart';

/// What the countdown shows for its date in these tests.
const _date = 'date';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group('countdownTimeLeft', () {
    test('writes whole days before the hours, minutes and seconds', () {
      expect(
        countdownTimeLeft(
          l10n,
          const Duration(days: 12, hours: 4, minutes: 3, seconds: 9),
        ),
        equals('12 days 04:03:09'),
      );
      expect(
        countdownTimeLeft(l10n, const Duration(days: 1, minutes: 1)),
        equals('1 day 00:01:00'),
      );
    });

    test('leaves the days out on the last day', () {
      expect(
        countdownTimeLeft(l10n, const Duration(hours: 23, seconds: 59)),
        equals('23:00:59'),
      );
    });
  });

  group(LiveCountdown, () {
    Future<void> pump(
      WidgetTester tester, {
      required DateTime? end,
      ValueListenable<bool>? showDate,
      bool tickersEnabled = true,
    }) => tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: TickerMode(
          enabled: tickersEnabled,
          child: LiveCountdown(
            end: end,
            showDate: showDate,
            builder: (_, timeLeft) => Text(timeLeft ?? _date),
          ),
        ),
      ),
    );

    group('renders', () {
      testWidgets('the time left, one second less every second', (
        tester,
      ) async {
        final end = clock.now().add(
          const Duration(days: 1, hours: 2, minutes: 3, seconds: 5),
        );
        await pump(tester, end: end);

        expect(find.text('1 day 02:03:05'), findsOneWidget);

        await tester.pump(const Duration(seconds: 1));
        expect(find.text('1 day 02:03:04'), findsOneWidget);

        await tester.pump(const Duration(seconds: 2));
        expect(find.text('1 day 02:03:02'), findsOneWidget);
      });

      testWidgets('stops ticking with muted tickers and catches up on return', (
        tester,
      ) async {
        final end = clock.now().add(const Duration(seconds: 10));
        await pump(tester, end: end);
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('00:00:09'), findsOneWidget);

        await pump(tester, end: end, tickersEnabled: false);
        await tester.pump(const Duration(seconds: 3));
        expect(find.text('00:00:09'), findsOneWidget);

        await pump(tester, end: end);
        expect(find.text('00:00:06'), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('00:00:05'), findsOneWidget);
      });

      testWidgets('refreshes the countdown as a muted page enters view', (
        tester,
      ) async {
        final end = clock.now().add(const Duration(seconds: 10));
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PageView(
              scrollDirection: Axis.vertical,
              allowImplicitScrolling: true,
              children: [
                const SizedBox.expand(),
                // A feed neighbour: built ahead of the swipe, tickers muted
                // until it becomes the current page.
                TickerMode(
                  enabled: false,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: LiveCountdown(
                      end: end,
                      builder: (_, timeLeft) => Text(timeLeft ?? _date),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        final offscreenCountdown = find.text('00:00:10', skipOffstage: false);
        expect(offscreenCountdown, findsOneWidget);
        final viewport = tester.getRect(find.byType(PageView));
        expect(viewport.overlaps(tester.getRect(offscreenCountdown)), isFalse);

        await tester.pump(const Duration(seconds: 4));
        final swipe = await tester.startGesture(const Offset(400, 500));
        await swipe.moveBy(const Offset(0, -40));
        await swipe.moveBy(const Offset(0, -200));
        await tester.pump();

        final visibleCountdown = find.text('00:00:06');
        expect(visibleCountdown, findsOneWidget);
        expect(viewport.contains(tester.getCenter(visibleCountdown)), isTrue);
        await swipe.up();
        await tester.pumpAndSettle();
      });

      testWidgets('cancels timer callbacks while the app is backgrounded', (
        tester,
      ) async {
        Future<void> setLifecycle(AppLifecycleState state) =>
            tester.binding.defaultBinaryMessenger.handlePlatformMessage(
              SystemChannels.lifecycle.name,
              SystemChannels.lifecycle.codec.encodeMessage(state.toString()),
              (_) {},
            );
        await setLifecycle(AppLifecycleState.resumed);
        addTearDown(() => setLifecycle(AppLifecycleState.resumed));
        var ticks = 0;
        final end = clock.now().add(const Duration(seconds: 10));
        await runZoned(
          () async {
            await pump(tester, end: end);
            await tester.pump(const Duration(seconds: 1));
            expect(ticks, 1);

            await setLifecycle(AppLifecycleState.paused);
            await tester.pump(const Duration(seconds: 3));
            expect(ticks, 1);

            await setLifecycle(AppLifecycleState.resumed);
            await tester.pump();
            expect(find.text('00:00:06'), findsOneWidget);
            await tester.pump(const Duration(seconds: 1));
            expect(ticks, 2);
          },
          zoneSpecification: ZoneSpecification(
            createPeriodicTimer: (self, parent, zone, duration, callback) =>
                parent.createPeriodicTimer(zone, duration, (timer) {
                  ticks++;
                  callback(timer);
                }),
          ),
        );
      });

      testWidgets('the date once it is over', (tester) async {
        await pump(
          tester,
          end: clock.now().add(const Duration(seconds: 2)),
        );
        expect(find.text('00:00:02'), findsOneWidget);

        await tester.pump(const Duration(seconds: 1));
        expect(find.text('00:00:01'), findsOneWidget);

        await tester.pump(const Duration(seconds: 1));
        expect(find.text(_date), findsOneWidget);

        await tester.pump(const Duration(seconds: 5));
        expect(find.text(_date), findsOneWidget);
      });

      testWidgets('the date without an end', (tester) async {
        await pump(tester, end: null);

        expect(find.text(_date), findsOneWidget);
      });

      testWidgets('the date while it is asked to, and the time left again '
          'after', (tester) async {
        final showDate = ValueNotifier<bool>(false);
        addTearDown(showDate.dispose);
        final end = clock.now().add(const Duration(minutes: 1));
        await pump(tester, end: end, showDate: showDate);
        expect(find.text('00:01:00'), findsOneWidget);

        showDate.value = true;
        await tester.pump();
        expect(find.text(_date), findsOneWidget);

        await tester.pump(const Duration(seconds: 1));
        expect(find.text(_date), findsOneWidget);

        showDate.value = false;
        await tester.pump();
        expect(find.text('00:00:59'), findsOneWidget);
      });

      testWidgets('the time left again once an ended countdown is moved to '
          'a later end', (tester) async {
        await pump(
          tester,
          end: clock.now().subtract(const Duration(minutes: 1)),
        );
        expect(find.text(_date), findsOneWidget);

        await pump(
          tester,
          end: clock.now().add(const Duration(minutes: 1)),
        );
        expect(find.text('00:01:00'), findsOneWidget);

        await tester.pump(const Duration(seconds: 1));
        expect(find.text('00:00:59'), findsOneWidget);
      });
    });
  });
}
