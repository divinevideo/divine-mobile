// ABOUTME: Tests the playback of a series as one video: what it loads into
// ABOUTME: the player, which episode it shows, and when it gives up on it.

import 'dart:async';

import 'package:divine_video_player/divine_video_player.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/series_continuous_playback/series_continuous_playback_cubit.dart';
import 'package:openvine/observability/reportable_error.dart';

import '../../test_data/video_test_data.dart';

/// A player that records what it is asked, in order, and fails like the real
/// one once disposed.
class _FakePlayer extends Fake implements DivineVideoPlayerController {
  final calls = <String>[];
  final _states = StreamController<DivineVideoPlayerState>.broadcast();

  /// Answers [initialize]; it succeeds at once without one.
  Future<void> Function()? onInitialize;

  /// Answers [setClips]; it succeeds at once without one.
  Future<void> Function()? onSetClips;

  bool _initialized = false;
  bool _disposed = false;
  @override
  bool requiresExplicitPlayback = false;

  /// What the player last said of itself.
  DivineVideoPlayerState _state = const DivineVideoPlayerState();

  /// Reports [state] as the player's.
  void report(DivineVideoPlayerState state) {
    _state = state;
    _states.add(state);
  }

  void _use(String call) {
    if (_disposed) throw StateError('Controller has been disposed.');
    calls.add(call);
  }

  @override
  bool get isInitialized => _initialized;

  @override
  Stream<DivineVideoPlayerState> get stateStream => _states.stream;

  @override
  DivineVideoPlayerState get state => _state;

  @override
  Future<void> initialize() async {
    _use('initialize');
    await onInitialize?.call();
    _initialized = true;
  }

  @override
  Future<void> setVolume(double volume) async => _use('setVolume $volume');

  @override
  Future<void> setLooping({required bool looping}) async =>
      _use('setLooping $looping');

  @override
  Future<void> setClips(
    List<VideoClip> clips, {
    Duration? startPosition,
  }) async {
    _use('setClips ${[for (final clip in clips) clip.uri].join(',')}');
    await onSetClips?.call();
  }

  @override
  Future<void> jumpToClip(int index) async => _use('jumpToClip $index');

  @override
  Future<void> play() async {
    _use('play');
    _state = _state.copyWith(status: PlaybackStatus.playing);
  }

  @override
  Future<void> pause() async {
    _use('pause');
    _state = _state.copyWith(status: PlaybackStatus.paused);
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await _states.close();
  }
}

/// Records the errors the cubit reports.
class _RecordingCubit extends SeriesContinuousPlaybackCubit {
  _RecordingCubit({
    required super.player,
    required super.episodes,
    super.startIndex = 0,
    super.clipFor = _clip,
  });

  final errors = <Object>[];

  @override
  void onError(Object error, StackTrace stackTrace) {
    errors.add(error);
    super.onError(error, stackTrace);
  }
}

VideoClip _clip(VideoEvent episode) => VideoClip.network(episode.id);

VideoEvent _episode(int part) => createTestVideoEvent(id: 'part-$part');

final List<VideoEvent> _episodes = [
  for (var part = 1; part <= 3; part++) _episode(part),
];

/// The player playing [clip] of three, [positionMs] into it.
DivineVideoPlayerState _playing(
  int clip, {
  int positionMs = 0,
  bool firstFrameRendered = true,
}) => DivineVideoPlayerState(
  status: PlaybackStatus.playing,
  currentClipIndex: clip,
  clipCount: 3,
  clipPosition: Duration(milliseconds: positionMs),
  clipDuration: const Duration(seconds: 6),
  isFirstFrameRendered: firstFrameRendered,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(SeriesContinuousPlaybackCubit, () {
    late _FakePlayer player;

    setUp(() => player = _FakePlayer());

    group('start', () {
      test('loads every episode into the looping player and stands it at '
          'the episode to start with', () async {
        final cubit = _RecordingCubit(
          player: player,
          episodes: _episodes,
          startIndex: 1,
        );

        await cubit.start();

        expect(player.calls, [
          'initialize',
          'setVolume 1.0',
          'setLooping true',
          'setClips part-1,part-2,part-3',
          'jumpToClip 1',
          // Off screen until the view says otherwise.
          'pause',
        ]);
        expect(cubit.state.isReady, isTrue);
        expect(cubit.state.loadedIds, ['part-1', 'part-2', 'part-3']);
        expect(cubit.state.currentEpisode.id, 'part-2');
        expect(cubit.errors, isEmpty);
        await cubit.close();
      });

      test('starts at the first episode without jumping', () async {
        final cubit = _RecordingCubit(player: player, episodes: _episodes);

        await cubit.start();

        expect(cubit.state.isReady, isTrue);
        expect(player.calls, isNot(contains(startsWith('jumpToClip'))));
        await cubit.close();
      });

      test('plays them one at a time when the player cannot start', () async {
        player.onInitialize = () async =>
            throw PlatformException(code: 'UNAVAILABLE');
        final cubit = _RecordingCubit(
          player: player,
          episodes: _episodes,
          startIndex: 2,
        );

        await cubit.start();

        expect(cubit.state.isFailed, isTrue);
        expect(cubit.state.episodeIndex, 2);
        expect(cubit.errors, [isA<PlatformException>()]);
        await cubit.close();
      });

      test(
        'plays them one at a time when an episode cannot be a clip',
        () async {
          final cubit = _RecordingCubit(
            player: player,
            episodes: _episodes,
            clipFor: (episode) =>
                episode.id == 'part-2' ? null : _clip(episode),
          );

          await cubit.start();

          expect(cubit.state.isFailed, isTrue);
          expect(player.calls, isNot(contains(startsWith('setClips'))));
          expect(cubit.errors, isEmpty);
          await cubit.close();
        },
      );

      test('plays them one at a time when they take too long to load', () {
        fakeAsync((async) {
          player.onSetClips = () => Completer<void>().future;
          final cubit = _RecordingCubit(player: player, episodes: _episodes);

          unawaited(cubit.start());
          async.elapse(
            SeriesContinuousPlaybackCubit.loadTimeout -
                const Duration(milliseconds: 1),
          );
          expect(cubit.state.isFailed, isFalse);

          async.elapse(const Duration(milliseconds: 1));

          expect(cubit.state.isFailed, isTrue);
          expect(cubit.errors, [isA<TimeoutException>()]);
          unawaited(cubit.close());
          async.flushMicrotasks();
        });
      });

      test(
        'stays failed when the player fails while the episodes load',
        () async {
          final loading = Completer<void>();
          player.onSetClips = () => loading.future;
          final cubit = _RecordingCubit(player: player, episodes: _episodes);

          unawaited(cubit.start());
          await pumpEventQueue();
          expect(cubit.state.status, SeriesContinuousPlaybackStatus.loading);
          player.report(
            const DivineVideoPlayerState(
              status: PlaybackStatus.error,
              errorMessage: 'decoder failed',
            ),
          );
          await pumpEventQueue();
          expect(cubit.state.isFailed, isTrue);

          loading.complete();
          await pumpEventQueue();

          expect(cubit.state.isFailed, isTrue);
          expect(player.calls.last, 'setClips part-1,part-2,part-3');
          await cubit.close();
        },
      );

      test('reports a failure in the app itself, and plays them one at a '
          'time', () async {
        final cubit = _RecordingCubit(
          player: player,
          episodes: _episodes,
          clipFor: (_) => throw StateError('no clip'),
        );

        await cubit.start();

        expect(cubit.state.isFailed, isTrue);
        expect(cubit.errors, [
          isA<Reportable<Object>>().having(
            (error) => error.unwrap(),
            'unwrap',
            isA<StateError>(),
          ),
        ]);
        await cubit.close();
      });

      test('reports nothing when it closes while the player starts', () async {
        final created = Completer<void>();
        player.onInitialize = () => created.future;
        final cubit = _RecordingCubit(player: player, episodes: _episodes);

        final starting = cubit.start();
        await pumpEventQueue();
        final closing = cubit.close();
        created.complete();
        await starting;
        await closing;

        expect(cubit.errors, isEmpty);
      });
    });

    group('while it plays', () {
      late _RecordingCubit cubit;

      setUp(() async {
        cubit = _RecordingCubit(player: player, episodes: _episodes);
        await cubit.start();
      });

      tearDown(() => cubit.close());

      test('shows the episode the player plays', () async {
        player.report(_playing(2));
        await pumpEventQueue();

        expect(cubit.state.currentEpisode.id, 'part-3');
        expect(cubit.state.shownIds, {'part-1', 'part-3'});
      });

      test('shows the picture once it moves', () async {
        player.report(_playing(0, firstFrameRendered: false));
        await pumpEventQueue();
        expect(cubit.state.pictureShown, isFalse);

        player.report(_playing(0));
        await pumpEventQueue();

        expect(cubit.state.pictureShown, isTrue);
      });

      test('tells how far into the episode playing it is', () async {
        player.report(_playing(1, positionMs: 3000));
        await pumpEventQueue();

        expect(cubit.state.progress, (videoId: 'part-2', fraction: 0.5));
      });

      test('plays them one at a time from the episode playing when the '
          'player fails', () async {
        player.report(_playing(1));
        await pumpEventQueue();

        player.report(
          const DivineVideoPlayerState(
            status: PlaybackStatus.error,
            currentClipIndex: 1,
            errorMessage: 'decoder failed',
          ),
        );
        await pumpEventQueue();

        expect(cubit.state.isFailed, isTrue);
        expect(cubit.state.episodeIndex, 1);
      });

      test('plays them one at a time when the player holds fewer clips than '
          'there are episodes', () async {
        player.report(_playing(1));
        await pumpEventQueue();
        expect(cubit.state.isFailed, isFalse);

        // The web player loads only the first clip.
        player.report(_playing(0).copyWith(clipCount: 1));
        await pumpEventQueue();

        expect(cubit.state.isFailed, isTrue);
        expect(cubit.state.episodeIndex, 1);
      });
    });

    group('jumpTo', () {
      late _RecordingCubit cubit;

      setUp(() async {
        cubit = _RecordingCubit(player: player, episodes: _episodes);
        await cubit.start();
        cubit.exposureChanged(exposed: true);
        player.report(_playing(0));
        await pumpEventQueue();
      });

      tearDown(() => cubit.close());

      test('shows the episode picked past what the player still reports of '
          'the one it left', () async {
        cubit.jumpTo(2);
        await pumpEventQueue();
        expect(player.calls.last, 'jumpToClip 2');
        expect(cubit.state.currentEpisode.id, 'part-3');

        player.report(_playing(0, positionMs: 5900));
        await pumpEventQueue();
        expect(cubit.state.currentEpisode.id, 'part-3');

        player.report(_playing(2));
        await pumpEventQueue();
        player.report(_playing(1));
        await pumpEventQueue();

        expect(cubit.state.currentEpisode.id, 'part-2');
      });

      test('plays the episode picked after the viewer paused', () async {
        cubit.togglePlayback();
        expect(player.calls.last, 'pause');

        cubit.jumpTo(1);

        expect(player.calls.last, 'play');
        expect(cubit.state.pausedByViewer, isFalse);
      });
    });

    group('exposureChanged', () {
      test('plays the loaded episodes while they are on screen', () async {
        final cubit = _RecordingCubit(player: player, episodes: _episodes);
        await cubit.start();
        expect(player.calls, isNot(contains('play')));

        cubit.exposureChanged(exposed: true);
        expect(player.calls.last, 'play');

        cubit.exposureChanged(exposed: false);
        expect(player.calls.last, 'pause');
        await cubit.close();
      });
    });

    group('togglePlayback', () {
      test('pauses and resumes as the viewer taps', () async {
        final cubit = _RecordingCubit(player: player, episodes: _episodes);
        await cubit.start();
        cubit.exposureChanged(exposed: true);

        cubit.togglePlayback();
        expect(player.calls.last, 'pause');

        cubit.togglePlayback();
        expect(player.calls.last, 'play');
        await cubit.close();
      });

      test('resumes on the first tap when something else paused the '
          'player', () async {
        final cubit = _RecordingCubit(player: player, episodes: _episodes);
        await cubit.start();
        cubit.exposureChanged(exposed: true);
        expect(player.calls.last, 'play');

        player.report(_playing(0).copyWith(status: PlaybackStatus.paused));
        await pumpEventQueue();
        player.calls.clear();
        cubit.togglePlayback();

        expect(player.calls, ['play']);
        expect(cubit.state.pausedByViewer, isFalse);
        await cubit.close();
      });
    });

    group('episodesChanged', () {
      test(
        'keeps showing the episode playing when earlier ones arrive',
        () async {
          final cubit = _RecordingCubit(
            player: player,
            episodes: [_episodes[1], _episodes[2]],
          );
          await cubit.start();
          player.report(_playing(1));
          await pumpEventQueue();
          expect(cubit.state.currentEpisode.id, 'part-3');

          cubit.episodesChanged(_episodes);
          await pumpEventQueue();

          expect(cubit.state.currentEpisode.id, 'part-3');
          expect(
            player.calls.where(
              (call) => call.startsWith(RegExp('setClips|jump')),
            ),
            [
              'setClips part-2,part-3',
              'setClips part-1,part-2,part-3',
              'jumpToClip 2',
            ],
          );
          expect(cubit.state.loadedIds, ['part-1', 'part-2', 'part-3']);
          await cubit.close();
        },
      );

      test('moves to a neighbour when the episode playing leaves', () async {
        final cubit = _RecordingCubit(
          player: player,
          episodes: _episodes,
          startIndex: 2,
        );
        await cubit.start();

        cubit.episodesChanged([_episodes[0], _episodes[1]]);
        await pumpEventQueue();

        expect(cubit.state.currentEpisode.id, 'part-2');
        expect(cubit.state.loadedIds, ['part-1', 'part-2']);
        await cubit.close();
      });

      test('loads again with episodes that arrive during a load', () async {
        final firstLoad = Completer<void>();
        player.onSetClips = () => firstLoad.future;
        final cubit = _RecordingCubit(player: player, episodes: [_episodes[1]]);
        final starting = cubit.start();
        await pumpEventQueue();

        player.onSetClips = null;
        cubit.episodesChanged(_episodes);
        firstLoad.complete();
        await starting;

        expect(
          player.calls.where((call) => call.startsWith('setClips')),
          ['setClips part-2', 'setClips part-1,part-2,part-3'],
        );
        expect(cubit.state.loadedIds, ['part-1', 'part-2', 'part-3']);
        expect(cubit.state.currentEpisode.id, 'part-2');
        await cubit.close();
      });

      test('loads nothing again for new copies of the same episodes', () async {
        final cubit = _RecordingCubit(player: player, episodes: _episodes);
        await cubit.start();
        final before = cubit.state;

        cubit.episodesChanged([
          for (var part = 1; part <= 3; part++) _episode(part),
        ]);
        await pumpEventQueue();

        expect(cubit.state, before);
        expect(
          player.calls.where((call) => call.startsWith('setClips')),
          hasLength(1),
        );
        await cubit.close();
      });
    });

    group('setVolume', () {
      test('plays at the volume asked', () async {
        final cubit = _RecordingCubit(player: player, episodes: _episodes);
        await cubit.start();

        cubit.setVolume(0);

        expect(player.calls.last, 'setVolume 0.0');
        expect(cubit.state.volume, 0);
        await cubit.close();
      });
    });

    group('explicit playback host policy', () {
      test('autoplays while foregrounded and exposed on Mac', () async {
        player.requiresExplicitPlayback = true;
        final cubit = _RecordingCubit(player: player, episodes: _episodes);
        addTearDown(cubit.close);
        await cubit.start();
        cubit.exposureChanged(exposed: true, hostForeground: true);

        expect(player.calls.last, 'play');
        expect(cubit.state.pausedByViewer, isFalse);

        // In-app occlusion while the Mac window stays focused pauses and
        // resumes when the menu/sheet closes.
        cubit.exposureChanged(exposed: false, hostForeground: true);
        expect(player.calls.last, 'pause');
        expect(cubit.state.pausedByViewer, isFalse);

        cubit.exposureChanged(exposed: true, hostForeground: true);
        expect(player.calls.last, 'play');
      });

      test('native sleep during episode refresh requires a new Play', () async {
        player.requiresExplicitPlayback = true;
        final cubit = _RecordingCubit(player: player, episodes: _episodes);
        addTearDown(cubit.close);
        await cubit.start();
        cubit.exposureChanged(exposed: true, hostForeground: true);
        expect(player.calls.last, 'play');

        final loading = Completer<void>();
        player.onSetClips = () => loading.future;
        cubit.episodesChanged([..._episodes, _episode(4)]);
        expect(cubit.state.isReady, isFalse);
        expect(player.calls.last, startsWith('setClips'));
        player.calls.clear();

        // Native sleep need not send any Flutter lifecycle or exposure change.
        const codec = StandardMethodCodec();
        for (final foreground in [false, true]) {
          await TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .handlePlatformMessage(
                'divine_video_player',
                codec.encodeMethodCall(
                  MethodCall('onHostPlaybackForegroundChanged', foreground),
                ),
                (_) {},
              );
        }
        final ready = cubit.stream.firstWhere((state) => state.isReady);
        loading.complete();
        await ready;
        expect(player.calls, isNot(contains('play')));
        expect(cubit.state.pausedByViewer, isTrue);

        cubit.togglePlayback();
        expect(player.calls.last, 'play');
      });

      test('pauses on host focus loss and waits on refocus until Play or '
          'episode navigation', () async {
        player.requiresExplicitPlayback = true;
        final cubit = _RecordingCubit(player: player, episodes: _episodes);
        await cubit.start();
        cubit.exposureChanged(exposed: true, hostForeground: true);

        expect(player.calls.last, 'play');
        expect(cubit.state.pausedByViewer, isFalse);

        cubit.exposureChanged(exposed: false, hostForeground: false);
        expect(player.calls.last, 'pause');
        expect(cubit.state.pausedByViewer, isTrue);

        player.calls.clear();
        cubit.exposureChanged(exposed: true, hostForeground: true);
        expect(player.calls, isEmpty);
        expect(cubit.state.pausedByViewer, isTrue);

        cubit.togglePlayback();
        expect(player.calls, ['play']);

        // Refocus hold is also lifted when navigating to another episode.
        cubit.exposureChanged(exposed: false, hostForeground: false);
        cubit.exposureChanged(exposed: true, hostForeground: true);
        player.calls.clear();
        cubit.jumpTo(1);
        expect(cubit.state.pausedByViewer, isFalse);
        expect(player.calls, contains('play'));
        await cubit.close();
      });

      test('keeps pausedByViewer when starting unfocused and jumping while '
          'unexposed', () async {
        player.requiresExplicitPlayback = true;
        final cubit = SeriesContinuousPlaybackCubit(
          player: player,
          clipFor: _clip,
          episodes: _episodes,
          startIndex: 0,
          isHostForeground: false,
        );
        await cubit.start();
        cubit.jumpTo(1);
        expect(cubit.state.pausedByViewer, isTrue);

        player.calls.clear();
        cubit.exposureChanged(exposed: true, hostForeground: true);
        expect(player.calls, isEmpty);
        expect(cubit.state.pausedByViewer, isTrue);
        await cubit.close();
      });

      test('ignores a toggle while the player is off screen', () async {
        player.requiresExplicitPlayback = true;
        final cubit = SeriesContinuousPlaybackCubit(
          player: player,
          clipFor: _clip,
          episodes: _episodes,
          startIndex: 0,
          isHostForeground: false,
        );
        await cubit.start();
        expect(cubit.state.isReady, isTrue);
        expect(cubit.state.pausedByViewer, isTrue);

        cubit.togglePlayback();
        expect(cubit.state.pausedByViewer, isTrue);

        player.calls.clear();
        cubit.exposureChanged(exposed: true, hostForeground: true);
        expect(player.calls, isNot(contains('play')));
        await cubit.close();
      });
    });
  });
}
