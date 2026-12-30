// ABOUTME: BLoC for managing draft video projects in the library
// ABOUTME: Handles loading and deleting drafts with proper state management

import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/draft_summary.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/services/creation_prompt_store.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

part 'drafts_library_event.dart';
part 'drafts_library_state.dart';

/// BLoC for managing draft video projects in the library.
///
/// Loads drafts from [DraftStorageService] and handles deletion.
/// Filters out empty autosaves and already published drafts.
class DraftsLibraryBloc extends Bloc<DraftsLibraryEvent, DraftsLibraryState> {
  DraftsLibraryBloc({
    required DraftStorageService draftStorageService,
    this.includeAutosaveDraft = true,
    this.onlyShareable = false,
    Stream<void>? changes,
  }) : _draftStorageService = draftStorageService,
       super(const DraftsLibraryInitial()) {
    // Restartable, not droppable: a reload asked for *after* a write has to
    // run, and droppable discarded exactly that one whenever a load was
    // already in flight — which is the norm here, because the writes that
    // reclaim a draft land right as the library reopens. The handler only
    // reads and emits, so losing an older one mid-await costs nothing.
    on<DraftsLibraryLoadRequested>(
      _onLoadRequested,
      transformer: restartable(),
    );
    // Duplicate and delete share ONE sequential queue so their handlers never
    // interleave; separate buckets would let one finish mid-flight and emit a
    // stale draft list (see [DraftsLibraryMutationEvent]).
    on<DraftsLibraryMutationEvent>(_onMutation, transformer: sequential());
    _changes = changes?.listen((_) {
      if (!isClosed) add(const DraftsLibraryLoadRequested());
    });
  }

  StreamSubscription<void>? _changes;
  @override
  Future<void> close() async {
    await _changes?.cancel();
    return super.close();
  }

  final DraftStorageService _draftStorageService;

  bool hasReminder(SharedPreferences preferences, String owner, String id) =>
      CreationPromptStore(preferences, owner).reminder?.id == id;

  /// The Library can display legacy rows without an owner. Home cannot
  /// resume those. Keep the previous reminder until this row and viewer
  /// have both been revalidated after the options sheet closes.
  Future<bool> updateReminder({
    required SharedPreferences preferences,
    required String owner,
    required String id,
    required bool cancel,
    required String? Function() currentViewer,
  }) async {
    if (isClosed || owner.isEmpty || currentViewer() != owner) return false;
    final store = CreationPromptStore(preferences, owner);
    if (cancel) return store.cancel(id);
    if (_draftStorageService.ownerPubkey != owner) return false;
    final editable = await _draftStorageService.watchEditableDraft(id).first;
    if (!editable || isClosed || currentViewer() != owner) return false;
    return store.schedule(id);
  }

  /// Whether the in-progress autosave draft may appear in the list.
  ///
  /// The recorder opens its library on top of the session that owns the
  /// autosave, so listing it there would offer the user their own live
  /// session as something to reopen.
  final bool includeAutosaveDraft;

  /// Whether only drafts that can be sent in a message may appear in the list.
  ///
  /// A draft with no clips has nothing to send, so the message composer's
  /// draft picker leaves it out rather than offering a dead choice.
  final bool onlyShareable;

  /// Whether [draft] belongs in the library list.
  ///
  /// Drops published, publishing and scheduled drafts (the last belong to
  /// the Scheduled tab), plus the autosave when it holds nothing yet or
  /// [includeAutosaveDraft] is off, and drafts that cannot be sent when
  /// [onlyShareable] is on.
  bool _isListable(DraftSummary draft) {
    if (draft.isSeriesPart) return false;
    if (draft.id == VideoEditorConstants.autoSaveId &&
        (!includeAutosaveDraft || draft.clipCount == 0)) {
      return false;
    }
    if (onlyShareable && !draft.canPost) return false;
    return draft.publishStatus != PublishStatus.published &&
        draft.publishStatus != PublishStatus.publishing &&
        draft.publishStatus != PublishStatus.scheduled;
  }

  /// The Series tab can be opened before the Drafts tab has loaded.
  Future<List<DraftSummary>> loadSeriesCandidates(String owner) async {
    if (isClosed || _draftStorageService.ownerPubkey != owner) return const [];
    final drafts = await _draftStorageService.getDraftSummaries();
    return drafts.where((d) => d.canAddToSeries && _isListable(d)).toList();
  }

  /// The storage service is bound to the account that opened the Library.
  /// The draft table change will refresh any visible rows.
  ///
  /// The drafts also get [episodeTags], the tags the series gives its new
  /// episodes.
  Future<bool> addToSeries({
    required String owner,
    required Set<String> ids,
    required VideoSeriesSelection series,
    List<String> episodeTags = const [],
  }) async {
    if (isClosed || _draftStorageService.ownerPubkey != owner) return false;
    return _draftStorageService.addToSeries(
      ids,
      series,
      episodeTags: episodeTags,
    );
  }

  /// Fetch current content only when Post is selected; never retain it in state.
  Future<DivineVideoDraft?> loadDraftForPost(String id) =>
      _loadListableDraft(() => _draftStorageService.getDraftForPost(id));

  /// Load the full composition for sharing, including any missing sources
  /// so the exporter can refuse an incomplete project.
  Future<DivineVideoDraft?> loadDraftForShare(String id) =>
      _loadListableDraft(() => _draftStorageService.getDraftById(id));

  Future<DivineVideoDraft?> _loadListableDraft(
    Future<DivineVideoDraft?> Function() load,
  ) async {
    try {
      final draft = await load();
      if (draft == null ||
          !draft.canPost ||
          !_isListable(DraftSummary.fromDraft(draft))) {
        return null;
      }
      if (draft.postsAsSeries &&
          await _draftStorageService.isPendingSeriesDraft(draft.id)) {
        return null;
      }
      return draft;
    } on Object catch (error, stack) {
      addError(error, stack);
      return null;
    }
  }

  Future<void> _onMutation(
    DraftsLibraryMutationEvent event,
    Emitter<DraftsLibraryState> emit,
  ) {
    return switch (event) {
      DraftsLibraryDuplicateRequested() => _onDuplicateRequested(event, emit),
      DraftsLibraryDeleteRequested() => _onDeleteRequested(event, emit),
    };
  }

  Future<void> _onLoadRequested(
    DraftsLibraryLoadRequested event,
    Emitter<DraftsLibraryState> emit,
  ) async {
    // Every draft write reloads the list; what it shows stays until then.
    if (state.listedDrafts == null) emit(const DraftsLibraryLoading());

    try {
      final allDrafts = await _draftStorageService.getDraftSummaries();

      final filteredDrafts = allDrafts.where(_isListable).toList()
        ..sort((a, b) => b.lastModified.compareTo(a.lastModified));

      Log.debug(
        '📚 Loaded ${filteredDrafts.length} drafts',
        name: 'DraftsLibraryBloc',
        category: LogCategory.video,
      );

      emit(DraftsLibraryLoaded(drafts: filteredDrafts));
    } catch (e, stackTrace) {
      Log.error(
        '📚 Failed to load drafts: $e',
        name: 'DraftsLibraryBloc',
        category: LogCategory.video,
      );
      addError(e, stackTrace);
      emit(const DraftsLibraryError());
    }
  }

  Future<void> _onDuplicateRequested(
    DraftsLibraryDuplicateRequested event,
    Emitter<DraftsLibraryState> emit,
  ) async {
    final currentDrafts = state.listedDrafts;
    if (currentDrafts == null) return;

    DraftSummary? summary;
    for (final draft in currentDrafts) {
      if (draft.id == event.draftId) {
        summary = draft;
        break;
      }
    }
    if (summary == null) return;

    try {
      Log.info(
        '📚 Duplicating draft: ${event.draftId}',
        name: 'DraftsLibraryBloc',
        category: LogCategory.video,
      );

      final source = await _draftStorageService.getValidatedDraftById(
        event.draftId,
      );
      // Deleted, emptied of media or unreadable since the list loaded: an
      // expected outcome, so it must not reach the observer as a StateError.
      if (source == null) {
        Log.warning(
          '📚 Draft ${event.draftId} is no longer available to duplicate',
          name: 'DraftsLibraryBloc',
          category: LogCategory.video,
        );
        emit(DraftsLibraryDuplicateFailed(drafts: currentDrafts));
        emit(DraftsLibraryLoaded(drafts: currentDrafts));
        return;
      }
      final copy = source.duplicate(title: event.newTitle);
      await _draftStorageService.saveDraft(copy);

      final updatedDrafts = [...currentDrafts, DraftSummary.fromDraft(copy)]
        ..sort((a, b) => b.lastModified.compareTo(a.lastModified));

      emit(DraftsLibraryDraftDuplicated(drafts: updatedDrafts));
      emit(DraftsLibraryLoaded(drafts: updatedDrafts));
    } catch (e, stackTrace) {
      Log.error(
        '📚 Failed to duplicate draft: $e',
        name: 'DraftsLibraryBloc',
        category: LogCategory.video,
      );
      addError(e, stackTrace);
      emit(DraftsLibraryDuplicateFailed(drafts: currentDrafts));
      emit(DraftsLibraryLoaded(drafts: currentDrafts));
    }
  }

  Future<void> _onDeleteRequested(
    DraftsLibraryDeleteRequested event,
    Emitter<DraftsLibraryState> emit,
  ) async {
    final currentDrafts = state.listedDrafts;
    if (currentDrafts == null) return;

    try {
      Log.info(
        '📚 Deleting draft: ${event.draftId}',
        name: 'DraftsLibraryBloc',
        category: LogCategory.video,
      );

      await _draftStorageService.deleteListedDraft(event.draftId);

      // Update the list by removing the deleted draft
      final updatedDrafts = currentDrafts
          .where((d) => d.id != event.draftId)
          .toList();

      emit(DraftsLibraryDraftDeleted(drafts: updatedDrafts));
      emit(DraftsLibraryLoaded(drafts: updatedDrafts));
    } catch (e, stackTrace) {
      Log.error(
        '📚 Failed to delete draft: $e',
        name: 'DraftsLibraryBloc',
        category: LogCategory.video,
      );
      addError(e, stackTrace);
      emit(DraftsLibraryDeleteFailed(drafts: currentDrafts));
      emit(DraftsLibraryLoaded(drafts: currentDrafts));
    }
  }
}
