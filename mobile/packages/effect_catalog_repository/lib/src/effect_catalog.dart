import 'dart:convert';

import 'package:effect_catalog_repository/src/catalog_look.dart';
import 'package:effect_catalog_repository/src/effect_catalog_exceptions.dart';
import 'package:equatable/equatable.dart';
import 'package:nostr_sdk/event.dart';

/// The looks Divine publishes without an app release.
class EffectCatalog extends Equatable {
  /// Creates a catalog.
  const EffectCatalog({
    required this.revision,
    required this.looks,
    this.otherBlockedIds = const {},
  });

  /// Reads the catalog [source] holds, the text of `catalog.json`: a Nostr
  /// event signed with one of [trustedKeys], public keys in hex.
  ///
  /// Throws an [EffectCatalogRejectedException] when it is not one.
  factory EffectCatalog.fromSignedEvent(
    String source, {
    required Set<String> trustedKeys,
  }) {
    final Event event;
    try {
      event = Event.fromJson(jsonDecode(source) as Map<String, dynamic>);
    } on Object {
      throw const EffectCatalogRejectedException(.malformed);
    }
    if (!trustedKeys.contains(event.pubkey)) {
      throw const EffectCatalogRejectedException(.untrustedKey);
    }
    // The id covers the content and the signature only the id, so either
    // alone proves nothing.
    if (!event.isValid || !event.isSigned) {
      throw const EffectCatalogRejectedException(.invalidSignature);
    }
    if (event.kind != eventKind || event.dTagValue != eventIdentifier) {
      throw const EffectCatalogRejectedException(.malformed);
    }
    return EffectCatalog.fromContent(event.content);
  }

  /// Reads the [content] of the catalog's event.
  ///
  /// Leaves out an effect of a kind this build does not know, which only a
  /// newer one draws, and one it cannot read, which must not cost the others.
  /// Either is still blocked when it says so (see [otherBlockedIds]).
  ///
  /// Throws an [EffectCatalogRejectedException] when it holds no catalog.
  factory EffectCatalog.fromContent(String content) {
    try {
      final json = jsonDecode(content) as Map<String, dynamic>;
      final looks = <CatalogLook>[];
      final otherBlockedIds = <String>{};
      for (final effect in json['effects'] as List<dynamic>) {
        if (_lookFrom(effect) case final look?) {
          looks.add(look);
        } else if (effect case {
          'id': final String id,
          'state': _blockedState,
        }) {
          otherBlockedIds.add(id);
        }
      }
      return EffectCatalog(
        revision: json['revision'] as int,
        looks: List.unmodifiable(looks),
        otherBlockedIds: Set.unmodifiable(otherBlockedIds),
      );
    } on Object {
      throw const EffectCatalogRejectedException(.malformed);
    }
  }

  /// The kind of the catalog's event: application data (NIP-78).
  static const eventKind = 30078;

  /// The `d` tag of the catalog's event.
  static const eventIdentifier = 'divine:effects:v1';

  /// Goes up every time the catalog is published.
  final int revision;

  /// Its looks, in picker order.
  final List<CatalogLook> looks;

  /// The ids of the blocked effects that are not among [looks], because this
  /// build cannot read the rest of what the catalog says about them. A draft
  /// can hold one from the time it could.
  final Set<String> otherBlockedIds;

  /// The looks the effects picker offers, in its order.
  List<CatalogLook> get listedLooks => [
    for (final look in looks)
      if (look.state == CatalogLookState.listed) look,
  ];

  /// The ids of the looks nothing draws any more.
  Set<String> get blockedLooks => {
    ...otherBlockedIds,
    for (final look in looks)
      if (look.state == CatalogLookState.blocked) look.id,
  };

  /// The look with [id], or `null` when the catalog has none.
  CatalogLook? lookById(String? id) {
    for (final look in looks) {
      if (look.id == id) return look;
    }
    return null;
  }

  @override
  List<Object?> get props => [revision, looks, otherBlockedIds];
}

/// The kind of an effect that is a color look with a table of 33 points a
/// side.
const _lookKind = 'lut33';

/// How the catalog writes [CatalogLookState.blocked].
const _blockedState = 'blocked';

final _hashPattern = RegExp(r'^[0-9a-f]{64}$');

/// Whether [value] is a SHA-256 hash as the catalog writes it: a draft can
/// carry any text in its place, and it becomes a file name.
bool isLookTableHash(Object? value) =>
    value is String && _hashPattern.hasMatch(value);

CatalogLook? _lookFrom(Object? json) {
  if (json
      case {
        'id': final String id,
        'version': final int version,
        'kind': _lookKind,
        'state': final String state,
        'name': final Map<String, dynamic> names,
        'file': {'sha256': final String tableHash},
      }
      when id.startsWith(CatalogLook.idPrefix) &&
          names[CatalogLook.englishCode] is String &&
          isLookTableHash(tableHash)) {
    return CatalogLook(
      id: id,
      version: version,
      // A state a newer build added keeps the look in drafts and out of the
      // picker.
      state: CatalogLookState.values.asNameMap()[state] ?? .retired,
      names: {
        for (final MapEntry(:key, :value) in names.entries)
          if (value is String) key: value,
      },
      tableHash: tableHash,
    );
  }
  return null;
}
