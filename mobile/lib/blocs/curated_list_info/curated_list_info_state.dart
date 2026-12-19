// ABOUTME: State for CuratedListInfoCubit backing the list info sheet: the
// ABOUTME: form's values plus where its save stands.

import 'package:equatable/equatable.dart';

/// Where the list info form's save stands.
enum CuratedListInfoStatus {
  /// The form is open for edits.
  editing,

  /// A save is running and the form waits on its answer.
  saving,

  /// The edit is stored on this device and the form can close while relays answer.
  savedAwaitingRelay,

  /// The save landed.
  saved,

  /// The save failed; the form stays open so nothing typed is lost.
  failure,

  /// This private target exceeds the encryption limit; retrying cannot fit it.
  privateListFull,

  /// The permissions update has no confirmed relay outcome.
  permissionsUnconfirmed,

  /// The edit is stored on this device but no relay accepted it.
  publishFailed,

  /// The list exists, but the video could not be added locally.
  createdWithoutVideo,

  /// The video is saved locally and awaits publication.
  createdWithVideoPendingSync,
}

/// State emitted by `CuratedListInfoCubit`.
class CuratedListInfoState extends Equatable {
  /// Creates an immutable state snapshot.
  const CuratedListInfoState({
    this.status = CuratedListInfoStatus.editing,
    this.name = '',
    this.description = '',
    this.episodeTags = const [],
    this.episodeTagsBaseline = const [],
    this.isPublic = true,
    this.collaboratorPubkeys = const [],
    this.wasPublic,
    this.needsSync = false,
    this.hasRelayConflict = false,
    this.confirmDiscardDraft = false,
    this.permissionRecoveryPending = false,
    this.permissionDraftPending = false,
    this.recoveryReadOnly = false,
    this.storedCollaborators = const [],
    this.visibilityEdited = false,
    this.collaboratorsEdited = false,
    this.collaboratorEditBaseline,
    this.lastAttemptWasSync = false,
    this.episodes = const [],
    this.savedCoverEpisode,
    this.hasSavedChosenCover = false,
    this.pickedCover,
    this.isSeries = false,
    this.playsContinuously = false,
    this.continuousPlaybackEdited = false,
  });

  /// Where the save stands.
  final CuratedListInfoStatus status;

  /// The list name as typed, untrimmed.
  final String name;

  /// The description as typed, untrimmed.
  final String description;

  /// The tags a series' new episodes start with, as picked.
  final List<String> episodeTags;

  /// The series' tags when the sheet opened, or when the relay's version was
  /// last adopted. Only tags picked since are saved, so a rename does not undo
  /// tags set on another device.
  final List<String> episodeTagsBaseline;

  /// Whether the list is, or is about to be, public.
  final bool isPublic;

  /// Full hex pubkeys of the people allowed to add to the list.
  final List<String> collaboratorPubkeys;

  /// Latest saved visibility of the list, or null when creating one.
  final bool? wasPublic;

  /// The existing Sync now action has publication or deletion work to deliver.
  final bool needsSync;

  /// Local edits and a retained relay revision cannot be reconciled safely.
  final bool hasRelayConflict;

  /// The owner is considering an explicit, destructive local recovery choice.
  final bool confirmDiscardDraft;

  /// An acknowledged permission change blocks unrelated edits until settled.
  final bool permissionRecoveryPending;

  /// Offline permission intent awaits explicit Sync, without claiming acceptance.
  final bool permissionDraftPending;

  /// Saved recovery records need verified repair before any mutation is safe.
  final bool recoveryReadOnly;

  /// Confirmed permissions and explicit draft intent survive background Sync.
  final List<String> storedCollaborators;
  final bool visibilityEdited;
  final bool collaboratorsEdited;

  /// Permissions when the current collaborator draft began, until it is reset.
  final List<String>? collaboratorEditBaseline;

  /// Whether delivery refresh may settle the most recent failed attempt.
  final bool lastAttemptWasSync;

  /// The addresses of a series' episodes, in its order. Empty for any other
  /// list, and for a list being created.
  final List<String> episodes;

  /// The address of the episode that covers the series as saved.
  final String? savedCoverEpisode;

  /// Whether the creator chose [savedCoverEpisode], rather than the series
  /// falling back to its first episode.
  final bool hasSavedChosenCover;

  /// Whether saving drops the episode the creator chose as cover: a private
  /// series carries no chosen cover, and making it public again does not
  /// bring the choice back.
  bool get savingDropsChosenCover => hasSavedChosenCover && !isPublic;

  /// The address of the episode picked to cover the series, until it is
  /// saved.
  final String? pickedCover;

  /// The picked cover a save would store: none while the list is private,
  /// since a private series does not say which episodes it holds, and none
  /// once the series has lost that episode.
  String? get coverToSave {
    final picked = pickedCover;
    return isPublic && picked != null && episodes.contains(picked)
        ? picked
        : null;
  }

  /// The address of the episode a save would leave covering the series.
  String? get coverEpisode => coverToSave ?? savedCoverEpisode;

  /// Whether the list is a series, which alone can play as one video and
  /// whose new episodes start with [episodeTags].
  final bool isSeries;

  /// Whether the series plays as one video, its episodes running on into
  /// each other.
  final bool playsContinuously;

  /// Whether the owner changed [playsContinuously] in this form, so saving
  /// sends it rather than leaving the saved choice alone.
  final bool continuousPlaybackEdited;

  /// Whether fields and permissions may be edited.
  bool get canEdit =>
      !isSaving &&
      !permissionDraftPending &&
      !permissionRecoveryPending &&
      !recoveryReadOnly &&
      !hasRelayConflict;

  /// Whether the form edits an existing list rather than creating one.
  bool get isEditing => wasPublic != null;

  /// Whether saving would flip an existing list's visibility.
  bool get visibilityWillChange => wasPublic != null && wasPublic != isPublic;

  /// Whether a save is running.
  bool get isSaving => status == CuratedListInfoStatus.saving;

  /// Whether the form can be submitted as it stands.
  bool get canSubmit => name.trim().isNotEmpty && canEdit;

  /// Whether the form has nothing left to show and can close.
  bool get canClose =>
      status == CuratedListInfoStatus.saved ||
      status == CuratedListInfoStatus.savedAwaitingRelay ||
      status == CuratedListInfoStatus.createdWithoutVideo ||
      status == CuratedListInfoStatus.createdWithVideoPendingSync;

  /// Whether the list can carry collaborators.
  ///
  /// A private list's items are encrypted to its owner alone, so nobody else
  /// could add to it.
  bool get canHaveCollaborators => isPublic;

  /// The collaborators a save would store.
  List<String> get savedCollaboratorPubkeys =>
      canHaveCollaborators ? collaboratorPubkeys : const [];

  /// Copy with the given fields replaced.
  CuratedListInfoState copyWith({
    CuratedListInfoStatus? status,
    String? name,
    String? description,
    List<String>? episodeTags,
    List<String>? episodeTagsBaseline,
    bool? isPublic,
    List<String>? collaboratorPubkeys,
    bool? wasPublic,
    bool? needsSync,
    bool? hasRelayConflict,
    bool? confirmDiscardDraft,
    bool? permissionRecoveryPending,
    bool? permissionDraftPending,
    bool? recoveryReadOnly,
    List<String>? storedCollaborators,
    bool? visibilityEdited,
    bool? collaboratorsEdited,
    List<String>? collaboratorEditBaseline,
    bool? lastAttemptWasSync,
    List<String>? episodes,
    String? savedCoverEpisode,
    bool? hasSavedChosenCover,
    String? pickedCover,
    bool clearPickedCover = false,
    bool? isSeries,
    bool? playsContinuously,
    bool? continuousPlaybackEdited,
  }) {
    return CuratedListInfoState(
      status: status ?? this.status,
      name: name ?? this.name,
      description: description ?? this.description,
      episodeTags: episodeTags ?? this.episodeTags,
      episodeTagsBaseline: episodeTagsBaseline ?? this.episodeTagsBaseline,
      isPublic: isPublic ?? this.isPublic,
      collaboratorPubkeys: collaboratorPubkeys ?? this.collaboratorPubkeys,
      wasPublic: wasPublic ?? this.wasPublic,
      needsSync: needsSync ?? this.needsSync,
      hasRelayConflict: hasRelayConflict ?? this.hasRelayConflict,
      confirmDiscardDraft: confirmDiscardDraft ?? this.confirmDiscardDraft,
      permissionRecoveryPending:
          permissionRecoveryPending ?? this.permissionRecoveryPending,
      permissionDraftPending:
          permissionDraftPending ?? this.permissionDraftPending,
      recoveryReadOnly: recoveryReadOnly ?? this.recoveryReadOnly,
      storedCollaborators: storedCollaborators ?? this.storedCollaborators,
      visibilityEdited: visibilityEdited ?? this.visibilityEdited,
      collaboratorsEdited: collaboratorsEdited ?? this.collaboratorsEdited,
      collaboratorEditBaseline: collaboratorsEdited == false
          ? null
          : collaboratorEditBaseline ?? this.collaboratorEditBaseline,
      lastAttemptWasSync: lastAttemptWasSync ?? this.lastAttemptWasSync,
      episodes: episodes ?? this.episodes,
      savedCoverEpisode: savedCoverEpisode ?? this.savedCoverEpisode,
      hasSavedChosenCover: hasSavedChosenCover ?? this.hasSavedChosenCover,
      pickedCover: clearPickedCover ? null : pickedCover ?? this.pickedCover,
      isSeries: isSeries ?? this.isSeries,
      playsContinuously: playsContinuously ?? this.playsContinuously,
      continuousPlaybackEdited:
          continuousPlaybackEdited ?? this.continuousPlaybackEdited,
    );
  }

  @override
  List<Object?> get props => [
    status,
    name,
    description,
    episodeTags,
    episodeTagsBaseline,
    isPublic,
    collaboratorPubkeys,
    wasPublic,
    needsSync,
    hasRelayConflict,
    confirmDiscardDraft,
    permissionRecoveryPending,
    permissionDraftPending,
    recoveryReadOnly,
    storedCollaborators,
    visibilityEdited,
    collaboratorsEdited,
    collaboratorEditBaseline,
    lastAttemptWasSync,
    episodes,
    savedCoverEpisode,
    hasSavedChosenCover,
    pickedCover,
    isSeries,
    playsContinuously,
    continuousPlaybackEdited,
  ];
}
