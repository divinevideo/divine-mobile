// ABOUTME: Reads the effect catalog as it is published right now, past every
// ABOUTME: cache on the way.

import 'dart:convert';
import 'dart:typed_data';

import 'package:effect_catalog_repository/effect_catalog_format.dart';
import 'package:http/http.dart' as http;
import 'package:nostr_sdk/event.dart';

import 'effect_sources.dart';

/// The longest one request may take.
const requestTimeout = Duration(seconds: 60);

/// The catalog the app downloads today.
class PublishedCatalog {
  PublishedCatalog._({
    required this.source,
    required this.signer,
    required this.content,
    required this.revision,
    required this.effects,
    required this.shadersOffOn,
  });

  /// Reads [source], the text of `catalog.json`, whoever signed it.
  ///
  /// Throws an [EffectCatalogRejectedException] when the app would not take it
  /// from any signer.
  factory PublishedCatalog.parse(String source) {
    final String signer;
    try {
      final json = jsonDecode(source) as Map<String, dynamic>;
      signer = json['pubkey'] as String;
    } on Object {
      throw const EffectCatalogRejectedException(.malformed);
    }
    final catalog = EffectCatalog.fromSignedEvent(
      source,
      trustedKeys: {signer},
    );
    final content = Event.fromJson(jsonDecode(source) as Map<String, dynamic>)
        .content;
    final json = jsonDecode(content) as Map<String, dynamic>;
    return PublishedCatalog._(
      source: source,
      signer: signer,
      content: content,
      revision: catalog.revision,
      effects: [
        for (final effect in json['effects'] as List<dynamic>)
          if (effect is Map<String, dynamic>) effect,
      ],
      shadersOffOn: [
        ...?(json['shadersOffOn'] as List<dynamic>?)?.whereType<String>(),
      ],
    );
  }

  final String source;

  /// The public key it is signed with, in hex.
  final String signer;

  /// The content of its event.
  final String content;

  final int revision;

  /// Its effects as they stand there, also those of a kind this checkout does
  /// not know.
  final List<Map<String, dynamic>> effects;

  /// The platforms no shader effect is drawn on.
  final List<String> shadersOffOn;
}

/// The folder the app downloads the catalog and its files from.
class PublishedFolder {
  PublishedFolder(this.baseUrl, this._client);

  /// Its address, without a slash at the end.
  final String baseUrl;

  final http.Client _client;

  /// The catalog in it, or `null` when there is none yet.
  Future<PublishedCatalog?> catalog() async {
    final bytes = await fetchFresh('catalog.json');
    if (bytes == null) return null;
    try {
      return PublishedCatalog.parse(utf8.decode(bytes, allowMalformed: true));
    } on EffectCatalogRejectedException catch (error) {
      throw CatalogProblems.single(
        'The published catalog cannot be read: $error',
      );
    }
  }

  /// [file] as the server has it now, or `null` when it has none.
  ///
  /// Asks with a query nobody used before. The plain address may answer from a
  /// cache, and asking it for a file that is not there yet would leave that
  /// answer in the cache for the app.
  Future<Uint8List?> fetchFresh(String file) async {
    final address = Uri.parse('$baseUrl/$file').replace(
      queryParameters: {'fresh': '${DateTime.now().microsecondsSinceEpoch}'},
    );
    final response = await _client.get(address).timeout(requestTimeout);
    return switch (response.statusCode) {
      200 => response.bodyBytes,
      404 => null,
      final status => throw CatalogProblems.single(
        '$address: status $status',
      ),
    };
  }
}

/// A file an effect of the catalog names by its hash.
class CatalogAsset {
  /// The color table with [hash].
  const CatalogAsset.table(this.hash) : text = null;

  /// The shader text with [hash].
  const CatalogAsset.text(CatalogFile this.text, this.hash);

  final String hash;

  /// Which text of a shader effect it is, or `null` for a color table.
  final CatalogFile? text;

  String get name => text?.nameOf(hash) ?? '$hash.png';

  /// Where it sits in the folder.
  String get path => 'files/$name';

  String get contentType =>
      text == null ? 'image/png' : 'text/plain; charset=utf-8';

  /// Downloads it the way the app does.
  Future<Uint8List> fetchWith(EffectCatalogClient client) => switch (text) {
    null => client.fetchTable(hash),
    final text => client.fetchFile(text, hash),
  };
}

/// The files [effect] of the catalog names.
List<CatalogAsset> assetsOf(Map<String, dynamic>? effect) => [
  if (effect?['file']
      case {
        'sha256': final String hash,
      }
      when isLookTableHash(hash))
    CatalogAsset.table(hash),
  for (final text in CatalogFile.values)
    if (effect?[text.name]
        case {
          'sha256': final String hash,
        }
        when isCatalogFileHash(hash))
      CatalogAsset.text(text, hash),
];
