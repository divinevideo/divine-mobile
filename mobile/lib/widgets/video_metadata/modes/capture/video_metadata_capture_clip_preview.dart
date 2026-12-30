import 'dart:async';
import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_series_parts/video_series_parts_cubit.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/screens/video_metadata/video_metadata_cover_screen.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_arrival.dart';
import 'package:openvine/widgets/video_editor/video_editor_processing_overlay.dart';
import 'package:openvine/widgets/video_metadata/modes/capture/video_metadata_capture_preview_thumbnail.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_series_episode_strip.dart';
import 'package:unified_logger/unified_logger.dart';

/// Video clip preview widget with thumbnail and play button.
///
/// Displays a thumbnail of the recorded video and allows opening
/// the full-screen preview when tapped. Shows processing overlay
/// while the video is being rendered.
class VideoMetadataCaptureClipPreview extends ConsumerWidget {
  /// Creates a video metadata clip preview.
  const VideoMetadataCaptureClipPreview({this.maxSize, super.key});

  /// The size to fit the preview into, as in the preview pane of a wide
  /// window. Without it the preview is [defaultHeight] tall.
  final Size? maxSize;

  /// The height of the preview above the form.
  static const double defaultHeight = 200;

  /// How long a new cover takes to fade in over the one it replaces.
  static const coverFadeDuration = Duration(milliseconds: 140);

  /// Opens the cover selection screen, for the open [part] of a 60s
  /// recording if there is one.
  Future<void> _openCoverEditor(
    BuildContext context,
    WidgetRef ref,
    DivineVideoClip clip,
    _OpenPart? part,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final laterPartIndex = part != null && part.index > 0 ? part.index : null;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 300);
    // Read now: a rotation can unmount this preview under the cover screen.
    final notifier = ref.read(videoEditorProvider.notifier);
    await Navigator.push(
      context,
      PageRouteBuilder<void>(
        settings: const RouteSettings(name: 'video_metadata_cover'),
        transitionDuration: duration,
        reverseTransitionDuration: duration,
        pageBuilder: (_, _, _) => VideoMetadataCoverScreen(
          clip: laterPartIndex == null
              ? clip
              : clip.copyWith(thumbnailTimestamp: part!.coverTimestamp),
          window: part?.window,
          onCoverSelected: laterPartIndex == null
              ? null
              : (timestamp) =>
                    notifier.updateSeriesPartCover(laterPartIndex, timestamp),
        ),
        transitionsBuilder: (_, animation, _, child) {
          if (reduceMotion) return child;
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Get the first (and only) clip from manager
    final clips = ref.watch(clipManagerProvider).clips;
    if (clips.isEmpty) return const SizedBox.shrink();
    // Watch processing state and rendered clip
    final state = ref.watch(
      videoEditorProvider.select(
        (s) => (
          isProcessing: s.isProcessing,
          renderFailed: s.renderFailed,
          finalRenderedClip: s.finalRenderedClip,
        ),
      ),
    );
    final clip = state.finalRenderedClip ?? clips.first;
    final isReady = state.finalRenderedClip != null;
    final parts = _seriesParts(ref);
    final part = _openPart(context, parts);
    final renderedPath = state.finalRenderedClip?.video?.file?.path;

    final aspectRatio = clip.targetAspectRatio.value;
    final maxSize = this.maxSize;

    return Center(
      child: SizedBox(
        height: maxSize == null
            ? defaultHeight
            : math.min(maxSize.height, maxSize.width / aspectRatio),
        // Rounds the thumbnail from outside the Hero: a clip inside the Hero
        // child rides into the flight shuttle and fights the shape the
        // preview's flightShuttleBuilder is morphing towards.
        child: EditorMetadataCoverTarget(
          child: ClipRRect(
            borderRadius: .circular(
              VideoEditorConstants.clipPreviewCornerRadius,
            ),
            // Hero animation to preview screen
            child: Hero(
              tag: VideoEditorConstants.heroMetaPreviewId,
              // Use linear flight path instead of curved arc
              createRectTween: (begin, end) =>
                  RectTween(begin: begin, end: end),
              child: AspectRatio(
                aspectRatio: aspectRatio,
                child: Semantics(
                  button: true,
                  enabled: isReady,
                  label: context.l10n.videoMetadataOpenPreviewSemanticLabel,
                  child: GestureDetector(
                    onTap: isReady
                        ? () => _openCoverEditor(
                            context,
                            ref,
                            state.finalRenderedClip!,
                            part,
                          )
                        : null,
                    child: Stack(
                      children: [
                        if (renderedPath != null && parts.length > 1)
                          _LaterPartCoversPreloader(
                            videoPath: renderedPath,
                            parts: parts.first.index == 0
                                ? parts.sublist(1)
                                : parts,
                          ),
                        // Video thumbnail or placeholder
                        ExcludeSemantics(
                          child: AnimatedSwitcher(
                            layoutBuilder: (currentChild, previousChildren) =>
                                Stack(
                                  fit: .expand,
                                  alignment: .center,
                                  children: [
                                    ...previousChildren,
                                    ?currentChild,
                                  ],
                                ),
                            // The new cover fades in over the old one, which
                            // stays opaque until it is gone: fading both would
                            // show the dark background through them halfway.
                            transitionBuilder: (child, animation) =>
                                _FadeInOver(animation: animation, child: child),
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : coverFadeDuration,
                            child: part != null && part.index > 0
                                // A later part's cover is a frame of the
                                // render, so there is none until it is done.
                                ? isReady
                                      ? _LaterPartCover(
                                          key: ValueKey(part.index),
                                          part: part,
                                          clip: clip,
                                        )
                                      : const _PreviewPlaceholder()
                                : clip.thumbnailPath != null
                                ? // Video thumbnail image
                                  VideoMetadataCapturePreviewThumbnail(
                                    clip: clip,
                                  )
                                : const _PreviewPlaceholder(),
                          ),
                        ),
                        // Processing overlay with edit-cover icon
                        VideoEditorProcessingOverlay(
                          clip: clip,
                          isProcessing:
                              state.finalRenderedClip == null ||
                              state.isProcessing,
                          hasFailed: state.renderFailed,
                          onRetry: () => ref
                              .read(videoEditorProvider.notifier)
                              .startRenderVideo(),
                          inactivePlaceholder: Center(
                            child: DivineIconButton(
                              icon: .pencilSimpleLine,
                              type: .ghostOverMedia,
                              size: .small,
                              semanticLabel:
                                  context.l10n.videoMetadataEditCoverTitle,
                              onPressed: () => _openCoverEditor(
                                context,
                                ref,
                                state.finalRenderedClip!,
                                part,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fades a cover in over the one it replaces and keeps an outgoing cover
/// opaque until the switch removes it.
class _FadeInOver extends AnimatedWidget {
  const _FadeInOver({required Animation<double> animation, required this.child})
    : super(listenable: animation);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final animation = listenable as Animation<double>;
    // An outgoing cover's animation runs in reverse.
    final isLeaving = animation.status == AnimationStatus.reverse;
    return Opacity(opacity: isLeaving ? 1 : animation.value, child: child);
  }
}

/// Stands in for a cover there is no frame for yet.
class _PreviewPlaceholder extends StatelessWidget {
  const _PreviewPlaceholder();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.vineColors.onSurfaceMuted,
      child: const DivineIcon(
        icon: .playCircle,
        size: 64,
        color: VineTheme.whiteText,
      ),
    );
  }
}

/// The part of a 60s recording the metadata screen has open, and the frame
/// it shows as its cover.
class _OpenPart {
  const _OpenPart({
    required this.index,
    required this.window,
    required this.coverTimestamp,
  });

  final int index;
  final VideoSeriesPartWindow window;
  final Duration coverTimestamp;
}

/// Every part when the rendered video posts as a series, with the frame
/// each shows as its cover; empty when it posts as a single video.
List<_OpenPart> _seriesParts(WidgetRef ref) {
  final plan = videoSeriesPartPlanOf(ref);
  if (plan.count < 2) return const [];
  final firstCover = ref.watch(
    videoEditorProvider.select((state) => state.thumbnailTimestamp),
  );
  final details = ref.watch(
    videoEditorProvider.select((state) => state.seriesParts),
  );
  return [
    for (final (index, window) in plan.indexed)
      _OpenPart(
        index: index,
        window: window,
        coverTimestamp: window.clamp(
          (index == 0 ? firstCover : details[index]?.coverTimestamp) ??
              window.defaultCoverTimestamp,
        ),
      ),
  ];
}

/// The open one of [parts], or null when the video posts as a single one.
_OpenPart? _openPart(BuildContext context, List<_OpenPart> parts) {
  if (parts.isEmpty) return null;
  final activeIndex = context.select(
    (VideoSeriesPartsCubit cubit) => cubit.state.activeIndex,
  );
  final offset = activeIndex - parts.first.index;
  return parts[offset >= 0 && offset < parts.length ? offset : 0];
}

/// Reads the cover of every part in [parts] from the render at [videoPath]
/// as soon as it is there, and decodes each, so opening a part shows its
/// cover at once instead of loading it.
class _LaterPartCoversPreloader extends StatefulWidget {
  const _LaterPartCoversPreloader({
    required this.videoPath,
    required this.parts,
  });

  final String videoPath;
  final List<_OpenPart> parts;

  @override
  State<_LaterPartCoversPreloader> createState() =>
      _LaterPartCoversPreloaderState();
}

class _LaterPartCoversPreloaderState extends State<_LaterPartCoversPreloader> {
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _LaterPartCoversPreloader oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A cover already shown or being read is not read again.
    _load();
  }

  void _load() {
    final cubit = context.read<VideoSeriesPartsCubit>();
    for (final part in widget.parts) {
      runDetached(
        cubit.loadCover(
          index: part.index,
          videoPath: widget.videoPath,
          timestamp: part.coverTimestamp,
        ),
        'read the cover of a series part',
        logName: 'VideoMetadataCaptureClipPreview',
        category: LogCategory.video,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<VideoSeriesPartsCubit, VideoSeriesPartsState>(
      listenWhen: (previous, current) => previous.covers != current.covers,
      listener: (context, state) {
        for (final cover in state.covers.values) {
          if (cover.bytes case final bytes?) {
            // The same bytes the cover shows, so its image is decoded already.
            runDetached(
              precacheImage(MemoryImage(bytes), context),
              'decode the cover of a series part',
              logName: 'VideoMetadataCaptureClipPreview',
              category: LogCategory.video,
            );
          }
        }
      },
      child: const SizedBox.shrink(),
    );
  }
}

/// The cover of a part after the first, read from the rendered video.
class _LaterPartCover extends StatefulWidget {
  const _LaterPartCover({required this.part, required this.clip, super.key});

  final _OpenPart part;
  final DivineVideoClip clip;

  @override
  State<_LaterPartCover> createState() => _LaterPartCoverState();
}

class _LaterPartCoverState extends State<_LaterPartCover> {
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _LaterPartCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.part.coverTimestamp != widget.part.coverTimestamp ||
        oldWidget.clip.video?.file?.path != widget.clip.video?.file?.path) {
      _load();
    }
  }

  void _load() {
    final videoPath = widget.clip.video?.file?.path;
    if (videoPath == null) return;
    unawaited(
      context.read<VideoSeriesPartsCubit>().loadCover(
        index: widget.part.index,
        videoPath: videoPath,
        timestamp: widget.part.coverTimestamp,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bytes = context.select(
      (VideoSeriesPartsCubit cubit) =>
          cubit.state.covers[widget.part.index]?.bytes,
    );
    if (bytes == null) {
      return ColoredBox(color: context.vineColors.onSurfaceMuted);
    }
    return Image.memory(bytes, fit: .cover, gaplessPlayback: true);
  }
}
