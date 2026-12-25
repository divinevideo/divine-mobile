// ABOUTME: Text tab of the captions editor: every caption as a line to read,
// ABOUTME: with the spoken one marked and the open one replaced by its editor.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/captions_editor/captions_editor_cubit.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/utils/mounted_post_frame.dart';
import 'package:openvine/widgets/video_editor/captions_editor/caption_cue_editor.dart';

/// The captions as a list that follows the video.
class CaptionCueList extends StatefulWidget {
  /// Creates the list for the session of the nearest [CaptionsEditorCubit].
  const CaptionCueList({
    required this.playhead,
    required this.onSeek,
    super.key,
  });

  /// Where the editor is in the video.
  final ValueListenable<Duration> playhead;

  /// Moves the playhead, for the edge of a caption being retimed.
  final ValueChanged<Duration> onSeek;

  @override
  State<CaptionCueList> createState() => _CaptionCueListState();
}

class _CaptionCueListState extends State<CaptionCueList> {
  final Map<String, GlobalKey> _rowKeys = {};
  Set<String> _shownIds = const {};

  /// Whether the caption opened next takes the keyboard over from the one
  /// that was being typed in.
  bool _keepsTyping = false;

  @override
  void initState() {
    super.initState();
    widget.playhead.addListener(_onPlayhead);
    _shownIds = _resolveShownIds();
    _revealAfterFrame(context.read<CaptionsEditorCubit>().state.selectedCueId);
  }

  @override
  void didUpdateWidget(CaptionCueList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.playhead, widget.playhead)) return;
    oldWidget.playhead.removeListener(_onPlayhead);
    widget.playhead.addListener(_onPlayhead);
  }

  @override
  void dispose() {
    widget.playhead.removeListener(_onPlayhead);
    super.dispose();
  }

  Set<String> _resolveShownIds() => {
    for (final cue in context.read<CaptionsEditorCubit>().state.cues)
      if (cue.isShownAt(widget.playhead.value)) cue.id,
  };

  // The playhead moves every frame while a caption stays for seconds, so
  // this rebuilds only when another one is spoken.
  void _onPlayhead() {
    final shownIds = _resolveShownIds();
    if (setEquals(shownIds, _shownIds)) return;
    setState(() => _shownIds = shownIds);
    // An open caption is being worked on, so the list holds still under it.
    if (context.read<CaptionsEditorCubit>().state.selectedCueId == null) {
      _revealAfterFrame(shownIds.firstOrNull);
    }
  }

  /// Scrolls the row of [cueId] into view once it is laid out.
  void _revealAfterFrame(String? cueId) {
    if (cueId == null) return;
    addPostFrameCallbackIfMounted(() {
      final row = _rowKeys[cueId]?.currentContext;
      if (row == null) return;
      for (final policy in [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        Scrollable.ensureVisible(
          row,
          alignmentPolicy: policy,
          duration: const Duration(milliseconds: 200).autoReduceMotion(context),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _open(CaptionCue cue) {
    _keepsTyping = MediaQuery.viewInsetsOf(context).bottom > 0;
    context.read<CaptionsEditorCubit>().selectCue(cue.id);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CaptionsEditorCubit>();
    return BlocConsumer<CaptionsEditorCubit, CaptionsEditorState>(
      listenWhen: (previous, current) =>
          previous.selectedCueId != current.selectedCueId,
      listener: (context, state) => _revealAfterFrame(state.selectedCueId),
      buildWhen: (previous, current) =>
          previous.cues != current.cues ||
          previous.selectedCueId != current.selectedCueId,
      builder: (context, state) {
        final cues = state.cues;
        _rowKeys.removeWhere((id, _) => !cues.any((cue) => cue.id == id));
        // Videos are seconds long and hold a handful of captions, so every
        // row is built: scrolling to one needs it laid out.
        return SafeArea(
          top: false,
          left: false,
          right: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: 4,
              children: [
                for (final cue in cues)
                  KeyedSubtree(
                    key: _rowKeys.putIfAbsent(cue.id, GlobalKey.new),
                    child: cue.id == state.selectedCueId
                        ? CaptionCueEditor(
                            cue: cue,
                            canMerge: cue.id != cues.last.id,
                            takesKeyboard: _keepsTyping || cue.text.isEmpty,
                            playhead: widget.playhead,
                            onSeek: widget.onSeek,
                          )
                        : _CueRow(
                            cue: cue,
                            isShown: _shownIds.contains(cue.id),
                            onTap: () => _open(cue),
                          ),
                  ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: DivineButton(
                    label: context.l10n.videoEditorCaptionsAddCue,
                    leadingIcon: .plus,
                    type: .quiet,
                    size: .small,
                    onPressed: cubit.canAddCue ? cubit.addCue : null,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// One caption to read: when it starts and what it says.
class _CueRow extends StatelessWidget {
  const _CueRow({
    required this.cue,
    required this.isShown,
    required this.onTap,
  });

  final CaptionCue cue;

  /// Whether the caption is on screen right now.
  final bool isShown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final isBlank = cue.text.trim().isEmpty;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isShown,
        child: GestureDetector(
          behavior: .opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(
              milliseconds: 150,
            ).autoReduceMotion(context),
            constraints: const BoxConstraints(minHeight: 48),
            padding: captionCuePadding,
            decoration: BoxDecoration(
              // Green is the open caption's alone; both can be in the list at
              // once.
              color: colors.onSurfaceMuted.withValues(
                alpha: isShown ? 0.14 : 0,
              ),
              borderRadius: BorderRadius.circular(captionCueRadius),
            ),
            child: Row(
              crossAxisAlignment: .start,
              spacing: 12,
              children: [
                CaptionCueTime(
                  time: cue.start,
                  emphasis: isShown ? .onScreen : .none,
                ),
                Expanded(
                  child: Text(
                    isBlank
                        ? context.l10n.videoEditorCaptionsCueTextHint
                        : cue.text,
                    // The text field's own style, so opening the caption does
                    // not wrap its text anew.
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: isBlank
                          ? colors.onSurfaceMuted
                          : isShown
                          ? colors.primaryText
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
