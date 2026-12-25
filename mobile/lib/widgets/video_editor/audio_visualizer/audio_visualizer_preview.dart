// ABOUTME: The live preview of a visualizer in its sheet: the visualizer as
// ABOUTME: picked, moving with the video's sound or a sample beat.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/blocs/video_editor/audio_visualizer/video_editor_audio_visualizer_cubit.dart';
import 'package:openvine/models/video_editor/audio_visualizer_layer.dart';
import 'package:openvine/utils/audio_band_energies.dart';
import 'package:openvine/utils/audio_visualizer_sample_beat.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show AudioVisualizerPainter, LayerAudioVisualizer;

/// The sound the previews of a visualizer sheet move with, and where in it
/// they are.
class AudioVisualizerPreviewSound {
  const AudioVisualizerPreviewSound._({
    required this.energies,
    required this.loudestWithin,
    required this.isSampleBeat,
    required this.time,
  });

  /// The band energies of the sound, laid out by `bandEnergies`.
  final Float32List energies;

  /// See [AudioVisualizerLayerData.visualizerFor].
  final int? loudestWithin;

  /// Whether this is the sample beat rather than the sound of the video.
  final bool isSampleBeat;

  /// Where in [energies] the loop is, or `null` to hold still at the loudest
  /// moment, with reduced motion.
  final ValueListenable<Duration>? time;
}

/// Plays the sound for the previews [builder] builds in one loop, so they all
/// show the same moment of it. With reduced motion each holds still at its own
/// loudest moment instead.
///
/// It plays the sound of the video once [soundLevels] has read it, and a
/// sample beat until then, or when the video has no sound to follow.
class AudioVisualizerPreviewPlayer extends StatefulWidget {
  const AudioVisualizerPreviewPlayer({
    required this.builder,
    this.soundLevels,
    super.key,
  });

  /// Reads the sound of the edited video; `null` plays the sample beat.
  final VideoEditorAudioVisualizerCubit? soundLevels;

  final Widget Function(BuildContext context, AudioVisualizerPreviewSound sound)
  builder;

  @override
  State<AudioVisualizerPreviewPlayer> createState() =>
      _AudioVisualizerPreviewPlayerState();
}

class _AudioVisualizerPreviewPlayerState
    extends State<AudioVisualizerPreviewPlayer>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  final ValueNotifier<Duration> _time = ValueNotifier(Duration.zero);
  StreamSubscription<VideoEditorAudioVisualizerState>? _subscription;

  /// The video's band energies once read, or `null` for the sample beat.
  Float32List? _videoEnergies;
  late AudioVisualizerPreviewSound _sound;

  /// The sample beat three times in a row. Its middle one plays, so a
  /// visualizer that shows the sound before and after the playhead finds some
  /// on either side, and the loop has no seam.
  static final Float32List _repeatedSampleBeat = Float32List.fromList([
    ...audioVisualizerSampleBeat,
    ...audioVisualizerSampleBeat,
    ...audioVisualizerSampleBeat,
  ]);

  /// How long [energies] last.
  static Duration _lengthOf(Float32List energies) => Duration(
    microseconds:
        energies.length ~/ audioBandCount * 1000000 ~/ audioBandFrameRate,
  );

  /// How long the loop is, and where in the energies it starts.
  Duration get _loopLength =>
      _lengthOf(_videoEnergies ?? audioVisualizerSampleBeat);
  Duration get _loopStart =>
      _videoEnergies == null ? _loopLength : Duration.zero;

  @override
  void initState() {
    super.initState();
    final soundLevels = widget.soundLevels;
    if (soundLevels != null) {
      _subscription = soundLevels.stream.listen(_onSound);
      _videoEnergies = _readyEnergies(soundLevels.state);
      soundLevels.setPreviewing(isPreviewing: true);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
    _sound = _soundNow(reduceMotion: reduceMotion);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    unawaited(_subscription?.cancel());
    widget.soundLevels?.setPreviewing(isPreviewing: false);
    super.dispose();
  }

  /// The energies of [state] once they follow the video's sound.
  static Float32List? _readyEnergies(VideoEditorAudioVisualizerState state) =>
      state.status == VideoEditorAudioLevelStatus.ready ? state.energies : null;

  void _onSound(VideoEditorAudioVisualizerState state) {
    final energies = _readyEnergies(state);
    if (identical(energies, _videoEnergies)) return;
    setState(() {
      _videoEnergies = energies;
      _sound = _soundNow(reduceMotion: _sound.time == null);
    });
  }

  AudioVisualizerPreviewSound _soundNow({required bool reduceMotion}) {
    final videoEnergies = _videoEnergies;
    return AudioVisualizerPreviewSound._(
      energies: videoEnergies ?? _repeatedSampleBeat,
      loudestWithin: videoEnergies == null
          ? null
          : widget.soundLevels?.state.loudestWithin,
      isSampleBeat: videoEnergies == null,
      time: reduceMotion ? null : _time,
    );
  }

  void _onTick(Duration elapsed) {
    final loop = _loopLength.inMicroseconds;
    if (loop <= 0) return;
    _time.value =
        _loopStart + Duration(microseconds: elapsed.inMicroseconds % loop);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _sound);
}

/// Shows [data] moving with [sound], so the creator sees how a style, a number
/// of bands, a reaction and a bar width move before picking them.
class AudioVisualizerPreview extends StatefulWidget {
  const AudioVisualizerPreview({
    required this.data,
    required this.sound,
    super.key,
  });

  /// The visualizer as picked so far.
  final AudioVisualizerLayerData data;

  final AudioVisualizerPreviewSound sound;

  @override
  State<AudioVisualizerPreview> createState() => _AudioVisualizerPreviewState();
}

class _AudioVisualizerPreviewState extends State<AudioVisualizerPreview> {
  late LayerAudioVisualizer _visualizer;
  late ValueListenable<Duration> _time;

  @override
  void initState() {
    super.initState();
    _measure();
  }

  @override
  void didUpdateWidget(AudioVisualizerPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Color and bar width only change how the levels are drawn.
    if (oldWidget.sound != widget.sound ||
        oldWidget.data.style != widget.data.style ||
        oldWidget.data.bandCount != widget.data.bandCount ||
        oldWidget.data.reaction != widget.data.reaction) {
      _measure();
    }
  }

  void _measure() {
    final sound = widget.sound;
    _visualizer = widget.data.visualizerFor(
      sound.energies,
      loudestWithin: sound.loudestWithin,
    );
    _time = sound.time ?? AlwaysStoppedAnimation(_loudestMoment());
  }

  /// The time of the row whose levels add up highest.
  Duration _loudestMoment() {
    final levels = _visualizer.levels;
    final bands = _visualizer.bandCount;
    var loudestRow = 0;
    var loudest = -1.0;
    for (var row = 0; row < levels.length ~/ bands; row++) {
      var sum = 0.0;
      for (var band = 0; band < bands; band++) {
        sum += levels[row * bands + band];
      }
      if (sum > loudest) {
        loudest = sum;
        loudestRow = row;
      }
    }
    return Duration(microseconds: loudestRow * 1000000 ~/ audioBandFrameRate);
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: widget.data.aspectRatio,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _PreviewPainter(
            data: widget.data,
            visualizer: _visualizer,
            time: _time,
          ),
        ),
      ),
    );
  }
}

/// Paints the visualizer at the preview's time, and again as it moves.
class _PreviewPainter extends CustomPainter {
  _PreviewPainter({
    required this.data,
    required this.visualizer,
    required this.time,
  }) : super(repaint: time);

  final AudioVisualizerLayerData data;
  final LayerAudioVisualizer visualizer;
  final ValueListenable<Duration> time;

  @override
  void paint(Canvas canvas, Size size) {
    AudioVisualizerPainter(
      style: data.style.painted,
      color: data.color,
      levels: visualizer.levelsAt(time.value),
      barFill: data.effectiveBarFill,
    ).paint(canvas, size);
  }

  @override
  bool shouldRepaint(_PreviewPainter oldDelegate) =>
      oldDelegate.data != data ||
      !identical(oldDelegate.visualizer, visualizer) ||
      !identical(oldDelegate.time, time);
}
