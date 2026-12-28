// ABOUTME: Lossless badge navigation and sharing for every public identifier.

import 'dart:convert';

import 'package:badge_repository/badge_repository.dart';
import 'package:models/models.dart' show videoSeriesTagMarker;
import 'package:nostr_sdk/nostr_sdk.dart' show AId;

/// A NIP-51 kind-30005 curated playlist linked from a badge definition.
class BadgeSeriesReference {
  const BadgeSeriesReference({required this.pubkey, required this.listId});

  /// Lowercase 64-character hex pubkey of the playlist curator.
  final String pubkey;

  /// The `d` identifier of the kind-30005 playlist.
  final String listId;
}

/// Extracts the highlight series playlist (`30005:<pubkey>:<d-tag>`) referenced
/// by a badge definition's `a` tags, preferring a tag marked `"series"`.
BadgeSeriesReference? badgeSeriesReference(Nip58BadgeDefinition? definition) {
  final tags = definition?.event.tags;
  if (tags == null || tags.isEmpty) return null;

  BadgeSeriesReference? fallback;
  for (final tag in tags) {
    if (tag.length < 2 || tag[0] != 'a') continue;
    final address = AId.fromString(tag[1]);
    if (address == null || address.kind != 30005) continue;
    final pubkey = address.pubkey.toLowerCase();
    if (!isBadgePubkey(pubkey) || address.dTag.trim().isEmpty) continue;
    // URI normalization removes these segments before route matching.
    if (address.dTag == '.' || address.dTag == '..') continue;

    final ref = BadgeSeriesReference(pubkey: pubkey, listId: address.dTag);
    final marker = tag.length > 3 ? tag[3].trim().toLowerCase() : '';
    if (marker == videoSeriesTagMarker) return ref;
    fallback ??= ref;
  }
  return fallback;
}

/// Percent-encoded path segment for the badge routes: the naddr, or the raw
/// coordinate when the identifier is too long for NIP-19.
String badgeRouteReference(BadgeCoordinate coordinate) =>
    Uri.encodeComponent(_naddr(coordinate) ?? coordinate.value);

/// Web link where NIP-19 fits; otherwise the complete protocol coordinate.
String badgeShareReference(BadgeCoordinate coordinate) {
  final naddr = _naddr(coordinate);
  return naddr == null
      ? coordinate.value
      : 'https://badges.divine.video/b/$naddr';
}

// NIP-19 uses a one-byte TLV length; a valid NIP-58 identifier can be longer.
String? _naddr(BadgeCoordinate coordinate) =>
    utf8.encode(coordinate.identifier).length <= 255
    ? coordinate.toNaddr()
    : null;
