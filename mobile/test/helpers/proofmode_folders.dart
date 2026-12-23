// ABOUTME: Writes the folders ProofMode makes for the files it proves
// ABOUTME: Shared by the tests that check which of them a cleanup deletes

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

/// The ProofMode folders of the current platform: in [documents] on iOS, below
/// [support] on Android.
class ProofModeFolders {
  const ProofModeFolders({required this.documents, required this.support});

  final Directory documents;
  final Directory support;

  static String hashOf(File file) =>
      sha256.convert(file.readAsBytesSync()).toString();

  /// The proof a clip stores for [file].
  static String proofOf(File file) => jsonEncode({'videoHash': hashOf(file)});

  /// Writes the folder ProofMode makes for [file].
  ///
  /// The app can be killed while ProofMode writes. A [cutShort] folder has the
  /// signature but not the record that names the file.
  Directory prove(File file, {bool cutShort = false}) {
    final hash = hashOf(file);
    final isAndroid = defaultTargetPlatform == TargetPlatform.android;
    final folder = Directory(
      isAndroid
          ? p.join(support.path, 'proofmode', hash)
          : p.join(documents.path, hash),
    )..createSync(recursive: true);
    File(p.join(folder.path, '$hash.asc')).writeAsStringSync('signature');
    if (!cutShort) {
      File(p.join(folder.path, '$hash.proof.json')).writeAsStringSync(
        jsonEncode({
          'File Hash SHA256': hash,
          'File Path': isAndroid ? file.path : p.basename(file.path),
        }),
      );
    }
    return folder;
  }
}
