// ABOUTME: The shared wire hash for private DM alert tickets.
// ABOUTME: Used by ticket issuance and database migration pruning.

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// The unpadded base64url encoding of the first 16 SHA-256 bytes of a
/// ticket's 32 bytes.
///
/// [ticket] must be 64 lowercase hex characters; this does not check it. A
/// shorter one throws a [RangeError] and most non-hex characters a
/// [FormatException], but some malformed tickets, such as uppercase hex or
/// one longer than 64 characters, hash without an error.
String dmPushTicketHash(String ticket) {
  final bytes = Uint8List(32);
  for (var i = 0; i < 32; i++) {
    bytes[i] = int.parse(ticket.substring(i * 2, i * 2 + 2), radix: 16);
  }
  final digest = sha256.convert(bytes).bytes.sublist(0, 16);
  return base64Url.encode(digest).replaceAll('=', '');
}
