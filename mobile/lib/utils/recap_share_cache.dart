// ABOUTME: Gives each recap export a private temporary directory and expires old copies.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

Future<Directory> _recapShareRoot() async {
  final cache = await getTemporaryDirectory();
  return Directory(path.join(cache.path, 'divine-recap-shares'));
}

/// A distinct folder for a share that may be read after the share sheet closes.
Future<Directory> createRecapShareDirectory() async {
  final root = await _recapShareRoot();
  await root.create(recursive: true);
  await _removeExpiredExports(root);
  return root.createTemp('export-');
}

/// Prunes old share handoffs even if the user does not share another recap.
Future<void> pruneRecapShareCache() async {
  if (kIsWeb) return;
  final root = await _recapShareRoot();
  if (root.existsSync()) await _removeExpiredExports(root);
}

/// Deletes every recap export. Exports carry no owner, so removing any
/// account clears them all rather than leave a decrypted copy behind.
Future<void> clearRecapShareCache() async {
  if (kIsWeb) return;
  final root = await _recapShareRoot();
  if (root.existsSync()) await root.delete(recursive: true);
}

Future<void> _removeExpiredExports(Directory root) async {
  final cutoff = DateTime.now().subtract(const Duration(days: 1));
  await for (final entry in root.list(followLinks: false)) {
    try {
      if (entry is Directory && entry.statSync().modified.isBefore(cutoff)) {
        await entry.delete(recursive: true);
      }
    } on FileSystemException {
      // The OS may have evicted an old export already.
      continue;
    }
  }
}
