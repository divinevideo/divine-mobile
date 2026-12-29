// ABOUTME: A person's round avatar on a sticker: their picture in a ring, or
// ABOUTME: the figure their profile shows while there is none.

import 'package:flutter/widgets.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/video_editor/social_sticker/sticker_sample_scope.dart';
import 'package:openvine/widgets/vine_cached_image.dart';

/// Someone's picture on a sticker, round in a [ring], or while they have none
/// or it is not in yet, the same figure in the same color as on their
/// profile.
class StickerAvatar extends StatelessWidget {
  const StickerAvatar({
    required this.pubkey,
    required this.pictureUrl,
    required this.ring,
    required this.size,
    this.isSample = false,
    super.key,
  });

  /// Whose avatar it is, which picks the figure's color.
  final String pubkey;

  final String? pictureUrl;
  final Color ring;

  /// The side of the avatar, [ring] included.
  final double size;

  /// Whether this is no one the creator picked, which draws them lighter; the
  /// ring stays, so an avatar beneath does not show through.
  final bool isSample;

  static const double _ringWidth = 4;

  @override
  Widget build(BuildContext context) {
    final url = pictureUrl;
    final placeholder = UserAvatarPlaceholder(
      size: size - 2 * _ringWidth,
      tone: userAvatarToneForSeed(pubkey),
    );
    return Container(
      width: size,
      height: size,
      padding: const .all(_ringWidth),
      decoration: BoxDecoration(color: ring, shape: BoxShape.circle),
      child: ClipOval(
        child: StickerSampleFade(
          isSample: isSample,
          child: url == null
              ? placeholder
              : VineCachedImage(
                  imageUrl: url,
                  // The capture of the sticker takes it as it is at the time.
                  fadeInDuration: Duration.zero,
                  placeholder: (_, _) => placeholder,
                  errorWidget: (_, _, _) => placeholder,
                ),
        ),
      ),
    );
  }
}
