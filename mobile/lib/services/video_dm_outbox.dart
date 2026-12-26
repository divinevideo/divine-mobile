// ABOUTME: Per-account, in-memory owner of outgoing video DMs: queues sends,
// ABOUTME: runs them one at a time, and publishes their phase and progress.

import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:meta/meta.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/dm_clip_tag.dart';
import 'package:openvine/models/dm_draft_tag.dart';
import 'package:openvine/models/outgoing_video_dm.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/services/clip_provenance_verifier.dart';
import 'package:openvine/services/dm_video_encryption.dart';
import 'package:openvine/services/dm_video_preview.dart';
import 'package:openvine/services/dm_video_send_cancellation.dart';
import 'package:openvine/services/dm_video_send_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:rxdart/rxdart.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:uuid/uuid.dart';

export 'package:openvine/models/outgoing_video_dm.dart';

/// Maps a picked file's extension to the plaintext MIME type recorded in the
/// kind 15 metadata, through [dmVideoMimeTypesByExtension]. Defaults to
/// `video/mp4`, the format Divine itself sends.
String videoDmMimeTypeFor(String path) {
  final extension = path.split('.').last.toLowerCase();
  return dmVideoMimeTypesByExtension[extension] ?? 'video/mp4';
}

/// Whether the file at `path` is the exact file of a published Vine post.
///
/// Throws when that cannot be told.
typedef ArchivedVineCheck = Future<bool> Function(String path);

/// Reads the JPEG card frame shown on a video bubble, or null when it cannot
/// be read.
typedef DmVideoCardFrameReader = Future<Uint8List?> Function(File video);

/// A send the pipeline refused or could not complete, carrying the
/// repository's diagnostic reason for logs. Never shown to the user.
class VideoDmSendFailure implements Exception {
  /// Creates a [VideoDmSendFailure] with a diagnostic [reason].
  const VideoDmSendFailure(this.reason);

  /// Diagnostic text from the send result.
  final String reason;

  @override
  String toString() => 'VideoDmSendFailure: $reason';
}

/// A finished upload and the complete initial rumor, when one was built.
/// Retaining the rumor preserves its ticket and identity across retries.
/// [delivered] holds the group members that already have it, whom a retry
/// does not send to again.
typedef _KeptUpload = ({
  DmVideoUpload upload,
  int? rumorCreatedAt,
  Event? rumor,
  Set<String> delivered,
});

/// One unit of work for the outbox worker.
sealed class _OutboxJob {
  const _OutboxJob();
}

/// Sends one gallery video.
class _VideoJob extends _OutboxJob {
  const _VideoJob(this.id);

  final String id;
}

/// Checks the clips of one batch, except any that kept an upload, then sends
/// them in order. A retried clip runs as a batch of one.
class _ClipBatchJob extends _OutboxJob {
  const _ClipBatchJob(this.ids);

  final List<String> ids;
}

/// Owns the outgoing video DMs of one account, so a send keeps going and
/// keeps reporting progress after the user leaves the chat.
///
/// Requests are queued synchronously and run one at a time, first in first
/// out. The send service is read for each send and the clip verifier for
/// each clip check, so every send goes through the instances current when it
/// starts, even within one clip batch. Nothing is persisted: [dispose] cancels
/// preparation and uploads; a publication already in flight keeps its result.
///
/// A send whose upload finished keeps that upload in memory until the entry is
/// sent or dropped, or the outbox is disposed, so a retry publishes it again
/// instead of uploading the video a second time.
class VideoDmOutbox {
  /// Creates a [VideoDmOutbox].
  ///
  /// [sendService] is read for each send. [readFrame] reads a card
  /// frame when an entry is created; [newId] and [now] stamp new entries.
  ///
  /// [clipVerifier] is read when each clip check starts; the check runs when
  /// it returns a verifier. Without one the check is left to the recipient,
  /// whose own check is the one that decides whether the clip may enter their
  /// library.
  ///
  /// [signOwnRecordings] signs the sender's own recordings among the clips
  /// whose signing at record time failed, for example offline, so they can
  /// still be sent as clips. It runs before the check.
  ///
  /// [isArchivedVine] lets a clip with no credential through when it is an
  /// archived Vine, which the recipient adds too. Without it such a clip is
  /// held back like any other that fails the check.
  ///
  /// [isAccountCurrent] tells whether the account this outbox was created for
  /// is still the signed-in one. It is read when each send and each clip check
  /// starts: an account switch only marks this outbox for rebuild, and the
  /// rebuild (which disposes it) lands on a later frame, so a queued job can
  /// otherwise start inside that window and hand the outgoing account's video
  /// to the incoming account's send service. A job that finds the account
  /// gone ends failed and sends nothing. Without it the check is skipped.
  ///
  /// [keepSentPreview] is handed a sent video's card frame under the id of
  /// its message as soon as both are known, before the message is stored, so
  /// the message's card shows that frame from the start. It returns where the
  /// frame is kept, which the entry then carries as its
  /// [OutgoingVideoDm.sentFramePath].
  ///
  /// [reporter] receives the programming errors the outbox's work throws: a
  /// send, a clip check, a frame read or the worker. It defaults to the
  /// app-wide [detachedFailureReporter], read when each error is reported.
  VideoDmOutbox({
    required DmVideoSendService Function() sendService,
    DmVideoCardFrameReader readFrame = readDmVideoCardFrame,
    String Function()? newId,
    DateTime Function()? now,
    ClipProvenanceVerifier? Function()? clipVerifier,
    Future<void> Function(List<DivineVideoClip> clips)? signOwnRecordings,
    ArchivedVineCheck? isArchivedVine,
    bool Function()? isAccountCurrent,
    void Function()? onGroupVideoSent,
    Future<String?> Function(String messageId, Uint8List frame)?
    keepSentPreview,
    CrashReporter? reporter,
    Future<void> Function(DmVideoSendCancellation)? waitUntilReady,
    Duration uploadInactivityTimeout = videoDmUploadInactivityTimeout,
    Duration prePublicationTimeout = videoDmPrePublicationTimeout,
    Duration signerReadinessTimeout = videoDmSignerReadinessTimeout,
  }) : _sendService = sendService,
       _readFrame = readFrame,
       _newId = newId ?? const Uuid().v4,
       _now = now ?? DateTime.now,
       _clipVerifier = clipVerifier,
       _signOwnRecordings = signOwnRecordings,
       _isArchivedVine = isArchivedVine,
       _isAccountCurrent = isAccountCurrent,
       _onGroupVideoSent = onGroupVideoSent,
       _keepSentPreview = keepSentPreview,
       _reporter = reporter,
       _waitUntilReady = waitUntilReady,
       _uploadInactivityTimeout = uploadInactivityTimeout,
       _prePublicationTimeout = prePublicationTimeout,
       _signerReadinessTimeout = signerReadinessTimeout;

  static const _logName = 'VideoDmOutbox';

  final DmVideoSendService Function() _sendService;
  final DmVideoCardFrameReader _readFrame;
  final String Function() _newId;
  final DateTime Function() _now;
  final ClipProvenanceVerifier? Function()? _clipVerifier;
  final Future<void> Function(List<DivineVideoClip> clips)? _signOwnRecordings;
  final ArchivedVineCheck? _isArchivedVine;
  final bool Function()? _isAccountCurrent;
  final void Function()? _onGroupVideoSent;
  final Future<String?> Function(String messageId, Uint8List frame)?
  _keepSentPreview;
  final CrashReporter? _reporter;
  final Future<void> Function(DmVideoSendCancellation)? _waitUntilReady;
  final Duration _uploadInactivityTimeout;
  final Duration _prePublicationTimeout;
  final Duration _signerReadinessTimeout;
  final Set<DmVideoSendCancellation> _attempts = {};
  final Map<String, File> _ownedVideos = {};

  /// Finished uploads by entry id, kept until their entry is sent or dropped,
  /// or the outbox is disposed. Held here rather than on [OutgoingVideoDm]
  /// because each carries the video's decryption key, which stays out of UI
  /// state.
  final Map<String, _KeptUpload> _uploads = {};

  /// Clips the sender chose to send although they failed their check. Each
  /// goes out as a plain video, without a [DmClipTag], and is not checked
  /// again, also on a retry.
  final Set<String> _unverifiedClipIds = {};

  /// Clip batches held because some of their clips failed the check, each as
  /// its entry ids in send order. A batch is queued again once none of its
  /// clips waits for the sender's decision.
  final List<List<String>> _heldBatches = [];

  DmVideoSendCancellation _newAttempt() {
    final attempt = DmVideoSendCancellation(
      uploadInactivityTimeout: _uploadInactivityTimeout,
      prePublicationTimeout: _prePublicationTimeout,
      signerReadinessTimeout: _signerReadinessTimeout,
      isAccountCurrent: () => !_disposed && !_accountChanged,
    );
    _attempts.add(attempt);
    return attempt;
  }

  void _finishAttempt(DmVideoSendCancellation attempt) {
    attempt.finish();
    _attempts.remove(attempt);
  }

  final BehaviorSubject<List<OutgoingVideoDm>> _entries =
      BehaviorSubject<List<OutgoingVideoDm>>.seeded(const []);
  final StreamController<VideoDmSendOutcome> _outcomes =
      StreamController<VideoDmSendOutcome>.broadcast();
  final Queue<_OutboxJob> _queue = Queue<_OutboxJob>();
  bool _working = false;
  Future<void> _workerDone = Future.value();
  bool _disposed = false;

  /// Listener count per conversation. A sent entry is only kept while its
  /// conversation is watched: its row is already written, so a chat opened
  /// later shows the row instead.
  final Map<String, int> _watchers = {};

  /// The current entries of [conversationId], in request order. Emits the
  /// current list on listen, then on every change to that conversation.
  ///
  /// When its last listener cancels, the conversation's sent entries are
  /// dropped.
  Stream<List<OutgoingVideoDm>> watchConversation(String conversationId) {
    final entries = _entries.stream
        .map(
          (entries) => List<OutgoingVideoDm>.unmodifiable(
            entries.where((e) => e.conversationId == conversationId),
          ),
        )
        .distinct(const ListEquality<OutgoingVideoDm>().equals);
    return Stream.multi((controller) {
      _watchers.update(conversationId, (count) => count + 1, ifAbsent: () => 1);
      final subscription = entries.listen(
        controller.addSync,
        onError: controller.addErrorSync,
        onDone: controller.closeSync,
      );
      controller
        ..onPause = subscription.pause
        ..onResume = subscription.resume
        ..onCancel = () {
          _unwatch(conversationId);
          return subscription.cancel();
        };
    });
  }

  /// How many finished uploads are kept for a retry.
  @visibleForTesting
  int get keptUploadCount => _uploads.length;

  /// One event per finished request. Broadcast, with no replay.
  Stream<VideoDmSendOutcome> get outcomes => _outcomes.stream;

  /// Queues [file] to be sent to [recipientPubkeys] in [conversationId] as a
  /// NIP-17 kind 15 file message: the peer of a one-to-one chat, or every
  /// other member of a group.
  ///
  /// [createdAt] dates the message, in Unix seconds, so it keeps its place
  /// among what was sent with it; without it the message is dated when it is
  /// published.
  ///
  /// Returns at once; the queued entry is published before it returns.
  void sendVideo({
    required String conversationId,
    required List<String> recipientPubkeys,
    required File file,
    int? createdAt,
  }) => _sendFile(
    conversationId: conversationId,
    recipientPubkeys: recipientPubkeys,
    file: file,
    isDraft: false,
    createdAt: createdAt,
  );

  /// Queues an editable project and owns its temporary file from here on.
  ///
  /// [title] and [blurhash] travel in the rumor so the chat card can name the
  /// draft and show its cover before anyone downloads it. [coverPath], the
  /// draft's cover image, stays on this device: it is the entry's
  /// [OutgoingVideoDm.frame], and the sender's own card shows it. [createdAt]
  /// dates the message as for [sendVideo].
  void sendDraft({
    required String conversationId,
    required List<String> recipientPubkeys,
    required File file,
    String? title,
    String? blurhash,
    String? coverPath,
    int? createdAt,
  }) => _sendFile(
    conversationId: conversationId,
    recipientPubkeys: recipientPubkeys,
    file: file,
    isDraft: true,
    draftTitle: title,
    draftBlurhash: blurhash,
    coverPath: coverPath,
    createdAt: createdAt,
  );

  void _sendFile({
    required String conversationId,
    required List<String> recipientPubkeys,
    required File file,
    required bool isDraft,
    String? draftTitle,
    String? draftBlurhash,
    String? coverPath,
    int? createdAt,
  }) {
    if (_disposed) {
      if (isDraft) _deleteOwnedVideo(file);
      return;
    }
    final entry = OutgoingVideoDm(
      id: _newId(),
      conversationId: conversationId,
      recipientPubkeys: recipientPubkeys,
      localPath: file.path,
      requestedAt: _now(),
      createdAt: createdAt,
      isDraft: isDraft,
      draftTitle: draftTitle,
      draftBlurhash: draftBlurhash,
    );
    if (isDraft) _ownedVideos[entry.id] = file;
    _entries.add([..._entries.value, entry]);
    _queue.add(_VideoJob(entry.id));
    if (!isDraft) {
      _readFrameFor(entry.id, file);
    } else if (coverPath != null) {
      _readCoverFor(entry.id, File(coverPath));
    }
    _startWorker();
  }

  /// Queues [clips] to be sent to [recipientPubkeys] in [conversationId], each
  /// as a kind 15 file message marked with a [DmClipTag], one after another.
  ///
  /// Every clip's C2PA credential is checked before the first upload. A clip
  /// the recipient could not add to their library holds the whole batch:
  /// nothing goes out until the sender has sent each such clip anyway
  /// ([sendAnyway]) or removed it ([remove]); then the batch goes out in
  /// order. A check that cannot run (no trust anchors, no C2PA on this
  /// platform) does not block the send, since the recipient checks again
  /// anyway. A send that fails stops the remaining clips, so the batch can end
  /// up partly sent; the batch's [VideoDmSendOutcome] says how far it got.
  ///
  /// [createdAt] dates the first clip's message as for [sendVideo], and each
  /// later clip a second after the one before it.
  ///
  /// Returns at once; the queued entries are published before it returns.
  /// Does nothing when [clips] is empty or after [dispose].
  void sendClips({
    required String conversationId,
    required List<String> recipientPubkeys,
    required List<DivineVideoClip> clips,
    int? createdAt,
  }) {
    if (_disposed || clips.isEmpty) return;
    final batchId = _newId();
    final requestedAt = _now();
    final batch = [
      for (final (index, clip) in clips.indexed)
        OutgoingVideoDm(
          id: _newId(),
          conversationId: conversationId,
          recipientPubkeys: recipientPubkeys,
          localPath: clip.video?.file?.path ?? '',
          clip: clip,
          batchId: batchId,
          requestedAt: requestedAt,
          // A second apart, so the clips keep their order on every phone.
          createdAt: createdAt == null ? null : createdAt + index,
        ),
    ];
    _entries.add([..._entries.value, ...batch]);
    _queue.add(_ClipBatchJob([for (final entry in batch) entry.id]));
    for (final entry in batch) {
      final path = _clipPath(entry);
      if (path != null) _readFrameFor(entry.id, File(path));
    }
    _startWorker();
  }

  /// Queues failed entry [id] again, at the back of the queue. When its upload
  /// finished, only the publication is redone: with the same upload and, when
  /// the earlier publication built a rumor, that rumor's `created_at`, so the
  /// retry re-sends the same message rather than minting a new one. Otherwise
  /// the whole pipeline is redone, and a clip is checked again on its own
  /// first, unless it is being sent anyway. Does nothing unless the entry
  /// exists and [OutgoingVideoDm.canRetry].
  void retry(String id) {
    if (_disposed) return;
    final entry = _entry(id);
    if (entry == null || !entry.canRetry) return;
    _update(
      id,
      (e) => e.copyWith(
        phase: OutgoingVideoDmPhase.queued,
        uploadProgress: () => null,
        failure: () => null,
        rumorEventId: () => null,
        stalledAt: () => null,
      ),
    );
    _queue.add(entry.clip == null ? _VideoJob(id) : _ClipBatchJob([id]));
    _startWorker();
  }

  /// Drops entry [id] when it has failed. Does nothing otherwise.
  ///
  /// Removing a clip that failed its check releases the rest of its batch
  /// once no other clip in it waits for a decision.
  void remove(String id) {
    if (_entry(id)?.phase != OutgoingVideoDmPhase.failed) return;
    _drop(id, OutgoingVideoDmPhase.failed);
    _releaseOwnedVideo(id);
    final held = _heldBatchOf(id);
    if (held != null) _releaseIfDecided(held);
  }

  /// Sends clip [id], which failed its check, as a plain video: without a
  /// [DmClipTag], so the recipient can watch it but not add it to their
  /// clips, and without checking it again. Its batch goes out in order once
  /// no other clip in it waits for a decision. Does nothing unless the entry
  /// exists and [OutgoingVideoDm.canSendAnyway].
  void sendAnyway(String id) {
    if (_disposed) return;
    final entry = _entry(id);
    if (entry == null || !entry.canSendAnyway) return;
    _unverifiedClipIds.add(id);
    _update(
      id,
      (e) => e.copyWith(
        phase: OutgoingVideoDmPhase.queued,
        failure: () => null,
      ),
    );
    _releaseIfDecided(_heldBatchOf(id) ?? [id]);
  }

  List<String>? _heldBatchOf(String id) =>
      _heldBatches.firstWhereOrNull((ids) => ids.contains(id));

  /// Queues the clips of [held] that are still there, in order, unless one of
  /// them still waits for the sender to send it anyway or remove it. A clip
  /// sent anyway waits with the rest of its batch until then.
  void _releaseIfDecided(List<String> held) {
    final remaining = held.map(_entry).nonNulls.toList();
    if (remaining.any((entry) => entry.canSendAnyway)) return;
    _heldBatches.remove(held);
    if (remaining.isEmpty) return;
    for (final entry in remaining) {
      _update(entry.id, (e) => e.copyWith(stalledAt: () => null));
    }
    _queue.add(_ClipBatchJob([for (final entry in remaining) entry.id]));
    _startWorker();
  }

  /// Drops entry [id] when it was sent, once its message row is on screen.
  /// Does nothing otherwise.
  void acknowledge(String id) => _drop(id, OutgoingVideoDmPhase.sent);

  /// Interrupts preparation and uploads when the owning session signs out,
  /// tears down or turns to another pubkey. Tearing down includes rebuilding
  /// the same account's client once a pubkey-only identity can sign.
  /// Publication already in progress keeps the repository's delivery result.
  void cancelPendingSends() {
    for (final attempt in _attempts) {
      attempt.cancel('originating session ended');
    }
  }

  /// Stops accepting work and waits for any irreversible publication to settle.
  /// Account switching calls this before shared DM rows are cleared.
  Future<void> quiesce() {
    dispose();
    return _workerDone;
  }

  /// Stops publishing and ignores sends that finish afterwards. Safe to call
  /// more than once.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _queue.clear();
    _uploads.clear();
    _unverifiedClipIds.clear();
    _heldBatches.clear();
    for (final attempt in _attempts) {
      attempt.cancel('outbox disposed');
    }
    if (_ownedVideos.isNotEmpty) {
      runDetached(
        _workerDone.whenComplete(() {
          _ownedVideos.values.forEach(_deleteOwnedVideo);
          _ownedVideos.clear();
        }),
        'release outgoing video DM copies',
        logName: _logName,
        category: LogCategory.video,
        reporter: _reporter,
      );
    }
    unawaited(_entries.close());
    unawaited(_outcomes.close());
  }

  void _readFrameFor(String id, File file) => runDetached(
    _attachFrame(id, file),
    'read a video DM card frame',
    logName: _logName,
    category: LogCategory.video,
    reporter: _reporter,
  );

  Future<void> _attachFrame(String id, File file) async {
    final frame = await _readFrame(file);
    if (frame != null) _setFrame(id, frame);
  }

  void _readCoverFor(String id, File cover) => runDetached(
    () async {
      try {
        _setFrame(id, await cover.readAsBytes());
      } on FileSystemException {
        // Intentional no-op: without its cover the card shows the blurhash.
      }
    }(),
    'read a draft DM cover',
    logName: _logName,
    category: LogCategory.video,
    reporter: _reporter,
  );

  void _setFrame(String id, Uint8List frame) {
    _update(id, (entry) => entry.copyWith(frame: () => frame));
    _keepSentFrameOf(id);
  }

  /// Hands entry [id]'s card frame to [_keepSentPreview] under the id of its
  /// message, once both are known.
  void _keepSentFrameOf(String id) {
    final keep = _keepSentPreview;
    final entry = _entry(id);
    final frame = entry?.frame;
    final rumor = _uploads[id]?.rumor;
    if (keep == null || entry == null) return;
    if (frame == null || rumor == null) return;
    runDetached(
      () async {
        final path = await keep(rumor.id, frame);
        if (path != null) {
          _update(id, (e) => e.copyWith(sentFramePath: () => path));
        }
      }(),
      'keep a sent video DM card frame',
      logName: _logName,
      category: LogCategory.video,
      reporter: _reporter,
    );
  }

  void _startWorker() {
    if (_working) return;
    _working = true;
    _workerDone = _drainQueue();
    runDetached(
      _workerDone,
      'run the video DM outbox',
      logName: _logName,
      category: LogCategory.video,
      reporter: _reporter,
    );
  }

  Future<void> _drainQueue() async {
    try {
      while (!_disposed && _queue.isNotEmpty) {
        switch (_queue.removeFirst()) {
          case _VideoJob(:final id):
            await _runVideo(id);
          case _ClipBatchJob(:final ids):
            await _runClipBatch(ids);
        }
      }
    } finally {
      _working = false;
    }
  }

  Future<void> _runVideo(String id) async {
    final entry = _entry(id);
    if (entry == null) return;
    final failure = await _sendEntry(entry, kept: _uploads[id]);
    if (failure == null) _releaseOwnedVideo(id);
    _emitOutcome(
      entry,
      _outcomeStatusFor(failure),
      sentCount: failure == null ? 1 : 0,
      total: 1,
    );
  }

  void _releaseOwnedVideo(String id) {
    final file = _ownedVideos.remove(id);
    if (file != null) _deleteOwnedVideo(file);
  }

  void _deleteOwnedVideo(File file) => runDetached(
    file.delete(),
    'delete outgoing video DM copy',
    logName: _logName,
    category: LogCategory.video,
    reporter: _reporter,
  );

  /// Checks the clips of [ids] as one batch, except any that kept an upload
  /// or are being sent anyway, then sends them in order, stopping at the
  /// first that fails. When a clip fails the check the batch is held instead,
  /// until the sender decides about every such clip. Emits one outcome for
  /// the batch.
  Future<void> _runClipBatch(List<String> ids) async {
    final batch = ids.map(_entry).nonNulls.toList();
    if (batch.isEmpty) return;
    final total = batch.length;

    void failBatch() {
      for (final entry in batch) {
        _markFailed(entry.id, OutgoingVideoDmFailure.failed);
      }
    }

    // A clip whose upload finished was checked before it was uploaded, and
    // one sent anyway already failed the check; neither is checked again.
    final kept = {for (final entry in batch) entry.id: _uploads[entry.id]};
    final unchecked = [
      for (final entry in batch)
        if (kept[entry.id] == null && !_unverifiedClipIds.contains(entry.id))
          entry,
    ];
    final missing = unchecked.firstWhereOrNull((e) => _clipPath(e) == null);
    if (_accountChanged) {
      // The account switched away before the batch could start; sending now
      // would sign the outgoing account's clips with the incoming account's
      // keys. Fail the batch; the switch disposes this outbox's state anyway.
      Log.warning(
        'Video DM clip batch ${batch.first.batchId} not sent: originating '
        'account no longer active',
        name: _logName,
        category: LogCategory.video,
      );
      failBatch();
      _emitOutcome(
        batch.first,
        VideoDmOutcomeStatus.failed,
        sentCount: 0,
        total: total,
      );
      return;
    }
    if (missing != null) {
      Log.warning(
        'Video DM clip batch not sent',
        name: _logName,
        category: LogCategory.video,
        error: VideoDmSendFailure('entry ${missing.id} has no video file'),
      );
      failBatch();
      _emitOutcome(
        batch.first,
        VideoDmOutcomeStatus.failed,
        sentCount: 0,
        total: total,
      );
      return;
    }

    final checkingAttempt = _newAttempt();
    try {
      final verifier = unchecked.isEmpty ? null : _clipVerifier?.call();
      if (verifier != null) {
        for (final entry in unchecked) {
          _setPhase(entry.id, OutgoingVideoDmPhase.checking);
        }
        final List<OutgoingVideoDm> rejected;
        try {
          final waitUntilReady = _waitUntilReady;
          if (waitUntilReady != null) {
            await checkingAttempt.waitForSigner(
              waitUntilReady(checkingAttempt),
            );
          }
          checkingAttempt.throwIfCancelled();
          rejected = await checkingAttempt.waitFor(
            _rejectedClips(verifier, unchecked, checkingAttempt),
          );
        } catch (error, stackTrace) {
          if (error is DmVideoSendCancelled) {
            Log.warning(
              'Video DM clip batch ${batch.first.batchId} check interrupted: '
              '${error.reason}',
              name: _logName,
              category: LogCategory.video,
            );
          } else {
            _logUnexpected(
              'Video DM clip batch ${batch.first.batchId} check',
              error,
              stackTrace,
              site: 'checkClipBatch',
            );
          }
          failBatch();
          _emitOutcome(
            batch.first,
            VideoDmOutcomeStatus.failed,
            sentCount: 0,
            total: total,
          );
          return;
        }
        if (_disposed) {
          return;
        }
        if (rejected.isNotEmpty) {
          Log.warning(
            'Video DM clip batch ${batch.first.batchId}: '
            '${rejected.length} of $total clips failed the check; batch held '
            'for the sender to send them anyway or remove them',
            name: _logName,
            category: LogCategory.video,
          );
          final rejectedIds = {for (final entry in rejected) entry.id};
          final heldAt = _now();
          for (final entry in batch) {
            if (rejectedIds.contains(entry.id)) {
              _markFailed(
                entry.id,
                OutgoingVideoDmFailure.clipNotVerified,
                at: heldAt,
              );
            } else {
              _update(
                entry.id,
                (e) => e.copyWith(
                  phase: OutgoingVideoDmPhase.queued,
                  stalledAt: () => heldAt,
                ),
              );
            }
          }
          _heldBatches.add(ids);
          _emitOutcome(
            batch.first,
            VideoDmOutcomeStatus.clipNotVerified,
            sentCount: 0,
            total: total,
          );
          return;
        }
        for (final entry in unchecked) {
          _setPhase(entry.id, OutgoingVideoDmPhase.queued);
        }
      }

      var sentCount = 0;
      for (final (index, entry) in batch.indexed) {
        if (_disposed) return;
        final failure = await _sendEntry(
          entry,
          extraTags: [
            if (!_unverifiedClipIds.contains(entry.id))
              DmClipTag.build(entry.clip!.targetAspectRatio),
          ],
          attempt: index == 0 ? checkingAttempt : null,
          kept: kept[entry.id],
        );
        if (failure != null) {
          for (final rest in batch.skip(index + 1)) {
            _markFailed(rest.id, OutgoingVideoDmFailure.failed);
          }
          _emitOutcome(
            batch.first,
            _outcomeStatusFor(failure),
            sentCount: sentCount,
            total: total,
          );
          return;
        }
        sentCount++;
      }
      _emitOutcome(
        batch.first,
        VideoDmOutcomeStatus.sent,
        sentCount: sentCount,
        total: total,
      );
    } finally {
      _finishAttempt(checkingAttempt);
    }
  }

  /// Signs the batch's own recordings, then checks each clip in order and
  /// returns every one the recipient could not add, so the sender decides
  /// about all of them at once.
  Future<List<OutgoingVideoDm>> _rejectedClips(
    ClipProvenanceVerifier verifier,
    List<OutgoingVideoDm> batch,
    DmVideoSendCancellation attempt,
  ) async {
    attempt.throwIfCancelled();
    await _signOwnRecordings?.call([for (final entry in batch) entry.clip!]);
    final rejected = <OutgoingVideoDm>[];
    for (final entry in batch) {
      attempt.throwIfCancelled();
      final path = _clipPath(entry)!;
      final provenance = await verifier.verify(path);
      attempt.throwIfCancelled();
      if (provenance.isRejected && !await _isSendableVine(provenance, path)) {
        rejected.add(entry);
      }
    }
    return rejected;
  }

  /// Whether a clip the check rejected for having no credential is an
  /// archived Vine, which the recipient adds anyway. When that cannot be
  /// told, the clip goes out like one whose check could not run, and the
  /// recipient's check decides.
  Future<bool> _isSendableVine(
    ClipProvenanceResult provenance,
    String path,
  ) async {
    final isArchivedVine = _isArchivedVine;
    if (isArchivedVine == null ||
        provenance.status != ClipProvenanceStatus.noCredentials) {
      return false;
    }
    try {
      return await isArchivedVine(path);
    } on Exception catch (error) {
      // The type only: a file error's message can quote the gallery path.
      Log.warning(
        'Archived-Vine lookup failed (${error.runtimeType}); sending the clip '
        "and leaving the decision to the recipient's check",
        name: _logName,
        category: LogCategory.video,
      );
      return true;
    }
  }

  /// Runs [entry] through encrypt, upload and publish, and leaves it sent or
  /// failed. Given its [kept] upload, it skips encryption and upload and
  /// publishes that, under the `created_at` its earlier rumor was built with.
  /// Returns null when it was sent, otherwise why it failed.
  Future<OutgoingVideoDmFailure?> _sendEntry(
    OutgoingVideoDm entry, {
    List<List<String>> extraTags = const [],
    DmVideoSendCancellation? attempt,
    _KeptUpload? kept,
  }) async {
    attempt ??= _newAttempt();
    final currentAttempt = attempt;
    final id = entry.id;
    if (kept == null) _setPhase(id, OutgoingVideoDmPhase.encrypting);
    try {
      if (_accountChanged) {
        // The account switched away while this job waited its turn (see
        // [VideoDmOutbox.isAccountCurrent]); refuse rather than send the
        // outgoing account's file under the incoming account's keys.
        Log.warning(
          'Video DM $id not sent: originating account no longer active',
          name: _logName,
          category: LogCategory.video,
        );
        return _markFailed(id, OutgoingVideoDmFailure.failed);
      }
      final waitUntilReady = _waitUntilReady;
      if (waitUntilReady != null) {
        _setPhase(id, OutgoingVideoDmPhase.queued);
        await currentAttempt.waitForSigner(waitUntilReady(currentAttempt));
      }
      currentAttempt.throwIfCancelled();
      void onPhase(DmVideoSendPhase phase) {
        if (!currentAttempt.isActive) return;
        if (phase == DmVideoSendPhase.uploading) {
          currentAttempt.startUpload();
        } else if (phase == DmVideoSendPhase.sending) {
          currentAttempt.beginPublication();
        }
        _onPhase(id, phase);
      }

      final service = _sendService();
      final uploaded =
          kept?.upload ??
          await currentAttempt.waitFor<DmVideoUpload>(
            service.uploadVideo(
              videoFile: File(entry.localPath),
              mimeType: entry.isDraft
                  ? DmFileMetadata.editableDraftMimeType
                  : videoDmMimeTypeFor(entry.localPath),
              blurhash: entry.draftBlurhash,
              cancellation: currentAttempt,
              onPhase: onPhase,
              onUploadProgress: (fraction) {
                if (!currentAttempt.isActive) return;
                currentAttempt.uploadProgress(fraction);
                _onUploadProgress(id, fraction);
              },
            ),
          );
      if (kept == null && !_disposed) {
        _uploads[id] = (
          upload: uploaded,
          rumorCreatedAt: null,
          rumor: null,
          delivered: const {},
        );
      }
      void keepRumor(Event rumor) {
        final current = _uploads[id];
        if (current == null) return;
        _uploads[id] = (
          upload: current.upload,
          rumorCreatedAt: rumor.createdAt,
          rumor: rumor,
          delivered: current.delivered,
        );
        // Known before the row is stored, so the row takes this entry's
        // place the moment it shows.
        _update(id, (e) => e.copyWith(rumorEventId: () => rumor.id));
        _keepSentFrameOf(id);
      }

      final tags = [
        ...extraTags,
        if (entry.isDraft) ?DmDraftTag.build(entry.draftTitle),
      ];
      final createdAt = kept?.rumorCreatedAt ?? entry.createdAt;
      final recipients = entry.recipientPubkeys;
      final result = await currentAttempt.waitFor(
        recipients.length > 1
            ? service.publishGroupVideo(
                recipientPubkeys: recipients,
                uploaded: uploaded,
                extraTags: tags,
                createdAt: createdAt,
                rumor: kept?.rumor,
                onRumorCreated: keepRumor,
                deliveredPubkeys: kept?.delivered ?? const {},
                onDelivered: (pubkey) {
                  final current = _uploads[id];
                  if (current == null) return;
                  _uploads[id] = (
                    upload: current.upload,
                    rumorCreatedAt: current.rumorCreatedAt,
                    rumor: current.rumor,
                    delivered: {...current.delivered, pubkey},
                  );
                },
                cancellation: currentAttempt,
                onPhase: onPhase,
              )
            : service.publishVideo(
                recipientPubkey: recipients.single,
                uploaded: uploaded,
                extraTags: tags,
                createdAt: createdAt,
                rumor: kept?.rumor,
                onRumorCreated: keepRumor,
                onRumorCreatedAt: (createdAt) {
                  final current = _uploads[id];
                  if (current == null) return;
                  _uploads[id] = (
                    upload: current.upload,
                    rumorCreatedAt: createdAt,
                    rumor: current.rumor,
                    delivered: current.delivered,
                  );
                },
                cancellation: currentAttempt,
                onPhase: onPhase,
              ),
      );
      if (result case NIP17SendSuccess(:final rumorEventId)) {
        _uploads.remove(id);
        _unverifiedClipIds.remove(id);
        _update(
          id,
          (e) => e.copyWith(
            phase: OutgoingVideoDmPhase.sent,
            uploadProgress: () => null,
            rumorEventId: () => rumorEventId,
          ),
        );
        if (!_watchers.containsKey(entry.conversationId)) {
          _dropSent(entry.conversationId);
        }
        // A partial delivery may retry with the same rumor. Notify only
        // after confirmed success, and never turn observer errors into retries.
        final onGroupVideoSent = _onGroupVideoSent;
        if (recipients.length > 1 &&
            !entry.isDraft &&
            onGroupVideoSent != null &&
            !_disposed &&
            !_accountChanged) {
          runDetached(
            Future<void>.sync(onGroupVideoSent),
            'notify group video delivery',
            logName: _logName,
            category: LogCategory.video,
            reporter: _reporter,
          );
        }
        return null;
      }
      Log.warning(
        'Video DM $id was not delivered '
        '(retryablePending: ${result.retryablePending})',
        name: _logName,
        category: LogCategory.video,
        error: VideoDmSendFailure(result.error ?? 'unknown'),
      );
      return _markFailed(id, OutgoingVideoDmFailure.failed);
    } on DmVideoUploadFailed catch (error) {
      Log.warning(
        'Video DM $id was not uploaded (cause: ${error.cause.name})',
        name: _logName,
        category: LogCategory.video,
        error: VideoDmSendFailure(error.reason),
      );
      return _markFailed(id, switch (error.cause) {
        DmVideoUploadFailureCause.connection =>
          OutgoingVideoDmFailure.connectionLost,
        DmVideoUploadFailureCause.server => OutgoingVideoDmFailure.serverError,
        DmVideoUploadFailureCause.other => OutgoingVideoDmFailure.failed,
      });
    } on DmVideoSendCancelled catch (error) {
      Log.warning(
        'Video DM $id interrupted: ${error.reason}',
        name: _logName,
        category: LogCategory.video,
      );
      return _markFailed(id, OutgoingVideoDmFailure.failed);
    } on DmVideoTooLargeException catch (error) {
      Log.warning(
        'Video DM $id is too large to send',
        name: _logName,
        category: LogCategory.video,
        error: error,
      );
      return _markFailed(id, OutgoingVideoDmFailure.tooLarge);
    } on FileSystemException catch (error) {
      // The message only: the exception's path names the plaintext file.
      Log.warning(
        'Video DM $id file could not be read or written: ${error.message} '
        '(${error.osError?.message})',
        name: _logName,
        category: LogCategory.video,
      );
      return _markFailed(id, OutgoingVideoDmFailure.failed);
    } catch (error, stackTrace) {
      _logUnexpected('Video DM $id', error, stackTrace, site: 'sendVideo');
      return _markFailed(id, OutgoingVideoDmFailure.failed);
    } finally {
      _finishAttempt(currentAttempt);
    }
  }

  /// Logs an error the pipeline does not classify for [subject], and forwards
  /// it to crash reporting under [site] when it is a programming error, as
  /// [runDetached] does.
  void _logUnexpected(
    String subject,
    Object error,
    StackTrace stackTrace, {
    required String site,
  }) {
    Log.error(
      '$subject failed: $error',
      name: _logName,
      category: LogCategory.video,
      error: error,
      stackTrace: stackTrace,
    );
    final context = '$_logName $site';
    final reportable = asReportableError(error, context: context);
    if (reportable == null) return;
    unawaited(
      (_reporter ?? detachedFailureReporter).recordError(
        reportable,
        stackTrace,
        reason: sanitizeForCrashReport(context),
      ),
    );
  }

  void _onPhase(String id, DmVideoSendPhase phase) {
    final mapped = switch (phase) {
      DmVideoSendPhase.encrypting => OutgoingVideoDmPhase.encrypting,
      DmVideoSendPhase.uploading => OutgoingVideoDmPhase.uploading,
      DmVideoSendPhase.sending => OutgoingVideoDmPhase.publishing,
    };
    _update(id, (e) {
      if (e.phase == mapped) return e;
      return e.copyWith(phase: mapped, uploadProgress: () => null);
    });
  }

  /// Stores [fraction] only when the whole percent the bubble shows changes,
  /// so the thousands of callbacks of a large upload do not each rebuild the
  /// thread.
  void _onUploadProgress(String id, double fraction) {
    _update(id, (e) {
      if (e.phase != OutgoingVideoDmPhase.uploading) return e;
      final previous = e.uploadProgress;
      if (previous != null &&
          _shownPercent(previous) == _shownPercent(fraction)) {
        return e;
      }
      return e.copyWith(uploadProgress: () => fraction);
    });
  }

  static int _shownPercent(double fraction) =>
      (fraction.clamp(0.0, 1.0) * 100).round();

  void _setPhase(String id, OutgoingVideoDmPhase phase) =>
      _update(id, (e) => e.copyWith(phase: phase));

  /// Marks entry [id] failed with [failure], stalled [at] now unless given,
  /// and returns [failure].
  OutgoingVideoDmFailure _markFailed(
    String id,
    OutgoingVideoDmFailure failure, {
    DateTime? at,
  }) {
    final stalledAt = at ?? _now();
    _update(
      id,
      (e) => e.copyWith(
        phase: OutgoingVideoDmPhase.failed,
        uploadProgress: () => null,
        failure: () => failure,
        stalledAt: () => stalledAt,
      ),
    );
    return failure;
  }

  static VideoDmOutcomeStatus _outcomeStatusFor(
    OutgoingVideoDmFailure? failure,
  ) => switch (failure) {
    null => VideoDmOutcomeStatus.sent,
    OutgoingVideoDmFailure.tooLarge => VideoDmOutcomeStatus.tooLarge,
    OutgoingVideoDmFailure.clipNotVerified =>
      VideoDmOutcomeStatus.clipNotVerified,
    OutgoingVideoDmFailure.connectionLost =>
      VideoDmOutcomeStatus.connectionLost,
    OutgoingVideoDmFailure.serverError => VideoDmOutcomeStatus.serverError,
    OutgoingVideoDmFailure.failed => VideoDmOutcomeStatus.failed,
  };

  void _emitOutcome(
    OutgoingVideoDm entry,
    VideoDmOutcomeStatus status, {
    required int sentCount,
    required int total,
  }) {
    if (_disposed) return;
    _outcomes.add(
      VideoDmSendOutcome(
        conversationId: entry.conversationId,
        recipientPubkeys: entry.recipientPubkeys,
        status: status,
        sentCount: sentCount,
        total: total,
        isDraft: entry.isDraft,
      ),
    );
  }

  /// Removes entry [id] when it is in [phase].
  void _drop(String id, OutgoingVideoDmPhase phase) {
    if (_disposed) return;
    final entries = _entries.value;
    if (!entries.any((entry) => entry.id == id && entry.phase == phase)) {
      return;
    }
    _uploads.remove(id);
    _unverifiedClipIds.remove(id);
    _entries.add([
      for (final entry in entries)
        if (entry.id != id) entry,
    ]);
  }

  void _unwatch(String conversationId) {
    final remaining = (_watchers[conversationId] ?? 1) - 1;
    if (remaining > 0) {
      _watchers[conversationId] = remaining;
      return;
    }
    _watchers.remove(conversationId);
    _dropSent(conversationId);
  }

  /// Removes the sent entries of [conversationId].
  void _dropSent(String conversationId) {
    if (_disposed) return;
    final entries = _entries.value;
    final kept = [
      for (final entry in entries)
        if (entry.conversationId != conversationId ||
            entry.phase != OutgoingVideoDmPhase.sent)
          entry,
    ];
    if (kept.length != entries.length) _entries.add(kept);
  }

  OutgoingVideoDm? _entry(String id) =>
      _entries.value.firstWhereOrNull((entry) => entry.id == id);

  /// Whether the outbox's account has been switched away since its creation.
  /// False when no [VideoDmOutbox.isAccountCurrent] was supplied.
  bool get _accountChanged => !(_isAccountCurrent?.call() ?? true);

  static String? _clipPath(OutgoingVideoDm entry) =>
      entry.clip?.video?.file?.path;

  /// Replaces entry [id] with [change] applied, unless it is gone, the
  /// outbox is disposed, or nothing changed.
  void _update(String id, OutgoingVideoDm Function(OutgoingVideoDm) change) {
    if (_disposed) return;
    final entries = _entries.value;
    final index = entries.indexWhere((entry) => entry.id == id);
    if (index == -1) return;
    final updated = change(entries[index]);
    if (updated == entries[index]) return;
    _entries.add([...entries]..[index] = updated);
  }
}
