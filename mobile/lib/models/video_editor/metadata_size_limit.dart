// ABOUTME: Combined 64 KiB UTF-8 byte budget for video publish metadata.
// ABOUTME: Shared across editor state, draft restore, publish, and updates.

import 'dart:convert';

/// Maximum combined UTF-8 byte size allowed for video metadata
/// (title, description, and tags).
const int maxVideoMetadataBytes = 64 * 1024;

/// Computes the combined UTF-8 byte length of video metadata
/// (title, description, and tags) for [maxVideoMetadataBytes].
int metadataUtf8ByteLength({
  required String title,
  required String description,
  required Iterable<String> tags,
}) {
  final titleBytes = utf8.encode(title).length;
  final descriptionBytes = utf8.encode(description).length;
  final tagsBytes = tags.fold<int>(
    0,
    (sum, tag) => sum + utf8.encode(tag).length,
  );
  return titleBytes + descriptionBytes + tagsBytes;
}

/// Returns whether [title], [description], and [tags] exceed
/// [maxVideoMetadataBytes].
bool exceedsMetadataByteLimit({
  required String title,
  required String description,
  required Iterable<String> tags,
}) =>
    metadataUtf8ByteLength(
      title: title,
      description: description,
      tags: tags,
    ) >
    maxVideoMetadataBytes;
