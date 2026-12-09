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

  /// The English text stored before previews had tokens. The database uses
  /// it when matching a retained preview to a message from older builds.
  final String earlierText;

  /// The preview of a file whose MIME type is [mimeType].
  static DmFilePreview forMimeType(String? mimeType) {
    if (mimeType == null) return file;
    if (mimeType.startsWith('image/')) return photo;
    if (mimeType.startsWith('video/')) return video;
    if (mimeType.startsWith('audio/')) return audio;
    return file;
  }

  /// The kind of file named by the token in [storedPreview]. Legacy English
  /// previews are kept as text until the database can confirm their message
  /// kind and replace them with a token.
  static DmFilePreview? fromStoredPreview(String storedPreview) {
    for (final kind in values) {
      if (storedPreview == kind.token) {
        return kind;
      }
    }
    return null;
  }
}
