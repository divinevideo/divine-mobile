// ABOUTME: Bottom sheet for previewing video clips with playback controls
// ABOUTME: Shows looping video player with clip info, save-to-gallery,
// ABOUTME: and dismiss

import 'dart:async';
import 'dart:io';

import 'package:divine_ui/divine_ui.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/extensions/divine_video_clip_player_mapping.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/providers/playback_eligibility_provider.dart';
import 'package:openvine/services/gallery_save_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/manual_video_player.dart';
import 'package:openvine/widgets/stop_motion/stop_motion_player.dart';
import 'package:openvine/widgets/video_clip/capture_look_filtered.dart';
import 'package:openvine/widgets/video_clip/clip_thumbnail_image.dart';
import 'package:openvine/widgets/video_clip/video_clip_hero.dart';
import 'package:openvine/widgets/video_clip/video_clip_semantic_label.dart';
import 'package:unified_logger/unified_logger.dart';

/// Creates the transparent route used to fly a library thumbnail into preview.
PageRouteBuilder<void> videoClipPreviewRoute({
  required DivineVideoClip clip,
  Future<void> Function()? onSaveToGallery,
  VoidCallback? onDelete,
  VoidCallback? onRecordReaction,
}) {
  return PageRouteBuilder<void>(
    opaque: false,
    // A bare route has no Material above it, and its text would fall back to
    // the yellow double underline.
    pageBuilder: (_, _, _) => Material(
      type: MaterialType.transparency,
      child: VideoClipPreview(
        clip: clip,
        onSaveToGallery: onSaveToGallery,
        onDelete: onDelete,
        onRecordReaction: onRecordReaction,
      ),
    ),
    transitionsBuilder: (_, animation, _, child) {
      return FadeTransition(opacity: animation, child: child);
    },
    transitionDuration: const Duration(milliseconds: 200),
    reverseTransitionDuration: const Duration(milliseconds: 200),
  );
}

class VideoClipPreview extends StatefulWidget {
  const VideoClipPreview({
    required this.clip,
    this.onSaveToGallery,
    this.onDelete,
    this.onRecordReaction,
    super.key,
  });

  /// The clip to preview, containing file path, duration, and other metadata.
  final DivineVideoClip clip;

  /// Saves the clip to the device gallery and reports how it went; the
  /// preview closes once it is done. If null, the save button is hidden.
  final Future<void> Function()? onSaveToGallery;

  /// Called when the delete button is tapped. If null, delete button is hidden.
  final VoidCallback? onDelete;

  /// Called when Record reaction is tapped. If null, the button is hidden.
  final VoidCallback? onRecordReaction;

  @override
  State<VideoClipPreview> createState() => _VideoClipPreviewSheetState();
}

class _VideoClipPreviewSheetState extends State<VideoClipPreview> {
  /// Video player controller for the clip, null until initialized.
  DivineVideoPlayerController? _controller;
  StreamSubscription<DivineVideoPlayerState>? _stateSubscription;

  /// Whether the video player has reported non-zero dimensions.
  bool _hasDimensions = false;

  /// Whether a gallery save operation is currently in progress.
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    runDetached(
      _initializePlayer(),
      'initialize clip preview player',
      logName: 'VideoClipPreview',
      category: LogCategory.video,
    );
  }

  /// Initializes the video player and starts playback.
  ///
  /// Checks if the video file exists, creates a
  /// [DivineVideoPlayerController], initializes it, enables looping,
  /// and starts playback automatically.
  ///
  /// The loop boundary comes from the clip itself, through the same
  /// [DivineVideoClipPlayerMapping] the editor screens and the export use, so
  /// this sheet loops over exactly the span they play. Asking the native
  /// player to re-derive the track end instead would put a second rule on the
  /// same question: its limit is `min(500 ms, 10% of the playable duration)`,
  /// so for a clip under five seconds — which is most of them here — it
  /// declines and loops the whole container.
  Future<void> _initializePlayer() async {
    // Stop-motion clips are rendered frame-by-frame by [StopMotionPlayer];
    // there is no video file to load into the native player.
    if (widget.clip.isStopMotion) return;

    final video = widget.clip.video;
    if (video == null) {
      if (mounted) context.pop();
      return;
    }
    final file = File(await video.safeFilePath());
    if (!file.existsSync()) {
      if (mounted) context.pop();
      return;
    }
    // `safeFilePath` assigns `video.file` when it materializes a non-file
    // source, so the mapping resolves to the path just checked.
    final playerClip = widget.clip.toPlayerVideoClip();
    if (playerClip == null) {
      if (mounted) context.pop();
      return;
    }

    final controller = DivineVideoPlayerController(
      useTexture: true,
      debugLabel: 'clip_preview',
    );
    try {
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      await controller.setSource(playerClip);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      await controller.setLooping(looping: true);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      await controller.playAutomatically(
        isForeground: playbackEligibleForLifecycleState(
          WidgetsBinding.instance.lifecycleState,
        ),
      );
      if (!mounted) {
        await controller.dispose();
        return;
      }
    } catch (e, stackTrace) {
      Log.error(
        'Clip preview player failed to load',
        name: 'VideoClipPreview',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      runDetached(
        controller.dispose(),
        'dispose failed clip preview player',
        logName: 'VideoClipPreview',
        category: LogCategory.video,
      );
      return;
    }

    // Rebuild once video dimensions become available.
    _controller = controller;
    _stateSubscription = controller.stateStream.listen((state) {
      if (mounted && state.videoWidth > 0 && !_hasDimensions) {
        _hasDimensions = true;
        setState(() {});
      }
    });

    setState(() {});
  }

  @override
  void dispose() {
    final stateSubscriptionCancellation = _stateSubscription?.cancel();
    if (stateSubscriptionCancellation != null) {
      runDetached(
        stateSubscriptionCancellation,
        'cancel clip preview state subscription',
        logName: 'VideoClipPreview',
        category: LogCategory.video,
      );
      _stateSubscription = null;
    }
    final controllerDisposal = _controller?.dispose();
    if (controllerDisposal != null) {
      runDetached(
        controllerDisposal,
        'dispose clip preview player',
        logName: 'VideoClipPreview',
        category: LogCategory.video,
      );
      _controller = null;
    }
    super.dispose();
  }

  /// Saves the clip with [VideoClipPreview.onSaveToGallery], then closes.
  Future<void> _saveToGallery() async {
    final save = widget.onSaveToGallery;
    if (save == null || _isSaving) return;

    setState(() => _isSaving = true);
    try {
      await save();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: context.l10n.videoMetadataClosePreviewSemanticLabel,
      button: true,
      onTap: context.pop,
      child: GestureDetector(
        excludeFromSemantics: true,
        onTap: context.pop,
        behavior: .translucent,
        child: ColoredBox(
          color: VineTheme.scrim65,
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const .all(36),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 48,
                  children: [
                    // Video preview. Named like its grid card, since the
                    // still, the spinner and the video surface below it say
                    // nothing to a screen reader, or only "image".
                    Flexible(
                      child: Semantics(
                        container: true,
                        label: widget.clip.semanticLabel(context.l10n),
                        child: AspectRatio(
                          aspectRatio: widget.clip.targetAspectRatio.value,
                          child: ClipRRect(
                            borderRadius: .circular(16),
                            child: _ClipHero(
                              clip: widget.clip,
                              child: _ClipMedia(
                                clip: widget.clip,
                                controller: _controller,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    if (widget.clip.libraryTitle case final title?)
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: VineTheme.titleMediumFont(
                          color: context.vineColors.onSurface,
                        ),
                      ),

                    if (widget.onRecordReaction != null)
                      DivineButton(
                        label: context.l10n.libraryRecordReaction,
                        leadingIcon: .camera,
                        expanded: true,
                        onPressed: _isSaving ? null : widget.onRecordReaction,
                      ),

                    // Action buttons row
                    _ActionButtonsRow(
                      isSaving: _isSaving,
                      onSave: widget.onSaveToGallery == null
                          ? null
                          : _saveToGallery,
                      onDelete: widget.onDelete,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Keeps the grid → preview [Hero] mounted for the preview's whole lifetime.
///
/// The hero used to sit inside [DivineVideoPlayer]'s placeholder, which is
/// dropped from the tree once the first video frame renders — so by the time
/// the user closed the preview there was no hero left to fly back from. The
/// shuttle renders the still thumbnail in both directions, which also keeps
/// the native video surface out of the hero overlay.
class _ClipHero extends StatelessWidget {
  const _ClipHero({required this.clip, required this.child});

  final DivineVideoClip clip;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final thumbnailPath = clip.thumbnailPath;
    if (thumbnailPath == null) return child;

    final cacheHeight = _stillCacheHeight(context);
    return Hero(
      tag: videoClipPreviewHeroTag(clip.id),
      // `excludeFromSemantics` covers the decoded still but not the fallback:
      // `Image` returns its `errorBuilder` before applying the flag, and the
      // fallback icon is an SVG that announces itself as an image. Nothing in
      // a flight is worth announcing, so the whole shuttle is excluded.
      flightShuttleBuilder: (_, _, _, _, _) => ExcludeSemantics(
        child: CaptureLookFiltered(
          look: clip.captureLook,
          child: ClipThumbnailImage(
            path: thumbnailPath,
            fit: BoxFit.cover,
            cacheHeight: cacheHeight,
            excludeFromSemantics: true,
            placeholder: VideoClipThumbnailPlaceholder(seed: clip.id),
          ),
        ),
      ),
      child: child,
    );
  }
}

/// Decode bound (physical pixels) for every still the preview renders.
///
/// A stop-motion clip's thumbnail is a full-resolution camera frame; decoded
/// unbounded it costs tens of MB and evicts the rest of the image cache. The
/// shuttle, the video placeholder and [StopMotionPlayer] all share this bound
/// so they resolve to one cache entry instead of three.
int _stillCacheHeight(BuildContext context) =>
    (MediaQuery.sizeOf(context).height * MediaQuery.devicePixelRatioOf(context))
        .round();

/// The clip itself: stop-motion stills, or the video surface with a thumbnail
/// placeholder bridging the decode gap.
class _ClipMedia extends StatelessWidget {
  const _ClipMedia({required this.clip, required this.controller});

  final DivineVideoClip clip;

  /// `null` until the player has been created and initialized.
  final DivineVideoPlayerController? controller;

  @override
  Widget build(BuildContext context) {
    final cacheHeight = _stillCacheHeight(context);
    // The file is the raw camera picture; the take shows with its look.
    if (clip.stopMotionFrames case final frames?) {
      return CaptureLookFiltered(
        look: clip.captureLook,
        child: StopMotionPlayer(frames: frames, cacheHeight: cacheHeight),
      );
    }

    final player = DivineVideoPlayer(
      controller: controller,
      placeholder: Stack(
        fit: .expand,
        children: [
          if (clip.thumbnailPath case final thumbnailPath?)
            ClipThumbnailImage(
              path: thumbnailPath,
              fit: BoxFit.cover,
              cacheHeight: cacheHeight,
            ),
          const Center(
            child: DivineCircularProgressIndicator(color: VineTheme.vineGreen),
          ),
        ],
      ),
    );

    final vw = controller?.state.videoWidth ?? 0;
    final vh = controller?.state.videoHeight ?? 0;
    // The look goes over the player once: its placeholder is inside it.
    final Widget surface = ExcludeSemantics(
      child: CaptureLookFiltered(
        look: clip.captureLook,
        child: vw == 0 || vh == 0
            ? player
            : FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: vw.toDouble(),
                  height: vh.toDouble(),
                  child: player,
                ),
              ),
      ),
    );
    final activeController = controller;
    if (activeController == null) return surface;
    return ManualPlaybackGate(controller: activeController, child: surface);
  }
}

/// Row of action buttons displayed below the video preview.
///
/// Contains a save-to-gallery button and an optional delete button.
/// Absorbs taps to prevent dismissing the preview overlay.
class _ActionButtonsRow extends StatelessWidget {
  const _ActionButtonsRow({
    required this.isSaving,
    this.onSave,
    this.onDelete,
  });

  static const double _buttonPadding = 12;

  /// Whether a save operation is currently in progress.
  final bool isSaving;

  /// Called when the save button is tapped. If null, save button is hidden.
  final VoidCallback? onSave;

  /// Called when the delete button is tapped. If null, delete button is hidden.
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: .transparency,
      child: Row(
        mainAxisSize: .min,
        mainAxisAlignment: .center,
        spacing: 32,
        children: [
          if (onSave != null)
            // Save to gallery button
            Semantics(
              button: true,
              // Disabled while the save runs, so a screen reader does not
              // offer a button that does nothing until the preview closes.
              enabled: !isSaving,
              label: context.l10n.videoClipSaveTo(
                GallerySaveService.destinationName,
              ),
              onTap: isSaving ? null : onSave,
              // The icon and the spinner only repeat the label and the state.
              excludeSemantics: true,
              child: GestureDetector(
                onTap: isSaving ? null : onSave,
                child: Container(
                  padding: const EdgeInsets.all(_buttonPadding),
                  decoration: ShapeDecoration(
                    color: VineTheme.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  // Checking and signing a clip can take a few seconds.
                  child: isSaving
                      ? const SizedBox.square(
                          dimension: 24,
                          child: Padding(
                            padding: EdgeInsets.all(2),
                            child: DivineCircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: VineTheme.onPrimary,
                            ),
                          ),
                        )
                      : const DivineIcon(
                          icon: DivineIconName.downloadSimple,
                          color: VineTheme.onPrimary,
                        ),
                ),
              ),
            ),
          if (onDelete != null)
            // Delete button
            Semantics(
              button: true,
              label: context.l10n.videoClipDelete,
              onTap: onDelete,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: onDelete,
                child: Container(
                  padding: const EdgeInsets.all(_buttonPadding),
                  decoration: ShapeDecoration(
                    color: VineTheme.error,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: const DivineIcon(
                    icon: DivineIconName.trash,
                    color: VineTheme.whiteText,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
