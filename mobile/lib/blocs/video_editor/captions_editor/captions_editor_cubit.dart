// ABOUTME: Screen-local cubit for the captions editor.
// ABOUTME: Runs caption generation and manages the editable cue list.

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart' show AudioEvent;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/caption_preview_cues.dart';
import 'package:openvine/models/video_editor/caption_style.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/services/video_editor/caption_generation_service.dart';
import 'package:openvine/services/video_editor/caption_remote_transcriber.dart';
import 'package:uuid/uuid.dart';

part 'captions_editor_state.dart';

/// Manages one captions editing session.
///
/// Created per visit of the captions editor (`openCaptionsEditor`), like
/// `AudioTimingCubit`.
/// A fresh session (no `initialCues`) starts with caption generation; an
/// existing session starts ready with its cues.
class CaptionsEditorCubit extends Cubit<CaptionsEditorState> {
  /// Creates the cubit. Omitting [generationService] uses the production
  /// pipeline: server-side transcription through [blossomUploadService] when
  /// given, falling back to on-device recognition.
  ///
  /// The voice-over takes and extracted clip sound among [audioTracks] are
  /// transcribed along with the [clips].
  CaptionsEditorCubit({
    required List<DivineVideoClip> clips,
    required Duration totalDuration,
    required String presetId,
    required String languageTag,
    bool burnIn = false,
    CaptionCustomStyle? customStyle,
    List<CaptionCue>? initialCues,
    List<AudioEvent> audioTracks = const [],
    BlossomUploadService? blossomUploadService,
    CaptionGenerationService? generationService,
  }) : _generationService =
           generationService ??
           CaptionGenerationService.production(
             remoteTranscriber: blossomUploadService != null
                 ? BlossomCaptionTranscriber(blossomUploadService)
                 : null,
           ),
       _clips = clips,
       _audioTracks = audioTracks,
       _totalDuration = totalDuration,
       super(
         CaptionsEditorState(
           burnIn: burnIn,
           presetId: presetId,
           customStyle: customStyle,
           languageTag: languageTag,
           status: initialCues != null
               ? CaptionsEditorStatus.ready
               : CaptionsEditorStatus.generating,
           cues: initialCues ?? const [],
         ),
       );

  final CaptionGenerationService _generationService;
  final List<DivineVideoClip> _clips;
  final List<AudioEvent> _audioTracks;
  final Duration _totalDuration;

  /// The length of a manually added cue where the video has room for it.
  static const Duration _newCueDuration = Duration(seconds: 2);

  static const _uuid = Uuid();

  /// Runs caption generation for a fresh session. No-op when the session
  /// started from existing cues.
  Future<void> initialize() async {
    if (state.status != CaptionsEditorStatus.generating) return;
    final CaptionGenerationOutcome outcome;
    try {
      outcome = await _generationService.generateForClips(
        clips: _clips,
        audioTracks: _audioTracks,
        localeIdentifier: state.languageTag,
      );
    } catch (_) {
      // The service contract is "never throws", but this call is unawaited by
      // the screen — guard so an unexpected escape lands on the manual-entry
      // fallback instead of stranding the editor on the loading state.
      if (isClosed) return;
      emit(
        state.copyWith(
          status: CaptionsEditorStatus.failed,
          failure: CaptionGenerationFailure.failed,
        ),
      );
      return;
    }
    if (isClosed) return;
    switch (outcome) {
      case CaptionsGenerated(:final cues):
        emit(
          state.copyWith(
            status: CaptionsEditorStatus.ready,
            cues: cues,
            clearFailure: true,
          ),
        );
      case CaptionsEmpty():
        emit(
          state.copyWith(
            status: CaptionsEditorStatus.empty,
            clearFailure: true,
          ),
        );
      case CaptionsFailed(:final reason):
        emit(
          state.copyWith(status: CaptionsEditorStatus.failed, failure: reason),
        );
    }
  }

  /// Switches to manual editing after [CaptionsEditorStatus.empty] or
  /// [CaptionsEditorStatus.failed], seeding one blank cue so an input field is
  /// ready to type into immediately.
  void startEmpty() {
    final cue = _blankCue(
      start: Duration.zero,
      end: _endOfNewCue(Duration.zero, limit: _totalDuration),
    );
    emit(
      state.copyWith(
        status: CaptionsEditorStatus.ready,
        cues: [cue],
        selectedCueId: cue.id,
        clearFailure: true,
      ),
    );
  }

  /// Opens the [tab] of the panel.
  void showTab(CaptionsEditorTab tab) => emit(state.copyWith(tab: tab));

  /// Opens the cue with [cueId] for editing, or closes the open one with
  /// `null`.
  void selectCue(String? cueId) => emit(
    state.copyWith(selectedCueId: cueId, clearSelectedCue: cueId == null),
  );

  /// Replaces the text of the cue with [cueId], keeping its word timings
  /// where the edit allows (see [CaptionCue.withText]).
  void updateCueText(String cueId, String text) {
    emit(
      state.copyWith(
        cues: [
          for (final cue in state.cues)
            if (cue.id == cueId) cue.withText(text) else cue,
        ],
      ),
    );
  }

  /// Applies a manually entered start/end time for [cueId].
  ///
  /// The edited edge is clamped so the cue keeps
  /// [VideoEditorConstants.minCaptionCueDuration] and stays inside the
  /// video. Cues may freely overlap each other.
  void updateCueTiming(String cueId, {Duration? start, Duration? end}) {
    final index = state.cues.indexWhere((cue) => cue.id == cueId);
    if (index == -1) return;
    final cue = state.cues[index];

    var newStart = cue.start;
    if (start != null) {
      var upper = cue.end - VideoEditorConstants.minCaptionCueDuration;
      if (upper < Duration.zero) upper = Duration.zero;
      newStart = _clampDuration(start, Duration.zero, upper);
    }
    var newEnd = cue.end;
    if (end != null) {
      var lower = newStart + VideoEditorConstants.minCaptionCueDuration;
      if (lower > _totalDuration) lower = _totalDuration;
      newEnd = _clampDuration(end, lower, _totalDuration);
      // A caption past the end of a shortened video comes back in whole.
      final latestStart = newEnd - VideoEditorConstants.minCaptionCueDuration;
      if (newStart > latestStart) {
        newStart = latestStart > Duration.zero ? latestStart : Duration.zero;
      }
    }
    if (newStart == cue.start && newEnd == cue.end) return;

    emit(
      state.copyWith(
        cues: [
          for (final other in state.cues)
            if (other.id == cueId)
              other.withTiming(start: newStart, end: newEnd)
            else
              other,
        ],
      ),
    );
  }

  static Duration _clampDuration(Duration value, Duration min, Duration max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }

  /// Removes the cue with [cueId].
  void removeCue(String cueId) {
    emit(
      state.copyWith(
        cues: [
          for (final cue in state.cues)
            if (cue.id != cueId) cue,
        ],
        clearSelectedCue: cueId == state.selectedCueId,
      ),
    );
  }

  /// Cuts the cue with [cueId] in two between two of its words.
  ///
  /// The cut goes to the word after [caret], a position in the cue's text, or
  /// else to the first word spoken after [playhead]. Where neither leaves
  /// words on both sides, it goes to the middle of the text. The first half
  /// keeps the id. No-op for a cue that cannot be split.
  void splitCue(String cueId, {int? caret, Duration? playhead}) {
    final index = state.cues.indexWhere((cue) => cue.id == cueId);
    if (index == -1 || !state.cues[index].canSplit) return;
    final cue = state.cues[index];
    final (first, second) = cue.splitBefore(
      _splitWord(cue, caret: caret, playhead: playhead),
      secondId: 'split-${_uuid.v4()}',
    );
    emit(
      state.copyWith(
        cues: [
          ...state.cues.take(index),
          first,
          second,
          ...state.cues.skip(index + 1),
        ],
        splitOrigins: {
          ...state.splitOrigins,
          second.id: state.splitOrigins[cueId] ?? cueId,
        },
      ),
    );
  }

  static int _splitWord(CaptionCue cue, {int? caret, Duration? playhead}) {
    final starts = [
      for (final word in RegExp(r'\S+').allMatches(cue.text)) word.start,
    ];
    final words = cue.wordTimings;
    bool splits(int word) => word > 0 && word < starts.length;
    if (caret != null) {
      final word = starts.indexWhere((start) => start >= caret);
      if (splits(word)) return word;
    }
    if (playhead != null && playhead > cue.start && playhead < cue.end) {
      final word = words.indexWhere((word) => word.start >= playhead);
      if (splits(word)) return word;
    }
    return starts.length ~/ 2;
  }

  /// Joins the cue with [cueId] and the one listed after it into one cue,
  /// which keeps the id of the first. No-op for the last cue.
  void mergeWithNext(String cueId) {
    final index = state.cues.indexWhere((cue) => cue.id == cueId);
    if (index == -1 || index == state.cues.length - 1) return;
    emit(
      state.copyWith(
        cues: [
          ...state.cues.take(index),
          state.cues[index].mergedWith(state.cues[index + 1]),
          ...state.cues.skip(index + 2),
        ],
      ),
    );
  }

  /// Whether the video has room for another cue; see [addCue].
  bool get canAddCue => _freeSpan() != null;

  /// Adds a blank cue and opens it.
  ///
  /// It starts where the last cue ends and runs for [_newCueDuration] or to
  /// the end of the video. Where the cues already reach that end, it goes into
  /// the longest gap between them. No-op without room for a cue.
  void addCue() {
    final span = _freeSpan();
    if (span == null) return;
    final cue = _blankCue(start: span.start, end: span.end);
    final next = state.cues.indexWhere((other) => other.start >= cue.start);
    final index = next == -1 ? state.cues.length : next;
    emit(
      state.copyWith(
        status: CaptionsEditorStatus.ready,
        clearFailure: true,
        cues: [
          ...state.cues.take(index),
          cue,
          ...state.cues.skip(index),
        ],
        selectedCueId: cue.id,
      ),
    );
  }

  ({Duration start, Duration end})? _freeSpan() {
    const shortest = VideoEditorConstants.minCaptionCueDuration;
    final sorted = [...state.cues]..sort((a, b) => a.start.compareTo(b.start));
    var gapStart = Duration.zero;
    var gapEnd = Duration.zero;
    // Cues may overlap, so the one that ends last need not be the last.
    var lastEnd = Duration.zero;
    for (final cue in sorted) {
      final start = _clampDuration(cue.start, Duration.zero, _totalDuration);
      final end = _clampDuration(cue.end, Duration.zero, _totalDuration);
      if (start - lastEnd > gapEnd - gapStart) {
        gapStart = lastEnd;
        gapEnd = start;
      }
      if (end > lastEnd) lastEnd = end;
    }
    if (_totalDuration - lastEnd >= shortest) {
      gapStart = lastEnd;
      gapEnd = _totalDuration;
    }
    if (gapEnd - gapStart < shortest) return null;
    return (start: gapStart, end: _endOfNewCue(gapStart, limit: gapEnd));
  }

  static Duration _endOfNewCue(Duration start, {required Duration limit}) {
    final end = start + _newCueDuration;
    return end > limit ? limit : end;
  }

  /// A cue to write. Its id is a UUID so it never collides with cues from an
  /// earlier session after re-opening the editor.
  CaptionCue _blankCue({required Duration start, required Duration end}) =>
      CaptionCue(
        id: 'manual-${_uuid.v4()}',
        text: '',
        start: start,
        end: end,
      );

  /// Burns the captions into the video in the built-in style [presetId],
  /// dropping any custom style.
  void setPreset(String presetId) {
    emit(
      state.copyWith(burnIn: true, presetId: presetId, clearCustomStyle: true),
    );
  }

  /// Burns the captions into the video in a user-defined style, which takes
  /// precedence over the preset.
  void setCustomStyle(CaptionCustomStyle customStyle) {
    emit(state.copyWith(burnIn: true, customStyle: customStyle));
  }

  /// Publishes the captions as CC alone, which viewers can turn off. The style
  /// picked before is kept for when they are burned in again; CC is always
  /// published either way.
  void setCcOnly() => emit(state.copyWith(burnIn: false));
}
