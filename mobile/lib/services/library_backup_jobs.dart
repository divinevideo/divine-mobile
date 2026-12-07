// ABOUTME: Runs the encryption of a library backup or restore on a background
// ABOUTME: isolate, reporting progress and allowing it to be cancelled.

import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:library_backup/library_backup.dart';
import 'package:openvine/models/library_backup_contents.dart';
import 'package:openvine/services/library_backup_archive.dart';
import 'package:openvine/services/library_backup_files.dart';

/// Thrown by [LibraryBackupJob.result] once the job was cancelled.
class LibraryBackupCancelledException implements Exception {
  /// Creates the exception.
  const LibraryBackupCancelledException();

  @override
  String toString() => 'LibraryBackupCancelledException';
}

/// A backup or restore running in the background.
abstract interface class LibraryBackupJob<T> {
  /// What the job returns, or its error. Throws
  /// [LibraryBackupCancelledException] after [cancel].
  Future<T> get result;

  /// Stops the job. Whatever it wrote so far is left for the caller to
  /// discard.
  void cancel();
}

/// A [LibraryBackupJob] running on its own isolate.
class _IsolateJob<T> implements LibraryBackupJob<T> {
  final Completer<T> _result = Completer<T>();
  Isolate? _isolate;
  bool _cancelled = false;

  @override
  Future<T> get result => _result.future;

  @override
  void cancel() {
    _cancelled = true;
    _isolate?.kill(priority: Isolate.immediate);
  }
}

/// Starts library backup jobs.
///
/// Pure-Dart encryption takes seconds per hundred megabytes, so the work runs
/// on its own isolate and the progress screen keeps animating.
class LibraryBackupJobs {
  /// Creates the runner, moving bytes with [files].
  const LibraryBackupJobs({
    LibraryBackupFiles files = const LibraryBackupFiles(),
  }) : _files = files;

  /// How often, in bytes of file content, progress is sent to the caller.
  static const int progressStepBytes = 512 * 1024;

  final LibraryBackupFiles _files;

  /// Writes [contents] to [location] as a backup for [ownerPubkey].
  LibraryBackupJob<void> write({
    required LibraryBackupContents contents,
    required LibraryBackupLocation location,
    required String ownerPubkey,
    required String appVersion,
    required LibraryBackupKey key,
    LibraryBackupProgress? onProgress,
  }) {
    final files = _files;
    return _start<void>((report) async {
      final output = await files.openWrite(location);
      try {
        await LibraryBackupArchive.write(
          contents: contents,
          sink: output.sink,
          ownerPubkey: ownerPubkey,
          appVersion: appVersion,
          key: key,
          onProgress: report,
        );
      } finally {
        await output.close();
      }
    }, onProgress);
  }

  /// Reads the backup at [location] and stages its files; see
  /// [LibraryBackupArchive.stage].
  LibraryBackupJob<StagedLibraryBackup> stage({
    required LibraryBackupLocation location,
    required String key,
    required String documentsPath,
    required String stagingPath,
    LibraryBackupProgress? onProgress,
  }) {
    final files = _files;
    return _start<StagedLibraryBackup>(
      (report) => LibraryBackupArchive.stage(
        source: files.openRead(location),
        key: key,
        documentsPath: documentsPath,
        stagingPath: stagingPath,
        onProgress: report,
      ),
      onProgress,
    );
  }

  /// Runs [work] on a new isolate. [work] must only capture values that can
  /// cross isolates.
  @visibleForTesting
  static LibraryBackupJob<T> runInWorker<T>(
    Future<T> Function(LibraryBackupProgress report) work, {
    LibraryBackupProgress? onProgress,
  }) => _start(work, onProgress);

  static LibraryBackupJob<T> _start<T>(
    Future<T> Function(LibraryBackupProgress report) work,
    LibraryBackupProgress? onProgress,
  ) {
    final job = _IsolateJob<T>();
    final port = ReceivePort();
    port.listen((message) {
      switch (message) {
        case (final int done, final int total):
          onProgress?.call(done, total);
        case _Done(:final value):
          port.close();
          job._result.complete(value as T);
        case _Failed(:final error, :final stackTrace):
          port.close();
          job._result.completeError(error, stackTrace);
        default:
          // The isolate exited without an answer: it was killed.
          port.close();
          if (!job._result.isCompleted) {
            job._result.completeError(const LibraryBackupCancelledException());
          }
      }
    });
    // Errors are handled by onError below.
    unawaited(
      Isolate.spawn<_Request<T>>(
        _run,
        _Request(port.sendPort, RootIsolateToken.instance, work),
        onExit: port.sendPort,
      ).then(
        (isolate) {
          job._isolate = isolate;
          if (job._cancelled) isolate.kill(priority: Isolate.immediate);
        },
        onError: (Object error, StackTrace stackTrace) {
          port.close();
          job._result.completeError(error, stackTrace);
        },
      ),
    );
    return job;
  }

  static Future<void> _run<T>(_Request<T> request) async {
    final token = request.token;
    if (token != null) {
      BackgroundIsolateBinaryMessenger.ensureInitialized(token);
    }
    var reported = -progressStepBytes;
    try {
      final value = await request.work((done, total) {
        if (done - reported < progressStepBytes && done != total) return;
        reported = done;
        request.port.send((done, total));
      });
      request.port.send(_Done(value));
    } catch (error, stackTrace) {
      final trace = StackTrace.fromString('$stackTrace');
      try {
        request.port.send(_Failed(error, trace));
      } catch (_) {
        // The error holds something that cannot cross isolates.
        request.port.send(_Failed(StateError('${error.runtimeType}'), trace));
      }
    }
  }
}

class _Request<T> {
  const _Request(this.port, this.token, this.work);

  final SendPort port;
  final RootIsolateToken? token;
  final Future<T> Function(LibraryBackupProgress report) work;
}

class _Done {
  const _Done(this.value);

  final Object? value;
}

class _Failed {
  const _Failed(this.error, this.stackTrace);

  final Object error;
  final StackTrace stackTrace;
}
