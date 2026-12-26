// ABOUTME: Tests for PlaybackProgressReporter and PlaybackProgressScope, which
// ABOUTME: carry the playing video's progress out of its feed page.

import 'dart:async';

import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/widgets/video_feed_item/playback_progress.dart';

class _MockController extends Mock implements DivineVideoPlayerController {}

DivineVideoPlayerState _at(int seconds, {int of = 6}) => DivineVideoPlayerState(
  status: PlaybackStatus.playing,
  position: Duration(seconds: seconds),
  duration: Duration(seconds: of),
);

void main() {
  group(PlaybackProgressReporter, () {
    late _MockController controller;
    late StreamController<DivineVideoPlayerState> states;
    late ValueNotifier<PlaybackProgress?> progress;

    setUp(() {
      controller = _MockController();
      states = StreamController<DivineVideoPlayerState>.broadcast();
      progress = ValueNotifier(null);
      when(() => controller.state).thenReturn(_at(3));
      when(() => controller.stateStream).thenAnswer((_) => states.stream);
    });

    tearDown(() async {
      await states.close();
      progress.dispose();
    });

    Widget buildSubject({String videoId = 'episode-4', bool active = true}) =>
        PlaybackProgressScope(
          progress: progress,
          child: PlaybackProgressReporter(
            videoId: videoId,
            controller: controller,
            active: active,
          ),
        );

    testWidgets('reports where the player is once the frame ends', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());

      expect(progress.value, equals((videoId: 'episode-4', fraction: 0.5)));
    });

    testWidgets('reports each new position', (tester) async {
      await tester.pumpWidget(buildSubject());

      states.add(_at(6));
      await tester.pump();

      expect(progress.value, equals((videoId: 'episode-4', fraction: 1.0)));
    });

    testWidgets('reports nothing played while the length is unknown', (
      tester,
    ) async {
      when(() => controller.state).thenReturn(_at(2, of: 0));

      await tester.pumpWidget(buildSubject());

      expect(progress.value, equals((videoId: 'episode-4', fraction: 0.0)));
    });

    testWidgets('names the new video when it changes', (tester) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpWidget(buildSubject(videoId: 'episode-5'));

      expect(progress.value, equals((videoId: 'episode-5', fraction: 0.5)));
    });

    testWidgets('stops reporting once removed', (tester) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpWidget(
        PlaybackProgressScope(progress: progress, child: const SizedBox()),
      );

      states.add(_at(6));
      await tester.pump();

      expect(progress.value, equals((videoId: 'episode-4', fraction: 0.5)));
    });

    testWidgets('reports nothing until its page plays', (tester) async {
      await tester.pumpWidget(buildSubject(active: false));
      states.add(_at(6));
      await tester.pump();
      expect(progress.value, isNull);

      await tester.pumpWidget(buildSubject());

      expect(progress.value, equals((videoId: 'episode-4', fraction: 0.5)));
    });

    testWidgets('stops reporting once its page no longer plays', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpWidget(buildSubject(active: false));

      states.add(_at(6));
      await tester.pump();

      expect(progress.value, equals((videoId: 'episode-4', fraction: 0.5)));
    });

    testWidgets('does nothing without a scope', (tester) async {
      await tester.pumpWidget(
        PlaybackProgressReporter(videoId: 'episode-4', controller: controller),
      );

      expect(tester.takeException(), isNull);
      verifyNever(() => controller.stateStream);
    });
  });
}
