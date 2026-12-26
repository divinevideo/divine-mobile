import 'package:flutter/widgets.dart';
import 'package:media_cache/media_cache.dart';
import 'package:openvine/utils/dead_image_hosts.dart';
import 'package:openvine/utils/open_vine_image_cache.dart';

export 'package:openvine/utils/open_vine_image_cache.dart'
    show clearOpenVineImageCache, openVineImageCache;

/// Signature used to build a loading placeholder.
typedef PlaceholderWidgetBuilder = Widget Function(
  BuildContext context,
  String imageUrl,
);

/// Signature used to build an error widget.
typedef LoadingErrorWidgetBuilder = Widget Function(
  BuildContext context,
  String imageUrl,
  Object error,
);

typedef ImageDimensionsResolved = void Function(int width, int height);

/// Test-only override for the cache used by every [VineCachedImage].
///
/// When non-null, images resolve through this manager instead of
/// [openVineImageCache], letting widget tests inject a stubbed
/// `MockMediaCacheManager` so the eager image resolve avoids the real
/// on-disk cache. The real cache performs async `path_provider` work that
/// can settle *after* a test completes, polluting the shared VGV merge
/// isolate; the override keeps that work out of tests. Reset to `null` in
/// `tearDown`.
@visibleForTesting
MediaCacheManager? debugImageCacheOverride;

/// The cache [VineCachedImage] resolves through — the test override if set,
/// otherwise the global [openVineImageCache].
MediaCacheManager get _activeImageCache =>
    debugImageCacheOverride ?? openVineImageCache;

/// A wrapper around [Image] that always uses [openVineImageCache].
class VineCachedImage extends StatefulWidget {
  const VineCachedImage({
    required this.imageUrl,
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.placeholder,
    this.errorWidget,
    this.memCacheWidth,
    this.memCacheHeight,
    this.resizePolicy = ResizeImagePolicy.exact,
    this.imageProviderBuilder,
    this.retainOnResize = false,
    this.fadeInDuration = const Duration(milliseconds: 500),
    this.fadeOutDuration = const Duration(milliseconds: 1000),
    this.onImageDimensionsResolved,
  });

  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Alignment alignment;
  final PlaceholderWidgetBuilder? placeholder;
  final LoadingErrorWidgetBuilder? errorWidget;
  final int? memCacheWidth;
  final int? memCacheHeight;

  /// How two supplied cache dimensions constrain the decoded image.
  ///
  /// Existing callers retain the exact-size behavior. Callers bounding an
  /// arbitrary source inside a layout box can use [ResizeImagePolicy.fit] to
  /// preserve its aspect ratio while limiting both dimensions.
  final ResizeImagePolicy resizePolicy;

  /// Optionally transforms the sized cache provider before it is resolved.
  /// [onImageDimensionsResolved] then reports the transformed image's size.
  final ImageProvider<Object> Function(ImageProvider<Object>)?
  imageProviderBuilder;

  /// Keep the displayed image while a new size of the same URL is loading.
  final bool retainOnResize;

  final Duration fadeInDuration;
  final Duration fadeOutDuration;

  /// Called when decoded pixel dimensions are available. Browser HTML image
  /// fallback can display an image without exposing its decoded pixels.
  final ImageDimensionsResolved? onImageDimensionsResolved;

  /// Loads [imageUrl] at its full size into the cache a [VineCachedImage] of
  /// it without `memCacheWidth` or `memCacheHeight` reads, so that one shows
  /// it in its first frame; completes with whether it could be loaded.
  static Future<bool> precache(BuildContext context, String imageUrl) async {
    if (!isUsableNetworkImageUrl(imageUrl)) return false;
    var loaded = true;
    await precacheImage(
      MediaCacheImageProvider(imageUrl, cacheManager: _activeImageCache),
      context,
      onError: (_, _) => loaded = false,
    );
    return loaded;
  }

  @override
  State<VineCachedImage> createState() => _VineCachedImageState();
}

class _VineCachedImageState extends State<VineCachedImage> {
  ImageStream? _imageStream;
  ImageStreamListener? _listener;
  Object? _error;
  bool _hasImage = false;
  bool _loadedSynchronously = false;

  ImageProvider<Object> get _imageProvider => _providerFor(widget);

  ImageProvider<Object> _providerFor(VineCachedImage image) {
    final provider = MediaCacheImageProvider(
      image.imageUrl,
      cacheManager: _activeImageCache,
    );
    final ImageProvider<Object> sized =
        image.memCacheWidth == null && image.memCacheHeight == null
        ? provider
        : ResizeImage(
            provider,
            width: image.memCacheWidth,
            height: image.memCacheHeight,
            policy: image.resizePolicy,
          );
    return image.imageProviderBuilder?.call(sized) ?? sized;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolveImageStream();
  }

  @override
  void didUpdateWidget(covariant VineCachedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl ||
        oldWidget.memCacheWidth != widget.memCacheWidth ||
        oldWidget.memCacheHeight != widget.memCacheHeight ||
        oldWidget.resizePolicy != widget.resizePolicy ||
        // Builders are often fresh closures, so compare what they build: a
        // re-resolve after an evicted failure would fetch the URL again.
        (oldWidget.imageProviderBuilder != widget.imageProviderBuilder &&
            _providerFor(oldWidget) != _imageProvider)) {
      _resolveImageStream(sameSource: oldWidget.imageUrl == widget.imageUrl);
    }
  }

  @override
  void dispose() {
    _removeImageListener();
    super.dispose();
  }

  void _resolveImageStream({bool sameSource = true}) {
    if (!isUsableNetworkImageUrl(widget.imageUrl)) {
      _removeImageListener();
      _error = null;
      _hasImage = false;
      _loadedSynchronously = false;
      return;
    }

    final newStream = _imageProvider.resolve(
      createLocalImageConfiguration(context),
    );
    if (_imageStream?.key == newStream.key) {
      return;
    }

    _removeImageListener();
    _imageStream = newStream;
    _error = null;
    if (!widget.retainOnResize || !sameSource) {
      _hasImage = false;
      _loadedSynchronously = false;
    }

    _listener = ImageStreamListener(
      (image, synchronousCall) {
        final dimensions = imageInfoDimensions(image);
        final onImageDimensionsResolved = widget.onImageDimensionsResolved;
        image.dispose();
        if (!mounted) return;
        if (onImageDimensionsResolved != null && dimensions != null) {
          if (synchronousCall) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                onImageDimensionsResolved(dimensions.width, dimensions.height);
              }
            });
          } else {
            onImageDimensionsResolved(dimensions.width, dimensions.height);
          }
        }
        if (_hasImage) return;
        if (synchronousCall) {
          _hasImage = true;
          _loadedSynchronously = true;
          _error = null;
          return;
        }
        setState(() {
          _hasImage = true;
          _error = null;
        });
      },
      onError: (Object error, StackTrace? stackTrace) {
        if (!mounted) return;
        setState(() {
          _error = error;
          _hasImage = false;
          _loadedSynchronously = false;
        });
      },
    );
    _imageStream!.addListener(_listener!);
  }

  void _removeImageListener() {
    if (_imageStream != null && _listener != null) {
      _imageStream!.removeListener(_listener!);
    }
    _imageStream = null;
    _listener = null;
  }

  @override
  Widget build(BuildContext context) {
    // Invalid, insecure, and known-dead origins must never be resolved.
    if (!isUsableNetworkImageUrl(widget.imageUrl)) {
      return _ErrorWidget(
        error: StateError('image URL is not eligible for a network request'),
        imageUrl: widget.imageUrl,
        width: widget.width,
        height: widget.height,
        errorWidget: widget.errorWidget,
      );
    }

    if (_error != null) {
      return _ErrorWidget(
        error: _error!,
        imageUrl: widget.imageUrl,
        width: widget.width,
        height: widget.height,
        errorWidget: widget.errorWidget,
      );
    }

    final image = Image(
      key: widget.retainOnResize ? ValueKey(widget.imageUrl) : null,
      gaplessPlayback: widget.retainOnResize,
      image: _imageProvider,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      alignment: widget.alignment,
      errorBuilder: (context, error, stackTrace) => _ErrorWidget(
        error: error,
        imageUrl: widget.imageUrl,
        width: widget.width,
        height: widget.height,
        errorWidget: widget.errorWidget,
      ),
    );

    if (_loadedSynchronously) {
      return KeyedSubtree(key: const ValueKey('image'), child: image);
    }

    if (widget.placeholder == null) {
      return AnimatedOpacity(
        key: const ValueKey('image'),
        opacity: _hasImage ? 1 : 0,
        duration: widget.fadeInDuration,
        child: image,
      );
    }

    return Stack(
      fit: StackFit.passthrough,
      children: [
        IgnorePointer(
          child: AnimatedOpacity(
            opacity: _hasImage ? 0 : 1,
            duration: widget.fadeOutDuration,
            child: _Placeholder(
              imageUrl: widget.imageUrl,
              width: widget.width,
              height: widget.height,
              placeholder: widget.placeholder,
            ),
          ),
        ),
        AnimatedOpacity(
          key: const ValueKey('image'),
          opacity: _hasImage ? 1 : 0,
          duration: widget.fadeInDuration,
          child: image,
        ),
      ],
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({
    required this.imageUrl,
    required this.width,
    required this.height,
    required this.placeholder,
  });

  final String imageUrl;
  final double? width;
  final double? height;
  final PlaceholderWidgetBuilder? placeholder;

  @override
  Widget build(BuildContext context) {
    if (placeholder == null) {
      return SizedBox(width: width, height: height);
    }
    return KeyedSubtree(
      key: const ValueKey('placeholder'),
      child: placeholder!(context, imageUrl),
    );
  }
}

class _ErrorWidget extends StatelessWidget {
  const _ErrorWidget({
    required this.error,
    required this.imageUrl,
    required this.width,
    required this.height,
    required this.errorWidget,
  });

  final Object error;
  final String imageUrl;
  final double? width;
  final double? height;
  final LoadingErrorWidgetBuilder? errorWidget;

  @override
  Widget build(BuildContext context) {
    if (errorWidget == null) {
      return SizedBox(width: width, height: height);
    }
    return KeyedSubtree(
      key: const ValueKey('error'),
      child: errorWidget!(context, imageUrl, error),
    );
  }
}
