// ABOUTME: Cubit for the list info sheet: holds the form's values and creates
// ABOUTME: or updates the curated list when the form is submitted.

import 'package:collection/collection.dart';
import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nip19/pubkeys_equal.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/curated_list_info/curated_list_info_state.dart';
import 'package:openvine/services/curated_list_service.dart';

export 'package:openvine/blocs/curated_list_info/curated_list_info_state.dart';

/// Drives the sheet that creates a curated list or edits one's info.
///
/// One instance lives for one visit to the sheet. It outlives the sheet by
/// the length of a save still waiting on a relay, so that a rename which let
/// the sheet close early can still report that no relay accepted it.
class CuratedListInfoCubit extends Cubit<CuratedListInfoState>
    with CloseGuardedEmit<CuratedListInfoState> {
  /// Creates the cubit for one visit to the sheet.
  ///
  /// Pass [existingList] to edit that list; leave it out to create one.
  /// [videoEventId] is added to a newly created list, by the video's
  /// [videoAddress] when it has one, so the item outlives an edit (#7135).
  ///
  /// [resolveService] is asked for the service when a save starts: the app
  /// builds a new one when its relay client is replaced, and a save has to
  /// reach the one it holds then. It answers null when there is none.
  CuratedListInfoCubit({
    required CuratedListService? Function() resolveService,
    required String? Function() currentOwnerPubkey,
    CuratedList? existingList,
    String? videoEventId,
    String? videoAddress,
  }) : _resolveService = resolveService,
       _currentOwnerPubkey = currentOwnerPubkey,
       _openingOwnerPubkey = currentOwnerPubkey(),
       _listOwnerPubkey = existingList?.pubkey,
       _listId = existingList?.authorScopedId,
       _writesDescription =
           existingList?.localEditDraft?.desired.description !=
           existingList?.localEditDraft?.baseline.description,
       _savedEpisodeTags = existingList?.tags ?? const [],
       _video = videoEventId == null
           ? null
           : CuratedListVideo(eventId: videoEventId, address: videoAddress),
       super(
         CuratedListInfoState(
           name: _initialName(existingList),
           description: _initialDescription(existingList),
           episodeTags: _initialEpisodeTags(existingList),
           isPublic:
               (existingList?.localEditDraft?.desired ??
                       existingList?.publicationTarget)
                   ?.isPublic ??
               true,
           collaboratorPubkeys:
               (existingList?.localEditDraft?.desired ??
                       existingList?.publicationTarget)
                   ?.allowedCollaborators ??
               const [],
           storedCollaborators: existingList?.allowedCollaborators ?? const [],
           wasPublic: existingList?.isPublic,
           needsSync: existingList?.needsSync ?? false,
           hasRelayConflict: existingList?.hasRelayConflict ?? false,
           permissionRecoveryPending:
               existingList?.hasPendingPermissionRecovery ?? false,
           permissionDraftPending:
               existingList?.hasPendingPermissionDraft ?? false,
           recoveryReadOnly: resolveService()?.recoveryNeedsRepair ?? false,
           episodes: _episodesOf(existingList),
           savedCoverEpisode: _coverOf(existingList),
           hasSavedChosenCover: _hasChosenCover(existingList),
           isSeries: existingList?.isSeries ?? false,

           playsContinuously:
               (existingList?.localEditDraft?.desired ?? existingList)
                   ?.playsContinuously ??
               false,
         ),
       );

  static List<String> _episodesOf(CuratedList? list) =>
      list == null || !list.isSeries
      ? const []
      : List.unmodifiable({...list.seriesEpisodes});

  static String? _coverOf(CuratedList? list) =>
      list == null || !list.isSeries ? null : list.coverEpisode;

  static bool _hasChosenCover(CuratedList? list) =>
      list != null &&
      list.hasChosenCover &&
      list.coverEpisode == list.thumbnailEventId;

  static String _initialName(CuratedList? list) {
    final draft = list?.localEditDraft;
    return draft != null && draft.desired.name != draft.baseline.name
        ? draft.desired.name
        : list?.name ?? '';
  }

  static String _initialDescription(CuratedList? list) {
    final draft = list?.localEditDraft;
    return draft != null &&
            draft.desired.description != draft.baseline.description
        ? draft.desired.description ?? ''
        : list?.description ?? '';
  }

  static List<String> _initialEpisodeTags(CuratedList? list) {
    final draft = list?.localEditDraft;
    return draft != null &&
            !const ListEquality<String>().equals(
              draft.desired.tags,
              draft.baseline.tags,
            )
        ? draft.desired.tags
        : list?.tags ?? const [];
  }

  final CuratedListService? Function() _resolveService;
  final String? Function() _currentOwnerPubkey;
  final String? _openingOwnerPubkey;
  final String? _listOwnerPubkey;
  // The local coordinate is author-qualified; the model retains its raw d-tag.
  final String? _listId;

  /// The author-scoped id of the list being edited, or null for a new one.
  String? get listId => _listId;

  /// The series' tags when the sheet opened. Only tags picked since are
  /// saved, so a rename does not undo tags set on another device.
  final List<String> _savedEpisodeTags;

  bool get isSessionCurrent =>
      _openingOwnerPubkey != null &&
      _openingOwnerPubkey.isNotEmpty &&
      _currentOwnerPubkey() == _openingOwnerPubkey;

  final CuratedListVideo? _video;

  // The signed revision can arrive after this sheet opens. A blank field
  // from an older cache must not clear a description the user never edited.
  bool _writesDescription;

  /// Refreshes saved delivery and permissions without replacing unsaved edits.
  ///
  /// Untouched permission fields follow the latest saved target. A draft stays
  /// visible and still needs Save and any required privacy confirmation.
  void refreshRecoveryReadOnly({bool refreshSavedList = true}) {
    if (isClosed || !isSessionCurrent) return;
    final service = _resolveService();
    if (service == null) return;
    final recoveryReadOnly = service.recoveryNeedsRepair;
    final list = !recoveryReadOnly && refreshSavedList
        ? _currentList(service)
        : null;
    final refreshed = _withSavedState(
      list,
      recoveryReadOnly: recoveryReadOnly,
    );
    if (refreshed != state) emitIfOpen(refreshed);
  }

  void _refreshRecoveryHold() {
    if (isClosed || !isSessionCurrent) return;
    final service = _resolveService();
    if (service == null) return;
    final recoveryReadOnly = service.recoveryNeedsRepair;
    if (state.recoveryReadOnly != recoveryReadOnly) {
      emitIfOpen(state.copyWith(recoveryReadOnly: recoveryReadOnly));
    }
  }

  CuratedList? _currentList(CuratedListService service) {
    final lookupId = _listId;
    if (lookupId == null || _listOwnerPubkey != _openingOwnerPubkey) {
      return null;
    }
    final list = service.getListById(lookupId);
    return list?.pubkey == _listOwnerPubkey ? list : null;
  }

  CuratedListInfoState _withSavedState(
    CuratedList? list, {
    required bool recoveryReadOnly,
    CuratedListInfoStatus? status,
  }) {
    if (list == null) {
      return state.copyWith(
        status: status,
        recoveryReadOnly: recoveryReadOnly,
      );
    }
    final target = list.localEditDraft?.desired ?? list.publicationTarget;
    final episodes = _episodesOf(list);
    return state.copyWith(
      // The same episodes keep the list their videos were read for.
      episodes: const ListEquality<String>().equals(episodes, state.episodes)
          ? null
          : episodes,
      savedCoverEpisode: _coverOf(list),
      hasSavedChosenCover: _hasChosenCover(list),
      // Later background delivery settles a failed retry, but cannot settle an
      // unrelated failed Save or claim that its unsaved values were stored.
      status:
          status ??
          (state.lastAttemptWasSync &&
                  state.status == CuratedListInfoStatus.failure &&
                  !list.needsSync
              ? CuratedListInfoStatus.editing
              : null),
      isPublic: state.visibilityEdited ? state.isPublic : target.isPublic,
      collaboratorPubkeys: state.collaboratorsEdited
          ? state.collaboratorPubkeys
          : target.allowedCollaborators,
      storedCollaborators: list.allowedCollaborators,
      wasPublic: list.isPublic,
      needsSync: list.needsSync,
      hasRelayConflict: list.hasRelayConflict,
      permissionRecoveryPending: list.hasPendingPermissionRecovery,
      permissionDraftPending: list.hasPendingPermissionDraft,
      recoveryReadOnly: recoveryReadOnly,
      isSeries: list.isSeries,
      playsContinuously: state.continuousPlaybackEdited
          ? state.playsContinuously
          : (list.localEditDraft?.desired ?? list).playsContinuously,
    );
  }

  /// Records the list name as typed.
  void nameChanged(String name) {
    _refreshRecoveryHold();
    if (!state.canEdit) return;
    emitIfOpen(
      state.copyWith(name: name, status: CuratedListInfoStatus.editing),
    );
  }

  /// Records the description as typed.
  void descriptionChanged(String description) {
    _refreshRecoveryHold();
    if (!state.canEdit) return;
    _writesDescription = true;
    emitIfOpen(
      state.copyWith(
        description: description,
        status: CuratedListInfoStatus.editing,
      ),
    );
  }

  /// Records whether the series should play as one video.
  void continuousPlaybackChanged({required bool continuous}) {
    _refreshRecoveryHold();
    if (!state.canEdit || !state.isSeries) return;
    emitIfOpen(
      state.copyWith(
        playsContinuously: continuous,
        continuousPlaybackEdited: true,
        status: CuratedListInfoStatus.editing,
      ),
    );
  }

  /// Records the tags a series' new episodes start with.
  void episodeTagsChanged(List<String> tags) {
    _refreshRecoveryHold();
    if (!state.canEdit || !state.isSeries) return;
    emitIfOpen(
      state.copyWith(episodeTags: tags, status: CuratedListInfoStatus.editing),
    );
  }

  /// Records whether the list should be public.
  void visibilityChanged({required bool isPublic}) {
    _refreshRecoveryHold();
    if (!state.canEdit) return;
    emitIfOpen(
      state.copyWith(
        isPublic: isPublic,
        visibilityEdited: true,
        status: CuratedListInfoStatus.editing,
      ),
    );
  }

  /// Records the episode at [episode] as the series' cover.
  void coverPicked({required String episode}) {
    _refreshRecoveryHold();
    if (!state.canEdit || !state.episodes.contains(episode)) return;
    emitIfOpen(
      state.copyWith(
        pickedCover: episode,
        status: CuratedListInfoStatus.editing,
      ),
    );
  }

  /// Replaces the collaborators with [picked], keeping any the picker was
  /// never offered.
  ///
  /// [offered] is the full set the picker opened with, including fallback
  /// profiles whose names have not resolved. A caller that intentionally
  /// offers only part of that set must not remove permissions it did not offer.
  /// [viewerPubkey] is dropped from the result: the
  /// owner is not their own collaborator.
  void collaboratorsPicked({
    required Set<String> offered,
    required Set<String> picked,
    String? viewerPubkey,
  }) {
    // TODO(#8198): No screen calls this while video lists hide collaborators
    // (#10501). Kept so the collaboration work can let owners choose them.
    _refreshRecoveryHold();
    if (!state.canEdit || isClosed || !isSessionCurrent) return;
    final baseline = state.collaboratorsEdited
        ? state.collaboratorEditBaseline
        : List<String>.unmodifiable(state.storedCollaborators);
    final neverOffered = state.collaboratorPubkeys.where(
      (pubkey) => !offered.contains(pubkey),
    );
    final next = <String>{...picked, ...neverOffered}
        .where(
          (pubkey) =>
              viewerPubkey == null || !pubkeysEqual(pubkey, viewerPubkey),
        )
        .toList();
    emitIfOpen(
      state.copyWith(
        collaboratorPubkeys: next,
        collaboratorEditBaseline: baseline,
        collaboratorsEdited: true,
        status: CuratedListInfoStatus.editing,
      ),
    );
  }

  /// Opens the inline explanation before any saved local edit is discarded.
  void requestDiscardDraft() {
    refreshRecoveryReadOnly();
    if (!isSessionCurrent ||
        state.isSaving ||
        (!state.hasRelayConflict && !state.permissionDraftPending) ||
        state.recoveryReadOnly ||
        state.permissionRecoveryPending) {
      return;
    }
    emitIfOpen(state.copyWith(confirmDiscardDraft: true));
  }

  /// Keeps the retained local edit unchanged.
  void cancelDiscardDraft() {
    if (!state.isSaving) emitIfOpen(state.copyWith(confirmDiscardDraft: false));
  }

  /// Adopts a fresh relay copy only after the owner confirms the data-loss choice.
  Future<void> discardDraftAndAdoptRelay() async {
    final listId = _listId;
    final service = _resolveService();
    if (!isSessionCurrent ||
        isClosed ||
        listId == null ||
        service == null ||
        !state.confirmDiscardDraft ||
        (!state.hasRelayConflict && !state.permissionDraftPending) ||
        state.isSaving ||
        state.recoveryReadOnly ||
        state.permissionRecoveryPending ||
        _currentList(service) == null) {
      return;
    }
    emitIfOpen(state.copyWith(status: CuratedListInfoStatus.saving));
    var adopted = false;
    try {
      adopted = await service.discardLocalEditsAndAdoptRelay(listId);
    } catch (error, stackTrace) {
      addError(error, stackTrace);
    }
    if (isClosed || !isSessionCurrent) return;
    final list = identical(service, _resolveService())
        ? _currentList(service)
        : null;
    if (!adopted || list == null) {
      emitIfOpen(state.copyWith(status: CuratedListInfoStatus.failure));
      return;
    }
    _writesDescription = false;
    emitIfOpen(
      _withSavedState(
        list,
        recoveryReadOnly: service.recoveryNeedsRepair,
        status: CuratedListInfoStatus.editing,
      ).copyWith(
        name: list.name,
        description: list.description ?? '',
        episodeTags: list.tags,
        isPublic: list.publicationTarget.isPublic,
        collaboratorPubkeys: list.publicationTarget.allowedCollaborators,
        playsContinuously: list.playsContinuously,
        visibilityEdited: false,
        collaboratorsEdited: false,
        continuousPlaybackEdited: false,
        confirmDiscardDraft: false,
        clearPickedCover: true,
      ),
    );
  }

  /// Completes only previously confirmed recovery or pending delivery.
  Future<void> retrySync() async {
    refreshRecoveryReadOnly();
    final listId = _listId;
    final service = _resolveService();
    if (listId == null ||
        service == null ||
        state.isSaving ||
        state.recoveryReadOnly ||
        !isSessionCurrent) {
      return;
    }
    if (_currentList(service) == null) {
      emitIfOpen(state.copyWith(status: CuratedListInfoStatus.failure));
      return;
    }
    emitIfOpen(
      state.copyWith(
        status: CuratedListInfoStatus.saving,
        lastAttemptWasSync: true,
      ),
    );
    var recovered = false;
    try {
      recovered = await service.retryListSync(listId);
    } catch (error, stackTrace) {
      addError(error, stackTrace);
    }
    if (!isSessionCurrent || isClosed) return;
    if (!identical(service, _resolveService())) {
      refreshRecoveryReadOnly();
      emitIfOpen(state.copyWith(status: CuratedListInfoStatus.failure));
      return;
    }
    final recoveryReadOnly = service.recoveryNeedsRepair;
    final list = recoveryReadOnly ? null : _currentList(service);
    emitIfOpen(
      _withSavedState(
        list,
        status: recovered && list != null
            ? CuratedListInfoStatus.editing
            : CuratedListInfoStatus.failure,
        recoveryReadOnly: recoveryReadOnly,
      ),
    );
  }

  /// Creates the list, or saves the edits to it.
  ///
  /// Ends in [CuratedListInfoStatus.saved] or
  /// [CuratedListInfoStatus.failure]. A creation whose list exists but did
  /// not take the video ends in [CuratedListInfoStatus.createdWithoutVideo].
  /// A locally added video awaiting publication ends in
  /// [CuratedListInfoStatus.createdWithVideoPendingSync]. Permissions edits
  /// without a confirmed relay outcome end in
  /// [CuratedListInfoStatus.permissionsUnconfirmed].
  /// An edit that leaves visibility and collaborator permissions unchanged
  /// passes through [CuratedListInfoStatus.savedAwaitingRelay] first and can end in
  /// [CuratedListInfoStatus.publishFailed] instead.
  Future<void> submitted() async {
    _refreshRecoveryHold();
    if (!state.canSubmit) return;
    if (!isSessionCurrent) {
      emitIfOpen(state.copyWith(status: CuratedListInfoStatus.failure));
      return;
    }

    final name = state.name.trim();
    final description = state.description.trim();
    final episodeTags = state.episodeTags;
    final isPublic = state.isPublic;
    final collaborators = state.savedCollaboratorPubkeys;
    final visibilityWillChange = state.visibilityWillChange;
    final cover = state.coverToSave;
    final continuousPlayback = state.continuousPlaybackEdited
        ? state.playsContinuously
        : null;
    final service = _resolveService();
    final listId = _listId;

    emitIfOpen(
      state.copyWith(
        status: CuratedListInfoStatus.saving,
        lastAttemptWasSync: false,
      ),
    );
    if (service == null) {
      emitIfOpen(state.copyWith(status: CuratedListInfoStatus.failure));
      return;
    }

    try {
      if (listId != null &&
          (_listOwnerPubkey == null ||
              _listOwnerPubkey != _openingOwnerPubkey ||
              service.getListById(listId)?.pubkey != _listOwnerPubkey)) {
        emitIfOpen(state.copyWith(status: CuratedListInfoStatus.failure));
        return;
      }
      if (listId == null) {
        final created = await service.createList(
          name: name,
          description: description.isEmpty ? null : description,
          isPublic: isPublic,
          isCollaborative: collaborators.isNotEmpty,
          allowedCollaborators: collaborators,
        );
        if (!isSessionCurrent) {
          emitIfOpen(state.copyWith(status: CuratedListInfoStatus.failure));
          return;
        }
        // createList catches its own exceptions and answers with null.
        if (created == null) {
          emitIfOpen(state.copyWith(status: CuratedListInfoStatus.failure));
          return;
        }
        final video = _video;
        // addVideoToList answers false for a private list with no room or a
        // publish no relay took; the list exists either way, so the form
        // closes and the opener hands the outcome to its caller.
        final videoAdded =
            video == null ||
            await service.addVideoToList(
              created.authorScopedId,
              video.reference,
            );
        if (!isSessionCurrent) {
          emitIfOpen(state.copyWith(status: CuratedListInfoStatus.failure));
          return;
        }
        final createdList = videoAdded
            ? null
            : service.getListById(created.authorScopedId);
        final pendingVideo =
            video != null && createdList != null && video.isIn(createdList);
        emitIfOpen(
          state.copyWith(
            visibilityEdited: false,
            collaboratorsEdited: false,
            status: videoAdded
                ? CuratedListInfoStatus.saved
                : pendingVideo
                ? CuratedListInfoStatus.createdWithVideoPendingSync
                : CuratedListInfoStatus.createdWithoutVideo,
          ),
        );
        return;
      }

      // Keep the draft's baseline even if background sync refreshed storage.
      final collaboratorBaseline =
          state.collaboratorEditBaseline ?? state.storedCollaborators;
      // Only an explicit permissions edit or privacy flip changes collaborators.
      final writesCollaborators =
          (visibilityWillChange && !isPublic) ||
          !const SetEquality<String>().equals(
            collaborators.toSet(),
            collaboratorBaseline.toSet(),
          );
      // Only a flip sends visibility: the list may have changed since the
      // sheet opened, and resending the opening value would undo that.
      final permissionsWillChange = visibilityWillChange || writesCollaborators;
      var publicationUnconfirmed = false;
      final update = service.updateListWithResult(
        listId: listId,
        name: name,
        description: _writesDescription ? description : null,
        // A chosen cover publishes no image: clients that read only a list's
        // image would show the episode's thumbnail without its warnings. An
        // empty one clears any image the series published before.
        imageUrl: cover == null ? null : '',
        thumbnailEventId: cover,

        tags:
            state.isSeries &&
                !const ListEquality<String>().equals(
                  episodeTags,
                  _savedEpisodeTags,
                )
            ? episodeTags
            : null,
        isPublic: visibilityWillChange ? isPublic : null,
        isCollaborative: writesCollaborators ? collaborators.isNotEmpty : null,
        allowedCollaborators: writesCollaborators ? collaborators : null,
        previousAllowedCollaborators: writesCollaborators
            ? collaboratorBaseline
            : null,
        continuousPlayback: continuousPlayback,
        onPublicationUnconfirmed: permissionsWillChange
            ? () => publicationUnconfirmed = true
            : null,
        onLocalSaved: permissionsWillChange
            ? null
            : () {
                if (isSessionCurrent) {
                  emitIfOpen(
                    state.copyWith(
                      visibilityEdited: false,
                      collaboratorsEdited: false,
                      status: CuratedListInfoStatus.savedAwaitingRelay,
                    ),
                  );
                }
              },
      );

      // Explicit visibility and collaborator changes wait for relay acceptance.
      // A missing acknowledgement is not proof that the relay did not receive
      // the change, so keep that outcome separate from a rejected/local save.
      if (permissionsWillChange) {
        final updated = await update;
        if (!isSessionCurrent) {
          emitIfOpen(state.copyWith(status: CuratedListInfoStatus.failure));
          return;
        }
        final pending = service.getListById(listId);
        emitIfOpen(
          state.copyWith(
            visibilityEdited: updated.succeeded ? false : null,
            collaboratorsEdited: updated.succeeded ? false : null,
            needsSync: pending?.needsSync ?? false,
            permissionRecoveryPending:
                pending?.hasPendingPermissionRecovery ?? false,
            permissionDraftPending: pending?.hasPendingPermissionDraft ?? false,
            status: updated.succeeded
                ? CuratedListInfoStatus.saved
                : updated.rejection ==
                      CuratedListUpdateRejection.privateListFull
                ? CuratedListInfoStatus.privateListFull
                : publicationUnconfirmed ||
                      pending?.hasPendingPermissionDraft == true
                ? CuratedListInfoStatus.permissionsUnconfirmed
                : CuratedListInfoStatus.failure,
          ),
        );
        return;
      }

      await _closeThenAwait(update);
    } catch (error, stackTrace) {
      // Expected domain or network failure: surfaced through the status, not
      // Crashlytics, per the reportable-error decision matrix.
      addError(error, stackTrace);
      final pending = isSessionCurrent && _listId != null
          ? _resolveService()?.getListById(_listId)
          : null;
      emitIfOpen(
        state.copyWith(
          needsSync: pending?.needsSync ?? state.needsSync,
          permissionRecoveryPending:
              pending?.hasPendingPermissionRecovery ??
              state.permissionRecoveryPending,
          status: state.status == CuratedListInfoStatus.savedAwaitingRelay
              ? CuratedListInfoStatus.publishFailed
              : CuratedListInfoStatus.failure,
        ),
      );
    }
  }

  /// Lets the form close, then reports how [update] ended.
  ///
  /// The service emits the local milestone only after this edit reaches
  /// storage, including when it was queued behind another publication.
  Future<void> _closeThenAwait(
    Future<CuratedListUpdateResult> update,
  ) async {
    final published = await update;
    if (!isSessionCurrent) {
      emitIfOpen(state.copyWith(status: CuratedListInfoStatus.failure));
      return;
    }
    emitIfOpen(
      state.copyWith(
        visibilityEdited: published.succeeded ? false : null,
        collaboratorsEdited: published.succeeded ? false : null,
        status: published.succeeded
            ? CuratedListInfoStatus.saved
            : published.rejection == CuratedListUpdateRejection.privateListFull
            ? CuratedListInfoStatus.privateListFull
            : state.status == CuratedListInfoStatus.savedAwaitingRelay
            ? CuratedListInfoStatus.publishFailed
            : CuratedListInfoStatus.failure,
      ),
    );
  }
}
