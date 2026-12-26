// ABOUTME: Encodes the self-addressed read marker within NIP-44's size limit.
// ABOUTME: Keeps the conversations read last when they do not all fit.

import 'dart:convert';

import 'package:dm_repository/src/dm_message_size.dart';

/// The content of a `divine/dm-read/v1` marker: a read cursor per
/// conversation, keyed by its participants.
abstract final class DmReadMarker {
  /// The payload version this app writes.
  static const int payloadVersion = 1;

  /// The most bytes [encode] lets the content take as a JSON string inside the
  /// rumor.
  ///
  /// NIP-44 encrypts at most 65,535 bytes, and up to three layers have to fit:
  /// the rumor, the seal around it, and the request that sends the wrap's
  /// ciphertext to a remote signer (NIP-46) to open it. A rumor padded to
  /// 28,672 bytes is the largest for which all do. The rest of that holds the
  /// rumor's other fields. nos.lol refuses larger ones too (see
  /// [maxDmRumorBytes]).
  static const int maxEncodedBytes = 28672 - _rumorEnvelopeBytes;
  static const int _rumorEnvelopeBytes = 512;

  /// Encodes [cursors], or as many as fit, taking the last entries first, or
  /// returns null when there is none to send.
  ///
  /// A reader only ever moves a cursor forward, so a conversation left out
  /// keeps what earlier markers said about it. One with so many participants
  /// that no marker could carry it takes no other's place.
  static String? encode(Map<String, int> cursors) {
    final kept = <MapEntry<String, int>>[];
    final empty = _encodedLength(_content(const {}));
    var bytes = empty;
    for (final entry in cursors.entries.toList().reversed) {
      // The entry with the comma that separates it, without its braces.
      final size = _encodedLength(jsonEncode({entry.key: entry.value})) - 3;
      if (empty + size > maxEncodedBytes) continue;
      if (bytes + size > maxEncodedBytes) break;
      bytes += size;
      kept.add(entry);
    }
    return kept.isEmpty ? null : _content(Map.fromEntries(kept.reversed));
  }

  static String _content(Map<String, int> cursors) =>
      jsonEncode(<String, dynamic>{'v': payloadVersion, 'read': cursors});

  /// The length of [json] once it is a string value in the rumor's own JSON.
  static int _encodedLength(String json) =>
      utf8.encode(jsonEncode(json)).length;
}
