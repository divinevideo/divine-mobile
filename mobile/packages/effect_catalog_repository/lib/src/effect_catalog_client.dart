import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:effect_catalog_repository/src/catalog_file.dart';
import 'package:effect_catalog_repository/src/effect_catalog_exceptions.dart';
import 'package:http/http.dart' as http;

/// Downloads the files of the effect catalog, as they are: it checks neither
/// signature nor hash.
class EffectCatalogClient {
  /// Creates a client for the catalog published in the folder [baseUrl], an
  /// address without a slash at the end.
  ///
  /// A download that takes longer than [timeout] in all is given up.
  EffectCatalogClient({
    required String baseUrl,
    required http.Client httpClient,
    Duration timeout = const Duration(seconds: 20),
  }) : _baseUrl = baseUrl,
       _httpClient = httpClient,
       _timeout = timeout;

  /// The most a catalog may hold: thousands of looks.
  static const int maxCatalogBytes = 1024 * 1024;

  /// The most a color table may hold: its pixels, uncompressed.
  static const int maxTableBytes = 1089 * 33 * 4;

  final String _baseUrl;
  final http.Client _httpClient;
  final Duration _timeout;

  /// The text of the catalog's file.
  ///
  /// Throws an [EffectCatalogDownloadException] when it cannot be downloaded.
  Future<String> fetchCatalog() async => utf8.decode(
    await _download('catalog.json', maxBytes: maxCatalogBytes),
    allowMalformed: true,
  );

  /// The file of the color table with the hash [tableHash].
  ///
  /// Throws an [EffectCatalogDownloadException] when it cannot be downloaded.
  Future<Uint8List> fetchTable(String tableHash) =>
      _download('files/$tableHash.png', maxBytes: maxTableBytes);

  /// The [file] of a shader effect with the hash [hash].
  ///
  /// Throws an [EffectCatalogDownloadException] when it cannot be downloaded.
  Future<Uint8List> fetchFile(CatalogFile file, String hash) =>
      _download('files/${file.nameOf(hash)}', maxBytes: CatalogFile.maxBytes);

  Future<Uint8List> _download(String file, {required int maxBytes}) async {
    final ended = Completer<void>();
    try {
      return await _read(
        file,
        maxBytes: maxBytes,
        abortTrigger: ended.future,
      ).timeout(_timeout);
    } on EffectCatalogDownloadException {
      rethrow;
    } on Exception catch (error) {
      throw EffectCatalogDownloadException('$file: ${error.runtimeType}');
    } finally {
      // The timeout only stops the wait. This closes the connection too, which
      // a stalled or slow server would otherwise keep open.
      ended.complete();
    }
  }

  Future<Uint8List> _read(
    String file, {
    required int maxBytes,
    required Future<void> abortTrigger,
  }) async {
    final response = await _httpClient.send(
      http.AbortableRequest(
        'GET',
        Uri.parse('$_baseUrl/$file'),
        abortTrigger: abortTrigger,
      ),
    );
    if (response.statusCode != 200) {
      // An answer nobody listens to keeps its connection open.
      await response.stream.listen(null).cancel();
      throw EffectCatalogDownloadException(
        '$file: status ${response.statusCode}',
      );
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response.stream) {
      bytes.add(chunk);
      if (bytes.length > maxBytes) {
        throw EffectCatalogDownloadException('$file: over $maxBytes bytes');
      }
    }
    return bytes.takeBytes();
  }
}
