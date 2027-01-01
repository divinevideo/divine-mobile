// ABOUTME: Applies a verified loop as one history edit, plays its seam after
// ABOUTME: player readiness, and presents cancellable progress and Undo.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:loop_alignment_repository/loop_alignment_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/loop_availability/loop_availability_cubit.dart';
import 'package:openvine/blocs/video_editor/loop_suggestion/loop_suggestion_cubit.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/video_editor_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/composition_duration.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_loop_unavailable_sheet.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/video_editor_timeline_geometry.dart';
import 'package:openvine/widgets/video_editor/video_editor_blocking_overlay.dart';
import 'package:unified_logger/unified_logger.dart';

/// Aligns the loop of the whole composition, or says why that cannot help.
///
/// Does nothing once [context] has unmounted: the drawer can outlive the
/// tools bar that opened it, which leaves the tree whenever it is hidden.
void alignEditorLoop(BuildContext context) => runDetached(
  _alignEditorLoop(context),
  'repair loop',
  logName: 'LoopRepair',
  category: LogCategory.video,
);

/// Looks at the video's first and last pictures, so that the editing tools can
/// show whether Align loop has anything to offer.
void checkEditorLoop(BuildContext context) {
  if (context.read<ClipEditorBloc>().state.loopUnavailableReason != null) {
    return;
  }
  final input = _loopRepairInputOf(context);
  if (input == null) return;
  runDetached(
    context.read<LoopAvailabilityCubit>().check(input),
    'check the loop',
    logName: 'LoopRepair',
    category: LogCategory.video,
  );
}

Future<void> _alignEditorLoop(BuildContext context) async {
  if (!context.mounted) return;
  final clipReason = context.read<ClipEditorBloc>().state.loopUnavailableReason;
  if (clipReason != null) return showLoopUnavailableSheet(context, clipReason);
  final input = _loopRepairInputOf(context);
  if (input == null) return;
  final reason = await context.read<LoopAvailabilityCubit>().check(input);
  // The edit may have moved on while the video was read.
  if (!context.mounted ||
      _loopRepairInputOf(context)?.revision != input.revision) {
    return;
  }
  if (reason != null) return showLoopUnavailableSheet(context, reason);
  context.findAncestorStateOfType<_LoopRepairResultListenerState>()
    ?.._endSeam()
    .._dismissSnackBar();
  await context.read<LoopSuggestionCubit>().fix(input);
}

/// The composition to align, or `null` while the editor is busy with something
/// else.
LoopRepairInput? _loopRepairInputOf(BuildContext context) {
  final clipState = context.read<ClipEditorBloc>().state;
  final main = context.read<VideoEditorMainBloc>().state;
  final editor = VideoEditorScope.of(context).editor;
  final listener = context
      .findAncestorStateOfType<_LoopRepairResultListenerState>();
  if (editor == null ||
      !editor.mounted ||
      clipState.hasPendingClipOperation ||
      clipState.isTrimDragging ||
      main.isSubEditorOpen ||
      main.isReordering ||
      (main.audition != null &&
          (!(listener?._ownsAudition ?? false) ||
              main.auditionOwner != listener?._auditionOwner))) {
    return null;
  }
  final overlays = context.read<TimelineOverlayBloc>().state;
  return editor.loopRepairInput(
    clipState.clips,
    audioTracks: overlays.audioTracks,
    timelineMarkers: overlays.timelineMarkers,
    maxOutputDuration: clipState.maxOutputDuration,
  );
}

class LoopRepairProgressOverlay extends StatelessWidget {
  const LoopRepairProgressOverlay({super.key});
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<LoopSuggestionCubit, LoopSuggestionState>(
        builder: (context, state) {
          if (!state.isSearching) return const SizedBox.shrink();
          return VideoEditorBlockingOverlay(
            announcement: context.l10n.videoEditorLoopRepairProgress,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 24,
                children: [
                  Semantics(
                    label: context.l10n.videoEditorLoopRepairProgress,
                    value: NumberFormat.percentPattern(
                      Localizations.localeOf(context).toString(),
                    ).format(state.progress),
                    child: PartialCircleSpinner(progress: state.progress),
                  ),
                  Text(
                    context.l10n.videoEditorLoopRepairProgress,
                    style: VineTheme.bodyMediumFont(
                      color: context.vineColors.primaryText,
                    ),
                  ),
                  DivineButton(
                    type: DivineButtonType.secondary,
                    label: context.l10n.commonCancel,
                    onPressed: () =>
                        context.read<LoopSuggestionCubit>().cancel(),
                  ),
                ],
              ),
            ),
          );
        },
      );
}

class LoopRepairResultListener extends StatefulWidget {
  const LoopRepairResultListener({required this.child, super.key});
  final Widget child;
  @override
  State<LoopRepairResultListener> createState() =>
      _LoopRepairResultListenerState();
}

class _LoopRepairResultListenerState extends State<LoopRepairResultListener> {
  PlaybackAudition? _pendingAudition;
  List<DivineVideoClip>? _playingClips;
  bool _sawNotReady = false;
  bool _ownsAudition = false;
  String? _auditionOwner;
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>?
  _snackBarController;
  VoidCallback? _closeActiveSnackBar;
  bool _snackBarVisible = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!(ModalRoute.isCurrentOf(context) ?? true)) {
      _dismissSnackBar(deferred: true);
    }
  }

  @override
  void dispose() {
    _dismissSnackBar(deferred: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<LoopSuggestionCubit, LoopSuggestionState>(
        listenWhen: (a, b) => a.status != b.status || a.taskId != b.taskId,
        listener: _onResult,
      ),
      // Before [_onClipState], which notes what is known about repaired clips.
      BlocListener<ClipEditorBloc, ClipEditorState>(
        listenWhen: (a, b) => !listEquals(a.clips, b.clips),
        listener: (context, _) =>
            context.read<LoopAvailabilityCubit>().clipsChanged(),
      ),
      BlocListener<ClipEditorBloc, ClipEditorState>(listener: _onClipState),
      BlocListener<TimelineOverlayBloc, TimelineOverlayState>(
        listener: (_, _) => _invalidate(),
      ),
      BlocListener<VideoEditorMainBloc, VideoEditorMainState>(
        listener: _onMainState,
      ),
    ],
    child: widget.child,
  );

  void _invalidate() {
    final cubit = context.read<LoopSuggestionCubit>();
    if (cubit.state.request == null) return;
    final editor = VideoEditorScope.of(context).editor;
    final clipState = context.read<ClipEditorBloc>().state;
    final overlays = context.read<TimelineOverlayBloc>().state;
    if (editor == null ||
        !editor.mounted ||
        !(ModalRoute.isCurrentOf(context) ?? true)) {
      cubit.compositionChanged('editor-inactive');
      return;
    }
    cubit.compositionChanged(
      editor
          .loopRepairInput(
            clipState.clips,
            audioTracks: overlays.audioTracks,
            timelineMarkers: overlays.timelineMarkers,
            maxOutputDuration: clipState.maxOutputDuration,
          )
          .revision,
    );
  }

  void _onResult(BuildContext context, LoopSuggestionState state) {
    final clips = context.read<ClipEditorBloc>();
    final cubit = context.read<LoopSuggestionCubit>();
    if (state.isSearching) {
      clips.add(const ClipEditorLoopRepairPendingChanged(true));
      return;
    }
    if (state.status == LoopSuggestionStatus.repaired) {
      _invalidate();
      if (!identical(cubit.state, state)) return;
      final result = state.result;
      if (result == null || state.taskId == null) return;
      final original = List<DivineVideoClip>.of(clips.state.clips);
      cubit.resultHandled();
      clips.add(
        ClipEditorLoopRepairApplied(
          expectedClips: original,
          result: result,
          operationId: state.taskId!,
        ),
      );
      return;
    }
    clips.add(const ClipEditorLoopRepairPendingChanged(false));
    final outlook = switch (state.status) {
      .alreadySmooth => LoopRepairOutlook.alreadySmooth,
      .noMatch => LoopRepairOutlook.noMatch,
      .unsupported => LoopRepairOutlook.unsupported,
      _ => null,
    };
    if (outlook != null) {
      final availability = context.read<LoopAvailabilityCubit>()
        ..repairEnded(state.request!, outlook);
      cubit.resultHandled();
      final reason = availability.state.unavailableReason;
      if (reason != null && (ModalRoute.isCurrentOf(context) ?? true)) {
        runDetached(
          showLoopUnavailableSheet(context, reason),
          'explain the loop result',
          logName: 'LoopRepair',
          category: LogCategory.ui,
        );
      }
      return;
    }
    if (state.status case .failed || .timedOut) {
      cubit.resultHandled();
      _report(context.l10n.videoEditorLoopFailed);
    }
  }

  void _onClipState(BuildContext context, ClipEditorState state) {
    _invalidate();
    final result = state.lastLoopRepair;
    if (result != null && !identical(result, _lastApplication)) {
      _lastApplication = result;
      if (result is ClipLoopRepairSuccess) {
        _commit(result);
      } else {
        runDetached(
          context.read<LoopSuggestionCubit>().discard(result.repair),
          'discard unapplied loop',
          logName: 'LoopRepair',
          category: LogCategory.video,
        );
        if (result is ClipLoopRepairFailure) {
          _report(context.l10n.videoEditorLoopFailed);
        }
      }
    }
    if (_playingClips != null && !listEquals(state.clips, _playingClips)) {
      _endSeam();
      _dismissSnackBar();
    }
  }

  ClipLoopRepairResult? _lastApplication;

  void _commit(ClipLoopRepairSuccess result) {
    final editor = VideoEditorScope.of(context).editor;
    if (editor == null || !editor.mounted) return;
    final overlay = context.read<TimelineOverlayBloc>();
    final markers = rebaseTimelineMarkersForClipState(
      oldClips: result.before,
      newClips: result.after,
      markers: overlay.state.timelineMarkers,
    );
    final maxOutputDuration = context
        .read<ClipEditorBloc>()
        .state
        .maxOutputDuration;
    editor.setLengthenedClipState(
      previousClips: result.before,
      clips: result.after,
      timelineMarkers: markers,
      replacedClipIds: {for (final clip in result.after) clip.id},
      maxOutputDuration: maxOutputDuration,
    );
    if (_loopRepairInputOf(context) case final repaired?) {
      context.read<LoopAvailabilityCubit>().repairEnded(
        repaired,
        LoopRepairOutlook.alreadySmooth,
      );
    }
    overlay.add(TimelineMarkersRebased(markers));
    overlay.add(
      TimelineOverlayTotalDurationChanged(compositionDuration(result.after)),
    );
    final duration = compositionDuration(result.after);
    const side = VideoEditorConstants.loopSeamPreviewSide;
    _playingClips = result.after;
    _auditionOwner = result.operationId;
    _pendingAudition = duration > side * 2
        ? (start: duration - side, end: side)
        : (start: Duration.zero, end: duration);
    _sawNotReady = !context.read<VideoEditorMainBloc>().state.isPlayerReady;
    final previousDuration = compositionDuration(result.before);
    final previousExportDuration = previousDuration > maxOutputDuration
        ? maxOutputDuration
        : previousDuration;
    final removed = previousExportDuration - duration;
    final message = removed > Duration.zero
        ? context.l10n.videoEditorLoopRepairTrimmed(
            NumberFormat(
              '0.##',
              Localizations.localeOf(context).toString(),
            ).format(removed.inMicroseconds / Duration.microsecondsPerSecond),
          )
        : context.l10n.videoEditorLoopRepairSmoothed;
    _report(message, undo: true);
  }

  void _onMainState(BuildContext context, VideoEditorMainState state) {
    if (_ownsAudition &&
        state.audition != null &&
        state.auditionOwner != _auditionOwner) {
      _ownsAudition = false;
      _playingClips = null;
      _auditionOwner = null;
    }
    if (state.isSubEditorOpen ||
        state.isReordering ||
        !(ModalRoute.isCurrentOf(context) ?? true)) {
      context.read<LoopSuggestionCubit>().compositionChanged('editor-inactive');
      _endSeam();
      _dismissSnackBar();
      return;
    }
    if (!state.isPlayerReady) _sawNotReady = true;
    final audition = _pendingAudition;
    if (audition == null || !state.isPlayerReady || !_sawNotReady) return;
    _pendingAudition = null;
    _ownsAudition = true;
    context.read<VideoEditorMainBloc>().add(
      VideoEditorAuditionStarted(
        start: audition.start,
        end: audition.end,
        owner: _auditionOwner,
      ),
    );
  }

  void _endSeam() {
    _pendingAudition = null;
    _playingClips = null;
    if (!_ownsAudition) return;
    _ownsAudition = false;
    context.read<VideoEditorMainBloc>().add(
      VideoEditorAuditionEnded(owner: _auditionOwner),
    );
    _auditionOwner = null;
  }

  void _report(String message, {bool undo = false}) {
    if (!mounted || !(ModalRoute.isCurrentOf(context) ?? true)) return;
    runDetached(
      SemanticsService.sendAnnouncement(
        View.of(context),
        message,
        Directionality.of(context),
      ),
      'announce loop repair',
      logName: 'LoopRepair',
      category: LogCategory.ui,
    );
    _dismissSnackBar();
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    var isClosed = false;
    var closing = false;
    late final ScaffoldFeatureController<SnackBar, SnackBarClosedReason>
    controller;
    void close() {
      if (closing || isClosed || !messenger.mounted) return;
      closing = true;
      controller.close();
    }

    // Use DivineSnackbarContainer rather than SnackBar.action so SnackBar
    // persist stays false (auto-dismissing after its duration) while offering
    // both Undo and an explicit dismiss button.
    controller = messenger.showSnackBar(
      DivineSnackbarContainer.snackBar(
        message,
        actionLabel: undo ? context.l10n.videoEditorUndoSemanticLabel : null,
        onActionPressed: undo
            ? () {
                if (!mounted ||
                    !identical(_snackBarController, controller) ||
                    !(ModalRoute.isCurrentOf(context) ?? true)) {
                  return;
                }
                // Only the front snackbar in ScaffoldMessenger is mounted and
                // tappable, so we can close it immediately even before
                // onVisible fires at entrance-animation completion.
                _snackBarVisible = true;
                _dismissSnackBar();
                _endSeam();
                final editor = VideoEditorScope.of(context).editor;
                if (editor != null && editor.mounted) {
                  editor.undoAction();
                }
              }
            : null,
        onDismissPressed: () {
          if (!identical(_snackBarController, controller)) return;
          _snackBarVisible = true;
          _dismissSnackBar();
        },
        dismissSemanticLabel: context.l10n.commonClose,
        onVisible: () {
          if (!identical(_snackBarController, controller)) {
            scheduleMicrotask(close);
            return;
          }
          _snackBarVisible = true;
          if (!mounted || !(ModalRoute.isCurrentOf(context) ?? true)) {
            _dismissSnackBar(deferred: true);
          }
        },
      ),
    );
    _snackBarController = controller;
    _closeActiveSnackBar = close;
    _snackBarVisible = false;
    unawaited(
      controller.closed.then((_) {
        isClosed = true;
        if (identical(_snackBarController, controller)) {
          _snackBarController = null;
          _closeActiveSnackBar = null;
          _snackBarVisible = false;
        }
      }),
    );
  }

  /// Dismisses this listener's active loop-repair snackbar without disturbing
  /// unrelated snackbars ahead of it in the app-level messenger queue.
  ///
  /// Clears [_snackBarController] immediately even if [onVisible] has not
  /// fired yet, so a tap on Undo during the entrance animation cannot fire
  /// after dismissal, and [onVisible] closes the stale snackbar as soon as it
  /// reaches the front.
  ///
  /// Uses [deferred] from [didChangeDependencies] and [dispose] because under
  /// `accessibleNavigation` [ScaffoldMessengerState.hideCurrentSnackBar] skips
  /// the exit animation and rebuilds synchronously, which Flutter forbids
  /// while the framework holds the build/unmount lock.
  void _dismissSnackBar({bool deferred = false}) {
    final controller = _snackBarController;
    if (controller == null) return;
    final wasVisible = _snackBarVisible;
    final close = _closeActiveSnackBar;
    _snackBarController = null;
    _closeActiveSnackBar = null;
    _snackBarVisible = false;
    if (!wasVisible || close == null) return;
    if (!deferred) {
      close();
      return;
    }
    scheduleMicrotask(close);
  }
}
