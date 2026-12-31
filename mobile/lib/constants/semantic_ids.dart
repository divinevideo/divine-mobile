// ABOUTME: Central constants for Semantics identifiers used as UI-test
// ABOUTME: anchors (XCUITest screenshot pipeline, integration tests).

/// Stable `Semantics(identifier: ...)` values.
///
/// These surface as iOS `accessibilityIdentifier`s / Android resource ids,
/// so UI tests (including the fastlane screenshot suite under
/// `ios/DivineUITests`) can wait on them instead of brittle label text.
/// Keep values snake_case and never reuse one for a different widget.
abstract class SemanticIds {
  static const String exploreTab = 'explore_tab';

  static const String classicVinersRow = 'classic_viners_row';

  static String classicVideoTile(int index) => 'classic_video_tile_$index';

  static const String videoTitle = 'video_title';

  /// The follow badge on the feed player's author avatar, in both its follow
  /// and followed states.
  static const String videoFollowButton = 'follow_button';

  static const String humanMadeBadge = 'human_made_badge';
  static const String verificationSection = 'verification_section';

  static String cameraMode(String mode) => 'camera_mode_$mode';
  static const String cameraRecordButton = 'camera_record_button';

  /// Classic mode's shutter. It has no record button — the square preview
  /// itself is the tap target — so it gets its own id rather than reusing
  /// [cameraRecordButton] for a different widget. The E2E asserts pin the
  /// record button *absent* in classic and this one absent in every
  /// capture-stack mode, which is what proves the right stack is up.
  static const String cameraClassicShutter = 'camera_classic_shutter';

  /// Recorder chrome. Close, next and delete-clip come from the capture
  /// stack, which capture and stop-motion render, and from
  /// classic mode's own top bar and action row; the library button lives in
  /// the bottom bar, which every mode renders. Every label behind these is
  /// localized, so the E2E recorder flows drive them by id.
  ///
  /// The two stacks reveal next and delete differently, and the E2E asserts
  /// have to match: capture fades them out of the semantics tree entirely
  /// when the session is empty, while classic keeps next mounted and
  /// disables it — so an empty classic session reads `enabled: false` there,
  /// not `notVisible`.
  static const String cameraCloseButton = 'camera_close_button';
  static const String cameraNextButton = 'camera_next_button';
  static const String cameraTipsButton = 'camera_tips_button';
  static const String cameraDeleteClipButton = 'camera_delete_clip_button';
  static const String cameraLibraryButton = 'camera_library_button';
  static const String editorTipsButton = 'editor_tips_button';

  /// Capture-mode control rail, top to bottom. Flash, aspect ratio and the
  /// lens switch are unconditional, so every mode that renders the rail drives
  /// them with the same three E2E utils. Timer, dual camera, stabilization and
  /// the color mask are rendered only by the modes that declare them: capture
  /// renders all four, stop-motion the timer. Capture drives flash, timer,
  /// aspect ratio, lens and stabilization with `driveCaptureRail`. Dual camera
  /// also needs a device that runs both cameras at once, and the color mask a
  /// renderer that keys the viewfinder live; while the mask is on it hides
  /// stabilization, the ghost frame and dual camera.
  static const String cameraFlashButton = 'camera_flash_button';
  static const String cameraTimerButton = 'camera_timer_button';
  static const String cameraAspectRatioButton = 'camera_aspect_ratio_button';
  static const String cameraSwitchCameraButton = 'camera_switch_camera_button';
  static const String cameraDualCameraButton = 'camera_dual_camera_button';

  /// The second camera's window in the viewfinder while dual-camera capture
  /// is on. Tapping it swaps the cameras.
  static const String cameraDualCameraWindow = 'camera_dual_camera_window';
  static const String cameraStabilizationButton = 'camera_stabilization_button';
  static const String cameraColorMaskButton = 'camera_color_mask_button';

  /// Opens the camera settings page: the grid, exposure, locks, white balance
  /// and the look. Shown once the rail is unfolded, in the modes that offer
  /// any of them.
  static const String cameraSettingsButton = 'camera_settings_button';

  /// The grid switch on the camera settings page, for the modes that render
  /// the rail. Classic has no settings page and keeps [cameraGridButton].
  static const String cameraSettingsGridSwitch = 'camera_settings_grid_switch';

  /// The exposure compensation slider on the camera settings page.
  static const String cameraSettingsExposureSlider =
      'camera_settings_exposure_slider';

  /// The manual ISO slider on the camera settings page.
  static const String cameraSettingsIsoSlider = 'camera_settings_iso_slider';

  /// The manual shutter speed slider on the camera settings page.
  static const String cameraSettingsShutterSlider =
      'camera_settings_shutter_slider';

  /// The manual focus slider, near to far, on the camera settings page.
  static const String cameraSettingsFocusSlider =
      'camera_settings_focus_slider';

  /// The white balance presets on the camera settings page.
  static const String cameraSettingsWhiteBalancePresets =
      'camera_settings_white_balance_presets';

  /// The manual color temperature slider on the camera settings page.
  static const String cameraSettingsTemperatureSlider =
      'camera_settings_temperature_slider';

  /// The manual tint slider on the camera settings page.
  static const String cameraSettingsTintSlider = 'camera_settings_tint_slider';

  /// The strip of filters over the record button.
  static const String cameraFilterStrip = 'camera_filter_strip';

  /// The contrast slider in the look section of the camera settings page.
  static const String cameraSettingsContrastSlider =
      'camera_settings_contrast_slider';

  /// The saturation slider in the look section of the camera settings page.
  static const String cameraSettingsSaturationSlider =
      'camera_settings_saturation_slider';

  /// The sharpness slider in the look section of the camera settings page.
  static const String cameraSettingsSharpnessSlider =
      'camera_settings_sharpness_slider';

  /// Puts every camera setting back to auto.
  static const String cameraSettingsResetButton =
      'camera_settings_reset_button';

  /// Unfolds the capture rail, and folds it back. Folded, the rail shows only
  /// flash, lens and aspect ratio, so the E2E flows tap this before driving
  /// any other rail control.
  static const String cameraRailOptionsButton = 'camera_rail_options_button';

  /// Sound picker on [VideoEditorAudioChip]. Capture puts it in the top-bar
  /// slot stop-motion fills with its shot budget, so `assertCaptureMode`
  /// asserts it and the stop-motion assert its absence.
  ///
  /// The chip is shared with the editor's audio-timing screen, which is a
  /// different route, so the id stays unambiguous on any one screen.
  static const String audioChip = 'audio_chip';

  /// Search field in the sound picker the chip opens.
  static const String audioSearchField = 'audio_search_field';

  /// Sound picker result tile. Tiles are indexed because the list is a search
  /// result: the E2E narrows it to one entry and takes index 0, rather than
  /// depending on the manifest's order.
  static String audioSoundTile(int index) => 'audio_sound_tile_$index';

  /// Confirms the currently selected sound in the sound picker.
  static const String audioSelectionDoneButton = 'audio_selection_done_button';

  /// The ghost-frame control on that rail (gated on `supportsGhostFrame`,
  /// declared by capture and stop-motion), plus the shot budget stop-motion
  /// puts in the top bar's center slot. Which viewfinder is up is settled by
  /// the mode wheel's `selected` state, not by these — the rest of the chrome
  /// is shared, since stop-motion is the capture stack. The E2E asserts pin
  /// the budget absent in capture, so a control leaking across modes fails a
  /// run rather than passing quietly.
  ///
  /// Classic mode renders its own ghost control in
  /// `video_recorder_classic_actions_bottom.dart`, and its own lens switch
  /// next to it. They drive the same bloc state and announce the same
  /// `toggled` / `value`, so they carry the same ids and the E2E flow drives
  /// them with the same per-control utils. The grid button beside them is
  /// classic's alone: the capture stack has the grid on its settings page, as
  /// [cameraSettingsGridSwitch].
  static const String cameraGhostFrameButton = 'camera_ghost_frame_button';
  static const String cameraGridButton = 'camera_grid_button';

  /// The options of the menu the ghost-frame button opens. Their spoken text
  /// carries a translated description, so the E2E flow picks them by id.
  static const String cameraGhostFrameOff = 'camera_ghost_frame_off';
  static const String cameraGhostFrameLastTake = 'camera_ghost_frame_last_take';
  static const String cameraGhostFrameLoopStart =
      'camera_ghost_frame_loop_start';
  static const String cameraStopMotionBudget = 'camera_stop_motion_budget';

  /// Welcome screen. The fresh-install and returning-user branches show
  /// different buttons, so each action gets its own id rather than being
  /// disambiguated by position.
  static const String authCreateAccountButton = 'create_account_button';
  static const String authSignInButton = 'sign_in_button';
  static const String authContinueAsButton = 'continue_as_button';
  static const String authUseAnotherAccountButton =
      'use_another_account_button';
  static const String authUseWithoutBackupButton = 'use_without_backup_button';
  static const String authUseDeviceOnlyButton = 'use_device_only_button';
  static const String authHostedSignInButton = 'hosted_sign_in_button';
  static const String authContinueWithAppleButton =
      'continue_with_apple_button';
  static const String authContinueWithGoogleButton =
      'continue_with_google_button';

  /// Sign-in options screen. The info button opens the sheet explaining each
  /// sign-in method; the back control there reuses
  /// `DiVineAppBarLeading.backButtonSemanticId`.
  static const String authSignInOptionsInfoButton =
      'sign_in_options_info_button';

  /// Settings rows on the path to managing local account keys. These journeys
  /// have to stay addressable after settings information-architecture moves.
  static const String settingsNostrRow = 'nostr_settings_tile';

  /// Settings category rows. Account and experimental-feature journeys start
  /// from these, one level above the rows that used to sit on the root.
  static const String settingsAccountRow = 'settings_account_tile';
  static const String settingsAppPreferencesRow =
      'settings_app_preferences_tile';
  static const String settingsConnectionsRow = 'settings_connections_tile';
  static const String settingsKeyManagementRow = 'key_management_tile';
  static const String settingsRemoveKeysRow = 'remove_keys_tile';

  /// Key backup action. Copy changes should not strand the recovery journey.
  static const String keyManagementCopyNsecButton = 'copy_nsec_button';

  /// Public key copy. The key backup journey taps it to overwrite the private
  /// key it copied: Maestro cannot write the device clipboard itself.
  static const String keyManagementCopyNpubButton = 'copy_npub_button';

  /// Account portability. The row leaves the app for the hosted Divine Exit
  /// flow, so an E2E flow can only assert the handoff by addressing the row.
  static const String settingsMoveAccountRow = 'move_account_tile';

  /// Search. The results screen has no tabs and its rows are keyed by
  /// pubkey, so E2E flows need an ordinal handle plus anchors for the
  /// chrome — otherwise they fall back to matching translated copy or
  /// tapping fixed screen coordinates.
  static const String exploreSearchBar = 'explore_search_bar';
  static const String exploreLatestTab = 'explore_latest_tab';
  static const String searchField = 'search_field';
  static const String searchBackButton = 'search_back_button';
  static const String searchFilterPill = 'search_filter_pill';

  static String searchSectionHeader(String section) =>
      'search_section_header_$section';

  /// Stable handle for a hashtag result without binding to localized copy.
  static String searchTag(String tag) => 'search_tag_$tag';

  /// Ordinal handle for a People result row, alongside the pubkey-keyed
  /// `search_user_tile_<pubkey>` that the row itself carries.
  static String searchUserTileAt(int index) => 'search_user_tile_$index';

  /// Ordinal handle for a video result in the search grid.
  static String searchVideoTileAt(int index) => 'search_video_tile_$index';

  /// Comments sheet title. Doubles as the drag anchor: the sheet has no
  /// close button, so dismissing it means dragging the header down.
  static const String commentsSheetTitle = 'comments_sheet_title';

  static const String profileStatsRow = 'profile_stats_row';

  /// Opens the sheet for the highest-priority incomplete profile action.
  static const String profilePendingAction = 'profile_pending_action';

  /// Opens Settings from the own-profile header. This is the only entry
  /// point to Settings in the app, so it gates every E2E flow that ends in
  /// key removal.
  static const String profileSettingsButton = 'settings_button';

  /// Opens the profile editor from the own-profile action row. The pencil is
  /// the only entry point to Edit Profile in the app, so it anchors the
  /// edit-profile E2E journey (#6950).
  static const String profileEditButton = 'edit_profile_button';
  static const String profileBackButton = 'profile_back_button';
  static const String profileVideoSearchButton = 'profile_video_search_button';
  static const String profileMoreButton = 'profile_more_button';
  static const String profileUnfollowAction = 'profile_unfollow_action';

  /// The profile header's Follow button, in its not-following state.
  ///
  /// The unfollow journey proves it worked by watching this button come back,
  /// and matching its label instead would bind the flow to translated copy on
  /// any non-English device. The following state is icon-only and already
  /// carries its own semantic label, so only this half needs an id.
  static const String profileFollowAction = 'profile_follow_action';

  static const String settingsExperimentalFeaturesRow =
      'experimental_features_tile';
  static const String settingsAccountSwitchAction = 'account_switch_action';

  /// "Add another account" row at the foot of the account-switcher sheet.
  ///
  /// This is the only control in the switcher that ends the current session,
  /// so it anchors the account-switching E2E journey. It cannot be addressed
  /// by label: with a single known account the header button behind the sheet
  /// renders the identical `settingsAddAnotherAccount` string, and a modal
  /// bottom sheet does not remove the screen beneath it from the semantics
  /// tree — so a text match finds two nodes and takes the wrong one.
  static const String settingsAddAccountAction = 'add_account_action';

  static const String featureFlagAccountSwitching =
      'feature_flag_account_switching';

  /// Profile content tabs. The bar is icon-only and its tab count varies by
  /// profile (7 on the own profile, 5 on another user's), so tests address a
  /// tab by identifier rather than by position or by the compound
  /// "Tab N of M" label Material generates.
  static const String profileVideosTab = 'videos_tab';
  static const String profileCollabsTab = 'collabs_tab';
  static const String profileLikedTab = 'liked_tab';
  static const String profileRepostsTab = 'reposted_tab';
  static const String profileBookmarksTab = 'bookmarks_tab';
  static const String profileListsTab = 'lists_tab';
  static const String profileCommentsTab = 'comments_tab';

  static String videoThumbnail(int index) => 'video_thumbnail_$index';
  static String likedVideoThumbnail(int index) =>
      'liked_video_thumbnail_$index';
  static String savedVideoThumbnail(int index) =>
      'saved_video_thumbnail_$index';

  static String listCard(int index) => 'list_card_$index';

  static String categoryTile(int index) => 'category_tile_$index';

  static const String shareButton = 'share_button';
  static const String saveButton = 'save_button';
  static const String shareWithSection = 'share_with_section';

  static String shareContact(int index) => 'share_contact_$index';

  /// The buttons under the edit-video form.
  static const String editVideoAddToListButton = 'add_to_list_button';
  static const String editVideoSubtitlesButton = 'edit_subtitles_button';
  static const String editVideoDeleteButton = 'delete_button';
  static const String editVideoUpdateButton = 'update_button';
  static const String editVideoAudience = 'edit_video_audience';

  /// The buttons under a private video.
  static const String privateVideoMakePublicButton = 'make_public_button';
  static const String privateVideoDeleteButton = 'delete_private_button';

  /// New message sheet, group mode. The row switches the people picker to
  /// multi-select, each chip is one picked recipient and removes them when
  /// tapped, and the button opens the conversation. Chips are indexed in the
  /// order people were picked; every label behind these is localized or a
  /// display name, so a flow drives them by id.
  static const String newMessageNewGroupRow = 'new_message_new_group_row';
  static const String newMessageStartGroupButton =
      'new_message_start_group_button';

  static String newMessageRecipientChip(int index) =>
      'new_message_recipient_chip_$index';

  static const String editorTimeline = 'editor_timeline';

  static const String videoDetailLoading = 'video_detail_loading';

  /// Fullscreen pooled feed placeholders. Both states used to be the same
  /// unlabelled spinner, so an E2E run could not tell "still loading" from
  /// "this feed has nothing left" and simply timed out (#6949).
  static const String fullscreenFeedLoading = 'fullscreen_feed_loading';
  static const String fullscreenFeedEmpty = 'fullscreen_feed_empty';
}
