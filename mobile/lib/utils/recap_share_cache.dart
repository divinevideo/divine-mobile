// ABOUTME: Gives each recap export a private temporary directory and expires old copies.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

const _exportDirectoryPrefix = 'export-';
const _filenamePrefix = 'Divine-recap-';
const _extension = '.mp4';

Directory _recapShareRoot(Directory cache) =>
    Directory(path.join(cache.path, 'divine-recap-shares'));

// share_plus on Android copies each file into its FileProvider cache using
// the same basename and keeps that copy until the next share.
Directory _androidShareRoot(Directory cache) =>
    Directory(path.join(cache.path, 'share_plus'));

bool _isAndroidRecapCopy(FileSystemEntity entry) {
  final name = path.basename(entry.path);
  return entry is File &&
      name.startsWith('$_filenamePrefix$_exportDirectoryPrefix') &&
      name.endsWith(_extension);
}

/// Reserves a unique filename for a copy that may be read after sharing.
Future<File> createRecapShareFile() async {
  final cache = await getTemporaryDirectory();
  final root = _recapShareRoot(cache);
  await root.create(recursive: true);
  await _pruneExports(cache);
  final directory = await root.createTemp(_exportDirectoryPrefix);
  return File(
    path.join(
      directory.path,
      '$_filenamePrefix${path.basename(directory.path)}$_extension',
    ),
  );
}

/// Removes an export that was dismissed or could not be handed off.
Future<void> discardRecapShareFile(File file) async {
  await _deleteIfPresent(file.parent, recursive: true);
  if (defaultTargetPlatform == TargetPlatform.android) {
    final root = _androidShareRoot(await getTemporaryDirectory());
    await _deleteIfPresent(
      File(path.join(root.path, path.basename(file.path))),
    );
  }
}

/// Prunes old share handoffs even if the user does not share another recap.
Future<void> pruneRecapShareCache() async {
  if (kIsWeb) return;
  await _pruneExports(await getTemporaryDirectory());
}

Future<void> _pruneExports(Directory cache) async {
  final cutoff = DateTime.now().subtract(const Duration(days: 1));
  await Future.wait([
    _removeExports(
      _recapShareRoot(cache),
      (entry) => entry is Directory,
      before: cutoff,
    ),
    if (defaultTargetPlatform == TargetPlatform.android)
      _removeExports(
        _androidShareRoot(cache),
        _isAndroidRecapCopy,
        before: cutoff,
      ),
  ]);
}

/// Deletes the decrypted recap exports and their Android handoff copies.
/// Export names are anonymous, so removing an account clears all recap copies.
Future<void> clearRecapShareCache() async {
  if (kIsWeb) return;
  final cache = await getTemporaryDirectory();
  await Future.wait([
    _deleteIfPresent(_recapShareRoot(cache), recursive: true),
    if (defaultTargetPlatform == TargetPlatform.android)
      _removeExports(_androidShareRoot(cache), _isAndroidRecapCopy),
  ]);
}

Future<void> _removeExports(
  Directory root,
  bool Function(FileSystemEntity) matches, {
  DateTime? before,
}) async {
  try {
    await for (final entry in root.list(followLinks: false)) {
      if (!matches(entry)) continue;
      if (before == null || entry.statSync().modified.isBefore(before)) {
        await _deleteIfPresent(entry, recursive: entry is Directory);
      }
    }
  } on PathNotFoundException {
    // The OS or share plugin already removed the cache directory.
  }
}

Future<void> _deleteIfPresent(
  FileSystemEntity entry, {
  bool recursive = false,
}) async {
  try {
    await entry.delete(recursive: recursive);
  } on PathNotFoundException {
    // The OS or share plugin already removed the file.
  }
}
