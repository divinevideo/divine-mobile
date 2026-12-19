// ABOUTME: Lays a feed's videos out on the desktop stage: inset from its
// ABOUTME: edges, rounded and shadowed, over a blurred backdrop of the poster

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/widgets/video_feed_item/blurred_video_backdrop.dart';
import 'package:openvine/widgets/video_feed_item/feed_reactions_overlay.dart';
import 'package:openvine/widgets/video_feed_item/feed_stage_progress_bar.dart';
import 'package:openvine/widgets/video_feed_item/video_feed_item.dart'
    show VideoOverlayActions, VideoOverlayScrims;
import 'package:openvine/widgets/video_feed_item/video_sticker_tap_areas.dart';

/// How a feed draws its videos on the desktop stage.
///
/// The video sits in a frame inset from the stage's edges, clear of the bar
/// over the stage's top, with its actions in a column beside it instead of
/// over it.
@immutable
class FeedStageStyle {
  const FeedStageStyle({
    this.videoInsets = const EdgeInsets.fromLTRB(156, 92, 156, 24),
    this.cornerRadius = 16,
    this.actionGutter = 68,
    this.reactionTop = 49,
  });

  /// The space kept between the stage's edges and the box the video is fit
  /// into.
  ///
  /// At each side that is [actionGutter], for the video's column of actions,
  /// and past the column 88 px for the stage's previous and next buttons:
  /// 32 px from the stage's edge, 40 px wide, 16 px clear of the column. A
  /// video of any shape then keeps its actions beside it and clear of those
  /// buttons. Kept on the leading side too, so the video stays centered.
  final EdgeInsets videoInsets;

  /// The radius of the video frame's corners.
  final double cornerRadius;

  /// The width beside the video's box for its column of actions: the column
  /// and the gap between it and the frame. Part of [videoInsets].
  final double actionGutter;

  /// How far below the top of the video's frame its top comment starts in
  /// Reactions mode.
  final double reactionTop;

  /// Where a video sits in the box it is fit into: centered. The fullscreen
  /// feed raises it to clear its caption, which the stage has beside it.
  Alignment get letterboxAlignment => Alignment.center;

  /// The frame a video of [aspectRatio] takes on a stage of [stage]: the
  /// whole box inside [videoInsets] when its dimensions are unknown.
  Rect videoFrameIn(Size stage, {required double? aspectRatio}) {
    final box = videoInsets.deflateRect(Offset.zero & stage);
    if (aspectRatio == null || aspectRatio <= 0 || box.isEmpty) return box;
    return videoFrameRect(
      aspectRatio,
      box.size,
      shouldPortraitExpand: false,
      letterboxAlignment: letterboxAlignment,
    ).shift(box.topLeft);
  }

  /// The layer that holds the caption and actions of a video of
  /// [aspectRatio] on a stage of [stage]: its frame, [actionGutter] wider at
  /// each side, and as tall as the box the video is fit into, so the column
  /// of actions keeps its room beside a video shorter than it.
  Rect actionsLayerIn(Size stage, {required double? aspectRatio}) {
    final box = videoInsets.deflateRect(Offset.zero & stage);
    final frame = videoFrameIn(stage, aspectRatio: aspectRatio);
    return Rect.fromLTRB(
      frame.left - actionGutter,
      box.top,
      frame.right + actionGutter,
      box.bottom,
    );
  }

  /// Where a video's top comment stands on a stage of [stage], as
  /// [FeedReactionsOverlay.contentInsets]: over the top of the video's
  /// frame, wherever the stage's shape puts it. Null when the stage leaves
  /// the video no frame.
  EdgeInsets? reactionInsetsIn(Size stage, {required double? aspectRatio}) {
    if (!stage.isFinite) return null;
    final frame = videoFrameIn(stage, aspectRatio: aspectRatio);
    if (frame.isEmpty) return null;
    return EdgeInsets.fromLTRB(
      frame.left + FeedReactionsOverlayLayout.sidePadding,
      frame.top + reactionTop,
      stage.width - frame.right + FeedReactionsOverlayLayout.sidePadding,
      stage.height - frame.bottom,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FeedStageStyle &&
      other.videoInsets == videoInsets &&
      other.cornerRadius == cornerRadius &&
      other.actionGutter == actionGutter &&
      other.reactionTop == reactionTop;

  @override
  int get hashCode =>
      Object.hash(videoInsets, cornerRadius, actionGutter, reactionTop);
}

/// A video's top comment on the desktop stage, in Reactions mode.
///
/// Fills the stage: its scrim darkens the whole stage, around the video as
/// well as over it, so it has no edge beside or above the video in a window
/// of any shape. The comment stands over the top of the video's frame.
class FeedStageReactions extends StatelessWidget {
  const FeedStageReactions({
    required this.style,
    required this.video,
    super.key,
  });

  final FeedStageStyle style;
  final VideoEvent video;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => FeedReactionsOverlay(
        video: video,
        contentInsets: style.reactionInsetsIn(
          constraints.biggest,
          aspectRatio: backdropAspectRatio(video.width, video.height),
        ),
      ),
    );
  }
}

/// Lays a video's caption and actions out on the desktop stage, against the
/// video's frame wherever the stage's shape puts it.
///
/// [builder] is given the frame's insets within the layer it fills, as
/// [VideoOverlayActions.videoInsets].
class FeedStageActions extends StatelessWidget {
  const FeedStageActions({
    required this.style,
    required this.video,
    required this.builder,
    super.key,
  });

  final FeedStageStyle style;
  final VideoEvent video;
  final Widget Function(BuildContext context, EdgeInsets videoInsets) builder;

  @override
  Widget build(BuildContext context) {
    final aspectRatio = backdropAspectRatio(video.width, video.height);
    return LayoutBuilder(
      builder: (context, constraints) {
        final stage = constraints.biggest;
        if (!stage.isFinite) return const SizedBox.shrink();
        final frame = style.videoFrameIn(stage, aspectRatio: aspectRatio);
        if (frame.isEmpty) return const SizedBox.shrink();
        final layer = style.actionsLayerIn(stage, aspectRatio: aspectRatio);
        return Stack(
          children: [
            Positioned.fromRect(
              rect: layer,
              child: builder(
                context,
                EdgeInsets.fromLTRB(
                  frame.left - layer.left,
                  frame.top - layer.top,
                  layer.right - frame.right,
                  layer.bottom - frame.bottom,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Fits a loading or error overlay to the same frame as the video.
/// The overlay owns the decision to show any preview, including the backdrop.
class FeedStageOverlay extends StatelessWidget {
  const FeedStageOverlay({
    required this.style,
    required this.video,
    required this.suppressPreviewMedia,
    required this.child,
    super.key,
  });

  final FeedStageStyle style;
  final VideoEvent video;
  final bool suppressPreviewMedia;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      if (!suppressPreviewMedia) FeedStageBackdrop(video: video),
      FeedStageVideoFrame(
        style: style,
        aspectRatio: backdropAspectRatio(video.width, video.height),
        child: child,
      ),
    ],
  );
}

/// The stage behind a video: its poster, blurred, over the whole page.
///
/// The feed's own backdrop fills only the bars beside a video that reaches
/// the page's top and bottom; on the stage the video is inset on every side.
class FeedStageBackdrop extends StatelessWidget {
  const FeedStageBackdrop({required this.video, super.key});

  /// How much of the blurred poster shows over the stage's own color.
  static const double opacity = 0.45;

  final VideoEvent video;

  @override
  Widget build(BuildContext context) {
    final thumbnailUrl = video.thumbnailUrl;
    final blurhash = video.blurhash;
    final hasSource =
        (thumbnailUrl != null && thumbnailUrl.isNotEmpty) ||
        (blurhash != null && blurhash.isNotEmpty);
    if (!hasSource) return const SizedBox.shrink();
    // No aspect ratio: the backdrop then fills the page instead of two bars.
    // Dimmed, so the stage stays dark around the video and its chrome reads
    // over any poster.
    return Positioned.fill(
      child: Opacity(
        opacity: opacity,
        child: BlurredVideoBackdrop(url: thumbnailUrl, blurhash: blurhash),
      ),
    );
  }
}

/// Insets [child], a layer that fits a video of [aspectRatio] into its box,
/// to the stage's video frame, and rounds and shadows that frame.
///
/// With [showScrim] the frame also darkens towards its bottom edge, under
/// the caption the overlay draws there. [progressBar] lies along that edge.
class FeedStageVideoFrame extends StatelessWidget {
  const FeedStageVideoFrame({
    required this.style,
    required this.aspectRatio,
    required this.child,
    this.showScrim = false,
    this.progressBar,
    super.key,
  });

  final FeedStageStyle style;

  /// The video's width / height, or null when its dimensions are unknown:
  /// [child] is then inset only.
  final double? aspectRatio;

  final bool showScrim;

  /// Drawn [FeedStageProgressBar.height] tall along the frame's bottom edge,
  /// inside its rounded corners.
  final Widget? progressBar;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final aspectRatio = this.aspectRatio;
    final progressBar = this.progressBar;
    return Padding(
      padding: style.videoInsets,
      child: aspectRatio == null || aspectRatio <= 0
          ? child
          : LayoutBuilder(
              builder: (context, constraints) {
                final size = constraints.biggest;
                if (!size.isFinite || size.isEmpty) return child;
                final frame = videoFrameRect(
                  aspectRatio,
                  size,
                  shouldPortraitExpand: false,
                  letterboxAlignment: style.letterboxAlignment,
                );
                final radius = BorderRadius.circular(style.cornerRadius);
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned.fromRect(
                      rect: frame,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: radius,
                            boxShadow: [
                              BoxShadow(
                                color: VineTheme.scrim50.withValues(alpha: 0.4),
                                offset: const Offset(0, 16),
                                blurRadius: 48,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    ClipRRect(
                      clipper: _FrameClipper(frame: frame, radius: radius),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          child,
                          if (showScrim) _FrameScrim(frame: frame),
                          if (progressBar != null)
                            Positioned.fromRect(
                              rect: Rect.fromLTWH(
                                frame.left,
                                frame.bottom - FeedStageProgressBar.height,
                                frame.width,
                                FeedStageProgressBar.height,
                              ),
                              child: progressBar,
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}

/// Darkens the bottom of the video frame, as the feed's own scrim does where
/// the video fills the screen.
class _FrameScrim extends StatelessWidget {
  const _FrameScrim({required this.frame});

  final Rect frame;

  @override
  Widget build(BuildContext context) {
    final height = frame.height * VideoOverlayScrims.bottomHeightFactor;
    return Positioned.fromRect(
      rect: Rect.fromLTWH(
        frame.left,
        frame.bottom - height,
        frame.width,
        height,
      ),
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                VideoOverlayScrims.color.withValues(alpha: 0),
                VideoOverlayScrims.color.withValues(
                  alpha: VideoOverlayScrims.bottomOpacity,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FrameClipper extends CustomClipper<RRect> {
  const _FrameClipper({required this.frame, required this.radius});

  final Rect frame;
  final BorderRadius radius;

  @override
  RRect getClip(Size size) => radius.toRRect(frame);

  @override
  bool shouldReclip(_FrameClipper oldClipper) =>
      frame != oldClipper.frame || radius != oldClipper.radius;
}
