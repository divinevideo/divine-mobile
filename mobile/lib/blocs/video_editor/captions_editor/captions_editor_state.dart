// ABOUTME: State for the captions editor screen.
// ABOUTME: Holds status, style, language, the cue list and what is open.

part of 'captions_editor_cubit.dart';

/// Lifecycle of the captions editor session.
enum CaptionsEditorStatus {
  /// Transcription is running.
  generating,

  /// Cues are editable (possibly an empty list the user fills manually).
  ready,

  /// Generation finished without recognizing any speech.
  empty,

  /// Generation failed; `failure` carries the reason.
  failed,
}

/// What the captions editor's panel shows below the video.
enum CaptionsEditorTab {
  /// The caption list, to edit wording and timing.
  text,

  /// The looks captions can be burned into the video with.
  style,
}

/// State of the captions editor screen.
class CaptionsEditorState extends Equatable {
  /// Creates the state.
  const CaptionsEditorState({
    required this.presetId,
    required this.languageTag,
    this.burnIn = false,
    this.customStyle,
    this.status = CaptionsEditorStatus.generating,
    this.failure,
    this.cues = const [],
    this.tab = CaptionsEditorTab.text,
    this.selectedCueId,
    this.splitOrigins = const {},
  });

  /// Current lifecycle status.
  final CaptionsEditorStatus status;

  /// Why generation failed; only set for [CaptionsEditorStatus.failed].
  final CaptionGenerationFailure? failure;

  /// Whether captions are additionally burned into the video (CC is always
  /// published either way).
  final bool burnIn;

  /// The built-in style preset id (burn-in only, when [customStyle] is null).
  final String presetId;

  /// The user-defined style, taking precedence over [presetId] when set.
  final CaptionCustomStyle? customStyle;

  /// BCP-47 recognition/caption language.
  final String languageTag;

  /// The editable cues, in edit order (free timing edits can reorder them; see
  /// [committedCues] for the start-sorted commit view).
  final List<CaptionCue> cues;

  /// The part of the panel that is open.
  final CaptionsEditorTab tab;

  /// The id of the cue open for editing, or `null` when none is.
  final String? selectedCueId;

  /// For each cue split off another, the id of the cue this session opened
  /// with that it came from, so its layer starts where that one's sat.
  final Map<String, String> splitOrigins;

  /// The cue open for editing, or `null` when none is.
  CaptionCue? get selectedCue {
    for (final cue in cues) {
      if (cue.id == selectedCueId) return cue;
    }
    return null;
  }

  /// Whether a custom style is active (vs a built-in preset).
  bool get hasCustomStyle => customStyle != null;

  /// The caption track this session produces on confirm. Cues are always the
  /// source of truth; [CaptionTrack.burnIn] adds the burned-in render.
  CaptionTrack get track => CaptionTrack(
    burnIn: burnIn,
    presetId: presetId,
    customStyle: customStyle,
    languageTag: languageTag,
    cues: cues,
  );

  /// The cues committed on confirm: cues whose text was cleared are dropped
  /// (they render as nothing and would only clutter the timeline and VTT), and
  /// the remainder is sorted by start time — free timing edits can reorder
  /// cues, but everything downstream (timeline, VTT) expects timeline order.
  List<CaptionCue> get committedCues => [
    for (final cue in cues)
      if (cue.text.trim().isNotEmpty) cue,
  ]..sort((a, b) => a.start.compareTo(b.start));

  /// The caption track committed on confirm — [track] carrying only the
  /// normalized [committedCues].
  CaptionTrack get committedTrack => track.copyWith(cues: committedCues);

  /// What the style previews show: this session's first two captions, in
  /// timeline order, once it has two.
  CaptionPreviewCues get previewCues =>
      CaptionPreviewCues.fromCues(committedCues);

  /// Copy with the given fields replaced. Pass [clearCustomStyle] to drop a
  /// custom style (selecting a built-in preset again), [clearFailure] when
  /// leaving a failed state, and [clearSelectedCue] to close the open cue.
  CaptionsEditorState copyWith({
    CaptionsEditorStatus? status,
    CaptionGenerationFailure? failure,
    bool? burnIn,
    String? presetId,
    CaptionCustomStyle? customStyle,
    bool clearCustomStyle = false,
    bool clearFailure = false,
    List<CaptionCue>? cues,
    CaptionsEditorTab? tab,
    String? selectedCueId,
    bool clearSelectedCue = false,
    Map<String, String>? splitOrigins,
  }) => CaptionsEditorState(
    status: status ?? this.status,
    failure: clearFailure ? null : (failure ?? this.failure),
    burnIn: burnIn ?? this.burnIn,
    presetId: presetId ?? this.presetId,
    customStyle: clearCustomStyle ? null : (customStyle ?? this.customStyle),
    languageTag: languageTag,
    cues: cues ?? this.cues,
    tab: tab ?? this.tab,
    selectedCueId: clearSelectedCue
        ? null
        : (selectedCueId ?? this.selectedCueId),
    splitOrigins: splitOrigins ?? this.splitOrigins,
  );

  @override
  List<Object?> get props => [
    status,
    failure,
    burnIn,
    presetId,
    customStyle,
    languageTag,
    cues,
    tab,
    selectedCueId,
    splitOrigins,
  ];
}
