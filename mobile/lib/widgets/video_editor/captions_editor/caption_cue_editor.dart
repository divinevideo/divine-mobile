// ABOUTME: The open caption in the captions editor's list: its text, its start
// ABOUTME: and end in tenths of a second, and split, merge and delete.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/captions_editor/captions_editor_cubit.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/utils/mounted_post_frame.dart';
import 'package:openvine/widgets/video_editor/captions_editor/captions_playback_bar.dart';

/// The space around a caption in the list, open or not.
const captionCuePadding = EdgeInsets.symmetric(horizontal: 12, vertical: 12);

/// The corner radius of a caption in the list, open or not.
const double captionCueRadius = 16;

/// Edits [cue] in place of its line in the list.
class CaptionCueEditor extends StatefulWidget {
  /// Creates the editor.
  const CaptionCueEditor({
    required this.cue,
    required this.canMerge,
    required this.takesKeyboard,
    required this.playhead,
    required this.onSeek,
    super.key,
  });

  /// The caption being edited.
  final CaptionCue cue;

  /// Whether a caption follows that this one can be joined with.
  final bool canMerge;

  /// Whether the text field raises the keyboard as the editor opens.
  final bool takesKeyboard;

  /// Where the editor is in the video, and where the caption is split unless
  /// the text cursor says otherwise.
  final ValueListenable<Duration> playhead;

  /// Moves the playhead to the edge that was changed.
  final ValueChanged<Duration> onSeek;

  @override
  State<CaptionCueEditor> createState() => _CaptionCueEditorState();
}

class _CaptionCueEditorState extends State<CaptionCueEditor> {
  late final _textController = TextEditingController(text: widget.cue.text);
  final _focusNode = FocusNode();

  /// A step of about one frame: the player reports the frame it shows, not
  /// the exact time asked for.
  static const _frame = Duration(milliseconds: 50);

  @override
  void initState() {
    super.initState();
    if (widget.takesKeyboard) {
      addPostFrameCallbackIfMounted(_focusNode.requestFocus);
    }
  }

  @override
  void didUpdateWidget(CaptionCueEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Typing arrives here with the text the field already has; splitting and
    // merging change it from outside.
    final text = widget.cue.text;
    if (text != _textController.text) {
      _textController.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  CaptionsEditorCubit get _cubit => context.read<CaptionsEditorCubit>();

  // Both start from the cubit's cue: a held button can step twice before the
  // widget is rebuilt with the first step.
  void _moveStart(Duration step) {
    final cue = _cubit.state.selectedCue;
    if (cue == null) return;
    _cubit.updateCueTiming(cue.id, start: cue.start + step);
    widget.onSeek(_cubit.state.selectedCue?.start ?? cue.start);
  }

  void _moveEnd(Duration step) {
    final cue = _cubit.state.selectedCue;
    if (cue == null) return;
    _cubit.updateCueTiming(cue.id, end: cue.end + step);
    // Just inside the end, where the caption is still on screen.
    widget.onSeek((_cubit.state.selectedCue?.end ?? cue.end) - _frame);
  }

  void _split() {
    final selection = _textController.selection;
    // Opening the caption moved the playhead there; only one moved since says
    // where to split.
    final playhead = widget.playhead.value;
    final wasMoved = (playhead - widget.cue.previewTime).abs() > _frame;
    _cubit.splitCue(
      widget.cue.id,
      caret: _focusNode.hasFocus && selection.isCollapsed
          ? selection.baseOffset
          : null,
      playhead: wasMoved ? playhead : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final l10n = context.l10n;
    final cue = widget.cue;
    // Without this a mouse or stylus on a button takes the focus from the
    // text, and Split no longer knows where the cursor was.
    return TextFieldTapRegion(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.controlSelectedFill,
          borderRadius: BorderRadius.circular(captionCueRadius),
          border: Border.all(color: colors.accentPositive, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Row(
              crossAxisAlignment: .start,
              children: [
                Semantics(
                  button: true,
                  label: l10n.commonClose,
                  excludeSemantics: true,
                  onTap: () => _cubit.selectCue(null),
                  child: GestureDetector(
                    behavior: .opaque,
                    onTap: () => _cubit.selectCue(null),
                    child: Padding(
                      padding: captionCuePadding,
                      child: CaptionCueTime(time: cue.start, emphasis: .open),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 12),
                    // The hint names the field only while it is empty.
                    child: MergeSemantics(
                      child: Semantics(
                        label: cue.text.isEmpty
                            ? null
                            : l10n.videoEditorCaptionsCueTextHint,
                        child: DivineTextField(
                          controller: _textController,
                          focusNode: _focusNode,
                          hintText: l10n.videoEditorCaptionsCueTextHint,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                          minLines: 1,
                          maxLines: 4,
                          keyboardType: .multiline,
                          textInputAction: .newline,
                          onChanged: (text) =>
                              _cubit.updateCueText(cue.id, text),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: _TimeStepper(
                      label: l10n.videoEditorCaptionsCueStart,
                      time: cue.start,
                      onStep: _moveStart,
                    ),
                  ),
                  Expanded(
                    child: _TimeStepper(
                      label: l10n.videoEditorCaptionsCueEnd,
                      time: cue.end,
                      onStep: _moveEnd,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(4),
              child: Row(
                children: [
                  Expanded(
                    child: _CueAction(
                      icon: .scissors,
                      label: l10n.videoEditorSplitLabel,
                      onPressed: cue.canSplit ? _split : null,
                    ),
                  ),
                  Expanded(
                    child: _CueAction(
                      icon: .stackSimple,
                      label: l10n.videoEditorMergeLabel,
                      onPressed: widget.canMerge
                          ? () => _cubit.mergeWithNext(cue.id)
                          : null,
                    ),
                  ),
                  Expanded(
                    child: _CueAction(
                      icon: .trash,
                      label: l10n.commonDelete,
                      onPressed: () => _cubit.removeCue(cue.id),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A time that moves by a tenth of a second per tap, and keeps moving while a
/// button is held.
class _TimeStepper extends StatelessWidget {
  const _TimeStepper({
    required this.label,
    required this.time,
    required this.onStep,
  });

  final String label;
  final Duration time;
  final ValueChanged<Duration> onStep;

  static const _step = Duration(milliseconds: 100);

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final l10n = context.l10n;
    final earlier = time > _step ? time - _step : Duration.zero;
    return Semantics(
      slider: true,
      label: label,
      value: formatCaptionTime(l10n, time),
      increasedValue: formatCaptionTime(l10n, time + _step),
      decreasedValue: formatCaptionTime(l10n, earlier),
      onIncrease: () => onStep(_step),
      onDecrease: () => onStep(-_step),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            _HoldButton(icon: .minus, onStep: () => onStep(-_step)),
            Expanded(
              child: FittedBox(
                fit: .scaleDown,
                child: Column(
                  children: [
                    Text(
                      label,
                      style: VineTheme.labelSmallFont(
                        color: colors.onSurfaceMuted,
                      ),
                    ),
                    Text(
                      formatCaptionTime(l10n, time),
                      style:
                          VineTheme.titleSmallFont(
                            color: colors.primaryText,
                          ).copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
            ),
            _HoldButton(icon: .plus, onStep: () => onStep(_step)),
          ],
        ),
      ),
    );
  }
}

/// Steps once per tap, and again and again while held.
class _HoldButton extends StatefulWidget {
  const _HoldButton({required this.icon, required this.onStep});

  final DivineIconName icon;
  final VoidCallback onStep;

  @override
  State<_HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<_HoldButton> {
  static const _interval = Duration(milliseconds: 90);

  Timer? _repeat;

  @override
  void dispose() {
    _repeat?.cancel();
    super.dispose();
  }

  void _start() {
    widget.onStep();
    _repeat = Timer.periodic(_interval, (_) => widget.onStep());
  }

  void _stop() {
    _repeat?.cancel();
    _repeat = null;
  }

  @override
  Widget build(BuildContext context) {
    // Announced by the stepper as one adjustable value.
    return GestureDetector(
      behavior: .opaque,
      excludeFromSemantics: true,
      onTap: widget.onStep,
      onLongPressStart: (_) => _start(),
      onLongPressEnd: (_) => _stop(),
      onLongPressCancel: _stop,
      child: SizedBox.square(
        dimension: 48,
        child: Center(
          child: DivineIcon(
            icon: widget.icon,
            color: context.vineColors.accentPositive,
          ),
        ),
      ),
    );
  }
}

/// An action on the open caption: an icon over its name, dimmed without
/// [onPressed].
class _CueAction extends StatelessWidget {
  const _CueAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final DivineIconName icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final color = onPressed == null ? colors.disabled : colors.primaryText;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      excludeSemantics: true,
      onTap: onPressed,
      child: GestureDetector(
        behavior: .opaque,
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Column(
            mainAxisAlignment: .center,
            spacing: 2,
            children: [
              DivineIcon(icon: icon, color: color),
              FittedBox(
                fit: .scaleDown,
                child: Text(
                  label,
                  style: VineTheme.labelMediumFont(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How much a caption stands out in the list.
enum CaptionCueEmphasis {
  /// Neither open nor on screen.
  none,

  /// On screen right now.
  onScreen,

  /// Open to be edited.
  open,
}

/// When a caption starts, in a column of its own beside the text.
class CaptionCueTime extends StatelessWidget {
  /// Creates the time.
  const CaptionCueTime({
    required this.time,
    required this.emphasis,
    super.key,
  });

  /// The time to show.
  final Duration time;

  /// How much the caption stands out.
  final CaptionCueEmphasis emphasis;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: context.textScaler.scale(48)),
      child: Text(
        formatCaptionTime(context.l10n, time),
        // As tall as a line of the text beside it, so both sit on one line.
        style: VineTheme.bodyLargeFont(
          color: switch (emphasis) {
            .none => colors.onSurfaceMuted,
            .onScreen => colors.primaryText,
            .open => colors.accentPositive,
          },
        ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
      ),
    );
  }
}
