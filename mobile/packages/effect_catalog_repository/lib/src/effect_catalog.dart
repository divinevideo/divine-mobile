import 'dart:convert';

import 'package:effect_catalog_repository/src/catalog_entry.dart';
import 'package:effect_catalog_repository/src/catalog_file.dart';
import 'package:effect_catalog_repository/src/catalog_look.dart';
import 'package:effect_catalog_repository/src/catalog_mix.dart';
import 'package:effect_catalog_repository/src/catalog_shader.dart';
import 'package:effect_catalog_repository/src/effect_catalog_exceptions.dart';
import 'package:effect_catalog_repository/src/shader_spec.dart';
import 'package:equatable/equatable.dart';
import 'package:nostr_sdk/event.dart';

/// The looks, mixes and shader effects Divine publishes without an app release.
class EffectCatalog extends Equatable {
  /// Creates a catalog.
  const EffectCatalog({
    required this.revision,
    required this.looks,
    this.mixes = const [],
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
      final entries = <CatalogEntry>[];
      final otherBlockedIds = <String>{};
      for (final effect in json['effects'] as List<dynamic>) {
        if (catalogEntryFrom(effect) case final entry?) {
          entries.add(entry);
        } else if (blockedIdFrom(effect) case final id?) {
          otherBlockedIds.add(id);
        }
      }
      return EffectCatalog(
        revision: json['revision'] as int,
        looks: List.unmodifiable(entries.whereType<CatalogLook>()),
        mixes: List.unmodifiable(entries.whereType<CatalogMix>()),
        shaders: List.unmodifiable(entries.whereType<CatalogShader>()),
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

  /// Its mixes, in the order the effect styles show them.
  final List<CatalogMix> mixes;

  /// Its shader effects, in picker order.
  final List<CatalogShader> shaders;

  /// The ids of the blocked effects this build cannot read the rest of, so they
  /// are not among [looks], [mixes] or [shaders]. A draft can hold one from the
  /// time it could.
  final Set<String> otherBlockedIds;

  /// The platforms shader effects can be switched off on, as `dart:io` names
  /// them: the ones the app draws effects on.
  static const shaderPlatforms = {'android', 'ios', 'macos'};

  /// Whether nothing draws a shader effect on this platform, not even one
  /// this catalog does not name.
  final bool areShadersOff;

  /// The looks the effects picker offers, in its order.
  List<CatalogLook> get listedLooks => [
    for (final look in looks)
      if (look.state == CatalogEntryState.listed) look,
  ];

  /// The mixes the effect styles offer, in their order. One of them can still
  /// name an effect this build does not have.
  List<CatalogMix> get listedMixes => [
    for (final mix in mixes)
      if (mix.state == CatalogEntryState.listed) mix,
  ];

  /// The ids of the looks nothing draws any more.
  Set<String> get blockedLooks => {
    ...otherBlockedIds,
    for (final look in looks)
      if (look.state == CatalogEntryState.blocked) look.id,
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
        if (shader.state == CatalogEntryState.listed) shader,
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
      lookById(id)?.state == CatalogEntryState.blocked ||
      shaderById(id)?.state == CatalogEntryState.blocked;

  /// Whether the catalog blocks a shader effect with the text [hash] names,
  /// and so the text itself, whatever effect uses it.
  bool isTextBlocked(String? hash) => shaders.any(
    (shader) =>
        shader.state == CatalogEntryState.blocked &&
        (shader.spec.glslHash == hash || shader.spec.metalHash == hash),
  );

  @override
  List<Object?> get props => [
    revision,
    looks,
    mixes,
    shaders,
    otherBlockedIds,
    areShadersOff,
  ];
}

/// The kind of an effect that is a color look with a table of 33 points a
/// side.
const _lookKind = 'lut33';

/// The kind of a mix: a list of effects, each with nothing but a strength. A
/// mix that also sets something else needs a kind of its own, as this build
/// would draw it without.
const _mixKind = 'mix1';

/// The kind of an effect that is one shader over the current frame.
const _shaderKind = 'shader1';

/// How the catalog writes [CatalogEntryState.blocked].
const _blockedState = 'blocked';

/// Whether [value] can be the hash of a color table; see [isCatalogFileHash].
bool isLookTableHash(Object? value) => isCatalogFileHash(value);

/// Reads one effect of the catalog, or returns `null` for one of a kind this
/// build does not know and for one it cannot read.
CatalogEntry? catalogEntryFrom(Object? json) {
  if (json case {
    'id': final String id,
    'kind': final String kind,
    'state': final String state,
    'name': final Map<String, dynamic> names,
  } when names[CatalogEntry.englishCode] is String) {
    final entry = (
      id: id,
      // A state a newer build added keeps the entry in drafts and offers it
      // to nobody.
      state:
          CatalogEntryState.values.asNameMap()[state] ??
          CatalogEntryState.retired,
      names: {
        for (final MapEntry(:key, :value) in names.entries)
          if (value is String) key: value,
      },
    );
    return switch (kind) {
      _lookKind => _lookFrom(entry, json),
      _mixKind => _mixFrom(entry, json),
      _shaderKind => _shaderFrom(entry, json),
      _ => null,
    };
  }
  return null;
}

/// The id of an effect the catalog blocks, which needs nothing but the id and
/// the state, or `null` for one it does not block.
String? blockedIdFrom(Object? json) => switch (json) {
  {'id': final String id, 'state': _blockedState} => id,
  _ => null,
};

/// What [catalogEntryFrom] reads of every entry.
typedef _EntryFields = ({
  String id,
  CatalogEntryState state,
  Map<String, String> names,
});

CatalogLook? _lookFrom(_EntryFields entry, Map<dynamic, dynamic> json) {
  if (json
      case {
        'version': final int version,
        'file': {'sha256': final String tableHash},
      }
      when entry.id.startsWith(CatalogLook.idPrefix) &&
          isLookTableHash(tableHash)) {
    return CatalogLook(
      id: entry.id,
      version: version,
      state: entry.state,
      names: entry.names,
      tableHash: tableHash,
    );
  }
  return null;
}

CatalogShader? _shaderFrom(_EntryFields entry, Map<dynamic, dynamic> json) {
  if (!entry.id.startsWith(CatalogShader.idPrefix)) return null;
  final spec = ShaderSpec.fromJson(json);
  if (spec == null) return null;
  return CatalogShader(
    id: entry.id,
    state: entry.state,
    names: entry.names,
    spec: spec,
  );
}

/// Reads a mix. One effect it cannot read costs the whole mix, which would
/// look different without it.
CatalogMix? _mixFrom(_EntryFields entry, Map<dynamic, dynamic> json) {
  if (json case {
    'effects': final List<dynamic> list,
  } when entry.id.startsWith(CatalogMix.idPrefix) && list.isNotEmpty) {
    final effects = [for (final effect in list) ?_mixEffectFrom(effect)];
    if (effects.length != list.length) return null;
    return CatalogMix(
      id: entry.id,
      state: entry.state,
      names: entry.names,
      effects: List.unmodifiable(effects),
    );
  }
  return null;
}

CatalogMixEffect? _mixEffectFrom(Object? json) {
  if (json case {
    'effect': final String name,
    'strength': final num strength,
  } when strength >= 0 && strength <= 1) {
    return CatalogMixEffect(name: name, strength: strength.toDouble());
  }
  return null;
}
