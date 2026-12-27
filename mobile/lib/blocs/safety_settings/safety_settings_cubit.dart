// ABOUTME: Screen-scoped Cubit for the SafetySettingsScreen moderation hub.
// ABOUTME: Owns its toggles (age, people I follow, Divine-hosted, verified,
// ABOUTME: video preview blur) plus reactive labeler and blocklist lists.

import 'dart:async';

import 'package:badge_repository/badge_repository.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/safety_settings/safety_settings_state.dart';
import 'package:openvine/repositories/badge_claimant_rules.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/divine_host_filter_service.dart';
import 'package:openvine/services/dm_video_blur_preference_service.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/services/video_provenance_filter_service.dart';
import 'package:openvine/utils/npub_hex.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';

/// Cubit backing `SafetySettingsScreen`.
///
/// Subscribing cubit: subscribes to `ContentBlocklistRepository.stateStream`
/// so the blocked-users section stays up-to-date when external block/unblock
/// events arrive (replacing the pre-migration
/// `ref.watch(blocklistVersionProvider)` rebuild trick). Labeler changes do
/// not have a service-level stream, so the cubit re-reads
/// `customLabelers` after each `addLabeler` / `removeLabeler` action.
///
/// The age-verification toggle cascades through three services
/// (`AgeVerificationService`, `ContentFilterService`, `VideoEventService`)
/// to mirror the pre-migration `_setAgeVerified` behavior — unlocking adult
/// categories on confirm, locking them and filtering the existing feed on
/// unconfirm.
class SafetySettingsCubit extends Cubit<SafetySettingsState>
    with CloseGuardedEmit<SafetySettingsState> {
  SafetySettingsCubit({
    required AgeVerificationService ageVerificationService,
    required ContentFilterService contentFilterService,
    required VideoEventService videoEventService,
    required DivineHostFilterService divineHostFilterService,
    required VideoProvenanceFilterService provenanceFilterService,
    required ModerationLabelService moderationLabelService,
    required FollowRepository followRepository,
    required ContentBlocklistRepository contentBlocklistRepository,
    BadgeClaimantRules? claimantRules,
    bool isAdultContentLocked = false,
    DmVideoBlurPreferenceService? dmVideoBlurPreferenceService,
  }) : _isAdultContentLocked = isAdultContentLocked,
       _ageVerificationService = ageVerificationService,
       _contentFilterService = contentFilterService,
       _videoEventService = videoEventService,
       _divineHostFilterService = divineHostFilterService,
       _provenanceFilterService = provenanceFilterService,
       _moderationLabelService = moderationLabelService,
       _followRepository = followRepository,
       _claimantRules = claimantRules,
       _contentBlocklistRepository = contentBlocklistRepository,
       _dmVideoBlurPreferenceService = dmVideoBlurPreferenceService,
       super(const SafetySettingsState()) {
    _divineHostFilterService.addListener(_refreshFilters);
    _provenanceFilterService.addListener(_refreshFilters);
    _moderationPreferenceSubscription = _moderationLabelService.changes?.listen(
      (_) => _refreshFilters(),
    );
  }

  void _refreshFilters() => emitIfOpen(
    state.copyWith(
      showDivineHostedOnly: _divineHostFilterService.showDivineHostedOnly,
      showVerifiedOnly: _provenanceFilterService.showVerifiedOnly,
      isPeopleIFollowEnabled:
          _moderationLabelService.isFollowingModerationEnabled,
      customLabelers: _moderationLabelService.customLabelers,
    ),
  );

  final AgeVerificationService _ageVerificationService;
  final ContentFilterService _contentFilterService;
  final VideoEventService _videoEventService;
  final DivineHostFilterService _divineHostFilterService;
  final VideoProvenanceFilterService _provenanceFilterService;
  final ModerationLabelService _moderationLabelService;
  final FollowRepository _followRepository;
  final BadgeClaimantRules? _claimantRules;
  final ContentBlocklistRepository _contentBlocklistRepository;
  final bool _isAdultContentLocked;

  /// An Apple storefront's divine.video 18+ confirmation covers the in-app one.
  bool get _isAgeVerificationManagedOnWeb =>
      usesWebOnlyNsfwControls && _ageVerificationService.isAdultContentVerified;

  /// Null when no account is signed in: the choice is stored per account.
  final DmVideoBlurPreferenceService? _dmVideoBlurPreferenceService;

  StreamSubscription<void>? _moderationPreferenceSubscription;
  StreamSubscription<ContentPolicyState>? _blocklistSub;

  /// Snapshots the toggles + the labeler / blocklist lists, and
  /// starts subscribing to the blocklist stream for live refreshes.
  Future<void> load() async {
    emit(state.copyWith(status: SafetySettingsStatus.loading));
    await _ageVerificationService.initialize();
    await _moderationLabelService.ensureLoaded();
    // Leaving the screen mid-load closes the cubit while these awaits are
    // still pending. Bailing here also stops the subscription below from
    // being created after [close] already ran past its cancel.
    if (isClosed) return;
    emit(
      state.copyWith(
        status: SafetySettingsStatus.ready,
        isAgeVerified: _ageVerificationService.isMatureContentVerified,
        isAgeVerificationManagedOnWeb: _isAgeVerificationManagedOnWeb,
        isAdultContentLocked: _isAdultContentLocked,
        isAwaitingAccountStatus:
            _ageVerificationService.isAwaitingAccountStatus,
        isPeopleIFollowEnabled:
            _moderationLabelService.isFollowingModerationEnabled,
        showDivineHostedOnly: _divineHostFilterService.showDivineHostedOnly,
        showVerifiedOnly: _provenanceFilterService.showVerifiedOnly,
        blurDmVideoPreviews:
            _dmVideoBlurPreferenceService?.blurVideoPreviews ?? false,
        badgeRules: _claimantRules?.enabled,
        customLabelers: _moderationLabelService.customLabelers,
        blockedUsers: _contentBlocklistRepository.runtimeBlockedUsers,
      ),
    );
    _blocklistSub ??= _contentBlocklistRepository.stateStream.listen((_) {
      if (isClosed) return;
      emit(
        state.copyWith(
          blockedUsers: _contentBlocklistRepository.runtimeBlockedUsers,
        ),
      );
    });
  }

  /// Re-reads the age-verification toggle after the account's status or its
  /// confirmation changed somewhere else.
  void refreshAgeVerification() => emitIfOpen(
    state.copyWith(
      isAgeVerified: _ageVerificationService.isMatureContentVerified,
      isAgeVerificationManagedOnWeb: _isAgeVerificationManagedOnWeb,
      isAwaitingAccountStatus: _ageVerificationService.isAwaitingAccountStatus,
    ),
  );

  /// Try again on the 18+ row: asks Keycast now whether the account is a
  /// protected minor, instead of waiting for the next scheduled check, and
  /// shows the row as busy until that ends.
  ///
  /// Returns whether the status is still unknown afterwards, so the screen can
  /// say the check did not get through. Returns false when there was nothing
  /// to ask, while another Try again is already running (that one reports),
  /// and once the screen has closed.
  Future<bool> checkAccountStatus() async {
    if (isClosed || state.isCheckingAccountStatus) return false;
    if (!_ageVerificationService.isAwaitingAccountStatus) return false;
    emit(state.copyWith(isCheckingAccountStatus: true));
    try {
      await _ageVerificationService.askForAccountStatus();
    } catch (e, stackTrace) {
      addError(e, stackTrace);
    }
    // Re-read the row with the busy flag, so this cubit stays right without
    // depending on the screen's listener having run first.
    final stillUnknown = _ageVerificationService.isAwaitingAccountStatus;
    final open = emitIfOpen(
      state.copyWith(
        isCheckingAccountStatus: false,
        isAgeVerified: _ageVerificationService.isMatureContentVerified,
        isAgeVerificationManagedOnWeb: _isAgeVerificationManagedOnWeb,
        isAwaitingAccountStatus: stillUnknown,
      ),
    );
    return open && stillUnknown;
  }

  /// Saves or withdraws the in-app 18+ confirmation.
  ///
  /// Updates the categories this storefront lets the viewer unlock. After
  /// withdrawal, reapplies the filters to existing videos.
  ///
  /// Emits optimistically so the row moves on the tap frame; see
  /// [setPeopleIFollowEnabled] for why.
  Future<void> setAgeVerified(bool value) async {
    if (_isAdultContentLocked) return; // protected minors cannot toggle
    if (_isAgeVerificationManagedOnWeb) return;
    final previous = state.isAgeVerified;
    emit(state.copyWith(isAgeVerified: value));
    try {
      final saved = await _ageVerificationService.setMatureContentVerified(
        value,
      );
      if (!saved) {
        emitIfOpen(state.copyWith(isAgeVerified: previous));
        return;
      }
      if (value) {
        await _contentFilterService.unlockAdultCategories();
      } else {
        await _contentFilterService.lockAdultCategories();
        _videoEventService.filterAdultContentFromExistingVideos();
      }
    } catch (e, stackTrace) {
      addError(e, stackTrace);
      emitIfOpen(state.copyWith(isAgeVerified: previous));
    }
  }

  /// Toggle the "show only Divine-hosted content" filter.
  ///
  /// Emits optimistically so the row moves on the tap frame; see
  /// [setPeopleIFollowEnabled] for why.
  Future<void> setShowDivineHostedOnly(bool value) async {
    final previous = state.showDivineHostedOnly;
    emit(state.copyWith(showDivineHostedOnly: value));
    try {
      await _divineHostFilterService.setShowDivineHostedOnly(value);
    } catch (e, stackTrace) {
      addError(e, stackTrace);
      emitIfOpen(state.copyWith(showDivineHostedOnly: previous));
    }
  }

  /// Toggle "only show camera-verified content".
  ///
  /// Independent of the Divine-hosted filter: hosting says who can moderate
  /// the media, provenance says whether it traces back to a camera.
  Future<void> setShowVerifiedOnly(bool value) async {
    final previous = state.showVerifiedOnly;
    emit(state.copyWith(showVerifiedOnly: value));
    try {
      await _provenanceFilterService.setShowVerifiedOnly(value);
    } catch (e, stackTrace) {
      addError(e, stackTrace);
      emitIfOpen(state.copyWith(showVerifiedOnly: previous));
    }
  }

  /// Toggle "blur video previews in messages" for the signed-in account.
  ///
  /// Does nothing when no account is signed in.
  Future<void> setBlurDmVideoPreviews(bool value) async {
    final service = _dmVideoBlurPreferenceService;
    if (service == null) return;
    emit(state.copyWith(blurDmVideoPreviews: value));
    try {
      await service.setBlurVideoPreviews(value);
    } catch (e, stackTrace) {
      addError(e, stackTrace);
      emitIfOpen(
        state.copyWith(blurDmVideoPreviews: service.blurVideoPreviews),
      );
    }
  }

  /// Toggle "use people I follow as trusted labelers".
  ///
  /// Passes the current following set as an enable-time *seed* so the service
  /// wires those pubkeys' label streams immediately, matching the
  /// pre-migration call shape. This snapshot is not the source of truth while
  /// enabled: `moderationLabelServiceProvider` subscribes to
  /// `FollowRepository.followingStream` and re-runs `syncFollowedLabelers` on
  /// every follow-graph change (a no-op while disabled), so the feature stays
  /// live without the cubit owning that subscription.
  ///
  /// The emit is optimistic: enabling this fans out one relay query per
  /// followed pubkey, awaited one after another, so emitting after the
  /// service call left the switch pinned to its old position for seconds —
  /// long enough that the only way to see the new value was to leave the
  /// screen and come back (which re-reads the persisted flag in [load]).
  /// On failure the toggle snaps back.
  Future<void> setPeopleIFollowEnabled(bool value) async {
    final previous = state.isPeopleIFollowEnabled;
    emit(state.copyWith(isPeopleIFollowEnabled: value));
    try {
      await _moderationLabelService.setFollowingModerationEnabled(
        value,
        followedPubkeys: _followRepository.followingPubkeys,
      );
    } catch (e, stackTrace) {
      addError(e, stackTrace);
      emitIfOpen(state.copyWith(isPeopleIFollowEnabled: previous));
    }
  }

  /// Subscribe to a custom labeler.
  ///
  /// Accepts either an `npub1…` (converted via `npubToHexOrNull`) or a raw
  /// hex pubkey. After the service mutation, re-reads `customLabelers` so
  /// the emitted state reflects the canonical (post-mutation) set.
  Future<void> addLabeler(String input) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return;
    final hexPubkey = npubToHexOrNull(trimmed) ?? trimmed;
    await _moderationLabelService.addLabeler(hexPubkey);
    emitIfOpen(
      state.copyWith(customLabelers: _moderationLabelService.customLabelers),
    );
  }

  /// Unsubscribe from a custom labeler.
  Future<void> removeLabeler(String pubkey) async {
    await _moderationLabelService.removeLabeler(pubkey);
    emitIfOpen(
      state.copyWith(customLabelers: _moderationLabelService.customLabelers),
    );
  }

  /// Stops blocking later claimants of [badge] and returns whether that was
  /// saved. The accounts blocked so far stay in the ordinary list.
  Future<bool> stopBadgeRule(BadgeCoordinate badge) async {
    final rules = _claimantRules;
    if (rules == null || isClosed) return false;
    try {
      await rules.stop(badge);
      emitIfOpen(state.copyWith(badgeRules: rules.enabled));
      return true;
    } on Object catch (error, stack) {
      addError(error, stack);
      return false;
    }
  }

  /// Unblocks [pubkey] and returns whether the updated mute list was sent to
  /// at least one relay (see [ContentBlocklistRepository.unblockUser]).
  ///
  /// The `stateStream` subscription refreshes the list before the publish
  /// settles; the re-read after it covers a cubit whose [load] has not
  /// subscribed yet.
  Future<bool> unblockUser(String pubkey) async {
    final confirmed = await _contentBlocklistRepository.unblockUser(pubkey);
    emitIfOpen(
      state.copyWith(
        blockedUsers: _contentBlocklistRepository.runtimeBlockedUsers,
      ),
    );
    return confirmed;
  }

  @override
  Future<void> close() async {
    // Do not await the cancel ahead of `super.close()`: that await yields a
    // microtask in which a [load] parked on `ensureLoaded` resumes, sees
    // [isClosed] as false, and subscribes past the cancel — leaking the
    // cubit and its subscription. Capturing the future keeps the cancel
    // guaranteed even if `super.close()` throws.
    _divineHostFilterService.removeListener(_refreshFilters);
    _provenanceFilterService.removeListener(_refreshFilters);
    unawaited(_moderationPreferenceSubscription?.cancel());
    final cancelled = _blocklistSub?.cancel();
    _blocklistSub = null;
    await super.close();
    await cancelled;
  }
}
