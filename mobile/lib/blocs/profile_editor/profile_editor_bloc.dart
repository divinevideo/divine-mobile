// ABOUTME: BLoC for orchestrating profile save and username claiming
// ABOUTME: Claims the username on the registry before publishing kind 0,
// ABOUTME: so kind 0 with a divine.video nip05 is never broadcast unless the
// ABOUTME: corresponding registry entry is in place. Owns the staged
// ABOUTME: avatar upload for the current edit session; Save remains the
// ABOUTME: only publish point.

import 'dart:typed_data';
import 'dart:ui' show Color;

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/profile_editor/reportable_sites.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/services/mention_resolution_service.dart';
import 'package:openvine/services/staged_profile_media_store.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:stream_transform/stream_transform.dart';
import 'package:unified_logger/unified_logger.dart';

part 'profile_editor_event.dart';
part 'profile_editor_state.dart';

UsernameValidationError _usernameValidationErrorFor(
  DivineUsernameValidationFailure? failure,
) => switch (failure) {
  DivineUsernameValidationFailure.invalidLength =>
    UsernameValidationError.invalidLength,
  DivineUsernameValidationFailure.leadingOrTrailingHyphen =>
    UsernameValidationError.invalidHyphenPlacement,
  DivineUsernameValidationFailure.invalidCharacters =>
    UsernameValidationError.invalidCharacters,
  DivineUsernameValidationFailure.required ||
  null => UsernameValidationError.invalidFormat,
};

/// External NIP-05 format: `local-part@domain` per NIP-05 spec.
/// Local part: a-z0-9-_. (lowercase only).
/// Domain: standard DNS format with at least one dot and 2+ char TLD.
final _externalNip05Pattern = RegExp(
  r'^[a-z0-9._-]+@([a-z0-9-]+\.)+[a-z]{2,}$',
);

/// Debounce duration for username validation
const _debounceDuration = Duration(milliseconds: 500);

/// Event transformer that debounces and restarts on new events
EventTransformer<E> _debounceRestartable<E>() {
  return (events, mapper) {
    return restartable<E>().call(events.debounce(_debounceDuration), mapper);
  };
}

/// BLoC for orchestrating profile publishing and username claiming.
class ProfileEditorBloc extends Bloc<ProfileEditorEvent, ProfileEditorState> {
  ProfileEditorBloc({
    required ProfileRepository profileRepository,
    required BlossomUploadService blossomUploadService,
    required bool hasExistingProfile,
    MentionResolutionService? mentionResolutionService,
    String? currentUserPubkey,
    StagedProfileMediaStore? stagedProfileMediaStore,
  }) : _profileRepository = profileRepository,
       _blossomUploadService = blossomUploadService,
       _hasExistingProfile = hasExistingProfile,
       _mentionResolutionService =
           mentionResolutionService ??
           MentionResolutionService(profileRepository: profileRepository),
       _currentUserPubkey = currentUserPubkey,
       _stagedProfileMediaStore = stagedProfileMediaStore,
       super(_initialState(stagedProfileMediaStore, currentUserPubkey)) {
    on<InitialProfileFieldsSet>(_onInitialProfileFieldsSet);
    on<DisplayNameChanged>(_onDisplayNameChanged);
    on<AboutChanged>(_onAboutChanged);
    on<WebsiteChanged>(_onWebsiteChanged);
    on<ProfileEditDiscarded>(_onProfileEditDiscarded);
    on<InitialUsernameSet>(_onInitialUsernameSet);
    on<InitialPersistedPictureSet>(_onInitialPersistedPictureSet);
    on<ProfileSaved>(_onProfileSaved);
    on<ProfileNip05Saved>(_onProfileNip05Saved);
    on<ProfileSaveConfirmed>(_onProfileSaveConfirmed);
    on<UsernameChanged>(
      _onUsernameChanged,
      transformer: _debounceRestartable(),
    );
    on<Nip05ModeChanged>(_onNip05ModeChanged);
    on<ExternalNip05Changed>(_onExternalNip05Changed);
    on<InitialExternalNip05Set>(_onInitialExternalNip05Set);
    on<InitialNip05Cleared>(_onInitialNip05Cleared);
    on<UsernameRechecked>(_onUsernameRechecked);
    // Drop concurrent upload requests while one is already in flight.
    // The UI disables avatar-source actions during upload; this prevents a
    // second file/bytes pick from interleaving if a caller dispatches anyway.
    on<ProfilePictureUploadRequested>(
      _onProfilePictureUploadRequested,
      transformer: droppable(),
    );
    on<ProfilePictureUploadCleared>(_onProfilePictureUploadCleared);
    on<ProfilePictureCleared>(_onProfilePictureCleared);
    on<ProfilePictureUrlSet>(_onProfilePictureUrlSet);
    on<InitialPersistedBannerSet>(_onInitialPersistedBannerSet);
    on<ProfileBannerUploadRequested>(
      _onProfileBannerUploadRequested,
      transformer: droppable(),
    );
    on<ProfileBannerColorSelected>(_onProfileBannerColorSelected);
    on<ProfileBannerUrlSet>(_onProfileBannerUrlSet);
    on<ProfileBannerCleared>(_onProfileBannerCleared);
  }

  final ProfileRepository _profileRepository;
  final BlossomUploadService _blossomUploadService;
  final bool _hasExistingProfile;
  final MentionResolutionService _mentionResolutionService;
  final String? _currentUserPubkey;
  final StagedProfileMediaStore? _stagedProfileMediaStore;

  static ProfileEditorState _initialState(
    StagedProfileMediaStore? stagedProfileMediaStore,
    String? currentUserPubkey,
  ) {
    if (stagedProfileMediaStore == null || currentUserPubkey == null) {
      return const ProfileEditorState();
    }
    final StagedProfileMedia? staged;
    try {
      staged = stagedProfileMediaStore.load(currentUserPubkey);
    } on Object {
      return const ProfileEditorState();
    }
    if (staged == null) return const ProfileEditorState();
    return ProfileEditorState(
      pendingAvatarStatus: staged.pictureUrl == null
          ? PendingAvatarStatus.idle
          : PendingAvatarStatus.staged,
      pendingPictureUrl: staged.pictureUrl,
      pictureCleared: staged.pictureCleared,
      pendingBannerStatus: staged.bannerUrl == null
          ? PendingBannerStatus.idle
          : PendingBannerStatus.staged,
      pendingBannerUrl: staged.bannerUrl,
      bannerCleared: staged.bannerCleared,
    );
  }

  void _onInitialUsernameSet(
    InitialUsernameSet event,
    Emitter<ProfileEditorState> emit,
  ) {
    emit(
      state.copyWith(username: event.username, initialUsername: event.username),
    );
  }

  void _onInitialProfileFieldsSet(
    InitialProfileFieldsSet event,
    Emitter<ProfileEditorState> emit,
  ) {
    emit(
      state.copyWith(
        displayName: event.displayName,
        initialDisplayName: event.displayName,
        about: event.about,
        initialAbout: event.about,
        website: event.website,
        initialWebsite: event.website,
      ),
    );
  }

  void _onDisplayNameChanged(
    DisplayNameChanged event,
    Emitter<ProfileEditorState> emit,
  ) {
    emit(state.copyWith(displayName: event.displayName));
  }

  void _onAboutChanged(
    AboutChanged event,
    Emitter<ProfileEditorState> emit,
  ) {
    emit(state.copyWith(about: event.about));
  }

  void _onWebsiteChanged(
    WebsiteChanged event,
    Emitter<ProfileEditorState> emit,
  ) {
    emit(state.copyWith(website: event.website));
  }

  Future<void> _onProfileEditDiscarded(
    ProfileEditDiscarded event,
    Emitter<ProfileEditorState> emit,
  ) async {
    final pubkey = _currentUserPubkey;
    if (pubkey != null) {
      await _clearStagedProfileMedia(pubkey);
    }
    emit(
      state.copyWith(
        displayName: state.initialDisplayName,
        about: state.initialAbout,
        website: state.initialWebsite,
        username: state.initialUsername ?? '',
        externalNip05: state.initialExternalNip05 ?? '',
        pendingAvatarStatus: PendingAvatarStatus.idle,
        pendingPictureUrl: null,
        pictureCleared: false,
        pendingBannerStatus: PendingBannerStatus.idle,
        pendingBannerUrl: null,
        pendingBannerColor: _parseBannerHexColor(state.persistedBanner),
        bannerCleared: false,
      ),
    );
  }

  void _onInitialPersistedPictureSet(
    InitialPersistedPictureSet event,
    Emitter<ProfileEditorState> emit,
  ) {
    emit(state.copyWith(persistedPictureUrl: event.pictureUrl));
  }

  Future<void> _onProfilePictureUploadRequested(
    ProfilePictureUploadRequested event,
    Emitter<ProfileEditorState> emit,
  ) async {
    emit(state.copyWith(pendingAvatarStatus: PendingAvatarStatus.uploading));

    BlossomUploadResult result;
    try {
      result = await _blossomUploadService.uploadImageBytes(
        bytes: event.bytes,
        filename: event.filename,
        nostrPubkey: event.pubkey,
        mimeType: event.mimeType,
      );
    } on Object catch (error, stackTrace) {
      Log.error(
        'Avatar upload threw: $error',
        name: 'ProfileEditorBloc',
        category: LogCategory.ui,
      );
      // Classification: Network/IO — matrix-NO. Catch sees `DioException` /
      // `BlossomResumableUploadException` rethrown by `BlossomUploadService`.
      addError(error, stackTrace);
      emit(
        state.copyWith(
          pendingAvatarStatus: PendingAvatarStatus.failed,
          avatarUploadError: AvatarUploadError.generic,
        ),
      );
      return;
    }

    if (result.success && (result.cdnUrl?.isNotEmpty ?? false)) {
      final stagedPictureUrl = result.cdnUrl;
      Log.info(
        '✅ Avatar staged: $stagedPictureUrl',
        name: 'ProfileEditorBloc',
        category: LogCategory.ui,
      );
      emit(
        state.copyWith(
          pendingAvatarStatus: PendingAvatarStatus.staged,
          pendingPictureUrl: stagedPictureUrl,
          pictureCleared: false,
        ),
      );
      await _persistStagedProfileMedia(pubkey: event.pubkey);
      return;
    }

    // Failure surfaces via the bloc's error stream so the bloc observer logs
    // and Crashlytics flow keeps working. The classified `avatarUploadError`
    // on state lets the UI map to the right localized snackbar (per
    // `error_handling.md`: enums on state, not raw error strings).
    // `pendingPictureUrl` is intentionally left untouched: a failed retry
    // should not blank out a previously-staged picture.
    final errorMessage = result.errorMessage ?? 'Upload failed';
    Log.error(
      'Avatar upload failed: $errorMessage',
      name: 'ProfileEditorBloc',
      category: LogCategory.ui,
    );
    // Classification: API/domain — matrix-NO. `Exception(...)` is synthesized
    // from a documented `success: false` result with a typed `failureReason`.
    addError(Exception(errorMessage), StackTrace.current);
    emit(
      state.copyWith(
        pendingAvatarStatus: PendingAvatarStatus.failed,
        avatarUploadError: _mapUploadFailureReason(result.failureReason),
      ),
    );
  }

  /// Maps the upload-service failure classification into the bloc's UI-facing
  /// avatar error enum.
  AvatarUploadError _mapUploadFailureReason(
    BlossomUploadFailureReason? failureReason,
  ) {
    return switch (failureReason ?? BlossomUploadFailureReason.unknown) {
      BlossomUploadFailureReason.network => AvatarUploadError.network,
      // Signer briefly unreachable while building the auth header — a
      // connectivity problem from the user's view, so reuse the network copy.
      BlossomUploadFailureReason.authUnavailable => AvatarUploadError.network,
      BlossomUploadFailureReason.auth => AvatarUploadError.auth,
      BlossomUploadFailureReason.fileTooLarge => AvatarUploadError.fileTooLarge,
      BlossomUploadFailureReason.server => AvatarUploadError.server,
      // A user-cancelled avatar upload has no meaningful error to show; fall
      // through to the generic copy alongside other unclassified failures.
      BlossomUploadFailureReason.cancelled ||
      BlossomUploadFailureReason.unknown => AvatarUploadError.generic,
    };
  }

  Future<void> _onProfilePictureUploadCleared(
    ProfilePictureUploadCleared event,
    Emitter<ProfileEditorState> emit,
  ) async {
    emit(
      state.copyWith(
        pendingAvatarStatus: PendingAvatarStatus.idle,
        pendingPictureUrl: null,
        // Reverting to the persisted picture, so a pending removal is off too.
        pictureCleared: false,
      ),
    );
    await _persistStagedProfileMedia();
  }

  Future<void> _onProfilePictureCleared(
    ProfilePictureCleared event,
    Emitter<ProfileEditorState> emit,
  ) async {
    if (state.pendingAvatarStatus == PendingAvatarStatus.uploading) {
      Log.info(
        'Ignoring ProfilePictureCleared received while an upload is in flight',
        name: 'ProfileEditorBloc',
      );
      return;
    }
    emit(
      state.copyWith(
        pendingAvatarStatus: PendingAvatarStatus.idle,
        pendingPictureUrl: null,
        pictureCleared: true,
      ),
    );
    // Writes through the removal *and* drops the staged URL, so the next
    // editor build neither restores the picture the user just removed nor
    // forgets that they removed it.
    await _persistStagedProfileMedia();
  }

  Future<void> _onProfilePictureUrlSet(
    ProfilePictureUrlSet event,
    Emitter<ProfileEditorState> emit,
  ) async {
    if (state.pendingAvatarStatus == PendingAvatarStatus.uploading) {
      Log.info(
        'Ignoring ProfilePictureUrlSet received while avatar upload is in flight',
        name: 'ProfileEditorBloc',
      );
      return;
    }

    final trimmed = event.url.trim();
    if (trimmed.isEmpty) {
      emit(
        state.copyWith(
          pendingAvatarStatus: PendingAvatarStatus.idle,
          pendingPictureUrl: null,
          // Left alone on purpose. An empty field stages nothing, so it has
          // no business cancelling a Remove — resetting the flag here handed
          // the persisted picture straight back. Matches the banner's mirror
          // branch in [_onProfileBannerUrlSet].
        ),
      );
      await _persistStagedProfileMedia();
      return;
    }
    emit(
      state.copyWith(
        pendingAvatarStatus: PendingAvatarStatus.staged,
        pendingPictureUrl: trimmed,
        pictureCleared: false,
      ),
    );
    await _persistStagedProfileMedia();
  }

  void _onInitialPersistedBannerSet(
    InitialPersistedBannerSet event,
    Emitter<ProfileEditorState> emit,
  ) {
    final banner = event.banner;
    // A removal restored from the staged store outlives this seed: the first
    // snapshot always seeds the persisted banner, and resetting the flag here
    // would hand it straight back to a user who had already cleared it.
    if (state.bannerCleared) {
      emit(state.copyWith(persistedBanner: banner));
      return;
    }
    final parsedColor = state.pendingBannerUrl == null
        ? _parseBannerHexColor(banner)
        : null;
    emit(
      state.copyWith(
        persistedBanner: banner,
        pendingBannerColor: parsedColor,
        bannerCleared: false,
      ),
    );
  }

  /// Parses a banner string into a [Color] when it looks like a hex color.
  ///
  /// Accepts `0xRRGGBB`, `#RRGGBB`, or bare `RRGGBB`. Returns `null` for
  /// URLs, empty strings, and malformed input. Mirrors the parser in
  /// `UserProfileUtils.profileBackgroundColor` to keep the seeding behavior
  /// in lockstep with how the rest of the app reads `banner` as a color.
  Color? _parseBannerHexColor(String? banner) {
    if (banner == null || banner.isEmpty) return null;
    var hex = banner;
    if (hex.startsWith('0x')) {
      hex = hex.substring(2);
    } else if (hex.startsWith('#')) {
      hex = hex.substring(1);
    } else if (hex.startsWith('http')) {
      return null;
    }
    if (hex.length != 6) return null;
    final value = int.tryParse(hex, radix: 16);
    if (value == null) return null;
    return Color(0xFF000000 | value);
  }

  Future<void> _onProfileBannerUploadRequested(
    ProfileBannerUploadRequested event,
    Emitter<ProfileEditorState> emit,
  ) async {
    emit(state.copyWith(pendingBannerStatus: PendingBannerStatus.uploading));

    BlossomUploadResult result;
    try {
      result = await _blossomUploadService.uploadImageBytes(
        bytes: event.bytes,
        filename: event.filename,
        nostrPubkey: event.pubkey,
        mimeType: event.mimeType,
      );
    } on Object catch (error, stackTrace) {
      Log.error(
        'Banner upload threw: $error',
        name: 'ProfileEditorBloc',
        category: LogCategory.ui,
      );
      // Classification: Network/IO — matrix-NO. Catch sees `DioException` /
      // `BlossomResumableUploadException` rethrown by `BlossomUploadService`.
      addError(error, stackTrace);
      emit(
        state.copyWith(
          pendingBannerStatus: PendingBannerStatus.failed,
          bannerUploadError: BannerUploadError.generic,
        ),
      );
      return;
    }

    if (result.success && (result.cdnUrl?.isNotEmpty ?? false)) {
      final stagedBannerUrl = result.cdnUrl;
      Log.info(
        '✅ Banner staged: $stagedBannerUrl',
        name: 'ProfileEditorBloc',
        category: LogCategory.ui,
      );
      emit(
        state.copyWith(
          pendingBannerStatus: PendingBannerStatus.staged,
          pendingBannerUrl: stagedBannerUrl,
          // Image and color are mutually exclusive — clear any staged color.
          pendingBannerColor: null,
          bannerCleared: false,
        ),
      );
      await _persistStagedProfileMedia(pubkey: event.pubkey);
      return;
    }

    final errorMessage = result.errorMessage ?? 'Upload failed';
    Log.error(
      'Banner upload failed: $errorMessage',
      name: 'ProfileEditorBloc',
      category: LogCategory.ui,
    );
    // Classification: API/domain — matrix-NO. `Exception(...)` is synthesized
    // from a documented `success: false` result with a typed `failureReason`.
    addError(Exception(errorMessage), StackTrace.current);
    emit(
      state.copyWith(
        pendingBannerStatus: PendingBannerStatus.failed,
        bannerUploadError: _mapBannerUploadFailureReason(result.failureReason),
      ),
    );
  }

  BannerUploadError _mapBannerUploadFailureReason(
    BlossomUploadFailureReason? failureReason,
  ) {
    return switch (failureReason ?? BlossomUploadFailureReason.unknown) {
      BlossomUploadFailureReason.network => BannerUploadError.network,
      // Signer briefly unreachable while building the auth header — a
      // connectivity problem from the user's view, so reuse the network copy.
      BlossomUploadFailureReason.authUnavailable => BannerUploadError.network,
      BlossomUploadFailureReason.auth => BannerUploadError.auth,
      BlossomUploadFailureReason.fileTooLarge => BannerUploadError.fileTooLarge,
      BlossomUploadFailureReason.server => BannerUploadError.server,
      // A user-cancelled banner upload has no meaningful error to show; fall
      // through to the generic copy alongside other unclassified failures.
      BlossomUploadFailureReason.cancelled ||
      BlossomUploadFailureReason.unknown => BannerUploadError.generic,
    };
  }

  Future<void> _onProfileBannerColorSelected(
    ProfileBannerColorSelected event,
    Emitter<ProfileEditorState> emit,
  ) async {
    emit(
      state.copyWith(
        pendingBannerColor: event.color,
        // Image and color are mutually exclusive — clear any staged URL.
        pendingBannerUrl: null,
        pendingBannerStatus: PendingBannerStatus.idle,
        bannerCleared: false,
      ),
    );
    await _persistStagedProfileMedia();
  }

  Future<void> _onProfileBannerUrlSet(
    ProfileBannerUrlSet event,
    Emitter<ProfileEditorState> emit,
  ) async {
    if (state.pendingBannerStatus == PendingBannerStatus.uploading) {
      Log.info(
        'Ignoring ProfileBannerUrlSet received while banner upload is in '
        'flight',
        name: 'ProfileEditorBloc',
      );
      return;
    }

    final trimmed = event.url.trim();
    if (trimmed.isEmpty) {
      emit(
        state.copyWith(
          pendingBannerUrl: null,
          pendingBannerStatus: PendingBannerStatus.idle,
        ),
      );
      await _persistStagedProfileMedia();
      return;
    }

    emit(
      state.copyWith(
        pendingBannerUrl: trimmed,
        // Image and color are mutually exclusive — clear any staged color.
        pendingBannerColor: null,
        pendingBannerStatus: PendingBannerStatus.staged,
        bannerCleared: false,
      ),
    );
    // Mirrors the pasted-picture branch: a link the user pasted is staged the
    // same as an upload, so it has to survive the editor being rebuilt too.
    await _persistStagedProfileMedia();
  }

  Future<void> _onProfileBannerCleared(
    ProfileBannerCleared event,
    Emitter<ProfileEditorState> emit,
  ) async {
    emit(
      state.copyWith(
        pendingBannerUrl: null,
        pendingBannerColor: null,
        pendingBannerStatus: PendingBannerStatus.idle,
        // Staged absence, not just "no staged change" — Save publishes null
        // over whatever was persisted.
        bannerCleared: true,
      ),
    );
    await _persistStagedProfileMedia();
  }

  bool _shouldDropSaveBecauseUploadInFlight(String saveSource) {
    if (state.pendingAvatarStatus == PendingAvatarStatus.uploading) {
      Log.info(
        'Ignoring $saveSource while avatar upload is in flight',
        name: 'ProfileEditorBloc',
      );
      return true;
    }

    if (state.pendingBannerStatus == PendingBannerStatus.uploading) {
      Log.info(
        'Ignoring $saveSource while banner upload is in flight',
        name: 'ProfileEditorBloc',
      );
      return true;
    }

    return false;
  }

  Future<void> _onProfileSaved(
    ProfileSaved event,
    Emitter<ProfileEditorState> emit,
  ) async {
    try {
      // Save remains the only publish point, so every save entry point must
      // refuse to publish while a staged upload is still in flight.
      if (_shouldDropSaveBecauseUploadInFlight('ProfileSaved')) return;

      // The effective picture is owned by bloc state (staged > persisted),
      // with `event.picture` as a legacy fallback for callers that haven't
      // migrated to the staged-state model yet.
      final effectivePicture = _resolveEffectivePicture(event);

      // Guard: about to overwrite existing profile with minimal data?
      if (!_hasExistingProfile && _isMinimal(event, effectivePicture)) {
        Log.info(
          '⚠️ Blank profile warning: no existing profile found, requesting confirmation',
          name: 'ProfileEditorBloc',
        );
        emit(
          state.copyWith(
            status: ProfileEditorStatus.confirmationRequired,
            pendingEvent: event,
          ),
        );
        return;
      }

      await _saveProfile(event, effectivePicture, emit);
    } on Object catch (error, stackTrace) {
      // Classification: Invariant — matrix-YES. Defensive handler-level
      // catch for `Error` types that escape `_saveProfile`'s typed publish
      // branches and the `claimUsername` `on Exception` swallow (StateError
      // from a signer invariant, TypeError from cast mismatches, etc.).
      Log.error(
        'Profile save handler threw: $error',
        name: 'ProfileEditorBloc',
      );
      addError(
        Reportable(error, context: ProfileEditorReportableSites.onProfileSaved),
        stackTrace,
      );
      emit(
        state.copyWith(
          status: ProfileEditorStatus.failure,
          error: ProfileEditorError.publishFailed,
        ),
      );
    }
  }

  /// Banner string the next save should write into kind 0.
  ///
  /// Priority: staged value derived from bloc state ([effectiveBanner]) >
  /// caller-supplied `event.banner` (legacy fallback). Empty / whitespace
  /// is treated as "no banner".
  String? _resolveEffectiveBanner(ProfileSaved event) {
    final fromState = state.effectiveBanner?.trim();
    if (fromState != null && fromState.isNotEmpty) return fromState;
    final fromEvent = event.banner?.trim();
    if (fromEvent != null && fromEvent.isNotEmpty) return fromEvent;
    return null;
  }

  /// Picture URL the next save should write into kind 0.
  ///
  /// Priority: staged URL on bloc state > caller-supplied `event.picture`
  /// (legacy fallback) > persisted URL on bloc state. An empty string is
  /// treated as "no picture" at every level.
  ///
  /// A staged removal beats both fallbacks — otherwise Remove would publish
  /// the very picture it was asked to drop.
  String? _resolveEffectivePicture(ProfileSaved event) {
    final staged = state.pendingPictureUrl?.trim();
    if (staged != null && staged.isNotEmpty) return staged;
    if (state.pictureCleared) return null;
    final fromEvent = event.picture?.trim();
    if (fromEvent != null && fromEvent.isNotEmpty) return fromEvent;
    final persisted = state.persistedPictureUrl?.trim();
    if (persisted != null && persisted.isNotEmpty) return persisted;
    return null;
  }

  /// Whether the resolved profile data is minimal enough to require user
  /// confirmation before overwriting an existing profile (or creating one
  /// from scratch).
  bool _isMinimal(ProfileSaved event, String? effectivePicture) {
    final hasShortDisplayName = event.displayName.trim().length < 3;
    final hasNoBio = event.about?.trim().isEmpty ?? true;
    final hasNoPicture =
        effectivePicture == null || effectivePicture.trim().isEmpty;
    return hasShortDisplayName && hasNoBio && hasNoPicture;
  }

  Future<void> _onProfileNip05Saved(
    ProfileNip05Saved event,
    Emitter<ProfileEditorState> emit,
  ) async {
    try {
      if (_shouldDropSaveBecauseUploadInFlight('ProfileNip05Saved')) return;

      final saveEvent = ProfileSaved(
        pubkey: event.currentProfile.pubkey,
        displayName:
            event.currentProfile.displayName ?? event.currentProfile.name ?? '',
        about: event.currentProfile.about,
        username: state.nip05Mode == Nip05Mode.divine ? state.username : null,
        externalNip05: state.nip05Mode == Nip05Mode.external_
            ? state.externalNip05
            : null,
        picture: event.currentProfile.picture,
        banner: event.currentProfile.banner,
      );

      // This screen edits only the NIP-05, so every other field is taken from
      // the profile as it is when the save is published, not as it was when
      // the screen loaded.
      await _saveProfile(
        saveEvent,
        _resolveEffectivePicture(saveEvent),
        emit,
        useLatestProfileFields: true,
        openingTaggedProfileCreatedAt: event.currentProfile.rawTags.isNotEmpty
            ? event.currentProfile.createdAt
            : null,
        // The relays must serve at least the version this screen loaded, so an
        // older copy cannot be published over it.
        knownProfileCreatedAt: event.currentProfile.hasAuthoritativeTimestamp
            ? event.currentProfile.createdAt
            : null,
      );
    } on Object catch (error, stackTrace) {
      // Classification: Invariant — matrix-YES. Same coverage as
      // [_onProfileSaved] — `Error` types that escape `_saveProfile`'s typed
      // branches.
      Log.error(
        'Profile NIP-05 save handler threw: $error',
        name: 'ProfileEditorBloc',
      );
      addError(
        Reportable(
          error,
          context: ProfileEditorReportableSites.onProfileNip05Saved,
        ),
        stackTrace,
      );
      emit(
        state.copyWith(
          status: ProfileEditorStatus.failure,
          error: ProfileEditorError.publishFailed,
        ),
      );
    }
  }

  Future<void> _onProfileSaveConfirmed(
    ProfileSaveConfirmed event,
    Emitter<ProfileEditorState> emit,
  ) async {
    try {
      if (_shouldDropSaveBecauseUploadInFlight('ProfileSaveConfirmed')) return;

      final pending = state.pendingEvent;
      if (pending == null) {
        Log.error(
          'ProfileSaveConfirmed called without pending event',
          name: 'ProfileEditorBloc',
        );
        return;
      }

      Log.info(
        '✅ User confirmed blank profile publish',
        name: 'ProfileEditorBloc',
      );

      await _saveProfile(pending, _resolveEffectivePicture(pending), emit);
    } on Object catch (error, stackTrace) {
      // Classification: Invariant — matrix-YES. Same coverage as
      // [_onProfileSaved] — `Error` types that escape `_saveProfile`'s typed
      // branches.
      Log.error(
        'Profile save-confirmed handler threw: $error',
        name: 'ProfileEditorBloc',
      );
      addError(
        Reportable(
          error,
          context: ProfileEditorReportableSites.onProfileSaveConfirmed,
        ),
        stackTrace,
      );
      emit(
        state.copyWith(
          status: ProfileEditorStatus.failure,
          error: ProfileEditorError.publishFailed,
        ),
      );
    }
  }

  Future<void> _onUsernameChanged(
    UsernameChanged event,
    Emitter<ProfileEditorState> emit,
  ) async {
    try {
      final rawUsername = event.username;
      final username = rawUsername.trim();

      if (username.isEmpty) {
        emit(
          state.copyWith(
            username: username,
            usernameStatus: UsernameStatus.idle,
          ),
        );
        return;
      }

      final validation = validateDivineUsername(rawUsername);
      if (validation case DivineUsernameInvalid(:final failure)) {
        final validationError = _usernameValidationErrorFor(failure);
        emit(
          state.copyWith(
            username: username,
            usernameStatus:
                validationError == UsernameValidationError.invalidLength
                ? UsernameStatus.error
                : UsernameStatus.invalidFormat,
            usernameError: validationError,
          ),
        );
        return;
      }

      final normalized = (validation as DivineUsernameValid).normalized;

      if (state.reservedUsernames.contains(normalized)) {
        emit(
          state.copyWith(
            username: username,
            usernameStatus: UsernameStatus.reserved,
          ),
        );
        return;
      }

      // Skip API check if username matches the user's own claimed username
      final initial = state.initialUsername;
      if (initial != null && normalized == initial.toLowerCase()) {
        emit(
          state.copyWith(
            username: username,
            usernameStatus: UsernameStatus.idle,
          ),
        );
        return;
      }

      emit(
        state.copyWith(
          username: username,
          usernameStatus: UsernameStatus.checking,
        ),
      );

      final result = await _profileRepository.checkUsernameAvailability(
        username: normalized,
        currentUserPubkey: _currentUserPubkey,
      );

      // Restartable transformer may have cancelled this run while the API
      // call was in flight; guard before emitting to a closed emitter.
      if (emit.isDone) return;

      switch (result) {
        case UsernameAvailable():
          emit(state.copyWith(usernameStatus: UsernameStatus.available));
        case UsernameTaken():
          emit(state.copyWith(usernameStatus: UsernameStatus.taken));
        case UsernameReserved():
          emit(
            state.copyWith(
              usernameStatus: UsernameStatus.reserved,
              reservedUsernames: {...state.reservedUsernames, normalized},
            ),
          );
        case UsernameBurned():
          emit(state.copyWith(usernameStatus: UsernameStatus.burned));
        case UsernameInvalidFormat(:final failure):
          emit(
            state.copyWith(
              usernameStatus: UsernameStatus.invalidFormat,
              usernameError: _usernameValidationErrorFor(failure),
            ),
          );
        case UsernameCheckError(:final message):
          Log.error(
            'Username availability check failed: $message',
            name: 'ProfileEditorBloc',
          );
          emit(
            state.copyWith(
              usernameStatus: UsernameStatus.error,
              usernameError: UsernameValidationError.networkError,
            ),
          );
      }
    } on Object catch (error, stackTrace) {
      // Classification: Invariant — matrix-YES. `checkUsernameAvailability`
      // catches `on Exception` and returns `UsernameCheckError`, but `Error`
      // subclasses (a JSON decode `TypeError`, an unexpected `StateError`)
      // escape past that filter.
      if (emit.isDone) return;
      Log.error(
        'Username availability check threw: $error',
        name: 'ProfileEditorBloc',
      );
      addError(
        Reportable(
          error,
          context: ProfileEditorReportableSites.onUsernameChanged,
        ),
        stackTrace,
      );
      emit(
        state.copyWith(
          usernameStatus: UsernameStatus.error,
          usernameError: UsernameValidationError.networkError,
        ),
      );
    }
  }

  void _onNip05ModeChanged(
    Nip05ModeChanged event,
    Emitter<ProfileEditorState> emit,
  ) {
    if (event.mode == Nip05Mode.divine) {
      // Switching back to divine mode — clear external NIP-05 state
      emit(state.copyWith(nip05Mode: Nip05Mode.divine, externalNip05: ''));
    } else {
      // Switching to external mode — reset divine username status to idle
      emit(
        state.copyWith(
          nip05Mode: Nip05Mode.external_,
          usernameStatus: UsernameStatus.idle,
        ),
      );
    }
  }

  void _onExternalNip05Changed(
    ExternalNip05Changed event,
    Emitter<ProfileEditorState> emit,
  ) {
    final nip05 = event.nip05.trim().toLowerCase();

    if (nip05.isEmpty) {
      emit(state.copyWith(externalNip05: nip05));
      return;
    }

    // Validate format: must match local-part@domain per NIP-05 spec
    if (!_externalNip05Pattern.hasMatch(nip05)) {
      emit(
        state.copyWith(
          externalNip05: nip05,
          externalNip05Error: ExternalNip05ValidationError.invalidFormat,
        ),
      );
      return;
    }

    // Reject divine.video / openvine.co domains — use divine mode instead
    final domain = nip05.split('@').last;
    if (domain == 'divine.video' ||
        domain.endsWith('.divine.video') ||
        domain == 'openvine.co' ||
        domain.endsWith('.openvine.co')) {
      emit(
        state.copyWith(
          externalNip05: nip05,
          externalNip05Error: ExternalNip05ValidationError.divineDomain,
        ),
      );
      return;
    }

    // Valid format — no API check needed for external NIP-05
    emit(state.copyWith(externalNip05: nip05));
  }

  void _onInitialExternalNip05Set(
    InitialExternalNip05Set event,
    Emitter<ProfileEditorState> emit,
  ) {
    emit(
      state.copyWith(
        externalNip05: event.nip05,
        initialExternalNip05: event.nip05,
      ),
    );
  }

  void _onInitialNip05Cleared(
    InitialNip05Cleared event,
    Emitter<ProfileEditorState> emit,
  ) {
    emit(
      state.copyWith(
        nip05Mode: Nip05Mode.divine,
        username: '',
        initialUsername: null,
        externalNip05: '',
        initialExternalNip05: null,
      ),
    );
  }

  /// Re-checks a previously reserved username against the nameserver.
  ///
  /// Removes the username from the local reserved cache and performs a fresh
  /// availability check. If support has released the name to this user, the
  /// nameserver will return it as available (owner matches current pubkey).
  Future<void> _onUsernameRechecked(
    UsernameRechecked event,
    Emitter<ProfileEditorState> emit,
  ) async {
    try {
      final username = state.username;
      if (username.isEmpty) return;

      final validation = validateDivineUsername(username);
      if (validation case DivineUsernameInvalid()) {
        return;
      }
      final normalized = (validation as DivineUsernameValid).normalized;

      // Remove from local reserved cache so the check runs against the server
      final updatedReserved = {...state.reservedUsernames}..remove(normalized);

      emit(
        state.copyWith(
          usernameStatus: UsernameStatus.checking,
          reservedUsernames: updatedReserved,
        ),
      );

      final result = await _profileRepository.checkUsernameAvailability(
        username: normalized,
        currentUserPubkey: _currentUserPubkey,
      );

      switch (result) {
        case UsernameAvailable():
          emit(state.copyWith(usernameStatus: UsernameStatus.available));
        case UsernameTaken():
          emit(state.copyWith(usernameStatus: UsernameStatus.taken));
        case UsernameReserved():
          emit(
            state.copyWith(
              usernameStatus: UsernameStatus.reserved,
              reservedUsernames: {...state.reservedUsernames, normalized},
            ),
          );
        case UsernameBurned():
          emit(state.copyWith(usernameStatus: UsernameStatus.burned));
        case UsernameInvalidFormat(:final failure):
          emit(
            state.copyWith(
              usernameStatus: UsernameStatus.invalidFormat,
              usernameError: _usernameValidationErrorFor(failure),
            ),
          );
        case UsernameCheckError(:final message):
          Log.error(
            'Username re-check failed: $message',
            name: 'ProfileEditorBloc',
          );
          emit(
            state.copyWith(
              usernameStatus: UsernameStatus.reserved,
              reservedUsernames: {...state.reservedUsernames, normalized},
            ),
          );
      }
    } on Object catch (error, stackTrace) {
      // Classification: Invariant — matrix-YES. Same `Error`-escape contract
      // as [_onUsernameChanged] — `checkUsernameAvailability` swallows
      // Exception, only Error subclasses reach here.
      final username = state.username;
      final validation = username.isEmpty
          ? null
          : validateDivineUsername(username);
      final normalized = validation is DivineUsernameValid
          ? validation.normalized
          : null;
      Log.error('Username re-check threw: $error', name: 'ProfileEditorBloc');
      addError(
        Reportable(
          error,
          context: ProfileEditorReportableSites.onUsernameRechecked,
        ),
        stackTrace,
      );
      emit(
        state.copyWith(
          usernameStatus: UsernameStatus.reserved,
          reservedUsernames: normalized == null
              ? state.reservedUsernames
              : {...state.reservedUsernames, normalized},
        ),
      );
    }
  }

  /// Core profile save logic (extracted for reuse).
  ///
  /// Order of operations is **claim first, publish second**: when a divine.video
  /// username is requested, the registry claim runs before the kind 0 metadata
  /// event is broadcast. Kind 0 is gossiped to relays and effectively immutable
  /// once sent, so publishing it before confirming the claim could leave the
  /// user advertising a `_@<name>.divine.video` identifier that the registry
  /// has no record of — irrecoverable without manual intervention.
  ///
  /// Set [useLatestProfileFields] for a settings-only save: the queued publish
  /// then takes display name, bio, website, picture and banner from the
  /// profile as it is when it goes out, not from [event].
  Future<void> _saveProfile(
    ProfileSaved event,
    String? effectivePicture,
    Emitter<ProfileEditorState> emit, {
    bool useLatestProfileFields = false,
    DateTime? openingTaggedProfileCreatedAt,
    DateTime? knownProfileCreatedAt,
  }) async {
    emit(state.copyWith(status: ProfileEditorStatus.loading));

    // The editor's load can clear the seeded NIP-05 while this save awaits,
    // so decide from the form as it was when Save was tapped.
    final nip05Mode = state.nip05Mode;
    final formExternalNip05 = state.externalNip05;
    final initialUsername = state.initialUsername;
    final initialExternalNip05 = state.initialExternalNip05;

    final displayName = event.displayName.trim();
    final about = await _canonicalizeProfileAbout(event);
    final website = event.website?.trim();

    // Bloc decides which NIP-05 value to use based on the form's mode
    final isExternal = nip05Mode == Nip05Mode.external_;
    final trimmedUsername = event.username?.trim();
    final username = isExternal || (trimmedUsername?.isEmpty ?? true)
        ? null
        : switch (validateDivineUsername(trimmedUsername!)) {
            DivineUsernameValid(:final normalized) => normalized,
            DivineUsernameInvalid() => trimmedUsername,
          };
    final externalSource = (event.externalNip05?.trim().isEmpty ?? true)
        ? formExternalNip05
        : event.externalNip05!;
    final externalNip05 = !isExternal || externalSource.trim().isEmpty
        ? null
        : externalSource.trim().toLowerCase();

    // Only clear NIP-05 when the user explicitly removes a verified handle
    // they were known to have: their initialUsername or initialExternalNip05
    // was loaded by the editor and they are now opting out of it.
    //
    // When both are null the editor never loaded the user's existing NIP-05
    // (e.g. relay race returning an older Kind 0, stale cache). Treating that
    // as an opt-out would silently destroy a verified handle the user never
    // intended to remove — exactly the bug that caused #4012.
    final clearNip05 =
        !isExternal &&
        username == null &&
        (initialUsername != null || initialExternalNip05 != null);
    // Edit Profile has no external address field, and an untouched handle is
    // only what the form was seeded with, which can predate a removal on
    // another device. Leave either to the profile as it is when the save goes
    // out rather than publishing the seeded value back.
    final nip05Untouched =
        !useLatestProfileFields &&
        (isExternal
            ? externalNip05 == initialExternalNip05?.trim().toLowerCase()
            : username != null &&
                  username.toLowerCase() == initialUsername?.toLowerCase());
    final picture = effectivePicture;
    // Banner is owned by bloc state (staged URL > staged color > persisted),
    // with `event.banner` as a legacy fallback for callers that haven't
    // migrated to the staged-state model yet. Empty string treated as null.
    final banner = _resolveEffectiveBanner(event);

    final currentProfile = await _profileRepository.getCachedProfile(
      pubkey: event.pubkey,
    );

    Log.info(
      '📝 saveProfile: displayName=$displayName, '
      'username=$username, externalNip05=$externalNip05, '
      'currentNip05=${currentProfile?.nip05}',
      name: 'ProfileEditorBloc',
    );

    // 1. Claim the divine.video username FIRST when a new one is requested.
    //
    // If the claim fails for any reason — taken, reserved, network error,
    // server unreachable — we abort *before* publishing kind 0. This keeps
    // the user's metadata in sync with the registry by construction.
    // Only claim when the requested username is NOT already owned by this
    // account. Ownership is recognized either from editor state
    // (`initialUsername`, seeded when the profile loaded) or from the loaded
    // profile's current NIP-05 (`divineUsername`). Relying on `initialUsername`
    // alone re-claimed an already-owned name whenever the profile hadn't seeded
    // it (e.g. a cold web load) — which, before the name-server CORS fix, failed
    // on web. See #4199.
    final requestedLower = username?.toLowerCase();
    final ownedLower = <String?>[
      initialUsername,
      currentProfile?.divineUsername,
    ].whereType<String>().map((u) => u.toLowerCase()).toSet();
    final shouldClaimUsername =
        username != null && !ownedLower.contains(requestedLower);
    if (shouldClaimUsername) {
      Log.info(
        '📝 Attempting to claim username: $username',
        name: 'ProfileEditorBloc',
      );

      final result = await _profileRepository.claimUsername(username: username);

      Log.info('📝 Username claim result: $result', name: 'ProfileEditorBloc');

      final claimError = switch (result) {
        UsernameClaimSuccess() => null,
        UsernameClaimTaken() => ProfileEditorError.usernameTaken,
        UsernameClaimReserved() => ProfileEditorError.usernameReserved,
        UsernameClaimNetworkError() => ProfileEditorError.claimNetworkError,
        UsernameClaimInvalidFormat() => ProfileEditorError.claimFailed,
        UsernameClaimError() => ProfileEditorError.claimFailed,
      };

      if (claimError != null) {
        final usernameStatus = switch (claimError) {
          ProfileEditorError.usernameReserved => UsernameStatus.reserved,
          ProfileEditorError.usernameTaken => UsernameStatus.taken,
          _ => null,
        };

        final reservedUsernames = usernameStatus == UsernameStatus.reserved
            ? {...state.reservedUsernames, username}
            : null;

        emit(
          state.copyWith(
            status: ProfileEditorStatus.failure,
            error: claimError,
            usernameStatus: usernameStatus,
            reservedUsernames: reservedUsernames,
          ),
        );
        return;
      }
    }

    // 2. Persist the save to the durable slot and publish optimistically.
    // The username claim above either succeeded or was unnecessary, so the
    // slot is enqueued as claim-confirmed. Report success immediately — the
    // editor closes and shows the new profile — then re-drive the kind-0 in
    // the background: a transient relay outage no longer strands the save,
    // because ProfileSaveRetryService re-drives the slot when connectivity
    // returns (#3161). A permanent failure surfaces via the slot's `failed`
    // status, not by blocking Save.
    final generation = await _profileRepository.enqueuePendingSave(
      PendingProfileSave(
        pubkey: event.pubkey,
        displayName: displayName,
        about: about,
        website: website,
        username: nip05Untouched ? null : username,
        nip05: nip05Untouched ? null : externalNip05,
        clearNip05: clearNip05,
        picture: picture,
        banner: banner,
        useLatestProfileFields: useLatestProfileFields,
        openingTaggedProfileCreatedAt: openingTaggedProfileCreatedAt,
        knownProfileCreatedAt: knownProfileCreatedAt,
      ),
      claimConfirmed: true,
    );
    await _clearStagedProfileMedia(event.pubkey);
    emit(
      state.copyWith(
        status: ProfileEditorStatus.success,
        displayName: displayName,
        initialDisplayName: displayName,
        about: about ?? '',
        initialAbout: about ?? '',
        website: website ?? '',
        initialWebsite: website ?? '',
        initialUsername: username,
        initialExternalNip05: externalNip05,
        pendingAvatarStatus: PendingAvatarStatus.idle,
        pendingPictureUrl: null,
        persistedPictureUrl: picture,
        pictureCleared: false,
        pendingBannerStatus: PendingBannerStatus.idle,
        pendingBannerUrl: null,
        pendingBannerColor: _parseBannerHexColor(banner),
        bannerCleared: false,
        persistedBanner: banner,
      ),
    );

    // Fast-path publish, scoped to the generation just enqueued so a save the
    // user fires again while this drive is in flight is never clobbered by it.
    // drivePendingSave maps the typed publish failures (no-relays / rejection)
    // to outcomes and clears the slot only on a relay-confirmed OK, so a
    // transient failure just leaves the slot queued for ProfileSaveRetryService
    // — the optimistic success stands. Only an unexpected throw is reported.
    try {
      await _profileRepository.drivePendingSave(
        event.pubkey,
        expectedGeneration: generation,
      );
    } on Object catch (error, stackTrace) {
      // Classification: Invariant — matrix-YES. A drift TypeError from a
      // schema mismatch, a StateError from a sync transform, etc. Recovery is
      // still owned by the durable slot + retry service.
      Log.error(
        'Pending profile-save drive threw: $error',
        name: 'ProfileEditorBloc',
      );
      addError(
        Reportable(
          error,
          context: ProfileEditorReportableSites.saveProfilePublish,
        ),
        stackTrace,
      );
    }
  }

  /// Mirrors the staged media on [state] into the durable store.
  ///
  /// Reads the fields off `state` rather than taking them as arguments, so it
  /// must be called *after* the matching `emit`. Hand-threaded arguments are
  /// what let two handlers ship without writing through at all (#6680); there
  /// is only one source of truth now, and it is the state the UI renders.
  Future<void> _persistStagedProfileMedia({String? pubkey}) async {
    final scopedPubkey = pubkey ?? _currentUserPubkey;
    final store = _stagedProfileMediaStore;
    if (store == null || scopedPubkey == null) return;
    await store.save(
      scopedPubkey,
      pictureUrl: state.pendingPictureUrl,
      bannerUrl: state.pendingBannerUrl,
      pictureCleared: state.pictureCleared,
      bannerCleared: state.bannerCleared,
    );
  }

  Future<void> _clearStagedProfileMedia(String pubkey) async {
    final store = _stagedProfileMediaStore;
    if (store == null) return;
    await store.clear(pubkey);
  }

  Future<String?> _canonicalizeProfileAbout(ProfileSaved event) async {
    final rawAbout = event.about;
    if (rawAbout?.trim().isEmpty ?? true) return null;

    try {
      final result = await _mentionResolutionService.resolveTextMentions(
        rawText: rawAbout!,
        currentUserPubkey: event.pubkey,
      );
      return result.canonicalText;
    } on Object catch (error, stackTrace) {
      // Classification: Invariant — matrix-YES. `MentionResolutionService`
      // catches `on Exception` internally; only `Error` subtypes (StateError
      // from `_applyReplacements`, RangeError on substring edges, TypeError
      // from API-shape casts) reach here. The save continues with the
      // unresolved `rawAbout`.
      Log.error(
        'Profile bio mention resolution failed: $error',
        name: 'ProfileEditorBloc',
      );
      addError(
        Reportable(
          error,
          context: ProfileEditorReportableSites.canonicalizeProfileAbout,
        ),
        stackTrace,
      );
      return rawAbout;
    }
  }
}
