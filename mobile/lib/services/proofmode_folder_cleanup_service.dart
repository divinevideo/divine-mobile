// ABOUTME: Finds and deletes the ProofMode folders of files being deleted
// ABOUTME: Keeps a folder that a file still on disk needs

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter/foundation.dart';
import 'package:openvine/utils/path_resolver.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:unified_logger/unified_logger.dart';

/// Finds and deletes the ProofMode folders of media files that are being
/// deleted.
///
/// ProofMode makes a folder for each file it proves, named by the SHA-256 of
/// the file's bytes at that moment. Signing a file changes its bytes, so one
/// file can have several folders, and none has to match its current bytes. A
/// folder is therefore found by the file name recorded in it, or by a hash
/// that a clip or draft remembers.
///
/// A folder names no file when the app was stopped while ProofMode wrote it.
/// Only while there is such a folder are the files that go hashed: that takes
/// seconds for a long video. A file that stays is hashed when it can be a copy
/// of one whose folder was found: when it is as long, or when that file is gone
/// already and its length is unknown.
class ProofModeFolderCleanupService {
  static const _androidRootName = 'proofmode';

  /// The paths of the ProofMode folders that go when [filePaths] go.
  ///
  /// Call it before the files are deleted: some folders can only be found by
  /// the bytes of their file. [proofsByFileName] holds the proofs, as JSON,
  /// that clips and drafts store for these files.
  ///
  /// A folder is left out while the file it names is still there, or while
  /// there is a copy of the file being deleted, because proving the copy reads
  /// the same folder. That holds for a file that is gone already too: a cleanup
  /// that was interrupted keeps the folders it kept the first time.
  ///
  /// [filePaths] can also hold folders that [deleteFolders] could not delete.
  ///
  /// Never throws. A search that fails is logged and returns `null`.
  static Future<Set<String>?> findFoldersOf(
    Set<String> filePaths, {
    Map<String, String> proofsByFileName = const {},
  }) async {
    if (filePaths.isEmpty) return const {};
    try {
      final root = await _root();
      if (root == null || !Directory(root).existsSync()) return const {};
      final documentsPath = await getDocumentsPath();
      return await Isolate.run(
        () => _FolderSearch(
          root: root,
          documentsPath: documentsPath,
          filePaths: filePaths,
          proofsByFileName: proofsByFileName,
        ).run(),
      );
    } catch (error) {
      _warn('Failed to find ProofMode folders: $error');
      return null;
    }
  }

  /// Deletes the folders at [folderPaths], as [findFoldersOf] returns them.
  ///
  /// Never throws. A folder that cannot be deleted is logged and returned.
  static Future<Set<String>> deleteFolders(Set<String> folderPaths) async {
    final undeleted = <String>{};
    var deletedCount = 0;
    for (final path in folderPaths) {
      try {
        await Directory(path).delete(recursive: true);
        deletedCount++;
      } on PathNotFoundException {
        // Another cleanup deleted it first.
      } on FileSystemException catch (error) {
        _warn('Failed to delete a ProofMode folder: $error');
        undeleted.add(path);
      }
    }
    if (deletedCount > 0) {
      Log.info(
        '🗑️ Deleted $deletedCount ProofMode folder(s)',
        name: 'ProofModeFolderCleanupService',
        category: LogCategory.video,
      );
    }
    return undeleted;
  }

  static void _warn(String message) => Log.warning(
    '⚠️ $message',
    name: 'ProofModeFolderCleanupService',
    category: LogCategory.video,
  );

  /// Where ProofMode keeps its folders, or `null` where it does not run.
  static Future<String?> _root() async {
    if (kIsWeb) return null;
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS => await getDocumentsPath(),
      // Asking ProofMode for a folder's path would create the folder.
      TargetPlatform.android => p.join(
        (await getApplicationSupportDirectory()).path,
        _androidRootName,
      ),
      _ => null,
    };
  }
}

/// One search. It reads a record per folder and can hash whole videos, so it
/// runs on a background isolate.
class _FolderSearch {
  _FolderSearch({
    required this.root,
    required this.documentsPath,
    required this.filePaths,
    required this.proofsByFileName,
  });

  static const _recordSuffix = '.proof.json';
  static const _filePathKey = 'File Path';
  static const _proofHashKey = 'videoHash';
  static final _folderName = RegExp(r'^[0-9a-f]{64}$');

  final String root;
  final String documentsPath;
  final Set<String> filePaths;
  final Map<String, String> proofsByFileName;

  /// The names of the files that go. A path that leads nowhere is not one:
  /// its file can be in [documentsPath] and stay.
  late final Set<String> _goingFileNames = {
    for (final path in filePaths)
      if (_lengthOf(path) != null) p.basename(path),
  };

  /// Every folder in [root], with the name of the file it was made for.
  late final Map<String, String?> _fileNameByFolder = {
    for (final entry in Directory(root).listSync(followLinks: false))
      if (entry is Directory && _folderName.hasMatch(p.basename(entry.path)))
        p.basename(entry.path): _recordedFileName(entry.path),
  };

  late final Map<String, Set<String>> _foldersByFileName = () {
    final folders = <String, Set<String>>{};
    for (final MapEntry(key: folder, value: name)
        in _fileNameByFolder.entries) {
      if (name != null) (folders[name] ??= {}).add(folder);
    }
    return folders;
  }();

  late final bool _hasNamelessFolder = _fileNameByFolder.containsValue(null);

  Future<Set<String>> run() async {
    final folders = <String>{};
    final lengths = <int?>{};
    for (final path in filePaths) {
      final own = await _foldersOf(path);
      if (own.isEmpty) continue;
      folders.addAll(own);
      lengths.add(_lengthOf(path));
    }
    if (folders.isNotEmpty) folders.removeAll(await _hashesOfCopies(lengths));
    return {for (final folder in folders) p.join(root, folder)};
  }

  Future<Set<String>> _foldersOf(String path) async {
    final name = p.basename(path);
    return {
      if (p.equals(p.dirname(path), root)) name,
      ...?_foldersByFileName[name],
      if (proofsByFileName[name] case final proof?)
        ?_stringIn(proof, _proofHashKey),
      if (_hasNamelessFolder) ?await _sha256Of(path),
    }.where(_isUnclaimed).toSet();
  }

  /// Whether [folder] exists and the file it names is gone, going or unknown.
  bool _isUnclaimed(String folder) {
    if (!_fileNameByFolder.containsKey(folder)) return false;
    final name = _fileNameByFolder[folder];
    return name == null ||
        _goingFileNames.contains(name) ||
        !File(p.join(documentsPath, name)).existsSync();
  }

  /// The hashes of the files that stay and have one of [lengths], or of all
  /// files that stay when a length is `null`, because that file is gone.
  Future<Set<String>> _hashesOfCopies(Set<int?> lengths) async => {
    for (final entry in Directory(documentsPath).listSync(followLinks: false))
      if (entry is File &&
          !_goingFileNames.contains(p.basename(entry.path)) &&
          (lengths.contains(null) || lengths.contains(_lengthOf(entry.path))))
        ?await _sha256Of(entry.path),
  };

  /// The file name recorded in the folder at [folderPath], or `null` when the
  /// app was stopped before ProofMode wrote it.
  static String? _recordedFileName(String folderPath) {
    final record = File(
      p.join(folderPath, '${p.basename(folderPath)}$_recordSuffix'),
    );
    try {
      final path = _stringIn(record.readAsStringSync(), _filePathKey);
      return path == null ? null : p.basename(path);
    } on FileSystemException {
      // Without a record, the folder's hash can still match a file.
      return null;
    }
  }

  /// The text at [key] in [json], or `null` when it is missing or damaged.
  static String? _stringIn(String json, String key) {
    try {
      final decoded = jsonDecode(json);
      final value = decoded is Map ? decoded[key] : null;
      return value is String && value.isNotEmpty ? value : null;
    } on FormatException {
      return null;
    }
  }

  static int? _lengthOf(String path) {
    final stat = FileStat.statSync(path);
    return stat.type == FileSystemEntityType.file ? stat.size : null;
  }

  static Future<String?> _sha256Of(String path) async {
    try {
      final digest = await crypto.sha256.bind(File(path).openRead()).first;
      return '$digest';
    } on FileSystemException {
      // A file that is gone or unreadable matches no folder by its bytes.
      return null;
    }
  }
}
