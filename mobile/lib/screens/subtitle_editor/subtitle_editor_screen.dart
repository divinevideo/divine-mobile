// ABOUTME: Full-screen editor for correcting a video's subtitles.
// ABOUTME: Page builds the cubit from Riverpod; View renders a cue timeline
// ABOUTME: for the timing and a list of text fields for the wording.

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/subtitle_editor/subtitle_editor_cubit.dart';
import 'package:openvine/constants/text_scale_limits.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/extensions/video_event_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/mixins/codec_heavy_surface_guard.dart';
import 'package:openvine/models/subtitle_editor/timeline_frame.dart';
import 'package:openvine/providers/subtitle_repository_provider.dart';
import 'package:openvine/providers/subtitle_timeline_thumbnail_provider.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/router/route_error_screen.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/semantics_announcement.dart';
import 'package:openvine/widgets/captions/caption_cue_row.dart';
import 'package:openvine/widgets/subtitle_editor/subtitle_editor_stage.dart';
import 'package:openvine/widgets/whole_word_button_text_scale.dart';

/// Full-screen subtitle editor page.
///
/// The screen is keyed on [videoId] so it can be rebuilt from the route alone.
/// A [prefetched] video may be passed as a fast path when navigating from a
/// feed or metadata screen. It is used only when its complete raw tag array is
/// available for the video replacement published after subtitle changes.
class SubtitleEditorScreen extends ConsumerStatefulWidget {
  /// Creates the subtitle editor page for [videoId].
  const SubtitleEditorScreen({
    required this.videoId,
    this.prefetched,
    super.key,
  });

  /// Base route path.
  static const String path = RoutePaths.subtitleEditor;

  /// Route pattern, with the video id as its `videoId` parameter.
  static const pathWithId = '$path/:videoId';

  /// GoRouter route name.
  static const routeName = 'subtitle-edit';

  /// The event id of the video whose subtitles are being edited.
  final String videoId;

  /// Optional complete prefetched video used to avoid an async resolve.
  final VideoEvent? prefetched;

  @override
  ConsumerState<SubtitleEditorScreen> createState() =>
      _SubtitleEditorScreenState();
}

class _SubtitleEditorScreenState extends ConsumerState<SubtitleEditorScreen>
    with CodecHeavySurfaceGuard {
  // The preview player is built as soon as the cues land, so the feed behind
  // has to hand back its decoder before that one is created rather than after
  // the entrance transition — the same reason the video editor opts out.
  @override
  bool get assertCodecSignalAfterEntranceTransition => false;

  VideoEvent? _resolved;
  bool _resolveFailed = false;

  @override
  void initState() {
    super.initState();
    if (widget.prefetched != null &&
        widget.prefetched!.id == widget.videoId &&
        widget.prefetched!.nostrEventTags.isNotEmpty) {
      _resolved = widget.prefetched;
    } else {
      runDetached(
        _resolve(),
        'resolve video ${widget.videoId} for subtitle editing',
        logName: 'SubtitleEditorScreen',
        category: LogCategory.video,
      );
    }
  }

  Future<void> _resolve() async {
    try {
      final resolver = ref.read(videoEventResolverProvider);
      final video = await resolver.resolveById(
        widget.videoId,
        allowOwnContentBypass: true,
        requireRawTags: true,
      );
      if (!mounted) return;
      setState(() {
        _resolved = video;
        _resolveFailed = video == null;
      });
    } catch (_) {
      if (mounted) setState(() => _resolveFailed = true);
      // runDetached logs the failure and reports the reportable ones.
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final video = _resolved;
    if (video == null) {
      if (_resolveFailed) {
        return RouteErrorScreen(message: context.l10n.routeInvalidVideoId);
      }
      return Scaffold(
        backgroundColor: context.vineColors.background,
        body: const Center(
          child: DivineCircularProgressIndicator(color: VineTheme.vineGreen),
        ),
      );
    }

    final repository = ref.watch(subtitleRepositoryProvider);
    final loadFrames = ref.watch(subtitleTimelineFrameLoaderProvider);
    return BlocProvider<SubtitleEditorCubit>(
      key: ObjectKey(repository),
      create: (_) {
        final cubit = SubtitleEditorCubit(
          repository: repository,
          video: video,
        );
        runDetached(
          cubit.load(),
          'load subtitle cues for video ${video.id}',
          logName: 'SubtitleEditorScreen',
          category: LogCategory.video,
        );
        return cubit;
      },
      child: SubtitleEditorView(video: video, loadFrames: loadFrames),
    );
  }
}

/// Renders the subtitle editor UI.
///
/// Expects a [SubtitleEditorCubit] ancestor provided by [SubtitleEditorScreen].
@visibleForTesting
class SubtitleEditorView extends StatelessWidget {
  /// Creates the subtitle editor view.
  const SubtitleEditorView({
    required this.video,
    required this.loadFrames,
    super.key,
  });

  /// The video whose subtitles are being edited.
  final VideoEvent video;

  /// Supplies the timeline's filmstrip.
  final TimelineFrameLoader loadFrames;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: context.vineColors.surface,
      // The keyboard must not shrink the body: the picture stays where it
      // is and the sheet rides up over it instead.
      resizeToAvoidBottomInset: false,
      appBar: DiVineAppBar(
        title: l10n.subtitleEditorTitle,
        backgroundColor: context.vineColors.surface,
        showBackButton: true,
        onBackPressed: context.safePop,
      ),
      body: BlocConsumer<SubtitleEditorCubit, SubtitleEditorState>(
        listenWhen: (previous, current) => previous.status != current.status,
        listener: (context, state) {
          if (state.status == SubtitleEditorStatus.success) {
            announceDetached(
              context,
              l10n.subtitleEditorSaveSuccess,
              description: 'announce subtitle save success',
              logName: 'SubtitleEditorScreen',
            );
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.subtitleEditorSaveSuccess)),
            );
            context.pop(state.updatedVideo);
          } else if (state.status == SubtitleEditorStatus.failure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  state.cues.isEmpty
                      ? l10n.subtitleEditorLoadError
                      : l10n.subtitleEditorSaveError,
                ),
              ),
            );
          }
        },
        builder: (context, state) => switch (state.status) {
          SubtitleEditorStatus.loading => const _Loading(),
          // Transcription is still running, so writing captions now would
          // race the result. Wait or re-check, but don't offer authoring.
          SubtitleEditorStatus.processing => _NoCues(
            message: l10n.subtitleEditorProcessing,
          ),
          SubtitleEditorStatus.empty => _NoCues(
            message: l10n.subtitleEditorNoSpeech,
            canWriteOwn: true,
          ),
          SubtitleEditorStatus.unavailable => _NoCues(
            message: l10n.subtitleEditorLoadError,
            canWriteOwn: true,
          ),
          SubtitleEditorStatus.trackUnreadable => const _UnreadableTrack(),
          // A failure with nothing loaded is a failed load: the snackbar
          // fades, so the reason has to stay on screen. A failure with cues
          // is a failed save, and those cues are the creator's work — keep
          // the list.
          SubtitleEditorStatus.failure when state.cues.isEmpty => _NoCues(
            message: l10n.subtitleEditorLoadError,
            canWriteOwn: true,
          ),
          _ => _CueList(state: state, video: video, loadFrames: loadFrames),
        },
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) =>
      const Center(child: DivineCircularProgressIndicator());
}

/// Explains why there is nothing to edit, and offers a way forward.
///
/// When [canWriteOwn] is set there will be no auto-generated track to wait
/// for, so the creator is offered the chance to author captions by hand.
class _NoCues extends StatelessWidget {
  const _NoCues({required this.message, this.canWriteOwn = false});

  final String message;
  final bool canWriteOwn;

  @override
  Widget build(BuildContext context) => _MessageBody(
    children: [
      _MessageText(message),
      if (canWriteOwn) const _WriteOwnButton(type: DivineButtonType.primary),
      const _RetryButton(type: DivineButtonType.link),
    ],
  );
}

/// The video has captions, but they could not be read (#12313).
///
/// Loading them again comes first, because saving new ones replaces them. New
/// ones are still offered: the file can be gone for good.
class _UnreadableTrack extends StatelessWidget {
  const _UnreadableTrack();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _MessageBody(
      children: [
        _MessageText(l10n.subtitleEditorLoadError),
        const _RetryButton(type: DivineButtonType.primary),
        _MessageText(l10n.subtitleEditorWriteOwnReplaces),
        const _WriteOwnButton(type: DivineButtonType.link),
      ],
    );
  }
}

/// Stacks a message and its actions in the middle of the screen.
class _MessageBody extends StatelessWidget {
  const _MessageBody({required this.children});

  final List<Widget> children;

  static const _padding = 24.0;

  @override
  Widget build(BuildContext context) {
    // Centred while it fits, scrolling once a large text size makes it taller
    // than the screen, so the buttons below the message stay reachable.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.all(_padding),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: math.max(0, constraints.maxHeight - _padding * 2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            // Stretched, so a long label wraps across the full width. At the
            // largest size a three-word label can take a line per word.
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: children,
          ),
        ),
      ),
    );
  }
}

class _MessageText extends StatelessWidget {
  const _MessageText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: VineTheme.bodyMediumFont(color: context.vineColors.secondaryText),
  );
}

class _WriteOwnButton extends StatelessWidget {
  const _WriteOwnButton({required this.type});

  final DivineButtonType type;

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.subtitleEditorWriteOwn;
    return WholeWordButtonTextScale(
      label: label,
      hasLeadingIcon: true,
      child: DivineButton(
        label: label,
        type: type,
        leadingIcon: DivineIconName.plus,
        maxLines: 3,
        onPressed: () => context.read<SubtitleEditorCubit>().addCue(),
      ),
    );
  }
}

class _RetryButton extends StatelessWidget {
  const _RetryButton({required this.type});

  final DivineButtonType type;

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.subtitleEditorRetry;
    return WholeWordButtonTextScale(
      label: label,
      child: DivineButton(
        label: label,
        type: type,
        maxLines: 3,
        onPressed: () => context.read<SubtitleEditorCubit>().load(),
      ),
    );
  }
}

/// The video with its timeline, and the cue sheet over it.
class _CueList extends StatelessWidget {
  const _CueList({
    required this.state,
    required this.video,
    required this.loadFrames,
  });

  final SubtitleEditorState state;
  final VideoEvent video;
  final TimelineFrameLoader loadFrames;

  /// Share of the screen the picture and its timeline may take. The sheet
  /// covers the rest, and opens flush against the bottom of the stage.
  static const _stageHeightFactor = 0.5;

  @override
  Widget build(BuildContext context) {
    final videoUrl = video.videoUrl;
    final hasStage =
        state.cues.isNotEmpty && videoUrl != null && videoUrl.isNotEmpty;
    // With no picture to sit under there is nothing for a sheet to reveal, so
    // the rows take the whole screen the way they did before the video was on
    // it. A sheet here would strand the list under half a screen of nothing.
    if (!hasStage) return _CueBody(state: state);
    return Stack(
      children: [
        Positioned.fill(
          child: Align(
            alignment: Alignment.topCenter,
            child: FractionallySizedBox(
              heightFactor: _stageHeightFactor,
              child: _Stage(
                state: state,
                videoUrl: videoUrl,
                playbackUrls: video.previewPlaybackSources,
                videoId: video.id,
                loadFrames: loadFrames,
              ),
            ),
          ),
        ),
        // Lifted by the keyboard inset so the sheet slides over the picture
        // rather than the picture being squeezed out from under it.
        Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: _CueSheet(state: state),
        ),
      ],
    );
  }
}

/// The cue rows and save button filling the screen, with no video above them.
class _CueBody extends StatelessWidget {
  const _CueBody({required this.state});

  final SubtitleEditorState state;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        children: [
          Expanded(
            child: _CueRows(state: state, padding: const EdgeInsets.all(16)),
          ),
          _SaveBar(state: state),
        ],
      ),
    );
  }
}

/// The cue rows, add action and save button, on a sheet over the video.
///
/// Draggable so the creator can trade picture for rows, but never dismissible:
/// it is the editor, not an overlay on it.
class _CueSheet extends StatefulWidget {
  const _CueSheet({required this.state});

  final SubtitleEditorState state;

  /// Dragged all the way up the sheet still leaves a sliver of picture, so it
  /// never reads as a screen of its own.
  static const _maxSize = 0.95;

  /// The sheet rests flush against the bottom of the stage and cannot be
  /// collapsed past it. The stage's height is fixed, so a smaller sheet would
  /// not reveal more picture — only a band of empty background under it.
  ///
  /// It is also where the sheet opens. `snap: true` snaps to the two bounds and
  /// nothing between them, so a resting size that is not one of them would be
  /// unreachable after the first drag.
  static const double _minSize = _CueList._stageHeightFactor;

  static double get _initialSize => _minSize;

  @override
  State<_CueSheet> createState() => _CueSheetState();
}

class _CueSheetState extends State<_CueSheet> {
  final _controller = DraggableScrollableController();

  /// Whether the keyboard is up.
  ///
  /// The keyboard leaves the sheet so little room that at its resting size the
  /// field being typed in would sit under the save button, all the more at a
  /// large text size. So the sheet opens to its full height and the save
  /// button steps aside until the keyboard closes.
  bool _keyboardOpen = false;

  /// The size the sheet rested at before the keyboard came up, which it goes
  /// back to once the keyboard closes.
  double _restingSize = _CueSheet._minSize;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    if (keyboardOpen == _keyboardOpen) return;
    _keyboardOpen = keyboardOpen;
    if (keyboardOpen && _controller.isAttached) {
      const midway = (_CueSheet._minSize + _CueSheet._maxSize) / 2;
      _restingSize = _controller.size > midway
          ? _CueSheet._maxSize
          : _CueSheet._minSize;
    }
    // The size can only change once this frame has laid the sheet out.
    WidgetsBinding.instance.addPostFrameCallback((_) => _followKeyboard());
  }

  void _followKeyboard() {
    if (!mounted || !_controller.isAttached) return;
    final target = _keyboardOpen ? _CueSheet._maxSize : _restingSize;
    if ((_controller.size - target).abs() < 0.001) return;
    if (_keyboardOpen || MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpTo(target);
    } else {
      runDetached(
        _controller.animateTo(
          target,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        ),
        'settle the subtitle sheet after the keyboard closed',
        logName: 'SubtitleEditorScreen',
        category: LogCategory.ui,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      controller: _controller,
      initialChildSize: _CueSheet._initialSize,
      minChildSize: _CueSheet._minSize,
      maxChildSize: _CueSheet._maxSize,
      snap: true,
      builder: (context, scrollController) => DecoratedBox(
        decoration: BoxDecoration(
          color: context.vineColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: context.vineColors.surfaceContainerHigh,
              blurRadius: 16,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: VineBottomSheetDragHandle()),
              ),
              Expanded(
                child: _CueRows(
                  state: widget.state,
                  scrollController: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                ),
              ),
              if (!_keyboardOpen) _SaveBar(state: widget.state),
            ],
          ),
        ),
      ),
    );
  }
}

/// The editable cue rows, with the add action in a trailing slot.
class _CueRows extends StatelessWidget {
  const _CueRows({
    required this.state,
    required this.padding,
    this.scrollController,
  });

  final SubtitleEditorState state;
  final EdgeInsets padding;

  /// Supplied when the rows live in a draggable sheet, so scrolling past the
  /// top of the list drags the sheet instead.
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final saving = state.status == SubtitleEditorStatus.saving;
    // In the list rather than pinned above the save button, where it took the
    // room of the rows it is about.
    final showInvalidHint = state.isDirty && !state.isValid;
    return ListView.builder(
      controller: scrollController,
      padding: padding,
      // One trailing slot for the add action, so authoring a caption stays
      // reachable from the bottom of a long list.
      itemCount: state.cues.length + (showInvalidHint ? 2 : 1),
      itemBuilder: (context, index) {
        if (index < state.cues.length) {
          return _CueRow(
            index: index,
            cue: state.cues[index],
            totalDuration: Duration(milliseconds: state.timelineDurationMs),
            isSelected: state.selectedCueIndex == index,
          );
        }
        if (showInvalidHint && index == state.cues.length) {
          return const _InvalidHint();
        }
        return _AddCueButton(enabled: state.canAddCue && !saving);
      },
    );
  }
}

/// Why the save button is off: a cue is empty or ends before it starts.
class _InvalidHint extends StatelessWidget {
  const _InvalidHint();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        context.l10n.subtitleEditorInvalidHint,
        textAlign: TextAlign.center,
        style: VineTheme.bodySmallFont(color: context.vineColors.secondaryText),
      ),
    );
  }
}

/// Pinned foot of the sheet: the save button.
class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.state});

  final SubtitleEditorState state;

  @override
  Widget build(BuildContext context) {
    final saving = state.status == SubtitleEditorStatus.saving;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        // Every point the pinned bar grows is taken from the rows above it.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: chipLabelTextScaleLimit,
          child: _SaveButton(
            enabled: state.isDirty && state.isValid && !saving,
            busy: saving,
          ),
        ),
      ),
    );
  }
}

/// Appends a cue to the end of the list.
///
/// Disabled once the cues already reach the end of the video: a line past
/// the end would never play, so there is nothing left to caption.
class _AddCueButton extends StatelessWidget {
  const _AddCueButton({required this.enabled});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.subtitleEditorAddCue;
    // Stretched across the list, so a long label wraps whole words: at the
    // largest size a three-word label can take a line per word.
    return WholeWordButtonTextScale(
      label: label,
      hasLeadingIcon: true,
      child: DivineButton(
        label: label,
        type: DivineButtonType.secondary,
        leadingIcon: DivineIconName.plus,
        expanded: true,
        maxLines: 3,
        onPressed: enabled
            ? () => context.read<SubtitleEditorCubit>().addCue()
            : null,
      ),
    );
  }
}

/// The video and its filmstrip, above the list that edits the captions.
///
/// The timeline is a viewing surface, not an editing one: it says which frame
/// the playhead is on. Timing is changed with the sliders below, and picking a
/// row jumps the picture to that cue.
class _Stage extends StatelessWidget {
  const _Stage({
    required this.state,
    required this.videoUrl,
    required this.playbackUrls,
    required this.videoId,
    required this.loadFrames,
  });

  final SubtitleEditorState state;
  final String videoUrl;
  final List<String> playbackUrls;
  final String videoId;
  final TimelineFrameLoader loadFrames;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SubtitleEditorStage(
            videoUrl: videoUrl,
            playbackUrls: playbackUrls,
            videoId: videoId,
            cues: state.cues,
            totalDuration: Duration(milliseconds: state.timelineDurationMs),
            selectedCue: state.selectedCue,
            loadFrames: loadFrames,
          ),
        ),
        Divider(height: 1, color: context.vineColors.surfaceContainer),
      ],
    );
  }
}

class _CueRow extends StatelessWidget {
  const _CueRow({
    required this.index,
    required this.cue,
    required this.totalDuration,
    required this.isSelected,
  });

  final int index;
  final EditableCue cue;

  /// Slider range: the whole video, so cues may freely overlap each other.
  final Duration totalDuration;

  /// Whether this is the cue the preview is showing.
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<SubtitleEditorCubit>();
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => cubit.selectCue(index),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: CaptionCueRow(
          text: cue.text,
          start: Duration(milliseconds: cue.start),
          end: Duration(milliseconds: cue.end),
          totalDuration: totalDuration,
          isSelected: isSelected,
          textFieldLabel: l10n.subtitleEditorCueHint,
          removeSemanticLabel: l10n.subtitleEditorRemoveCue,
          onTimingChanged: (start, end) => cubit.updateCueTiming(
            index,
            start: start.inMilliseconds,
            end: end.inMilliseconds,
          ),
          onTextChanged: (value) => cubit.updateCueText(index, value),
          onRemoved: () => cubit.removeCue(index),
          // Typing in a row is the clearest statement of which cue the creator
          // is on, so it drives the preview selection too.
          onFocused: () => cubit.selectCue(index),
        ),
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.enabled, required this.busy});

  final bool enabled;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return DivineButton(
      label: context.l10n.subtitleEditorSave,
      expanded: true,
      isLoading: busy,
      onPressed: enabled
          ? () => context.read<SubtitleEditorCubit>().save()
          : null,
    );
  }
}
