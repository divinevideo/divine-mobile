part of 'audio_timing_cubit.dart';

/// How far reading a sound's beat has come.
enum BeatAnalysisStatus {
  /// Not started: snapping is off, or the sound's length is not known yet.
  idle,

  /// Pieces of the sound are still being read.
  reading,

  /// The whole sound has been read.
  done,

  /// The sound could not be read; snapping uses what was read before.
  failed,
}

/// How far the preview of the selection has come.
enum AudioPreviewStatus {
  /// Not started yet.
  initial,

  /// The sound is being downloaded or opened, or its stream waits for data.
  loading,

  /// The sound is loaded.
  ready,

  /// The sound could not be loaded, or its stream broke off. Moving the
  /// selection tries again.
  failed,
}

/// State for audio timing selection in the video editor.
class AudioTimingState extends Equatable {
  /// Creates an [AudioTimingState].
  const AudioTimingState({
    this.startOffset = 0,
    this.audioDuration,
    this.isPlaying = false,
    this.previewStatus = AudioPreviewStatus.initial,
    this.startOnset,
    this.loopSecs,
    this.isLoopLengthChanged = false,
    this.snapToBeat = false,
    this.rhythm = SoundRhythm.none,
    this.beatGrid = const [],
    this.beatStatus = BeatAnalysisStatus.idle,
  });

  /// Normalized start offset within the scrollable audio range (0.0 - 1.0),
  /// where the drag or fling moving the selection has taken it.
  ///
  /// At 0.0, the selection starts at the beginning of the audio.
  /// At 1.0, the selection ends at the end of the audio.
  final double startOffset;

  /// Cached audio duration in seconds, or `null` if not yet available.
  final double? audioDuration;

  /// Whether audio is currently playing.
  final bool isPlaying;

  /// How far loading the preview has come.
  final AudioPreviewStatus previewStatus;

  /// The beat, or else the hit, of the sound the selection's start has
  /// snapped onto, or `null` when it sits where [startOffset] puts it.
  final Duration? startOnset;

  /// How long the user set the loop to be, in seconds of the sound, or
  /// `null` before the selection is set up. Near the sound's end less of it
  /// plays.
  final double? loopSecs;

  /// Whether the user changed the loop's length, so the sound's window on
  /// the timeline changes with it.
  final bool isLoopLengthChanged;

  /// Whether the selection snaps to the beat of the sound. Off until the
  /// user turns it on.
  final bool snapToBeat;

  /// Where the sound hits and how fast it beats, as far as it has been read.
  final SoundRhythm rhythm;

  /// Where the beats of the sound fall, from its start, when it beats
  /// steadily enough to snap to; empty otherwise.
  final List<Duration> beatGrid;

  /// How far reading [rhythm] has come.
  final BeatAnalysisStatus beatStatus;

  /// The scrollable audio range in seconds: from the start of the sound to
  /// [AudioTimingCubit.minRemainingAudioSecs] before its end.
  double get scrollableAudioSecs =>
      ((audioDuration ?? 0) - AudioTimingCubit.minRemainingAudioSecs).clamp(
        0.0,
        double.infinity,
      );

  /// Where the selection starts in the sound, in seconds: on [startOnset]
  /// when it has snapped there, else where [startOffset] puts it.
  double get startSecs {
    final onset = startOnset;
    if (onset != null) return onset.inMicroseconds / 1e6;
    return startOffset * scrollableAudioSecs;
  }

  /// How long one beat of the sound lasts, when the selection snaps to the
  /// beat and the sound has a steady one.
  Duration? get snapBeat => snapToBeat ? rhythm.steadyBeat : null;

  /// Creates a copy of this state with optionally updated values.
  ///
  /// [clearStartOnset] lets the start leave the hit it snapped onto.
  AudioTimingState copyWith({
    double? startOffset,
    double? audioDuration,
    bool? isPlaying,
    AudioPreviewStatus? previewStatus,
    Duration? startOnset,
    bool clearStartOnset = false,
    double? loopSecs,
    bool? isLoopLengthChanged,
    bool? snapToBeat,
    SoundRhythm? rhythm,
    List<Duration>? beatGrid,
    BeatAnalysisStatus? beatStatus,
  }) {
    return AudioTimingState(
      startOffset: startOffset ?? this.startOffset,
      audioDuration: audioDuration ?? this.audioDuration,
      isPlaying: isPlaying ?? this.isPlaying,
      previewStatus: previewStatus ?? this.previewStatus,
      startOnset: clearStartOnset ? null : startOnset ?? this.startOnset,
      loopSecs: loopSecs ?? this.loopSecs,
      isLoopLengthChanged: isLoopLengthChanged ?? this.isLoopLengthChanged,
      snapToBeat: snapToBeat ?? this.snapToBeat,
      rhythm: rhythm ?? this.rhythm,
      beatGrid: beatGrid ?? this.beatGrid,
      beatStatus: beatStatus ?? this.beatStatus,
    );
  }

  @override
  List<Object?> get props => [
    startOffset,
    audioDuration,
    isPlaying,
    previewStatus,
    startOnset,
    loopSecs,
    isLoopLengthChanged,
    snapToBeat,
    rhythm,
    beatGrid,
    beatStatus,
  ];
}
