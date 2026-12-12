// ABOUTME: Tests the player for a series that plays as one video: which series
// ABOUTME: can, and how it hands its episodes to one native player.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_volume/video_volume_cubit.dart';
import 'package:openvine/utils/continuous_series_playback.dart';
import 'package:openvine/widgets/series/series_continuous_player.dart';
import 'package:openvine/widgets/video_feed_item/video_feed_item.dart';

import '../../helpers/divine_video_player_channel.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../test_data/video_test_data.dart';

class _MockVideoVolumeCubit extends MockCubit<VideoVolumeState>
    implements VideoVolumeCubit {}

/// Answers the native player's channels and records what the app asks of
/// them, in order. With [failCreate] the player cannot be created.
List<MethodCall> installSeriesPlayerChannels(
  WidgetTester tester, {
  bool failCreate = false,
  MockStreamHandler? events,
}) {
  final calls = <MethodCall>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  const global = MethodChannel('divine_video_player');
  messenger.setMockMethodCallHandler(global, (call) async {
    calls.add(call);
    if (call.method != 'create') return null;
    if (failCreate) {
      throw PlatformException(code: 'UNAVAILABLE');
    }
    final id = (call.arguments as Map<Object?, Object?>)['id']! as int;
    installMockDivineVideoPlayer(
      playerId: id,
      onMethodCall: (call) async {
        calls.add(call);
        return null;
      },
      streamHandler: events,
    );
    return {'textureId': 7};
  });
  addTearDown(() => messenger.setMockMethodCallHandler(global, null));
  return calls;
}

/// Lets a test send the app what the native player reports.
class _PlayerEvents extends MockStreamHandler {
  MockStreamHandlerEventSink? _sink;

  @override
  void onListen(Object? arguments, MockStreamHandlerEventSink events) {
    _sink = events;
  }

  @override
  void onCancel(Object? arguments) {
    _sink = null;
  }

  /// Reports episode [index] playing, [clipPositionMs] into it.
  void playing(int index, {int clipPositionMs = 0}) => _sink!.success({
    'status': 'playing',
    'currentClipIndex': index,
    'clipCount': 3,
    'positionMs': index * 6000 + clipPositionMs,
    'durationMs': 18000,
    'clipPositionMs': clipPositionMs,
    'clipDurationMs': 6000,
  });
}

final List<VideoEvent> _episodes = [
  for (var part = 1; part <= 3; part++)
    createTestVideoEvent(
      id: 'part-$part',
      videoUrl: 'https://media.example.test/part-$part.mp4',
    ),
];

void main() {
  group(SeriesContinuousPlayer, () {
    Widget buildSubject({
      required VoidCallback onUnavailable,
      int startIndex = 0,
      VideoVolumeState volumeState = const VideoVolumeState(),
    }) {
      final volume = _MockVideoVolumeCubit();
      when(() => volume.state).thenReturn(volumeState);
      return BlocProvider<VideoVolumeCubit>.value(
        value: volume,
        child: testMaterialApp(
          home: SeriesContinuousPlayer(
            episodes: _episodes,
            startIndex: startIndex,
            listName: 'Song',
            onExit: () {},
            onUnavailable: onUnavailable,
          ),
        ),
      );
    }

    Future<void> unmount(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }

    testWidgets('loads every episode into one looping player, from the '
        'episode tapped', (tester) async {
      final calls = installSeriesPlayerChannels(tester);
      var unavailable = false;

      await tester.pumpWidget(
        buildSubject(startIndex: 1, onUnavailable: () => unavailable = true),
      );
      await tester.pump();
      await tester.pump();

      final methods = calls.map((call) => call.method).toList();
      expect(
        methods,
        containsAllInOrder(['create', 'setLooping', 'setClips', 'jumpToClip']),
      );
      final setClips = calls.singleWhere((call) => call.method == 'setClips');
      final clips =
          (setClips.arguments as Map<Object?, Object?>)['clips']!
              as List<Object?>;
      expect(clips, hasLength(3));
      for (final (index, clip) in clips.indexed) {
        final map = clip! as Map<Object?, Object?>;
        expect(map['uri'], continuousEpisodeUrl(_episodes[index]));
        // Each episode ends where both its picture and sound do, so the
        // next one starts with no gap in the sound.
        expect(map['trimToCommonTrackEnd'], isTrue);
      }
      expect(
        calls.singleWhere((call) => call.method == 'jumpToClip').arguments,
        {'index': 1},
      );
      expect(
        calls.singleWhere((call) => call.method == 'setLooping').arguments,
        {'looping': true},
      );
      expect(unavailable, isFalse);

      await unmount(tester);
    });

    testWidgets('shows the episode playing, never the one it jumped from', (
      tester,
    ) async {
      final events = _PlayerEvents();
      installSeriesPlayerChannels(tester, events: events);
      String? overlayEpisode() => tester
          .widget<VideoOverlayActions>(find.byType(VideoOverlayActions))
          .video
          ?.id;

      await tester.pumpWidget(
        buildSubject(startIndex: 1, onUnavailable: () {}),
      );
      await tester.pump();
      await tester.pump();
      expect(overlayEpisode(), 'part-2');

      // Right after the jump the player can still report the end of the
      // episode before.
      events.playing(0, clipPositionMs: 6000);
      await tester.pump();
      await tester.pump();
      expect(overlayEpisode(), 'part-2');

      events
        ..playing(1)
        ..playing(2);
      await tester.pump();
      await tester.pump();
      expect(overlayEpisode(), 'part-3');

      await unmount(tester);
    });

    testWidgets('starts at the first episode without jumping', (tester) async {
      final calls = installSeriesPlayerChannels(tester);

      await tester.pumpWidget(buildSubject(onUnavailable: () {}));
      await tester.pump();
      await tester.pump();

      expect(calls.map((call) => call.method), contains('setClips'));
      expect(calls.map((call) => call.method), isNot(contains('jumpToClip')));

      await unmount(tester);
    });

    testWidgets('plays muted when the viewer muted videos', (tester) async {
      final calls = installSeriesPlayerChannels(tester);

      await tester.pumpWidget(
        buildSubject(
          onUnavailable: () {},
          volumeState: const VideoVolumeState(volume: 0),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(
        calls
            .where((call) => call.method == 'setVolume')
            .map((c) => c.arguments),
        [
          {'volume': 0.0},
        ],
      );

      await unmount(tester);
    });

    testWidgets('says so when the player cannot start', (tester) async {
      installSeriesPlayerChannels(tester, failCreate: true);
      var unavailable = 0;

      await tester.pumpWidget(
        buildSubject(onUnavailable: () => unavailable++),
      );
      await tester.pump();
      await tester.pump();

      expect(unavailable, 1);

      await unmount(tester);
    });
  });
}
