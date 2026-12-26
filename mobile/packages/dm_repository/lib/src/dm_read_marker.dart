// ABOUTME: Encodes the self-addressed read marker within NIP-44's size limit.
// ABOUTME: Keeps the conversations read last when they do not all fit.

import 'dart:convert';

/// The content of a `divine/dm-read/v1` marker: a read cursor per
/// conversation, keyed by its participants.
abstract final class DmReadMarker {
  /// The payload version this app writes.
  static const int payloadVersion = 1;

  /// The most bytes [encode] lets the content take as a JSON string inside the
  /// rumor.
  ///
  /// NIP-44 encrypts at most 65,535 bytes, and a gift wrap encrypts twice: the
  /// rumor into a seal, then the seal with its base64 content. A rumor padded
  /// to 40,960 bytes is the largest whose seal still fits. The rest of that
  /// holds the rumor's other fields.
  static const int maxEncodedBytes = 40960 - _rumorEnvelopeBytes;
  static const int _rumorEnvelopeBytes = 512;

  /// Encodes [cursors], or as many as fit, taking the last entries first.
  ///
  /// A reader only ever moves a cursor forward, so a conversation left out
  /// keeps what earlier markers said about it.
  static String encode(Map<String, int> cursors) {
    final kept = <MapEntry<String, int>>[];
    var bytes = _encodedLength(_content(const {}));
    for (final entry in cursors.entries.toList().reversed) {
      // The entry with the comma that separates it, without its braces.
      bytes += _encodedLength(jsonEncode({entry.key: entry.value})) - 3;
      if (bytes > maxEncodedBytes) break;
      kept.add(entry);
    }
    return _content(Map.fromEntries(kept.reversed));
  }

  static String _content(Map<String, int> cursors) =>
      jsonEncode(<String, dynamic>{'v': payloadVersion, 'read': cursors});

  /// The length of [json] once it is a string value in the rumor's own JSON.
  static int _encodedLength(String json) =>
      utf8.encode(jsonEncode(json)).length;
}
