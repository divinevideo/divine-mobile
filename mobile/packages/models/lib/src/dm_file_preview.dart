// ABOUTME: What a conversation's stored preview holds when its latest message
// ABOUTME: is a file: a token the inbox turns into words.

/// The kind of file a conversation's latest message is, as its preview shows
/// it.
///
/// A file message has no words of its own to preview, so the stored preview
/// holds a [token] and the inbox writes the words in the reader's language.
enum DmFilePreview {
  /// A file that is not a photo, a video or audio, or whose type is unknown.
  file('divine:dm-file-preview:file', 'Sent a file'),

  /// An image file.
  photo('divine:dm-file-preview:photo', 'Sent a photo'),

  /// A video file.
  video('divine:dm-file-preview:video', 'Sent a video'),

  /// An audio file.
  audio('divine:dm-file-preview:audio', 'Sent an audio message');

  const DmFilePreview(this.token, this.earlierText);

  /// What the stored preview holds for this kind of file.
  final String token;

  /// The English text builds before the token stored in its place. A preview
  /// stored then stays until its conversation's preview is next rebuilt.
  ///
  /// Kept for good, not until a migration: nothing rewrites those stored
  /// previews, so a conversation with no newer message still holds one.
  final String earlierText;

  /// The preview of a file whose MIME type is [mimeType].
  static DmFilePreview forMimeType(String? mimeType) {
    if (mimeType == null) return file;
    if (mimeType.startsWith('image/')) return photo;
    if (mimeType.startsWith('video/')) return video;
    if (mimeType.startsWith('audio/')) return audio;
    return file;
  }

  /// The kind of file [storedPreview] stands for, or null when it is a
  /// message's own text.
  static DmFilePreview? fromStoredPreview(String storedPreview) {
    for (final kind in values) {
      if (storedPreview == kind.token || storedPreview == kind.earlierText) {
        return kind;
      }
    }
    return null;
  }
}
