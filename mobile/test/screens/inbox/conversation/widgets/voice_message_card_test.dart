// ABOUTME: Tests for VoiceMessageCard: what a voice message's bubble shows in
// ABOUTME: each playback state, and how it is played, paused and sought.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/dm/voice_playback/dm_voice_playback_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/conversation/widgets/voice_message_card.dart';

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

    Widget card(DmVoicePlaybackState playback, {Locale? locale}) =>
        testMaterialApp(
          locale: locale,
          home: Scaffold(
            body: Center(
              child: VoiceMessageCard(
                playback: playback,
                isOnSentFill: false,
                onToggle: () => toggles++,
                onSeek: sought.add,
              ),
            ),
          ),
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
