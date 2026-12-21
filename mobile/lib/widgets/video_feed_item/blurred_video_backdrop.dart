import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:openvine/widgets/blurhash_display.dart';
import 'package:openvine/widgets/video_clip/clip_thumbnail_image.dart';
import 'package:openvine/widgets/video_feed_item/baked_poster_image.dart';
import 'package:openvine/widgets/vine_cached_image.dart';

/// Diffused colour cloud derived from a video's own first frame,
/// stretched to cover the entire fullscreen area. Painted behind the
/// video in `_PooledFullscreenItemContent` so contain-fit videos
/// (1 × 1 / landscape) sit on it instead of a flat dark surface —
/// matches the Instagram / TikTok "blurred poster" look.
///
/// When the video carries a [blurhash], the backdrop renders the decoded
/// 32 × 32 blurhash bilinearly stretched — visually equivalent to a heavy
/// gaussian blur of the poster at zero per-frame raster cost. The
/// poster fallback bakes the cover crop, a [BakedPosterImage.blurSigma] blur
/// and 50% opacity into a small bitmap on decode; bars of exactly the same
/// size share one image-cache entry. On web the poster is dimmed but not
/// baked (see [useRuntimeBlur]).
///
/// When [videoAspectRatio] is known, the backdrop paints only the visible
/// letterbox bars. Each bar has its own repaint boundary to isolate its
/// painting from the video texture. With unknown dimensions it fills the box.
class BlurredVideoBackdrop extends StatelessWidget {
  /// Creates a blurred backdrop for a video poster.
  ///
  /// [blurhash] is preferred when non-empty. [url] is the HTTPS poster
  /// thumbnail used for the poster fallback, [filePath] the local
  /// poster of a clip that has not been published yet (the pre-publish
  /// preview). When none is available, or the image fails to load, the
  /// widget renders as empty ([SizedBox.shrink]) and lets the parent
  /// background show through.
  const BlurredVideoBackdrop({
    super.key,
    this.url,
    this.filePath,
    this.blurhash,
    this.videoAspectRatio,
    this.videoAlignment = Alignment.center,
    this.useRuntimeBlur = !kIsWeb,
  });

  /// Largest width or height of the decoded poster and of its baked bitmap.
  /// The heavy blur removes the detail a larger bitmap would carry, so this
  /// saves decode time and image memory. The dimmed web fallback decodes at
  /// this size too.
  static const int maxBlurredPosterDecodePx = 96;

  /// Opacity of the dimmed, unbaked web poster.
  static const double webPosterOpacity = 0.25;

  final String? url;

  /// Absolute path of a local poster file, used when no [url] is available.
  final String? filePath;

  final String? blurhash;

  /// Intrinsic aspect ratio (width / height) of the video sitting on this
  /// backdrop. Drives the letterbox bar geometry. When null the backdrop
  /// paints fullscreen — the safe fallback when dimensions are unknown.
  final double? videoAspectRatio;

  /// Where the contained video sits in the box, which decides where its
  /// letterbox bars are. Pass the player's alignment, so the bars line up
  /// with the video.
  final Alignment videoAlignment;

  /// Whether to bake a blurred poster when there is no [blurhash].
  ///
  /// Defaults to `false` on web: a poster there can be a browser HTML image
  /// with no pixels to bake, and compiling the blur shader stalls WebGL. The
  /// poster is then dimmed but not blurred.
  final bool useRuntimeBlur;

  @override
  Widget build(BuildContext context) {
    final aspectRatio = videoAspectRatio;
    if (aspectRatio == null) {
      return _BackdropContent(
        url: url,
        filePath: filePath,
        blurhash: blurhash,
        isolatePosterPaint: true,
        useRuntimeBlur: useRuntimeBlur,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final bands = letterboxBands(
          letterboxVideoRect(aspectRatio, size, alignment: videoAlignment),
          size,
        );
        return Stack(
          children: [
            for (final band in bands)
              Positioned.fromRect(
                rect: band,
                child: RepaintBoundary(
                  child: _BackdropContent(
                    url: url,
                    filePath: filePath,
                    blurhash: blurhash,
                    useRuntimeBlur: useRuntimeBlur,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The blurred fill itself, without any letterbox clip. Prefers the cheap
/// stretched-blurhash path and falls back to the poster, blurred at decode
/// when [useRuntimeBlur] is on.
class _BackdropContent extends StatelessWidget {
  const _BackdropContent({
    required this.useRuntimeBlur,
    this.url,
    this.filePath,
    this.blurhash,
    this.isolatePosterPaint = false,
  });

  final String? url;
  final String? filePath;
  final String? blurhash;
  final bool isolatePosterPaint;
  final bool useRuntimeBlur;

  @override
  Widget build(BuildContext context) {
    final hash = blurhash;
    if (hash != null && hash.isNotEmpty) {
      // Paint-level 50% alpha — no Opacity saveLayer, no blur pass.
      return BlurhashDisplay(blurhash: hash, opacity: 0.5);
    }
    final posterUrl = url;
    final posterPath = filePath;
    final hasUrl = posterUrl != null && posterUrl.isNotEmpty;
    if (!hasUrl && (posterPath == null || posterPath.isEmpty)) {
      return const SizedBox.shrink();
    }
    final content = LayoutBuilder(
      builder: (context, constraints) {
        final dpr = MediaQuery.devicePixelRatioOf(context);
        const cap = BlurredVideoBackdrop.maxBlurredPosterDecodePx;
        final layout = Size(
          constraints.hasBoundedWidth ? constraints.maxWidth : cap / dpr,
          constraints.hasBoundedHeight ? constraints.maxHeight : cap / dpr,
        );
        if (layout.isEmpty) return const SizedBox.shrink();
        Widget posterFor(Size paintSize) {
          final width = (paintSize.width * dpr).ceil().clamp(1, cap);
          final height = (paintSize.height * dpr).ceil().clamp(1, cap);
          ImageProvider<Object> bake(ImageProvider<Object> source) =>
              BakedPosterImage(source, paintSize, width, height);

          final Widget poster;
          if (hasUrl) {
            poster = VineCachedImage(
              imageUrl: posterUrl,
              memCacheWidth: width,
              memCacheHeight: height,
              resizePolicy: ResizeImagePolicy.fit,
              retainOnResize: useRuntimeBlur,
              imageProviderBuilder: useRuntimeBlur ? bake : null,
              fit: useRuntimeBlur ? BoxFit.fill : BoxFit.cover,
              errorWidget: (_, _, _) => const SizedBox.shrink(),
            );
          } else if (useRuntimeBlur) {
            poster = Image(
              image: bake(
                ResizeImage(
                  FileImage(File(posterPath!)),
                  policy: ResizeImagePolicy.fit,
                  width: width,
                  height: height,
                ),
              ),
              fit: BoxFit.fill,
              gaplessPlayback: true,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            );
          } else {
            poster = ClipThumbnailImage(
              path: posterPath!,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              placeholder: const SizedBox.shrink(),
            );
          }
          // The web fallback can be an HTML platform view without readable pixels.
          return useRuntimeBlur
              ? poster
              : ClipRect(
                  child: Opacity(
                    opacity: BlurredVideoBackdrop.webPosterOpacity,
                    child: poster,
                  ),
                );
        }

        if (!useRuntimeBlur) return posterFor(layout);
        return _SettledPosterSize(
          // Never carry a previous clip's pixels into the next attachment.
          key: ValueKey((
            url: hasUrl ? posterUrl : null,
            path: hasUrl ? null : posterPath,
          )),
          size: layout,
          builder: posterFor,
        );
      },
    );
    return isolatePosterPaint ? RepaintBoundary(child: content) : content;
  }
}

/// Keeps the current crop during resize and bakes the exact size once it
/// settles. A newly emerging letterbox band also refreshes as it gains opacity.
class _SettledPosterSize extends StatefulWidget {
  const _SettledPosterSize({
    required super.key,
    required this.size,
    required this.builder,
  });

  final Size size;
  final Widget Function(Size) builder;

  @override
  State<_SettledPosterSize> createState() => _SettledPosterSizeState();
}

class _SettledPosterSizeState extends State<_SettledPosterSize> {
  late Size _size = widget.size;

  @override
  void didUpdateWidget(_SettledPosterSize oldWidget) {
    super.didUpdateWidget(oldWidget);
    final candidate = widget.size;
    if (candidate == oldWidget.size || candidate == _size) return;

    // A Hero can start at the clip's aspect ratio. Its first subpixel bar
    // blurs almost entirely into transparency. Refresh after each half-sigma
    // of growth until the centre is near its full opacity at three sigmas.
    // This bounds a growing band's intermediate bakes to six at any frame rate.
    const sigma = BakedPosterImage.blurSigma;
    final thickness = _size.shortestSide;
    if (thickness < 3 * sigma &&
        candidate.shortestSide - thickness >= sigma / 2) {
      _size = candidate;
      return;
    }

    final binding = WidgetsBinding.instance;
    binding.scheduleFrameCallback((_) {
      binding.addPostFrameCallback((_) {
        if (mounted && widget.size == candidate && _size != candidate) {
          setState(() => _size = candidate);
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) => widget.builder(_size);
}

/// The letterbox bars a blurred fill covers — the full gap between each box
/// edge and the contain-fit [video], so the blur runs from the screen edge
/// right up to the video with no dark band between. Only the sides where
/// [video] doesn't reach the [box] edge produce a bar. Top/bottom bars span the
/// full width (owning the corners); left/right bars span only the video's
/// height, so bars never overlap and never cover the video area. Each bar is
/// painted in its own `RepaintBoundary`, keeping it isolated from the video
/// texture's per-frame repaint. Exposed for testing the band tiling, which is
/// the seam-risk load-bearing logic.
@visibleForTesting
List<Rect> letterboxBands(Rect video, Size box) {
  final bands = <Rect>[];
  if (video.top > 0) {
    bands.add(Rect.fromLTWH(0, 0, box.width, video.top));
  }
  if (video.bottom < box.height) {
    bands.add(
      Rect.fromLTWH(0, video.bottom, box.width, box.height - video.bottom),
    );
  }
  if (video.left > 0) {
    bands.add(Rect.fromLTWH(0, video.top, video.left, video.height));
  }
  if (video.right < box.width) {
    bands.add(
      Rect.fromLTWH(
        video.right,
        video.top,
        box.width - video.right,
        video.height,
      ),
    );
  }
  return bands;
}

/// Where the fullscreen feed places a video it letterboxes above and below:
/// a square video, or any video that does not fill the viewport.
///
/// Moving the picture a quarter of the way from center toward the top leaves
/// more room below for subtitles and metadata. On shorter viewports the
/// header can overlap the picture. A video that fills the viewport is cropped
/// evenly.
const Alignment feedLetterboxAlignment = Alignment(0, -0.25);

/// Where the feed below it places a video it letterboxes, in place of
/// [feedLetterboxAlignment].
///
/// The desktop stage centers its videos: their details stand beside the
/// video there, not over its lower edge.
class FeedLetterboxAlignment extends InheritedWidget {
  const FeedLetterboxAlignment({
    required this.alignment,
    required super.child,
    super.key,
  });

  final Alignment alignment;

  /// The alignment for [context]'s feed: [feedLetterboxAlignment] unless a
  /// [FeedLetterboxAlignment] above it says otherwise.
  static Alignment of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<FeedLetterboxAlignment>()
          ?.alignment ??
      feedLetterboxAlignment;

  @override
  bool updateShouldNotify(FeedLetterboxAlignment oldWidget) =>
      alignment != oldWidget.alignment;
}

/// The rect a video of [aspectRatio] occupies when `BoxFit.contain`-fitted in
/// [box] at [alignment] — mirrors the player's `FittedBox(fit: contain)`.
/// Locates the letterbox bars the blurred fill covers, and the frame a grid
/// tile's picture flies to when it opens the video.
Rect letterboxVideoRect(
  double aspectRatio,
  Size box, {
  Alignment alignment = Alignment.center,
}) {
  final boxAspect = box.width / box.height;
  final double width;
  final double height;
  if (aspectRatio > boxAspect) {
    // Wider than the box → full width, letterbox top and bottom.
    width = box.width;
    height = box.width / aspectRatio;
  } else {
    // Taller/narrower than the box → full height, pillarbox left and right.
    height = box.height;
    width = box.height * aspectRatio;
  }
  return alignment.inscribe(Size(width, height), Offset.zero & box);
}

/// The intrinsic aspect ratio (width / height) that drives the backdrop's
/// letterbox geometry, or null when the video's dimensions are unknown — in
/// which case the backdrop paints fullscreen, the safe fallback.
double? backdropAspectRatio(int? width, int? height) {
  if (width == null || height == null || height <= 0) return null;
  return width / height;
}

/// Whether a video of [aspectRatio] fully covers (occludes) the feed viewport,
/// so the backdrop must not be mounted at all. Mirrors the cover branch of
/// `VideoItemWidget._resolveBoxFit`: with [shouldPortraitExpand] every
/// non-square
/// video is `BoxFit.cover`-fitted and hides the backdrop, while square (1:1)
/// and non-expanded videos stay contain-fit and keep their letterbox bars.
bool videoCoversFeedViewport({
  required double? aspectRatio,
  required bool shouldPortraitExpand,
}) => shouldPortraitExpand && aspectRatio != null && aspectRatio != 1.0;

/// The aspect ratio the fullscreen feed letterboxes a [width] by [height]
/// video at, or null when the video fills the screen: it is cropped to cover
/// it, or its dimensions are unknown.
///
/// The fullscreen feed expands portrait videos, so only a square video is
/// letterboxed.
double? fullscreenFeedLetterboxAspectRatio(int? width, int? height) {
  final aspectRatio = backdropAspectRatio(width, height);
  final covers = videoCoversFeedViewport(
    aspectRatio: aspectRatio,
    shouldPortraitExpand: true,
  );
  return covers ? null : aspectRatio;
}
