// ABOUTME: Screen for picking the music loop of a sound in the video editor:
// ABOUTME: where it starts and how long it is, snapped to the beat if wanted.

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show AudioEvent;
import 'package:openvine/blocs/sound_waveform/sound_waveform_bloc.dart';
import 'package:openvine/blocs/video_editor/audio_timing/audio_timing_cubit.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/remote_audio_cache_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/sound_rhythm_provider.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/mounted_post_frame.dart';
import 'package:openvine/widgets/stereo_waveform_painter.dart';
import 'package:openvine/widgets/video_editor/audio_editor/video_editor_audio_chip.dart';
import 'package:openvine/widgets/video_editor/video_editor_toolbar.dart';
import 'package:sound_service/sound_service.dart';
import 'package:unified_logger/unified_logger.dart';

/// Result of the audio timing screen.
///
/// Returned via [Navigator.pop] to indicate whether the user confirmed
/// the timing selection or deleted the audio.
sealed class AudioTimingResult {
  const AudioTimingResult();
}

/// User confirmed the audio timing selection.
class AudioTimingConfirmed extends AudioTimingResult {
  /// Creates a confirmed result with the updated sound.
  const AudioTimingConfirmed(this.sound);

  /// The sound with updated [AudioEvent.startOffset], and an
  /// [AudioEvent.endTime] that ends the loop when its length was changed.
  final AudioEvent sound;
}

/// User deleted the audio.
class AudioTimingDeleted extends AudioTimingResult {
  /// Creates a deleted result.
  const AudioTimingDeleted();
}

/// Screen for adjusting audio timing/offset in the video editor.
///
/// This screen is shown after selecting audio, allowing users to set where
/// the music loop starts in the sound and, with [enableLoopLength], how long
/// it is. With "Snap to beat" on, the start snaps onto the hits of the sound
/// and the length onto whole beats.
///
/// Returns an [AudioTimingResult] via [Navigator.pop]:
/// - [AudioTimingConfirmed] with the updated sound when confirmed
/// - [AudioTimingDeleted] when the user deletes the audio
/// - `null` when cancelled (back navigation)
class VideoAudioEditorTimingScreen extends ConsumerStatefulWidget {
  /// Creates the audio timing screen.
  const VideoAudioEditorTimingScreen({
    required this.sound,
    this.enableDeleteButton = true,
    this.enableLoopLength = false,
    this.maxDuration = VideoEditorConstants.maxDuration,
    @visibleForTesting this.clipPlayer,
    super.key,
  });

  /// The sound to edit timing for.
  final AudioEvent sound;

  /// The longest the video plays, and so how much of the sound it can use:
  /// one video's [VideoEditorConstants.maxDuration], or a 60s recording's
  /// minute.
  final Duration maxDuration;

  /// Whether the delete button is shown in the toolbar.
  final bool enableDeleteButton;

  /// Whether the loop can be made shorter than the longest video, with a
  /// handle at the selection's end.
  ///
  /// Only the editor adding a song turns it on: it fits the sound's end to
  /// the clips afterwards. The camera records its takes against the whole
  /// sound, and a track already on the timeline keeps its window there.
  final bool enableLoopLength;

  /// Optional audio clip player override for tests.
  @visibleForTesting
  final AudioClipPlayer? clipPlayer;

  @visibleForTesting
  static const videoDurationSegmentKey = Key(
    'video-audio-timing-video-duration-segment',
  );

  @visibleForTesting
  static const waveformSelectionKey = Key(
    'video-audio-timing-waveform-selection',
  );

  @visibleForTesting
  static const loopLengthHandleKey = Key(
    'video-audio-timing-loop-length-handle',
  );

  @override
  ConsumerState<VideoAudioEditorTimingScreen> createState() =>
      _VideoAudioEditorTimingScreenState();
}

class _VideoAudioEditorTimingScreenState
    extends ConsumerState<VideoAudioEditorTimingScreen>
    with SingleTickerProviderStateMixin {
  late final SoundWaveformBloc _waveformBloc;
  late final AnimationController _flingController;
  late final AudioTimingCubit _audioTimingCubit;

  /// What a finger is moving, so snapping onto a hit or a beat is felt. A
  /// fling flies past many of them, so it stays quiet.
  _Dragging _dragging = _Dragging.none;

  /// Where the drag on the length handle has taken the loop's length, in
  /// seconds of the sound, before it snaps to the beat.
  double _draggedLoopSecs = 0;

  /// Friction for momentum scrolling (higher = stops faster).
  static const double _friction = 0.015;

  @override
  void initState() {
    super.initState();
    // The preview, the waveform and the beat all read the same song; one cache
    // downloads it once for all of them.
    final remoteAudioCache = ref.read(remoteAudioCacheProvider);
    _waveformBloc = SoundWaveformBloc(remoteAudioCache: remoteAudioCache);
    _flingController = AnimationController.unbounded(vsync: this);
    _flingController.addListener(_onFlingUpdate);
    _audioTimingCubit = AudioTimingCubit(
      sound: widget.sound,
      clipPlayer:
          widget.clipPlayer ??
          AudioClipPlayer(
            remoteAudioCache: remoteAudioCache,
            streamUnlessCached: true,
          ),
      // Both live as long as the app, so reading them once is enough.
      rhythmService: ref.read(soundRhythmServiceProvider),
      sharedPreferences: ref.read(sharedPreferencesProvider),
      canChangeLength: widget.enableLoopLength,
      maxDuration: widget.maxDuration,
    );

    // Delay initialization until after first frame
    addPostFrameCallbackIfMounted(() {
      _runDetached(_audioTimingCubit.initialize(), 'initialize audio timing');
      _extractWaveform();
    });
  }

  void _runDetached(Future<void> operation, String description) {
    runDetached(
      operation,
      description,
      logName: 'VideoAudioEditorTimingScreen',
      category: LogCategory.video,
    );
  }

  @override
  void dispose() {
    _flingController
      ..removeListener(_onFlingUpdate)
      ..dispose();
    _runDetached(_waveformBloc.close(), 'close waveform bloc');
    _runDetached(_audioTimingCubit.close(), 'close audio timing cubit');
    super.dispose();
  }

  void _onFlingUpdate() {
    final offset = _flingController.value.clamp(0.0, 1.0);
    _audioTimingCubit.updateOffset(offset);
    // Resume audio at end of fling (when velocity approaches 0)
    if (_flingController.velocity.abs() < 0.001) {
      _runDetached(_audioTimingCubit.resumePlayback(), 'resume audio playback');
    }
  }

  void _handleFling(double velocity) {
    _dragging = _Dragging.none;
    // If velocity is too low, just resume audio immediately
    if (velocity.abs() < 0.01) {
      _runDetached(_audioTimingCubit.resumePlayback(), 'resume audio playback');
      return;
    }

    // Convert velocity to offset units (normalized 0-1 range)
    // Positive velocity = moving right/forward in audio
    final simulation = FrictionSimulation(
      _friction,
      _audioTimingCubit.state.startOffset,
      velocity,
    );
    _flingController.animateWith(simulation);
  }

  void _handleOffsetChanged(double offset) {
    _flingController.stop();
    _audioTimingCubit.updateOffset(offset);
  }

  /// Pauses audio playback when dragging starts.
  void _handleDragStart() {
    _dragging = _Dragging.start;
    _runDetached(_audioTimingCubit.pausePlayback(), 'pause audio playback');
  }

  void _handleLoopDragStart() {
    _flingController.stop();
    _dragging = _Dragging.loop;
    _draggedLoopSecs = _audioTimingCubit.playedLoopSecs;
    _runDetached(_audioTimingCubit.pausePlayback(), 'pause audio playback');
  }

  void _handleLoopDragUpdate(double deltaSecs) {
    _draggedLoopSecs = (_draggedLoopSecs + deltaSecs).clamp(
      0.0,
      _audioTimingCubit.selectionSecs,
    );
    _audioTimingCubit.updateLoopLength(_draggedLoopSecs);
  }

  void _handleLoopDragEnd() {
    _dragging = _Dragging.none;
    _runDetached(_audioTimingCubit.resumePlayback(), 'resume audio playback');
  }

  /// Makes the loop one step longer ([steps] > 0) or shorter: a beat when it
  /// snaps to the beat, else a quarter of a second. For screen readers,
  /// which cannot drag the handle.
  void _nudgeLoopLength(int steps) {
    final beat = _audioTimingCubit.state.snapBeat;
    final step = beat == null ? _loopNudgeSecs : beat.inMicroseconds / 1e6;
    _audioTimingCubit.updateLoopLength(
      _audioTimingCubit.playedLoopSecs + steps * step,
    );
    _runDetached(_audioTimingCubit.resumePlayback(), 'resume audio playback');
  }

  /// Whether a drag just snapped the start onto another hit, or the length
  /// onto another whole number of beats.
  bool _snapped(AudioTimingState previous, AudioTimingState current) =>
      switch (_dragging) {
        _Dragging.none => false,
        _Dragging.start =>
          current.startOnset != null &&
              current.startOnset != previous.startOnset,
        _Dragging.loop =>
          current.snapBeat != null && current.loopSecs != previous.loopSecs,
      };

  /// Taps once on every snap, harder when the loop becomes a whole number of
  /// bars.
  void _tapSnap() {
    final beats = _dragging == _Dragging.loop
        ? _audioTimingCubit.loopBeats
        : null;
    _runDetached(
      beats != null && beats % 4 == 0
          ? HapticFeedback.lightImpact()
          : HapticFeedback.selectionClick(),
      'snap haptic',
    );
  }

  /// Called from onDragEnd — audio resume is handled by _handleFling.
  void _handleDragEnd() {
    // Audio resume is handled by _handleFling / _onFlingUpdate
  }

  void _extractWaveform() {
    final event = SoundWaveformExtract.forSound(widget.sound);
    if (event != null) {
      _waveformBloc.add(event);
    }
  }

  Future<void> _deleteAudio() async {
    await _audioTimingCubit.stopPlayback();
    if (mounted) context.pop<AudioTimingResult>(const AudioTimingDeleted());
  }

  Future<void> _confirmSelection() async {
    await _audioTimingCubit.stopPlayback();
    final updatedSound = _audioTimingCubit.confirmedSound();
    if (mounted) {
      context.pop<AudioTimingResult>(AudioTimingConfirmed(updatedSound));
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _waveformBloc),
        BlocProvider.value(value: _audioTimingCubit),
      ],
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: VineTheme.transparent,
          systemNavigationBarColor: VineTheme.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: VineTheme.transparent,
          body: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: VineTheme.scrim65),

              // Content
              SafeArea(
                child: Column(
                  children: [
                    // Top bar
                    VideoEditorToolbar(
                      closeIcon: widget.enableDeleteButton ? .trash : .x,
                      closeType: widget.enableDeleteButton
                          ? .error
                          : .ghostOverMedia,
                      closeSemanticLabel: widget.enableDeleteButton
                          ? context.l10n.videoEditorRemoveAudioSemanticLabel
                          : context.l10n
                                .videoEditorDiscardToolChangesSemanticLabel(
                                  context.l10n.videoEditorAudioLabel,
                                ),
                      doneSemanticLabel: context.l10n
                          .videoEditorApplyToolChangesSemanticLabel(
                            context.l10n.videoEditorAudioLabel,
                          ),
                      onClose: widget.enableDeleteButton
                          ? () => _runDetached(_deleteAudio(), 'delete audio')
                          : context.pop,
                      onDone: () => _runDetached(
                        _confirmSelection(),
                        'confirm audio timing',
                      ),
                      center: Flexible(
                        child: IgnorePointer(
                          child: VideoEditorAudioChip(
                            selectedSound: widget.sound,
                            maxDuration: widget.maxDuration,
                            onSoundChanged: (_) {},
                          ),
                        ),
                      ),
                    ),

                    const Expanded(child: _PreviewStatus()),

                    // Bottom controls
                    BlocConsumer<AudioTimingCubit, AudioTimingState>(
                      listenWhen: _snapped,
                      listener: (_, _) => _tapSnap(),
                      builder: (context, timingState) {
                        return _BottomControls(
                          startOffset: timingState.startOffset,
                          startSecs: timingState.startSecs,
                          audioDuration: timingState.audioDuration,
                          selectionSecs: _audioTimingCubit.selectionSecs,
                          loopSecs: _audioTimingCubit.playedLoopSecs,
                          canChangeLength: widget.enableLoopLength,
                          snap: _SnapInfo(
                            enabled: timingState.snapToBeat,
                            beat: timingState.snapBeat,
                            beats: timingState.snapBeat == null
                                ? const []
                                : timingState.beatGrid,
                            loopBeats: _audioTimingCubit.loopBeats,
                            status: timingState.beatStatus,
                          ),
                          videoSecs: _audioTimingCubit.maxDurationSecs,
                          onOffsetChanged: _handleOffsetChanged,
                          onFling: _handleFling,
                          onDragStart: _handleDragStart,
                          onDragEnd: _handleDragEnd,
                          loopHandle: _LoopHandleCallbacks(
                            onDragStart: _handleLoopDragStart,
                            onDragUpdate: _handleLoopDragUpdate,
                            onDragEnd: _handleLoopDragEnd,
                            onNudge: _nudgeLoopLength,
                          ),
                          onSnapChanged: (enabled) => _runDetached(
                            _audioTimingCubit.setSnapToBeat(enabled: enabled),
                            'set snap to beat',
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Says why nothing is heard yet: a spinner while the sound downloads, a
/// message when it could not be loaded.
class _PreviewStatus extends StatelessWidget {
  const _PreviewStatus();

  /// How long a load runs before the spinner starts to show, so resuming a
  /// sound that is already downloaded does not flash it. Reduced motion skips
  /// this delay together with the fade.
  static const _spinnerDelay = Duration(milliseconds: 200);
  static const _fade = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    final status = context.select(
      (AudioTimingCubit cubit) => cubit.state.previewStatus,
    );
    final reduceMotion = context.reduceMotion;
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const .fromLTRB(16, 0, 16, 16),
        child: AnimatedSwitcher(
          duration: reduceMotion ? Duration.zero : _spinnerDelay + _fade,
          reverseDuration: reduceMotion ? Duration.zero : _fade,
          switchInCurve: Interval(
            _spinnerDelay.inMilliseconds /
                (_spinnerDelay + _fade).inMilliseconds,
            1,
            curve: Curves.easeOut,
          ),
          switchOutCurve: Curves.easeIn,
          // The default one keys the transition by its child, which throws
          // when a status returns while it still fades out.
          transitionBuilder: (child, animation) =>
              FadeTransition(opacity: animation, child: child),
          child: switch (status) {
            AudioPreviewStatus.loading => SizedBox.square(
              key: const ValueKey(AudioPreviewStatus.loading),
              dimension: 24,
              child: DivineCircularProgressIndicator(
                strokeWidth: 2,
                color: VineTheme.whiteText,
                semanticsLabel: context.l10n.commonLoading,
              ),
            ),
            AudioPreviewStatus.failed => Semantics(
              key: const ValueKey(AudioPreviewStatus.failed),
              liveRegion: true,
              child: Text(
                context.l10n.soundPreviewFailed,
                style: VineTheme.bodyMediumFont(color: VineTheme.whiteText),
                textAlign: .center,
              ),
            ),
            AudioPreviewStatus.initial ||
            AudioPreviewStatus.ready => const SizedBox.shrink(),
          },
        ),
      ),
    );
  }
}

/// What a finger is moving on the timing screen.
enum _Dragging {
  /// Nothing.
  none,

  /// The selection's start, by dragging the waveform or the overview bar.
  start,

  /// The loop's end, by its handle.
  loop,
}

/// Bottom controls with instruction text and timeline selector.
class _BottomControls extends StatelessWidget {
  const _BottomControls({
    required this.startOffset,
    required this.startSecs,
    required this.audioDuration,
    required this.selectionSecs,
    required this.loopSecs,
    required this.canChangeLength,
    required this.snap,
    required this.videoSecs,
    required this.onOffsetChanged,
    required this.onFling,
    required this.onDragStart,
    required this.onDragEnd,
    required this.loopHandle,
    required this.onSnapChanged,
  });

  final double startOffset;

  /// Where the selection starts in the sound, in seconds, snapped or not.
  final double startSecs;

  /// Audio duration in seconds, or null if unknown.
  final double? audioDuration;

  /// Seconds of audio the video plays at its longest: the sound's speed
  /// times the video's longest length.
  final double selectionSecs;

  /// Seconds of the sound the loop plays.
  final double loopSecs;

  /// Whether the loop's length can be changed.
  final bool canChangeLength;

  final _SnapInfo snap;

  /// Seconds the video plays at its longest.
  final double videoSecs;
  final ValueChanged<double> onOffsetChanged;
  final ValueChanged<double> onFling;
  final VoidCallback onDragStart;
  final VoidCallback onDragEnd;
  final _LoopHandleCallbacks loopHandle;
  final ValueChanged<bool> onSnapChanged;

  @override
  Widget build(BuildContext context) {
    // Both tracks span the controls' width inside their 16 px padding, which
    // a side safe area (a status bar column in landscape) narrows below the
    // screen's.
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Instruction text
          Padding(
            padding: const .symmetric(horizontal: 16),
            child: Text(
              context.l10n.videoEditorAudioSegmentInstruction,
              style: VineTheme.bodySmallFont(
                color: context.vineColors.primaryText,
              ),
              textAlign: .center,
            ),
          ),

          const SizedBox(height: 28),

          // Video duration timeline (top bar with green segment)
          _VideoDurationTimeline(
            spanWidth: constraints.maxWidth - _trackPadding * 2,
            startOffset: startOffset,
            startSecs: startSecs,
            audioDuration: audioDuration,
            loopSecs: loopSecs,
            onOffsetChanged: onOffsetChanged,
            onFling: onFling,
            onDragStart: onDragStart,
            onDragEnd: onDragEnd,
          ),

          const SizedBox(height: 18),

          // Audio waveform with draggable selection
          _AudioWaveformSelector(
            spanWidth: constraints.maxWidth - _trackPadding * 2,
            startOffset: startOffset,
            startSecs: startSecs,
            audioDuration: audioDuration,
            selectionSecs: selectionSecs,
            loopSecs: loopSecs,
            beat: snap.beat,
            beats: snap.beats,
            loopHandle: canChangeLength ? loopHandle : null,
            videoSecs: videoSecs,
            onOffsetChanged: onOffsetChanged,
            onFling: onFling,
            onDragStart: onDragStart,
            onDragEnd: onDragEnd,
          ),

          _SnapToBeatTile(
            snap: snap,
            loopSecs: canChangeLength ? loopSecs : null,
            onChanged: onSnapChanged,
          ),
        ],
      ),
    );
  }
}

/// What the timing screen shows about snapping to the beat.
class _SnapInfo {
  const _SnapInfo({
    required this.enabled,
    required this.beat,
    required this.beats,
    required this.loopBeats,
    required this.status,
  });

  /// Whether the selection snaps to the beat.
  final bool enabled;

  /// How long one beat lasts, while [enabled] and the sound beats steadily.
  final Duration? beat;

  /// Where the sound's beats fall, from its start, while [beat] is known.
  final List<Duration> beats;

  /// How many beats long the loop is, when it is a whole number of [beat]s.
  final int? loopBeats;

  /// How far reading the beat has come.
  final BeatAnalysisStatus status;
}

/// What dragging, or a screen reader adjusting, the loop's end handle does.
class _LoopHandleCallbacks {
  const _LoopHandleCallbacks({
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
    required this.onNudge,
  });

  final VoidCallback onDragStart;

  /// Called with how many seconds of the sound the finger moved the end by.
  final ValueChanged<double> onDragUpdate;
  final VoidCallback onDragEnd;

  /// Called with `1` to make the loop a step longer, `-1` a step shorter.
  final ValueChanged<int> onNudge;
}

/// The space each track keeps from the sides of the controls.
const double _trackPadding = 16;

/// How many seconds a screen reader's step changes a loop that does not snap
/// to the beat by.
const double _loopNudgeSecs = 0.25;

/// Converts [seconds] of audio into a [Duration].
Duration _secondsToDuration(double seconds) =>
    Duration(milliseconds: (seconds * 1000).toInt());

/// [seconds] of a loop, for reading: two decimals at most, so a loop of
/// 3.75 s shows as it is.
String _loopSecondsLabel(AppLocalizations l10n, double seconds) =>
    NumberFormat('0.0#', l10n.localeName).format(seconds);

/// Width of the marker representing [selectionSecs] of audio (the longest
/// loop on the waveform, the chosen loop on the overview bar), on a bar
/// where [trackWidth] pixels span [audioDurationSecs] of audio.
///
/// [minWidth] floors the result — the two callers floor it for unrelated
/// reasons (visibility above, scrub resolution below), so the floor stays at
/// the call site rather than being baked in here.
double _maxDurationSegmentWidth({
  required double trackWidth,
  required double audioDurationSecs,
  required double selectionSecs,
  required double minWidth,
}) {
  if (audioDurationSecs <= selectionSecs) return trackWidth;
  return (trackWidth * selectionSecs / audioDurationSecs).clamp(
    math.min(minWidth, trackWidth),
    trackWidth,
  );
}

/// Video duration timeline showing where the selected segment will play.
class _VideoDurationTimeline extends StatelessWidget {
  const _VideoDurationTimeline({
    required this.spanWidth,
    required this.startOffset,
    required this.startSecs,
    required this.audioDuration,
    required this.loopSecs,
    required this.onOffsetChanged,
    required this.onFling,
    required this.onDragStart,
    required this.onDragEnd,
  });

  /// Smallest the segment marker may be drawn.
  ///
  /// Keeps it visible on very long tracks, where its true share of the bar
  /// falls below a few pixels.
  static const double _minSegmentWidth = 12;

  /// The width the track spans, inside its padding.
  final double spanWidth;

  final double startOffset;

  /// Where the selection starts in the sound, in seconds.
  final double startSecs;

  /// Audio duration in seconds, or null if unknown.
  final double? audioDuration;

  /// Seconds of the sound the loop plays.
  final double loopSecs;

  final ValueChanged<double> onOffsetChanged;
  final ValueChanged<double> onFling;
  final VoidCallback onDragStart;
  final VoidCallback onDragEnd;

  @override
  Widget build(BuildContext context) {
    final screenWidth = spanWidth;
    final audioDurationSecs = audioDuration ?? 0;

    // This bar spans the whole track, so the marker's share of it is the
    // loop's true share of the audio — the waveform below owns scrub
    // precision and sets its own zoom independently.
    final segmentWidth = _maxDurationSegmentWidth(
      trackWidth: screenWidth,
      audioDurationSecs: audioDurationSecs,
      selectionSecs: loopSecs,
      minWidth: _minSegmentWidth,
    );

    // Scrollable distance lets the segment's left edge reach
    // `audioDuration - minRemainingAudio`, so users can pick a late start
    // even when the trailing audio is shorter than the video duration.
    // `screenWidth` represents `audioDurationSecs` worth of time, so the
    // minimum-remaining slice occupies this many pixels on screen.
    final double maxScrollableDistance;
    if (audioDurationSecs <= 0 ||
        audioDurationSecs <= AudioTimingCubit.minRemainingAudioSecs) {
      maxScrollableDistance = 0;
    } else {
      final minRemainingWidth =
          screenWidth *
          (AudioTimingCubit.minRemainingAudioSecs / audioDurationSecs);
      maxScrollableDistance = (screenWidth - minRemainingWidth).clamp(
        0.0,
        double.infinity,
      );
    }

    // Where the start sits on the bar, on the hit it snapped onto if it did.
    final segmentLeft = audioDurationSecs > 0
        ? startSecs / audioDurationSecs * screenWidth
        : 0.0;
    // Shrink the segment when the remaining audio is shorter than the loop,
    // mirroring how [AudioTimingCubit] clamps the playable clip to the tail
    // of the source.
    final effectiveSegmentWidth = segmentWidth.clamp(
      0.0,
      (screenWidth - segmentLeft).clamp(0.0, double.infinity),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (_) => onDragStart(),
      onHorizontalDragUpdate: (details) {
        // Don't allow scrolling if selection fills the timeline
        if (maxScrollableDistance < 1) return;

        final delta = details.delta.dx;
        // Dragging right increases offset (moves segment right)
        final newOffset = (startOffset + delta / maxScrollableDistance).clamp(
          0.0,
          1.0,
        );
        onOffsetChanged(newOffset);
      },
      onHorizontalDragEnd: (details) {
        onDragEnd();
        if (maxScrollableDistance < 1) {
          // No scrolling possible, but still resume audio
          onFling(0);
          return;
        }
        // Convert velocity from pixels to normalized offset units
        final velocityInOffset =
            (details.primaryVelocity ?? 0) / maxScrollableDistance / 1000;
        onFling(velocityInOffset);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _trackPadding),
        child: SizedBox(
          height: kMinInteractiveDimension,
          child: Center(
            child: Container(
              height: 8,
              decoration: BoxDecoration(
                color: VineTheme.scrim65,
                borderRadius: .circular(4),
              ),
              child: Stack(
                children: [
                  Positioned(
                    left: segmentLeft,
                    child: Container(
                      key: VideoAudioEditorTimingScreen.videoDurationSegmentKey,
                      width: effectiveSegmentWidth,
                      height: 8,
                      decoration: BoxDecoration(
                        color: VineTheme.vineGreen,
                        borderRadius: BorderRadius.circular(4),
                        border: .all(
                          color: VineTheme.accentYellow,
                          width: 4,
                          strokeAlign: BorderSide.strokeAlignOutside,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Audio waveform with draggable green selection area.
class _AudioWaveformSelector extends StatelessWidget {
  const _AudioWaveformSelector({
    required this.spanWidth,
    required this.startOffset,
    required this.startSecs,
    required this.audioDuration,
    required this.selectionSecs,
    required this.loopSecs,
    required this.beat,
    required this.beats,
    required this.loopHandle,
    required this.videoSecs,
    required this.onOffsetChanged,
    required this.onFling,
    required this.onDragStart,
    required this.onDragEnd,
  });

  /// The width the track spans, inside its padding.
  final double spanWidth;

  final double startOffset;

  /// Where the selection starts in the sound, in seconds.
  final double startSecs;

  /// Audio duration in seconds, or null if unknown.
  final double? audioDuration;

  /// Seconds of audio the video plays at its longest: the sound's speed
  /// times the video's longest length.
  final double selectionSecs;

  /// Seconds of the sound the loop plays.
  final double loopSecs;

  /// How long one beat lasts, when the selection snaps to a steady one.
  final Duration? beat;

  /// Where the sound's beats fall, from its start, marked on the waveform
  /// while [beat] is known.
  final List<Duration> beats;

  /// What the handle at the loop's end does, or `null` without a handle.
  final _LoopHandleCallbacks? loopHandle;

  /// Seconds the video plays at its longest.
  final double videoSecs;
  final ValueChanged<double> onOffsetChanged;
  final ValueChanged<double> onFling;
  final VoidCallback onDragStart;
  final VoidCallback onDragEnd;

  @override
  Widget build(BuildContext context) {
    final screenWidth = spanWidth;
    final audioDurationSecs = audioDuration ?? 0;

    // Zoom is chosen for scrub precision, not to mirror the overview bar above.
    // `selectionWidth` pixels always represent [selectionSecs] of audio, so one
    // pixel of drag moves the in-point by `selectionSecs / selectionWidth`
    // seconds. Flooring that width at one pixel per video frame keeps the
    // in-point resolvable on the same grid the timeline ruler labels; a purely
    // proportional width collapses on long tracks, where a single pixel used to
    // jump roughly six frames.
    final selectionWidth = _maxDurationSegmentWidth(
      trackWidth: screenWidth,
      audioDurationSecs: audioDurationSecs,
      selectionSecs: selectionSecs,
      minWidth: videoSecs * VideoEditorConstants.editorFps,
    );
    // The longest loop is centered; a shorter one keeps its start there.
    final selectionLeft = (screenWidth - selectionWidth) / 2;

    // Every length below is derived from this one scale, so the bars, the
    // scrollable range and the shrinking tail cannot disagree about where a
    // second of audio sits.
    final pixelsPerSecond = selectionWidth / selectionSecs;

    // The canvas spans whichever is longer, the track or the video window:
    // audio shorter than the video leaves the remainder to the painter's
    // placeholder bars.
    final waveformSpanSecs = math.max(audioDurationSecs, selectionSecs);
    final fullWaveformWidth = waveformSpanSecs * pixelsPerSecond;

    // On-screen extent of the audio itself. Until the duration resolves there
    // is nothing to measure it against, so the placeholder canvas stands in.
    final trackWidth = audioDurationSecs > 0
        ? audioDurationSecs * pixelsPerSecond
        : fullWaveformWidth;

    // The in-point ranges from 0 to `audioDuration - minRemainingAudio`, so
    // the waveform scrolls by exactly that much audio — users can pick a late
    // start even when the trailing audio is shorter than the video.
    final maxScrollableDistance =
        ((audioDurationSecs - AudioTimingCubit.minRemainingAudioSecs) *
                pixelsPerSecond)
            .clamp(0.0, double.infinity);

    // Waveform position: at the start of the sound the track starts at the
    // selection's left edge; at the latest start only `minRemainingAudio` is
    // left inside it.
    final waveformLeft = selectionLeft - startSecs * pixelsPerSecond;

    // Shrink the green selection to the loop, and to the audio still under
    // it, so the box matches the actual playable clip (mirrors
    // [AudioTimingCubit._setClippedAudioSource]'s end clamp).
    final remainingSelectionWidth = (waveformLeft + trackWidth - selectionLeft)
        .clamp(0.0, double.infinity);
    final effectiveSelectionWidth = math.min(
      loopSecs * pixelsPerSecond,
      remainingSelectionWidth,
    );
    final beat = this.beat;
    final loopHandle = this.loopHandle;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (_) => onDragStart(),
      onHorizontalDragUpdate: (details) {
        // Don't allow scrolling if selection fills the waveform
        if (maxScrollableDistance < 1) return;

        final delta = details.delta.dx;
        // Invert delta: dragging right scrolls waveform left (increases offset)
        final newOffset = (startOffset - delta / maxScrollableDistance).clamp(
          0.0,
          1.0,
        );
        onOffsetChanged(newOffset);
      },
      onHorizontalDragEnd: (details) {
        onDragEnd();
        if (maxScrollableDistance < 1) {
          // No scrolling possible, but still resume audio
          onFling(0);
          return;
        }
        // Convert velocity from pixels to normalized offset units
        // Invert velocity to match inverted drag direction
        final velocityInOffset =
            -(details.primaryVelocity ?? 0) / maxScrollableDistance / 1000;
        onFling(velocityInOffset);
      },
      child: Container(
        padding: const .fromLTRB(16, 8, 16, 11),
        height: 85,
        color: context.vineColors.background,
        child: ClipRect(
          child: BlocBuilder<SoundWaveformBloc, SoundWaveformState>(
            builder: (context, waveformState) {
              final (
                leftChannel,
                rightChannel,
                readFraction,
              ) = switch (waveformState) {
                SoundWaveformLoaded(
                  :final leftChannel,
                  :final rightChannel,
                  :final readFraction,
                ) =>
                  (leftChannel, rightChannel, readFraction),
                _ => (null, null, 0.0),
              };
              final peak = leftChannel == null
                  ? WaveformConstants.amplitudeNormalizerFloor
                  : StereoWaveformPainter.peakOf(leftChannel, rightChannel);
              final reduceMotion = context.reduceMotion;

              return Stack(
                children: [
                  // Selection background, its start where the longest loop
                  // is centered
                  Positioned(
                    left: selectionLeft,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      key: VideoAudioEditorTimingScreen.waveformSelectionKey,
                      width: effectiveSelectionWidth,
                      decoration: BoxDecoration(
                        color: VineTheme.primary,
                        borderRadius: .circular(24),
                        border: Border.all(
                          color: VineTheme.accentYellow,
                          width: 4,
                        ),
                      ),
                    ),
                  ),

                  // Scrollable waveform (stereo bars) - offset based on selection
                  Positioned(
                    left: waveformLeft,
                    top: 10,
                    bottom: 10,
                    width: fullWaveformWidth,
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey(leftChannel != null),
                      tween: Tween(begin: 0, end: 1),
                      duration: WaveformConstants.animationDuration,
                      curve: WaveformConstants.animationCurve,
                      builder: (context, heightFactor, child) {
                        // The strip only translates while the user scrubs, so
                        // the boundary lets its raster be reused instead of
                        // re-running a paint that draws one bar per 5px of a
                        // strip many screens wide.
                        return RepaintBoundary(
                          child: ClipRRect(
                            borderRadius: .circular(24),
                            child: SizedBox.expand(
                              child: _WaveformRevealAnimation(
                                readFraction: readFraction,
                                peak: peak,
                                reduceMotion: reduceMotion,
                                builder: (revealedFraction, peak) =>
                                    CustomPaint(
                                      painter: StereoWaveformPainter(
                                        leftChannel:
                                            leftChannel ?? Float32List(0),
                                        rightChannel: rightChannel,
                                        // No progress indicator needed
                                        progress: 1.0,
                                        activeColor: VineTheme.whiteText,
                                        inactiveColor: VineTheme.whiteText,
                                        audioDuration: _secondsToDuration(
                                          audioDurationSecs,
                                        ),
                                        // The canvas is `waveformSpanSecs`
                                        // wide, not one video duration wide —
                                        // telling the painter otherwise
                                        // stretches the opening 6.3s across
                                        // the whole track.
                                        maxDuration: _secondsToDuration(
                                          waveformSpanSecs,
                                        ),
                                        heightFactor: heightFactor,
                                        revealedFraction: revealedFraction,
                                        peak: peak,
                                      ),
                                    ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // The sound's beats, moving with the waveform
                  if (beats.isNotEmpty)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _BeatTicksPainter(
                            beats: beats,
                            startSecs: startSecs,
                            pixelsPerSecond: pixelsPerSecond,
                            loopLeft: selectionLeft,
                            loopRight: selectionLeft + effectiveSelectionWidth,
                            outsideColor: context
                                .vineColors
                                .accentChipYellow
                                .onContainer
                                .withValues(alpha: 0.4),
                          ),
                        ),
                      ),
                    ),

                  // Selection overlay, its start where the longest loop is
                  // centered
                  Positioned(
                    left: selectionLeft,
                    top: 0,
                    bottom: 0,
                    child: IgnorePointer(
                      child: Container(
                        width: effectiveSelectionWidth,
                        decoration: BoxDecoration(
                          borderRadius: .circular(24),
                          border: Border.all(
                            color: VineTheme.accentYellow,
                            width: 4,
                          ),
                        ),
                      ),
                    ),
                  ),

                  if (loopHandle != null)
                    Positioned(
                      // Mostly inside the selection, so the handle stays
                      // reachable when the loop fills the track.
                      left: selectionLeft + effectiveSelectionWidth - 36,
                      top: 0,
                      bottom: 0,
                      width: 48,
                      child: _LoopLengthHandle(
                        loopSecs: loopSecs,
                        longestSecs: math.min(
                          selectionSecs,
                          audioDurationSecs > 0
                              ? audioDurationSecs - startSecs
                              : selectionSecs,
                        ),
                        stepSecs: beat == null
                            ? _loopNudgeSecs
                            : beat.inMicroseconds / 1e6,
                        pixelsPerSecond: pixelsPerSecond,
                        callbacks: loopHandle,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The handle at the end of the selection that makes the loop longer or
/// shorter.
class _LoopLengthHandle extends StatelessWidget {
  const _LoopLengthHandle({
    required this.loopSecs,
    required this.longestSecs,
    required this.stepSecs,
    required this.pixelsPerSecond,
    required this.callbacks,
  });

  /// Seconds of the sound the loop plays.
  final double loopSecs;

  /// The longest the loop can be, in seconds of the sound.
  final double longestSecs;

  /// How many seconds one step of a screen reader changes the loop by.
  final double stepSecs;

  /// How many pixels a second of the sound spans on the waveform.
  final double pixelsPerSecond;

  final _LoopHandleCallbacks callbacks;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shortest = math.min(AudioTimingCubit.shortestLoopSecs, longestSecs);
    String label(double seconds) => l10n.videoEditorEffectSeconds(
      _loopSecondsLabel(l10n, seconds.clamp(shortest, longestSecs)),
    );
    return Semantics(
      key: VideoAudioEditorTimingScreen.loopLengthHandleKey,
      slider: true,
      label: l10n.videoEditorAudioLoopLengthSemanticLabel,
      value: label(loopSecs),
      increasedValue: label(loopSecs + stepSecs),
      decreasedValue: label(loopSecs - stepSecs),
      onIncrease: () => callbacks.onNudge(1),
      onDecrease: () => callbacks.onNudge(-1),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) => callbacks.onDragStart(),
        onHorizontalDragUpdate: (details) =>
            callbacks.onDragUpdate(details.delta.dx / pixelsPerSecond),
        onHorizontalDragEnd: (_) => callbacks.onDragEnd(),
        child: Align(
          // Over the selection's right border: in the 48 px box that starts
          // 36 px before the edge, the 8 px handle's centre is 3.6 px inside.
          alignment: const Alignment(0.42, 0),
          child: Container(
            width: 8,
            height: 36,
            decoration: BoxDecoration(
              color: VineTheme.accentYellow,
              borderRadius: .circular(4),
              border: Border.all(color: VineTheme.primary, width: 1.5),
            ),
          ),
        ),
      ),
    );
  }
}

/// Marks the sound's beats where they lie on the waveform, all alike so a
/// mark keeps its look while the waveform scrolls: bright for the beats the
/// loop plays and faint for the others.
///
/// The beat at the loop's end is the next round's first and is faint, so the
/// bright marks count the loop's beats.
class _BeatTicksPainter extends CustomPainter {
  const _BeatTicksPainter({
    required this.beats,
    required this.startSecs,
    required this.pixelsPerSecond,
    required this.loopLeft,
    required this.loopRight,
    required this.outsideColor,
  });

  /// Where the beats fall in the sound, in order.
  final List<Duration> beats;

  /// Where in the sound the loop starts, at [loopLeft].
  final double startSecs;

  /// How many pixels a second of the sound spans.
  final double pixelsPerSecond;

  /// Where the loop starts and ends on the strip, in pixels.
  final double loopLeft;
  final double loopRight;

  /// The faint marks' color. They stand on the page's background, which
  /// changes with the appearance; the bright ones stand on the selection.
  final Color outsideColor;

  /// The selection's border, which the marks stand on.
  static const _border = 4.0;

  /// How near, in pixels, a beat at either end of the loop counts as on it:
  /// the grid follows the hits, so a loop of whole beats can end a fraction
  /// of a pixel off the beat.
  static const _onEdge = 2.0;

  /// How tall a mark is.
  static const _height = 10.0;

  @override
  void paint(Canvas canvas, Size size) {
    // Fewer than two pixels a beat would only paint a solid band.
    if (beats.length > 1 &&
        (beats[1] - beats[0]).inMicroseconds / 1e6 * pixelsPerSecond < 2) {
      return;
    }
    final inside = Paint()
      ..color = VineTheme.accentYellow
      ..strokeWidth = 2;
    final outside = Paint()
      ..color = outsideColor
      ..strokeWidth = 2;
    final bottom = size.height - _border;
    final from = _firstAtOrAfter(startSecs - loopLeft / pixelsPerSecond);
    for (var i = from; i < beats.length; i++) {
      final x =
          loopLeft +
          (beats[i].inMicroseconds / 1e6 - startSecs) * pixelsPerSecond;
      if (x > size.width) break;
      canvas.drawLine(
        Offset(x, bottom),
        Offset(x, bottom - _height),
        x >= loopLeft - _onEdge && x < loopRight - _onEdge ? inside : outside,
      );
    }
  }

  /// The index of the first beat at or after [secs].
  int _firstAtOrAfter(double secs) {
    var low = 0;
    var high = beats.length;
    while (low < high) {
      final middle = (low + high) >> 1;
      if (beats[middle].inMicroseconds / 1e6 < secs) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    return low;
  }

  @override
  bool shouldRepaint(_BeatTicksPainter oldDelegate) =>
      !identical(beats, oldDelegate.beats) ||
      startSecs != oldDelegate.startSecs ||
      pixelsPerSecond != oldDelegate.pixelsPerSecond ||
      loopLeft != oldDelegate.loopLeft ||
      loopRight != oldDelegate.loopRight ||
      outsideColor != oldDelegate.outsideColor;
}

/// The "Snap to beat" switch, with the loop's length or how reading the
/// beat is going under it.
class _SnapToBeatTile extends StatelessWidget {
  const _SnapToBeatTile({
    required this.snap,
    required this.loopSecs,
    required this.onChanged,
  });

  final _SnapInfo snap;

  /// Seconds of the sound the loop plays, or `null` when its length cannot
  /// be changed and is not worth showing.
  final double? loopSecs;

  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    String? subtitle;
    if (snap.enabled && snap.beat == null) {
      subtitle = switch (snap.status) {
        BeatAnalysisStatus.reading => l10n.videoEditorEffectsOnBeatFinding,
        BeatAnalysisStatus.done ||
        BeatAnalysisStatus.failed => l10n.videoEditorEffectsOnBeatNoBeat,
        BeatAnalysisStatus.idle => null,
      };
    }
    final loopSecs = this.loopSecs;
    if (subtitle == null && loopSecs != null) {
      final seconds = _loopSecondsLabel(l10n, loopSecs);
      final beats = snap.loopBeats;
      subtitle = beats == null
          ? l10n.videoEditorEffectSeconds(seconds)
          : l10n.videoEditorAudioLoopLengthBeats(seconds, beats);
    }
    // The tile paints its ink on the nearest Material, so the strip's
    // background is one.
    return Material(
      color: context.vineColors.background,
      child: DivineSwitchTile(
        title: l10n.videoEditorAudioSnapToBeat,
        subtitle: subtitle,
        value: snap.enabled,
        onChanged: onChanged,
      ),
    );
  }
}

/// Glides the waveform's read edge and its loudest sample to their latest
/// values, so a waveform shown as it is read grows in smoothly instead of
/// jumping a piece at a time, and rescales smoothly when a louder passage
/// arrives.
class _WaveformRevealAnimation extends StatelessWidget {
  const _WaveformRevealAnimation({
    required this.readFraction,
    required this.peak,
    required this.reduceMotion,
    required this.builder,
  });

  /// How much of the sound has been read, from 0 to 1.
  final double readFraction;

  /// The loudest sample read so far.
  final double peak;

  final bool reduceMotion;
  final Widget Function(double revealedFraction, double peak) builder;

  /// Several times the shortest gap between the waveforms the bloc emits
  /// while reading, so the edge glides between them instead of stepping.
  static const _revealDuration = Duration(milliseconds: 200);
  static const _rescaleDuration = Duration(milliseconds: 300);

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: readFraction),
      duration: reduceMotion ? Duration.zero : _revealDuration,
      builder: (context, revealedFraction, _) => TweenAnimationBuilder<double>(
        tween: Tween(begin: peak, end: peak),
        duration: reduceMotion ? Duration.zero : _rescaleDuration,
        curve: Curves.easeOut,
        builder: (context, animatedPeak, _) =>
            builder(revealedFraction, animatedPeak),
      ),
    );
  }
}
