import 'dart:convert';

import 'package:effect_catalog_repository/src/catalog_file.dart';
import 'package:effect_catalog_repository/src/catalog_look.dart';
import 'package:effect_catalog_repository/src/catalog_shader.dart';
import 'package:effect_catalog_repository/src/effect_catalog_exceptions.dart';
import 'package:effect_catalog_repository/src/shader_spec.dart';
import 'package:equatable/equatable.dart';
import 'package:nostr_sdk/event.dart';

/// The looks and shader effects Divine publishes without an app release.
class EffectCatalog extends Equatable {
  /// Creates a catalog.
  const EffectCatalog({
    required this.revision,
    required this.looks,
    this.shaders = const [],
    this.otherBlockedIds = const {},
    this.areShadersOff = false,
  });

  /// Reads the catalog [source] holds, the text of `catalog.json`: a Nostr
  /// event signed with one of [trustedKeys], public keys in hex. [platform]
  /// is the one the app runs on; see [EffectCatalog.fromContent].
  ///
  /// Throws an [EffectCatalogRejectedException] when it is not one.
  factory EffectCatalog.fromSignedEvent(
    String source, {
    required Set<String> trustedKeys,
    String? platform,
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
    return EffectCatalog.fromContent(event.content, platform: platform);
  }

  /// Reads the [content] of the catalog's event.
  ///
  /// Leaves out an effect of a kind this build does not know, which only a
  /// newer one draws, and one it cannot read, which must not cost the others.
  /// Either is still blocked when it says so (see [otherBlockedIds]).
  ///
  /// `shadersOffOn` lists the platforms shader effects are switched off on.
  /// [platform] is the name of the one the app runs on, as `dart:io` has it.
  ///
  /// Throws an [EffectCatalogRejectedException] when it holds no catalog.
  factory EffectCatalog.fromContent(String content, {String? platform}) {
    try {
      final json = jsonDecode(content) as Map<String, dynamic>;
      final shadersOffOn = json['shadersOffOn'] as List<dynamic>?;
      final looks = <CatalogLook>[];
      final shaders = <CatalogShader>[];
      final otherBlockedIds = <String>{};
      for (final effect in json['effects'] as List<dynamic>) {
        if (_lookFrom(effect) case final look?) {
          looks.add(look);
        } else if (_shaderFrom(effect) case final shader?) {
          shaders.add(shader);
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
        shaders: List.unmodifiable(shaders),
        otherBlockedIds: Set.unmodifiable(otherBlockedIds),
        areShadersOff: shadersOffOn?.contains(platform) ?? false,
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

  /// Its shader effects, in picker order.
  final List<CatalogShader> shaders;

  /// The ids of the blocked effects that are among neither [looks] nor
  /// [shaders], because this build cannot read the rest of what the catalog
  /// says about them. A draft can hold one from the time it could.
  final Set<String> otherBlockedIds;

  /// Whether nothing draws a shader effect on this platform, not even one
  /// this catalog does not name.
  final bool areShadersOff;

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

  /// The shader effects the effects picker offers, in its order.
  List<CatalogShader> get listedShaders => [
    if (!areShadersOff)
      for (final shader in shaders)
        if (shader.state == CatalogLookState.listed) shader,
  ];

  /// The shader effect with [id], or `null` when the catalog has none.
  CatalogShader? shaderById(String? id) {
    for (final shader in shaders) {
      if (shader.id == id) return shader;
    }
    return null;
  }

  /// Whether nothing draws the effect with [id] any more: a look or a shader
  /// effect the catalog blocks, or any shader effect where they are switched
  /// off.
  bool isBlocked(String id) =>
      areShadersOff && id.startsWith(CatalogShader.idPrefix) ||
      otherBlockedIds.contains(id) ||
      lookById(id)?.state == CatalogLookState.blocked ||
      shaderById(id)?.state == CatalogLookState.blocked;

  @override
  List<Object?> get props => [
    revision,
    looks,
    shaders,
    otherBlockedIds,
    areShadersOff,
  ];
}

/// The kind of an effect that is a color look with a table of 33 points a
/// side.
const _lookKind = 'lut33';

/// The kind of an effect that is one shader over the current frame.
const _shaderKind = 'shader1';

/// How the catalog writes [CatalogLookState.blocked].
const _blockedState = 'blocked';

/// Whether [value] can be the hash of a color table; see [isCatalogFileHash].
bool isLookTableHash(Object? value) => isCatalogFileHash(value);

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
      state: _stateFrom(state),
      names: _namesFrom(names),
      tableHash: tableHash,
    );
  }
  return null;
}

CatalogShader? _shaderFrom(Object? json) {
  if (json
      case {
        'id': final String id,
        'kind': _shaderKind,
        'state': final String state,
        'name': final Map<String, dynamic> names,
      }
      when id.startsWith(CatalogShader.idPrefix) &&
          names[CatalogLook.englishCode] is String) {
    final spec = ShaderSpec.fromJson(json);
    if (spec == null) return null;
    return CatalogShader(
      id: id,
      state: _stateFrom(state),
      names: _namesFrom(names),
      spec: spec,
    );
  }
  return null;
}

/// A state a newer build added keeps the effect in drafts and out of the
/// picker.
CatalogLookState _stateFrom(String name) =>
    CatalogLookState.values.asNameMap()[name] ?? .retired;

Map<String, String> _namesFrom(Map<String, dynamic> names) => {
  for (final MapEntry(:key, :value) in names.entries)
    if (value is String) key: value,
};
