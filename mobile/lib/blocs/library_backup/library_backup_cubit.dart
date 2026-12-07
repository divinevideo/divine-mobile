// ABOUTME: Drives backing up the clip library to one file and restoring it,
// ABOUTME: from picking the file to the progress of the background isolate.

import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:library_backup/library_backup.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/library_backup/library_backup_state.dart';
import 'package:openvine/models/library_backup_contents.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/services/library_backup_archive.dart';
import 'package:openvine/services/library_backup_files.dart';
import 'package:openvine/services/library_backup_jobs.dart';
import 'package:openvine/services/library_backup_service.dart';
import 'package:unified_logger/unified_logger.dart';

export 'package:openvine/blocs/library_backup/library_backup_state.dart';

/// Keeps the display awake while [enabled], so a long backup is not
/// suspended with the screen.
typedef LibraryBackupScreenAwake = Future<void> Function({
  required bool enabled,
});

/// Backs up the clip library and drafts to one encrypted file, and restores
/// such a file into the library.
class LibraryBackupCubit extends Cubit<LibraryBackupState>
    with CloseGuardedEmit<LibraryBackupState> {
  /// Creates the cubit.
  LibraryBackupCubit({
    required LibraryBackupService service,
    required String appVersion,
    LibraryBackupFiles files = const LibraryBackupFiles(),
    LibraryBackupJobs jobs = const LibraryBackupJobs(),
    LibraryBackupScreenAwake? keepScreenAwake,
    DateTime Function() now = DateTime.now,
  }) : _service = service,
       _appVersion = appVersion,
       _files = files,
       _jobs = jobs,
       _keepScreenAwake = keepScreenAwake,
       _now = now,
       super(const LibraryBackupState());

  final LibraryBackupService _service;
  final String _appVersion;
  final LibraryBackupFiles _files;
  final LibraryBackupJobs _jobs;
  final LibraryBackupScreenAwake? _keepScreenAwake;
  final DateTime Function() _now;

  /// The job on the background isolate, held only so [cancel] and [close]
  /// can stop it. It is a resource like a stream subscription, not state the
  /// screen shows.
  LibraryBackupJob<Object?>? _running;

  /// Backs up the library to a file the user picks where to keep.
  ///
  /// The clips are prepared first: the app's own unsigned ones are signed,
  /// and every clip's content credentials are checked, in the library and
  /// in the drafts. When some clips or drafts cannot go into the backup, it
  /// stops at [LibraryBackupStatus.reviewing] to name them, and [backUpRest]
  /// goes on without them.
  Future<void> backUp() async {
    if (state.isBusy) return;
    emitIfOpen(const LibraryBackupState(status: LibraryBackupStatus.preparing));
    await _setScreenAwake(enabled: true);
    try {
      final collection = await _service.collect();
      final contents = collection.contents;
      if (collection.leavesOutAny) {
        emitIfOpen(
          LibraryBackupState(
            status: LibraryBackupStatus.reviewing,
            clipCount: contents.clipCount,
            draftCount: contents.draftCount,
            leftOut: collection.leftOut,
            leftOutDrafts: collection.leftOutDrafts,
            pendingContents: contents,
          ),
        );
        return;
      }
      if (contents.isEmpty) {
        emitIfOpen(
          const LibraryBackupState(
            status: LibraryBackupStatus.failed,
            failure: LibraryBackupFailure.nothingToBackUp,
          ),
        );
        return;
      }
      await _write(contents, leftOut: const [], leftOutDrafts: const []);
    } catch (error, stackTrace) {
      _fail(error, stackTrace, site: 'backUp');
    } finally {
      await _setScreenAwake(enabled: false);
    }
  }

  /// Backs up what [backUp] prepared, without the clips and drafts it named.
  Future<void> backUpRest() async {
    final contents = state.pendingContents;
    if (state.status != LibraryBackupStatus.reviewing ||
        contents == null ||
        contents.isEmpty) {
      return;
    }
    final leftOut = state.leftOut;
    final leftOutDrafts = state.leftOutDrafts;
    // Busy from here on, so a second tap does not ask for a place twice.
    emitIfOpen(state.copyWith(status: LibraryBackupStatus.preparing));
    await _setScreenAwake(enabled: true);
    try {
      await _write(contents, leftOut: leftOut, leftOutDrafts: leftOutDrafts);
    } finally {
      await _setScreenAwake(enabled: false);
    }
  }

  /// Asks where to save [contents] and writes it there.
  Future<void> _write(
    LibraryBackupContents contents, {
    required List<LibraryBackupLeftOutClip> leftOut,
    required List<LibraryBackupLeftOutDraft> leftOutDrafts,
  }) async {
    LibraryBackupLocation? location;
    try {
      final key = await _service.newKey();
      location = await _files.createExport(_fileName());
      if (location == null) {
        emitIfOpen(const LibraryBackupState());
        return;
      }
      emitIfOpen(
        LibraryBackupState(
          status: LibraryBackupStatus.writing,
          totalBytes: contents.totalBytes,
          clipCount: contents.clipCount,
          draftCount: contents.draftCount,
          leftOut: leftOut,
          leftOutDrafts: leftOutDrafts,
        ),
      );
      final job = _jobs.write(
        contents: contents,
        location: location,
        ownerPubkey: _service.ownerPubkey,
        appVersion: _appVersion,
        key: key,
        onProgress: _onProgress,
      );
      _running = job;
      await job.result;
      _running = null;
      final kept = await _files.finishExport(location);
      emitIfOpen(
        kept
            ? state.copyWith(
                status: LibraryBackupStatus.saved,
                doneBytes: contents.totalBytes,
              )
            : const LibraryBackupState(),
      );
    } on LibraryBackupCancelledException {
      _running = null;
      await _discard(location);
      emitIfOpen(const LibraryBackupState());
    } catch (error, stackTrace) {
      _running = null;
      await _discard(location);
      _fail(error, stackTrace, site: 'backUp');
    }
  }

  /// Restores a backup file the user picks into the library.
  Future<void> restore() async {
    if (state.isBusy) return;
    final LibraryBackupImportSource? source;
    try {
      source = await _files.pickImport();
    } catch (error, stackTrace) {
      _fail(error, stackTrace, site: 'pickImport');
      return;
    }
    if (source == null) return;

    emitIfOpen(const LibraryBackupState(status: LibraryBackupStatus.reading));
    await _setScreenAwake(enabled: true);
    final location = source.location;
    try {
      await _service.deleteStaleStaging();
      final header = await LibraryBackupArchive.readHeader(
        _files.openRead(location),
      );
      final key = await _service.unwrapKey(header);
      emitIfOpen(
        const LibraryBackupState(status: LibraryBackupStatus.restoring),
      );
      final job = _jobs.stage(
        location: location,
        key: key,
        documentsPath: _service.documentsPath,
        stagingPath: _service.newStagingPath(),
        onProgress: _onProgress,
      );
      _running = job;
      final staged = await job.result;
      _running = null;
      final result = await _service.restore(staged);
      emitIfOpen(
        state.copyWith(
          status: LibraryBackupStatus.restored,
          restoreResult: result,
        ),
      );
    } on LibraryBackupCancelledException {
      _running = null;
      await _service.deleteStaleStaging();
      emitIfOpen(const LibraryBackupState());
    } catch (error, stackTrace) {
      _running = null;
      await _service.deleteStaleStaging();
      _fail(error, stackTrace, site: 'restore');
    } finally {
      await _release(location);
      await _setScreenAwake(enabled: false);
    }
  }

  /// Stops the backup or restore while its file is being written or read.
  void cancel() => _running?.cancel();

  /// Returns to the start after a backup or restore ended.
  void dismiss() {
    if (state.isBusy) return;
    emitIfOpen(const LibraryBackupState());
  }

  @override
  Future<void> close() {
    _running?.cancel();
    return super.close();
  }

  void _onProgress(int done, int total) {
    emitIfOpen(state.copyWith(doneBytes: done, totalBytes: total));
  }

  String _fileName() {
    final date = _now().toIso8601String().substring(0, 10);
    return 'divine-library-$date.divinebackup';
  }

  void _fail(Object error, StackTrace stackTrace, {required String site}) {
    final failure = switch (error) {
      LibraryBackupWrongAccountException() => LibraryBackupFailure.wrongAccount,
      LibraryBackupSignerException() => LibraryBackupFailure.signer,
      NotALibraryBackupException() => LibraryBackupFailure.notABackup,
      UnsupportedLibraryBackupException() => LibraryBackupFailure.newerVersion,
      CorruptedLibraryBackupException() => LibraryBackupFailure.damaged,
      LibraryBackupUncheckedException() => LibraryBackupFailure.unchecked,
      BackupSourceChangedException() ||
      FileSystemException() ||
      LibraryBackupFilesException() => LibraryBackupFailure.storage,
      _ => LibraryBackupFailure.unknown,
    };
    Log.error(
      'Library backup failed in $site: ${error.runtimeType}',
      name: 'LibraryBackupCubit',
      category: LogCategory.storage,
    );
    // An Error is a defect; the rest are expected on a full disk, a damaged
    // file or a signer that is offline.
    addError(
      error is Error ? Reportable(error, context: site) : error,
      stackTrace,
    );
    emitIfOpen(
      LibraryBackupState(status: LibraryBackupStatus.failed, failure: failure),
    );
  }

  Future<void> _setScreenAwake({required bool enabled}) async {
    final keepScreenAwake = _keepScreenAwake;
    if (keepScreenAwake == null) return;
    try {
      await keepScreenAwake(enabled: enabled);
    } on Exception catch (e) {
      // Best effort: the backup still runs, it may only pause if the screen
      // locks before it is done.
      Log.warning(
        'Could not keep the screen awake: ${e.runtimeType}',
        name: 'LibraryBackupCubit',
        category: LogCategory.storage,
      );
    }
  }

  Future<void> _discard(LibraryBackupLocation? location) async {
    if (location == null) return;
    try {
      await _files.discardExport(location);
    } on LibraryBackupFilesException catch (e) {
      Log.warning(
        'Could not delete an unfinished backup: ${e.code}',
        name: 'LibraryBackupCubit',
        category: LogCategory.storage,
      );
    }
  }

  Future<void> _release(LibraryBackupLocation location) async {
    try {
      await _files.releaseImport(location);
    } on LibraryBackupFilesException catch (e) {
      Log.warning(
        'Could not release a restored backup: ${e.code}',
        name: 'LibraryBackupCubit',
        category: LogCategory.storage,
      );
    }
  }
}
