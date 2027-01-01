// ABOUTME: Full-screen split-screen layout builder: pick a layout, fill its
// ABOUTME: cells from the library or the camera, then place it in one step

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/blocs/video_editor/split_screen_layout/split_screen_layout_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/split_screen_layout.dart';
import 'package:openvine/router/fade_upwards_page.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/library/library_reaction_progress_host.dart';
import 'package:openvine/widgets/video_editor/split_screen_layout/split_screen_layout_bar.dart';
import 'package:openvine/widgets/video_editor/split_screen_layout/split_screen_layout_carousel.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show ProVideoEditor, ProgressModel;
import 'package:unified_logger/unified_logger.dart' show LogCategory;

/// Fetches clips for a cell of [cellAspectRatio] and [cellShape], opened
/// from the layout screen's [context], or `null` when the user backs out.
/// [maxClips] is how many the layout has room for, the selected cell
/// included.
typedef SplitScreenCellPicker = Future<List<DivineVideoClip>?> Function(
  BuildContext context, {
  required double cellAspectRatio,
  required SplitScreenCellShape cellShape,
  required int maxClips,
});

/// Builds a split-screen layout and hands it back, rendered, on Done.
///
/// Pops with the clip the layout was rendered into, or with `null` when
/// closed. Nothing touches the editor until then, so closing costs nothing.
///
/// The pickers come from the editor, which owns the library sheet and the
/// camera; the screen only decides which cell they fill.
class VideoEditorSplitScreenLayoutScreen extends StatelessWidget {
  const VideoEditorSplitScreenLayoutScreen({
    required this.aspectRatio,
    required this.pickFromLibrary,
    required this.recordWithCamera,
    this.initialClips = const [],
    this.bakeCapturedChromaKey,
    this.deferFileCleanup,
    this.releasePreviewDecoders,
    super.key,
  });

  /// The shape of the video the layout splits.
  final model.AspectRatio aspectRatio;

  /// Clips placed left to right when a library reaction opens this screen.
  final List<DivineVideoClip> initialClips;

  final SplitScreenCellPicker pickFromLibrary;
  final SplitScreenCellPicker recordWithCamera;
  final SplitScreenBakeChromaKeyFn? bakeCapturedChromaKey;
  final SplitScreenDeferFileCleanupFn? deferFileCleanup;

  /// Frees the decoders of a video preview under this screen for the render.
  final SplitScreenReleaseDecodersFn? releasePreviewDecoders;

  /// Opens the screen full-screen over the editor, with the same fade-upwards
  /// transition as the camera.
  static Future<DivineVideoClip?> push(
    BuildContext context, {
    required model.AspectRatio aspectRatio,
    required SplitScreenCellPicker pickFromLibrary,
    required SplitScreenCellPicker recordWithCamera,
    List<DivineVideoClip> initialClips = const [],
    SplitScreenBakeChromaKeyFn? bakeCapturedChromaKey,
    SplitScreenDeferFileCleanupFn? deferFileCleanup,
    SplitScreenReleaseDecodersFn? releasePreviewDecoders,
  }) {
    final route = PageRouteBuilder<DivineVideoClip>(
      settings: const RouteSettings(name: 'split_screen_layout'),
      pageBuilder: (_, _, _) => VideoEditorSplitScreenLayoutScreen(
        aspectRatio: aspectRatio,
        initialClips: initialClips,
        pickFromLibrary: pickFromLibrary,
        recordWithCamera: recordWithCamera,
        bakeCapturedChromaKey: bakeCapturedChromaKey,
        deferFileCleanup: deferFileCleanup,
        releasePreviewDecoders: releasePreviewDecoders,
      ),
      transitionsBuilder: fadeUpwardsTransition,
    );
    Navigator.of(context).push(route);
    // The caller also releases its files when the entire Navigator unmounts.
    return route.completed;
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SplitScreenLayoutCubit(
        aspectRatio: aspectRatio,
        borderColor: VineTheme.backgroundColor,
        bakeCapturedChromaKey: bakeCapturedChromaKey,
        deferFileCleanup: deferFileCleanup,
        releasePreviewDecoders: releasePreviewDecoders,
      )..clipsPicked(initialClips),
      child: LibraryReactionProgressHost(
        child: VideoEditorSplitScreenLayoutView(
          pickFromLibrary: pickFromLibrary,
          recordWithCamera: recordWithCamera,
        ),
      ),
    );
  }
}

/// The layout screen under its [SplitScreenLayoutCubit].
class VideoEditorSplitScreenLayoutView extends StatefulWidget {
  @visibleForTesting
  const VideoEditorSplitScreenLayoutView({
    required this.pickFromLibrary,
    required this.recordWithCamera,
    super.key,
  });

  final SplitScreenCellPicker pickFromLibrary;
  final SplitScreenCellPicker recordWithCamera;

  @override
  State<VideoEditorSplitScreenLayoutView> createState() =>
      _VideoEditorSplitScreenLayoutViewState();
}

class _VideoEditorSplitScreenLayoutViewState
    extends State<VideoEditorSplitScreenLayoutView> {
  SplitScreenBorderTool? _openTool;

  /// Whether the selected cell is marked, for its clip to be moved, replaced
  /// or removed. A tap on a filled cell marks it, a second one ends that.
  bool _marksCell = false;

  /// Whether the layouts are moving, so the picked one may not be the one they
  /// come to rest on.
  bool _isMoving = false;

  /// Whether Done was tapped while the layouts were still moving.
  bool _appliesOnceStill = false;

  @override
  Widget build(BuildContext context) {
    final isApplying = context.select(
      (SplitScreenLayoutCubit cubit) => cubit.state.isApplying,
    );

    return PopScope(
      // The render writes files the editor is about to own; leaving halfway
      // would strand them, so the back gesture is held, like Close.
      canPop: !isApplying,
      child: MultiBlocListener(
        listeners: [
          BlocListener<SplitScreenLayoutCubit, SplitScreenLayoutState>(
            listenWhen: (previous, current) =>
                previous.status != current.status,
            listener: _onStatusChanged,
          ),
          BlocListener<SplitScreenLayoutCubit, SplitScreenLayoutState>(
            listenWhen: (previous, current) =>
                previous.preset != current.preset ||
                current.selectedCell == null,
            listener: (_, _) => setState(() => _marksCell = false),
          ),
          BlocListener<SplitScreenLayoutCubit, SplitScreenLayoutState>(
            // Done was for the clips and border shown then, in one of the
            // layouts for that many.
            listenWhen: (previous, current) =>
                previous.preset.cellCount != current.preset.cellCount ||
                previous.gap != current.gap ||
                previous.borderColor != current.borderColor ||
                previous.cells != current.cells,
            listener: (_, _) => _appliesOnceStill = false,
          ),
        ],
        child: Semantics(
          scopesRoute: true,
          namesRoute: true,
          explicitChildNodes: true,
          label: context.l10n.videoEditorLayoutTitle,
          child: Scaffold(
            backgroundColor: context.vineColors.surfaceContainerHigh,
            body: SafeArea(
              child: Stack(
                children: [
                  Column(
                    children: [
                      _Toolbar(onDone: _onDone),
                      const SizedBox(height: 12),
                      Expanded(
                        child: SplitScreenLayoutCarousel(
                          // The border is judged without the ring next to it.
                          marksCell: _marksCell && _openTool == null,
                          onCellTap: _onCellTap,
                          onReplaceClip: _chooseSource,
                          onMovingChanged: _onMovingChanged,
                        ),
                      ),
                      const SizedBox(height: 24),
                      SplitScreenLayoutBar(
                        openTool: _openTool,
                        onToolChanged: (tool) =>
                            setState(() => _openTool = tool),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                  if (isApplying) const _ApplyingOverlay(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Renders the layout, or waits for the layouts to rest on the one to render.
  void _onDone() {
    if (_isMoving) {
      _appliesOnceStill = true;
      return;
    }
    _apply();
  }

  void _onMovingChanged(bool isMoving) {
    _isMoving = isMoving;
    final applies = _appliesOnceStill && !isMoving;
    // Done was for the movement it was tapped in. Another one can end on a
    // layout nobody confirmed.
    _appliesOnceStill = false;
    if (!applies) return;
    // Whatever was opened since Done was tapped goes on instead: the finished
    // layout closes the topmost route, which must be this one.
    if (ModalRoute.of(context)?.isCurrent ?? true) _apply();
  }

  void _apply() => runDetached(
    context.read<SplitScreenLayoutCubit>().apply(),
    'Rendering the layout',
    logName: 'VideoEditorSplitScreenLayoutScreen',
    category: LogCategory.video,
  );

  /// Marks the cell at [index], or asks for a clip when it has none.
  void _onCellTap(int index) {
    final cubit = context.read<SplitScreenLayoutCubit>();
    final wasMarked =
        _marksCell &&
        _openTool == null &&
        cubit.state.selectedCellIndex == index;
    cubit.cellSelected(index);
    final isEmpty = cubit.state.selectedCell == null;
    setState(() {
      _openTool = null;
      _marksCell = !isEmpty && !wasMarked;
    });
    if (isEmpty) _chooseSource();
  }

  /// Asks where the selected cell's clip comes from, then opens that.
  void _chooseSource() {
    // A finger already down when Done was tapped gets here past the overlay.
    // The finished layout closes the topmost route, which must be this one.
    final state = context.read<SplitScreenLayoutCubit>().state;
    if (state.isApplying) return;
    // A recording that comes in while the sheet is open moves the selection
    // and can fill this cell, which is then not the clip to replace.
    final cellIndex = state.selectedCellIndex;
    final replaces = state.selectedCell?.clip;
    void fillFrom(SplitScreenCellPicker picker) => runDetached(
      _fillCell(cellIndex, picker, replaces: replaces),
      'Filling a layout cell',
      logName: 'VideoEditorSplitScreenLayoutScreen',
      category: LogCategory.video,
    );
    runDetached(
      VineBottomSheetActionMenu.show(
        context: context,
        options: [
          VineBottomSheetActionData(
            iconPath: DivineIconName.images.assetPath,
            label: context.l10n.videoEditorLibraryLabel,
            shrinksLabel: true,
            onTap: () => fillFrom(widget.pickFromLibrary),
          ),
          VineBottomSheetActionData(
            iconPath: DivineIconName.camera.assetPath,
            label: context.l10n.videoEditorCameraLabel,
            shrinksLabel: true,
            onTap: () => fillFrom(widget.recordWithCamera),
          ),
        ],
      ),
      'Choosing where the clip of a layout cell comes from',
      logName: 'VideoEditorSplitScreenLayoutScreen',
      category: LogCategory.video,
    );
  }

  void _onStatusChanged(BuildContext context, SplitScreenLayoutState state) {
    switch (state.status) {
      case SplitScreenLayoutStatus.applied:
        Navigator.of(context).pop(state.result);
      case SplitScreenLayoutStatus.failure:
        ScaffoldMessenger.of(context).showSnackBar(
          DivineSnackbarContainer.snackBar(
            context.l10n.videoEditorLayoutFailed,
          ),
        );
      case SplitScreenLayoutStatus.editing:
      case SplitScreenLayoutStatus.applying:
        break;
    }
  }

  /// Opens [picker] for the cell at [index] and puts what comes back into the
  /// layout instead of [replaces], telling the user when some of it found no
  /// empty cell.
  Future<void> _fillCell(
    int index,
    SplitScreenCellPicker picker, {
    required DivineVideoClip? replaces,
  }) async {
    final cubit = context.read<SplitScreenLayoutCubit>();
    final state = cubit.state;
    if (state.isApplying || index >= state.preset.cellCount) return;
    final maxClips = state.pickableClipCountFor(index, replaces: replaces);
    if (maxClips == 0) return _showDidNotFit();
    final request = cubit.clipsRequested();
    final clips = await picker(
      context,
      cellAspectRatio: splitScreenCellAspectRatio(
        state.cellRects[index],
        state.frameAspectRatio,
      ),
      cellShape: state.cellShapes[index],
      maxClips: maxClips,
    );
    if (clips == null || clips.isEmpty || cubit.isClosed) return;
    // Another cell can be tapped, or this one filled, while a recording is
    // still being processed. A cell marked since may be under a finger.
    final marked = _marksCell ? cubit.state.selectedCell : null;
    final leftOver = cubit.clipsPicked(
      clips,
      cellIndex: index,
      request: request,
      replaces: replaces,
    );
    if (!mounted) return;
    if (marked == null || cubit.state.selectedCell != marked) {
      setState(() => _marksCell = false);
    }
    if (leftOver > 0) _showDidNotFit();
  }

  void _showDidNotFit() => ScaffoldMessenger.of(context).showSnackBar(
    DivineSnackbarContainer.snackBar(
      context.l10n.videoEditorLayoutClipsDidNotFit,
    ),
  );
}

/// Close and Done. The title is left to screen readers, who hear it as the
/// name of the route.
class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final (:isApplying, :canApply) = context.select(
      (SplitScreenLayoutCubit cubit) => (
        isApplying: cubit.state.isApplying,
        canApply: cubit.state.canApply,
      ),
    );
    return Padding(
      padding: const .fromLTRB(16, 8, 16, 0),
      child: Row(
        mainAxisAlignment: .spaceBetween,
        spacing: 16,
        children: [
          SplitScreenRoundButton(
            icon: .x,
            semanticLabel: context.l10n.videoEditorLayoutCloseSemanticLabel,
            onTap: () {
              if (!isApplying) Navigator.of(context).pop();
            },
          ),
          // Shrinks where a long word at the largest text size is too wide.
          Flexible(
            child: FittedBox(
              fit: .scaleDown,
              child: DivineButton(
                label: context.l10n.videoEditorDoneLabel,
                semanticLabel: context.l10n.videoEditorLayoutDoneSemanticLabel,
                size: .small,
                onPressed: canApply ? onDone : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Blocks the screen while the layout renders, with the running render's
/// progress and, when a stop-motion set is assembled first, which step it is.
class _ApplyingOverlay extends StatelessWidget {
  const _ApplyingOverlay();

  @override
  Widget build(BuildContext context) {
    final (:renderId, :step, :stepCount) = context.select(
      (SplitScreenLayoutCubit cubit) => (
        renderId: cubit.state.applyRenderId,
        step: cubit.state.applyStep,
        stepCount: cubit.state.applyStepCount,
      ),
    );
    return Positioned.fill(
      // Pointers are absorbed by the box, but semantics travel their own path:
      // without BlockSemantics the controls underneath stay reachable to a
      // screen reader while the render runs on the choices made before.
      child: BlockSemantics(
        child: ColoredBox(
          color: context.vineColors.background.withAlpha(210),
          child: Center(
            child: Column(
              mainAxisSize: .min,
              spacing: 16,
              children: [
                RepaintBoundary(
                  child: renderId == null
                      ? const PartialCircleSpinner(progress: 0)
                      : StreamBuilder<ProgressModel>(
                          stream: ProVideoEditor.instance.progressStreamById(
                            renderId,
                          ),
                          builder: (context, snapshot) => PartialCircleSpinner(
                            progress: snapshot.data?.progress ?? 0,
                          ),
                        ),
                ),
                Text(
                  context.l10n.videoEditorLayoutApplying,
                  style: VineTheme.bodyMediumFont(
                    color: context.vineColors.primaryText,
                  ),
                ),
                if (stepCount > 1)
                  Text(
                    context.l10n.videoEditorLayoutApplyStep(
                      '$step',
                      '$stepCount',
                    ),
                    style: VineTheme.bodySmallFont(
                      color: context.vineColors.secondaryText,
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
