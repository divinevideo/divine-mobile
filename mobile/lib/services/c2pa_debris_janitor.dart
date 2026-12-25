// ABOUTME: Removes stale files left by legacy C2PA signing: empty failed
// ABOUTME: outputs and the unsigned `.old` originals older builds kept.

import 'dart:io';

import 'package:flutter/foundation.dart' show compute, kIsWeb;
import 'package:path/path.dart' as p;
import 'package:unified_logger/unified_logger.dart';

typedef _C2paSweepRequest = ({
  String directoryPath,
  int cutoffEpochMs,
});

typedef _C2paSweepResult = ({
  int deletedCount,
  int freedBytes,
  List<String> failedPaths,
  String? listError,
});

_C2paSweepResult _sweepC2paDirectory(_C2paSweepRequest request) {
  final directory = Directory(request.directoryPath);
  final cutoff = DateTime.fromMillisecondsSinceEpoch(request.cutoffEpochMs);
  var deletedCount = 0;
  var freedBytes = 0;
  final failedPaths = <String>[];

  try {
    for (final entity in directory.listSync(followLinks: false)) {
      if (entity is! File) continue;
      final name = p.basename(entity.path);
      final isFailedOutput = C2paDebrisJanitor._debrisName.hasMatch(name);
      if (!isFailedOutput &&
          !C2paDebrisJanitor._unsignedOriginalName.hasMatch(name)) {
        continue;
      }

      try {
        final stat = entity.statSync();
        if (stat.type != FileSystemEntityType.file) continue;
        if (isFailedOutput && stat.size != 0) continue;
        if (!stat.modified.isBefore(cutoff)) continue;
        if (!isFailedOutput &&
            !C2paDebrisJanitor.isRedundantUnsignedOriginal(entity)) {
          continue;
        }

        entity.deleteSync();
        deletedCount++;
        freedBytes += stat.size;
      } on Object {
        failedPaths.add(entity.path);
      }
    }
  } on Object catch (error) {
    return (
      deletedCount: deletedCount,
      freedBytes: freedBytes,
      failedPaths: failedPaths,
      listError: '$error',
    );
  }

  return (
    deletedCount: deletedCount,
    freedBytes: freedBytes,
    failedPaths: failedPaths,
    listError: null,
  );
}

/// Best-effort cleanup for files C2PA signing left behind.
abstract final class C2paDebrisJanitor {
  /// Files newer than this may still belong to an active signing operation.
  static const staleDebrisAge = Duration(hours: 1);

  static final RegExp _debrisName = RegExp(r'^c2pa_signed_[0-9]+\.mp4$');

  static final RegExp _unsignedOriginalName = RegExp(
    r'.\.(mp4|mov|m4v)\.old$',
    caseSensitive: false,
  );

  /// Whether [file] is the unsigned original of a signed video, such as
  /// `VID_<timestamp>.mp4.old`, whose signed replacement sits beside it.
  ///
  /// Builds up to 1.0.19 replaced a recording with two renames: the original
  /// to `<name>.old`, then the signed copy to `<name>`. They never deleted the
  /// `.old` file, so after a completed replacement it is a full-size duplicate
  /// nothing reads. A failure between the two renames was not rolled back and
  /// left the `.old` file as the only copy of the recording, so one whose
  /// replacement is missing or empty is never redundant.
  static bool isRedundantUnsignedOriginal(File file) {
    if (!_unsignedOriginalName.hasMatch(p.basename(file.path))) return false;
    try {
      final replacement = File(p.withoutExtension(file.path)).statSync();
      return replacement.type == FileSystemEntityType.file &&
          replacement.size > 0;
    } on Object {
      // A replacement we cannot inspect does not prove the original redundant.
      return false;
    }
  }

  /// Deletes stale signing debris directly inside [directory]: empty
  /// `c2pa_signed_<ms>.mp4` destinations of failed signs, and the unsigned
  /// originals described at [isRedundantUnsignedOriginal].
  ///
  /// This is intentionally non-recursive and best-effort: inaccessible files
  /// are retried on a later launch, and filesystem failures never reach the
  /// startup coordinator.
  static void deleteStaleDebris(
    Directory directory, {
    DateTime? now,
    Duration staleAge = staleDebrisAge,
  }) {
    final cutoff = (now ?? DateTime.now()).subtract(staleAge);
    final result = _sweepC2paDirectory((
      directoryPath: directory.path,
      cutoffEpochMs: cutoff.millisecondsSinceEpoch,
    ));
    _logSweepResult(directory.path, result);
  }

  /// Runs [deleteStaleDebris] on a background isolate so scanning Documents
  /// and Temporary directories during startup never blocks UI frames.
  static Future<void> deleteStaleDebrisInBackground(
    Directory directory, {
    DateTime? now,
    Duration staleAge = staleDebrisAge,
  }) async {
    final cutoff = (now ?? DateTime.now()).subtract(staleAge);
    final request = (
      directoryPath: directory.path,
      cutoffEpochMs: cutoff.millisecondsSinceEpoch,
    );
    final result = !kIsWeb && IOOverrides.current == null
        ? await compute(_sweepC2paDirectory, request)
        : _sweepC2paDirectory(request);
    _logSweepResult(directory.path, result);
  }

  static void _logSweepResult(String directoryPath, _C2paSweepResult result) {
    for (final failedPath in result.failedPaths) {
      Log.debug(
        'Could not remove C2PA signing debris at $failedPath',
        name: 'C2paDebrisJanitor',
        category: LogCategory.video,
      );
    }
    if (result.listError != null) {
      Log.warning(
        'Could not list $directoryPath while sweeping C2PA signing debris: '
        '${result.listError}',
        name: 'C2paDebrisJanitor',
        category: LogCategory.video,
      );
    }
    if (result.deletedCount > 0) {
      Log.info(
        'Removed ${result.deletedCount} stale C2PA signing file(s), '
        '${result.freedBytes} bytes, from $directoryPath',
        name: 'C2paDebrisJanitor',
        category: LogCategory.video,
      );
    }
  }
}
