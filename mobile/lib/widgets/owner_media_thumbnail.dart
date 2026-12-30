// ABOUTME: Thumbnail of a video whose files only the signed-in account may open.
// ABOUTME: Signs the request up front, since the server answers others with 404.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/models/viewer_auth_result.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/utils/blossom_blob_hash.dart';
import 'package:openvine/widgets/blurhash_display.dart';
import 'package:openvine/widgets/profile/profile_tab_thumbnail_placeholder.dart';

/// Shows [video]'s thumbnail to the account that owns it.
class OwnerMediaThumbnail extends ConsumerStatefulWidget {
  const OwnerMediaThumbnail({
    required this.video,
    this.fit = BoxFit.cover,
    super.key,
  });

  final VideoEvent video;
  final BoxFit fit;

  @override
  ConsumerState<OwnerMediaThumbnail> createState() =>
      _OwnerMediaThumbnailState();
}

class _OwnerMediaThumbnailState extends ConsumerState<OwnerMediaThumbnail> {
  late Future<ViewerAuthResult> _headers = _sign();

  @override
  void didUpdateWidget(OwnerMediaThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.video.thumbnailUrl != widget.video.thumbnailUrl) {
      _headers = _sign();
    }
  }

  Future<ViewerAuthResult> _sign() async {
    final auth = ref.read(mediaViewerAuthServiceProvider);
    // Scrolling must not wake a signer that asks its user every time.
    if (!auth.canCreatePassiveHeaders) return const ViewerAuthUnavailable();
    final url = widget.video.thumbnailUrl;
    return auth.createAuthHeaders(
      sha256Hash: extractSha256FromBlossomUrl(url),
      serverUrl: extractMediaServerUrl(url),
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.video.thumbnailUrl;
    final fallback = _Fallback(blurhash: widget.video.blurhash);
    if (url == null || url.isEmpty) return fallback;
    return FutureBuilder<ViewerAuthResult>(
      future: _headers,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return fallback;
        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return Image(
              image: ResizeImage.resizeIfNeeded(
                width.isFinite && width > 0
                    ? (width * MediaQuery.devicePixelRatioOf(context)).round()
                    : null,
                null,
                NetworkImage(url, headers: snapshot.requireData.headersOrNull),
              ),
              fit: widget.fit,
              excludeFromSemantics: true,
              frameBuilder: (_, child, frame, wasSynchronouslyLoaded) =>
                  wasSynchronouslyLoaded || frame != null ? child : fallback,
              errorBuilder: (_, _, _) => fallback,
            );
          },
        );
      },
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({required this.blurhash});

  final String? blurhash;

  @override
  Widget build(BuildContext context) {
    final blurhash = this.blurhash;
    if (blurhash == null || blurhash.isEmpty) {
      return ColoredBox(
        color: context.vineColors.card,
        child: const ProfileTabThumbnailPlaceholder(),
      );
    }
    return BlurhashDisplay(blurhash: blurhash);
  }
}
