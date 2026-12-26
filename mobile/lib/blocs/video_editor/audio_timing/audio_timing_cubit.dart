// ABOUTME: Cubit for the music loop picked from a sound in the video editor:
// ABOUTME: its start and length, snapped to the beat, and its looped preview.

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart' show AudioEvent, AudioSourceKind;
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/audio_event_speed.dart';
import 'package:openvine/models/video_editor/sound_rhythm.dart';
import 'package:openvine/services/video_editor/sound_rhythm_service.dart';
import 'package:openvine/utils/beat_snapping.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sound_service/sound_service.dart';
import 'package:unified_logger/unified_logger.dart';

part 'audio_timing_state.dart';

/// Cubit for managing audio timing state and playback in the video editor.
///
/// Handles:
/// - Audio playback of the selected loop, looped without a gap
/// - Start offset normalization (0.0-1.0 range)
/// - The loop's length, when [canChangeLength]
/// - Snapping the start onto the sound's hits and the length onto whole
///   beats, while the user moves them and [AudioTimingState.snapToBeat] is on
/// - Pause/resume during drag interactions
///
/// The fling physics animation remains in the widget layer since it
/// requires a [TickerProvider].
class AudioTimingCubit extends Cubit<AudioTimingState>
    with CloseGuardedEmit<AudioTimingState> {
  /// Creates an [AudioTimingCubit].
  ///
  /// The [sound] is the audio event to edit timing for.
  /// The preview plays with [clipPlayer], or with a plain [AudioClipPlayer].
  /// An optional [proVideoEditor] can be injected for testing; defaults to
  /// [ProVideoEditor.instance].
  /// The beat of the sound is read with [rhythmService]; without one the
  /// selection never snaps. Whether it snaps, off until the user turns it
  /// on, is remembered in [sharedPreferences]. [canChangeLength] lets the loop be shorter than
  /// the longest video.
  /// [maxDuration] is the longest the video plays: one video's
  /// [VideoEditorConstants.maxDuration], or a 60s recording's minute.
  AudioTimingCubit({
    required AudioEvent sound,
    AudioClipPlayer? clipPlayer,
    ProVideoEditor? proVideoEditor,
    SoundRhythmService? rhythmService,
    SharedPreferences? sharedPreferences,
    this.canChangeLength = false,
    Duration maxDuration = VideoEditorConstants.maxDuration,
  }) : _sound = sound,
       _maxDuration = maxDuration,
       _clipPlayer = clipPlayer ?? AudioClipPlayer(),
       _proVideoEditor = proVideoEditor ?? ProVideoEditor.instance,
       _rhythmService = rhythmService,
       _prefs = sharedPreferences,
       super(
         AudioTimingState(
           snapToBeat: sharedPreferences?.getBool(snapToBeatPrefsKey) ?? false,
         ),
       );

  final AudioEvent _sound;
  final Duration _maxDuration;
  final AudioClipPlayer _clipPlayer;
  final ProVideoEditor _proVideoEditor;
  final SoundRhythmService? _rhythmService;
  final SharedPreferences? _prefs;
  StreamSubscription<void>? _completionSubscription;
  StreamSubscription<bool>? _bufferingSubscription;
  StreamSubscription<Object>? _failureSubscription;
  StreamSubscription<SoundRhythm>? _rhythmSubscription;

  /// Counts requests to play, pause or stop, so a song still downloading does
  /// not start once a later request replaced the one that loaded it.
  int _playbackRequest = 0;

  /// Whether the loop's length can be changed, or the loop always spans
  /// [selectionSecs]. The recorder records takes against the whole sound, so
  /// only the editor lets it be shorter.
  final bool canChangeLength;

  static const _logName = 'AudioTimingCubit';

  /// Storage key of whether the selection snaps to the beat.
  static const snapToBeatPrefsKey = 'video_editor_snap_to_beat';

  /// An editing preference of this device, like the editor's other
  /// toggles, so it survives account switches.
  static const List<String> deviceScopedPrefsKeys = [snapToBeatPrefsKey];

  /// Minimum amount of audio (in seconds) that must remain playable after
  /// the chosen start offset.
  ///
  /// Bounds the scrollable range so users can position the start anywhere
  /// from `0` up to `audioDuration - minRemainingAudioSecs`, even when the
  /// remaining audio is shorter than the video's max duration. The video
  /// will simply play unscored audio for the trailing portion.
  static const double minRemainingAudioSecs = 0.5;

  /// The shortest loop, in seconds of the sound: shorter than a second, a
  /// loop is hardly music any more.
  static const double shortestLoopSecs = 1;

  /// The longest the video plays, in seconds.
  double get maxDurationSecs => _maxDuration.inMilliseconds / 1000.0;

  /// Seconds of the sound the video plays at its longest: the sound's
  /// (average) speed times the maximum video duration. The loop is at most
  /// this long, and this long unless [canChangeLength].
  double get selectionSecs => maxDurationSecs * _sound.averageSpeed;

  /// Seconds of the sound the user set the loop to: what they chose, or
  /// [selectionSecs] until they do. Near the sound's end less of it plays;
  /// see [playedLoopSecs].
  double get loopSecs => state.loopSecs ?? selectionSecs;

  /// Seconds of the sound the loop plays: [loopSecs], cut short where the
  /// sound ends.
  double get playedLoopSecs {
    final audioDuration = state.audioDuration;
    if (audioDuration == null || audioDuration <= 0) return loopSecs;
    return math.max(0, math.min(loopSecs, audioDuration - state.startSecs));
  }

  /// How many beats long the loop is, when it snaps to a steady beat and
  /// is a whole number of them.
  int? get loopBeats {
    final beat = state.snapBeat;
    if (beat == null) return null;
    return beatsIn(_duration(playedLoopSecs), beat);
  }

  double get _scrollableAudioSecs => state.scrollableAudioSecs;

  /// Initializes the cubit: computes initial offset, starts playback.
  ///
  /// Should be called once after the cubit is created, typically in
  /// a post-frame callback.
  Future<void> initialize() async {
    // Sounds from Nostr sometimes don't carry a duration tag — fall back to
    // probing the audio source via ProVideoEditor.getMetadata so the timeline
    // selector still works.
    var audioDuration = _sound.duration ?? 0;
    if (audioDuration <= 0) {
      emitIfOpen(state.copyWith(previewStatus: AudioPreviewStatus.loading));
      audioDuration = await _resolveAudioDurationSecs();
    }

    // Restore previous selection offset (normalized 0-1)
    var initialOffset = 0.0;
    final scrollableAudioSecs = (audioDuration - minRemainingAudioSecs).clamp(
      0.0,
      double.infinity,
    );
    if (scrollableAudioSecs > 0) {
      final startTimeSecs = _sound.startOffset.inMilliseconds / 1000.0;
      initialOffset = (startTimeSecs / scrollableAudioSecs).clamp(0.0, 1.0);
    }

    emitIfOpen(
      state.copyWith(
        startOffset: initialOffset,
        audioDuration: audioDuration,
        loopSecs: _initialLoopSecs(),
      ),
    );

    // Listen for audio completion to restart loop
    _completionSubscription = _clipPlayer.completionStream.listen(
      (_) => unawaited(_onPlaybackCompleted()),
    );
    _bufferingSubscription = _clipPlayer.bufferingStream.listen(_onBuffering);
    _failureSubscription = _clipPlayer.failureStream.listen(_onPreviewFailed);

    if (state.snapToBeat) _readBeat();
    await _loadAndPlayAudio();
  }

  /// The loop's length when the screen opens: the sound's window on the
  /// timeline, when it has one and its length can be changed, else
  /// [selectionSecs].
  double _initialLoopSecs() {
    final endTime = _sound.endTime;
    if (!canChangeLength || endTime == null || endTime <= _sound.startTime) {
      return selectionSecs;
    }
    final played = _sound.sourceSpanOf(endTime - _sound.startTime);
    return (played.inMicroseconds / 1e6).clamp(
      math.min(shortestLoopSecs, selectionSecs),
      selectionSecs,
    );
  }

  /// Moves the selection's start to [offset] (e.g. from drag or fling).
  ///
  /// While [AudioTimingState.snapToBeat] is on, the start snaps onto a beat
  /// of the sound within [loopStartSnapReach] of [offset], or onto a hit when
  /// the sound has no steady beat.
  void updateOffset(double offset) {
    final clamped = offset.clamp(0.0, 1.0);
    final scrollable = _scrollableAudioSecs;
    // On a steady beat the start lands on the beats, not on a hit between
    // them; without one, on any hit.
    final targets = state.snapBeat != null && state.beatGrid.isNotEmpty
        ? state.beatGrid
        : state.rhythm.onsets;
    final onset = state.snapToBeat
        ? nearestOnset(targets, _duration(clamped * scrollable))
        : null;
    final fits = onset != null && onset.inMicroseconds / 1e6 <= scrollable;
    emitIfOpen(
      state.copyWith(
        startOffset: clamped,
        startOnset: fits ? onset : null,
        clearStartOnset: !fits,
      ),
    );
  }

  /// Sets how much of the sound the loop plays to [secs], when
  /// [canChangeLength].
  ///
  /// While the sound beats steadily and [AudioTimingState.snapToBeat] is on,
  /// the length snaps to a whole number of beats. It stays between
  /// [shortestLoopSecs] and the audio left after the start, at most
  /// [selectionSecs].
  void updateLoopLength(double secs) {
    if (!canChangeLength) return;
    final longest = math.min(
      selectionSecs,
      (state.audioDuration ?? selectionSecs) - state.startSecs,
    );
    final shortest = math.min(shortestLoopSecs, longest);
    if (longest <= 0) return;
    final beat = state.snapBeat;
    final loop = beat == null
        ? secs.clamp(shortest, longest)
        : snapLoopLength(
                _duration(secs),
                beat: beat,
                shortest: _duration(shortest),
                longest: _duration(longest),
              ).inMicroseconds /
              1e6;
    emitIfOpen(state.copyWith(loopSecs: loop, isLoopLengthChanged: true));
  }

  /// Turns snapping to the beat on or off and remembers the choice.
  ///
  /// The selection stays where it is; it snaps the next time it moves.
  Future<void> setSnapToBeat({required bool enabled}) async {
    if (state.snapToBeat == enabled) return;
    emitIfOpen(state.copyWith(snapToBeat: enabled));
    if (enabled) _readBeat();
    await _prefs?.setBool(snapToBeatPrefsKey, enabled);
  }

  /// Pauses audio playback (e.g. when drag starts).
  Future<void> pausePlayback() async {
    _playbackRequest++;
    await _clipPlayer.pause();
    emitIfOpen(state.copyWith(isPlaying: false));
  }

  /// Resumes audio playback from the current offset.
  ///
  /// Re-creates the clipped audio source to match the current offset and
  /// starts playback — the same work [_loadAndPlayAudio] does on entry, and
  /// deliberately the same guard. `setClip` reaches `AudioPlayer.load`, and a
  /// clip the platform cannot open (an evicted cache file, a CDN that served
  /// no playable body) raises a `PlatformException` there. That is an
  /// expected failure of loading remote media, not a defect. Before the
  /// timing screen ran this through `runDetached` (#9227), it escaped to the
  /// uncaught-zone reporter on every drag-to-resume.
  ///
  /// The start the drag or fling left the selection at becomes its resting
  /// place first, so the next drag moves on from the hit it snapped onto.
  Future<void> resumePlayback() {
    final scrollable = _scrollableAudioSecs;
    if (state.startOnset != null && scrollable > 0) {
      emitIfOpen(
        state.copyWith(
          startOffset: (state.startSecs / scrollable).clamp(0.0, 1.0),
        ),
      );
    }
    return _loadAndPlayAudio();
  }

  /// Stops audio playback completely.
  Future<void> stopPlayback() async {
    _playbackRequest++;
    await _clipPlayer.stop();
    emitIfOpen(state.copyWith(isPlaying: false));
  }

  /// Calculates the [Duration] start offset for the confirmed selection.
  ///
  /// Converts the normalized offset (0.0-1.0), or the hit the start snapped
  /// onto, back to an actual time position in the audio track.
  Duration calculateStartOffset() => _duration(state.startSecs);

  /// [_sound] as the user set it up: starting at [calculateStartOffset],
  /// with the duration the screen resolved when the sound had none, and,
  /// when the user changed the loop's length, a window on the timeline that
  /// plays [playedLoopSecs] of it.
  AudioEvent confirmedSound() {
    final startOffset = calculateStartOffset();
    var sound = _sound.copyWith(
      startOffset: startOffset,
      duration: _sound.duration ?? state.audioDuration,
    );
    if (canChangeLength && state.isLoopLengthChanged) {
      final audioDuration = state.audioDuration;
      final left = audioDuration == null
          ? loopSecs
          : audioDuration - state.startSecs;
      final loop = _duration(math.min(loopSecs, left));
      sound = sound.copyWith(
        endTime: sound.startTime + sound.timelineSpanOf(loop),
      );
    }
    return sound;
  }

  /// Starts reading the sound's hits and beat, from around the selection's
  /// start outward, unless it is being read already.
  void _readBeat() {
    final service = _rhythmService;
    final audioDuration = state.audioDuration ?? 0;
    if (service == null ||
        _rhythmSubscription != null ||
        audioDuration <= 0 ||
        !audioDuration.isFinite ||
        state.beatStatus == BeatAnalysisStatus.done) {
      return;
    }
    emitIfOpen(state.copyWith(beatStatus: BeatAnalysisStatus.reading));
    _rhythmSubscription = service
        .analyze(
          _sound,
          length: _duration(audioDuration),
          around: _duration(state.startSecs),
        )
        .listen(
          (rhythm) {
            final beat = rhythm.steadyBeat;
            emitIfOpen(
              state.copyWith(
                rhythm: rhythm,
                beatGrid: beat == null
                    ? const []
                    : beatGrid(
                        rhythm.onsets,
                        beat: beat,
                        // Up to where the file ends, when it is shorter than
                        // the sound claims to be.
                        length: rhythm.length ?? _duration(audioDuration),
                      ),
                beatStatus: rhythm.isComplete
                    ? BeatAnalysisStatus.done
                    : BeatAnalysisStatus.reading,
              ),
            );
          },
          // A sound that cannot be read, offline or in a format the platform
          // cannot decode, keeps snapping to what was read before. Turning
          // snapping off and on again reads it anew. The observer keeps such
          // media failures out of crash reports and forwards defects.
          onError: (Object error, StackTrace stackTrace) {
            _rhythmSubscription = null;
            Log.warning(
              'Could not read the beat of ${_sound.id}: $error',
              name: _logName,
              category: LogCategory.video,
              error: error,
              stackTrace: stackTrace,
            );
            addError(error, stackTrace);
            emitIfOpen(state.copyWith(beatStatus: BeatAnalysisStatus.failed));
          },
          cancelOnError: true,
        );
  }

  static Duration _duration(double seconds) =>
      Duration(microseconds: (seconds * 1e6).round());

  /// Called when playback completes: restarts a player that stopped at the
  /// clip's end even though it loops ([AudioClipPlayer.setLooping]).
  Future<void> _onPlaybackCompleted() async {
    await _clipPlayer.seek(Duration.zero);
    await _clipPlayer.play();
  }

  /// Shows a streamed preview as loading again while it waits for data.
  void _onBuffering(bool isBuffering) {
    if (!state.isPlaying) return;
    emitIfOpen(
      state.copyWith(
        previewStatus: isBuffering
            ? AudioPreviewStatus.loading
            : AudioPreviewStatus.ready,
      ),
    );
  }

  void _onPreviewFailed(Object error) {
    if (!state.isPlaying) return;
    Log.error('Preview failed: $error', name: _logName, error: error);
    emitIfOpen(
      state.copyWith(
        isPlaying: false,
        previewStatus: AudioPreviewStatus.failed,
      ),
    );
  }

  /// Resolves the audio duration in seconds via [ProVideoEditor.getMetadata]
  /// when the [AudioEvent] does not carry a duration value.
  ///
  /// Returns 0 if the audio source is unavailable or metadata extraction
  /// fails.
  Future<double> _resolveAudioDurationSecs() async {
    final resolved = _sound.resolvedSource;
    if (resolved == null) return 0;

    // Imported audio stores an on-disk path; probing it as a network URL
    // throws "No host specified in URI" (issue #5579). resolvedSource picks
    // the right loader so this mirrors the recorder and waveform paths.
    final source = switch (resolved.kind) {
      AudioSourceKind.asset => EditorVideo.asset(resolved.path),
      AudioSourceKind.file => EditorVideo.file(File(resolved.path)),
      AudioSourceKind.network => EditorVideo.network(resolved.path),
    };

    try {
      final metadata = await _proVideoEditor.getMetadata(source);
      return metadata.duration.inMilliseconds / 1000.0;
    } catch (e, s) {
      Log.error(
        'Failed to resolve audio duration for ${_sound.id}: $e',
        name: _logName,
        error: e,
        stackTrace: s,
      );
      return 0;
    }
  }

  /// Loads the selected audio and starts looped playback, unless playback was
  /// paused, stopped or requested anew while it loaded.
  ///
  /// Completes once the preview is paused or stopped: the player's `play`
  /// does not return before that.
  Future<void> _loadAndPlayAudio() async {
    // initialize plays the selection once it knows how long the sound is.
    if (state.audioDuration == null) return;
    final request = ++_playbackRequest;
    bool isSuperseded() => isClosed || request != _playbackRequest;

    emitIfOpen(state.copyWith(previewStatus: AudioPreviewStatus.loading));
    try {
      final hasSource = await _setClippedAudioSource();
      if (isSuperseded()) return;
      if (!hasSource) {
        emitIfOpen(state.copyWith(previewStatus: AudioPreviewStatus.failed));
        return;
      }
      // The player loops the clip itself, so the preview closes the loop
      // without the gap a restart after completion leaves: what the loop
      // sounds like in the video. _onPlaybackCompleted still restarts a
      // player that stops at the end anyway.
      await _clipPlayer.setLooping(looping: true);
      if (isSuperseded()) return;
      emitIfOpen(
        state.copyWith(
          isPlaying: true,
          previewStatus: AudioPreviewStatus.ready,
        ),
      );
      await _clipPlayer.play();
    } catch (e, s) {
      // The later request interrupted this load and reports how it goes.
      if (isSuperseded()) return;
      Log.error(
        'Failed to load audio: $e',
        name: _logName,
        error: e,
        stackTrace: s,
      );
      emitIfOpen(
        state.copyWith(
          isPlaying: false,
          previewStatus: AudioPreviewStatus.failed,
        ),
      );
    }
  }

  /// Loads the current selection into the player.
  ///
  /// Returns `false`, with nothing loaded, when the sound has no source or its
  /// length is unknown.
  Future<bool> _setClippedAudioSource() async {
    final audioDurationSecs = state.audioDuration ?? 0;
    if (audioDurationSecs <= 0) return false;

    final startPositionSecs = state.startSecs;

    // Calculate clip boundaries, to the microsecond: a loop a few
    // milliseconds off its beat already stumbles.
    final clipStart = _duration(startPositionSecs);
    // End is either the loop after start, or end of audio
    final clipEndSecs = (startPositionSecs + loopSecs).clamp(
      0.0,
      audioDurationSecs,
    );
    final clipEnd = _duration(clipEndSecs);

    // Determine the URI and which AudioSourceConfig variant fits.
    //
    // Audio extracted from local clips (see
    // ClipEditorBloc._onAudioExtractionRequested) is stored in
    // AudioEvent.url as a bare absolute path like
    // `/var/mobile/.../extracted_audio_<ts>.wav`. Without explicit
    // classification, that path is treated as a network URL, which
    // AudioClipPlayer.setClip rejects with an ArgumentError (issue #4395).
    final AudioSourceConfig config;
    if (_sound.isBundled && _sound.assetPath != null) {
      config = AudioSourceConfig.asset(
        _sound.assetPath!,
        start: clipStart,
        end: clipEnd,
      );
    } else if (_sound.url != null) {
      config = _configForUrl(
        _sound.url!,
        start: clipStart,
        end: clipEnd,
      );
    } else {
      Log.warning(
        'No audio source available for sound: ${_sound.id}',
        name: _logName,
      );
      return false;
    }

    await _clipPlayer.setClip(config);
    // Heard as the video will play it: the clip starts where the window does,
    // so its positions are the ramp's.
    if (_sound.speedRamp != null) {
      await _clipPlayer.setSpeedCurve(_sound.speedAtSourceOffset);
    } else if (_sound.playbackSpeed != 1) {
      await _clipPlayer.setSpeed(_sound.playbackSpeed);
    }
    return true;
  }

  /// Classifies a raw URL string from [AudioEvent.url] into the appropriate
  /// [AudioSourceConfig] variant.
  ///
  /// Supports http(s) network URLs and local file paths (bare absolute paths
  /// like `/var/mobile/...` or `file://` URIs). Platform-specific schemes
  /// such as Android `content://` and web `blob:` are not handled and will
  /// fall through to the network variant, where the defense-in-depth check
  /// in [AudioClipPlayer] will surface a clear [ArgumentError].
  static AudioSourceConfig _configForUrl(
    String url, {
    required Duration start,
    required Duration end,
  }) {
    final parsed = Uri.tryParse(url);
    final isLocalFile =
        parsed == null ||
        parsed.scheme.isEmpty ||
        parsed.scheme == 'file' ||
        url.startsWith('/');
    if (isLocalFile) {
      final filePath = parsed != null && parsed.scheme == 'file'
          ? parsed.toFilePath()
          : url;
      return AudioSourceConfig.file(filePath, start: start, end: end);
    }
    return AudioSourceConfig.network(url, start: start, end: end);
  }

  @override
  Future<void> close() async {
    _playbackRequest++;
    await _completionSubscription?.cancel();
    await _bufferingSubscription?.cancel();
    await _failureSubscription?.cancel();
    // The player goes first: cancelling a read waits for the step it is in,
    // such as a download, and the looping preview would play on meanwhile.
    await _clipPlayer.dispose();
    await _rhythmSubscription?.cancel();
    return super.close();
  }
}
