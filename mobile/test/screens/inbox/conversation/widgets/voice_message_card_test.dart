// ABOUTME: Tests for VoiceMessageCard: what a voice message's bubble shows in
// ABOUTME: each playback state, and how it is played, paused and sought.

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/dm/voice_playback/dm_voice_playback_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/conversation/widgets/voice_message_card.dart';

import '../../../../helpers/contrast.dart';
import '../../../../helpers/test_provider_overrides.dart';

const _id = 'voice';
const _length = Duration(seconds: 12);

DmVoicePlaybackState _state(
  DmVoicePlaybackStatus status, {
  Duration position = Duration.zero,
  Duration? duration,
}) => DmVoicePlaybackState(
  messageId: _id,
  status: status,
  position: position,
  duration: duration,
);

void main() {
  group(VoiceMessageCard, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late int toggles;
    late List<Duration> sought;

    setUp(() {
      toggles = 0;
      sought = [];
    });

    Widget card(
      DmVoicePlaybackState playback, {
      Locale? locale,
      Widget Function(Widget card)? within,
      bool isOnSentFill = false,
    }) {
      final voiceCard = VoiceMessageCard(
        playback: playback,
        isOnSentFill: isOnSentFill,
        onToggle: () => toggles++,
        onSeek: sought.add,
      );
      return testMaterialApp(
        locale: locale,
        home: Scaffold(
          body: Center(child: within?.call(voiceCard) ?? voiceCard),
        ),
      );
    }

    /// A point on the caption of the card that plays, well away from where
    /// playback is.
    Offset onCaption(WidgetTester tester) => Offset(
      tester.getRect(find.byType(Slider)).right - 20,
      tester.getCenter(find.text('0:05 / 0:12')).dy,
    );

    final playing = _state(
      DmVoicePlaybackStatus.playing,
      position: const Duration(seconds: 5),
      duration: _length,
    );

    group('renders', () {
      testWidgets('a play button and its caption before anything is played', (
        tester,
      ) async {
        await tester.pumpWidget(card(const DmVoicePlaybackState()));

        expect(find.bySemanticsLabel(l10n.inboxVoiceMessagePlay), findsOne);
        expect(find.text(l10n.inboxVoiceMessageLabel), findsOne);
        expect(find.byType(Slider), findsNothing);
      });

      testWidgets("keeps its caption readable on a sent bubble's green", (
        tester,
      ) async {
        await tester.pumpWidget(card(playing, isOnSentFill: true));

        final caption = tester.widget<Text>(find.text('0:05 / 0:12'));
        expect(
          contrastRatio(caption.style!.color!, VineTheme.primaryBubble),
          greaterThanOrEqualTo(4.5),
        );
      });

      testWidgets("its caption in the reader's language", (tester) async {
        await tester.pumpWidget(
          card(const DmVoicePlaybackState(), locale: const Locale('es')),
        );

        expect(
          find.text(
            lookupAppLocalizations(const Locale('es')).inboxVoiceMessageLabel,
          ),
          findsOne,
        );
        expect(find.text(l10n.inboxVoiceMessageLabel), findsNothing);
      });

      testWidgets('a pause button and how far playback is while it plays', (
        tester,
      ) async {
        await tester.pumpWidget(card(playing));

        expect(find.bySemanticsLabel(l10n.inboxVoiceMessagePause), findsOne);
        expect(find.bySemanticsLabel(l10n.inboxVoiceMessagePlay), findsNothing);
        expect(find.text('0:05 / 0:12'), findsOne);
        expect(
          tester.widget<Slider>(find.byType(Slider)).value,
          closeTo(5 / 12, 0.001),
        );
      });

      testWidgets('a play button again once it is paused', (tester) async {
        await tester.pumpWidget(
          card(_state(DmVoicePlaybackStatus.paused, duration: _length)),
        );

        expect(find.bySemanticsLabel(l10n.inboxVoiceMessagePlay), findsOne);
        expect(find.text('0:00 / 0:12'), findsOne);
      });

      testWidgets('only how far playback is while its length is unknown', (
        tester,
      ) async {
        await tester.pumpWidget(
          card(
            _state(
              DmVoicePlaybackStatus.playing,
              position: const Duration(minutes: 1, seconds: 5),
            ),
          ),
        );

        expect(find.text('1:05'), findsOne);
      });

      testWidgets('a loading indicator in place of the button while it '
          'loads', (tester) async {
        await tester.pumpWidget(card(_state(DmVoicePlaybackStatus.loading)));

        expect(
          find.bySemanticsLabel(l10n.inboxVoiceMessageLoading),
          findsOne,
        );
        expect(find.byType(DivineCircularProgressIndicator), findsOne);
        expect(find.byType(DivineIconButton), findsNothing);
      });

      testWidgets('why a message that failed did not load', (tester) async {
        await tester.pumpWidget(card(_state(DmVoicePlaybackStatus.failed)));

        expect(find.text(l10n.inboxVoiceMessageFailed), findsOne);
      });

      testWidgets('that a message that is gone is no longer available', (
        tester,
      ) async {
        await tester.pumpWidget(card(_state(DmVoicePlaybackStatus.gone)));

        expect(find.text(l10n.inboxVoiceMessageGone), findsOne);
      });

      testWidgets('that a message it cannot play cannot be played here', (
        tester,
      ) async {
        await tester.pumpWidget(
          card(_state(DmVoicePlaybackStatus.unplayable)),
        );

        expect(find.text(l10n.inboxVoiceMessageUnplayable), findsOne);
      });

      for (final (status, caption) in [
        (DmVoicePlaybackStatus.failed, l10n.inboxVoiceMessageFailed),
        (DmVoicePlaybackStatus.gone, l10n.inboxVoiceMessageGone),
        (DmVoicePlaybackStatus.unplayable, l10n.inboxVoiceMessageUnplayable),
      ]) {
        testWidgets('says aloud why a message that is ${status.name} did not '
            'play', (tester) async {
          await tester.pumpWidget(card(_state(status)));

          expect(
            tester.getSemantics(find.text(caption)),
            isSemantics(label: caption, isLiveRegion: true),
          );
        });
      }

      testWidgets('does not say its caption aloud before anything is played', (
        tester,
      ) async {
        await tester.pumpWidget(card(const DmVoicePlaybackState()));

        expect(
          tester.getSemantics(find.text(l10n.inboxVoiceMessageLabel)),
          isSemantics(isLiveRegion: false),
        );
      });

      testWidgets('every minute of a message longer than an hour', (
        tester,
      ) async {
        await tester.pumpWidget(
          card(
            _state(
              DmVoicePlaybackStatus.paused,
              position: const Duration(minutes: 61, seconds: 5),
              duration: const Duration(minutes: 65),
            ),
          ),
        );

        expect(find.text('61:05 / 65:00'), findsOne);
      });

      for (final (where, position) in [
        ('start', Duration.zero),
        ('end', _length),
      ]) {
        testWidgets("the whole of the bar's thumb at the $where of the audio", (
          tester,
        ) async {
          const ground = Color(0xFFFF00FF);
          final boundary = GlobalKey();
          await tester.pumpWidget(
            card(
              _state(
                DmVoicePlaybackStatus.paused,
                position: position,
                duration: _length,
              ),
              within: (card) => RepaintBoundary(
                key: boundary,
                child: ColoredBox(
                  color: ground,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: card,
                  ),
                ),
              ),
            ),
          );
          final painted = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(boundary),
          );
          final origin = tester.getTopLeft(find.byKey(boundary));
          final bar = tester.getRect(find.byType(Slider));
          final pixels = (await tester.runAsync<ByteData?>(() async {
            final ui.Image image = await painted.toImage();
            return image.toByteData();
          }))!;
          Color at(double x) {
            final column = (x - origin.dx).floor();
            final row = (bar.center.dy - origin.dy).floor();
            final index = (row * painted.size.width.round() + column) * 4;
            return Color.fromARGB(
              255,
              pixels.getUint8(index),
              pixels.getUint8(index + 1),
              pixels.getUint8(index + 2),
            );
          }

          // The thumb is four wide and centred on the end of the bar, so two
          // of it lie outside the bar: both are drawn, not cut off, and
          // nothing is drawn beyond them.
          final outward = where == 'start' ? -1.0 : 1.0;
          final edge = where == 'start' ? bar.left : bar.right;
          expect(at(edge + outward * 0.5), isNot(equals(ground)));
          expect(at(edge + outward * 1.5), isNot(equals(ground)));
          expect(at(edge + outward * 2.5), equals(ground));
        });
      }

      testWidgets('the position to a screen reader as time played of its '
          'length', (tester) async {
        await tester.pumpWidget(card(playing));

        final bar = tester.getSemantics(
          find.bySemanticsLabel(l10n.inboxVoiceMessagePosition),
        );
        expect(
          bar.value,
          equals(l10n.inboxVoiceMessagePositionValue('0:05', '0:12')),
        );
      });
    });

    group('interactions', () {
      testWidgets('tapping play asks for the message to be played', (
        tester,
      ) async {
        await tester.pumpWidget(card(const DmVoicePlaybackState()));

        await tester.tap(find.bySemanticsLabel(l10n.inboxVoiceMessagePlay));

        expect(toggles, equals(1));
      });

      testWidgets('tapping pause asks for the message to be paused', (
        tester,
      ) async {
        await tester.pumpWidget(card(playing));

        await tester.tap(find.bySemanticsLabel(l10n.inboxVoiceMessagePause));

        expect(toggles, equals(1));
      });

      testWidgets('tapping play on a message that failed tries it again', (
        tester,
      ) async {
        await tester.pumpWidget(card(_state(DmVoicePlaybackStatus.failed)));

        await tester.tap(find.bySemanticsLabel(l10n.inboxVoiceMessagePlay));

        expect(toggles, equals(1));
      });

      for (final status in [
        DmVoicePlaybackStatus.gone,
        DmVoicePlaybackStatus.unplayable,
      ]) {
        testWidgets('a message that is ${status.name} cannot be played', (
          tester,
        ) async {
          await tester.pumpWidget(card(_state(status)));

          await tester.tap(
            find.byType(DivineIconButton),
            warnIfMissed: false,
          );

          expect(toggles, equals(0));
        });
      }

      testWidgets('tapping the bar moves playback to that point', (
        tester,
      ) async {
        await tester.pumpWidget(card(playing));

        await tester.tapAt(tester.getCenter(find.byType(Slider)));

        expect(sought, hasLength(1));
        expect(sought.single.inMilliseconds, closeTo(6000, 300));
      });

      testWidgets('the bar takes a tap anywhere in a strip 48 high, down to '
          'the foot of the caption', (tester) async {
        await tester.pumpWidget(card(playing));
        final across = tester.getCenter(find.byType(Slider)).dx;
        final foot = tester.getRect(find.text('0:05 / 0:12')).bottom;

        await tester.tapAt(Offset(across, foot - 47));
        await tester.tapAt(Offset(across, foot - 1));

        expect(sought, hasLength(2));
      });

      testWidgets('the bar stays where it rested once it can be moved', (
        tester,
      ) async {
        await tester.pumpWidget(card(const DmVoicePlaybackState()));
        final caption = tester.getRect(find.text(l10n.inboxVoiceMessageLabel));

        await tester.pumpWidget(card(playing));

        // The slider draws its track across the middle of its box.
        expect(
          tester.getCenter(find.byType(Slider)).dy,
          equals(caption.top - 16),
        );
        expect(
          tester.getRect(find.text('0:05 / 0:12')).top,
          equals(caption.top),
        );
      });

      testWidgets('a tap moves playback once, where the finger was '
          'lifted', (tester) async {
        await tester.pumpWidget(card(playing));
        final bar = tester.getRect(find.byType(Slider));

        final touch = await tester.startGesture(
          Offset(bar.left + bar.width / 4, bar.center.dy),
        );
        expect(sought, isEmpty);
        await touch.up();
        await tester.pump();

        expect(sought, hasLength(1));
        expect(sought.single.inMilliseconds, closeTo(3000, 300));
      });

      testWidgets('a long press on the bar or on the caption moves '
          "nothing, and is the bubble's to take", (tester) async {
        var longPresses = 0;
        await tester.pumpWidget(
          card(
            playing,
            within: (card) => GestureDetector(
              onLongPress: () => longPresses++,
              child: card,
            ),
          ),
        );
        final bar = tester.getRect(find.byType(Slider));

        await tester.longPressAt(onCaption(tester));
        await tester.pump();
        await tester.longPressAt(Offset(bar.right - 20, bar.center.dy));
        await tester.pump();

        expect(longPresses, equals(2));
        expect(sought, isEmpty);
      });

      testWidgets('a touch that rests on the caption and then scrolls the '
          'conversation moves nothing', (tester) async {
        final scroll = ScrollController();
        addTearDown(scroll.dispose);
        await tester.pumpWidget(
          card(
            playing,
            within: (card) => ListView(
              controller: scroll,
              children: [card, const SizedBox(height: 2000)],
            ),
          ),
        );

        final touch = await tester.startGesture(onCaption(tester));
        await tester.pump(const Duration(milliseconds: 150));
        await touch.moveBy(const Offset(0, -30));
        await touch.moveBy(const Offset(0, -30));
        await touch.up();
        await tester.pumpAndSettle();

        expect(scroll.offset, greaterThan(0));
        expect(sought, isEmpty);
      });

      testWidgets('sliding along the bar moves playback with the '
          'finger', (tester) async {
        await tester.pumpWidget(card(playing));

        await tester.drag(find.byType(Slider), const Offset(60, 0));
        await tester.pump();

        expect(sought, isNotEmpty);
        expect(sought.last, greaterThan(playing.position));
        // From where playback was, not from where the finger went down.
        expect(sought.first.inSeconds, lessThan(8));
      });

      testWidgets('in a language read from the right, a tap near the right '
          'end moves playback to the start', (tester) async {
        await tester.pumpWidget(card(playing, locale: const Locale('ar')));
        final bar = tester.getRect(find.byType(Slider));

        await tester.tapAt(Offset(bar.right - 4, bar.center.dy));
        await tester.pump();

        expect(sought, hasLength(1));
        expect(sought.single.inMilliseconds, lessThan(600));
      });

      testWidgets('a screen reader is offered moving the position, not a '
          'tap on the bar', (tester) async {
        await tester.pumpWidget(card(playing));

        expect(
          tester.getSemantics(
            find.bySemanticsLabel(l10n.inboxVoiceMessagePosition),
          ),
          isSemantics(
            hasIncreaseAction: true,
            hasDecreaseAction: true,
            hasTapAction: false,
          ),
        );
        // The only thing to tap is the button: the strip that takes a
        // finger's tap is not read out as a second one.
        expect(find.semantics.byAction(SemanticsAction.tap), findsOne);
      });

      testWidgets('a screen reader moves playback forward and back', (
        tester,
      ) async {
        await tester.pumpWidget(card(playing));
        final bar = find.semantics.byLabel(l10n.inboxVoiceMessagePosition);

        tester.semantics.increase(bar);
        tester.semantics.decrease(bar);

        expect(sought, hasLength(2));
        expect(sought.first, greaterThan(playing.position));
        expect(sought.last, lessThan(playing.position));
      });
    });
  });
}
