import 'dart:typed_data';

/// The files a shader effect of the catalog is made of, each named by its
/// SHA-256 hash.
enum CatalogFile {
  /// The shader text Android draws with.
  glsl('glsl'),

  /// The shader text iOS and macOS draw with.
  metal('metal');

  const CatalogFile(this.extension);

  /// The most a shader text may hold; the longest one in the app has a
  /// quarter of it.
  static const int maxBytes = 64 * 1024;

  /// What its name ends with.
  final String extension;

  /// The name of the file with [hash], in the catalog's folder and on the
  /// device.
  String nameOf(String hash) => '$hash.$extension';

  /// Whether [bytes] can be such a file. The hash already says that Divine
  /// published them, so this only catches the wrong file.
  static bool accepts(Uint8List bytes) =>
      bytes.isNotEmpty && !bytes.contains(0);
}

final _hashPattern = RegExp(r'^[0-9a-f]{64}$');

/// Whether [value] is a SHA-256 hash as the catalog writes it: a draft can
/// carry any text in its place, and it becomes a file name.
bool isCatalogFileHash(Object? value) =>
    value is String && _hashPattern.hasMatch(value);
