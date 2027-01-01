import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';

/// A key the tests trust, and one they do not.
final String trustedPrivateKey = '1' * 64;
final String trustedKey = getPublicKey(trustedPrivateKey);
final String otherPrivateKey = '2' * 64;

/// One effect of a catalog, as it is published.
Map<String, Object?> effectJson({
  String id = 'divine.remoteLook.sunset',
  int version = 1,
  String kind = 'lut33',
  String state = 'listed',
  Map<String, Object?> name = const {'en': 'Sunset', 'de': 'Sonnenuntergang'},
  String? tableHash,
}) => {
  'id': id,
  'version': version,
  'kind': kind,
  'state': state,
  'name': name,
  'file': {'sha256': tableHash ?? 'a' * 64, 'bytes': 100},
};

/// One shader effect of a catalog, as it is published.
Map<String, Object?> shaderJson({
  String id = 'divine.remoteShader.tide',
  String kind = 'shader1',
  String state = 'listed',
  Map<String, Object?> name = const {'en': 'Tide', 'de': 'Gezeiten'},
  Object? category = 'distort',
  Object? flashes = false,
  String? glslHash,
  String? metalHash,
  Object? settings = const [
    {
      'type': 'slider',
      'key': 'size',
      'label': 'size',
      'group': 'look',
      'unit': 'share',
      'default': 1,
      'min': 0.5,
      'max': 2,
    },
  ],
}) => {
  'id': id,
  'version': 1,
  'kind': kind,
  'state': state,
  'name': name,
  'category': category,
  'flashes': flashes,
  'glsl': {'sha256': glslHash ?? 'b' * 64, 'bytes': 100},
  'metal': {'sha256': metalHash ?? 'c' * 64, 'bytes': 100},
  'settings': ?settings,
};

/// One mix of a catalog, as it is published.
Map<String, Object?> mixJson({
  String id = 'divine.mix.newYear',
  String state = 'listed',
  Map<String, Object?> name = const {'en': 'New Year', 'de': 'Neujahr'},
  Object? effects = const [
    {'effect': 'glow', 'strength': 0.6},
    {'effect': 'divine.fireworks', 'strength': 1},
  ],
}) => {
  'id': id,
  'kind': 'mix1',
  'state': state,
  'name': name,
  'effects': effects,
};

/// The content of a catalog's event.
String catalogContent({
  int revision = 1,
  List<Object?>? effects,
  Object? shadersOffOn,
}) => jsonEncode({
  'revision': revision,
  'effects': effects ?? [effectJson()],
  'shadersOffOn': ?shadersOffOn,
});

/// The text of `catalog.json`, signed with [privateKey].
String signedCatalog({
  int revision = 1,
  List<Object?>? effects,
  Object? shadersOffOn,
  String? privateKey,
  int kind = EffectCatalog.eventKind,
  String identifier = EffectCatalog.eventIdentifier,
  void Function(Map<String, dynamic> json)? tamper,
}) {
  final key = privateKey ?? trustedPrivateKey;
  final event = Event(
    getPublicKey(key),
    kind,
    [
      ['d', identifier],
    ],
    catalogContent(
      revision: revision,
      effects: effects,
      shadersOffOn: shadersOffOn,
    ),
    createdAt: 1767052800,
  )..sign(key);
  final json = event.toJson();
  tamper?.call(json);
  return jsonEncode(json);
}

/// The start of a PNG [width] by [height] pixels large: all the repository
/// reads of a table.
Uint8List pngBytes({int width = 1089, int height = 33}) {
  final header = ByteData(8)
    ..setUint32(0, width)
    ..setUint32(4, height);
  return Uint8List.fromList([
    ...[0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a],
    ...[0, 0, 0, 13],
    ...ascii.encode('IHDR'),
    ...header.buffer.asUint8List(),
  ]);
}

/// The hash the catalog names [bytes] by.
String hashOf(List<int> bytes) => sha256.convert(bytes).toString();
