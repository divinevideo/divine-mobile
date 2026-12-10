// ABOUTME: How a Divine sticker travels in a direct message: a NIP-30 custom
// ABOUTME: emoji message, and how a received message is read back as one.

import 'package:divine_ui/divine_ui.dart' show DivineStickerName;
import 'package:models/models.dart' show DmMessage;

/// A Divine sticker sent as a direct message.
///
/// A sticker goes out as a NIP-30 custom emoji: the content is its shortcode,
/// `:balloon_dog:`, and an `emoji` tag points at the public copy the web app
/// serves. Divine draws it large from the bundled image; another client shows
/// the public image inline, or the shortcode.
abstract final class DmSticker {
  /// Where the web app serves the bundled stickers. Flutter web serves an
  /// asset under `assets/`, so the bundle's `assets/divine_stickers/` sits at
  /// `assets/assets/divine_stickers/`.
  static const String publicUrlBase =
      'https://app.divine.video/assets/assets/divine_stickers/';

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

  /// The message content that carries [sticker].
  static String contentFor(DivineStickerName sticker) =>
      ':${sticker.fileName}:';

  /// The NIP-30 `emoji` tag that carries [sticker].
  static List<String> emojiTagFor(DivineStickerName sticker) => [
    'emoji',
    sticker.fileName,
    '$publicUrlBase${sticker.fileName}$_assetExtension',
  ];

  /// Whether [content] is a sticker's shortcode and nothing else.
  ///
  /// For the conversation list, which keeps a thread's last text but not its
  /// tags: a typed `:cat:` previews as a sticker there, though its bubble
  /// shows the text, since only [of] can check the tag.
  static bool isShortcode(String content) {
    final name = _shortcode.firstMatch(content.trim())?.group(1);
    return name != null && _byFileName.containsKey(name);
  }

  /// The sticker [message] is, or `null` for any other message.
  ///
  /// The content must be the shortcode alone and its `emoji` tag must point
  /// at Divine's copy, so another client's custom emoji that happens to share
  /// a sticker's name stays text.
  static DivineStickerName? of(DmMessage message) {
    final text = message.readableText?.trim();
    if (text == null) return null;
    final name = _shortcode.firstMatch(text)?.group(1);
    if (name == null) return null;
    final sticker = _byFileName[name];
    if (sticker == null) return null;
    final expectedTag = emojiTagFor(sticker);
    final tagged = message.tags.any(
      (tag) =>
          tag.length >= 3 &&
          tag[0] == expectedTag[0] &&
          tag[1] == expectedTag[1] &&
          tag[2] == expectedTag[2],
    );
    return tagged ? sticker : null;
  }
}
