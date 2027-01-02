// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get creationPromptMorning =>
      'Your morning in six seconds. Film the window, your mug, then the first sip.';

  @override
  String get creationPromptMagic =>
      'A six-second magic trick. Show a coin, cover it, then reveal an empty hand.';

  @override
  String get creationPromptTry => 'Try it';

  @override
  String get creationDraftTomorrow => 'Remind me in Home tomorrow';

  @override
  String get creationDraftCancel => 'Cancel draft reminder';

  @override
  String get creationDraftSaved => 'Look for your draft in Home tomorrow.';

  @override
  String get creationDraftFailed =>
      'Couldn’t update the reminder. Please try again.';

  @override
  String get creationDraftResume => 'Finish your draft?';

  @override
  String get homeNewCreator => 'New creator';

  @override
  String get crosspostingUnavailable =>
      'Crossposting is unavailable right now.';

  @override
  String crosspostYouTubeChannel(String channel) {
    return 'Choose who can see this video on $channel';
  }

  @override
  String get crosspostPrivate => 'Private';

  @override
  String get crosspostUnlisted => 'Unlisted';

  @override
  String get crosspostPublic => 'Public';

  @override
  String get crosspostAudienceMismatch =>
      'This upload may use an earlier audience. Check visibility in YouTube before sharing.';

  @override
  String get crosspostReviewAgain =>
      'Your account or sharing options changed. Open Crosspost again to review them.';

  @override
  String get crosspostUnknownResult =>
      'Check your account before trying again. This video may already be posted.';

  @override
  String get crosspostProviderBilling =>
      'Posting is paused until Divine resolves a billing issue.';

  @override
  String get tiktokReview => 'Review TikTok post';

  @override
  String get tiktokPreviewError =>
      'Couldn’t load this video and TikTok account. Check your connection and video eligibility, then try again later.';

  @override
  String get tiktokCaption => 'Caption';

  @override
  String get tiktokVisibility => 'Who can view this video?';

  @override
  String get tiktokEveryone => 'Everyone';

  @override
  String get tiktokFriends => 'Friends';

  @override
  String get tiktokFollowers => 'Followers';

  @override
  String get tiktokOnlyMe => 'Only me';

  @override
  String get tiktokComments => 'Allow comments';

  @override
  String get tiktokDuet => 'Allow Duet';

  @override
  String get tiktokStitch => 'Allow Stitch';

  @override
  String get tiktokCommercial => 'Disclose commercial content';

  @override
  String get tiktokDisclosure =>
      'Choose whether you’re promoting your own brand, another brand, or both.';

  @override
  String get tiktokOwnBrand => 'Your brand';

  @override
  String get tiktokOtherBrand => 'Branded content';

  @override
  String get tiktokPromotion =>
      'Your video will be labeled “Promotional content”.';

  @override
  String get tiktokPartnership =>
      'Your video will be labeled “Paid partnership”. Choose Everyone or Friends.';

  @override
  String get tiktokBrandedVisibility =>
      'Branded content can only be shared with Everyone or Friends.';

  @override
  String get tiktokProcessing =>
      'Posting started. TikTok may take a few minutes to process your video and show it on your profile.';

  @override
  String get tiktokMusic => 'Music Usage Confirmation';

  @override
  String get tiktokPolicy => 'Branded Content Policy';

  @override
  String get tiktokAgree =>
      'By posting, I agree to TikTok’s Music Usage Confirmation.';

  @override
  String get tiktokAgreeBranded =>
      'By posting, I agree to TikTok’s Branded Content Policy and Music Usage Confirmation.';

  @override
  String get tiktokSave => 'Save caption on this device';

  @override
  String get tiktokDiscard => 'Discard saved caption';

  @override
  String get tiktokSaved =>
      'Caption saved. Review your settings again before posting.';

  @override
  String get tiktokPost => 'Post to TikTok';

  @override
  String get tiktokPostOthers => 'Post to all selected accounts';

  @override
  String dmNotificationSwitchAccountPrompt(String account) {
    return 'Switch to $account to open this message?';
  }

  @override
  String get notificationSettingsDirectMessages => 'Direct messages';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      'Show a private alert without the sender’s name or message.';

  @override
  String get dmNotificationMessageUnavailable => 'This message is unavailable.';

  @override
  String get devOptionsClipRecovery => 'Clip Recovery';

  @override
  String get devOptionsClipRecoveryDescription =>
      'Finds recordings stored under another account and video files no entry references any more.';

  @override
  String get devOptionsClipRecoveryScan => 'Scan';

  @override
  String get devOptionsClipRecoveryFailure => 'Clip recovery failed';

  @override
  String devOptionsClipRecoveryVisible(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips clips',
      one: '$clips clip',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts drafts',
      one: '$drafts draft',
    );
    return 'Visible now: $_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts =>
      'Hidden under other accounts';

  @override
  String devOptionsClipRecoveryCounts(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips clips',
      one: '$clips clip',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts drafts',
      one: '$drafts draft',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'Move to this account';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return 'Unreferenced files: $count ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => 'Rebuild in library';

  @override
  String get devOptionsClipRecoveryEmpty => 'Nothing to recover';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Recovered $count clips',
      one: 'Recovered $count clip',
    );
    return '$_temp0';
  }

  @override
  String get devOptionsClipRecoveryCopied => 'Recovery report copied';

  @override
  String get devOptionsStorageFootprint => 'Storage Footprint';

  @override
  String get devOptionsStorageFootprintDescription =>
      'Every directory the app writes to. Clearing caches only reclaims part of this.';

  @override
  String get devOptionsStorageFootprintMeasure => 'Measure';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return 'Total: $size';
  }

  @override
  String get devOptionsStorageFootprintCopied => 'Storage report copied';

  @override
  String get devOptionsStorageFootprintFailure => 'Could not measure storage';

  @override
  String get feedTuningMoreLabel => 'More like this';

  @override
  String get feedTuningLessLabel => 'Less like this';

  @override
  String get feedTuningUndo => 'Undo';

  @override
  String get dmMessageBubbleVideoReplyHint => 'Open the referenced video';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSecureAccount => 'Secure Your Account';

  @override
  String get settingsSessionExpired => 'Session Expired';

  @override
  String get settingsSessionExpiredSubtitle =>
      'Sign in again to restore full access';

  @override
  String get settingsAccountRestoreFailed => 'Account Restore Failed';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'We couldn\'t unlock that account on this device. Signing back into it means signing out of the one you\'re on now.';

  @override
  String get settingsCreatorAnalytics => 'Creator Analytics';

  @override
  String get settingsSupportCenter => 'Support Center';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsBlueskyPublishing => 'Bluesky Publishing';

  @override
  String get settingsBlueskyPublishingSubtitle =>
      'Manage crossposting to Bluesky';

  @override
  String get settingsNostrSettings => 'Nostr Settings';

  @override
  String get settingsIntegratedApps => 'Integrated Apps';

  @override
  String get settingsIntegratedAppsSubtitle =>
      'Approved third-party apps that run inside Divine';

  @override
  String get settingsExperimentalFeatures => 'Experimental Features';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      'Tweaks that may hiccup—try them if you are curious.';

  @override
  String get settingsLegal => 'Legal';

  @override
  String get settingsIntegrationPermissions => 'Integration Permissions';

  @override
  String get settingsIntegrationPermissionsSubtitle =>
      'Review and revoke remembered integration approvals';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsVersionEmpty => 'Version';

  @override
  String get settingsDeveloperModeAlreadyEnabled =>
      'Developer mode is already enabled';

  @override
  String get settingsDeveloperModeEnabled => 'Developer mode enabled!';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more taps to enable developer mode',
      one: '$count more tap to enable developer mode',
    );
    return '$_temp0';
  }

  @override
  String get settingsShareDivine => 'Share Divine with your friends';

  @override
  String get settingsSwitchAccount => 'Switch account';

  @override
  String get settingsAddAnotherAccount => 'Add another account';

  @override
  String get settingsAccountSwitchFailed =>
      'Couldn\'t switch accounts. Please try again.';

  @override
  String get settingsUnsavedDraftsTitle => 'Unsaved Drafts';

  @override
  String get settingsUploadInProgressTitle => 'Upload in progress';

  @override
  String settingsUploadInProgressMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'videos',
      one: 'video',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'videos stay as drafts',
      one: 'video stays as a draft',
    );
    return 'You still have $count $_temp0 uploading. Switching accounts stops the upload — your $_temp1 in this account.';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'drafts',
      one: 'draft',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'drafts',
      one: 'draft',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'them',
      one: 'it',
    );
    return 'You have $count unsaved $_temp0. Switching accounts will keep your $_temp1, but you may want to publish or review $_temp2 first.';
  }

  @override
  String get settingsCancel => 'Cancel';

  @override
  String get settingsSwitchAnyway => 'Switch Anyway';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'That account\'s session ran out. Signing back into it means signing out of the one you\'re on now.';

  @override
  String get settingsAppVersionLabel => 'App version';

  @override
  String get settingsAppLanguage => 'App Language';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (device default)';
  }

  @override
  String get settingsAppLanguageTitle => 'App Language';

  @override
  String get settingsAppLanguageDescription =>
      'Choose the language for the app interface';

  @override
  String get settingsAppLanguageUseDeviceLanguage => 'Use device language';

  @override
  String get settingsGeneralTitle => 'General Settings';

  @override
  String get settingsContentSafetyTitle => 'Content & Safety';

  @override
  String get settingsPrivacySubtitle => 'Choose what usage data you share';

  @override
  String get privacySettingsAnalyticsSection => 'Analytics';

  @override
  String get privacySettingsShareUsage => 'Share usage data';

  @override
  String get privacySettingsShareUsageSubtitle =>
      'Helps us see what people actually use. Switch it off and queued data is deleted. Crash reports are still sent so we can fix bugs.';

  @override
  String get privacySettingsSaveFailed =>
      'We couldn\'t save that. Usage data stays off for now.';

  @override
  String get privacySettingsMessagesSection => 'Messages';

  @override
  String get privacySettingsTypingIndicators => 'Typing indicators';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      'See when someone\'s typing to you. Once an update lets Divine share it, they\'ll see when you\'re typing too.';

  @override
  String get privacySettingsTypingSaveFailed =>
      'We couldn\'t save that. Typing indicators stay as they were.';

  @override
  String get generalSettingsSectionIntegrations => 'Integrations';

  @override
  String get generalSettingsSectionViewing => 'Viewing';

  @override
  String get generalSettingsSectionCreating => 'Creating';

  @override
  String get generalSettingsSectionApp => 'App';

  @override
  String get appearanceSettingsTitle => 'Appearance';

  @override
  String get appearanceSettingsSubtitle =>
      'Choose how Divine looks on this device';

  @override
  String get appearanceSettingsSystem => 'System default';

  @override
  String get appearanceSettingsLight => 'Light';

  @override
  String get appearanceSettingsDark => 'Dark';

  @override
  String get appearanceSettingsTextSize => 'Text size';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle =>
      'Follows the text size set on your device';

  @override
  String get appearanceSettingsTextSizeSmall => 'Small';

  @override
  String get appearanceSettingsTextSizeMedium => 'Medium';

  @override
  String get appearanceSettingsTextSizeLarge => 'Large';

  @override
  String get appearanceSettingsTextSizeExtraLarge => 'Extra large';

  @override
  String get generalSettingsClosedCaptions => 'Closed Captions';

  @override
  String get generalSettingsClosedCaptionsSubtitle =>
      'Show captions when videos include them';

  @override
  String get generalSettingsVideoShapeSquareOnly => 'Square videos only';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'Keep feeds in the classic square format';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'loops',
      one: 'loop',
    );
    return '$compactCount all-time $_temp0';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '$compactCount all-time';
  }

  @override
  String get generalSettingsShowTotalLoops => 'Show total loops';

  @override
  String get generalSettingsShowTotalLoopsSubtitle =>
      'The creator\'s loop count across all their videos';

  @override
  String get generalSettingsShowVideoLoops => 'Show video loops';

  @override
  String get generalSettingsShowVideoLoopsSubtitle =>
      'How many times the video you\'re watching has looped';

  @override
  String get generalSettingsShowPublishedDate => 'Show publish date';

  @override
  String get generalSettingsShowPublishedDateSubtitle =>
      'When the video you\'re watching was published';

  @override
  String get contentPreferencesTitle => 'Content Preferences';

  @override
  String get contentPreferencesContentFilters => 'Content Filters';

  @override
  String get contentPreferencesContentFiltersSubtitle =>
      'Manage content warning filters';

  @override
  String get contentPreferencesContentLanguage => 'Content Language';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (device default)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      'Tag your videos with a language so viewers can filter content.';

  @override
  String get contentPreferencesUseDeviceLanguage =>
      'Use device language (default)';

  @override
  String get contentPreferencesSubtitleLanguage => 'Subtitle language';

  @override
  String get contentPreferencesSubtitleLanguageFollowApp =>
      'Same as app language';

  @override
  String get contentPreferencesSubtitleKeepOriginal =>
      'Keep these in the original';

  @override
  String get contentPreferencesSubtitleKeepOriginalNone => 'None';

  @override
  String get contentPreferencesAudioSharing =>
      'Make my audio available for reuse';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'When enabled, others can use audio from your videos';

  @override
  String get contentPreferencesMusicMode => 'Music mode';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      'Skips the noise cleanup that flattens instruments. Better for music, rougher on voices.';

  @override
  String get contentPreferencesAccountLabels => 'Account Labels';

  @override
  String get contentPreferencesAccountLabelsEmpty => 'Self-label your content';

  @override
  String get contentPreferencesAccountContentLabels => 'Account Content Labels';

  @override
  String get contentPreferencesClearAll => 'Clear All';

  @override
  String get contentPreferencesSelectAllThatApply =>
      'Select all that apply to your account';

  @override
  String get contentPreferencesDoneNoLabels => 'Done (No Labels)';

  @override
  String contentPreferencesDoneCount(int count) {
    return 'Done ($count selected)';
  }

  @override
  String get contentFiltersAdultContent => 'Adult content';

  @override
  String get contentFiltersViolenceGore => 'VIOLENCE & GORE';

  @override
  String get contentFiltersSubstances => 'Substances';

  @override
  String get contentFiltersOther => 'Other';

  @override
  String get contentFiltersShow => 'Show';

  @override
  String get contentFiltersWarn => 'Warn';

  @override
  String get contentFiltersFilterOut => 'Filter Out';

  @override
  String get contentFiltersShowDescription => 'Plays as usual';

  @override
  String get contentFiltersWarnDescription => 'Asks you first';

  @override
  String get contentFiltersFilterOutDescription => 'Never shows up';

  @override
  String get contentFiltersAgeGateTitle => 'Confirm you\'re 18 or older';

  @override
  String get contentFiltersAgeGateBody =>
      'It unlocks the filters marked with a lock.';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return 'Open $settingsPage';
  }

  @override
  String get profileBlockedAccountNotAvailable =>
      'This account is not available';

  @override
  String get profileInvalidId => 'Invalid profile ID';

  @override
  String profileShareSubject(String displayName) {
    return '$displayName on Divine';
  }

  @override
  String get profileShareFailed => 'Failed to share profile. Please try again.';

  @override
  String get profileShowLessForYou => 'Show less from this creator in For You';

  @override
  String get profileRestoreForYou => 'Restore this creator in For You';

  @override
  String get profileCopyPublicKey => 'Copy public key (npub)';

  @override
  String get profileGetEmbedCode => 'Get embed code';

  @override
  String get profilePublicKeyCopied => 'Public key copied to clipboard';

  @override
  String get profileEmbedCodeCopied => 'Embed code copied to clipboard';

  @override
  String get profileMoreTooltip => 'More';

  @override
  String get profileMoreSemanticLabel => 'More options';

  @override
  String get profileAvatarLightboxBarrierLabel => 'Close avatar';

  @override
  String get profileAvatarLightboxCloseSemanticLabel => 'Close avatar preview';

  @override
  String get profileFollowingLabel => 'Following';

  @override
  String get profileFollowLabel => 'Follow';

  @override
  String get profileBlockedLabel => 'Blocked';

  @override
  String get profileFollowersLabel => 'Followers';

  @override
  String get profileFollowingStatLabel => 'Following';

  @override
  String get profileVideosLabel => 'Videos';

  @override
  String get profileCollabsLabel => 'Collabs';

  @override
  String get profileLikedLabel => 'Liked';

  @override
  String get profileRepostsLabel => 'Reposts';

  @override
  String get profileListsLabel => 'Lists';

  @override
  String get profileCommentsLabel => 'Comments';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count collaborator invites still need to send',
      one: '1 collaborator invite still needs to send',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      'We kept the invite queued. Retry it here.';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return 'For \"$title\". Retry it here.';
  }

  @override
  String get profileCollaboratorInviteRetryAction => 'Retry';

  @override
  String get profileCollaboratorInviteRetryingAction => 'Retrying';

  @override
  String get profileSaveFailedTitle => 'Your profile changes didn\'t go out';

  @override
  String get profileSaveFailedDetail => 'We kept them. Retry to send them now.';

  @override
  String get profileSaveRetryAction => 'Retry';

  @override
  String get profileSaveRetryingAction => 'Retrying';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays didn\'t answer, so we can\'t check for newer changes to your profile. Try again, or remove those relays.',
      one:
          '$relays didn\'t answer, so we can\'t check for newer changes to your profile. Try again, or remove that relay.',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'Divine\'s relay didn\'t answer, so we can\'t check for newer changes to your profile. Try again in a moment.';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      'Collaborator invite retry is unavailable right now.';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count collaborator invites still need to send.',
      one: '1 collaborator invite still needs to send.',
      zero: 'Collaborator invites sent.',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count collaborators can\'t receive invites.',
      one: '1 collaborator can\'t receive invites.',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count users',
      one: '$count user',
    );
    return '$_temp0';
  }

  @override
  String profileBlockTitle(String displayName) {
    return 'Block $displayName?';
  }

  @override
  String get profileBlockExplanation => 'When you block a user:';

  @override
  String get profileBlockBulletHidePosts =>
      'Their posts will not appear in your feeds.';

  @override
  String get profileBlockBulletCantView =>
      'They will be unable to view your profile, follow you, or view your posts.';

  @override
  String get profileBlockBulletNoNotify =>
      'They will not be notified of this change.';

  @override
  String get profileBlockBulletYouCanView =>
      'You will still be able to view their profile.';

  @override
  String profileBlockConfirmButton(String displayName) {
    return 'Block $displayName';
  }

  @override
  String get profileCancelButton => 'Cancel';

  @override
  String get profileLearnMore => 'Learn More';

  @override
  String profileUnblockTitle(String displayName) {
    return 'Unblock $displayName?';
  }

  @override
  String get profileUnblockExplanation => 'When you unblock this user:';

  @override
  String get profileUnblockBulletShowPosts =>
      'Their posts will appear in your feeds.';

  @override
  String get profileUnblockBulletCanView =>
      'They will be able to view your profile, follow you, and view your posts.';

  @override
  String get profileUnblockBulletNoNotify =>
      'They will not be notified of this change.';

  @override
  String get profileLearnMoreAt => 'Learn more at ';

  @override
  String get profileUnblockButton => 'Unblock';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return 'Unfollow $displayName';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return 'Block $displayName';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return 'Unblock $displayName';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return 'Report $displayName';
  }

  @override
  String get profileCardAwardBadge => 'Award a badge';

  @override
  String get profileCardUnwatched => 'Videos you haven’t watched yet';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return 'Award $displayName a badge';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return 'Add $displayName to a list';
  }

  @override
  String get profileNoCollabsTitle => 'No collabs yet';

  @override
  String get profileCollabsOwnEmpty =>
      'Videos you collaborate on will appear here.';

  @override
  String get profileCollabsOtherEmpty =>
      'Videos they collaborate on will appear here.';

  @override
  String get profileErrorLoadingCollabs => 'Error loading collab videos';

  @override
  String get profileNoSavedVideosTitle => 'Nothing saved yet';

  @override
  String get profileSavedOwnEmpty =>
      'Bookmark videos from the share sheet and they\'ll show up here.';

  @override
  String get profileErrorLoadingSaved => 'Error loading saved videos';

  @override
  String get profileSavedPrivateItemsLocked =>
      'Couldn\'t unlock your private bookmarks, so some may be missing. Pull down to try again.';

  @override
  String get profileNoCommentsOwnTitle => 'No comments yet';

  @override
  String get profileNoCommentsOtherTitle => 'No comments yet';

  @override
  String get profileCommentsOwnEmpty =>
      'Your comments and replies will appear here.';

  @override
  String get profileCommentsOtherEmpty =>
      'Their comments and replies will appear here.';

  @override
  String get profileErrorLoadingComments => 'Error loading comments';

  @override
  String get profileVideoRepliesSection => 'Video Replies';

  @override
  String get profileCommentsSection => 'Comments';

  @override
  String get profileEditLabel => 'Edit';

  @override
  String get profileLibraryLabel => 'Library';

  @override
  String get profileNoLikedVideosTitle => 'No likes yet';

  @override
  String get profileLikedOwnEmpty =>
      'When something catches your eye, tap the heart. Your likes will show up here.';

  @override
  String get profileLikedOtherEmpty =>
      'Nothing caught their eye yet. Give it time.';

  @override
  String get profileErrorLoadingLiked => 'Error loading liked videos';

  @override
  String get profileNoRepostsTitle => 'No reposts yet';

  @override
  String get profileRepostsOwnEmpty =>
      'See something worth sharing? Repost it and it\'ll appear here.';

  @override
  String get profileRepostsOtherEmpty =>
      'They haven\'t passed anything on yet. When they do, it\'ll show up here.';

  @override
  String get profileErrorLoadingReposts => 'Error loading reposted videos';

  @override
  String get profileNoVideosTitle => 'No videos yet';

  @override
  String get profileVideoSearchLabel => 'Search videos';

  @override
  String get profileVideoSearchOwnTitle => 'Search your videos';

  @override
  String profileVideoSearchTitle(String name) {
    return 'Search $name\'s videos';
  }

  @override
  String get profileVideoSearchSubtitle =>
      'Find any video by its title, description or hashtags.';

  @override
  String get profileNoVideosOwnSubtitle =>
      'Your stage is set. Start posting and your videos will live here.';

  @override
  String get profileNoVideosOtherSubtitle =>
      'The world is waiting. Follow them so you don\'t miss it.';

  @override
  String profileVideoThumbnailLabel(int number) {
    return 'Video thumbnail $number';
  }

  @override
  String get profileVideoPinnedValue => 'Pinned';

  @override
  String get profilePinSuccess => 'Pinned to the top of your profile.';

  @override
  String get profileUnpinSuccess => 'Unpinned. Back in its usual spot.';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You can pin up to $count videos. Unpin one to make room.',
      one: 'You can pin $count video. Unpin it to make room.',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      'Couldn\'t reach the network. Check your connection and try again.';

  @override
  String get profilePinFailed => 'Couldn\'t pin that video. Try again.';

  @override
  String get profileUnpinFailed => 'Couldn\'t unpin that video. Try again.';

  @override
  String get profilePinReviewUnavailable => 'Review unavailable pins';

  @override
  String get profilePinRecoveryTitle => 'Unavailable pinned videos';

  @override
  String get profilePinRecoveryOwnerOnly =>
      'Only the profile owner can manage pinned videos.';

  @override
  String get profilePinRecoveryLoadFailed =>
      'Couldn\'t check your pinned videos. Try again.';

  @override
  String get profilePinRecoveryEmpty => 'No unavailable pinned videos.';

  @override
  String get profilePinUnavailableLabel => 'Unavailable';

  @override
  String get profilePinUnavailableCoordinate => 'Pinned video coordinate';

  @override
  String get profilePinRemoveUnavailable => 'Remove pin';

  @override
  String get profilePinUnavailableRemoved => 'Unavailable pin removed.';

  @override
  String get profilePinUnavailableConnectionFailed =>
      'Couldn\'t reach the network. Check your connection and try again.';

  @override
  String get profilePinUnavailableRemoveFailed =>
      'Couldn\'t remove that pin. Try again.';

  @override
  String get profileShowMore => 'Show more';

  @override
  String get profileShowLess => 'Show less';

  @override
  String get dmMessageDisplayLimitReached =>
      'The rest of this message isn\'t displayed.';

  @override
  String get profileCompleteYourProfile => 'Complete Your Profile';

  @override
  String get profileCompleteSubtitle =>
      'Add your name, bio, and picture to get started';

  @override
  String get profilePleaseTryAgain => 'Please try again';

  @override
  String get profileSecureYourAccount => 'Secure Your Account';

  @override
  String get profileSecureSubtitle =>
      'Add email & password to recover your account on any device';

  @override
  String get profileRetryButton => 'Retry';

  @override
  String get profileSessionExpired => 'Session Expired';

  @override
  String get profileSignInToRestore => 'Sign in again to restore full access';

  @override
  String get profileSignInButton => 'Sign in';

  @override
  String get profileMaybeLaterLabel => 'Maybe Later';

  @override
  String get profileSecurePrimaryButton => 'Add Email & Password';

  @override
  String get profileCompletePrimaryButton => 'Update Your Profile';

  @override
  String get profileLoopsLabel => 'Loops';

  @override
  String get profileLikesLabel => 'Likes';

  @override
  String get profileMyLibraryLabel => 'My Library';

  @override
  String get profileMessageLabel => 'Message';

  @override
  String get profileShareLabel => 'Share profile';

  @override
  String get profileDeletedAccountName => 'Deleted account';

  @override
  String get inboxActionReportVanishedAccount => 'Report this account';

  @override
  String get inboxActionBlockVanishedAccount => 'Block this account';

  @override
  String get inboxActionUnblockVanishedAccount => 'Unblock this account';

  @override
  String get inboxBlockedVanishedAccount => 'Blocked this account';

  @override
  String get inboxUnblockedVanishedAccount => 'Unblocked this account';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'This removes the conversation from your inbox. If they message you again, a new conversation starts.';

  @override
  String get inboxConversationDeletedAccountSubtitle =>
      'This account was deleted';

  @override
  String get profileUserFallback => 'user';

  @override
  String get profileLinkCopied => 'Profile link copied';

  @override
  String get profileSetupEditProfileTitle => 'Edit Profile';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'Set up your profile before adding a NIP-05 address.';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'Create profile';

  @override
  String get profileSetupBackLabel => 'Back';

  @override
  String get profileSetupAboutNostr => 'About Nostr';

  @override
  String get profileSetupProfilePublished => 'Profile published successfully!';

  @override
  String get profileSetupUnsavedChangesTitle => 'Save changes?';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      'Save your edits before leaving, or discard them and keep moving.';

  @override
  String get profileSetupUnsavedChangesSaveButton => 'Save changes';

  @override
  String get profileSetupUnsavedChangesDiscardButton => 'Discard changes';

  @override
  String get profileSetupUnsavedChangesKeepButton => 'Keep editing';

  @override
  String get profileSetupCreateNewProfile => 'Create new profile?';

  @override
  String get profileSetupNoExistingProfile =>
      'We didn\'t find an existing profile on your relays. Publishing will create a new profile. Continue?';

  @override
  String get profileSetupPublishButton => 'Publish';

  @override
  String get profileSetupUsernameTaken =>
      'Username was just taken. Please choose another.';

  @override
  String get profileSetupClaimFailed =>
      'Failed to claim username. Please try again.';

  @override
  String get profileSetupPublishFailed =>
      'Failed to publish profile. Please try again.';

  @override
  String get profileSetupNoRelaysConnected =>
      'Couldn\'t reach the network. Check your connection and try again.';

  @override
  String get profileSetupDisplayNameLabel => 'Display Name';

  @override
  String get profileSetupDisplayNameRequired => 'Please enter a display name';

  @override
  String get profileSetupBioLabel => 'Bio (Optional)';

  @override
  String get profileSetupWebsiteLabel => 'Website (Optional)';

  @override
  String get profileSetupPublicKeyLabel => 'Public key (npub)';

  @override
  String get profileSetupUsernameLabel => 'Username (Optional)';

  @override
  String get profileSetupUsernameHelper =>
      'Stick to a-z, numbers, and hyphens: this becomes your web address, yourname.divine.video. Spaces and symbols are fine in your Display Name.';

  @override
  String get profileSetupSaveButton => 'Save';

  @override
  String get profileSetupSavingButton => 'Saving...';

  @override
  String get profileSetupImageUrlTitle => 'Add image URL';

  @override
  String get profileSetupImageSelectionFailed =>
      'Image selection failed. Please paste an image URL below instead.';

  @override
  String get profileSetupImagesTypeGroup => 'images';

  @override
  String get cameraPickErrorPermissionDenied =>
      'Camera access is off. Turn it on in Settings to take a photo.';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'Camera access isn\'t allowed on this device.';

  @override
  String get cameraPickErrorBusy =>
      'The picker is already open. Close it and try again.';

  @override
  String get cameraPickErrorGeneric => 'Couldn\'t open the camera. Try again.';

  @override
  String get profileSetupGotItButton => 'Got it';

  @override
  String get profileSetupUploadFailedGeneric =>
      'Upload failed. Please try again later.';

  @override
  String get profileSetupUploadNetworkError =>
      'Network error: Please check your internet connection and try again.';

  @override
  String get profileSetupUploadAuthError =>
      'Authentication error: Please try logging out and back in.';

  @override
  String get profileSetupUploadFileTooLarge =>
      'File too large: Please choose a smaller image (max 10MB).';

  @override
  String get profileSetupUploadServerError =>
      'Upload failed. Our servers are temporarily unavailable. Please try again in a moment.';

  @override
  String get profileSetupBannerClearButton => 'Clear banner';

  @override
  String get profileSetupBannerChangeColor => 'Banner color';

  @override
  String get profileSetupChangeBannerTitle => 'Change banner';

  @override
  String get profileSetupBannerColorPickerTitle => 'Change banner color';

  @override
  String get profileSetupBannerColorCustom => 'Custom';

  @override
  String get profileSetupBannerColorNone => 'No color';

  @override
  String get profileSetupBannerColorLime => 'Lime';

  @override
  String get profileSetupBannerColorYellow => 'Yellow';

  @override
  String get profileSetupBannerColorViolet => 'Violet';

  @override
  String get profileSetupBannerColorPink => 'Pink';

  @override
  String get profileSetupBannerColorOrange => 'Orange';

  @override
  String get profileSetupBannerColorPurple => 'Purple';

  @override
  String get profileSetupAvatarClearButton => 'Remove photo';

  @override
  String get profileSetupImageTakePhoto => 'Take photo';

  @override
  String get profileSetupImageUploadFromCameraRoll => 'Upload from camera roll';

  @override
  String get profileSetupImagePasteLink => 'Paste an image link';

  @override
  String get profileSetupEditAvatarLabel => 'Edit profile picture';

  @override
  String get profileSetupEditBannerLabel => 'Edit banner';

  @override
  String get profileSetupUsernameChecking => 'Checking availability...';

  @override
  String get profileSetupUsernameAvailable => 'Username available!';

  @override
  String get profileSetupUsernameTakenIndicator => 'Username already taken';

  @override
  String get profileSetupUsernameReserved => 'Username is reserved';

  @override
  String get profileSetupContactSupport => 'Contact support';

  @override
  String get profileSetupCheckAgain => 'Check again';

  @override
  String get profileSetupUsernameBurned =>
      'This username is no longer available';

  @override
  String get profileSetupUsernameInvalidFormat =>
      'Only a-z, numbers, and hyphens are allowed';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'Username can\'t start or end with a hyphen';

  @override
  String get profileSetupUsernameInvalidLength =>
      'Username must be 3-63 characters';

  @override
  String get profileSetupUsernameNetworkError =>
      'Could not check availability. Please try again.';

  @override
  String get profileSetupUsernameInvalidFormatGeneric =>
      'Invalid username format';

  @override
  String get profileSetupUsernameCheckFailed => 'Failed to check availability';

  @override
  String get profileSetupUsernameReservedTitle => 'Username reserved';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return 'The name $username is reserved. Tell us why it should be yours.';
  }

  @override
  String get profileSetupUsernameReservedHint =>
      'e.g. It\'s my brand name, stage name, etc.';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      'Already contacted support? Tap \"Check again\" to see if it\'s been released to you.';

  @override
  String get profileSetupSupportRequestSent =>
      'Support request sent! We\'ll get back to you soon.';

  @override
  String get profileSetupCouldntOpenEmail =>
      'Couldn\'t open email. Send to: names@divine.video';

  @override
  String get profileSetupSendRequest => 'Send request';

  @override
  String get profileSetupUseOwnNip05 => 'Use your own NIP-05 address';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'A name like you@yourdomain.com that points to your Nostr account. No domain of your own? Skip this: your divine.video username already does the job.';

  @override
  String get profileSetupNip05AddressLabel => 'NIP-05 Address';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'Invalid NIP-05 format (e.g., name@domain.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'Use the username field above for divine.video';

  @override
  String get nostrSettingsNip05Address => 'NIP-05 address';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'Use your divine.video username, or point your handle at a NIP-05 address on a domain you control.';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'Save NIP-05';

  @override
  String get nostrSettingsNip05Saved => 'NIP-05 saved';

  @override
  String get nostrSettingsNip05SaveFailed =>
      'Couldn\'t save NIP-05. Please try again.';

  @override
  String get profileSetupNip05ConfirmTitle => 'Use your own NIP-05?';

  @override
  String get profileSetupNip05ConfirmBody =>
      'NIP-05 maps a name like you@yourdomain.com to your Nostr identity. You need to control the domain and host a verification file at the right path. If it\'s wrong, people can\'t find you and your verified handle disappears. Continue only if you\'ve set this up.';

  @override
  String get profileSetupNip05ConfirmContinue => 'Continue';

  @override
  String get profileSetupNip05ConfirmCancel => 'Cancel';

  @override
  String get profileSetupProfilePicturePreview => 'Profile picture preview';

  @override
  String get nostrInfoIntroBuiltOn => 'Divine is built on Nostr,';

  @override
  String get nostrInfoIntroDescription =>
      ' a censorship-resistant open protocol that lets people communicate online without relying on a single company or platform. ';

  @override
  String get nostrInfoIntroIdentity =>
      'When you sign up for Divine, you get a new Nostr identity.';

  @override
  String get nostrInfoOwnership =>
      'Nostr lets you own your content, identity and social graph, which you can use across many apps. The result is more choice, less lock-in, and a healthier, more resilient social internet.';

  @override
  String get nostrInfoLingo => 'Nostr lingo:';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      ' Your public Nostr address. It\'s safe to share and lets others find, follow, or message you across Nostr apps.';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      ' Your private key and proof of ownership. It gives full control of your Nostr identity, so ';

  @override
  String get nostrInfoNsecWarning => 'always keep it secret!';

  @override
  String get nostrInfoUsernameLabel => 'Nostr username (NIP-05 address):';

  @override
  String get nostrInfoUsernameDescription =>
      ' A human-readable name (like @name.divine.video) that links to your npub. It makes your Nostr identity easier to recognize and verify, similar to an email address.';

  @override
  String get nostrInfoLearnMoreAt => 'Learn more at ';

  @override
  String get nostrInfoGotIt => 'Got it!';

  @override
  String get videoGridRefreshLabel => 'Searching for more videos';

  @override
  String get videoGridOptionsTitle => 'Video Options';

  @override
  String get videoGridEditVideo => 'Edit Video';

  @override
  String get videoGridPinVideo => 'Pin Video';

  @override
  String get videoGridUnpinVideo => 'Unpin Video';

  @override
  String get videoGridDeleteVideo => 'Delete Video';

  @override
  String get videoGridDeletingContent => 'Deleting content...';

  @override
  String get exploreTabFeatured => 'Featured';

  @override
  String get exploreTabClassics => 'Classics';

  @override
  String get exploreTabLatest => 'Latest';

  @override
  String get exploreTabNew => 'New';

  @override
  String get exploreTabNewDiviners => 'New Diviners';

  @override
  String get exploreTabPopular => 'Popular';

  @override
  String get exploreTabCategories => 'Categories';

  @override
  String get exploreTabForYou => 'For You';

  @override
  String get exploreTabLists => 'Lists';

  @override
  String get exploreTabIntegratedApps => 'Integrated Apps';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return 'Sponsored by $sponsor';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name, sponsored';
  }

  @override
  String get featuredTabEmpty => 'Nothing here yet. Check back soon.';

  @override
  String get featuredTabLoadFailed => 'Couldn\'t load this collection.';

  @override
  String get featuredTabRetry => 'Try again';

  @override
  String get exploreNoVideosAvailable => 'No videos available';

  @override
  String get exploreErrorLoadingLists =>
      'Error loading lists. Please try again.';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new videos',
      one: '1 new video',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => 'Play video';

  @override
  String get videoPlayerMute => 'Mute video';

  @override
  String get videoPlayerUnmute => 'Unmute video';

  @override
  String get videoPlayerTapHint => 'Tap to play or pause. Double tap to like.';

  @override
  String get videoSettingsMenuOpen => 'Open playback settings';

  @override
  String get videoSettingsMenuClose => 'Close playback settings';

  @override
  String get videoSettingsCaptionsEnable => 'Enable captions';

  @override
  String get videoSettingsCaptionsDisable => 'Disable captions';

  @override
  String get videoSettingsAutoAdvanceOn => 'Auto advance on';

  @override
  String get videoSettingsAutoAdvanceOff => 'Auto advance off';

  @override
  String get videoSettingsCaptionsOn => 'Captions on';

  @override
  String get videoSettingsCaptionsOff => 'Captions off';

  @override
  String get videoSettingsReactionsOn => 'Reactions on';

  @override
  String get videoSettingsReactionsOff => 'Reactions off';

  @override
  String get videoSettingsReactionsEnable => 'Show reactions';

  @override
  String get videoSettingsReactionsDisable => 'Hide reactions';

  @override
  String get feedReactionDismiss => 'Hide reaction';

  @override
  String get feedReactionOpenComment => 'Open in comments';

  @override
  String get contentWarningLabel => 'Content Warning';

  @override
  String get contentWarningNudity => 'Nudity';

  @override
  String get contentWarningSexualContent => 'Sexual Content';

  @override
  String get contentWarningPornography => 'Pornography';

  @override
  String get contentWarningGraphicMedia => 'Graphic Media';

  @override
  String get contentWarningViolence => 'Violence';

  @override
  String get contentWarningSelfHarm => 'Self-Harm';

  @override
  String get contentWarningDrugUse => 'Drug Use';

  @override
  String get contentWarningAlcohol => 'Alcohol';

  @override
  String get contentWarningTobacco => 'Tobacco';

  @override
  String get contentWarningGambling => 'Gambling';

  @override
  String get contentWarningProfanity => 'Profanity';

  @override
  String get contentWarningFlashingLights => 'Flashing Lights';

  @override
  String get contentWarningAiGenerated => 'AI-Generated';

  @override
  String get contentWarningSpoiler => 'Spoiler';

  @override
  String get contentWarningSensitiveContent => 'Sensitive Content';

  @override
  String get contentWarningDescNudity => 'Contains nudity or partial nudity';

  @override
  String get contentWarningDescSexual => 'Contains sexual content';

  @override
  String get contentWarningDescPorn => 'Contains explicit pornographic content';

  @override
  String get contentWarningDescGraphicMedia =>
      'Contains graphic or disturbing imagery';

  @override
  String get contentWarningDescViolence => 'Contains violent content';

  @override
  String get contentWarningDescSelfHarm => 'Contains references to self-harm';

  @override
  String get contentWarningDescDrugs => 'Contains drug-related content';

  @override
  String get contentWarningDescAlcohol => 'Contains alcohol-related content';

  @override
  String get contentWarningDescTobacco => 'Contains tobacco-related content';

  @override
  String get contentWarningDescGambling => 'Contains gambling-related content';

  @override
  String get contentWarningDescProfanity => 'Contains strong language';

  @override
  String get contentWarningDescFlashingLights =>
      'Contains flashing lights (photosensitivity warning)';

  @override
  String get contentWarningDescAiGenerated =>
      'This content was generated by AI';

  @override
  String get contentWarningDescSpoiler => 'Contains spoilers';

  @override
  String get contentWarningDescContentWarning =>
      'Creator marked this as sensitive';

  @override
  String get contentWarningDescDefault => 'Creator flagged this content';

  @override
  String get contentWarningDetailsTitle => 'Content Warnings';

  @override
  String get contentWarningDetailsSubtitle =>
      'The creator applied these labels:';

  @override
  String get contentWarningManageFilters => 'Manage content filters';

  @override
  String get contentWarningViewAnyway => 'View Anyway';

  @override
  String get contentWarningReportContentTooltip => 'Report Content';

  @override
  String get contentWarningBlockUserTooltip => 'Block User';

  @override
  String get contentWarningBlockedTitle => 'Content Blocked';

  @override
  String get contentWarningBlockedPolicy =>
      'This content has been blocked due to policy violations.';

  @override
  String get contentWarningNoticeTitle => 'Content Notice';

  @override
  String get contentWarningPotentiallyHarmfulTitle =>
      'Potentially Harmful Content';

  @override
  String get contentWarningView => 'View';

  @override
  String get contentWarningReportAction => 'Report';

  @override
  String get contentWarningHideAllLikeThis => 'Hide all content like this';

  @override
  String get contentWarningNoFilterYet =>
      'No saved filter for this warning yet.';

  @override
  String get contentWarningHiddenConfirmation =>
      'We\'ll hide posts like this from now on.';

  @override
  String get communitySuggestTitle => 'Help classify this';

  @override
  String get communitySuggestSubtitle =>
      'Missing a content warning? Your suggestion is public, signed, and can\'t be taken back.';

  @override
  String get communitySuggestSubmit => 'Suggest';

  @override
  String get communitySuggestSuccess => 'Thanks. Your suggestion was sent.';

  @override
  String get communitySuggestFailure =>
      'Couldn\'t send your suggestion. Try again.';

  @override
  String get communitySuggestAlready => 'You suggested this';

  @override
  String get videoErrorNotFound => 'Video not found';

  @override
  String get videoErrorPlayback => 'Video playback error';

  @override
  String get videoErrorAgeRestricted => 'Age-restricted content';

  @override
  String get videoErrorUnavailable => 'Video unavailable';

  @override
  String get videoErrorUnavailableBody =>
      'This video isn\'t available right now.';

  @override
  String get videoErrorRetry => 'Retry';

  @override
  String get videoErrorContentRestricted => 'Content restricted';

  @override
  String get videoErrorContentRestrictedBody =>
      'This video was removed for breaking our content rules.';

  @override
  String get videoErrorVerifyAgeBody => 'Verify your age to view this video.';

  @override
  String get videoErrorSkip => 'Skip';

  @override
  String get videoErrorVerifyAgeButton => 'Verify age';

  @override
  String get videoErrorVerifyAgeFailed =>
      'Couldn\'t verify your age. Please try again.';

  @override
  String get videoErrorPlaybackStartFailed =>
      'We couldn\'t start this video. Please try again.';

  @override
  String get videoErrorAdultContentLocked =>
      'This video is only available to adults.';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      'Verification timed out. Check your connection or try again shortly.';

  @override
  String get videoErrorAdultContentHiddenTitle =>
      'Adult content is switched off';

  @override
  String get videoErrorAdultContentHiddenBody =>
      'Turn it on in your content filters to watch this one.';

  @override
  String get videoErrorAdultContentHiddenAction => 'Open Content Filters';

  @override
  String get videoDetailLoadError => 'Failed to load video';

  @override
  String get videoDetailLoadErrorBody =>
      'Something went sideways on the way here. Give it another try.';

  @override
  String get videoDetailNotFoundBody =>
      'It could be gone, out of reach, or hidden by your settings.';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'Your local data got scrambled';

  @override
  String get databaseCorruptionBody =>
      'Close Divine and open it again — we\'ll patch it up automatically. We\'ll save what drafts and clips we can, everything else reloads.';

  @override
  String get databaseCorruptionCloseButton => 'Close Divine';

  @override
  String get videoDetailContextTitle => 'Shared Video';

  @override
  String get videoDetailCloseSemanticLabel => 'Close video player';

  @override
  String get videoFollowButtonFollow => 'Follow';

  @override
  String get audioAttributionOriginalSound => 'Original sound';

  @override
  String get audioAttributionUnavailableSound => 'Sound unavailable';

  @override
  String videoCollaboratorWithOne(String name) {
    return 'with @$name';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return 'with @$name +$count';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count collaborators',
      one: '1 collaborator',
    );
    return '$_temp0. Tap to view profile.';
  }

  @override
  String get videoCollaboratorPendingDecoration => 'Pending';

  @override
  String get videoCollaboratorPendingSemanticLabel => 'Pending collaborator';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pending pending)';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name. Tap to view profile.';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag. Tap to view videos with this hashtag.';
  }

  @override
  String get listAttributionFallback => 'List';

  @override
  String get shareVideoLabel => 'Share video';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return 'Couldn\'t send to $recipientName';
  }

  @override
  String get shareFailedToSend => 'Failed to send video';

  @override
  String get shareAddedToBookmarks => 'Added to bookmarks';

  @override
  String get shareRemovedFromBookmarks => 'Removed from bookmarks';

  @override
  String get shareFailedToAddBookmark => 'Failed to add bookmark';

  @override
  String get shareFailedToRemoveBookmark => 'Failed to remove bookmark';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      'Couldn\'t unlock your private bookmarks, so nothing changed. Try again in a moment.';

  @override
  String get shareActionFailed => 'Action failed';

  @override
  String get shareWithTitle => 'Share with';

  @override
  String get shareFindPeople => 'Find people';

  @override
  String get shareFindPeopleMultiline => 'Find\npeople';

  @override
  String get shareDeliveryFailed => 'Couldn\'t send yet';

  @override
  String shareDeliveryHeld(String name) {
    return 'Will send when $name is reachable';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => 'Sent';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return 'Selected $name';
  }

  @override
  String shareRecipientSendTo(String name) {
    return 'Send to $name';
  }

  @override
  String get shareRecipientGestureHint => 'Tap to send. Hold to add a message.';

  @override
  String get shareMessageHint => 'Add optional message...';

  @override
  String get videoActionUnlike => 'Unlike video';

  @override
  String get videoActionLike => 'Like video';

  @override
  String get videoActionAutoLabel => 'Compilation';

  @override
  String get videoActionLikeLabel => 'Like';

  @override
  String get videoActionRepostLabel => 'Revine';

  @override
  String get videoActionShareLabel => 'Share';

  @override
  String get videoActionReportLabel => 'Report';

  @override
  String get videoActionReport => 'Report video';

  @override
  String get videoActionSave => 'Save video';

  @override
  String get videoActionEdit => 'Edit video';

  @override
  String get videoActionAboutLabel => 'About';

  @override
  String get videoActionEnableAutoAdvance => 'Enable auto advance';

  @override
  String get videoActionDisableAutoAdvance => 'Disable auto advance';

  @override
  String get videoActionRemoveRepost => 'Remove repost';

  @override
  String get videoActionRepost => 'Repost video';

  @override
  String get videoActionViewComments => 'View comments';

  @override
  String get videoActionMoreOptions => 'More options';

  @override
  String get videoEngagementLikersTitle => 'Liked by';

  @override
  String get videoEngagementRepostersTitle => 'Reposted by';

  @override
  String get videoEngagementLikersEmpty => 'No likes yet';

  @override
  String get videoEngagementRepostersEmpty => 'No reposts yet';

  @override
  String get videoEngagementLoadFailed => 'Couldn\'t load that list';

  @override
  String get videoEngagementListIncomplete => 'Couldn\'t load everyone.';

  @override
  String get videoOverlayOpenMetadataFromTitle => 'Open video details';

  @override
  String get videoOverlayOpenMetadataFromDescription => 'Open video details';

  @override
  String get videoOverlayCommentBarHint => 'Add comment...';

  @override
  String get videoOverlayCommentBarSemanticLabel => 'Add a comment';

  @override
  String get videoOverlayCommentBarSendLabel => 'Send comment';

  @override
  String get videoOverlayCommentPostedSnackbar => 'Comment posted';

  @override
  String get videoOverlayCommentPostFailedSnackbar => 'Couldn\'t post comment';

  @override
  String videoFeedLoopCountLine(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'loops',
      one: 'loop',
    );
    return '$compactCount $_temp0';
  }

  @override
  String get metadataBadgeNotDivine => 'Not Divine';

  @override
  String get metadataBadgeHumanMade => 'Human-Made';

  @override
  String get metadataSoundsLabel => 'Sounds';

  @override
  String get metadataLinksLabel => 'Links';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'Link sticker, opens $url';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'Playlist sticker, opens $title';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'Challenge sticker, opens $title';
  }

  @override
  String get videoStickerMentionSemanticLabel =>
      'Mention sticker, opens the profile';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'Hashtag sticker, opens #$hashtag';
  }

  @override
  String get videoStickerSoundSemanticLabel => 'Sound sticker, opens the sound';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return 'Location sticker, opens $place in a map';
  }

  @override
  String get videoStickerCountdownSemanticLabel =>
      'Countdown sticker, sets a reminder';

  @override
  String get videoStickerReplySemanticLabel =>
      'Reply sticker, opens what this video replies to';

  @override
  String get videoStickerCrewSemanticLabel =>
      'Crew sticker, shows who\'s in this video';

  @override
  String get videoStickerCrewSheetTitle => 'In this video';

  @override
  String get videoStickerCrewSheetEmpty => 'No one to show here.';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '$count day',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet =>
      'Reminder set. We\'ll ping you when it\'s time.';

  @override
  String get videoStickerCountdownReminderRemoved => 'Reminder removed.';

  @override
  String get videoStickerCountdownOver => 'This countdown is over.';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'Turn on notifications for Divine to get the reminder.';

  @override
  String get videoStickerCountdownReminderBody =>
      'It\'s time! The countdown you saved just ended.';

  @override
  String get videoStickerRsvpButton => 'I\'m in';

  @override
  String get videoStickerRsvpGoingButton => 'You\'re in';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count going',
      one: '1 going',
      zero: 'Be the first',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count going';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return 'I\'m in: $title';
  }

  @override
  String get videoStickerRsvpSignIn => 'Sign in to say you\'re in.';

  @override
  String get videoStickerRsvpUnavailable =>
      'Joining events isn\'t available for your account.';

  @override
  String get videoStickerRsvpFailed => 'That didn\'t go through. Try again.';

  @override
  String get videoStickerRsvpJoined =>
      'You\'re in! We\'ll remind you when it starts.';

  @override
  String get videoStickerRsvpReminderBody =>
      'It\'s starting now. You said you\'re in.';

  @override
  String get videoStickerQuizRightAnswer => 'Right answer';

  @override
  String get videoStickerQuizWrongAnswer => 'Wrong answer';

  @override
  String get videoStickerPollSignInToVote => 'Sign in to vote.';

  @override
  String get videoStickerPollNotReady =>
      'Still connecting. Try again in a moment.';

  @override
  String get videoStickerPollVoteFailed =>
      'Your vote didn\'t go through. Try again.';

  @override
  String get videoStickerPollVotesArePublic =>
      'Votes are public. Anyone can see what you picked.';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count votes',
      one: '1 vote',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => 'Tap to answer';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return 'Answer: $question';
  }

  @override
  String get videoStickerAddYoursButton => 'Add yours';

  @override
  String get videoStickerAddYoursWatchSeries => 'Watch the series';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'Watch the series: $prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return 'Ep $episode of $total';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return 'Series $seriesName, episode $episode of $total';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return 'Ep $episode';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return 'Episode $episode';
  }

  @override
  String get seriesStripLabel => 'Episodes';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return 'Episode $episode, watched';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return 'Episode $episode, playing';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return 'Episode $episode, not watched yet';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return 'Episode $episode, new';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return 'Episode $episode, not available';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted episodes',
      one: '$formatted episode',
    );
    return '$_temp0';
  }

  @override
  String seriesSheetSummary(String episodes, String author) {
    return '$episodes · $author';
  }

  @override
  String seriesSheetEpisodeMeta(String date, String loops) {
    return '$date · $loops';
  }

  @override
  String get seriesSheetSeriesPage => 'Series page';

  @override
  String get seriesSheetPlaying => 'Playing';

  @override
  String get seriesSheetNew => 'New';

  @override
  String get seriesStripShowAllEpisodes => 'Show all episodes';

  @override
  String seriesStartNudgeMessage(String episode) {
    return 'Jumping in at Ep $episode?';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return 'Start from Ep $first';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return 'Get notified when episode $episode drops';
  }

  @override
  String get seriesNotifyBellSubscribed =>
      'We\'ll let you know when new episodes drop.';

  @override
  String get seriesShelfTitle => 'Series';

  @override
  String get seriesShelfSeeAll => 'See all';

  @override
  String seriesShelfProgress(String episode, String total) {
    return 'Up to Ep $episode of $total';
  }

  @override
  String get seriesShelfEmpty => 'No series yet';

  @override
  String get exploreTabSeries => 'Series';

  @override
  String get seriesDiscoveryEmptyTitle => 'No series yet';

  @override
  String get seriesDiscoveryEmptyBody =>
      'When creators start posting episodes, their series show up here.';

  @override
  String get seriesDiscoveryErrorTitle => 'Couldn\'t load series';

  @override
  String get seriesDiscoveryErrorBody => 'Check your connection and try again.';

  @override
  String get seriesDiscoveryRetry => 'Try again';

  @override
  String get seriesDiscoveryLoadingLabel => 'Loading series';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return 'Episode $episode, up next';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status: $title';
  }

  @override
  String get videoSeriesNotCreated =>
      'Couldn\'t create your series. Check your connection and try again.';

  @override
  String get videoSeriesPartTooShort =>
      'Make each episode at least half a second long before posting.';

  @override
  String get videoSeriesScheduled =>
      'A 60s series goes out right away, so it can\'t have a post time. Set the post time to Now.';

  @override
  String get videoMetadataSeriesLabel => 'Series';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'Choose a series';

  @override
  String get videoMetadataSeriesNone => 'None';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · posts as Ep $episode';
  }

  @override
  String get videoMetadataSeriesUnnamed => 'Untitled series';

  @override
  String get videoSeriesPickerTitle => 'Add to series';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes',
      one: '$count episode',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'this video becomes Ep $episode';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return 'would be Ep $episode';
  }

  @override
  String get videoSeriesPickerNoSeries => 'No series';

  @override
  String get seriesAddEpisodesAction => 'Add episodes';

  @override
  String get seriesAddEpisodesHint =>
      'Tap videos in the order you want them to play.';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count episodes',
      one: 'Add 1 episode',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count episodes',
      one: 'Added 1 episode',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Couldn\'t add $count videos. Try again.',
      one: 'Couldn\'t add 1 video. Try again.',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => 'No other videos to add';

  @override
  String get seriesCreateNext => 'Next';

  @override
  String get seriesCreateSkip => 'Skip';

  @override
  String get seriesCreateEmptyTitle => 'Add episodes later?';

  @override
  String get seriesCreateEmptyBody =>
      'Empty series stay off Explore and your public profile. Anyone with the link can open them.';

  @override
  String get seriesManageEpisodesTitle => 'Manage episodes';

  @override
  String get seriesManageEpisodesEmpty => 'No episodes left';

  @override
  String get seriesManageEpisodesSuccess => 'Episodes updated';

  @override
  String get seriesManageEpisodesFailure =>
      'Couldn\'t save your changes. Try again.';

  @override
  String seriesEpisodePosted(String date) {
    return 'Posted $date';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return 'Remove episode $episode';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return 'Remove episode $episode?';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody =>
      'It leaves the series when you save. This doesn\'t delete the video.';

  @override
  String get seriesRemoveEpisodeConfirmButton => 'Remove';

  @override
  String get seriesMoveEpisodesTitle => 'Move to this series?';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos are episodes of another series. They\'ll leave it.',
      one: '1 video is an episode of another series. It\'ll leave that one.',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => 'Move';

  @override
  String get videoSeriesNewSeries => 'New series';

  @override
  String get videoSeriesNameLabel => 'Series name';

  @override
  String get videoSeriesEpisodeTagsLabel => 'Episode tags';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      'New episodes start with these tags. You can still change them on each post.';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count joined',
      one: '1 joined',
      zero: 'Be the first',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count joined';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel => 'See who joined';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'Add yours: $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count replies',
      one: '1 reply',
      zero: 'No replies yet',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '$count replies';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Watch $count video replies',
      one: 'Watch 1 video reply',
      zero: 'Video replies, none yet',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return 'Watch $count video replies';
  }

  @override
  String get videoStickerQuestionSignIn => 'Sign in to answer.';

  @override
  String get videoStickerQuestionUnavailable =>
      'Answering questions isn\'t available for your account.';

  @override
  String get videoStickerQuestionAnswerTitle => 'Answer';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'Your answer';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return 'Only $name sees your answer. They might share it in a video, without your name.';
  }

  @override
  String get videoStickerQuestionAnswerSend => 'Send';

  @override
  String get videoStickerQuestionAnswerSent => 'Answer sent.';

  @override
  String get videoStickerQuestionAnswerTooLong =>
      'That answer is too long to send.';

  @override
  String get videoStickerQuestionAnswerFailed =>
      'Your answer didn\'t go through. Try again.';

  @override
  String get videoStickerAddYoursSignIn => 'Sign in to add yours.';

  @override
  String get videoStickerRepliesManageTitle => 'Video replies';

  @override
  String get videoStickerRepliesEmpty => 'No video replies yet.';

  @override
  String get videoStickerRepliesLoadFailed => 'Couldn\'t load the replies.';

  @override
  String get videoStickerRepliesRetry => 'Try again';

  @override
  String get videoStickerRepliesPin => 'Pin';

  @override
  String get videoStickerRepliesUnpin => 'Unpin';

  @override
  String get videoStickerRepliesHide => 'Hide';

  @override
  String get videoStickerRepliesShow => 'Show';

  @override
  String get videoStickerRepliesPinned => 'Pinned';

  @override
  String get videoStickerRepliesHidden => 'Hidden';

  @override
  String get videoStickerRepliesSaveFailed => 'Couldn\'t save that. Try again.';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return 'Watch the reply by $name';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'This link opens outside Divine. Check the address before you go.';

  @override
  String get metadataOriginalSound => 'Original sound';

  @override
  String get metadataVerificationLabel => 'Verification';

  @override
  String get metadataDeviceAttestation => 'Device attestation';

  @override
  String get metadataPgpSignature => 'PGP signature';

  @override
  String get metadataC2paCredentials => 'C2PA Content Credentials';

  @override
  String get metadataProofManifest => 'Proof manifest';

  @override
  String get metadataVerificationInfoTooltip => 'What do these checks mean?';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle => 'What these checks mean';

  @override
  String get metadataVerificationInfoIntro =>
      'We mark each part of the proof that passes its check.';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'A valid device attestation can show that the real Divine app handled this file. It doesn\'t show how the footage was filmed.';

  @override
  String get metadataVerificationInfoPgpSignature =>
      'A valid PGP signature helps establish that the finished video hasn\'t changed since it was signed.';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      'An industry-standard record of where the video came from, carried inside the file — so apps other than Divine can check it too.';

  @override
  String get metadataVerificationInfoProofManifest =>
      'The ProofMode record published with the video: the file\'s fingerprint and the proofs that go with it.';

  @override
  String get metadataVerificationInfoFootnote =>
      'A missing check mark means we couldn’t confirm that part. It doesn’t mean the video is fake.';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return 'Learn more at $url';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check: passed';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check: not confirmed';
  }

  @override
  String get metadataCreatorLabel => 'Creator';

  @override
  String get metadataCollaboratorsLabel => 'Collaborators';

  @override
  String get metadataInspiredByLabel => 'Inspired by';

  @override
  String get metadataRepostedByLabel => 'Reposted by';

  @override
  String get metadataInListsLabel => 'In lists';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count more',
      one: '+$count more',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'View all';

  @override
  String get videoListsTitle => 'Lists with this video';

  @override
  String get videoListsEmpty => 'No public lists found';

  @override
  String get videoListsIncomplete => 'Showing the most recently updated lists.';

  @override
  String metadataMoreReposters(int count) {
    return '+$count more';
  }

  @override
  String metadataLoopsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Loops',
      one: 'Loop',
    );
    return '$_temp0';
  }

  @override
  String get metadataLikesLabel => 'Likes';

  @override
  String get metadataCommentsLabel => 'Comments';

  @override
  String get metadataRepostsLabel => 'Reposts';

  @override
  String get metadataVineStatsLabel => 'On Vine';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops loops · $likes likes · $comments comments · $reposts reposts';
  }

  @override
  String get metadataDivineStatsLabel => 'On Divine';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views views · $likes likes · $comments comments · $reposts reposts';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes likes · $comments comments · $reposts reposts';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return 'Posted on $date';
  }

  @override
  String get devOptionsTitle => 'Developer Options';

  @override
  String get devOptionsDisableDeveloperMode => 'Disable Developer Mode';

  @override
  String get devOptionsDisableDeveloperModeSubtitle =>
      'Hide developer options from settings';

  @override
  String get devOptionsDisableDeveloperModeToast => 'Developer mode disabled';

  @override
  String get devOptionsShorebirdTitle => 'Shorebird Patches';

  @override
  String get devOptionsShorebirdPatchLabel => 'Running patch';

  @override
  String get devOptionsShorebirdNoPatch => 'No patch installed';

  @override
  String get devOptionsShorebirdUnavailable => 'Not available in this build';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'Patches only run in a build made by shorebird release.';

  @override
  String get devOptionsShorebirdLoading => 'Reading patch state…';

  @override
  String get devOptionsShorebirdNotChecked => 'Staging track not checked yet.';

  @override
  String get devOptionsShorebirdCheck => 'Check staging track';

  @override
  String get devOptionsShorebirdApply => 'Apply staged patch';

  @override
  String get devOptionsShorebirdUseStable => 'Return to stable updates';

  @override
  String get devOptionsShorebirdChecking => 'Checking the staging track…';

  @override
  String get devOptionsShorebirdUpdateAvailable =>
      'A staged patch is ready to apply.';

  @override
  String get devOptionsShorebirdUpToDate => 'No staged patch for this release.';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'Downloaded. Restart the app to load it.';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'A rollback is ready. Restart to return to the base release.';

  @override
  String get devOptionsShorebirdApplying => 'Downloading and installing…';

  @override
  String get devOptionsShorebirdApplied =>
      'Installed. Restart the app to load it.';

  @override
  String get devOptionsShorebirdUnchanged =>
      'Nothing was installed. Check the staging track and try again.';

  @override
  String get devOptionsShorebirdSelectingStableTrack =>
      'Selecting stable track…';

  @override
  String get devOptionsShorebirdStableRestored =>
      'Stable track selected. Restart to check for a stable patch.';

  @override
  String get devOptionsShorebirdFailure =>
      'That didn\'t work. Check the logs for details.';

  @override
  String get devOptionsPageLoadTimes => 'Page Load Times';

  @override
  String get devOptionsNoPageLoads =>
      'No page loads recorded yet.\nNavigate around the app to see timing data.';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return 'Visible: ${visibleMs}ms  |  Data: ${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => 'Slowest Screens';

  @override
  String get devOptionsVideoPlaybackFormat => 'Video Playback Format';

  @override
  String get devOptionsSwitchEnvironmentTitle => 'Switch Environment?';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return 'Switch to $envName?\n\nThis will clear cached video data and reconnect to the new relay.';
  }

  @override
  String get devOptionsCancel => 'Cancel';

  @override
  String get devOptionsSwitch => 'Switch';

  @override
  String devOptionsSwitchedTo(String envName) {
    return 'Switched to $envName';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return 'Switched to $formatName — cache cleared';
  }

  @override
  String get featureFlagTitle => 'Feature Flags';

  @override
  String get featureFlagResetAllTooltip => 'Reset all flags to defaults';

  @override
  String get featureFlagError => 'Error';

  @override
  String get relaySettingsTitle => 'Relays';

  @override
  String get relaySettingsInfoTitle =>
      'Divine is an open system - you control your connections';

  @override
  String get relaySettingsInfoDescription =>
      'These relays distribute your content across the decentralized Nostr network. You can add or remove relays as you wish.';

  @override
  String get relaySettingsLearnMoreNostr => 'Learn more about Nostr →';

  @override
  String get relaySettingsFindPublicRelays =>
      'Find public relays at nostr.co.uk →';

  @override
  String get relaySettingsAppNotFunctional => 'App Not Functional';

  @override
  String get relaySettingsRequiresRelay =>
      'Divine requires at least one relay to load videos, post content, and sync data.';

  @override
  String get relaySettingsRestoreDefaultRelay => 'Restore Default Relay';

  @override
  String get relaySettingsAddCustomRelay => 'Add Custom Relay';

  @override
  String get relaySettingsAddRelay => 'Add Relay';

  @override
  String get relaySettingsRetry => 'Retry';

  @override
  String get relaySettingsNoStats => 'No statistics available yet';

  @override
  String get relaySettingsConnection => 'Connection';

  @override
  String get relaySettingsConnected => 'Connected';

  @override
  String get relaySettingsDisconnected => 'Disconnected';

  @override
  String get relaySettingsSessionDuration => 'Session Duration';

  @override
  String get relaySettingsLastConnected => 'Last Connected';

  @override
  String get relaySettingsDisconnectedLabel => 'Disconnected';

  @override
  String get relaySettingsReason => 'Reason';

  @override
  String get relaySettingsActiveSubscriptions => 'Active Subscriptions';

  @override
  String get relaySettingsTotalSubscriptions => 'Total Subscriptions';

  @override
  String get relaySettingsEventsReceived => 'Events Received';

  @override
  String get relaySettingsEventsSent => 'Events Sent';

  @override
  String get relaySettingsRequestsThisSession => 'Requests This Session';

  @override
  String get relaySettingsFailedRequests => 'Failed Requests';

  @override
  String get relaySettingsLoadingRelayInfo => 'Loading relay info...';

  @override
  String get relaySettingsAboutRelay => 'About Relay';

  @override
  String get relaySettingsSupportedNips => 'Supported NIPs';

  @override
  String get relaySettingsSoftware => 'Software';

  @override
  String get relaySettingsViewWebsite => 'View Website';

  @override
  String get relaySettingsRemoveRelayTitle => 'Remove Relay?';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return 'Are you sure you want to remove this relay?\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle => 'Remove Divine Relay?';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'Removing Divine\'s relay will degrade the app experience. Videos, posting, and sync may be less reliable. This should only be done by experienced Nostr users.\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'Remove relay';

  @override
  String get relaySettingsCancel => 'Cancel';

  @override
  String get relaySettingsRemove => 'Remove';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'Removed relay: $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay => 'Failed to remove relay';

  @override
  String get relaySettingsForcingReconnection =>
      'Forcing relay reconnection...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Connected to $count relays!',
      one: 'Connected to $count relay!',
    );
    return '$_temp0';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      'Failed to connect to relays. Please check your network connection.';

  @override
  String get relaySettingsStillConnecting =>
      'Still connecting to relays. Give it a moment.';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'Saved on this device. We\'ll sync it to your account when publishing works again.';

  @override
  String get relaySettingsAddRelayTitle => 'Add Relay';

  @override
  String get relaySettingsAddRelayPrompt =>
      'Enter the WebSocket URL of the relay you want to add:';

  @override
  String get relaySettingsBrowsePublicRelays =>
      'Browse public relays at nostr.co.uk';

  @override
  String get relaySettingsAdd => 'Add';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'Added relay: $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'Failed to add relay. Please check the URL and try again.';

  @override
  String get relaySettingsInvalidUrl =>
      'Relay URL must start with wss:// or ws://';

  @override
  String get relaySettingsInsecureUrl =>
      'Relay URL must use wss:// (ws:// is allowed only for localhost)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return 'Restored default relay: $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      'Failed to restore default relay. Please check your network connection.';

  @override
  String get relaySettingsCouldNotOpenBrowser => 'Could not open browser';

  @override
  String get relaySettingsFailedToOpenLink => 'Failed to open link';

  @override
  String get relaySettingsExternalRelay => 'External relay';

  @override
  String get relaySettingsNotConnected => 'Not connected';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return 'Disconnected $duration ago';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count subs',
      one: '$count sub',
    );
    return '$_temp0';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      countValue,
      locale: localeName,
      other: '$count events',
      one: '$count event',
    );
    return '$_temp0';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return '$duration ago';
  }

  @override
  String get nostrSettingsIntro =>
      'Divine uses the Nostr protocol for decentralized publishing. Your content lives on relays you choose, and your keys are your identity.';

  @override
  String get nostrSettingsSectionNetwork => 'Network';

  @override
  String get nostrSettingsSectionAccount => 'Account';

  @override
  String get nostrSettingsSectionDangerZone => 'Danger Zone';

  @override
  String get nostrSettingsRelays => 'Relays';

  @override
  String get nostrSettingsRelaysSubtitle => 'Manage Nostr relay connections';

  @override
  String get nostrSettingsRelayDiagnostics => 'Relay Diagnostics';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle =>
      'Debug relay connectivity and network issues';

  @override
  String get nostrSettingsMediaServers => 'Media Servers';

  @override
  String get nostrSettingsMediaServersSubtitle =>
      'Configure Blossom upload servers';

  @override
  String get settingsDeveloperOptions => 'Developer Options';

  @override
  String get settingsDeveloperOptionsSubtitle =>
      'Environment switcher and debug settings';

  @override
  String get nostrSettingsKeyManagement => 'Key Management';

  @override
  String get nostrSettingsKeyManagementSubtitle =>
      'Export, backup, and restore your Nostr keys';

  @override
  String get nostrSettingsClientAttribution => 'Client Attribution';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      'Include a Divine client tag on events you publish so other Nostr apps can attribute them correctly. Without it, reports you send carry less weight when our moderators review them. Lists you save without it don\'t show up in Explore.';

  @override
  String get nostrSettingsMoveAccount => 'Move your account';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'Download your archive and move your posts and videos to another relay or media server.';

  @override
  String get nostrSettingsRemoveKeys => 'Remove this account from this device';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'Remove this account\'s local login from this device. Your local drafts and clips stay saved for this account.';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'Could not remove this account from this device. Please try again.';

  @override
  String get nostrSettingsDeleteAccount => 'Delete Account and Data';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'Sends deletion requests for your content and signs you out on this device. Relays, clients, search indexes, and other signed-in devices may keep copies.';

  @override
  String get relayDiagnosticTitle => 'Relay Diagnostics';

  @override
  String get relayDiagnosticRefreshTooltip => 'Refresh diagnostics';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return 'Last refresh: $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'Relay Status';

  @override
  String get relayDiagnosticInitialized => 'Initialized';

  @override
  String get relayDiagnosticReady => 'Ready';

  @override
  String get relayDiagnosticNotInitialized => 'Not initialized';

  @override
  String get relayDiagnosticDatabaseEvents => 'Database Events';

  @override
  String get relayDiagnosticActiveSubscriptions => 'Active Subscriptions';

  @override
  String get relayDiagnosticExternalRelays => 'External Relays';

  @override
  String get relayDiagnosticConfigured => 'Configured';

  @override
  String relayDiagnosticRelayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count relays',
      one: '$count relay',
    );
    return '$_temp0';
  }

  @override
  String get relayDiagnosticConnectedLabel => 'Connected';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => 'Video Events';

  @override
  String get relayDiagnosticHomeFeed => 'Home Feed';

  @override
  String relayDiagnosticVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos',
      one: '$count video',
    );
    return '$_temp0';
  }

  @override
  String get relayDiagnosticDiscovery => 'Discovery';

  @override
  String get relayDiagnosticLoading => 'Loading';

  @override
  String get relayDiagnosticYes => 'Yes';

  @override
  String get relayDiagnosticNo => 'No';

  @override
  String get relayDiagnosticTestDirectQuery => 'Test Direct Query';

  @override
  String get relayDiagnosticNetworkConnectivity => 'Network Connectivity';

  @override
  String get relayDiagnosticRunNetworkTest => 'Run Network Test';

  @override
  String get relayDiagnosticBlossomServer => 'Blossom Server';

  @override
  String get relayDiagnosticTestAllEndpoints => 'Test All Endpoints';

  @override
  String get relayDiagnosticStatus => 'Status';

  @override
  String get relayDiagnosticUrl => 'URL';

  @override
  String get relayDiagnosticError => 'Error';

  @override
  String get relayDiagnosticFunnelCakeApi => 'FunnelCake API';

  @override
  String get relayDiagnosticBaseUrl => 'Base URL';

  @override
  String get relayDiagnosticSummary => 'Summary';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount OK (avg ${avgMs}ms)';
  }

  @override
  String get relayDiagnosticRetestAll => 'Retest All';

  @override
  String get relayDiagnosticRetrying => 'Retrying...';

  @override
  String get relayDiagnosticRetryConnection => 'Retry Connection';

  @override
  String get relayDiagnosticTroubleshooting => 'Troubleshooting';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• Green status = Connected and working\n• Red status = Connection failed\n• If network test fails, check internet connection\n• If relays are configured but not connected, tap \"Retry Connection\"\n• Screenshot this screen for debugging';

  @override
  String get relayDiagnosticAllEndpointsHealthy =>
      'All REST endpoints healthy!';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      'Some REST endpoints failed - see details above';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Found $count video events in database',
      one: 'Found $count video event in database',
    );
    return '$_temp0';
  }

  @override
  String get relayDiagnosticQueryFailed => 'Query failed. Please try again.';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Connected to $count relays!',
      one: 'Connected to $count relay!',
    );
    return '$_temp0';
  }

  @override
  String get relayDiagnosticFailedToConnect =>
      'Failed to connect to any relays';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      'Connection retry failed. Please try again.';

  @override
  String get relayDiagnosticConnectedAuthenticated =>
      'Connected & Authenticated';

  @override
  String get relayDiagnosticConnectedOnly => 'Connected';

  @override
  String get relayDiagnosticNotConnected => 'Not connected';

  @override
  String get relayDiagnosticNoRelaysConfigured => 'No relays configured';

  @override
  String get relayDiagnosticFailed => 'Failed';

  @override
  String get notificationSettingsTitle => 'Notifications';

  @override
  String get notificationSettingsResetTooltip => 'Reset to defaults';

  @override
  String get notificationSettingsDelivery => 'Delivery';

  @override
  String get notificationSettingsDeliveryInstant => 'Instant';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      'Every notification, the moment it happens';

  @override
  String get notificationSettingsDeliverySummarized => 'Summarized';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      'Fewer pings: we bundle likes and reposts and stay quiet at night';

  @override
  String get notificationSettingsTypes => 'Notification Types';

  @override
  String get notificationSettingsLikes => 'Likes';

  @override
  String get notificationSettingsLikesSubtitle =>
      'When someone likes your videos';

  @override
  String get notificationSettingsComments => 'Comments';

  @override
  String get notificationSettingsCommentsSubtitle =>
      'When someone comments on your videos';

  @override
  String get notificationSettingsFollows => 'Follows';

  @override
  String get notificationSettingsFollowsSubtitle => 'When someone follows you';

  @override
  String get notificationSettingsMentions => 'Mentions';

  @override
  String get notificationSettingsMentionsSubtitle => 'When you are mentioned';

  @override
  String get notificationSettingsReposts => 'Reposts';

  @override
  String get notificationSettingsRepostsSubtitle =>
      'When someone reposts your videos';

  @override
  String get notificationSettingsNewPosts => 'New vines';

  @override
  String get notificationSettingsNewPostsSubtitle =>
      'When someone you\'re watching posts';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle =>
      'Show new post activity on Lock Screen';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      'Views, likes and comments for your post\'s first hour';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'Live Activities are off for Divine in iPhone Settings';

  @override
  String get notificationSettingsActions => 'Actions';

  @override
  String get notificationSettingsMarkAllAsRead => 'Mark All as Read';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle =>
      'Mark all notifications as read';

  @override
  String get notificationSettingsAllMarkedAsRead =>
      'All notifications marked as read';

  @override
  String get notificationSettingsMarkAllAsReadFailed =>
      'Failed to mark all as read';

  @override
  String get notificationSettingsResetToDefaults =>
      'Settings reset to defaults';

  @override
  String get notificationSettingsAbout => 'About Notifications';

  @override
  String get notificationSettingsAboutDescription =>
      'Notifications are powered by the Nostr protocol. Real-time updates depend on your connection to Nostr relays. Some notifications may have delays.';

  @override
  String get safetySettingsShowDivineHostedOnly =>
      'Only show Divine-hosted videos';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      'Hide videos served from other media hosts';

  @override
  String get safetySettingsModeration => 'Moderation';

  @override
  String get safetySettingsBlockedUsers => 'Blocked users';

  @override
  String get safetySettingsAgeVerification => 'Age verification';

  @override
  String get safetySettingsAgeConfirmation =>
      'I confirm I am 18 years or older';

  @override
  String get safetySettingsAgeRequired => 'Required to view adult content';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'Unlocks the alcohol, tobacco, drugs, profanity and gambling filters. NSFW content settings are managed on divine.video.';

  @override
  String get safetySettingsAgeLockedForMinor => 'Locked for your account';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'Your account hasn\'t been confirmed yet, so this setting is on hold.';

  @override
  String get safetySettingsAgeCheckTryAgain => 'Try again';

  @override
  String get safetySettingsAgeCheckInProgress => 'Checking…';

  @override
  String get safetySettingsAgeCheckFailed =>
      'Couldn\'t check your account right now. Try again in a bit.';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle =>
      'Official moderation service (on by default)';

  @override
  String get safetySettingsPeopleIFollow => 'People I follow';

  @override
  String get safetySettingsPeopleIFollowSubtitle =>
      'Subscribe to labels from people you follow';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler => 'Add Custom Labeler';

  @override
  String get safetySettingsAddCustomLabelerHint => 'Enter npub...';

  @override
  String get safetySettingsAddCustomLabelerListTitle => 'Add custom labeler';

  @override
  String get safetySettingsRemoveLabeler => 'Remove labeler';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle => 'Enter npub address';

  @override
  String get safetySettingsNoBlockedUsers => 'No blocked users';

  @override
  String get safetySettingsUnblock => 'Unblock';

  @override
  String get safetySettingsUserUnblocked => 'User unblocked';

  @override
  String get safetySettingsCancel => 'Cancel';

  @override
  String get safetySettingsAdd => 'Add';

  @override
  String get analyticsTitle => 'Creator Analytics';

  @override
  String get analyticsDiagnosticsTooltip => 'Diagnostics';

  @override
  String get analyticsDiagnosticsSemanticLabel => 'Toggle diagnostics';

  @override
  String get analyticsRetry => 'Retry';

  @override
  String get analyticsUnableToLoad => 'Unable to load analytics.';

  @override
  String get analyticsServerUnavailable =>
      'Creator analytics is having server trouble. Please try again in a moment.';

  @override
  String get analyticsConnectionIssue =>
      'Creator analytics could not connect. Check your connection and try again.';

  @override
  String get analyticsSignInRequired => 'Sign in to view creator analytics.';

  @override
  String get analyticsViewDataUnavailable =>
      'Views are currently unavailable from the relay for these posts. Like/comment/repost metrics are still accurate.';

  @override
  String get analyticsViewDataTitle => 'View Data';

  @override
  String get analyticsOlderVideosMissing =>
      'Only your newest videos are counted here. The older ones didn\'t load.';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return 'Updated $time • Scores use likes, comments, reposts, and views/loops from Funnelcake when available.';
  }

  @override
  String get analyticsVideos => 'Videos';

  @override
  String get analyticsCreatorHighlights => 'Your creator highlights';

  @override
  String analyticsWeekRange(String start, String end) {
    return '$start – $end UTC';
  }

  @override
  String get analyticsWeeklyLoops => 'Loops (including partial plays)';

  @override
  String get analyticsWeeklyReactors => 'People who liked';

  @override
  String get analyticsWeeklyReposters => 'People who reposted';

  @override
  String get analyticsWeeklyCommenters => 'People who commented';

  @override
  String get analyticsWeeklyScope =>
      'Weekly activity can include posts you later removed.';

  @override
  String get analyticsFirstTen => '10 viewers on your earliest public video';

  @override
  String get analyticsHundredLoops => '100 loops last week';

  @override
  String analyticsRemixers(String count) {
    return 'Creators who remixed your latest post · $count';
  }

  @override
  String get analyticsWatchRemix => 'Watch latest remix';

  @override
  String get analyticsWeeklyTip =>
      'Try matching your last frame to your first for a seamless loop.';

  @override
  String get analyticsViews => 'Views';

  @override
  String get analyticsUniqueViewers => 'Unique viewers';

  @override
  String get analyticsInteractions => 'Interactions';

  @override
  String get analyticsEngagement => 'Engagement';

  @override
  String get analyticsFollowers => 'Followers';

  @override
  String get analyticsAvgPerPost => 'Avg/Post';

  @override
  String get analyticsInteractionMix => 'Interaction Mix';

  @override
  String get analyticsLikes => 'Likes';

  @override
  String get analyticsComments => 'Comments';

  @override
  String get analyticsReposts => 'Reposts';

  @override
  String get analyticsPerformanceHighlights => 'Performance Highlights';

  @override
  String get analyticsMostViewed => 'Most viewed';

  @override
  String get analyticsMostDiscussed => 'Most discussed';

  @override
  String get analyticsMostReposted => 'Most reposted';

  @override
  String get analyticsNoVideosYet => 'No videos yet';

  @override
  String get analyticsViewDataUnavailableShort => 'View data unavailable';

  @override
  String analyticsViewsCount(int countValue, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      countValue,
      locale: localeName,
      other: '$count views',
      one: '$count view',
    );
    return '$_temp0';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      countValue,
      locale: localeName,
      other: '$count comments',
      one: '$count comment',
    );
    return '$_temp0';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      countValue,
      locale: localeName,
      other: '$count reposts',
      one: '$count repost',
    );
    return '$_temp0';
  }

  @override
  String get analyticsTopContent => 'Top Content';

  @override
  String get analyticsPublishPrompt => 'Publish a few videos to see rankings.';

  @override
  String get analyticsYourSounds => 'Your Sounds';

  @override
  String get analyticsYourSoundsExplainer =>
      'Videos using each of your sounds, all time. Most used first.';

  @override
  String get analyticsYourSoundsEmpty =>
      'No sounds yet. Upload one or make your audio available for reuse, then watch it travel.';

  @override
  String get analyticsEngagementRateExplainer =>
      'Right-side % = Engagement Rate (interactions divided by views).';

  @override
  String get analyticsEngagementRateNoViews =>
      'Engagement Rate needs view data; values show as N/A until views are available.';

  @override
  String get analyticsEngagementLabel => 'Engagement';

  @override
  String get analyticsViewsUnavailable => 'views unavailable';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      countValue,
      locale: localeName,
      other: '$count interactions',
      one: '$count interaction',
    );
    return '$_temp0';
  }

  @override
  String get analyticsPostAnalytics => 'Post Analytics';

  @override
  String get analyticsOpenPost => 'Open Post';

  @override
  String get analyticsStatsOnTheirWay => 'Stats are on their way';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'No views yet · live for $minutes min',
      one: 'No views yet · live for $minutes min',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats => 'We can\'t find stats for this post';

  @override
  String get analyticsViewPost => 'View post';

  @override
  String get analyticsStopLiveActivity => 'Stop Lock Screen activity';

  @override
  String get analyticsRecentDailyInteractions => 'Recent Daily Interactions';

  @override
  String get analyticsNoActivityYet => 'No activity in this range yet.';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'Interactions = likes + comments + reposts by post date.';

  @override
  String get analyticsDailyBarExplainer =>
      'Bar length is relative to your highest day in this window.';

  @override
  String get analyticsAudienceSnapshot => 'Audience Snapshot';

  @override
  String analyticsFollowersCount(String count) {
    return 'Followers: $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return 'Following: $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'Audience source/geo/time breakdowns will populate as Funnelcake adds audience analytics endpoints.';

  @override
  String get analyticsSocialCountsInfoLabel => 'About your follower count';

  @override
  String get analyticsSocialCountsInfoTitle => 'About your follower count';

  @override
  String get analyticsFollowerCountsBody =>
      'Your follower count shows the people who follow you on Divine.';

  @override
  String get analyticsSocialCountsLearnMore => 'Learn more';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return 'Learn more at $url';
  }

  @override
  String get analyticsRetention => 'Retention';

  @override
  String get analyticsRetentionWithViews =>
      'Retention curve and watch-time breakdown will appear once per-second/per-bucket retention arrives from Funnelcake.';

  @override
  String get analyticsRetentionWithoutViews =>
      'Retention data unavailable until view+watch-time analytics are returned by Funnelcake.';

  @override
  String get analyticsDiagnostics => 'Diagnostics';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return 'Total videos: $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return 'With views: $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return 'Missing views: $count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return 'Hydrated (bulk): $count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return 'Hydrated (/views): $count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return 'Sources: $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return 'Failed sources: $sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => 'Use fixture data';

  @override
  String get analyticsNa => 'N/A';

  @override
  String get authCreateNewAccount => 'Create a new Divine account';

  @override
  String get authCreateNewAccountShort => 'Create new account';

  @override
  String get authSignInDifferentAccount => 'Sign in with an existing account';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'This key is already linked to a Divine account. Sign in with your email to recover it.';

  @override
  String get authUseAnotherAccount => 'Use another account';

  @override
  String authContinueAs(String displayName) {
    return 'Continue as $displayName';
  }

  @override
  String get authRecoveryDraftsOwner =>
      'Your drafts and clips are saved for this account';

  @override
  String get authRecoveryOtherAccountWarning =>
      'Signing in here will hide those drafts and clips';

  @override
  String get authWatchClassicsAsGuest => 'Watch Classics as a guest';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => 'Terms of Service';

  @override
  String get authPrivacyPolicy => 'Privacy Policy';

  @override
  String get authTermsAnd => ', and ';

  @override
  String get authSafetyStandards => 'Safety Standards';

  @override
  String get authAmberNotInstalled => 'Amber app is not installed';

  @override
  String get authAmberConnectionFailed => 'Failed to connect with Amber';

  @override
  String get authPasswordResetSent =>
      'If an account exists with that email, a password reset link has been sent.';

  @override
  String get authSignInTitle => 'Sign in';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authPasswordLabel => 'Password';

  @override
  String get authConfirmPasswordLabel => 'Confirm password';

  @override
  String get authEmailRequired => 'Email is required';

  @override
  String get authEmailInvalid => 'Please enter a valid email';

  @override
  String get authPasswordRequired => 'Password is required';

  @override
  String get authConfirmPasswordRequired => 'Please confirm your password';

  @override
  String get authPasswordsDoNotMatch => 'Passwords don\'t match';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authImportNostrKey => 'Import Nostr key';

  @override
  String get authConnectSignerApp => 'Connect with a signer app';

  @override
  String get authSignInWithAmber => 'Sign in with Amber';

  @override
  String get authSignInWithBrowserExtension => 'Sign in with browser extension';

  @override
  String get authNip07ConnectionFailed =>
      'Couldn\'t connect to your browser extension.';

  @override
  String get authNip07ExtensionNotFound =>
      'No browser extension found. Install Alby, nos2x, or another NIP-07 compatible extension.';

  @override
  String get authSignInOptionsTitle => 'Sign-in options';

  @override
  String get authInfoEmailPasswordTitle => 'Email & Password';

  @override
  String get authInfoEmailPasswordDescription =>
      'Sign in with your Divine account. If you registered with an email and password, use them here.';

  @override
  String get authInfoImportNostrKeyDescription =>
      'Already have a Nostr identity? Import your nsec private key from another client.';

  @override
  String get authInfoSignerAppTitle => 'Signer App';

  @override
  String get authInfoSignerAppDescription =>
      'Connect using a NIP-46 compatible remote signer like nsecBunker for enhanced key security.';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      'Use the Amber signer app on Android to manage your Nostr keys securely.';

  @override
  String get authInfoBrowserExtensionTitle => 'Browser Extension';

  @override
  String get authInfoBrowserExtensionDescription =>
      'Sign in with a NIP-07 browser extension like Alby or nos2x. Your keys stay in the extension — Divine never sees them.';

  @override
  String get authSignInErrorInvalidCredentials =>
      'Wrong email or password. Give it another try.';

  @override
  String get authSignInErrorEmailNotVerified =>
      'Verify your email before signing in — check your inbox for the link.';

  @override
  String get authSignInErrorInvalidEmail =>
      'That doesn\'t look like a valid email address.';

  @override
  String get authSignInErrorNetwork =>
      'Can\'t reach the server. Check your connection and try again.';

  @override
  String get authSignInErrorGeneric =>
      'Something went wrong. Please try again.';

  @override
  String get authContinueWithApple => 'Continue with Apple';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple => 'Continue with Google or Apple';

  @override
  String get authContinueWithGoogle => 'Continue with Google';

  @override
  String get authContinueWithNostr => 'Continue with Nostr';

  @override
  String get authSocialSignInUnavailable =>
      'This sign-in option isn\'t available on this device.';

  @override
  String get authSocialMailboxCodeTitle => 'Check your email';

  @override
  String get authSocialMailboxCodeBody =>
      'We just emailed you a code to confirm this address is yours. Enter it to finish signing in. It works for 5 minutes.';

  @override
  String get authSocialMailboxCodeLabel => 'Code';

  @override
  String get authSocialMailboxCodeSubmit => 'Continue';

  @override
  String get authSocialMailboxCodeInvalid =>
      'That code didn\'t work or has expired. Check it, or go back and start over.';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'This email already has a Divine account. Sign in with your email and password.';

  @override
  String get authSocialSignInEmailMissing =>
      'We need your email to set up your account. Share it when you sign in, or use email and password.';

  @override
  String get authSocialSignInEmailNotVerified =>
      'That email isn\'t verified yet. Verify it with Google or Apple first, then try again.';

  @override
  String get authSignInOptionsHintPrefix =>
      'Not sure how you got in last time? ';

  @override
  String get authSignInOptionsHintCta => 'See every sign-in option';

  @override
  String get authCreateAccountTitle => 'Create account';

  @override
  String get authCreateAccountMarketingOptIn =>
      'Get Divine app updates and news';

  @override
  String get authSocialMarketingConsentTitle => 'Stay in the loop?';

  @override
  String get authSocialMarketingConsentBody =>
      'Get Divine Weekly highlights and app updates by email. No spam, unsubscribe anytime.';

  @override
  String get authSocialMarketingConsentOptIn => 'Yes, email me updates';

  @override
  String get authSocialMarketingConsentDecline => 'No thanks';

  @override
  String get authContinueWithEmail => 'Continue with email';

  @override
  String get authSkipConfirmTitle => 'No account backup';

  @override
  String get authSkipConfirmRecommendEmail =>
      'If you lose this device or clear your app or browser data, you could lose access to your account for good.';

  @override
  String get authRecoveryReminder =>
      'You can add an email and password in Settings while you still have access to this device.';

  @override
  String get authAddEmailPassword => 'Add email & password';

  @override
  String get authUseThisDeviceOnly => 'Use this device only';

  @override
  String get authCompleteRegistration => 'Complete your registration';

  @override
  String get authVerifying => 'Verifying...';

  @override
  String get authVerificationLinkSent => 'We sent a verification link to:';

  @override
  String get authClickVerificationLink =>
      'Please click the link in your email to\ncomplete your registration.';

  @override
  String get authPleaseWaitVerifying =>
      'Please wait while we verify your email...';

  @override
  String get authWaitingForVerification => 'Waiting for verification';

  @override
  String get authOpenEmailApp => 'Open email app';

  @override
  String get authVerificationPinPrompt =>
      'Or enter the 6-digit code from your email';

  @override
  String get authVerificationPinFieldLabel => '6-digit code';

  @override
  String get authVerificationPinSubmit => 'Verify code';

  @override
  String get authVerificationResendPrompt => 'Didn\'t get it?';

  @override
  String get authVerificationResend => 'Resend';

  @override
  String authVerificationResendCooldown(String time) {
    return 'Resend in $time';
  }

  @override
  String get authVerificationResendFailed =>
      'We couldn\'t resend the email. Try again.';

  @override
  String get authVerificationResendExpired =>
      'That signup expired. Start again to get a fresh code.';

  @override
  String get authVerificationResendUnavailable =>
      'Resending isn\'t available right now. Use the 6-digit code from the email we already sent you.';

  @override
  String get authVerificationPollingStopped =>
      'We stopped checking for you. Enter the 6-digit code from your email to finish signing in.';

  @override
  String get authWelcomeToDivine => 'Welcome to Divine!';

  @override
  String get authEmailVerified => 'Your email has been verified.';

  @override
  String get authSigningYouIn => 'Signing you in';

  @override
  String get authErrorTitle => 'Uh oh.';

  @override
  String get authVerificationFailed =>
      'We failed to verify your email.\nPlease try again.';

  @override
  String get authStartOver => 'Start over';

  @override
  String get authEmailVerifiedLogin =>
      'Email verified! Please log in to continue.';

  @override
  String get authVerificationLinkExpired =>
      'This verification link is no longer valid.';

  @override
  String get authVerificationConnectionError =>
      'Unable to verify email. Please check your connection and try again.';

  @override
  String get authTryAgain => 'Try again';

  @override
  String get authContactSupport => 'Contact support';

  @override
  String authCouldNotOpenEmail(String email) {
    return 'Could not open $email';
  }

  @override
  String get authGeneratingConnection => 'Generating connection...';

  @override
  String get authConnectedAuthenticating => 'Connected! Authenticating...';

  @override
  String get authConnectionTimedOut => 'Connection timed out';

  @override
  String get authApproveConnection =>
      'Make sure you approved the connection in your signer app.';

  @override
  String get authConnectionCancelled => 'Connection cancelled';

  @override
  String get authConnectionCancelledMessage => 'The connection was cancelled.';

  @override
  String get authConnectionFailed => 'Connection failed';

  @override
  String get authUnknownError => 'An unknown error occurred.';

  @override
  String get authNostrConnectStartFailed =>
      'Couldn\'t reach the signer. Check your connection and try again.';

  @override
  String get authNostrConnectInvalidSession =>
      'This connection link is no longer valid. Start a new one.';

  @override
  String get authNostrConnectSetupFailed =>
      'Almost there — we couldn\'t finish signing you in. Try again.';

  @override
  String get authUrlCopied => 'URL copied to clipboard';

  @override
  String get authConnectToDivine => 'Connect to Divine';

  @override
  String get authPasteBunkerUrl => 'Paste bunker:// URL';

  @override
  String get authBunkerUrlHint => 'bunker:// URL';

  @override
  String get authInvalidBunkerUrl =>
      'Invalid bunker URL. It should start with bunker://';

  @override
  String get authScanSignerApp => 'Scan with your\nsigner app to connect.';

  @override
  String authWaitingForConnection(int seconds) {
    return 'Waiting for connection... ${seconds}s';
  }

  @override
  String get authCopyUrl => 'Copy URL';

  @override
  String get authShare => 'Share';

  @override
  String get authAddBunker => 'Add bunker';

  @override
  String get authCompatibleSignerApps => 'Compatible Signer apps';

  @override
  String get authFailedToConnect => 'Failed to connect';

  @override
  String get authResetPasswordTitle => 'Reset Password';

  @override
  String get authResetPasswordSubtitle =>
      'Please enter your new password. It must be at least 8 characters in length.';

  @override
  String get authNewPasswordLabel => 'New Password';

  @override
  String get authConfirmNewPasswordLabel => 'Confirm new password';

  @override
  String get authPasswordTooShort => 'Password must be at least 8 characters';

  @override
  String get authPasswordTooWeak =>
      'That password is too easy to guess. Use at least 8 characters and avoid common passwords.';

  @override
  String get authPasswordResetSuccess =>
      'Password reset successful. Please log in.';

  @override
  String get authPasswordResetFailed => 'Password reset failed';

  @override
  String get authUnexpectedError =>
      'An unexpected error occurred. Please try again.';

  @override
  String get authUpdatePassword => 'Update password';

  @override
  String get authSecureAccountTitle => 'Secure account';

  @override
  String get authUnableToAccessKeys =>
      'Unable to access your keys. Please try again.';

  @override
  String get authRegistrationFailed => 'Registration failed';

  @override
  String get authRegistrationComplete =>
      'Registration complete. Please check your email.';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail => 'Failed to send reset email.';

  @override
  String get authSending => 'Sending...';

  @override
  String get authSignInButton => 'Sign in';

  @override
  String get authVerificationErrorTimeout =>
      'Verification timed out. Please try registering again.';

  @override
  String get authVerificationErrorMissingCode =>
      'Verification failed — missing authorization code.';

  @override
  String get authVerificationErrorPollFailed =>
      'Verification failed. Please try again.';

  @override
  String get authVerificationErrorNetworkExchange =>
      'Network error during sign-in. Please try again.';

  @override
  String get authVerificationErrorOAuthExchange =>
      'Verification failed. Please try registering again.';

  @override
  String get authVerificationErrorSignInFailed =>
      'Sign-in failed. Please try logging in manually.';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'This email is already registered. Sign in instead.';

  @override
  String get authVerificationErrorPinInvalid =>
      'That code didn\'t match. Double-check it and try again.';

  @override
  String get authVerificationErrorPinExpired =>
      'That code has expired. Tap resend to get a new one.';

  @override
  String get authVerificationErrorPinLocked =>
      'Too many tries. Tap resend to get a fresh code.';

  @override
  String get authVerificationErrorPinFailed =>
      'We couldn\'t verify that code. Please try again.';

  @override
  String get authVerificationErrorPinUnavailable =>
      'Code entry isn\'t available right now. Tap the link in your email, or resend to get a fresh one.';

  @override
  String get shareSheetSave => 'Save';

  @override
  String get shareSheetRemoveFromSaved => 'Remove from saved';

  @override
  String get shareSheetSaveToGallery => 'Save to Gallery';

  @override
  String get shareSheetSaveWithWatermark => 'Save with Watermark';

  @override
  String get dmVideoUnavailable => 'Couldn\'t open this video';

  @override
  String get dmVideoSent => 'Video sent';

  @override
  String get dmVideoSendFailed => 'Couldn\'t send video';

  @override
  String get dmVideoSendConnectionLost =>
      'Your connection dropped while sending. Try again.';

  @override
  String get dmDraftSendConnectionLost =>
      'Your connection dropped while sending the draft. Try again.';

  @override
  String get dmVideoSendServerError =>
      'Our server hit a snag. Try again in a bit.';

  @override
  String get dmDraftSendServerError =>
      'Our server hit a snag sending the draft. Try again in a bit.';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'That video\'s too big to send. Pick one under $maxMegabytes MB';
  }

  @override
  String get dmAttachClipFromLibrary => 'Clip from your library';

  @override
  String get dmAttachVideoFromGallery => 'Video from your gallery';

  @override
  String get dmAttachDraftFromLibrary => 'Draft from your library';

  @override
  String get dmDraftPickerTitle => 'Add a draft';

  @override
  String get dmComposerShowEmoji => 'Show emoji';

  @override
  String get dmComposerShowKeyboard => 'Show keyboard';

  @override
  String get dmWatchTogether => 'Watch or create together';

  @override
  String get dmShareSix => 'Share Six at Six';

  @override
  String get dmInviteWeekAction => 'Invite to create for seven days';

  @override
  String get dmInviteWeek =>
      'Want to make clips together for seven days? Tap Watch or create together to join. Skip any day or leave whenever you like.';

  @override
  String get dmAcceptWeek => 'I’m in! Let’s make clips together this week.';

  @override
  String get dmExitWeek => 'I’m leaving our clip week.';

  @override
  String get dmDeclineWeek => 'No thanks, I’ll skip this week.';

  @override
  String get dmCancelWeek => 'I’m cancelling my clip week invitation.';

  @override
  String get dmWeekClosed => 'No shared activities are available right now.';

  @override
  String get dmWeekStale =>
      'Clear the current draft and choose an activity again.';

  @override
  String get dmAttachRecordVideo => 'Record a video';

  @override
  String get dmComposerAttachmentVideo => 'Video';

  @override
  String get dmComposerAttachmentDraft => 'Draft';

  @override
  String get dmAttachSticker => 'Add a sticker';

  @override
  String get dmSticker => 'Sticker';

  @override
  String dmStickerLabel(String name) {
    return 'Sticker: $name';
  }

  @override
  String get dmShareNoticeTitle => 'They can use what you send';

  @override
  String get dmClipBadge => 'Clip';

  @override
  String get dmVideoCardTapToLoad => 'Tap to load';

  @override
  String get dmVideoCardMarkedSensitive => 'Marked sensitive by sender';

  @override
  String get dmVideoCardTapToWatch => 'Tap to watch';

  @override
  String get dmVideoCardHiddenSenderBlocked => 'Hidden: sender blocked';

  @override
  String get dmVideoCardHiddenSenderMuted => 'Hidden: sender muted';

  @override
  String get dmClipChecking => 'Making sure this clip was shot on Divine…';

  @override
  String get dmClipNotVerified =>
      'We couldn\'t confirm this was shot with the Divine camera, so it stays out of your clips.';

  @override
  String get dmClipCheckUnavailable =>
      'Couldn\'t check this clip right now. Try again in a bit.';

  @override
  String get dmPendingVideoWaiting => 'Waiting…';

  @override
  String get dmPendingVideoPreparing => 'Preparing…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'Uploading $percent';
  }

  @override
  String get dmPendingVideoSending => 'Sending…';

  @override
  String get dmPendingVideoRemove => 'Remove';

  @override
  String dmPendingVideoSemantics(String percent) {
    return 'Sending video, $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics => 'Video failed to send';

  @override
  String get dmClipNotVerifiedWarning =>
      'We couldn\'t confirm this clip was shot with the Divine camera, so they won\'t be able to add it to their clips.';

  @override
  String get dmClipSendAnyway => 'Send anyway';

  @override
  String get dmClipNotVerifiedOutcome =>
      'A clip couldn\'t be verified. Open the chat to send it anyway.';

  @override
  String get dmPendingClipNotVerifiedSemantics => 'Clip not sent yet';

  @override
  String get dmAttachReuseNotice =>
      'They can add what you send to their clips and post it. You\'ll get credit.';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Sent $sent of $total clips. The rest didn\'t go through.',
      one: 'Sent $sent of $total clip. The rest didn\'t go through.',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => 'Save Video';

  @override
  String get shareSheetAddToClips => 'Add to clips';

  @override
  String get shareSheetNameClipTitle => 'Name this clip';

  @override
  String get shareSheetNameClipSubtitle =>
      'Pick a name you\'ll recognize in your library.';

  @override
  String get shareSheetClipTitleLabel => 'Clip title';

  @override
  String get shareSheetSaveClip => 'Save clip';

  @override
  String shareSheetSavedClipToClips(String title) {
    return 'Saved \"$title\" to clips';
  }

  @override
  String get shareSheetUntitledClip => 'Untitled clip';

  @override
  String get shareSheetAddToClipsFailed => 'Couldn\'t add to clips';

  @override
  String get remixBlockedByCreator => 'This creator doesn\'t allow remixes.';

  @override
  String get remixConsentCheckFailed =>
      'Couldn\'t check whether this video can be remixed. Try again.';

  @override
  String get remixStartFailed => 'Couldn\'t start the remix. Try again.';

  @override
  String get remixNoCameraProofTitle => 'Camera proof is missing';

  @override
  String get remixNoCameraProofBody =>
      'We couldn\'t find C2PA proof that this video was shot with the Divine camera. Without that proof, it can\'t be remixed or added to your clips.';

  @override
  String get libraryClipNoCameraProof =>
      'We couldn\'t find C2PA proof that this clip was shot with the Divine camera. Without that proof, you can\'t use it. It stays in your library.';

  @override
  String get libraryClipsNoCameraProof =>
      'We couldn\'t find C2PA proof that some of these clips were shot with the Divine camera. We took them out of your selection. They stay in your library.';

  @override
  String get remixSettingSaveFailed =>
      'Couldn\'t update your remix setting. Try again.';

  @override
  String get remixSettingAllowTitle => 'Let people remix my videos';

  @override
  String get remixSettingAllowSubtitle =>
      'Others can use your videos as clips in their own posts.';

  @override
  String videoMetadataClipCreditRow(String name) {
    return 'Uses a clip from $name';
  }

  @override
  String get metadataRemixAction => 'Remix';

  @override
  String get remixWebAppNudge => 'Remixing happens in the Divine app.';

  @override
  String get remixWebGetTheApp => 'Get the app';

  @override
  String get metadataRemixesLabel => 'Remixes';

  @override
  String get metadataReportRemix => 'Report this remix';

  @override
  String get shareSheetAddToList => 'Add to List';

  @override
  String get shareSheetCopy => 'Copy';

  @override
  String get shareSheetShareVia => 'Share via';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'Event JSON';

  @override
  String get shareSheetEventId => 'Event ID';

  @override
  String get shareSheetMoreActions => 'More actions';

  @override
  String get shareSheetCrosspost => 'Crosspost';

  @override
  String get crosspostSheetTitle => 'Crosspost this video';

  @override
  String get crosspostSheetSubtitle =>
      'Send it to your connected platforms. Posting can take a few minutes.';

  @override
  String get crosspostStarted => 'Crossposting in the background.';

  @override
  String get crosspostSubmit => 'Crosspost';

  @override
  String get crosspostStatusQueued => 'Queued';

  @override
  String get crosspostStatusUploading => 'Uploading';

  @override
  String get crosspostStatusProcessing => 'Processing';

  @override
  String get crosspostStatusPosted => 'Posted';

  @override
  String get crosspostStatusFailed => 'Failed';

  @override
  String get crosspostStatusSkipped => 'Skipped';

  @override
  String get crosspostStatusNeedsReauth => 'Needs reconnecting';

  @override
  String get crosspostViewPost => 'View post';

  @override
  String crosspostReconnectPrompt(String platform) {
    return 'Reconnect $platform in crossposting settings to keep posting.';
  }

  @override
  String get crosspostReconnect => 'Reconnect';

  @override
  String get crosspostErrorNotOwner =>
      'Only your own videos can be crossposted.';

  @override
  String get crosspostErrorNotEligible =>
      'This video isn\'t eligible for crossposting.';

  @override
  String get crosspostErrorNotConnected => 'That platform isn\'t connected.';

  @override
  String get crosspostErrorUnauthorized =>
      'Reconnect your account, then try again.';

  @override
  String get crosspostErrorNetwork =>
      'Couldn\'t reach the crossposter. Try again in a moment.';

  @override
  String get crosspostFailedGeneric => 'Crosspost failed.';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform: $reason';
  }

  @override
  String get crosspostStillWorking =>
      'Still working. You can close this — posting continues in the background.';

  @override
  String get crosspostDone => 'Done';

  @override
  String get watermarkDownloadSavedToCameraRoll => 'Saved to Camera Roll';

  @override
  String get watermarkDownloadShare => 'Share';

  @override
  String get watermarkDownloadDone => 'Done';

  @override
  String get watermarkDownloadPhotosAccessNeeded => 'Photos Access Needed';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      'To save videos, allow Photos access in Settings.';

  @override
  String get watermarkDownloadOpenSettings => 'Open Settings';

  @override
  String get watermarkDownloadNotNow => 'Not Now';

  @override
  String get watermarkDownloadFailed => 'Download Failed';

  @override
  String get watermarkDownloadDismiss => 'Dismiss';

  @override
  String get watermarkDownloadStageDownloading => 'Downloading Video';

  @override
  String get watermarkDownloadStageWatermarking => 'Adding Watermark';

  @override
  String get watermarkDownloadStageSaving => 'Saving to Camera Roll';

  @override
  String get watermarkDownloadStageDownloadingDesc =>
      'Fetching the video from the network...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'Applying the Divine watermark...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'Saving the watermarked video to your camera roll...';

  @override
  String get instagramStoryShareOpening => 'Opening Instagram';

  @override
  String get instagramStoryShareFailed => 'Couldn\'t share to Instagram';

  @override
  String get shareMenuBookmarks => 'Bookmarks';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count follow sets available',
      one: '$count follow set available',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsAddToList => 'Add to list';

  @override
  String get peopleListsEmptyTitle => 'No lists yet';

  @override
  String get peopleListsEmptySubtitle =>
      'Create a list to start grouping people.';

  @override
  String get peopleListsNewListTitle => 'New list';

  @override
  String get peopleListsRouteTitle => 'People list';

  @override
  String get peopleListsListNameLabel => 'List name';

  @override
  String get peopleListsListNameHint => 'Close friends';

  @override
  String get peopleListsCreateButton => 'Create';

  @override
  String get peopleListsAddPeopleTitle => 'Add people';

  @override
  String get peopleListsAddPeopleTooltip => 'Add people';

  @override
  String get peopleListsAddPeopleSemanticLabel => 'Add people to list';

  @override
  String get peopleListsListNotFoundTitle => 'List not found';

  @override
  String get peopleListsListNotFoundSubtitle =>
      'List not found. It may have been deleted.';

  @override
  String get peopleListsListDeletedSubtitle =>
      'This list may have been deleted.';

  @override
  String get peopleListsNoPeopleTitle => 'No people in this list';

  @override
  String get peopleListsNoPeopleSubtitle => 'Add some people to get started';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'No videos yet';

  @override
  String get peopleListsNoVideosSubtitle =>
      'Videos from list members will appear here';

  @override
  String get peopleListsFailedToLoadVideos => 'Failed to load videos';

  @override
  String get peopleListsVideoNotAvailable => 'Video not available';

  @override
  String get peopleListsErrorLoadingVideos => 'Error loading videos';

  @override
  String get peopleListsNoPeopleToAdd => 'No people available to add.';

  @override
  String peopleListsAddToListName(String name) {
    return 'Add to $name';
  }

  @override
  String get peopleListsAddPeopleError =>
      'Couldn\'t load people. Please try again.';

  @override
  String get peopleListsAddPeopleRetry => 'Try again';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count lists',
      one: 'In 1 list',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get peopleListsRemoveConfirmBody =>
      'They will be removed from this list.';

  @override
  String get peopleListsRemove => 'Remove';

  @override
  String peopleListsRemovedFromList(String name) {
    return 'Removed $name from list';
  }

  @override
  String get peopleListsUndo => 'Undo';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return 'Profile for $name. Long press to remove.';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return 'View profile for $name';
  }

  @override
  String get shareMenuEditVideo => 'Edit Video';

  @override
  String get shareMenuDeleteVideo => 'Delete Video';

  @override
  String shareMenuVideoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos',
      one: '$count video',
    );
    return '$_temp0';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'This will permanently delete this video from Divine. It may still appear on third-party Nostr clients that use other relays.';

  @override
  String get shareMenuCancel => 'Cancel';

  @override
  String get shareMenuDelete => 'Delete';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      'Deletion isn\'t ready yet. Try again in a moment.';

  @override
  String get shareMenuDeleteFailedNotOwner =>
      'You can only delete your own videos.';

  @override
  String get shareMenuDeleteFailedNotAuthenticated =>
      'Sign in again, then try deleting.';

  @override
  String get shareMenuDeleteFailedCouldNotSign =>
      'Couldn\'t sign the delete request. Try again.';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'The relay wouldn\'t accept this delete request. Try again in a moment.';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'Couldn\'t reach the relay. Check your connection and try again.';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      'Deleted. Not every relay confirmed, so it may still show up in other apps.';

  @override
  String get shareMenuDeleteFailedGeneric =>
      'Couldn\'t delete this video. Try again.';

  @override
  String get shareMenuUpdate => 'Update';

  @override
  String get shareMenuChangeCover => 'Change Cover';

  @override
  String get shareMenuVideoUpdated => 'Video updated successfully';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count collaborator invites did not send.',
      one: '1 collaborator invite did not send.',
    );
    return 'Video updated, but $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated =>
      'Sign in again, then try updating.';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      'This video has no playable source, so it can\'t be updated.';

  @override
  String get videoUpdateErrorCouldNotSign =>
      'Couldn\'t sign the update. Try again.';

  @override
  String get videoUpdateErrorPublishRejected =>
      'The relay wouldn\'t accept the update. Try again in a moment.';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'This video changed on another device and now has too many tags or collaborators. Open it again and remove some.';

  @override
  String get videoUpdateErrorGeneric =>
      'Couldn\'t update this video. Try again.';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => 'Delete Video?';

  @override
  String get shareMenuDeleteCleanupInProgress => 'Removing video…';

  @override
  String get shareMenuDeleteCleanupConfirmed => 'Video deleted.';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      'Video deleted. It may take a little while to disappear everywhere.';

  @override
  String get shareMenuDeleteCleanupFailed =>
      'Video deleted. Some copies may still be available.';

  @override
  String get authSessionExpired =>
      'Your session has expired. Please sign in again.';

  @override
  String get authAccountRestoreFailed =>
      'We couldn\'t unlock that account on this device. Sign in again.';

  @override
  String get authSignInFailed => 'Failed to sign in. Please try again.';

  @override
  String get webAuthNotSupportedSecureMode =>
      'Web authentication not supported in secure mode. Please use mobile app for secure key management.';

  @override
  String get webAuthEnterBunkerUri => 'Please enter a bunker URI';

  @override
  String get webAuthConnectTitle => 'Connect to Divine';

  @override
  String get webAuthChooseMethod =>
      'Choose your preferred Nostr authentication method';

  @override
  String get webAuthBrowserExtension => 'Browser Extension';

  @override
  String get webAuthRecommended => 'RECOMMENDED';

  @override
  String get webAuthNsecBunker => 'nsec bunker';

  @override
  String get webAuthConnectRemoteSigner => 'Connect to a remote signer';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'Paste from clipboard';

  @override
  String get webAuthConnectToBunker => 'Connect to Bunker';

  @override
  String get webAuthNewToNostr => 'New to Nostr?';

  @override
  String get webAuthNostrHelp =>
      'Install a browser extension like Alby or nos2x for the easiest experience, or use nsec bunker for secure remote signing.';

  @override
  String get soundsTitle => 'Sounds';

  @override
  String get soundsSearchHint => 'Search sounds...';

  @override
  String get soundsSearchResults => 'Search Results';

  @override
  String get soundsNoSoundsFound => 'No sounds found';

  @override
  String get soundsNoSoundsFoundDescription => 'Try a different search term';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sounds found',
      one: '$count sound found',
      zero: 'No sounds found',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'Saved to Sounds';

  @override
  String get soundsAlreadySavedToLibrary => 'Already in Sounds';

  @override
  String get soundsSavedEmptyTitle => 'No saved sounds yet';

  @override
  String get soundsSavedEmptyDescription =>
      'Open the sound on a video and tap Save to keep it here.';

  @override
  String get soundsAddSound => 'Add sound';

  @override
  String get soundsAddSoundHint => 'Import a file or record one';

  @override
  String get soundsAddSharePublicly => 'Share publicly';

  @override
  String get soundsAddPromptDescription =>
      'Pick an audio file or record a sound. Keep it private in My Sounds, or share it so anyone on Divine can use it.';

  @override
  String get soundsRecordAction => 'Record a sound';

  @override
  String get soundsRecordAgainAction => 'Record again';

  @override
  String soundsRecordingTitle(String dateTime) {
    return 'Recording $dateTime';
  }

  @override
  String get soundsRecordPermissionBody =>
      'Allow microphone access to record a sound.';

  @override
  String get soundsRecordFailed => 'Couldn\'t record that. Try again.';

  @override
  String get soundsShareTitleRequiredHint =>
      'Give your sound a title to share it.';

  @override
  String get soundsShareCoverLabel => 'Cover';

  @override
  String get soundsShareCoverDescription =>
      'Optional. People see it next to your sound when they pick one.';

  @override
  String get soundsShareCoverAdd => 'Add cover';

  @override
  String get soundsShareCoverReplace => 'Replace';

  @override
  String get soundsShareCoverRemove => 'Remove cover';

  @override
  String get soundsShareCoverSheetTitle => 'Sound cover';

  @override
  String get soundsImportUnsupportedFormat =>
      'That file type isn\'t supported. Try MP3, M4A, AAC, WAV or FLAC.';

  @override
  String get soundsImportUnreadable => 'That audio file couldn\'t be read.';

  @override
  String get soundsAddSilent =>
      'There\'s nothing to hear in this sound, so it can\'t be added.';

  @override
  String get soundsImportAccountChanged =>
      'You switched accounts, so this sound wasn\'t added.';

  @override
  String get soundsRemoveSavedSound => 'Remove sound';

  @override
  String get savedSoundSaveAction => 'Save';

  @override
  String get savedSoundPausePreviewAction => 'Pause preview';

  @override
  String get savedSoundResumePreviewAction => 'Resume preview';

  @override
  String get savedSoundDetailsSheetTitle => 'Sound details';

  @override
  String get savedSoundRemoveConfirmTitle => 'Remove this sound?';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'It leaves your library, but you can save it again from any video that uses it.';

  @override
  String get soundsRemovedFromLibrary => 'Removed from Sounds';

  @override
  String get soundsSaveFailed => 'Couldn\'t save that sound. Try again.';

  @override
  String get soundsRemoveFailed => 'Couldn\'t remove that sound. Try again.';

  @override
  String get soundSyncStatusFailed =>
      'Couldn\'t sync your sounds. We\'ll try again.';

  @override
  String get soundSyncStatusLocked =>
      'Can\'t unlock your synced library on this device.';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileMoreOptions => 'More options';

  @override
  String profileBlockedUser(String name) {
    return 'Blocked $name';
  }

  @override
  String profileUnblockedUser(String name) {
    return 'Unblocked $name';
  }

  @override
  String profileUnfollowedUser(String name) {
    return 'Unfollowed $name';
  }

  @override
  String get profileVideosLoadFailedTitle => 'Couldn\'t load your videos';

  @override
  String get profileVideosLoadFailedOtherTitle => 'Couldn\'t load videos';

  @override
  String get profileVideosLoadFailedSubtitle =>
      'Check your connection and try again.';

  @override
  String get profileVideosLoadFailedRetry => 'Try again';

  @override
  String get profileFeedLoadMoreError =>
      'Couldn\'t load more videos. Pull to refresh.';

  @override
  String get notificationsTabAll => 'All';

  @override
  String get notificationsTabLikes => 'Likes';

  @override
  String get notificationsTabComments => 'Comments';

  @override
  String get notificationsTabFollows => 'Follows';

  @override
  String get notificationsTabReposts => 'Reposts';

  @override
  String get notificationsFailedToLoad => 'Failed to load notifications';

  @override
  String get notificationsRetry => 'Retry';

  @override
  String get notificationsRefreshError =>
      'Couldn\'t refresh — showing what you have';

  @override
  String get notificationsUnreadPrefix => 'Unread notification';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread notifications',
      one: '1 unread notification',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return 'View $displayName profile';
  }

  @override
  String get notificationsViewProfilesSemanticLabel => 'View profiles';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return 'Video thumbnail for $title';
  }

  @override
  String get notificationsVideoThumbnail => 'Video thumbnail';

  @override
  String notificationsTabBadges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Badges ($count)',
      zero: 'Badges',
    );
    return '$_temp0';
  }

  @override
  String notificationsPendingBadges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count badges are waiting for you to accept them',
      one: 'A badge is waiting for you to accept it',
    );
    return '$_temp0';
  }

  @override
  String get notificationsBadgesEmpty =>
      'No badges waiting. When someone awards you one, it lands here.';

  @override
  String get notificationsVideoUnavailable => 'Video unavailable';

  @override
  String get feedFailedToLoadVideos => 'Failed to load videos';

  @override
  String get feedRetry => 'Retry';

  @override
  String get feedNoFollowedUsers =>
      'No followed users.\nFollow someone to see their videos here.';

  @override
  String get feedModeForYou => 'For You';

  @override
  String get feedModeNew => 'New';

  @override
  String get feedFollowingCatchUp => 'Since your last visit';

  @override
  String get feedFollowingCaughtUp => 'You’re caught up here';

  @override
  String get feedFollowingReset => 'Reset last visit';

  @override
  String feedFollowingCatchUpVideo(String number) {
    return 'Video $number';
  }

  @override
  String get feedModeFollowing => 'Following';

  @override
  String get feedModeClassics => 'Classics';

  @override
  String feedModeSemanticLabel(String label) {
    return 'Feed mode: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return 'Video author: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => 'Author avatar';

  @override
  String get userAvatarLabel => 'User avatar';

  @override
  String userAvatarNamedLabel(String name) {
    return '$name avatar';
  }

  @override
  String get feedFilteredTitle => 'No videos left to show';

  @override
  String get feedHiddenCamera =>
      'You’re only showing camera-verified videos. We couldn’t verify that these came from a camera.';

  @override
  String get feedHiddenHost =>
      'You’re only showing videos hosted by Divine. These are hosted elsewhere.';

  @override
  String get feedHiddenShape =>
      'You’re only showing square videos. These are a different shape.';

  @override
  String get feedHiddenLabels => 'Content and safety filters hid videos here.';

  @override
  String get feedHiddenBlocked => 'Blocks or mutes hid videos here.';

  @override
  String get feedHiddenUnavailable =>
      'These videos are no longer available or can’t be played on this device. Try another feed.';

  @override
  String get feedReviewSettings => 'Review settings';

  @override
  String get feedForYouEmpty =>
      'Your For You feed is empty.\nExplore videos and follow creators to shape it.';

  @override
  String get feedFollowingNothingNew =>
      'Nothing new from people you follow.\nFind more creators you like and follow them.';

  @override
  String get feedFollowingAllSeen =>
      'You\'re all caught up.\nYou\'ve seen every video from people you follow.';

  @override
  String get feedFollowingShowSeen => 'Watch them again';

  @override
  String get feedLatestEmpty => 'No new videos yet.\nCheck back soon.';

  @override
  String get feedClassicEmpty => 'No classic Vines yet.\nCheck back soon.';

  @override
  String get feedExploreVideos => 'Explore Videos';

  @override
  String get feedLoadingMore => 'Loading more videos…';

  @override
  String get feedRefreshed => 'Feed refreshed';

  @override
  String get uploadUploadingVideo => 'Uploading video';

  @override
  String get postPublishConfirmationTitle => 'Published to your profile';

  @override
  String get postPublishConfirmationView => 'View';

  @override
  String get postPublishConfirmationShare => 'Share';

  @override
  String get postPublishConfirmationThumbnailLabel =>
      'Thumbnail of the video you just published';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return 'Send this loop to $platforms too?';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return 'Post once, show up on $platform too.';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return 'Heading to $platforms automatically.';
  }

  @override
  String get userSearchNoResults => 'No users found';

  @override
  String get userPickerFilterByNameHint => 'Filter by name...';

  @override
  String get userPickerSearchByNameHint => 'Search by name...';

  @override
  String get userPickerClearSearchSemantics => 'Clear search';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$name already added';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return 'Select $name';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return 'Remove $name';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'Your crew is out there';

  @override
  String get userPickerEmptyFollowListBody =>
      'Follow people you vibe with. When they follow back, you can collab.';

  @override
  String get userPickerGoBack => 'Go back';

  @override
  String get userPickerTypeNameToSearch => 'Type a name to search';

  @override
  String get userPickerUnavailable =>
      'User search is unavailable. Please try again later.';

  @override
  String get userPickerSearchFailedTryAgain =>
      'Search failed. Please try again.';

  @override
  String get forgotPasswordTitle => 'Reset Password';

  @override
  String get forgotPasswordDescription =>
      'Enter your email address and we\'ll send you a link to reset your password.';

  @override
  String get forgotPasswordEmailLabel => 'Email Address';

  @override
  String get forgotPasswordCancel => 'Cancel';

  @override
  String get forgotPasswordSendLink => 'Email Reset Link';

  @override
  String get ageVerificationContentWarning => 'Content Warning';

  @override
  String get ageVerificationTitle => 'Age Verification';

  @override
  String get ageVerificationAdultDescription =>
      'This content has been flagged as potentially containing adult material. You must be 18 or older to view it.';

  @override
  String get ageVerificationCreationDescription =>
      'To use the camera and create content, you must be at least 16 years old.';

  @override
  String get ageVerificationAdultQuestion =>
      'Are you 18 years of age or older?';

  @override
  String get ageVerificationCreationQuestion =>
      'Are you 16 years of age or older?';

  @override
  String get ageVerificationNo => 'No';

  @override
  String get ageVerificationYes => 'Yes';

  @override
  String get navHome => 'Home';

  @override
  String get navExplore => 'Explore';

  @override
  String get navInbox => 'Inbox';

  @override
  String get navProfile => 'Profile';

  @override
  String get navProfileLongPressHint => 'Report a bug';

  @override
  String get navMyProfile => 'My Profile';

  @override
  String get navNotifications => 'Notifications';

  @override
  String get navOpenCamera => 'Open camera';

  @override
  String get navExploreClassics => 'Classics';

  @override
  String get navExploreTrending => 'Trending';

  @override
  String get navExploreForYou => 'For You';

  @override
  String get navExploreLists => 'Lists';

  @override
  String get routeErrorTitle => 'Error';

  @override
  String get routeInvalidHashtag => 'Invalid hashtag';

  @override
  String get routeInvalidConversationId => 'Invalid conversation ID';

  @override
  String get routeInvalidRequestId => 'Invalid request ID';

  @override
  String get routeInvalidListId => 'Invalid list ID';

  @override
  String get routeInvalidUserId => 'Invalid user ID';

  @override
  String get routeInvalidVideoId => 'Invalid video ID';

  @override
  String get routeInvalidSoundId => 'Invalid sound ID';

  @override
  String get routeInvalidQuestion => 'Invalid question link';

  @override
  String get routeInvalidCategory => 'Invalid category';

  @override
  String get routeNoVideosToDisplay => 'No videos to display';

  @override
  String get routeGoHome => 'Go home';

  @override
  String get routeInvalidProfileId => 'Invalid profile ID';

  @override
  String get routeUnknownPath => 'That page isn’t in the app.';

  @override
  String get routeDefaultListName => 'List';

  @override
  String get supportTitle => 'Support Center';

  @override
  String get supportContactSupport => 'Contact Support';

  @override
  String get supportAppealEmailSubject => 'Account appeal';

  @override
  String get supportAppealEmailBody =>
      'Please review the decision on my account.\n\nMy username (optional)\n\nWhat happened';

  @override
  String get supportContactSupportSubtitle =>
      'Start a conversation or view past messages';

  @override
  String get supportReportBug => 'Report a Bug';

  @override
  String get supportReportBugSubtitle => 'Technical issues with the app';

  @override
  String get supportRequestFeature => 'Request a Feature';

  @override
  String get supportRequestFeatureSubtitle =>
      'Suggest an improvement or new feature';

  @override
  String get supportSaveLogs => 'Save Logs';

  @override
  String get supportSaveLogsSubtitle =>
      'Export logs to file for manual sending';

  @override
  String get supportClearLogs => 'Clear Logs';

  @override
  String get supportClearLogsSubtitle => 'Wipe captured logs and start fresh';

  @override
  String get supportClearLogsConfirmTitle => 'Clear captured logs?';

  @override
  String get supportClearLogsConfirmButton => 'Clear';

  @override
  String get supportLogsCleared => 'Logs cleared';

  @override
  String get supportFaq => 'FAQ';

  @override
  String get supportFaqSubtitle => 'Common questions & answers';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle =>
      'Helping parents and teens build healthy habits online';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle => 'How we handle accounts by age';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle =>
      'Learn about verification and authenticity';

  @override
  String get supportLoginRequired => 'Log in to contact support';

  @override
  String get supportExportingLogs => 'Exporting logs...';

  @override
  String get supportExportLogsFailed => 'Failed to export logs';

  @override
  String get supportNoLogsToExport =>
      'No logs yet — they start fresh each launch. Reproduce the problem, then come back without restarting.';

  @override
  String get supportExportLogsUnconfirmed =>
      'Logs handed off. Check the app you shared to.';

  @override
  String supportLogsSavedTo(String path) {
    return 'Logs saved to $path';
  }

  @override
  String get supportRevealLogsAction => 'Show in folder';

  @override
  String get supportCouldNotOpenMessages => 'Could not open support messages';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return 'Could not open $pageName';
  }

  @override
  String get reportWhyReporting => 'Why are you reporting this content?';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Divine will act on content reports within 24 hours by removing the content and ejecting the user who provided the offending content.';

  @override
  String get reportPrivateNotice =>
      'This report goes privately to Divine’s moderation team. It isn’t posted publicly.';

  @override
  String get reportIncludeMessageTitle => 'Include this message';

  @override
  String get reportIncludeMessageDescription =>
      'Divine’s moderation team will see it. It stays private and isn’t posted publicly.';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'This message is too long to include. Uncheck “$optionTitle” and try again.';
  }

  @override
  String get reportDetailsTooLong =>
      'Your details are too long to send. Shorten them and try again.';

  @override
  String get reportBlockUser => 'Block this user';

  @override
  String get reportCancel => 'Cancel';

  @override
  String get reportSubmit => 'Report';

  @override
  String get reportSelectReason =>
      'Please select a reason for reporting this content';

  @override
  String get reportOtherRequiresDetails =>
      'Please describe the issue when selecting Other';

  @override
  String get reportDetailsRequired => 'Please describe the issue';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      'Text only — photos and GIFs can’t be attached here.';

  @override
  String get reportDetailsImageNotAttached =>
      'That wasn’t attached. Reports are text only, so describe it in words.';

  @override
  String get bugReportImageInsertionRejected =>
      'That image wasn’t added. You can attach up to 3 images below.';

  @override
  String get featureRequestImageInsertionRejected =>
      'That image wasn’t attached. Describe it in words instead.';

  @override
  String get reportReasonSpam => 'Spam or Unwanted Content';

  @override
  String get reportReasonSpamSubtitle => 'Unwanted or repetitive content';

  @override
  String get reportReasonImpersonation => 'Impersonation';

  @override
  String get reportReasonImpersonationSubtitle =>
      'Pretending to be someone else';

  @override
  String get reportReasonHarassment => 'Harassment, Bullying, or Threats';

  @override
  String get reportReasonHarassmentSubtitle =>
      'Harmful and unwanted replies or mentions';

  @override
  String get reportReasonViolence => 'Violent or Extremist Content';

  @override
  String get reportReasonViolenceSubtitle =>
      'Violent, extremist, or harmful content';

  @override
  String get reportReasonSexualContent => 'Sexual or Adult Content';

  @override
  String get reportReasonSexualContentSubtitle =>
      'Nudity, porn, or explicit content';

  @override
  String get reportReasonCopyright => 'Copyright Violation';

  @override
  String get reportReasonCopyrightSubtitle =>
      'Unauthorized use of intellectual property';

  @override
  String get reportReasonFalseInfo => 'False Information';

  @override
  String get reportReasonFalseInfoSubtitle => 'Misleading or false claims';

  @override
  String get reportReasonChildSafety => 'Child Safety Violation';

  @override
  String get reportReasonChildSafetySubtitle =>
      'General concerns about minors\' safety';

  @override
  String get reportReasonCsam => 'Child Sexual Abuse';

  @override
  String get reportReasonCsamSubtitle =>
      'Content depicting sexual abuse of minors';

  @override
  String get reportReasonUnderageUser => 'User Appears Under 16';

  @override
  String get reportReasonUnderageUserSubtitle =>
      'Account holder appears to be underage';

  @override
  String get reportReasonAiGenerated => 'AI-Generated Content';

  @override
  String get reportReasonAiGeneratedSubtitle =>
      'Suspected AI-generated content';

  @override
  String get reportReasonOther => 'Other Policy Violation';

  @override
  String get reportReasonOtherSubtitle => 'Violations not listed above';

  @override
  String get reportFailed => 'Failed to report content. Please try again.';

  @override
  String get reportReceivedTitle => 'Report saved';

  @override
  String get reportReceivedThankYou =>
      'Thank you for helping keep Divine safe.';

  @override
  String get reportReceivedReviewNotice =>
      'We’ll send it automatically when you’re connected. Our team will review your report and take appropriate action. You may receive updates via direct message.';

  @override
  String get reportContactModeration => 'Message the moderation team';

  @override
  String get reportLearnMoreAt => 'Learn more at';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => 'Close';

  @override
  String listVideoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos',
      one: '$count video',
    );
    return '$_temp0';
  }

  @override
  String listByAuthor(String name) {
    return 'by $name';
  }

  @override
  String get listDone => 'Done';

  @override
  String get listErrorLoading => 'Error loading lists';

  @override
  String get listCreateNewList => 'Create New List';

  @override
  String get listTypeSheetTitle => 'New list';

  @override
  String get listTypeVideoList => 'Video list';

  @override
  String get listTypePeopleList => 'People list';

  @override
  String get listNewPeopleList => 'New people list';

  @override
  String get listNameLabel => 'List Name';

  @override
  String get listDescriptionLabel => 'Description (optional)';

  @override
  String get listPrivateListSubtitle =>
      'Videos stay private. Name, description, tags, and cover stay visible.';

  @override
  String get listVisibilityPublic => 'Public';

  @override
  String get listVisibilityPrivate => 'Private';

  @override
  String get profileListsEmpty =>
      'No lists yet. Make one for the loops you want to keep together.';

  @override
  String get seriesCoverLabel => 'Cover';

  @override
  String get seriesCoverPickerTitle => 'Choose a cover';

  @override
  String get seriesEditInfoAction => 'Edit series info';

  @override
  String get seriesNameLabel => 'Series Name';

  @override
  String get seriesMakePublicSubtitle => 'Let others see this series';

  @override
  String get seriesSaveVideoAction => 'Save as one video';

  @override
  String get seriesSaveVideoBody =>
      'All your episodes back to back, in one video.';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return 'Only $available of $total episodes are available right now. The others won\'t be in the video.';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'Downloading episodes: $done of $total';
  }

  @override
  String get seriesSaveVideoJoining => 'Putting your episodes together';

  @override
  String get seriesSaveVideoKeepOpen => 'Keep Divine open until it\'s done.';

  @override
  String get seriesSaveVideoDownloadFailed =>
      'Couldn\'t download all episodes. Check your connection and try again.';

  @override
  String get seriesSaveVideoFailed =>
      'Couldn\'t save your series as one video. Try again.';

  @override
  String get seriesEditVideoAction => 'Edit before saving';

  @override
  String get seriesEditVideoPreparing => 'Getting your episodes ready';

  @override
  String get seriesEditVideoFailed =>
      'Couldn\'t open your series in the editor. Try again.';

  @override
  String get seriesDeleteAction => 'Delete series';

  @override
  String get seriesDeleteConfirmTitle => 'Delete series?';

  @override
  String get seriesDeleteConfirmBody =>
      'This removes the series from relays. Its videos will not be deleted.';

  @override
  String get seriesDeleteFailed => 'Couldn\'t delete series';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      'Saving removes the cover you chose. Only you can see the episode list. The name, description, and tags stay visible.';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      'Saving removes the cover you chose. The episode list is encrypted so only you can see it. The name, description, and tags stay visible, and copies shared before now may persist.';

  @override
  String get seriesEditTitle => 'Edit series';

  @override
  String get listEditTitle => 'Edit list';

  @override
  String get listEditInfoAction => 'Edit list info';

  @override
  String get listManageVideosAction => 'Manage videos';

  @override
  String get listFollowButton => 'Follow';

  @override
  String get listFollowingButton => 'Following';

  @override
  String listRemoveVideosButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remove $count videos',
      one: 'Remove video',
      zero: 'Remove video',
    );
    return '$_temp0';
  }

  @override
  String listRemoveVideosSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Removed $count videos',
      one: 'Removed 1 video',
    );
    return '$_temp0';
  }

  @override
  String listRemoveVideosFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Couldn\'t remove $count videos. Try again.',
      one: 'Couldn\'t remove 1 video. Try again.',
    );
    return '$_temp0';
  }

  @override
  String get listShareButton => 'Share';

  @override
  String get listManageButton => 'Manage';

  @override
  String get peopleListsManagePeopleButton => 'Manage people';

  @override
  String get listShareFailed => 'Couldn\'t share this list. Try again.';

  @override
  String get listSave => 'Save';

  @override
  String get listContinue => 'Continue';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed => 'Couldn\'t update this list. Try again.';

  @override
  String get listMakePrivateTitle => 'Make this list private?';

  @override
  String get listMakePrivateWarning =>
      'Its videos get encrypted so only you can see them. The name, description, tags, and cover stay visible, and copies shared before now may persist.';

  @override
  String get listMakePublicTitle => 'Make this list public?';

  @override
  String get listMakePublicWarning =>
      'Anyone with the link can see this list and its videos.';

  @override
  String listShareSubject(String name) {
    return '$name on Divine';
  }

  @override
  String get listCreate => 'Create';

  @override
  String get listCreateFailed => 'Failed to create list';

  @override
  String get keyManagementTitle => 'Nostr Keys';

  @override
  String get keyManagementWhatAreKeys => 'What are Nostr keys?';

  @override
  String get keyManagementExplanation =>
      'Your Nostr identity is a cryptographic key pair:\n\n• Your public key (npub) is like your username - share it freely\n• Your private key (nsec) is like your password - keep it secret!\n\nYour nsec lets you access your account on any Nostr app.';

  @override
  String get keyManagementImportTitle => 'Import Existing Key';

  @override
  String get keyManagementImportSubtitle =>
      'Already have a Nostr account? Paste your private key (nsec) to access it here.';

  @override
  String get keyManagementImportButton => 'Import Key';

  @override
  String get keyManagementImportWarning =>
      'This will replace your current key!';

  @override
  String get keyManagementBackupTitle => 'Backup Your Key';

  @override
  String get keyManagementBackupSubtitle =>
      'Save your private key (nsec) to use your account in other Nostr apps.';

  @override
  String get keyManagementCopyNsec => 'Copy My Private Key (nsec)';

  @override
  String get keyManagementNeverShare => 'Never share your nsec with anyone!';

  @override
  String get keyManagementKeycastRemoteSigning =>
      'Your key lives on Divine\'s login service, not on this device. Confirm your password and we\'ll fetch it for you.';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      'Your key is kept by Divine\'s login service. Enter your account password and we\'ll fetch it.';

  @override
  String get keyManagementKeycastCopyKey => 'Copy key';

  @override
  String get keyManagementKeycastCopyBlocked =>
      'Your device blocked the copy, so your key didn\'t reach the clipboard.';

  @override
  String get keyManagementKeycastWrongPassword =>
      'That password doesn\'t match. Try again.';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      'Too many tries. Close this and start over.';

  @override
  String get keyManagementKeycastRateLimited =>
      'Too many key requests. Wait a few minutes and try again.';

  @override
  String get keyManagementKeycastSignInAgain =>
      'Your session has expired. Sign in again to copy your key.';

  @override
  String get keyManagementKeycastEmailUnverified =>
      'Verify your email address before copying your key.';

  @override
  String get keyManagementKeycastDenied =>
      'Divine looks after this account\'s keys, so they can\'t be copied here.';

  @override
  String get keyManagementKeycastNoKey =>
      'There\'s no key on record for this account.';

  @override
  String get keyManagementKeycastGenericFailure =>
      'Couldn\'t reach the login service. Please try again.';

  @override
  String get keyManagementRestrictedTitle => 'Your keys are managed by Divine';

  @override
  String get keyManagementRestrictedBody =>
      'To keep your account safe, key backup and importing a different key aren\'t available here.';

  @override
  String get keyManagementPasteKey => 'Please paste your private key';

  @override
  String get keyManagementInvalidFormat =>
      'Invalid key format. Must start with \"nsec1\"';

  @override
  String get keyManagementConfirmImportTitle => 'Import This Key?';

  @override
  String get keyManagementConfirmImportBody =>
      'This will replace your current identity with the imported one.\n\nYour current key will be lost unless you backed it up first.';

  @override
  String get keyManagementImportConfirm => 'Import';

  @override
  String get keyManagementImportSuccess => 'Key imported successfully!';

  @override
  String get keyManagementImportFailed =>
      'Failed to import key. Please try again.';

  @override
  String get keyManagementExportSuccess =>
      'Private key copied to clipboard!\n\nStore it somewhere safe.';

  @override
  String get keyManagementExportFailed =>
      'Failed to export key. Please try again.';

  @override
  String get keyManagementExportAuthReason =>
      'Authenticate to copy your private key.';

  @override
  String get keyManagementExportAuthDenied =>
      'We couldn\'t verify it\'s you. Your private key wasn\'t copied.';

  @override
  String get keyManagementExportAuthUnavailable =>
      'Device authentication isn\'t available here. Your private key wasn\'t copied.';

  @override
  String get keyManagementYourPublicKeyLabel => 'Your public key (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => 'Copy public key';

  @override
  String get keyManagementPublicKeyCopied => 'Public key copied';

  @override
  String get saveOriginalSavedToCameraRoll => 'Saved to Camera Roll';

  @override
  String get saveOriginalShare => 'Share';

  @override
  String get saveOriginalDone => 'Done';

  @override
  String get saveOriginalPhotosAccessNeeded => 'Photos Access Needed';

  @override
  String get saveOriginalPhotosAccessMessage =>
      'To save videos, allow Photos access in Settings.';

  @override
  String get saveOriginalOpenSettings => 'Open Settings';

  @override
  String get saveOriginalNotNow => 'Not Now';

  @override
  String get saveOriginalDownloadFailed => 'Download Failed';

  @override
  String get saveOriginalDismiss => 'Dismiss';

  @override
  String get saveOriginalDownloadingVideo => 'Downloading Video';

  @override
  String get saveOriginalSavingToCameraRoll => 'Saving to Camera Roll';

  @override
  String get saveOriginalFetchingVideo =>
      'Fetching the video from the network...';

  @override
  String get saveOriginalSavingVideo =>
      'Saving the original video to your camera roll...';

  @override
  String get soundTitle => 'Sound';

  @override
  String get soundOriginalSound => 'Original sound';

  @override
  String get soundSourceVideo => 'Source video';

  @override
  String get soundNoVideosYet => 'No videos yet';

  @override
  String get soundBeFirstToUse => 'Be the first to use this sound!';

  @override
  String get soundFailedToLoadVideos => 'Failed to load videos';

  @override
  String get soundRetry => 'Retry';

  @override
  String get soundVideosUnavailable => 'Videos unavailable';

  @override
  String get soundCouldNotLoadDetails => 'Could not load video details';

  @override
  String get soundPreview => 'Preview';

  @override
  String get soundStop => 'Stop';

  @override
  String get soundUseSound => 'Use Sound';

  @override
  String get soundNoVideoCount => 'No videos yet';

  @override
  String get soundOneVideo => '1 video';

  @override
  String soundVideoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos',
      one: '$count video',
    );
    return '$_temp0';
  }

  @override
  String get soundUnableToPreview =>
      'Unable to preview sound - no audio available';

  @override
  String get soundPreviewFailed => 'Failed to play preview. Please try again.';

  @override
  String get soundViewSource => 'View source';

  @override
  String get soundCreditEdited => 'edited';

  @override
  String get soundCloseTooltip => 'Close';

  @override
  String get legalTitle => 'Legal';

  @override
  String get legalTermsOfService => 'Terms of Service';

  @override
  String get legalTermsOfServiceSubtitle => 'Usage terms and conditions';

  @override
  String get legalPrivacyPolicy => 'Privacy Policy';

  @override
  String get legalPrivacyPolicySubtitle => 'How we handle your data';

  @override
  String get legalSafetyStandards => 'Safety Standards';

  @override
  String get legalSafetyStandardsSubtitle => 'Community guidelines and safety';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => 'Copyright and takedown policy';

  @override
  String get legalOpenSourceLicenses => 'Open Source Licenses';

  @override
  String get legalOpenSourceLicensesSubtitle =>
      'Third-party package attributions';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return 'Could not open $pageName';
  }

  @override
  String get categoryAction => 'Action';

  @override
  String get categoryAdventure => 'Adventure';

  @override
  String get categoryAnimals => 'Animals';

  @override
  String get categoryAnimation => 'Animation';

  @override
  String get categoryArchitecture => 'Architecture';

  @override
  String get categoryArt => 'Art';

  @override
  String get categoryAutomotive => 'Automotive';

  @override
  String get categoryAwardShow => 'Award Show';

  @override
  String get categoryAwards => 'Awards';

  @override
  String get categoryBaseball => 'Baseball';

  @override
  String get categoryBasketball => 'Basketball';

  @override
  String get categoryBeauty => 'Beauty';

  @override
  String get categoryBeverage => 'Beverage';

  @override
  String get categoryCars => 'Cars';

  @override
  String get categoryCelebration => 'Celebration';

  @override
  String get categoryCelebrities => 'Celebrities';

  @override
  String get categoryCelebrity => 'Celebrity';

  @override
  String get categoryCityscape => 'Cityscape';

  @override
  String get categoryComedy => 'Comedy';

  @override
  String get categoryConcert => 'Concert';

  @override
  String get categoryCooking => 'Cooking';

  @override
  String get categoryCostume => 'Costume';

  @override
  String get categoryCrafts => 'Crafts';

  @override
  String get categoryCrime => 'Crime';

  @override
  String get categoryCulture => 'Culture';

  @override
  String get categoryDance => 'Dance';

  @override
  String get categoryDiy => 'DIY';

  @override
  String get categoryDrama => 'Drama';

  @override
  String get categoryEducation => 'Education';

  @override
  String get categoryEmotional => 'Emotional';

  @override
  String get categoryEmotions => 'Emotions';

  @override
  String get categoryEntertainment => 'Entertainment';

  @override
  String get categoryEvent => 'Event';

  @override
  String get categoryFamily => 'Family';

  @override
  String get categoryFans => 'Fans';

  @override
  String get categoryFantasy => 'Fantasy';

  @override
  String get categoryFashion => 'Style';

  @override
  String get categoryFestival => 'Festival';

  @override
  String get categoryFilm => 'Film';

  @override
  String get categoryFitness => 'Fitness';

  @override
  String get categoryFood => 'Food';

  @override
  String get categoryFootball => 'Football';

  @override
  String get categoryFurniture => 'Furniture';

  @override
  String get categoryGaming => 'Gaming';

  @override
  String get categoryGolf => 'Golf';

  @override
  String get categoryGrooming => 'Grooming';

  @override
  String get categoryGuitar => 'Guitar';

  @override
  String get categoryHalloween => 'Halloween';

  @override
  String get categoryHealth => 'Health';

  @override
  String get categoryHockey => 'Hockey';

  @override
  String get categoryHoliday => 'Holiday';

  @override
  String get categoryHome => 'Home';

  @override
  String get categoryHomeImprovement => 'Home Improvement';

  @override
  String get categoryHorror => 'Horror';

  @override
  String get categoryHospital => 'Hospital';

  @override
  String get categoryHumor => 'Humor';

  @override
  String get categoryInteriorDesign => 'Interior Design';

  @override
  String get categoryInterview => 'Interview';

  @override
  String get categoryKids => 'Kids';

  @override
  String get categoryLifestyle => 'Lifestyle';

  @override
  String get categoryMagic => 'Magic';

  @override
  String get categoryMakeup => 'Makeup';

  @override
  String get categoryMedical => 'Medical';

  @override
  String get categoryMusic => 'Music';

  @override
  String get categoryMystery => 'Mystery';

  @override
  String get categoryNature => 'Nature';

  @override
  String get categoryNews => 'News';

  @override
  String get categoryOutdoor => 'Outdoor';

  @override
  String get categoryParty => 'Party';

  @override
  String get categoryPeople => 'People';

  @override
  String get categoryPerformance => 'Performance';

  @override
  String get categoryPets => 'Pets';

  @override
  String get categoryPolitics => 'Politics';

  @override
  String get categoryPrank => 'Prank';

  @override
  String get categoryPranks => 'Pranks';

  @override
  String get categoryRealityShow => 'Reality Show';

  @override
  String get categoryRelationship => 'Relationship';

  @override
  String get categoryRelationships => 'Relationships';

  @override
  String get categoryRomance => 'Romance';

  @override
  String get categorySchool => 'School';

  @override
  String get categoryScienceFiction => 'Science Fiction';

  @override
  String get categorySelfie => 'Selfie';

  @override
  String get categoryShopping => 'Shopping';

  @override
  String get categorySkateboarding => 'Skateboarding';

  @override
  String get categorySkincare => 'Skincare';

  @override
  String get categorySoccer => 'Soccer';

  @override
  String get categorySocialGathering => 'Social Gathering';

  @override
  String get categorySocialMedia => 'Social Media';

  @override
  String get categorySports => 'Sports';

  @override
  String get categoryTalkShow => 'Talk Show';

  @override
  String get categoryTech => 'Tech';

  @override
  String get categoryTechnology => 'Technology';

  @override
  String get categoryTelevision => 'Television';

  @override
  String get categoryToys => 'Toys';

  @override
  String get categoryTransportation => 'Transportation';

  @override
  String get categoryTravel => 'Travel';

  @override
  String get categoryUrban => 'Urban';

  @override
  String get categoryViolence => 'Violence';

  @override
  String get categoryVlog => 'Vlog';

  @override
  String get categoryVlogging => 'Vlogging';

  @override
  String get categoryWrestling => 'Wrestling';

  @override
  String get profileSetupUploadStaged => 'Uploaded — tap Save to apply';

  @override
  String inboxBlockedUser(String displayName) {
    return 'Blocked $displayName';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return 'Unblocked $displayName';
  }

  @override
  String get inboxRemovedConversation => 'Removed conversation';

  @override
  String get inboxRestorePausedTitle =>
      'Some chats haven\'t finished restoring';

  @override
  String get conversationRestorePausedTitle =>
      'This chat hasn\'t finished restoring';

  @override
  String get inboxRestoreRetryAction => 'Retry';

  @override
  String get inboxRestoringMessages => 'Restoring your messages…';

  @override
  String get inboxEmptyTitle => 'No messages yet';

  @override
  String get inboxEmptySubtitle => 'That + button won\'t bite.';

  @override
  String get inboxLoadErrorTitle => 'Messages didn\'t load';

  @override
  String get inboxLoadErrorSubtitle =>
      'Check your connection and give it another go.';

  @override
  String get inboxFilterAll => 'All';

  @override
  String get inboxFilterUnread => 'Unread';

  @override
  String get dmBlockedThreadTitle => 'You blocked this account';

  @override
  String get dmBlockedThreadBody =>
      'Messages stay here so you can read or screenshot them. Unblock to reply.';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return 'You blocked $name';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You blocked $count people here',
      one: 'You blocked 1 person here',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'Messages stay here so you can read or screenshot them. Unblock them from their profile to reply.';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Their messages are hidden here. They can still see what you send.',
      one: 'Their messages are hidden here. They can still see what you send.',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Start a new chat without them',
      one: 'Start a new chat without them',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => 'Hidden message';

  @override
  String get dmHiddenMessageShowAction => 'Show';

  @override
  String get dmUnresolvedThreadTitle => 'We couldn\'t load this conversation';

  @override
  String get dmUnresolvedThreadBody =>
      'Go back and open it again. You can reply once it loads.';

  @override
  String get inboxFilterBlocked => 'Blocked';

  @override
  String get inboxBlockedEmptyTitle => 'No blocked chats';

  @override
  String get inboxBlockedEmptySubtitle => 'Accounts you block show up here.';

  @override
  String get inboxBlockedNoMessages => 'No messages';

  @override
  String get inboxUnreadEmptyTitle => 'You\'re all caught up';

  @override
  String get inboxUnreadEmptySubtitle => 'No unread messages right now.';

  @override
  String get inboxSearchHint => 'Search messages';

  @override
  String get inboxSupportRowTitle => 'Divine Moderation';

  @override
  String get inboxSupportRowSubtitle =>
      'Bugs, moderation, account stuff — we\'re listening.';

  @override
  String get inboxSearchEmptyTitle => 'No matches';

  @override
  String get inboxSearchEmptySubtitle => 'Try a different name or word.';

  @override
  String inboxActionReport(String displayName) {
    return 'Report $displayName';
  }

  @override
  String inboxActionBlock(String displayName) {
    return 'Block $displayName';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return 'Unblock $displayName';
  }

  @override
  String get inboxActionRemove => 'Remove conversation';

  @override
  String get inboxRemoveConfirmTitle => 'Remove conversation?';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return 'This removes your conversation with $displayName from your inbox. If they message you again, a new conversation starts.';
  }

  @override
  String get inboxRemoveConfirmConfirm => 'Remove';

  @override
  String get inboxCollabInviteCardTitle => 'Collaborator invite';

  @override
  String get inboxCollabInviteCardUntitledVideo => 'Untitled video';

  @override
  String get clickableTextViewVideoLink => 'View video';

  @override
  String get messageExternalLinkDialogTitle => 'Open external link?';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'This link goes to an external site and may not be safe:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => 'Open';

  @override
  String get inboxCollabInviteCoPostButton => 'Co-post';

  @override
  String get inboxCollabInviteNotMineButton => 'Not mine';

  @override
  String get inboxCollabInvitePreviewTitle => 'Co-post invite';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return 'Co-post invite from $displayName';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      'Co-posting adds this video to your timeline as a collaboration.';

  @override
  String get inboxCollabInviteAcceptedStatus => 'Accepted';

  @override
  String get inboxCollabInviteIgnoredStatus => 'Ignored';

  @override
  String get inboxCollabInviteAcceptError => 'Could not accept. Try again.';

  @override
  String get inboxCollabInviteSentStatus => 'Invitation sent';

  @override
  String get inboxSharedVideoPreview => 'Shared a video';

  @override
  String get inboxFileMessageFile => 'File';

  @override
  String get inboxFileMessagePhoto => 'Photo';

  @override
  String get inboxFileMessageUnopenable => 'Divine can\'t open this yet.';

  @override
  String get inboxFilePreviewFile => 'Sent a file';

  @override
  String get inboxFilePreviewPhoto => 'Sent a photo';

  @override
  String get inboxFilePreviewVideo => 'Sent a video';

  @override
  String get inboxFilePreviewAudio => 'Sent an audio message';

  @override
  String get inboxVoiceMessageLabel => 'Voice message';

  @override
  String get inboxVoiceMessagePlay => 'Play voice message';

  @override
  String get inboxVoiceMessagePause => 'Pause voice message';

  @override
  String get inboxVoiceMessageLoading => 'Loading voice message';

  @override
  String get inboxVoiceMessagePosition => 'Position in voice message';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$position of $duration';
  }

  @override
  String get inboxVoiceMessageFailed =>
      'Couldn\'t load this voice message. Tap play to try again.';

  @override
  String get inboxVoiceMessageGone =>
      'This voice message is no longer available.';

  @override
  String get inboxVoiceMessageUnplayable =>
      'This voice message can\'t be played here.';

  @override
  String get inboxConversationCollabInvitePreview => 'Collaborator invite';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return 'You were invited to collaborate on $title: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return 'You were invited to collaborate on a video: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count collaborator invites did not send.',
      one: '1 collaborator invite did not send.',
    );
    return 'Video posted, but $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      'We couldn\'t tell who this thread is with. Open it again from your inbox.';

  @override
  String get dmSendBlockedMessage =>
      'You can only message official Divine accounts';

  @override
  String get dmSendBlockedRetiredMessage =>
      'Nobody is reading this conversation. Message Divine Moderation instead.';

  @override
  String get dmDeleteRefusedMessage => 'Couldn\'t delete for everyone.';

  @override
  String get dmDeleteRefusedDetails =>
      'Some people may still be able to see this message.';

  @override
  String get dmRetiredThreadClosedTitle => 'This conversation is closed.';

  @override
  String get dmFormerModerationAccountName => 'Former moderation account';

  @override
  String get dmNoteToSelfName => 'Me';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'This Divine Moderation notice can\'t be removed.';

  @override
  String get dmRetiredThreadClosedBody =>
      'We moved Divine Moderation to a new account. Nobody reads this one anymore.';

  @override
  String get dmRetiredThreadOpenSupport => 'Message Divine Moderation';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'Message couldn\'t be sent';

  @override
  String get dmResendFailedMessage => 'Still couldn\'t send';

  @override
  String get dmSendFailedSubtitle => 'Resend it now, or stop trying.';

  @override
  String get dmSendFailedRetry => 'Retry';

  @override
  String get dmSendPartialMessage =>
      'Sent, but didn\'t sync to your other devices';

  @override
  String get dmConversationLoadError => 'Could not load messages';

  @override
  String get dmConversationTyping => 'Typing…';

  @override
  String get dmMessageInputHint => 'Say something…';

  @override
  String get dmMessageBubbleSentHint => 'Sent message';

  @override
  String get dmMessageBubbleReceivedHint => 'Received message';

  @override
  String get dmMessageBubbleLongPressHint => 'Message actions';

  @override
  String get dmMessageBubbleFailedTapHint => 'Resend or delete this message';

  @override
  String get dmMessageActionCopyText => 'Copy text';

  @override
  String get dmMessageActionCopyVideoUrl => 'Copy video URL';

  @override
  String get dmMessageActionDeleteForEveryone => 'Delete for everyone';

  @override
  String get dmMessageActionReport => 'Report';

  @override
  String get dmMessageActionRetrySend => 'Resend';

  @override
  String get dmMessageActionCancelSend => 'Stop trying';

  @override
  String get dmReactionAddCustomA11yLabel => 'Add custom emoji reaction';

  @override
  String dmReelReplyComposerHint(String name) {
    return 'Message $name…';
  }

  @override
  String get dmReelReplyComposerHintSelf => 'Reply to yourself…';

  @override
  String get dmReelReplyComposerSemanticLabel => 'Reply to this reel';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'Answered your question: $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return 'You answered: $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => 'Answer with a video';

  @override
  String get dmReelReplyViewChat => 'View chat';

  @override
  String get dmReelReplySentAnnouncement => 'Reply sent';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return 'Reacted $emoji';
  }

  @override
  String get dmReelReplyFailed => 'Couldn\'t send';

  @override
  String get dmReelReplyUnverified => 'Couldn\'t confirm that sent';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'Your reaction: $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$name reacted with $emoji';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'Sending reaction: $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return 'Couldn\'t send your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionChipRetryAnnouncement => 'Retrying reaction';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      'Finish removing your previous reaction before adding another.';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'Reactions';

  @override
  String get dmReactionsViewA11yLabel => 'See who reacted';

  @override
  String get dmReactionRemoveAction => 'Remove';

  @override
  String get dmReactionRetryAction => 'Retry';

  @override
  String get dmFormatBold => 'Bold';

  @override
  String get dmFormatItalic => 'Italic';

  @override
  String get dmFormatStrikethrough => 'Strikethrough';

  @override
  String get dmFormatCode => 'Code';

  @override
  String get dmStatusFailed => 'Failed to send';

  @override
  String get dmStatusNotSentToEveryone => 'Not sent to everyone';

  @override
  String get dmStatusNotSent => 'Not sent';

  @override
  String get inboxConversationActionsSheetLabel => 'Conversation actions';

  @override
  String inboxConversationTileLabel(String displayName) {
    return '$displayName conversation';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return 'Unread, $displayName conversation';
  }

  @override
  String get inboxConversationTileLongPressHint => 'Show conversation actions';

  @override
  String get exploreSearchHint => 'Search...';

  @override
  String categoryVideoCount(int countValue, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      countValue,
      locale: localeName,
      other: '$count videos',
      one: '$count video',
    );
    return '$_temp0';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'Failed to update subscription. Please try again.';

  @override
  String get curatedListEmptyTitle => 'No videos in this list';

  @override
  String get curatedListEmptySubtitle => 'Add some videos to get started';

  @override
  String get curatedListLoadingVideos => 'Loading videos...';

  @override
  String get curatedListFailedToLoad => 'Failed to load list';

  @override
  String get curatedListVideoNotAvailable => 'Video not available';

  @override
  String get curatedListActionsTooltip => 'List actions';

  @override
  String get curatedListDeleteConfirmTitle => 'Delete list?';

  @override
  String get curatedListDeleteConfirmBody =>
      'This removes the list from relays. Videos in the list will not be deleted.';

  @override
  String get curatedListDeletedSnack => 'Deleted list';

  @override
  String get curatedListDeleteFailed => 'Couldn\'t delete list';

  @override
  String get peopleListsActionsTooltip => 'List actions';

  @override
  String get listDeleteAction => 'Delete list';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => 'Delete list?';

  @override
  String get peopleListsDeleteConfirmBody =>
      'This removes the list for everyone. The people in it will not be unfollowed.';

  @override
  String get peopleListsDeleteFailed => 'Couldn\'t delete list';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonSomethingWentWrong => 'Something went wrong';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonBack => 'Back';

  @override
  String get commonReload => 'Reload';

  @override
  String get commonClose => 'Close';

  @override
  String get commonNotNow => 'Not now';

  @override
  String get commonLoading => 'Loading';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'Couldn\'t update the cover. Try again.';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement => 'Cover updated';

  @override
  String get videoMetadataC2paMissingTitle =>
      'Post without content credentials?';

  @override
  String get videoMetadataC2paMissingBody =>
      'We couldn\'t add content credentials to this video. Regenerate to try again, or post it as-is.';

  @override
  String get videoMetadataC2paMissingNote =>
      'Content credentials need an internet connection.';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'The content credential service didn\'t respond. This isn\'t your connection.';

  @override
  String get videoMetadataC2paMissingRegenerate => 'Regenerate';

  @override
  String get videoMetadataC2paMissingSkip => 'Skip';

  @override
  String get videoMetadataC2paUnavailableTitle =>
      'No content credentials in this version';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'This version of Divine can\'t embed content credentials in your videos. You can still post them as usual.';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'Install Divine from Zapstore or Google Play to add content credentials.';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'Install Divine from the App Store to add content credentials.';

  @override
  String get videoMetadataAnimatedStickersMissingTitle =>
      'Animation didn\'t download';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return 'We couldn\'t download the animation for $names. Try again, or continue with the still version.';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill =>
      'Use still version';

  @override
  String get videoMetadataLooksMissingTitle => 'Effect didn\'t download';

  @override
  String get videoMetadataLooksMissingBody =>
      'We couldn\'t download an effect on this video. Try again, or continue without it.';

  @override
  String get videoMetadataLooksMissingLeaveOut => 'Continue without it';

  @override
  String get videoMetadataGenerationFailed => 'Generation failed';

  @override
  String get videoMetadataTags => 'Tags';

  @override
  String get videoMetadataExpiration => 'Expiration';

  @override
  String get videoMetadataExpirationNotExpire => 'Does not expire';

  @override
  String get videoMetadataExpirationOneDay => '1 day';

  @override
  String get videoMetadataExpirationOneWeek => '1 week';

  @override
  String get videoMetadataExpirationOneMonth => '1 month';

  @override
  String get videoMetadataExpirationOneYear => '1 year';

  @override
  String get videoMetadataExpirationOneDecade => '1 decade';

  @override
  String get videoMetadataContentWarnings => 'Content Warnings';

  @override
  String get videoEditorStickers => 'Stickers';

  @override
  String get trendingTitle => 'Trending';

  @override
  String get libraryDeleteConfirm => 'Delete';

  @override
  String get libraryWebUnavailableHeadline =>
      'Library is available in the mobile app';

  @override
  String get libraryWebUnavailableDescription =>
      'Drafts and clips are saved on your device, so open Divine on your phone to manage them.';

  @override
  String get librarySeriesGuideTitle => 'How series work';

  @override
  String get librarySeriesIntro =>
      'A series is a collection of your videos that people can watch in order.';

  @override
  String get librarySeriesVisibility =>
      'Your series name and description are public, even before you add an episode.';

  @override
  String get librarySeriesAddHelp =>
      'Pick your published videos in the order you want them to play. Moving a video to another series takes it out of the first one.';

  @override
  String get librarySeriesPostHelp =>
      'Choose a series in Post details. A draft only becomes an episode when you post it.';

  @override
  String get librarySeriesManageHelp =>
      'Tap a series to edit its details. Removing an episode from a series keeps the video on your profile.';

  @override
  String get librarySeriesOrderHelp =>
      'Drag the six dots beside an episode to move it, then tap the checkmark to save changes. The first video is episode 1.';

  @override
  String get librarySeriesSignIn => 'Sign in to create and manage series.';

  @override
  String get librarySeriesEdit => 'Edit series';

  @override
  String get libraryNoDraftsForSeries => 'No drafts available to add';

  @override
  String get librarySeriesAddDrafts => 'Add drafts';

  @override
  String get libraryTabDrafts => 'Drafts';

  @override
  String get libraryTabClips => 'Clips';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => 'From others';

  @override
  String get libraryScheduledSectionTitle => 'Scheduled';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return 'Goes out $time';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'Waiting for server';

  @override
  String get libraryScheduledBadgeFailed => 'Didn\'t go out';

  @override
  String get libraryScheduledBadgeUploading => 'Uploading';

  @override
  String get libraryScheduledRemoteTitle => 'Scheduled on another device';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return 'More actions for $title';
  }

  @override
  String get libraryScheduledActionReschedule => 'Change time';

  @override
  String get libraryScheduledActionPublishNow => 'Post now';

  @override
  String get libraryScheduledActionRetry => 'Try again';

  @override
  String get libraryScheduledActionCancel => 'Cancel post';

  @override
  String get libraryScheduledCancelTitle => 'Cancel this post?';

  @override
  String get libraryScheduledCancelMessage =>
      'It goes back to your drafts. Nothing gets published.';

  @override
  String get libraryScheduledCancelConfirm => 'Yes, cancel it';

  @override
  String get libraryScheduledCancelKeep => 'Keep it';

  @override
  String get libraryScheduledCancelledSnackbar =>
      'Cancelled. It\'s back in your drafts.';

  @override
  String get libraryScheduledRescheduledSnackbar => 'Moved to the new time.';

  @override
  String get libraryScheduledPublishedNowSnackbar => 'Posted.';

  @override
  String get libraryScheduledRetryQueuedSnackbar => 'Trying again.';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar =>
      'Too late — that one already went out.';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'Couldn\'t reach the relay. Try again in a bit.';

  @override
  String get libraryScheduledActionFailedSnackbar =>
      'That didn\'t work. Try again.';

  @override
  String get libraryDeleteSelectedClipsTooltip => 'Delete selected clips';

  @override
  String get libraryCloseSemanticLabel => 'Close library';

  @override
  String get libraryStopSelectingClipsSemanticLabel => 'Stop selecting clips';

  @override
  String get librarySelectClipsSemanticLabel => 'Select clips';

  @override
  String get libraryGridSizeLabel => 'Grid size';

  @override
  String get libraryDisplayOptionsLabel => 'Sort & grid size';

  @override
  String get libraryMoreActionsSemanticLabel => 'More library actions';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count columns',
      one: '1 column',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'Select';

  @override
  String get librarySortNewestCreation => 'Newest Creation';

  @override
  String get librarySortOldestCreation => 'Oldest Creation';

  @override
  String get librarySortLongestClip => 'Longest Clip';

  @override
  String get librarySortShortestClip => 'Shortest Clip';

  @override
  String get librarySortSquareFirst => 'Square First';

  @override
  String get librarySortVerticalFirst => 'Vertical First';

  @override
  String get libraryDeleteClipsWarning => 'This can\'t be undone.';

  @override
  String get libraryPreparingVideo => 'Preparing video...';

  @override
  String libraryCreateVideo(int count) {
    return 'Create Video ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips',
      one: '1 clip',
    );
    return '$_temp0 saved to $destination';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return '$successCount saved, $failureCount failed';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return 'Couldn\'t save to $destination';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return '$destination permission denied';
  }

  @override
  String get libraryGalleryImportLabel => 'Add clips from your gallery';

  @override
  String get libraryGalleryImportExplainerTitle => 'Bring back your clips';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'You can only bring back clips you shot with the Divine camera. We verify each one with C2PA first, so nothing else ends up in your clips.';

  @override
  String get libraryGalleryImportExplainerButton => 'Choose clips';

  @override
  String get libraryGalleryImportTitle => 'Add from gallery';

  @override
  String get libraryGalleryImportItemWaiting => 'Waiting…';

  @override
  String get libraryGalleryImportItemChecking => 'Checking…';

  @override
  String get libraryGalleryImportItemAdded => 'Added to your clips';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary =>
      'Already in your clips';

  @override
  String get libraryGalleryImportItemNotVerified =>
      'Couldn\'t confirm it was shot with Divine';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      'Couldn\'t check right now. Try again later.';

  @override
  String get libraryGalleryImportDone => 'Done';

  @override
  String get librarySaveSelectedClipsTooltip =>
      'Save selected clips to your gallery';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count clips were saved without their proof, so they can\'t come back into your clips.',
      one: '1 clip was saved without its proof, so it can\'t come back into your clips.',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => 'Details';

  @override
  String get libraryGallerySaveWarningTitle => 'Saved without proof';

  @override
  String get libraryGallerySaveWarningIntro =>
      'Only clips with proof that they were shot with Divine can come back from your gallery. The copies of these clips were saved without it.';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'Its proof couldn\'t be added just now, maybe because you were offline. Try again to save a copy with it.';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'Stop-motion clips are made from photos, which can\'t carry proof.';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'This version of Divine can\'t add proof to clips.';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'This clip has no proof, and Divine can\'t add it afterwards.';

  @override
  String get libraryGallerySaveWarningSavedWithProof => 'Saved with its proof';

  @override
  String get libraryGallerySaveSigning => 'Adding proof to your clips…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Saving clip $current of $total…',
      one: 'Saving your clip…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips deleted',
      one: '1 clip deleted',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => 'Undo';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: 'Auto-deletes in $daysLeft days',
      one: 'Auto-deletes tomorrow',
      zero: 'Auto-deletes today',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts => 'Couldn\'t load drafts';

  @override
  String get libraryCouldNotLoadClips => 'Couldn\'t load clips';

  @override
  String get libraryOpenErrorDescription =>
      'Something went wrong while opening your library. You can try again.';

  @override
  String get libraryNoDraftsYetTitle => 'No Drafts Yet';

  @override
  String get libraryNoDraftsYetSubtitle =>
      'Videos you save as draft will appear here';

  @override
  String get libraryNoSavedClipsTitle => 'No saved clips yet';

  @override
  String get libraryNoSavedClipsSubtitle =>
      'Clips you save from other people will appear here.';

  @override
  String get libraryNoClipsYetTitle => 'No Clips Yet';

  @override
  String get libraryNoClipsYetSubtitle =>
      'Your recorded video clips will appear here';

  @override
  String get libraryDraftDeletedSnackbar => 'Draft deleted';

  @override
  String get libraryDraftDeleteFailedSnackbar => 'Failed to delete draft';

  @override
  String get libraryDraftDuplicatedSnackbar => 'Draft duplicated';

  @override
  String get libraryDraftDuplicateFailedSnackbar => 'Failed to duplicate draft';

  @override
  String get libraryDraftInProgressBadge => 'In progress';

  @override
  String get libraryDraftActionPost => 'Post';

  @override
  String get libraryDraftActionEdit => 'Edit';

  @override
  String get libraryDraftActionDuplicate => 'Duplicate';

  @override
  String get libraryDraftActionConvertToClip => 'Convert to clip';

  @override
  String get libraryDraftConvertingToClip => 'Converting to clip...';

  @override
  String get libraryDraftConvertedToClipSnackbar => 'Draft converted to a clip';

  @override
  String get libraryDraftConvertToClipFailedSnackbar =>
      'Failed to convert draft';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'The text and stickers on this draft couldn’t be prepared. Open it in the editor, then try again.';

  @override
  String get libraryDraftActionShare => 'Share draft';

  @override
  String libraryDraftShareConfirm(String name) {
    return 'Send an editable draft to $name?';
  }

  @override
  String get libraryDraftShareNotice =>
      'You’re sharing the original clips and edit history. They can see what you cut, edit their copy, post it, or send it back.';

  @override
  String get libraryDraftShareFailed => 'Couldn’t send the draft.';

  @override
  String get libraryDraftShareTooLarge => 'The draft is too large to send.';

  @override
  String get dmSharedDraft => 'Shared draft';

  @override
  String get dmOpenDraft => 'Import and edit';

  @override
  String get dmDraftImportFailed => 'Couldn’t import the draft.';

  @override
  String get libraryDraftSent => 'Draft sent';

  @override
  String get libraryDraftActionDelete => 'Delete draft';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title (copy $number)';
  }

  @override
  String get libraryDeleteDraftTitle => 'Delete Draft';

  @override
  String libraryDeleteDraftMessage(String title) {
    return 'Are you sure you want to delete \"$title\"?';
  }

  @override
  String get libraryDeleteClipTitle => 'Delete Clip';

  @override
  String get libraryDeleteClipMessage =>
      'Are you sure you want to delete this clip?';

  @override
  String get libraryDeleteClipTrashNote =>
      'It goes to the trash first, so you can still restore it.';

  @override
  String libraryClipDuration(String seconds) {
    return '${seconds}s';
  }

  @override
  String get libraryRecordVideo => 'Record a Video';

  @override
  String videoClipSemanticLabel(String duration) {
    return 'Video clip, $duration seconds';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'Archived. $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'Not in your gallery yet. $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'In your gallery without content credentials. $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'Stop-motion clip, $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return 'Selected, number $position';
  }

  @override
  String get videoClipSemanticValueNotSelected => 'Not selected';

  @override
  String get videoClipSemanticHintDisabled => 'Disabled';

  @override
  String get videoClipSemanticHintSelect => 'Tap to select';

  @override
  String get videoClipSemanticHintDeselect => 'Tap to deselect';

  @override
  String get videoClipSemanticHintPreview => 'Tap to preview';

  @override
  String get routerInvalidCreator => 'Invalid creator';

  @override
  String get routerInvalidHashtagRoute => 'Invalid hashtag route';

  @override
  String get categoryGalleryCouldNotLoadVideos => 'Could not load videos';

  @override
  String get categoryGalleryNoVideosInCategory => 'No videos in this category';

  @override
  String get categoryGallerySortOptionsLabel => 'Category sort options';

  @override
  String get categoryGallerySortHot => 'Hot';

  @override
  String get categoryGallerySortNew => 'New';

  @override
  String get categoryGallerySortClassic => 'Classic';

  @override
  String get categoryGallerySortForYou => 'For You';

  @override
  String get categoriesCouldNotLoadCategories => 'Could not load categories';

  @override
  String get categoriesNoCategoriesAvailable => 'No categories available';

  @override
  String get notificationsEmptyTitle => 'No activity yet';

  @override
  String get notificationsEmptySubtitle =>
      'When people interact with your content, you\'ll see it here';

  @override
  String get appsPermissionsTitle => 'Integration Permissions';

  @override
  String get appsPermissionsRevoke => 'Revoke';

  @override
  String get appsPermissionsEmptyTitle => 'No saved integration permissions';

  @override
  String get appsPermissionsEmptySubtitle =>
      'Approved integrations will appear here after you remember an access approval.';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appName wants your approval';
  }

  @override
  String get nostrAppPermissionDescription =>
      'This app is requesting access through Divine\'s vetted sandbox.';

  @override
  String get nostrAppPermissionOrigin => 'Origin';

  @override
  String get nostrAppPermissionMethod => 'Method';

  @override
  String get nostrAppPermissionCapability => 'Capability';

  @override
  String get nostrAppPermissionEventKind => 'Event kind';

  @override
  String get nostrAppPermissionAllow => 'Allow';

  @override
  String get appsDetailDefaultTitle => 'Integrated App';

  @override
  String get appsDetailNotFoundTitle => 'Integration not found';

  @override
  String get appsDetailNotFoundSubtitle =>
      'This approved integration is no longer available in Divine.';

  @override
  String get appsDetailHowItWorksTitle => 'How it works';

  @override
  String get appsDetailHowItWorksBody =>
      'This is an approved third-party app that runs inside Divine. Divine only grants reviewed capabilities for this integration, and blocks navigation outside its approved origins.';

  @override
  String get appsDetailAboutTitle => 'About';

  @override
  String get appsDetailPrimaryOriginTitle => 'Primary origin';

  @override
  String get appsDetailApprovedOriginsTitle => 'Approved origins';

  @override
  String get appsDetailCapabilitiesTitle => 'Available capabilities';

  @override
  String get appsDetailAskBeforeTitle => 'Ask before';

  @override
  String get appsDetailOpenButton => 'Open Integration';

  @override
  String get appsDetailNoneDeclared => 'None declared yet';

  @override
  String get appsDirectoryTitle => 'Integrated Apps';

  @override
  String get appsDirectoryIntroTitle => 'Approved third-party apps';

  @override
  String get appsDirectoryIntroBody =>
      'Approved third-party apps that run inside Divine';

  @override
  String get appsDirectoryErrorTitle => 'Could not load integrated apps';

  @override
  String get appsDirectoryErrorSubtitle =>
      'Pull to try the approved integrations again.';

  @override
  String get appsDirectoryEmptyTitle => 'No approved integrations yet';

  @override
  String get appsDirectoryEmptySubtitle =>
      'Approved third-party apps will appear here as Divine adds them.';

  @override
  String get appsDirectoryRefresh => 'Refresh';

  @override
  String get appsDirectoryUnsupportedTitle =>
      'Integrated Apps run in Divine mobile';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      'Approved integrations are only available on mobile for now.';

  @override
  String get appsSandboxUnavailableTitle => 'Integration unavailable';

  @override
  String get appsSandboxUnavailableBody =>
      'Open approved integrations from the Integrated Apps tab so Divine can apply the right access policy.';

  @override
  String get appsSandboxLoadingTitle => 'Loading integration';

  @override
  String get appsSandboxLoadingSubtitle =>
      'Checking the approved integration before launch.';

  @override
  String get appsSandboxBlockedTitle => 'Blocked for safety';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'This integration tried to leave its approved origin.\n\n$uri';
  }

  @override
  String get shareCopiedPostLink => 'Link to post copied to clipboard';

  @override
  String get shareCopiedEventJson => 'Nostr event JSON copied to clipboard';

  @override
  String get shareCopiedEventId => 'Nostr event ID copied to clipboard';

  @override
  String get authHeroTaglineAuthentic => 'Authentic moments.';

  @override
  String get authHeroTaglineHuman => 'Human creativity.';

  @override
  String get keyImportFailedToImport =>
      'Failed to import key or connect bunker';

  @override
  String get keyImportInvalidBunkerUrl => 'Invalid bunker URL';

  @override
  String get keyImportInvalidFormat =>
      'Invalid format. Use nsec..., hex, ncryptsec1..., or bunker://...';

  @override
  String get keyImportInvalidNsecFormat =>
      'Invalid nsec format. Should be 63 characters';

  @override
  String get keyImportKeyFieldLabel => 'Private key or bunker URL';

  @override
  String get keyImportKeyRequired =>
      'Please enter your private key or bunker URL';

  @override
  String get keyImportPasswordRequired =>
      'Please enter the password for this encrypted key';

  @override
  String get keyImportSecurityWarningBody =>
      'Never share your private key with anyone. This key gives full access to your Nostr identity.';

  @override
  String get keyImportSecurityWarningTitle => 'Keep your private key secure!';

  @override
  String get keyImportSubtitle =>
      'Import your existing Nostr identity using your private key or a bunker URL.';

  @override
  String get keyImportTitle => 'Import your\nNostr identity';

  @override
  String get commentAuthorYouIndicator => 'You';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return 'View $name\'s profile';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'Delete comment';

  @override
  String get commentOptionsEditSemanticLabel => 'Edit comment';

  @override
  String get commentOptionsFlagContentLabel => 'Flag Content';

  @override
  String get commentOptionsFlagContentSemanticLabel => 'Flag this content';

  @override
  String get commentOptionsTitle => 'Options';

  @override
  String get commentsEmptyClassicVineMessage =>
      'We\'re still working on importing old comments from the archive. They\'re not ready yet.';

  @override
  String get commentsEmptyClassicVineTitle => 'Classic Vine';

  @override
  String get commentsInputEditingLabel => 'Editing';

  @override
  String get commentsInputSemanticHint => 'Add a comment';

  @override
  String get commentsInputSemanticHintEdit => 'Edit comment';

  @override
  String get commentsInputSemanticHintReply => 'Add a reply';

  @override
  String get commentsInputSemanticLabel => 'Comment input';

  @override
  String get commentsInputSemanticLabelEdit => 'Edit input';

  @override
  String get commentsInputSemanticLabelReply => 'Reply input';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return 'View profile for $displayName';
  }

  @override
  String get classicsEmptyDescription => 'The Classics archive is being loaded';

  @override
  String get classicsEmptyTitle => 'No Classics Found';

  @override
  String get classicsErrorTitle => 'Failed to load Classics';

  @override
  String get classicsUnavailableDescription =>
      'Classics are only available when connected to Funnelcake relays.';

  @override
  String get classicsUnavailableSettingsHint =>
      'Switch to a Funnelcake-enabled relay in Settings to access the Classics archive.';

  @override
  String get classicsUnavailableTitle => 'Classics Unavailable';

  @override
  String get hashtagFeedEmptySubtitle =>
      'Be the first to post a video with this hashtag!';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return 'No videos found for #$hashtag';
  }

  @override
  String get hashtagFeedLoadingSubtitle => 'This may take a few moments';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return 'Loading videos about #$hashtag...';
  }

  @override
  String get hashtagInputHint => 'Add hashtags... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle => 'Check back later for new content';

  @override
  String get newDivinersTabEmptyTitle => 'No videos in New Diviners';

  @override
  String get latestVideosTabEmptyTitle => 'No videos in Latest';

  @override
  String get popularVideosContextTitle => 'Popular Videos';

  @override
  String get popularVideosEmptySubtitle => 'Check back later for new content';

  @override
  String get popularVideosEmptyTitle => 'No videos in Popular Videos';

  @override
  String get popularVideosErrorTitle => 'Failed to load trending videos';

  @override
  String get popularVideosFeedSourceLabel => 'Popular feed source';

  @override
  String get trendingHashtagsLoading => 'Loading hashtags...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return 'View videos tagged $hashtag';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return 'Video author: $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return 'Video description: $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'Divine\'s vision is to give you true algorithmic choice. Instead of being locked into a single black-box algorithm, you\'ll be able to choose from multiple recommendation approaches:';

  @override
  String get forYouAlgorithmChoiceChronological =>
      'Chronological timeline from creators you follow';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'This puts you in control of your attention rather than leaving it up to the platform. You should know how your feed is curated and have the power to change it whenever you want.';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      'Community-created custom feeds for topics like music, comedy, or art';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed =>
      'Personalized \"For You\" feed';

  @override
  String get forYouAlgorithmChoiceTitle => 'Your Algorithm, Your Choice';

  @override
  String get forYouAlgorithmChoiceTrending => 'Trending and popular content';

  @override
  String get forYouAlgorithmCommentsDescription =>
      'Strong signal — you were engaged enough to respond';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Divine pays attention to how you interact with content to understand what you enjoy. Every time you watch a video, give it a reaction, leave a comment, or repost it, the system takes note.';

  @override
  String get forYouAlgorithmHowItWorksTitle => 'How It Works';

  @override
  String get forYouAlgorithmInteractionsIntro =>
      'Different actions signal different levels of interest:';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'If you haven\'t built up a viewing history yet, we show a mix of what\'s currently popular and trending alongside recent uploads. This gives you a great starting point to explore.';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      'As you watch, like, and engage with content, recommendations gradually become more personalized. Over time, your For You feed surfaces videos from creators you might never have discovered on your own.';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'New to Divine?';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      'We\'re building an open system where developers can implement their own algorithms, and you can choose which ones to use — or opt out entirely.';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'Open Source & Transparent';

  @override
  String get forYouAlgorithmReactionsDescription =>
      'Medium signal — a quick way to show appreciation';

  @override
  String get forYouAlgorithmReactionsTitle => 'Reactions';

  @override
  String get forYouAlgorithmRepostsDescription =>
      'Strongest signal — sharing with your followers is a powerful endorsement';

  @override
  String get forYouAlgorithmSubtitle =>
      'Powered by Gorse, an open-source recommendation engine';

  @override
  String get forYouAlgorithmTitle => 'The Divine Algorithm';

  @override
  String get forYouAlgorithmViewsDescription =>
      'Light signal — indicates basic interest';

  @override
  String get forYouEmptyDescription =>
      'Watch and like some videos to get personalized recommendations.';

  @override
  String get forYouEmptyTitle => 'No Recommendations Yet';

  @override
  String get forYouErrorTitle => 'Failed to load recommendations';

  @override
  String get forYouUnavailableDescription =>
      'Personalized recommendations require connection to Funnelcake.';

  @override
  String get forYouUnavailableTitle => 'For You Unavailable';

  @override
  String get inboxConversationOptionsLabel => 'Options';

  @override
  String get inboxConversationViewProfileButton => 'View profile';

  @override
  String get inboxMessageRequestsEmpty => 'No message requests';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Message requests, $count unread',
      one: 'Message requests, $count unread',
      zero: 'Message requests',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'Message requests';

  @override
  String get inboxMessagesTab => 'Messages';

  @override
  String inboxRequestTileLabel(String displayName) {
    return '$displayName message request';
  }

  @override
  String get inboxRequestTileSubtitle => 'Sent a message request';

  @override
  String get inboxRequestsMarkAllRead => 'Mark all requests as read';

  @override
  String get inboxRequestsRemoveAll => 'Remove all requests';

  @override
  String get messageRequestDeclineAndRemoveButton => 'Decline and remove';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return 'Declined $displayName\'s request';
  }

  @override
  String get messageRequestLoadFailed => 'Couldn\'t load this request.';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      countValue,
      locale: localeName,
      other: '$count Followers',
      one: '$count Follower',
    );
    return '$_temp0';
  }

  @override
  String messageRequestVideosCount(int countValue, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      countValue,
      locale: localeName,
      other: '$count videos',
      one: '$count video',
    );
    return '$_temp0';
  }

  @override
  String messageRequestMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages',
      one: '1 message',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'View messages';

  @override
  String get messageRequestViewProfileButton => 'View profile';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayName wants to message you, they\'ve sent $messageText.';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'This group wants to message you, they\'ve sent $messageText.';
  }

  @override
  String get messageRequestGroupMembersHeading => 'In this group';

  @override
  String get deleteAccountAccountChanged =>
      'You switched accounts, so nothing was deleted. Reopen delete for the account you want to remove.';

  @override
  String get deleteAccountConfirmDeletePrompt => 'To confirm, type:';

  @override
  String get deleteAccountConfirmUsernamePrompt =>
      'To confirm, type your username:';

  @override
  String get deleteAccountConfirmationHint => 'Type DELETE';

  @override
  String get deleteAccountConfirmationHintUsername => 'Type your username';

  @override
  String get deleteAccountDeleteAllContentButton => 'Delete All Content';

  @override
  String get accountDeletionRecoveryTitle => 'Deleting your account';

  @override
  String get accountDeletionRecoveryBody =>
      'We couldn\'t finish deleting your account. Your username is reserved for you and can still be restored.';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername => 'Restore my username';

  @override
  String get accountDeletionProcessingBody =>
      'Deleting your account can take up to a day. You can close the app or use another account while we finish.';

  @override
  String get accountDeletionOverdueBody =>
      'Deleting your account is taking longer than it should. Contact support and we\'ll finish it.';

  @override
  String get accountDeletionOtherAccountPending =>
      'Another account deletion is still being processed on this device. Wait for it to finish before deleting this account.';

  @override
  String get accountDeletionCancellingBody =>
      'We\'re cancelling your deletion. Check again before leaving this screen.';

  @override
  String get accountDeletionRecoveryFailed =>
      'We couldn\'t restore your username yet. Check your connection and try again.';

  @override
  String get accountDeletionUsernameRestored =>
      'Your username is restored. Your account was not deleted.';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      'We couldn\'t check your deletion status. Check your connection and try again.';

  @override
  String get accountDeletionCancelAttemptBody =>
      'We couldn\'t finish deleting your account. You can cancel this attempt and keep your account.';

  @override
  String get accountDeletionCancelAttempt => 'Keep my account';

  @override
  String get accountDeletionAttemptCancelled =>
      'Account deletion cancelled. Your account was not deleted.';

  @override
  String get accountDeletionTerminalFailureBody =>
      'We couldn\'t delete your account. Contact support for help or sign out to leave this screen.';

  @override
  String get accountDeletionSignOut => 'Sign out';

  @override
  String get deleteAccountDeletionUnavailable =>
      'Account deletion isn\'t available right now. Nothing was deleted.';

  @override
  String get deleteAccountDeletionIncomplete =>
      'We couldn\'t finish deleting your account. Try again.';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ Final Confirmation';

  @override
  String get deleteAccountKeyDeletionWarning =>
      'Deletion requests sent, but your keys may not have been fully removed from this device. Go to Settings → Nostr Keys → Remove Keys to retry.';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      'Deletion requests sent and you\'re signed out, but some local data could not be removed from this device.';

  @override
  String get deleteAccountPreparingDeletion => 'Preparing deletion...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total events';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'This removes the local login for this account from this device. It won\'t delete your Divine account or Nostr identity.\n\nYour drafts and clips stay saved on this device for this account. If this is your last local account, you\'ll return to the login screen.';

  @override
  String get deleteAccountRemoveKeysConfirm => 'Remove from device';

  @override
  String get deleteAccountRemoveKeysTitle =>
      'Remove this account from this device?';

  @override
  String get deleteAccountReauthRequired =>
      'Sign in again to delete your account. Nothing has been deleted yet.';

  @override
  String get deleteAccountServerDeletionFailed =>
      'Deletion requests sent for your posts, but we couldn\'t finish deleting your account. Try again in a bit.';

  @override
  String get deleteAccountSuccess =>
      'Your Divine account was deleted. Deletion requests were sent for your Nostr posts, but some relays, clients, or caches may keep copies.';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'Account deletion requested. Some existing posts could not be individually confirmed for deletion.';

  @override
  String get deleteAccountWarningBody =>
      'This sends deletion requests for your account and content, deletes your Divine account when possible, and signs you out on this device. Some relays, clients, and search indexes may keep copies. Other signed-in devices stay active until you remove the keys there. Drafts and clips saved on this device for this account are deleted.';

  @override
  String get findPeopleNoContacts =>
      'No contacts found.\nStart following people to see them here.';

  @override
  String get geoBlockedCityLabel => 'City';

  @override
  String get geoBlockedCountryLabel => 'Country';

  @override
  String get geoBlockedDefaultReason =>
      'This service is not available in your region due to local regulations.';

  @override
  String get geoBlockedLegalNotice =>
      'We respect your local laws and regulations. This restriction is based on your IP address location.';

  @override
  String get geoBlockedRegionLabel => 'Region';

  @override
  String get geoBlockedTitle => 'Service Unavailable';

  @override
  String get uploadFailureSheetRetryingSnackbar => 'Retrying upload…';

  @override
  String get uploadFailureSheetSaveToDraftsButton => 'Save to Drafts';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar => 'Saved to drafts';

  @override
  String get uploadFailureSheetTitle => 'Upload Failed';

  @override
  String get uploadFailureSheetTryAgainButton => 'Try Again';

  @override
  String get videoEditorAudioImportAudio => 'Import audio';

  @override
  String get videoEditorAudioImportFailed => 'Audio import failed.';

  @override
  String get publishErrorNotSignedIn => 'Please sign in to publish videos.';

  @override
  String get publishErrorNoRetry => 'No upload to retry.';

  @override
  String get publishErrorNoInternet =>
      'No internet connection. Check your Wi-Fi or mobile data and try again.';

  @override
  String get publishErrorServerUnreachable =>
      'Could not reach the server. Please try again in a moment.';

  @override
  String get publishErrorTimeout =>
      'The upload timed out. Try a stronger connection or a smaller video.';

  @override
  String get publishErrorTls =>
      'Secure connection failed. Check your network — public Wi-Fi can block uploads.';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'The media server ($serverName) is not available. You can choose another in your settings.';
  }

  @override
  String get publishErrorFileTooLarge =>
      'The video file is too large for the server. Try trimming it or lowering the quality.';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'The media server ($serverName) had an internal error. You can choose another in your settings.';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'The media server ($serverName) is temporarily down. Try again shortly or choose another in your settings.';
  }

  @override
  String get publishErrorForbidden =>
      'You don’t have permission to upload to this server.';

  @override
  String get publishErrorFileNotFound =>
      'The video file could not be found. It may have been deleted. Re-record and try again.';

  @override
  String get publishErrorLowStorage =>
      'Not enough storage on your device. Free up some space and try again.';

  @override
  String get publishErrorThumbnailFailed =>
      'The video uploaded, but the thumbnail could not be prepared. Please try again.';

  @override
  String get publishErrorNostrPublishFailed =>
      'The video uploaded but the post could not be published. Check your relay settings and try again.';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      'The video uploaded, but its sound isn\'t cleared for reuse. Pick a different sound to post it.';

  @override
  String get publishErrorInterrupted =>
      'This upload was interrupted. Would you like to try again?';

  @override
  String get publishErrorAccountChanged =>
      'This video belongs to a different account. Switch back to that account to post it.';

  @override
  String get publishErrorScheduleRejected =>
      'The relay couldn\'t hold this post for later. Pick another time or post it now.';

  @override
  String get publishErrorGeneric => 'Something went wrong. Please try again.';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'This episode is up, but it\'s not in your series yet. Try again to add it.';

  @override
  String get publishErrorRateLimited =>
      'Too many uploads right now. Wait a moment and try again.';

  @override
  String get publishErrorUploadSessionExpired =>
      'Your upload session expired. Please try again.';

  @override
  String get publishErrorPermissionDenied =>
      'Divine doesn’t have permission to upload. Check app permissions in your settings and try again.';

  @override
  String get publishErrorOutOfMemory =>
      'Your device is low on memory. Close some apps and try again.';

  @override
  String get publishErrorOverlaysUnavailable =>
      'The text and stickers on this draft couldn’t be prepared. Open it in the editor, then post again.';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'Your account can\'t post a question sticker, since its answers come as private messages. Remove it, then post again.';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'Your account can\'t post an event sticker. Remove it, then post again.';

  @override
  String get publishErrorTooManyDetachedClips =>
      'Your device can\'t export this many detached clips at once. Put a few back on the timeline and try again.';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'Your device can\'t export this many detached clips at once. Open the draft in the editor, put a few back on the timeline, then post again.';

  @override
  String get publishErrorUnknownServer => 'Unknown server';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'Filter: $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return 'No results found for \"$query\"';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return 'View videos tagged $tag';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'Sound: $soundName by $creatorName. Tap to view sound details.';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return 'Original sound by $creatorName. Tap to use this sound.';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'Sound: $soundName by $creatorName. Tap to view details.';
  }

  @override
  String get soundDetailLoadError => 'Failed to load sound. Please try again.';

  @override
  String get soundDetailNotFoundMessage => 'This sound could not be found';

  @override
  String get soundDetailNotFoundTitle => 'Sound Not Found';

  @override
  String videoFeedLoopCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '🔁 $count loops',
      one: '🔁 $count loop',
    );
    return '$_temp0';
  }

  @override
  String get originalSoundUnavailableBody =>
      'Audio from this video is not available separately.';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'Original sound - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      'This person posted an original Vine that Divine found in the archive. It is not an account verification badge.';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => 'Profile checkmark';

  @override
  String get profileBadgeCheckmarkBody =>
      'Divine gives this checkmark to team accounts. It is separate from NIP-05, verified account links, and OG Viner status.';

  @override
  String get unfollowConfirmButton => 'Unfollow';

  @override
  String get videoClipSaveFailed => 'Failed to save clip';

  @override
  String videoClipSaveTo(String destination) {
    return 'Save to $destination';
  }

  @override
  String get videoClipDelete => 'Delete clip';

  @override
  String get bugReportSendReport => 'Send Report';

  @override
  String get supportSubjectRequiredLabel => 'Subject *';

  @override
  String get supportPublicSubmissionTitle => 'Public GitHub post';

  @override
  String get supportPublicSubmissionMessage =>
      'What you write here, along with basic device info like your phone model and app version, will be posted on GitHub so the team can work on issues in our public repositories. Your account and the app\'s diagnostic logs stay private with our support team. Don\'t include anything you wouldn\'t want public.';

  @override
  String get supportRequiredHelper => 'Required';

  @override
  String get supportFieldLimitReached =>
      'That\'s the maximum length. Anything past this wasn\'t added.';

  @override
  String get bugReportSubjectHint => 'Brief summary of the issue';

  @override
  String get bugReportDescriptionRequiredLabel => 'What happened? *';

  @override
  String get bugReportDescriptionHint => 'Describe the issue you encountered';

  @override
  String get bugReportStepsLabel => 'Steps to Reproduce';

  @override
  String get bugReportStepsHint => '1. Go to...\n2. Tap on...\n3. See error';

  @override
  String get bugReportExpectedBehaviorLabel => 'Expected Behavior';

  @override
  String get bugReportExpectedBehaviorHint =>
      'What should have happened instead?';

  @override
  String get bugReportDiagnosticsNotice =>
      'Device info and logs will be included automatically.';

  @override
  String get bugReportProfileHoldTip =>
      'Shortcut: when the bottom bar is showing, press and hold your profile picture to report a bug from any screen.';

  @override
  String get bugReportSuccessMessage =>
      'Thank you! We\'ve received your report and will use it to make Divine better.';

  @override
  String get bugReportAttachImages => 'Attach images';

  @override
  String bugReportImagesCount(int count, int max) {
    return '$count of $max images selected';
  }

  @override
  String get bugReportRemoveImage => 'Remove image';

  @override
  String get bugReportUploadFailed =>
      'We couldn\'t upload the selected image. Try again or send the report without it.';

  @override
  String get bugReportSendFailed =>
      'Failed to send bug report. Please try again later.';

  @override
  String get featureRequestSendRequest => 'Send Request';

  @override
  String get featureRequestSubjectHint => 'Brief summary of your idea';

  @override
  String get featureRequestDescriptionRequiredLabel => 'What would you like? *';

  @override
  String get featureRequestDescriptionHint => 'Describe the feature you want';

  @override
  String get featureRequestUsefulnessLabel => 'How would this be useful?';

  @override
  String get featureRequestUsefulnessHint =>
      'Explain the benefit this feature would provide';

  @override
  String get featureRequestWhenLabel => 'When would you use this?';

  @override
  String get featureRequestWhenHint =>
      'Describe the situations where this would help';

  @override
  String get featureRequestSuccessMessage =>
      'Thank you! We\'ve received your feature request and will review it.';

  @override
  String get featureRequestSendFailed =>
      'Failed to send feature request. Please try again later.';

  @override
  String get notificationFollowBack => 'Follow back';

  @override
  String get followingTitle => 'Following';

  @override
  String followingTitleForName(String displayName) {
    return '$displayName\'s Following';
  }

  @override
  String get followingFailedToLoadList => 'Failed to load following list';

  @override
  String get followingEmptyTitle => 'Not following anyone yet';

  @override
  String get followersTitle => 'Followers';

  @override
  String followersTitleForName(String displayName) {
    return '$displayName\'s Followers';
  }

  @override
  String get followersFailedToLoadList => 'Failed to load followers list';

  @override
  String get followersEmptyTitle => 'No followers yet';

  @override
  String get followersUpdateFollowFailed =>
      'Failed to update follow status. Please try again.';

  @override
  String get followersSortSemanticLabel => 'Sort followers';

  @override
  String get followingSortSemanticLabel => 'Sort following';

  @override
  String get followSortTitle => 'Sort by';

  @override
  String get followSortSmart => 'Smart';

  @override
  String get followSortNewest => 'Newest first';

  @override
  String get followSortOldest => 'Oldest first';

  @override
  String get newMessageTitle => 'New message';

  @override
  String get newMessageFindPeople => 'Find people';

  @override
  String get newMessageNoContacts =>
      'No contacts found.\nFollow people to see them here.';

  @override
  String get newMessageNoUsersFound => 'No users found';

  @override
  String get newMessageNewGroup => 'New group';

  @override
  String get newMessageStartChat => 'Start chat';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'That\'s the max: $count people, you included.',
      one: 'That\'s the max: $count person, you included.',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'Account not available';

  @override
  String get userNotAvailableBody => 'This account isn\'t available right now.';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings =>
      'Failed to save settings. Please try again.';

  @override
  String get blossomValidServerUrl =>
      'Please enter a valid server URL (e.g., https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'Blossom settings saved';

  @override
  String get blossomSaveTooltip => 'Save';

  @override
  String get blossomAboutTitle => 'About Blossom';

  @override
  String get blossomAboutDescription =>
      'Blossom is a decentralized media storage protocol that allows you to upload videos to any compatible server. By default, videos are uploaded to Divine\'s Blossom server. Enable the option below to use a custom server instead.';

  @override
  String get blossomUseCustomServer => 'Use Custom Blossom Server';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      'Videos will be uploaded to your custom Blossom server';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      'Your videos are currently being uploaded to Divine\'s Blossom server';

  @override
  String get blossomCustomServerUrl => 'Custom Blossom Server URL';

  @override
  String get blossomCustomServerHelper =>
      'Enter the URL of your custom Blossom server';

  @override
  String get blossomPopularServers => 'Popular Blossom Servers';

  @override
  String get blossomServerUrlMustUseHttps =>
      'Blossom server URL must use https://';

  @override
  String get blueskyFailedToUpdateCrosspost =>
      'Failed to update crosspost setting';

  @override
  String get blueskySignInRequired => 'Sign in to manage Bluesky settings';

  @override
  String get blueskyPublishVideos => 'Publish videos to Bluesky';

  @override
  String get blueskyEnabledSubtitle =>
      'Your videos will be published to Bluesky';

  @override
  String get blueskyDisabledSubtitle =>
      'Your videos will not be published to Bluesky';

  @override
  String get blueskyBackfillDisclosureTitle => 'Your past videos will post too';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'When you turn this on, Divine will start sending your older videos to Bluesky, oldest first, without rushing the daily limit.';

  @override
  String get blueskyHandle => 'Bluesky Handle';

  @override
  String get blueskyDid => 'Bluesky DID';

  @override
  String get blueskyStatus => 'Status';

  @override
  String get blueskyStatusReady => 'Account provisioned and ready';

  @override
  String get blueskyStatusPending => 'Account provisioning in progress...';

  @override
  String get blueskyStatusFailed => 'Account provisioning failed';

  @override
  String get blueskyStatusDisabled => 'Account disabled';

  @override
  String get blueskyStatusNotLinked => 'No Bluesky account linked';

  @override
  String get blueskyUsernameRequired =>
      'Set up a divine.video handle before publishing to Bluesky';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'Bluesky publishing needs a claimed username.divine.video handle.';

  @override
  String get blueskyUsernameSyncPending =>
      'Your Divine handle is claimed. We are linking it to Bluesky - try again in a moment.';

  @override
  String get blueskyStatusUnavailableRetry =>
      'We could not check your Divine handle. Try again.';

  @override
  String get blueskySetUpHandle => 'Set up';

  @override
  String get blueskyTemporarilyUnavailable =>
      'Bluesky publishing is temporarily unavailable. Please try again.';

  @override
  String get searchSomethingWentWrong => 'Something went wrong';

  @override
  String get searchTryAgain => 'Try again';

  @override
  String get searchForLists => 'Search for lists';

  @override
  String get searchFindCuratedVideoLists => 'Find curated video lists';

  @override
  String get searchEnterQuery => 'Enter a search query';

  @override
  String get searchDiscoverSomethingInteresting =>
      'Discover something interesting';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'People';

  @override
  String get searchPeopleLoadingLabel => 'Loading people results';

  @override
  String get searchTagsSectionHeader => 'Tags';

  @override
  String get searchTagsLoadingLabel => 'Loading tag results';

  @override
  String get searchVideosSectionHeader => 'Videos';

  @override
  String get searchVideosLoadingLabel => 'Loading video results';

  @override
  String get searchVideosSortOptionsLabel => 'Sort video results';

  @override
  String get searchVideosSortTrending => 'Hot';

  @override
  String get searchVideosSortLoops => 'Most loops';

  @override
  String get searchVideosSortEngagement => 'Most engaged';

  @override
  String get searchVideosSortRecent => 'Recent';

  @override
  String get searchListsSectionHeader => 'Lists';

  @override
  String get searchListsLoadingLabel => 'Loading list results';

  @override
  String get cameraAgeRestriction =>
      'You must be 16 or older to create content';

  @override
  String get keyImportInsecureBunkerRelay =>
      'Bunker relay must use wss:// (ws:// is allowed only for localhost)';

  @override
  String get timeNow => 'now';

  @override
  String timeShortMinutes(int count) {
    return '${count}m';
  }

  @override
  String timeShortHours(int count) {
    return '${count}h';
  }

  @override
  String timeShortDays(int count) {
    return '${count}d';
  }

  @override
  String timeShortWeeks(int count) {
    return '${count}w';
  }

  @override
  String timeShortMonths(int count) {
    return '${count}mo';
  }

  @override
  String timeShortYears(int count) {
    return '${count}y';
  }

  @override
  String get timeVerboseNow => 'Now';

  @override
  String timeAgo(String time) {
    return '$time ago';
  }

  @override
  String get timeToday => 'Today';

  @override
  String get timeYesterday => 'Yesterday';

  @override
  String get timeJustNow => 'just now';

  @override
  String timeMinutesAgo(int count) {
    return '${count}m ago';
  }

  @override
  String timeHoursAgo(int count) {
    return '${count}h ago';
  }

  @override
  String timeDaysAgo(int count) {
    return '${count}d ago';
  }

  @override
  String get draftTimeJustNow => 'Just now';

  @override
  String get contentLabelNudity => 'Nudity';

  @override
  String get contentLabelSexualContent => 'Sexual Content';

  @override
  String get contentLabelPornography => 'Pornography';

  @override
  String get contentLabelGraphicMedia => 'Graphic Media';

  @override
  String get contentLabelViolence => 'Violence';

  @override
  String get contentLabelSelfHarm => 'Self-Harm/Suicide';

  @override
  String get contentLabelDrugUse => 'Drug Use';

  @override
  String get contentLabelAlcohol => 'Alcohol';

  @override
  String get contentLabelTobacco => 'Tobacco/Smoking';

  @override
  String get contentLabelGambling => 'Gambling';

  @override
  String get contentLabelProfanity => 'Profanity';

  @override
  String get contentLabelHateSpeech => 'Hate Speech';

  @override
  String get contentLabelHarassment => 'Harassment';

  @override
  String get contentLabelFlashingLights => 'Flashing Lights';

  @override
  String get contentLabelAiGenerated => 'AI-Generated';

  @override
  String get contentLabelDeepfake => 'Deepfake';

  @override
  String get contentLabelSpam => 'Spam';

  @override
  String get contentLabelScam => 'Scam/Fraud';

  @override
  String get contentLabelSpoiler => 'Spoiler';

  @override
  String get contentLabelMisleading => 'Misleading';

  @override
  String get contentLabelSensitiveContent => 'Sensitive Content';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorName liked your video';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName liked a video you\'re tagged in';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorName liked your comment';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorName liked your comment';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorName commented on your video';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorName started following you';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorName mentioned you';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorName reposted your video';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorName posted a new vine';
  }

  @override
  String notificationAddedYourVideosToList(
    String actorName,
    int count,
    String listName,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count of your vines',
      one: 'your vine',
    );
    return '$actorName added $_temp0 to $listName';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorName replied to your comment';
  }

  @override
  String get notificationAndConnector => 'and';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count others',
      one: '1 other',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => 'You have a new update';

  @override
  String get commentReplyToPrefix => 'Re:';

  @override
  String get commentsErrorLoadFailed => 'Failed to load comments';

  @override
  String get commentsErrorNotAuthenticatedComment =>
      'Please sign in to comment';

  @override
  String get commentsErrorPostCommentFailed => 'Failed to post comment';

  @override
  String get commentsErrorPostReplyFailed => 'Failed to post reply';

  @override
  String get commentsErrorEditFailed => 'Failed to edit comment';

  @override
  String get commentsErrorNotAuthenticatedInteract =>
      'Please sign in to interact';

  @override
  String get commentsErrorVoteFailed => 'Failed to vote on comment';

  @override
  String get commentsErrorBlockFailed => 'Failed to block user';

  @override
  String get commentsErrorDeleteFailed => 'Failed to delete comment';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Comments',
      one: '$count Comment',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new',
      one: '$count new',
    );
    return '$_temp0';
  }

  @override
  String get commentsVideoReplyPending => 'Posting…';

  @override
  String get commentsVideoReplyPendingSemanticLabel =>
      'Your video reply is posting';

  @override
  String get commentsSortRecent => 'Recent';

  @override
  String get commentsSortTop => 'Top';

  @override
  String get commentsSortSemanticLabel => 'Comments sorting';

  @override
  String get commentsHiddenToggleSemanticLabel => 'Show hidden comments';

  @override
  String get commentsHiddenNotice =>
      'The creator hid these comments on purpose.';

  @override
  String get commentsHiddenNoticeOwner =>
      'You hid these in Divine. Other apps and sites may still show them, so report anything harmful.';

  @override
  String get commentHiddenReportPrompt => 'Want to report this comment too?';

  @override
  String get commentHiddenReportAction => 'Report';

  @override
  String get commentHiddenByCreator => 'Hidden by the creator';

  @override
  String get commentHiddenByYou => 'Hidden by you';

  @override
  String get commentOptionsHideLabel => 'Hide comment';

  @override
  String get commentOptionsHideSemanticLabel =>
      'Hide this comment on your video';

  @override
  String get commentOptionsShowLabel => 'Show comment';

  @override
  String get commentOptionsShowSemanticLabel =>
      'Show this comment on your video again';

  @override
  String get commentsErrorModerationFailed =>
      'Couldn\'t update the hidden comments. Try again.';

  @override
  String get commentReply => 'Reply';

  @override
  String get commentReplySemanticLabel => 'Reply to comment';

  @override
  String get commentUpvoteLabel => 'Upvote comment';

  @override
  String get commentRemoveUpvoteLabel => 'Remove upvote';

  @override
  String get commentDownvoteLabel => 'Downvote comment';

  @override
  String get commentRemoveDownvoteLabel => 'Remove downvote';

  @override
  String get commentsInputHint => 'Add comment...';

  @override
  String get commentsInputHintEdit => 'Edit comment...';

  @override
  String get commentsEmptyTitle => 'No comments yet';

  @override
  String get commentsEmptySubtitle => 'Get the party started!';

  @override
  String get draftUntitled => 'Untitled';

  @override
  String get contentWarningNone => 'None';

  @override
  String get textBackgroundNone => 'None';

  @override
  String get textBackgroundSolid => 'Solid';

  @override
  String get textBackgroundHighlight => 'Highlight';

  @override
  String get textBackgroundTransparent => 'Transparent';

  @override
  String get textAlignLeft => 'Left';

  @override
  String get textAlignRight => 'Right';

  @override
  String get textAlignCenter => 'Center';

  @override
  String get cameraPermissionWebUnsupportedTitle =>
      'Camera not supported on web yet';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'Camera capture and recording are not available in the web version yet.';

  @override
  String get cameraPermissionBackToFeed => 'Back to feed';

  @override
  String get cameraCouldNotStart => 'Couldn\'t start the camera';

  @override
  String get cameraNotAllowedOnMac =>
      'Divine only records with your Mac\'s camera or your iPhone.\nIf you have a MacBook, open the lid. Otherwise, bring your iPhone close and try again.';

  @override
  String get cameraUnsupportedPlatform =>
      'The camera is not available on this platform yet.\nYou can still browse and watch videos.';

  @override
  String get cameraPermissionErrorTitle => 'Permission Error';

  @override
  String get cameraPermissionErrorDescription =>
      'Something went wrong while checking permissions.';

  @override
  String get cameraPermissionRetry => 'Retry';

  @override
  String get cameraPermissionAllowAccessTitle =>
      'Allow camera & microphone access';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'This allows you to capture and edit videos right here in the app, nothing more.';

  @override
  String get cameraPermissionGoToSettings => 'Go to settings';

  @override
  String get videoRecorderWhySixSecondsTitle => 'Why six seconds?';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      'Quick clips make space for spontaneity. The 6-second format helps you capture authentic moments as they happen.';

  @override
  String get videoRecorderWhySixSecondsButton => 'Got it!';

  @override
  String get videoRecorderUploadTitle => 'Why no upload?';

  @override
  String get videoRecorderUploadBody =>
      'What you see on Divine is human-made: raw and captured in the moment. Unlike platforms that allow highly produced or AI-generated uploads, we prioritize the authenticity of the camera-direct experience.';

  @override
  String get videoRecorderUploadBodyDetail =>
      'By keeping creation inside the app, we can better guarantee that content is real and unedited. We aren\'t opening up external gallery uploads at this time to protect that realness and keep our community free of synthetic content as much as we can.';

  @override
  String get videoRecorderUploadBodyCta =>
      'Switch to Capture or Classic to roll something real.';

  @override
  String get videoRecorderUploadLearnMore => 'Learn how verification works';

  @override
  String get videoRecorderAutosaveFoundTitle => 'We found work in progress';

  @override
  String get videoRecorderAutosaveFoundSubtitle =>
      'Would you like to continue where you left off?';

  @override
  String get videoRecorderAutosaveContinueButton => 'Yes, continue';

  @override
  String get videoRecorderAutosaveDiscardButton => 'No, start a new video';

  @override
  String get videoRecorderAutosaveRestoreFailure =>
      'Could not restore your draft';

  @override
  String get videoRecorderStopRecordingTooltip => 'Stop recording';

  @override
  String get videoRecorderStartRecordingTooltip => 'Start recording';

  @override
  String get videoRecorderRecordingTapToStopLabel =>
      'Recording. Tap anywhere to stop';

  @override
  String get videoRecorderTapToStartLabel => 'Tap anywhere to start recording';

  @override
  String get videoRecorderDeleteLastClipLabel => 'Delete last clip';

  @override
  String get videoRecorderSwitchCameraLabel => 'Switch camera';

  @override
  String get videoRecorderToggleDualCameraLabel => 'Record with both cameras';

  @override
  String get videoRecorderDualCameraSwapLabel => 'Swap cameras';

  @override
  String get videoRecorderDualCameraShapeHint =>
      'Switch between portrait and square';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return 'Zoom to $zoom×';
  }

  @override
  String get videoRecorderToggleGridLabel => 'Toggle grid';

  @override
  String get videoRecorderSoundLockedHint =>
      'Your clips are synced to this sound. Delete them to pick another one.';

  @override
  String get videoRecorderClipDeletedMessage => 'Clip moved to trash';

  @override
  String get videoRecorderClipUndoLabel => 'Undo';

  @override
  String get libraryTrashEmptyTitle => 'Trash is empty';

  @override
  String get libraryTrashEmptySubtitle =>
      'Deleted clips live here for 30 days before being removed for good.';

  @override
  String get libraryTrashRestoreLabel => 'Restore';

  @override
  String get libraryTrashDeleteNowLabel => 'Delete now';

  @override
  String get libraryTrashEmptyAllLabel => 'Empty trash';

  @override
  String get libraryTrashDeleteConfirmTitle => 'Delete clip now?';

  @override
  String get libraryTrashDeleteConfirmMessage =>
      'This removes the clip from trash right away.';

  @override
  String get libraryTrashEmptyConfirmTitle => 'Empty trash?';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips',
      one: '1 clip',
    );
    return 'This permanently deletes $_temp0 from trash right away.';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips restored',
      one: 'Clip restored',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips permanently deleted',
      one: 'Clip permanently deleted',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => 'Close video recorder';

  @override
  String get videoRecorderContinueToEditorLabel => 'Continue to video editor';

  @override
  String get videoRecorderCameraPreviewLabel => 'Camera preview';

  @override
  String get videoRecorderCameraPreviewFocusHint => 'Focus camera';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return 'Switch to $mode mode';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      'Couldn\'t create the video. Try again.';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shots left',
      one: '1 shot left',
      zero: 'No shots left',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'Toggle flash';

  @override
  String get videoRecorderCycleTimerLabel => 'Cycle timer';

  @override
  String get videoRecorderToggleAspectRatioLabel => 'Toggle aspect ratio';

  @override
  String get videoRecorderRailFlashLabel => 'Flash';

  @override
  String get videoRecorderRailFlipLabel => 'Flip';

  @override
  String get videoRecorderRailAspectRatioLabel => 'Aspect ratio';

  @override
  String get videoRecorderRailTimerLabel => 'Timer';

  @override
  String get videoRecorderRailGhostFrameLabel => 'Ghost frame';

  @override
  String get videoRecorderGhostFrameOff => 'Off';

  @override
  String get videoRecorderGhostFrameLastTake => 'Last shot';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      'See where your last shot ended, and pick up right there.';

  @override
  String get videoRecorderGhostFrameLoopStart => 'Loop start';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      'See your video\'s first frame, and end on it for a seamless loop.';

  @override
  String get videoRecorderRailDualCameraLabel => 'Dual camera';

  @override
  String get videoRecorderRailShowOptionsLabel => 'Show camera options';

  @override
  String get videoRecorderRailHideOptionsLabel => 'Hide camera options';

  @override
  String get videoRecorderOpenCameraSettingsLabel => 'Open camera settings';

  @override
  String get videoRecorderRailCameraSettingsLabel => 'Settings';

  @override
  String get videoRecorderCameraSettingsTitle => 'Camera settings';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => 'Viewfinder';

  @override
  String get videoRecorderCameraSettingsGridLabel => 'Grid';

  @override
  String get videoRecorderCameraSettingsGridHint =>
      'Shows lines that split the picture into thirds';

  @override
  String get videoRecorderCameraSettingsGridThirds => 'Thirds';

  @override
  String get videoRecorderCameraSettingsGridHalves => 'Halves';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      'Shows lines through the middle for split screens';

  @override
  String get videoRecorderCameraSettingsGridQuarters => 'Quarters';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint =>
      'Shows lines that split the picture into quarters';

  @override
  String get videoRecorderCameraSettingsGridSquares => 'Squares';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint =>
      'Shows a fine grid of small squares';

  @override
  String get videoRecorderCameraSettingsLevelLabel => 'Level';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'Shows a line that turns green when the camera is straight';

  @override
  String get videoRecorderCameraSettingsExposureSection => 'Exposure';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => 'Brightness';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel => 'Lock exposure';

  @override
  String get videoRecorderCameraSettingsExposureLockHint =>
      'Keeps the brightness the same from clip to clip';

  @override
  String get videoRecorderCameraSettingsLowLightLabel => 'Low-light boost';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      'Brightens dark scenes, but video can look choppier there';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => 'Slow motion';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => 'Normal speed';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => 'Half speed';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter => 'Quarter speed';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth => 'Eighth speed';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed at $fps fps, without sound';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      'Not available while audio is added';

  @override
  String get videoRecorderCameraSettingsModeAuto => 'Auto';

  @override
  String get videoRecorderCameraSettingsModeManual => 'Manual';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel =>
      'Manual exposure';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'Set ISO and shutter speed yourself. Brightness, low-light boost and auto flash turn off.';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => 'Shutter speed';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '1/$denominator of a second';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'Focus';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel => 'Lock focus';

  @override
  String get videoRecorderCameraSettingsFocusLockHint =>
      'Keeps the focus at its current distance';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel => 'Manual focus';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'Set the focus yourself. Sharp edges light up red while you drag.';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => 'Distance';

  @override
  String get videoRecorderCameraSettingsFocusNear => 'Near';

  @override
  String get videoRecorderCameraSettingsFocusFar => 'Far';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection => 'White balance';

  @override
  String get videoRecorderCameraSettingsLightLabel => 'Light';

  @override
  String get videoRecorderWhiteBalanceAuto => 'Auto';

  @override
  String get videoRecorderWhiteBalanceIncandescent => 'Light bulb';

  @override
  String get videoRecorderWhiteBalanceFluorescent => 'Fluorescent';

  @override
  String get videoRecorderWhiteBalanceDaylight => 'Daylight';

  @override
  String get videoRecorderWhiteBalanceCloudy => 'Cloudy';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel =>
      'Lock white balance';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'Keeps the colors the same from clip to clip';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      'Works with Auto only';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'Manual white balance';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      'Set the color temperature and tint yourself.';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'Look';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'Shows in the editor, not in the viewfinder';

  @override
  String get videoRecorderFilterOriginal => 'Original';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => 'Show filters';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      'Pick a filter next to the record button, or swipe across the viewfinder';

  @override
  String get videoRecorderNextFilterAction => 'Next filter';

  @override
  String get videoRecorderPreviousFilterAction => 'Previous filter';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'Filter: $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'Microphone';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => 'Automatic';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'The camera picks the mic';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'Phone microphone';

  @override
  String get videoRecorderMicrophoneWired => 'Wired';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'Bluetooth';

  @override
  String get videoRecorderMicrophoneBluetoothHint =>
      'Bluetooth, records at lower quality';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'Reset all';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'Exposure, focus and white balance go back to auto when you flip the camera or close the recorder.';

  @override
  String get videoRecorderStabilizationLabel => 'Stabilization';

  @override
  String get videoRecorderStabilizationModeOff => 'Off';

  @override
  String get videoRecorderStabilizationModeStandard => 'Standard';

  @override
  String get videoRecorderStabilizationModeCinematic => 'Cinematic';

  @override
  String get videoRecorderStabilizationModeCinematicExtended =>
      'Cinematic Extended';

  @override
  String get videoRecorderStabilizationModePreviewOptimized =>
      'Preview Optimized';

  @override
  String get videoRecorderStabilizationModeLowLatency => 'Low Latency';

  @override
  String get videoRecorderStabilizationModeAuto => 'Auto';

  @override
  String get videoRecorderFlashValueOff => 'Off';

  @override
  String get videoRecorderFlashValueOn => 'On';

  @override
  String get videoRecorderFlashValueAuto => 'Auto';

  @override
  String get videoRecorderTimerValueOff => 'Off';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3 seconds';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5 seconds';

  @override
  String get videoRecorderTimerValueTenSeconds => '10 seconds';

  @override
  String get videoRecorderAspectRatioValueSquare => 'Square';

  @override
  String get videoRecorderAspectRatioValueVertical => 'Vertical';

  @override
  String get videoRecorderCameraValueFront => 'Front camera';

  @override
  String get videoRecorderCameraValueBack => 'Back camera';

  @override
  String get videoRecorderLibraryEmptyLabel => 'Clip library, no clips';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'Open clip library, $clipCount clips',
      one: 'Open clip library, 1 clip',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'Open stop-motion library, $frameCount frames',
      one: 'Open stop-motion library, 1 frame',
      zero: 'Open stop-motion library',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'Camera';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'Open camera';

  @override
  String get videoEditorLibraryLabel => 'Library';

  @override
  String get videoEditorTextLabel => 'Text';

  @override
  String get videoEditorDrawLabel => 'Draw';

  @override
  String get videoEditorCensorLabel => 'Censor';

  @override
  String get videoEditorBlurLabel => 'Blur';

  @override
  String get videoEditorFilterLabel => 'Filter';

  @override
  String get videoEditorTuneLabel => 'Adjust';

  @override
  String get videoEditorEffectsLabel => 'Effects';

  @override
  String get videoEditorOpenEffectsSemanticLabel => 'Open effects editor';

  @override
  String get videoEditorEffectNone => 'None';

  @override
  String get videoEditorEffectGlitch => 'Glitch';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => 'Pixelate';

  @override
  String get videoEditorEffectRgbSplit => 'RGB Split';

  @override
  String get videoEditorEffectTvStatic => 'Static';

  @override
  String get videoEditorEffectPixelPulse => 'Pixel Pulse';

  @override
  String get videoEditorEffectOldFilm => 'Old Film';

  @override
  String get videoEditorEffectStrobe => 'Strobe';

  @override
  String get videoEditorEffectNegativeFlash => 'Negative Flash';

  @override
  String get videoEditorEffectVignette => 'Vignette';

  @override
  String get videoEditorEffectBlockGlitch => 'Block Glitch';

  @override
  String get videoEditorEffectFilmGrain => 'Film Grain';

  @override
  String get videoEditorEffectSignalInterference => 'Interference';

  @override
  String get videoEditorEffectCrt => 'CRT';

  @override
  String get videoEditorEffectShake => 'Shake';

  @override
  String get videoEditorEffectZoomPulse => 'Zoom Pulse';

  @override
  String get videoEditorEffectMirror => 'Mirror';

  @override
  String get videoEditorEffectKaleidoscope => 'Kaleidoscope';

  @override
  String get videoEditorEffectSplitScreen => 'Split Screen';

  @override
  String get videoEditorEffectWave => 'Wave';

  @override
  String get videoEditorEffectGlow => 'Glow';

  @override
  String get videoEditorEffectEcho => 'Echo';

  @override
  String get videoEditorEffectTimeSplit => 'Time Split';

  @override
  String get videoEditorEffectTimeMirror => 'Time Mirror';

  @override
  String get videoEditorEffectLenticular => 'Lenticular Card';

  @override
  String get videoEditorEffectLongExposure => 'Long Exposure';

  @override
  String get videoEditorEffectMotionOnly => 'Motion Only';

  @override
  String get videoEditorEffectStutter => 'Stutter';

  @override
  String get videoEditorEffectTimeWarp => 'Time Warp';

  @override
  String get videoEditorEffectCloneTrail => 'Clone Trail';

  @override
  String get videoEditorEffectTapeRewind => 'Tape Rewind';

  @override
  String get videoEditorEffectDatamosh => 'Datamosh';

  @override
  String get videoEditorEffectPixelSort => 'Pixel Sort';

  @override
  String get videoEditorEffectDeepFried => 'Deep Fried';

  @override
  String get videoEditorEffectPixelStretch => 'Pixel Stretch';

  @override
  String get videoEditorEffectFisheye => 'Fisheye';

  @override
  String get videoEditorEffectPinch => 'Pinch';

  @override
  String get videoEditorEffectDrops => 'Drops';

  @override
  String get videoEditorEffectLightLeak => 'Light Leak';

  @override
  String get videoEditorEffectLightRays => 'Light Rays';

  @override
  String get videoEditorEffectAnamorphic => 'Anamorphic';

  @override
  String get videoEditorEffectPrism => 'Prism';

  @override
  String get videoEditorEffectWindowLight => 'Window Light';

  @override
  String get videoEditorEffectSpotlight => 'Spotlight';

  @override
  String get videoEditorEffectDisco => 'Disco';

  @override
  String get videoEditorEffectLaser => 'Laser';

  @override
  String get videoEditorEffectLightning => 'Lightning';

  @override
  String get videoEditorEffectLensFlare => 'Lens flare';

  @override
  String get videoEditorEffectPoliceLights => 'Police lights';

  @override
  String get videoEditorEffectAurora => 'Aurora';

  @override
  String get videoEditorEffectFirelight => 'Firelight';

  @override
  String get videoEditorEffectBlackLight => 'Black Light';

  @override
  String get videoEditorEffectInstantPhoto => 'Instant Photo';

  @override
  String get videoEditorEffectWebcam => 'Webcam 2005';

  @override
  String get videoEditorEffectBrokenScreen => 'Broken Screen';

  @override
  String get videoEditorEffectDigitalRain => 'Digital Rain';

  @override
  String get videoEditorEffectChalkboard => 'Chalkboard';

  @override
  String get videoEditorEffectUnderwater => 'Underwater';

  @override
  String get videoEditorEffectBlackHole => 'Black Hole';

  @override
  String get videoEditorEffectInsectEye => 'Insect Eye';

  @override
  String get videoEditorEffectStarGlint => 'Star Glint';

  @override
  String get videoEditorEffectTilt3d => '3D Tilt';

  @override
  String get videoEditorEffectFrozenWindow => 'Frozen Window';

  @override
  String get videoEditorEffectPixelDust => 'Pixel Dust';

  @override
  String get videoEditorEffectRobotVision => 'Robot Vision';

  @override
  String get videoEditorEffectKnitted => 'Knitted';

  @override
  String get videoEditorEffectLineRelief => 'Line Relief';

  @override
  String get videoEditorEffectFunhouseMirror => 'Funhouse Mirror';

  @override
  String get videoEditorEffectMirrorLake => 'Mirror Lake';

  @override
  String get videoEditorEffectFrost => 'Frost';

  @override
  String get videoEditorEffectNeonFrame => 'Neon Frame';

  @override
  String get videoEditorEffectPassingCar => 'Passing Car';

  @override
  String get videoEditorEffectPhotoRain => 'Photo Rain';

  @override
  String get videoEditorEffectScratchArt => 'Scratch Art';

  @override
  String get videoEditorEffectVinyl => 'Vinyl Record';

  @override
  String get videoEditorEffectSandstorm => 'Sandstorm';

  @override
  String get videoEditorEffectSnow => 'Snow';

  @override
  String get videoEditorEffectConfetti => 'Confetti';

  @override
  String get videoEditorEffectHearts => 'Hearts';

  @override
  String get videoEditorEffectSparkles => 'Sparkles';

  @override
  String get videoEditorEffectRain => 'Rain';

  @override
  String get videoEditorEffectLeaves => 'Leaves';

  @override
  String get videoEditorEffectBlossoms => 'Blossoms';

  @override
  String get videoEditorEffectBubbles => 'Bubbles';

  @override
  String get videoEditorEffectBokeh => 'Bokeh';

  @override
  String get videoEditorEffectMusicNotes => 'Music notes';

  @override
  String get videoEditorEffectStars => 'Stars';

  @override
  String get videoEditorEffectFireflies => 'Fireflies';

  @override
  String get videoEditorEffectEmbers => 'Embers';

  @override
  String get videoEditorEffectMoney => 'Money';

  @override
  String get videoEditorEffectBalloons => 'Balloons';

  @override
  String get videoEditorEffectEmojiRain => 'Emoji rain';

  @override
  String get videoEditorEffectFireworks => 'Fireworks';

  @override
  String get videoEditorEffectFog => 'Fog';

  @override
  String get videoEditorEffectButterflies => 'Butterflies';

  @override
  String get videoEditorEffectFlames => 'Flames';

  @override
  String get videoEditorEffectShootingStars => 'Shooting stars';

  @override
  String get videoEditorEffectPaperPlanes => 'Paper Planes';

  @override
  String get videoEditorEffectStreamers => 'Streamers';

  @override
  String get videoEditorEffectDandelions => 'Dandelions';

  @override
  String get videoEditorEffectBats => 'Bats';

  @override
  String get videoEditorEffectStarFlight => 'Star Flight';

  @override
  String get videoEditorEffectColorPowder => 'Color Powder';

  @override
  String get videoEditorEffectTiltShift => 'Tilt-Shift';

  @override
  String get videoEditorEffectZoomBlur => 'Zoom Blur';

  @override
  String get videoEditorEffectSpinBlur => 'Spin Blur';

  @override
  String get videoEditorEffectHandheldSway => 'Handheld Sway';

  @override
  String get videoEditorEffectSpeedLines => 'Speed Lines';

  @override
  String get videoEditorEffectShockwave => 'Shockwave';

  @override
  String get videoEditorEffectSubwoofer => 'Subwoofer';

  @override
  String get videoEditorEffectHeartbeat => 'Heartbeat';

  @override
  String get videoEditorEffectSlowZoom => 'Slow Zoom';

  @override
  String get videoEditorEffectPlasma => 'Plasma';

  @override
  String get videoEditorEffectEnergyWave => 'Energy Wave';

  @override
  String get videoEditorEffectSmokeBurst => 'Smoke Burst';

  @override
  String get videoEditorEffectComic => 'Comic';

  @override
  String get videoEditorEffectSwirl => 'Swirl';

  @override
  String get videoEditorEffectRipple => 'Ripple';

  @override
  String get videoEditorEffectFlutedGlass => 'Fluted Glass';

  @override
  String get videoEditorEffectFrostedGlass => 'Frosted Glass';

  @override
  String get videoEditorEffectTunnel => 'Tunnel';

  @override
  String get videoEditorEffectSpiralTunnel => 'Spiral Tunnel';

  @override
  String get videoEditorEffectHeatHaze => 'Heat Haze';

  @override
  String get videoEditorEffectShatteredGlass => 'Shattered Glass';

  @override
  String get videoEditorEffectTinyPlanet => 'Tiny Planet';

  @override
  String get videoEditorEffectEightBit => '8-Bit';

  @override
  String get videoEditorEffectAnaglyph => '3D Glasses';

  @override
  String get videoEditorEffectCamcorder => 'Camcorder';

  @override
  String get videoEditorEffectHandheld => 'Handheld Screen';

  @override
  String get videoEditorEffectFilmBurn => 'Film Burn';

  @override
  String get videoEditorEffectLedWall => 'LED Wall';

  @override
  String get videoEditorEffectCctv => 'Security Cam';

  @override
  String get videoEditorEffectRiso => 'Riso Print';

  @override
  String get videoEditorEffectPopArt => 'Pop Art';

  @override
  String get videoEditorEffectPaperCut => 'Paper Cut';

  @override
  String get videoEditorEffectCrossStitch => 'Cross-Stitch';

  @override
  String get videoEditorEffectBricks => 'Bricks';

  @override
  String get videoEditorEffectWatercolor => 'Watercolor';

  @override
  String get videoEditorEffectOilPaint => 'Oil Paint';

  @override
  String get videoEditorEffectPencilSketch => 'Pencil Sketch';

  @override
  String get videoEditorEffectNeonEdges => 'Neon Edges';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => 'Stained Glass';

  @override
  String get videoEditorEffectThermal => 'Thermal';

  @override
  String get videoEditorEffectNightVision => 'Night Vision';

  @override
  String get videoEditorEffectXRay => 'X-Ray';

  @override
  String get videoEditorEffectHologram => 'Hologram';

  @override
  String get videoEditorEffectEmboss => 'Emboss';

  @override
  String get videoEditorEffectBlueprint => 'Blueprint';

  @override
  String get videoEditorEffectTealOrange => 'Teal & Orange';

  @override
  String get videoEditorEffectWarmFilm => 'Warm Film';

  @override
  String get videoEditorEffectSlideFilm => 'Slide Film';

  @override
  String get videoEditorEffectCoolFilm => 'Cool Film';

  @override
  String get videoEditorEffectMatte => 'Matte';

  @override
  String get videoEditorEffectBleachBypass => 'Bleach Bypass';

  @override
  String get videoEditorEffectCrossProcess => 'Cross Process';

  @override
  String get videoEditorEffectGoldenHour => 'Golden Hour';

  @override
  String get videoEditorEffectMoonlight => 'Moonlight';

  @override
  String get videoEditorEffectSilver => 'Silver';

  @override
  String get videoEditorEffectInfrared => 'Infrared';

  @override
  String get videoEditorEffectHorror => 'Horror';

  @override
  String get videoEditorEffectColorSplash => 'Color Splash';

  @override
  String get videoEditorEffectCyberpunk => 'Cyberpunk';

  @override
  String get videoEditorEffectVaporwave => 'Vaporwave';

  @override
  String get videoEditorEffectRainbowCycle => 'Rainbow Cycle';

  @override
  String get videoEditorEffectCategoryRetro => 'Retro';

  @override
  String get videoEditorEffectCategoryArt => 'Art';

  @override
  String get videoEditorEffectCategoryGlitch => 'Glitch';

  @override
  String get videoEditorEffectCategoryDistort => 'Distort';

  @override
  String get videoEditorEffectCategoryLight => 'Light';

  @override
  String get videoEditorEffectCategoryMotion => 'Motion';

  @override
  String get videoEditorEffectCategoryTime => 'Time';

  @override
  String get videoEditorEffectCategoryParticles => 'Particles';

  @override
  String get videoEditorEffectCategoryLooks => 'Looks';

  @override
  String get videoEditorEffectCategoryIntro => 'Intro';

  @override
  String get videoEditorEffectCategoryOutro => 'Outro';

  @override
  String get videoEditorEffectCategoryFavorites => 'Favorites';

  @override
  String get videoEditorEffectCategoryOnVideo => 'On this video';

  @override
  String get videoEditorEffectCategoryRecent => 'Recent';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return 'Add $effect to favorites';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return 'Remove $effect from favorites';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return '$effect added to favorites';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return '$effect removed from favorites';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      'Couldn\'t update your favorites. Try again.';

  @override
  String get videoEditorEffectShapeFadeColor => 'Fade color, black to white';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'Edge softness';

  @override
  String get videoEditorEffectShapeCinemaBars => 'Number of bars';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'Number of folds';

  @override
  String get videoEditorEffectShapeFocusBlur => 'Blur strength';

  @override
  String get videoEditorEffectShapeTvGlow => 'Glow size';

  @override
  String get videoEditorEffectShapeCountdownWear => 'Film wear';

  @override
  String get videoEditorEffectShapeGlitchBlocks =>
      'Block shape, squares to slices';

  @override
  String get videoEditorEffectShapePixelateSize => 'Pixel size';

  @override
  String get videoEditorEffectShapeShutterBlades => 'Number of blades';

  @override
  String get videoEditorEffectShapeBlindsSlats => 'Number of slats';

  @override
  String get videoEditorEffectShapeInkDrops => 'Number of ink drops';

  @override
  String get videoEditorEffectShapeZipperTeeth => 'Teeth size';

  @override
  String get videoEditorEffectShapeFogDensity => 'Fog density';

  @override
  String get videoEditorEffectShapeWipes => 'Number of wipes';

  @override
  String get videoEditorEffectShapeFlakeSize => 'Flake size';

  @override
  String get videoEditorEffectShapeCoinSize => 'Coin size';

  @override
  String get videoEditorEffectShapeBalloonSize => 'Balloon size';

  @override
  String get videoEditorEffectShapeCloudSize => 'Cloud size';

  @override
  String get videoEditorEffectShapePetalSize => 'Petal size';

  @override
  String get videoEditorEffectFadeIn => 'Fade In';

  @override
  String get videoEditorEffectFadeOut => 'Fade Out';

  @override
  String get videoEditorEffectCircleOpen => 'Circle Open';

  @override
  String get videoEditorEffectCircleClose => 'Circle Close';

  @override
  String get videoEditorEffectCinemaOpen => 'Cinema Open';

  @override
  String get videoEditorEffectCinemaClose => 'Cinema Close';

  @override
  String get videoEditorEffectCurtainOpen => 'Curtain Open';

  @override
  String get videoEditorEffectCurtainClose => 'Curtain Close';

  @override
  String get videoEditorEffectFocusIn => 'Focus In';

  @override
  String get videoEditorEffectFocusOut => 'Focus Out';

  @override
  String get videoEditorEffectTvOn => 'TV On';

  @override
  String get videoEditorEffectTvOff => 'TV Off';

  @override
  String get videoEditorEffectCountdown => 'Countdown';

  @override
  String get videoEditorEffectGlitchIn => 'Glitch In';

  @override
  String get videoEditorEffectGlitchOut => 'Glitch Out';

  @override
  String get videoEditorEffectPixelateIn => 'Pixelate In';

  @override
  String get videoEditorEffectPixelateOut => 'Pixelate Out';

  @override
  String get videoEditorEffectShutterOpen => 'Shutter Open';

  @override
  String get videoEditorEffectShutterClose => 'Shutter Close';

  @override
  String get videoEditorEffectBlindsOpen => 'Blinds Open';

  @override
  String get videoEditorEffectBlindsClose => 'Blinds Close';

  @override
  String get videoEditorEffectEyesOpen => 'Eyes Open';

  @override
  String get videoEditorEffectEyesClose => 'Eyes Close';

  @override
  String get videoEditorEffectInkIn => 'Ink In';

  @override
  String get videoEditorEffectInkOut => 'Ink Out';

  @override
  String get videoEditorEffectZipperOpen => 'Zipper Open';

  @override
  String get videoEditorEffectZipperClose => 'Zipper Close';

  @override
  String get videoEditorEffectBurnIn => 'Burn In';

  @override
  String get videoEditorEffectBurnOut => 'Burn Out';

  @override
  String get videoEditorEffectFoggyGlass => 'Foggy Glass';

  @override
  String get videoEditorEffectFoggedUp => 'Fogged Up';

  @override
  String get videoEditorEffectSnowWiper => 'Snow Wiper';

  @override
  String get videoEditorEffectSnowedIn => 'Snowed In';

  @override
  String get videoEditorEffectDayNight => 'Day and Night';

  @override
  String get videoEditorEffectFourSeasons => 'Four Seasons';

  @override
  String get videoEditorEffectCube => 'Cube';

  @override
  String get videoEditorEffectBurningMotion => 'Burning Motion';

  @override
  String get videoEditorEffectEmojiMosaic => 'Emoji Mosaic';

  @override
  String get videoEditorEffectSandDrawing => 'Sand Drawing';

  @override
  String get videoEditorEffectSnowCover => 'Snow Cover';

  @override
  String get videoEditorEffectSparkler => 'Sparkler';

  @override
  String get videoEditorEffectGhosts => 'Ghosts';

  @override
  String get videoEditorEffectEndlessZoom => 'Endless Zoom';

  @override
  String get videoEditorEffectZoetrope => 'Zoetrope';

  @override
  String get videoEditorEffectDoodleNotebook => 'Doodle Notebook';

  @override
  String get videoEditorEffectHeartBokeh => 'Heart Bokeh';

  @override
  String get videoEditorEffectConfettiCannon => 'Confetti Cannon';

  @override
  String get videoEditorEffectScratchOff => 'Scratch Off';

  @override
  String get videoEditorEffectScratchCard => 'Scratch Card';

  @override
  String get videoEditorEffectBalloonsAway => 'Balloons Away';

  @override
  String get videoEditorEffectBalloonWall => 'Balloon Wall';

  @override
  String get videoEditorEffectCloudsPart => 'Clouds Part';

  @override
  String get videoEditorEffectCloudsClose => 'Clouds Close';

  @override
  String get videoEditorEffectPetalsAway => 'Petals Away';

  @override
  String get videoEditorEffectRosePetals => 'Rose Petals';

  @override
  String get videoEditorFilterCategoryNatural => 'Natural';

  @override
  String get videoEditorFilterCategoryVibrant => 'Vibrant';

  @override
  String get videoEditorFilterCategoryWarm => 'Warm';

  @override
  String get videoEditorFilterCategoryCool => 'Cool';

  @override
  String get videoEditorFilterCategoryVintage => 'Vintage';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'B&W';

  @override
  String get videoEditorFilterCategoryTints => 'Tints';

  @override
  String get videoEditorEffectSearchHint => 'Search effects';

  @override
  String get videoEditorEffectSearchNoResults =>
      'No effects found. Try another word.';

  @override
  String get videoEditorFilterSearchHint => 'Search filters';

  @override
  String get videoEditorFilterSearchNoResults =>
      'No filters found. Try another word.';

  @override
  String get videoEditorPickerSearchClose => 'Close search';

  @override
  String get videoEditorFilterSettingsOpen => 'Filter settings';

  @override
  String get videoEditorFilterLightTitle => 'Light';

  @override
  String get videoEditorFilterLightReset => 'Reset light';

  @override
  String get videoEditorFilterColorReset => 'Reset color';

  @override
  String get videoEditorFilterOverlayTitle => 'Overlay';

  @override
  String get videoEditorFilterOverlayReset => 'Reset overlay';

  @override
  String get videoEditorFilterCastTitle => 'Color cast';

  @override
  String get videoEditorFilterCastReset => 'Reset color cast';

  @override
  String get videoEditorFilterBalanceTitle => 'Color balance';

  @override
  String get videoEditorFilterBalanceReset => 'Reset color balance';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => 'Number';

  @override
  String get videoEditorDropsSizeLabel => 'Size';

  @override
  String get videoEditorDropsSpeedLabel => 'Speed';

  @override
  String get videoEditorDropsFrostLabel => 'Frost';

  @override
  String get videoEditorDropsFringesLabel => 'Color fringes';

  @override
  String get videoEditorDropsShuffle => 'Shuffle';

  @override
  String get videoEditorEffectsTimeReplaced =>
      'One Time effect or Datamosh at a time. Two together would look different once exported, so we swapped out the other one here.';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      'One Time effect or Datamosh at a time. Two together would look different once exported.';

  @override
  String get videoEditorEffectsOnBeat => 'On the beat';

  @override
  String get videoEditorEffectsOnBeatFinding => 'Finding the beat…';

  @override
  String get videoEditorEffectsOnBeatNoBeat => 'No steady beat in this sound';

  @override
  String get videoEditorEffectsOnBeatNoSound =>
      'Add music or turn a clip\'s sound on';

  @override
  String get videoEditorEffectsFollowSound => 'Follow the sound';

  @override
  String get videoEditorEffectsFollowSoundOff => 'Off';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'All';

  @override
  String get videoEditorEffectsFollowSoundBass => 'Bass';

  @override
  String get videoEditorEffectsFollowSoundMids => 'Mids';

  @override
  String get videoEditorEffectsFollowSoundHighs => 'Highs';

  @override
  String get videoEditorEffectsFollowSoundListening =>
      'Listening to the sound…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'Couldn\'t read the sound, so the effect stays steady';

  @override
  String get videoEditorEffectSettingsOpen => 'Effect settings';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return '$effect settings';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds s';
  }

  @override
  String get videoEditorEffectHitDuration => 'Duration';

  @override
  String get videoEditorEffectHitRepeat => 'Repeat';

  @override
  String get videoEditorEffectHitOnce =>
      'Once, where the effect starts on the timeline';

  @override
  String get videoEditorEffectHitInterval => 'Interval';

  @override
  String get videoEditorEffectLookTitle => 'Look';

  @override
  String get videoEditorEffectHitHorizontal => 'Horizontal position';

  @override
  String get videoEditorEffectHitVertical => 'Vertical position';

  @override
  String get videoEditorEffectHitReach => 'Reach';

  @override
  String get videoEditorEffectHitShake => 'Shake';

  @override
  String get videoEditorEffectHitPunch => 'Zoom punch';

  @override
  String get videoEditorEffectLookReset => 'Reset look';

  @override
  String get videoEditorEffectTimingTitle => 'Timing';

  @override
  String get videoEditorEffectTimingReset => 'Reset timing';

  @override
  String get videoEditorEffectMotionTitle => 'Movement';

  @override
  String get videoEditorEffectMotionReset => 'Reset movement';

  @override
  String get videoEditorEffectSettingFocus => 'Focus';

  @override
  String get videoEditorEffectSettingWidth => 'Width';

  @override
  String get videoEditorEffectSettingDirection => 'Direction';

  @override
  String get videoEditorEffectSettingHorizontal => 'Horizontal';

  @override
  String get videoEditorEffectSettingVertical => 'Vertical';

  @override
  String get videoEditorEffectSettingClockwise => 'Clockwise';

  @override
  String get videoEditorEffectSettingAnticlockwise => 'Counterclockwise';

  @override
  String get videoEditorEffectSettingZoomIn => 'Zoom in';

  @override
  String get videoEditorEffectSettingZoomOut => 'Zoom out';

  @override
  String get videoEditorEffectSettingSpacing => 'Spacing';

  @override
  String get videoEditorEffectSettingAngle => 'Angle';

  @override
  String get videoEditorEffectSettingHue => 'Hue';

  @override
  String get videoEditorEffectSettingLength => 'Length';

  @override
  String get videoEditorEffectSettingSensitivity => 'Sensitivity';

  @override
  String get videoEditorEffectSettingPosition => 'Position';

  @override
  String get videoEditorEffectSettingWind => 'Wind';

  @override
  String get videoEditorEffectSettingDotSize => 'Dot size';

  @override
  String get videoEditorEffectSettingOutline => 'Outline';

  @override
  String get videoEditorEffectSettingDepth => 'Depth';

  @override
  String get videoEditorEffectSettingLevels => 'Levels';

  @override
  String get videoEditorEffectSettingPixelSize => 'Pixel size';

  @override
  String get videoEditorEffectSettingOffset => 'Offset';

  @override
  String get videoEditorEffectSettingBrushSize => 'Brush size';

  @override
  String get videoEditorEffectSettingDensity => 'Density';

  @override
  String get videoEditorEffectSettingGrain => 'Grain';

  @override
  String get videoEditorEffectSettingGrid => 'Grid';

  @override
  String get videoEditorEffectSettingLayers => 'Layers';

  @override
  String get videoEditorEffectSettingShadow => 'Shadow';

  @override
  String get videoEditorEffectSettingFirstInk => 'First ink';

  @override
  String get videoEditorEffectSettingSecondInk => 'Second ink';

  @override
  String get videoEditorEffectSettingLeftLight => 'Left light';

  @override
  String get videoEditorEffectSettingRightLight => 'Right light';

  @override
  String get videoEditorEffectSettingColors => 'Colors';

  @override
  String get videoEditorEffectSettingOriginalColors => 'Original';

  @override
  String get videoEditorEffectSettingSingleColor => 'Single color';

  @override
  String get videoEditorEffectSettingDelay => 'Delay';

  @override
  String get videoEditorEffectSettingDown => 'Down';

  @override
  String get videoEditorEffectSettingUp => 'Up';

  @override
  String get videoEditorEffectSettingRight => 'Right';

  @override
  String get videoEditorEffectSettingLeft => 'Left';

  @override
  String get videoEditorEffectSettingFrequency => 'Frequency';

  @override
  String get videoEditorEffectSettingDistance => 'Distance';

  @override
  String get videoEditorEffectSettingScanlines => 'Scanlines';

  @override
  String get videoEditorEffectSettingGrainSize => 'Grain size';

  @override
  String get videoEditorEffectSettingSepia => 'Sepia';

  @override
  String get videoEditorEffectSettingFlicker => 'Flicker';

  @override
  String get videoEditorEffectSettingGlow => 'Glow';

  @override
  String get videoEditorEffectSettingVignette => 'Vignette';

  @override
  String get videoEditorEffectSettingTempo => 'Tempo';

  @override
  String get videoEditorEffectSettingWavelength => 'Wavelength';

  @override
  String get videoEditorEffectSettingRecLight => 'Blinking REC';

  @override
  String get videoEditorEffectSettingDateStamp => 'Date stamp';

  @override
  String get videoEditorEffectSettingDate => 'Date';

  @override
  String get videoEditorEffectSettingDateFormat => 'Format';

  @override
  String get videoEditorEffectSettingTime => 'Time';

  @override
  String get videoEditorEffectSettingLightShade => 'Light shade';

  @override
  String get videoEditorEffectSettingDarkShade => 'Dark shade';

  @override
  String get videoEditorEffectSettingRange => 'Range';

  @override
  String get videoEditorEffectSettingSoftness => 'Softness';

  @override
  String get videoEditorEffectSettingShape => 'Shape';

  @override
  String get videoEditorEffectSettingLoop => 'Loop';

  @override
  String get videoEditorEffectSettingEmoji => 'Emoji';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'More emoji';

  @override
  String get videoEditorEffectSettingRoll => 'Roll';

  @override
  String get videoEditorEffectSettingStrength => 'Strength';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect on the beat';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel => 'Open adjustments editor';

  @override
  String get videoEditorTuneBrightness => 'Brightness';

  @override
  String get videoEditorTuneContrast => 'Contrast';

  @override
  String get videoEditorTuneSaturation => 'Saturation';

  @override
  String get videoEditorTuneExposure => 'Exposure';

  @override
  String get videoEditorTuneHue => 'Hue';

  @override
  String get videoEditorTuneTemperature => 'Temperature';

  @override
  String get videoEditorTuneTint => 'Tint';

  @override
  String get videoEditorTuneFade => 'Fade';

  @override
  String get videoEditorTuneHighlights => 'Highlights';

  @override
  String get videoEditorTuneShadows => 'Shadows';

  @override
  String get videoEditorTuneVibrance => 'Vibrance';

  @override
  String get videoEditorTuneSharpen => 'Sharpen';

  @override
  String get videoEditorTuneColor => 'Color';

  @override
  String get videoEditorTuneCurve => 'Curve';

  @override
  String get videoEditorTuneLightness => 'Lightness';

  @override
  String get videoEditorTuneColorRed => 'Red';

  @override
  String get videoEditorTuneColorOrange => 'Orange';

  @override
  String get videoEditorTuneColorYellow => 'Yellow';

  @override
  String get videoEditorTuneColorGreen => 'Green';

  @override
  String get videoEditorTuneColorAqua => 'Aqua';

  @override
  String get videoEditorTuneColorBlue => 'Blue';

  @override
  String get videoEditorTuneColorPurple => 'Purple';

  @override
  String get videoEditorTuneColorMagenta => 'Magenta';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => 'Blacks';

  @override
  String get videoEditorTuneCurveMidtones => 'Midtones';

  @override
  String get videoEditorTuneCurveWhites => 'Whites';

  @override
  String get videoEditorTuneChanged => 'Changed';

  @override
  String get videoEditorAudioLabel => 'Audio';

  @override
  String get videoEditorAddTitle => 'Add';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'Open Library';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'Open audio editor';

  @override
  String get videoEditorCaptionsLabel => 'Captions';

  @override
  String get videoEditorOpenCaptionsSemanticLabel => 'Open captions editor';

  @override
  String get videoEditorCaptionsStyleTab => 'Style';

  @override
  String get videoEditorCaptionsCcOnly => 'CC only';

  @override
  String get videoEditorCaptionsCcOnlyHint =>
      'Viewers can turn the captions on and off.';

  @override
  String get videoEditorCaptionsBurnedInHint =>
      'The captions are part of the video and always visible.';

  @override
  String get videoEditorCaptionsCueStart => 'Start';

  @override
  String get videoEditorCaptionsCueEnd => 'End';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel =>
      'Position in the video';

  @override
  String get videoEditorCaptionsPresetCustom => 'Custom';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'Custom style';

  @override
  String get videoEditorCaptionsCustomApply => 'Apply';

  @override
  String get videoEditorCaptionsCustomFont => 'Font';

  @override
  String get videoEditorCaptionsCustomTextColor => 'Text color';

  @override
  String get videoEditorCaptionsCustomBackground => 'Background';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => 'Background color';

  @override
  String get videoEditorCaptionsCustomHighlightColor => 'Highlight color';

  @override
  String get videoEditorCaptionsCustomAnimation => 'Animation';

  @override
  String get videoEditorCaptionsAnimationNone => 'None';

  @override
  String get videoEditorCaptionsAnimationFade => 'Fade';

  @override
  String get videoEditorCaptionsAnimationPop => 'Pop';

  @override
  String get videoEditorCaptionsAnimationSpring => 'Spring';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'Karaoke';

  @override
  String get videoEditorCaptionsEditTitle => 'Captions';

  @override
  String get videoEditorCaptionsGeneratingTitle => 'Listening for speech…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle =>
      'Turning your audio into caption suggestions.';

  @override
  String get videoEditorCaptionsReadyAnnouncement => 'Captions are ready';

  @override
  String get videoEditorCaptionsNoSpeechTitle => 'We couldn\'t hear any speech';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle =>
      'You can still write captions yourself.';

  @override
  String get videoEditorCaptionsUnavailableTitle =>
      'Speech recognition isn\'t available on this device';

  @override
  String get videoEditorCaptionsUnavailableSubtitle =>
      'You can write captions yourself.';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle =>
      'Speech recognition isn\'t allowed';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      'Enable it in Settings or write captions yourself.';

  @override
  String get videoEditorCaptionsFailedTitle =>
      'Transcription didn\'t work this time';

  @override
  String get videoEditorCaptionsFailedSubtitle =>
      'You can write captions yourself.';

  @override
  String get videoEditorCaptionsStartEmptyButton => 'Write captions myself';

  @override
  String get videoEditorCaptionsAddCue => 'Add caption';

  @override
  String get videoEditorCaptionsCueTextHint => 'Caption text';

  @override
  String get videoEditorCaptionsDeleteTrack => 'Remove all captions';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle => 'Remove captions?';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'All caption text and timing will be gone.';

  @override
  String get videoEditorCaptionsCloseSemanticLabel => 'Close captions editor';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => 'Confirm captions';

  @override
  String get videoEditorCaptionsPresetTitle => 'Caption style';

  @override
  String get videoEditorCaptionsPresetSaved => 'Saved';

  @override
  String get videoEditorCaptionsSavedStylesTitle => 'Saved styles';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent => 'Save current style';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'Nothing saved yet. Dial in a custom style, save it here, and reuse the look in your next video.';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed =>
      'Couldn\'t load your saved styles.';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'Style name';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'Save style';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => 'Save';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle => 'Rename style';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => 'Rename';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'Captions already using this style keep their look.';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return 'Apply $name';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return 'More options for $name';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return 'Drag to reorder $name';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return 'Saved as “$name”';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed =>
      'Couldn\'t save the style.';

  @override
  String get videoEditorTitleStylesLabel => 'Styles';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel =>
      'Saved styles for this text';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'Nothing saved yet. Style your text the way you like it, save it here, and reuse the look in your next video.';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'Text already using this style keeps its look.';

  @override
  String get videoEditorEffectStylesTitle => 'Effect styles';

  @override
  String get videoEditorEffectStylesReadyMade => 'Ready-made';

  @override
  String get videoEditorEffectStyleHomeVideo => 'Home Video';

  @override
  String get videoEditorEffectStyleSilentMovie => 'Silent Movie';

  @override
  String get videoEditorEffectStyleDaydream => 'Daydream';

  @override
  String get videoEditorEffectStyleSummerEvening => 'Summer Evening';

  @override
  String get videoEditorEffectStyleClubNight => 'Club Night';

  @override
  String get videoEditorEffectStyleNeonRain => 'Neon Rain';

  @override
  String get videoEditorEffectStyleHauntedNight => 'Haunted Night';

  @override
  String get videoEditorEffectStyleComicAction => 'Comic Action';

  @override
  String get videoEditorEffectStylesSaveCurrent => 'Save this video\'s effects';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'Applying a style replaces this video\'s effects. Undo brings them back.';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'Add an effect to this video first, then save the look here.';

  @override
  String get videoEditorEffectStylesEmpty =>
      'Nothing saved yet. Save your mix of effects here and give your next video the same look in one tap.';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'Videos already using this style keep their effects.';

  @override
  String get videoEditorCaptionsPresetClassic => 'Classic';

  @override
  String get videoEditorCaptionsPresetKaraoke => 'Karaoke';

  @override
  String get videoEditorCaptionsPresetPop => 'Pop';

  @override
  String get videoEditorCaptionsPresetZoom => 'Zoom';

  @override
  String get videoEditorCaptionsPresetSpring => 'Spring';

  @override
  String get videoEditorCaptionsPresetMono => 'Mono';

  @override
  String get videoEditorCaptionsPresetHeadline => 'Headline';

  @override
  String get videoEditorCaptionsPresetTypewriter => 'Typewriter';

  @override
  String get videoEditorCaptionsPresetMarker => 'Marker';

  @override
  String get videoEditorCaptionsPresetScript => 'Script';

  @override
  String get videoEditorCaptionsPresetRetro => 'Retro';

  @override
  String get videoEditorCaptionsPresetElegant => 'Elegant';

  @override
  String get videoEditorCaptionsPresetBubble => 'Bubble';

  @override
  String get videoEditorCaptionsPresetNeon => 'Neon';

  @override
  String get videoEditorCaptionsPresetBold => 'Bold';

  @override
  String get videoEditorCaptionsPresetDreamy => 'Dreamy';

  @override
  String get videoEditorCaptionsPresetOcean => 'Ocean';

  @override
  String get videoEditorCaptionsPresetSunny => 'Sunny';

  @override
  String get videoEditorCaptionsPresetHandwritten => 'Handwritten';

  @override
  String get videoEditorCaptionsPresetSerif => 'Serif';

  @override
  String get videoEditorCaptionsPresetStamp => 'Stamp';

  @override
  String get videoEditorCaptionsPresetOutline => 'Outline';

  @override
  String get videoEditorCaptionsPresetSpotlight => 'Spotlight';

  @override
  String get videoEditorCaptionsPresetHype => 'Hype';

  @override
  String get videoEditorCaptionsPresetMinimal => 'Minimal';

  @override
  String get videoEditorCaptionsPresetHighlighter => 'Highlighter';

  @override
  String get videoEditorCaptionsPresetGlow => 'Glow';

  @override
  String get videoEditorCaptionsPresetComic => 'Comic';

  @override
  String get videoEditorCaptionsPresetCandy => 'Candy';

  @override
  String get videoEditorCaptionsPresetArcade => 'Arcade';

  @override
  String get videoEditorCaptionsPresetCinema => 'Cinema';

  @override
  String get videoEditorCaptionsPresetWordBox => 'Word box';

  @override
  String get videoEditorCaptionsPresetWordPop => 'Word pop';

  @override
  String get videoEditorCaptionsPresetSingAlong => 'Sing-along';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'Teleprompter';

  @override
  String get videoEditorCaptionsPresetOneWord => 'One word';

  @override
  String get videoEditorCaptionsPresetTyping => 'Typing';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'Cinema yellow';

  @override
  String get videoEditorCaptionsPresetTerminal => 'Terminal';

  @override
  String get videoEditorOpenTextSemanticLabel => 'Open text editor';

  @override
  String get videoEditorOpenDrawSemanticLabel => 'Open draw editor';

  @override
  String get videoEditorOpenBlurSemanticLabel =>
      'Blur or pixelate part of the video';

  @override
  String get videoEditorOpenFilterSemanticLabel => 'Open filter editor';

  @override
  String get videoEditorOpenStickerSemanticLabel => 'Open sticker editor';

  @override
  String get videoEditorAudioVisualizerLabel => 'Visualizer';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      'Add a visualizer that moves with the sound';

  @override
  String get videoEditorAudioVisualizerColorLabel => 'Visualizer color';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'Bars';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'Mirror';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'Wave';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'Circle';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'Voice';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'Blocks';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'Blob';

  @override
  String get videoEditorAudioVisualizerAdd => 'Add visualizer';

  @override
  String get videoEditorAudioVisualizerDensityLabel => 'Density';

  @override
  String get videoEditorAudioVisualizerDensityFewer => 'Fewer';

  @override
  String get videoEditorAudioVisualizerDensityMore => 'More';

  @override
  String get videoEditorAudioVisualizerReactionLabel => 'Reaction';

  @override
  String get videoEditorAudioVisualizerReactionCalm => 'Calm';

  @override
  String get videoEditorAudioVisualizerReactionLively => 'Lively';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'Bar width';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => 'Thin';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => 'Wide';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'Sample beat';

  @override
  String get videoEditorSaveDraftTitle => 'Save your draft?';

  @override
  String get videoEditorSaveDraftSubtitle =>
      'Keep your edits for later, or discard them and leave the editor.';

  @override
  String get videoEditorSaveDraftButton => 'Save draft';

  @override
  String get videoEditorDiscardChangesButton => 'Discard changes';

  @override
  String get videoEditorKeepEditingButton => 'Keep editing';

  @override
  String get videoEditorDeleteLayerDropZone => 'Delete layer drop zone';

  @override
  String get videoEditorReleaseToDeleteLayer => 'Release to delete layer';

  @override
  String get videoEditorDoneLabel => 'Done';

  @override
  String get videoEditorPlayPauseSemanticLabel => 'Play or pause video';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return 'Split position invalid. Both clips must be at least ${minDurationMs}ms long.';
  }

  @override
  String get videoEditorSaveSelectedClip => 'Save selected clip';

  @override
  String get videoEditorSaveClip => 'Save clip';

  @override
  String get videoEditorClipSavedSuccess => 'Clip saved to library';

  @override
  String get videoEditorClipSaveFailed => 'Failed to save clip';

  @override
  String get videoEditorColorPickerSemanticLabel => 'Color picker';

  @override
  String get videoEditorUndoSemanticLabel => 'Undo';

  @override
  String get videoEditorRedoSemanticLabel => 'Redo';

  @override
  String get videoEditorTextColorSemanticLabel => 'Text color';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'Text alignment';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'Text background';

  @override
  String get videoEditorTextDontWrap => 'Don\'t wrap';

  @override
  String get videoEditorTextWrapAtEdges => 'Wrap at edges';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'Text style';

  @override
  String get videoEditorTextOutline => 'Outline';

  @override
  String get videoEditorTextOutlineThickness => 'Outline thickness';

  @override
  String get videoEditorTextOutlineColor => 'Outline color';

  @override
  String get videoEditorTextShadow => 'Shadow';

  @override
  String get videoEditorTextShadowStrength => 'Shadow strength';

  @override
  String get videoEditorTextShadowColor => 'Shadow color';

  @override
  String get videoEditorTextLook => 'Effect';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'Shine';

  @override
  String get videoEditorTextLookHollow => 'Hollow';

  @override
  String get videoEditorTextLookChrome => 'Chrome';

  @override
  String get videoEditorTextLookBreathe => 'Breathe';

  @override
  String get videoEditorTextLookEclipse => 'Eclipse';

  @override
  String get videoEditorTextLookOnFire => 'On fire';

  @override
  String get videoEditorTextLookGold => 'Gold';

  @override
  String get videoEditorTextLookFillUp => 'Fill up';

  @override
  String get videoEditorTextLookDrip => 'Drip';

  @override
  String get videoEditorTextLookPixel => 'Pixel';

  @override
  String get videoEditorTextLookJelly => 'Jelly';

  @override
  String get videoEditorTextLookZoomTrail => 'Zoom trail';

  @override
  String get videoEditorTextLookSnowedIn => 'Snowed in';

  @override
  String get videoEditorTextLookDancing => 'Dancing';

  @override
  String get videoEditorTextLookScramble => 'Scramble';

  @override
  String get videoEditorTextLookLava => 'Lava';

  @override
  String get videoEditorTextLookCodeRain => 'Code rain';

  @override
  String get videoEditorTextLookSplitFlap => 'Split flap';

  @override
  String get videoEditorTextLookEarthquake => 'Earthquake';

  @override
  String get videoEditorTextLookShatter => 'Shatter';

  @override
  String get videoEditorTextLookCoinFlip => 'Coin flip';

  @override
  String get videoEditorTextLookDomino => 'Domino';

  @override
  String get videoEditorTextLookOnStrings => 'On strings';

  @override
  String get videoEditorTextLookRansomNote => 'Ransom note';

  @override
  String get videoEditorTextLookMagnifier => 'Magnifier';

  @override
  String get videoEditorTextLookLeopard => 'Leopard';

  @override
  String get videoEditorTextLookDiscoBall => 'Disco ball';

  @override
  String get videoEditorTextLookSprayPaint => 'Spray paint';

  @override
  String get videoEditorTextLookSynthwave => 'Synthwave';

  @override
  String get videoEditorTextLookTumble => 'Tumble';

  @override
  String get videoEditorTextLookBlownAway => 'Blown away';

  @override
  String get videoEditorTextLookGooglyEyes => 'Googly eyes';

  @override
  String get videoEditorTextLookLittleLegs => 'Little legs';

  @override
  String get videoEditorTextLookRedacted => 'Redacted';

  @override
  String get videoEditorTextLookClouds => 'Clouds';

  @override
  String get videoEditorTextLookWordTiles => 'Word tiles';

  @override
  String get videoEditorTextLookSparkler => 'Sparkler';

  @override
  String get videoEditorTextLookContourLines => 'Contour lines';

  @override
  String get videoEditorTextLookSlotMachine => 'Slot machine';

  @override
  String get videoEditorTextLookPopcorn => 'Popcorn';

  @override
  String get videoEditorTextLookWhirlwind => 'Whirlwind';

  @override
  String get videoEditorTextLookParachutes => 'Parachutes';

  @override
  String get videoEditorTextLookStrength => 'Effect strength';

  @override
  String get videoEditorTextLineHeight => 'Line height';

  @override
  String get videoEditorTextLetterSpacing => 'Letter spacing';

  @override
  String get videoEditorTextBold => 'Bold';

  @override
  String get videoEditorTextItalic => 'Italic';

  @override
  String get videoEditorTextUnderline => 'Underline';

  @override
  String get videoEditorTextStrikethrough => 'Strikethrough';

  @override
  String get videoEditorTextUppercase => 'All caps';

  @override
  String get videoEditorTextCurve => 'Curve';

  @override
  String get videoEditorTextStyleFormat => 'Format';

  @override
  String get videoEditorTextThickness => 'Thickness';

  @override
  String get videoEditorTextStrength => 'Strength';

  @override
  String get videoEditorTextStyleInUse => 'In use';

  @override
  String get videoEditorTextFillSolid => 'Solid';

  @override
  String get videoEditorTextFillGradient => 'Gradient';

  @override
  String get videoEditorTextGradientPresets => 'Presets';

  @override
  String get videoEditorTextGradientColors => 'Colors';

  @override
  String get videoEditorTextGradientAddColor => 'Add color';

  @override
  String get videoEditorTextGradientRemoveColor => 'Remove last color';

  @override
  String get videoEditorTextGradientSunset => 'Sunset';

  @override
  String get videoEditorTextGradientOcean => 'Ocean';

  @override
  String get videoEditorTextGradientRainbow => 'Rainbow';

  @override
  String get videoEditorTextGradientMint => 'Mint';

  @override
  String get videoEditorTextGradientCandy => 'Candy';

  @override
  String get videoEditorTextGradientAurora => 'Aurora';

  @override
  String get videoEditorTextGradientLeftToRight => 'Left to right';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight =>
      'Top left to bottom right';

  @override
  String get videoEditorTextGradientTopToBottom => 'Top to bottom';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft =>
      'Top right to bottom left';

  @override
  String get videoEditorTextGradientRightToLeft => 'Right to left';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft =>
      'Bottom right to top left';

  @override
  String get videoEditorTextGradientBottomToTop => 'Bottom to top';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight =>
      'Bottom left to top right';

  @override
  String get videoEditorFontSemanticLabel => 'Font';

  @override
  String get videoEditorFontCategorySans => 'Sans serif';

  @override
  String get videoEditorFontCategoryHeadline => 'Headline';

  @override
  String get videoEditorFontCategoryScript => 'Script & handwriting';

  @override
  String get videoEditorFontCategorySerif => 'Serif';

  @override
  String get videoEditorFontCategoryEffect => 'Outline & effect';

  @override
  String get videoEditorFontCategoryMono => 'Mono & tech';

  @override
  String get videoEditorFontCategoryThemed => 'Themed';

  @override
  String get videoEditorFontCategoryOtherScripts => 'Other scripts';

  @override
  String get videoEditorStickerCategoryParty => 'Party & Music';

  @override
  String get videoEditorStickerCategoryHands => 'Hands & Faces';

  @override
  String get videoEditorStickerCategoryRetro => 'Retro & Tech';

  @override
  String get videoEditorStickerCategoryTravel => 'Sport & Travel';

  @override
  String get videoEditorStickerCategorySigns => 'Signs';

  @override
  String get videoEditorStickerCategoryEveryday => 'Everyday & Beauty';

  @override
  String get videoEditorNoStickersFound => 'No stickers found';

  @override
  String get videoEditorNoStickersAvailable => 'No stickers available';

  @override
  String get videoEditorFailedLoadStickers => 'Failed to load stickers';

  @override
  String get videoEditorVoiceOverLabel => 'Voice over';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return 'Recording $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel => 'Record a voice over';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel => 'Start recording';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => 'Stop recording';

  @override
  String get videoEditorVoiceOverHint =>
      'Tap to record. Add as many takes as you like.';

  @override
  String get videoEditorCensorHint => 'Drag over what you want to hide.';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recordings',
      one: '1 recording',
      zero: 'No recordings yet',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => 'Delete last recording';

  @override
  String get videoEditorVoiceOverPermissionTitle => 'Microphone access needed';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'Allow microphone access to record a voice over.';

  @override
  String get videoEditorVoiceOverOpenSettings => 'Open settings';

  @override
  String get videoEditorVoiceOverRecordingStarted => 'Recording started';

  @override
  String get videoEditorVoiceOverRecordingSaved => 'Recording saved';

  @override
  String get videoEditorVoiceOverTooLong =>
      'Recording is longer than your video';

  @override
  String get videoEditorPlaySemanticLabel => 'Play';

  @override
  String get videoEditorPauseSemanticLabel => 'Pause';

  @override
  String get videoEditorVolumeSemanticLabel => 'Adjust volume';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return 'Volume $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => 'Slide to adjust';

  @override
  String get videoEditorDetachLabel => 'Detach';

  @override
  String get videoEditorDetachSemanticLabel =>
      'Detach the selected clip from the timeline';

  @override
  String get videoEditorDetachTitle => 'Detach clip';

  @override
  String get videoEditorDetachDescription =>
      'The clip moves onto the canvas, where you can place it anywhere. What takes its place on the timeline?';

  @override
  String get videoEditorDetachReplaceRemove => 'Nothing';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'Close the gap — everything after it starts earlier.';

  @override
  String get videoEditorDetachReplaceColor => 'Color';

  @override
  String get videoEditorDetachReplaceColorDetail =>
      'Hold a solid color for as long as the clip ran.';

  @override
  String get videoEditorDetachReplaceImage => 'Photo';

  @override
  String get videoEditorDetachReplaceImageDetail =>
      'Shoot a still to hold in its place.';

  @override
  String get videoEditorDetachedClipLabel => 'Detached clip';

  @override
  String get videoEditorDetachProgressLabel => 'Detaching your clip…';

  @override
  String get videoEditorDetachFailed =>
      'Couldn\'t detach that clip. Your timeline is unchanged.';

  @override
  String get videoEditorFreezeFrameLabel => 'Freeze';

  @override
  String get videoEditorFreezeFrameSemanticLabel =>
      'Freeze the frame under the playhead';

  @override
  String get videoEditorFreezeFrameProgressLabel => 'Freezing the frame…';

  @override
  String get videoEditorFreezeFrameFailed =>
      'Couldn\'t freeze that frame. Your timeline is unchanged.';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'Move the playhead onto the selected clip to freeze a frame.';

  @override
  String get videoEditorDetachImagePickFailed => 'Couldn\'t load that photo.';

  @override
  String get videoEditorReattachLabel => 'Back to timeline';

  @override
  String get videoEditorReattachSemanticLabel =>
      'Put the selected clip back on the timeline';

  @override
  String get videoEditorBackdropLabel => 'Backdrop';

  @override
  String get videoEditorBackdropSemanticLabel =>
      'Change the backdrop filling this slot';

  @override
  String get videoEditorBackdropTitle => 'Change backdrop';

  @override
  String get videoEditorBackdropDescription =>
      'This slot holds a still for as long as the clip you detached ran. What should it show?';

  @override
  String get videoEditorBackdropColorDetail =>
      'Pick a solid color, or adjust the one that\'s there.';

  @override
  String get videoEditorBackdropImageDetail =>
      'Shoot a new still to hold the slot.';

  @override
  String get videoEditorBackdropProgressLabel => 'Changing the backdrop…';

  @override
  String get videoEditorBackdropFailed =>
      'Couldn\'t change that backdrop. The slot still holds the one it had.';

  @override
  String get videoEditorChromaKeyLabel => 'Color mask';

  @override
  String get videoEditorChromaKeyTitle => 'Color mask';

  @override
  String get videoEditorChromaKeySemanticLabel =>
      'Set up a color mask for this clip';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel =>
      'Discard color mask changes';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel => 'Apply the color mask';

  @override
  String get videoEditorOpacityLabel => 'Opacity';

  @override
  String get videoEditorOpacitySemanticLabel =>
      'Set how see-through the selected layer is';

  @override
  String get videoEditorBlendLabel => 'Blend';

  @override
  String get videoEditorBlendSemanticLabel =>
      'Mix the selected layer with the video beneath it';

  @override
  String get videoEditorBlendModeNormal => 'Normal';

  @override
  String get videoEditorBlendModeMultiply => 'Multiply';

  @override
  String get videoEditorBlendModeScreen => 'Screen';

  @override
  String get videoEditorBlendModeOverlay => 'Overlay';

  @override
  String get videoEditorBlendModeSoftLight => 'Soft light';

  @override
  String get videoEditorBlendModeDarken => 'Darken';

  @override
  String get videoEditorBlendModeLighten => 'Lighten';

  @override
  String get videoEditorBlendModeAdd => 'Add';

  @override
  String get videoEditorBlendModeDifference => 'Difference';

  @override
  String get videoEditorShapeMaskLabel => 'Shape mask';

  @override
  String get videoEditorShapeMaskSemanticLabel =>
      'Show the selected item inside a shape';

  @override
  String get videoEditorShapeMaskHint =>
      'Drag to move the shape. Pinch to resize or turn it, or drag a handle to stretch it.';

  @override
  String get videoEditorShapeMaskNone => 'None';

  @override
  String get videoEditorShapeMaskCustom => 'Custom';

  @override
  String get videoEditorShapeMaskDrawHint =>
      'Tap to place points around the area.';

  @override
  String get videoEditorShapeMaskCloseHint =>
      'Tap the first point to close the shape.';

  @override
  String get videoEditorShapeMaskPointsHint =>
      'Drag points to move them. Small dots add more.';

  @override
  String get videoEditorShapeMaskDeletePoint => 'Delete point';

  @override
  String get videoEditorShapeMaskCircle => 'Circle';

  @override
  String get videoEditorShapeMaskRectangle => 'Rectangle';

  @override
  String get videoEditorShapeMaskHeart => 'Heart';

  @override
  String get videoEditorShapeMaskStar => 'Star';

  @override
  String get videoEditorShapeMaskTriangle => 'Triangle';

  @override
  String get videoEditorShapeMaskDiamond => 'Diamond';

  @override
  String get videoEditorShapeMaskHexagon => 'Hexagon';

  @override
  String get videoEditorShapeMaskSpeechBubble => 'Bubble';

  @override
  String get videoEditorShapeMaskLinear => 'Linear';

  @override
  String get videoEditorShapeMaskInvert => 'Invert';

  @override
  String get videoEditorShapeMaskSoftnessLabel => 'Softness';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'Sharp';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'Soft';

  @override
  String get videoEditorShapeMaskCornersLabel => 'Corners';

  @override
  String get videoEditorShapeMaskCornersSquare => 'Square';

  @override
  String get videoEditorShapeMaskCornersRound => 'Round';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'Add a keyframe, move the playhead, then open the mask again to move, resize, turn or soften the shape. It glides from keyframe to keyframe.';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel =>
      'Edit shape mask keyframes';

  @override
  String get videoEditorShapeMaskBackgroundLabel => 'Background';

  @override
  String get videoEditorChromaKeyAutoDetect => 'Auto-detect';

  @override
  String get videoEditorChromaKeyPresetGreen => 'Green';

  @override
  String get videoEditorChromaKeyPresetBlue => 'Blue';

  @override
  String get videoEditorChromaKeyScreenColorLabel => 'Color to mask';

  @override
  String get videoEditorChromaKeyAmountLabel => 'Amount';

  @override
  String get videoEditorChromaKeyAmountHint =>
      'How much of the masked color disappears';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'Soft edge';

  @override
  String get videoEditorChromaKeyEdgeHint =>
      'Softens the cutout so hair doesn\'t turn jagged';

  @override
  String get videoEditorChromaKeySpillLabel => 'Remove tint';

  @override
  String get videoEditorChromaKeySpillHint =>
      'Pulls the masked color\'s tint back off your subject';

  @override
  String get videoEditorChromaKeyFineTune => 'Fine-tune';

  @override
  String get videoEditorChromaKeyBackgroundLabel => 'Replace with';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'Nothing';

  @override
  String get videoEditorChromaKeyBackgroundBlack => 'Black';

  @override
  String get videoEditorChromaKeyBackgroundColor => 'Color';

  @override
  String get videoEditorChromaKeyBackgroundImage => 'Photo';

  @override
  String get videoEditorChromaKeyBackgroundVideo => 'Clip';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      'Whatever\'s behind the clip shows through.';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      'Replacing your background? A bold color or an evenly lit white wall works, as long as it fills the frame and you\'re not wearing it.';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      'Couldn\'t find one even color around the edges of the frame. Pick the color by hand instead.';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'Took too long to read the clip. Try Auto-detect again, or pick the color by hand.';

  @override
  String get videoEditorChromaKeyTapToPick =>
      'Tap the color you want to remove';

  @override
  String get videoEditorChromaKeyDetecting => 'Finding the color to remove…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'Pick a clip';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'Your library is empty. Save a clip first, then use it as a background.';

  @override
  String get videoEditorChromaKeyImagePickFailed =>
      'Couldn\'t load that image.';

  @override
  String get videoEditorChromaKeyRemove => 'Remove color mask';

  @override
  String get videoEditorChromaKeyFailed =>
      'Couldn\'t apply the color mask. Your clip is unchanged.';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'Couldn\'t remove the color mask. Your clip is unchanged.';

  @override
  String get videoEditorChromaKeyApplying => 'Applying the color mask…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'This device can\'t show the live preview. Your settings still apply when you export.';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'Clip $index';
  }

  @override
  String get videoEditorDeleteLabel => 'Delete';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel =>
      'Delete selected item';

  @override
  String get videoEditorStopMotionFramesPerImageLabel => 'Frames per image';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count frames',
      one: '1 frame',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => 'Frames';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count frames per image',
      one: '$count frame per image',
    );
    return '$_temp0';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'Stop-motion frame $position of $total';
  }

  @override
  String get videoEditorEditLabel => 'Edit';

  @override
  String get videoEditorEditSelectedItemSemanticLabel => 'Edit selected item';

  @override
  String get videoEditorDuplicateLabel => 'Duplicate';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel =>
      'Duplicate selected item';

  @override
  String get videoEditorCombineLabel => 'Combine';

  @override
  String get videoEditorSeparateLabel => 'Separate';

  @override
  String get videoEditorSeparateDrawingSemanticLabel =>
      'Separate the drawing into its strokes';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      'Combine selected drawings into one layer';

  @override
  String get videoEditorSplitLabel => 'Split';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel => 'Split selected clip';

  @override
  String get videoEditorExtractAudioLabel => 'Extract Audio';

  @override
  String get videoEditorClipAudioTitle => 'Clip Audio';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'Extract audio from clip and mute original';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      'Cannot extract audio: clip is not locally available.';

  @override
  String get videoEditorExtractAudioFailed =>
      'Could not extract audio. Please try again.';

  @override
  String get videoEditorSpeedLabel => 'Speed';

  @override
  String get videoEditorSetClipSpeedSemanticLabel =>
      'Set playback speed for selected clip';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel =>
      'Set playback speed for selected sound';

  @override
  String get videoEditorReverseLabel => 'Reverse';

  @override
  String get videoEditorReverseClipSemanticLabel =>
      'Toggle reverse playback for selected clip';

  @override
  String get videoEditorReverseProgressLabel =>
      'One moment, we\'re reversing your clip';

  @override
  String get videoEditorTransformLabel => 'Transform';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      'Crop, rotate, or flip selected clip';

  @override
  String get videoEditorTransformProgressLabel =>
      'One moment, we\'re transforming your clip';

  @override
  String get videoEditorTransformFailed =>
      'Could not transform clip. Please try again.';

  @override
  String get videoEditorTransformNoLocalFile =>
      'Cannot transform: clip is not locally available.';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      'Crop, rotate, or flip selected frame';

  @override
  String get videoEditorTransformFrameProgressLabel =>
      'One moment, we\'re transforming your frame';

  @override
  String get videoEditorTransformFrameFailed =>
      'Could not transform frame. Please try again.';

  @override
  String get videoEditorTransformRotateLabel => 'Rotate';

  @override
  String get videoEditorTransformFlipLabel => 'Flip';

  @override
  String get videoEditorTransformResetLabel => 'Reset';

  @override
  String get videoEditorTransformApplySemanticLabel => 'Apply transform';

  @override
  String get videoEditorTransformCancelSemanticLabel => 'Cancel transform';

  @override
  String get videoEditorTransformPlayLabel => 'Play';

  @override
  String get videoEditorTransformPauseLabel => 'Pause';

  @override
  String get videoEditorReverseNoLocalFile =>
      'Cannot reverse: clip is not locally available.';

  @override
  String get videoEditorReverseFailed =>
      'Could not reverse clip. Please try again.';

  @override
  String get videoEditorBoomerangLabel => 'Boomerang';

  @override
  String get videoEditorBoomerangClipSemanticLabel =>
      'Toggle boomerang for selected clip';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      'Turn selected clips into one boomerang';

  @override
  String get videoEditorBoomerangProgressLabel =>
      'One moment, we\'re making your boomerang';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'A boomerang plays your footage twice. Trim it to $seconds s or less first.';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'Cannot make a boomerang: clip is not locally available.';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      'The original footage is gone, so this clip stays a boomerang.';

  @override
  String get videoEditorBoomerangFailed =>
      'Could not make a boomerang. Please try again.';

  @override
  String get videoEditorStabilizeLabel => 'Stabilize';

  @override
  String get videoEditorStabilizeSemanticLabel =>
      'Toggle stabilization for selected clip';

  @override
  String get videoEditorStabilizeProgressLabel =>
      'One moment, we\'re steadying your clip';

  @override
  String get videoEditorStabilizeZoomHint =>
      'Zooms in slightly to steady the shot.';

  @override
  String get videoEditorUnstabilizeProgressLabel =>
      'One moment, we\'re bringing back the original';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      'Cannot stabilize: clip is not locally available.';

  @override
  String get videoEditorStabilizeFailed =>
      'Could not stabilize clip. Please try again.';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      'The original footage is gone, so this clip stays stabilized.';

  @override
  String get videoEditorUnstabilizeFailed =>
      'Could not turn off stabilization. Please try again.';

  @override
  String get videoEditorSpeedSheetTitle => 'Clip Speed';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'Sound Speed';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return 'Speed $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => 'Constant';

  @override
  String get videoEditorSpeedModeCurve => 'Curve';

  @override
  String get videoEditorSpeedSmoothTitle => 'Smooth slow-mo';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'Blends frames so slow motion flows. Fast moves can leave ghosts.';

  @override
  String get videoEditorSpeedSmoothUnavailable =>
      'Slow the clip below 1× to smooth it.';

  @override
  String get videoEditorSpeedCurveCustom => 'Custom';

  @override
  String get videoEditorSpeedCurveMontage => 'Montage';

  @override
  String get videoEditorSpeedCurveHero => 'Hero';

  @override
  String get videoEditorSpeedCurveBullet => 'Bullet';

  @override
  String get videoEditorSpeedCurveFlashIn => 'Flash in';

  @override
  String get videoEditorSpeedCurveFlashOut => 'Flash out';

  @override
  String get videoEditorSpeedCurveHint =>
      'Drag a point up to speed up, down to slow down';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return 'Speed point $index of $total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return 'Plays for ${seconds}s';
  }

  @override
  String get videoEditorFadeLabel => 'Fade';

  @override
  String get videoEditorFadeSoundSemanticLabel =>
      'Fade the selected sound in and out';

  @override
  String get videoEditorFadeEffectSemanticLabel =>
      'Fade the selected effect in and out';

  @override
  String get videoEditorFadeSheetTitle => 'Fade in & out';

  @override
  String get videoEditorFadeInLabel => 'Fade in';

  @override
  String get videoEditorFadeOutLabel => 'Fade out';

  @override
  String get videoEditorDuckingLabel => 'Ducking';

  @override
  String get videoEditorDuckingSemanticLabel =>
      'Lower the selected sound while someone talks';

  @override
  String get videoEditorFitClipsLabel => 'Fit clips';

  @override
  String get videoEditorFitClipsSemanticLabel => 'Fit the clips to this sound';

  @override
  String get videoEditorUnlockClipsSemanticLabel =>
      'Unlock the clips from this sound';

  @override
  String get videoEditorClipsFitToSound =>
      'Clips fit the sound. Trim one and the others adjust.';

  @override
  String get videoEditorClipsUnlockedFromSound =>
      'Clips unlocked from the sound.';

  @override
  String get videoEditorClipsCannotFitSound =>
      'Too many clips to fit this sound.';

  @override
  String get videoEditorSoundLockedSemanticLabel =>
      'Clips locked to this sound';

  @override
  String get videoEditorDuckingSheetTitle => 'Make room for voices';

  @override
  String get videoEditorDuckingSwitchLabel => 'Lower while someone talks';

  @override
  String get videoEditorDuckingDescription =>
      'Gets quieter whenever the voice-over talks, then comes back up.';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'Record a voice-over and this sound gets quieter whenever you talk.';

  @override
  String get videoEditorDuckingStrengthLabel => 'How much quieter';

  @override
  String get videoEditorVoiceEffectLabel => 'Voice';

  @override
  String get videoEditorVoiceEffectSemanticLabel =>
      'Add a voice effect to the selected sound';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'Voice effects';

  @override
  String get videoEditorVoiceEffectOriginal => 'Original';

  @override
  String get videoEditorVoiceEffectHighPitch => 'Chipmunk';

  @override
  String get videoEditorVoiceEffectLowPitch => 'Deep';

  @override
  String get videoEditorVoiceEffectRobot => 'Robot';

  @override
  String get videoEditorVoiceEffectEcho => 'Echo';

  @override
  String get videoEditorVoiceEffectReverb => 'Reverb';

  @override
  String get videoEditorVoiceEffectTelephone => 'Phone';

  @override
  String get videoEditorVoiceEffectMegaphone => 'Megaphone';

  @override
  String get videoEditorVoiceEffectUnderwater => 'Underwater';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'Slowed + reverb';

  @override
  String get videoEditorVoiceEffectPitch => 'Pitch';

  @override
  String get videoEditorVoiceEffectOriginalDescription =>
      'Just as it was recorded';

  @override
  String get videoEditorVoiceEffectHighPitchDescription => 'High and squeaky';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => 'Low and mighty';

  @override
  String get videoEditorVoiceEffectRobotDescription => 'Flat and metallic';

  @override
  String get videoEditorVoiceEffectEchoDescription =>
      'Bounces back, again and again';

  @override
  String get videoEditorVoiceEffectReverbDescription =>
      'Rings out like in a big hall';

  @override
  String get videoEditorVoiceEffectTelephoneDescription =>
      'Thin, like on an old phone';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription => 'Loud and scratchy';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription =>
      'Muffled and wobbly';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription =>
      'Slow, low and dreamy';

  @override
  String get videoEditorVoiceEffectLessNoise => 'Less noise';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'Cuts hiss, fans and room noise';

  @override
  String get videoEditorVoiceEffectApplying => 'Applying the voice effect';

  @override
  String get videoEditorVoiceEffectFailed =>
      'Couldn\'t change the voice. Try again.';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel =>
      'Change the bass, mids and treble of the selected clip';

  @override
  String get videoEditorEqualizerSoundSemanticLabel =>
      'Change the bass, mids and treble of the selected sound';

  @override
  String get videoEditorEqualizerSheetTitle => 'Equalizer';

  @override
  String get videoEditorEqualizerVoice => 'Clear voice';

  @override
  String get videoEditorEqualizerBassy => 'Bassy';

  @override
  String get videoEditorEqualizerBright => 'Bright';

  @override
  String videoEditorEqualizerGainValue(String gain) {
    return '$gain dB';
  }

  @override
  String videoEditorEqualizerHertz(String frequency) {
    return '$frequency Hz';
  }

  @override
  String videoEditorEqualizerKilohertz(String frequency) {
    return '$frequency kHz';
  }

  @override
  String videoEditorEqualizerKilohertzShort(String frequency) {
    return '${frequency}k';
  }

  @override
  String get videoEditorEqualizerCurveHint => 'Drag a point up or down';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return 'Lower $frequency';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return 'Raise $frequency';
  }

  @override
  String get videoEditorTransitionSheetTitle => 'Transition';

  @override
  String get videoEditorTransitionNone => 'None';

  @override
  String get videoEditorTransitionDissolve => 'Dissolve';

  @override
  String get videoEditorTransitionFadeToBlack => 'Fade to black';

  @override
  String get videoEditorTransitionFadeToWhite => 'Fade to white';

  @override
  String get videoEditorTransitionSlide => 'Slide';

  @override
  String get videoEditorTransitionPush => 'Push';

  @override
  String get videoEditorTransitionWipe => 'Wipe';

  @override
  String get videoEditorTransitionZoomIn => 'Zoom in';

  @override
  String get videoEditorTransitionZoomOut => 'Zoom out';

  @override
  String get videoEditorTransitionSpin => 'Spin';

  @override
  String get videoEditorTransitionWhipPan => 'Whip pan';

  @override
  String get videoEditorTransitionBlur => 'Blur';

  @override
  String get videoEditorTransitionGlitch => 'Glitch';

  @override
  String get videoEditorTransitionFlash => 'Flash';

  @override
  String get videoEditorTransitionIris => 'Iris';

  @override
  String get videoEditorTransitionStretch => 'Stretch';

  @override
  String get videoEditorTransitionLightLeak => 'Light leak';

  @override
  String get videoEditorTransitionClockWipe => 'Clock wipe';

  @override
  String get videoEditorTransitionDiagonalWipe => 'Diagonal wipe';

  @override
  String get videoEditorTransitionFlip => 'Flip';

  @override
  String get videoEditorTransitionCube => 'Cube';

  @override
  String get videoEditorTransitionInk => 'Ink';

  @override
  String get videoEditorTransitionGlass => 'Broken Glass';

  @override
  String get videoEditorTransitionWave => 'Water Wave';

  @override
  String get videoEditorTransitionSmoke => 'Smoke';

  @override
  String get videoEditorTransitionButtonSemanticLabel => 'Edit transition';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'Loop transition';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel =>
      'Edit loop transition';

  @override
  String get videoEditorTransitionDuration => 'Duration';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      'Shortened to avoid overlapping the neighbouring transition.';

  @override
  String get videoEditorTransitionCurve => 'Curve';

  @override
  String get videoEditorTransitionDirection => 'Direction';

  @override
  String get videoEditorTransitionDirectionLeft => 'Left';

  @override
  String get videoEditorTransitionDirectionRight => 'Right';

  @override
  String get videoEditorTransitionDirectionUp => 'Up';

  @override
  String get videoEditorTransitionDirectionDown => 'Down';

  @override
  String get videoEditorTransitionDirectionUpLeft => 'Up and left';

  @override
  String get videoEditorTransitionDirectionUpRight => 'Up and right';

  @override
  String get videoEditorTransitionDirectionDownLeft => 'Down and left';

  @override
  String get videoEditorTransitionDirectionDownRight => 'Down and right';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return 'Easing curve $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'Animation';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel =>
      'Edit layer animation';

  @override
  String get videoEditorKeyframeAdd => 'Add keyframe';

  @override
  String get videoEditorKeyframeRemove => 'Remove keyframe';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return 'Go to keyframe at $time';
  }

  @override
  String get videoEditorKeyframesLabel => 'Keyframes';

  @override
  String get videoEditorKeyframesButtonSemanticLabel => 'Edit layer keyframes';

  @override
  String get videoEditorKeyframesHint =>
      'Add a keyframe, move the playhead, then move, resize or turn the layer. It glides from keyframe to keyframe.';

  @override
  String get videoEditorClipKeyframesHint =>
      'Add a keyframe, move the playhead, then drag, pinch or turn the video. It glides from keyframe to keyframe.';

  @override
  String get videoEditorClipKeyframesSemanticLabel =>
      'Pan, zoom and turn the clip';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel =>
      'Playhead in the clip';

  @override
  String get videoEditorTrackLabel => 'Track';

  @override
  String get videoEditorTrackButtonSemanticLabel =>
      'Make the layer follow something that moves';

  @override
  String get videoEditorTrackRegionHint => 'Frame what this should follow';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel => 'Resize the frame';

  @override
  String get videoEditorTrackStartSemanticLabel => 'Start tracking';

  @override
  String get videoEditorTrackProgressLabel => 'Following it through the clip…';

  @override
  String get videoEditorTrackUnavailable =>
      'Tracking doesn\'t work on this clip.';

  @override
  String get videoEditorTrackNotFollowed =>
      'Couldn\'t follow that. Frame something with more detail.';

  @override
  String get videoEditorTrackFailed => 'Tracking didn\'t work. Try again.';

  @override
  String get videoEditorTrackLostPartway =>
      'Lost sight of it partway. The layer holds still from there.';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      'Make the effect follow something that moves';

  @override
  String get videoEditorTrackEffectLostPartway =>
      'Lost sight of it partway. The effect holds still from there.';

  @override
  String get videoEditorEffectFollowsFramed => 'Follows what you framed';

  @override
  String get videoEditorEffectStopFollowing => 'Stop following';

  @override
  String get videoEditorLoopLabel => 'Align loop';

  @override
  String get videoEditorLoopSemanticLabel => 'Align loop';

  @override
  String get videoEditorLoopAlreadySmooth => 'This already loops smoothly.';

  @override
  String get videoEditorLoopFailed => 'Couldn\'t check the loop. Try again.';

  @override
  String get videoEditorLoopUnavailableTitle => 'Can\'t align this loop';

  @override
  String get videoEditorLoopUnavailableBody =>
      'Align loop matches the end of your video to its start, so it repeats without a visible jump.';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'Here, the last picture is too different from the first. It works best when the video ends the way it started.';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'It needs plain video clips, without transitions, speed curves, masks, keyframes, photos or stop motion.';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return 'It only works for videos of up to $seconds seconds.';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      'Your last edit is still being processed. Try again in a moment.';

  @override
  String get videoEditorKeyframeEffect => 'Effect';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return 'Motion from keyframe $from to $to';
  }

  @override
  String get videoEditorLayerAnimationEnter => 'Enter';

  @override
  String get videoEditorLayerAnimationLeave => 'Leave';

  @override
  String get videoEditorLayerAnimationFade => 'Fade';

  @override
  String get videoEditorLayerAnimationScale => 'Scale';

  @override
  String get videoEditorLayerAnimationScaleFrom => 'Scale from';

  @override
  String get videoEditorLayerAnimationZoom => 'Zoom';

  @override
  String get videoEditorLayerAnimationLoop => 'Loop';

  @override
  String get videoEditorLayerAnimationWiggle => 'Wiggle';

  @override
  String get videoEditorLayerAnimationBounce => 'Bounce';

  @override
  String get videoEditorLayerAnimationTypewriter => 'Typewriter';

  @override
  String get videoEditorLayerAnimationWordByWord => 'Word by word';

  @override
  String get videoEditorLayerAnimationDrawOn => 'Draw on';

  @override
  String get videoEditorLayerAnimationPulse => 'Pulse';

  @override
  String get videoEditorLayerAnimationPulseTo => 'Shrink to';

  @override
  String get videoEditorLayerAnimationWiggleAngle => 'Tilt';

  @override
  String get videoEditorLayerAnimationBounceHeight => 'Height';

  @override
  String get videoEditorLayerAnimationFlipSideways => 'Sideways';

  @override
  String get videoEditorLayerAnimationFlipOver => 'Top over bottom';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'Custom';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'Tap the video where this should slide in from';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'Tap the video where this should slide out to';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel =>
      'Finish timeline editing';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel => 'Play preview';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel => 'Pause preview';

  @override
  String get videoEditorAudioUntitledSound => 'Untitled sound';

  @override
  String get videoEditorAudioUseSound => 'Use';

  @override
  String get videoEditorAudioOpenSoundDetails => 'Open sound details';

  @override
  String get videoEditorAudioFileMissing =>
      'Audio file is gone from this device';

  @override
  String get videoEditorAudioUntitled => 'Untitled';

  @override
  String get videoEditorAudioAddAudio => 'Add audio';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle => 'No sounds available';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'Sounds will appear here when creators share audio';

  @override
  String get videoEditorAudioFailedToLoadTitle => 'Failed to load sounds';

  @override
  String get videoEditorAudioSegmentInstruction =>
      'Select the audio segment for your video';

  @override
  String get videoEditorAudioSnapToBeat => 'Snap to beat';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count beats',
      one: '1 beat',
    );
    return '$seconds s · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'Loop length';

  @override
  String get videoEditorAudioCategoryCommunity => 'Community';

  @override
  String get videoEditorAudioCategoryMySounds => 'My Sounds';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => 'Effects';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => 'Eraser tool';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => 'Marker tool';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => 'Pencil tool';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'Neon tool';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'Rainbow tool';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel => 'Calligraphy tool';

  @override
  String get videoEditorTimelineLabel => 'Timeline';

  @override
  String get videoEditorVideoLabel => 'Video';

  @override
  String get videoEditorFeedPreviewContent =>
      'Avoid placing content behind these areas.';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine Originals';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return 'We couldn\'t download the animation for $names.';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'We couldn\'t download an effect on this video, so the preview plays without it.';

  @override
  String get videoEditorLookBlocked =>
      'An effect on this video is no longer available, so it won\'t show.';

  @override
  String get videoEditorEffectUnsupported =>
      'An effect on this video doesn\'t work on this device, so it won\'t show.';

  @override
  String get videoEditorStickersStill => 'Still';

  @override
  String get videoEditorStickersAnimated => 'Animated';

  @override
  String get videoEditorStickersModeSemanticLabel =>
      'Still or animated stickers';

  @override
  String get videoEditorStickerSearchHint => 'Search stickers...';

  @override
  String get videoEditorInfoStickersTitle => 'Info';

  @override
  String get videoEditorSocialStickersTitle => 'Social';

  @override
  String get videoEditorSocialStickerMention => 'Mention';

  @override
  String get videoEditorSocialStickerHashtag => 'Hashtag';

  @override
  String get videoEditorSocialStickerSoundCredit => 'Sound';

  @override
  String get videoEditorSocialStickerMentionSample => 'yourname';

  @override
  String get videoEditorSocialStickerHashtagSample => 'hashtag';

  @override
  String get videoEditorSocialStickerChoosePerson => 'Choose someone';

  @override
  String get videoEditorSocialStickerMentionNote =>
      'They\'re mentioned in your post and get a notification.';

  @override
  String get videoEditorSocialStickerCrew => 'Crew';

  @override
  String videoEditorSocialStickerCrewNames(String first, String second) {
    return '$first & $second';
  }

  @override
  String videoEditorSocialStickerCrewOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count more',
      one: '+$count more',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'Anna';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'Tom';

  @override
  String get videoEditorSocialStickerCrewAdd => 'Add someone';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return 'Remove $name';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return 'Drag to reorder $name';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum => 'Add at least two people.';

  @override
  String get videoEditorSocialStickerCrewFull =>
      'That\'s as many people as one sticker can hold.';

  @override
  String get videoEditorSocialStickerCrewNote =>
      'Everyone on it is mentioned in your post and gets a notification.';

  @override
  String get videoEditorSocialStickerHashtagHint => 'Type a hashtag';

  @override
  String get videoEditorSocialStickerHashtagNote =>
      'Also added to your post\'s hashtags.';

  @override
  String get videoEditorSocialStickerLyricHint => 'Line of lyrics (optional)';

  @override
  String get videoEditorSocialStickerLink => 'Link';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'Web address';

  @override
  String get videoEditorSocialStickerLinkTitleHint => 'Title (optional)';

  @override
  String get videoEditorSocialStickerLinkNote =>
      'The address is added to your post.';

  @override
  String get videoEditorSocialStickerLinkInvalid =>
      'That\'s not a web address yet.';

  @override
  String get videoEditorSocialStickerPlaylist => 'Playlist';

  @override
  String get videoEditorSocialStickerPlaylistSample => 'All my recipes';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'Title';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      'Pick one of your public lists. Viewers tap the sticker to open it.';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      'No public lists yet. Lists you make public on your profile show up here.';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      'Viewers can\'t see private lists. Make one public on your profile to pick it here.';

  @override
  String get videoEditorSocialStickerChallenge => 'Challenge';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      'Viewers tap it to open the challenge and join in.';

  @override
  String get videoEditorInteractiveStickersTitle => 'Interactive';

  @override
  String get videoEditorSocialStickerCountdown => 'Countdown';

  @override
  String get videoEditorSocialStickerCountdownSample => 'Summer';

  @override
  String get videoEditorSocialStickerCountdownTitleHint =>
      'What are you counting down to?';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      'Viewers see the time left and can set a reminder.';

  @override
  String get videoEditorSocialStickerCountdownOver =>
      'That moment has passed. Pick a new one.';

  @override
  String get videoEditorSocialStickerRsvp => 'I\'m in';

  @override
  String get videoEditorSocialStickerRsvpSample => 'Skate session';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => 'What\'s happening?';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      'Viewers can say they\'re in and get a reminder when it starts.';

  @override
  String get videoEditorSocialStickerReply => 'Reply';

  @override
  String get videoEditorSocialStickerReplyNote =>
      'Viewers tap it to see what you\'re replying to.';

  @override
  String get videoEditorSocialStickerPoll => 'Poll';

  @override
  String get videoEditorSocialStickerQuiz => 'Quiz';

  @override
  String get videoEditorSocialStickerSlider => 'Slider';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => 'Which one?';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'Yes';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'No';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion => 'Vine launched in…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion =>
      'How hungry are you?';

  @override
  String get videoEditorSocialStickerPollQuestionHint => 'Ask a question';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return 'Answer $number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return 'Remove answer $number';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return 'Make answer $number the right one';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => 'Add answer';

  @override
  String get videoEditorSocialStickerPollNote =>
      'Viewers see the results once they vote. Votes are public.';

  @override
  String get videoEditorSocialStickerQuizNote =>
      'Tick the right answer. Viewers see it once they\'ve picked one.';

  @override
  String get videoEditorSocialStickerSliderNote =>
      'Viewers drag the emoji to answer and see where it lands on average.';

  @override
  String get videoEditorSocialStickerQuestion => 'Question';

  @override
  String get videoEditorSocialStickerAddYours => 'Add yours';

  @override
  String get videoEditorSocialStickerReplies => 'Replies';

  @override
  String get videoEditorSocialStickerQuestionSample => 'Ask me anything';

  @override
  String get videoEditorSocialStickerAddYoursSample => 'Show your desk setup';

  @override
  String get videoEditorSocialStickerRepliesSample => 'Reply with a video';

  @override
  String get videoEditorSocialStickerQuestionHint => 'Your question';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint =>
      'What should people show?';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'Hashtag';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'Title';

  @override
  String get videoEditorSocialStickerQuestionNote =>
      'Answers come to you as private messages.';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      'Viewers answer with a video of their own. Every answer gets this hashtag and links back to your video.';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'Shows who replied to this video with a video. Viewers tap it to watch the replies.';

  @override
  String get videoEditorSocialStickerAudienceTitle => 'Who can answer';

  @override
  String get videoEditorSocialStickerAudienceEveryone => 'Everyone';

  @override
  String get videoEditorSocialStickerAudienceFollowing => 'Friends';

  @override
  String get videoEditorSocialStickerAudienceCreator => 'Only me';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'Only people you follow can join in. Everyone else sees the sticker once someone has.';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'The sticker shows only video replies from people you follow. Everyone else sees it once one of them has replied.';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      'Only you can join in. Nobody else sees the sticker until you do.';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'The sticker shows only your own video replies. Nobody else sees it until you have replied.';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      'This sticker stays in this box so viewers can tap it';

  @override
  String get videoEditorSocialStickerSoundNote => 'Note';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'Record';

  @override
  String get videoEditorSocialStickerSoundCassette => 'Cassette';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'Equalizer';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'Player';

  @override
  String get videoEditorInfoStickerTime => 'Time';

  @override
  String get videoEditorInfoStickerDate => 'Date';

  @override
  String get videoEditorInfoStickerLocation => 'Location';

  @override
  String get videoEditorInfoStickerWeather => 'Weather';

  @override
  String get videoEditorInfoStickerAltitude => 'Altitude';

  @override
  String get videoEditorInfoStickerBattery => 'Battery';

  @override
  String get videoEditorInfoStickerStyleLight => 'Light';

  @override
  String get videoEditorInfoStickerStyleDark => 'Dark';

  @override
  String get videoEditorInfoStickerStyleBrand => 'Green';

  @override
  String get videoEditorInfoStickerStyleOutline => 'Outline';

  @override
  String get videoEditorInfoStickerStyleDigital => 'Digital';

  @override
  String get videoEditorInfoStickerStyleAnalog => 'Analog';

  @override
  String get videoEditorInfoStickerStyleGlass => 'Glass';

  @override
  String get videoEditorInfoStickerStyleHighlight => 'Yellow';

  @override
  String get videoEditorInfoStickerStyleNeon => 'Neon';

  @override
  String get videoEditorInfoStickerStylePlain => 'Plain';

  @override
  String get videoEditorInfoStickerChangePlace => 'Change place';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'Place search isn\'t available on this device.';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return 'Recorded · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return 'Now · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return 'Today · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => 'Day counter';

  @override
  String get videoEditorInfoStickerSun => 'Sun';

  @override
  String get videoEditorInfoStickerMoon => 'Moon';

  @override
  String get videoEditorInfoStickerRecTimer => 'REC timer';

  @override
  String get videoEditorInfoStickerStyleFilm => 'Film';

  @override
  String get videoEditorInfoStickerStyleCamcorder => 'Camcorder';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return 'Day $day';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return 'Day $day of $total';
  }

  @override
  String get videoEditorInfoStickerDayLabel => 'Day';

  @override
  String get videoEditorInfoStickerDayTotalLabel => 'Total days (optional)';

  @override
  String get videoEditorInfoStickerSymbolPin => 'Pin';

  @override
  String get videoEditorInfoStickerSymbolFlag => 'Flag';

  @override
  String get videoEditorInfoStickerSymbolGlobe => 'Globe';

  @override
  String get videoEditorInfoStickerSymbolMap => 'Map';

  @override
  String get videoEditorInfoStickerMoonNew => 'New moon';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => 'Waxing crescent';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => 'First quarter';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => 'Waxing gibbous';

  @override
  String get videoEditorInfoStickerMoonFull => 'Full moon';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => 'Waning gibbous';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => 'Last quarter';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => 'Waning crescent';

  @override
  String get videoEditorInfoStickerPlaceSearchHint =>
      'Search for a city or place';

  @override
  String get videoEditorInfoStickerPlaceNoResults => 'No places found';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      'Couldn\'t search for places. Try again.';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      'Only the place name goes into your video, never your exact position.';

  @override
  String get videoEditorInfoStickerLoading => 'Loading…';

  @override
  String get videoEditorInfoStickerLoadFailed =>
      'Couldn\'t load this. Try again.';

  @override
  String get videoEditorInfoStickerMetAttribution => 'Data from MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      'There\'s no weather for older videos, so this is the weather right now.';

  @override
  String get videoEditorInfoStickerWeatherSunny => 'Sunny';

  @override
  String get videoEditorInfoStickerWeatherClearNight => 'Clear night';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy => 'Partly cloudy';

  @override
  String get videoEditorInfoStickerWeatherCloudy => 'Cloudy';

  @override
  String get videoEditorInfoStickerWeatherFog => 'Fog';

  @override
  String get videoEditorInfoStickerWeatherRain => 'Rain';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'Showers';

  @override
  String get videoEditorInfoStickerWeatherSnow => 'Snow';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => 'Thunderstorm';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote =>
      'Times are in your phone\'s time zone.';

  @override
  String get videoEditorInfoStickerTemperatureLabel => 'Temperature';

  @override
  String get videoEditorInfoStickerUnitLabel => 'Unit';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'Battery level';

  @override
  String get videoEditorInfoStickerAdd => 'Add sticker';

  @override
  String get videoEditorSelectFontSemanticLabel => 'Select font';

  @override
  String get videoEditorFontUnknown => 'Unknown';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      'Playhead must be within the selected clip to split.';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => 'Trim start';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => 'Trim end';

  @override
  String get videoEditorTimelineTrimClipHint =>
      'Drag handles to adjust clip duration';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return 'Dragging clip $index';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return 'Clip $index of $total, $duration seconds';
  }

  @override
  String get videoEditorTimelineClipReorderHint => 'Long press to reorder';

  @override
  String get videoEditorTimelineClipMoveLeft => 'Move left';

  @override
  String get videoEditorTimelineClipMoveRight => 'Move right';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'Clip $index of $total, selected';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'Clip $index of $total, not selected';
  }

  @override
  String get videoEditorMultiSelectLabel => 'Select';

  @override
  String get videoEditorMultiSelectSemanticLabel => 'Select multiple clips';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => 'Done selecting clips';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips selected',
      one: '1 clip selected',
      zero: 'No clips selected',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel =>
      'Done selecting drawings';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel =>
      'Delete selected drawings';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count drawings selected',
      one: '1 drawing selected',
      zero: 'No drawings selected',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel =>
      'Done selecting stickers';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel =>
      'Delete selected stickers';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stickers selected',
      one: '1 sticker selected',
      zero: 'No stickers selected',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      'Combine selected stickers into one layer';

  @override
  String get videoEditorCopyStyleLabel => 'Copy style';

  @override
  String get videoEditorPasteStyleLabel => 'Paste style';

  @override
  String get videoEditorCopyClipStyleSemanticLabel => 'Copy this clip\'s style';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel =>
      'Copy this layer\'s style';

  @override
  String get videoEditorPasteClipStyleSemanticLabel =>
      'Paste the copied style onto this clip';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel =>
      'Paste the copied style onto this layer';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'Paste the copied style onto the selected clips';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'Paste the copied style onto the selected layers';

  @override
  String get videoEditorStyleCopied => 'Style copied';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Couldn\'t paste the color mask onto $count clips. The rest of the style is on.',
      one: 'Couldn\'t paste the color mask onto 1 clip. The rest of the style is on.',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count layers selected',
      one: '1 layer selected',
      zero: 'No layers selected',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel =>
      'Delete selected layers';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel =>
      'Done selecting layers';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel =>
      'Select multiple layers';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stickers',
      one: '1 sticker',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => 'Merge';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel =>
      'Merge selected clips';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel =>
      'Delete selected clips';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel =>
      'Delete selected frames';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel =>
      'Reverse selected frames';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel =>
      'Duplicate selected frames';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return 'Your video needs at least ${seconds}s — capture a few more frames.';
  }

  @override
  String get videoEditorMergeProgressLabel =>
      'One moment, we\'re merging your clips';

  @override
  String get videoEditorMergeFailed =>
      'Could not merge clips. Please try again.';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      'One moment, we\'re turning your stills into a clip';

  @override
  String get videoEditorLibraryImportFailed =>
      'Couldn\'t turn those stills into a clip. Your timeline is unchanged.';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      'One moment, we\'re turning your clip into stills';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'Couldn\'t turn that clip into stills. Your timeline is unchanged.';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      'Couldn\'t find those stills. Your timeline is unchanged.';

  @override
  String get videoEditorTimelineLongPressToDragHint => 'Long press to drag';

  @override
  String get videoEditorVideoTimelineSemanticLabel => 'Video timeline';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '${minutes}m ${seconds}s';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName, selected';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel => 'Close color picker';

  @override
  String get videoEditorPickColorTitle => 'Pick color';

  @override
  String get videoEditorConfirmColorSemanticLabel => 'Confirm color';

  @override
  String get videoEditorEyedropperSemanticLabel =>
      'Pick a color from the video';

  @override
  String get videoEditorEyedropperHint => 'Touch and drag to pick a color';

  @override
  String get videoEditorEyedropperCancelSemanticLabel => 'Stop picking a color';

  @override
  String get videoEditorHueSemanticLabel => 'Hue';

  @override
  String get videoEditorLevelSemanticLabel => 'Level';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'Brush size';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel => 'Animation settings';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'Animation';

  @override
  String get videoEditorDrawFrameModeLabel => 'Draw frame by frame';

  @override
  String get videoEditorDrawFrameModeDescription =>
      'Each drawing shows for a moment, then the next one takes over, like a flipbook.';

  @override
  String get videoEditorDrawFrameLengthLabel => 'Frame length';

  @override
  String get videoEditorDrawFrameLengthToEnd => 'To the end';

  @override
  String get videoEditorDrawOnionSkinLabel => 'Show previous frames';

  @override
  String get videoEditorDrawOnionSkinOff => 'Off';

  @override
  String videoEditorDrawOptionSemanticLabel(String setting, String value) {
    return '$setting: $value';
  }

  @override
  String videoEditorDrawFrameIndicator(String current, String total) {
    return 'Frame $current/$total';
  }

  @override
  String videoEditorDrawFrameIndicatorSemanticLabel(
    String current,
    String total,
  ) {
    return 'Frame $current of $total';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => 'Previous frame';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => 'Next frame';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel => 'Close post details';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel =>
      'Dismiss help dialog';

  @override
  String get videoMetadataGotItButton => 'Got it!';

  @override
  String get videoMetadataLimitReachedWarning =>
      '64KB limit reached. Remove some content to continue.';

  @override
  String get videoMetadataExpirationLabel => 'Expiration';

  @override
  String get videoMetadataSelectExpirationSemanticLabel =>
      'Select expiration time';

  @override
  String get videoMetadataScheduleLabel => 'Post time';

  @override
  String get videoMetadataSelectScheduleSemanticLabel => 'Select post time';

  @override
  String get videoMetadataScheduleNow => 'Now';

  @override
  String videoMetadataScheduleTonight(String time) {
    return 'Tonight at $time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return 'Tomorrow at $time';
  }

  @override
  String get videoMetadataSchedulePickDateTime => 'Pick a date and time';

  @override
  String get videoMetadataSchedulePickerTitle => 'When should it go out?';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Give it at least $minutes minutes.',
      one: 'Give it at least $minutes minute.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'That\'s more than $days days out. Pick something sooner.',
      one: 'That\'s more than $days day out. Pick something sooner.',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => 'Schedule';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'Schedules this video for $time';
  }

  @override
  String get videoAudienceLabel => 'Audience';

  @override
  String get videoAudienceEveryone => 'Everyone';

  @override
  String get videoAudienceOnlyMe => 'Only me';

  @override
  String get videoAudienceLocalHelp =>
      'Save to Drafts on this device only. Choose Everyone to post.';

  @override
  String get videoAudiencePrivateHelp =>
      'Uploads the video, but only you can see it on Divine. You can make it public later.';

  @override
  String get privateVideoUploaded =>
      'Your video is uploaded, and only you can see it. On your profile it has a lock.';

  @override
  String get privateVideoHideTitle => 'Make this video private?';

  @override
  String get privateVideoHideMessage =>
      'It disappears from feeds, search and your public profile on Divine. Likes, comments and loops are kept and come back if you make it public again. Copies outside Divine, or ones people saved, can stay online.';

  @override
  String get privateVideoHideConfirm => 'Make private';

  @override
  String get privateVideoHidden =>
      'Only you can see this video on Divine now. On your profile it has a lock.';

  @override
  String get privateVideoHiddenLinkWorks =>
      'The video is hidden on Divine now, but its file still opens for anyone with the direct link.';

  @override
  String get privateVideoFileOpenTitle => 'The video file is still open';

  @override
  String get privateVideoFileOpenMessage =>
      'The post is hidden, but anyone with the direct link can still play the file.';

  @override
  String get privateVideoNotFullyHiddenTitle =>
      'This video may not be fully hidden';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'Others may still be able to see it, or open its file with the direct link. If trying again doesn’t help, wait a few minutes.';

  @override
  String get privateVideoChangeFailed =>
      'Couldn’t change who can see this video. Try again.';

  @override
  String get privateVideoLimitReached =>
      'You’ve reached the limit for private videos. Make one public first.';

  @override
  String get privateVideoNotOnDivine =>
      'Divine doesn’t have this video, so it can’t be hidden. If you just posted it, try again in a few minutes.';

  @override
  String get privateVideoShowTitle => 'Make this video public?';

  @override
  String get privateVideoShowMessage =>
      'Everyone can see it again, with its likes, comments and loops. It can take up to 10 minutes to show up everywhere.';

  @override
  String get privateVideoPostMessage =>
      'It will be posted now, and everyone can see it.';

  @override
  String get privateVideoShowConfirm => 'Make public';

  @override
  String get privateVideoPublicAgain =>
      'Your video is public again. It can take up to 10 minutes to show up everywhere.';

  @override
  String get privateVideoNotice => 'Only you can see this video on Divine.';

  @override
  String get privateVideoNotFound => 'This isn’t one of your private videos.';

  @override
  String get profilePrivateLabel => 'Private';

  @override
  String get profilePrivateLoadFailed => 'Couldn’t load your private videos';

  @override
  String get videoMetadataTitleLabel => 'Title';

  @override
  String get videoMetadataDescriptionLabel => 'Description';

  @override
  String get videoMetadataTagsLabel => 'Tags';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return 'Delete Tag $tag';
  }

  @override
  String get videoMetadataContentWarningLabel => 'Add content warning';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel =>
      'Select content warnings';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'Select all that apply';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'Stays on: your video has a flashing effect';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'Stays on: your video flashes rapidly';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      'Checking your video for flashing…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'Stays on: couldn\'t check your video for flashing';

  @override
  String get videoMetadataFlashingNoticeTitle =>
      'We added a flashing lights warning';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'Your video flashes fast enough to affect people who are sensitive to flashing light.';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      'Let others save and reuse this video\'s audio.';

  @override
  String get videoMetadataVideoReuseTitle => 'Allow others to use this video';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      'They can add it to their clips and post it. You\'ll get credit.';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'This sound\'s license doesn\'t allow reuse.';

  @override
  String get publishAudioReuseDegradedWarning =>
      'Your video is up, but the sound didn\'t publish. Edit the video to share it.';

  @override
  String get videoMetadataCollaboratorsLabel => 'Add collaborators';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel => 'Invite collaborator';

  @override
  String get videoMetadataMutualFollowersSearchText => 'Mutual followers';

  @override
  String get videoMetadataInspiredByLabel => 'Add inspired by';

  @override
  String get videoMetadataSetInspiredBySemanticLabel => 'Set inspired by';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'This creator cannot be referenced.';

  @override
  String get videoMetadataPostDetailsTitle => 'Post details';

  @override
  String get videoMetadataSavedToLibrarySnackbar => 'Saved to library';

  @override
  String get videoMetadataFailedToSaveSnackbar => 'Failed to save';

  @override
  String get videoMetadataGoToLibraryButton => 'Go to Library';

  @override
  String get videoMetadataSaveForLaterSemanticLabel => 'Save for later button';

  @override
  String get videoMetadataSavingVideoHint => 'Saving video...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return 'Save video to drafts and $destination';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return 'Save video to drafts. No rendered video yet, so no copy is added to $destination.';
  }

  @override
  String get videoMetadataSaveForLaterButton => 'Save for Later';

  @override
  String get videoMetadataPostSemanticLabel => 'Post button';

  @override
  String get videoMetadataPublishVideoHint => 'Publish video to feed';

  @override
  String get videoMetadataPostingVideoHint => 'Getting your video ready';

  @override
  String get videoMetadataShareReplyToFeedTitle => 'Also share to my feed';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'Off keeps this video only in the comment thread.';

  @override
  String get videoMetadataFormNotReadyHint => 'Fill out the form to enable';

  @override
  String get videoMetadataPostButton => 'Post';

  @override
  String get videoMetadataOpenPreviewSemanticLabel =>
      'Open post preview screen';

  @override
  String get videoMetadataShareTitle => 'Share';

  @override
  String get videoMetadataVideoDetailsSubtitle => 'Video details';

  @override
  String get videoMetadataClassicDoneButton => 'Done';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => 'Play preview';

  @override
  String get videoMetadataPausePreviewSemanticLabel => 'Pause preview';

  @override
  String get videoMetadataClosePreviewSemanticLabel => 'Close video preview';

  @override
  String get videoMetadataRemoveSemanticLabel => 'Remove';

  @override
  String get fullscreenFeedRemovedMessage => 'Video removed';

  @override
  String get fullscreenFeedEmptyMessage => 'Nothing left to play here';

  @override
  String get settingsBadgesTitle => 'Badges';

  @override
  String get settingsBadgesSubtitle =>
      'Accept awards and check issued badge status.';

  @override
  String get badgesTitle => 'Badges';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'Follow community';

  @override
  String get badgeSubscribedAction => 'Following community';

  @override
  String get badgeAcceptedHoldersTitle => 'People in this community';

  @override
  String get badgeSubscriptionLoadError =>
      'Could not load your badge subscriptions. Try again.';

  @override
  String get badgesLoadError => 'Could not load badges';

  @override
  String get badgesUpdateError => 'Could not update badge';

  @override
  String get badgesAwardedEmptyTitle => 'No badge awards yet';

  @override
  String get badgesAwardedEmptySubtitle =>
      'When someone awards you a Nostr badge, it will land here.';

  @override
  String get badgesStatusAccepted => 'Accepted';

  @override
  String get badgesStatusNotAccepted => 'Not accepted';

  @override
  String get badgesActionRemove => 'Remove';

  @override
  String get badgesActionAccept => 'Accept';

  @override
  String get badgesActionReject => 'Reject';

  @override
  String get badgesIssuedEmptyTitle => 'No issued badges yet';

  @override
  String get badgesIssuedEmptySubtitle =>
      'Badges you issue will show acceptance status here.';

  @override
  String get badgesIssuedNoRecipients => 'No recipients found for this award.';

  @override
  String get badgesRecipientAcceptedStatus => 'Accepted by recipient';

  @override
  String get badgesRecipientWaitingStatus => 'Waiting for recipient';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hidden ($count)',
      one: 'Hidden (1)',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => 'Restore';

  @override
  String get badgesHiddenSnackbar => 'Badge hidden';

  @override
  String get badgesHiddenSnackbarUndo => 'Undo';

  @override
  String get badgesTabAwarded => 'Awarded';

  @override
  String get badgesTabCreated => 'Created';

  @override
  String get badgesTabIssued => 'Issued';

  @override
  String get badgesCreateAction => 'New badge';

  @override
  String get badgesCreatedEmptyTitle => 'No badges made yet';

  @override
  String get badgesCreatedEmptySubtitle =>
      'Make one and hand it to someone who earned it.';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Awarded to $count people',
      one: 'Awarded to 1 person',
      zero: 'Not awarded yet',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'New badge';

  @override
  String get badgeEditorEditTitle => 'Edit badge';

  @override
  String get badgeEditorNameLabel => 'Name';

  @override
  String get badgeEditorNameHint => 'Scene Stealer';

  @override
  String get badgeEditorIdentifierLabel => 'Identifier';

  @override
  String get badgeEditorIdentifierHelp =>
      'Part of the badge\'s address, so it stays put once the badge exists.';

  @override
  String get badgeEditorIdentifierTaken =>
      'You already have a badge with this identifier. Edit that one instead — publishing here would replace it.';

  @override
  String get badgeEditorIdentifierRequired =>
      'Every badge needs an identifier — type one if the name did not fill it in.';

  @override
  String get badgeEditorDescriptionLabel => 'Description';

  @override
  String get badgeEditorDescriptionHint =>
      'For the one who steals the scroll with a single loop.';

  @override
  String get badgeEditorArtworkLabel => 'Artwork';

  @override
  String get badgeEditorArtworkAdd => 'Add artwork';

  @override
  String get badgeEditorArtworkReplace => 'Replace';

  @override
  String get badgeEditorArtworkError => 'Could not upload that image';

  @override
  String get badgeEditorArtworkRequired => 'Every badge needs artwork.';

  @override
  String get badgeEditorArtworkRemove => 'Remove artwork';

  @override
  String get badgeEditorArtworkSheetTitle => 'Badge artwork';

  @override
  String get badgeDetailDeleteAction => 'Delete badge';

  @override
  String get badgeDetailDeleteTitle => 'Delete this badge?';

  @override
  String get badgeDetailDeleteBody =>
      'This asks relays to drop the badge and every award you handed out for it. Relays can refuse, and anyone who pinned it keeps it on their profile until they remove it.';

  @override
  String get badgeDetailDeleteConfirm => 'Delete';

  @override
  String get badgeEditorSaveAction => 'Publish badge';

  @override
  String get badgeEditorSaveError => 'Could not publish the badge';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays didn\'t answer, so publishing could overwrite a badge we can\'t see. Nothing went out. Try again, or remove those relays.',
      one:
          '$relays didn\'t answer, so publishing could overwrite a badge we can\'t see. Nothing went out. Try again, or remove that relay.',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'Divine\'s relay didn\'t answer, so publishing could overwrite a badge we can\'t see. Nothing went out. Try again in a moment.';

  @override
  String get badgeEditorRelaysUnreachable =>
      'Couldn\'t reach any of your relays, so nothing went out. Check your connection and try again.';

  @override
  String get badgeEditorDefinitionMissing =>
      'This badge isn\'t on your relays anymore, so there\'s nothing to update. It may have been deleted in another app.';

  @override
  String get relaysManageAction => 'Manage relays';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays didn\'t answer, so nothing was changed. Try again, or remove those relays.',
      one:
          '$relays didn\'t answer, so nothing was changed. Try again, or remove that relay.',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'Divine\'s relay didn\'t answer, so nothing was changed. Try again in a moment.';

  @override
  String get relaysUnreachableNothingChanged =>
      'Couldn\'t reach any of your relays, so nothing was changed. Check your connection and try again.';

  @override
  String get badgeEditorLoadError => 'Could not load this badge';

  @override
  String get badgeDetailTitle => 'Badge';

  @override
  String get badgeDetailMadeBy => 'Made by';

  @override
  String get badgeDetailWatchSeriesAction => 'Watch highlight series';

  @override
  String get badgeDetailRecipientsTitle => 'Awarded to';

  @override
  String get badgeDetailNoRecipients => 'Nobody has this one yet.';

  @override
  String get badgeDetailAwardAction => 'Award this badge';

  @override
  String get badgeDetailEditAction => 'Edit badge';

  @override
  String get badgeDetailShareAction => 'Share';

  @override
  String badgeDetailShareMessage(String link) {
    return 'Check out this badge on Divine: $link';
  }

  @override
  String get badgeDetailRevokeAction => 'Take badge back';

  @override
  String get badgeDetailRevokeTitle => 'Take this badge back?';

  @override
  String get badgeDetailRevokeBody =>
      'This asks relays to drop the award you gave this person. Relays can refuse, and if they already pinned the badge it stays on their profile until they take it down. Either way, they are not told.';

  @override
  String get badgeDetailRevokeSelfBody =>
      'This asks relays to drop the award you gave yourself, and takes the badge off your profile. If the relays refuse the deletion, nothing changes.';

  @override
  String get badgeDetailRevokeConfirm => 'Take it back';

  @override
  String get badgeDetailRevokeSuccess => 'Badge taken back';

  @override
  String get badgeDetailBlockClaimantsAction => 'Block badge claimants';

  @override
  String get badgeDetailBlockClaimantsTitle => 'Block badge claimants';

  @override
  String get badgeDetailBlockClaimantsLoadError =>
      'Could not load claimants for this badge';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle =>
      'No one claims this badge right now';

  @override
  String get badgeDetailBlockClaimantsEmptyBody =>
      'We did not find any current claimants to block.';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Block $count claimants?',
      one: 'Block 1 claimant?',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'This blocks the $count accounts currently claiming this badge. Their posts will leave your feeds, and they will not be notified.',
      one: 'This blocks the account currently claiming this badge. Their posts will leave your feeds, and they will not be notified.',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Block $count accounts',
      one: 'Block 1 account',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => 'Block future claimants';

  @override
  String get badgeAutoBlockHelp =>
      'This device checks for new claims when you return. Blocks sync across devices. Turning this off in Safety keeps existing blocks.';

  @override
  String get badgeAutoBlockEnabled =>
      'Automatic blocking is on for this badge.';

  @override
  String get badgeDetailBlockClaimantsSuccess => 'Badge claimants blocked';

  @override
  String get badgeDetailBlockClaimantsFailure =>
      'Could not block badge claimants';

  @override
  String get badgeDetailLoadError => 'Could not load this badge';

  @override
  String get badgeDetailMissing => 'We could not find this badge on any relay.';

  @override
  String get badgeDetailActionError => 'That did not go through';

  @override
  String get badgeAwardTitle => 'Award badge';

  @override
  String get badgeAwardPickAction => 'Pick people';

  @override
  String get badgeAwardManualLabel => 'Or paste keys';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => 'Pick at least one person.';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Award to $count people',
      one: 'Award to 1 person',
      zero: 'Award badge',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => 'Award';

  @override
  String get badgeAwardToProfileAwarded => 'Awarded';

  @override
  String get badgeAwardToProfileSuccess => 'Badge awarded';

  @override
  String get profileBadgeAwardedBy => 'Awarded by';

  @override
  String get profileBadgeRecipients => 'Recipients';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '+$count more';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return '$name badge';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => 'Badge';

  @override
  String get profileBadgeFooterBody =>
      'Badges are little awards anyone can make on Nostr. Give one to a friend, a creator, or someone who made your day.';

  @override
  String get profileBadgeFooterLink => 'Make your own badge';

  @override
  String get minorAccountReviewWelcomePageTitle => 'Family guide';

  @override
  String get minorAccountReviewWelcomeTitle => 'Not 16 yet? That\'s OK.';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle => 'We need one more step';

  @override
  String get minorAccountReviewModerationBody =>
      'We were asked to take a closer look at this account because it may belong to someone under 16. This flow keeps the next steps private and points you to the right path for your age.';

  @override
  String get minorAccountReviewRulesTitle =>
      'The rules are not the same everywhere';

  @override
  String get minorAccountReviewRulesBody =>
      'Different countries and regions treat teen social media use differently. That is why we ask families to slow down, check the facts, and choose the next step together.';

  @override
  String get minorAccountReviewApproachTitle => 'How Divine thinks about it';

  @override
  String get minorAccountReviewApproachBody =>
      'We think healthy tech habits come from pausing, reflecting, and redirecting attention toward better things, not from spying on kids or turning parents into hall monitors. Research backs that up too.';

  @override
  String get minorAccountReviewLearnMoreTitle => 'More for families';

  @override
  String get minorAccountReviewKidsPolicyCta => 'Read Divine\'s kids policy';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      'Visit the Divine family guide for practical tips, conversation tools, and resources for helping teens use social media more safely.';

  @override
  String get minorAccountReviewFamilyResourcesCta =>
      'Get family guides and tips';

  @override
  String get minorAccountReviewFooter =>
      'If you are 16 or older and got sent here by mistake, contact Divine support so a real person can review it.';

  @override
  String get minorAccountReviewTitle => 'Account Review';

  @override
  String get minorAccountReviewCheckingStatusTitle =>
      'Checking account status...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'Please wait while we confirm this account\'s current review status.';

  @override
  String get minorAccountReviewDefaultTitle => 'Account review required';

  @override
  String get minorAccountReviewDefaultBody =>
      'We need to review this account before it can use Divine normally.';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'Case ID: $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'Case ID';

  @override
  String get minorAccountReviewRestrictionsTitle =>
      'What is restricted right now';

  @override
  String get minorAccountReviewRestrictionPosting =>
      'Posting and publishing are paused';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'Comments, likes, reposts, and follows are paused';

  @override
  String get minorAccountReviewRestrictionMessaging =>
      'Starting or replying to regular messages is paused';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'Support and your moderation message remain available';

  @override
  String get minorAccountReviewContentTitle => 'What happens to your videos';

  @override
  String get minorAccountReviewContentBody =>
      'Your videos are hidden while this review is open. If your account is cleared, they come back. If the review closes without a response, your account is closed and your videos are deleted.';

  @override
  String get minorAccountReviewContentReviewBody =>
      'We\'ve hidden your videos while this review is open. If your account is cleared, they come back.';

  @override
  String get minorAccountReviewResponseClockRunningTitle => 'Time to respond';

  @override
  String minorAccountReviewResponseClockRunningDays(int days, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0 left to respond. Deadline: $date.';
  }

  @override
  String minorAccountReviewResponseClockRunningHours(int hours, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours',
      one: '1 hour',
    );
    return '$_temp0 left to respond. Deadline: $date.';
  }

  @override
  String get minorAccountReviewResponseClockPausedTitle =>
      'Response clock paused';

  @override
  String minorAccountReviewResponseClockPausedBody(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'The response clock is paused. About $_temp0 will remain when it restarts.';
  }

  @override
  String get minorAccountReviewResponseClockExpiredTitle =>
      'Response deadline passed';

  @override
  String get minorAccountReviewResponseClockExpiredBody =>
      'The response deadline has passed. Contact support if you need help.';

  @override
  String get minorAccountReviewResponseClockUnavailableTitle =>
      'Deadline unavailable';

  @override
  String get minorAccountReviewResponseClockUnavailableBody =>
      'We can\'t show your response deadline right now. Contact support if you need help.';

  @override
  String get minorAccountReviewAppealUnder13Body =>
      'Your parent or guardian can email support and tell us what happened. We may take another look, but we can’t promise the decision will change.';

  @override
  String get minorAccountReviewOpenModerationMessage =>
      'Open Moderation Message';

  @override
  String get minorAccountReviewOpenReviewPage => 'Open review page';

  @override
  String get minorAccountReviewCheckAgain => 'Check Again';

  @override
  String get minorAccountReviewLogOut => 'Log out';

  @override
  String get minorAccountReviewNextStepTitle => 'Next step';

  @override
  String get minorAccountReviewNextStepBody =>
      'Open the support center or your moderation message if you need help with this review.';

  @override
  String get minorAccountReviewInProgressTitle => 'Review in progress';

  @override
  String get minorAccountReviewInProgressBody =>
      'We have what we need for now. Our team is reviewing this case before restoring normal account access.';

  @override
  String get minorAccountReviewFollowUpTitle =>
      'Our team is reviewing this account';

  @override
  String get minorAccountReviewFollowUpBody =>
      'This account stays restricted while our team reviews it. We haven\'t closed it or deleted your videos. Use Check Again to see the latest.';

  @override
  String get minorAccountReviewSupportReviewBody =>
      'Contact Divine support so our team can review this account.';

  @override
  String get minorAccountReviewUnder13Title => 'Under-13 accounts';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'If this account belongs to someone under 13, a parent or guardian must email $supportEmail and include the case ID.';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle =>
      'We can\'t give you an account yet';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine isn\'t built for kids under 13 and the social media rules around the world tie our hands.\n\nA lot of things on the internet push you to lie to get what you want, and we hate that. It\'s the wrong lesson for life, and we\'re not going to teach it to you here.';

  @override
  String get minorAccountReviewUnder13FamilyTitle =>
      'What your family can do instead';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      'A parent or guardian can hold the account and do the posting, and you can absolutely be in the videos with them. We want families to enjoy Divine in whatever way is right for them.';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => 'When you turn 13';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'Depending on the rules where you live, you may be able to come back and apply for your own account. In that case, if you’re between 13 and 15, you’ll need consent from a parent or guardian.';

  @override
  String get minorAccountReviewUnder13HonestyTitle =>
      'Why we won\'t tell you to just click back';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'A lot of the internet is set up to reward people for saying whatever gets them through the gate. We don\'t think that\'s great. Yes, you could go back and say you\'re older than you are, but that wouldn\'t be honest, and we\'re not going to coach you into lying to get what you want.';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      'We\'re trying to help young people use Divine in ways that are healthy and positive for them and the people around them. We also have to follow laws that are different in different places. So, if you\'re under 13, the answer is that you can\'t have your own account today.';

  @override
  String get minorAccountReviewParentSupportInstructions =>
      'Parent Support Instructions';

  @override
  String get minorAccountReviewErrorTitle =>
      'We could not load your account review status.';

  @override
  String get minorAccountReviewErrorBody => 'Please try again in a moment.';

  @override
  String get minorAccountReviewTryAgain => 'Try Again';

  @override
  String get minorAccountReviewBackToReview => 'Back to Account Review';

  @override
  String get minorAccountReviewUnder13SupportTitle => 'Parent Support';

  @override
  String get minorAccountReviewUnder13Heading =>
      'A parent or guardian must contact Divine';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      'For likely under-13 accounts, the next step is parent or guardian contact by email.';

  @override
  String get minorAccountReviewSupportEmailLabel => 'Support email';

  @override
  String get minorAccountReviewCopySupportEmail => 'Copy support email';

  @override
  String get minorAccountReviewSupportEmailCopied => 'Support email copied';

  @override
  String get minorAccountReviewCopyCaseId => 'Copy case ID';

  @override
  String get minorAccountReviewCaseIdCopied => 'Case ID copied';

  @override
  String get minorAccountReviewUnavailable => 'Unavailable';

  @override
  String get minorAccountReviewUnder13Instructions =>
      'Ask the parent or guardian to include the case ID and explain that they are contacting Divine about this account review.';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return 'Under-13 account review for case $caseId';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'Hi Divine support,\n\nI am the parent or guardian for a child under 13 and I am contacting Divine about account review case $caseId.\n\nThanks.';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle =>
      'Minor Account Review Simulation';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => 'Current state';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return 'Restricted ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'Active';

  @override
  String get devOptionsMinorReviewStateLoading => 'Loading...';

  @override
  String get devOptionsMinorReviewStateError => 'Error loading state';

  @override
  String get devOptionsMinorReviewClearTitle => 'Clear simulation override';

  @override
  String get devOptionsMinorReviewClearSubtitle =>
      'Use backend or default active state again';

  @override
  String get devOptionsMinorReviewTeenTitle => 'Simulate 13-15 review case';

  @override
  String get devOptionsMinorReviewTeenSubtitle =>
      'Restricted account with parent contact path';

  @override
  String get devOptionsMinorReviewUnder13Title =>
      'Simulate under-13 support case';

  @override
  String get devOptionsMinorReviewUnder13Subtitle =>
      'Restricted account with parent-email-only instructions';

  @override
  String get devOptionsMinorReviewClearedToast =>
      'Minor account review simulation cleared';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      'Simulated under-13 support case enabled';

  @override
  String get devOptionsAgeReviewClosureTitle => 'Simulate age-review closure';

  @override
  String get devOptionsAgeReviewClosureSubtitle =>
      'Banned account closed by age review, as seen on Account status';

  @override
  String get devOptionsAgeReviewClosureEnabledToast =>
      'Simulated age-review closure enabled';

  @override
  String get devOptionsMinorReviewResponseClockTitle => 'Response clock';

  @override
  String get devOptionsMinorReviewResponseClockRunning => 'Running';

  @override
  String get devOptionsMinorReviewResponseClockPaused => 'Paused';

  @override
  String get devOptionsMinorReviewResponseClockExpired => 'Expired';

  @override
  String get devOptionsMinorReviewResponseClockNotApplicable =>
      'Not applicable';

  @override
  String get devOptionsMinorReviewResponseClockMalformed => 'Malformed payload';

  @override
  String get devOptionsMinorReviewResponseClockRunningToast =>
      'Simulated running response clock';

  @override
  String get devOptionsMinorReviewResponseClockPausedToast =>
      'Simulated paused response clock';

  @override
  String get devOptionsMinorReviewResponseClockExpiredToast =>
      'Simulated expired response clock';

  @override
  String get devOptionsMinorReviewResponseClockNotApplicableToast =>
      'Simulated not-applicable response clock';

  @override
  String get devOptionsMinorReviewResponseClockMalformedToast =>
      'Simulated malformed response clock';

  @override
  String get devOptionsProtectedMinorSimulationTitle =>
      'Protected Minor Simulation';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => 'Current state';

  @override
  String get devOptionsProtectedMinorStateProtected =>
      'Protected minor (13-15)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => 'Not protected';

  @override
  String get devOptionsProtectedMinorStateLoading => 'Loading…';

  @override
  String get devOptionsProtectedMinorStateError => 'Error reading state';

  @override
  String get devOptionsProtectedMinorOverrideNone =>
      'No override (real account state)';

  @override
  String get devOptionsProtectedMinorOverrideProtected =>
      'Override: forced protected';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected =>
      'Override: forced not protected';

  @override
  String get devOptionsProtectedMinorSimulateTitle =>
      'Simulate protected minor (13-15)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      'Force the protected-minor state to QA the #175/#176 protections';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle =>
      'Simulate non-minor';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      'Force not-protected (explicit negative, distinct from no override)';

  @override
  String get devOptionsProtectedMinorClearTitle => 'Clear override';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'Return to the real Keycast-driven account state';

  @override
  String get devOptionsProtectedMinorEnabledToast =>
      'Protected-minor state forced on';

  @override
  String get devOptionsProtectedMinorNonMinorToast =>
      'Protected-minor state forced off';

  @override
  String get devOptionsProtectedMinorClearedToast =>
      'Protected-minor override cleared';

  @override
  String get devOptionsConfirmationAccessTitle => 'Divine Confirmation access';

  @override
  String get devOptionsConfirmationAccessReal => 'Real answer';

  @override
  String get devOptionsConfirmationAccessHas => 'Has Confirmation';

  @override
  String get devOptionsConfirmationAccessHasNot => 'Doesn\'t have Confirmation';

  @override
  String get devOptionsConfirmationAccessUnknown => 'Couldn\'t check';

  @override
  String get devOptionsConfirmationRequirementSimulatedTitle =>
      'Act as if Confirmation is required';

  @override
  String get devOptionsConfirmationRequirementSimulatedSubtitle =>
      'Treats signing in as needing Confirmation even when the verifier doesn\'t. Needs the Confirmation Sign-in flag; choose \"Doesn\'t have Confirmation\" above to see the offer. The verifier still approves sign-ins.';

  @override
  String get commentsRecordVideoButtonLabel => 'Record video comment';

  @override
  String get commentsOpenVideoLabel => 'Open video comment';

  @override
  String get commentsMuteVideoReplyLabel => 'Mute video reply';

  @override
  String get commentsUnmuteVideoReplyLabel => 'Unmute video reply';

  @override
  String get commentsOpenReplyParentLabel => 'Open video this replies to';

  @override
  String get commentsReplyParentSectionTitle => 'In reply to';

  @override
  String commentsReplyParentLabel(String target) {
    return 'Reply to $target';
  }

  @override
  String get commentsReplyParentFallbackLabel => 'Reply to video';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return 'Verified $platform account: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => 'Verified accounts';

  @override
  String get profileEditGetVerifiedCta => 'Get verified';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'Link your social media accounts so people know it\'s really you.';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'Visit website: $url';
  }

  @override
  String get profileCouldNotOpenWebsite => 'Could not open website';

  @override
  String get videoMetadataEditCoverTitle => 'Edit cover';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel =>
      'Discard cover changes';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      'Use selected frame as video cover';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'Seek through video to select cover frame';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return 'Episode $number of $count';
  }

  @override
  String get videoEditorSeriesAddCut => 'Cut here';

  @override
  String get videoEditorSeriesRemoveCut => 'Remove cut';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return 'Cut between episode $first and episode $second';
  }

  @override
  String get videoRecorderSixtySecondsMode => '60s Series';

  @override
  String get videoRecorderSixtySecondsTitle => 'A minute, in episodes';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'Divine posts run up to 6.3 seconds, so your minute is cut into episodes that post in order as a series. Want different cuts? Move or add them in the editor.';

  @override
  String get videoMetadataTagsPickerSearchHint => 'Search or add tags';

  @override
  String get videoMetadataTagsPickerEmptyHint =>
      'Add tags to help people discover your video';

  @override
  String get videoMetadataTagsPickerNoResults => 'No matching tags';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Hashtags can be up to $max characters.',
      one: 'Hashtags can be up to $max character.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'You can add up to $max hashtags.',
      one: 'You can add up to $max hashtag.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'You can add up to $max hashtags.',
      one: 'You can add up to $max hashtag.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remove $count to make room.',
      one: 'Remove one to make room.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$count of $max characters',
      one: '$count of $max character',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return 'Add \"#$tag\"';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag, from a sticker in your video';
  }

  @override
  String get authUnder16Prefix => 'Not 16 yet? That\'s OK. ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'Here\'s why';

  @override
  String get generalSettingsHoldToRecord => 'Hold to record';

  @override
  String get generalSettingsHoldToRecordSubtitle =>
      'Start recording when you press and hold, then stop when you release';

  @override
  String get settingsBackUpRecordings => 'Back up recordings to your gallery';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      'Keeps a copy of each new recording in your gallery. Other apps and cloud photo backups can see it there.';

  @override
  String get settingsMirrorFrontCamera => 'Mirror front camera';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      'Saves front camera clips the way the preview shows them. Text in the shot reads backwards.';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos published to your profile',
      one: 'Video published to your profile',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'Send message';

  @override
  String get emojiPickerSearchHint => 'Search';

  @override
  String get emojiCategoryRecent => 'Recent';

  @override
  String get emojiCategorySmileys => 'Smileys & People';

  @override
  String get emojiCategoryAnimals => 'Animals & Nature';

  @override
  String get emojiCategoryFood => 'Food & Drink';

  @override
  String get emojiCategoryActivities => 'Activities';

  @override
  String get emojiCategoryTravel => 'Travel & Places';

  @override
  String get emojiCategoryObjects => 'Objects';

  @override
  String get emojiCategorySymbols => 'Symbols';

  @override
  String get emojiCategoryFlags => 'Flags';

  @override
  String get videoEditorMarkerLabel => 'Marker';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel => 'Add timeline marker';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel =>
      'Remove timeline marker';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      'Remove marker at playhead';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => 'Delete marker?';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'This removes the marker from the timeline. Your edit stays intact.';

  @override
  String get videoEditorVolumeLongPressHint => 'Mute or unmute all tracks';

  @override
  String get videoEditorSplitFailed => 'Split failed. Please try again.';

  @override
  String get videoEditEditSubtitles => 'Edit subtitles';

  @override
  String get subtitleEditorTitle => 'Edit subtitles';

  @override
  String get subtitleEditorSave => 'Save';

  @override
  String get subtitleEditorProcessing =>
      'Subtitles are still being generated. Check back in a moment.';

  @override
  String get subtitleEditorNoSpeech =>
      'No speech was detected in this video, so there\'s nothing to caption.';

  @override
  String get subtitleEditorWriteOwn => 'Write them yourself';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'This video already has subtitles. If you write new ones, saving replaces the old ones.';

  @override
  String get subtitleEditorAddCue => 'Add a line';

  @override
  String get subtitleEditorRemoveCue => 'Remove this line';

  @override
  String get subtitleEditorPreviewUnavailable =>
      'The video can\'t be played right now, but you can still fix the captions.';

  @override
  String get subtitleEditorPlayPreview => 'Play the video';

  @override
  String get subtitleEditorPausePreview => 'Pause the video';

  @override
  String get subtitleEditorInvalidHint =>
      'Every line needs text and an end after its start.';

  @override
  String get subtitleEditorLoadError => 'Couldn\'t load subtitles. Try again.';

  @override
  String get subtitleEditorSaveSuccess => 'Subtitles updated';

  @override
  String get subtitleEditorSaveError => 'Couldn\'t save subtitles. Try again.';

  @override
  String get subtitleEditorRetry => 'Retry';

  @override
  String get subtitleEditorCueHint => 'Caption text';

  @override
  String get imageCropEditorRotateLabel => 'Rotate';

  @override
  String get imageCropEditorFlipLabel => 'Flip';

  @override
  String get imageCropEditorResetLabel => 'Reset';

  @override
  String get imageCropEditorCloseSemanticLabel => 'Cancel cropping';

  @override
  String get imageCropEditorDoneSemanticLabel => 'Apply crop';

  @override
  String get imageCropEditorProcessing => 'Applying crop…';

  @override
  String get backgroundUploadNotificationTitle => 'Uploading video';

  @override
  String get monetizationSettingsTitle => 'Creator Support';

  @override
  String get monetizationSettingsSubtitle => 'Add tip and subscription links';

  @override
  String get monetizationSettingsIntroTitle => 'Outbound links only';

  @override
  String get monetizationSettingsIntroBody =>
      'Add creator-controlled destinations. Divine never handles the payment or unlocks in-app content from these links.';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active links on your profile',
      one: '$count active link on your profile',
    );
    return '$_temp0';
  }

  @override
  String get monetizationSettingsTipSection => 'Send a tip';

  @override
  String get monetizationSettingsSubscriptionSection => 'Subscribe / support';

  @override
  String get monetizationSettingsSave => 'Save support links';

  @override
  String get monetizationSettingsSaving => 'Saving...';

  @override
  String get monetizationSettingsSaved => 'Support links updated';

  @override
  String get monetizationSettingsSaveFailed =>
      'Could not save support links. Check your connection and try again.';

  @override
  String get monetizationSettingsErrorEmpty => 'Add a handle or URL.';

  @override
  String get monetizationSettingsErrorInvalid =>
      'That link does not look right.';

  @override
  String get monetizationSettingsErrorWrongProvider =>
      'Use a link for this provider.';

  @override
  String get monetizationSettingsHintCashApp => '\$cashtag or cash.app link';

  @override
  String get monetizationSettingsHintPayPal => 'PayPal.me handle or link';

  @override
  String get monetizationSettingsHintVenmo => 'Venmo handle or link';

  @override
  String get monetizationSettingsHintPatreon => 'Patreon handle or link';

  @override
  String get monetizationSettingsHintSubstack => 'Substack domain or link';

  @override
  String get monetizationSettingsHintMedium => 'Medium handle or link';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'Open Collective slug or link';

  @override
  String get profileSupportSheetTitle => 'Support this creator';

  @override
  String get profileSupportSheetBody =>
      'These links open outside Divine. Nothing here unlocks content in the app.';

  @override
  String get profileSupportTipSection => 'Send a tip';

  @override
  String get profileSupportSubscriptionSection => 'Subscribe / support';

  @override
  String get profileSupportButtonLabel => 'Support';

  @override
  String get monetizationTipsSettingsTitle => 'Tips';

  @override
  String get monetizationTipsSettingsSubtitle => 'Add optional tip links';

  @override
  String get monetizationTipsSettingsIntroTitle => 'Optional tips only';

  @override
  String get monetizationTipsSettingsIntroBody =>
      'Tips are optional user-to-user gifts. They do not unlock content, subscriptions, features, ranking, visibility, or access in Divine.';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active tip links on your profile',
      one: '$count active tip link on your profile',
    );
    return '$_temp0';
  }

  @override
  String get monetizationTipsSettingsSave => 'Save tip links';

  @override
  String get monetizationTipsSettingsSaved => 'Tip links updated';

  @override
  String get profileTipButtonLabel => 'Tip';

  @override
  String get profileTipSheetTitle => 'Tip this creator';

  @override
  String get profileTipSheetBody =>
      'Tips open outside Divine. They are optional and do not unlock content, subscriptions, features, or access in Divine.';

  @override
  String get settingsStorageTitle => 'Storage';

  @override
  String get settingsStorageUsedByDivine => 'Used by Divine';

  @override
  String get settingsStorageCacheLegend => 'Cache';

  @override
  String get settingsStorageOtherLegend => 'Other apps and system';

  @override
  String get settingsStorageFreeLegend => 'Free space';

  @override
  String get settingsStorageFreeUpSpace => 'Free up space';

  @override
  String settingsStorageFreeUpButton(String size) {
    return 'Free up $size';
  }

  @override
  String get settingsStorageFreeUpHint => 'Your clips and drafts stay.';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return 'Free up $size?';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'This removes cached videos, thumbnails and files no clip or draft uses anymore. Your clips and drafts stay.';

  @override
  String get settingsStorageFreeUpConfirmAction => 'Free up';

  @override
  String settingsStorageFreedUp(String size) {
    return 'Freed up $size';
  }

  @override
  String get settingsStorageVideoCacheTitle => 'Video cache';

  @override
  String get settingsStorageVideoCacheDescription =>
      'Videos you watch are kept for a while so they start right away next time.';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return 'Automatic, up to $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return 'Up to $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => 'Fix problems';

  @override
  String get settingsStorageFixProblemsSubtitle =>
      'Check your clips or reset app data';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips can\'t be played',
      one: '$count clip can\'t be played',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle =>
      'The video file is missing. Tap to remove.';

  @override
  String settingsStorageTrashTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count deleted clips',
      one: '$count deleted clip',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'Still taking up $size. Tap to empty the trash.';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'This includes clips from your other accounts on this device.';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recordings aren\'t in your library',
      one: '$count recording isn\'t in your library',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '$size in use. Tap to delete.';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count recordings?',
      one: 'Delete $count recording?',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'No clip or draft uses these recordings, but they\'re still your videos. Deleting them frees up $size. This can\'t be undone.',
      one:
          'No clip or draft uses this recording, but it\'s still your video. Deleting it frees up $size. This can\'t be undone.',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => 'Recordings deleted';

  @override
  String get settingsStorageChecking => 'Checking…';

  @override
  String get settingsStorageMeasuring => 'Measuring…';

  @override
  String get settingsStorageContentSectionTitle => 'Your clips and drafts';

  @override
  String get settingsStorageLibraryDescription =>
      'Check for broken clips whose video file is missing.';

  @override
  String get settingsStorageScanButton => 'Check library';

  @override
  String get settingsStorageLibraryHealthy => 'No broken clips found';

  @override
  String get settingsStorageBrokenClipsRemoved => 'Broken clips removed';

  @override
  String get settingsStorageError => 'Something went wrong';

  @override
  String get settingsStorageMaxVideoCacheLabel => 'Maximum video cache';

  @override
  String get settingsStorageAutoCacheTitle => 'Size it automatically';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'Shrinks as your phone fills up to help keep storage free.';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return 'Using up to $size for videos';
  }

  @override
  String get settingsStorageAutoCacheLowSpace =>
      'Smaller than usual because your phone is low on space';

  @override
  String settingsStorageApproxVideos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '≈ $count videos',
      one: '≈ $count video',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle => 'Remove broken clips?';

  @override
  String get settingsStorageRepairDescription =>
      'If the app keeps crashing or acting strange, resetting its local data usually fixes it. Your clips and drafts stay.';

  @override
  String get settingsStorageRepairButton => 'Reset app data';

  @override
  String get settingsStorageRepairConfirmTitle => 'Reset app data?';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'This clears cached feed data and temporary files. Your clips, drafts, settings and sign-in stay, but you\'ll need to restart the app afterwards.';

  @override
  String settingsStorageRepairFootprint(String size) {
    return '$size will be removed';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'Reset';

  @override
  String get settingsStorageRepairInProgress => 'Resetting…';

  @override
  String get settingsStorageRepairSuccess =>
      'Done — restart the app to finish.';

  @override
  String get settingsStorageRepairFailure =>
      'Couldn\'t reset everything. Try again after a restart.';

  @override
  String get nostrSettingsSignatureVerification => 'Signature verification';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'Choose when Divine checks relay event signatures. Event IDs are always validated first.';

  @override
  String get nostrSettingsSignatureVerificationAll => 'All relays';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      'Safest. Verify every relay event signature.';

  @override
  String get nostrSettingsSignatureVerificationUntrusted => 'Untrusted relays';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      'Skip checks for relays already in your configured pool.';

  @override
  String get nostrSettingsSignatureVerificationNonDivine => 'Non-Divine relays';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'Trust Divine relays, verify the rest.';

  @override
  String get settingsCrosspostingTitle => 'Crossposting';

  @override
  String get settingsCrosspostingSubtitle =>
      'Share your videos to other platforms';

  @override
  String get crosspostingSignInRequired =>
      'Sign in with Divine to manage crossposting';

  @override
  String get crosspostingLoadFailed =>
      'Couldn\'t load your crossposting settings';

  @override
  String get crosspostingNoPlatforms =>
      'No crossposting platforms are available right now';

  @override
  String get crosspostingRetry => 'Retry';

  @override
  String get crosspostingNotConnected => 'Not connected';

  @override
  String get crosspostingConnected => 'Connected';

  @override
  String get crosspostingNeedsReconnect => 'Needs reconnecting';

  @override
  String get crosspostingConnect => 'Connect';

  @override
  String get crosspostingReconnect => 'Reconnect';

  @override
  String get crosspostingDisconnect => 'Disconnect';

  @override
  String get crosspostingModeOff => 'Off';

  @override
  String get crosspostingModeManual => 'Manual';

  @override
  String get crosspostingModeManualSubtitle => 'You choose per video';

  @override
  String get crosspostingModeAutomatic => 'Automatic';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'Future videos post automatically — only videos published after you turn this on';

  @override
  String get crosspostingNotConnectedError =>
      'Connect this platform first to change how it posts.';

  @override
  String get crosspostingGenericError => 'Something went wrong. Try again.';

  @override
  String get crosspostingCallbackTimeoutError =>
      'We never heard back from the sign-in page. If you finished connecting there, refresh — your account may already be linked.';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return '$platform connected';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return 'Couldn\'t connect $platform';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return 'Connection was canceled on $platform';
  }

  @override
  String get supporterMembershipBody =>
      'Help keep Divine human, independent, and open. Your membership supports the network.';

  @override
  String get supporterRecognitionDisclaimer =>
      'Divine confirms supporter status after the store verifies your purchase. Public recognition is optional. A Supporter badge is not identity verification.';

  @override
  String get supporterBadgeLabel => 'Supporter';

  @override
  String get supporterStickerPacks =>
      'Supporters unlock extra sticker packs for videos and chat.';

  @override
  String get supporterJoinLabel => 'Become a supporter';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name is a $badge';
  }

  @override
  String get supporterLightboxBadge => 'Divine Supporter';

  @override
  String get supporterLightboxBody =>
      'Supporting the independent app for a more open, creative internet.';

  @override
  String get supporterLightboxBenefitIndependent =>
      'Helps keep Divine independent';

  @override
  String get supporterLightboxBenefitFeatures =>
      'Supports new exciting features';

  @override
  String get supporterLightboxBenefitCommunity =>
      'Powers a more creative community';

  @override
  String get supporterLightboxMaybeLater => 'Maybe later';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Divine Supporters';

  @override
  String get supporterTileSubtitle =>
      'Support Divine with an optional monthly or annual subscription.';

  @override
  String get supporterHeroTitle => 'A Divinely human corner of the internet.';

  @override
  String get supporterActiveBadge =>
      'You\'re a Divine Supporter. Thank you for keeping this going.';

  @override
  String get supporterPreparingCheckout => 'Preparing checkout…';

  @override
  String get supporterPurchasePending => 'Your purchase is pending approval.';

  @override
  String get supporterPurchaseConfirming => 'Confirming your support…';

  @override
  String get supporterStoreChecking => 'Checking the store…';

  @override
  String get supporterUnavailable =>
      'Supporter subscriptions are not available here right now.';

  @override
  String get supporterStoreNotInThisBuild =>
      'Memberships in this version of Divine go through Google Play or the App Store. Other ways to back Divine are on the way.';

  @override
  String get supporterPricePerMonth => 'per month';

  @override
  String get supporterPricePerYear => 'per year';

  @override
  String supporterSavePercent(String percent) {
    return 'Save $percent';
  }

  @override
  String get supporterRestorePurchases => 'Restore purchases';

  @override
  String get supporterTermsOfUse => 'Terms of Use';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'Plans renew automatically at the price shown until you cancel. Cancel anytime in your App Store subscription settings, at least 24 hours before the next renewal.';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'Plans renew automatically at the price shown until you cancel. Cancel anytime in your Google Play subscription settings, at least 24 hours before the next renewal.';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'Divine Confirmation is included with Supporter. After you become a Supporter, cancel your separate Divine Confirmation subscription in your App Store settings so you aren\'t billed for both.';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'Divine Confirmation is included with Supporter. After you become a Supporter, cancel your separate Divine Confirmation subscription in your Google Play settings so you aren\'t billed for both.';

  @override
  String get supporterDismissError => 'Dismiss error';

  @override
  String get supporterErrorStoreUnavailable =>
      'The store is unavailable on this device.';

  @override
  String get supporterErrorPurchaseFailed =>
      'The purchase did not complete. You were not charged.';

  @override
  String get supporterErrorOfferChanged =>
      'The price or offer changed before you paid. You were not charged. Check the plans and try again.';

  @override
  String get supporterErrorPurchasePending =>
      'Your purchase is pending approval.';

  @override
  String get supporterErrorRestoreFailed =>
      'No supporter subscription was found to restore.';

  @override
  String get supporterErrorOwnershipConflict =>
      'This purchase belongs to another Divine account.';

  @override
  String get supporterErrorVerificationUnavailable =>
      'Divine could not confirm supporter status right now.';

  @override
  String get supporterErrorUnknown => 'Something went wrong. Please try again.';

  @override
  String get profileNotifyBellOff => 'Get notified about new vines';

  @override
  String get profileNotifyBellOn => 'Stop notifying me about new vines';

  @override
  String get profileNotifyUpdateFailed => 'Couldn\'t save that. Try again?';

  @override
  String get savedSoundYourLabel => 'Your label';

  @override
  String get savedSoundAddHashtags => 'Add hashtags';

  @override
  String get savedSoundDeviceOnly =>
      'Audio stays on this device. Details sync across your devices.';

  @override
  String get savedSoundDetailsRetry =>
      'Couldn’t save those details. Tap to retry.';

  @override
  String get savedSoundFallbackTitle => 'Saved sound';

  @override
  String get savedSoundPreviewAction => 'Preview sound';

  @override
  String get savedSoundEditAction => 'Edit sound details';

  @override
  String get savedSoundRemoveAction => 'Remove saved sound';

  @override
  String get savedSoundOpenAction => 'Open sound';

  @override
  String get savedSoundReuseUnavailable =>
      'Can\'t be used in new videos anymore';

  @override
  String get savedSoundClearHashtagFilter => 'Clear hashtag filter';

  @override
  String get soundAllowRemix => 'Allow others to remix this sound';

  @override
  String get soundReuseUnavailable => 'This sound can\'t be remixed right now.';

  @override
  String get soundPublicCredit => 'Public sound credit';

  @override
  String get soundCreditRequired => 'Add public sound credit before posting.';

  @override
  String get soundSharedAs => 'Shared as';

  @override
  String get soundOwnWork => 'I made this sound';

  @override
  String soundCreatorBy(String creator) {
    return 'By $creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return 'Shared by $publisher';
  }

  @override
  String get soundRemixingAllowed => 'Remixing allowed';

  @override
  String get soundCreditOnly => 'Credit only';

  @override
  String get soundCreditTitleLabel => 'Sound title';

  @override
  String get soundCreditCreatorLabel => 'Creator';

  @override
  String get soundCreditSourceUrlLabel => 'Source URL';

  @override
  String get soundCreditPublicHashtagsLabel => 'Public hashtags';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel =>
      'Cancel tag selection';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel =>
      'Apply selected tags';

  @override
  String get userPickerCancelSemanticLabel => 'Cancel user selection';

  @override
  String get userPickerConfirmSemanticLabel => 'Confirm selected users';

  @override
  String get userPickerClearSelectionSemanticLabel => 'Clear user selection';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'Cancel content warning selection';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      'Apply selected content warnings';

  @override
  String get videoEditorCloseEditorSemanticLabel => 'Close video editor';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel =>
      'Continue to post details';

  @override
  String get videoEditorWatermarkLabel => 'Watermark';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return 'Discard changes in $tool';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return 'Apply changes in $tool';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => 'Remove audio';

  @override
  String rgbColorSemanticLabel(int red, int green, int blue) {
    return 'RGB $red, $green, $blue';
  }

  @override
  String videoEditorColorPickerSwatchSemanticLabel(
    String picker,
    String color,
  ) {
    return '$picker, $color';
  }

  @override
  String get connectedAccountsTitle => 'Connected accounts';

  @override
  String get connectedShareDetail =>
      'Share your videos for free. No subscription or verified profile link required.';

  @override
  String get connectedVerifyDetail =>
      'Show which profiles you own with Divine Confirmation or a free proof post where supported.';

  @override
  String get connectedLoginTitle => 'Manage Divine sign-in';

  @override
  String get connectedLoginDetail =>
      'Review sign-in and recovery options in your browser.';

  @override
  String get connectedSignInUnavailable =>
      'Sign-in is unavailable here. Try again in a supported browser.';

  @override
  String get connectedProfessionalOnly =>
      'Use an Instagram creator or business account.';

  @override
  String get verifyTitle => 'Verified accounts';

  @override
  String get verifySignedOutMessage => 'Sign in to link your accounts.';

  @override
  String get verifyIntro =>
      'Link accounts you already have, so people can tell it\'s really you.';

  @override
  String get verifyLoadFailed => 'Couldn\'t load your links.';

  @override
  String get verifyRetry => 'Try again';

  @override
  String get verifyLinkedSectionTitle => 'Linked';

  @override
  String get verifyVerifierUnreachable =>
      'Couldn\'t reach the verifier, so these show as unchecked.';

  @override
  String get verifyAddSectionTitle => 'Add an account';

  @override
  String get verifyAllPlatformsLinked =>
      'You\'ve linked everything we support.';

  @override
  String get verifyStatusVerified => 'Verified';

  @override
  String get verifyStatusUnverified => 'Not verified';

  @override
  String get verifyStatusSignInExpired => 'Sign-in expired';

  @override
  String get verifyStatusAccountChanged => 'Account changed';

  @override
  String get verifyStatusNeedsConfirmation => 'Needs Confirmation';

  @override
  String get verifyConfirmationTitle => 'Divine Confirmation';

  @override
  String get verifyConfirmationHeroBody =>
      'Get a Confirmed checkmark on your profile that shows your linked accounts, and link accounts by signing in.';

  @override
  String get verifyConfirmationIncludedTitle => 'What\'s included';

  @override
  String get verifyConfirmationIncludedCheckmark =>
      'Confirmed checkmark on your profile';

  @override
  String get verifyConfirmationIncludedSignIn => 'Link accounts by signing in';

  @override
  String get verifyConfirmationUnavailable =>
      'Divine Confirmation isn\'t available to buy here yet.';

  @override
  String get verifyConfirmationPurchaseConfirming =>
      'Confirming your purchase…';

  @override
  String get verifyConfirmationAlreadyHave =>
      'You already have Divine Confirmation.';

  @override
  String get verifyConfirmationPurchased =>
      'Purchase complete. Thanks for getting Divine Confirmation!';

  @override
  String get verifyConfirmationErrorNotConfirmed =>
      'Your purchase went through, but Divine couldn\'t confirm it yet. Try Restore purchases in a little while.';

  @override
  String get verifyConfirmationErrorServiceUnavailable =>
      'Divine can\'t take this purchase right now. You weren\'t charged. Try again in a bit.';

  @override
  String get verifyConfirmationErrorRestoreFailed =>
      'The store couldn\'t restore your purchases. Try again in a bit.';

  @override
  String get verifyConfirmationErrorRefused =>
      'Divine couldn\'t accept this purchase. Please contact support so we can sort it out.';

  @override
  String get verifyConfirmationReceivedNotActive =>
      'We\'ve got your purchase, but Divine Confirmation isn\'t active yet. Check back in a little while, and contact support if it still isn\'t on.';

  @override
  String get verifyConfirmationIncludedNotActive =>
      'Divine Confirmation comes with your Supporter membership, so you don\'t need to buy it. If it isn\'t working yet, check back in a few minutes or contact support.';

  @override
  String get verifyConfirmationUnfinishedPurchase =>
      'Already paid for Divine Confirmation? Tap Restore purchases to finish setting it up.';

  @override
  String get verifyConfirmationStoreOnly =>
      'Divine Confirmation is available in the App Store and Google Play versions of Divine.';

  @override
  String get verifyConfirmationCardTitle => 'Link by signing in';

  @override
  String get verifyConfirmationCardBody =>
      'One-tap linking is part of Divine Confirmation.';

  @override
  String get verifyGetConfirmation => 'Get Divine Confirmation';

  @override
  String get verifyProofAlwaysAvailable => 'Proof posts are always available';

  @override
  String get verifyConfirmationSheetTitle =>
      'Linking by signing in needs Divine Confirmation';

  @override
  String get verifyConfirmationSheetSubtitle =>
      'You can still link this account with a proof post.';

  @override
  String get verifyConfirmationSheetUseProof => 'Use a proof post';

  @override
  String verifyUnlinkSemanticLabel(String platform, String identity) {
    return 'Unlink $platform account $identity';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return 'Unlink $platform?';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identity stops showing on your profile. You can link it again later, but you will have to sign in or post a new proof.';
  }

  @override
  String get verifyUnlinkConfirmCta => 'Unlink';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return 'Link your $platform account';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => 'One tap';

  @override
  String get verifyOneTapWithConfirmationBadge => 'One tap with Confirmation';

  @override
  String get verifyRenewConfirmation => 'Renew Confirmation';

  @override
  String verifyRenewConfirmationSemanticLabel(
    String platform,
    String identity,
  ) {
    return 'Renew Divine Confirmation to restore $platform account $identity';
  }

  @override
  String verifyConnectSignInLifetime(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '$days day',
    );
    return 'Sign-in links last $_temp0. After that, sign in again to keep the link.';
  }

  @override
  String verifyConnectOauthExplainer(String platform) {
    return 'Sign in to $platform and we\'ll handle the rest. Nothing gets posted.';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return 'Continue with $platform';
  }

  @override
  String verifyConnectSignedInTitle(String platform, String account) {
    return 'Signed in to $platform as $account.';
  }

  @override
  String get verifyConnectSignedInCta => 'Link to my Divine account';

  @override
  String get verifyConnectSignedInCancel => 'Cancel';

  @override
  String get verifyConnectProofTitle => 'Or post a proof';

  @override
  String get verifyConnectProofExplainer =>
      'Post your npub on your account, then paste the link to that post.';

  @override
  String get verifyPreviewPost => 'Preview proof post';

  @override
  String get verifyShowOnlyNpub => 'Show only my npub';

  @override
  String get verifyCopyPost => 'Copy proof post';

  @override
  String get verifyPostCopied => 'Proof post copied';

  @override
  String verifyPostTemplate(String profileUrl, String npub) {
    return 'I\'m on Divine, bringing back six-second loops made by real people.\n\n$profileUrl\n\nMy Divine public key is $npub';
  }

  @override
  String get verifyNpubLabel => 'Your npub';

  @override
  String get verifyCopyNpubSemanticLabel => 'Copy your npub';

  @override
  String get verifyNpubCopied => 'npub copied';

  @override
  String get verifyIdentityLabel => 'Account name';

  @override
  String get verifyProofLabel => 'Link to your post';

  @override
  String get verifyConnectProofCta => 'Check and link';

  @override
  String get verifyErrorProofRejected =>
      'That didn\'t check out. Check the link and the account name, then try again.';

  @override
  String get verifyErrorProofMissingNpub =>
      'We couldn\'t find your npub in that post.';

  @override
  String get verifyErrorDiscordDmLink =>
      'That\'s a link to a DM, which our bot can\'t read. Post your npub in a server channel instead.';

  @override
  String get verifyErrorDiscordChannelLink =>
      'That\'s a link to the channel, not your message. Long-press your message and pick Copy Message Link.';

  @override
  String get verifyErrorDiscordMessageNotFound =>
      'We couldn\'t find that message. Check the link, and make sure the message is still up.';

  @override
  String get verifyErrorDiscordBotNoAccess =>
      'Our bot can\'t read that channel. Post your npub somewhere it can see.';

  @override
  String get verifyErrorDiscordAuthorMismatch =>
      'That message is from a different account. Use your Discord username — the one on your profile, not your display name.';

  @override
  String get verifyErrorDiscordContentUnavailable =>
      'We couldn\'t read that message\'s text. That\'s on us — please tell support.';

  @override
  String get verifyErrorVerifierUnreachable =>
      'Couldn\'t reach the verifier. Try again in a moment.';

  @override
  String get verifyErrorOauthFailed =>
      'That didn\'t go through. Give it another go.';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => 'Enter your handle first.';

  @override
  String get verifyErrorPublishFailed =>
      'Verified, but no relay took the update. Try again.';

  @override
  String get verifyErrorConfirmationRequired =>
      'Linking by signing in needs Divine Confirmation. You can still link with a proof post.';

  @override
  String get verifyErrorConfirmationUnavailable =>
      'Couldn\'t check Divine Confirmation right now. Try again in a few minutes.';

  @override
  String get verifyErrorConfirmationPending =>
      'This can take a minute after buying. Try again shortly.';

  @override
  String get verifyErrorOauthUnavailable =>
      'One-tap sign-in isn\'t set up for this one yet. Use the proof post below.';

  @override
  String get verifyConnectProofExplainerGithub =>
      'Make a public gist with your npub in the first file, then paste the gist link.';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'Post your npub in a Discord channel our bot can read, then paste the message link. A server invite proves nothing.';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'Tweet your npub from that account, then paste the link to the tweet.';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'Post your npub from that account, then paste the link. The account name needs its instance — mastodon.social/@example, not just example.';

  @override
  String get verifyConnectProofExplainerTelegram =>
      'The channel gets linked, not your Telegram account. It needs a public link first (Telegram makes new ones private). Post your npub there and paste the message link.';

  @override
  String get verifyConnectProofExplainerBluesky =>
      'Signed in above? Nothing else needed. Otherwise post your npub and paste the link to that post.';

  @override
  String get verifyConnectProofExplainerTiktok =>
      'Put your npub in a video caption, then paste the link to that video.';

  @override
  String get verifyConnectProofExplainerYoutube =>
      'Put your npub in a video description, then paste the link to that video.';

  @override
  String verifyLinkedConfirmation(String platform) {
    return '$platform is linked.';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'That\'s a private channel or an invite. Give the channel a public link, then paste the message link.';

  @override
  String get verifyErrorRemoveFailed => 'Couldn\'t unlink that. Try again.';

  @override
  String get verifyErrorLinksUnreadable =>
      'Couldn\'t read your current links, so nothing was changed. Check your connection and try again.';

  @override
  String get verifyChannelLabel => 'Channel name';

  @override
  String get verifyHowItWorksTitle => 'How does it work?';

  @override
  String get verifyHowItWorksIntro =>
      'Think of it as a handshake between two accounts:';

  @override
  String get verifyHowItWorksYourSide =>
      'Your Divine profile says: “I\'m @example on Twitter.”';

  @override
  String get verifyHowItWorksOtherSide =>
      'Your Twitter account confirms: “Yes, that Divine profile is mine.”';

  @override
  String get verifyHowItWorksBothSides =>
      'We check both sides. If they match, you\'re verified. Nobody can fake it — someone can copy your name and photo, but they can\'t post from your real account.';

  @override
  String get verifyHowItWorksOwnership =>
      'The links live on your own Nostr identity, so you can remove any of them here whenever you want.';

  @override
  String get generalSettingsSectionIdentity => 'Identity';

  @override
  String get libraryFilterAll => 'All';

  @override
  String get libraryFilterArchive => 'Archive';

  @override
  String get libraryFilterDeleted => 'Deleted';

  @override
  String get libraryCategoryNewChipLabel => 'New';

  @override
  String get libraryCategoryCreateSemanticLabel => 'Create a category';

  @override
  String get libraryCategoryCreateTitle => 'New category';

  @override
  String get libraryCategoryCreateAction => 'Create';

  @override
  String get libraryCategoryRenameTitle => 'Rename category';

  @override
  String get libraryCategoryRenameAction => 'Rename';

  @override
  String get libraryCategoryDeleteAction => 'Delete category';

  @override
  String get libraryCategoryNameLabel => 'Category name';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'Your clips stay put. They just move back to All.';

  @override
  String get libraryCategoryManageSemanticLabel =>
      'Rename or delete this category';

  @override
  String get libraryCategoryMoveTitle => 'Move to';

  @override
  String get libraryCategoryMoveNone => 'No category';

  @override
  String get libraryCategoryMoveNewCategory => 'New category';

  @override
  String get libraryArchiveAction => 'Archive';

  @override
  String get libraryUnarchiveAction => 'Unarchive';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Keep in these categories?',
      one: 'Keep in this category?',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return 'Keep in $name';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed =>
      'Keep in their categories';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return 'Remove from $name';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed =>
      'Remove from their categories';

  @override
  String get libraryMoveSelectedClipsTooltip => 'Move selected clips';

  @override
  String get libraryCategoryEmptyTitle => 'Nothing filed here yet';

  @override
  String get libraryCategoryEmptySubtitle =>
      'Select a few clips and move them into this category.';

  @override
  String get libraryArchiveEmptyTitle => 'Nothing archived';

  @override
  String get libraryArchiveEmptySubtitle =>
      'Archived clips wait here, out of the way of your main library.';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips moved to $name',
      one: '1 clip moved to $name',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips removed from their category',
      one: '1 clip removed from its category',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips archived',
      one: '1 clip archived',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips back in your library',
      one: '1 clip back in your library',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'Change email';

  @override
  String get accountSettingsChangeEmailSubtitle =>
      'Move your account to a different address';

  @override
  String get accountSettingsChangePassword => 'Change password';

  @override
  String get accountSettingsChangePasswordSubtitle =>
      'Pick a new password for signing in';

  @override
  String get accountCredentialsNeedsSignIn =>
      'Your session ran out. Sign in again to make this change.';

  @override
  String get accountCredentialsPasswordNotSet =>
      'You signed in with Google or Apple, so there\'s no password yet. We can email you a link to set one.';

  @override
  String get accountCredentialsPasswordSetupSend => 'Email me a link';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'Check your email for a link to set your password.';

  @override
  String get accountCredentialsRateLimited =>
      'Too many tries. Give it a few minutes.';

  @override
  String get accountCredentialsNetwork =>
      'Couldn\'t reach Divine. Check your connection and try again.';

  @override
  String get accountCredentialsUnknown =>
      'That didn\'t work. Please try again.';

  @override
  String get changePasswordSubtitle =>
      'Type your current password, then pick a new one.';

  @override
  String get changePasswordCurrentLabel => 'Current password';

  @override
  String get changePasswordWrongCurrent => 'That\'s not your current password.';

  @override
  String get changePasswordSuccess => 'Password changed.';

  @override
  String get changeEmailSubtitle =>
      'We\'ll send a link to your new address. If there\'s already an email on your account, we\'ll send a link there too.';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'On your account: $email';
  }

  @override
  String get changeEmailNewLabel => 'New email';

  @override
  String get changeEmailPasswordLabel => 'Your password';

  @override
  String get changeEmailSameAsCurrent => 'That\'s already your email address.';

  @override
  String get changeEmailWrongPassword => 'That\'s not your password.';

  @override
  String get changeEmailSubmit => 'Request confirmation';

  @override
  String get changeEmailSentTitle => 'Check your email';

  @override
  String changeEmailSentMessage(String email) {
    return 'Open the link at $email. If there\'s already an email on your account, open the link there too.';
  }

  @override
  String get changeEmailSentExpiry => 'Each link expires after 24 hours.';

  @override
  String get changeEmailSentDone => 'Got it';

  @override
  String searchUserVideoCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount videos',
      one: '$formattedCount video',
    );
    return '$_temp0';
  }

  @override
  String get socialProofMutual => 'Mutual';

  @override
  String get socialProofFollowsYou => 'Follows you';

  @override
  String get socialProofYouFollow => 'You follow';

  @override
  String socialProofFollowerCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount followers',
      one: '$formattedCount follower',
    );
    return '$_temp0';
  }

  @override
  String get feedOutageMessage =>
      'Videos aren\'t loading right now.\nIt\'s us, not you — we\'re on it.';

  @override
  String get feedOfflineMessage =>
      'You\'re offline.\nCheck your connection and try again.';

  @override
  String get dbFailureTitle => 'couldn\'t unlock your local database';

  @override
  String get dbFailureAdviceResettable =>
      'A restart won\'t fix this one. Resetting the local database below gives Divine a clean start — your account stays.';

  @override
  String get dbFailureAdviceRestart =>
      'Restart Divine after unlocking your device. If this keeps happening, update the app or contact support.';

  @override
  String get dbFailureAdviceHotJournal =>
      'Try restarting Divine once. If this keeps happening, update the app or contact support. Your local data is still here.';

  @override
  String dbFailureDiagnostic(String code) {
    return 'Diagnostic: $code';
  }

  @override
  String get dbFailureCloseApp => 'close Divine';

  @override
  String get dbFailureResetAction => 'reset local database';

  @override
  String get dbFailureConfirmTitle => 'reset your local database?';

  @override
  String get dbFailureConfirmBody =>
      'Your account stays. Drafts and clips saved on this device are deleted — messages and feeds come back from the network.';

  @override
  String get dbFailureResetConfirm => 'reset local database now';

  @override
  String get dbFailureCancel => 'cancel';

  @override
  String get dbFailureResetFailed =>
      'That didn\'t work. Close Divine and try again.';

  @override
  String get dbFailureResetDoneTitle => 'local database reset';

  @override
  String get dbFailureResetDoneBody =>
      'Close Divine and open it again — the next launch builds a fresh local database.';

  @override
  String get authSignInOptionsInfo => 'About sign-in options';

  @override
  String get authShowPassword => 'Show password';

  @override
  String get authHidePassword => 'Hide password';

  @override
  String get followUserSemanticLabel => 'Follow user';

  @override
  String get unfollowUserSemanticLabel => 'Unfollow user';

  @override
  String get commentsLoadingSemanticLabel => 'Loading comments';

  @override
  String get analyticsWindowAll => 'All';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'Follow user $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'Unfollow user $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price / month';
  }

  @override
  String supporterTierAnnualLabel(String title, String price) {
    return '$title — $price / year';
  }

  @override
  String supporterTierLabel(String title, String price) {
    return '$title — $price';
  }

  @override
  String get videoDetailHiddenBySettingsTitle => 'Hidden by your settings';

  @override
  String videoDetailHiddenByHostFilterBody(String host) {
    return 'This one\'s hosted on $host, and you\'re set to only show Divine-hosted videos.';
  }

  @override
  String get videoDetailHiddenByContentFilterBody =>
      'Your content filters are hiding this one.';

  @override
  String get videoDetailHiddenByProvenanceFilterBody =>
      'We haven\'t verified that this one came from a camera, and you\'re set to only show camera-verified videos.';

  @override
  String get videoDetailHiddenShowAnyway => 'Show it anyway';

  @override
  String get videoDetailHiddenOpenSettings => 'Change setting';

  @override
  String get safetySettingsShowVerifiedOnly =>
      'Only show camera-verified videos';

  @override
  String get safetySettingsShowVerifiedOnlySubtitle =>
      'Hide videos whose camera proof we haven\'t verified. Vine archive videos are always shown.';

  @override
  String get accountStatusTitle => 'Account status';

  @override
  String get accountStatusTileSubtitleRestricted =>
      'Your account is restricted';

  @override
  String get accountStatusAllClearHeading => 'Everything looks good!';

  @override
  String get profileAccountRestricted => 'Account restricted';

  @override
  String get accountStatusSuspendedHeading => 'Your account is suspended';

  @override
  String get accountStatusSuspendedBody =>
      'You can\'t post, comment, or send messages on Divine right now. Your videos are hidden rather than deleted, and they come back if the suspension is lifted.';

  @override
  String get accountStatusBannedHeading => 'Your account is banned';

  @override
  String get accountStatusBannedBody =>
      'You can\'t post, comment, or send messages on Divine, and your videos have been taken down from Divine.';

  @override
  String get accountStatusAgeClosureHeading => 'Your account has been closed';

  @override
  String get accountStatusAgeClosureAgeRuleBody =>
      'You didn\'t do anything wrong. Divine accounts are for people 16 and older, so we\'ve closed your account and removed your videos.';

  @override
  String get accountStatusAgeClosureFamilyBody =>
      'A parent or guardian can hold their own Divine account and use it with your family. When you turn 16, you\'re welcome to make your own.';

  @override
  String get accountStatusAgeClosureMistakeBody =>
      'Ask a parent or guardian to contact us. If you\'re 16 or older, you can contact us yourself.';

  @override
  String get accountStatusRestrictedHeading => 'Your account is restricted';

  @override
  String get accountStatusRestrictedBody =>
      'Some things you can normally do on Divine are unavailable right now. Updating the app may show you more detail.';

  @override
  String get accountStatusLastKnownBody =>
      'We couldn\'t refresh your status. This is the last status we received.';

  @override
  String get accountStatusUnavailableHeading =>
      'We couldn\'t check your status';

  @override
  String get accountStatusUnavailableBody =>
      'Check your connection and try again.';

  @override
  String get accountStatusSignedOutHeading =>
      'Sign in to check your account status';

  @override
  String get accountStatusSignedOutBody =>
      'There isn\'t a signed-in account to check right now.';

  @override
  String get accountStatusKeysUnaffectedHeading =>
      'Your account still belongs to you';

  @override
  String get accountStatusKeysUnaffectedBody =>
      'This restriction applies to Divine. Your keys and your identity are yours, your followers travel with them, and you can keep using them on other apps and servers that Divine doesn\'t run.';

  @override
  String get accountAppealHeading => 'Think we got this wrong?';

  @override
  String get accountAppealBody =>
      'Contact support and tell us what happened. We may take another look, but we can’t promise the decision will change.';

  @override
  String get accountStatusMoveAccount => 'Move your account';

  @override
  String get accountStatusRetry => 'Try again';

  @override
  String get updateGentleTitle => 'A fresh update';

  @override
  String updateGentleBody(String version) {
    return 'Version $version just dropped';
  }

  @override
  String get updateModerateTitle =>
      'There\'s been an update since you last checked';

  @override
  String get updateUrgentTitle => 'You\'re missing important fixes';

  @override
  String get requiredUpdateTitle => 'Time to update Divine';

  @override
  String get requiredUpdateBody =>
      'This version has a problem we can\'t leave running. Update to keep going. Your drafts and clips stay on this device.';

  @override
  String get requiredUpdateUnavailableTitle =>
      'This version can\'t be used anymore';

  @override
  String get requiredUpdateUnavailableBody =>
      'It has a problem we can\'t leave running, and we can\'t find an update for this device yet. Try again later or contact support. Don\'t delete the app, or you\'ll lose your drafts and clips.';

  @override
  String get updateNotNow => 'Not now';

  @override
  String get updateAction => 'Update';

  @override
  String get announcementViewContest => 'View contest';

  @override
  String get featuredFeedUnavailable =>
      'This featured feed is no longer available.';

  @override
  String updateNewIn(String version) {
    return 'New in $version:';
  }

  @override
  String get settingsUpdateAvailable => 'Update available';

  @override
  String get soundUploadChooseFile => 'Choose an audio file';

  @override
  String get soundUploadSupportedFormats => 'AAC, M4A, MP3, WAV, or FLAC';

  @override
  String get soundUploadChangeFile => 'Change';

  @override
  String get soundUploadReuseNotice =>
      'Anyone on Divine can use this sound in their videos. You\'re credited every time.';

  @override
  String get soundUploadShareAction => 'Share sound';

  @override
  String get soundUploadShared => 'Your sound is live and saved to Sounds.';

  @override
  String get soundUploadFailed => 'Couldn\'t share that sound. Try again.';

  @override
  String get soundUploadSignInFirst => 'Sign in to share a sound.';

  @override
  String get soundUploadAccountRestricted =>
      'Your account is restricted, so this sound couldn\'t be shared.';

  @override
  String get savedSoundDeleteConfirmTitle => 'Delete this sound?';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'It\'s yours, so it comes off Divine\'s sound lists and credits for everyone. The audio file itself stays at its link for now, and videos that already use it keep their audio.';

  @override
  String get savedSoundDeleteForEveryone => 'Delete for everyone';

  @override
  String get savedSoundRemoveLocallyOnly => 'Just remove it from Sounds';

  @override
  String get savedSoundDeleted => 'Sound deleted';

  @override
  String get savedSoundDeleteFailed =>
      'Couldn\'t delete that sound. Try again.';

  @override
  String get savedSoundDeleteFailedNotOwner =>
      'You can only delete sounds you shared.';

  @override
  String get audioPickerTypeGroup => 'Audio';

  @override
  String get soundUploadRetrySaveAction => 'Retry saving to Sounds';

  @override
  String get crosspostingBenefitTitle => 'Take your loops everywhere';

  @override
  String get crosspostingBenefitBody =>
      'Post once on Divine, share straight to Instagram. Your people are already out there — go meet them. Every loop you send carries a little link home, so the next creator finds us too.';

  @override
  String crosspostingBenefitConnect(String platform) {
    return 'Connect $platform';
  }

  @override
  String get crosspostingAutoTitle => 'Set it once';

  @override
  String crosspostingAutoBody(String platform) {
    return 'Every new loop you post goes out to $platform for you — no extra taps. Only applies to loops you publish after you turn it on.';
  }

  @override
  String get crosspostingAutoEnable => 'Turn on automatic';

  @override
  String get settingsAccountTitle => 'Account';

  @override
  String get settingsWhatYouSeeTitle => 'What you see';

  @override
  String get settingsCreateShareTitle => 'Create & share';

  @override
  String get settingsPrivacySafetyTitle => 'Privacy & safety';

  @override
  String get settingsAppPreferencesTitle => 'App preferences';

  @override
  String get settingsConnectionsTitle => 'Connections';

  @override
  String get settingsHelpAboutTitle => 'Help & About Divine';

  @override
  String get settingsCreatorToolsSection => 'Creator tools';

  @override
  String get settingsNostrNetworkSection => 'Nostr network';

  @override
  String get settingsAboutDivineSection => 'About Divine';

  @override
  String get settingsAdvancedSection => 'Advanced';

  @override
  String get settingsAccountSubtitle =>
      'Sign-in, identity, keys, and account data';

  @override
  String get settingsWhatYouSeeSubtitle =>
      'Language, captions, video layout, and filters';

  @override
  String get settingsCreateShareSubtitle =>
      'Recording, publishing, and creator tools';

  @override
  String get settingsPrivacySafetySubtitle =>
      'Usage data, moderation, and blocked accounts';

  @override
  String get settingsAppPreferencesSubtitle =>
      'Appearance, language, storage, and advanced options';

  @override
  String get settingsConnectionsSubtitle =>
      'Apps, relays, media servers, and permissions';

  @override
  String get settingsHelpAboutSubtitle =>
      'Support, legal information, and app details';

  @override
  String get settingsDiscordTitle => 'Join our Discord server';

  @override
  String get settingsDiscordSubtitle => 'Talk to the Divine team and community';

  @override
  String get settingsDiscordOpenError => 'Could not open Discord';

  @override
  String listLoopsCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted loops',
      one: '$formatted loop',
    );
    return '$_temp0';
  }

  @override
  String peopleListsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '$count person',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '$count member',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'View all';

  @override
  String get peopleListsLoadFailed => 'Couldn\'t load this list.';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'Put people on a list and their newest videos land in one feed anyone can watch.';

  @override
  String get peopleListsPublicNotice =>
      'This list is public. Anyone can see its name, description, and people.';

  @override
  String get peopleListsPeopleLabel => 'People';

  @override
  String get peopleListsPeopleNone => 'No people added';

  @override
  String get peopleListsSessionChanged =>
      'Your account or list access changed. Reopen this page to continue.';

  @override
  String get listMemberNamesSeparator => ', ';

  @override
  String listCardSemanticLabel(String name, String visibility, String count) {
    String _temp0 = intl.Intl.selectLogic(
      visibility,
      {
        'private': '$name, Private, $count',
        'other': '$name, $count',
      },
    );
    return '$_temp0';
  }

  @override
  String postPublishCrosspostReconnect(int count, String platforms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Reconnect these accounts in crossposting settings to keep posting: $platforms.',
      one: 'Reconnect $platforms in crossposting settings to keep posting.',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => 'Machine-translated';

  @override
  String get ideasNeedIdeas => 'Need ideas?';

  @override
  String get ideasHide => 'Hide ideas';

  @override
  String get ideasFromVideo => 'From my video';

  @override
  String get ideasSurprise => 'Surprise me';

  @override
  String get ideasPrepare => 'Prepare on-device suggestions';

  @override
  String get ideasUnavailable =>
      'Video ideas aren’t available right now. Try Surprise me.';

  @override
  String get ideasSourceVideo => 'Based on your video';

  @override
  String get ideasSourceTranscript => 'Based on your transcript';

  @override
  String get ideasSourcePremade => 'A little inspiration';

  @override
  String get ideasUseBoth => 'Use both';

  @override
  String get ideasMore => 'More ideas';

  @override
  String get ideasGenerateTranscript => 'Generate transcript';

  @override
  String get ideasEditTranscript => 'Edit transcript';

  @override
  String get ideasTranscript => 'Transcript for ideas';

  @override
  String get ideasTranscriptionNotice =>
      'Transcription uses Divine’s service, with an on-device fallback. Suggested wording stays on your phone. This won’t add subtitles to your post.';

  @override
  String get ideasApplied => 'Idea added. Make it yours.';

  @override
  String get ideasUndo => 'Undo';

  @override
  String get ideasTitleOne => 'A small moment';

  @override
  String get ideasDescriptionOne => 'Felt like sharing this.';

  @override
  String get ideasTitleTwo => 'Here goes';

  @override
  String get ideasDescriptionTwo =>
      'Putting this little bit of my day out there.';

  @override
  String get ideasTitleThree => 'One for the loop';

  @override
  String get ideasDescriptionThree => 'A moment worth keeping.';

  @override
  String get ideasTitleFour => 'Made this';

  @override
  String get ideasDescriptionFour => 'A little something from me.';

  @override
  String get ideasTitleFive => 'No big explanation';

  @override
  String get ideasDescriptionFive => 'Just wanted to share.';

  @override
  String get ideasTitleSix => 'A little bit of today';

  @override
  String get ideasDescriptionSix => 'Leaving this here.';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rooms, $displayCount unread messages',
      one: 'Rooms, $displayCount unread message',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount new',
      one: '$displayCount new',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount unread messages',
      one: '$displayCount unread message',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomLatestMessage(String author, String message) {
    return '$author: $message';
  }

  @override
  String messagesRoomContributors(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount people',
      one: '$displayCount person',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount messages',
      one: '$displayCount message',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => 'Last 24h';

  @override
  String get messagesRoomLoading => 'Checking activity…';

  @override
  String get messagesRoomLoadFailed => 'Activity couldn’t load.';

  @override
  String get messagesRoomEmpty => 'No recent messages. Say hello.';

  @override
  String get messagesDirect => 'Direct';

  @override
  String get messagesRooms => 'Rooms';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'Rooms ($badge)';
  }

  @override
  String get messagesPublicTestRooms => 'Public test rooms';

  @override
  String get messagesPublicTestDisclosure =>
      'These test rooms are public. Anyone with access can read your messages.';

  @override
  String get messagesNoRooms => 'No rooms yet';

  @override
  String get messagesRoomConnectionError =>
      'Can\'t reach this room. Check your connection and try again.';

  @override
  String get followedHashtagsTitle => 'Followed hashtags';

  @override
  String get manageHashtags => 'Manage hashtags';

  @override
  String get followedHashtagsEmpty =>
      'Follow a hashtag from its page to find it here.';

  @override
  String get soundRequestAction => 'Request this sound';

  @override
  String get soundRequestTitle => 'Someone wants to use your sound';

  @override
  String get soundRequestDescription =>
      'Enable sound reuse on this video so anyone can remix with it.';

  @override
  String get soundRequestEnable => 'Enable sound reuse';

  @override
  String get soundRequestSent => 'Sound requested';

  @override
  String get soundReadyTitle => 'Your requested sound is ready';

  @override
  String get soundReadyDescription =>
      'Use it in your next video or save it to your sound library.';

  @override
  String get soundReadyUse => 'Use this sound';

  @override
  String get soundReadySave => 'Save to My Sounds';

  @override
  String get soundRequestSaved => 'Saved';

  @override
  String get inboxRequestsMarkAllReadShort => 'Mark all read';

  @override
  String get inboxRequestsDismissed => 'Dismissed';

  @override
  String get inboxRequestsDismissedEmpty => 'Nothing dismissed';

  @override
  String get inboxRequestDismiss => 'Dismiss';

  @override
  String get inboxRequestRestore => 'Restore';

  @override
  String get inboxThreadMarkRead => 'Mark as read';

  @override
  String get inboxThreadMarkedRead => 'Marked as read';

  @override
  String get videoEditorLayoutLabel => 'Layout';

  @override
  String get videoEditorOpenLayoutSemanticLabel =>
      'Arrange clips in a split screen';

  @override
  String get videoEditorMakeSquareLabel => 'Square';

  @override
  String get videoEditorMakeVerticalLabel => 'Vertical';

  @override
  String get videoEditorMakeSquareSemanticLabel => 'Make the video square';

  @override
  String get videoEditorMakeVerticalSemanticLabel => 'Make the video vertical';

  @override
  String get videoEditorMadeSquareAnnouncement => 'The video is square now';

  @override
  String get videoEditorMadeVerticalAnnouncement => 'The video is vertical now';

  @override
  String get videoEditorLayoutTitle => 'Layout';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'Close layout';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'Place layout';

  @override
  String get videoEditorLayoutPresetSideBySide => 'Side by side';

  @override
  String get videoEditorLayoutPresetStacked => 'Stacked';

  @override
  String get videoEditorLayoutPresetThreeStacked => 'Three rows';

  @override
  String get videoEditorLayoutPresetOneOverTwo => 'One over two';

  @override
  String get videoEditorLayoutPresetGrid => 'Grid of four';

  @override
  String get videoEditorLayoutPresetThreeColumns => 'Three side by side';

  @override
  String get videoEditorLayoutPresetTwoOverOne => 'Two over one';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => 'One beside two';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => 'Two beside one';

  @override
  String get videoEditorLayoutPresetOneOverThree => 'One over three';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft =>
      'Picture in picture, top left';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      'Picture in picture, top right';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      'Picture in picture, bottom left';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      'Picture in picture, bottom right';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide => 'Slanted side by side';

  @override
  String get videoEditorLayoutPresetSlantedStacked => 'Slanted stacked';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked => 'Three slanted rows';

  @override
  String get videoEditorLayoutPresetFourColumns => 'Four side by side';

  @override
  String get videoEditorLayoutPresetFourStacked => 'Four rows';

  @override
  String get videoEditorLayoutPresetThreeOverOne => 'Three over one';

  @override
  String get videoEditorLayoutPresetOneBesideThree => 'One beside three';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => 'Three beside one';

  @override
  String get videoEditorLayoutPresetCircleTopLeft => 'Round window, top left';

  @override
  String get videoEditorLayoutPresetCircleTopRight => 'Round window, top right';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft =>
      'Round window, bottom left';

  @override
  String get videoEditorLayoutPresetCircleBottomRight =>
      'Round window, bottom right';

  @override
  String get videoEditorLayoutPresetTwoCircles => 'Two round windows';

  @override
  String get videoEditorLayoutPresetThreeCircles => 'Three round windows';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'Cell $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'Cell $number, empty';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel => 'Replace clip in cell';

  @override
  String get videoEditorLayoutRemoveClipLabel => 'Remove clip from cell';

  @override
  String get videoEditorLayoutGapLabel => 'Gap';

  @override
  String get videoEditorLayoutBorderColorLabel => 'Border color';

  @override
  String get videoEditorLayoutApplying => 'Arranging your layout…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'Step $step of $count';
  }

  @override
  String get videoEditorLayoutFailed =>
      'Couldn\'t place the layout. Give it another go.';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      'Some clips didn\'t fit — every cell is full.';

  @override
  String userRowPosted(String time) {
    return 'Posted $time';
  }

  @override
  String get inboxActionLeaveGroup => 'Leave group';

  @override
  String get inboxGroupMemberNamesSeparator => ', ';

  @override
  String get inboxGroupMembers => 'Group members';

  @override
  String get inboxRenameGroup => 'Rename group';

  @override
  String get inboxGroupNameLabel => 'Group name';

  @override
  String get inboxRenameGroupSave => 'Save';

  @override
  String get inboxRenameGroupFailed => 'Couldn\'t rename the group. Try again.';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'You renamed the group to “$name”';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender renamed the group to “$name”';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'The group was renamed to “$name”';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => 'Leave group?';

  @override
  String get inboxLeaveGroupConfirmBody =>
      'It leaves your inbox, and new messages won\'t bring it back. Write in it again to rejoin. The others aren\'t told.';

  @override
  String get inboxLeaveGroupConfirmConfirm => 'Leave';

  @override
  String get inboxLeftGroup => 'Left group';

  @override
  String get listPrivateConversionTooLarge =>
      'This list is too large to make private. Remove some videos first. Your edits are kept here and haven\'t been saved.';

  @override
  String get listsDiscoveryLoadingLabel => 'Loading lists';

  @override
  String get listsDiscoveryEmpty =>
      'No lists turned up this time. Pull to refresh.';

  @override
  String get listSearchPeopleUnavailable =>
      'People lists are unavailable right now.';

  @override
  String get listSearchVideosUnavailable =>
      'Video lists are unavailable right now.';

  @override
  String get authAccountCleanupFailed =>
      'Couldn\'t clear the previous account\'s data. Try again.';

  @override
  String get peopleListsAddPeopleSearchHint => 'Search people';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return 'Remove $name from list';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      'Couldn\'t update the list. Please try again.';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return 'Add $name to list';
  }

  @override
  String get listMakePublicLabel => 'Make public';

  @override
  String get listMakePublicSubtitle => 'Let others see this list';

  @override
  String get listVideoNotAdded =>
      'Your list was created, but this video wasn\'t added.';

  @override
  String get listPrivateCollaboratorsWarning =>
      'Making this list private also removes its collaborators.';

  @override
  String get listVideoPendingSync =>
      'Your list and video are saved here. The video is waiting to sync.';

  @override
  String get listRetrySync => 'Sync now';

  @override
  String get listRelayBlocked =>
      'The relay rejected this change. Your edits are saved on this device.';

  @override
  String get listConflictNotice =>
      'This list changed elsewhere. Your local edits are still saved here.';

  @override
  String get listUseLatestVersion => 'Use latest synced list';

  @override
  String get listDiscardDraftConfirmation =>
      'This discards your local edits and replaces them with the latest synced list.';

  @override
  String get listDiscardLocalEdits => 'Discard local edits';

  @override
  String get listPermissionsUnconfirmed =>
      'Couldn\'t confirm this change. Try again.';

  @override
  String get listRecoveryPending => 'This list has changes waiting to sync.';

  @override
  String get listPermissionsRecoveryPending =>
      'Your change was accepted. Tap Sync now to finish saving it. Editing is paused until then.';

  @override
  String get listRecoveryReadOnly =>
      'Some saved changes to video lists need recovery. You can view video lists, but editing is paused.';

  @override
  String get listAddToLists => 'Add to lists';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'Your account deletion is processing, but we couldn’t finish signing you out. Try again.';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'Your Divine account was deleted, but you\'re still signed in on this device. Try again.';

  @override
  String get videoEditorLoopRepairSmoothed => 'Loop smoothed';

  @override
  String get videoEditorLoopRepairProgress => 'Aligning your loop…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'Loop smoothed. Removed $seconds s.';
  }

  @override
  String get notificationFromDivine => 'From Divine';

  @override
  String get announcementUnavailable =>
      'This announcement is no longer available.';

  @override
  String get challengeTitle => 'Challenges';

  @override
  String get challengeTestNotice =>
      'Test build. Some challenges and entries may be missing.';

  @override
  String get challengeOpenLink => 'Open a challenge link';

  @override
  String get challengeLinkLabel => 'Challenge naddr or Divine link';

  @override
  String get challengeUnavailable =>
      'This challenge is unavailable. Refresh to check its current rules.';

  @override
  String get challengeSignIn => 'Sign in to view and enter a challenge.';

  @override
  String get challengeRecord => 'Record a video';

  @override
  String get challengeChoose => 'Choose one of your videos';

  @override
  String get challengeReview => 'Review your entry';

  @override
  String get challengeWithdraw => 'Withdraw entry';

  @override
  String get challengeWithdrawReview => 'Review withdrawal';

  @override
  String get challengeWithdrawConfirm => 'Confirm withdrawal';

  @override
  String get challengeWithdrawExplanation =>
      'This withdraws this entry. Your video stays published.';

  @override
  String get challengeEmpty => 'No visible entries on the relays checked.';

  @override
  String get challengeNoVideos => 'No published videos found for your account.';

  @override
  String get challengeRules => 'Current rules';

  @override
  String get challengeOwner => 'Signing account';

  @override
  String get challengeVideoRevision => 'Video revision';

  @override
  String get challengeRulesRevision => 'Rules revision';

  @override
  String get challengeRetry => 'Retry delivery';

  @override
  String get challengePending => 'Delivery pending';

  @override
  String get challengeSubmitted => 'Submitted to a challenge relay';

  @override
  String get challengeIndexing => 'Indexing not yet confirmed';

  @override
  String get challengeIndexed => 'Indexing confirmed';

  @override
  String get challengeWithdrawn => 'Withdrawal submitted';

  @override
  String get challengeRecover => 'Review your published video';

  @override
  String get challengeEntries => 'Entries';

  @override
  String get challengeWinnerUnavailable => 'Selected entry unavailable';

  @override
  String get challengePlay => 'Play video';

  @override
  String get challengeOpen => 'Open for entries';

  @override
  String get challengeScheduled => 'Not open yet';

  @override
  String get challengeClosed => 'Entries closed';

  @override
  String get challengeCancelled => 'Challenge cancelled';

  @override
  String get challengeResult => 'Results published';

  @override
  String get challengeChanged =>
      'Rules changed — review the current rules again.';

  @override
  String get challengePaused => 'Delivery paused. Your signed entry is saved.';

  @override
  String get challengeBlocked =>
      'This action is unavailable under current account or content rules.';

  @override
  String get challengeOwnerChanged =>
      'The signing account changed. Return with the original account.';

  @override
  String get challengeFailed =>
      'Could not complete the action. Your published video is unchanged.';

  @override
  String get challengeTooLarge =>
      'This video or rules snapshot is too large for an entry.';

  @override
  String get challengeReviewRequired =>
      'Review the current rules and exact video before submitting.';

  @override
  String get challengeYourAccount => 'Your current account';

  @override
  String get challengePreviewUnavailable =>
      'This video cannot be previewed right now. Try again before submitting.';

  @override
  String get challengePublicConsent =>
      'Your entry will be public and linked to this video and these rules.';

  @override
  String get challengeDetails => 'Technical details';

  @override
  String challengeLocalDeadline(String deadline, String timeZone) {
    return 'Deadline: $deadline ($timeZone)';
  }

  @override
  String get challengeEnter => 'Enter challenge';

  @override
  String get challengeEnterVideo => 'Enter this video';

  @override
  String get challengeOrganizer => 'Organizer';

  @override
  String get challengeAllRules => 'Show all rules';

  @override
  String get challengeWinners => 'Winners';

  @override
  String get challengeAwaitingResults => 'Awaiting results';

  @override
  String challengeOrganizerTimezone(String timeZone) {
    return 'Organizer timezone: $timeZone';
  }

  @override
  String challengeOrganizerTime(String deadline, String timeZone) {
    return 'Organizer time: $deadline ($timeZone)';
  }

  @override
  String get creatorHighlightLabel => 'Your daily highlight';

  @override
  String creatorHighlightCreatedToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You made $count videos today.',
      one: 'You made something today.',
    );
    return '$_temp0';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count creative days this week. Keep going.',
      one: 'One creative day this week. Keep going.',
    );
    return '$_temp0';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString views on this week’s videos so far.',
      one: '$countString view on this week’s videos so far.',
    );
    return '$_temp0';
  }

  @override
  String get creatorHighlightTopVideo => 'Most-watched of this week’s videos';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString views and counting.',
      one: '$countString view and counting.',
    );
    return '$_temp0';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString likes on this week’s videos so far.',
      one: '$countString like on this week’s videos so far.',
    );
    return '$_temp0';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString comments on this week’s videos so far.',
      one: '$countString comment on this week’s videos so far.',
    );
    return '$_temp0';
  }

  @override
  String get creatorHighlightAnalytics => 'See your stats';

  @override
  String get creatorHighlightInvite => 'Bring your friends';

  @override
  String get inviteFriendsTitle => 'Bring your friends';

  @override
  String get inviteFriendsMessageLabel => 'Your message';

  @override
  String get inviteFriendsDefaultMessage =>
      'Remember Vine? It\'s back, and they banned AI!';

  @override
  String inviteFriendsLinkNote(String url) {
    return 'Your link is added at the end: $url';
  }

  @override
  String get inviteFriendsShare => 'Share';

  @override
  String get inviteFriendsShareFailed => 'Couldn\'t open sharing. Try again.';

  @override
  String get messagesPublicRoomsDisclosure =>
      'These rooms are public. Anyone with access can read your messages, and rooms linked to Discord show them there with your name and profile picture.';

  @override
  String get messagesRoomRetiredDraft =>
      'This older message wasn’t confirmed. Restore it as a draft to send again.';

  @override
  String get messagesRoomRestoreDraft => 'Restore draft';

  @override
  String get messagesRoomDiscardDraft => 'Discard draft';

  @override
  String dmVideoOutcomeInChat(String chat, String outcome) {
    return '$chat: $outcome';
  }

  @override
  String get collabRoomInviteDmBody =>
      'Let\'s make a video together! Open Divine to join my room and film your part.';

  @override
  String get collabRoomJoinDmBody => 'I\'m in! Can\'t wait to film my part.';

  @override
  String get collabRoomDeclineDmBody => 'Can\'t make this one. Have fun!';

  @override
  String get collabRoomLeaveDmBody => 'I left our video room.';

  @override
  String get collabRoomStartedDmBody =>
      'We\'re filming! Open Divine and film your part.';

  @override
  String get collabRoomPostedDmBody =>
      'Our video is live! Thanks for being part of it.';

  @override
  String get collabRoomCancelledDmBody => 'I called off our video room.';

  @override
  String get collabRoomUpdatedDmBody =>
      'Our video room changed. Open Divine to see what\'s new.';

  @override
  String get collabRoomCameraMode => 'Together';

  @override
  String get collabRoomTitle => 'Make it together';

  @override
  String get collabRoomMissing => 'This room isn\'t here anymore.';

  @override
  String get collabRoomYou => 'You';

  @override
  String get collabRoomHost => 'Host';

  @override
  String get collabRoomStatusInvited => 'Invited';

  @override
  String get collabRoomStatusJoined => 'In';

  @override
  String get collabRoomStatusPartIn => 'Part\'s in';

  @override
  String get collabRoomStatusDeclined => 'Can\'t make it';

  @override
  String get collabRoomStatusLeft => 'Left';

  @override
  String get collabRoomStatusRemoved => 'Not in this one';

  @override
  String get collabRoomPickLayout => 'Pick a layout';

  @override
  String get collabRoomStartButton => 'Start filming';

  @override
  String get collabRoomStartHint =>
      'Start once someone joins. Anyone who hasn\'t joined by then sits this one out.';

  @override
  String get collabRoomWaitingForHost =>
      'Waiting for the host to start filming.';

  @override
  String get collabRoomJoinButton => 'Join';

  @override
  String get collabRoomLeaveButton => 'Leave room';

  @override
  String get collabRoomFilmPartButton => 'Film my part';

  @override
  String get collabRoomRefilmPartButton => 'Film it again';

  @override
  String get collabRoomFilmHint =>
      'Everyone films their own part. It\'s cut to the shape of your cell.';

  @override
  String get collabRoomComposeButton => 'Put it together';

  @override
  String get collabRoomComposeWaiting => 'Waiting for everyone\'s part.';

  @override
  String get collabRoomSoundHint => 'Tap a part to use its sound.';

  @override
  String get collabRoomSoundSemanticLabel => 'Use this part\'s sound';

  @override
  String get collabRoomRemoveMember => 'Remove';

  @override
  String get collabRoomCancelButton => 'Call it off';

  @override
  String get collabRoomCancelConfirmTitle => 'Call off this video?';

  @override
  String get collabRoomCancelConfirmBody => 'The room closes for everyone.';

  @override
  String get collabRoomPickNewLayout =>
      'Someone\'s out. Pick a layout for who\'s still here.';

  @override
  String get collabRoomPickLayoutForAll =>
      'Someone joined. Pick a layout that fits everyone.';

  @override
  String get collabRoomComposing => 'Putting it together…';

  @override
  String get collabRoomComposeFailed =>
      'Couldn\'t put the video together. Try again.';

  @override
  String get collabRoomPosted => 'This video is live. Nice work, everyone!';

  @override
  String get collabRoomCancelled => 'This room was called off.';

  @override
  String get collabRoomActionFailed =>
      'That didn\'t go through. Check your connection and try again.';

  @override
  String get collabRoomRemovedYou => 'You\'re not in this one.';

  @override
  String get collabRoomDeclinedYou => 'You turned this one down.';

  @override
  String get collabRoomPartSent =>
      'Your part\'s in. The host puts it all together.';

  @override
  String get collabRoomPartTitle => 'Your part';

  @override
  String get collabRoomPartRendering => 'Getting your part ready…';

  @override
  String get collabRoomPartRenderFailed => 'Couldn\'t get your part ready.';

  @override
  String get collabRoomPartSendButton => 'Send my part';

  @override
  String collabRoomPartUploading(String progress) {
    return 'Uploading your part… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'Uploaded. Ready to send.';

  @override
  String get collabRoomInviteAgain => 'Invite again';

  @override
  String get collabRoomLeaveConfirmTitle => 'Leave this room?';

  @override
  String get collabRoomLeaveConfirmBody =>
      'Only the host can invite you back in.';

  @override
  String get collabRoomPartSendFailed => 'Couldn\'t send your part. Try again.';

  @override
  String get collabRoomLobbyTitle => 'Make a video together';

  @override
  String get collabRoomLobbyBody =>
      'Invite up to 3 friends. Everyone films their own part, and it all comes together in one split-screen video.';

  @override
  String get collabRoomLobbyBodyShort =>
      'Up to 3 friends. One split-screen video.';

  @override
  String get collabRoomLobbyInvite => 'Invite friends';

  @override
  String get collabRoomInvitePickerTitle => 'Who\'s in?';

  @override
  String get collabRoomTileHosting => 'Your room';

  @override
  String get collabRoomTileGuest => 'A friend\'s room';

  @override
  String collabRoomTileOwner(String name) {
    return '$name\'s room';
  }

  @override
  String get collabRoomTileInvited => 'You\'re invited';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'Filming parts · $done of $total';
  }

  @override
  String get collabRoomPhaseLobby => 'Waiting for people to join';

  @override
  String get collabRoomPhaseReady => 'Ready to start filming';

  @override
  String get collabRoomPhaseWaitingForHost =>
      'Waiting for the host to start filming';

  @override
  String get collabRoomCreateFailed => 'Couldn\'t send the invites. Try again.';

  @override
  String get collabRoomInviteCardTitle => 'Let\'s make a video together';

  @override
  String get collabRoomInviteCardBody =>
      'Join the room, and everyone films their own part.';

  @override
  String get collabRoomOpenButton => 'Open room';

  @override
  String get collabRoomCallMute => 'Mute';

  @override
  String get collabRoomCallUnmute => 'Unmute';

  @override
  String get collabRoomCallCameraOn => 'Turn camera on';

  @override
  String get collabRoomCallCameraOff => 'Turn camera off';

  @override
  String get collabRoomCallConnecting => 'Connecting your call…';

  @override
  String get collabRoomCallFailed =>
      'Couldn\'t start the call. Check that Divine may use your microphone.';

  @override
  String get collabRoomCallUnreachable =>
      'Couldn\'t reach the others. Check your connection and try again.';

  @override
  String get collabRoomCallJoin => 'Join the call';

  @override
  String get collabRoomCallCameraFailed => 'Couldn\'t turn your camera on.';

  @override
  String get collabRoomCallMuted => 'Muted';

  @override
  String get collabRoomSwapSeatHint =>
      'Tap two places in the layout to swap who\'s where.';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'Swap this place';

  @override
  String get collabRoomArrangementSideBySide => 'Side by side';

  @override
  String get collabRoomArrangementSeries => 'One after another';

  @override
  String get collabRoomPartLengthLabel => 'Each part';

  @override
  String get collabRoomSwapOrderHint => 'Tap two parts to swap who goes when.';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'Everyone films their own part, up to ${seconds}s. They play one after another.';
  }

  @override
  String get collabRoomSeriesReadyHint => 'All parts are in. Put it together!';

  @override
  String get badgeDiscoveryTitle => 'Badges bring people together';

  @override
  String get badgeDiscoveryBody =>
      'Anyone can create and award badges. You choose which ones appear on your profile. Explore a badge to meet its community and follow its people.';

  @override
  String get badgeDiscoveryMyBadges => 'My badges';

  @override
  String get badgeDiscoveryEmpty =>
      'No communities found yet. Pull down to try again.';

  @override
  String get badgeCommunityFollowHint =>
      'Adds community videos to your Following feed. Follow people individually.';

  @override
  String get badgeOfficialLabel => 'Official';

  @override
  String badgeDiscoveryCardLabel(String badgeName, String issuerName) {
    return '$badgeName, $issuerName';
  }

  @override
  String badgeDiscoveryOfficialCardLabel(
    String badgeName,
    String issuerName,
    String officialLabel,
  ) {
    return '$badgeName, $issuerName, $officialLabel';
  }

  @override
  String badgeDiscoveryWebsiteLabel(String website) {
    return 'Learn more at $website';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return 'Videos from $badgeName';
  }

  @override
  String get menuBarEdit => 'Edit';

  @override
  String get menuBarUndo => 'Undo';

  @override
  String get menuBarRedo => 'Redo';

  @override
  String get menuBarCut => 'Cut';

  @override
  String get menuBarCopy => 'Copy';

  @override
  String get menuBarPaste => 'Paste';

  @override
  String get menuBarSelectAll => 'Select All';

  @override
  String get menuBarView => 'View';

  @override
  String get menuBarVideo => 'Video';

  @override
  String get menuBarPreviousVideo => 'Previous Video';

  @override
  String get menuBarNextVideo => 'Next Video';

  @override
  String get menuBarPlayPause => 'Play/Pause';

  @override
  String get menuBarMute => 'Mute';

  @override
  String get menuBarUnmute => 'Unmute';

  @override
  String get menuBarWindow => 'Window';

  @override
  String get menuBarHelp => 'Help';

  @override
  String get emailConfirmationTitle => 'Confirm your email';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return 'We sent a link to $email. Tap it to unlock DMs and make sure you can always get back into your account.';
  }

  @override
  String get emailConfirmationResendButton => 'Resend email';

  @override
  String emailConfirmationNotice(String email) {
    return 'You\'re in! Check $email to confirm your account.';
  }

  @override
  String get emailConfirmationResendSent =>
      'Confirmation requested. Check your inbox.';

  @override
  String get emailConfirmationResendFailed =>
      'Couldn\'t send that one. Try again in a bit.';

  @override
  String get emailConfirmationMessagesTitle =>
      'Confirm your email to start messaging';

  @override
  String emailConfirmationMessagesBody(String email) {
    return 'Tap the link we sent to $email. Then DMs are all yours.';
  }

  @override
  String get emailConfirmationCheckInbox =>
      'Check your inbox for the confirmation link.';

  @override
  String get emailConfirmationDone => 'Email confirmed. DMs are unlocked.';

  @override
  String get emailConfirmationLinkConfirmed => 'Email confirmed.';

  @override
  String get emailConfirmationAddEmailTitle => 'Add an email';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      'Your account has no email right now. Add one so you can always get back in.';

  @override
  String get emailConfirmationAddEmailButton => 'Add email';

  @override
  String get emailConfirmationSendBlocked =>
      'Confirm your email to send messages.';

  @override
  String get emailConfirmationCapReached =>
      'That\'s the hourly limit for new accounts. Confirm your email to lift it.';

  @override
  String get findPeopleTitle => 'Find people';

  @override
  String get findPeopleDescription =>
      'Follow active creators and restored Vine archives.';

  @override
  String get findPeopleSuggested => 'Suggested for you';

  @override
  String get findPeopleArchive => 'Restored Vine archive';

  @override
  String get findPeopleEmpty =>
      'No more suggestions right now. Try searching for someone.';

  @override
  String get findPeopleDismiss => 'Dismiss suggestion';

  @override
  String get findPeopleLoadMore => 'Load more';

  @override
  String get findPeopleContinueWatching => 'Keep watching';

  @override
  String get settingsSearchHint => 'Search settings';

  @override
  String get settingsSearchNoResults => 'No settings found. Try another word.';

  @override
  String get settingsSearchTextSizeKeywords =>
      'font size zoom bigger smaller larger letters accessibility readability';

  @override
  String get settingsSearchAppearanceKeywords =>
      'theme dark mode light mode colors';

  @override
  String get libraryBackupTitle => 'Library backup';

  @override
  String get settingsStorageBackupDescription =>
      'Move your clips and drafts to another device. Their content credentials go with them.';

  @override
  String get settingsStorageBackupButton => 'Back up or restore';

  @override
  String get libraryBackupIntro =>
      'Save your clips and drafts to one file, then restore it on another device. Content credentials stay with your clips.';

  @override
  String get libraryBackupEncryptionNote =>
      'The file is encrypted. Only your account can open it.';

  @override
  String get libraryBackupBackUpButton => 'Back up library';

  @override
  String get libraryBackupRestoreButton => 'Restore from backup';

  @override
  String get libraryBackupPreparing => 'Getting your library ready…';

  @override
  String get libraryBackupWriting => 'Saving backup…';

  @override
  String get libraryBackupReading => 'Opening backup…';

  @override
  String get libraryBackupRestoring => 'Restoring library…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done of $total';
  }

  @override
  String get libraryBackupKeepOpen => 'Keep Divine open until it\'s done.';

  @override
  String get libraryBackupSavedTitle => 'Backup saved';

  @override
  String get libraryBackupRestoredTitle => 'Library restored';

  @override
  String get libraryBackupSizeLabel => 'Size';

  @override
  String get libraryBackupLeftOutTitle => 'Some clips stay out';

  @override
  String get libraryBackupLeftOutIntro =>
      'A backup only holds clips with content credentials, and drafts whose clips all have them, so everything it brings back is still proven to be shot with Divine. These can\'t go in:';

  @override
  String get libraryBackupLeftOutLabel => 'Clips left out';

  @override
  String get libraryBackupBackUpRestButton => 'Back up the rest';

  @override
  String get libraryBackupNothingLeft => 'Nothing can go into a backup yet.';

  @override
  String get libraryBackupLeftOutMissingFootage =>
      'Its video file is no longer on this device.';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      'Its content credentials couldn\'t be added just now, maybe because you\'re offline. Back up again later to include it.';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'This version of Divine can\'t add content credentials.';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'Stop-motion clips are made from photos, which can\'t carry content credentials.';

  @override
  String get libraryBackupLeftOutNoProof =>
      'It has no content credentials, and Divine can\'t add them afterwards.';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'Its content credentials don\'t confirm it was shot with Divine.';

  @override
  String get libraryBackupLeftOutDraftsLabel => 'Drafts left out';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'One of its clips is no longer on this device.';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'Content credentials couldn\'t be added to one of its clips just now, maybe because you\'re offline. Back up again later to include it.';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'One of its clips has no content credentials, and Divine can\'t add them afterwards.';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'The content credentials of one of its clips don\'t confirm it was shot with Divine.';

  @override
  String get libraryBackupAlreadyHereLabel => 'Already on this device';

  @override
  String get libraryBackupUnreadableLabel => 'Skipped, couldn\'t be read';

  @override
  String get libraryBackupUnprovenLabel =>
      'Skipped, no valid content credentials';

  @override
  String get libraryBackupDoneButton => 'Done';

  @override
  String get libraryBackupUnavailable =>
      'Your account isn\'t ready yet. Try again in a moment.';

  @override
  String get libraryBackupNothingToBackUp => 'There\'s nothing to back up yet.';

  @override
  String get libraryBackupSignerFailed =>
      'Couldn\'t reach your account\'s key. Check your connection and try again.';

  @override
  String get libraryBackupCheckUnavailable =>
      'Couldn\'t check the content credentials. Connect to the internet and try again.';

  @override
  String get libraryBackupWrongAccount =>
      'This backup belongs to another account. Sign in with that account to restore it.';

  @override
  String get libraryBackupNotABackup => 'This file isn\'t a Divine backup.';

  @override
  String get libraryBackupNewerVersion =>
      'This backup is from a newer version of Divine. Update the app and try again.';

  @override
  String get libraryBackupDamaged =>
      'This backup is damaged. Nothing was restored.';

  @override
  String get libraryBackupStorageFailed =>
      'Couldn\'t read or write the file. Check there\'s enough space and try again.';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'NSFW content settings are managed on divine.video.';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'This video is age-restricted. Manage adult content settings on divine.video.';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' Divine has no tolerance for objectionable content or abusive users.';

  @override
  String get cameraTipsOpenLabel => '6-second tips';

  @override
  String get cameraTipsSheetTitle => '6-Second Tips';

  @override
  String get cameraTipsAttribution => 'Tutorials by @howtodivine';

  @override
  String get cameraTipsRecommendedSection => 'For this tool';

  @override
  String get cameraTipsMoreSection => 'More 6-second tips';

  @override
  String get cameraTipsAllSection => 'Watch 6-second tutorials';

  @override
  String get cameraTipsLoadErrorTitle => 'Couldn\'t load video tutorials';

  @override
  String get cameraTipsLoadErrorRetry => 'Try again';

  @override
  String get cameraTipsEmptyMessage =>
      'Check back soon for new 6-second tutorials from @howtodivine.';

  @override
  String get cameraTipsPlayVideoLabel => 'Play tutorial';

  @override
  String get cameraTipsPauseVideoLabel => 'Pause tutorial';

  @override
  String get cameraTipsClosePlayerLabel => 'Close tutorial player';

  @override
  String get cameraTipsFullscreenLabel => 'Watch tutorial full screen';

  @override
  String get cameraTipsExitFullscreenLabel => 'Exit full screen';

  @override
  String get cameraTipsLoadingLabel => 'Loading tutorials';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return 'Music: $work by $author';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'Creator';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$author on $source';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'License';

  @override
  String get cameraTipsCreditEdited => 'Edited for this tutorial';

  @override
  String get cameraTipsVideoUnavailable => 'Preview unavailable right now';

  @override
  String get cameraTipsQuickTipCapture =>
      'Tap or hold the shutter to shoot clips up to 6 seconds, then refine in the editor.';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'Tap the shutter to snap one frame at a time and build a looping animation.';

  @override
  String get cameraTipsQuickTipTogether =>
      'Invite friends to film a split-screen 6-second loop together.';

  @override
  String get cameraTipsQuickTipClassic =>
      'Tap and hold anywhere on the square preview to capture instant 6-second loops.';

  @override
  String get cameraTipsQuickTipUpload =>
      'Every Divine video is captured in-app to keep the feed human-made.';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'Trim clips, add sounds, draw, or layer stickers — your draft stays safe while you explore.';

  @override
  String get cameraTipsQuickTipEditorText =>
      'Style text overlays and drag them anywhere on your frame.';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      'Sketch directly over your video, highlight moments, or cover areas you want hidden.';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'Add mentions, prompts, or reply stickers so others can jump into your loop.';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      'Layer music, custom sounds, or voice-over and time them to your clips.';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'Arrange clips into split-screen layouts or detach clips as floating overlays.';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'Stack visual effects, filters, or color tweaks to give your loop its own look.';

  @override
  String get videoRecorderShutterHintCapture => 'Tap or hold to film';

  @override
  String get videoRecorderShutterHintStopMotion => 'Tap to capture a frame';

  @override
  String get videoRecorderShutterHintClassic => 'Tap & hold anywhere to film';

  @override
  String get walletTitle => 'Wallet';

  @override
  String get walletSettingsSubtitle => 'Cashu ecash and Zaps';

  @override
  String walletBalanceSats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats',
      one: '$count sat',
    );
    return '$_temp0';
  }

  @override
  String get walletDisabledMessage => 'Wallet is unavailable for this account.';

  @override
  String get walletApprovalNeededTitle => 'Approve wallet setup';

  @override
  String get walletApprovalNeededBody =>
      'Your signer needs permission to set up your Cashu wallet.';

  @override
  String get walletApprovalNeededAction => 'Try again';

  @override
  String get walletPendingRecoveryNotice =>
      'Checking a previous payment in the background. Refresh if your balance looks incomplete.';

  @override
  String get walletRefreshTooltip => 'Refresh wallet';

  @override
  String get walletDepositAction => 'Deposit';

  @override
  String get walletWithdrawAction => 'Withdraw';

  @override
  String get walletReceiveTokenAction => 'Receive token';

  @override
  String get walletSendTokenAction => 'Send token';

  @override
  String get walletDepositTitle => 'Deposit via Lightning';

  @override
  String get walletAmountSatsLabel => 'Amount (sats)';

  @override
  String get walletCreateInvoiceAction => 'Create invoice';

  @override
  String get walletInvoiceReadyTitle => 'Lightning invoice';

  @override
  String get walletCopyInvoiceAction => 'Copy invoice';

  @override
  String get walletInvoiceCopied => 'Invoice copied to clipboard';

  @override
  String get walletCheckPaymentAction => 'Check payment';

  @override
  String get walletDismissAction => 'Dismiss';

  @override
  String get walletWithdrawTitle => 'Pay Lightning invoice';

  @override
  String get walletInvoiceInputLabel => 'BOLT11 invoice';

  @override
  String get walletPayInvoiceAction => 'Pay invoice';

  @override
  String get walletReceiveTokenTitle => 'Redeem Cashu token';

  @override
  String get walletTokenInputLabel => 'Cashu token (cashuB...)';

  @override
  String get walletRedeemAction => 'Redeem';

  @override
  String get walletSendTokenTitle => 'Create Cashu token';

  @override
  String get walletExportTokenAction => 'Create token';

  @override
  String get walletExportedTokenTitle => 'Cashu token ready';

  @override
  String get walletCopyTokenAction => 'Copy token';

  @override
  String get walletTokenCopied => 'Token copied to clipboard';

  @override
  String get walletLightningAddressCopied => 'Lightning address copied';

  @override
  String get walletMintsSectionTitle => 'Mints';

  @override
  String get walletNoMintsConfigured => 'No mints configured yet.';

  @override
  String get walletAddMintAction => 'Add mint';

  @override
  String get walletAddMintTitle => 'Add Cashu mint';

  @override
  String get walletMintUrlLabel => 'Mint URL';

  @override
  String get walletHistorySectionTitle => 'Recent activity';

  @override
  String get walletHistoryEmpty => 'No wallet activity yet.';

  @override
  String get walletHistoryReceived => 'Received';

  @override
  String get walletHistorySent => 'Sent';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count sats to your wallet',
      one: 'Added $count sat to your wallet',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'Invoice not paid yet. Pay the invoice and check again.';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Redeemed $count sats',
      one: 'Redeemed $count sat',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Created a $count sats token',
      one: 'Created a $count sat token',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Paid $count sats',
      one: 'Paid $count sat',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending =>
      'Payment is pending confirmation.';

  @override
  String get walletFeedbackWithdrawUncertain =>
      'Payment status is uncertain — funds may still be in flight. Refresh your wallet before retrying.';

  @override
  String get walletFeedbackMintAdded => 'Mint added';

  @override
  String get walletPaymentInsufficientBalance =>
      'Not enough sats to cover the amount and fees.';

  @override
  String get zapRecipientWalletUnavailable =>
      'This recipient can’t receive Zaps.';

  @override
  String get walletGenericError => 'Wallet operation failed';

  @override
  String get walletNotReadyError =>
      'Wallet is not ready yet. Open Wallet in Settings to finish setup.';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return 'Zap $recipient';
  }

  @override
  String get zapSheetTitleFallback => 'Send a Zap';

  @override
  String get zapCustomAmountLabel => 'Custom amount (sats)';

  @override
  String get zapCommentLabel => 'Note (may be public)';

  @override
  String zapSendButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zap $count sats',
      one: 'Zap $count sat',
    );
    return '$_temp0';
  }

  @override
  String get zapInsufficientBalance =>
      'Not enough balance. Deposit sats via Lightning to continue.';

  @override
  String get zapAddSatsAction => 'Add sats via Lightning';

  @override
  String get zapSendingLabel => 'Sending Zap...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zapped $count sats',
      one: 'Zapped $count sat',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap pending confirmation';

  @override
  String get zapUncertainTitle => 'Zap status uncertain';

  @override
  String get zapUncertainBody =>
      'This payment may still be in flight. Do not retry blindly — refresh your wallet to verify before sending again.';

  @override
  String get zapFailedTitle => 'Zap failed';

  @override
  String get zapDoneAction => 'Done';

  @override
  String get zapRetryAction => 'Try again';

  @override
  String get zapCancelAction => 'Cancel';

  @override
  String get walletPaymentSendingDisabled =>
      'Sending Zaps is disabled for this account.';

  @override
  String get walletPaymentInvalidInput =>
      'Please check the invoice or token and try again.';

  @override
  String get walletDeleteAccountBlockedTitle => 'Move your wallet funds first';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'Your wallet still holds ecash sats. Withdraw or export your balance before deleting this account — deleted signing keys cannot be recovered.';

  @override
  String get walletDeleteAccountBlockedPending =>
      'A wallet payment is still settling in the background. Open your wallet and refresh until it finishes before deleting this account.';

  @override
  String get walletDeleteAccountBlockedExport =>
      'You have an exported Cashu token that has not been claimed yet. Check its status or take it back before deleting this account.';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'A local wallet file exists on this device, but its encryption key could not be read. Check your wallet before deleting this account.';

  @override
  String get walletOpenWalletAction => 'Open Wallet';

  @override
  String get walletCustodyDisclosure =>
      'Ecash balances are held by your Cashu mint, not by Divine. Divine cannot recover funds if a mint shuts down or stops honoring tokens.';

  @override
  String get walletWithdrawOnlyNotice =>
      'Sending Zaps and new deposits are disabled for this account. You can still withdraw or export your remaining balance.';

  @override
  String get walletTakeBackTokenAction => 'Take back';

  @override
  String get walletReviewPaymentAction => 'Review payment';

  @override
  String get walletReviewTokenAction => 'Review token';

  @override
  String get walletPreviewAmountLabel => 'Amount';

  @override
  String get walletWithdrawFeeReserveLabel => 'Max fee reserve';

  @override
  String get walletPreviewMintLabel => 'Mint';

  @override
  String get walletEditInputAction => 'Edit';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'This token is from an unfamiliar mint ($mintHost). Only redeem tokens from mints you trust.';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'You have an active Lightning deposit invoice that has not expired yet. Open your wallet and check payment before deleting this account.';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Your wallet still holds $count sats. Withdraw or export your balance before deleting this account — deleted signing keys cannot be recovered.',
      one:
          'Your wallet still holds $count sat. Withdraw or export your balance before deleting this account — deleted signing keys cannot be recovered.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'Delete anyway';

  @override
  String get walletDeleteAccountForfeitTitle =>
      'Permanently lose wallet funds?';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'Deleting this account permanently deletes its signing keys. Any remaining ecash balance or pending payment will be lost forever and cannot be recovered by Divine.';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Deleting this account permanently deletes its signing keys. Your remaining $count sats will be lost forever and cannot be recovered by Divine.',
      one:
          'Deleting this account permanently deletes its signing keys. Your remaining $count sat will be lost forever and cannot be recovered by Divine.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction => 'Delete and lose funds';

  @override
  String get yearInReviewTitle => '2026 in Loops';

  @override
  String get yearInReviewUnavailable => 'Your recap is unavailable.';

  @override
  String yearInReviewThrough(String date) {
    return 'Through $date';
  }

  @override
  String get yearInReviewIncludeStats => 'Show my stats';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'My $countString most-liked videos',
      one: 'My most-liked video',
    );
    return '$_temp0';
  }

  @override
  String get yearInReviewTagline => 'See you in the next loop.';

  @override
  String get yearInReviewPreview => 'Make my recap';

  @override
  String get yearInReviewSharePost => 'Share post';

  @override
  String get yearInReviewPublicPost => 'Anyone can watch and share this post.';

  @override
  String get yearInReviewPost => 'Post on Divine';

  @override
  String get yearInReviewCommunity => 'Divine’s year in loops';

  @override
  String get yearInReviewPosts => 'Videos I posted';

  @override
  String yearInReviewApproximateValue(String count) {
    return '≈$count';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return 'People who watched since $date';
  }

  @override
  String get yearInReviewClipsUnavailable =>
      'Some videos were unavailable and left out of this recap.';

  @override
  String get watchHistoryTitle => 'Watch history';

  @override
  String get watchHistorySettingsSubtitle =>
      'Videos you watched on this device';

  @override
  String get watchHistoryEmptyTitle => 'Nothing watched yet';

  @override
  String get watchHistoryEmptyMessage =>
      'Videos you watch show up here, so you can find them again.';

  @override
  String get watchHistoryClearLabel => 'Clear watch history';

  @override
  String get watchHistoryClearConfirmTitle => 'Clear your watch history?';

  @override
  String get watchHistoryClearConfirmMessage =>
      'This deletes it from this device and can\'t be undone. Videos you already watched may show up in your feeds again.';

  @override
  String get watchHistoryClearConfirmButton => 'Clear';

  @override
  String get watchHistoryClearFailed =>
      'Couldn\'t clear your watch history. Try again.';

  @override
  String get desktopRailActivity => 'Activity';

  @override
  String get desktopRailLibrary => 'Library';

  @override
  String get desktopRailCreate => 'Create';

  @override
  String get desktopToggleAutoAdvance => 'Auto advance';

  @override
  String get desktopToggleReactions => 'Reactions';

  @override
  String get desktopAboutMadeWith => 'Made with';

  @override
  String get desktopProvenanceVerified => 'Verified';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'Recorded in the Divine camera and signed on the device.';

  @override
  String get desktopProvenanceHowWeVerify => 'How we verify';

  @override
  String get desktopMenuComment => 'Comment';

  @override
  String get desktopCopyLink => 'Copy link';

  @override
  String get desktopShareTitle => 'Share loop';

  @override
  String get desktopShareSendTo => 'Send to';

  @override
  String get desktopShareSaveToLibrary => 'Save to Library';

  @override
  String get desktopShareEscToClose => 'Esc to close';

  @override
  String get desktopCreatorLatestLoops => 'Latest loops';

  @override
  String get desktopCreatorOpenProfile => 'Open profile';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return 'Followed by $name';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return 'Followed by $first and $second';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return 'Followed by $first, $second and $count more';
  }

  @override
  String get profileConfirmedBadgeTitle => 'Confirmed profile';

  @override
  String get profileConfirmedBadgeSemanticHint =>
      'See how this profile is confirmed';

  @override
  String get profileConfirmedSheetSubtitle =>
      'This profile confirmed control of the accounts below.';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'Divine Confirmation confirms control of linked accounts, not legal identity.';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return 'Open $platform profile for $identity';
  }

  @override
  String get profileLinkedAccountsHeading => 'Linked accounts';
}
