// ABOUTME: The captions editor over the video editor: the video keeps playing
// ABOUTME: above a panel with the captions' text and style.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/captions_editor/captions_editor_cubit.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/caption_generation_outcome.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/utils/semantics_announcement.dart';
import 'package:openvine/widgets/video_editor/captions_editor/caption_cue_list.dart';
import 'package:openvine/widgets/video_editor/captions_editor/caption_style_picker.dart';
import 'package:openvine/widgets/video_editor/captions_editor/captions_editor_layout.dart';
import 'package:openvine/widgets/video_editor/captions_editor/captions_playback_bar.dart';
import 'package:openvine/widgets/video_editor/captions_editor/captions_playhead.dart';
import 'package:openvine/widgets/video_editor/captions_editor/captions_status_views.dart';
import 'package:openvine/widgets/video_editor/video_editor_toolbar.dart';

/// What the captions editor closed with.
sealed class CaptionsEditorResult {
  const CaptionsEditorResult();
}

/// The session was confirmed; the editor commits [track] and, when it is
/// burned in, the layers of its cues.
class CaptionsConfirmed extends CaptionsEditorResult {
  /// Creates the confirmed result.
  const CaptionsConfirmed({
    required this.track,
    this.splitOrigins = const {},
  });

  /// The caption track to store in the editor history.
  final CaptionTrack track;

  /// See [CaptionsEditorState.splitOrigins].
  final Map<String, String> splitOrigins;
}

/// The caption track was removed entirely.
class CaptionsDeleted extends CaptionsEditorResult {
  /// Creates the deleted result.
  const CaptionsDeleted();
}

/// Opens the captions editor over the video editor, which keeps the preview
/// clear of its panel while [SubEditorType.captions] is open.
///
/// A fresh session transcribes the video first; an existing one starts with
/// its cues. [onChanged] gets every change, to preview it. Resolves to `null`
/// when it was dismissed.
Future<CaptionsEditorResult?> openCaptionsEditor(
  BuildContext context, {
  required VideoEditorMainBloc mainBloc,
  required ValueListenable<Duration> playTime,
  required Duration totalDuration,
  required CaptionsEditorCubit Function() createCubit,
  required ValueChanged<CaptionsEditorState> onChanged,
  bool canDeleteTrack = false,
}) => Navigator.of(context).push<CaptionsEditorResult>(
  PageRouteBuilder<CaptionsEditorResult>(
    opaque: false,
    barrierColor: VineTheme.transparent,
    settings: const RouteSettings(name: 'video_editor_captions_editor'),
    transitionDuration: const Duration(milliseconds: 150),
    reverseTransitionDuration: const Duration(milliseconds: 150),
    pageBuilder: (_, _, _) => MultiBlocProvider(
      providers: [
        BlocProvider<VideoEditorMainBloc>.value(value: mainBloc),
        BlocProvider<CaptionsEditorCubit>(
          create: (_) {
            final cubit = createCubit();
            unawaited(cubit.initialize());
            return cubit;
          },
        ),
      ],
      child: VideoEditorCaptionsEditorView(
        playTime: playTime,
        totalDuration: totalDuration,
        canDeleteTrack: canDeleteTrack,
        onChanged: onChanged,
      ),
    ),
    transitionsBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  ),
);

/// The captions editor: a toolbar over the video and the panel below it, or
/// beside it in a wide landscape window.
class VideoEditorCaptionsEditorView extends StatefulWidget {
  /// Creates the view for the sessions of the nearest [CaptionsEditorCubit]
  /// and [VideoEditorMainBloc].
  @visibleForTesting
  const VideoEditorCaptionsEditorView({
    required this.playTime,
    required this.totalDuration,
    required this.onChanged,
    this.canDeleteTrack = false,
    super.key,
  });

  /// The position of the frame on screen.
  final ValueListenable<Duration> playTime;

  /// The length of the timeline.
  final Duration totalDuration;

  /// Called with every change, to preview it.
  final ValueChanged<CaptionsEditorState> onChanged;

  /// Whether there is a committed track to remove.
  final bool canDeleteTrack;

  @override
  State<VideoEditorCaptionsEditorView> createState() =>
      _VideoEditorCaptionsEditorViewState();
}

class _VideoEditorCaptionsEditorViewState
    extends State<VideoEditorCaptionsEditorView> {
  late final _playhead = CaptionsPlayhead(widget.playTime);

  @override
  void dispose() {
    _playhead.dispose();
    super.dispose();
  }

  /// Holds the video still at [position], as the editor's timeline does while
  /// it is dragged.
  void _seek(Duration position) {
    _playhead.holdAt(position);
    context.read<VideoEditorMainBloc>()
      ..add(const VideoEditorExternalPauseRequested(isPaused: true))
      ..add(VideoEditorSeekRequested(position));
  }

  void _togglePlayback() {
    FocusManager.instance.primaryFocus?.unfocus();
    context.read<VideoEditorMainBloc>().add(
      const VideoEditorPlaybackToggleRequested(),
    );
  }

  /// Tells a screen reader that the wait for the transcription is over.
  void _announceTranscription(
    BuildContext context,
    CaptionsEditorState state,
  ) => announceDetached(
    context,
    state.status == .ready
        ? context.l10n.videoEditorCaptionsReadyAnnouncement
        : captionsFallbackTitle(context.l10n, state.failure),
    description: 'announce the end of the transcription',
    logName: 'VideoEditorCaptionsEditorView',
  );

  /// Shows a caption to try the styles on, unless one is on screen.
  void _onStyleTabOpened(BuildContext context, CaptionsEditorState state) {
    if (context.read<VideoEditorMainBloc>().state.isPlaying) return;
    final cues = state.committedCues;
    if (cues.isEmpty || cues.any((cue) => cue.isShownAt(_playhead.value))) {
      return;
    }
    _seek(cues.first.previewTime);
  }

  @override
  Widget build(BuildContext context) {
    final video = _VideoArea(
      onTap: () {
        // A tap beside the text field closes the keyboard first, which the
        // field's own return key cannot.
        final focus = FocusManager.instance.primaryFocus;
        if (MediaQuery.viewInsetsOf(context).bottom > 0 && focus != null) {
          focus.unfocus();
        } else {
          _togglePlayback();
        }
      },
      canDeleteTrack: widget.canDeleteTrack,
    );
    final panel = _CaptionsPanel(
      playhead: _playhead,
      totalDuration: widget.totalDuration,
      onSeek: _seek,
      onTogglePlayback: _togglePlayback,
    );
    return MultiBlocListener(
      listeners: [
        BlocListener<CaptionsEditorCubit, CaptionsEditorState>(
          listener: (context, state) => widget.onChanged(state),
        ),
        BlocListener<CaptionsEditorCubit, CaptionsEditorState>(
          listenWhen: (previous, current) =>
              previous.status == .generating && current.status != .generating,
          listener: _announceTranscription,
        ),
        BlocListener<CaptionsEditorCubit, CaptionsEditorState>(
          listenWhen: (previous, current) =>
              previous.selectedCueId != current.selectedCueId,
          listener: (context, state) {
            if (state.selectedCue case final cue?) _seek(cue.previewTime);
          },
        ),
        BlocListener<CaptionsEditorCubit, CaptionsEditorState>(
          listenWhen: (previous, current) =>
              previous.tab != current.tab && current.tab == .style,
          listener: _onStyleTabOpened,
        ),
        BlocListener<VideoEditorMainBloc, VideoEditorMainState>(
          listenWhen: (previous, current) =>
              !previous.isPlaying && current.isPlaying,
          listener: (_, _) => _playhead.release(),
        ),
      ],
      child: Scaffold(
        backgroundColor: VineTheme.transparent,
        resizeToAvoidBottomInset: false,
        body: StatusBarColumnSafeArea(
          child: context.adaptiveLayout.isWideLandscape
              ? LayoutBuilder(
                  builder: (context, constraints) => Row(
                    crossAxisAlignment: .stretch,
                    children: [
                      Expanded(child: video),
                      SizedBox(
                        width: videoEditorSidePanelWidth(constraints.biggest),
                        child: SafeArea(
                          left: false,
                          right: false,
                          bottom: false,
                          child: panel,
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: .stretch,
                  children: [
                    Expanded(child: video),
                    SizedBox(
                      height: captionsEditorPanelHeight(context),
                      child: panel,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// The part of the screen the preview shows through, with the toolbar.
class _VideoArea extends StatelessWidget {
  const _VideoArea({required this.onTap, required this.canDeleteTrack});

  final VoidCallback onTap;
  final bool canDeleteTrack;

  Future<void> _deleteTrack(BuildContext context) async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final confirmed = await VineBottomSheetPrompt.show<bool>(
      context: context,
      sticker: .alert,
      title: l10n.videoEditorCaptionsDeleteTrackConfirmTitle,
      subtitle: l10n.videoEditorCaptionsDeleteTrackConfirmSubtitle,
      primaryButtonText: l10n.commonDelete,
      primaryButtonType: .error,
      secondaryButtonText: l10n.commonCancel,
      onPrimaryPressed: () => navigator.pop(true),
      onSecondaryPressed: () => navigator.pop(false),
    );
    if (confirmed ?? false) {
      navigator.pop<CaptionsEditorResult>(const CaptionsDeleted());
    }
  }

  void _confirm(BuildContext context) {
    final state = context.read<CaptionsEditorCubit>().state;
    Navigator.of(context).pop<CaptionsEditorResult>(
      CaptionsConfirmed(
        track: state.committedTrack,
        splitOrigins: state.splitOrigins,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isReady = context.select(
      (CaptionsEditorCubit cubit) =>
          cubit.state.status == CaptionsEditorStatus.ready,
    );
    return Stack(
      fit: .expand,
      children: [
        // Keeps touches off the canvas beneath, whose layers would move. The
        // play button below does the same for a screen reader.
        GestureDetector(
          behavior: .opaque,
          excludeFromSemantics: true,
          onTap: onTap,
        ),
        Align(
          alignment: .topCenter,
          child: VideoEditorToolbar(
            onClose: () => Navigator.of(context).pop(),
            closeSemanticLabel: l10n.videoEditorCaptionsCloseSemanticLabel,
            doneSemanticLabel: l10n.videoEditorCaptionsDoneSemanticLabel,
            onDone: isReady ? () => _confirm(context) : null,
            secondaryTrailing: canDeleteTrack
                ? DivineIconButton(
                    icon: .trash,
                    type: .ghostSecondary,
                    size: .small,
                    semanticLabel: l10n.videoEditorCaptionsDeleteTrack,
                    onPressed: () => _deleteTrack(context),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

/// The panel: the running transcription, its failure, or the captions.
class _CaptionsPanel extends StatelessWidget {
  const _CaptionsPanel({
    required this.playhead,
    required this.totalDuration,
    required this.onSeek,
    required this.onTogglePlayback,
  });

  final ValueListenable<Duration> playhead;
  final Duration totalDuration;
  final ValueChanged<Duration> onSeek;
  final VoidCallback onTogglePlayback;

  @override
  Widget build(BuildContext context) {
    final (status, failure) = context.select(
      (CaptionsEditorCubit cubit) => (cubit.state.status, cubit.state.failure),
    );
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: context.l10n.videoEditorCaptionsEditTitle,
      child: Material(
        color: context.vineColors.surfaceContainerHigh,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: switch (status) {
            CaptionsEditorStatus.generating => const CaptionsGeneratingView(),
            CaptionsEditorStatus.empty ||
            CaptionsEditorStatus.failed => CaptionsFallbackView(
              failure: status == CaptionsEditorStatus.failed
                  ? failure ?? CaptionGenerationFailure.failed
                  : null,
              onStartEmpty: context.read<CaptionsEditorCubit>().startEmpty,
            ),
            CaptionsEditorStatus.ready => _CaptionsPanelContent(
              playhead: playhead,
              totalDuration: totalDuration,
              onSeek: onSeek,
              onTogglePlayback: onTogglePlayback,
            ),
          },
        ),
      ),
    );
  }
}

/// The playback bar, the tabs and the open tab.
class _CaptionsPanelContent extends StatelessWidget {
  const _CaptionsPanelContent({
    required this.playhead,
    required this.totalDuration,
    required this.onSeek,
    required this.onTogglePlayback,
  });

  final ValueListenable<Duration> playhead;
  final Duration totalDuration;
  final ValueChanged<Duration> onSeek;
  final VoidCallback onTogglePlayback;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<CaptionsEditorCubit>();
    final (tab, cues, openCueId) = context.select(
      (CaptionsEditorCubit cubit) =>
          (cubit.state.tab, cubit.state.cues, cubit.state.selectedCueId),
    );
    final canAddCue = context.select(
      (CaptionsEditorCubit cubit) => cubit.canAddCue,
    );
    final isTyping = MediaQuery.viewInsetsOf(context).bottom > 0;
    // A screen reader user cannot close the multiline field's keyboard
    // without activating another control, so the tabs stay reachable for
    // them.
    final hidesTabs = isTyping && !MediaQuery.accessibleNavigationOf(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 16, 0),
          child: CaptionsPlaybackBar(
            cues: cues,
            openCueId: openCueId,
            playhead: playhead,
            totalDuration: totalDuration,
            onSeek: onSeek,
            onTogglePlayback: onTogglePlayback,
            // Adding the next caption stays one tap away while typing, when
            // the button at the end of the list is out of sight.
            trailing: isTyping
                ? DivineIconButton(
                    icon: .plus,
                    size: .small,
                    type: .secondary,
                    semanticLabel: l10n.videoEditorCaptionsAddCue,
                    onPressed: canAddCue ? cubit.addCue : null,
                  )
                : null,
          ),
        ),
        _SizeFadeSwitcher(
          child: hidesTabs
              ? const SizedBox(width: .infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: DivineSegmentedControl<CaptionsEditorTab>(
                    segments: [
                      DivineSegment(
                        value: .text,
                        label: l10n.videoEditorTextLabel,
                      ),
                      DivineSegment(
                        value: .style,
                        label: l10n.videoEditorCaptionsStyleTab,
                        semanticLabel: l10n.videoEditorCaptionsPresetTitle,
                      ),
                    ],
                    selected: tab,
                    onChanged: cubit.showTab,
                  ),
                ),
        ),
        Expanded(
          child: switch (tab) {
            CaptionsEditorTab.text => CaptionCueList(
              playhead: playhead,
              onSeek: onSeek,
            ),
            CaptionsEditorTab.style => const _StyleTab(),
          },
        ),
      ],
    );
  }
}

/// The styles, with a line saying what the chosen one means for viewers.
class _StyleTab extends StatelessWidget {
  const _StyleTab();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<CaptionsEditorCubit>();
    final state = context.watch<CaptionsEditorCubit>().state;
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Text(
            state.burnIn
                ? l10n.videoEditorCaptionsBurnedInHint
                : l10n.videoEditorCaptionsCcOnlyHint,
            style: VineTheme.bodySmallFont(
              color: context.vineColors.secondaryText,
            ),
          ),
        ),
        Expanded(
          child: CaptionStylePicker(
            burnIn: state.burnIn,
            presetId: state.presetId,
            customStyle: state.customStyle,
            previewCues: state.previewCues,
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              16 + MediaQuery.paddingOf(context).bottom,
            ),
            onSelected: (selection) => switch (selection) {
              CaptionCcOnlySelection() => cubit.setCcOnly(),
              CaptionPresetSelection(:final presetId) => cubit.setPreset(
                presetId,
              ),
              CaptionCustomSelection(:final style) => cubit.setCustomStyle(
                style,
              ),
            },
          ),
        ),
      ],
    );
  }
}

/// Swaps its [child] by growing or shrinking it while it fades. Instant with
/// reduced motion.
class _SizeFadeSwitcher extends StatelessWidget {
  const _SizeFadeSwitcher({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220).autoReduceMotion(context),
      transitionBuilder: (child, animation) => SizeTransition(
        sizeFactor: animation,
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: child,
    );
  }
}
