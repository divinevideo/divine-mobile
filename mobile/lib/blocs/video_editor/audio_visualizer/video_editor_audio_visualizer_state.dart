part of 'video_editor_audio_visualizer_cubit.dart';

/// Where the sound the audio visualizers of the preview follow stands.
enum VideoEditorAudioLevelStatus {
  /// No visualizer needs the sound yet.
  idle,

  /// The sound is being read.
  loading,

  /// [VideoEditorAudioVisualizerState.energies] follows what plays.
  ready,

  /// Nothing plays in the video, so the visualizers rest.
  noSound,

  /// The sound could not be read, so the visualizers rest.
  failed,
}

/// What plays in the video: the parts of sound the visualizers follow.
///
/// Up to [exportEnd] they follow [exportParts], as the export reads them, so a
/// sound that fades out where the export stops fades there too; past it,
/// [parts]. While the clips end before the export would stop, both are the
/// same.
class VideoEditorAudioLevelInput extends Equatable {
  const VideoEditorAudioLevelInput({
    required this.parts,
    required this.videoEnd,
    required this.exportParts,
    required this.exportEnd,
  });

  /// What plays through every clip.
  final List<AudioLevelPart> parts;

  /// Where the clips end, as the preview plays them.
  final Duration videoEnd;

  /// What plays in the export: the sounds of [parts], cut where it stops.
  final List<AudioLevelPart> exportParts;

  /// Where the exported video ends and loops.
  final Duration exportEnd;

  @override
  List<Object?> get props => [parts, videoEnd, exportParts, exportEnd];
}

class VideoEditorAudioVisualizerState extends Equatable {
  const VideoEditorAudioVisualizerState({
    this.status = VideoEditorAudioLevelStatus.idle,
    this.energies,
    this.input,
    this.timelineMap,
    this.isActive = false,
    this.isPreviewing = false,
    this.isNeededByEffects = false,
  });

  final VideoEditorAudioLevelStatus status;

  /// The band energies of everything that plays, on the exported video's
  /// time, through every clip as the preview plays them; see
  /// [VideoEditorAudioLevelResolver.energiesOnOutput]. `null` until read, and
  /// a new list whenever what plays changes.
  final Float32List? energies;

  /// What plays in the video, as last synced.
  final VideoEditorAudioLevelInput? input;

  /// Maps the editor's timeline, which the playhead runs on, onto the
  /// exported video, which [energies] is timed on.
  final TransitionTimelineMap? timelineMap;

  /// Whether a visualizer is on the canvas, so the sound needs reading.
  final bool isActive;

  /// Whether the visualizer sheet previews the sound, which needs it read
  /// before a visualizer is on the canvas.
  final bool isPreviewing;

  /// Whether an effect follows the sound, which needs it read.
  final bool isNeededByEffects;

  /// Whether anything needs the sound read.
  bool get needsSound => isActive || isPreviewing || isNeededByEffects;

  /// How loud each part of the sound is, for the effects that follow it; see
  /// [EffectSoundLevels]. `null` while the sound is not read, or could not
  /// be, when such an effect keeps its strength; silent when nothing plays.
  EffectSoundLevels? get effectSoundLevels => switch ((status, energies)) {
    (
      VideoEditorAudioLevelStatus.ready || VideoEditorAudioLevelStatus.noSound,
      final energies?,
    ) =>
      EffectSoundLevels.of(energies, loudestWithin: loudestWithin),
    _ => null,
  };

  /// How many of the first rows of [energies] the levels drawn from them are
  /// measured against: those before where the export stops, so the preview
  /// draws them as loud as the export does; `null` before the editor said
  /// what plays. See [audioVisualizerLevels].
  int? get loudestWithin => switch (input) {
    final input? => audioBandRowsUntil(input.exportEnd),
    null => null,
  };

  VideoEditorAudioVisualizerState copyWith({
    VideoEditorAudioLevelStatus? status,
    Float32List? energies,
    VideoEditorAudioLevelInput? input,
    TransitionTimelineMap? timelineMap,
    bool? isActive,
    bool? isPreviewing,
    bool? isNeededByEffects,
  }) => VideoEditorAudioVisualizerState(
    status: status ?? this.status,
    energies: energies ?? this.energies,
    input: input ?? this.input,
    timelineMap: timelineMap ?? this.timelineMap,
    isActive: isActive ?? this.isActive,
    isPreviewing: isPreviewing ?? this.isPreviewing,
    isNeededByEffects: isNeededByEffects ?? this.isNeededByEffects,
  );

  @override
  List<Object?> get props => [
    status,
    energies,
    input,
    timelineMap,
    isActive,
    isPreviewing,
    isNeededByEffects,
  ];
}
