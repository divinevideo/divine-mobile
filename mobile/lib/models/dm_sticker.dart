// ABOUTME: How a Divine sticker travels in a direct message or a comment: a
// ABOUTME: NIP-30 custom emoji, still or moving, and how one is read back.

import 'package:divine_ui/divine_ui.dart' show DivineStickerName;
import 'package:models/models.dart' show DmMessage, StickerData;

/// A Divine sticker in a message or comment: which one, and whether it is
/// the moving version.
typedef DmStickerContent = ({DivineStickerName name, bool animated});

/// A Divine sticker sent as a direct message or a comment.
///
/// A sticker goes out as a NIP-30 custom emoji: the content is its shortcode,
/// `:balloon_dog:`, and an `emoji` tag points at the public copy the web app
/// serves. Divine draws it large from the bundled image; another client shows
/// the public image inline, or the shortcode.
///
/// A moving sticker is the same message with the tag pointing at its moving
/// version instead, so other clients show it moving too.
abstract final class DmSticker {
  /// Where the web app serves the bundled stickers. Flutter web serves an
  /// asset under `assets/`, so the bundle's `assets/divine_stickers/` sits at
  /// `assets/assets/divine_stickers/`.
  static const String publicUrlBase =
      'https://app.divine.video/assets/assets/divine_stickers/';

  /// Where the moving versions of the stickers are published, the same files
  /// for every build: a recipient reads the address from the tag.
  static const String animatedPublicUrlBase =
      'https://static.divine.video/stickers/v1/';

  static const String _assetDirectory = 'assets/divine_stickers/';
  static const String _assetExtension = '.webp';

  static final RegExp _shortcode = RegExp(r'^:([a-z0-9_]+):$');

  static final Map<String, DivineStickerName> _byFileName = {
    for (final sticker in DivineStickerName.values) sticker.fileName: sticker,
  };

  /// The sticker bundled at [assetPath], or `null` when it is not a Divine
  /// sticker.
  static DivineStickerName? fromAssetPath(String? assetPath) {
    if (assetPath == null ||
        !assetPath.startsWith(_assetDirectory) ||
        !assetPath.endsWith(_assetExtension)) {
      return null;
    }
    return _byFileName[assetPath.substring(
      _assetDirectory.length,
      assetPath.length - _assetExtension.length,
    )];
  }

  /// The sticker [sticker] is in a message, moving when it was picked moving,
  /// or `null` when it is not a Divine sticker.
  static DmStickerContent? fromStickerData(StickerData sticker) {
    final name = fromAssetPath(sticker.assetPath);
    if (name == null) return null;
    return (name: name, animated: sticker.animation != null);
  }

  /// The message content that carries [sticker].
  static String contentFor(DivineStickerName sticker) =>
      ':${sticker.fileName}:';

  /// The NIP-30 `emoji` tag that carries [sticker], pointing at its moving
  /// version when [animated].
  static List<String> emojiTagFor(
    DivineStickerName sticker, {
    bool animated = false,
  }) => [
    'emoji',
    sticker.fileName,
    if (animated) animatedUrlFor(sticker) else _stillUrlFor(sticker),
  ];

  /// Where the moving version of [sticker] is published.
  static String animatedUrlFor(DivineStickerName sticker) =>
      '$animatedPublicUrlBase${sticker.fileName}$_assetExtension';

  static String _stillUrlFor(DivineStickerName sticker) =>
      '$publicUrlBase${sticker.fileName}$_assetExtension';

  /// Whether [content] is a sticker's shortcode and nothing else.
  ///
  /// For the conversation list, which keeps a thread's last text but not its
  /// tags: a typed `:cat:` previews as a sticker there, though its bubble
  /// shows the text, since only [of] can check the tag.
  static bool isShortcode(String content) => nameOfShortcode(content) != null;

  /// The sticker whose shortcode [content] is, and nothing else, or `null`.
  ///
  /// For a place that keeps the text but not the tags, such as a notification
  /// quoting a comment, with the same caveat as [isShortcode].
  static DivineStickerName? nameOfShortcode(String content) {
    final name = _shortcode.firstMatch(content.trim())?.group(1);
    return name == null ? null : _byFileName[name];
  }

  /// The sticker [message] is, or `null` for any other message. A file is
  /// never one, whatever its caption says.
  static DmStickerContent? of(DmMessage message) =>
      message.isFileMessage ? null : ofContent(message.content, message.tags);

  /// The sticker a message or comment with [content] and [tags] is, or
  /// `null` for anything else.
  ///
  /// The content must be the shortcode alone and its `emoji` tag must point
  /// at one of Divine's copies, so another client's custom emoji that happens
  /// to share a sticker's name stays text.
  static DmStickerContent? ofContent(
    String? content,
    List<List<String>> tags,
  ) {
    final text = content?.trim();
    if (text == null) return null;
    final name = _shortcode.firstMatch(text)?.group(1);
    if (name == null) return null;
    final sticker = _byFileName[name];
    if (sticker == null) return null;
    final still = _stillUrlFor(sticker);
    final animated = animatedUrlFor(sticker);
    for (final tag in tags) {
      if (tag.length < 3 || tag[0] != 'emoji' || tag[1] != name) continue;
      if (tag[2] == still) return (name: sticker, animated: false);
      if (tag[2] == animated) return (name: sticker, animated: true);
    }
    return null;
  }
}
