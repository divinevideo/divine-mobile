// ABOUTME: Sticker display widget for bundled raster stickers, their animated
// ABOUTME: versions, the legacy SVG stickers older drafts still name, and
// ABOUTME: cached network images.

import 'dart:io';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show StickerAnimation, StickerData;
import 'package:openvine/blocs/video_editor/animated_stickers/animated_stickers_cubit.dart';
import 'package:openvine/models/video_editor/sticker_group.dart';
import 'package:openvine/utils/animated_sticker.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/video_editor_sticker_group.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:unified_logger/unified_logger.dart';

/// Rehydrates a [VideoEditorSticker] from a serialized
/// [StickerData] map produced during state-history export, or a
/// [VideoEditorStickerGroup] from a combined sticker's meta.
///
/// The fallback of `videoEditorWidgetLayerLoader`, the editor's
/// `widgetLoader`, so sticker layers survive the editor's
/// export/reopen round-trip. Returns an empty box when [meta] is
/// `null` (legacy widget layers without sticker metadata).
Widget videoEditorStickerWidgetLoader(
  String id, {
  Map<String, dynamic>? meta,
}) {
  if (meta == null) return const SizedBox.shrink();

  if (StickerGroupData.isStickerGroupMeta(meta)) {
    final group = StickerGroupData.fromMeta(meta);
    return group == null
        ? const SizedBox.shrink()
        : VideoEditorStickerGroup(group: group);
  }

  return VideoEditorSticker(
    sticker: StickerData.fromJson(meta),
    enableLimitCacheSize: false,
  );
}

/// Whether [assetPath] names one of the OpenMoji SVGs the picker offered
/// before it moved to the DivineSticker set.
///
/// The picker no longer offers them, but drafts made before the move still
/// name them, so they stay bundled and are drawn as vectors.
bool isLegacySvgStickerAsset(String assetPath) => assetPath.endsWith('.svg');

/// The sticker picker grid's `maxCrossAxisExtent`, in logical pixels.
///
/// A cell can come out wider by up to the grid's 16 px spacing.
const stickerPickerCellExtent = 120.0;

/// The image the sticker picker draws the raster sticker [assetPath] with.
///
/// It is decoded for [stickerPickerCellExtent] rather than the cell it lands
/// in, so [precacheStickerPickerImage] can fill the same cache entry before
/// the picker is laid out. `fit` keeps the artwork's proportions, and the
/// default `allowUpscaling: false` never decodes above its 512 px.
ImageProvider<Object> stickerPickerImage(
  String assetPath, {
  required double devicePixelRatio,
}) {
  final pixels = (stickerPickerCellExtent * devicePixelRatio).ceil();
  return ResizeImage(
    AssetImage(assetPath),
    width: pixels,
    height: pixels,
    policy: ResizeImagePolicy.fit,
  );
}

/// Decodes the picker image of the raster sticker [assetPath] into the image
/// cache, so the picker draws it in its first frame instead of popping it in.
Future<void> precacheStickerPickerImage(
  BuildContext context,
  String assetPath,
) => precacheImage(
  stickerPickerImage(
    assetPath,
    devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
  ),
  context,
);

/// A sticker widget that displays an image from either an asset or URL.
///
/// Asset stickers are raster images, apart from the legacy SVGs described at
/// [isLegacySvgStickerAsset]. One with a [StickerData.animation] moves, and
/// shows its still image until the moving one is loaded. Network stickers are
/// cached raster images.
class VideoEditorSticker extends StatelessWidget {
  const VideoEditorSticker({
    required this.sticker,
    super.key,
    this.onTap,
    this.enableLimitCacheSize = true,
  });

  final StickerData sticker;

  final VoidCallback? onTap;

  /// Whether raster stickers are decoded below full size to save memory.
  ///
  /// When `true` (default), raster images are decoded small to reduce memory
  /// usage: asset stickers at the picker's cell size ([stickerPickerImage]),
  /// network images at the displayed size. This has no effect on SVG assets,
  /// which are resolution-independent. Set to `false` when the image may be
  /// scaled or zoomed (e.g., in the video editor canvas) to preserve full
  /// resolution.
  final bool enableLimitCacheSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: sticker.description.resolve(
        Localizations.localeOf(context).languageCode,
      ),
      button: onTap != null,
      child: GestureDetector(
        behavior: .translucent,
        onTap: onTap,
        child: Center(
          child: sticker.animation != null && sticker.assetPath != null
              ? _AnimatedImage(
                  sticker: sticker,
                  animation: sticker.animation!,
                  enableLimitCacheSize: enableLimitCacheSize,
                )
              : sticker.networkUrl == null
              ? _AssetImage(
                  assetPath: sticker.assetPath!,
                  enableLimitCacheSize: enableLimitCacheSize,
                )
              : enableLimitCacheSize
              ? LayoutBuilder(
                  builder: (_, constraints) {
                    if (!constraints.hasBoundedWidth ||
                        !constraints.hasBoundedHeight) {
                      return _NetworkImage(sticker: sticker);
                    }

                    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
                    final cacheWidth = (constraints.maxWidth * pixelRatio)
                        .toInt();
                    final cacheHeight = (constraints.maxHeight * pixelRatio)
                        .toInt();

                    return _NetworkImage(
                      sticker: sticker,
                      cacheWidth: cacheWidth,
                      cacheHeight: cacheHeight,
                    );
                  },
                )
              : _NetworkImage(sticker: sticker),
        ),
      ),
    );
  }
}

/// Renders the moving version of a bundled sticker, or the still one while it
/// loads and when it cannot be loaded.
///
/// With [enableLimitCacheSize] it is the light version. Without, it is the
/// full-size one in the editor, which the [AnimatedStickersCubit] downloads as
/// soon as the sticker is on the canvas; until then, and outside the editor,
/// the light one moves in its place.
///
/// Holds on its first frame when the system asks for reduced motion, as every
/// [Image] does.
class _AnimatedImage extends StatelessWidget {
  const _AnimatedImage({
    required this.sticker,
    required this.animation,
    required this.enableLimitCacheSize,
  });

  final StickerData sticker;
  final StickerAnimation animation;
  final bool enableLimitCacheSize;

  @override
  Widget build(BuildContext context) {
    final preview = _LoadingImage(
      image: animatedStickerPreviewImage(sticker),
      placeholder: _AssetImage(
        assetPath: sticker.assetPath!,
        enableLimitCacheSize: enableLimitCacheSize,
      ),
    );

    // Laid out at the animation's size from the start: it can be wider or
    // taller than the still image, and a layer must not change size on the
    // canvas once it loads.
    return RepaintBoundary(
      child: FittedBox(
        child: SizedBox(
          width: animation.width.toDouble(),
          height: animation.height.toDouble(),
          child: enableLimitCacheSize
              ? preview
              : _KeptAnimatedImage(sticker: sticker, placeholder: preview),
        ),
      ),
    );
  }
}

/// Renders the full-size file the editor keeps for [sticker], or [placeholder]
/// until it has one and where there is no editor around it.
class _KeptAnimatedImage extends StatefulWidget {
  const _KeptAnimatedImage({required this.sticker, required this.placeholder});

  final StickerData sticker;
  final Widget placeholder;

  @override
  State<_KeptAnimatedImage> createState() => _KeptAnimatedImageState();
}

class _KeptAnimatedImageState extends State<_KeptAnimatedImage> {
  @override
  void initState() {
    super.initState();
    _keep();
  }

  @override
  void didUpdateWidget(_KeptAnimatedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sticker != widget.sticker) _keep();
  }

  void _keep() {
    // Null outside the editor, such as while a draft is captured for export.
    final stickers = context.read<AnimatedStickersCubit?>();
    if (stickers == null) return;
    runDetached(
      stickers.keep(widget.sticker),
      'keep the file of an animated sticker',
      logName: 'VideoEditorSticker',
      category: LogCategory.video,
    );
  }

  @override
  Widget build(BuildContext context) {
    final path = context.select(
      (AnimatedStickersCubit? cubit) => cubit?.state.keptPaths[widget.sticker],
    );
    return _LoadingImage(
      image: path == null ? null : FileImage(File(path)),
      placeholder: widget.placeholder,
    );
  }
}

/// Renders [image], or [placeholder] without one, while it loads and when it
/// cannot be loaded.
class _LoadingImage extends StatelessWidget {
  const _LoadingImage({required this.image, required this.placeholder});

  final ImageProvider? image;
  final Widget placeholder;

  @override
  Widget build(BuildContext context) {
    final image = this.image;
    if (image == null) return placeholder;

    return Image(
      image: image,
      fit: BoxFit.contain,
      // The surrounding Semantics already names the sticker.
      excludeFromSemantics: true,
      frameBuilder: (_, child, frame, _) => frame == null ? placeholder : child,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}

/// Renders a bundled sticker, decoded at the picker's cell size when
/// [enableLimitCacheSize] is set.
class _AssetImage extends StatelessWidget {
  const _AssetImage({
    required this.assetPath,
    required this.enableLimitCacheSize,
  });

  final String assetPath;
  final bool enableLimitCacheSize;

  @override
  Widget build(BuildContext context) {
    if (isLegacySvgStickerAsset(assetPath)) {
      return SvgPicture.asset(assetPath);
    }

    return _RasterAssetImage(
      image: enableLimitCacheSize
          ? stickerPickerImage(
              assetPath,
              devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
            )
          : AssetImage(assetPath),
    );
  }
}

class _RasterAssetImage extends StatelessWidget {
  const _RasterAssetImage({required this.image});

  final ImageProvider image;

  @override
  Widget build(BuildContext context) {
    return Image(
      image: image,
      fit: BoxFit.contain,
      // The surrounding Semantics already names the sticker.
      excludeFromSemantics: true,
      // No errorBuilder: a sticker that cannot load, such as one a newer
      // build bundles in a draft shared by DM, has to draw nothing, so a
      // draft render drops its layer and blocks the publish instead of
      // baking a warning icon into the video.
    );
  }
}

/// Renders a network sticker image with optional cache sizing.
class _NetworkImage extends StatelessWidget {
  const _NetworkImage({
    required this.sticker,
    this.cacheWidth,
    this.cacheHeight,
  });

  final StickerData sticker;
  final int? cacheWidth;
  final int? cacheHeight;

  @override
  Widget build(BuildContext context) {
    return VineCachedImage(
      imageUrl: sticker.networkUrl!,
      fit: BoxFit.contain,
      memCacheWidth: cacheWidth,
      memCacheHeight: cacheHeight,
      placeholder: (context, url) =>
          const Center(child: DivineCircularProgressIndicator(strokeWidth: 2)),
      errorWidget: (_, _, _) => const _ErrorImage(),
    );
  }
}

/// Placeholder shown when a sticker image fails to load.
class _ErrorImage extends StatelessWidget {
  const _ErrorImage();

  @override
  Widget build(BuildContext context) {
    return DivineIcon(
      icon: DivineIconName.warningCircle,
      size: 48,
      color: context.vineColors.mutedText,
    );
  }
}
