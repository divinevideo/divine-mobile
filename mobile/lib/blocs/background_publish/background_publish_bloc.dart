import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart' show NIP71VideoKinds;
import 'package:openvine/blocs/background_publish/publish_foreground_session.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/video_publish/publish_error_kind.dart';
import 'package:openvine/services/video_publish/series_parts_publish.dart';
import 'package:openvine/services/video_publish/video_publish_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:post_live_activity_repository/post_live_activity_repository.dart';
import 'package:unified_logger/unified_logger.dart';

part 'background_publish_event.dart';
part 'background_publish_state.dart';

class BackgroundPublishBloc
    extends Bloc<BackgroundPublishEvent, BackgroundPublishState>
    implements SeriesPublishControl {
  BackgroundPublishBloc({
    required Future<VideoPublishService> Function({
      required OnProgressChanged onProgress,
    })
    videoPublishServiceFactory,
    required DraftStorageService draftStorageService,
    PublishForegroundSession? foregroundSession,
    Future<void> Function(DivineVideoDraft draft, String signedVideo)?
    challengeHandoff,
    Future<void> Function(DivineVideoDraft draft, String? signedVideo)?
    challengeVideoSuccess,
    Future<void> Function(DivineVideoDraft draft)? challengeDraftCleanup,
    PostLiveActivityRepository? liveActivity,
    String? Function()? currentOwnerPubkey,
    bool Function(DivineVideoDraft draft)? isScheduledDraft,
    void Function(PublishResult result)? onRetrySettled,
  }) : _videoPublishServiceFactory = videoPublishServiceFactory,
       _draftStorageService = draftStorageService,
       _foregroundSession = foregroundSession,
       _challengeHandoff = challengeHandoff,
       _challengeVideoSuccess = challengeVideoSuccess,
       _challengeDraftCleanup = challengeDraftCleanup,
       _liveActivity = liveActivity,
       _currentOwnerPubkey = currentOwnerPubkey,
       _isScheduledDraft = isScheduledDraft,
       _onRetrySettled = onRetrySettled,
       super(const BackgroundPublishState()) {
    on<BackgroundPublishRequested>(_onBackgroundPublishRequested);
    on<_BackgroundPublishQueued>(
      _onBackgroundPublishQueued,
      transformer: sequential(),
    );
    on<BackgroundPublishProgressChanged>(_onBackgroundPublishProgressChanged);
    on<BackgroundPublishVanished>(_onBackgroundPublishVanished);
    on<BackgroundPublishRetryRequested>(_onBackgroundPublishRetryRequested);
    on<BackgroundPublishFailed>(_onBackgroundPublishFailed);
  }

  final Future<VideoPublishService> Function({
    required OnProgressChanged onProgress,
  })
  _videoPublishServiceFactory;

  final DraftStorageService _draftStorageService;
  final Future<void> Function(DivineVideoDraft draft, String signedVideo)?
  _challengeHandoff;

  final Future<void> Function(DivineVideoDraft draft, String? signedVideo)?
  _challengeVideoSuccess;
  final Future<void> Function(DivineVideoDraft draft)? _challengeDraftCleanup;

  /// Receives the result of every retry this bloc started. A first publish
  /// reports to the screen that started it, but a retry has no other caller
  /// to show the warnings its result carries.
  final void Function(PublishResult result)? _onRetrySettled;

  /// Keeps the process foregrounded for the whole publish so its in-process
  /// steps (chunked upload, signing, relay broadcast) survive app suspension,
  /// and so do the durable writes that record how the publish ended. Null
  /// disables the behaviour (e.g. in tests).
  final PublishForegroundSession? _foregroundSession;

  /// The post Live Activity, or null off iOS. Every call is best-effort: a
  /// Live Activity failure must never fail or delay a publish. Whether the
  /// feature is on is the repository's call.
  final PostLiveActivityRepository? _liveActivity;

  /// The signed-in account, read when a publish is requested because the
  /// account can change after this bloc is built.
  final String? Function()? _currentOwnerPubkey;

  /// Whether a draft will be held for later rather than posted now. A held
  /// post has no activity until it posts.
  final bool Function(DivineVideoDraft draft)? _isScheduledDraft;

  /// Drafts [parkInFlight] already wrote back to draft status. The sequential
  /// handler is still awaiting those publishes, and account-switch teardown
  /// settles them after the park returns. Recording that settlement would
  /// delete the parked draft or mark it failed.
  /// Each id maps to its surviving draft until the old attempt has settled.
  final Map<String, String> _parkedDraftIds = {};
  // The result can finish before the queued event removes its upload.
  final Set<String> _settledParkedDrafts = {};

  // A cut or checkpoint can finish while parking is waiting for the lock.
  // Stop the next episode immediately, before the draft writes start.
  bool _parking = false;

  @override
  bool isSeriesParked(String draftId) =>
      _parking || _parkedDraftIds.containsKey(draftId);

  @override
  Future<void> saveSeriesProgress(DivineVideoDraft draft) =>
      _withResultRecordLock(() async {
        final parkedId = _parkedDraftIds[draft.id];
        if (parkedId == null) {
          await _draftStorageService.saveDraft(draft);
          return;
        }
        // A post or append already in flight can settle after parking.
        // Update just the checkpoint, preserving status and any edits.
        await _transferSeriesProgress(draft, parkedId);
      });

  /// Serializes a park write with applying a publish result. A check outside
  /// this lock is not enough: the result handler awaits a cover read after
  /// that check, and the park write is itself awaited.
  Future<void> _resultRecord = Future<void>.value();

  /// Lists the upload as soon as it is requested, then waits its turn.
  ///
  /// The caller starts `publishVideo` before dispatching, so a publish queued
  /// behind another is already uploading and must count as in progress.
  void _onBackgroundPublishRequested(
    BackgroundPublishRequested event,
    Emitter<BackgroundPublishState> emit,
  ) {
    final alreadyUploading = state.uploads.any(
      (upload) => upload.draft.id == event.draft.id,
    );
    if (!alreadyUploading) {
      _startLiveActivity(event.draft);
      final newUpload = BackgroundUpload(
        draft: event.draft,
        result: null,
        progress: 0,
      );
      emit(state.copyWith(uploads: [...state.uploads, newUpload]));
    }

    addIfOpen(
      _BackgroundPublishQueued(
        draft: event.draft,
        publishmentProcess: event.publishmentProcess,
      ),
    );
  }

  Future<void> _onBackgroundPublishQueued(
    _BackgroundPublishQueued event,
    Emitter<BackgroundPublishState> emit,
  ) async {
    final id = event.draft.id;
    var foreground = false;
    try {
      if (_settledResultIsStale(id)) {
        await _awaitPublishResult(event.publishmentProcess);
        return;
      }

      await _beginForegroundSession(id);
      foreground = true;
      final result = await _awaitPublishResult(event.publishmentProcess);
      if (_settledResultIsStale(event.draft.id)) return;

      // Read before the emit: _deletePublishedDrafts below reclaims the
      // cover file, so a path handed to the confirmation would dangle by
      // the time the sheet decoded it. The read stays outside the record
      // lock so a park is not blocked on a file.
      final thumbnailBytes = result is PublishSuccess
          ? await _readCoverThumbnail(event.draft)
          : null;

      await _withResultRecordLock(() async {
        if (_settledResultIsStale(event.draft.id)) return;
        await _recordSettledResult(
          event: event,
          emit: emit,
          result: result,
          thumbnailBytes: thumbnailBytes,
        );
      });
    } finally {
      if (foreground) await _endForegroundSession(id);
      if (isSeriesParked(id)) {
        await _withResultRecordLock(() async {
          if (!_parkedDraftIds.containsKey(id)) return;
          if (state.uploads.any((upload) => upload.draft.id == id)) {
            _settledParkedDrafts.add(id);
          } else {
            _parkedDraftIds.remove(id);
          }
        });
      }
    }
  }

  Future<void> _withResultRecordLock(Future<void> Function() action) {
    final gate = Completer<void>();
    final previous = _resultRecord;
    _resultRecord = gate.future;
    return previous
        .then<void>((_) {}, onError: (_, _) {})
        .then((_) => action())
        .whenComplete(gate.complete);
  }

  Future<void> _recordSettledResult({
    required _BackgroundPublishQueued event,
    required Emitter<BackgroundPublishState> emit,
    required PublishResult result,
    required Uint8List? thumbnailBytes,
  }) async {
    if (result is PublishSuccess) {
      _markLiveActivityLive(event.draft.id, result);
      final updatedUploads = state.uploads
          .where((upload) => upload.draft.id != event.draft.id)
          .toList();
      emit(
        state.copyWith(
          uploads: updatedUploads,
          recentlyPublished: [
            PublishedVideo(
              draftId: event.draft.id,
              stableId: result.stableId,
              eventId: result.eventId,
              thumbnailBytes: thumbnailBytes,
              challengeEntryPending: event.draft.challengeContext != null,
              challengeRecordingId: event.draft.challengeContext?.recordingId,
              signedVideoBody: result.signedEventBody,
            ),
          ],
        ),
      );
      // After the emit — the video is already live, so the draft row and its
      // unreferenced media are reclaimed off the publish critical path
      // rather than in front of the success state (#6548). Still inside the
      // foreground session. Challenge videos first persist terminal status
      // independently of signing readiness; ordinary videos retain cleanup.
      if (event.draft.challengeContext != null) {
        try {
          final record = _challengeVideoSuccess;
          if (record == null) {
            throw StateError('Video success store unavailable');
          }
          await record(event.draft, result.signedEventBody);
        } on Object catch (error, stackTrace) {
          Log.error(
            'Could not persist successful challenge video',
            error: error,
            stackTrace: stackTrace,
            category: LogCategory.video,
          );
        }
        try {
          final body = result.signedEventBody;
          final handoff = _challengeHandoff;
          if (body == null || handoff == null) {
            throw StateError('Challenge handoff unavailable');
          }
          await handoff(event.draft, body);
          final cleanup = _challengeDraftCleanup;
          if (cleanup == null) {
            throw StateError('Challenge draft cleanup unavailable');
          }
          await cleanup(event.draft);
        } on Object catch (error, stackTrace) {
          // Video success is terminal even when signing capability disappeared.
          // A successful terminal write above keeps it out of resume queues.
          Log.error(
            'Challenge handoff needs retry after successful video',
            error: error,
            stackTrace: stackTrace,
            category: LogCategory.video,
          );
        }
        return;
      }
      if (result.collabRoomNotificationPending) {
        await _deleteSourceDraft(event.draft);
      } else {
        await _deletePublishedDrafts(event.draft);
      }
      return;
    }

    if (result is PublishedPrivately) {
      _endLiveActivity(event.draft.id);
      emit(
        state.copyWith(
          uploads: state.uploads
              .where((upload) => upload.draft.id != event.draft.id)
              .toList(),
          recentlyKeptPrivate: result,
        ),
      );
      await _deletePublishedDrafts(event.draft);
      return;
    }

    if (result is PublishScheduled) {
      _endLiveActivity(event.draft.id);
      // The media is up and the signed event waits for its time (#3538).
      // The publish copy stays as the scheduled draft the section above the
      // drafts shows and a cancel parks; only the source it was copied from
      // is reclaimed, as it would be after an immediate publish.
      //
      // Both writes run *before* the emit, unlike the success branch above:
      // scheduling leaves the creator on the drafts list, so the emit is the
      // signal that list reloads on. Emitting first would race the writes
      // and redraw the reclaimed draft next to the post it became.
      await _persistPublishStatus(
        draftId: event.draft.id,
        status: PublishStatus.scheduled,
        requireScheduledPost: true,
      );
      await _deleteSourceDraft(event.draft);
      final updatedUploads = state.uploads
          .where((upload) => upload.draft.id != event.draft.id)
          .toList();
      emit(state.copyWith(uploads: updatedUploads));
      return;
    }

    _endLiveActivity(event.draft.id);
    final updatedUploads = state.uploads.map((upload) {
      if (upload.draft.id == event.draft.id) {
        return upload.copyWith(result: result, progress: 1.0);
      }
      return upload;
    }).toList();
    emit(state.copyWith(uploads: updatedUploads));
    final publishError = result is PublishError
        ? result.toPersistedString()
        : null;
    await _persistPublishStatus(
      draftId: event.draft.id,
      status: PublishStatus.failed,
      publishError: publishError,
    );
  }

  /// Awaits the publish, turning a thrown error into a [PublishError] so the
  /// caller always has a result to record.
  Future<PublishResult> _awaitPublishResult(
    Future<PublishResult> publishmentProcess,
  ) async {
    try {
      return await publishmentProcess;
    } catch (e, stackTrace) {
      Log.error(
        'Publish process threw an exception: $e',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      addError(e, stackTrace);
      return const PublishError(PublishErrorKind.generic);
    }
  }

  /// Best-effort: keeping the process foregrounded is an optimisation, so a
  /// failure here must never abort the publish itself.
  Future<void> _beginForegroundSession(String sessionId) async {
    try {
      await _foregroundSession?.begin(sessionId);
    } catch (e) {
      Log.warning(
        'Failed to begin publish foreground session: $e',
        category: LogCategory.video,
      );
    }
  }

  Future<void> _endForegroundSession(String sessionId) async {
    try {
      await _foregroundSession?.end(sessionId);
    } catch (e) {
      Log.warning(
        'Failed to end publish foreground session: $e',
        category: LogCategory.video,
      );
    }
  }

  void _onBackgroundPublishProgressChanged(
    BackgroundPublishProgressChanged event,
    Emitter<BackgroundPublishState> emit,
  ) {
    final upload = state.uploads.cast<BackgroundUpload?>().firstWhere(
      (upload) => upload!.draft.id == event.draftId,
      orElse: () => null,
    );

    // Disregard progress events if the upload already has a result
    // or if the progress is not greater than the current value,
    // since events can arrive out of order.
    if (upload == null ||
        upload.result != null ||
        event.progress <= upload.progress) {
      return;
    }

    final updatedUploads = state.uploads.map((upload) {
      if (upload.draft.id == event.draftId) {
        return upload.copyWith(progress: event.progress);
      }
      return upload;
    }).toList();

    emit(state.copyWith(uploads: updatedUploads));
  }

  Future<void> _onBackgroundPublishVanished(
    BackgroundPublishVanished event,
    Emitter<BackgroundPublishState> emit,
  ) async {
    final uploadToVanish = state.uploads.cast<BackgroundUpload?>().firstWhere(
      (upload) => upload!.draft.id == event.draftId,
      orElse: () => null,
    );
    final remainingUploads = state.uploads.where((upload) {
      return upload.draft.id != event.draftId;
    }).toList();
    emit(state.copyWith(uploads: remainingUploads));

    _endLiveActivity(event.draftId);
    if (_parkedDraftIds.containsKey(event.draftId)) {
      if (_settledParkedDrafts.remove(event.draftId)) {
        _parkedDraftIds.remove(event.draftId);
      }
      return;
    }
    await _park(draftId: event.draftId, draft: uploadToVanish?.draft);
  }

  /// Parks every upload that has not finished yet back as a draft, awaiting
  /// the writes.
  ///
  /// A caller that is about to tear down the container this bloc lives in —
  /// the account switch — must use this instead of adding one
  /// [BackgroundPublishVanished] per upload: `add` is fire-and-forget, so the
  /// handler's writes would race the teardown and the video could be lost.
  Future<void> parkInFlight() async {
    final parked = <String>[];
    _parking = true;
    try {
      await _withResultRecordLock(() async {
        final inFlight = state.uploads.where((upload) => upload.result == null);
        for (final upload in inFlight) {
          final id = upload.draft.id;
          if (_parkedDraftIds.containsKey(id)) continue;
          _parkedDraftIds[id] = await _park(
            draftId: id,
            draft: upload.draft,
            propagateFailure: true,
          );
          parked.add(id);
        }
      });
    } finally {
      _parking = false;
      for (final id in parked) {
        addIfOpen(BackgroundPublishVanished(draftId: id));
      }
    }
  }

  /// True when applying a publish result would undo a park, or the upload
  /// has already left the in-flight list.
  bool _settledResultIsStale(String draftId) {
    if (_parkedDraftIds.containsKey(draftId)) return true;
    return !state.uploads.any(
      (upload) => upload.draft.id == draftId && upload.result == null,
    );
  }

  /// Keeps an abandoned upload's video reachable.
  ///
  /// Dropping the publish copy is only safe while the draft it was copied from
  /// is still there to fall back on; otherwise the copy is the last row holding
  /// the video and deleting it would discard the video instead of saving it.
  /// Park the copy as a draft in that case. A series copy is parked even while
  /// its source is still there, since it holds the progress a retry needs.
  ///
  /// [VideoEditorConstants.autoSaveId] never counts as a surviving source, even
  /// when a row under that id is on disk. A fresh recording's source *is* that
  /// autosave draft, which `clearAll` reaps ~600ms after the publish handoff —
  /// and it is a single slot every later editor session recycles, so whatever
  /// sits there by the time this upload is parked belongs to a different
  /// session, or (since [DraftStorageService.draftExists] is deliberately
  /// unscoped) to another account. Reading that as "the source survived" would
  /// delete the only copy of the video. Parking a copy whose autosave row does
  /// still hold the same video costs a duplicate draft; the other way round
  /// costs the video.
  ///
  /// Idempotent: a repeat call finds the copy already deleted, or rewrites the
  /// same draft status. Ownership-neutral by design — every write it makes is
  /// keyed on the draft's primary key and none of them touch `ownerPubkey`, so
  /// the row stays with the account that recorded it no matter which account
  /// the service handed here belongs to.
  Future<String> _park({
    required String draftId,
    required DivineVideoDraft? draft,
    bool propagateFailure = false,
  }) async {
    final sourceDraftId = draft?.sourceDraftId;
    if (sourceDraftId != null &&
        sourceDraftId != draft!.id &&
        sourceDraftId != VideoEditorConstants.autoSaveId &&
        await _draftStorageService.draftExists(sourceDraftId) &&
        (await _draftStorageService.getDraftById(draft.id))?.postsAsSeries !=
            true) {
      await _deleteDraft(draft.id);
      return sourceDraftId;
    }

    await _persistPublishStatus(
      draftId: draftId,
      status: PublishStatus.draft,
      propagateFailure: propagateFailure,
    );
    return draftId;
  }

  Future<bool> _transferSeriesProgress(
    DivineVideoDraft copy,
    String sourceId,
  ) async {
    final source = await _draftStorageService.getDraftById(sourceId);
    if (source == null) return false;
    await _draftStorageService.saveDraft(
      source.copyWith(
        seriesSelection: copy.seriesSelection,
        seriesPartsPublished: copy.seriesPartsPublished,
        seriesEpisodeNotAdded: copy.seriesEpisodeNotAdded,
        clearSeriesEpisodeNotAdded: copy.seriesEpisodeNotAdded == null,
        seriesCheckpoint: copy.seriesProgress,
        seriesPublishedUntil: copy.seriesPublishedUntilFor(source.clips),
        skipUpdateLastModified: true,
      ),
    );
    return true;
  }

  Future<void> _onBackgroundPublishRetryRequested(
    BackgroundPublishRetryRequested event,
    Emitter<BackgroundPublishState> emit,
  ) async {
    final uploadToRetry = state.uploads.firstWhere(
      (upload) => upload.draft.id == event.draftId,
    );

    // Clear previous result
    final clearedUploads = state.uploads.where((upload) {
      return upload.draft.id != event.draftId;
    }).toList();
    emit(state.copyWith(uploads: clearedUploads));

    final videoPublishService = await _videoPublishServiceFactory(
      onProgress: ({required String draftId, required double progress}) {
        if (isClosed) return;
        add(
          BackgroundPublishProgressChanged(
            draftId: draftId,
            progress: progress,
          ),
        );
      },
    );
    if (isClosed) return;

    final newPublishProcess = videoPublishService.publishVideo(
      draft: uploadToRetry.draft,
      seriesControl: this,
    );

    add(
      BackgroundPublishRequested(
        draft: uploadToRetry.draft,
        publishmentProcess: newPublishProcess,
      ),
    );

    final onRetrySettled = _onRetrySettled;
    if (onRetrySettled == null) return;
    runDetached(
      newPublishProcess.then(
        onRetrySettled,
        onError: (_) {
          // The queued event above reports what the publish throws.
        },
      ),
      'show the warnings of a retried publish',
      logName: 'BackgroundPublishBloc',
      category: LogCategory.video,
    );
  }

  void _onBackgroundPublishFailed(
    BackgroundPublishFailed event,
    Emitter<BackgroundPublishState> emit,
  ) {
    final alreadyTracked = state.uploads.any(
      (upload) => upload.draft.id == event.draft.id,
    );
    if (alreadyTracked) return;

    final failedUpload = BackgroundUpload(
      draft: event.draft,
      result: event.error,
      progress: 0,
    );
    emit(state.copyWith(uploads: [...state.uploads, failedUpload]));
  }

  /// Starts the Live Activity for a publish just requested.
  ///
  /// Skipped for a draft held for later: its activity starts when it posts.
  /// A retry re-adds the same event, so it starts again after a failure.
  void _startLiveActivity(DivineVideoDraft draft) {
    final liveActivity = _liveActivity;
    if (liveActivity == null) return;
    try {
      if (_isScheduledDraft?.call(draft) ?? false) return;
      final owner = _currentOwnerPubkey?.call();
      if (owner == null) return;
      liveActivity.startPosting(
        key: draft.id,
        ownerPubkey: owner,
        thumbnail: _readCoverThumbnail(draft),
      );
    } catch (error, stackTrace) {
      _logLiveActivityFailure('start', error, stackTrace);
    }
  }

  void _markLiveActivityLive(String draftId, PublishSuccess result) {
    final liveActivity = _liveActivity;
    if (liveActivity == null) return;
    try {
      final target = _liveTarget(result);
      if (target == null) {
        _endLiveActivity(draftId);
        return;
      }
      runDetached(
        liveActivity.markLive(
          key: draftId,
          postCoordinate: target.coordinate,
          postEventId: target.eventId,
        ),
        'mark the post Live Activity live',
        logName: 'BackgroundPublishBloc',
        category: LogCategory.video,
      );
    } catch (error, stackTrace) {
      _logLiveActivityFailure('mark live', error, stackTrace);
      // A post that cannot be addressed never goes live; without this the
      // activity would sit on "Posting…" until it went stale.
      _endLiveActivity(draftId);
    }
  }

  void _endLiveActivity(String draftId) {
    final liveActivity = _liveActivity;
    if (liveActivity == null) return;
    try {
      runDetached(
        liveActivity.end(key: draftId),
        'end the post Live Activity',
        logName: 'BackgroundPublishBloc',
        category: LogCategory.video,
      );
    } catch (error, stackTrace) {
      _logLiveActivityFailure('end', error, stackTrace);
    }
  }

  void _logLiveActivityFailure(
    String action,
    Object error,
    StackTrace stackTrace,
  ) {
    Log.warning(
      'Could not $action the post Live Activity: $error',
      name: 'BackgroundPublishBloc',
      category: LogCategory.video,
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// The addressable coordinate and event id of a published video, from the
  /// signed event, falling back to the upload's own identifiers. Null when
  /// neither names a post.
  ({String coordinate, String eventId})? _liveTarget(PublishSuccess result) {
    Map<String, dynamic>? body;
    final raw = result.signedEventBody;
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) body = decoded;
      } on FormatException {
        // An unreadable body falls back to the upload's identifiers.
      }
    }
    String? dTag;
    for (final tag in body?['tags'] as List<dynamic>? ?? const []) {
      if (tag is List && tag.length > 1 && tag.first == 'd') {
        dTag = tag[1] as String?;
        break;
      }
    }
    final kind = body?['kind'] as int? ?? NIP71VideoKinds.addressableShortVideo;
    final pubkey = body?['pubkey'] as String? ?? _currentOwnerPubkey?.call();
    final d = dTag ?? result.stableId;
    final eventId = body?['id'] as String? ?? result.eventId;
    if (pubkey == null || d == null || d.isEmpty || eventId == null) {
      return null;
    }
    return (coordinate: '$kind:$pubkey:$d', eventId: eventId);
  }

  /// Reads the draft's cover frame so the post-publish confirmation can
  /// outlive the draft's files.
  ///
  /// Null when the draft carried no cover, the file is already gone, or it
  /// cannot be read — the confirmation renders its placeholder, which is
  /// strictly better than failing the publish over a preview image.
  Future<Uint8List?> _readCoverThumbnail(DivineVideoDraft draft) async {
    final path = draft.coverThumbnailPath;
    if (path == null || path.isEmpty) return null;
    try {
      final file = File(path);
      if (!file.existsSync()) return null;
      return await file.readAsBytes();
    } catch (error) {
      Log.warning(
        'Failed to read cover thumbnail for ${draft.id}: $error',
        name: 'BackgroundPublishBloc',
        category: LogCategory.video,
      );
      return null;
    }
  }

  /// Reclaims a published draft: the publish copy, plus the draft it was
  /// copied from. Sole owner of post-publish draft deletion — the publish
  /// service intentionally leaves the draft in place (see
  /// [VideoPublishService.publishVideo]). Only the rows of a series' episodes
  /// are deleted earlier, in `SeriesPartsPublish`.
  Future<void> _deletePublishedDrafts(DivineVideoDraft publishedDraft) async {
    // The series copy is the only checkpoint and hides the stale source
    // in Library. Keep it until the original is gone, even on interruption.
    if (publishedDraft.sourceDraftId != null && publishedDraft.postsAsSeries) {
      if (await _deleteSourceDraft(publishedDraft)) {
        await _deleteDraft(publishedDraft.id);
      }
      return;
    }
    await _deleteDraft(publishedDraft.id);
    await _deleteSourceDraft(publishedDraft);
  }

  /// Reclaims the draft a publish copy was made from, never the autosave
  /// slot (see [_park]).
  Future<bool> _deleteSourceDraft(DivineVideoDraft publishCopy) async {
    final sourceDraftId = publishCopy.sourceDraftId;
    if (sourceDraftId != null &&
        sourceDraftId != publishCopy.id &&
        sourceDraftId != VideoEditorConstants.autoSaveId) {
      return _deleteDraft(sourceDraftId);
    }
    return true;
  }

  Future<bool> _deleteDraft(String draftId) async {
    try {
      await _draftStorageService.deleteDraft(draftId);
      return true;
    } catch (error, stackTrace) {
      Log.error(
        'Failed to delete publish draft $draftId: $error',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      addError(error, stackTrace);
      return false;
    }
  }

  /// With [requireScheduledPost], a draft without a scheduled post keeps its
  /// status: the creator can cancel the post while its result waits here
  /// behind another upload.
  Future<void> _persistPublishStatus({
    required String draftId,
    required PublishStatus status,
    String? publishError,
    bool requireScheduledPost = false,
    bool propagateFailure = false,
  }) async {
    try {
      final updated = await _draftStorageService.updatePublishStatus(
        draftId: draftId,
        status: status,
        publishError: publishError,
        requireScheduledPost: requireScheduledPost,
      );
      if (!updated && !requireScheduledPost) {
        throw StateError('Draft $draftId was missing during status update');
      }
    } catch (error, stackTrace) {
      Log.error(
        'Failed to persist publish status for draft $draftId: $error',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      addError(error, stackTrace);
      if (propagateFailure) rethrow;
    }
  }
}
