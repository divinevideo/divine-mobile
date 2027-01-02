// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Filipino Pilipino (`fil`).
class AppLocalizationsFil extends AppLocalizations {
  AppLocalizationsFil([String locale = 'fil']) : super(locale);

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
  String get homeNewCreator => 'Bagong creator';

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
    return 'Lumipat sa $account para buksan ang mensaheng ito?';
  }

  @override
  String get notificationSettingsDirectMessages => 'Mga direktang mensahe';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      'Magpakita ng abiso nang walang pangalan ng nagpadala o teksto ng mensahe.';

  @override
  String get dmNotificationMessageUnavailable =>
      'Hindi available ang mensaheng ito.';

  @override
  String get devOptionsClipRecovery => 'Pagbawi ng clip';

  @override
  String get devOptionsClipRecoveryDescription =>
      'Naghahanap ng mga recording na nakaimbak sa ibang account at mga video file na wala nang tumutukoy na entry.';

  @override
  String get devOptionsClipRecoveryScan => 'I-scan';

  @override
  String get devOptionsClipRecoveryFailure => 'Nabigo ang pagbawi ng clip';

  @override
  String devOptionsClipRecoveryVisible(int clips, int drafts) {
    return 'Nakikita ngayon: $clips clip, $drafts draft';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts => 'Nakatago sa ibang account';

  @override
  String devOptionsClipRecoveryCounts(int clips, int drafts) {
    return '$clips clip, $drafts draft';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'Ilipat sa account na ito';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return 'Mga file na walang tumutukoy: $count ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => 'Ibalik sa library';

  @override
  String get devOptionsClipRecoveryEmpty => 'Walang mababawi';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    return 'Nabawi ang $count clip';
  }

  @override
  String get devOptionsClipRecoveryCopied => 'Nakopya ang recovery report';

  @override
  String get devOptionsStorageFootprint => 'Paggamit ng storage';

  @override
  String get devOptionsStorageFootprintDescription =>
      'Bawat folder na sinusulatan ng app. Bahagi lang nito ang nababawi kapag nag-clear ng cache.';

  @override
  String get devOptionsStorageFootprintMeasure => 'Sukatin';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return 'Kabuuan: $size';
  }

  @override
  String get devOptionsStorageFootprintCopied => 'Nakopya ang storage report';

  @override
  String get devOptionsStorageFootprintFailure => 'Hindi masukat ang storage';

  @override
  String get feedTuningMoreLabel => 'Mas marami pa nito';

  @override
  String get feedTuningLessLabel => 'Bawasan ang ganito';

  @override
  String get feedTuningUndo => 'I-undo';

  @override
  String get dmMessageBubbleVideoReplyHint => 'Buksan ang tinukoy na video';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => 'Mga Setting';

  @override
  String get settingsSecureAccount => 'I-secure ang iyong account';

  @override
  String get settingsSessionExpired => 'Nag-expire na ang session';

  @override
  String get settingsSessionExpiredSubtitle =>
      'Mag-sign in ulit para mabalik ang buong access';

  @override
  String get settingsAccountRestoreFailed => 'Hindi ma-restore ang account';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'Hindi namin ma-unlock ang account na iyon sa device na ito. Ang mag-sign in ulit doon ay mangangahulugang mag-sign out sa account na ginagamit mo ngayon.';

  @override
  String get settingsCreatorAnalytics => 'Creator Analytics';

  @override
  String get settingsSupportCenter => 'Support Center';

  @override
  String get settingsNotifications => 'Mga Notification';

  @override
  String get settingsBlueskyPublishing => 'Bluesky Publishing';

  @override
  String get settingsBlueskyPublishingSubtitle =>
      'Pamahalaan ang crossposting sa Bluesky';

  @override
  String get settingsNostrSettings => 'Mga Nostr Setting';

  @override
  String get settingsIntegratedApps => 'Mga Integrated App';

  @override
  String get settingsIntegratedAppsSubtitle =>
      'Mga inaprubahang third-party app na tumatakbo sa loob ng Divine';

  @override
  String get settingsExperimentalFeatures => 'Mga Experimental Feature';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      'Mga tweak na maaaring magka-glitch—subukan kung curious ka.';

  @override
  String get settingsLegal => 'Legal';

  @override
  String get settingsIntegrationPermissions => 'Mga Integration Permission';

  @override
  String get settingsIntegrationPermissionsSubtitle =>
      'Tingnan at bawiin ang mga naka-save na integration approval';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsVersionEmpty => 'Version';

  @override
  String get settingsDeveloperModeAlreadyEnabled =>
      'Naka-enable na ang developer mode';

  @override
  String get settingsDeveloperModeEnabled => 'Na-enable ang developer mode!';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    return '$count pang tap para ma-enable ang developer mode';
  }

  @override
  String get settingsShareDivine => 'I-share ang Divine sa mga kaibigan mo';

  @override
  String get settingsSwitchAccount => 'Magpalit ng account';

  @override
  String get settingsAddAnotherAccount => 'Magdagdag ng isa pang account';

  @override
  String get settingsAccountSwitchFailed =>
      'Hindi mailipat ang mga account. Pakisubukan ulit.';

  @override
  String get settingsUnsavedDraftsTitle => 'Mga Hindi Naka-save na Draft';

  @override
  String get settingsUploadInProgressTitle => 'May kasalukuyang upload';

  @override
  String settingsUploadInProgressMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'mga video',
      one: 'video',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'mga video mo bilang mga draft',
      one: 'video mo bilang draft',
    );
    return 'May $count pa ring $_temp0 na nag-a-upload. Kapag nagpalit ka ng account, hihinto ang upload — mananatili ang $_temp1 sa account na ito.';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'mga draft',
      one: 'draft',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'mga draft',
      one: 'draft',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'mga ito',
      one: 'draft na ito',
    );
    return 'Mayroon kang $count na hindi naka-save na $_temp0. Kapag nagpalit ka ng account, mananatili ang iyong $_temp1, pero baka gusto mong i-publish o tingnan muna ang $_temp2.';
  }

  @override
  String get settingsCancel => 'Kanselahin';

  @override
  String get settingsSwitchAnyway => 'Magpalit pa rin';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'Nag-expire na ang session ng account na iyon. Ang mag-sign in ulit doon ay mangangahulugang mag-sign out sa account na ginagamit mo ngayon.';

  @override
  String get settingsAppVersionLabel => 'Bersyon ng app';

  @override
  String get settingsAppLanguage => 'Wika ng App';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (default ng device)';
  }

  @override
  String get settingsAppLanguageTitle => 'Wika ng App';

  @override
  String get settingsAppLanguageDescription =>
      'Piliin ang wika para sa interface ng app';

  @override
  String get settingsAppLanguageUseDeviceLanguage =>
      'Gamitin ang wika ng device';

  @override
  String get settingsGeneralTitle => 'Mga pangkalahatang setting';

  @override
  String get settingsContentSafetyTitle => 'Content at Safety';

  @override
  String get settingsPrivacySubtitle =>
      'Piliin kung anong usage data ang ibinabahagi mo';

  @override
  String get privacySettingsAnalyticsSection => 'Analytics';

  @override
  String get privacySettingsShareUsage => 'I-share ang usage data';

  @override
  String get privacySettingsShareUsageSubtitle =>
      'Nakakatulong para makita namin kung ano talaga ang ginagamit ng mga tao. Kapag na-off mo, mabubura ang naka-queue na data sa device na ito. Ipinapadala pa rin ang mga crash report para maayos namin ang mga bug.';

  @override
  String get privacySettingsSaveFailed =>
      'Hindi namin ito na-save. Naka-off muna ang usage data.';

  @override
  String get privacySettingsMessagesSection => 'Mga Mensahe';

  @override
  String get privacySettingsTypingIndicators => 'Typing indicators';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      'Makita kapag may nagta-type sa iyo. Kapag pinayagan na ng isang update ang Divine na i-share ito, makikita rin nila kapag nagta-type ka.';

  @override
  String get privacySettingsTypingSaveFailed =>
      'Hindi namin ito na-save. Mananatili ang typing indicators sa dati.';

  @override
  String get generalSettingsSectionIntegrations => 'Mga integration';

  @override
  String get generalSettingsSectionViewing => 'Panonood';

  @override
  String get generalSettingsSectionCreating => 'Paglikha';

  @override
  String get generalSettingsSectionApp => 'App';

  @override
  String get appearanceSettingsTitle => 'Hitsura';

  @override
  String get appearanceSettingsSubtitle =>
      'Piliin kung paano magmumukha ang Divine sa device na ito';

  @override
  String get appearanceSettingsSystem => 'Default ng system';

  @override
  String get appearanceSettingsLight => 'Maliwanag';

  @override
  String get appearanceSettingsDark => 'Madilim';

  @override
  String get appearanceSettingsTextSize => 'Laki ng text';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle =>
      'Sumusunod sa laki ng text na naka-set sa device mo';

  @override
  String get appearanceSettingsTextSizeSmall => 'Maliit';

  @override
  String get appearanceSettingsTextSizeMedium => 'Katamtaman';

  @override
  String get appearanceSettingsTextSizeLarge => 'Malaki';

  @override
  String get appearanceSettingsTextSizeExtraLarge => 'Napakalaki';

  @override
  String get generalSettingsClosedCaptions => 'Closed Captions';

  @override
  String get generalSettingsClosedCaptionsSubtitle =>
      'Ipakita ang captions kapag may captions ang video';

  @override
  String get generalSettingsVideoShapeSquareOnly => 'Square videos lang';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'Panatilihin ang feeds sa classic na square format';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'loops',
      one: 'loop',
    );
    return '$compactCount $_temp0 sa lahat ng panahon';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '$compactCount sa lahat ng panahon';
  }

  @override
  String get generalSettingsShowTotalLoops => 'Ipakita ang kabuuang loops';

  @override
  String get generalSettingsShowTotalLoopsSubtitle =>
      'Bilang ng loops ng creator sa lahat ng video niya';

  @override
  String get generalSettingsShowVideoLoops => 'Ipakita ang loops ng video';

  @override
  String get generalSettingsShowVideoLoopsSubtitle =>
      'Ilang beses nag-loop ang video na pinapanood mo';

  @override
  String get generalSettingsShowPublishedDate =>
      'Ipakita ang petsa ng pag-publish';

  @override
  String get generalSettingsShowPublishedDateSubtitle =>
      'Kung kailan na-publish ang video na pinapanood mo';

  @override
  String get contentPreferencesTitle => 'Mga Content Preference';

  @override
  String get contentPreferencesContentFilters => 'Mga Content Filter';

  @override
  String get contentPreferencesContentFiltersSubtitle =>
      'Pamahalaan ang mga content warning filter';

  @override
  String get contentPreferencesContentLanguage => 'Wika ng Content';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (default ng device)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      'Tag-an ang iyong mga video ng wika para mai-filter ng manonood ang content.';

  @override
  String get contentPreferencesUseDeviceLanguage =>
      'Gamitin ang wika ng device (default)';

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
      'Gawing magagamit ng iba ang audio ko';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'Kapag naka-enable, magagamit ng iba ang audio mula sa mga video mo';

  @override
  String get contentPreferencesMusicMode => 'Music mode';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      'Ini-skip ang noise cleanup na pumipipi sa mga instrumento. Mas maganda sa musika, mas magaspang sa boses.';

  @override
  String get contentPreferencesAccountLabels => 'Mga Account Label';

  @override
  String get contentPreferencesAccountLabelsEmpty =>
      'I-label mo ang sarili mong content';

  @override
  String get contentPreferencesAccountContentLabels =>
      'Mga Account Content Label';

  @override
  String get contentPreferencesClearAll => 'I-clear lahat';

  @override
  String get contentPreferencesSelectAllThatApply =>
      'Piliin lahat ng tumutugma sa account mo';

  @override
  String get contentPreferencesDoneNoLabels => 'Tapos na (Walang Label)';

  @override
  String contentPreferencesDoneCount(int count) {
    return 'Tapos na ($count napili)';
  }

  @override
  String get contentFiltersAdultContent => 'Nilalaman para sa matatanda';

  @override
  String get contentFiltersViolenceGore => 'KARAHASAN AT GORE';

  @override
  String get contentFiltersSubstances => 'Mga substansiya';

  @override
  String get contentFiltersOther => 'Iba pa';

  @override
  String get contentFiltersShow => 'Ipakita';

  @override
  String get contentFiltersWarn => 'Babala';

  @override
  String get contentFiltersFilterOut => 'I-filter Out';

  @override
  String get contentFiltersShowDescription => 'Nagpe-play gaya ng dati';

  @override
  String get contentFiltersWarnDescription => 'Magtatanong muna sa iyo';

  @override
  String get contentFiltersFilterOutDescription => 'Hindi kailanman lalabas';

  @override
  String get contentFiltersAgeGateTitle =>
      'Kumpirmahing 18 taong gulang ka na o mas matanda';

  @override
  String get contentFiltersAgeGateBody =>
      'Ia-unlock nito ang mga filter na may lock.';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return 'Buksan ang $settingsPage';
  }

  @override
  String get profileBlockedAccountNotAvailable =>
      'Hindi available ang account na ito';

  @override
  String get profileInvalidId => 'Invalid ang profile ID';

  @override
  String profileShareSubject(String displayName) {
    return 'Si $displayName sa Divine';
  }

  @override
  String get profileShareFailed => 'Hindi na-share ang profile. Subukan ulit.';

  @override
  String get profileShowLessForYou =>
      'Magpakita ng mas kaunti mula sa account na ito sa Para Sa Iyo';

  @override
  String get profileRestoreForYou => 'Ibalik ang account na ito sa Para Sa Iyo';

  @override
  String get profileCopyPublicKey => 'Kopyahin ang public key (npub)';

  @override
  String get profileGetEmbedCode => 'Kunin ang embed code';

  @override
  String get profilePublicKeyCopied => 'Nakopya na sa clipboard ang public key';

  @override
  String get profileEmbedCodeCopied => 'Nakopya na sa clipboard ang embed code';

  @override
  String get profileMoreTooltip => 'Higit pa';

  @override
  String get profileMoreSemanticLabel => 'Iba pang options';

  @override
  String get profileAvatarLightboxBarrierLabel => 'Isara ang avatar';

  @override
  String get profileAvatarLightboxCloseSemanticLabel =>
      'Isara ang avatar preview';

  @override
  String get profileFollowingLabel => 'Sinusundan';

  @override
  String get profileFollowLabel => 'Sundan';

  @override
  String get profileBlockedLabel => 'Naka-block';

  @override
  String get profileFollowersLabel => 'Mga Follower';

  @override
  String get profileFollowingStatLabel => 'Sinusundan';

  @override
  String get profileVideosLabel => 'Mga Video';

  @override
  String get profileCollabsLabel => 'Mga Collab';

  @override
  String get profileLikedLabel => 'Na-like';

  @override
  String get profileRepostsLabel => 'Mga Repost';

  @override
  String get profileListsLabel => 'Mga List';

  @override
  String get profileCommentsLabel => 'Mga Komento';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count collaborator invite ang kailangan pang ipadala',
      one: '$count collaborator invite ang kailangan pang ipadala',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      'Naka-queue pa rin ang invite. Subukan ulit dito.';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return 'Para sa \"$title\". Subukan ulit dito.';
  }

  @override
  String get profileCollaboratorInviteRetryAction => 'Subukan ulit';

  @override
  String get profileCollaboratorInviteRetryingAction => 'Sinusubukan ulit';

  @override
  String get profileSaveFailedTitle =>
      'Hindi naipadala ang mga pagbabago sa profile mo';

  @override
  String get profileSaveFailedDetail =>
      'Itinabi namin ang mga ito. Subukan ulit para maipadala na ngayon.';

  @override
  String get profileSaveRetryAction => 'Subukan ulit';

  @override
  String get profileSaveRetryingAction => 'Sinusubukan ulit';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Hindi sumagot ang $relays, kaya hindi namin ma-check kung may mas bagong pagbabago sa profile mo. Subukan ulit, o alisin ang hindi sumagot.',
      one:
          'Hindi sumagot ang $relays, kaya hindi namin ma-check kung may mas bagong pagbabago sa profile mo. Subukan ulit, o alisin ang hindi sumagot.',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'Hindi sumagot ang relay ng Divine, kaya hindi namin ma-check kung may mas bagong pagbabago sa profile mo. Subukan ulit maya-maya.';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      'Hindi available ngayon ang pag-retry ng collaborator invite.';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count collaborator invite ang kailangan pang ipadala.',
      one: '$count collaborator invite ang kailangan pang ipadala.',
      zero: 'Naipadala na ang mga collaborator invite.',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count collaborator ang hindi makakatanggap ng mga invite.',
      one: '$count collaborator ang hindi makakatanggap ng mga invite.',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    return '$count user';
  }

  @override
  String profileBlockTitle(String displayName) {
    return 'I-block si $displayName?';
  }

  @override
  String get profileBlockExplanation => 'Kapag nag-block ka ng user:';

  @override
  String get profileBlockBulletHidePosts =>
      'Hindi na lalabas ang mga post nila sa feed mo.';

  @override
  String get profileBlockBulletCantView =>
      'Hindi na nila makikita ang profile mo, hindi ka masusundan, at hindi makikita ang mga post mo.';

  @override
  String get profileBlockBulletNoNotify =>
      'Hindi sila aabisuhan tungkol sa pagbabagong ito.';

  @override
  String get profileBlockBulletYouCanView =>
      'Makikita mo pa rin ang profile nila.';

  @override
  String profileBlockConfirmButton(String displayName) {
    return 'I-block si $displayName';
  }

  @override
  String get profileCancelButton => 'Kanselahin';

  @override
  String get profileLearnMore => 'Alamin pa';

  @override
  String profileUnblockTitle(String displayName) {
    return 'I-unblock si $displayName?';
  }

  @override
  String get profileUnblockExplanation =>
      'Kapag in-unblock mo ang user na ito:';

  @override
  String get profileUnblockBulletShowPosts =>
      'Lalabas ang mga post nila sa feed mo.';

  @override
  String get profileUnblockBulletCanView =>
      'Makikita nila ang profile mo, masusundan ka nila, at makikita ang mga post mo.';

  @override
  String get profileUnblockBulletNoNotify =>
      'Hindi sila aabisuhan tungkol sa pagbabagong ito.';

  @override
  String get profileLearnMoreAt => 'Alamin pa sa ';

  @override
  String get profileUnblockButton => 'I-unblock';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return 'I-unfollow si $displayName';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return 'I-block si $displayName';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return 'I-unblock si $displayName';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return 'I-report si $displayName';
  }

  @override
  String get profileCardAwardBadge => 'Magbigay ng badge';

  @override
  String get profileCardUnwatched => 'Mga video na hindi mo pa napapanood';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return 'Bigyan ng badge si $displayName';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return 'Idagdag si $displayName sa isang list';
  }

  @override
  String get profileNoCollabsTitle => 'Wala pang collab';

  @override
  String get profileCollabsOwnEmpty =>
      'Lalabas dito ang mga video na nag-collab ka.';

  @override
  String get profileCollabsOtherEmpty =>
      'Lalabas dito ang mga video na nag-collab sila.';

  @override
  String get profileErrorLoadingCollabs =>
      'May error sa pag-load ng mga collab video';

  @override
  String get profileNoSavedVideosTitle => 'Wala pang naka-save';

  @override
  String get profileSavedOwnEmpty =>
      'Mag-bookmark ng video mula sa share sheet at lalabas dito.';

  @override
  String get profileErrorLoadingSaved =>
      'May error sa pag-load ng saved videos';

  @override
  String get profileSavedPrivateItemsLocked =>
      'Hindi ma-unlock ang mga private bookmark mo, kaya baka may kulang. Hilahin pababa para subukan ulit.';

  @override
  String get profileNoCommentsOwnTitle => 'Wala pang komento';

  @override
  String get profileNoCommentsOtherTitle => 'Wala pang komento';

  @override
  String get profileCommentsOwnEmpty =>
      'Lalabas dito ang mga komento at reply mo.';

  @override
  String get profileCommentsOtherEmpty =>
      'Lalabas dito ang mga komento at reply nila.';

  @override
  String get profileErrorLoadingComments =>
      'May error sa pag-load ng mga komento';

  @override
  String get profileVideoRepliesSection => 'Mga Video Reply';

  @override
  String get profileCommentsSection => 'Mga Komento';

  @override
  String get profileEditLabel => 'I-edit';

  @override
  String get profileLibraryLabel => 'Library';

  @override
  String get profileNoLikedVideosTitle => 'Wala pang like';

  @override
  String get profileLikedOwnEmpty =>
      'Pag may nakita kang nakakaakit, i-tap ang puso. Lalabas dito ang mga like mo.';

  @override
  String get profileLikedOtherEmpty =>
      'Wala pa silang nagugustuhan. Hintayin mo lang.';

  @override
  String get profileErrorLoadingLiked =>
      'May error sa pag-load ng mga liked video';

  @override
  String get profileNoRepostsTitle => 'Wala pang repost';

  @override
  String get profileRepostsOwnEmpty =>
      'May nakita kang dapat ipasa? I-repost mo at lalabas ito dito.';

  @override
  String get profileRepostsOtherEmpty =>
      'Wala pa silang ipinasang content. Pag may inipasa, lalabas dito.';

  @override
  String get profileErrorLoadingReposts =>
      'May error sa pag-load ng mga reposted video';

  @override
  String get profileNoVideosTitle => 'Wala pang video';

  @override
  String get profileVideoSearchLabel => 'Maghanap ng mga video';

  @override
  String get profileVideoSearchOwnTitle => 'Maghanap sa mga video mo';

  @override
  String profileVideoSearchTitle(String name) {
    return 'Maghanap sa mga video ni $name';
  }

  @override
  String get profileVideoSearchSubtitle =>
      'Hanapin ang kahit anong video gamit ang pamagat, deskripsyon o mga hashtag nito.';

  @override
  String get profileNoVideosOwnSubtitle =>
      'Handa na ang stage mo. Magsimula nang mag-post at maglalagi rito ang mga video mo.';

  @override
  String get profileNoVideosOtherSubtitle =>
      'Naghihintay ang mundo. Sundan mo sila para hindi ka mahuli.';

  @override
  String profileVideoThumbnailLabel(int number) {
    return 'Thumbnail ng video $number';
  }

  @override
  String get profileVideoPinnedValue => 'Naka-pin';

  @override
  String get profilePinSuccess => 'Naka-pin na sa itaas ng profile mo.';

  @override
  String get profileUnpinSuccess => 'Na-unpin na. Bumalik na sa dating pwesto.';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Hanggang $count video lang ang puwedeng i-pin. Mag-unpin ng isa para may lugar.',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      'Hindi makonekta sa network. Tingnan ang koneksyon mo at subukan ulit.';

  @override
  String get profilePinFailed => 'Hindi na-pin ang video. Subukan ulit.';

  @override
  String get profileUnpinFailed => 'Hindi na-unpin ang video. Subukan ulit.';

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
  String get profileShowMore => 'Ipakita pa';

  @override
  String get profileShowLess => 'Ipakita nang mas kaunti';

  @override
  String get dmMessageDisplayLimitReached =>
      'Hindi ipinapakita ang natitirang bahagi ng mensaheng ito.';

  @override
  String get profileCompleteYourProfile => 'Kumpletuhin ang iyong profile';

  @override
  String get profileCompleteSubtitle =>
      'Idagdag ang iyong pangalan, bio, at larawan para makapagsimula';

  @override
  String get profilePleaseTryAgain => 'Subukan ulit';

  @override
  String get profileSecureYourAccount => 'I-secure ang iyong account';

  @override
  String get profileSecureSubtitle =>
      'Magdagdag ng email at password para mabawi ang account mo sa kahit anong device';

  @override
  String get profileRetryButton => 'Subukan ulit';

  @override
  String get profileSessionExpired => 'Nag-expire na ang session';

  @override
  String get profileSignInToRestore =>
      'Mag-sign in ulit para mabalik ang buong access';

  @override
  String get profileSignInButton => 'Mag-sign in';

  @override
  String get profileMaybeLaterLabel => 'Sa Susunod Na Lang';

  @override
  String get profileSecurePrimaryButton => 'Magdagdag ng Email at Password';

  @override
  String get profileCompletePrimaryButton => 'I-update ang Profile Mo';

  @override
  String get profileLoopsLabel => 'Loops';

  @override
  String get profileLikesLabel => 'Mga Like';

  @override
  String get profileMyLibraryLabel => 'Aking Library';

  @override
  String get profileMessageLabel => 'Mensahe';

  @override
  String get profileShareLabel => 'I-share ang profile';

  @override
  String get profileDeletedAccountName => 'Tinanggal na account';

  @override
  String get inboxActionReportVanishedAccount => 'I-report ang account na ito';

  @override
  String get inboxActionBlockVanishedAccount => 'I-block ang account na ito';

  @override
  String get inboxActionUnblockVanishedAccount =>
      'I-unblock ang account na ito';

  @override
  String get inboxBlockedVanishedAccount => 'Na-block ang account na ito';

  @override
  String get inboxUnblockedVanishedAccount => 'Na-unblock ang account na ito';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'Aalisin nito sa iyong inbox ang usapan. Kung magme-message ulit siya, magsisimula ng bagong usapan.';

  @override
  String get inboxConversationDeletedAccountSubtitle =>
      'Tinanggal na ang account na ito';

  @override
  String get profileUserFallback => 'user';

  @override
  String get profileLinkCopied => 'Nakopya na ang profile link';

  @override
  String get profileSetupEditProfileTitle => 'I-edit ang Profile';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'I-set up ang profile mo bago magdagdag ng NIP-05 address.';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'Gumawa ng profile';

  @override
  String get profileSetupBackLabel => 'Bumalik';

  @override
  String get profileSetupAboutNostr => 'Tungkol sa Nostr';

  @override
  String get profileSetupProfilePublished =>
      'Matagumpay na na-publish ang profile!';

  @override
  String get profileSetupUnsavedChangesTitle => 'I-save ang mga pagbabago?';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      'I-save ang mga binago mo bago umalis, o itapon ang mga ito at magpatuloy.';

  @override
  String get profileSetupUnsavedChangesSaveButton => 'I-save ang mga pagbabago';

  @override
  String get profileSetupUnsavedChangesDiscardButton =>
      'Itapon ang mga pagbabago';

  @override
  String get profileSetupUnsavedChangesKeepButton => 'Magpatuloy sa pag-edit';

  @override
  String get profileSetupCreateNewProfile => 'Gumawa ng bagong profile?';

  @override
  String get profileSetupNoExistingProfile =>
      'Wala kaming nakitang existing profile sa mga relay mo. Ang pag-publish ay gagawa ng bagong profile. Ituloy?';

  @override
  String get profileSetupPublishButton => 'I-publish';

  @override
  String get profileSetupUsernameTaken =>
      'Nakuha na ang username. Pumili ng iba.';

  @override
  String get profileSetupClaimFailed =>
      'Nabigong i-claim ang username. Subukan ulit.';

  @override
  String get profileSetupPublishFailed =>
      'Nabigong i-publish ang profile. Subukan ulit.';

  @override
  String get profileSetupNoRelaysConnected =>
      'Hindi makonekta sa network. Tingnan ang koneksyon mo at subukan ulit.';

  @override
  String get profileSetupDisplayNameLabel => 'Pangalang ipapakita';

  @override
  String get profileSetupDisplayNameRequired => 'Maglagay ng display name';

  @override
  String get profileSetupBioLabel => 'Bio (opsyonal)';

  @override
  String get profileSetupWebsiteLabel => 'Website (opsyonal)';

  @override
  String get profileSetupPublicKeyLabel => 'Pampublikong susi (npub)';

  @override
  String get profileSetupUsernameLabel => 'Username (opsyonal)';

  @override
  String get profileSetupUsernameHelper =>
      'Gumamit lang ng letra (a-z), numero, at gitling: ito ang magiging web address mo, pangalanmo.divine.video. Puwede ang mga espasyo at simbolo sa \"Pangalang ipapakita\".';

  @override
  String get profileSetupSaveButton => 'I-save';

  @override
  String get profileSetupSavingButton => 'Sine-save...';

  @override
  String get profileSetupImageUrlTitle => 'Magdagdag ng image URL';

  @override
  String get profileSetupImageSelectionFailed =>
      'Nabigo ang pagpili ng larawan. I-paste na lang ang image URL sa baba.';

  @override
  String get profileSetupImagesTypeGroup => 'mga larawan';

  @override
  String get cameraPickErrorPermissionDenied =>
      'Naka-off ang camera access. I-on ito sa Settings para makakuha ng litrato.';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'Hindi pinapayagan ang camera access sa device na ito.';

  @override
  String get cameraPickErrorBusy =>
      'Bukas na ang picker. Isara mo muna at subukan ulit.';

  @override
  String get cameraPickErrorGeneric =>
      'Hindi nabuksan ang camera. Subukan ulit.';

  @override
  String get profileSetupGotItButton => 'Sige';

  @override
  String get profileSetupUploadFailedGeneric =>
      'Nabigo ang upload. Subukan ulit mamaya.';

  @override
  String get profileSetupUploadNetworkError =>
      'Network error: Tingnan ang internet connection mo at subukan ulit.';

  @override
  String get profileSetupUploadAuthError =>
      'Authentication error: Subukang mag-log out at mag-log in ulit.';

  @override
  String get profileSetupUploadFileTooLarge =>
      'Masyadong malaki ang file: Pumili ng mas maliit na larawan (max 10MB).';

  @override
  String get profileSetupUploadServerError =>
      'Nabigo ang upload. Pansamantalang hindi available ang servers namin. Subukan ulit mamaya.';

  @override
  String get profileSetupBannerClearButton => 'I-clear ang banner';

  @override
  String get profileSetupBannerChangeColor => 'Kulay ng banner';

  @override
  String get profileSetupChangeBannerTitle => 'Palitan ang banner';

  @override
  String get profileSetupBannerColorPickerTitle =>
      'Baguhin ang kulay ng banner';

  @override
  String get profileSetupBannerColorCustom => 'Custom';

  @override
  String get profileSetupBannerColorNone => 'Walang kulay';

  @override
  String get profileSetupBannerColorLime => 'Lime';

  @override
  String get profileSetupBannerColorYellow => 'Dilaw';

  @override
  String get profileSetupBannerColorViolet => 'Biyoleta';

  @override
  String get profileSetupBannerColorPink => 'Rosas';

  @override
  String get profileSetupBannerColorOrange => 'Kahel';

  @override
  String get profileSetupBannerColorPurple => 'Lila';

  @override
  String get profileSetupAvatarClearButton => 'Alisin ang larawan';

  @override
  String get profileSetupImageTakePhoto => 'Kumuha ng larawan';

  @override
  String get profileSetupImageUploadFromCameraRoll =>
      'Mag-upload mula sa camera roll';

  @override
  String get profileSetupImagePasteLink => 'I-paste ang link ng larawan';

  @override
  String get profileSetupEditAvatarLabel => 'I-edit ang larawan sa profile';

  @override
  String get profileSetupEditBannerLabel => 'I-edit ang banner';

  @override
  String get profileSetupUsernameChecking => 'Tinitingnan ang availability...';

  @override
  String get profileSetupUsernameAvailable => 'Available ang username!';

  @override
  String get profileSetupUsernameTakenIndicator => 'Nakuha na ang username';

  @override
  String get profileSetupUsernameReserved => 'Naka-reserve ang username';

  @override
  String get profileSetupContactSupport => 'Makipag-ugnayan sa support';

  @override
  String get profileSetupCheckAgain => 'Tingnan ulit';

  @override
  String get profileSetupUsernameBurned =>
      'Hindi na available ang username na ito';

  @override
  String get profileSetupUsernameInvalidFormat =>
      'Mga letra (a-z), numero, at gitling lang ang puwede';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'Hindi puwedeng magsimula o magtapos sa gitling ang username';

  @override
  String get profileSetupUsernameInvalidLength =>
      'Dapat 3-63 character ang username';

  @override
  String get profileSetupUsernameNetworkError =>
      'Hindi natingnan ang availability. Subukan ulit.';

  @override
  String get profileSetupUsernameInvalidFormatGeneric =>
      'Invalid ang format ng username';

  @override
  String get profileSetupUsernameCheckFailed =>
      'Nabigong tingnan ang availability';

  @override
  String get profileSetupUsernameReservedTitle => 'Naka-reserve ang username';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return 'Ang pangalang $username ay naka-reserve. Sabihin mo sa amin kung bakit dapat sa iyo ito.';
  }

  @override
  String get profileSetupUsernameReservedHint =>
      'hal. Brand name ko, stage name, atbp.';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      'Nakipag-ugnayan ka na ba sa support? I-tap ang \"Tingnan ulit\" para makita kung naibigay na sa iyo.';

  @override
  String get profileSetupSupportRequestSent =>
      'Naipadala na ang support request! Babalikan ka namin agad.';

  @override
  String get profileSetupCouldntOpenEmail =>
      'Hindi nabuksan ang email. Ipadala sa: names@divine.video';

  @override
  String get profileSetupSendRequest => 'Ipadala ang request';

  @override
  String get profileSetupUseOwnNip05 =>
      'Gamitin ang sarili mong NIP-05 address';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'Pangalan tulad ng ikaw@domainmo.com na nakaturo sa Nostr account mo. Wala kang sariling domain? Laktawan mo na \'to: sapat na ang divine.video username mo.';

  @override
  String get profileSetupNip05AddressLabel => 'NIP-05 Address';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'Invalid NIP-05 format (hal., name@domain.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'Gamitin ang username field sa itaas para sa divine.video';

  @override
  String get nostrSettingsNip05Address => 'NIP-05 address';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'Gamitin ang divine.video username mo, o ituro ang handle mo sa isang NIP-05 address sa domain na kontrolado mo.';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'I-save ang NIP-05';

  @override
  String get nostrSettingsNip05Saved => 'Na-save ang NIP-05';

  @override
  String get nostrSettingsNip05SaveFailed =>
      'Hindi na-save ang NIP-05. Subukan ulit.';

  @override
  String get profileSetupNip05ConfirmTitle =>
      'Gagamit ka ng sarili mong NIP-05?';

  @override
  String get profileSetupNip05ConfirmBody =>
      'Iniuugnay ng NIP-05 ang pangalan tulad ng ikaw@domainmo.com sa Nostr identity mo. Kailangan mong kontrolin ang domain at maglagay ng verification file sa tamang path. Kapag mali ito, hindi ka makikita ng iba at mawawala ang verified handle mo. Magpatuloy lang kung na-set up mo na ito.';

  @override
  String get profileSetupNip05ConfirmContinue => 'Magpatuloy';

  @override
  String get profileSetupNip05ConfirmCancel => 'Kanselahin';

  @override
  String get profileSetupProfilePicturePreview => 'Preview ng profile picture';

  @override
  String get nostrInfoIntroBuiltOn => 'Ang Divine ay binuo sa Nostr,';

  @override
  String get nostrInfoIntroDescription =>
      ' isang censorship-resistant na open protocol na nagbibigay-daan sa mga tao na makipag-usap online nang hindi umaasa sa iisang kompanya o platform. ';

  @override
  String get nostrInfoIntroIdentity =>
      'Kapag nag-sign up ka sa Divine, makakakuha ka ng bagong Nostr identity.';

  @override
  String get nostrInfoOwnership =>
      'Ang Nostr ay nagbibigay sa iyo ng kontrol sa iyong content, identity, at social graph, na maaari mong gamitin sa iba\'t ibang app. Ang resulta ay mas maraming pagpipilian, mas kaunting lock-in, at mas malusog at matibay na social internet.';

  @override
  String get nostrInfoLingo => 'Mga termino sa Nostr:';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      ' Ang public Nostr address mo. Ligtas itong i-share at nagbibigay-daan sa iba na hanapin, sundan, o mag-message sa iyo sa iba\'t ibang Nostr app.';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      ' Ang private key mo at patunay ng pagmamay-ari. Nagbibigay ito ng buong kontrol sa Nostr identity mo, kaya ';

  @override
  String get nostrInfoNsecWarning => 'panatilihin itong sekreto!';

  @override
  String get nostrInfoUsernameLabel => 'Nostr username (NIP-05 address):';

  @override
  String get nostrInfoUsernameDescription =>
      ' Isang nababasang pangalan (tulad ng @name.divine.video) na naka-link sa npub mo. Ginagawa nitong mas madaling makilala at ma-verify ang Nostr identity mo, parang email address.';

  @override
  String get nostrInfoLearnMoreAt => 'Alamin pa sa ';

  @override
  String get nostrInfoGotIt => 'Sige!';

  @override
  String get videoGridRefreshLabel => 'Naghahanap ng iba pang video';

  @override
  String get videoGridOptionsTitle => 'Mga Video Option';

  @override
  String get videoGridEditVideo => 'I-edit ang Video';

  @override
  String get videoGridPinVideo => 'I-pin ang Video';

  @override
  String get videoGridUnpinVideo => 'I-unpin ang Video';

  @override
  String get videoGridDeleteVideo => 'Burahin ang Video';

  @override
  String get videoGridDeletingContent => 'Binubura ang content...';

  @override
  String get exploreTabFeatured => 'Itinatampok';

  @override
  String get exploreTabClassics => 'Klasiko';

  @override
  String get exploreTabLatest => 'Pinakabago';

  @override
  String get exploreTabNew => 'Bago';

  @override
  String get exploreTabNewDiviners => 'Bagong Diviners';

  @override
  String get exploreTabPopular => 'Sikat';

  @override
  String get exploreTabCategories => 'Mga Category';

  @override
  String get exploreTabForYou => 'Para sa Iyo';

  @override
  String get exploreTabLists => 'Mga List';

  @override
  String get exploreTabIntegratedApps => 'Mga Integrated App';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return 'Sponsored ng $sponsor';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name, sponsored na koleksyon';
  }

  @override
  String get featuredTabEmpty => 'Wala pa rito. Balikan mo mamaya.';

  @override
  String get featuredTabLoadFailed => 'Hindi na-load ang koleksyong ito.';

  @override
  String get featuredTabRetry => 'Subukan ulit';

  @override
  String get exploreNoVideosAvailable => 'Walang available na video';

  @override
  String get exploreErrorLoadingLists =>
      'May error sa pag-load ng mga list. Subukan ulit.';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bagong video',
      one: '$count bagong video',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => 'I-play ang video';

  @override
  String get videoPlayerMute => 'I-mute ang video';

  @override
  String get videoPlayerUnmute => 'I-unmute ang video';

  @override
  String get videoPlayerTapHint =>
      'I-tap para i-play o i-pause. Mag-double tap para i-like.';

  @override
  String get videoSettingsMenuOpen => 'Buksan ang playback settings';

  @override
  String get videoSettingsMenuClose => 'Isara ang playback settings';

  @override
  String get videoSettingsCaptionsEnable => 'I-enable ang captions';

  @override
  String get videoSettingsCaptionsDisable => 'I-disable ang captions';

  @override
  String get videoSettingsAutoAdvanceOn => 'Naka-on ang auto advance';

  @override
  String get videoSettingsAutoAdvanceOff => 'Naka-off ang auto advance';

  @override
  String get videoSettingsCaptionsOn => 'Naka-on ang captions';

  @override
  String get videoSettingsCaptionsOff => 'Naka-off ang captions';

  @override
  String get videoSettingsReactionsOn => 'Naka-on ang reactions';

  @override
  String get videoSettingsReactionsOff => 'Naka-off ang reactions';

  @override
  String get videoSettingsReactionsEnable => 'Ipakita ang reactions';

  @override
  String get videoSettingsReactionsDisable => 'Itago ang reactions';

  @override
  String get feedReactionDismiss => 'Itago ang reaction';

  @override
  String get feedReactionOpenComment => 'Buksan sa comments';

  @override
  String get contentWarningLabel => 'Babala sa nilalaman';

  @override
  String get contentWarningNudity => 'Kahubaran';

  @override
  String get contentWarningSexualContent => 'Sekswal na nilalaman';

  @override
  String get contentWarningPornography => 'Pornograpiya';

  @override
  String get contentWarningGraphicMedia => 'Nakakabahalang media';

  @override
  String get contentWarningViolence => 'Karahasan';

  @override
  String get contentWarningSelfHarm => 'Pananakit sa sarili';

  @override
  String get contentWarningDrugUse => 'Paggamit ng Droga';

  @override
  String get contentWarningAlcohol => 'Alak';

  @override
  String get contentWarningTobacco => 'Tabako';

  @override
  String get contentWarningGambling => 'Sugal';

  @override
  String get contentWarningProfanity => 'Mura';

  @override
  String get contentWarningFlashingLights => 'Mga Kumikislap na Ilaw';

  @override
  String get contentWarningAiGenerated => 'Gawa ng AI';

  @override
  String get contentWarningSpoiler => 'Spoiler';

  @override
  String get contentWarningSensitiveContent => 'Sensitibong Content';

  @override
  String get contentWarningDescNudity =>
      'Naglalaman ng kahubaran o bahagyang kahubaran';

  @override
  String get contentWarningDescSexual => 'Naglalaman ng sexual content';

  @override
  String get contentWarningDescPorn =>
      'Naglalaman ng tahasang pornographic content';

  @override
  String get contentWarningDescGraphicMedia =>
      'Naglalaman ng graphic o nakakagulat na imahe';

  @override
  String get contentWarningDescViolence => 'Naglalaman ng marahas na content';

  @override
  String get contentWarningDescSelfHarm =>
      'Naglalaman ng reference sa self-harm';

  @override
  String get contentWarningDescDrugs =>
      'Naglalaman ng content tungkol sa droga';

  @override
  String get contentWarningDescAlcohol =>
      'Naglalaman ng content tungkol sa alak';

  @override
  String get contentWarningDescTobacco =>
      'Naglalaman ng content tungkol sa tabako';

  @override
  String get contentWarningDescGambling =>
      'Naglalaman ng content tungkol sa sugal';

  @override
  String get contentWarningDescProfanity => 'Naglalaman ng malalakas na salita';

  @override
  String get contentWarningDescFlashingLights =>
      'Naglalaman ng kumikislap na ilaw (photosensitivity warning)';

  @override
  String get contentWarningDescAiGenerated =>
      'Ang content na ito ay gawa ng AI';

  @override
  String get contentWarningDescSpoiler => 'Naglalaman ng spoiler';

  @override
  String get contentWarningDescContentWarning =>
      'Minarkahan ito ng creator bilang sensitibo';

  @override
  String get contentWarningDescDefault =>
      'Minarkahan ng creator ang content na ito';

  @override
  String get contentWarningDetailsTitle => 'Mga Content Warning';

  @override
  String get contentWarningDetailsSubtitle =>
      'Inilapat ng creator ang mga label na ito:';

  @override
  String get contentWarningManageFilters => 'Pamahalaan ang mga content filter';

  @override
  String get contentWarningViewAnyway => 'Tingnan pa rin';

  @override
  String get contentWarningReportContentTooltip => 'I-report ang Content';

  @override
  String get contentWarningBlockUserTooltip => 'I-block ang User';

  @override
  String get contentWarningBlockedTitle => 'Naka-block ang Content';

  @override
  String get contentWarningBlockedPolicy =>
      'Na-block ang content na ito dahil sa policy violations.';

  @override
  String get contentWarningNoticeTitle => 'Paalala tungkol sa nilalaman';

  @override
  String get contentWarningPotentiallyHarmfulTitle =>
      'Posibleng Nakakapinsalang Content';

  @override
  String get contentWarningView => 'Tingnan';

  @override
  String get contentWarningReportAction => 'I-report';

  @override
  String get contentWarningHideAllLikeThis =>
      'Itago lahat ng content na ganito';

  @override
  String get contentWarningNoFilterYet =>
      'Wala pang naka-save na filter para sa warning na ito.';

  @override
  String get contentWarningHiddenConfirmation =>
      'Itatago na namin ang ganitong post mula ngayon.';

  @override
  String get communitySuggestTitle => 'Tulungang i-classify ito';

  @override
  String get communitySuggestSubtitle =>
      'May kulang na content warning? Public, naka-sign, at hindi na mababawi ang suggestion mo.';

  @override
  String get communitySuggestSubmit => 'I-suggest';

  @override
  String get communitySuggestSuccess =>
      'Salamat. Naipadala na ang suggestion mo.';

  @override
  String get communitySuggestFailure =>
      'Hindi naipadala ang suggestion mo. Subukan ulit.';

  @override
  String get communitySuggestAlready => 'Na-suggest mo na ito';

  @override
  String get videoErrorNotFound => 'Hindi nakita ang video';

  @override
  String get videoErrorPlayback => 'Error sa playback ng video';

  @override
  String get videoErrorAgeRestricted => 'Nilalamang may age restriction';

  @override
  String get videoErrorUnavailable => 'Hindi available ang video';

  @override
  String get videoErrorUnavailableBody =>
      'Hindi available ang video na ito ngayon.';

  @override
  String get videoErrorRetry => 'Subukan ulit';

  @override
  String get videoErrorContentRestricted => 'Restricted ang content';

  @override
  String get videoErrorContentRestrictedBody =>
      'Inalis ang video na ito dahil lumabag ito sa aming mga patakaran sa content.';

  @override
  String get videoErrorVerifyAgeBody =>
      'I-verify ang edad mo para mapanood ang video na ito.';

  @override
  String get videoErrorSkip => 'Laktawan';

  @override
  String get videoErrorVerifyAgeButton => 'I-verify ang edad';

  @override
  String get videoErrorVerifyAgeFailed =>
      'Hindi na-verify ang edad mo. Subukan ulit.';

  @override
  String get videoErrorPlaybackStartFailed =>
      'Hindi namin masimulan ang video na ito. Subukan ulit.';

  @override
  String get videoErrorAdultContentLocked =>
      'Para lang sa mga adult ang video na ito.';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      'Nag-timeout ang pag-verify. I-check ang koneksyon mo o subukan ulit mamaya.';

  @override
  String get videoErrorAdultContentHiddenTitle => 'Naka-off ang adult content';

  @override
  String get videoErrorAdultContentHiddenBody =>
      'I-on mo ito sa Content Filters mo para mapanood ang video na ito.';

  @override
  String get videoErrorAdultContentHiddenAction => 'Buksan ang Content Filters';

  @override
  String get videoDetailLoadError => 'Hindi ma-load ang video';

  @override
  String get videoDetailLoadErrorBody => 'May sumablay sa daan. Subukan ulit.';

  @override
  String get videoDetailNotFoundBody =>
      'Baka nabura na, wala sa abot, o nakatago dahil sa mga setting mo.';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'Nasira ang local data mo';

  @override
  String get databaseCorruptionBody =>
      'Isara ang Divine at buksan ulit — awtomatiko naming aayusin. Ise-save namin ang makakaya sa mga draft at clip mo, mag-reload na lang ang iba.';

  @override
  String get databaseCorruptionCloseButton => 'Isara ang Divine';

  @override
  String get videoDetailContextTitle => 'Na-share na video';

  @override
  String get videoDetailCloseSemanticLabel => 'Isara ang video player';

  @override
  String get videoFollowButtonFollow => 'Sundan';

  @override
  String get audioAttributionOriginalSound => 'Orihinal na sound';

  @override
  String get audioAttributionUnavailableSound => 'Hindi available ang sound';

  @override
  String videoCollaboratorWithOne(String name) {
    return 'kasama si @$name';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return 'kasama si @$name +$count';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count collaborator',
      one: '$count collaborator',
    );
    return '$_temp0. I-tap para tingnan ang profile.';
  }

  @override
  String get videoCollaboratorPendingDecoration => 'Naghihintay';

  @override
  String get videoCollaboratorPendingSemanticLabel =>
      'Collaborator na naghihintay';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pending naghihintay)';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name. I-tap para makita ang profile.';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag. I-tap para makita ang mga video na may ganitong hashtag.';
  }

  @override
  String get listAttributionFallback => 'Listahan';

  @override
  String get shareVideoLabel => 'I-share ang video';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return 'Hindi maipadala kay $recipientName';
  }

  @override
  String get shareFailedToSend => 'Nabigong ipadala ang video';

  @override
  String get shareAddedToBookmarks => 'Naidagdag sa bookmarks';

  @override
  String get shareRemovedFromBookmarks => 'Tinanggal sa bookmarks';

  @override
  String get shareFailedToAddBookmark => 'Nabigong magdagdag ng bookmark';

  @override
  String get shareFailedToRemoveBookmark => 'Nabigong tanggalin ang bookmark';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      'Hindi ma-unlock ang mga private bookmark mo, kaya walang nagbago. Subukan ulit mamaya.';

  @override
  String get shareActionFailed => 'Nabigo ang action';

  @override
  String get shareWithTitle => 'I-share kasama si';

  @override
  String get shareFindPeople => 'Maghanap ng tao';

  @override
  String get shareFindPeopleMultiline => 'Maghanap\nng tao';

  @override
  String get shareDeliveryFailed => 'Hindi pa maipadala';

  @override
  String shareDeliveryHeld(String name) {
    return 'Ipapadala kapag maaabot na si $name';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => 'Naipadala';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return 'Napili si $name';
  }

  @override
  String shareRecipientSendTo(String name) {
    return 'Ipadala kay $name';
  }

  @override
  String get shareRecipientGestureHint =>
      'I-tap para ipadala. Pindutin nang matagal para magdagdag ng mensahe.';

  @override
  String get shareMessageHint => 'Magdagdag ng optional na mensahe...';

  @override
  String get videoActionUnlike => 'I-unlike ang video';

  @override
  String get videoActionLike => 'I-like ang video';

  @override
  String get videoActionAutoLabel => 'Compilation';

  @override
  String get videoActionLikeLabel => 'I-like';

  @override
  String get videoActionRepostLabel => 'Revine';

  @override
  String get videoActionShareLabel => 'I-share';

  @override
  String get videoActionReportLabel => 'I-report';

  @override
  String get videoActionReport => 'I-report ang video';

  @override
  String get videoActionSave => 'I-save ang video';

  @override
  String get videoActionEdit => 'I-edit ang video';

  @override
  String get videoActionAboutLabel => 'Tungkol';

  @override
  String get videoActionEnableAutoAdvance => 'I-enable ang auto advance';

  @override
  String get videoActionDisableAutoAdvance => 'I-disable ang auto advance';

  @override
  String get videoActionRemoveRepost => 'Tanggalin ang repost';

  @override
  String get videoActionRepost => 'I-repost ang video';

  @override
  String get videoActionViewComments => 'Tingnan ang mga komento';

  @override
  String get videoActionMoreOptions => 'Iba pang options';

  @override
  String get videoEngagementLikersTitle => 'Nag-like';

  @override
  String get videoEngagementRepostersTitle => 'Nag-repost';

  @override
  String get videoEngagementLikersEmpty => 'Wala pang nag-like';

  @override
  String get videoEngagementRepostersEmpty => 'Wala pang nag-repost';

  @override
  String get videoEngagementLoadFailed => 'Hindi ma-load ang listahan';

  @override
  String get videoEngagementListIncomplete => 'Hindi ma-load ang lahat';

  @override
  String get videoOverlayOpenMetadataFromTitle => 'Buksan ang video details';

  @override
  String get videoOverlayOpenMetadataFromDescription =>
      'Buksan ang video details';

  @override
  String get videoOverlayCommentBarHint => 'Magdagdag ng komento...';

  @override
  String get videoOverlayCommentBarSemanticLabel => 'Magdagdag ng komento';

  @override
  String get videoOverlayCommentBarSendLabel => 'Ipadala ang komento';

  @override
  String get videoOverlayCommentPostedSnackbar => 'Nai-post ang komento';

  @override
  String get videoOverlayCommentPostFailedSnackbar =>
      'Hindi nai-post ang komento';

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
  String get metadataBadgeNotDivine => 'Hindi Divine';

  @override
  String get metadataBadgeHumanMade => 'Gawa ng Tao';

  @override
  String get metadataSoundsLabel => 'Mga Tunog';

  @override
  String get metadataLinksLabel => 'Mga Link';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'Link sticker, binubuksan ang $url';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'Playlist sticker, binubuksan ang $title';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'Challenge sticker, binubuksan ang $title';
  }

  @override
  String get videoStickerMentionSemanticLabel =>
      'Mention sticker, binubuksan ang profile';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'Hashtag sticker, binubuksan ang #$hashtag';
  }

  @override
  String get videoStickerSoundSemanticLabel =>
      'Sound sticker, binubuksan ang sound';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return 'Location sticker, binubuksan ang $place sa mapa';
  }

  @override
  String get videoStickerCountdownSemanticLabel =>
      'Countdown sticker, nagse-set ng reminder';

  @override
  String get videoStickerReplySemanticLabel =>
      'Reply sticker, binubuksan ang sinasagot ng video na ito';

  @override
  String get videoStickerCrewSemanticLabel =>
      'Crew sticker, ipinapakita kung sino ang nasa video na ito';

  @override
  String get videoStickerCrewSheetTitle => 'Nasa video na ito';

  @override
  String get videoStickerCrewSheetEmpty => 'Walang maipapakita rito.';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count araw',
      one: '$count araw',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet =>
      'Na-set na ang reminder. Sasabihan ka namin pag oras na.';

  @override
  String get videoStickerCountdownReminderRemoved => 'Tinanggal ang reminder.';

  @override
  String get videoStickerCountdownOver => 'Tapos na ang countdown na ito.';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'I-on ang notifications para sa Divine para makuha ang reminder.';

  @override
  String get videoStickerCountdownReminderBody =>
      'Oras na! Kakatapos lang ng countdown na na-save mo.';

  @override
  String get videoStickerRsvpButton => 'Sasama ako';

  @override
  String get videoStickerRsvpGoingButton => 'Kasama ka';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ang sasama',
      one: '$count ang sasama',
      zero: 'Mauna ka na',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count ang sasama';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return 'Sasama ako: $title';
  }

  @override
  String get videoStickerRsvpSignIn => 'Mag-sign in para sabihing sasama ka.';

  @override
  String get videoStickerRsvpUnavailable =>
      'Hindi available sa account mo ang pagsali sa mga event.';

  @override
  String get videoStickerRsvpFailed => 'Hindi naipadala. Subukan ulit.';

  @override
  String get videoStickerRsvpJoined =>
      'Kasama ka na! Ire-remind ka namin pag nagsimula na.';

  @override
  String get videoStickerRsvpReminderBody =>
      'Magsisimula na. Sinabi mong sasama ka.';

  @override
  String get videoStickerQuizRightAnswer => 'Tamang sagot';

  @override
  String get videoStickerQuizWrongAnswer => 'Maling sagot';

  @override
  String get videoStickerPollSignInToVote => 'Mag-sign in para bumoto.';

  @override
  String get videoStickerPollNotReady =>
      'Kumokonekta pa. Subukan ulit maya-maya.';

  @override
  String get videoStickerPollVoteFailed =>
      'Hindi naipadala ang boto mo. Subukan ulit.';

  @override
  String get videoStickerPollVotesArePublic =>
      'Public ang mga boto. Makikita ng kahit sino ang pinili mo.';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count boto',
      one: '$count boto',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => 'I-tap para sumagot';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return 'Sagutin: $question';
  }

  @override
  String get videoStickerAddYoursButton => 'Ikaw naman';

  @override
  String get videoStickerAddYoursWatchSeries => 'Panoorin ang series';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'Panoorin ang series: $prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return 'Ep $episode ng $total';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return 'Series $seriesName, episode $episode ng $total';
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
  String get seriesStripLabel => 'Mga episode';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return 'Episode $episode, napanood na';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return 'Episode $episode, nagpe-play';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return 'Episode $episode, hindi pa napapanood';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return 'Episode $episode, bago';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return 'Episode $episode, hindi available';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted episode',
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
  String get seriesSheetSeriesPage => 'Page ng series';

  @override
  String get seriesSheetPlaying => 'Nagpe-play';

  @override
  String get seriesSheetNew => 'Bago';

  @override
  String get seriesStripShowAllEpisodes => 'Ipakita ang lahat ng episode';

  @override
  String seriesStartNudgeMessage(String episode) {
    return 'Tatalon ka sa Ep $episode?';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return 'Simulan sa Ep $first';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return 'Ma-notify kapag lumabas na ang episode $episode';
  }

  @override
  String get seriesNotifyBellSubscribed =>
      'Sasabihan ka namin kapag may lumabas na bagong episode.';

  @override
  String get seriesShelfTitle => 'Mga series';

  @override
  String get seriesShelfSeeAll => 'Tingnan lahat';

  @override
  String seriesShelfProgress(String episode, String total) {
    return 'Hanggang Ep $episode ng $total';
  }

  @override
  String get seriesShelfEmpty => 'Wala pang series';

  @override
  String get exploreTabSeries => 'Mga series';

  @override
  String get seriesDiscoveryEmptyTitle => 'Wala pang series';

  @override
  String get seriesDiscoveryEmptyBody =>
      'Kapag nagsimulang mag-post ng episodes ang mga creator, lalabas dito ang series nila.';

  @override
  String get seriesDiscoveryErrorTitle => 'Hindi ma-load ang mga series';

  @override
  String get seriesDiscoveryErrorBody =>
      'I-check ang connection mo at subukan ulit.';

  @override
  String get seriesDiscoveryRetry => 'Subukan ulit';

  @override
  String get seriesDiscoveryLoadingLabel => 'Naglo-load ng mga series';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return 'Episode $episode, susunod';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status: $title';
  }

  @override
  String get videoSeriesNotCreated =>
      'Hindi nagawa ang series mo. I-check ang connection mo at subukan ulit.';

  @override
  String get videoSeriesPartTooShort =>
      'Bago mag-post, gawing hindi bababa sa kalahating segundo ang bawat episode.';

  @override
  String get videoSeriesScheduled =>
      'Agad na lumalabas ang 60s Series, kaya hindi ito puwedeng may oras ng post. Gawing “Ngayon” ang oras ng post.';

  @override
  String get videoMetadataSeriesLabel => 'Series';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'Pumili ng series';

  @override
  String get videoMetadataSeriesNone => 'Wala';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · ipo-post bilang Ep $episode';
  }

  @override
  String get videoMetadataSeriesUnnamed => 'Series na walang pamagat';

  @override
  String get videoSeriesPickerTitle => 'Idagdag sa series';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count na episode',
      one: '$count episode',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'magiging Ep $episode ang video na ito';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return 'magiging Ep $episode';
  }

  @override
  String get videoSeriesPickerNoSeries => 'Walang series';

  @override
  String get seriesAddEpisodesAction => 'Magdagdag ng episode';

  @override
  String get seriesAddEpisodesHint =>
      'I-tap ang mga video ayon sa pagkakasunod na gusto mong i-play.';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Magdagdag ng $count na episode',
      one: 'Magdagdag ng $count episode',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nadagdag ang $count na episode',
      one: 'Nadagdag ang $count episode',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hindi naidagdag ang $count na video. Subukan ulit.',
      one: 'Hindi naidagdag ang $count video. Subukan ulit.',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => 'Wala nang ibang video na maidadagdag';

  @override
  String get seriesCreateNext => 'Susunod';

  @override
  String get seriesCreateSkip => 'Laktawan';

  @override
  String get seriesCreateEmptyTitle => 'Magdagdag ng mga episode mamaya?';

  @override
  String get seriesCreateEmptyBody =>
      'Hindi lalabas ang mga walang lamang series sa Tuklasin o sa pampublikong profile mo. Mabubuksan ang mga ito ng sinumang may link.';

  @override
  String get seriesManageEpisodesTitle => 'Pamahalaan ang mga episode';

  @override
  String get seriesManageEpisodesEmpty => 'Wala nang natitirang episode';

  @override
  String get seriesManageEpisodesSuccess => 'Na-update ang mga episode';

  @override
  String get seriesManageEpisodesFailure =>
      'Hindi ma-save ang mga pagbabago mo. Subukan ulit.';

  @override
  String seriesEpisodePosted(String date) {
    return 'Na-post noong $date';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return 'Alisin ang episode $episode';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return 'Alisin ang episode $episode?';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody =>
      'Aalis ito sa series kapag nag-save ka. Hindi nito mabubura ang video.';

  @override
  String get seriesRemoveEpisodeConfirmButton => 'Alisin';

  @override
  String get seriesMoveEpisodesTitle => 'Ilipat sa series na ito?';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Episode ng ibang series ang $count na video. Maaalis ang mga ito doon.',
      one: 'Episode ng ibang series ang $count video. Maaalis ito doon.',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => 'Ilipat';

  @override
  String get videoSeriesNewSeries => 'Bagong series';

  @override
  String get videoSeriesNameLabel => 'Pangalan ng series';

  @override
  String get videoSeriesEpisodeTagsLabel => 'Mga tag ng episode';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      'Magsisimula ang mga bagong episode sa mga tag na ito. Puwede mo pa rin silang palitan sa bawat post.';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ang sumali',
      one: '$count ang sumali',
      zero: 'Mauna ka na',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count ang sumali';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel =>
      'Tingnan kung sino ang sumali';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'Ikaw naman: $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reply',
      one: '$count reply',
      zero: 'Wala pang reply',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '$count reply';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Panoorin ang $count video reply',
      one: 'Panoorin ang $count video reply',
      zero: 'Mga video reply, wala pa',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return 'Panoorin ang $count video reply';
  }

  @override
  String get videoStickerQuestionSignIn => 'Mag-sign in para sumagot.';

  @override
  String get videoStickerQuestionUnavailable =>
      'Hindi available sa account mo ang pagsagot sa mga tanong.';

  @override
  String get videoStickerQuestionAnswerTitle => 'Sumagot';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'Sagot mo';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return 'Si $name lang ang makakakita ng sagot mo. Puwede nila itong i-share sa isang video, nang wala ang pangalan mo.';
  }

  @override
  String get videoStickerQuestionAnswerSend => 'Ipadala';

  @override
  String get videoStickerQuestionAnswerSent => 'Naipadala ang sagot.';

  @override
  String get videoStickerQuestionAnswerTooLong =>
      'Masyadong mahaba ang sagot para maipadala.';

  @override
  String get videoStickerQuestionAnswerFailed =>
      'Hindi naipadala ang sagot mo. Subukan ulit.';

  @override
  String get videoStickerAddYoursSignIn => 'Mag-sign in para sumali.';

  @override
  String get videoStickerRepliesManageTitle => 'Mga video reply';

  @override
  String get videoStickerRepliesEmpty => 'Wala pang video reply.';

  @override
  String get videoStickerRepliesLoadFailed => 'Hindi ma-load ang mga reply.';

  @override
  String get videoStickerRepliesRetry => 'Subukan ulit';

  @override
  String get videoStickerRepliesPin => 'I-pin';

  @override
  String get videoStickerRepliesUnpin => 'I-unpin';

  @override
  String get videoStickerRepliesHide => 'Itago';

  @override
  String get videoStickerRepliesShow => 'Ipakita';

  @override
  String get videoStickerRepliesPinned => 'Naka-pin';

  @override
  String get videoStickerRepliesHidden => 'Nakatago';

  @override
  String get videoStickerRepliesSaveFailed => 'Hindi nai-save. Subukan ulit.';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return 'Panoorin ang reply ni $name';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'Bubuksan ang link na ito sa labas ng Divine. Tingnan muna ang address bago ka tumuloy.';

  @override
  String get metadataOriginalSound => 'Orihinal na sound';

  @override
  String get metadataVerificationLabel => 'Beripikasyon';

  @override
  String get metadataDeviceAttestation => 'Device attestation';

  @override
  String get metadataPgpSignature => 'PGP signature';

  @override
  String get metadataC2paCredentials => 'C2PA Content Credentials';

  @override
  String get metadataProofManifest => 'Proof manifest';

  @override
  String get metadataVerificationInfoTooltip =>
      'Ano ang ibig sabihin ng mga pagsusuring ito?';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle =>
      'Ang ibig sabihin ng mga pagsusuring ito';

  @override
  String get metadataVerificationInfoIntro =>
      'Ang tsek ay nangangahulugang pumasa sa pagsusuri ang bahaging iyon ng patunay.';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'Maaaring ipakita ng isang wastong device attestation na ang totoong Divine app ang humawak sa file na ito. Hindi nito ipinapakita kung paano kinunan ang video.';

  @override
  String get metadataVerificationInfoPgpSignature =>
      'Nakakatulong ang wastong lagdang PGP na matiyak na hindi nagbago ang natapos na video mula nang lagdaan ito.';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      'Isang industry-standard na tala ng pinagmulan na dala mismo ng file — kaya kayang suriin ito ng ibang app bukod sa Divine.';

  @override
  String get metadataVerificationInfoProofManifest =>
      'Ang ProofMode record na na-publish kasama ng video: ang fingerprint ng file at ang mga patunay na kasama nito.';

  @override
  String get metadataVerificationInfoFootnote =>
      'Kapag walang tsek, hindi namin nakumpirma ang bahaging iyon. Hindi ibig sabihin na peke ang video.';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return 'Matuto pa sa $url';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check: pumasa';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check: hindi nakumpirma';
  }

  @override
  String get metadataCreatorLabel => 'Creator';

  @override
  String get metadataCollaboratorsLabel => 'Mga Collaborator';

  @override
  String get metadataInspiredByLabel => 'Inspirasyon mula kay';

  @override
  String get metadataRepostedByLabel => 'Na-repost ni';

  @override
  String get metadataInListsLabel => 'Nasa mga list';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count pa',
      one: '+$count pa',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'Tingnan lahat';

  @override
  String get videoListsTitle => 'Mga list na may video na ito';

  @override
  String get videoListsEmpty => 'Walang nahanap na pampublikong list';

  @override
  String get videoListsIncomplete =>
      'Ipinapakita ang mga list na pinakahuling na-update.';

  @override
  String metadataMoreReposters(int count) {
    return '+$count pa';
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
  String get metadataLikesLabel => 'Mga Like';

  @override
  String get metadataCommentsLabel => 'Mga Komento';

  @override
  String get metadataRepostsLabel => 'Mga Repost';

  @override
  String get metadataVineStatsLabel => 'Sa Vine';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops loop · $likes like · $comments komento · $reposts repost';
  }

  @override
  String get metadataDivineStatsLabel => 'Sa Divine';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views panonood · $likes like · $comments komento · $reposts repost';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes like · $comments komento · $reposts repost';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return 'Na-post noong $date';
  }

  @override
  String get devOptionsTitle => 'Mga opsyon para sa developer';

  @override
  String get devOptionsDisableDeveloperMode => 'I-disable ang Developer Mode';

  @override
  String get devOptionsDisableDeveloperModeSubtitle =>
      'Itago ang developer options mula sa settings';

  @override
  String get devOptionsDisableDeveloperModeToast =>
      'Na-disable ang developer mode';

  @override
  String get devOptionsShorebirdTitle => 'Mga patch ng Shorebird';

  @override
  String get devOptionsShorebirdPatchLabel => 'Kasalukuyang patch';

  @override
  String get devOptionsShorebirdNoPatch => 'Walang naka-install na patch';

  @override
  String get devOptionsShorebirdUnavailable =>
      'Hindi available sa build na ito';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'Gumagana lang ang mga patch sa build na ginawa gamit ang shorebird release.';

  @override
  String get devOptionsShorebirdLoading => 'Binabasa ang status ng patch…';

  @override
  String get devOptionsShorebirdNotChecked =>
      'Hindi pa nasusuri ang staging track.';

  @override
  String get devOptionsShorebirdCheck => 'Suriin ang staging track';

  @override
  String get devOptionsShorebirdApply => 'Ilapat ang staging patch';

  @override
  String get devOptionsShorebirdUseStable => 'Bumalik sa stable na mga update';

  @override
  String get devOptionsShorebirdChecking => 'Sinusuri ang staging track…';

  @override
  String get devOptionsShorebirdUpdateAvailable =>
      'May staging patch na handang ilapat.';

  @override
  String get devOptionsShorebirdUpToDate =>
      'Walang staging patch para sa release na ito.';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'Na-download na. I-restart ang app para i-load ito.';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'Handa na ang rollback. I-restart para bumalik sa base release.';

  @override
  String get devOptionsShorebirdApplying => 'Nagda-download at nag-i-install…';

  @override
  String get devOptionsShorebirdApplied =>
      'Naka-install na. I-restart ang app para i-load ito.';

  @override
  String get devOptionsShorebirdUnchanged =>
      'Walang na-install. Suriin ang staging track at subukan ulit.';

  @override
  String get devOptionsShorebirdSelectingStableTrack =>
      'Pinipili ang stable track…';

  @override
  String get devOptionsShorebirdStableRestored =>
      'Napili ang stable track. I-restart ang app para tingnan kung may stable patch.';

  @override
  String get devOptionsShorebirdFailure =>
      'Hindi gumana. Tingnan ang mga log para sa detalye.';

  @override
  String get devOptionsPageLoadTimes => 'Mga Oras ng Page Load';

  @override
  String get devOptionsNoPageLoads =>
      'Wala pang naitalang page load.\nMag-navigate sa app para makita ang timing data.';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return 'Visible: ${visibleMs}ms  |  Data: ${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => 'Pinakamabagal na Screen';

  @override
  String get devOptionsVideoPlaybackFormat => 'Format ng video playback';

  @override
  String get devOptionsSwitchEnvironmentTitle => 'Magpalit ng Environment?';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return 'Lipat sa $envName?\n\nIki-clear nito ang cached video data at magkokonekta sa bagong relay.';
  }

  @override
  String get devOptionsCancel => 'Kanselahin';

  @override
  String get devOptionsSwitch => 'Magpalit';

  @override
  String devOptionsSwitchedTo(String envName) {
    return 'Lumipat sa $envName';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return 'Lumipat sa $formatName — na-clear ang cache';
  }

  @override
  String get featureFlagTitle => 'Mga Feature Flag';

  @override
  String get featureFlagResetAllTooltip => 'I-reset lahat ng flag sa default';

  @override
  String get featureFlagError => 'Error';

  @override
  String get relaySettingsTitle => 'Mga Relay';

  @override
  String get relaySettingsInfoTitle =>
      'Open system ang Divine - ikaw ang may kontrol sa mga koneksyon mo';

  @override
  String get relaySettingsInfoDescription =>
      'Ang mga relay na ito ay namamahagi ng iyong content sa decentralized na Nostr network. Maaari kang magdagdag o magtanggal ng relay ayon sa gusto mo.';

  @override
  String get relaySettingsLearnMoreNostr => 'Alamin pa ang tungkol sa Nostr →';

  @override
  String get relaySettingsFindPublicRelays =>
      'Maghanap ng public relay sa nostr.co.uk →';

  @override
  String get relaySettingsAppNotFunctional => 'Hindi Gumagana ang App';

  @override
  String get relaySettingsRequiresRelay =>
      'Nangangailangan ang Divine ng kahit isang relay para mag-load ng video, mag-post ng content, at mag-sync ng data.';

  @override
  String get relaySettingsRestoreDefaultRelay => 'Ibalik ang Default Relay';

  @override
  String get relaySettingsAddCustomRelay => 'Magdagdag ng Custom Relay';

  @override
  String get relaySettingsAddRelay => 'Magdagdag ng Relay';

  @override
  String get relaySettingsRetry => 'Subukan ulit';

  @override
  String get relaySettingsNoStats => 'Wala pang available na statistics';

  @override
  String get relaySettingsConnection => 'Koneksyon';

  @override
  String get relaySettingsConnected => 'Konektado';

  @override
  String get relaySettingsDisconnected => 'Hindi Konektado';

  @override
  String get relaySettingsSessionDuration => 'Tagal ng Session';

  @override
  String get relaySettingsLastConnected => 'Huling Konektado';

  @override
  String get relaySettingsDisconnectedLabel => 'Hindi Konektado';

  @override
  String get relaySettingsReason => 'Dahilan';

  @override
  String get relaySettingsActiveSubscriptions => 'Mga Active na Subscription';

  @override
  String get relaySettingsTotalSubscriptions => 'Kabuuang Subscription';

  @override
  String get relaySettingsEventsReceived => 'Mga Event na Natanggap';

  @override
  String get relaySettingsEventsSent => 'Mga Event na Naipadala';

  @override
  String get relaySettingsRequestsThisSession =>
      'Mga Request sa Session na Ito';

  @override
  String get relaySettingsFailedRequests => 'Mga Bigong Request';

  @override
  String get relaySettingsLoadingRelayInfo =>
      'Naglo-load ng impormasyon ng relay...';

  @override
  String get relaySettingsAboutRelay => 'Tungkol sa Relay';

  @override
  String get relaySettingsSupportedNips => 'Mga Suportadong NIP';

  @override
  String get relaySettingsSoftware => 'Software';

  @override
  String get relaySettingsViewWebsite => 'Tingnan ang Website';

  @override
  String get relaySettingsRemoveRelayTitle => 'Alisin ang Relay?';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return 'Sigurado ka bang gusto mong alisin ang relay na ito?\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle =>
      'Alisin ang relay ng Divine?';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'Kapag inalis mo ang relay ng Divine, hihina ang karanasan mo sa app. Baka maging hindi maaasahan ang video, pag-post, at pag-sync. Para lang ito sa mga sanay nang gumamit ng Nostr.\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'Alisin ang relay';

  @override
  String get relaySettingsCancel => 'Kanselahin';

  @override
  String get relaySettingsRemove => 'Alisin';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'Inalis ang relay: $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay => 'Hindi naalis ang relay';

  @override
  String get relaySettingsForcingReconnection =>
      'Pinipilit ang muling pagkonekta sa relay...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    return 'Nakakonekta sa $count relay!';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      'Hindi nakakonekta sa mga relay. Pakitsek ang iyong network connection.';

  @override
  String get relaySettingsStillConnecting =>
      'Kumokonekta pa rin sa mga relay. Sandali lang.';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'Naka-save sa device na ito. Isi-sync namin ito sa account mo kapag gumana ulit ang publishing.';

  @override
  String get relaySettingsAddRelayTitle => 'Magdagdag ng Relay';

  @override
  String get relaySettingsAddRelayPrompt =>
      'Ilagay ang WebSocket URL ng relay na gusto mong idagdag:';

  @override
  String get relaySettingsBrowsePublicRelays =>
      'I-browse ang mga public relay sa nostr.co.uk';

  @override
  String get relaySettingsAdd => 'Idagdag';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'Naidagdag na relay: $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'Hindi naidagdag ang relay. Pakitsek ang URL at subukan ulit.';

  @override
  String get relaySettingsInvalidUrl =>
      'Ang URL ng relay ay dapat magsimula sa wss:// o ws://';

  @override
  String get relaySettingsInsecureUrl =>
      'Dapat gumamit ng wss:// ang relay URL (pinapayagan lang ang ws:// para sa localhost)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return 'Naibalik ang default na relay: $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      'Hindi naibalik ang default na relay. Pakitsek ang iyong network connection.';

  @override
  String get relaySettingsCouldNotOpenBrowser => 'Hindi mabuksan ang browser';

  @override
  String get relaySettingsFailedToOpenLink => 'Hindi mabuksan ang link';

  @override
  String get relaySettingsExternalRelay => 'Panlabas na relay';

  @override
  String get relaySettingsNotConnected => 'Hindi konektado';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return 'Nadiskonek $duration na ang nakalipas';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    return '$count subs';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '$count events';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return '$duration na ang nakalipas';
  }

  @override
  String get nostrSettingsIntro =>
      'Gumagamit ang Divine ng Nostr protocol para sa decentralized publishing. Naka-host sa mga napili mong relay ang content mo, at ang mga key mo ang iyong identity.';

  @override
  String get nostrSettingsSectionNetwork => 'Network';

  @override
  String get nostrSettingsSectionAccount => 'Account';

  @override
  String get nostrSettingsSectionDangerZone => 'Mapanganib na bahagi';

  @override
  String get nostrSettingsRelays => 'Mga Relay';

  @override
  String get nostrSettingsRelaysSubtitle =>
      'I-manage ang mga Nostr relay connection';

  @override
  String get nostrSettingsRelayDiagnostics => 'Relay Diagnostics';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle =>
      'I-debug ang relay connectivity at network issues';

  @override
  String get nostrSettingsMediaServers => 'Mga Media Server';

  @override
  String get nostrSettingsMediaServersSubtitle =>
      'I-configure ang mga Blossom upload server';

  @override
  String get settingsDeveloperOptions => 'Mga opsyon para sa developer';

  @override
  String get settingsDeveloperOptionsSubtitle =>
      'Environment switcher at debug settings';

  @override
  String get nostrSettingsKeyManagement => 'Pamamahala ng key';

  @override
  String get nostrSettingsKeyManagementSubtitle =>
      'I-export, i-backup, at i-restore ang iyong Nostr keys';

  @override
  String get nostrSettingsClientAttribution => 'Pagkilala sa kliyente';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      'Maglagay ng Divine client tag sa mga event na pina-publish mo para maituro ito nang tama ng ibang Nostr apps. Kung wala ito, mas magaan ang timbang ng mga report mong pinapadala kapag sinusuri ng mga moderator namin. Hindi lumalabas sa Tuklasin ang mga list na sine-save mo nang wala ito.';

  @override
  String get nostrSettingsMoveAccount => 'Ilipat ang account mo';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'I-download ang archive mo at ilipat ang mga post at video mo sa ibang relay o media server.';

  @override
  String get nostrSettingsRemoveKeys => 'Alisin ang mga Key sa Device';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'Burahin ang private key mo sa device na ito lang. Mananatili ang content mo sa mga relay, pero kakailanganin mo ang nsec backup mo para ma-access ulit ang account mo.';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'Hindi naalis ang account na ito sa device na ito. Subukan ulit.';

  @override
  String get nostrSettingsDeleteAccount => 'Burahin ang Account at Data';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'Nagpapadala ng mga deletion request para sa content mo at nila-log out ka sa device na ito. Ang mga relay, client, search index, at iba pang naka-log in na device ay maaaring may kopya pa rin.';

  @override
  String get relayDiagnosticTitle => 'Mga Relay Diagnostic';

  @override
  String get relayDiagnosticRefreshTooltip => 'I-refresh ang diagnostics';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return 'Huling refresh: $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'Status ng Relay';

  @override
  String get relayDiagnosticInitialized => 'Na-initialize na';

  @override
  String get relayDiagnosticReady => 'Handa na';

  @override
  String get relayDiagnosticNotInitialized => 'Hindi pa na-initialize';

  @override
  String get relayDiagnosticDatabaseEvents => 'Mga Database Event';

  @override
  String get relayDiagnosticActiveSubscriptions => 'Mga Aktibong Subscription';

  @override
  String get relayDiagnosticExternalRelays => 'Mga Panlabas na Relay';

  @override
  String get relayDiagnosticConfigured => 'Naka-configure';

  @override
  String relayDiagnosticRelayCount(int count) {
    return '$count relay';
  }

  @override
  String get relayDiagnosticConnectedLabel => 'Nakakonekta';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => 'Mga Video Event';

  @override
  String get relayDiagnosticHomeFeed => 'Home Feed';

  @override
  String relayDiagnosticVideosCount(int count) {
    return '$count video';
  }

  @override
  String get relayDiagnosticDiscovery => 'Discovery';

  @override
  String get relayDiagnosticLoading => 'Naglo-load';

  @override
  String get relayDiagnosticYes => 'Oo';

  @override
  String get relayDiagnosticNo => 'Hindi';

  @override
  String get relayDiagnosticTestDirectQuery => 'Subukan ang Direct Query';

  @override
  String get relayDiagnosticNetworkConnectivity => 'Koneksyon sa network';

  @override
  String get relayDiagnosticRunNetworkTest => 'Patakbuhin ang Network Test';

  @override
  String get relayDiagnosticBlossomServer => 'Blossom Server';

  @override
  String get relayDiagnosticTestAllEndpoints => 'Subukan Lahat ng Endpoint';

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
  String get relayDiagnosticSummary => 'Buod';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount OK (avg ${avgMs}ms)';
  }

  @override
  String get relayDiagnosticRetestAll => 'Subukang Muli Lahat';

  @override
  String get relayDiagnosticRetrying => 'Sinusubukang muli...';

  @override
  String get relayDiagnosticRetryConnection => 'Subukang Muli ang Connection';

  @override
  String get relayDiagnosticTroubleshooting => 'Pag-troubleshoot';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• Berdeng status = Nakakonekta at gumagana\n• Pulang status = Nabigo ang connection\n• Kung nabigo ang network test, tsek ang internet connection\n• Kung naka-configure ang mga relay pero hindi konektado, i-tap ang \"Subukang Muli ang Connection\"\n• Mag-screenshot ng screen na ito para sa debugging';

  @override
  String get relayDiagnosticAllEndpointsHealthy =>
      'Lahat ng REST endpoint ay malusog!';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      'May ilang REST endpoint na nabigo - tingnan ang detalye sa itaas';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    return 'Nakahanap ng $count video event sa database';
  }

  @override
  String get relayDiagnosticQueryFailed => 'Nabigo ang query. Subukan ulit.';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    return 'Nakakonekta sa $count relay!';
  }

  @override
  String get relayDiagnosticFailedToConnect =>
      'Hindi nakakonekta sa kahit anong relay';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      'Nabigo ang muling pagkonekta. Subukan ulit.';

  @override
  String get relayDiagnosticConnectedAuthenticated =>
      'Nakakonekta at Authenticated';

  @override
  String get relayDiagnosticConnectedOnly => 'Nakakonekta';

  @override
  String get relayDiagnosticNotConnected => 'Hindi nakakonekta';

  @override
  String get relayDiagnosticNoRelaysConfigured =>
      'Walang naka-configure na relay';

  @override
  String get relayDiagnosticFailed => 'Nabigo';

  @override
  String get notificationSettingsTitle => 'Mga Notification';

  @override
  String get notificationSettingsResetTooltip => 'I-reset sa default';

  @override
  String get notificationSettingsDelivery => 'Paghahatid';

  @override
  String get notificationSettingsDeliveryInstant => 'Agad';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      'Bawat notification, sa mismong sandaling mangyari';

  @override
  String get notificationSettingsDeliverySummarized => 'Buod';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      'Mas kaunting ping: pinagsasama namin ang mga like at repost at tahimik kami sa gabi';

  @override
  String get notificationSettingsTypes => 'Mga Uri ng Notification';

  @override
  String get notificationSettingsLikes => 'Mga Like';

  @override
  String get notificationSettingsLikesSubtitle =>
      'Kapag may nag-like sa iyong mga video';

  @override
  String get notificationSettingsComments => 'Mga Comment';

  @override
  String get notificationSettingsCommentsSubtitle =>
      'Kapag may nag-comment sa iyong mga video';

  @override
  String get notificationSettingsFollows => 'Mga Follow';

  @override
  String get notificationSettingsFollowsSubtitle =>
      'Kapag may nag-follow sa iyo';

  @override
  String get notificationSettingsMentions => 'Mga Mention';

  @override
  String get notificationSettingsMentionsSubtitle => 'Kapag na-mention ka';

  @override
  String get notificationSettingsReposts => 'Mga Repost';

  @override
  String get notificationSettingsRepostsSubtitle =>
      'Kapag may nag-repost ng iyong mga video';

  @override
  String get notificationSettingsNewPosts => 'Mga Bagong Vine';

  @override
  String get notificationSettingsNewPostsSubtitle =>
      'Kapag nag-post ang taong binabantayan mo';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle =>
      'Ipakita ang activity ng bagong post sa Lock Screen';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      'Views, likes at comments sa unang oras ng post mo';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'Naka-off ang Live Activities para sa Divine sa Mga Setting ng iPhone';

  @override
  String get notificationSettingsActions => 'Mga Aksyon';

  @override
  String get notificationSettingsMarkAllAsRead =>
      'Markahang Lahat Bilang Nabasa';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle =>
      'Markahan lahat ng notification bilang nabasa na';

  @override
  String get notificationSettingsAllMarkedAsRead =>
      'Lahat ng notification ay namarkahan bilang nabasa';

  @override
  String get notificationSettingsMarkAllAsReadFailed =>
      'Hindi nagawang markahan lahat bilang nabasa';

  @override
  String get notificationSettingsResetToDefaults =>
      'Naibalik ang mga setting sa default';

  @override
  String get notificationSettingsAbout => 'Tungkol sa Mga Notification';

  @override
  String get notificationSettingsAboutDescription =>
      'Ang mga notification ay pinapagana ng Nostr protocol. Ang real-time na update ay nakadepende sa iyong koneksyon sa mga Nostr relay. May ilang notification na maaaring ma-delay.';

  @override
  String get safetySettingsShowDivineHostedOnly =>
      'Ipakita lang ang mga video na naka-host sa Divine';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      'Itago ang mga video na galing sa ibang media host';

  @override
  String get safetySettingsModeration => 'Moderasyon';

  @override
  String get safetySettingsBlockedUsers => 'Mga na-block na user';

  @override
  String get safetySettingsAgeVerification => 'Beripikasyon ng edad';

  @override
  String get safetySettingsAgeConfirmation =>
      'Kinukumpirma ko na ako ay 18 taong gulang o mas matanda';

  @override
  String get safetySettingsAgeRequired =>
      'Kailangan para makita ang adult content';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'Ina-unlock ang mga filter para sa alak, tabako, droga, mura, at sugal. Pinamamahalaan ang mga setting ng NSFW content sa divine.video.';

  @override
  String get safetySettingsAgeLockedForMinor => 'Naka-lock para sa account mo';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'Hindi pa kumpirmado ang account mo, kaya naka-hold muna ang setting na ito.';

  @override
  String get safetySettingsAgeCheckTryAgain => 'Subukan ulit';

  @override
  String get safetySettingsAgeCheckInProgress => 'Sinusuri...';

  @override
  String get safetySettingsAgeCheckFailed =>
      'Hindi ma-check ang account mo ngayon. Subukan ulit mamaya.';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle =>
      'Opisyal na moderation service (naka-on bilang default)';

  @override
  String get safetySettingsPeopleIFollow => 'Mga taong fino-follow ko';

  @override
  String get safetySettingsPeopleIFollowSubtitle =>
      'Mag-subscribe sa mga label mula sa mga taong fino-follow mo';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler => 'Magdagdag ng Custom Labeler';

  @override
  String get safetySettingsAddCustomLabelerHint => 'Ilagay ang npub...';

  @override
  String get safetySettingsAddCustomLabelerListTitle =>
      'Magdagdag ng custom labeler';

  @override
  String get safetySettingsRemoveLabeler => 'Alisin ang labeler';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle =>
      'Ilagay ang npub address';

  @override
  String get safetySettingsNoBlockedUsers => 'Walang na-block na user';

  @override
  String get safetySettingsUnblock => 'I-unblock';

  @override
  String get safetySettingsUserUnblocked => 'Na-unblock ang user';

  @override
  String get safetySettingsCancel => 'Kanselahin';

  @override
  String get safetySettingsAdd => 'Idagdag';

  @override
  String get analyticsTitle => 'Creator Analytics';

  @override
  String get analyticsDiagnosticsTooltip => 'Diagnostics';

  @override
  String get analyticsDiagnosticsSemanticLabel => 'I-toggle ang diagnostics';

  @override
  String get analyticsRetry => 'Subukan Ulit';

  @override
  String get analyticsUnableToLoad => 'Hindi na-load ang analytics.';

  @override
  String get analyticsServerUnavailable =>
      'May problema sa server ang Creator Analytics. Subukan ulit mamaya.';

  @override
  String get analyticsConnectionIssue =>
      'Hindi makakonekta ang Creator Analytics. Tingnan ang koneksyon mo at subukan ulit.';

  @override
  String get analyticsSignInRequired =>
      'Mag-sign in para makita ang creator analytics.';

  @override
  String get analyticsViewDataUnavailable =>
      'Hindi makuha ngayon ang views mula sa relay para sa mga post na ito. Tama pa rin ang metrics ng like, comment, at repost.';

  @override
  String get analyticsViewDataTitle => 'Data ng views';

  @override
  String get analyticsOlderVideosMissing =>
      'Mga pinakabagong video mo lang ang binilang dito. Hindi na-load ang mga mas luma.';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return 'Na-update $time • Ginagamit ng mga score ang likes, comments, reposts, at views/loops mula sa Funnelcake kapag available.';
  }

  @override
  String get analyticsVideos => 'Mga Video';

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
  String get analyticsViews => 'Mga View';

  @override
  String get analyticsUniqueViewers => 'Natatanging manonood';

  @override
  String get analyticsInteractions => 'Mga Interaction';

  @override
  String get analyticsEngagement => 'Engagement';

  @override
  String get analyticsFollowers => 'Mga Follower';

  @override
  String get analyticsAvgPerPost => 'Avg/Post';

  @override
  String get analyticsInteractionMix => 'Halo ng interaksyon';

  @override
  String get analyticsLikes => 'Mga Like';

  @override
  String get analyticsComments => 'Mga Comment';

  @override
  String get analyticsReposts => 'Mga Repost';

  @override
  String get analyticsPerformanceHighlights => 'Mga Performance Highlight';

  @override
  String get analyticsMostViewed => 'Pinakamaraming napanood';

  @override
  String get analyticsMostDiscussed => 'Pinakamaraming napag-usapan';

  @override
  String get analyticsMostReposted => 'Pinakamaraming na-repost';

  @override
  String get analyticsNoVideosYet => 'Wala pang video';

  @override
  String get analyticsViewDataUnavailableShort =>
      'Hindi available ang view data';

  @override
  String analyticsViewsCount(int countValue, String count) {
    return '$count views';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    return '$count komento';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '$count reposts';
  }

  @override
  String get analyticsTopContent => 'Nangungunang content';

  @override
  String get analyticsPublishPrompt =>
      'Mag-publish ng ilang video para makita ang ranking.';

  @override
  String get analyticsYourSounds => 'Mga Sound Mo';

  @override
  String get analyticsYourSoundsExplainer =>
      'Mga video na gumagamit ng bawat sound mo, all time. Pinakaginagamit ang nauuna.';

  @override
  String get analyticsYourSoundsEmpty =>
      'Wala pang sound. Mag-upload ng isa o gawing available for reuse ang audio mo, tapos panoorin kung gaano kalayo ito aabot.';

  @override
  String get analyticsEngagementRateExplainer =>
      'Right-side % = Engagement Rate (interactions na hinati sa views).';

  @override
  String get analyticsEngagementRateNoViews =>
      'Kailangan ng Engagement Rate ng view data; lalabas N/A ang values hangga\'t hindi available ang views.';

  @override
  String get analyticsEngagementLabel => 'Engagement';

  @override
  String get analyticsViewsUnavailable => 'hindi available ang views';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '$count interaksyon';
  }

  @override
  String get analyticsPostAnalytics => 'Analytics ng post';

  @override
  String get analyticsOpenPost => 'Buksan ang Post';

  @override
  String get analyticsStatsOnTheirWay => 'Paparating na ang stats';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Wala pang views · $minutes min nang live',
      one: 'Wala pang views · $minutes min nang live',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats =>
      'Hindi namin mahanap ang stats para sa post na ito';

  @override
  String get analyticsViewPost => 'Tingnan ang post';

  @override
  String get analyticsStopLiveActivity => 'Ihinto ang activity sa Lock Screen';

  @override
  String get analyticsRecentDailyInteractions =>
      'Kamakailang Pang-araw-araw na Interaction';

  @override
  String get analyticsNoActivityYet => 'Wala pang aktibidad sa range na ito.';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'Interactions = likes + comments + reposts ayon sa petsa ng post.';

  @override
  String get analyticsDailyBarExplainer =>
      'Ang haba ng bar ay base sa pinakamataas na araw mo sa window na ito.';

  @override
  String get analyticsAudienceSnapshot => 'Snapshot ng audience';

  @override
  String analyticsFollowersCount(String count) {
    return 'Mga follower: $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return 'Fino-follow: $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'Lalabas ang audience source/geo/time breakdown habang nagdadagdag ang Funnelcake ng mga audience analytics endpoint.';

  @override
  String get analyticsSocialCountsInfoLabel =>
      'Tungkol sa bilang ng mga follower mo';

  @override
  String get analyticsSocialCountsInfoTitle =>
      'Tungkol sa bilang ng mga follower mo';

  @override
  String get analyticsFollowerCountsBody =>
      'Ipinapakita ng bilang ng mga follower mo ang mga taong sumusunod sa iyo sa Divine.';

  @override
  String get analyticsSocialCountsLearnMore => 'Matuto pa';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return 'Matuto pa sa $url';
  }

  @override
  String get analyticsRetention => 'Retention';

  @override
  String get analyticsRetentionWithViews =>
      'Lalabas ang retention curve at watch-time breakdown kapag dumating na ang per-second/per-bucket retention mula sa Funnelcake.';

  @override
  String get analyticsRetentionWithoutViews =>
      'Hindi available ang retention data hangga\'t hindi pa naibabalik ng Funnelcake ang view+watch-time analytics.';

  @override
  String get analyticsDiagnostics => 'Diagnostics';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return 'Kabuuang video: $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return 'May views: $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return 'Walang views: $count';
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
    return 'Mga source: $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return 'Mga source na pumalya: $sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => 'Gumamit ng fixture data';

  @override
  String get analyticsNa => 'Wala';

  @override
  String get authCreateNewAccount => 'Gumawa ng bagong Divine account';

  @override
  String get authCreateNewAccountShort => 'Gumawa ng bagong account';

  @override
  String get authSignInDifferentAccount =>
      'Mag-sign in gamit ang ibang account';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'Naka-link na ang key na ito sa isang Divine account. Mag-sign in gamit ang email mo para ma-recover ito.';

  @override
  String get authUseAnotherAccount => 'Gumamit ng ibang account';

  @override
  String authContinueAs(String displayName) {
    return 'Magpatuloy bilang $displayName';
  }

  @override
  String get authRecoveryDraftsOwner =>
      'Ang iyong mga draft at clip ay naka-save para sa account na ito';

  @override
  String get authRecoveryOtherAccountWarning =>
      'Ang pag-sign in dito ay magtatago ng mga draft at clip na iyon';

  @override
  String get authWatchClassicsAsGuest => 'Manood ng mga klasiko bilang bisita';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => 'Mga Tuntunin ng Serbisyo';

  @override
  String get authPrivacyPolicy => 'Patakaran sa Privacy';

  @override
  String get authTermsAnd => ', at ';

  @override
  String get authSafetyStandards => 'Mga Pamantayan sa Kaligtasan';

  @override
  String get authAmberNotInstalled => 'Hindi naka-install ang Amber app';

  @override
  String get authAmberConnectionFailed => 'Hindi nakakonekta sa Amber';

  @override
  String get authPasswordResetSent =>
      'Kung may account na umiiral sa email na iyon, naipadala na ang link para sa pag-reset ng password.';

  @override
  String get authSignInTitle => 'Mag-sign in';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authPasswordLabel => 'Password';

  @override
  String get authConfirmPasswordLabel => 'Kumpirmahin ang password';

  @override
  String get authEmailRequired => 'Kailangan ang email';

  @override
  String get authEmailInvalid => 'Pakilagay ang valid na email';

  @override
  String get authPasswordRequired => 'Kailangan ang password';

  @override
  String get authConfirmPasswordRequired => 'Pakikumpirma ang iyong password';

  @override
  String get authPasswordsDoNotMatch => 'Hindi magkatugma ang mga password';

  @override
  String get authForgotPassword => 'Nakalimutan ang password?';

  @override
  String get authImportNostrKey => 'Mag-import ng Nostr key';

  @override
  String get authConnectSignerApp => 'Kumonekta gamit ang signer app';

  @override
  String get authSignInWithAmber => 'Mag-sign in gamit ang Amber';

  @override
  String get authSignInWithBrowserExtension =>
      'Mag-sign in gamit ang browser extension';

  @override
  String get authNip07ConnectionFailed =>
      'Hindi nakakonekta sa iyong browser extension.';

  @override
  String get authNip07ExtensionNotFound =>
      'Walang nahanap na browser extension. Mag-install ng Alby, nos2x, o iba pang NIP-07 compatible na extension.';

  @override
  String get authSignInOptionsTitle => 'Mga opsyon sa pag-sign in';

  @override
  String get authInfoEmailPasswordTitle => 'Email at Password';

  @override
  String get authInfoEmailPasswordDescription =>
      'Mag-sign in gamit ang iyong Divine account. Kung nag-register ka gamit ang email at password, gamitin mo iyon dito.';

  @override
  String get authInfoImportNostrKeyDescription =>
      'May Nostr identity ka na? I-import ang iyong nsec private key mula sa ibang client.';

  @override
  String get authInfoSignerAppTitle => 'Signer App';

  @override
  String get authInfoSignerAppDescription =>
      'Kumonekta gamit ang NIP-46 compatible na remote signer tulad ng nsecBunker para sa mas mahigpit na key security.';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      'Gamitin ang Amber signer app sa Android para ligtas na pamahalaan ang iyong mga Nostr key.';

  @override
  String get authInfoBrowserExtensionTitle => 'Browser Extension';

  @override
  String get authInfoBrowserExtensionDescription =>
      'Mag-sign in gamit ang NIP-07 browser extension tulad ng Alby o nos2x. Nananatili sa extension ang iyong mga key — hindi ito nakikita ng Divine.';

  @override
  String get authSignInErrorInvalidCredentials =>
      'Mali ang email o password. Subukan ulit.';

  @override
  String get authSignInErrorEmailNotVerified =>
      'I-verify ang iyong email bago mag-sign in — tingnan ang inbox mo para sa link.';

  @override
  String get authSignInErrorInvalidEmail =>
      'Mukhang hindi iyon wastong email address.';

  @override
  String get authSignInErrorNetwork =>
      'Hindi maabot ang server. Tingnan ang iyong koneksyon at subukan ulit.';

  @override
  String get authSignInErrorGeneric => 'May nangyaring mali. Subukan ulit.';

  @override
  String get authContinueWithApple => 'Magpatuloy gamit ang Apple';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple =>
      'Magpatuloy gamit ang Google o Apple';

  @override
  String get authContinueWithGoogle => 'Magpatuloy gamit ang Google';

  @override
  String get authContinueWithNostr => 'Magpatuloy gamit ang Nostr';

  @override
  String get authSocialSignInUnavailable =>
      'Hindi available ang sign-in option na ito sa device na ito.';

  @override
  String get authSocialMailboxCodeTitle => 'I-check ang email mo';

  @override
  String get authSocialMailboxCodeBody =>
      'Nag-email kami sa\'yo ng code para makumpirma na sa\'yo ang address na ito. Ilagay ito para matapos ang pag-sign in. Valid ito nang 5 minuto.';

  @override
  String get authSocialMailboxCodeLabel => 'Code';

  @override
  String get authSocialMailboxCodeSubmit => 'Magpatuloy';

  @override
  String get authSocialMailboxCodeInvalid =>
      'Hindi gumana ang code o expired na ito. I-check ulit, o bumalik at magsimula ulit.';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'May Divine account na ang email na ito. Mag-sign in gamit ang email at password mo.';

  @override
  String get authSocialSignInEmailMissing =>
      'Kailangan namin ang email mo para ma-set up ang account mo. I-share ito pag nag-sign in ka, o gumamit ng email at password.';

  @override
  String get authSocialSignInEmailNotVerified =>
      'Hindi pa verified ang email na ito. I-verify muna ito sa Google o Apple, tapos subukan ulit.';

  @override
  String get authSignInOptionsHintPrefix =>
      'Hindi sigurado kung paano ka nakapasok noong huli? ';

  @override
  String get authSignInOptionsHintCta =>
      'Tingnan ang lahat ng opsyon sa pag-sign in';

  @override
  String get authCreateAccountTitle => 'Gumawa ng account';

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
  String get authContinueWithEmail => 'Magpatuloy gamit ang email';

  @override
  String get authSkipConfirmTitle => 'Walang backup ang account';

  @override
  String get authSkipConfirmRecommendEmail =>
      'Kapag nawala ang device na ito o binura mo ang data ng app o browser, baka hindi mo na mabuksan ang account mo.';

  @override
  String get authRecoveryReminder =>
      'Habang may access ka pa sa device na ito, puwede kang magdagdag ng email at password sa Mga Setting.';

  @override
  String get authAddEmailPassword => 'Magdagdag ng email at password';

  @override
  String get authUseThisDeviceOnly => 'Sa device na ito lang gamitin';

  @override
  String get authCompleteRegistration => 'Kumpletuhin ang iyong registration';

  @override
  String get authVerifying => 'Vine-verify...';

  @override
  String get authVerificationLinkSent =>
      'Nagpadala kami ng verification link sa:';

  @override
  String get authClickVerificationLink =>
      'Pakiclick ang link sa iyong email para\nkumpletuhin ang iyong registration.';

  @override
  String get authPleaseWaitVerifying =>
      'Pakihintay habang vine-verify namin ang iyong email...';

  @override
  String get authWaitingForVerification => 'Naghihintay ng verification';

  @override
  String get authOpenEmailApp => 'Buksan ang email app';

  @override
  String get authVerificationPinPrompt =>
      'O ilagay ang 6-digit na code mula sa email mo';

  @override
  String get authVerificationPinFieldLabel => '6-digit na code';

  @override
  String get authVerificationPinSubmit => 'I-verify ang code';

  @override
  String get authVerificationResendPrompt => 'Hindi mo natanggap?';

  @override
  String get authVerificationResend => 'Ipadala ulit';

  @override
  String authVerificationResendCooldown(String time) {
    return 'Ipadala ulit pagkalipas ng $time';
  }

  @override
  String get authVerificationResendFailed =>
      'Hindi namin naipadala ulit ang email. Subukan ulit.';

  @override
  String get authVerificationResendExpired =>
      'Nag-expire na ang sign-up na iyon. Magsimula ulit para makakuha ng bagong code.';

  @override
  String get authVerificationResendUnavailable =>
      'Hindi pa pwedeng magpadala ulit ngayon. Gamitin ang 6-digit na code mula sa email na naipadala na namin sa iyo.';

  @override
  String get authVerificationPollingStopped =>
      'Tumigil na kaming mag-check para sa iyo. Ilagay ang 6-digit na code mula sa email mo para matapos ang pag-sign in.';

  @override
  String get authWelcomeToDivine => 'Welcome sa Divine!';

  @override
  String get authEmailVerified => 'Na-verify na ang iyong email.';

  @override
  String get authSigningYouIn => 'Sini-sign in ka';

  @override
  String get authErrorTitle => 'Naku.';

  @override
  String get authVerificationFailed =>
      'Hindi na-verify ang iyong email.\nPakisubukang ulit.';

  @override
  String get authStartOver => 'Magsimulang muli';

  @override
  String get authEmailVerifiedLogin =>
      'Na-verify ang email! Pakilog in para magpatuloy.';

  @override
  String get authVerificationLinkExpired =>
      'Hindi na valid ang verification link na ito.';

  @override
  String get authVerificationConnectionError =>
      'Hindi na-verify ang email. Pakitsek ang iyong connection at subukang ulit.';

  @override
  String get authTryAgain => 'Subukan ulit';

  @override
  String get authContactSupport => 'Makipag-ugnayan sa support';

  @override
  String authCouldNotOpenEmail(String email) {
    return 'Hindi mabuksan ang $email';
  }

  @override
  String get authGeneratingConnection => 'Bumubuo ng connection...';

  @override
  String get authConnectedAuthenticating =>
      'Nakakonekta! Nagsa-authenticate...';

  @override
  String get authConnectionTimedOut => 'Nag-time out ang connection';

  @override
  String get authApproveConnection =>
      'Siguraduhin na inaprubahan mo ang connection sa iyong signer app.';

  @override
  String get authConnectionCancelled => 'Kinansela ang connection';

  @override
  String get authConnectionCancelledMessage => 'Kinansela ang connection.';

  @override
  String get authConnectionFailed => 'Nabigo ang connection';

  @override
  String get authUnknownError => 'May hindi inaasahang error na nangyari.';

  @override
  String get authNostrConnectStartFailed =>
      'Hindi maabot ang signer app. Pakitsek ang iyong connection at subukan ulit.';

  @override
  String get authNostrConnectInvalidSession =>
      'Hindi na valid ang connection link na ito. Magsimula ng bago.';

  @override
  String get authNostrConnectSetupFailed =>
      'Malapit na — hindi namin natapos ang pag-sign in sa iyo. Subukan ulit.';

  @override
  String get authUrlCopied => 'Nakopya ang URL sa clipboard';

  @override
  String get authConnectToDivine => 'Kumonekta sa Divine';

  @override
  String get authPasteBunkerUrl => 'I-paste ang bunker:// URL';

  @override
  String get authBunkerUrlHint => 'bunker:// URL';

  @override
  String get authInvalidBunkerUrl =>
      'Invalid ang bunker URL. Dapat magsimula ito sa bunker://';

  @override
  String get authScanSignerApp =>
      'I-scan gamit ang iyong\nsigner app para kumonekta.';

  @override
  String authWaitingForConnection(int seconds) {
    return 'Naghihintay ng connection... ${seconds}s';
  }

  @override
  String get authCopyUrl => 'Kopyahin ang URL';

  @override
  String get authShare => 'I-share';

  @override
  String get authAddBunker => 'Magdagdag ng bunker';

  @override
  String get authCompatibleSignerApps => 'Mga compatible na Signer app';

  @override
  String get authFailedToConnect => 'Hindi nakakonekta';

  @override
  String get authResetPasswordTitle => 'I-reset ang Password';

  @override
  String get authResetPasswordSubtitle =>
      'Pakilagay ang iyong bagong password. Dapat ay hindi bababa sa 8 character ang haba.';

  @override
  String get authNewPasswordLabel => 'Bagong Password';

  @override
  String get authConfirmNewPasswordLabel => 'Kumpirmahin ang bagong password';

  @override
  String get authPasswordTooShort =>
      'Dapat ay hindi bababa sa 8 character ang password';

  @override
  String get authPasswordTooWeak =>
      'Masyadong madaling hulaan ang password na iyan. Gumamit ng hindi bababa sa 8 character at iwasan ang mga karaniwang password.';

  @override
  String get authPasswordResetSuccess =>
      'Matagumpay na na-reset ang password. Pakilog in.';

  @override
  String get authPasswordResetFailed => 'Hindi na-reset ang password';

  @override
  String get authUnexpectedError =>
      'May hindi inaasahang error na nangyari. Pakisubukang ulit.';

  @override
  String get authUpdatePassword => 'I-update ang password';

  @override
  String get authSecureAccountTitle => 'I-secure ang account';

  @override
  String get authUnableToAccessKeys =>
      'Hindi ma-access ang iyong mga key. Pakisubukang ulit.';

  @override
  String get authRegistrationFailed => 'Nabigo ang registration';

  @override
  String get authRegistrationComplete =>
      'Kumpleto na ang registration. Pakitsek ang iyong email.';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail => 'Hindi naipadala ang reset email.';

  @override
  String get authSending => 'Nagpapadala...';

  @override
  String get authSignInButton => 'Mag-sign in';

  @override
  String get authVerificationErrorTimeout =>
      'Nag-time out ang verification. Pakisubukang mag-register ulit.';

  @override
  String get authVerificationErrorMissingCode =>
      'Nabigo ang verification — kulang ang authorization code.';

  @override
  String get authVerificationErrorPollFailed =>
      'Nabigo ang verification. Pakisubukang ulit.';

  @override
  String get authVerificationErrorNetworkExchange =>
      'May network error habang nagsa-sign in. Pakisubukang ulit.';

  @override
  String get authVerificationErrorOAuthExchange =>
      'Nabigo ang verification. Pakisubukang mag-register ulit.';

  @override
  String get authVerificationErrorSignInFailed =>
      'Nabigo ang sign-in. Pakisubukang mag-log in nang manu-mano.';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'Nakarehistro na ang email na ito. Mag-sign in na lang.';

  @override
  String get authVerificationErrorPinInvalid =>
      'Hindi tumugma ang code. I-double check ito at subukan ulit.';

  @override
  String get authVerificationErrorPinExpired =>
      'Nag-expire na ang code. I-tap ang Ipadala ulit para kumuha ng bago.';

  @override
  String get authVerificationErrorPinLocked =>
      'Masyadong maraming tries. I-tap ang Ipadala ulit para kumuha ng bagong code.';

  @override
  String get authVerificationErrorPinFailed =>
      'Hindi namin na-verify ang code. Pakisubukan ulit.';

  @override
  String get authVerificationErrorPinUnavailable =>
      'Hindi available ang paglalagay ng code ngayon. I-tap ang link sa email mo, o ipadala ulit para kumuha ng bago.';

  @override
  String get shareSheetSave => 'I-save';

  @override
  String get shareSheetRemoveFromSaved => 'Alisin sa naka-save';

  @override
  String get shareSheetSaveToGallery => 'I-save sa Gallery';

  @override
  String get shareSheetSaveWithWatermark => 'I-save na may Watermark';

  @override
  String get dmVideoUnavailable => 'Hindi mabuksan ang video';

  @override
  String get dmVideoSent => 'Naipadala ang video';

  @override
  String get dmVideoSendFailed => 'Hindi maipadala ang video';

  @override
  String get dmVideoSendConnectionLost =>
      'Naputol ang koneksyon mo habang nagpapadala. Subukan ulit.';

  @override
  String get dmDraftSendConnectionLost =>
      'Naputol ang koneksyon mo habang ipinapadala ang draft. Subukan ulit.';

  @override
  String get dmVideoSendServerError =>
      'Nagkaproblema ang server namin. Subukan ulit mamaya.';

  @override
  String get dmDraftSendServerError =>
      'Nagkaproblema ang server namin sa pagpapadala ng draft. Subukan ulit mamaya.';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'Masyadong malaki ang video na ito para ipadala. Pumili ng mas maliit sa $maxMegabytes MB';
  }

  @override
  String get dmAttachClipFromLibrary => 'Clip mula sa library mo';

  @override
  String get dmAttachVideoFromGallery => 'Video mula sa gallery mo';

  @override
  String get dmAttachDraftFromLibrary => 'Draft mula sa library mo';

  @override
  String get dmDraftPickerTitle => 'Magdagdag ng draft';

  @override
  String get dmComposerShowEmoji => 'Ipakita ang emoji';

  @override
  String get dmComposerShowKeyboard => 'Ipakita ang keyboard';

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
  String get dmAttachRecordVideo => 'Mag-record ng video';

  @override
  String get dmComposerAttachmentVideo => 'Video';

  @override
  String get dmComposerAttachmentDraft => 'Draft';

  @override
  String get dmAttachSticker => 'Magdagdag ng sticker';

  @override
  String get dmSticker => 'Sticker';

  @override
  String dmStickerLabel(String name) {
    return 'Sticker: $name';
  }

  @override
  String get dmShareNoticeTitle => 'Puwede nilang gamitin ang ipinadala mo';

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
  String get dmClipChecking =>
      'Tinitingnan kung kinunan sa Divine ang clip na ito…';

  @override
  String get dmClipNotVerified =>
      'Hindi namin makumpirma na kinunan ito gamit ang Divine camera, kaya hindi ito naidagdag sa clips mo.';

  @override
  String get dmClipCheckUnavailable =>
      'Hindi ma-check ang clip na ito ngayon. Subukan ulit mamaya.';

  @override
  String get dmPendingVideoWaiting => 'Naghihintay…';

  @override
  String get dmPendingVideoPreparing => 'Inihahanda…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'Ina-upload $percent';
  }

  @override
  String get dmPendingVideoSending => 'Ipinapadala…';

  @override
  String get dmPendingVideoRemove => 'Alisin';

  @override
  String dmPendingVideoSemantics(String percent) {
    return 'Ipinapadala ang video, $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics => 'Hindi naipadala ang video';

  @override
  String get dmClipNotVerifiedWarning =>
      'Hindi namin makumpirma na kinunan ang clip na ito gamit ang Divine camera, kaya hindi nila ito maidadagdag sa clips nila.';

  @override
  String get dmClipSendAnyway => 'Ipadala pa rin';

  @override
  String get dmClipNotVerifiedOutcome =>
      'Hindi ma-verify ang isang clip. Buksan ang chat para ipadala pa rin ito.';

  @override
  String get dmPendingClipNotVerifiedSemantics =>
      'Hindi pa naipapadala ang clip';

  @override
  String get dmAttachReuseNotice =>
      'Puwede nilang idagdag sa clips nila ang ipinadala mo at i-post ito, at mababanggit ka.';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Naipadala ang $sent sa $total na clip. Hindi naipadala ang iba.',
      one: 'Naipadala ang $sent sa $total clip. Hindi naipadala ang iba.',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => 'I-save ang Video';

  @override
  String get shareSheetAddToClips => 'Idagdag sa clips';

  @override
  String get shareSheetNameClipTitle => 'Pangalanan ang clip na ito';

  @override
  String get shareSheetNameClipSubtitle =>
      'Pumili ng pangalang makikilala mo sa iyong library.';

  @override
  String get shareSheetClipTitleLabel => 'Pamagat ng clip';

  @override
  String get shareSheetSaveClip => 'I-save ang clip';

  @override
  String shareSheetSavedClipToClips(String title) {
    return 'Na-save ang \"$title\" sa mga clip';
  }

  @override
  String get shareSheetUntitledClip => 'Clip na walang pamagat';

  @override
  String get shareSheetAddToClipsFailed => 'Hindi naidagdag sa clips';

  @override
  String get remixBlockedByCreator =>
      'Hindi pinapayagan ng creator na ito ang mga remix.';

  @override
  String get remixConsentCheckFailed =>
      'Hindi ma-check kung pwedeng i-remix ang video na ito. Subukan ulit.';

  @override
  String get remixStartFailed => 'Hindi masimulan ang remix. Subukan ulit.';

  @override
  String get remixNoCameraProofTitle => 'Walang camera proof';

  @override
  String get remixNoCameraProofBody =>
      'Wala kaming nakitang C2PA proof na kinunan ang video na ito gamit ang Divine camera. Kung wala iyon, hindi mo ito mare-remix o maidadagdag sa clips mo.';

  @override
  String get libraryClipNoCameraProof =>
      'Wala kaming nakitang C2PA proof na kinunan ang clip na ito gamit ang Divine camera. Kung wala iyon, hindi mo ito magagamit. Mananatili ito sa library mo.';

  @override
  String get libraryClipsNoCameraProof =>
      'Wala kaming nakitang C2PA proof na kinunan ang ilan sa mga clip na ito gamit ang Divine camera. Inalis namin ang mga iyon sa pinili mo. Mananatili ang mga iyon sa library mo.';

  @override
  String get remixSettingSaveFailed =>
      'Hindi ma-update ang remix setting mo. Subukan ulit.';

  @override
  String get remixSettingAllowTitle =>
      'Payagan ang iba na i-remix ang mga video ko';

  @override
  String get remixSettingAllowSubtitle =>
      'Magagamit ng iba ang mga video mo bilang clips sa sarili nilang posts.';

  @override
  String videoMetadataClipCreditRow(String name) {
    return 'Gumagamit ng clip ni $name';
  }

  @override
  String get metadataRemixAction => 'I-remix';

  @override
  String get remixWebAppNudge => 'Sa Divine app ginagawa ang pag-remix.';

  @override
  String get remixWebGetTheApp => 'Kunin ang app';

  @override
  String get metadataRemixesLabel => 'Mga remix';

  @override
  String get metadataReportRemix => 'I-report ang remix na ito';

  @override
  String get shareSheetAddToList => 'Idagdag sa List';

  @override
  String get shareSheetCopy => 'Kopyahin';

  @override
  String get shareSheetShareVia => 'I-share gamit ang';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'Event JSON';

  @override
  String get shareSheetEventId => 'Event ID';

  @override
  String get shareSheetMoreActions => 'Iba pang aksyon';

  @override
  String get shareSheetCrosspost => 'I-crosspost';

  @override
  String get crosspostSheetTitle => 'I-crosspost ang video na ito';

  @override
  String get crosspostSheetSubtitle =>
      'Ipadala ito sa mga naka-connect mong platform. Maaaring tumagal nang ilang minuto ang pag-post.';

  @override
  String get crosspostStarted => 'Ipinopost sa ibang platform sa background.';

  @override
  String get crosspostSubmit => 'I-crosspost';

  @override
  String get crosspostStatusQueued => 'Naka-queue';

  @override
  String get crosspostStatusUploading => 'Ina-upload';

  @override
  String get crosspostStatusProcessing => 'Pinoproseso';

  @override
  String get crosspostStatusPosted => 'Nai-post';

  @override
  String get crosspostStatusFailed => 'Nabigo';

  @override
  String get crosspostStatusSkipped => 'Nilaktawan';

  @override
  String get crosspostStatusNeedsReauth => 'Kailangang i-reconnect';

  @override
  String get crosspostViewPost => 'Tingnan ang post';

  @override
  String crosspostReconnectPrompt(String platform) {
    return 'I-reconnect ang $platform sa crossposting settings para makapag-post pa rin.';
  }

  @override
  String get crosspostReconnect => 'I-reconnect';

  @override
  String get crosspostErrorNotOwner =>
      'Mga sarili mong video lang ang puwedeng i-crosspost.';

  @override
  String get crosspostErrorNotEligible =>
      'Hindi eligible ang video na ito para sa crossposting.';

  @override
  String get crosspostErrorNotConnected =>
      'Hindi naka-connect ang platform na iyon.';

  @override
  String get crosspostErrorUnauthorized =>
      'I-reconnect ang account mo, tapos subukan ulit.';

  @override
  String get crosspostErrorNetwork =>
      'Hindi maabot ang crossposter. Pakisubukan ulit mamaya.';

  @override
  String get crosspostFailedGeneric => 'Nabigo ang crosspost.';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform: $reason';
  }

  @override
  String get crosspostStillWorking =>
      'Pinoproseso pa. Puwede mo nang isara ito — tuloy ang pag-post sa background.';

  @override
  String get crosspostDone => 'Tapos na';

  @override
  String get watermarkDownloadSavedToCameraRoll => 'Na-save sa Camera Roll';

  @override
  String get watermarkDownloadShare => 'I-share';

  @override
  String get watermarkDownloadDone => 'Tapos na';

  @override
  String get watermarkDownloadPhotosAccessNeeded =>
      'Kailangan ng Photos Access';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      'Para makapag-save ng video, pahintulutan ang Photos access sa Settings.';

  @override
  String get watermarkDownloadOpenSettings => 'Buksan ang Settings';

  @override
  String get watermarkDownloadNotNow => 'Hindi Ngayon';

  @override
  String get watermarkDownloadFailed => 'Nabigo ang Download';

  @override
  String get watermarkDownloadDismiss => 'I-dismiss';

  @override
  String get watermarkDownloadStageDownloading => 'Dina-download ang Video';

  @override
  String get watermarkDownloadStageWatermarking => 'Naglalagay ng Watermark';

  @override
  String get watermarkDownloadStageSaving => 'Sina-save sa Camera Roll';

  @override
  String get watermarkDownloadStageDownloadingDesc =>
      'Kinukuha ang video mula sa network...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'Inilalagay ang Divine watermark...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'Sina-save ang naka-watermark na video sa iyong camera roll...';

  @override
  String get instagramStoryShareOpening => 'Binubuksan ang Instagram';

  @override
  String get instagramStoryShareFailed => 'Hindi na-share sa Instagram';

  @override
  String get shareMenuBookmarks => 'Mga Bookmark';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    return '$count follow sets ang available';
  }

  @override
  String get peopleListsAddToList => 'Idagdag sa listahan';

  @override
  String get peopleListsEmptyTitle => 'Wala pang listahan';

  @override
  String get peopleListsEmptySubtitle =>
      'Gumawa ng listahan para simulang igrupo ang mga tao.';

  @override
  String get peopleListsNewListTitle => 'Bagong listahan';

  @override
  String get peopleListsRouteTitle => 'Listahan ng tao';

  @override
  String get peopleListsListNameLabel => 'Pangalan ng listahan';

  @override
  String get peopleListsListNameHint => 'Mga close friend';

  @override
  String get peopleListsCreateButton => 'Gumawa';

  @override
  String get peopleListsAddPeopleTitle => 'Magdagdag ng tao';

  @override
  String get peopleListsAddPeopleTooltip => 'Magdagdag ng tao';

  @override
  String get peopleListsAddPeopleSemanticLabel =>
      'Magdagdag ng tao sa listahan';

  @override
  String get peopleListsListNotFoundTitle => 'Hindi nakita ang listahan';

  @override
  String get peopleListsListNotFoundSubtitle =>
      'Hindi nakita ang listahan. Maaaring nabura na ito.';

  @override
  String get peopleListsListDeletedSubtitle =>
      'Maaaring nabura na ang listahang ito.';

  @override
  String get peopleListsNoPeopleTitle => 'Walang tao sa listahang ito';

  @override
  String get peopleListsNoPeopleSubtitle =>
      'Magdagdag ng mga tao para magsimula';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'Wala pang video';

  @override
  String get peopleListsNoVideosSubtitle =>
      'Lalabas dito ang mga video mula sa mga miyembro ng listahan';

  @override
  String get peopleListsFailedToLoadVideos => 'Hindi na-load ang mga video';

  @override
  String get peopleListsVideoNotAvailable => 'Hindi available ang video';

  @override
  String get peopleListsErrorLoadingVideos =>
      'May error sa pag-load ng mga video';

  @override
  String get peopleListsNoPeopleToAdd =>
      'Walang available na tao na maidadagdag.';

  @override
  String peopleListsAddToListName(String name) {
    return 'Idagdag sa $name';
  }

  @override
  String get peopleListsAddPeopleError =>
      'Hindi na-load ang mga tao. Subukan ulit.';

  @override
  String get peopleListsAddPeopleRetry => 'Subukan ulit';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nasa $count listahan',
      one: 'Nasa $count listahan',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return 'Alisin si $name?';
  }

  @override
  String get peopleListsRemoveConfirmBody => 'Aalisin sila sa listahang ito.';

  @override
  String get peopleListsRemove => 'Alisin';

  @override
  String peopleListsRemovedFromList(String name) {
    return 'Naalis si $name sa listahan';
  }

  @override
  String get peopleListsUndo => 'I-undo';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return 'Profile ni $name. Long press para alisin.';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return 'Tingnan ang profile ni $name';
  }

  @override
  String get shareMenuEditVideo => 'I-edit ang Video';

  @override
  String get shareMenuDeleteVideo => 'Burahin ang Video';

  @override
  String shareMenuVideoCount(int count) {
    return '$count mga video';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'Permanenteng buburahin nito ang video na ito sa Divine. Maaari pa rin itong lumitaw sa third-party Nostr clients na gumagamit ng ibang relays.';

  @override
  String get shareMenuCancel => 'Kanselahin';

  @override
  String get shareMenuDelete => 'Burahin';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      'Hindi pa handa ang pagbubura. Subukan ulit mamaya.';

  @override
  String get shareMenuDeleteFailedNotOwner =>
      'Sariling video mo lang ang puwede mong burahin.';

  @override
  String get shareMenuDeleteFailedNotAuthenticated =>
      'Mag-sign in ulit, tapos subukang burahin.';

  @override
  String get shareMenuDeleteFailedCouldNotSign =>
      'Hindi na-sign ang delete request. Subukan ulit.';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'Hindi tinanggap ng relay ang delete request na ito. Subukan ulit mamaya.';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'Hindi maabot ang relay. Tingnan ang koneksyon mo at subukan ulit.';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      'Nabura na. Hindi lahat ng relay ang nakumpirma, kaya baka lumabas pa rin ito sa ibang app.';

  @override
  String get shareMenuDeleteFailedGeneric =>
      'Hindi nabura ang video na ito. Subukan ulit.';

  @override
  String get shareMenuUpdate => 'I-update';

  @override
  String get shareMenuChangeCover => 'Palitan ang Cover';

  @override
  String get shareMenuVideoUpdated => 'Matagumpay na na-update ang video';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mga imbitasyon sa collaborator ang hindi naipadala.',
      one: '$count imbitasyon sa collaborator ang hindi naipadala.',
    );
    return 'Na-update ang video, pero $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated =>
      'Mag-sign in ulit, tapos subukan ulit.';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      'Walang mapa-play na source ang video na ito, kaya hindi ito ma-edit.';

  @override
  String get videoUpdateErrorCouldNotSign =>
      'Hindi na-sign ang update. Subukan ulit.';

  @override
  String get videoUpdateErrorPublishRejected =>
      'Hindi tinanggap ng relay ang update. Subukan ulit maya-maya.';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'Nabago ang video na ito sa ibang device at sobrang dami na ng tag o collaborator nito. Buksan ulit at magtanggal ng ilan.';

  @override
  String get videoUpdateErrorGeneric =>
      'Hindi na-update ang video na ito. Subukan ulit.';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => 'Burahin ang Video?';

  @override
  String get shareMenuDeleteCleanupInProgress => 'Inaalis ang video…';

  @override
  String get shareMenuDeleteCleanupConfirmed => 'Na-delete ang video.';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      'Na-delete ang video. Maaaring matagalan nang kaunti bago ito mawala sa lahat ng lugar.';

  @override
  String get shareMenuDeleteCleanupFailed =>
      'Na-delete ang video. Maaaring available pa rin ang ilang kopya.';

  @override
  String get authSessionExpired =>
      'Nag-expire na ang iyong session. Mag-sign in ulit.';

  @override
  String get authAccountRestoreFailed =>
      'Hindi namin ma-unlock ang account na iyon sa device na ito. Mag-sign in ulit.';

  @override
  String get authSignInFailed => 'Hindi nag-sign in. Subukan ulit.';

  @override
  String get webAuthNotSupportedSecureMode =>
      'Hindi suportado ang web authentication sa secure mode. Gamitin ang mobile app para sa secure key management.';

  @override
  String get webAuthEnterBunkerUri => 'Maglagay ng bunker URI';

  @override
  String get webAuthConnectTitle => 'Mag-connect sa Divine';

  @override
  String get webAuthChooseMethod =>
      'Piliin ang gusto mong paraan ng Nostr authentication';

  @override
  String get webAuthBrowserExtension => 'Browser Extension';

  @override
  String get webAuthRecommended => 'INIREREKOMENDA';

  @override
  String get webAuthNsecBunker => 'nsec bunker';

  @override
  String get webAuthConnectRemoteSigner => 'Mag-connect sa remote signer';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'I-paste mula sa clipboard';

  @override
  String get webAuthConnectToBunker => 'Mag-connect sa Bunker';

  @override
  String get webAuthNewToNostr => 'Bago ka sa Nostr?';

  @override
  String get webAuthNostrHelp =>
      'Mag-install ng browser extension tulad ng Alby o nos2x para sa pinakamadaling karanasan, o gamitin ang nsec bunker para sa secure remote signing.';

  @override
  String get soundsTitle => 'Mga Sound';

  @override
  String get soundsSearchHint => 'Maghanap ng sounds...';

  @override
  String get soundsSearchResults => 'Mga Resulta ng Paghahanap';

  @override
  String get soundsNoSoundsFound => 'Walang nahanap na sound';

  @override
  String get soundsNoSoundsFoundDescription => 'Subukan ang ibang search term';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sound ang nahanap',
      one: '$count sound ang nahanap',
      zero: 'Walang nahanap na sound',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'Na-save sa Sounds';

  @override
  String get soundsAlreadySavedToLibrary => 'Nasa Sounds na';

  @override
  String get soundsSavedEmptyTitle => 'Wala pang naka-save na sound';

  @override
  String get soundsSavedEmptyDescription =>
      'Buksan ang sound ng isang video at i-tap ang I-save para mapunta ito dito.';

  @override
  String get soundsAddSound => 'Magdagdag ng sound';

  @override
  String get soundsAddSoundHint => 'Mag-import ng file o mag-record';

  @override
  String get soundsAddSharePublicly => 'I-share sa publiko';

  @override
  String get soundsAddPromptDescription =>
      'Pumili ng audio file o mag-record ng sound. Itago ito nang private sa Mga Sound Ko, o i-share para magamit ng kahit sino sa Divine.';

  @override
  String get soundsRecordAction => 'Mag-record ng sound';

  @override
  String get soundsRecordAgainAction => 'I-record ulit';

  @override
  String soundsRecordingTitle(String dateTime) {
    return 'Recording $dateTime';
  }

  @override
  String get soundsRecordPermissionBody =>
      'Payagan ang access sa mikropono para makapag-record ng sound.';

  @override
  String get soundsRecordFailed => 'Hindi na-record. Subukan ulit.';

  @override
  String get soundsShareTitleRequiredHint =>
      'Bigyan ng title ang sound mo para ma-share ito.';

  @override
  String get soundsShareCoverLabel => 'Cover';

  @override
  String get soundsShareCoverDescription =>
      'Opsyonal. Makikita ito ng iba sa tabi ng sound mo kapag pumipili sila.';

  @override
  String get soundsShareCoverAdd => 'Magdagdag ng cover';

  @override
  String get soundsShareCoverReplace => 'Palitan';

  @override
  String get soundsShareCoverRemove => 'Alisin ang cover';

  @override
  String get soundsShareCoverSheetTitle => 'Cover ng sound';

  @override
  String get soundsImportUnsupportedFormat =>
      'Hindi suportado ang file type na iyan. Subukan ang MP3, M4A, AAC, WAV o FLAC.';

  @override
  String get soundsImportUnreadable => 'Hindi mabasa ang audio file na iyan.';

  @override
  String get soundsAddSilent =>
      'Walang maririnig sa sound na ito, kaya hindi ito maidadagdag.';

  @override
  String get soundsImportAccountChanged =>
      'Nagpalit ka ng account, kaya hindi naidagdag ang sound na ito.';

  @override
  String get soundsRemoveSavedSound => 'Alisin ang sound';

  @override
  String get savedSoundSaveAction => 'I-save';

  @override
  String get savedSoundPausePreviewAction => 'I-pause ang preview';

  @override
  String get savedSoundResumePreviewAction => 'Ipagpatuloy ang preview';

  @override
  String get savedSoundDetailsSheetTitle => 'Mga detalye ng sound';

  @override
  String get savedSoundRemoveConfirmTitle => 'Alisin ang sound na ito?';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'Mawawala ito sa library mo, pero puwede mo itong i-save ulit mula sa kahit anong video na gumagamit nito.';

  @override
  String get soundsRemovedFromLibrary => 'Naalis sa Sounds';

  @override
  String get soundsSaveFailed =>
      'Hindi na-save ang sound na iyon. Subukan ulit.';

  @override
  String get soundsRemoveFailed =>
      'Hindi natanggal ang sound na iyon. Subukan ulit.';

  @override
  String get soundSyncStatusFailed =>
      'Hindi na-sync ang iyong mga tunog. Susubukan ulit namin.';

  @override
  String get soundSyncStatusLocked =>
      'Hindi mabuksan ang iyong naka-sync na library sa device na ito.';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileMoreOptions => 'Iba pang opsyon';

  @override
  String profileBlockedUser(String name) {
    return 'Na-block si $name';
  }

  @override
  String profileUnblockedUser(String name) {
    return 'Na-unblock si $name';
  }

  @override
  String profileUnfollowedUser(String name) {
    return 'Na-unfollow si $name';
  }

  @override
  String get profileVideosLoadFailedTitle =>
      'Hindi na-load ang iyong mga video';

  @override
  String get profileVideosLoadFailedOtherTitle => 'Hindi na-load ang mga video';

  @override
  String get profileVideosLoadFailedSubtitle =>
      'Tingnan ang iyong koneksyon at subukan ulit.';

  @override
  String get profileVideosLoadFailedRetry => 'Subukan ulit';

  @override
  String get profileFeedLoadMoreError =>
      'Hindi na-load ang iba pang video. Hilahin pababa para mag-refresh.';

  @override
  String get notificationsTabAll => 'Lahat';

  @override
  String get notificationsTabLikes => 'Likes';

  @override
  String get notificationsTabComments => 'Mga komento';

  @override
  String get notificationsTabFollows => 'Mga follow';

  @override
  String get notificationsTabReposts => 'Reposts';

  @override
  String get notificationsFailedToLoad => 'Hindi na-load ang notifications';

  @override
  String get notificationsRetry => 'Subukan ulit';

  @override
  String get notificationsRefreshError =>
      'Hindi ma-refresh — ipinapakita ang nasa iyo';

  @override
  String get notificationsUnreadPrefix => 'Hindi pa nababasang notification';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hindi pa nababasang notification',
      one: '$count hindi pa nababasang notification',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return 'Tingnan ang profile ni $displayName';
  }

  @override
  String get notificationsViewProfilesSemanticLabel =>
      'Tingnan ang mga profile';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return 'Thumbnail ng video para sa $title';
  }

  @override
  String get notificationsVideoThumbnail => 'Thumbnail ng video';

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
  String get notificationsVideoUnavailable => 'Hindi available ang video';

  @override
  String get feedFailedToLoadVideos => 'Hindi na-load ang mga video';

  @override
  String get feedRetry => 'Subukan ulit';

  @override
  String get feedNoFollowedUsers =>
      'Wala kang fino-follow.\nMag-follow ng tao para makita ang kanilang mga video dito.';

  @override
  String get feedModeForYou => 'Para Sa Iyo';

  @override
  String get feedModeNew => 'Bago';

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
  String get feedModeFollowing => 'Fino-follow';

  @override
  String get feedModeClassics => 'Klasiko';

  @override
  String feedModeSemanticLabel(String label) {
    return 'Mode ng feed: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return 'May-akda ng video: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => 'Avatar ng may-akda';

  @override
  String get userAvatarLabel => 'Avatar ng user';

  @override
  String userAvatarNamedLabel(String name) {
    return 'Avatar ni $name';
  }

  @override
  String get feedFilteredTitle => 'Wala nang video na maipapakita';

  @override
  String get feedHiddenCamera =>
      'Mga video lang na nakumpirmang kuha sa camera ang ipinapakita sa ’yo. Hindi namin makumpirma kung kuha sa camera ang mga ito.';

  @override
  String get feedHiddenHost =>
      'Mga video lang na naka-host sa Divine ang ipinapakita sa ’yo. Sa iba naka-host ang mga ito.';

  @override
  String get feedHiddenShape =>
      'Mga square na video lang ang ipinapakita sa ’yo. Iba ang hugis ng mga ito.';

  @override
  String get feedHiddenLabels =>
      'May mga video rito na itinago ng mga filter sa content at kaligtasan.';

  @override
  String get feedHiddenBlocked =>
      'May mga video rito na itinago dahil sa pag-block o pag-mute.';

  @override
  String get feedHiddenUnavailable =>
      'Wala na ang mga video na ito o hindi sila ma-play sa device na ito. Subukan ang ibang feed.';

  @override
  String get feedReviewSettings => 'Tingnan ang settings';

  @override
  String get feedForYouEmpty =>
      'Walang laman ang For You feed mo.\nMag-explore ng video at mag-follow ng creators para mahubog ito.';

  @override
  String get feedFollowingNothingNew =>
      'Walang bago mula sa mga taong fino-follow mo.\nHumanap ng iba pang creators na gusto mo at i-follow sila.';

  @override
  String get feedFollowingAllSeen =>
      'Updated ka na.\nNapanood mo na ang lahat ng video mula sa mga taong fino-follow mo.';

  @override
  String get feedFollowingShowSeen => 'Panoorin ulit';

  @override
  String get feedLatestEmpty => 'Wala pang bagong video.\nBumalik mamaya.';

  @override
  String get feedClassicEmpty => 'Wala pang klasiko.\nBumalik mamaya.';

  @override
  String get feedExploreVideos => 'Mag-explore ng Video';

  @override
  String get feedLoadingMore => 'Naglo-load ng iba pang video…';

  @override
  String get feedRefreshed => 'Na-refresh ang feed';

  @override
  String get uploadUploadingVideo => 'Nag-u-upload ng video';

  @override
  String get postPublishConfirmationTitle => 'Na-publish na sa profile mo';

  @override
  String get postPublishConfirmationView => 'Tingnan';

  @override
  String get postPublishConfirmationShare => 'I-share';

  @override
  String get postPublishConfirmationThumbnailLabel =>
      'Thumbnail ng video na kaka-publish mo lang';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return 'Ipadala rin ang loop na ito sa $platforms?';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return 'Mag-post nang isang beses, lumabas din sa $platform.';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return 'Papunta sa $platforms nang awtomatiko.';
  }

  @override
  String get userSearchNoResults => 'Walang nahanap na user';

  @override
  String get userPickerFilterByNameHint => 'I-filter ayon sa pangalan...';

  @override
  String get userPickerSearchByNameHint => 'Hanapin ayon sa pangalan...';

  @override
  String get userPickerClearSearchSemantics => 'I-clear ang paghahanap';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return 'Naidagdag na si $name';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return 'Piliin si $name';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return 'Alisin si $name';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'Naghihintay sa iyo ang crew mo';

  @override
  String get userPickerEmptyFollowListBody =>
      'Mag-follow ng mga taong vibe mo. Kapag nag-follow back sila, puwede kayong mag-collab.';

  @override
  String get userPickerGoBack => 'Bumalik';

  @override
  String get userPickerTypeNameToSearch => 'Mag-type ng pangalan para maghanap';

  @override
  String get userPickerUnavailable =>
      'Hindi available ang user search. Subukan ulit mamaya.';

  @override
  String get userPickerSearchFailedTryAgain => 'Hindi nahanap. Subukan ulit.';

  @override
  String get forgotPasswordTitle => 'I-reset ang Password';

  @override
  String get forgotPasswordDescription =>
      'Ilagay ang iyong email address at magpapadala kami ng link para i-reset ang password mo.';

  @override
  String get forgotPasswordEmailLabel => 'Email Address';

  @override
  String get forgotPasswordCancel => 'Kanselahin';

  @override
  String get forgotPasswordSendLink => 'I-email ang Reset Link';

  @override
  String get ageVerificationContentWarning => 'Babala sa Content';

  @override
  String get ageVerificationTitle => 'Pagpapatunay ng Edad';

  @override
  String get ageVerificationAdultDescription =>
      'Na-flag ang content na ito bilang posibleng may adult material. Kailangan kang 18 taong gulang o mas matanda para mapanood ito.';

  @override
  String get ageVerificationCreationDescription =>
      'Para gamitin ang camera at gumawa ng content, kailangan kang 16 taong gulang o mas matanda.';

  @override
  String get ageVerificationAdultQuestion =>
      '18 taong gulang ka na ba o mas matanda?';

  @override
  String get ageVerificationCreationQuestion =>
      '16 taong gulang ka na ba o mas matanda?';

  @override
  String get ageVerificationNo => 'Hindi';

  @override
  String get ageVerificationYes => 'Oo';

  @override
  String get navHome => 'Home';

  @override
  String get navExplore => 'Tuklasin';

  @override
  String get navInbox => 'Inbox';

  @override
  String get navProfile => 'Profile';

  @override
  String get navProfileLongPressHint => 'Mag-report ng bug';

  @override
  String get navMyProfile => 'Profile Ko';

  @override
  String get navNotifications => 'Mga notification';

  @override
  String get navOpenCamera => 'Buksan ang camera';

  @override
  String get navExploreClassics => 'Classics';

  @override
  String get navExploreTrending => 'Trending';

  @override
  String get navExploreForYou => 'Para Sa Iyo';

  @override
  String get navExploreLists => 'Mga Listahan';

  @override
  String get routeErrorTitle => 'Error';

  @override
  String get routeInvalidHashtag => 'Invalid na hashtag';

  @override
  String get routeInvalidConversationId => 'Invalid na conversation ID';

  @override
  String get routeInvalidRequestId => 'Invalid na request ID';

  @override
  String get routeInvalidListId => 'Invalid na list ID';

  @override
  String get routeInvalidUserId => 'Invalid na user ID';

  @override
  String get routeInvalidVideoId => 'Invalid na video ID';

  @override
  String get routeInvalidSoundId => 'Invalid na sound ID';

  @override
  String get routeInvalidQuestion => 'Invalid na link ng tanong';

  @override
  String get routeInvalidCategory => 'Invalid na category';

  @override
  String get routeNoVideosToDisplay => 'Walang video na maipapakita';

  @override
  String get routeGoHome => 'Pumunta sa home';

  @override
  String get routeInvalidProfileId => 'Invalid na profile ID';

  @override
  String get routeUnknownPath => 'Wala ang page na iyon sa app.';

  @override
  String get routeDefaultListName => 'Listahan';

  @override
  String get supportTitle => 'Support Center';

  @override
  String get supportContactSupport => 'Makipag-ugnayan sa Support';

  @override
  String get supportAppealEmailSubject => 'Apela para sa account';

  @override
  String get supportAppealEmailBody =>
      'Pakisuri ulit ang desisyon tungkol sa account ko.\n\nUsername ko (opsyonal)\n\nAno ang nangyari';

  @override
  String get supportContactSupportSubtitle =>
      'Magsimula ng usapan o tingnan ang mga lumang mensahe';

  @override
  String get supportReportBug => 'Mag-report ng Bug';

  @override
  String get supportReportBugSubtitle => 'Mga technical issue sa app';

  @override
  String get supportRequestFeature => 'Humiling ng Feature';

  @override
  String get supportRequestFeatureSubtitle =>
      'Magmungkahi ng improvement o bagong feature';

  @override
  String get supportSaveLogs => 'I-save ang Logs';

  @override
  String get supportSaveLogsSubtitle =>
      'I-export ang logs sa file para manual na maipadala';

  @override
  String get supportClearLogs => 'I-clear ang logs';

  @override
  String get supportClearLogsSubtitle =>
      'Burahin ang nakuhang logs at magsimula ulit';

  @override
  String get supportClearLogsConfirmTitle => 'I-clear ang nakuhang logs?';

  @override
  String get supportClearLogsConfirmButton => 'I-clear';

  @override
  String get supportLogsCleared => 'Na-clear na ang logs';

  @override
  String get supportFaq => 'FAQ';

  @override
  String get supportFaqSubtitle => 'Mga karaniwang tanong at sagot';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle =>
      'Tumutulong sa mga magulang at teenager na bumuo ng malusog na gawi online';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle =>
      'Kung paano namin pinangangasiwaan ang mga account ayon sa edad';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle =>
      'Alamin ang tungkol sa verification at authenticity';

  @override
  String get supportLoginRequired =>
      'Mag-log in para makipag-ugnayan sa support';

  @override
  String get supportExportingLogs => 'Nag-e-export ng logs...';

  @override
  String get supportExportLogsFailed => 'Hindi na-export ang logs';

  @override
  String get supportNoLogsToExport =>
      'Wala pang logs — nagsisimula ang mga ito sa bawat pagbukas ng app. Ulitin ang mga hakbang na nagdulot ng problema, tapos bumalik nang hindi nire-restart ang app.';

  @override
  String get supportExportLogsUnconfirmed =>
      'Naipasa na ang logs. Tingnan ang app kung saan mo ibinahagi ang mga ito.';

  @override
  String supportLogsSavedTo(String path) {
    return 'Na-save ang logs sa $path';
  }

  @override
  String get supportRevealLogsAction => 'Ipakita sa folder';

  @override
  String get supportCouldNotOpenMessages =>
      'Hindi nabuksan ang support messages';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return 'Hindi nabuksan ang $pageName';
  }

  @override
  String get reportWhyReporting => 'Bakit mo rine-report ang content na ito?';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Aaksyunan ng Divine ang mga content report sa loob ng 24 oras sa pamamagitan ng pag-alis ng content at pag-eject sa user na nagbigay ng masamang content.';

  @override
  String get reportPrivateNotice =>
      'Private na mapupunta ang report na ito sa moderation team ng Divine. Hindi ito ipo-post sa publiko.';

  @override
  String get reportIncludeMessageTitle => 'Isama ang mensaheng ito';

  @override
  String get reportIncludeMessageDescription =>
      'Makikita ito ng moderation team ng Divine. Mananatili itong private at hindi ito ipo-post sa publiko.';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'Masyadong mahaba ang mensaheng ito para maisama. I-uncheck ang “$optionTitle” at subukan ulit.';
  }

  @override
  String get reportDetailsTooLong =>
      'Masyadong mahaba ang mga detalye mo para maipadala. Paikliin ang mga ito at subukan ulit.';

  @override
  String get reportBlockUser => 'I-block ang user na ito';

  @override
  String get reportCancel => 'Kanselahin';

  @override
  String get reportSubmit => 'I-report';

  @override
  String get reportSelectReason =>
      'Pumili ng dahilan para i-report ang content na ito';

  @override
  String get reportOtherRequiresDetails =>
      'Pakilarawan ang problema kapag pinili mo ang Iba pa';

  @override
  String get reportDetailsRequired => 'Pakilarawan ang problema';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      'Text lang — hindi puwedeng mag-attach ng mga litrato o GIF dito.';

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
  String get reportReasonSpam => 'Spam o Hindi Gustong Content';

  @override
  String get reportReasonSpamSubtitle =>
      'Hindi gustong o paulit-ulit na content';

  @override
  String get reportReasonImpersonation => 'Pagpapanggap';

  @override
  String get reportReasonImpersonationSubtitle => 'Nagpapanggap na ibang tao';

  @override
  String get reportReasonHarassment => 'Harassment, Bullying, o Pagbabanta';

  @override
  String get reportReasonHarassmentSubtitle =>
      'Nakakapinsala at hindi gustong reply o mention';

  @override
  String get reportReasonViolence => 'Marahas o Extremist na Content';

  @override
  String get reportReasonViolenceSubtitle =>
      'Marahas, extremist, o nakakapinsalang content';

  @override
  String get reportReasonSexualContent => 'Sekswal o Adult na Content';

  @override
  String get reportReasonSexualContentSubtitle =>
      'Hubad, porn, o explicit na content';

  @override
  String get reportReasonCopyright => 'Paglabag sa Copyright';

  @override
  String get reportReasonCopyrightSubtitle =>
      'Hindi awtorisadong paggamit ng intellectual property';

  @override
  String get reportReasonFalseInfo => 'Maling Impormasyon';

  @override
  String get reportReasonFalseInfoSubtitle => 'Mapanlinlang o maling claim';

  @override
  String get reportReasonChildSafety => 'Paglabag sa Kaligtasan ng Bata';

  @override
  String get reportReasonChildSafetySubtitle =>
      'Pangkalahatang alalahanin tungkol sa kaligtasan ng mga menor de edad';

  @override
  String get reportReasonCsam => 'Sekswal na Pang-aabuso sa Bata';

  @override
  String get reportReasonCsamSubtitle =>
      'Content na naglalarawan ng sekswal na pang-aabuso sa mga menor de edad';

  @override
  String get reportReasonUnderageUser => 'Mukhang Wala Pang 16 ang User';

  @override
  String get reportReasonUnderageUserSubtitle =>
      'Mukhang menor de edad ang may-ari ng account';

  @override
  String get reportReasonAiGenerated => 'AI-Generated na Content';

  @override
  String get reportReasonAiGeneratedSubtitle =>
      'Pinaghihinalaang AI-generated content';

  @override
  String get reportReasonOther => 'Iba pang Paglabag sa Patakaran';

  @override
  String get reportReasonOtherSubtitle =>
      'Mga paglabag na hindi nakalista sa itaas';

  @override
  String get reportFailed => 'Hindi na-report ang content. Subukan ulit.';

  @override
  String get reportReceivedTitle => 'Na-save ang report';

  @override
  String get reportReceivedThankYou =>
      'Salamat sa pagtulong panatilihing ligtas ang Divine.';

  @override
  String get reportReceivedReviewNotice =>
      'Awtomatiko namin itong ipapadala kapag may koneksyon ka na. Susuriin ng team namin ang report mo at gagawa ng naaangkop na aksyon. Maaari kang makatanggap ng updates via direct message.';

  @override
  String get reportContactModeration => 'I-message ang moderation team';

  @override
  String get reportLearnMoreAt => 'Alamin pa sa';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => 'Isara';

  @override
  String listVideoCount(int count) {
    return '$count mga video';
  }

  @override
  String listByAuthor(String name) {
    return 'ni $name';
  }

  @override
  String get listDone => 'Tapos na';

  @override
  String get listErrorLoading => 'Error sa pag-load ng listahan';

  @override
  String get listCreateNewList => 'Gumawa ng Bagong Listahan';

  @override
  String get listTypeSheetTitle => 'Bagong listahan';

  @override
  String get listTypeVideoList => 'Listahan ng video';

  @override
  String get listTypePeopleList => 'People list';

  @override
  String get listNewPeopleList => 'Bagong people list';

  @override
  String get listNameLabel => 'Pangalan ng Listahan';

  @override
  String get listDescriptionLabel => 'Description (opsyonal)';

  @override
  String get listPrivateListSubtitle =>
      'Mananatiling pribado ang mga video. Nakikita pa rin ang pangalan, description, tags, at cover.';

  @override
  String get listVisibilityPublic => 'Pampubliko';

  @override
  String get listVisibilityPrivate => 'Pribado';

  @override
  String get profileListsEmpty =>
      'Wala pang list. Gumawa ng isa para sa mga loop na gusto mong pagsama-samahin.';

  @override
  String get seriesCoverLabel => 'Cover';

  @override
  String get seriesCoverPickerTitle => 'Pumili ng cover';

  @override
  String get seriesEditInfoAction => 'I-edit ang info ng series';

  @override
  String get seriesNameLabel => 'Pangalan ng Series';

  @override
  String get seriesMakePublicSubtitle =>
      'Hayaang makita ng iba ang series na ito';

  @override
  String get seriesSaveVideoAction => 'I-save bilang isang video';

  @override
  String get seriesSaveVideoBody =>
      'Sunod-sunod ang lahat ng episode mo, sa isang video.';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return '$available lang sa $total episode ang available ngayon. Hindi masasama sa video ang iba.';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'Dina-download ang mga episode: $done sa $total';
  }

  @override
  String get seriesSaveVideoJoining => 'Pinagsasama ang mga episode mo';

  @override
  String get seriesSaveVideoKeepOpen =>
      'Panatilihing bukas ang Divine hanggang matapos.';

  @override
  String get seriesSaveVideoDownloadFailed =>
      'Hindi ma-download ang lahat ng episode. I-check ang connection mo at subukan ulit.';

  @override
  String get seriesSaveVideoFailed =>
      'Hindi ma-save ang series mo bilang isang video. Subukan ulit.';

  @override
  String get seriesEditVideoAction => 'I-edit bago i-save';

  @override
  String get seriesEditVideoPreparing => 'Inihahanda ang mga episode mo';

  @override
  String get seriesEditVideoFailed =>
      'Hindi mabuksan ang series mo sa editor. Subukan ulit.';

  @override
  String get seriesDeleteAction => 'Burahin ang series';

  @override
  String get seriesDeleteConfirmTitle => 'Burahin ang series?';

  @override
  String get seriesDeleteConfirmBody =>
      'Aalisin nito ang series sa mga relay. Hindi mabubura ang mga video sa series.';

  @override
  String get seriesDeleteFailed => 'Hindi nabura ang series';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      'Mawawala ang pinili mong cover kapag nag-save ka. Ikaw lang ang makakakita ng listahan ng mga episode. Nakikita pa rin ang pangalan, description, at tags.';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      'Mawawala ang pinili mong cover kapag nag-save ka. Ie-encrypt ang listahan ng mga episode kaya ikaw lang ang makakakita nito. Nakikita pa rin ang pangalan, description, at tags, at puwedeng manatili ang mga kopyang naipamahagi na.';

  @override
  String get seriesEditTitle => 'I-edit ang series';

  @override
  String get listEditTitle => 'I-edit ang list';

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
  String get listShareButton => 'I-share';

  @override
  String get listManageButton => 'Pamahalaan';

  @override
  String get peopleListsManagePeopleButton => 'Pamahalaan ang mga tao';

  @override
  String get listShareFailed => 'Hindi na-share ang list na ito. Subukan ulit.';

  @override
  String get listSave => 'I-save';

  @override
  String get listContinue => 'Magpatuloy';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed =>
      'Hindi na-update ang list na ito. Subukan ulit.';

  @override
  String get listMakePrivateTitle => 'Gawing private ang list na ito?';

  @override
  String get listMakePrivateWarning =>
      'Ie-encrypt ang mga video kaya ikaw lang ang makakakita. Nakikita pa rin ang pangalan, description, tags, at cover, at puwedeng manatili ang mga kopyang naipamahagi na.';

  @override
  String get listMakePublicTitle => 'Gawing public ang list na ito?';

  @override
  String get listMakePublicWarning =>
      'Makikita ng kahit sino na may link ang list na ito at ang mga video nito.';

  @override
  String listShareSubject(String name) {
    return '$name sa Divine';
  }

  @override
  String get listCreate => 'Gumawa';

  @override
  String get listCreateFailed => 'Hindi nagawa ang listahan';

  @override
  String get keyManagementTitle => 'Mga Nostr key';

  @override
  String get keyManagementWhatAreKeys => 'Ano ang Nostr keys?';

  @override
  String get keyManagementExplanation =>
      'Ang iyong Nostr identity ay isang cryptographic key pair:\n\n• Ang public key mo (npub) ay parang username mo - puwede mong i-share nang malaya\n• Ang private key mo (nsec) ay parang password mo - itago mo ito!\n\nAng nsec mo ang magbibigay sa iyo ng access sa account mo sa anumang Nostr app.';

  @override
  String get keyManagementImportTitle => 'Mag-import ng Existing na Key';

  @override
  String get keyManagementImportSubtitle =>
      'May Nostr account ka na? I-paste ang private key mo (nsec) para ma-access dito.';

  @override
  String get keyManagementImportButton => 'Mag-import ng Key';

  @override
  String get keyManagementImportWarning => 'Papalitan nito ang current key mo!';

  @override
  String get keyManagementBackupTitle => 'I-backup ang Key Mo';

  @override
  String get keyManagementBackupSubtitle =>
      'I-save ang private key mo (nsec) para magamit ang account mo sa ibang Nostr apps.';

  @override
  String get keyManagementCopyNsec => 'Kopyahin ang Private Key Ko (nsec)';

  @override
  String get keyManagementNeverShare =>
      'Huwag i-share ang nsec mo sa kahit kanino!';

  @override
  String get keyManagementKeycastRemoteSigning =>
      'Nasa login service ng Divine ang key mo, hindi sa device na ito. Kumpirmahin ang password mo at kukunin namin ito.';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      'Nasa login service ng Divine nakatago ang key mo. Ilagay ang password ng account mo at kukunin namin ito.';

  @override
  String get keyManagementKeycastCopyKey => 'Kopyahin ang key';

  @override
  String get keyManagementKeycastCopyBlocked =>
      'Hinarangan ng device mo ang pagkopya, kaya hindi nakarating sa clipboard ang key mo.';

  @override
  String get keyManagementKeycastWrongPassword =>
      'Hindi tugma ang password. Subukan muli.';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      'Sobrang dami nang subok. Isara ito at magsimula ulit.';

  @override
  String get keyManagementKeycastRateLimited =>
      'Sobrang dami nang hiling para sa key. Maghintay ng ilang minuto at subukan muli.';

  @override
  String get keyManagementKeycastSignInAgain =>
      'Nag-expire na ang session mo. Mag-sign in muli para makopya ang key mo.';

  @override
  String get keyManagementKeycastEmailUnverified =>
      'I-verify ang email address mo bago kopyahin ang key.';

  @override
  String get keyManagementKeycastDenied =>
      'Ang Divine ang nangangalaga sa mga key ng account na ito, kaya hindi ito makokopya dito.';

  @override
  String get keyManagementKeycastNoKey =>
      'Walang key na nakatala para sa account na ito.';

  @override
  String get keyManagementKeycastGenericFailure =>
      'Hindi maabot ang login service. Subukan ulit.';

  @override
  String get keyManagementRestrictedTitle =>
      'Pinamamahalaan ng Divine ang mga key mo';

  @override
  String get keyManagementRestrictedBody =>
      'Para manatiling ligtas ang account mo, hindi available dito ang key backup at pag-import ng ibang key.';

  @override
  String get keyManagementPasteKey => 'Pakipasta ang private key mo';

  @override
  String get keyManagementInvalidFormat =>
      'Invalid na format ng key. Kailangang mag-umpisa sa \"nsec1\"';

  @override
  String get keyManagementConfirmImportTitle => 'I-import ang Key na Ito?';

  @override
  String get keyManagementConfirmImportBody =>
      'Papalitan nito ang kasalukuyang identity mo ng na-import.\n\nMawawala ang current key mo maliban kung na-backup mo na muna.';

  @override
  String get keyManagementImportConfirm => 'I-import';

  @override
  String get keyManagementImportSuccess => 'Matagumpay na na-import ang key!';

  @override
  String get keyManagementImportFailed =>
      'Hindi na-import ang key. Subukan ulit.';

  @override
  String get keyManagementExportSuccess =>
      'Nakopya ang private key sa clipboard!\n\nItago ito sa ligtas na lugar.';

  @override
  String get keyManagementExportFailed =>
      'Hindi na-export ang key. Subukan ulit.';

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
  String get keyManagementYourPublicKeyLabel => 'Ang public key mo (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => 'Kopyahin ang public key';

  @override
  String get keyManagementPublicKeyCopied => 'Nakopya ang public key';

  @override
  String get saveOriginalSavedToCameraRoll => 'Na-save sa Camera Roll';

  @override
  String get saveOriginalShare => 'I-share';

  @override
  String get saveOriginalDone => 'Tapos na';

  @override
  String get saveOriginalPhotosAccessNeeded => 'Kailangan ng Access sa Photos';

  @override
  String get saveOriginalPhotosAccessMessage =>
      'Para mag-save ng video, payagan ang access sa Photos sa Settings.';

  @override
  String get saveOriginalOpenSettings => 'Buksan ang Settings';

  @override
  String get saveOriginalNotNow => 'Hindi muna';

  @override
  String get saveOriginalDownloadFailed => 'Hindi Nag-download';

  @override
  String get saveOriginalDismiss => 'Isantabi';

  @override
  String get saveOriginalDownloadingVideo => 'Nagda-download ng Video';

  @override
  String get saveOriginalSavingToCameraRoll => 'Sini-save sa Camera Roll';

  @override
  String get saveOriginalFetchingVideo =>
      'Kinukuha ang video mula sa network...';

  @override
  String get saveOriginalSavingVideo =>
      'Sini-save ang original na video sa camera roll mo...';

  @override
  String get soundTitle => 'Sound';

  @override
  String get soundOriginalSound => 'Original na sound';

  @override
  String get soundSourceVideo => 'Pinagmulang video';

  @override
  String get soundNoVideosYet => 'Wala pang video';

  @override
  String get soundBeFirstToUse => 'Maging unang gumamit ng sound na ito!';

  @override
  String get soundFailedToLoadVideos => 'Hindi na-load ang mga video';

  @override
  String get soundRetry => 'Subukan ulit';

  @override
  String get soundVideosUnavailable => 'Hindi available ang mga video';

  @override
  String get soundCouldNotLoadDetails => 'Hindi na-load ang detalye ng video';

  @override
  String get soundPreview => 'Preview';

  @override
  String get soundStop => 'Itigil';

  @override
  String get soundUseSound => 'Gamitin ang Sound';

  @override
  String get soundNoVideoCount => 'Wala pang video';

  @override
  String get soundOneVideo => '1 video';

  @override
  String soundVideoCount(int count) {
    return '$count mga video';
  }

  @override
  String get soundUnableToPreview =>
      'Hindi ma-preview ang sound - walang available na audio';

  @override
  String get soundPreviewFailed => 'Hindi na-play ang preview. Subukan ulit.';

  @override
  String get soundViewSource => 'Tingnan ang source';

  @override
  String get soundCreditEdited => 'in-edit';

  @override
  String get soundCloseTooltip => 'Isara';

  @override
  String get legalTitle => 'Legal';

  @override
  String get legalTermsOfService => 'Mga Tuntunin ng Serbisyo';

  @override
  String get legalTermsOfServiceSubtitle =>
      'Mga terms at kondisyon ng paggamit';

  @override
  String get legalPrivacyPolicy => 'Patakaran sa Privacy';

  @override
  String get legalPrivacyPolicySubtitle => 'Paano namin ina-handle ang data mo';

  @override
  String get legalSafetyStandards => 'Mga Pamantayan sa Kaligtasan';

  @override
  String get legalSafetyStandardsSubtitle =>
      'Mga community guidelines at kaligtasan';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => 'Patakaran sa copyright at takedown';

  @override
  String get legalOpenSourceLicenses => 'Mga open source license';

  @override
  String get legalOpenSourceLicensesSubtitle =>
      'Mga attribution sa third-party packages';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return 'Hindi nabuksan ang $pageName';
  }

  @override
  String get categoryAction => 'Action';

  @override
  String get categoryAdventure => 'Adventure';

  @override
  String get categoryAnimals => 'Mga Hayop';

  @override
  String get categoryAnimation => 'Animation';

  @override
  String get categoryArchitecture => 'Arkitektura';

  @override
  String get categoryArt => 'Sining';

  @override
  String get categoryAutomotive => 'Automotive';

  @override
  String get categoryAwardShow => 'Award Show';

  @override
  String get categoryAwards => 'Mga Award';

  @override
  String get categoryBaseball => 'Baseball';

  @override
  String get categoryBasketball => 'Basketball';

  @override
  String get categoryBeauty => 'Beauty';

  @override
  String get categoryBeverage => 'Inumin';

  @override
  String get categoryCars => 'Mga Sasakyan';

  @override
  String get categoryCelebration => 'Pagdiriwang';

  @override
  String get categoryCelebrities => 'Mga Celebrity';

  @override
  String get categoryCelebrity => 'Celebrity';

  @override
  String get categoryCityscape => 'Cityscape';

  @override
  String get categoryComedy => 'Comedy';

  @override
  String get categoryConcert => 'Konsiyerto';

  @override
  String get categoryCooking => 'Pagluluto';

  @override
  String get categoryCostume => 'Kostyum';

  @override
  String get categoryCrafts => 'Crafts';

  @override
  String get categoryCrime => 'Krimen';

  @override
  String get categoryCulture => 'Kultura';

  @override
  String get categoryDance => 'Sayaw';

  @override
  String get categoryDiy => 'DIY';

  @override
  String get categoryDrama => 'Drama';

  @override
  String get categoryEducation => 'Edukasyon';

  @override
  String get categoryEmotional => 'Emotional';

  @override
  String get categoryEmotions => 'Mga Damdamin';

  @override
  String get categoryEntertainment => 'Entertainment';

  @override
  String get categoryEvent => 'Event';

  @override
  String get categoryFamily => 'Pamilya';

  @override
  String get categoryFans => 'Mga Fan';

  @override
  String get categoryFantasy => 'Fantasy';

  @override
  String get categoryFashion => 'Estilo';

  @override
  String get categoryFestival => 'Pista';

  @override
  String get categoryFilm => 'Pelikula';

  @override
  String get categoryFitness => 'Fitness';

  @override
  String get categoryFood => 'Pagkain';

  @override
  String get categoryFootball => 'Football';

  @override
  String get categoryFurniture => 'Muwebles';

  @override
  String get categoryGaming => 'Gaming';

  @override
  String get categoryGolf => 'Golf';

  @override
  String get categoryGrooming => 'Grooming';

  @override
  String get categoryGuitar => 'Gitara';

  @override
  String get categoryHalloween => 'Halloween';

  @override
  String get categoryHealth => 'Kalusugan';

  @override
  String get categoryHockey => 'Hockey';

  @override
  String get categoryHoliday => 'Holiday';

  @override
  String get categoryHome => 'Bahay';

  @override
  String get categoryHomeImprovement => 'Home Improvement';

  @override
  String get categoryHorror => 'Horror';

  @override
  String get categoryHospital => 'Ospital';

  @override
  String get categoryHumor => 'Humor';

  @override
  String get categoryInteriorDesign => 'Interior Design';

  @override
  String get categoryInterview => 'Interview';

  @override
  String get categoryKids => 'Mga Bata';

  @override
  String get categoryLifestyle => 'Lifestyle';

  @override
  String get categoryMagic => 'Magic';

  @override
  String get categoryMakeup => 'Makeup';

  @override
  String get categoryMedical => 'Medikal';

  @override
  String get categoryMusic => 'Musika';

  @override
  String get categoryMystery => 'Misteryo';

  @override
  String get categoryNature => 'Kalikasan';

  @override
  String get categoryNews => 'Balita';

  @override
  String get categoryOutdoor => 'Outdoor';

  @override
  String get categoryParty => 'Party';

  @override
  String get categoryPeople => 'Mga Tao';

  @override
  String get categoryPerformance => 'Performance';

  @override
  String get categoryPets => 'Mga Alagang Hayop';

  @override
  String get categoryPolitics => 'Pulitika';

  @override
  String get categoryPrank => 'Prank';

  @override
  String get categoryPranks => 'Mga Prank';

  @override
  String get categoryRealityShow => 'Reality Show';

  @override
  String get categoryRelationship => 'Relasyon';

  @override
  String get categoryRelationships => 'Mga Relasyon';

  @override
  String get categoryRomance => 'Romansa';

  @override
  String get categorySchool => 'Eskwela';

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
  String get categorySocialGathering => 'Pagtitipon';

  @override
  String get categorySocialMedia => 'Social Media';

  @override
  String get categorySports => 'Sports';

  @override
  String get categoryTalkShow => 'Talk Show';

  @override
  String get categoryTech => 'Tech';

  @override
  String get categoryTechnology => 'Teknolohiya';

  @override
  String get categoryTelevision => 'Telebisyon';

  @override
  String get categoryToys => 'Mga Laruan';

  @override
  String get categoryTransportation => 'Transportasyon';

  @override
  String get categoryTravel => 'Travel';

  @override
  String get categoryUrban => 'Urban';

  @override
  String get categoryViolence => 'Karahasan';

  @override
  String get categoryVlog => 'Vlog';

  @override
  String get categoryVlogging => 'Vlogging';

  @override
  String get categoryWrestling => 'Wrestling';

  @override
  String get profileSetupUploadStaged =>
      'Na-upload na — i-tap ang I-save para ilapat';

  @override
  String inboxBlockedUser(String displayName) {
    return 'Na-block si $displayName';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return 'Na-unblock si $displayName';
  }

  @override
  String get inboxRemovedConversation => 'Inalis ang conversation';

  @override
  String get inboxRestorePausedTitle => 'May mga chat na hindi pa tapos ibalik';

  @override
  String get conversationRestorePausedTitle =>
      'Hindi pa tapos ibalik ang chat na ito';

  @override
  String get inboxRestoreRetryAction => 'Subukan ulit';

  @override
  String get inboxRestoringMessages => 'Ibinabalik ang mga message mo…';

  @override
  String get inboxEmptyTitle => 'Wala pang messages';

  @override
  String get inboxEmptySubtitle => 'Hindi ka kakagatin ng + button na \'yan.';

  @override
  String get inboxLoadErrorTitle => 'Hindi na-load ang mga mensahe';

  @override
  String get inboxLoadErrorSubtitle =>
      'Suriin ang koneksyon mo at subukan ulit.';

  @override
  String get inboxFilterAll => 'Lahat';

  @override
  String get inboxFilterUnread => 'Hindi pa nababasa';

  @override
  String get dmBlockedThreadTitle => 'Na-block mo ang account na ito';

  @override
  String get dmBlockedThreadBody =>
      'Nananatili rito ang mga mensahe para mabasa o ma-screenshot mo. Mag-unblock para makasagot.';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return 'Na-block mo si $name';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Na-block mo ang $count tao rito',
      one: 'Na-block mo ang $count tao rito',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'Nananatili rito ang mga mensahe para mabasa o ma-screenshot mo. I-unblock mula sa profile nila para makasagot.';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nakatago rito ang mga mensahe nila. Nakikita pa rin nila ang mga ipinapadala mo.',
      one: 'Nakatago rito ang mga mensahe nila. Nakikita pa rin nila ang mga ipinapadala mo.',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bagong chat nang wala sila',
      one: 'Bagong chat nang wala sila',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => 'Nakatagong mensahe';

  @override
  String get dmHiddenMessageShowAction => 'Ipakita';

  @override
  String get dmUnresolvedThreadTitle => 'Hindi na-load ang usapang ito';

  @override
  String get dmUnresolvedThreadBody =>
      'Bumalik ka at buksan ulit ito. Makakasagot ka na pagka-load nito.';

  @override
  String get inboxFilterBlocked => 'Naka-block';

  @override
  String get inboxBlockedEmptyTitle => 'Walang naka-block na chat';

  @override
  String get inboxBlockedEmptySubtitle =>
      'Lumalabas dito ang mga account na bina-block mo.';

  @override
  String get inboxBlockedNoMessages => 'Walang mensahe';

  @override
  String get inboxUnreadEmptyTitle => 'Nabasa mo na lahat';

  @override
  String get inboxUnreadEmptySubtitle => 'Walang hindi pa nababasang mensahe.';

  @override
  String get inboxSearchHint => 'Maghanap ng mga mensahe';

  @override
  String get inboxSupportRowTitle => 'Moderasyon ng Divine';

  @override
  String get inboxSupportRowSubtitle =>
      'Mga bug, moderation, usaping account — nakikinig kami.';

  @override
  String get inboxSearchEmptyTitle => 'Walang tugma';

  @override
  String get inboxSearchEmptySubtitle => 'Subukan ang ibang pangalan o salita.';

  @override
  String inboxActionReport(String displayName) {
    return 'I-report si $displayName';
  }

  @override
  String inboxActionBlock(String displayName) {
    return 'I-block si $displayName';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return 'I-unblock si $displayName';
  }

  @override
  String get inboxActionRemove => 'Alisin ang conversation';

  @override
  String get inboxRemoveConfirmTitle => 'Alisin ang conversation?';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return 'Aalisin nito sa iyong inbox ang usapan mo kay $displayName. Kung magme-message ulit siya, magsisimula ng bagong usapan.';
  }

  @override
  String get inboxRemoveConfirmConfirm => 'Alisin';

  @override
  String get inboxCollabInviteCardTitle => 'Imbitasyon bilang collaborator';

  @override
  String get inboxCollabInviteCardUntitledVideo => 'Video na walang pamagat';

  @override
  String get clickableTextViewVideoLink => 'Tingnan ang video';

  @override
  String get messageExternalLinkDialogTitle => 'Buksan ang external na link?';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'Papunta ang link na ito sa isang external na site at baka hindi ito ligtas:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => 'Buksan';

  @override
  String get inboxCollabInviteCoPostButton => 'Co-post';

  @override
  String get inboxCollabInviteNotMineButton => 'Hindi akin';

  @override
  String get inboxCollabInvitePreviewTitle => 'Imbitasyon sa co-post';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return 'Imbitasyon sa co-post mula kay $displayName';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      'Idaragdag ng co-posting ang video na ito sa timeline mo bilang collaboration.';

  @override
  String get inboxCollabInviteAcceptedStatus => 'Tinanggap';

  @override
  String get inboxCollabInviteIgnoredStatus => 'Binalewala';

  @override
  String get inboxCollabInviteAcceptError => 'Hindi natanggap. Subukan ulit.';

  @override
  String get inboxCollabInviteSentStatus => 'Naipadala ang imbitasyon';

  @override
  String get inboxSharedVideoPreview => 'Nagbahagi ng video';

  @override
  String get inboxFileMessageFile => 'File';

  @override
  String get inboxFileMessagePhoto => 'Larawan';

  @override
  String get inboxFileMessageUnopenable =>
      'Hindi pa ito kayang buksan ng Divine.';

  @override
  String get inboxFilePreviewFile => 'Nagpadala ng file';

  @override
  String get inboxFilePreviewPhoto => 'Nagpadala ng larawan';

  @override
  String get inboxFilePreviewVideo => 'Nagpadala ng video';

  @override
  String get inboxFilePreviewAudio => 'Nagpadala ng audio message';

  @override
  String get inboxVoiceMessageLabel => 'Voice message';

  @override
  String get inboxVoiceMessagePlay => 'I-play ang voice message';

  @override
  String get inboxVoiceMessagePause => 'I-pause ang voice message';

  @override
  String get inboxVoiceMessageLoading => 'Nilo-load ang voice message';

  @override
  String get inboxVoiceMessagePosition => 'Posisyon sa voice message';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$position ng $duration';
  }

  @override
  String get inboxVoiceMessageFailed =>
      'Hindi na-load ang voice message na ito. I-tap ang play para subukan ulit.';

  @override
  String get inboxVoiceMessageGone =>
      'Hindi na available ang voice message na ito.';

  @override
  String get inboxVoiceMessageUnplayable =>
      'Hindi mape-play dito ang voice message na ito.';

  @override
  String get inboxConversationCollabInvitePreview =>
      'Imbitasyon bilang collaborator';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return 'In-imbita ka bilang collaborator sa $title: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return 'In-imbita ka bilang collaborator sa isang video: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count collaborator invite ang hindi naipadala.',
      one: '$count collaborator invite ang hindi naipadala.',
    );
    return 'Nai-post ang video, pero $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      'Hindi namin matukoy kung kanino ang thread na ito. Buksan ulit ito mula sa iyong inbox.';

  @override
  String get dmSendBlockedMessage =>
      'Opisyal na Divine accounts lang ang pwede mong ma-message';

  @override
  String get dmSendBlockedRetiredMessage =>
      'Walang nagbabasa ng usapang ito. Mag-message na lang sa Divine Moderation.';

  @override
  String get dmDeleteRefusedMessage => 'Hindi na-delete para sa lahat.';

  @override
  String get dmDeleteRefusedDetails =>
      'Maaaring nakikita pa rin ng ilang tao ang mensaheng ito.';

  @override
  String get dmRetiredThreadClosedTitle => 'Sarado na ang usapang ito.';

  @override
  String get dmFormerModerationAccountName => 'Dating account ng moderasyon';

  @override
  String get dmNoteToSelfName => 'Ako';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'Hindi maaalis ang abisong ito mula sa Divine Moderation.';

  @override
  String get dmRetiredThreadClosedBody =>
      'Inilipat namin ang Divine Moderation sa bagong account. Wala nang nagbabasa nito.';

  @override
  String get dmRetiredThreadOpenSupport => 'I-message ang Divine Moderation';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'Hindi naipadala ang message';

  @override
  String get dmResendFailedMessage => 'Hindi pa rin naipadala';

  @override
  String get dmSendFailedSubtitle =>
      'I-resend ito ngayon, o itigil ang pagsubok.';

  @override
  String get dmSendFailedRetry => 'Subukan ulit';

  @override
  String get dmSendPartialMessage =>
      'Naipadala, pero hindi nag-sync sa iba mong device';

  @override
  String get dmConversationLoadError => 'Hindi na-load ang mga message';

  @override
  String get dmConversationTyping => 'Nagta-type…';

  @override
  String get dmMessageInputHint => 'Magsabi ng kahit ano…';

  @override
  String get dmMessageBubbleSentHint => 'Naipadalang mensahe';

  @override
  String get dmMessageBubbleReceivedHint => 'Natanggap na mensahe';

  @override
  String get dmMessageBubbleLongPressHint => 'Mga aksyon sa mensahe';

  @override
  String get dmMessageBubbleFailedTapHint =>
      'I-resend o burahin ang mensaheng ito';

  @override
  String get dmMessageActionCopyText => 'Kopyahin ang text';

  @override
  String get dmMessageActionCopyVideoUrl => 'Kopyahin ang video URL';

  @override
  String get dmMessageActionDeleteForEveryone => 'Burahin para sa lahat';

  @override
  String get dmMessageActionReport => 'I-report';

  @override
  String get dmMessageActionRetrySend => 'Ipadala muli';

  @override
  String get dmMessageActionCancelSend => 'Itigil ang pagsubok';

  @override
  String get dmReactionAddCustomA11yLabel =>
      'Magdagdag ng custom na emoji reaction';

  @override
  String dmReelReplyComposerHint(String name) {
    return 'Mag-message kay $name…';
  }

  @override
  String get dmReelReplyComposerHintSelf => 'Sagutin ang sarili mo…';

  @override
  String get dmReelReplyComposerSemanticLabel => 'Tumugon sa reel na ito';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'Sinagot ang tanong mo: $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return 'Sinagot mo: $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => 'Sumagot gamit ang video';

  @override
  String get dmReelReplyViewChat => 'Tingnan ang chat';

  @override
  String get dmReelReplySentAnnouncement => 'Naipadala ang tugon';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return 'Nag-react ng $emoji';
  }

  @override
  String get dmReelReplyFailed => 'Hindi maipadala';

  @override
  String get dmReelReplyUnverified => 'Hindi makumpirma ang pagpapadala';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'Reaction mo: $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return 'Nag-react si $name ng $emoji';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'Ipinapadala ang reaction: $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return 'Hindi naipadala ang iyong $emoji reaction. I-double tap para subukan ulit';
  }

  @override
  String get dmReactionChipRetryAnnouncement => 'Sinusubukan ulit ang reaction';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      'Tapusin munang alisin ang dati mong reaksyon bago magdagdag ng bago.';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'Mga reaksyon';

  @override
  String get dmReactionsViewA11yLabel => 'Tingnan kung sino ang nag-react';

  @override
  String get dmReactionRemoveAction => 'Alisin';

  @override
  String get dmReactionRetryAction => 'Subukan muli';

  @override
  String get dmFormatBold => 'Makapal';

  @override
  String get dmFormatItalic => 'Pahilis';

  @override
  String get dmFormatStrikethrough => 'May guhit';

  @override
  String get dmFormatCode => 'Code';

  @override
  String get dmStatusFailed => 'Nabigong ipadala';

  @override
  String get dmStatusNotSentToEveryone => 'Hindi lahat nakatanggap';

  @override
  String get dmStatusNotSent => 'Hindi naipadala';

  @override
  String get inboxConversationActionsSheetLabel => 'Mga aksyon sa usapan';

  @override
  String inboxConversationTileLabel(String displayName) {
    return 'Usapan kay $displayName';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return 'Hindi pa nababasa, Usapan kay $displayName';
  }

  @override
  String get inboxConversationTileLongPressHint =>
      'Ipakita ang mga aksyon sa usapan';

  @override
  String get exploreSearchHint => 'Maghanap...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '$count na video';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'Hindi na-update ang subscription. Subukan ulit.';

  @override
  String get curatedListEmptyTitle => 'Walang video sa listahang ito';

  @override
  String get curatedListEmptySubtitle =>
      'Magdagdag ng mga video para magsimula';

  @override
  String get curatedListLoadingVideos => 'Naglo-load ng mga video...';

  @override
  String get curatedListFailedToLoad => 'Hindi na-load ang listahan';

  @override
  String get curatedListVideoNotAvailable => 'Hindi available ang video';

  @override
  String get curatedListActionsTooltip => 'Mga aksyon sa list';

  @override
  String get curatedListDeleteConfirmTitle => 'Burahin ang list?';

  @override
  String get curatedListDeleteConfirmBody =>
      'Aalisin nito ang list sa mga relay. Hindi mabubura ang mga video sa list.';

  @override
  String get curatedListDeletedSnack => 'Binura ang list';

  @override
  String get curatedListDeleteFailed => 'Hindi nabura ang list';

  @override
  String get peopleListsActionsTooltip => 'Mga aksyon sa list';

  @override
  String get listDeleteAction => 'Burahin ang list';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => 'Burahin ang list?';

  @override
  String get peopleListsDeleteConfirmBody =>
      'Aalisin nito ang list para sa lahat. Hindi maa-unfollow ang mga taong nasa loob nito.';

  @override
  String get peopleListsDeleteFailed => 'Hindi nabura ang list';

  @override
  String get commonRetry => 'Subukan ulit';

  @override
  String get commonSomethingWentWrong => 'May nangyaring problema';

  @override
  String get commonDelete => 'Burahin';

  @override
  String get commonCancel => 'Kanselahin';

  @override
  String get commonBack => 'Bumalik';

  @override
  String get commonReload => 'I-reload';

  @override
  String get commonClose => 'Isara';

  @override
  String get commonNotNow => 'Hindi muna';

  @override
  String get commonLoading => 'Naglo-load';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'Hindi na-update ang cover. Subukan ulit.';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement => 'Na-update ang cover';

  @override
  String get videoMetadataC2paMissingTitle =>
      'I-post nang walang content credentials?';

  @override
  String get videoMetadataC2paMissingBody =>
      'Hindi kami nakapaglagay ng content credentials sa video na ito. I-regenerate para subukan ulit, o i-post na lang ito.';

  @override
  String get videoMetadataC2paMissingNote =>
      'Kailangan ng internet connection ang content credentials.';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'Hindi sumagot ang content credential service. Hindi ito problema ng koneksyon mo.';

  @override
  String get videoMetadataC2paMissingRegenerate => 'I-regenerate';

  @override
  String get videoMetadataC2paMissingSkip => 'Laktawan';

  @override
  String get videoMetadataC2paUnavailableTitle =>
      'Walang content credentials sa bersyong ito';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'Hindi makapaglagay ng content credentials sa mga video mo ang bersyong ito ng Divine. Puwede mo pa rin silang i-post gaya ng dati.';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'I-install ang Divine mula sa Zapstore o Google Play para makapagdagdag ng content credentials.';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'I-install ang Divine mula sa App Store para makapagdagdag ng content credentials.';

  @override
  String get videoMetadataAnimatedStickersMissingTitle =>
      'Hindi na-download ang animation';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return 'Hindi namin ma-download ang animation para sa $names. Subukan ulit, o magpatuloy gamit ang hindi gumagalaw na bersyon.';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill =>
      'Gamitin ang hindi gumagalaw';

  @override
  String get videoMetadataLooksMissingTitle => 'Hindi na-download ang effect';

  @override
  String get videoMetadataLooksMissingBody =>
      'Hindi namin ma-download ang isang effect sa video na ito. Subukan ulit, o magpatuloy nang wala ito.';

  @override
  String get videoMetadataLooksMissingLeaveOut => 'Magpatuloy nang wala ito';

  @override
  String get videoMetadataGenerationFailed => 'Nabigo ang paggawa';

  @override
  String get videoMetadataTags => 'Mga Tag';

  @override
  String get videoMetadataExpiration => 'Pag-expire';

  @override
  String get videoMetadataExpirationNotExpire => 'Hindi mag-e-expire';

  @override
  String get videoMetadataExpirationOneDay => '1 araw';

  @override
  String get videoMetadataExpirationOneWeek => '1 linggo';

  @override
  String get videoMetadataExpirationOneMonth => '1 buwan';

  @override
  String get videoMetadataExpirationOneYear => '1 taon';

  @override
  String get videoMetadataExpirationOneDecade => '1 dekada';

  @override
  String get videoMetadataContentWarnings => 'Mga Babala sa Content';

  @override
  String get videoEditorStickers => 'Mga Sticker';

  @override
  String get trendingTitle => 'Trending';

  @override
  String get libraryDeleteConfirm => 'Burahin';

  @override
  String get libraryWebUnavailableHeadline =>
      'Available ang Library sa mobile app';

  @override
  String get libraryWebUnavailableDescription =>
      'Naka-save sa device mo ang mga draft at clip, kaya buksan ang Divine sa phone mo para i-manage ang mga ito.';

  @override
  String get librarySeriesGuideTitle => 'Paano gumagana ang mga series';

  @override
  String get librarySeriesIntro =>
      'Ang series ay koleksyon ng mga video mo na puwedeng panoorin ng iba nang sunod-sunod.';

  @override
  String get librarySeriesVisibility =>
      'Makikita ng lahat ang pangalan at description ng series mo kahit wala ka pang idinadagdag na episode.';

  @override
  String get librarySeriesAddHelp =>
      'Piliin ang mga video na na-post mo na ayon sa pagkakasunod na gusto mong i-play. Kapag inilipat mo ang video sa ibang series, mawawala ito sa una.';

  @override
  String get librarySeriesPostHelp =>
      'Pumili ng series sa “Mga detalye ng post”. Magiging episode lang ang draft kapag nai-post mo na ito.';

  @override
  String get librarySeriesManageHelp =>
      'I-tap ang series para i-edit ang mga detalye nito. Kahit alisin mo ang episode sa series, mananatili ang video sa profile mo.';

  @override
  String get librarySeriesOrderHelp =>
      'I-drag ang anim na tuldok sa tabi ng episode para ilipat ito. Pagkatapos, i-tap ang checkmark para i-save ang mga pagbabago. Ang unang video ang episode 1.';

  @override
  String get librarySeriesSignIn =>
      'Mag-sign in para gumawa at mamahala ng mga series.';

  @override
  String get librarySeriesEdit => 'I-edit ang series';

  @override
  String get libraryNoDraftsForSeries => 'Walang draft na maidaragdag';

  @override
  String get librarySeriesAddDrafts => 'Magdagdag ng mga draft';

  @override
  String get libraryTabDrafts => 'Mga Draft';

  @override
  String get libraryTabClips => 'Mga Clip';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => 'Mula sa iba';

  @override
  String get libraryScheduledSectionTitle => 'Naka-schedule';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return 'Lalabas $time';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'Hinihintay ang server';

  @override
  String get libraryScheduledBadgeFailed => 'Hindi lumabas';

  @override
  String get libraryScheduledBadgeUploading => 'Ina-upload';

  @override
  String get libraryScheduledRemoteTitle => 'Naka-schedule sa ibang device';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return 'Iba pang aksyon para sa $title';
  }

  @override
  String get libraryScheduledActionReschedule => 'Palitan ang oras';

  @override
  String get libraryScheduledActionPublishNow => 'I-post ngayon';

  @override
  String get libraryScheduledActionRetry => 'Subukan ulit';

  @override
  String get libraryScheduledActionCancel => 'I-cancel ang post';

  @override
  String get libraryScheduledCancelTitle => 'I-cancel ang post na ito?';

  @override
  String get libraryScheduledCancelMessage =>
      'Babalik ito sa mga draft mo. Walang mapo-post.';

  @override
  String get libraryScheduledCancelConfirm => 'Oo, i-cancel';

  @override
  String get libraryScheduledCancelKeep => 'Huwag muna';

  @override
  String get libraryScheduledCancelledSnackbar =>
      'Na-cancel. Nasa mga draft mo na ulit.';

  @override
  String get libraryScheduledRescheduledSnackbar => 'Inilipat sa bagong oras.';

  @override
  String get libraryScheduledPublishedNowSnackbar => 'Na-post.';

  @override
  String get libraryScheduledRetryQueuedSnackbar => 'Sinusubukan ulit.';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar =>
      'Huli na — lumabas na ‘yon.';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'Hindi maabot ang relay. Subukan ulit mamaya.';

  @override
  String get libraryScheduledActionFailedSnackbar =>
      'Hindi gumana. Subukan ulit.';

  @override
  String get libraryDeleteSelectedClipsTooltip =>
      'Burahin ang mga napiling clip';

  @override
  String get libraryCloseSemanticLabel => 'Isara ang library';

  @override
  String get libraryStopSelectingClipsSemanticLabel =>
      'Ihinto ang pagpili ng mga clip';

  @override
  String get librarySelectClipsSemanticLabel => 'Pumili ng mga clip';

  @override
  String get libraryGridSizeLabel => 'Laki ng grid';

  @override
  String get libraryDisplayOptionsLabel => 'Pagkakasunod-sunod at laki ng grid';

  @override
  String get libraryMoreActionsSemanticLabel => 'Higit pang aksyon sa library';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count na hanay',
      one: '$count hanay',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'Piliin';

  @override
  String get librarySortNewestCreation => 'Pinakabagong ginawa';

  @override
  String get librarySortOldestCreation => 'Pinakalumang ginawa';

  @override
  String get librarySortLongestClip => 'Pinakamahabang clip';

  @override
  String get librarySortShortestClip => 'Pinakamaikling clip';

  @override
  String get librarySortSquareFirst => 'Unahin ang parisukat';

  @override
  String get librarySortVerticalFirst => 'Unahin ang patayo';

  @override
  String get libraryDeleteClipsWarning => 'Hindi na ito mababawi.';

  @override
  String get libraryPreparingVideo => 'Hinahanda ang video...';

  @override
  String libraryCreateVideo(int count) {
    return 'Gumawa ng Video ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip',
      one: '$count clip',
    );
    return '$_temp0 na-save sa $destination';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return '$successCount na-save, $failureCount ang nabigo';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return 'Hindi na-save sa $destination';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return 'Tinanggihan ang permission para sa $destination';
  }

  @override
  String get libraryGalleryImportLabel =>
      'Magdagdag ng clips mula sa gallery mo';

  @override
  String get libraryGalleryImportExplainerTitle => 'Ibalik ang mga clip mo';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'Ang maibabalik mo lang ay ang mga clip na kinunan mo gamit ang Divine camera. Vine-verify muna namin ang bawat isa gamit ang C2PA, para walang ibang mapunta sa clips mo.';

  @override
  String get libraryGalleryImportExplainerButton => 'Pumili ng clips';

  @override
  String get libraryGalleryImportTitle => 'Idagdag mula sa gallery';

  @override
  String get libraryGalleryImportItemWaiting => 'Naghihintay…';

  @override
  String get libraryGalleryImportItemChecking => 'Tinitingnan…';

  @override
  String get libraryGalleryImportItemAdded => 'Naidagdag sa clips mo';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary => 'Nasa clips mo na';

  @override
  String get libraryGalleryImportItemNotVerified =>
      'Hindi makumpirma na kinunan ito sa Divine';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      'Hindi ma-check ngayon. Subukan ulit mamaya.';

  @override
  String get libraryGalleryImportDone => 'Tapos na';

  @override
  String get librarySaveSelectedClipsTooltip =>
      'I-save ang mga napiling clip sa gallery mo';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Na-save ang $count clip nang walang proof, kaya hindi na makakabalik ang mga ito sa clips mo.',
      one:
          'Na-save ang $count clip nang walang proof, kaya hindi na makakabalik ang mga ito sa clips mo.',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => 'Mga detalye';

  @override
  String get libraryGallerySaveWarningTitle => 'Na-save nang walang proof';

  @override
  String get libraryGallerySaveWarningIntro =>
      'Ang mga clip lang na may proof na kinunan sila gamit ang Divine ang puwedeng bumalik mula sa gallery mo. Na-save nang walang proof ang mga kopya ng mga clip na ito.';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'Hindi maidagdag ang proof nito ngayon, baka dahil offline ka. Subukan ulit para mag-save ng kopyang may proof.';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'Gawa sa mga litrato ang mga stop-motion clip, at hindi puwedeng magdala ng proof ang mga iyon.';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'Hindi kayang magdagdag ng proof sa mga clip ng bersyong ito ng Divine.';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'Walang proof ang clip na ito, at hindi na ito maidadagdag ng Divine pagkatapos.';

  @override
  String get libraryGallerySaveWarningSavedWithProof =>
      'Na-save nang may proof';

  @override
  String get libraryGallerySaveSigning =>
      'Idinadagdag ang proof sa mga clip mo…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Sine-save ang clip $current sa $total…',
      one: 'Sine-save ang clip $current sa $total…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip ang nabura',
      one: '$count clip ang nabura',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => 'Bawiin';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: 'Awtomatikong made-delete sa loob ng $daysLeft araw',
      one: 'Awtomatikong made-delete bukas',
      zero: 'Awtomatikong made-delete ngayon',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts => 'Hindi na-load ang mga draft';

  @override
  String get libraryCouldNotLoadClips => 'Hindi na-load ang mga clip';

  @override
  String get libraryOpenErrorDescription =>
      'May nangyaring problema habang binubuksan ang library mo. Pwede mong subukan ulit.';

  @override
  String get libraryNoDraftsYetTitle => 'Wala Pang Draft';

  @override
  String get libraryNoDraftsYetSubtitle =>
      'Lalabas dito ang mga video na ise-save mo bilang draft';

  @override
  String get libraryNoSavedClipsTitle => 'Wala pang naka-save na clip';

  @override
  String get libraryNoSavedClipsSubtitle =>
      'Dito lalabas ang mga clip ng iba na ise-save mo.';

  @override
  String get libraryNoClipsYetTitle => 'Wala Pang Clip';

  @override
  String get libraryNoClipsYetSubtitle =>
      'Lalabas dito ang mga na-record mong video clip';

  @override
  String get libraryDraftDeletedSnackbar => 'Nabura ang draft';

  @override
  String get libraryDraftDeleteFailedSnackbar => 'Hindi nabura ang draft';

  @override
  String get libraryDraftDuplicatedSnackbar => 'Na-duplicate ang draft';

  @override
  String get libraryDraftDuplicateFailedSnackbar =>
      'Hindi na-duplicate ang draft';

  @override
  String get libraryDraftInProgressBadge => 'Ginagawa pa';

  @override
  String get libraryDraftActionPost => 'I-post';

  @override
  String get libraryDraftActionEdit => 'I-edit';

  @override
  String get libraryDraftActionDuplicate => 'I-duplicate';

  @override
  String get libraryDraftActionConvertToClip => 'Gawing clip';

  @override
  String get libraryDraftConvertingToClip => 'Ginagawang clip...';

  @override
  String get libraryDraftConvertedToClipSnackbar => 'Naging clip na ang draft';

  @override
  String get libraryDraftConvertToClipFailedSnackbar =>
      'Hindi na-convert ang draft';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'Hindi na-prepare ang text at stickers sa draft na ito. Buksan mo sa editor, tapos subukan ulit.';

  @override
  String get libraryDraftActionShare => 'I-share ang draft';

  @override
  String libraryDraftShareConfirm(String name) {
    return 'Magpapadala ng draft na puwedeng i-edit kay $name?';
  }

  @override
  String get libraryDraftShareNotice =>
      'Kasama ang mga orihinal na clip at edit history. Makikita ng pinadalhan ang mga tinanggal mo. Puwede niyang i-edit, i-post o ibalik ang kopya niya.';

  @override
  String get libraryDraftShareFailed => 'Hindi naipadala ang draft.';

  @override
  String get libraryDraftShareTooLarge =>
      'Masyadong malaki ang draft para maipadala.';

  @override
  String get dmSharedDraft => 'Na-share na draft';

  @override
  String get dmOpenDraft => 'I-import at i-edit';

  @override
  String get dmDraftImportFailed => 'Hindi na-import ang draft.';

  @override
  String get libraryDraftSent => 'Naipadala ang draft';

  @override
  String get libraryDraftActionDelete => 'Burahin ang draft';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title (kopya $number)';
  }

  @override
  String get libraryDeleteDraftTitle => 'Burahin ang Draft';

  @override
  String libraryDeleteDraftMessage(String title) {
    return 'Sigurado ka bang gusto mong burahin ang \"$title\"?';
  }

  @override
  String get libraryDeleteClipTitle => 'Burahin ang Clip';

  @override
  String get libraryDeleteClipMessage =>
      'Sigurado ka bang gusto mong burahin ang clip na ito?';

  @override
  String get libraryDeleteClipTrashNote =>
      'Mapupunta muna ang clip sa trash, kaya puwede mo pa itong i-restore.';

  @override
  String libraryClipDuration(String seconds) {
    return '${seconds}s';
  }

  @override
  String get libraryRecordVideo => 'Mag-record ng Video';

  @override
  String videoClipSemanticLabel(String duration) {
    return 'Video clip, $duration segundo';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'Naka-archive. $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'Wala pa sa gallery mo. $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'Nasa gallery mo nang walang content credentials. $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'Stop-motion clip, $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return 'Napili, numero $position';
  }

  @override
  String get videoClipSemanticValueNotSelected => 'Hindi napili';

  @override
  String get videoClipSemanticHintDisabled => 'Hindi pinagana';

  @override
  String get videoClipSemanticHintSelect => 'I-tap para piliin';

  @override
  String get videoClipSemanticHintDeselect => 'I-tap para alisin ang pagpili';

  @override
  String get videoClipSemanticHintPreview => 'I-tap para i-preview';

  @override
  String get routerInvalidCreator => 'Invalid na creator';

  @override
  String get routerInvalidHashtagRoute => 'Invalid na hashtag route';

  @override
  String get categoryGalleryCouldNotLoadVideos => 'Hindi na-load ang mga video';

  @override
  String get categoryGalleryNoVideosInCategory =>
      'Walang video sa category na ito';

  @override
  String get categoryGallerySortOptionsLabel => 'Mga sort option ng category';

  @override
  String get categoryGallerySortHot => 'Hot';

  @override
  String get categoryGallerySortNew => 'Bago';

  @override
  String get categoryGallerySortClassic => 'Classic';

  @override
  String get categoryGallerySortForYou => 'Para Sa\'yo';

  @override
  String get categoriesCouldNotLoadCategories =>
      'Hindi na-load ang mga category';

  @override
  String get categoriesNoCategoriesAvailable => 'Walang available na category';

  @override
  String get notificationsEmptyTitle => 'Wala pang activity';

  @override
  String get notificationsEmptySubtitle =>
      'Kapag nag-interact ang mga tao sa content mo, makikita mo dito';

  @override
  String get appsPermissionsTitle => 'Mga Integration Permission';

  @override
  String get appsPermissionsRevoke => 'I-revoke';

  @override
  String get appsPermissionsEmptyTitle =>
      'Walang naka-save na integration permission';

  @override
  String get appsPermissionsEmptySubtitle =>
      'Lalabas dito ang mga approved integration kapag may na-remember kang access approval.';

  @override
  String nostrAppPermissionTitle(String appName) {
    return 'Hinihingi ng $appName ang pag-apruba mo';
  }

  @override
  String get nostrAppPermissionDescription =>
      'Humihingi ng access ang app na ito gamit ang vetted sandbox ng Divine.';

  @override
  String get nostrAppPermissionOrigin => 'Pinagmulan';

  @override
  String get nostrAppPermissionMethod => 'Paraan';

  @override
  String get nostrAppPermissionCapability => 'Kakayahan';

  @override
  String get nostrAppPermissionEventKind => 'Uri ng event';

  @override
  String get nostrAppPermissionAllow => 'Payagan';

  @override
  String get appsDetailDefaultTitle => 'Integrated App';

  @override
  String get appsDetailNotFoundTitle => 'Hindi nakita ang integration';

  @override
  String get appsDetailNotFoundSubtitle =>
      'Hindi na available sa Divine ang aprubadong integration na ito.';

  @override
  String get appsDetailHowItWorksTitle => 'Paano ito gumagana';

  @override
  String get appsDetailHowItWorksBody =>
      'Ito ay aprubadong third-party app na tumatakbo sa loob ng Divine. Ang Divine lang ang nagbibigay ng mga na-review na kakayahan para sa integration na ito, at hinaharangan nito ang pag-navigate palabas ng mga aprubadong origin.';

  @override
  String get appsDetailAboutTitle => 'Tungkol dito';

  @override
  String get appsDetailPrimaryOriginTitle => 'Pangunahing origin';

  @override
  String get appsDetailApprovedOriginsTitle => 'Mga aprubadong origin';

  @override
  String get appsDetailCapabilitiesTitle => 'Mga available na kakayahan';

  @override
  String get appsDetailAskBeforeTitle => 'Magtanong bago';

  @override
  String get appsDetailOpenButton => 'Buksan ang Integration';

  @override
  String get appsDetailNoneDeclared => 'Wala pang naideklara';

  @override
  String get appsDirectoryTitle => 'Integrated Apps';

  @override
  String get appsDirectoryIntroTitle => 'Mga aprubadong third-party app';

  @override
  String get appsDirectoryIntroBody =>
      'Mga aprubadong third-party app na tumatakbo sa loob ng Divine';

  @override
  String get appsDirectoryErrorTitle => 'Hindi ma-load ang mga integrated app';

  @override
  String get appsDirectoryErrorSubtitle =>
      'Hilahin para subukan ulit ang mga aprubadong integration.';

  @override
  String get appsDirectoryEmptyTitle => 'Wala pang aprubadong integration';

  @override
  String get appsDirectoryEmptySubtitle =>
      'Lalabas dito ang mga aprubadong third-party app habang idinaragdag ng Divine.';

  @override
  String get appsDirectoryRefresh => 'I-refresh';

  @override
  String get appsDirectoryUnsupportedTitle =>
      'Tumatakbo sa Divine mobile ang Integrated Apps';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      'Available lang sa mobile ang mga aprubadong integration sa ngayon.';

  @override
  String get appsSandboxUnavailableTitle => 'Hindi available ang integration';

  @override
  String get appsSandboxUnavailableBody =>
      'Buksan ang mga aprubadong integration mula sa Integrated Apps tab para mailapat ng Divine ang tamang access policy.';

  @override
  String get appsSandboxLoadingTitle => 'Naglo-load ng integration';

  @override
  String get appsSandboxLoadingSubtitle =>
      'Sinusuri ang aprubadong integration bago i-launch.';

  @override
  String get appsSandboxBlockedTitle => 'Hinarangan para sa kaligtasan';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'Sinubukan ng integration na ito na lumabas sa aprubadong origin nito.\n\n$uri';
  }

  @override
  String get shareCopiedPostLink => 'Nakopya sa clipboard ang link sa post';

  @override
  String get shareCopiedEventJson =>
      'Nakopya sa clipboard ang Nostr event JSON';

  @override
  String get shareCopiedEventId => 'Nakopya sa clipboard ang Nostr event ID';

  @override
  String get authHeroTaglineAuthentic => 'Tunay na sandali.';

  @override
  String get authHeroTaglineHuman => 'Pagkamalikhain ng tao.';

  @override
  String get keyImportFailedToImport =>
      'Hindi na-import ang key o na-connect ang bunker';

  @override
  String get keyImportInvalidBunkerUrl => 'Hindi wastong bunker URL';

  @override
  String get keyImportInvalidFormat =>
      'Hindi wastong format. Gamitin ang nsec..., hex, ncryptsec1..., o bunker://...';

  @override
  String get keyImportInvalidNsecFormat =>
      'Hindi wastong nsec format. Dapat 63 characters';

  @override
  String get keyImportKeyFieldLabel => 'Private key o bunker URL';

  @override
  String get keyImportKeyRequired =>
      'Pakilagay ang iyong private key o bunker URL';

  @override
  String get keyImportPasswordRequired =>
      'Pakilagay ang password para sa naka-encrypt na key na ito';

  @override
  String get keyImportSecurityWarningBody =>
      'Huwag kailanman ibahagi ang iyong private key kahit kanino. Ang key na ito ay nagbibigay ng buong access sa iyong Nostr identity.';

  @override
  String get keyImportSecurityWarningTitle =>
      'Panatilihing secure ang iyong private key!';

  @override
  String get keyImportSubtitle =>
      'I-import ang iyong umiiral na Nostr identity gamit ang iyong private key o bunker URL.';

  @override
  String get keyImportTitle => 'I-import ang iyong\nNostr identity';

  @override
  String get commentAuthorYouIndicator => 'Ikaw';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return 'Tingnan ang profile ni $name';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'Burahin ang komento';

  @override
  String get commentOptionsEditSemanticLabel => 'I-edit ang komento';

  @override
  String get commentOptionsFlagContentLabel => 'I-flag ang Content';

  @override
  String get commentOptionsFlagContentSemanticLabel =>
      'I-flag ang content na ito';

  @override
  String get commentOptionsTitle => 'Mga Option';

  @override
  String get commentsEmptyClassicVineMessage =>
      'Ginagawa pa namin ang pag-import ng mga lumang komento mula sa archive. Hindi pa ito handa.';

  @override
  String get commentsEmptyClassicVineTitle => 'Classic Vine';

  @override
  String get commentsInputEditingLabel => 'Nag-e-edit';

  @override
  String get commentsInputSemanticHint => 'Magdagdag ng komento';

  @override
  String get commentsInputSemanticHintEdit => 'I-edit ang komento';

  @override
  String get commentsInputSemanticHintReply => 'Magdagdag ng reply';

  @override
  String get commentsInputSemanticLabel => 'Input ng komento';

  @override
  String get commentsInputSemanticLabelEdit => 'I-edit ang input';

  @override
  String get commentsInputSemanticLabelReply => 'Input ng reply';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return 'Tingnan ang profile ni $displayName';
  }

  @override
  String get classicsEmptyDescription => 'Naglo-load ang Classics archive';

  @override
  String get classicsEmptyTitle => 'Walang Nakitang Classics';

  @override
  String get classicsErrorTitle => 'Hindi ma-load ang Classics';

  @override
  String get classicsUnavailableDescription =>
      'Available lang ang Classics kapag nakakonekta sa mga Funnelcake relay.';

  @override
  String get classicsUnavailableSettingsHint =>
      'Lumipat sa isang Funnelcake-enabled na relay sa Settings para ma-access ang Classics archive.';

  @override
  String get classicsUnavailableTitle => 'Hindi Available ang Classics';

  @override
  String get hashtagFeedEmptySubtitle =>
      'Ikaw ang mauna! Mag-post ng video na may ganitong hashtag!';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return 'Walang nakitang video para sa #$hashtag';
  }

  @override
  String get hashtagFeedLoadingSubtitle =>
      'Maaaring tumagal ito nang ilang sandali';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return 'Naglo-load ng mga video tungkol sa #$hashtag...';
  }

  @override
  String get hashtagInputHint => 'Magdagdag ng hashtag... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle =>
      'Bumalik ka mamaya para sa bagong content';

  @override
  String get newDivinersTabEmptyTitle => 'Walang video sa Bagong Diviners';

  @override
  String get latestVideosTabEmptyTitle => 'Walang video sa Pinakabago';

  @override
  String get popularVideosContextTitle => 'Mga sikat na video';

  @override
  String get popularVideosEmptySubtitle =>
      'Bumalik ka mamaya para sa bagong content';

  @override
  String get popularVideosEmptyTitle => 'Walang video sa Popular Videos';

  @override
  String get popularVideosErrorTitle => 'Hindi ma-load ang mga trending video';

  @override
  String get popularVideosFeedSourceLabel => 'Source ng popular feed';

  @override
  String get trendingHashtagsLoading => 'Naglo-load ng mga hashtag...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return 'Tingnan ang mga video na naka-tag ng $hashtag';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return 'May-akda ng video: $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return 'Deskripsyon ng video: $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'Ang vision ng Divine ay bigyan ka ng tunay na algorithmic choice. Sa halip na ma-lock sa iisang black-box na algorithm, makakapili ka mula sa maraming paraan ng rekomendasyon:';

  @override
  String get forYouAlgorithmChoiceChronological =>
      'Chronological timeline mula sa mga creator na sinusundan mo';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'Inilalagay ka nito sa kontrol ng iyong atensyon sa halip na iwan ito sa platform. Dapat mong malaman kung paano ini-curate ang iyong feed at may kapangyarihan kang baguhin ito anumang oras.';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      'Mga custom feed na gawa ng komunidad para sa mga topic tulad ng musika, komedya, o sining';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed =>
      'Personalized na \"For You\" feed';

  @override
  String get forYouAlgorithmChoiceTitle =>
      'Ang Iyong Algorithm, Ang Iyong Pagpili';

  @override
  String get forYouAlgorithmChoiceTrending => 'Trending at popular na content';

  @override
  String get forYouAlgorithmCommentsDescription =>
      'Malakas na signal — sapat ang iyong interes para tumugon';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Pinapansin ng Divine kung paano ka nakikisalamuha sa content para maunawaan kung ano ang gusto mo. Sa tuwing manonood ka ng video, magbibigay ng reaction, mag-iiwan ng komento, o mag-re-repost nito, tinatandaan ito ng system.';

  @override
  String get forYouAlgorithmHowItWorksTitle => 'Paano Ito Gumagana';

  @override
  String get forYouAlgorithmInteractionsIntro =>
      'Iba\'t ibang aksyon ay nagpapakita ng iba\'t ibang antas ng interes:';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'Kung wala ka pang nabuong viewing history, nagpapakita kami ng halo ng kasalukuyang popular at trending kasama ng mga bagong upload. Nagbibigay ito ng magandang panimula para mag-explore.';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      'Habang nanonood, nagla-like, at nakikisalamuha ka sa content, unti-unting nagiging mas personalized ang mga rekomendasyon. Sa paglipas ng panahon, ipinapakita ng iyong For You feed ang mga video mula sa mga creator na baka hindi mo pa natuklasan mag-isa.';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'Bago sa Divine?';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      'Gumagawa kami ng open system kung saan puwedeng magpatupad ang mga developer ng sarili nilang algorithm, at makakapili ka kung alin ang gagamitin — o mag-opt out nang buo.';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'Open Source at Transparent';

  @override
  String get forYouAlgorithmReactionsDescription =>
      'Katamtamang signal — mabilis na paraan para magpakita ng pagpapahalaga';

  @override
  String get forYouAlgorithmReactionsTitle => 'Mga Reaction';

  @override
  String get forYouAlgorithmRepostsDescription =>
      'Pinakamalakas na signal — ang pagbabahagi sa iyong mga follower ay malakas na endorsement';

  @override
  String get forYouAlgorithmSubtitle =>
      'Pinapatakbo ng Gorse, isang open-source na recommendation engine';

  @override
  String get forYouAlgorithmTitle => 'Ang Divine Algorithm';

  @override
  String get forYouAlgorithmViewsDescription =>
      'Magaan na signal — nagpapahiwatig ng basic na interes';

  @override
  String get forYouEmptyDescription =>
      'Manood at mag-like ng ilang video para makakuha ng personalized na rekomendasyon.';

  @override
  String get forYouEmptyTitle => 'Wala Pang Rekomendasyon';

  @override
  String get forYouErrorTitle => 'Hindi ma-load ang mga rekomendasyon';

  @override
  String get forYouUnavailableDescription =>
      'Nangangailangan ng koneksyon sa Funnelcake ang mga personalized na rekomendasyon.';

  @override
  String get forYouUnavailableTitle => 'Hindi Available ang For You';

  @override
  String get inboxConversationOptionsLabel => 'Mga Option';

  @override
  String get inboxConversationViewProfileButton => 'Tingnan ang profile';

  @override
  String get inboxMessageRequestsEmpty => 'Walang message request';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mga message request, $count hindi pa nababasa',
      one: 'Mga message request, $count hindi pa nababasa',
      zero: 'Mga message request',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'Mga message request';

  @override
  String get inboxMessagesTab => 'Mga Mensahe';

  @override
  String inboxRequestTileLabel(String displayName) {
    return 'Message request ni $displayName';
  }

  @override
  String get inboxRequestTileSubtitle => 'Nagpadala ng message request';

  @override
  String get inboxRequestsMarkAllRead => 'Markahang nabasa lahat ng request';

  @override
  String get inboxRequestsRemoveAll => 'Alisin lahat ng request';

  @override
  String get messageRequestDeclineAndRemoveButton => 'Tanggihan at alisin';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return 'Tinanggihan ang request ni $displayName';
  }

  @override
  String get messageRequestLoadFailed =>
      'Hindi na-load ang message request na ito.';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    return '$count Follower';
  }

  @override
  String messageRequestVideosCount(int countValue, String count) {
    return '$count video';
  }

  @override
  String messageRequestMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mensahe',
      one: '$count mensahe',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'Tingnan ang mga mensahe';

  @override
  String get messageRequestViewProfileButton => 'Tingnan ang profile';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return 'Gustong mag-message sa iyo ni $displayName, nagpadala sila ng $messageText.';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'Gustong mag-message sa iyo ng grupong ito, nagpadala sila ng $messageText.';
  }

  @override
  String get messageRequestGroupMembersHeading => 'Sa grupong ito';

  @override
  String get deleteAccountAccountChanged =>
      'Nagpalit ka ng account, kaya walang na-delete. Buksan ulit ang pag-delete para sa account na gusto mong alisin.';

  @override
  String get deleteAccountConfirmDeletePrompt => 'Para kumpirmahin, i-type:';

  @override
  String get deleteAccountConfirmUsernamePrompt =>
      'Para kumpirmahin, i-type ang username mo:';

  @override
  String get deleteAccountConfirmationHint => 'I-type ang DELETE';

  @override
  String get deleteAccountConfirmationHintUsername => 'I-type ang username mo';

  @override
  String get deleteAccountDeleteAllContentButton => 'Burahin Lahat ng Content';

  @override
  String get accountDeletionRecoveryTitle => 'Dine-delete ang account mo';

  @override
  String get accountDeletionRecoveryBody =>
      'Hindi namin natapos ang pag-delete ng account mo. Naka-reserve pa rin sa iyo ang username mo at puwede pang maibalik.';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername => 'Ibalik ang username ko';

  @override
  String get accountDeletionProcessingBody =>
      'Puwedeng umabot nang hanggang isang araw ang pag-delete ng account mo. Puwede mong isara ang app o gumamit ng ibang account habang tinatapos namin ito.';

  @override
  String get accountDeletionOverdueBody =>
      'Mas matagal kaysa dapat ang pag-delete ng account mo. Makipag-ugnayan sa support at tatapusin namin ito.';

  @override
  String get accountDeletionOtherAccountPending =>
      'Pinoproseso pa sa device na ito ang pag-delete ng ibang account. Hintayin itong matapos bago i-delete ang account na ito.';

  @override
  String get accountDeletionCancellingBody =>
      'Kina-cancel na namin ang delete mo. Tingnan ulit bago ka umalis sa screen na ito.';

  @override
  String get accountDeletionRecoveryFailed =>
      'Hindi pa namin naibabalik ang username mo. Tingnan ang koneksyon mo at subukan ulit.';

  @override
  String get accountDeletionUsernameRestored =>
      'Naibalik na ang username mo. Hindi na-delete ang account mo.';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      'Hindi namin ma-check ang status ng pag-delete mo. Tingnan ang koneksyon mo at subukan ulit.';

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
      'Hindi available ngayon ang pag-delete ng account. Walang na-delete.';

  @override
  String get deleteAccountDeletionIncomplete =>
      'Hindi namin natapos ang pag-delete ng account mo. Subukan ulit.';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle =>
      '⚠️ Panghuling Kumpirmasyon';

  @override
  String get deleteAccountKeyDeletionWarning =>
      'Naipadala na ang mga deletion request, pero maaaring hindi pa lubusang naalis ang iyong mga key sa device na ito. Pumunta sa Settings → Nostr Keys → Remove Keys para subukan ulit.';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      'Naipadala na ang mga deletion request at naka-log out ka na, pero may ilang local data na hindi maalis sa device na ito.';

  @override
  String get deleteAccountPreparingDeletion => 'Inihahanda ang pagbura...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total na event';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'Inaalis nito ang lokal na login para sa account na ito sa device na ito. Hindi nito buburahin ang iyong Divine account o Nostr identity.\n\nMananatiling naka-save sa device na ito ang iyong mga draft at clip para sa account na ito. Kung ito ang huli mong lokal na account, babalik ka sa login screen.';

  @override
  String get deleteAccountRemoveKeysConfirm => 'Alisin sa device';

  @override
  String get deleteAccountRemoveKeysTitle =>
      'Alisin ang account na ito sa device na ito?';

  @override
  String get deleteAccountReauthRequired =>
      'Mag-sign in ulit para i-delete ang account mo. Wala pang na-delete.';

  @override
  String get deleteAccountServerDeletionFailed =>
      'Naipadala na ang mga request na burahin ang iyong mga post, pero hindi namin natapos ang pagbura ng iyong account. Subukan ulit mamaya.';

  @override
  String get deleteAccountSuccess =>
      'Na-delete na ang Divine account mo. Naipadala na ang mga request na i-delete ang mga Nostr post mo, pero maaaring may mga relay, client, o cache na nagpapanatili ng mga kopya.';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'Na-request na ang pag-delete ng account. May ilang existing na post na hindi makumpirma nang isa-isa para sa pag-delete.';

  @override
  String get deleteAccountWarningBody =>
      'Nagpapadala ito ng mga deletion request para sa account at content mo, binubura ang Divine account mo kapag posible, at nila-log out ka sa device na ito. Ang ilang relay, client, at search index ay maaaring may kopya pa rin. Ang iba pang naka-log in na device ay mananatiling aktibo hanggang alisin mo ang mga key doon. Buburahin ang mga draft at clip na naka-save sa device na ito para sa account na ito.';

  @override
  String get findPeopleNoContacts =>
      'Walang nakitang contact.\nSimulang sundan ang mga tao para makita sila dito.';

  @override
  String get geoBlockedCityLabel => 'Lungsod';

  @override
  String get geoBlockedCountryLabel => 'Bansa';

  @override
  String get geoBlockedDefaultReason =>
      'Hindi available ang serbisyong ito sa iyong rehiyon dahil sa mga lokal na regulasyon.';

  @override
  String get geoBlockedLegalNotice =>
      'Iginagalang namin ang iyong mga lokal na batas at regulasyon. Nakabatay ang restriksyong ito sa lokasyon ng iyong IP address.';

  @override
  String get geoBlockedRegionLabel => 'Rehiyon';

  @override
  String get geoBlockedTitle => 'Hindi Available ang Serbisyo';

  @override
  String get uploadFailureSheetRetryingSnackbar =>
      'Sinusubukan ulit ang upload…';

  @override
  String get uploadFailureSheetSaveToDraftsButton => 'I-save sa Drafts';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar => 'Na-save sa drafts';

  @override
  String get uploadFailureSheetTitle => 'Nabigo ang Upload';

  @override
  String get uploadFailureSheetTryAgainButton => 'Subukan Ulit';

  @override
  String get videoEditorAudioImportAudio => 'Mag-import ng audio';

  @override
  String get videoEditorAudioImportFailed => 'Nabigo ang pag-import ng audio.';

  @override
  String get publishErrorNotSignedIn =>
      'Mag-sign in muna para makapag-publish ng video.';

  @override
  String get publishErrorNoRetry => 'Walang upload na puwedeng subukan ulit.';

  @override
  String get publishErrorNoInternet =>
      'Walang internet connection. Tingnan ang iyong Wi-Fi o mobile data at subukan ulit.';

  @override
  String get publishErrorServerUnreachable =>
      'Hindi maabot ang server. Pakisubukan ulit mamaya.';

  @override
  String get publishErrorTimeout =>
      'Nag-timeout ang upload. Subukan ang mas malakas na koneksyon o mas maliit na video.';

  @override
  String get publishErrorTls =>
      'Nabigo ang secure connection. Tingnan ang iyong network — puwedeng harangan ng public Wi-Fi ang mga upload.';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'Hindi available ang media server ($serverName). Puwede kang pumili ng iba sa iyong settings.';
  }

  @override
  String get publishErrorFileTooLarge =>
      'Masyadong malaki ang video file para sa server. Subukang i-trim ito o babaan ang quality.';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'Nagka-internal error ang media server ($serverName). Puwede kang pumili ng iba sa iyong settings.';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'Pansamantalang down ang media server ($serverName). Subukan ulit saglit o pumili ng iba sa iyong settings.';
  }

  @override
  String get publishErrorForbidden =>
      'Wala kang permission para mag-upload sa server na ito.';

  @override
  String get publishErrorFileNotFound =>
      'Hindi makita ang video file. Baka na-delete na ito. Mag-record ulit at subukan muli.';

  @override
  String get publishErrorLowStorage =>
      'Kulang ang storage sa device mo. Magbakante ng espasyo at subukan ulit.';

  @override
  String get publishErrorThumbnailFailed =>
      'Na-upload ang video, pero hindi naihanda ang thumbnail. Pakisubukan ulit.';

  @override
  String get publishErrorNostrPublishFailed =>
      'Na-upload ang video pero hindi na-publish ang post. Tingnan ang iyong relay settings at subukan ulit.';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      'Na-upload ang video pero hindi pinapayagang gamitin ulit ang sound nito. Pumili ng ibang sound para makapag-post.';

  @override
  String get publishErrorInterrupted =>
      'Naputol ang upload na ito. Gusto mo bang subukan ulit?';

  @override
  String get publishErrorAccountChanged =>
      'Sa ibang account ang video na ito. Bumalik sa account na iyon para i-post.';

  @override
  String get publishErrorScheduleRejected =>
      'Hindi na-hold ng relay ang post na ito para mamaya. Pumili ng ibang oras o i-post na ngayon.';

  @override
  String get publishErrorGeneric =>
      'May nangyaring problema. Pakisubukan ulit.';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'Na-post na ang episode na ito pero wala pa sa series mo. Subukan ulit para maidagdag ito.';

  @override
  String get publishErrorRateLimited =>
      'Masyadong maraming upload ngayon. Maghintay sandali at subukan ulit.';

  @override
  String get publishErrorUploadSessionExpired =>
      'Nag-expire ang iyong upload session. Pakisubukan ulit.';

  @override
  String get publishErrorPermissionDenied =>
      'Walang permission ang Divine para mag-upload. Tingnan ang app permissions sa iyong settings at subukan ulit.';

  @override
  String get publishErrorOutOfMemory =>
      'Kulang ang memory sa device mo. Magsara ng ilang app at subukan ulit.';

  @override
  String get publishErrorOverlaysUnavailable =>
      'Hindi na-prepare ang text at stickers sa draft na ito. Buksan mo sa editor, tapos i-post ulit.';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'Hindi makakapag-post ang account mo ng question sticker, dahil dumarating ang mga sagot bilang private message. Alisin ito, saka mag-post ulit.';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'Hindi makakapag-post ang account mo ng event sticker. Alisin ito, saka mag-post ulit.';

  @override
  String get publishErrorTooManyDetachedClips =>
      'Hindi kaya ng device mo na i-export nang sabay-sabay ang ganito karaming na-detach na clip. Ibalik ang ilan sa timeline at subukan ulit.';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'Hindi kaya ng device mo na i-export nang sabay-sabay ang ganito karaming na-detach na clip. Buksan ang draft sa editor, ibalik ang ilan sa timeline, tapos i-post ulit.';

  @override
  String get publishErrorUnknownServer => 'Hindi kilalang server';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'Filter: $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return 'Walang nakitang resulta para sa \"$query\"';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return 'Tingnan ang mga video na naka-tag ng $tag';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'Tunog: $soundName ni $creatorName. I-tap para tingnan ang mga detalye ng tunog.';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return 'Original sound ni $creatorName. I-tap para gamitin ang tunog na ito.';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'Tunog: $soundName ni $creatorName. I-tap para tingnan ang mga detalye.';
  }

  @override
  String get soundDetailLoadError => 'Hindi ma-load ang tunog. Subukan ulit.';

  @override
  String get soundDetailNotFoundMessage => 'Hindi mahanap ang tunog na ito';

  @override
  String get soundDetailNotFoundTitle => 'Hindi Nakita ang Tunog';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 $count loops';
  }

  @override
  String get originalSoundUnavailableBody =>
      'Hindi available nang hiwalay ang audio mula sa video na ito.';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'Orihinal na sound - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      'Nag-post ang taong ito ng orihinal na Vine na nakita ng Divine sa archive. Hindi ito badge ng verification ng account.';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => 'Tsek sa profile';

  @override
  String get profileBadgeCheckmarkBody =>
      'Ibinibigay ng Divine ang tsek na ito sa mga account ng team. Hiwalay ito sa NIP-05, sa mga verified na link ng account, at sa OG Viner status.';

  @override
  String get unfollowConfirmButton => 'I-unfollow';

  @override
  String get videoClipSaveFailed => 'Hindi na-save ang clip';

  @override
  String videoClipSaveTo(String destination) {
    return 'I-save sa $destination';
  }

  @override
  String get videoClipDelete => 'Burahin ang clip';

  @override
  String get bugReportSendReport => 'Ipadala ang Report';

  @override
  String get supportSubjectRequiredLabel => 'Paksa *';

  @override
  String get supportPublicSubmissionTitle => 'Pampublikong GitHub post';

  @override
  String get supportPublicSubmissionMessage =>
      'Ang isusulat mo rito, kasama ang basic na device info gaya ng model ng phone mo at app version, ay ipo-post sa GitHub para matrabaho ng team ang mga issue sa aming mga public repository. Mananatiling private sa aming support team ang account mo at ang diagnostic logs ng app. Huwag isama ang anumang ayaw mong maging public.';

  @override
  String get supportRequiredHelper => 'Kailangan';

  @override
  String get supportFieldLimitReached =>
      'Iyan na ang pinakamahabang pwede. Hindi naidagdag ang lampas doon.';

  @override
  String get bugReportSubjectHint => 'Maikling buod ng problema';

  @override
  String get bugReportDescriptionRequiredLabel => 'Ano\'ng nangyari? *';

  @override
  String get bugReportDescriptionHint =>
      'I-describe ang problemang naranasan mo';

  @override
  String get bugReportStepsLabel => 'Mga Hakbang Para Maulit';

  @override
  String get bugReportStepsHint =>
      '1. Pumunta sa...\n2. I-tap ang...\n3. Lalabas ang error';

  @override
  String get bugReportExpectedBehaviorLabel => 'Inaasahang Behavior';

  @override
  String get bugReportExpectedBehaviorHint => 'Ano sana dapat ang nangyari?';

  @override
  String get bugReportDiagnosticsNotice =>
      'Awtomatikong isasama ang device info at logs.';

  @override
  String get bugReportProfileHoldTip =>
      'Shortcut: kapag nakikita ang bottom bar, pindutin nang matagal ang larawan mo sa profile para mag-report ng bug mula sa kahit anong screen.';

  @override
  String get bugReportSuccessMessage =>
      'Salamat! Natanggap namin ang report mo at gagamitin namin ito para mas gumanda ang Divine.';

  @override
  String get bugReportAttachImages => 'Maglakip ng mga larawan';

  @override
  String bugReportImagesCount(int count, int max) {
    return '$count sa $max larawan ang napili';
  }

  @override
  String get bugReportRemoveImage => 'Alisin ang larawan';

  @override
  String get bugReportUploadFailed =>
      'Hindi namin na-upload ang piniling larawan. Subukan ulit o ipadala ang report nang wala ito.';

  @override
  String get bugReportSendFailed =>
      'Hindi naipadala ang bug report. Subukan ulit mamaya.';

  @override
  String get featureRequestSendRequest => 'Ipadala ang Request';

  @override
  String get featureRequestSubjectHint => 'Maikling buod ng idea mo';

  @override
  String get featureRequestDescriptionRequiredLabel => 'Ano ang gusto mo? *';

  @override
  String get featureRequestDescriptionHint =>
      'I-describe ang feature na gusto mo';

  @override
  String get featureRequestUsefulnessLabel =>
      'Paano ito magiging kapaki-pakinabang?';

  @override
  String get featureRequestUsefulnessHint =>
      'Ipaliwanag kung anong benepisyo ang maibibigay ng feature na ito';

  @override
  String get featureRequestWhenLabel => 'Kailan mo ito gagamitin?';

  @override
  String get featureRequestWhenHint =>
      'I-describe ang mga sitwasyon kung saan makakatulong ito';

  @override
  String get featureRequestSuccessMessage =>
      'Salamat! Natanggap namin ang feature request mo at irereview namin ito.';

  @override
  String get featureRequestSendFailed =>
      'Hindi naipadala ang feature request. Subukan ulit mamaya.';

  @override
  String get notificationFollowBack => 'I-follow back';

  @override
  String get followingTitle => 'Fino-follow';

  @override
  String followingTitleForName(String displayName) {
    return 'Fino-follow ni $displayName';
  }

  @override
  String get followingFailedToLoadList => 'Hindi na-load ang following list';

  @override
  String get followingEmptyTitle => 'Wala ka pang fino-follow';

  @override
  String get followersTitle => 'Mga Follower';

  @override
  String followersTitleForName(String displayName) {
    return 'Mga Follower ni $displayName';
  }

  @override
  String get followersFailedToLoadList => 'Hindi na-load ang followers list';

  @override
  String get followersEmptyTitle => 'Wala pang follower';

  @override
  String get followersUpdateFollowFailed =>
      'Hindi na-update ang follow status. Subukan ulit.';

  @override
  String get followersSortSemanticLabel => 'Ayusin ang mga follower';

  @override
  String get followingSortSemanticLabel => 'Ayusin ang mga sinusundan';

  @override
  String get followSortTitle => 'Ayusin ayon sa';

  @override
  String get followSortSmart => 'Matalino';

  @override
  String get followSortNewest => 'Pinakabago muna';

  @override
  String get followSortOldest => 'Pinakaluma muna';

  @override
  String get newMessageTitle => 'Bagong message';

  @override
  String get newMessageFindPeople => 'Maghanap ng tao';

  @override
  String get newMessageNoContacts =>
      'Walang nakitang contact.\nMag-follow ng mga tao para makita sila dito.';

  @override
  String get newMessageNoUsersFound => 'Walang nakitang user';

  @override
  String get newMessageNewGroup => 'Bagong group';

  @override
  String get newMessageStartChat => 'Simulan ang chat';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hanggang diyan lang: $count tao, kasama ka.',
      one: 'Hanggang diyan lang: $count tao, kasama ka.',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'Hindi available ang account';

  @override
  String get userNotAvailableBody =>
      'Hindi available ang account na ito ngayon.';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings =>
      'Hindi na-save ang settings. Subukan ulit.';

  @override
  String get blossomValidServerUrl =>
      'Maglagay ng valid na server URL (hal., https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'Na-save ang Blossom settings';

  @override
  String get blossomSaveTooltip => 'I-save';

  @override
  String get blossomAboutTitle => 'Tungkol sa Blossom';

  @override
  String get blossomAboutDescription =>
      'Ang Blossom ay isang decentralized media storage protocol na nagpapahintulot sa iyong mag-upload ng video sa anumang compatible server. By default, naka-upload ang mga video sa Blossom server ng Divine. I-enable ang option sa baba para gumamit ng custom server.';

  @override
  String get blossomUseCustomServer => 'Gumamit ng Custom Blossom Server';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      'Mag-u-upload ang mga video sa custom Blossom server mo';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      'Naka-upload ang mga video mo sa Blossom server ng Divine';

  @override
  String get blossomCustomServerUrl => 'Custom Blossom Server URL';

  @override
  String get blossomCustomServerHelper =>
      'Ilagay ang URL ng custom Blossom server mo';

  @override
  String get blossomPopularServers => 'Mga Popular na Blossom Server';

  @override
  String get blossomServerUrlMustUseHttps =>
      'Dapat gumamit ng https:// ang Blossom server URL';

  @override
  String get blueskyFailedToUpdateCrosspost =>
      'Hindi na-update ang crosspost setting';

  @override
  String get blueskySignInRequired =>
      'Mag-sign in para i-manage ang Bluesky settings';

  @override
  String get blueskyPublishVideos => 'Mag-publish ng mga video sa Bluesky';

  @override
  String get blueskyEnabledSubtitle =>
      'Ipa-publish ang mga video mo sa Bluesky';

  @override
  String get blueskyDisabledSubtitle =>
      'Hindi ipa-publish ang mga video mo sa Bluesky';

  @override
  String get blueskyBackfillDisclosureTitle =>
      'Mapo-post din ang mga dati mong video';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'Kapag binuksan mo ito, sisimulan ng Divine na ipadala sa Bluesky ang mas luma mong mga video, pinakaluma muna, nang hindi minamadali ang daily limit.';

  @override
  String get blueskyHandle => 'Bluesky Handle';

  @override
  String get blueskyDid => 'Bluesky DID';

  @override
  String get blueskyStatus => 'Status';

  @override
  String get blueskyStatusReady => 'Provisioned at ready na ang account';

  @override
  String get blueskyStatusPending => 'Pino-provision pa ang account...';

  @override
  String get blueskyStatusFailed => 'Nabigo ang provisioning ng account';

  @override
  String get blueskyStatusDisabled => 'Naka-disable ang account';

  @override
  String get blueskyStatusNotLinked => 'Walang Bluesky account na naka-link';

  @override
  String get blueskyUsernameRequired =>
      'Mag-set up ng divine.video handle bago mag-publish sa Bluesky';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'Kailangan ng na-claim na username.divine.video handle para makapag-publish sa Bluesky.';

  @override
  String get blueskyUsernameSyncPending =>
      'Na-claim na ang Divine handle mo. Ikinokonekta namin ito sa Bluesky — subukan ulit mamaya.';

  @override
  String get blueskyStatusUnavailableRetry =>
      'Hindi namin na-check ang Divine handle mo. Subukan ulit.';

  @override
  String get blueskySetUpHandle => 'I-set up';

  @override
  String get blueskyTemporarilyUnavailable =>
      'Pansamantalang hindi available ang pag-publish sa Bluesky. Subukan ulit.';

  @override
  String get searchSomethingWentWrong => 'May nangyaring problema';

  @override
  String get searchTryAgain => 'Subukan ulit';

  @override
  String get searchForLists => 'Maghanap ng mga list';

  @override
  String get searchFindCuratedVideoLists =>
      'Maghanap ng mga curated na video list';

  @override
  String get searchEnterQuery => 'Maglagay ng search query';

  @override
  String get searchDiscoverSomethingInteresting => 'Tumuklas ng kawili-wili';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'Mga tao';

  @override
  String get searchPeopleLoadingLabel =>
      'Nilo-load ang mga resulta para sa tao';

  @override
  String get searchTagsSectionHeader => 'Mga tag';

  @override
  String get searchTagsLoadingLabel => 'Nilo-load ang mga resulta para sa tag';

  @override
  String get searchVideosSectionHeader => 'Mga video';

  @override
  String get searchVideosLoadingLabel =>
      'Nilo-load ang mga resulta para sa video';

  @override
  String get searchVideosSortOptionsLabel => 'Ayusin ang mga resulta ng video';

  @override
  String get searchVideosSortTrending => 'Hot';

  @override
  String get searchVideosSortLoops => 'Pinakamaraming loop';

  @override
  String get searchVideosSortEngagement => 'Pinaka-engaged';

  @override
  String get searchVideosSortRecent => 'Kamakailan';

  @override
  String get searchListsSectionHeader => 'Mga List';

  @override
  String get searchListsLoadingLabel =>
      'Naglo-load ng mga resulta para sa list';

  @override
  String get cameraAgeRestriction =>
      'Dapat 16 taong gulang ka pataas para gumawa ng content';

  @override
  String get keyImportInsecureBunkerRelay =>
      'Dapat gumamit ng wss:// ang bunker relay (pinapayagan lang ang ws:// para sa localhost)';

  @override
  String get timeNow => 'ngayon';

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
  String get timeVerboseNow => 'Ngayon';

  @override
  String timeAgo(String time) {
    return '$time ang nakaraan';
  }

  @override
  String get timeToday => 'Ngayong araw';

  @override
  String get timeYesterday => 'Kahapon';

  @override
  String get timeJustNow => 'kanina lang';

  @override
  String timeMinutesAgo(int count) {
    return '${count}m ang nakaraan';
  }

  @override
  String timeHoursAgo(int count) {
    return '${count}h ang nakaraan';
  }

  @override
  String timeDaysAgo(int count) {
    return '${count}d ang nakaraan';
  }

  @override
  String get draftTimeJustNow => 'Kanina lang';

  @override
  String get contentLabelNudity => 'Kahubaran';

  @override
  String get contentLabelSexualContent => 'Sekswal na Content';

  @override
  String get contentLabelPornography => 'Pornograpiya';

  @override
  String get contentLabelGraphicMedia => 'Graphic na Media';

  @override
  String get contentLabelViolence => 'Karahasan';

  @override
  String get contentLabelSelfHarm => 'Pananakit sa sarili/Pagpapakamatay';

  @override
  String get contentLabelDrugUse => 'Paggamit ng Droga';

  @override
  String get contentLabelAlcohol => 'Alak';

  @override
  String get contentLabelTobacco => 'Tabako/Paninigarilyo';

  @override
  String get contentLabelGambling => 'Sugal';

  @override
  String get contentLabelProfanity => 'Mura';

  @override
  String get contentLabelHateSpeech => 'Mapoot na pananalita';

  @override
  String get contentLabelHarassment => 'Panliligalig';

  @override
  String get contentLabelFlashingLights => 'Kumikislap na Ilaw';

  @override
  String get contentLabelAiGenerated => 'Gawa ng AI';

  @override
  String get contentLabelDeepfake => 'Deepfake';

  @override
  String get contentLabelSpam => 'Spam';

  @override
  String get contentLabelScam => 'Scam/Pandaraya';

  @override
  String get contentLabelSpoiler => 'Spoiler';

  @override
  String get contentLabelMisleading => 'Nakakapagligaw';

  @override
  String get contentLabelSensitiveContent => 'Sensitibong Content';

  @override
  String notificationLikedYourVideo(String actorName) {
    return 'Ni-like ni $actorName ang video mo';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return 'Ni-like ni $actorName ang isang video kung saan naka-tag ka';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return 'Ni-like nina $actorName ang comment mo';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return 'Ni-like ni $actorName ang comment mo';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return 'Nag-comment si $actorName sa video mo';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return 'Sinimulan kang i-follow ni $actorName';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return 'Binanggit ka ni $actorName';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return 'Na-repost ni $actorName ang video mo';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return 'Nag-post si $actorName ng bagong vine';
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
      other: '$count sa mga vine mo',
      one: 'vine mo',
    );
    return 'Idinagdag ni $actorName ang $_temp0 sa $listName';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return 'nag-reply si $actorName sa comment mo';
  }

  @override
  String get notificationAndConnector => 'at';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count iba pa',
      one: '$count iba pa',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => 'May bago kang update';

  @override
  String get commentReplyToPrefix => 'Re:';

  @override
  String get commentsErrorLoadFailed => 'Hindi na-load ang mga komento';

  @override
  String get commentsErrorNotAuthenticatedComment =>
      'Mag-sign in para makapagkomento';

  @override
  String get commentsErrorPostCommentFailed => 'Hindi na-post ang komento';

  @override
  String get commentsErrorPostReplyFailed => 'Hindi na-post ang sagot';

  @override
  String get commentsErrorEditFailed => 'Hindi na-edit ang komento';

  @override
  String get commentsErrorNotAuthenticatedInteract =>
      'Mag-sign in para makilahok';

  @override
  String get commentsErrorVoteFailed => 'Hindi naiboto ang komento';

  @override
  String get commentsErrorBlockFailed => 'Hindi na-block ang user';

  @override
  String get commentsErrorDeleteFailed => 'Hindi na-delete ang komento';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Komento',
      one: '$count Komento',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    return '$count bago';
  }

  @override
  String get commentsVideoReplyPending => 'Nagpo-post…';

  @override
  String get commentsVideoReplyPendingSemanticLabel =>
      'Nagpo-post ang iyong video reply';

  @override
  String get commentsSortRecent => 'Kamakailan';

  @override
  String get commentsSortTop => 'Top';

  @override
  String get commentsSortSemanticLabel => 'Pagkakasunod-sunod ng mga komento';

  @override
  String get commentsHiddenToggleSemanticLabel =>
      'Ipakita ang mga nakatagong komento';

  @override
  String get commentsHiddenNotice =>
      'Sinadya ng creator na itago ang mga komentong ito.';

  @override
  String get commentsHiddenNoticeOwner =>
      'Itinago mo ang mga komentong ito sa Divine. Puwede pa rin itong ipakita ng ibang app at site, kaya i-report ang anumang nakakapinsala.';

  @override
  String get commentHiddenReportPrompt =>
      'Gusto mo rin bang i-report ang komentong ito?';

  @override
  String get commentHiddenReportAction => 'I-report';

  @override
  String get commentHiddenByCreator => 'Itinago ng creator';

  @override
  String get commentHiddenByYou => 'Itinago mo';

  @override
  String get commentOptionsHideLabel => 'Itago ang komento';

  @override
  String get commentOptionsHideSemanticLabel =>
      'Itago ang komentong ito sa video mo';

  @override
  String get commentOptionsShowLabel => 'Ipakita ang komento';

  @override
  String get commentOptionsShowSemanticLabel =>
      'Ipakita ulit ang komentong ito sa video mo';

  @override
  String get commentsErrorModerationFailed =>
      'Hindi na-update ang mga nakatagong komento. Subukan ulit.';

  @override
  String get commentReply => 'Sumagot';

  @override
  String get commentReplySemanticLabel => 'Sagutin ang komento';

  @override
  String get commentUpvoteLabel => 'I-upvote ang komento';

  @override
  String get commentRemoveUpvoteLabel => 'Alisin ang upvote';

  @override
  String get commentDownvoteLabel => 'I-downvote ang komento';

  @override
  String get commentRemoveDownvoteLabel => 'Alisin ang downvote';

  @override
  String get commentsInputHint => 'Magdagdag ng komento...';

  @override
  String get commentsInputHintEdit => 'I-edit ang komento...';

  @override
  String get commentsEmptyTitle => 'Wala pang komento';

  @override
  String get commentsEmptySubtitle => 'Ikaw na ang magsimula!';

  @override
  String get draftUntitled => 'Walang Pamagat';

  @override
  String get contentWarningNone => 'Wala';

  @override
  String get textBackgroundNone => 'Wala';

  @override
  String get textBackgroundSolid => 'Solid';

  @override
  String get textBackgroundHighlight => 'Highlight';

  @override
  String get textBackgroundTransparent => 'Transparent';

  @override
  String get textAlignLeft => 'Kaliwa';

  @override
  String get textAlignRight => 'Kanan';

  @override
  String get textAlignCenter => 'Gitna';

  @override
  String get cameraPermissionWebUnsupportedTitle =>
      'Hindi pa supported ang camera sa web';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'Hindi pa available ang camera capture at recording sa web version.';

  @override
  String get cameraPermissionBackToFeed => 'Bumalik sa feed';

  @override
  String get cameraCouldNotStart => 'Hindi ma-start ang camera';

  @override
  String get cameraNotAllowedOnMac =>
      'Sa camera lang ng Mac mo o sa iPhone mo nagre-record ang Divine.\nKung may MacBook ka, buksan ito. Kung wala, ilapit ang iPhone mo at subukan ulit.';

  @override
  String get cameraUnsupportedPlatform =>
      'Hindi pa available ang camera sa platform na ito.\nPwede ka pa ring mag-browse at manood ng mga video.';

  @override
  String get cameraPermissionErrorTitle => 'Error sa pahintulot';

  @override
  String get cameraPermissionErrorDescription =>
      'May nangyaring problema habang sinusuri ang mga permission.';

  @override
  String get cameraPermissionRetry => 'Subukan ulit';

  @override
  String get cameraPermissionAllowAccessTitle =>
      'Payagan ang access sa camera at mikropono';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'Pinapayagan ka nitong kumuha at mag-edit ng video dito mismo sa app, wala nang iba.';

  @override
  String get cameraPermissionGoToSettings => 'Pumunta sa settings';

  @override
  String get videoRecorderWhySixSecondsTitle => 'Bakit anim na segundo?';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      'Ang mabilis na clip ay nagbibigay-daan sa pagiging spontaneous. Ang 6-second format ay tumutulong sa\'yong makuha ang mga authentic na sandali habang nangyayari.';

  @override
  String get videoRecorderWhySixSecondsButton => 'Sige na!';

  @override
  String get videoRecorderUploadTitle => 'Bakit walang upload?';

  @override
  String get videoRecorderUploadBody =>
      'Ang nakikita mo sa Divine ay gawa ng tao: raw at kuha sa mismong sandali. Hindi tulad ng ibang platform na pumapayag ng highly produced o AI-generated na upload, inuuna namin ang authenticity ng camera-direct na karanasan.';

  @override
  String get videoRecorderUploadBodyDetail =>
      'Sa pamamagitan ng pananatili ng paggawa sa loob ng app, mas magagarantiyahan namin na ang content ay totoo at hindi na-edit. Hindi muna namin binubuksan ang external gallery upload sa ngayon para protektahan ang pagiging totoo at panatilihing libre ang community namin sa synthetic content hangga\'t kaya namin.';

  @override
  String get videoRecorderUploadBodyCta =>
      'Lumipat sa Capture o Classic para mag-record ng tunay.';

  @override
  String get videoRecorderUploadLearnMore =>
      'Alamin kung paano gumagana ang verification';

  @override
  String get videoRecorderAutosaveFoundTitle =>
      'May nahanap kaming work in progress';

  @override
  String get videoRecorderAutosaveFoundSubtitle =>
      'Gusto mo bang ipagpatuloy kung saan ka tumigil?';

  @override
  String get videoRecorderAutosaveContinueButton => 'Oo, ipagpatuloy';

  @override
  String get videoRecorderAutosaveDiscardButton =>
      'Hindi, magsimula ng bagong video';

  @override
  String get videoRecorderAutosaveRestoreFailure =>
      'Hindi na-restore ang draft mo';

  @override
  String get videoRecorderStopRecordingTooltip => 'Itigil ang pag-record';

  @override
  String get videoRecorderStartRecordingTooltip => 'Simulan ang pag-record';

  @override
  String get videoRecorderRecordingTapToStopLabel =>
      'Nagre-record. I-tap kahit saan para itigil';

  @override
  String get videoRecorderTapToStartLabel =>
      'I-tap kahit saan para magsimulang mag-record';

  @override
  String get videoRecorderDeleteLastClipLabel => 'Burahin ang huling clip';

  @override
  String get videoRecorderSwitchCameraLabel => 'Magpalit ng camera';

  @override
  String get videoRecorderToggleDualCameraLabel =>
      'Mag-record gamit ang dalawang camera';

  @override
  String get videoRecorderDualCameraSwapLabel => 'Pagpalitin ang mga camera';

  @override
  String get videoRecorderDualCameraShapeHint =>
      'Magpalit sa pagitan ng patayo at parisukat';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return 'I-zoom sa $zoom×';
  }

  @override
  String get videoRecorderToggleGridLabel => 'I-toggle ang grid';

  @override
  String get videoRecorderSoundLockedHint =>
      'Naka-sync ang mga clip mo sa sound na ito. I-delete mo sila para pumili ng iba.';

  @override
  String get videoRecorderClipDeletedMessage =>
      'Inilipat ang clip sa basurahan';

  @override
  String get videoRecorderClipUndoLabel => 'I-undo';

  @override
  String get libraryTrashEmptyTitle => 'Walang laman ang basurahan';

  @override
  String get libraryTrashEmptySubtitle =>
      'Mananatili dito ang mga nabura na clip ng 30 araw bago tuluyang alisin.';

  @override
  String get libraryTrashRestoreLabel => 'Ibalik';

  @override
  String get libraryTrashDeleteNowLabel => 'Burahin ngayon';

  @override
  String get libraryTrashEmptyAllLabel => 'I-empty ang basurahan';

  @override
  String get libraryTrashDeleteConfirmTitle => 'I-delete ang clip ngayon?';

  @override
  String get libraryTrashDeleteConfirmMessage =>
      'Aalisin nito agad ang clip mula sa trash.';

  @override
  String get libraryTrashEmptyConfirmTitle => 'I-empty ang trash?';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip',
      one: '$count clip',
    );
    return 'Permanente nitong ide-delete agad mula sa trash ang $_temp0.';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Naibalik ang $count clip',
      one: 'Naibalik ang clip',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Permanenteng na-delete ang $count clip',
      one: 'Permanenteng na-delete ang clip',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => 'Isara ang video recorder';

  @override
  String get videoRecorderContinueToEditorLabel => 'Magpatuloy sa video editor';

  @override
  String get videoRecorderCameraPreviewLabel => 'Preview ng camera';

  @override
  String get videoRecorderCameraPreviewFocusHint => 'I-focus ang camera';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return 'Lumipat sa $mode mode';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      'Hindi magawa ang video. Subukan ulit.';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shot na lang',
      one: '$count shot na lang',
      zero: 'Wala nang natitirang shot',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'I-toggle ang flash';

  @override
  String get videoRecorderCycleTimerLabel => 'I-cycle ang timer';

  @override
  String get videoRecorderToggleAspectRatioLabel => 'I-toggle ang aspect ratio';

  @override
  String get videoRecorderRailFlashLabel => 'Flash';

  @override
  String get videoRecorderRailFlipLabel => 'I-flip';

  @override
  String get videoRecorderRailAspectRatioLabel => 'Aspect ratio';

  @override
  String get videoRecorderRailTimerLabel => 'Timer';

  @override
  String get videoRecorderRailGhostFrameLabel => 'Ghost frame';

  @override
  String get videoRecorderGhostFrameOff => 'Off';

  @override
  String get videoRecorderGhostFrameLastTake => 'Huling shot';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      'Tingnan kung saan natapos ang huling shot mo, at ituloy mula roon.';

  @override
  String get videoRecorderGhostFrameLoopStart => 'Simula ng loop';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      'Tingnan ang unang frame ng video mo, at doon tapusin para seamless ang loop.';

  @override
  String get videoRecorderRailDualCameraLabel => 'Dalawang camera';

  @override
  String get videoRecorderRailShowOptionsLabel =>
      'Ipakita ang mga opsyon ng camera';

  @override
  String get videoRecorderRailHideOptionsLabel =>
      'Itago ang mga opsyon ng camera';

  @override
  String get videoRecorderOpenCameraSettingsLabel =>
      'Buksan ang camera settings';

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
      'Nagpapakita ng mga linyang humahati sa larawan sa tatlo';

  @override
  String get videoRecorderCameraSettingsGridThirds => 'Tatlong bahagi';

  @override
  String get videoRecorderCameraSettingsGridHalves => 'Kalahati';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      'Nagpapakita ng mga linya sa gitna para sa split screen';

  @override
  String get videoRecorderCameraSettingsGridQuarters => 'Apat na bahagi';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint =>
      'Nagpapakita ng mga linyang humahati sa larawan sa apat';

  @override
  String get videoRecorderCameraSettingsGridSquares => 'Parisukat';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint =>
      'Nagpapakita ng pinong grid ng maliliit na parisukat';

  @override
  String get videoRecorderCameraSettingsLevelLabel => 'Level';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'Nagpapakita ng linyang nagiging berde kapag tuwid ang camera';

  @override
  String get videoRecorderCameraSettingsExposureSection => 'Exposure';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => 'Liwanag';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel =>
      'I-lock ang exposure';

  @override
  String get videoRecorderCameraSettingsExposureLockHint =>
      'Pare-pareho ang liwanag sa bawat clip';

  @override
  String get videoRecorderCameraSettingsLowLightLabel => 'Low-light boost';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      'Pinaliliwanag ang madidilim na eksena, pero puwedeng maging putol-putol ang video doon';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => 'Slow motion';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => 'Normal na bilis';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => 'Kalahating bilis';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter =>
      'Sangkapat na bilis';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth =>
      'Ikawalong bahagi ng bilis';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed sa $fps fps, walang tunog';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      'Hindi available habang may idinagdag na audio';

  @override
  String get videoRecorderCameraSettingsModeAuto => 'Auto';

  @override
  String get videoRecorderCameraSettingsModeManual => 'Manual';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel =>
      'Manual exposure';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'Ikaw ang mag-set ng ISO at shutter speed. Mag-o-off ang liwanag, low-light boost at auto flash.';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => 'Shutter speed';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '1/$denominator ng isang segundo';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'Focus';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel => 'I-lock ang focus';

  @override
  String get videoRecorderCameraSettingsFocusLockHint =>
      'Nananatili ang focus sa kasalukuyang layo';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel => 'Manual focus';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'Ikaw ang mag-set ng focus. Magiging pula ang matatalas na gilid habang nagda-drag ka.';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => 'Layo';

  @override
  String get videoRecorderCameraSettingsFocusNear => 'Malapit';

  @override
  String get videoRecorderCameraSettingsFocusFar => 'Malayo';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection => 'White balance';

  @override
  String get videoRecorderCameraSettingsLightLabel => 'Ilaw';

  @override
  String get videoRecorderWhiteBalanceAuto => 'Auto';

  @override
  String get videoRecorderWhiteBalanceIncandescent => 'Bumbilya';

  @override
  String get videoRecorderWhiteBalanceFluorescent => 'Fluorescent';

  @override
  String get videoRecorderWhiteBalanceDaylight => 'Liwanag ng araw';

  @override
  String get videoRecorderWhiteBalanceCloudy => 'Maulap';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel =>
      'I-lock ang white balance';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'Pare-pareho ang kulay sa bawat clip';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      'Gumagana lang sa Auto';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'Manual white balance';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      'Ikaw ang mag-set ng color temperature at tint.';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'Look';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'Makikita sa editor, hindi sa viewfinder';

  @override
  String get videoRecorderFilterOriginal => 'Orihinal';

  @override
  String get videoRecorderCameraSettingsFiltersLabel =>
      'Ipakita ang mga filter';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      'Pumili ng filter sa tabi ng record button, o mag-swipe sa viewfinder';

  @override
  String get videoRecorderNextFilterAction => 'Susunod na filter';

  @override
  String get videoRecorderPreviousFilterAction => 'Nakaraang filter';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'Filter: $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'Mikropono';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => 'Awtomatiko';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'Ang camera ang pipili ng mic';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'Mikropono ng telepono';

  @override
  String get videoRecorderMicrophoneWired => 'May kable';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'Bluetooth';

  @override
  String get videoRecorderMicrophoneBluetoothHint =>
      'Bluetooth, mas mababa ang kalidad ng recording';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'I-reset lahat';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'Babalik sa auto ang exposure, focus at white balance kapag nag-flip ka ng camera o isinara mo ito.';

  @override
  String get videoRecorderStabilizationLabel => 'Estabilisasyon';

  @override
  String get videoRecorderStabilizationModeOff => 'Naka-off';

  @override
  String get videoRecorderStabilizationModeStandard => 'Standard';

  @override
  String get videoRecorderStabilizationModeCinematic => 'Cinematic';

  @override
  String get videoRecorderStabilizationModeCinematicExtended =>
      'Cinematic Extended';

  @override
  String get videoRecorderStabilizationModePreviewOptimized =>
      'Optimized para sa Preview';

  @override
  String get videoRecorderStabilizationModeLowLatency => 'Low Latency';

  @override
  String get videoRecorderStabilizationModeAuto => 'Auto';

  @override
  String get videoRecorderFlashValueOff => 'Naka-off';

  @override
  String get videoRecorderFlashValueOn => 'Naka-on';

  @override
  String get videoRecorderFlashValueAuto => 'Auto';

  @override
  String get videoRecorderTimerValueOff => 'Naka-off';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3 segundo';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5 segundo';

  @override
  String get videoRecorderTimerValueTenSeconds => '10 segundo';

  @override
  String get videoRecorderAspectRatioValueSquare => 'Parisukat';

  @override
  String get videoRecorderAspectRatioValueVertical => 'Patayo';

  @override
  String get videoRecorderCameraValueFront => 'Camera sa harap';

  @override
  String get videoRecorderCameraValueBack => 'Camera sa likod';

  @override
  String get videoRecorderLibraryEmptyLabel => 'Clip library, walang clip';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'Buksan ang clip library, $clipCount clip',
      one: 'Buksan ang clip library, $clipCount clip',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'Buksan ang stop-motion library, $frameCount frame',
      zero: 'Buksan ang stop-motion library',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'Camera';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'Buksan ang camera';

  @override
  String get videoEditorLibraryLabel => 'Library';

  @override
  String get videoEditorTextLabel => 'Text';

  @override
  String get videoEditorDrawLabel => 'Mag-drawing';

  @override
  String get videoEditorCensorLabel => 'I-censor';

  @override
  String get videoEditorBlurLabel => 'Blur';

  @override
  String get videoEditorFilterLabel => 'Filter';

  @override
  String get videoEditorTuneLabel => 'Isaayos';

  @override
  String get videoEditorEffectsLabel => 'Mga Effect';

  @override
  String get videoEditorOpenEffectsSemanticLabel => 'Buksan ang effects editor';

  @override
  String get videoEditorEffectNone => 'Wala';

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
  String get videoEditorEffectMotionOnly => 'Galaw Lang';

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
  String get videoEditorEffectPinch => 'Kurot';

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
  String get videoEditorEffectLightning => 'Kidlat';

  @override
  String get videoEditorEffectLensFlare => 'Lens flare';

  @override
  String get videoEditorEffectPoliceLights => 'Ilaw ng pulis';

  @override
  String get videoEditorEffectAurora => 'Aurora';

  @override
  String get videoEditorEffectFirelight => 'Liwanag ng apoy';

  @override
  String get videoEditorEffectBlackLight => 'Black Light';

  @override
  String get videoEditorEffectInstantPhoto => 'Instant Photo';

  @override
  String get videoEditorEffectWebcam => 'Webcam 2005';

  @override
  String get videoEditorEffectBrokenScreen => 'Basag na screen';

  @override
  String get videoEditorEffectDigitalRain => 'Digital Rain';

  @override
  String get videoEditorEffectChalkboard => 'Pisara';

  @override
  String get videoEditorEffectUnderwater => 'Ilalim ng tubig';

  @override
  String get videoEditorEffectBlackHole => 'Black Hole';

  @override
  String get videoEditorEffectInsectEye => 'Mata ng insekto';

  @override
  String get videoEditorEffectStarGlint => 'Star Glint';

  @override
  String get videoEditorEffectTilt3d => '3D Tilt';

  @override
  String get videoEditorEffectFrozenWindow => 'Nag-hang na window';

  @override
  String get videoEditorEffectPixelDust => 'Pixel Dust';

  @override
  String get videoEditorEffectRobotVision => 'Robot Vision';

  @override
  String get videoEditorEffectKnitted => 'Niniting';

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
  String get videoEditorEffectPassingCar => 'Dumadaang Kotse';

  @override
  String get videoEditorEffectPhotoRain => 'Ulan ng Litrato';

  @override
  String get videoEditorEffectScratchArt => 'Scratch Art';

  @override
  String get videoEditorEffectVinyl => 'Plaka';

  @override
  String get videoEditorEffectSandstorm => 'Bagyo ng Buhangin';

  @override
  String get videoEditorEffectSnow => 'Niyebe';

  @override
  String get videoEditorEffectConfetti => 'Confetti';

  @override
  String get videoEditorEffectHearts => 'Mga Puso';

  @override
  String get videoEditorEffectSparkles => 'Kislap';

  @override
  String get videoEditorEffectRain => 'Ulan';

  @override
  String get videoEditorEffectLeaves => 'Mga Dahon';

  @override
  String get videoEditorEffectBlossoms => 'Mga Talulot';

  @override
  String get videoEditorEffectBubbles => 'Mga Bula';

  @override
  String get videoEditorEffectBokeh => 'Bokeh';

  @override
  String get videoEditorEffectMusicNotes => 'Mga Nota';

  @override
  String get videoEditorEffectStars => 'Mga Bituin';

  @override
  String get videoEditorEffectFireflies => 'Alitaptap';

  @override
  String get videoEditorEffectEmbers => 'Baga';

  @override
  String get videoEditorEffectMoney => 'Pera';

  @override
  String get videoEditorEffectBalloons => 'Mga Lobo';

  @override
  String get videoEditorEffectEmojiRain => 'Ulan ng emoji';

  @override
  String get videoEditorEffectFireworks => 'Paputok';

  @override
  String get videoEditorEffectFog => 'Hamog';

  @override
  String get videoEditorEffectButterflies => 'Mga paru-paro';

  @override
  String get videoEditorEffectFlames => 'Liyab';

  @override
  String get videoEditorEffectShootingStars => 'Mga bulalakaw';

  @override
  String get videoEditorEffectPaperPlanes => 'Mga eroplanong papel';

  @override
  String get videoEditorEffectStreamers => 'Mga streamer';

  @override
  String get videoEditorEffectDandelions => 'Mga dandelion';

  @override
  String get videoEditorEffectBats => 'Mga paniki';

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
  String get videoEditorEffectHeartbeat => 'Tibok ng Puso';

  @override
  String get videoEditorEffectSlowZoom => 'Mabagal na Zoom';

  @override
  String get videoEditorEffectPlasma => 'Plasma';

  @override
  String get videoEditorEffectEnergyWave => 'Energy Wave';

  @override
  String get videoEditorEffectSmokeBurst => 'Smoke Burst';

  @override
  String get videoEditorEffectComic => 'Komiks';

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
  String get videoEditorEffectSpiralTunnel => 'Spiral na Tunnel';

  @override
  String get videoEditorEffectHeatHaze => 'Alon ng Init';

  @override
  String get videoEditorEffectShatteredGlass => 'Basag na Salamin';

  @override
  String get videoEditorEffectTinyPlanet => 'Maliit na Planeta';

  @override
  String get videoEditorEffectEightBit => '8-Bit';

  @override
  String get videoEditorEffectAnaglyph => '3D Glasses';

  @override
  String get videoEditorEffectCamcorder => 'Camcorder';

  @override
  String get videoEditorEffectHandheld => 'Handheld Screen';

  @override
  String get videoEditorEffectFilmBurn => 'Sunog na Film';

  @override
  String get videoEditorEffectLedWall => 'LED Wall';

  @override
  String get videoEditorEffectCctv => 'CCTV Camera';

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
  String get videoEditorEffectMoonlight => 'Liwanag ng Buwan';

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
  String get videoEditorEffectRainbowCycle => 'Ikot ng bahaghari';

  @override
  String get videoEditorEffectCategoryRetro => 'Retro';

  @override
  String get videoEditorEffectCategoryArt => 'Sining';

  @override
  String get videoEditorEffectCategoryGlitch => 'Glitch';

  @override
  String get videoEditorEffectCategoryDistort => 'Distort';

  @override
  String get videoEditorEffectCategoryLight => 'Liwanag';

  @override
  String get videoEditorEffectCategoryMotion => 'Galaw';

  @override
  String get videoEditorEffectCategoryTime => 'Oras';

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
  String get videoEditorEffectCategoryOnVideo => 'Sa video na ito';

  @override
  String get videoEditorEffectCategoryRecent => 'Recent';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return 'Idagdag ang $effect sa favorites';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return 'Tanggalin ang $effect sa favorites';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return 'Naidagdag ang $effect sa favorites';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return 'Natanggal ang $effect sa favorites';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      'Hindi na-update ang favorites mo. Subukan ulit.';

  @override
  String get videoEditorEffectShapeFadeColor =>
      'Kulay ng fade, itim hanggang puti';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'Lambot ng gilid';

  @override
  String get videoEditorEffectShapeCinemaBars => 'Dami ng bar';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'Dami ng tupi';

  @override
  String get videoEditorEffectShapeFocusBlur => 'Lakas ng blur';

  @override
  String get videoEditorEffectShapeTvGlow => 'Laki ng glow';

  @override
  String get videoEditorEffectShapeCountdownWear => 'Pagkaluma ng film';

  @override
  String get videoEditorEffectShapeGlitchBlocks =>
      'Hugis ng block, square hanggang slice';

  @override
  String get videoEditorEffectShapePixelateSize => 'Laki ng pixel';

  @override
  String get videoEditorEffectShapeShutterBlades => 'Dami ng blade';

  @override
  String get videoEditorEffectShapeBlindsSlats => 'Dami ng slat';

  @override
  String get videoEditorEffectShapeInkDrops => 'Dami ng patak ng tinta';

  @override
  String get videoEditorEffectShapeZipperTeeth => 'Laki ng ngipin';

  @override
  String get videoEditorEffectShapeFogDensity => 'Kapal ng hamog';

  @override
  String get videoEditorEffectShapeWipes => 'Bilang ng punas';

  @override
  String get videoEditorEffectShapeFlakeSize => 'Laki ng snowflake';

  @override
  String get videoEditorEffectShapeCoinSize => 'Laki ng barya';

  @override
  String get videoEditorEffectShapeBalloonSize => 'Laki ng lobo';

  @override
  String get videoEditorEffectShapeCloudSize => 'Laki ng ulap';

  @override
  String get videoEditorEffectShapePetalSize => 'Laki ng talulot';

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
  String get videoEditorEffectFoggyGlass => 'Mahamog na Salamin';

  @override
  String get videoEditorEffectFoggedUp => 'Humahamog na Salamin';

  @override
  String get videoEditorEffectSnowWiper => 'Snow Wiper';

  @override
  String get videoEditorEffectSnowedIn => 'Natabunan ng Snow';

  @override
  String get videoEditorEffectDayNight => 'Araw at Gabi';

  @override
  String get videoEditorEffectFourSeasons => 'Four Seasons';

  @override
  String get videoEditorEffectCube => 'Cube';

  @override
  String get videoEditorEffectBurningMotion => 'Nag-aapoy na Galaw';

  @override
  String get videoEditorEffectEmojiMosaic => 'Emoji Mosaic';

  @override
  String get videoEditorEffectSandDrawing => 'Guhit sa Buhangin';

  @override
  String get videoEditorEffectSnowCover => 'Tabon ng Snow';

  @override
  String get videoEditorEffectSparkler => 'Sparkler';

  @override
  String get videoEditorEffectGhosts => 'Mga Multo';

  @override
  String get videoEditorEffectEndlessZoom => 'Walang-hanggang Zoom';

  @override
  String get videoEditorEffectZoetrope => 'Zoetrope';

  @override
  String get videoEditorEffectDoodleNotebook => 'Kuwaderno ng Dudel';

  @override
  String get videoEditorEffectHeartBokeh => 'Bokeh na Puso';

  @override
  String get videoEditorEffectConfettiCannon => 'Kanyon ng Confetti';

  @override
  String get videoEditorEffectScratchOff => 'Kaskasin';

  @override
  String get videoEditorEffectScratchCard => 'Scratch Card';

  @override
  String get videoEditorEffectBalloonsAway => 'Lipad, Mga Lobo';

  @override
  String get videoEditorEffectBalloonWall => 'Pader ng Lobo';

  @override
  String get videoEditorEffectCloudsPart => 'Bumubukas na Ulap';

  @override
  String get videoEditorEffectCloudsClose => 'Sumasarang Ulap';

  @override
  String get videoEditorEffectPetalsAway => 'Nililipad na Talulot';

  @override
  String get videoEditorEffectRosePetals => 'Mga Talulot ng Rosas';

  @override
  String get videoEditorFilterCategoryNatural => 'Natural';

  @override
  String get videoEditorFilterCategoryVibrant => 'Matingkad';

  @override
  String get videoEditorFilterCategoryWarm => 'Mainit';

  @override
  String get videoEditorFilterCategoryCool => 'Malamig';

  @override
  String get videoEditorFilterCategoryVintage => 'Vintage';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'Itim at puti';

  @override
  String get videoEditorFilterCategoryTints => 'Mga kulay';

  @override
  String get videoEditorEffectSearchHint => 'Maghanap ng mga effect';

  @override
  String get videoEditorEffectSearchNoResults =>
      'Walang nahanap na effect. Subukan ang ibang salita.';

  @override
  String get videoEditorFilterSearchHint => 'Maghanap ng mga filter';

  @override
  String get videoEditorFilterSearchNoResults =>
      'Walang nahanap na filter. Subukan ang ibang salita.';

  @override
  String get videoEditorPickerSearchClose => 'Isara ang paghahanap';

  @override
  String get videoEditorFilterSettingsOpen => 'Mga setting ng filter';

  @override
  String get videoEditorFilterLightTitle => 'Ilaw';

  @override
  String get videoEditorFilterLightReset => 'I-reset ang ilaw';

  @override
  String get videoEditorFilterColorReset => 'I-reset ang kulay';

  @override
  String get videoEditorFilterOverlayTitle => 'Overlay';

  @override
  String get videoEditorFilterOverlayReset => 'I-reset ang overlay';

  @override
  String get videoEditorFilterCastTitle => 'Bahid ng kulay';

  @override
  String get videoEditorFilterCastReset => 'I-reset ang bahid ng kulay';

  @override
  String get videoEditorFilterBalanceTitle => 'Balanse ng kulay';

  @override
  String get videoEditorFilterBalanceReset => 'I-reset ang balanse ng kulay';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => 'Bilang';

  @override
  String get videoEditorDropsSizeLabel => 'Laki';

  @override
  String get videoEditorDropsSpeedLabel => 'Bilis';

  @override
  String get videoEditorDropsFrostLabel => 'Frost';

  @override
  String get videoEditorDropsFringesLabel => 'Kulay sa gilid';

  @override
  String get videoEditorDropsShuffle => 'I-shuffle';

  @override
  String get videoEditorEffectsTimeReplaced =>
      'Isang Oras effect o Datamosh lang sa isang pagkakataon. Iba ang magiging itsura ng dalawang magkasabay kapag na-export, kaya pinalitan namin ang isa pa dito.';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      'Isang Oras effect o Datamosh lang sa isang pagkakataon. Iba ang magiging itsura ng dalawang magkasabay kapag na-export.';

  @override
  String get videoEditorEffectsOnBeat => 'Sa beat';

  @override
  String get videoEditorEffectsOnBeatFinding => 'Hinahanap ang beat…';

  @override
  String get videoEditorEffectsOnBeatNoBeat =>
      'Walang steady na beat sa sound na ito';

  @override
  String get videoEditorEffectsOnBeatNoSound =>
      'Magdagdag ng music o i-on ang sound ng isang clip';

  @override
  String get videoEditorEffectsFollowSound => 'Sundan ang sound';

  @override
  String get videoEditorEffectsFollowSoundOff => 'Naka-off';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'Lahat';

  @override
  String get videoEditorEffectsFollowSoundBass => 'Bass';

  @override
  String get videoEditorEffectsFollowSoundMids => 'Mids';

  @override
  String get videoEditorEffectsFollowSoundHighs => 'Highs';

  @override
  String get videoEditorEffectsFollowSoundListening =>
      'Pinakikinggan ang sound…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'Hindi mabasa ang sound, kaya pareho lang ang lakas ng effect';

  @override
  String get videoEditorEffectSettingsOpen => 'Mga setting ng effect';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return 'Mga setting: $effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds s';
  }

  @override
  String get videoEditorEffectHitDuration => 'Tagal';

  @override
  String get videoEditorEffectHitRepeat => 'Ulitin';

  @override
  String get videoEditorEffectHitOnce =>
      'Isang beses, kung saan nagsisimula ang effect sa timeline';

  @override
  String get videoEditorEffectHitInterval => 'Pagitan';

  @override
  String get videoEditorEffectLookTitle => 'Itsura';

  @override
  String get videoEditorEffectHitHorizontal => 'Pahalang na posisyon';

  @override
  String get videoEditorEffectHitVertical => 'Patayong posisyon';

  @override
  String get videoEditorEffectHitReach => 'Abot';

  @override
  String get videoEditorEffectHitShake => 'Yanig';

  @override
  String get videoEditorEffectHitPunch => 'Zoom punch';

  @override
  String get videoEditorEffectLookReset => 'I-reset ang itsura';

  @override
  String get videoEditorEffectTimingTitle => 'Timing';

  @override
  String get videoEditorEffectTimingReset => 'I-reset ang timing';

  @override
  String get videoEditorEffectMotionTitle => 'Galaw';

  @override
  String get videoEditorEffectMotionReset => 'I-reset ang galaw';

  @override
  String get videoEditorEffectSettingFocus => 'Focus';

  @override
  String get videoEditorEffectSettingWidth => 'Lapad';

  @override
  String get videoEditorEffectSettingDirection => 'Direksyon';

  @override
  String get videoEditorEffectSettingHorizontal => 'Pahalang';

  @override
  String get videoEditorEffectSettingVertical => 'Patayo';

  @override
  String get videoEditorEffectSettingClockwise => 'Sunod sa orasan';

  @override
  String get videoEditorEffectSettingAnticlockwise => 'Salungat sa orasan';

  @override
  String get videoEditorEffectSettingZoomIn => 'Zoom in';

  @override
  String get videoEditorEffectSettingZoomOut => 'Zoom out';

  @override
  String get videoEditorEffectSettingSpacing => 'Pagitan';

  @override
  String get videoEditorEffectSettingAngle => 'Anggulo';

  @override
  String get videoEditorEffectSettingHue => 'Kulay';

  @override
  String get videoEditorEffectSettingLength => 'Haba';

  @override
  String get videoEditorEffectSettingSensitivity => 'Sensitivity';

  @override
  String get videoEditorEffectSettingPosition => 'Posisyon';

  @override
  String get videoEditorEffectSettingWind => 'Hangin';

  @override
  String get videoEditorEffectSettingDotSize => 'Laki ng tuldok';

  @override
  String get videoEditorEffectSettingOutline => 'Balangkas';

  @override
  String get videoEditorEffectSettingDepth => 'Lalim';

  @override
  String get videoEditorEffectSettingLevels => 'Antas';

  @override
  String get videoEditorEffectSettingPixelSize => 'Laki ng pixel';

  @override
  String get videoEditorEffectSettingOffset => 'Usog';

  @override
  String get videoEditorEffectSettingBrushSize => 'Laki ng brush';

  @override
  String get videoEditorEffectSettingDensity => 'Kapal';

  @override
  String get videoEditorEffectSettingGrain => 'Butil';

  @override
  String get videoEditorEffectSettingGrid => 'Grid';

  @override
  String get videoEditorEffectSettingLayers => 'Patong';

  @override
  String get videoEditorEffectSettingShadow => 'Anino';

  @override
  String get videoEditorEffectSettingFirstInk => 'Unang tinta';

  @override
  String get videoEditorEffectSettingSecondInk => 'Ikalawang tinta';

  @override
  String get videoEditorEffectSettingLeftLight => 'Kaliwang ilaw';

  @override
  String get videoEditorEffectSettingRightLight => 'Kanang ilaw';

  @override
  String get videoEditorEffectSettingColors => 'Mga kulay';

  @override
  String get videoEditorEffectSettingOriginalColors => 'Orihinal';

  @override
  String get videoEditorEffectSettingSingleColor => 'Isang kulay';

  @override
  String get videoEditorEffectSettingDelay => 'Pagkaantala';

  @override
  String get videoEditorEffectSettingDown => 'Pababa';

  @override
  String get videoEditorEffectSettingUp => 'Pataas';

  @override
  String get videoEditorEffectSettingRight => 'Pakanan';

  @override
  String get videoEditorEffectSettingLeft => 'Pakaliwa';

  @override
  String get videoEditorEffectSettingFrequency => 'Dalas';

  @override
  String get videoEditorEffectSettingDistance => 'Layo';

  @override
  String get videoEditorEffectSettingScanlines => 'Scanline';

  @override
  String get videoEditorEffectSettingGrainSize => 'Laki ng butil';

  @override
  String get videoEditorEffectSettingSepia => 'Sepia';

  @override
  String get videoEditorEffectSettingFlicker => 'Kurap';

  @override
  String get videoEditorEffectSettingGlow => 'Glow';

  @override
  String get videoEditorEffectSettingVignette => 'Vignette';

  @override
  String get videoEditorEffectSettingTempo => 'Tempo';

  @override
  String get videoEditorEffectSettingWavelength => 'Haba ng alon';

  @override
  String get videoEditorEffectSettingRecLight => 'Kumikislap na REC';

  @override
  String get videoEditorEffectSettingDateStamp => 'Tatak ng petsa';

  @override
  String get videoEditorEffectSettingDate => 'Petsa';

  @override
  String get videoEditorEffectSettingDateFormat => 'Format';

  @override
  String get videoEditorEffectSettingTime => 'Oras';

  @override
  String get videoEditorEffectSettingLightShade => 'Mapusyaw na kulay';

  @override
  String get videoEditorEffectSettingDarkShade => 'Madilim na kulay';

  @override
  String get videoEditorEffectSettingRange => 'Saklaw';

  @override
  String get videoEditorEffectSettingSoftness => 'Lambot';

  @override
  String get videoEditorEffectSettingShape => 'Hugis';

  @override
  String get videoEditorEffectSettingLoop => 'Loop';

  @override
  String get videoEditorEffectSettingEmoji => 'Emoji';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'Higit pang emoji';

  @override
  String get videoEditorEffectSettingRoll => 'Pagkiling';

  @override
  String get videoEditorEffectSettingStrength => 'Lakas';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect sa beat';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel =>
      'Buksan ang editor ng pagsasaayos';

  @override
  String get videoEditorTuneBrightness => 'Liwanag';

  @override
  String get videoEditorTuneContrast => 'Kontrast';

  @override
  String get videoEditorTuneSaturation => 'Saturasyon';

  @override
  String get videoEditorTuneExposure => 'Eksposyur';

  @override
  String get videoEditorTuneHue => 'Kulay';

  @override
  String get videoEditorTuneTemperature => 'Temperatura';

  @override
  String get videoEditorTuneTint => 'Tina';

  @override
  String get videoEditorTuneFade => 'Kupas';

  @override
  String get videoEditorTuneHighlights => 'Highlight';

  @override
  String get videoEditorTuneShadows => 'Anino';

  @override
  String get videoEditorTuneVibrance => 'Sigla';

  @override
  String get videoEditorTuneSharpen => 'Talas';

  @override
  String get videoEditorTuneColor => 'Mga kulay';

  @override
  String get videoEditorTuneCurve => 'Kurba';

  @override
  String get videoEditorTuneLightness => 'Pagkaliwanag';

  @override
  String get videoEditorTuneColorRed => 'Pula';

  @override
  String get videoEditorTuneColorOrange => 'Kahel';

  @override
  String get videoEditorTuneColorYellow => 'Dilaw';

  @override
  String get videoEditorTuneColorGreen => 'Berde';

  @override
  String get videoEditorTuneColorAqua => 'Aqua';

  @override
  String get videoEditorTuneColorBlue => 'Asul';

  @override
  String get videoEditorTuneColorPurple => 'Lila';

  @override
  String get videoEditorTuneColorMagenta => 'Magenta';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => 'Itim';

  @override
  String get videoEditorTuneCurveMidtones => 'Midtone';

  @override
  String get videoEditorTuneCurveWhites => 'Puti';

  @override
  String get videoEditorTuneChanged => 'Binago';

  @override
  String get videoEditorAudioLabel => 'Audio';

  @override
  String get videoEditorAddTitle => 'Idagdag';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'Buksan ang Library';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'Buksan ang audio editor';

  @override
  String get videoEditorCaptionsLabel => 'Mga subtitle';

  @override
  String get videoEditorOpenCaptionsSemanticLabel =>
      'Buksan ang subtitle editor';

  @override
  String get videoEditorCaptionsStyleTab => 'Istilo';

  @override
  String get videoEditorCaptionsCcOnly => 'CC lang';

  @override
  String get videoEditorCaptionsCcOnlyHint =>
      'Puwedeng i-on at i-off ng mga manonood ang mga subtitle.';

  @override
  String get videoEditorCaptionsBurnedInHint =>
      'Bahagi ng video ang mga subtitle at laging nakikita.';

  @override
  String get videoEditorCaptionsCueStart => 'Simula';

  @override
  String get videoEditorCaptionsCueEnd => 'Dulo';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel => 'Posisyon sa video';

  @override
  String get videoEditorCaptionsPresetCustom => 'Custom';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'Custom na estilo';

  @override
  String get videoEditorCaptionsCustomApply => 'Ilapat';

  @override
  String get videoEditorCaptionsCustomFont => 'Font';

  @override
  String get videoEditorCaptionsCustomTextColor => 'Kulay ng teksto';

  @override
  String get videoEditorCaptionsCustomBackground => 'Background';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => 'Kulay ng background';

  @override
  String get videoEditorCaptionsCustomHighlightColor => 'Kulay ng highlight';

  @override
  String get videoEditorCaptionsCustomAnimation => 'Animation';

  @override
  String get videoEditorCaptionsAnimationNone => 'Wala';

  @override
  String get videoEditorCaptionsAnimationFade => 'Fade';

  @override
  String get videoEditorCaptionsAnimationPop => 'Pop';

  @override
  String get videoEditorCaptionsAnimationSpring => 'Spring';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'Karaoke';

  @override
  String get videoEditorCaptionsEditTitle => 'Mga subtitle';

  @override
  String get videoEditorCaptionsGeneratingTitle => 'Nakikinig…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle =>
      'Ginagawang mga suhestiyong subtitle ang audio mo.';

  @override
  String get videoEditorCaptionsReadyAnnouncement =>
      'Handa na ang mga subtitle';

  @override
  String get videoEditorCaptionsNoSpeechTitle => 'Wala kaming narinig na boses';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle =>
      'Puwede mo pa ring isulat ang mga subtitle.';

  @override
  String get videoEditorCaptionsUnavailableTitle =>
      'Hindi available ang speech recognition sa device na ito';

  @override
  String get videoEditorCaptionsUnavailableSubtitle =>
      'Puwede mong isulat ang mga subtitle.';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle =>
      'Hindi pinapayagan ang speech recognition';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      'I-enable ito sa Settings o isulat ang mga subtitle.';

  @override
  String get videoEditorCaptionsFailedTitle =>
      'Hindi gumana ang transcription ngayon';

  @override
  String get videoEditorCaptionsFailedSubtitle =>
      'Puwede mong isulat ang mga subtitle.';

  @override
  String get videoEditorCaptionsStartEmptyButton =>
      'Ako na ang magsusulat ng mga subtitle';

  @override
  String get videoEditorCaptionsAddCue => 'Magdagdag ng subtitle';

  @override
  String get videoEditorCaptionsCueTextHint => 'Teksto ng subtitle';

  @override
  String get videoEditorCaptionsDeleteTrack => 'Alisin ang lahat ng subtitle';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle =>
      'Alisin ang mga subtitle?';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'Mawawala ang lahat ng teksto at timing.';

  @override
  String get videoEditorCaptionsCloseSemanticLabel =>
      'Isara ang subtitle editor';

  @override
  String get videoEditorCaptionsDoneSemanticLabel =>
      'Kumpirmahin ang mga subtitle';

  @override
  String get videoEditorCaptionsPresetTitle => 'Istilo ng subtitle';

  @override
  String get videoEditorCaptionsPresetSaved => 'Naka-save';

  @override
  String get videoEditorCaptionsSavedStylesTitle => 'Mga naka-save na style';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent =>
      'I-save ang kasalukuyang style';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'Wala pang naka-save. Gumawa ng custom style, i-save dito, at gamitin ulit ang look sa susunod mong video.';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed =>
      'Hindi ma-load ang mga naka-save mong style.';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'Pangalan ng style';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'I-save ang style';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => 'I-save';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle =>
      'Palitan ang pangalan ng style';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction =>
      'Palitan ang pangalan';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return 'I-delete ang “$name”?';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'Mananatili ang look ng mga caption na gumagamit na ng style na ito.';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return 'I-apply ang $name';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return 'Iba pang opsyon para sa $name';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return 'I-drag para baguhin ang pagkakasunod-sunod ng $name';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return 'Na-save bilang “$name”';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed =>
      'Hindi ma-save ang style.';

  @override
  String get videoEditorTitleStylesLabel => 'Mga Style';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel =>
      'Mga naka-save na style para sa text na ito';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'Wala pang naka-save. I-style ang text mo ayon sa gusto mo, i-save dito, at gamitin ulit ang look sa susunod mong video.';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'Mananatili ang look ng text na gumagamit na ng style na ito.';

  @override
  String get videoEditorEffectStylesTitle => 'Mga effect style';

  @override
  String get videoEditorEffectStylesReadyMade => 'Handa nang gamitin';

  @override
  String get videoEditorEffectStyleHomeVideo => 'Home Video';

  @override
  String get videoEditorEffectStyleSilentMovie => 'Silent Movie';

  @override
  String get videoEditorEffectStyleDaydream => 'Daydream';

  @override
  String get videoEditorEffectStyleSummerEvening => 'Gabi ng Tag-init';

  @override
  String get videoEditorEffectStyleClubNight => 'Club Night';

  @override
  String get videoEditorEffectStyleNeonRain => 'Neon na Ulan';

  @override
  String get videoEditorEffectStyleHauntedNight => 'Gabing Minumulto';

  @override
  String get videoEditorEffectStyleComicAction => 'Comic Action';

  @override
  String get videoEditorEffectStylesSaveCurrent =>
      'I-save ang mga effect ng video na ito';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'Papalitan ng style ang mga effect ng video na ito. Ibalik sila gamit ang I-undo.';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'Magdagdag muna ng effect sa video na ito, tapos i-save ang look dito.';

  @override
  String get videoEditorEffectStylesEmpty =>
      'Wala pang naka-save. I-save dito ang mix mo ng mga effect at ibigay ang parehong look sa susunod mong video sa isang tap.';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'Mananatili ang mga effect ng mga video na gumagamit na ng style na ito.';

  @override
  String get videoEditorCaptionsPresetClassic => 'Klasiko';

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
  String get videoEditorCaptionsPresetTypewriter => 'Makinilya';

  @override
  String get videoEditorCaptionsPresetMarker => 'Marker';

  @override
  String get videoEditorCaptionsPresetScript => 'Kaligrapiya';

  @override
  String get videoEditorCaptionsPresetRetro => 'Retro';

  @override
  String get videoEditorCaptionsPresetElegant => 'Elegante';

  @override
  String get videoEditorCaptionsPresetBubble => 'Bula';

  @override
  String get videoEditorCaptionsPresetNeon => 'Neon';

  @override
  String get videoEditorCaptionsPresetBold => 'Makapal';

  @override
  String get videoEditorCaptionsPresetDreamy => 'Panaginip';

  @override
  String get videoEditorCaptionsPresetOcean => 'Karagatan';

  @override
  String get videoEditorCaptionsPresetSunny => 'Maaraw';

  @override
  String get videoEditorCaptionsPresetHandwritten => 'Sulat-kamay';

  @override
  String get videoEditorCaptionsPresetSerif => 'Serif';

  @override
  String get videoEditorCaptionsPresetStamp => 'Selyo';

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
  String get videoEditorCaptionsPresetGlow => 'Liwanag';

  @override
  String get videoEditorCaptionsPresetComic => 'Komiks';

  @override
  String get videoEditorCaptionsPresetCandy => 'Kendi';

  @override
  String get videoEditorCaptionsPresetArcade => 'Arcade';

  @override
  String get videoEditorCaptionsPresetCinema => 'Sine';

  @override
  String get videoEditorCaptionsPresetWordBox => 'Kahon ng salita';

  @override
  String get videoEditorCaptionsPresetWordPop => 'Pop na salita';

  @override
  String get videoEditorCaptionsPresetSingAlong => 'Sabayang kanta';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'Teleprompter';

  @override
  String get videoEditorCaptionsPresetOneWord => 'Isang salita';

  @override
  String get videoEditorCaptionsPresetTyping => 'Nagta-type';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'Dilaw na sine';

  @override
  String get videoEditorCaptionsPresetTerminal => 'Terminal';

  @override
  String get videoEditorOpenTextSemanticLabel => 'Buksan ang text editor';

  @override
  String get videoEditorOpenDrawSemanticLabel => 'Buksan ang draw editor';

  @override
  String get videoEditorOpenBlurSemanticLabel =>
      'I-blur o i-pixelate ang bahagi ng video';

  @override
  String get videoEditorOpenFilterSemanticLabel => 'Buksan ang filter editor';

  @override
  String get videoEditorOpenStickerSemanticLabel => 'Buksan ang sticker editor';

  @override
  String get videoEditorAudioVisualizerLabel => 'Visualizer';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      'Magdagdag ng visualizer na gumagalaw kasabay ng tunog';

  @override
  String get videoEditorAudioVisualizerColorLabel => 'Kulay ng visualizer';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'Bars';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'Mirror';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'Wave';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'Bilog';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'Boses';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'Blocks';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'Blob';

  @override
  String get videoEditorAudioVisualizerAdd => 'Magdagdag ng visualizer';

  @override
  String get videoEditorAudioVisualizerDensityLabel => 'Density';

  @override
  String get videoEditorAudioVisualizerDensityFewer => 'Mas kaunti';

  @override
  String get videoEditorAudioVisualizerDensityMore => 'Mas marami';

  @override
  String get videoEditorAudioVisualizerReactionLabel => 'Reaksyon';

  @override
  String get videoEditorAudioVisualizerReactionCalm => 'Kalmado';

  @override
  String get videoEditorAudioVisualizerReactionLively => 'Masigla';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'Lapad ng bar';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => 'Manipis';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => 'Malapad';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'Halimbawang beat';

  @override
  String get videoEditorSaveDraftTitle => 'I-save ang draft mo?';

  @override
  String get videoEditorSaveDraftSubtitle =>
      'Itago ang mga edit para sa susunod, o burahin at lumabas sa editor.';

  @override
  String get videoEditorSaveDraftButton => 'I-save ang draft';

  @override
  String get videoEditorDiscardChangesButton => 'Burahin ang mga pagbabago';

  @override
  String get videoEditorKeepEditingButton => 'Magpatuloy sa pag-edit';

  @override
  String get videoEditorDeleteLayerDropZone =>
      'Drop zone para burahin ang layer';

  @override
  String get videoEditorReleaseToDeleteLayer =>
      'Bitawan para burahin ang layer';

  @override
  String get videoEditorDoneLabel => 'Tapos na';

  @override
  String get videoEditorPlayPauseSemanticLabel => 'I-play o i-pause ang video';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return 'Invalid ang split position. Dapat hindi bababa sa ${minDurationMs}ms ang haba ng dalawang clip.';
  }

  @override
  String get videoEditorSaveSelectedClip => 'I-save ang napiling clip';

  @override
  String get videoEditorSaveClip => 'I-save ang clip';

  @override
  String get videoEditorClipSavedSuccess => 'Na-save sa library ang clip';

  @override
  String get videoEditorClipSaveFailed => 'Hindi na-save ang clip';

  @override
  String get videoEditorColorPickerSemanticLabel => 'Pumili ng kulay';

  @override
  String get videoEditorUndoSemanticLabel => 'I-undo';

  @override
  String get videoEditorRedoSemanticLabel => 'I-redo';

  @override
  String get videoEditorTextColorSemanticLabel => 'Kulay ng text';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'Alignment ng text';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'Background ng text';

  @override
  String get videoEditorTextDontWrap => 'Huwag i-wrap';

  @override
  String get videoEditorTextWrapAtEdges => 'I-wrap sa gilid';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'Istilo ng teksto';

  @override
  String get videoEditorTextOutline => 'Outline';

  @override
  String get videoEditorTextOutlineThickness => 'Kapal ng outline';

  @override
  String get videoEditorTextOutlineColor => 'Kulay ng outline';

  @override
  String get videoEditorTextShadow => 'Anino';

  @override
  String get videoEditorTextShadowStrength => 'Tindi ng anino';

  @override
  String get videoEditorTextShadowColor => 'Kulay ng anino';

  @override
  String get videoEditorTextLook => 'Effect';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'Kinang';

  @override
  String get videoEditorTextLookHollow => 'Hungkag';

  @override
  String get videoEditorTextLookChrome => 'Chrome';

  @override
  String get videoEditorTextLookBreathe => 'Hinga';

  @override
  String get videoEditorTextLookEclipse => 'Eklipse';

  @override
  String get videoEditorTextLookOnFire => 'Nag-aapoy';

  @override
  String get videoEditorTextLookGold => 'Ginto';

  @override
  String get videoEditorTextLookFillUp => 'Napupuno';

  @override
  String get videoEditorTextLookDrip => 'Tumutulo';

  @override
  String get videoEditorTextLookPixel => 'Pixel';

  @override
  String get videoEditorTextLookJelly => 'Jelly';

  @override
  String get videoEditorTextLookZoomTrail => 'Zoom trail';

  @override
  String get videoEditorTextLookSnowedIn => 'May niyebe';

  @override
  String get videoEditorTextLookDancing => 'Sumasayaw';

  @override
  String get videoEditorTextLookScramble => 'Scramble';

  @override
  String get videoEditorTextLookLava => 'Lava';

  @override
  String get videoEditorTextLookCodeRain => 'Ulan ng code';

  @override
  String get videoEditorTextLookSplitFlap => 'Split flap';

  @override
  String get videoEditorTextLookEarthquake => 'Lindol';

  @override
  String get videoEditorTextLookShatter => 'Basag';

  @override
  String get videoEditorTextLookCoinFlip => 'Kara krus';

  @override
  String get videoEditorTextLookDomino => 'Domino';

  @override
  String get videoEditorTextLookOnStrings => 'Nakasabit';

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
  String get videoEditorTextLookTumble => 'Nahuhulog';

  @override
  String get videoEditorTextLookBlownAway => 'Tinangay';

  @override
  String get videoEditorTextLookGooglyEyes => 'Googly eyes';

  @override
  String get videoEditorTextLookLittleLegs => 'Munting paa';

  @override
  String get videoEditorTextLookRedacted => 'Nakatakip';

  @override
  String get videoEditorTextLookClouds => 'Mga ulap';

  @override
  String get videoEditorTextLookWordTiles => 'Word tiles';

  @override
  String get videoEditorTextLookSparkler => 'Lusis';

  @override
  String get videoEditorTextLookContourLines => 'Contour lines';

  @override
  String get videoEditorTextLookSlotMachine => 'Slot machine';

  @override
  String get videoEditorTextLookPopcorn => 'Popcorn';

  @override
  String get videoEditorTextLookWhirlwind => 'Ipo-ipo';

  @override
  String get videoEditorTextLookParachutes => 'Mga parachute';

  @override
  String get videoEditorTextLookStrength => 'Tindi ng effect';

  @override
  String get videoEditorTextLineHeight => 'Taas ng linya';

  @override
  String get videoEditorTextLetterSpacing => 'Pagitan ng mga titik';

  @override
  String get videoEditorTextBold => 'Bold';

  @override
  String get videoEditorTextItalic => 'Italic';

  @override
  String get videoEditorTextUnderline => 'Underline';

  @override
  String get videoEditorTextStrikethrough => 'Strikethrough';

  @override
  String get videoEditorTextUppercase => 'Lahat malalaking titik';

  @override
  String get videoEditorTextCurve => 'Kurba';

  @override
  String get videoEditorTextStyleFormat => 'Format';

  @override
  String get videoEditorTextThickness => 'Kapal';

  @override
  String get videoEditorTextStrength => 'Tindi';

  @override
  String get videoEditorTextStyleInUse => 'Ginagamit';

  @override
  String get videoEditorTextFillSolid => 'Solid';

  @override
  String get videoEditorTextFillGradient => 'Gradient';

  @override
  String get videoEditorTextGradientPresets => 'Mga preset';

  @override
  String get videoEditorTextGradientColors => 'Mga kulay';

  @override
  String get videoEditorTextGradientAddColor => 'Magdagdag ng kulay';

  @override
  String get videoEditorTextGradientRemoveColor => 'Alisin ang huling kulay';

  @override
  String get videoEditorTextGradientSunset => 'Paglubog ng araw';

  @override
  String get videoEditorTextGradientOcean => 'Karagatan';

  @override
  String get videoEditorTextGradientRainbow => 'Bahaghari';

  @override
  String get videoEditorTextGradientMint => 'Mint';

  @override
  String get videoEditorTextGradientCandy => 'Kendi';

  @override
  String get videoEditorTextGradientAurora => 'Aurora';

  @override
  String get videoEditorTextGradientLeftToRight => 'Mula kaliwa pakanan';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight =>
      'Mula kaliwang itaas pakanang ibaba';

  @override
  String get videoEditorTextGradientTopToBottom => 'Mula itaas pababa';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft =>
      'Mula kanang itaas pakaliwang ibaba';

  @override
  String get videoEditorTextGradientRightToLeft => 'Mula kanan pakaliwa';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft =>
      'Mula kanang ibaba pakaliwang itaas';

  @override
  String get videoEditorTextGradientBottomToTop => 'Mula ibaba pataas';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight =>
      'Mula kaliwang ibaba pakanang itaas';

  @override
  String get videoEditorFontSemanticLabel => 'Font';

  @override
  String get videoEditorFontCategorySans => 'Sans serif';

  @override
  String get videoEditorFontCategoryHeadline => 'Headline';

  @override
  String get videoEditorFontCategoryScript => 'Script at sulat-kamay';

  @override
  String get videoEditorFontCategorySerif => 'Serif';

  @override
  String get videoEditorFontCategoryEffect => 'Outline at effect';

  @override
  String get videoEditorFontCategoryMono => 'Mono at tech';

  @override
  String get videoEditorFontCategoryThemed => 'May tema';

  @override
  String get videoEditorFontCategoryOtherScripts => 'Ibang script';

  @override
  String get videoEditorStickerCategoryParty => 'Party at Musika';

  @override
  String get videoEditorStickerCategoryHands => 'Mga Kamay at Mukha';

  @override
  String get videoEditorStickerCategoryRetro => 'Retro at Tech';

  @override
  String get videoEditorStickerCategoryTravel => 'Sports at Paglalakbay';

  @override
  String get videoEditorStickerCategorySigns => 'Mga Karatula';

  @override
  String get videoEditorStickerCategoryEveryday => 'Araw-araw at Beauty';

  @override
  String get videoEditorNoStickersFound => 'Walang nahanap na sticker';

  @override
  String get videoEditorNoStickersAvailable => 'Walang available na sticker';

  @override
  String get videoEditorFailedLoadStickers => 'Hindi na-load ang mga sticker';

  @override
  String get videoEditorVoiceOverLabel => 'Voice over';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return 'Recording $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel =>
      'Mag-record ng voice over';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel =>
      'Simulan ang pag-record';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => 'Itigil ang pag-record';

  @override
  String get videoEditorVoiceOverHint =>
      'I-tap para mag-record. Magdagdag ng kahit ilang take.';

  @override
  String get videoEditorCensorHint => 'I-drag sa ibabaw ng gusto mong itago.';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count na recording',
      one: '$count recording',
      zero: 'Wala pang recording',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => 'Burahin ang huling recording';

  @override
  String get videoEditorVoiceOverPermissionTitle =>
      'Kailangan ng access sa mikropono';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'Payagan ang access sa mikropono para makapag-record ng voice over.';

  @override
  String get videoEditorVoiceOverOpenSettings => 'Buksan ang mga setting';

  @override
  String get videoEditorVoiceOverRecordingStarted => 'Nagsimula ang pag-record';

  @override
  String get videoEditorVoiceOverRecordingSaved => 'Na-save ang recording';

  @override
  String get videoEditorVoiceOverTooLong =>
      'Mas mahaba ang recording kaysa sa video mo';

  @override
  String get videoEditorPlaySemanticLabel => 'I-play';

  @override
  String get videoEditorPauseSemanticLabel => 'I-pause';

  @override
  String get videoEditorVolumeSemanticLabel => 'Ayusin ang volume';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return 'Volume $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => 'I-slide para i-adjust';

  @override
  String get videoEditorDetachLabel => 'I-detach';

  @override
  String get videoEditorDetachSemanticLabel =>
      'I-detach ang napiling clip mula sa timeline';

  @override
  String get videoEditorDetachTitle => 'I-detach ang clip';

  @override
  String get videoEditorDetachDescription =>
      'Lilipat ang clip sa canvas, kung saan mo siya puwedeng ilagay kahit saan. Ano ang papalit sa puwesto niya sa timeline?';

  @override
  String get videoEditorDetachReplaceRemove => 'Wala';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'Isara ang puwang – mas maaga na magsisimula ang lahat pagkatapos niyan.';

  @override
  String get videoEditorDetachReplaceColor => 'Kulay';

  @override
  String get videoEditorDetachReplaceColorDetail =>
      'Nagpapakita ng solidong kulay hangga\'t tumagal ang clip.';

  @override
  String get videoEditorDetachReplaceImage => 'Larawan';

  @override
  String get videoEditorDetachReplaceImageDetail =>
      'Kumuha ng larawan na hahawak sa puwesto niya.';

  @override
  String get videoEditorDetachedClipLabel => 'Na-detach na clip';

  @override
  String get videoEditorDetachProgressLabel => 'Inaalis ang clip mo…';

  @override
  String get videoEditorDetachFailed =>
      'Hindi ma-detach ang clip na iyon. Hindi nagbago ang timeline mo.';

  @override
  String get videoEditorFreezeFrameLabel => 'I-freeze';

  @override
  String get videoEditorFreezeFrameSemanticLabel =>
      'I-freeze ang frame sa ilalim ng playhead';

  @override
  String get videoEditorFreezeFrameProgressLabel => 'Ini-freeze ang frame…';

  @override
  String get videoEditorFreezeFrameFailed =>
      'Hindi ma-freeze ang frame na iyon. Hindi nagbago ang timeline mo.';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'Ilipat ang playhead sa napiling clip para mag-freeze ng frame.';

  @override
  String get videoEditorDetachImagePickFailed =>
      'Hindi ma-load ang larawang iyon.';

  @override
  String get videoEditorReattachLabel => 'Ibalik';

  @override
  String get videoEditorReattachSemanticLabel =>
      'Ibalik ang napiling clip sa timeline';

  @override
  String get videoEditorBackdropLabel => 'Background';

  @override
  String get videoEditorBackdropSemanticLabel =>
      'Palitan ang background na humahawak sa puwestong ito';

  @override
  String get videoEditorBackdropTitle => 'Palitan ang background';

  @override
  String get videoEditorBackdropDescription =>
      'Humahawak ng nakapirming larawan ang puwestong ito hangga\'t tumagal ang clip na na-detach mo. Ano ang dapat nitong ipakita?';

  @override
  String get videoEditorBackdropColorDetail =>
      'Pumili ng solidong kulay, o ayusin ang nandiyan na.';

  @override
  String get videoEditorBackdropImageDetail =>
      'Kumuha ng bagong larawan para hawakan ang puwesto.';

  @override
  String get videoEditorBackdropProgressLabel => 'Pinapalitan ang background…';

  @override
  String get videoEditorBackdropFailed =>
      'Hindi mapalitan ang background na iyon. Nanatili sa puwesto ang dati.';

  @override
  String get videoEditorChromaKeyLabel => 'Color mask';

  @override
  String get videoEditorChromaKeyTitle => 'Color mask';

  @override
  String get videoEditorChromaKeySemanticLabel =>
      'I-set up ang color mask para sa clip na ito';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel =>
      'Itapon ang mga pagbabago sa color mask';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel => 'Ilapat ang color mask';

  @override
  String get videoEditorOpacityLabel => 'Opacity';

  @override
  String get videoEditorOpacitySemanticLabel =>
      'I-set kung gaano ka-transparent ang napiling layer';

  @override
  String get videoEditorBlendLabel => 'Blend';

  @override
  String get videoEditorBlendSemanticLabel =>
      'I-blend ang napiling layer sa video sa ilalim nito';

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
      'Ipakita ang napiling item sa loob ng isang hugis';

  @override
  String get videoEditorShapeMaskHint =>
      'I-drag para ilipat ang hugis. I-pinch para baguhin ang laki o iikot ito, o i-drag ang isang handle para i-stretch ito.';

  @override
  String get videoEditorShapeMaskNone => 'Wala';

  @override
  String get videoEditorShapeMaskCustom => 'Custom';

  @override
  String get videoEditorShapeMaskDrawHint =>
      'I-tap para maglagay ng mga point sa paligid ng bahagi.';

  @override
  String get videoEditorShapeMaskCloseHint =>
      'I-tap ang unang point para isara ang hugis.';

  @override
  String get videoEditorShapeMaskPointsHint =>
      'I-drag ang isang point para ilipat ito. I-drag ang maliit na bilog para magdagdag ng point.';

  @override
  String get videoEditorShapeMaskDeletePoint => 'Burahin ang point';

  @override
  String get videoEditorShapeMaskCircle => 'Bilog';

  @override
  String get videoEditorShapeMaskRectangle => 'Parihaba';

  @override
  String get videoEditorShapeMaskHeart => 'Puso';

  @override
  String get videoEditorShapeMaskStar => 'Bituin';

  @override
  String get videoEditorShapeMaskTriangle => 'Tatsulok';

  @override
  String get videoEditorShapeMaskDiamond => 'Diyamante';

  @override
  String get videoEditorShapeMaskHexagon => 'Heksagono';

  @override
  String get videoEditorShapeMaskSpeechBubble => 'Lobo';

  @override
  String get videoEditorShapeMaskLinear => 'Linear';

  @override
  String get videoEditorShapeMaskInvert => 'Baligtarin';

  @override
  String get videoEditorShapeMaskSoftnessLabel => 'Lambot';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'Matalas';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'Malambot';

  @override
  String get videoEditorShapeMaskCornersLabel => 'Mga sulok';

  @override
  String get videoEditorShapeMaskCornersSquare => 'Kuwadrado';

  @override
  String get videoEditorShapeMaskCornersRound => 'Pabilog';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'Magdagdag ng keyframe, ilipat ang playhead, tapos buksan ulit ang mask para ilipat, i-resize, i-rotate o palambutin ang hugis. Dadausdos ito mula keyframe hanggang keyframe.';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel =>
      'I-edit ang mga keyframe ng shape mask';

  @override
  String get videoEditorShapeMaskBackgroundLabel => 'Background';

  @override
  String get videoEditorChromaKeyAutoDetect => 'Auto-detect';

  @override
  String get videoEditorChromaKeyPresetGreen => 'Berde';

  @override
  String get videoEditorChromaKeyPresetBlue => 'Asul';

  @override
  String get videoEditorChromaKeyScreenColorLabel => 'Kulay na ima-mask';

  @override
  String get videoEditorChromaKeyAmountLabel => 'Lakas';

  @override
  String get videoEditorChromaKeyAmountHint =>
      'Gaano karami ng na-mask na kulay ang mawawala';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'Malambot na gilid';

  @override
  String get videoEditorChromaKeyEdgeHint =>
      'Pinapalambot ang gupit para hindi magaspang ang buhok';

  @override
  String get videoEditorChromaKeySpillLabel => 'Alisin ang tint';

  @override
  String get videoEditorChromaKeySpillHint =>
      'Inaalis ang tint ng na-mask na kulay sa subject mo';

  @override
  String get videoEditorChromaKeyFineTune => 'I-fine-tune';

  @override
  String get videoEditorChromaKeyBackgroundLabel => 'Palitan ng';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'Wala';

  @override
  String get videoEditorChromaKeyBackgroundBlack => 'Itim';

  @override
  String get videoEditorChromaKeyBackgroundColor => 'Kulay';

  @override
  String get videoEditorChromaKeyBackgroundImage => 'Litrato';

  @override
  String get videoEditorChromaKeyBackgroundVideo => 'Clip';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      'Kahit anong nasa likod ng clip, makikita sa pagitan.';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      'Papalitan ang background? Pwede ang matapang na kulay o puting pader na pantay ang ilaw, basta puno ang frame at hindi mo ito suot.';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      'Walang nahanap na iisang pantay na kulay sa mga gilid ng frame. Pumili na lang ng kulay nang manual.';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'Masyadong natagalan ang pagbasa ng clip. Subukan ulit ang Auto-detect, o pumili ng kulay nang manual.';

  @override
  String get videoEditorChromaKeyTapToPick =>
      'I-tap ang kulay na gusto mong alisin';

  @override
  String get videoEditorChromaKeyDetecting => 'Hinahanap ang kulay na aalisin…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'Pumili ng clip';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'Walang laman ang library mo. Mag-save muna ng clip, tapos gamitin bilang background.';

  @override
  String get videoEditorChromaKeyImagePickFailed =>
      'Hindi ma-load ang larawang iyon.';

  @override
  String get videoEditorChromaKeyRemove => 'Alisin ang color mask';

  @override
  String get videoEditorChromaKeyFailed =>
      'Hindi na-apply ang color mask. Hindi nagbago ang clip mo.';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'Hindi naalis ang color mask. Hindi nagbago ang clip mo.';

  @override
  String get videoEditorChromaKeyApplying => 'Ina-apply ang color mask…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'Hindi maipapakita ng device na ito ang live preview. Gumagana pa rin ang mga setting mo kapag nag-export.';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'Clip $index';
  }

  @override
  String get videoEditorDeleteLabel => 'Burahin';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel =>
      'Burahin ang napiling item';

  @override
  String get videoEditorStopMotionFramesPerImageLabel =>
      'Mga frame kada larawan';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count frame',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => 'Mga frame';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    return '$count na frame kada larawan';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'Stop-motion frame $position ng $total';
  }

  @override
  String get videoEditorEditLabel => 'I-edit';

  @override
  String get videoEditorEditSelectedItemSemanticLabel =>
      'I-edit ang napiling item';

  @override
  String get videoEditorDuplicateLabel => 'I-duplicate';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel =>
      'I-duplicate ang napiling item';

  @override
  String get videoEditorCombineLabel => 'Pagsamahin';

  @override
  String get videoEditorSeparateLabel => 'Paghiwalayin';

  @override
  String get videoEditorSeparateDrawingSemanticLabel =>
      'Paghiwalayin ang drawing sa bawat stroke nito';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      'Pagsamahin ang mga napiling drawing sa isang layer';

  @override
  String get videoEditorSplitLabel => 'I-split';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel =>
      'I-split ang napiling clip';

  @override
  String get videoEditorExtractAudioLabel => 'I-extract ang Audio';

  @override
  String get videoEditorClipAudioTitle => 'Audio ng clip';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'I-extract ang audio mula sa clip at i-mute ang orihinal';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      'Hindi ma-extract ang audio: hindi available ang clip nang lokal.';

  @override
  String get videoEditorExtractAudioFailed =>
      'Hindi na-extract ang audio. Pakisubukang muli.';

  @override
  String get videoEditorSpeedLabel => 'Bilis';

  @override
  String get videoEditorSetClipSpeedSemanticLabel =>
      'Itakda ang bilis ng playback para sa napiling clip';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel =>
      'Itakda ang bilis ng playback para sa napiling sound';

  @override
  String get videoEditorReverseLabel => 'Baligtad';

  @override
  String get videoEditorReverseClipSemanticLabel =>
      'I-toggle ang pabalik na pagpapalaro para sa napiling clip';

  @override
  String get videoEditorReverseProgressLabel =>
      'Sandali lang, nirereverse namin ang clip mo';

  @override
  String get videoEditorTransformLabel => 'I-transform';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      'I-crop, i-rotate, o i-flip ang napiling clip';

  @override
  String get videoEditorTransformProgressLabel =>
      'Sandali, tina-transform namin ang iyong clip';

  @override
  String get videoEditorTransformFailed =>
      'Hindi ma-transform ang clip. Pakisubukang muli.';

  @override
  String get videoEditorTransformNoLocalFile =>
      'Hindi ma-transform: hindi available nang lokal ang clip.';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      'I-crop, i-rotate, o i-flip ang napiling frame';

  @override
  String get videoEditorTransformFrameProgressLabel =>
      'Sandali lang, tina-transform namin ang frame mo';

  @override
  String get videoEditorTransformFrameFailed =>
      'Hindi ma-transform ang frame. Subukan ulit.';

  @override
  String get videoEditorTransformRotateLabel => 'I-rotate';

  @override
  String get videoEditorTransformFlipLabel => 'I-flip';

  @override
  String get videoEditorTransformResetLabel => 'I-reset';

  @override
  String get videoEditorTransformApplySemanticLabel => 'Ilapat ang transform';

  @override
  String get videoEditorTransformCancelSemanticLabel =>
      'Kanselahin ang transform';

  @override
  String get videoEditorTransformPlayLabel => 'I-play';

  @override
  String get videoEditorTransformPauseLabel => 'I-pause';

  @override
  String get videoEditorReverseNoLocalFile =>
      'Hindi ma-reverse: hindi available ang clip nang lokal.';

  @override
  String get videoEditorReverseFailed =>
      'Hindi na-reverse ang clip. Pakisubukang muli.';

  @override
  String get videoEditorBoomerangLabel => 'Boomerang';

  @override
  String get videoEditorBoomerangClipSemanticLabel =>
      'I-toggle ang boomerang para sa napiling clip';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      'Gawing isang boomerang ang mga napiling clip';

  @override
  String get videoEditorBoomerangProgressLabel =>
      'Sandali lang, ginagawa namin ang boomerang mo';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'Dalawang beses pine-play ng boomerang ang footage mo. I-trim muna ito sa $seconds s o mas maikli.';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'Hindi magawa ang boomerang: hindi available ang clip nang lokal.';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      'Wala na ang original na footage, kaya mananatiling boomerang ang clip na ito.';

  @override
  String get videoEditorBoomerangFailed =>
      'Hindi nagawa ang boomerang. Subukan ulit.';

  @override
  String get videoEditorStabilizeLabel => 'I-stabilize';

  @override
  String get videoEditorStabilizeSemanticLabel =>
      'I-toggle ang stabilization para sa napiling clip';

  @override
  String get videoEditorStabilizeProgressLabel =>
      'Sandali lang, ini-stabilize namin ang clip mo';

  @override
  String get videoEditorStabilizeZoomHint =>
      'Bahagyang nagzo-zoom in para maging steady ang kuha.';

  @override
  String get videoEditorUnstabilizeProgressLabel =>
      'Sandali lang, ibinabalik namin ang original';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      'Hindi ma-stabilize: hindi available ang clip nang lokal.';

  @override
  String get videoEditorStabilizeFailed =>
      'Hindi na-stabilize ang clip. Pakisubukang muli.';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      'Wala na ang original na footage, kaya mananatiling naka-stabilize ang clip na ito.';

  @override
  String get videoEditorUnstabilizeFailed =>
      'Hindi ma-off ang stabilization. Pakisubukang muli.';

  @override
  String get videoEditorSpeedSheetTitle => 'Bilis ng Clip';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'Bilis ng Sound';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return 'Bilis $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => 'Constant';

  @override
  String get videoEditorSpeedModeCurve => 'Curve';

  @override
  String get videoEditorSpeedSmoothTitle => 'Smooth slow-mo';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'Pinaghahalo ang mga frame para tuloy-tuloy ang slow motion. Puwedeng mag-iwan ng ghost ang mabilis na galaw.';

  @override
  String get videoEditorSpeedSmoothUnavailable =>
      'Pabagalin ang clip sa ilalim ng 1× para gumana ito.';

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
      'I-drag pataas ang point para bumilis, pababa para bumagal';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return 'Speed point $index ng $total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return 'Tatagal nang ${seconds}s';
  }

  @override
  String get videoEditorFadeLabel => 'Fade';

  @override
  String get videoEditorFadeSoundSemanticLabel =>
      'Itakda ang fade in at fade out ng napiling sound';

  @override
  String get videoEditorFadeEffectSemanticLabel =>
      'Itakda ang fade in at fade out ng napiling effect';

  @override
  String get videoEditorFadeSheetTitle => 'Fade in at fade out';

  @override
  String get videoEditorFadeInLabel => 'Fade in';

  @override
  String get videoEditorFadeOutLabel => 'Fade out';

  @override
  String get videoEditorDuckingLabel => 'Ducking';

  @override
  String get videoEditorDuckingSemanticLabel =>
      'Hinaan ang napiling sound habang may nagsasalita';

  @override
  String get videoEditorFitClipsLabel => 'I-fit ang clips';

  @override
  String get videoEditorFitClipsSemanticLabel =>
      'I-fit ang clips sa sound na ito';

  @override
  String get videoEditorUnlockClipsSemanticLabel =>
      'I-unlock ang clips mula sa sound na ito';

  @override
  String get videoEditorClipsFitToSound =>
      'Swak na ang clips sa sound. Kapag nag-trim ka ng isa, mag-a-adjust ang iba.';

  @override
  String get videoEditorClipsUnlockedFromSound =>
      'Na-unlock na ang clips mula sa sound.';

  @override
  String get videoEditorClipsCannotFitSound =>
      'Sobrang daming clips para sa sound na ito.';

  @override
  String get videoEditorSoundLockedSemanticLabel =>
      'Naka-lock ang clips sa sound na ito';

  @override
  String get videoEditorDuckingSheetTitle => 'Bigyang-daan ang mga boses';

  @override
  String get videoEditorDuckingSwitchLabel => 'Hinaan habang may nagsasalita';

  @override
  String get videoEditorDuckingDescription =>
      'Humihina tuwing nagsasalita ang voice over, tapos babalik.';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'Mag-record ng voice over at hihina ang sound na ito tuwing nagsasalita ka.';

  @override
  String get videoEditorDuckingStrengthLabel => 'Gaano kahina';

  @override
  String get videoEditorVoiceEffectLabel => 'Boses';

  @override
  String get videoEditorVoiceEffectSemanticLabel =>
      'Lagyan ng voice effect ang napiling sound';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'Voice effects';

  @override
  String get videoEditorVoiceEffectOriginal => 'Original';

  @override
  String get videoEditorVoiceEffectHighPitch => 'Chipmunk';

  @override
  String get videoEditorVoiceEffectLowPitch => 'Malalim';

  @override
  String get videoEditorVoiceEffectRobot => 'Robot';

  @override
  String get videoEditorVoiceEffectEcho => 'Echo';

  @override
  String get videoEditorVoiceEffectReverb => 'Reverb';

  @override
  String get videoEditorVoiceEffectTelephone => 'Telepono';

  @override
  String get videoEditorVoiceEffectMegaphone => 'Megaphone';

  @override
  String get videoEditorVoiceEffectUnderwater => 'Ilalim ng tubig';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'Slowed + reverb';

  @override
  String get videoEditorVoiceEffectPitch => 'Pitch';

  @override
  String get videoEditorVoiceEffectOriginalDescription =>
      'Gaya ng pagkaka-record';

  @override
  String get videoEditorVoiceEffectHighPitchDescription => 'Mataas at matinis';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => 'Mababa at buo';

  @override
  String get videoEditorVoiceEffectRobotDescription => 'Patag at parang metal';

  @override
  String get videoEditorVoiceEffectEchoDescription =>
      'Paulit-ulit na bumabalik';

  @override
  String get videoEditorVoiceEffectReverbDescription =>
      'Umaalingawngaw na parang nasa malaking hall';

  @override
  String get videoEditorVoiceEffectTelephoneDescription =>
      'Manipis, parang sa lumang telepono';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription =>
      'Malakas at garalgal';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription => 'Kulob at umaalon';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription =>
      'Mabagal, mababa at parang panaginip';

  @override
  String get videoEditorVoiceEffectLessNoise => 'Bawas ingay';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'Inaalis ang hiss, ingay ng bentilador at ingay ng kuwarto';

  @override
  String get videoEditorVoiceEffectApplying => 'Ina-apply ang voice effect';

  @override
  String get videoEditorVoiceEffectFailed =>
      'Hindi mabago ang boses. Subukan ulit.';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel =>
      'Baguhin ang bass, mids at treble ng napiling clip';

  @override
  String get videoEditorEqualizerSoundSemanticLabel =>
      'Baguhin ang bass, mids at treble ng napiling sound';

  @override
  String get videoEditorEqualizerSheetTitle => 'Equalizer';

  @override
  String get videoEditorEqualizerVoice => 'Malinaw na boses';

  @override
  String get videoEditorEqualizerBassy => 'Mas bass';

  @override
  String get videoEditorEqualizerBright => 'Mas matinis';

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
  String get videoEditorEqualizerCurveHint =>
      'I-drag ang isang punto pataas o pababa';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return 'Ibaba ang $frequency';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return 'Itaas ang $frequency';
  }

  @override
  String get videoEditorTransitionSheetTitle => 'Transisyon';

  @override
  String get videoEditorTransitionNone => 'Wala';

  @override
  String get videoEditorTransitionDissolve => 'Dissolve';

  @override
  String get videoEditorTransitionFadeToBlack => 'Pagkupas sa itim';

  @override
  String get videoEditorTransitionFadeToWhite => 'Pagkupas sa puti';

  @override
  String get videoEditorTransitionSlide => 'Pag-slide';

  @override
  String get videoEditorTransitionPush => 'Pagtulak';

  @override
  String get videoEditorTransitionWipe => 'Pagpunas';

  @override
  String get videoEditorTransitionZoomIn => 'Zoom in';

  @override
  String get videoEditorTransitionZoomOut => 'Zoom out';

  @override
  String get videoEditorTransitionSpin => 'Pag-ikot';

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
  String get videoEditorTransitionStretch => 'Pag-unat';

  @override
  String get videoEditorTransitionLightLeak => 'Light Leak';

  @override
  String get videoEditorTransitionClockWipe => 'Pagpunas na parang orasan';

  @override
  String get videoEditorTransitionDiagonalWipe => 'Pahilis na pagpunas';

  @override
  String get videoEditorTransitionFlip => 'Pagbaligtad';

  @override
  String get videoEditorTransitionCube => 'Cube';

  @override
  String get videoEditorTransitionInk => 'Tinta';

  @override
  String get videoEditorTransitionGlass => 'Basag na Salamin';

  @override
  String get videoEditorTransitionWave => 'Alon ng Tubig';

  @override
  String get videoEditorTransitionSmoke => 'Usok';

  @override
  String get videoEditorTransitionButtonSemanticLabel =>
      'I-edit ang transisyon';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'Transisyon ng loop';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel =>
      'I-edit ang transisyon ng loop';

  @override
  String get videoEditorTransitionDuration => 'Tagal';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      'Pinaikli para hindi mag-overlap sa katabing transition.';

  @override
  String get videoEditorTransitionCurve => 'Kurba';

  @override
  String get videoEditorTransitionDirection => 'Direksyon';

  @override
  String get videoEditorTransitionDirectionLeft => 'Kaliwa';

  @override
  String get videoEditorTransitionDirectionRight => 'Kanan';

  @override
  String get videoEditorTransitionDirectionUp => 'Pataas';

  @override
  String get videoEditorTransitionDirectionDown => 'Pababa';

  @override
  String get videoEditorTransitionDirectionUpLeft => 'Pataas pakaliwa';

  @override
  String get videoEditorTransitionDirectionUpRight => 'Pataas pakanan';

  @override
  String get videoEditorTransitionDirectionDownLeft => 'Pababa pakaliwa';

  @override
  String get videoEditorTransitionDirectionDownRight => 'Pababa pakanan';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return 'Kurba ng animation $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'Animation';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel =>
      'I-edit ang animation ng layer';

  @override
  String get videoEditorKeyframeAdd => 'Magdagdag ng keyframe';

  @override
  String get videoEditorKeyframeRemove => 'Alisin ang keyframe';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return 'Pumunta sa keyframe sa $time';
  }

  @override
  String get videoEditorKeyframesLabel => 'Keyframes';

  @override
  String get videoEditorKeyframesButtonSemanticLabel =>
      'I-edit ang mga keyframe ng layer';

  @override
  String get videoEditorKeyframesHint =>
      'Magdagdag ng keyframe, ilipat ang playhead, tapos ilipat, i-resize o i-rotate ang layer. Dadausdos ito mula keyframe hanggang keyframe.';

  @override
  String get videoEditorClipKeyframesHint =>
      'Magdagdag ng keyframe, ilipat ang playhead, tapos i-drag, i-zoom o i-rotate ang video. Dadausdos ito mula keyframe hanggang keyframe.';

  @override
  String get videoEditorClipKeyframesSemanticLabel =>
      'I-pan, i-zoom at i-rotate ang clip';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel =>
      'Playhead sa loob ng clip';

  @override
  String get videoEditorTrackLabel => 'Track';

  @override
  String get videoEditorTrackButtonSemanticLabel =>
      'Pasundan sa layer ang isang bagay na gumagalaw';

  @override
  String get videoEditorTrackRegionHint => 'I-frame ang dapat nitong sundan';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel => 'I-resize ang frame';

  @override
  String get videoEditorTrackStartSemanticLabel => 'Simulan ang tracking';

  @override
  String get videoEditorTrackProgressLabel => 'Sinusundan ito sa buong clip…';

  @override
  String get videoEditorTrackUnavailable =>
      'Hindi gumagana ang tracking sa clip na ito.';

  @override
  String get videoEditorTrackNotFollowed =>
      'Hindi ito masundan. Mag-frame ng bagay na mas detalyado.';

  @override
  String get videoEditorTrackFailed =>
      'Hindi gumana ang tracking. Subukan ulit.';

  @override
  String get videoEditorTrackLostPartway =>
      'Nawala ito sa kalagitnaan. Hindi na gagalaw ang layer mula roon.';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      'Pasundan sa effect ang isang bagay na gumagalaw';

  @override
  String get videoEditorTrackEffectLostPartway =>
      'Nawala ito sa kalagitnaan. Hindi na gagalaw ang effect mula roon.';

  @override
  String get videoEditorEffectFollowsFramed => 'Sinusundan ang ni-frame mo';

  @override
  String get videoEditorEffectStopFollowing => 'Ihinto ang pagsunod';

  @override
  String get videoEditorLoopLabel => 'Ihanay ang loop';

  @override
  String get videoEditorLoopSemanticLabel => 'Ihanay ang loop';

  @override
  String get videoEditorLoopAlreadySmooth => 'Makinis na ang loop nito.';

  @override
  String get videoEditorLoopFailed => 'Hindi ma-check ang loop. Subukan ulit.';

  @override
  String get videoEditorLoopUnavailableTitle =>
      'Hindi maihanay ang loop na ito';

  @override
  String get videoEditorLoopUnavailableBody =>
      'Itinutugma ng Ihanay ang loop ang dulo ng video mo sa simula nito, para umulit ito nang walang halatang talon.';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'Dito, masyadong iba ang huling larawan sa una. Pinakamaganda ito kapag nagtatapos ang video gaya ng pagsisimula nito.';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'Kailangan nito ng simpleng video clips, walang transisyon, speed curve, mask, keyframe, litrato o stop motion.';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return 'Gumagana lang ito sa mga video na hanggang $seconds segundo.';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      'Pinoproseso pa ang huling edit mo. Subukan ulit maya-maya.';

  @override
  String get videoEditorKeyframeEffect => 'Effect';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return 'Galaw mula keyframe $from hanggang $to';
  }

  @override
  String get videoEditorLayerAnimationEnter => 'Pasok';

  @override
  String get videoEditorLayerAnimationLeave => 'Labas';

  @override
  String get videoEditorLayerAnimationFade => 'Fade';

  @override
  String get videoEditorLayerAnimationScale => 'Scale';

  @override
  String get videoEditorLayerAnimationScaleFrom => 'Scale mula sa';

  @override
  String get videoEditorLayerAnimationZoom => 'Zoom';

  @override
  String get videoEditorLayerAnimationLoop => 'Loop';

  @override
  String get videoEditorLayerAnimationWiggle => 'Pag-uga';

  @override
  String get videoEditorLayerAnimationBounce => 'Talbog';

  @override
  String get videoEditorLayerAnimationTypewriter => 'Makinilya';

  @override
  String get videoEditorLayerAnimationWordByWord => 'Bawat salita';

  @override
  String get videoEditorLayerAnimationDrawOn => 'Bawat guhit';

  @override
  String get videoEditorLayerAnimationPulse => 'Pulso';

  @override
  String get videoEditorLayerAnimationPulseTo => 'Paliitin hanggang';

  @override
  String get videoEditorLayerAnimationWiggleAngle => 'Hilig';

  @override
  String get videoEditorLayerAnimationBounceHeight => 'Taas';

  @override
  String get videoEditorLayerAnimationFlipSideways => 'Patagilid';

  @override
  String get videoEditorLayerAnimationFlipOver => 'Mula itaas pababa';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'Custom';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'I-tap ang video kung saan ito dapat mag-slide papasok';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'I-tap ang video kung saan ito dapat mag-slide palabas';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel =>
      'Tapusin ang pag-edit ng timeline';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel => 'I-play ang preview';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel => 'I-pause ang preview';

  @override
  String get videoEditorAudioUntitledSound => 'Walang pamagat na sound';

  @override
  String get videoEditorAudioUseSound => 'Gamitin';

  @override
  String get videoEditorAudioOpenSoundDetails =>
      'Buksan ang mga detalye ng sound';

  @override
  String get videoEditorAudioFileMissing => 'Wala na sa device ang audio file';

  @override
  String get videoEditorAudioUntitled => 'Walang Pamagat';

  @override
  String get videoEditorAudioAddAudio => 'Magdagdag ng audio';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle =>
      'Walang available na sound';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'Lalabas dito ang mga sound kapag may share ang mga creator ng audio';

  @override
  String get videoEditorAudioFailedToLoadTitle => 'Hindi na-load ang mga sound';

  @override
  String get videoEditorAudioSegmentInstruction =>
      'Piliin ang audio segment para sa video mo';

  @override
  String get videoEditorAudioSnapToBeat => 'I-snap sa beat';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count na beat',
      one: '$count beat',
    );
    return '$seconds s · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'Haba ng loop';

  @override
  String get videoEditorAudioCategoryCommunity => 'Community';

  @override
  String get videoEditorAudioCategoryMySounds => 'Mga Sound Ko';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => 'Sound effects';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => 'Tool na pambura';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => 'Tool na marker';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => 'Tool na lapis';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'Tool na neon';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'Tool na bahaghari';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel =>
      'Tool na kaligrapiya';

  @override
  String get videoEditorTimelineLabel => 'Timeline';

  @override
  String get videoEditorVideoLabel => 'Video';

  @override
  String get videoEditorFeedPreviewContent =>
      'Iwasan ang paglalagay ng content sa likod ng mga area na ito.';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine Originals';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return 'Hindi namin ma-download ang animation para sa $names.';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'Hindi namin ma-download ang isang effect sa video na ito. Nagpe-play ang preview nang wala ito.';

  @override
  String get videoEditorLookBlocked =>
      'Hindi na available ang isang effect sa video na ito, kaya hindi na ito ipapakita.';

  @override
  String get videoEditorEffectUnsupported =>
      'Hindi gumagana sa device na ito ang isang effect sa video na ito, kaya hindi ito ipapakita.';

  @override
  String get videoEditorStickersStill => 'Hindi gumagalaw';

  @override
  String get videoEditorStickersAnimated => 'Animated';

  @override
  String get videoEditorStickersModeSemanticLabel =>
      'Mga sticker na hindi gumagalaw o animated';

  @override
  String get videoEditorStickerSearchHint => 'Maghanap ng mga sticker...';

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
  String get videoEditorSocialStickerMentionSample => 'pangalanmo';

  @override
  String get videoEditorSocialStickerHashtagSample => 'hashtag';

  @override
  String get videoEditorSocialStickerChoosePerson => 'Pumili ng tao';

  @override
  String get videoEditorSocialStickerMentionNote =>
      'Mamemention sila sa post mo at makakatanggap ng notification.';

  @override
  String get videoEditorSocialStickerCrew => 'Crew';

  @override
  String videoEditorSocialStickerCrewNames(String first, String second) {
    return '$first at $second';
  }

  @override
  String videoEditorSocialStickerCrewOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count pa',
      one: '+$count pa',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'Ana';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'Migo';

  @override
  String get videoEditorSocialStickerCrewAdd => 'Magdagdag ng tao';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return 'Alisin si $name';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return 'I-drag para baguhin ang pagkakasunod-sunod ng $name';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum =>
      'Magdagdag ng hindi bababa sa dalawang tao.';

  @override
  String get videoEditorSocialStickerCrewFull =>
      'Hanggang dito lang ang kaya ng isang sticker.';

  @override
  String get videoEditorSocialStickerCrewNote =>
      'Mamemention silang lahat sa post mo at makakatanggap ng notification.';

  @override
  String get videoEditorSocialStickerHashtagHint => 'Mag-type ng hashtag';

  @override
  String get videoEditorSocialStickerHashtagNote =>
      'Idadagdag din sa mga hashtag ng post mo.';

  @override
  String get videoEditorSocialStickerLyricHint =>
      'Isang linya ng lyrics (opsyonal)';

  @override
  String get videoEditorSocialStickerLink => 'Link';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'Web address';

  @override
  String get videoEditorSocialStickerLinkTitleHint => 'Pamagat (opsyonal)';

  @override
  String get videoEditorSocialStickerLinkNote =>
      'Idadagdag ang address sa post mo.';

  @override
  String get videoEditorSocialStickerLinkInvalid => 'Hindi pa ito web address.';

  @override
  String get videoEditorSocialStickerPlaylist => 'Playlist';

  @override
  String get videoEditorSocialStickerPlaylistSample => 'Lahat ng recipe ko';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'Pamagat';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      'Pumili ng isa sa mga public list mo. I-tap ng viewers ang sticker para buksan ito.';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      'Wala ka pang public list. Lalabas dito ang mga list na ginawa mong public sa profile mo.';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      'Hindi nakikita ng viewers ang mga private list. Gawing public ang isa sa profile mo para mapili ito rito.';

  @override
  String get videoEditorSocialStickerChallenge => 'Challenge';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      'I-tap ito ng viewers para buksan ang challenge at sumali.';

  @override
  String get videoEditorInteractiveStickersTitle => 'Interactive';

  @override
  String get videoEditorSocialStickerCountdown => 'Countdown';

  @override
  String get videoEditorSocialStickerCountdownSample => 'Tag-init';

  @override
  String get videoEditorSocialStickerCountdownTitleHint =>
      'Para saan ang countdown mo?';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      'Makikita ng viewers ang natitirang oras at puwede silang mag-set ng reminder.';

  @override
  String get videoEditorSocialStickerCountdownOver =>
      'Lumipas na ang oras na \'yan. Pumili ng bago.';

  @override
  String get videoEditorSocialStickerRsvp => 'Sasama ako';

  @override
  String get videoEditorSocialStickerRsvpSample => 'Skate session';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => 'Anong meron?';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      'Puwedeng sabihin ng viewers na sasama sila at makakuha ng reminder pag nagsimula na.';

  @override
  String get videoEditorSocialStickerReply => 'Reply';

  @override
  String get videoEditorSocialStickerReplyNote =>
      'I-tap ito ng viewers para makita kung ano ang sinasagot mo.';

  @override
  String get videoEditorSocialStickerPoll => 'Poll';

  @override
  String get videoEditorSocialStickerQuiz => 'Quiz';

  @override
  String get videoEditorSocialStickerSlider => 'Slider';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => 'Alin dito?';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'Oo';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'Hindi';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion =>
      'Nag-launch ang Vine noong…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion =>
      'Gaano ka kagutom?';

  @override
  String get videoEditorSocialStickerPollQuestionHint => 'Magtanong';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return 'Sagot $number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return 'Alisin ang sagot $number';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return 'Gawing tamang sagot ang sagot $number';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => 'Magdagdag ng sagot';

  @override
  String get videoEditorSocialStickerPollNote =>
      'Makikita ng viewers ang results pagkatapos nilang bumoto. Public ang mga boto.';

  @override
  String get videoEditorSocialStickerQuizNote =>
      'I-tick ang tamang sagot. Makikita ito ng viewers pagkatapos nilang pumili.';

  @override
  String get videoEditorSocialStickerSliderNote =>
      'Idi-drag ng viewers ang emoji para sumagot at makikita nila kung saan ito napupunta sa average.';

  @override
  String get videoEditorSocialStickerQuestion => 'Tanong';

  @override
  String get videoEditorSocialStickerAddYours => 'Ikaw naman';

  @override
  String get videoEditorSocialStickerReplies => 'Mga reply';

  @override
  String get videoEditorSocialStickerQuestionSample =>
      'Tanungin mo ako ng kahit ano';

  @override
  String get videoEditorSocialStickerAddYoursSample =>
      'Ipakita ang desk setup mo';

  @override
  String get videoEditorSocialStickerRepliesSample =>
      'Mag-reply gamit ang video';

  @override
  String get videoEditorSocialStickerQuestionHint => 'Tanong mo';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint =>
      'Ano ang dapat ipakita ng mga tao?';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'Hashtag';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'Pamagat';

  @override
  String get videoEditorSocialStickerQuestionNote =>
      'Darating sa iyo ang mga sagot bilang private message.';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      'Sasagot ang viewers gamit ang sarili nilang video. Bawat sagot ay may ganitong hashtag at naka-link pabalik sa video mo.';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'Ipinapakita kung sino ang nag-reply sa video na ito gamit ang video. I-tap ito ng viewers para mapanood ang mga reply.';

  @override
  String get videoEditorSocialStickerAudienceTitle =>
      'Sino ang puwedeng sumagot';

  @override
  String get videoEditorSocialStickerAudienceEveryone => 'Lahat';

  @override
  String get videoEditorSocialStickerAudienceFollowing => 'Friends';

  @override
  String get videoEditorSocialStickerAudienceCreator => 'Ako lang';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'Ang mga fina-follow mo lang ang puwedeng sumali. Makikita ng iba ang sticker kapag may sumali na.';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'Mga video reply lang ng mga fina-follow mo ang ipinapakita ng sticker. Makikita ito ng iba kapag may nag-reply na sa kanila.';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      'Ikaw lang ang puwedeng sumali. Walang ibang makakakita ng sticker hangga\'t hindi ka sumasali.';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'Ang sarili mong mga video reply lang ang ipinapakita ng sticker. Walang ibang makakakita nito hangga\'t hindi ka nagre-reply.';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      'Nananatili ang sticker sa box na ito para ma-tap ito ng viewers';

  @override
  String get videoEditorSocialStickerSoundNote => 'Nota';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'Plaka';

  @override
  String get videoEditorSocialStickerSoundCassette => 'Cassette';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'Equalizer';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'Player';

  @override
  String get videoEditorInfoStickerTime => 'Oras';

  @override
  String get videoEditorInfoStickerDate => 'Petsa';

  @override
  String get videoEditorInfoStickerLocation => 'Lokasyon';

  @override
  String get videoEditorInfoStickerWeather => 'Panahon';

  @override
  String get videoEditorInfoStickerAltitude => 'Altitude';

  @override
  String get videoEditorInfoStickerBattery => 'Baterya';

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
  String get videoEditorInfoStickerChangePlace => 'Palitan ang lugar';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'Hindi available ang place search sa device na ito.';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return 'Na-record · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return 'Ngayon · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return 'Ngayong araw · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => 'Bilang ng araw';

  @override
  String get videoEditorInfoStickerSun => 'Sunrise at sunset';

  @override
  String get videoEditorInfoStickerMoon => 'Buwan';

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
    return 'Day $day ng $total';
  }

  @override
  String get videoEditorInfoStickerDayLabel => 'Araw';

  @override
  String get videoEditorInfoStickerDayTotalLabel => 'Kabuuang araw (opsyonal)';

  @override
  String get videoEditorInfoStickerSymbolPin => 'Pin';

  @override
  String get videoEditorInfoStickerSymbolFlag => 'Bandila';

  @override
  String get videoEditorInfoStickerSymbolGlobe => 'Globo';

  @override
  String get videoEditorInfoStickerSymbolMap => 'Mapa';

  @override
  String get videoEditorInfoStickerMoonNew => 'Bagong buwan';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => 'Waxing crescent';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => 'First quarter';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => 'Waxing gibbous';

  @override
  String get videoEditorInfoStickerMoonFull => 'Kabilugan ng buwan';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => 'Waning gibbous';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => 'Last quarter';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => 'Waning crescent';

  @override
  String get videoEditorInfoStickerPlaceSearchHint =>
      'Maghanap ng lungsod o lugar';

  @override
  String get videoEditorInfoStickerPlaceNoResults => 'Walang nahanap na lugar';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      'Hindi makapaghanap ng mga lugar. Subukan ulit.';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      'Pangalan lang ng lugar ang mapupunta sa video mo, hindi kailanman ang eksaktong lokasyon mo.';

  @override
  String get videoEditorInfoStickerLoading => 'Naglo-load…';

  @override
  String get videoEditorInfoStickerLoadFailed => 'Hindi ma-load. Subukan ulit.';

  @override
  String get videoEditorInfoStickerMetAttribution => 'Data mula sa MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      'Walang weather para sa mas lumang video, kaya ito ang weather ngayon.';

  @override
  String get videoEditorInfoStickerWeatherSunny => 'Maaraw';

  @override
  String get videoEditorInfoStickerWeatherClearNight => 'Maaliwalas na gabi';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy => 'Bahagyang maulap';

  @override
  String get videoEditorInfoStickerWeatherCloudy => 'Maulap';

  @override
  String get videoEditorInfoStickerWeatherFog => 'Hamog';

  @override
  String get videoEditorInfoStickerWeatherRain => 'Ulan';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'Pabugso-bugsong ulan';

  @override
  String get videoEditorInfoStickerWeatherSnow => 'Niyebe';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => 'Kulog at kidlat';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote =>
      'Ang mga oras ay nasa time zone ng phone mo.';

  @override
  String get videoEditorInfoStickerTemperatureLabel => 'Temperatura';

  @override
  String get videoEditorInfoStickerUnitLabel => 'Unit';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'Antas ng baterya';

  @override
  String get videoEditorInfoStickerAdd => 'Magdagdag ng sticker';

  @override
  String get videoEditorSelectFontSemanticLabel => 'Pumili ng font';

  @override
  String get videoEditorFontUnknown => 'Hindi alam';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      'Dapat nasa loob ng napiling clip ang playhead para mag-split.';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => 'I-trim ang simula';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => 'I-trim ang dulo';

  @override
  String get videoEditorTimelineTrimClipHint =>
      'I-drag ang mga handle para i-adjust ang haba ng clip';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return 'Dina-drag ang clip $index';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return 'Clip $index sa $total, $duration segundo';
  }

  @override
  String get videoEditorTimelineClipReorderHint =>
      'Pindutin nang matagal para mag-reorder';

  @override
  String get videoEditorTimelineClipMoveLeft => 'Ilipat sa kaliwa';

  @override
  String get videoEditorTimelineClipMoveRight => 'Ilipat sa kanan';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'Clip $index ng $total, napili';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'Clip $index ng $total, hindi napili';
  }

  @override
  String get videoEditorMultiSelectLabel => 'Pumili';

  @override
  String get videoEditorMultiSelectSemanticLabel => 'Pumili ng maraming clip';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => 'Tapusin ang pagpili';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip ang napili',
      one: '$count clip ang napili',
      zero: 'Walang napiling clip',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel =>
      'Tapos nang pumili ng mga drawing';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel =>
      'Burahin ang mga napiling drawing';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count drawing ang napili',
      one: '$count drawing ang napili',
      zero: 'Walang napiling drawing',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel =>
      'Tapos nang pumili ng mga sticker';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel =>
      'Burahin ang mga napiling sticker';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sticker ang napili',
      one: '$count sticker ang napili',
      zero: 'Walang napiling sticker',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      'Pagsamahin ang mga napiling sticker sa isang layer';

  @override
  String get videoEditorCopyStyleLabel => 'Kopyahin ang style';

  @override
  String get videoEditorPasteStyleLabel => 'I-paste ang style';

  @override
  String get videoEditorCopyClipStyleSemanticLabel =>
      'Kopyahin ang style ng clip na ito';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel =>
      'Kopyahin ang style ng layer na ito';

  @override
  String get videoEditorPasteClipStyleSemanticLabel =>
      'I-paste ang kinopyang style sa clip na ito';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel =>
      'I-paste ang kinopyang style sa layer na ito';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'I-paste ang kinopyang style sa mga napiling clip';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'I-paste ang kinopyang style sa mga napiling layer';

  @override
  String get videoEditorStyleCopied => 'Nakopya ang style';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Hindi na-paste ang color mask sa $count na clip. Nailagay na ang iba pang bahagi ng style.',
      one:
          'Hindi na-paste ang color mask sa $count clip. Nailagay na ang iba pang bahagi ng style.',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count layer ang napili',
      one: '$count layer ang napili',
      zero: 'Walang napiling layer',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel =>
      'Burahin ang mga napiling layer';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel =>
      'Tapos nang pumili ng mga layer';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel =>
      'Pumili ng maraming layer';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sticker',
      one: '$count sticker',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => 'Pagsamahin';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel =>
      'Pagsamahin ang mga napiling clip';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel =>
      'Tanggalin ang mga napiling clip';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel =>
      'Tanggalin ang mga napiling frame';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel =>
      'Baligtarin ang mga napiling frame';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel =>
      'I-duplicate ang mga napiling frame';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return 'Kailangang hindi bababa sa $seconds segundo ang video mo — kumuha pa ng ilang frame.';
  }

  @override
  String get videoEditorMergeProgressLabel =>
      'Sandali lang, pinagsasama namin ang iyong mga clip';

  @override
  String get videoEditorMergeFailed =>
      'Hindi mapagsama ang mga clip. Pakisubukang muli.';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      'Sandali lang, ginagawa naming clip ang mga still mo';

  @override
  String get videoEditorLibraryImportFailed =>
      'Hindi nagawang clip ang mga still na iyon. Hindi nagbago ang timeline mo.';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      'Sandali lang, ginagawa naming mga still ang clip mo';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'Hindi nagawang mga still ang clip na iyon. Hindi nagbago ang timeline mo.';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      'Hindi mahanap ang mga still na iyon. Hindi nagbago ang timeline mo.';

  @override
  String get videoEditorTimelineLongPressToDragHint =>
      'Pindutin nang matagal para i-drag';

  @override
  String get videoEditorVideoTimelineSemanticLabel => 'Timeline ng video';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '${minutes}m ${seconds}s';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName, napili';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel =>
      'Isara ang color picker';

  @override
  String get videoEditorPickColorTitle => 'Pumili ng kulay';

  @override
  String get videoEditorConfirmColorSemanticLabel => 'Kumpirmahin ang kulay';

  @override
  String get videoEditorEyedropperSemanticLabel =>
      'Pumili ng kulay mula sa video';

  @override
  String get videoEditorEyedropperHint =>
      'I-tap at i-drag para pumili ng kulay';

  @override
  String get videoEditorEyedropperCancelSemanticLabel =>
      'Itigil ang pagpili ng kulay';

  @override
  String get videoEditorHueSemanticLabel => 'Hue';

  @override
  String get videoEditorLevelSemanticLabel => 'Antas';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'Laki ng brush';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel =>
      'Mga setting ng animation';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'Animation';

  @override
  String get videoEditorDrawFrameModeLabel => 'Mag-drawing nang frame by frame';

  @override
  String get videoEditorDrawFrameModeDescription =>
      'Saglit na makikita ang bawat drawing, tapos papalitan ng kasunod, parang flipbook.';

  @override
  String get videoEditorDrawFrameLengthLabel => 'Haba ng frame';

  @override
  String get videoEditorDrawFrameLengthToEnd => 'Hanggang dulo';

  @override
  String get videoEditorDrawOnionSkinLabel => 'Ipakita ang mga naunang frame';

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
    return 'Frame $current sa $total';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => 'Naunang frame';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => 'Susunod na frame';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel =>
      'Isara ang mga detalye ng post';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel =>
      'I-dismiss ang help dialog';

  @override
  String get videoMetadataGotItButton => 'Sige na!';

  @override
  String get videoMetadataLimitReachedWarning =>
      'Naabot na ang 64KB limit. Mag-alis ng content para magpatuloy.';

  @override
  String get videoMetadataExpirationLabel => 'Pag-expire';

  @override
  String get videoMetadataSelectExpirationSemanticLabel =>
      'Piliin ang oras ng pag-expire';

  @override
  String get videoMetadataScheduleLabel => 'Oras ng post';

  @override
  String get videoMetadataSelectScheduleSemanticLabel =>
      'Piliin ang oras ng post';

  @override
  String get videoMetadataScheduleNow => 'Ngayon';

  @override
  String videoMetadataScheduleTonight(String time) {
    return 'Mamayang gabi ng $time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return 'Bukas ng $time';
  }

  @override
  String get videoMetadataSchedulePickDateTime => 'Pumili ng petsa at oras';

  @override
  String get videoMetadataSchedulePickerTitle => 'Kailan ito lalabas?';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Mag-iwan ng kahit $minutes minuto.',
      one: 'Mag-iwan ng kahit $minutes minuto.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Mahigit $days araw pa ‘yan. Pumili ng mas malapit.',
      one: 'Mahigit $days araw pa ‘yan. Pumili ng mas malapit.',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => 'I-schedule';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'Ise-schedule ang video na ito sa $time';
  }

  @override
  String get videoAudienceLabel => 'Audience';

  @override
  String get videoAudienceEveryone => 'Lahat';

  @override
  String get videoAudienceOnlyMe => 'Ako lang';

  @override
  String get videoAudienceLocalHelp =>
      'Sa Mga Draft lang sa device na ito mase-save. Piliin ang Lahat para mag-post.';

  @override
  String get videoAudiencePrivateHelp =>
      'Ina-upload ang video, pero ikaw lang ang makakakita nito sa Divine. Puwede mo itong gawing public mamaya.';

  @override
  String get privateVideoUploaded =>
      'Na-upload na ang video mo, at ikaw lang ang makakakita nito. May kandado ito sa profile mo.';

  @override
  String get privateVideoHideTitle => 'Gawing private ang video na ito?';

  @override
  String get privateVideoHideMessage =>
      'Mawawala ito sa mga feed, search, at public profile mo sa Divine. Mananatili ang mga like, komento, at loop, at babalik kapag ginawa mo ulit itong public. Puwedeng manatiling online ang mga kopya sa labas ng Divine o na-save ng iba.';

  @override
  String get privateVideoHideConfirm => 'Gawing private';

  @override
  String get privateVideoHidden =>
      'Ikaw na lang ang makakakita ng video na ito sa Divine. May kandado ito sa profile mo.';

  @override
  String get privateVideoHiddenLinkWorks =>
      'Nakatago na ang video sa Divine, pero nabubuksan pa rin ang file gamit ang direct link.';

  @override
  String get privateVideoFileOpenTitle => 'Bukas pa ang video file';

  @override
  String get privateVideoFileOpenMessage =>
      'Nakatago na ang post, pero nape-play pa rin ang file gamit ang direct link.';

  @override
  String get privateVideoNotFullyHiddenTitle =>
      'Baka hindi pa ganap na nakatago ang video na ito';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'Baka makita pa rin ito ng iba, o mabuksan ang file gamit ang direct link. Kung hindi gumana ang pagsubok ulit, maghintay ng ilang minuto.';

  @override
  String get privateVideoChangeFailed =>
      'Hindi mabago kung sino ang makakakita ng video na ito. Subukan ulit.';

  @override
  String get privateVideoLimitReached =>
      'Naabot mo na ang limit sa private videos. Gawin munang public ang isa.';

  @override
  String get privateVideoNotOnDivine =>
      'Wala sa Divine ang video na ito, kaya hindi ito maitatago. Kung kaka-post mo lang nito, subukan ulit pagkalipas ng ilang minuto.';

  @override
  String get privateVideoShowTitle => 'Gawing public ang video na ito?';

  @override
  String get privateVideoShowMessage =>
      'Makikita ulit ito ng lahat, kasama ang mga like, komento, at loop. Puwedeng umabot ng 10 minuto bago ito lumabas kahit saan.';

  @override
  String get privateVideoPostMessage =>
      'Ipo-post na ito ngayon, at makikita ito ng lahat.';

  @override
  String get privateVideoShowConfirm => 'Gawing public';

  @override
  String get privateVideoPublicAgain =>
      'Public na ulit ang video mo. Puwedeng umabot ng 10 minuto bago ito lumabas kahit saan.';

  @override
  String get privateVideoNotice =>
      'Ikaw lang ang makakakita ng video na ito sa Divine.';

  @override
  String get privateVideoNotFound => 'Hindi ito isa sa mga private video mo.';

  @override
  String get profilePrivateLabel => 'Private';

  @override
  String get profilePrivateLoadFailed => 'Hindi ma-load ang private videos mo';

  @override
  String get videoMetadataTitleLabel => 'Pamagat';

  @override
  String get videoMetadataDescriptionLabel => 'Deskripsyon';

  @override
  String get videoMetadataTagsLabel => 'Mga Tag';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return 'Burahin ang Tag $tag';
  }

  @override
  String get videoMetadataContentWarningLabel => 'Babala sa Content';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel =>
      'Pumili ng mga content warning';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'Piliin lahat ng tumutugma sa content mo';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'Mananatiling naka-on: may kumikislap na effect ang video mo';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'Mananatiling naka-on: mabilis kumislap ang video mo';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      'Sinusuri kung kumikislap ang video mo…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'Mananatiling naka-on: hindi masuri kung kumikislap ang video mo';

  @override
  String get videoMetadataFlashingNoticeTitle =>
      'Nagdagdag kami ng babala sa kumikislap na ilaw';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'Sapat ang bilis ng pagkislap ng video mo para maapektuhan ang mga taong sensitibo sa kumikislap na ilaw.';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      'Hayaan ang iba na i-save at gamitin ulit ang audio ng video na ito.';

  @override
  String get videoMetadataVideoReuseTitle =>
      'Payagan ang iba na gamitin ang video na ito';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      'Puwede nila itong idagdag sa clips nila at i-post, at mababanggit ka.';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'Hindi pinapayagan ng lisensya ng sound na ito ang muling paggamit.';

  @override
  String get publishAudioReuseDegradedWarning =>
      'Nakalabas na ang video mo, pero hindi na-publish ang sound. I-edit ang video para maibahagi ito.';

  @override
  String get videoMetadataCollaboratorsLabel => 'Mga Collaborator';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel =>
      'Mag-imbita ng collaborator';

  @override
  String get videoMetadataMutualFollowersSearchText => 'Mga mutual follower';

  @override
  String get videoMetadataInspiredByLabel => 'Inspirado mula sa';

  @override
  String get videoMetadataSetInspiredBySemanticLabel =>
      'Itakda ang inspirado mula sa';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'Hindi pwedeng i-reference ang creator na ito.';

  @override
  String get videoMetadataPostDetailsTitle => 'Mga detalye ng post';

  @override
  String get videoMetadataSavedToLibrarySnackbar => 'Na-save sa library';

  @override
  String get videoMetadataFailedToSaveSnackbar => 'Hindi na-save';

  @override
  String get videoMetadataGoToLibraryButton => 'Pumunta sa Library';

  @override
  String get videoMetadataSaveForLaterSemanticLabel =>
      'Button na i-save para mamaya';

  @override
  String get videoMetadataSavingVideoHint => 'Sine-save ang video...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return 'I-save ang video sa drafts at $destination';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return 'I-save ang video sa mga draft. Wala pang na-render na video, kaya walang kopyang idadagdag sa $destination.';
  }

  @override
  String get videoMetadataSaveForLaterButton => 'I-save Para Mamaya';

  @override
  String get videoMetadataPostSemanticLabel => 'Button na mag-post';

  @override
  String get videoMetadataPublishVideoHint => 'I-publish ang video sa feed';

  @override
  String get videoMetadataPostingVideoHint => 'Inihahanda ang video mo';

  @override
  String get videoMetadataShareReplyToFeedTitle => 'Ibahagi rin sa feed ko';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'Kapag naka-off, sa thread lang ng komento mananatili ang video na ito.';

  @override
  String get videoMetadataFormNotReadyHint => 'Punan ang form para ma-enable';

  @override
  String get videoMetadataPostButton => 'I-post';

  @override
  String get videoMetadataOpenPreviewSemanticLabel =>
      'Buksan ang post preview screen';

  @override
  String get videoMetadataShareTitle => 'I-share';

  @override
  String get videoMetadataVideoDetailsSubtitle => 'Mga detalye ng video';

  @override
  String get videoMetadataClassicDoneButton => 'Tapos na';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => 'I-play ang preview';

  @override
  String get videoMetadataPausePreviewSemanticLabel => 'I-pause ang preview';

  @override
  String get videoMetadataClosePreviewSemanticLabel =>
      'Isara ang video preview';

  @override
  String get videoMetadataRemoveSemanticLabel => 'Alisin';

  @override
  String get fullscreenFeedRemovedMessage => 'Naalis ang video';

  @override
  String get fullscreenFeedEmptyMessage => 'Wala nang matutugtog dito';

  @override
  String get settingsBadgesTitle => 'Mga Badge';

  @override
  String get settingsBadgesSubtitle =>
      'Tanggapin ang mga award at tingnan ang status ng issued badge.';

  @override
  String get badgesTitle => 'Mga Badge';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'I-follow ang community';

  @override
  String get badgeSubscribedAction => 'Fina-follow ang community';

  @override
  String get badgeAcceptedHoldersTitle => 'Mga tao sa community na ito';

  @override
  String get badgeSubscriptionLoadError =>
      'Hindi ma-load ang iyong mga subscription sa badge. Subukan muli.';

  @override
  String get badgesLoadError => 'Hindi na-load ang mga badge';

  @override
  String get badgesUpdateError => 'Hindi na-update ang badge';

  @override
  String get badgesAwardedEmptyTitle => 'Wala pang badge award';

  @override
  String get badgesAwardedEmptySubtitle =>
      'Kapag may nag-award sa iyo ng Nostr badge, lalabas ito dito.';

  @override
  String get badgesStatusAccepted => 'Tinanggap';

  @override
  String get badgesStatusNotAccepted => 'Hindi tinanggap';

  @override
  String get badgesActionRemove => 'Alisin';

  @override
  String get badgesActionAccept => 'Tanggapin';

  @override
  String get badgesActionReject => 'Tanggihan';

  @override
  String get badgesIssuedEmptyTitle => 'Wala ka pang issued badge';

  @override
  String get badgesIssuedEmptySubtitle =>
      'Lalabas dito ang acceptance status ng mga badge na ini-issue mo.';

  @override
  String get badgesIssuedNoRecipients =>
      'Walang nakitang recipient para sa award na ito.';

  @override
  String get badgesRecipientAcceptedStatus => 'Tinanggap ng recipient';

  @override
  String get badgesRecipientWaitingStatus => 'Naghihintay ng recipient';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nakatago ($count)',
      one: 'Nakatago ($count)',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => 'Ibalik';

  @override
  String get badgesHiddenSnackbar => 'Nakatago ang badge';

  @override
  String get badgesHiddenSnackbarUndo => 'I-undo';

  @override
  String get badgesTabAwarded => 'Natanggap';

  @override
  String get badgesTabCreated => 'Ginawa';

  @override
  String get badgesTabIssued => 'Naibigay';

  @override
  String get badgesCreateAction => 'Bagong badge';

  @override
  String get badgesCreatedEmptyTitle => 'Wala ka pang gawang badge';

  @override
  String get badgesCreatedEmptySubtitle =>
      'Gumawa ng isa at ibigay sa taong karapat-dapat.';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Naibigay sa $count tao',
      one: 'Naibigay sa $count tao',
      zero: 'Hindi pa naibibigay',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'Bagong badge';

  @override
  String get badgeEditorEditTitle => 'I-edit ang badge';

  @override
  String get badgeEditorNameLabel => 'Pangalan';

  @override
  String get badgeEditorNameHint => 'Nangunguha ng Eksena';

  @override
  String get badgeEditorIdentifierLabel => 'Identifier';

  @override
  String get badgeEditorIdentifierHelp =>
      'Bahagi ito ng address ng badge, kaya hindi na ito nagbabago kapag umiiral na ang badge.';

  @override
  String get badgeEditorIdentifierTaken =>
      'May badge ka nang ganitong identifier. I-edit na lang iyon — kung mag-publish ka rito, mapapalitan iyon.';

  @override
  String get badgeEditorIdentifierRequired =>
      'Kailangan ng bawat badge ng identifier — mag-type ka kung hindi ito napunan ng pangalan.';

  @override
  String get badgeEditorDescriptionLabel => 'Paglalarawan';

  @override
  String get badgeEditorDescriptionHint =>
      'Para sa nangunguha ng eksena sa isang loop lang.';

  @override
  String get badgeEditorArtworkLabel => 'Artwork';

  @override
  String get badgeEditorArtworkAdd => 'Magdagdag ng artwork';

  @override
  String get badgeEditorArtworkReplace => 'Palitan';

  @override
  String get badgeEditorArtworkError => 'Hindi na-upload ang larawang iyon';

  @override
  String get badgeEditorArtworkRequired =>
      'Kailangan ng artwork ang bawat badge.';

  @override
  String get badgeEditorArtworkRemove => 'Alisin ang artwork';

  @override
  String get badgeEditorArtworkSheetTitle => 'Artwork ng badge';

  @override
  String get badgeDetailDeleteAction => 'Burahin ang badge';

  @override
  String get badgeDetailDeleteTitle => 'Burahin ang badge na ito?';

  @override
  String get badgeDetailDeleteBody =>
      'Hinihiling nito sa mga relay na tanggalin ang badge at lahat ng ibinigay mo. Puwedeng tumanggi ang mga relay, at mananatili ito sa profile ng nag-pin hangga\'t hindi nila inaalis.';

  @override
  String get badgeDetailDeleteConfirm => 'Burahin';

  @override
  String get badgeEditorSaveAction => 'I-publish ang badge';

  @override
  String get badgeEditorSaveError => 'Hindi na-publish ang badge';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Hindi sumagot ang $relays, kaya kung mag-publish ka ngayon, baka mapalitan ang isang badge na hindi namin nakikita. Walang na-publish. Subukan ulit, o alisin ang mga relay na hindi sumagot.',
      one:
          'Hindi sumagot ang $relays, kaya kung mag-publish ka ngayon, baka mapalitan ang isang badge na hindi namin nakikita. Walang na-publish. Subukan ulit, o alisin ang relay na hindi sumagot.',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'Hindi sumagot ang relay ng Divine, kaya kung mag-publish ka ngayon, baka mapalitan ang isang badge na hindi namin nakikita. Walang na-publish. Subukan ulit maya-maya.';

  @override
  String get badgeEditorRelaysUnreachable =>
      'Hindi maabot ang alinman sa mga relay mo, kaya walang na-publish. I-check ang koneksyon mo at subukan ulit.';

  @override
  String get badgeEditorDefinitionMissing =>
      'Wala na ang badge na ito sa mga relay mo, kaya walang maa-update. Baka nabura na ito sa ibang app.';

  @override
  String get relaysManageAction => 'Pamahalaan ang mga relay';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Hindi sumagot ang $relays, kaya walang binago. Subukan ulit, o alisin ang mga relay na hindi sumagot.',
      one:
          'Hindi sumagot ang $relays, kaya walang binago. Subukan ulit, o alisin ang relay na hindi sumagot.',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'Hindi sumagot ang relay ng Divine, kaya walang binago. Subukan ulit maya-maya.';

  @override
  String get relaysUnreachableNothingChanged =>
      'Hindi maabot ang alinman sa mga relay mo, kaya walang binago. I-check ang koneksyon mo at subukan ulit.';

  @override
  String get badgeEditorLoadError => 'Hindi na-load ang badge na ito';

  @override
  String get badgeDetailTitle => 'Badge';

  @override
  String get badgeDetailMadeBy => 'Ginawa ni';

  @override
  String get badgeDetailWatchSeriesAction =>
      'Panoorin ang serye ng mga highlight';

  @override
  String get badgeDetailRecipientsTitle => 'Naibigay kay';

  @override
  String get badgeDetailNoRecipients => 'Wala pang may hawak nito.';

  @override
  String get badgeDetailAwardAction => 'Ibigay ang badge na ito';

  @override
  String get badgeDetailEditAction => 'I-edit ang badge';

  @override
  String get badgeDetailShareAction => 'Ibahagi';

  @override
  String badgeDetailShareMessage(String link) {
    return 'Tingnan ang badge na ito sa Divine: $link';
  }

  @override
  String get badgeDetailRevokeAction => 'Bawiin ang badge';

  @override
  String get badgeDetailRevokeTitle => 'Bawiin ang badge na ito?';

  @override
  String get badgeDetailRevokeBody =>
      'Hinihiling nito sa mga relay na tanggalin ang ibinigay mo sa taong ito. Puwedeng tumanggi ang mga relay, at kung na-pin na nila ang badge, mananatili ito sa profile nila hangga\'t hindi nila inaalis. Alinman doon, hindi sila sasabihan.';

  @override
  String get badgeDetailRevokeSelfBody =>
      'Hinihiling nito sa mga relay na tanggalin ang ibinigay mo sa sarili mo, at inaalis ang badge sa profile mo. Kung tumanggi ang mga relay sa pagtanggal, walang mababago.';

  @override
  String get badgeDetailRevokeConfirm => 'Bawiin';

  @override
  String get badgeDetailRevokeSuccess => 'Nabawi ang badge';

  @override
  String get badgeDetailBlockClaimantsAction =>
      'I-block ang nag-claim ng badge';

  @override
  String get badgeDetailBlockClaimantsTitle => 'I-block ang claimants ng badge';

  @override
  String get badgeDetailBlockClaimantsLoadError =>
      'Hindi ma-load ang nag-claim ng badge na ito';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle =>
      'Walang nag-claim ng badge na ito ngayon';

  @override
  String get badgeDetailBlockClaimantsEmptyBody =>
      'Wala kaming nahanap na kasalukuyang claimants na iba-block.';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'I-block ang $count claimants?',
      one: 'I-block ang $count claimant?',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Iba-block nito ang $count account na kasalukuyang nag-claim ng badge na ito. Mawawala ang posts nila sa feeds mo, at hindi sila aabisuhan.',
      one: 'Iba-block nito ang account na kasalukuyang nag-claim ng badge na ito. Mawawala ang posts nila sa feeds mo, at hindi sila aabisuhan.',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'I-block ang $count account',
      one: 'I-block ang $count account',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => 'I-block ang mga susunod na claimant';

  @override
  String get badgeAutoBlockHelp =>
      'Tinitingnan ng device na ito ang mga bagong claimant pagbalik mo. Nagsi-sync ang mga block sa mga device. Mananatili ang mga kasalukuyang block kapag in-off ito sa Kaligtasan.';

  @override
  String get badgeAutoBlockEnabled =>
      'Naka-on ang awtomatikong pag-block para sa badge na ito.';

  @override
  String get badgeDetailBlockClaimantsSuccess => 'Na-block ang badge claimants';

  @override
  String get badgeDetailBlockClaimantsFailure =>
      'Hindi ma-block ang badge claimants';

  @override
  String get badgeDetailLoadError => 'Hindi na-load ang badge na ito';

  @override
  String get badgeDetailMissing =>
      'Hindi namin makita ang badge na ito sa kahit anong relay.';

  @override
  String get badgeDetailActionError => 'Hindi ito natuloy';

  @override
  String get badgeAwardTitle => 'Magbigay ng badge';

  @override
  String get badgeAwardPickAction => 'Pumili ng tao';

  @override
  String get badgeAwardManualLabel => 'O mag-paste ng mga key';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => 'Pumili ng kahit isang tao.';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ibigay sa $count tao',
      one: 'Ibigay sa $count tao',
      zero: 'Ibigay ang badge',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => 'Ibigay';

  @override
  String get badgeAwardToProfileAwarded => 'Naibigay na';

  @override
  String get badgeAwardToProfileSuccess => 'Naibigay ang badge';

  @override
  String get profileBadgeAwardedBy => 'Ibinigay ni';

  @override
  String get profileBadgeRecipients => 'Mga tumanggap';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '+$count pa';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return 'Badge na $name';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => 'Badge';

  @override
  String get profileBadgeFooterBody =>
      'Ang mga badge ay maliliit na parangal na kahit sino ay puwedeng gumawa sa Nostr. Bigyan ang isang kaibigan, isang creator, o kung sino man ang nagpasaya sa araw mo.';

  @override
  String get profileBadgeFooterLink => 'Gumawa ng sarili mong badge';

  @override
  String get minorAccountReviewWelcomePageTitle => 'Gabay para sa pamilya';

  @override
  String get minorAccountReviewWelcomeTitle => 'Hindi ka pa 16? Ayos lang.';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle =>
      'May isa pang hakbang na kailangan';

  @override
  String get minorAccountReviewModerationBody =>
      'Hiniling sa amin na tingnang mabuti ang account na ito dahil maaaring pag-aari ito ng wala pang 16 taong gulang. Pinapanatiling pribado ng daloy na ito ang mga susunod na hakbang at itinuturo ang tamang landas para sa edad mo.';

  @override
  String get minorAccountReviewRulesTitle =>
      'Hindi pare-pareho ang mga patakaran sa bawat lugar';

  @override
  String get minorAccountReviewRulesBody =>
      'Magkaiba ang pagtingin ng mga bansa at rehiyon sa paggamit ng social media ng mga teenager. Kaya hinihiling namin sa mga pamilya na dahan-dahan muna, tingnan ang mga katotohanan, at pumili nang sabay ng susunod na hakbang.';

  @override
  String get minorAccountReviewApproachTitle =>
      'Ganito ito tinitingnan ng Divine';

  @override
  String get minorAccountReviewApproachBody =>
      'Naniniwala kaming nagmumula ang malusog na ugali sa teknolohiya sa paghinto, pagninilay, at paglilipat ng atensyon sa mas magagandang bagay — hindi sa panunubaybay sa mga bata o sa pagiging bantay ng mga magulang. Sinusuportahan din ito ng pananaliksik.';

  @override
  String get minorAccountReviewLearnMoreTitle => 'Higit pa para sa mga pamilya';

  @override
  String get minorAccountReviewKidsPolicyCta =>
      'Basahin ang patakaran ng Divine para sa mga bata';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      'Bisitahin ang gabay ng Divine para sa pamilya para sa mga praktikal na tip, kagamitan sa pag-uusap, at materyales na tumutulong sa mga teenager na gumamit ng social media nang mas ligtas.';

  @override
  String get minorAccountReviewFamilyResourcesCta =>
      'Kunin ang mga gabay at tip para sa pamilya';

  @override
  String get minorAccountReviewFooter =>
      'Kung 16 ka na o mas matanda at napunta ka rito nang hindi sinasadya, kontakin ang Divine support para may totoong tao na tumingin dito.';

  @override
  String get minorAccountReviewTitle => 'Pagsusuri ng account';

  @override
  String get minorAccountReviewCheckingStatusTitle =>
      'Sinusuri ang status ng account...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'Maghintay habang kinukumpirma namin ang kasalukuyang status ng pagsusuri sa account na ito.';

  @override
  String get minorAccountReviewDefaultTitle =>
      'Kailangan ng pagsusuri ng account';

  @override
  String get minorAccountReviewDefaultBody =>
      'Kailangan naming suriin ang account na ito bago ito makagamit ng Divine nang normal.';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'Case ID: $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'Case ID';

  @override
  String get minorAccountReviewRestrictionsTitle =>
      'Ano ang naka-restrict ngayon';

  @override
  String get minorAccountReviewRestrictionPosting =>
      'Naka-pause ang pag-post at pag-publish';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'Naka-pause ang mga komento, like, repost, at pag-follow';

  @override
  String get minorAccountReviewRestrictionMessaging =>
      'Naka-pause ang pagsisimula o pagsagot sa mga karaniwang mensahe';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'Available pa rin ang support at ang moderation message mo';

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
      'Buksan ang moderation message';

  @override
  String get minorAccountReviewOpenReviewPage => 'Buksan ang review page';

  @override
  String get minorAccountReviewCheckAgain => 'Suriin ulit';

  @override
  String get minorAccountReviewLogOut => 'Mag-log out';

  @override
  String get minorAccountReviewNextStepTitle => 'Susunod na hakbang';

  @override
  String get minorAccountReviewNextStepBody =>
      'Buksan ang support center o ang moderation message mo kung kailangan mo ng tulong sa pagsusuring ito.';

  @override
  String get minorAccountReviewInProgressTitle => 'Isinasagawa ang pagsusuri';

  @override
  String get minorAccountReviewInProgressBody =>
      'Nasa amin na ang kailangan sa ngayon. Sinusuri ng team namin ang kasong ito bago ibalik ang normal na access sa account.';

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
  String get minorAccountReviewUnder13Title => 'Mga account na wala pang 13';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'Kung ang account na ito ay pag-aari ng wala pang 13 taong gulang, kailangang mag-email ang magulang o tagapag-alaga sa $supportEmail at isama ang case ID.';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle =>
      'Hindi ka pa namin mabibigyan ng account';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Hindi ginawa ang Divine para sa mga batang wala pang 13, at nakatali ang kamay namin sa mga patakaran sa social media sa buong mundo.\n\nMaraming bagay sa internet ang nagtutulak sa iyong magsinungaling para makuha ang gusto mo, at ayaw na ayaw namin iyon. Maling aral iyon sa buhay, at hindi namin iyon ituturo sa iyo dito.';

  @override
  String get minorAccountReviewUnder13FamilyTitle =>
      'Ano ang pwedeng gawin ng pamilya mo sa halip';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      'Pwedeng ang magulang o tagapag-alaga ang may hawak ng account at siyang mag-post, at pwedeng-pwede kang lumabas sa mga video kasama nila. Gusto naming ma-enjoy ng mga pamilya ang Divine sa paraang bagay sa kanila.';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => 'Kapag naging 13 ka na';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'Depende sa mga patakaran sa lugar mo, baka pwede kang bumalik at mag-apply ng sarili mong account. Kung 13 hanggang 15 ka noon, kakailanganin mo ng pahintulot ng magulang o tagapag-alaga.';

  @override
  String get minorAccountReviewUnder13HonestyTitle =>
      'Bakit hindi ka namin sasabihang mag-back na lang';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'Maraming bahagi ng internet ang naka-set up para gantimpalaan ang mga taong nagsasabi ng kahit ano para makapasok. Sa tingin namin, hindi iyon maganda. Oo, puwede kang bumalik at sabihing mas matanda ka kaysa sa totoong edad mo, pero hindi iyon tapat, at hindi ka namin tuturuang magsinungaling para makuha ang gusto mo.';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      'Sinusubukan naming tulungan ang mga kabataan na gamitin ang Divine sa mga paraang malusog at positibo para sa kanila at sa mga tao sa paligid nila. Kailangan din naming sumunod sa mga batas na magkakaiba sa iba\'t ibang lugar. Kaya, kung wala ka pang 13, ang sagot ay hindi ka pa maaaring magkaroon ng sarili mong account sa ngayon.';

  @override
  String get minorAccountReviewParentSupportInstructions =>
      'Mga tagubilin sa support para sa magulang';

  @override
  String get minorAccountReviewErrorTitle =>
      'Hindi namin na-load ang status ng pagsusuri sa account mo.';

  @override
  String get minorAccountReviewErrorBody => 'Subukan ulit mamaya.';

  @override
  String get minorAccountReviewTryAgain => 'Subukan ulit';

  @override
  String get minorAccountReviewBackToReview =>
      'Bumalik sa pagsusuri ng account';

  @override
  String get minorAccountReviewUnder13SupportTitle =>
      'Support para sa magulang';

  @override
  String get minorAccountReviewUnder13Heading =>
      'Kailangang makipag-ugnayan sa Divine ang magulang o tagapag-alaga';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      'Para sa mga account na malamang wala pang 13, ang susunod na hakbang ay pakikipag-ugnayan ng magulang o tagapag-alaga sa pamamagitan ng email.';

  @override
  String get minorAccountReviewSupportEmailLabel => 'Email ng support';

  @override
  String get minorAccountReviewCopySupportEmail =>
      'Kopyahin ang email ng support';

  @override
  String get minorAccountReviewSupportEmailCopied =>
      'Nakopya ang email ng support';

  @override
  String get minorAccountReviewCopyCaseId => 'Kopyahin ang case ID';

  @override
  String get minorAccountReviewCaseIdCopied => 'Nakopya ang case ID';

  @override
  String get minorAccountReviewUnavailable => 'Hindi available';

  @override
  String get minorAccountReviewUnder13Instructions =>
      'Hilingin sa magulang o tagapag-alaga na isama ang case ID at ipaliwanag na nakikipag-ugnayan sila sa Divine tungkol sa pagsusuring ito ng account.';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return 'Pagsusuri ng account na wala pang 13 para sa kaso $caseId';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'Kumusta Divine support,\n\nako ang magulang o tagapag-alaga ng batang wala pang 13 taong gulang at nakikipag-ugnayan ako tungkol sa kaso ng pagsusuri ng account na $caseId.\n\nSalamat.';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle =>
      'Simulasyon ng pagsusuri ng account ng menor de edad';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => 'Kasalukuyang status';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return 'Naka-restrict ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'Aktibo';

  @override
  String get devOptionsMinorReviewStateLoading => 'Nilo-load...';

  @override
  String get devOptionsMinorReviewStateError =>
      'May error sa pag-load ng status';

  @override
  String get devOptionsMinorReviewClearTitle =>
      'I-clear ang simulation override';

  @override
  String get devOptionsMinorReviewClearSubtitle =>
      'Gamitin ulit ang backend o ang default na aktibong status';

  @override
  String get devOptionsMinorReviewTeenTitle =>
      'I-simulate ang kaso ng pagsusuri 13-15';

  @override
  String get devOptionsMinorReviewTeenSubtitle =>
      'Naka-restrict na account na may daan para sa kontak ng magulang';

  @override
  String get devOptionsMinorReviewUnder13Title =>
      'I-simulate ang support case na wala pang 13';

  @override
  String get devOptionsMinorReviewUnder13Subtitle =>
      'Naka-restrict na account na may tagubilin sa email ng magulang lang';

  @override
  String get devOptionsMinorReviewClearedToast =>
      'Na-clear ang simulasyon ng pagsusuri ng account ng menor de edad';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      'Naka-on ang na-simulate na support case na wala pang 13';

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
      'Simulasyon ng protektadong menor de edad';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => 'Kasalukuyang status';

  @override
  String get devOptionsProtectedMinorStateProtected =>
      'Protektadong menor de edad (13-15)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => 'Hindi protektado';

  @override
  String get devOptionsProtectedMinorStateLoading => 'Nilo-load…';

  @override
  String get devOptionsProtectedMinorStateError =>
      'May error sa pagbasa ng status';

  @override
  String get devOptionsProtectedMinorOverrideNone =>
      'Walang override (totoong status ng account)';

  @override
  String get devOptionsProtectedMinorOverrideProtected =>
      'Override: piniling protektado';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected =>
      'Override: piniling hindi protektado';

  @override
  String get devOptionsProtectedMinorSimulateTitle =>
      'I-simulate ang protektadong menor de edad (13-15)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      'Piliting gamitin ang status na protektadong menor de edad para ma-QA ang mga proteksyon sa #175/#176';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle =>
      'I-simulate ang nasa hustong gulang';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      'Piliting hindi protektado (tahasang hindi, iba sa walang override)';

  @override
  String get devOptionsProtectedMinorClearTitle => 'I-clear ang override';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'Bumalik sa totoong status ng account mula sa Keycast';

  @override
  String get devOptionsProtectedMinorEnabledToast =>
      'Pinilit ang status na protektadong menor de edad';

  @override
  String get devOptionsProtectedMinorNonMinorToast =>
      'Pinatay ang status na protektadong menor de edad';

  @override
  String get devOptionsProtectedMinorClearedToast =>
      'Na-clear ang override na protektadong menor de edad';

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
  String get commentsRecordVideoButtonLabel => 'Mag-record ng video comment';

  @override
  String get commentsOpenVideoLabel => 'Buksan ang video comment';

  @override
  String get commentsMuteVideoReplyLabel => 'I-mute ang video reply';

  @override
  String get commentsUnmuteVideoReplyLabel => 'I-unmute ang video reply';

  @override
  String get commentsOpenReplyParentLabel =>
      'Buksan ang video na nire-replyan nito';

  @override
  String get commentsReplyParentSectionTitle => 'Reply sa video';

  @override
  String commentsReplyParentLabel(String target) {
    return 'Reply kay $target';
  }

  @override
  String get commentsReplyParentFallbackLabel => 'Reply sa video';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return 'Na-verify na $platform account: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => 'Mga na-verify na account';

  @override
  String get profileEditGetVerifiedCta => 'Magpa-verify';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'I-link ang iyong mga social media account para malaman ng mga tao na ikaw talaga ito.';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'Bisitahin ang website: $url';
  }

  @override
  String get profileCouldNotOpenWebsite => 'Hindi mabuksan ang website';

  @override
  String get videoMetadataEditCoverTitle => 'I-edit ang cover';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel =>
      'I-discard ang mga pagbabago sa cover';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      'Gamitin ang napiling frame bilang cover ng video';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'Mag-seek sa video para pumili ng cover frame';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return 'Episode $number ng $count';
  }

  @override
  String get videoEditorSeriesAddCut => 'Putulin dito';

  @override
  String get videoEditorSeriesRemoveCut => 'Alisin ang putol';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return 'Putol sa pagitan ng episode $first at episode $second';
  }

  @override
  String get videoRecorderSixtySecondsMode => '60s Series';

  @override
  String get videoRecorderSixtySecondsTitle =>
      'Isang minuto, hinati sa mga episode';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'Hanggang 6.3 segundo lang ang mga video sa Divine, kaya hinahati ang minuto mo sa mga episode na ipo-post nang sunod-sunod bilang isang serye. Gusto mo ng ibang putol? Ilipat o magdagdag ng putol sa editor.';

  @override
  String get videoMetadataTagsPickerSearchHint => 'Maghanap o magdagdag ng tag';

  @override
  String get videoMetadataTagsPickerEmptyHint =>
      'Magdagdag ng tag para matuklasan ang video mo';

  @override
  String get videoMetadataTagsPickerNoResults => 'Walang tugmang tag';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Hanggang $max character lang ang hashtag.',
      one: 'Hanggang $max character lang ang hashtag.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Hanggang $max hashtag lang ang puwede mong idagdag.',
      one: 'Hanggang $max hashtag lang ang puwede mong idagdag.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Hanggang $max hashtag lang ang puwede mong idagdag.',
      one: 'Hanggang $max hashtag lang ang puwede mong idagdag.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mag-alis ng $count para magkaroon ng puwang.',
      one: 'Mag-alis ng $count para magkaroon ng puwang.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$count sa $max character',
      one: '$count sa $max character',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return 'Idagdag ang \"#$tag\"';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag, mula sa sticker sa video mo';
  }

  @override
  String get authUnder16Prefix => 'Wala pang 16? Okay lang iyon. ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'Narito ang dahilan';

  @override
  String get generalSettingsHoldToRecord =>
      'Pindutin nang matagal para mag-record';

  @override
  String get generalSettingsHoldToRecordSubtitle =>
      'Magsisimulang mag-record kapag pinindot nang matagal at titigil kapag inalis';

  @override
  String get settingsBackUpRecordings =>
      'I-back up ang mga recording sa gallery';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      'Nagse-save ng kopya ng bawat bagong recording sa gallery mo. Makikita ito roon ng ibang app at ng mga cloud photo backup.';

  @override
  String get settingsMirrorFrontCamera => 'I-mirror ang camera sa harap';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      'Sine-save ang mga clip mula sa camera sa harap nang kagaya ng nasa preview. Mababaligtad ang text sa shot.';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Na-publish na ang $count na video sa profile mo',
      one: 'Na-publish na ang video sa profile mo',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'Ipadala ang mensahe';

  @override
  String get emojiPickerSearchHint => 'Maghanap';

  @override
  String get emojiCategoryRecent => 'Kamakailan';

  @override
  String get emojiCategorySmileys => 'Mga Smiley at Tao';

  @override
  String get emojiCategoryAnimals => 'Mga Hayop at Kalikasan';

  @override
  String get emojiCategoryFood => 'Pagkain at Inumin';

  @override
  String get emojiCategoryActivities => 'Mga Aktibidad';

  @override
  String get emojiCategoryTravel => 'Paglalakbay at Mga Lugar';

  @override
  String get emojiCategoryObjects => 'Mga Bagay';

  @override
  String get emojiCategorySymbols => 'Mga Simbolo';

  @override
  String get emojiCategoryFlags => 'Mga Bandila';

  @override
  String get videoEditorMarkerLabel => 'Marker';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel =>
      'Magdagdag ng marker sa timeline';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel =>
      'Alisin ang marker sa timeline';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      'Alisin ang marker sa posisyon ng pagpapatugtog';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => 'Burahin ang marker?';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'Aalisin nito ang marker sa timeline. Mananatili ang iyong edit.';

  @override
  String get videoEditorVolumeLongPressHint =>
      'I-mute o i-unmute ang lahat ng track';

  @override
  String get videoEditorSplitFailed => 'Nabigo ang paghati. Pakisubukan muli.';

  @override
  String get videoEditEditSubtitles => 'I-edit ang subtitles';

  @override
  String get subtitleEditorTitle => 'I-edit ang subtitles';

  @override
  String get subtitleEditorSave => 'I-save';

  @override
  String get subtitleEditorProcessing =>
      'Ginagawa pa ang subtitles. Bumalik ka mamaya.';

  @override
  String get subtitleEditorNoSpeech =>
      'Walang na-detect na salita sa video na ito, kaya walang gagawing subtitle.';

  @override
  String get subtitleEditorWriteOwn => 'Ikaw na ang magsulat';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'May subtitles na ang video na ito. Kung magsusulat ka ng bago, papalitan ng mga ito ang luma kapag na-save.';

  @override
  String get subtitleEditorAddCue => 'Magdagdag ng linya';

  @override
  String get subtitleEditorRemoveCue => 'Alisin ang linyang ito';

  @override
  String get subtitleEditorPreviewUnavailable =>
      'Hindi ma-play ang video ngayon, pero pwede mo pa ring ayusin ang mga caption.';

  @override
  String get subtitleEditorPlayPreview => 'I-play ang video';

  @override
  String get subtitleEditorPausePreview => 'I-pause ang video';

  @override
  String get subtitleEditorInvalidHint =>
      'Kailangan ng bawat linya ng teksto at katapusan pagkatapos ng simula.';

  @override
  String get subtitleEditorLoadError =>
      'Hindi ma-load ang subtitles. Subukan ulit.';

  @override
  String get subtitleEditorSaveSuccess => 'Na-update ang subtitles';

  @override
  String get subtitleEditorSaveError =>
      'Hindi ma-save ang subtitles. Subukan ulit.';

  @override
  String get subtitleEditorRetry => 'Subukan ulit';

  @override
  String get subtitleEditorCueHint => 'Text ng caption';

  @override
  String get imageCropEditorRotateLabel => 'Iikot';

  @override
  String get imageCropEditorFlipLabel => 'Baligtarin';

  @override
  String get imageCropEditorResetLabel => 'I-reset';

  @override
  String get imageCropEditorCloseSemanticLabel => 'Kanselahin ang pag-crop';

  @override
  String get imageCropEditorDoneSemanticLabel => 'Ilapat ang pag-crop';

  @override
  String get imageCropEditorProcessing => 'Inilalapat ang pag-crop…';

  @override
  String get backgroundUploadNotificationTitle => 'Ina-upload ang video';

  @override
  String get monetizationSettingsTitle => 'Suporta sa creator';

  @override
  String get monetizationSettingsSubtitle =>
      'Magdagdag ng link para sa tip at subscription';

  @override
  String get monetizationSettingsIntroTitle => 'Mga panlabas na link lang';

  @override
  String get monetizationSettingsIntroBody =>
      'Magdagdag ng mga destinasyong ikaw ang kumokontrol. Hindi kailanman hinahawakan ng Divine ang bayad at hindi nagbubukas ng content sa app ang mga link na ito.';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aktibong link sa profile mo',
      one: '$count aktibong link sa profile mo',
    );
    return '$_temp0';
  }

  @override
  String get monetizationSettingsTipSection => 'Magpadala ng tip';

  @override
  String get monetizationSettingsSubscriptionSection =>
      'Mag-subscribe / sumuporta';

  @override
  String get monetizationSettingsSave => 'I-save ang mga support link';

  @override
  String get monetizationSettingsSaving => 'Sini-save...';

  @override
  String get monetizationSettingsSaved => 'Na-update ang mga support link';

  @override
  String get monetizationSettingsSaveFailed =>
      'Hindi na-save ang mga support link. Tingnan ang koneksyon mo at subukan ulit.';

  @override
  String get monetizationSettingsErrorEmpty => 'Magdagdag ng handle o URL.';

  @override
  String get monetizationSettingsErrorInvalid =>
      'Mukhang mali ang link na iyon.';

  @override
  String get monetizationSettingsErrorWrongProvider =>
      'Gumamit ng link para sa provider na ito.';

  @override
  String get monetizationSettingsHintCashApp => '\$cashtag o cash.app link';

  @override
  String get monetizationSettingsHintPayPal => 'PayPal.me handle o link';

  @override
  String get monetizationSettingsHintVenmo => 'Venmo handle o link';

  @override
  String get monetizationSettingsHintPatreon => 'Patreon handle o link';

  @override
  String get monetizationSettingsHintSubstack => 'Substack domain o link';

  @override
  String get monetizationSettingsHintMedium => 'Medium handle o link';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'Open Collective slug o link';

  @override
  String get profileSupportSheetTitle => 'Suportahan ang creator na ito';

  @override
  String get profileSupportSheetBody =>
      'Bumubukas ang mga link na ito sa labas ng Divine. Walang dito ang nagbubukas ng content sa app.';

  @override
  String get profileSupportTipSection => 'Magpadala ng tip';

  @override
  String get profileSupportSubscriptionSection => 'Mag-subscribe / sumuporta';

  @override
  String get profileSupportButtonLabel => 'Suportahan';

  @override
  String get monetizationTipsSettingsTitle => 'Mga tip';

  @override
  String get monetizationTipsSettingsSubtitle =>
      'Magdagdag ng opsyonal na tip link';

  @override
  String get monetizationTipsSettingsIntroTitle => 'Opsyonal na tip lang';

  @override
  String get monetizationTipsSettingsIntroBody =>
      'Ang tip ay opsyonal na regalo sa pagitan ng mga user. Hindi ito nagbubukas ng content, subscription, feature, ranking, visibility, o access sa Divine.';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aktibong tip link sa profile mo',
      one: '$count aktibong tip link sa profile mo',
    );
    return '$_temp0';
  }

  @override
  String get monetizationTipsSettingsSave => 'I-save ang mga tip link';

  @override
  String get monetizationTipsSettingsSaved => 'Na-update ang mga tip link';

  @override
  String get profileTipButtonLabel => 'Tip';

  @override
  String get profileTipSheetTitle => 'Bigyan ng tip ang creator na ito';

  @override
  String get profileTipSheetBody =>
      'Bumubukas ang mga tip link sa labas ng Divine. Opsyonal ang mga ito at hindi nagbubukas ng content, subscription, feature, o access sa Divine.';

  @override
  String get settingsStorageTitle => 'Storage';

  @override
  String get settingsStorageUsedByDivine => 'Ginagamit ng Divine';

  @override
  String get settingsStorageCacheLegend => 'Cache';

  @override
  String get settingsStorageOtherLegend => 'Ibang app at system';

  @override
  String get settingsStorageFreeLegend => 'Bakanteng espasyo';

  @override
  String get settingsStorageFreeUpSpace => 'Magbakante ng espasyo';

  @override
  String settingsStorageFreeUpButton(String size) {
    return 'Magbakante ng $size';
  }

  @override
  String get settingsStorageFreeUpHint =>
      'Mananatili ang mga clip at draft mo.';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return 'Magbakante ng $size?';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'Buburahin nito ang mga naka-cache na video, thumbnail, at file na hindi na ginagamit ng anumang clip o draft. Mananatili ang mga clip at draft mo.';

  @override
  String get settingsStorageFreeUpConfirmAction => 'Magbakante';

  @override
  String settingsStorageFreedUp(String size) {
    return 'Nabakante ang $size';
  }

  @override
  String get settingsStorageVideoCacheTitle => 'Cache ng video';

  @override
  String get settingsStorageVideoCacheDescription =>
      'Itinatago nang ilang sandali ang mga video na pinapanood mo para agad itong mag-play sa susunod.';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return 'Awtomatiko, hanggang $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return 'Hanggang $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => 'Ayusin ang mga problema';

  @override
  String get settingsStorageFixProblemsSubtitle =>
      'Suriin ang mga clip mo o i-reset ang app data';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip ang hindi ma-play',
      one: '$count clip ang hindi ma-play',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle =>
      'Nawawala ang video file. I-tap para alisin.';

  @override
  String settingsStorageTrashTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count na-delete na clip',
      one: '$count na-delete na clip',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'Umuukopa pa rin ng $size. I-tap para i-empty ang basurahan.';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'Kasama rito ang mga clip mula sa iba mo pang account sa device na ito.';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recording ang wala sa library mo',
      one: '$count recording ang wala sa library mo',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '$size ang ginagamit. I-tap para burahin.';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Burahin ang $count recording?',
      one: 'Burahin ang $count recording?',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Walang clip o draft na gumagamit ng mga recording na ito, pero mga video mo pa rin sila. Mapapalaya ang $size kapag binura. Hindi na ito maibabalik.',
      one:
          'Walang clip o draft na gumagamit ng recording na ito, pero video mo pa rin ito. Mapapalaya ang $size kapag binura. Hindi na ito maibabalik.',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => 'Nabura na ang mga recording';

  @override
  String get settingsStorageChecking => 'Sinusuri…';

  @override
  String get settingsStorageMeasuring => 'Kinokompute…';

  @override
  String get settingsStorageContentSectionTitle => 'Mga clip at draft mo';

  @override
  String get settingsStorageLibraryDescription =>
      'Maghanap ng mga sirang clip na nawawala ang video file.';

  @override
  String get settingsStorageScanButton => 'Suriin ang library';

  @override
  String get settingsStorageLibraryHealthy => 'Walang nakitang sirang clip';

  @override
  String get settingsStorageBrokenClipsRemoved => 'Naalis ang mga sirang clip';

  @override
  String get settingsStorageError => 'May nangyaring mali';

  @override
  String get settingsStorageMaxVideoCacheLabel =>
      'Pinakamataas na cache ng video';

  @override
  String get settingsStorageAutoCacheTitle => 'Awtomatikong i-size';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'Lumiliit habang napupuno ang phone mo para makatulong na may matirang libreng storage.';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return 'Gumagamit ng hanggang $size para sa mga video';
  }

  @override
  String get settingsStorageAutoCacheLowSpace =>
      'Mas maliit kaysa karaniwan kasi paubos na ang space ng phone mo';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ $count video';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle =>
      'Alisin ang mga sirang clip?';

  @override
  String get settingsStorageRepairDescription =>
      'Kung paulit-ulit na nagka-crash o kakaiba ang app, kadalasang nakakatulong ang pag-reset ng lokal na data. Nananatili ang mga clip at draft mo.';

  @override
  String get settingsStorageRepairButton => 'I-reset ang app data';

  @override
  String get settingsStorageRepairConfirmTitle => 'I-reset ang app data?';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'Buburahin nito ang naka-cache na data ng feed at ang mga pansamantalang file. Mananatili ang mga clip, draft, setting at pag-sign in mo, pero kailangan mong i-restart ang app pagkatapos.';

  @override
  String settingsStorageRepairFootprint(String size) {
    return 'Buburahin ang $size';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'I-reset';

  @override
  String get settingsStorageRepairInProgress => 'Nagre-reset…';

  @override
  String get settingsStorageRepairSuccess =>
      'Tapos na — i-restart ang app para makumpleto.';

  @override
  String get settingsStorageRepairFailure =>
      'Hindi lahat ay na-reset. Subukan ulit pagkatapos mag-restart.';

  @override
  String get nostrSettingsSignatureVerification => 'Pag-verify ng lagda';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'Piliin kung kailan susuriin ng Divine ang mga lagda ng event mula sa mga relay. Palaging unang bine-validate ang mga event ID.';

  @override
  String get nostrSettingsSignatureVerificationAll => 'Lahat ng relay';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      'Pinakaligtas. I-verify ang lagda ng bawat event mula sa relay.';

  @override
  String get nostrSettingsSignatureVerificationUntrusted =>
      'Hindi pinagkakatiwalaang relay';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      'Laktawan ang mga pagsusuri para sa mga relay na nasa naka-configure mong pool na.';

  @override
  String get nostrSettingsSignatureVerificationNonDivine =>
      'Mga relay na hindi Divine';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'Pagkatiwalaan ang mga Divine relay, i-verify ang iba.';

  @override
  String get settingsCrosspostingTitle => 'Crossposting';

  @override
  String get settingsCrosspostingSubtitle =>
      'I-share ang mga video mo sa ibang platform';

  @override
  String get crosspostingSignInRequired =>
      'Mag-sign in gamit ang Divine para pamahalaan ang crossposting';

  @override
  String get crosspostingLoadFailed =>
      'Hindi ma-load ang crossposting settings mo';

  @override
  String get crosspostingNoPlatforms =>
      'Walang available na crossposting platform sa ngayon';

  @override
  String get crosspostingRetry => 'Subukan ulit';

  @override
  String get crosspostingNotConnected => 'Hindi konektado';

  @override
  String get crosspostingConnected => 'Konektado';

  @override
  String get crosspostingNeedsReconnect => 'Kailangang i-reconnect';

  @override
  String get crosspostingConnect => 'I-connect';

  @override
  String get crosspostingReconnect => 'I-reconnect';

  @override
  String get crosspostingDisconnect => 'I-disconnect';

  @override
  String get crosspostingModeOff => 'Naka-off';

  @override
  String get crosspostingModeManual => 'Manual';

  @override
  String get crosspostingModeManualSubtitle => 'Ikaw ang pipili sa bawat video';

  @override
  String get crosspostingModeAutomatic => 'Awtomatiko';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'Awtomatikong napo-post ang mga susunod na video — yung mga na-publish mo lang matapos mong i-on ito';

  @override
  String get crosspostingNotConnectedError =>
      'I-connect muna ang platform na ito para mabago kung paano ito nagpo-post.';

  @override
  String get crosspostingGenericError => 'May nangyaring mali. Subukan ulit.';

  @override
  String get crosspostingCallbackTimeoutError =>
      'Wala kaming natanggap na sagot mula sa sign-in page. Kung natapos mo na doon, i-refresh — baka naka-link na ang account mo.';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return 'Naka-connect na ang $platform';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return 'Hindi ma-connect ang $platform';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return 'Kinansela ang koneksyon sa $platform';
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
      'May dagdag na sticker pack ang mga supporter para sa mga video at chat.';

  @override
  String get supporterJoinLabel => 'Maging supporter';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return 'Isang $badge si $name';
  }

  @override
  String get supporterLightboxBadge => 'Divine Supporter';

  @override
  String get supporterLightboxBody =>
      'Sinusuportahan ang independent na app para sa mas bukas at malikhaing internet.';

  @override
  String get supporterLightboxBenefitIndependent =>
      'Tumutulong panatilihing independent ang Divine';

  @override
  String get supporterLightboxBenefitFeatures =>
      'Sumusuporta sa mga bagong exciting na feature';

  @override
  String get supporterLightboxBenefitCommunity =>
      'Nagpapalakas ng mas malikhaing community';

  @override
  String get supporterLightboxMaybeLater => 'Sa susunod na lang';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Mga Divine Supporter';

  @override
  String get supporterTileSubtitle =>
      'Suportahan ang Divine gamit ang optional na subscription.';

  @override
  String get supporterHeroTitle => 'Panatilihing tumatakbo ang Divine';

  @override
  String get supporterActiveBadge =>
      'Isa kang Divine Supporter. Salamat sa pagpapanatili nito.';

  @override
  String get supporterPreparingCheckout => 'Inihahanda ang checkout…';

  @override
  String get supporterPurchasePending =>
      'Naghihintay ng approval ang purchase mo.';

  @override
  String get supporterPurchaseConfirming => 'Kinukumpirma ang suporta mo…';

  @override
  String get supporterStoreChecking => 'Tinitingnan ang store…';

  @override
  String get supporterUnavailable =>
      'Hindi available ang mga supporter subscription dito ngayon.';

  @override
  String get supporterStoreNotInThisBuild =>
      'Sa bersyong ito ng Divine, dumadaan sa Google Play o App Store ang mga membership. Parating na ang iba pang paraan para suportahan ang Divine.';

  @override
  String get supporterPricePerMonth => 'kada buwan';

  @override
  String get supporterPricePerYear => 'kada taon';

  @override
  String supporterSavePercent(String percent) {
    return 'Makatipid ng $percent';
  }

  @override
  String get supporterRestorePurchases => 'I-restore ang mga purchase';

  @override
  String get supporterTermsOfUse => 'Terms of Use';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'Awtomatikong nire-renew ang mga plan sa ipinakitang presyo hangga\'t hindi mo kina-cancel. Puwede kang mag-cancel anumang oras sa subscription settings ng App Store, hindi bababa sa 24 oras bago ang susunod na renewal.';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'Awtomatikong nire-renew ang mga plan sa ipinakitang presyo hangga\'t hindi mo kina-cancel. Puwede kang mag-cancel anumang oras sa subscription settings ng Google Play, hindi bababa sa 24 oras bago ang susunod na renewal.';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'Kasama ang Divine Confirmation sa Supporter plan. Kapag Supporter ka na, i-cancel ang hiwalay mong subscription sa Divine Confirmation sa settings ng App Store para hindi ka masingil sa pareho.';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'Kasama ang Divine Confirmation sa Supporter plan. Kapag Supporter ka na, i-cancel ang hiwalay mong subscription sa Divine Confirmation sa settings ng Google Play para hindi ka masingil sa pareho.';

  @override
  String get supporterDismissError => 'I-dismiss ang error';

  @override
  String get supporterErrorStoreUnavailable =>
      'Hindi available ang store sa device na ito.';

  @override
  String get supporterErrorPurchaseFailed =>
      'Hindi natapos ang purchase. Hindi ka siningil.';

  @override
  String get supporterErrorOfferChanged =>
      'Nagbago ang presyo o offer bago ka nagbayad. Hindi ka siningil. Tingnan ang mga plan at subukan ulit.';

  @override
  String get supporterErrorPurchasePending =>
      'Naghihintay ng approval ang purchase mo.';

  @override
  String get supporterErrorRestoreFailed =>
      'Walang nahanap na supporter subscription na puwedeng i-restore.';

  @override
  String get supporterErrorOwnershipConflict =>
      'Ang purchase na ito ay pag-aari ng ibang Divine account.';

  @override
  String get supporterErrorVerificationUnavailable =>
      'Hindi makumpirma ng Divine ang supporter status mo ngayon.';

  @override
  String get supporterErrorUnknown =>
      'May nangyaring problema. Pakisubukan ulit.';

  @override
  String get profileNotifyBellOff => 'Ipaalam ang mga bagong vine';

  @override
  String get profileNotifyBellOn => 'Itigil ang pagpaalam sa mga bagong vine';

  @override
  String get profileNotifyUpdateFailed => 'Hindi nai-save. Subukan muli?';

  @override
  String get savedSoundYourLabel => 'Label mo';

  @override
  String get savedSoundAddHashtags => 'Magdagdag ng hashtag';

  @override
  String get savedSoundDeviceOnly => 'Naka-save sa device na ito';

  @override
  String get savedSoundDetailsRetry =>
      'Hindi na-save ang mga detalyeng iyon. I-tap para subukan ulit.';

  @override
  String get savedSoundFallbackTitle => 'Naka-save na sound';

  @override
  String get savedSoundPreviewAction => 'Pakinggan ang sound';

  @override
  String get savedSoundEditAction => 'I-edit ang detalye ng sound';

  @override
  String get savedSoundRemoveAction => 'Alisin ang naka-save na sound';

  @override
  String get savedSoundOpenAction => 'Buksan ang sound';

  @override
  String get savedSoundReuseUnavailable =>
      'Hindi na pwedeng gamitin sa mga bagong video';

  @override
  String get savedSoundClearHashtagFilter => 'I-clear ang hashtag filter';

  @override
  String get soundAllowRemix => 'Payagan ang iba na i-remix ang sound na ito';

  @override
  String get soundReuseUnavailable =>
      'Hindi pwedeng i-remix ang sound na ito ngayon.';

  @override
  String get soundPublicCredit => 'Pampublikong credit ng sound';

  @override
  String get soundCreditRequired =>
      'Magdagdag ng pampublikong credit ng sound bago mag-post.';

  @override
  String get soundSharedAs => 'Ibinahagi bilang';

  @override
  String get soundOwnWork => 'Ako ang gumawa ng sound na ito';

  @override
  String soundCreatorBy(String creator) {
    return 'Ni $creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return 'Ibinahagi ni $publisher';
  }

  @override
  String get soundRemixingAllowed => 'Pwedeng i-remix';

  @override
  String get soundCreditOnly => 'Credit lang';

  @override
  String get soundCreditTitleLabel => 'Pamagat ng sound';

  @override
  String get soundCreditCreatorLabel => 'Creator';

  @override
  String get soundCreditSourceUrlLabel => 'URL ng pinagmulan';

  @override
  String get soundCreditPublicHashtagsLabel => 'Pampublikong hashtag';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel =>
      'Kanselahin ang pagpili ng mga tag';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel =>
      'Ilapat ang mga napiling tag';

  @override
  String get userPickerCancelSemanticLabel => 'Kanselahin ang pagpili ng user';

  @override
  String get userPickerConfirmSemanticLabel =>
      'Kumpirmahin ang mga napiling user';

  @override
  String get userPickerClearSelectionSemanticLabel =>
      'I-clear ang pagpili ng user';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'Kanselahin ang pagpili ng mga babala sa content';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      'Ilapat ang mga napiling babala sa content';

  @override
  String get videoEditorCloseEditorSemanticLabel => 'Isara ang video editor';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel =>
      'Magpatuloy sa mga detalye ng post';

  @override
  String get videoEditorWatermarkLabel => 'Watermark';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return 'I-discard ang mga pagbabago sa $tool';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return 'Ilapat ang mga pagbabago sa $tool';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => 'Alisin ang audio';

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
  String get verifyTitle => 'Mga verified na account';

  @override
  String get verifySignedOutMessage =>
      'Mag-sign in para i-link ang mga account mo.';

  @override
  String get verifyIntro =>
      'I-link ang mga account na meron ka na, para alam nilang ikaw talaga \'to.';

  @override
  String get verifyLoadFailed => 'Hindi ma-load ang mga link mo.';

  @override
  String get verifyRetry => 'Subukan ulit';

  @override
  String get verifyLinkedSectionTitle => 'Naka-link';

  @override
  String get verifyVerifierUnreachable =>
      'Hindi maabot ang verifier, kaya lahat ay lumalabas na hindi pa na-check.';

  @override
  String get verifyAddSectionTitle => 'Magdagdag ng account';

  @override
  String get verifyAllPlatformsLinked =>
      'Na-link mo na lahat ng suportado namin.';

  @override
  String get verifyStatusVerified => 'Na-verify';

  @override
  String get verifyStatusUnverified => 'Hindi verified';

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
      'Kumuha ng checkmark sa profile mo na nagpapakita ng mga naka-link na account. Mag-sign in sa mga account mo para i-link ang mga ito.';

  @override
  String get verifyConfirmationIncludedTitle => 'Ano ang kasama';

  @override
  String get verifyConfirmationIncludedCheckmark =>
      'Checkmark ng kumpirmasyon sa profile mo';

  @override
  String get verifyConfirmationIncludedSignIn =>
      'Mag-link ng mga account sa pag-sign in';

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
  String get verifyGetConfirmation => 'Kumuha ng Divine Confirmation';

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
    return 'I-unlink ang $platform account na $identity';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return 'I-unlink ang $platform?';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return 'Hindi na lalabas ang $identity sa profile mo. Puwede mo \'tong i-link ulit mamaya, pero kailangan mong mag-sign in o mag-post ng bagong proof.';
  }

  @override
  String get verifyUnlinkConfirmCta => 'I-unlink';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return 'I-link ang $platform account mo';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => 'Isang tap';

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
    return 'Mag-sign in sa $platform, kami na bahala sa iba. Walang ipo-post.';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return 'Magpatuloy gamit ang $platform';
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
  String get verifyConnectProofTitle => 'O mag-post ng patunay';

  @override
  String get verifyConnectProofExplainer =>
      'I-post ang npub mo sa account mo, tapos i-paste ang link ng post na \'yon.';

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
  String get verifyNpubLabel => 'Ang npub mo';

  @override
  String get verifyCopyNpubSemanticLabel => 'Kopyahin ang npub mo';

  @override
  String get verifyNpubCopied => 'Nakopya ang npub';

  @override
  String get verifyIdentityLabel => 'Pangalan ng account';

  @override
  String get verifyProofLabel => 'Link ng post mo';

  @override
  String get verifyConnectProofCta => 'I-check at i-link';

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
      'Hindi maabot ang verifier. Subukan ulit mamaya.';

  @override
  String get verifyErrorOauthFailed => 'Hindi natuloy. Subukan ulit.';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => 'Ilagay muna ang handle mo.';

  @override
  String get verifyErrorPublishFailed =>
      'Verified, pero walang relay na tumanggap ng update. Subukan ulit.';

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
      'Hindi pa naka-set up ang one-tap sign-in dito. Gamitin ang patunay sa ibaba.';

  @override
  String get verifyConnectProofExplainerGithub =>
      'Gumawa ng public gist na nasa unang file ang npub mo, tapos i-paste ang gist link.';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'I-post ang npub mo sa Discord channel na kayang basahin ng bot namin, tapos i-paste ang message link. Walang pinapatunayan ang server invite.';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'I-tweet ang npub mo mula sa account na \'yon, tapos i-paste ang link ng tweet.';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'I-post ang npub mo mula sa account na \'yon, tapos i-paste ang link. Kailangan may instance ang pangalan ng account — mastodon.social/@example, hindi lang example.';

  @override
  String get verifyConnectProofExplainerTelegram =>
      'Ang channel ang nali-link, hindi ang Telegram account mo. Kailangan muna nitong may public link (private ang bago sa Telegram). I-post ang npub mo doon at i-paste ang message link.';

  @override
  String get verifyConnectProofExplainerBluesky =>
      'Naka-sign in ka na sa taas? Wala nang kailangan. Kung hindi, i-post ang npub mo at i-paste ang link ng post.';

  @override
  String get verifyConnectProofExplainerTiktok =>
      'Ilagay ang npub mo sa caption ng video, tapos i-paste ang link ng video.';

  @override
  String get verifyConnectProofExplainerYoutube =>
      'Ilagay ang npub mo sa description ng video, tapos i-paste ang link ng video.';

  @override
  String verifyLinkedConfirmation(String platform) {
    return 'Naka-link na ang $platform.';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'Private channel \'yan o invite. Bigyan mo ng public link ang channel, tapos i-paste ang message link.';

  @override
  String get verifyErrorRemoveFailed => 'Hindi na-unlink. Subukan ulit.';

  @override
  String get verifyErrorLinksUnreadable =>
      'Hindi namin nabasa ang kasalukuyang mga link mo, kaya walang binago. I-check ang koneksyon mo at subukan ulit.';

  @override
  String get verifyChannelLabel => 'Pangalan ng channel';

  @override
  String get verifyHowItWorksTitle => 'Paano ito gumagana?';

  @override
  String get verifyHowItWorksIntro =>
      'Isipin mo itong parang pagkakamayan ng dalawang account:';

  @override
  String get verifyHowItWorksYourSide =>
      'Sabi ng Divine profile mo: “Ako si @example sa Twitter.”';

  @override
  String get verifyHowItWorksOtherSide =>
      'Kinukumpirma ng Twitter account mo: “Oo, akin ang Divine profile na \'yan.”';

  @override
  String get verifyHowItWorksBothSides =>
      'Chine-check namin ang dalawang panig. Kung tugma, verified ka na. Walang makakapeke — makokopya ang pangalan at litrato mo, pero hindi sila makakapag-post mula sa totoong account mo.';

  @override
  String get verifyHowItWorksOwnership =>
      'Nasa sarili mong Nostr identity ang mga link, kaya matatanggal mo sila dito anumang oras.';

  @override
  String get generalSettingsSectionIdentity => 'Pagkakakilanlan';

  @override
  String get libraryFilterAll => 'Lahat';

  @override
  String get libraryFilterArchive => 'Archive';

  @override
  String get libraryFilterDeleted => 'Na-delete';

  @override
  String get libraryCategoryNewChipLabel => 'Bago';

  @override
  String get libraryCategoryCreateSemanticLabel => 'Gumawa ng kategorya';

  @override
  String get libraryCategoryCreateTitle => 'Bagong kategorya';

  @override
  String get libraryCategoryCreateAction => 'Gumawa';

  @override
  String get libraryCategoryRenameTitle => 'Palitan ang pangalan ng kategorya';

  @override
  String get libraryCategoryRenameAction => 'Palitan ang pangalan';

  @override
  String get libraryCategoryDeleteAction => 'I-delete ang kategorya';

  @override
  String get libraryCategoryNameLabel => 'Pangalan ng kategorya';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return 'I-delete ang “$name”?';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'Nananatili ang mga clip mo. Babalik lang sila sa Lahat.';

  @override
  String get libraryCategoryManageSemanticLabel =>
      'Palitan ang pangalan o i-delete ang kategoryang ito';

  @override
  String get libraryCategoryMoveTitle => 'Ilipat sa';

  @override
  String get libraryCategoryMoveNone => 'Walang kategorya';

  @override
  String get libraryCategoryMoveNewCategory => 'Bagong kategorya';

  @override
  String get libraryArchiveAction => 'I-archive';

  @override
  String get libraryUnarchiveAction => 'I-unarchive';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Panatilihin sa mga kategoryang ito?',
      one: 'Panatilihin sa kategoryang ito?',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return 'Panatilihin sa $name';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed =>
      'Panatilihin sa mga kategorya nila';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return 'Alisin sa $name';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed =>
      'Alisin sa mga kategorya nila';

  @override
  String get libraryMoveSelectedClipsTooltip => 'Ilipat ang mga napiling clip';

  @override
  String get libraryCategoryEmptyTitle => 'Wala pa rito';

  @override
  String get libraryCategoryEmptySubtitle =>
      'Pumili ng ilang clip at ilipat sila sa kategoryang ito.';

  @override
  String get libraryArchiveEmptyTitle => 'Walang naka-archive';

  @override
  String get libraryArchiveEmptySubtitle =>
      'Naghihintay dito ang mga naka-archive na clip, hiwalay sa pangunahing library mo.';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip ang inilipat sa $name',
      one: '$count clip ang inilipat sa $name',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip ang inalis sa kategorya nila',
      one: '$count clip ang inalis sa kategorya nito',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip ang na-archive',
      one: '$count clip ang na-archive',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip ang bumalik sa library mo',
      one: '$count clip ang bumalik sa library mo',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'Palitan ang email';

  @override
  String get accountSettingsChangeEmailSubtitle =>
      'Ilipat ang account mo sa ibang address';

  @override
  String get accountSettingsChangePassword => 'Palitan ang password';

  @override
  String get accountSettingsChangePasswordSubtitle =>
      'Pumili ng bagong password para sa pag-sign in';

  @override
  String get accountCredentialsNeedsSignIn =>
      'Nag-expire ang session mo. Mag-sign in ulit para gawin ito.';

  @override
  String get accountCredentialsPasswordNotSet =>
      'Nag-sign in ka gamit ang Google o Apple, kaya wala ka pang password. Puwede ka naming padalhan ng link sa email para mag-set ng isa.';

  @override
  String get accountCredentialsPasswordSetupSend => 'I-email sa akin ang link';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'Tingnan ang email mo para sa link na magse-set ng password mo.';

  @override
  String get accountCredentialsRateLimited =>
      'Sobrang dami nang subok. Maghintay ng ilang minuto.';

  @override
  String get accountCredentialsNetwork =>
      'Hindi maabot ang Divine. Tingnan ang koneksyon mo at subukan ulit.';

  @override
  String get accountCredentialsUnknown => 'Hindi umubra. Subukan ulit.';

  @override
  String get changePasswordSubtitle =>
      'I-type ang kasalukuyang password, tapos pumili ng bago.';

  @override
  String get changePasswordCurrentLabel => 'Kasalukuyang password';

  @override
  String get changePasswordWrongCurrent =>
      'Hindi \'yan ang kasalukuyang password mo.';

  @override
  String get changePasswordSuccess => 'Napalitan ang password.';

  @override
  String get changeEmailSubtitle =>
      'Magpapadala kami ng link sa bago mong email address. Kung may email address na sa account mo, magpapadala rin kami ng link doon.';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'Nasa account mo: $email';
  }

  @override
  String get changeEmailNewLabel => 'Bagong email';

  @override
  String get changeEmailPasswordLabel => 'Ang password mo';

  @override
  String get changeEmailSameAsCurrent => 'Email address mo na \'yan.';

  @override
  String get changeEmailWrongPassword => 'Hindi \'yan ang password mo.';

  @override
  String get changeEmailSubmit => 'I-request ang confirmation';

  @override
  String get changeEmailSentTitle => 'Tingnan ang email mo';

  @override
  String changeEmailSentMessage(String email) {
    return 'Buksan ang link sa $email. Kung may email address na sa account mo, buksan din ang link doon.';
  }

  @override
  String get changeEmailSentExpiry =>
      'Mag-e-expire ang bawat link pagkalipas ng 24 na oras.';

  @override
  String get changeEmailSentDone => 'Sige';

  @override
  String searchUserVideoCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount video',
      one: '$formattedCount video',
    );
    return '$_temp0';
  }

  @override
  String get socialProofMutual => 'Mutual';

  @override
  String get socialProofFollowsYou => 'Sinusundan ka';

  @override
  String get socialProofYouFollow => 'Sinusundan mo';

  @override
  String socialProofFollowerCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount follower',
      one: '$formattedCount follower',
    );
    return '$_temp0';
  }

  @override
  String get feedOutageMessage =>
      'Hindi nagloload ang mga video ngayon.\nSa amin ito, hindi sa iyo — inaayos na namin.';

  @override
  String get feedOfflineMessage =>
      'Offline ka.\nTingnan ang koneksyon mo at subukan ulit.';

  @override
  String get dbFailureTitle => 'hindi ma-unlock ang iyong lokal na database';

  @override
  String get dbFailureAdviceResettable =>
      'Hindi ito maaayos ng pag-restart. Ang pag-reset ng lokal na database sa ibaba ay nagbibigay sa Divine ng malinis na simula — mananatili ang iyong account.';

  @override
  String get dbFailureAdviceRestart =>
      'I-restart ang Divine matapos i-unlock ang iyong device. Kung patuloy itong nangyayari, i-update ang app o makipag-ugnayan sa suporta.';

  @override
  String get dbFailureAdviceHotJournal =>
      'Subukang i-restart ang Divine nang isang beses. Kung patuloy itong mangyari, i-update ang app o makipag-ugnayan sa support. Nandoon pa rin ang lokal mong data.';

  @override
  String dbFailureDiagnostic(String code) {
    return 'Diagnostic: $code';
  }

  @override
  String get dbFailureCloseApp => 'isara ang Divine';

  @override
  String get dbFailureResetAction => 'i-reset ang lokal na database';

  @override
  String get dbFailureConfirmTitle => 'i-reset ang iyong lokal na database?';

  @override
  String get dbFailureConfirmBody =>
      'Mananatili ang iyong account. Buburahin ang mga draft at clip na naka-save sa device na ito — babalik ang mga mensahe at feed mula sa network.';

  @override
  String get dbFailureResetConfirm => 'i-reset na ang lokal na database';

  @override
  String get dbFailureCancel => 'kanselahin';

  @override
  String get dbFailureResetFailed =>
      'Hindi ito gumana. Isara ang Divine at subukan ulit.';

  @override
  String get dbFailureResetDoneTitle => 'na-reset ang lokal na database';

  @override
  String get dbFailureResetDoneBody =>
      'Isara ang Divine at buksan itong muli — gagawa ng bagong lokal na database sa susunod na paglulunsad.';

  @override
  String get authSignInOptionsInfo => 'Tungkol sa mga opsyon sa pag-sign in';

  @override
  String get authShowPassword => 'Ipakita ang password';

  @override
  String get authHidePassword => 'Itago ang password';

  @override
  String get followUserSemanticLabel => 'Sundan ang user';

  @override
  String get unfollowUserSemanticLabel => 'I-unfollow ang user';

  @override
  String get commentsLoadingSemanticLabel => 'Nilo-load ang mga komento';

  @override
  String get analyticsWindowAll => 'Lahat';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'Sundan ang user $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'I-unfollow ang user $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price / buwan';
  }

  @override
  String supporterTierAnnualLabel(String title, String price) {
    return '$title — $price / taon';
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
  String get updateGentleTitle => 'Bagong update';

  @override
  String updateGentleBody(String version) {
    return 'Narito na ang $version';
  }

  @override
  String get updateModerateTitle => 'May update mula noong huli mong tingnan';

  @override
  String get updateUrgentTitle => 'May mahahalagang pag-aayos na wala ka pa';

  @override
  String get requiredUpdateTitle => 'Oras na para i-update ang Divine';

  @override
  String get requiredUpdateBody =>
      'May problema ang version na ito kaya hindi na namin ito puwedeng hayaang tumakbo. Mag-update para magpatuloy. Mananatili ang mga draft at clip mo sa device na ito.';

  @override
  String get requiredUpdateUnavailableTitle =>
      'Hindi na magagamit ang version na ito';

  @override
  String get requiredUpdateUnavailableBody =>
      'May problema ito kaya hindi na namin ito puwedeng hayaang tumakbo, at wala pa kaming makitang update para sa device na ito. Subukan ulit mamaya o makipag-ugnayan sa support. Huwag i-delete ang app, kung hindi mawawala ang mga draft at clip mo.';

  @override
  String get updateNotNow => 'Hindi ngayon';

  @override
  String get updateAction => 'I-update';

  @override
  String get announcementViewContest => 'Tingnan ang contest';

  @override
  String get featuredFeedUnavailable =>
      'Hindi na available ang featured feed na ito.';

  @override
  String updateNewIn(String version) {
    return 'Bago sa $version:';
  }

  @override
  String get settingsUpdateAvailable => 'May update';

  @override
  String get soundUploadChooseFile => 'Pumili ng audio file';

  @override
  String get soundUploadSupportedFormats => 'AAC, M4A, MP3, WAV, o FLAC';

  @override
  String get soundUploadChangeFile => 'Palitan';

  @override
  String get soundUploadReuseNotice =>
      'Kahit sino sa Divine ay puwedeng gumamit ng sound na ito sa mga video nila. Lagi kang naka-credit.';

  @override
  String get soundUploadShareAction => 'I-share ang sound';

  @override
  String get soundUploadShared =>
      'Live na ang sound mo at naka-save na sa Sounds.';

  @override
  String get soundUploadFailed =>
      'Hindi na-share ang sound na iyon. Subukan ulit.';

  @override
  String get soundUploadSignInFirst => 'Mag-sign in para mag-share ng sound.';

  @override
  String get soundUploadAccountRestricted =>
      'Restricted ang account mo, kaya hindi na-share ang sound na ito.';

  @override
  String get savedSoundDeleteConfirmTitle => 'I-delete ang sound na ito?';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'Sa iyo ito, kaya mawawala ito sa mga listahan ng sound at credits sa Divine para sa lahat. Mananatili muna ang audio file mismo sa link nito, at mananatili ang audio ng mga video na gumagamit na nito.';

  @override
  String get savedSoundDeleteForEveryone => 'I-delete para sa lahat';

  @override
  String get savedSoundRemoveLocallyOnly => 'Alisin lang sa Sounds';

  @override
  String get savedSoundDeleted => 'Na-delete ang sound';

  @override
  String get savedSoundDeleteFailed =>
      'Hindi na-delete ang sound na iyon. Subukan ulit.';

  @override
  String get savedSoundDeleteFailedNotOwner =>
      'Mga sound lang na ikaw ang nag-share ang puwede mong i-delete.';

  @override
  String get audioPickerTypeGroup => 'Audio';

  @override
  String get soundUploadRetrySaveAction => 'Subukan ulit i-save sa Sounds';

  @override
  String get crosspostingBenefitTitle => 'Dalhin ang loops mo kahit saan';

  @override
  String get crosspostingBenefitBody =>
      'Mag-post nang isang beses sa Divine, i-share direkta sa Instagram. Nandiyan na ang mga tao mo — puntahan mo sila. Bawat loop na ipadala mo may dalang maliit na link pauwi, para makita rin tayo ng susunod na creator.';

  @override
  String crosspostingBenefitConnect(String platform) {
    return 'I-connect ang $platform';
  }

  @override
  String get crosspostingAutoTitle => 'I-set nang isang beses';

  @override
  String crosspostingAutoBody(String platform) {
    return 'Bawat bagong loop na ipi-post mo, awtomatikong napupunta sa $platform para sa\'yo — walang dagdag na tap. Para lang ito sa mga loop na ipi-publish mo pagkatapos mong i-on ito.';
  }

  @override
  String get crosspostingAutoEnable => 'I-on ang awtomatiko';

  @override
  String get settingsAccountTitle => 'Account';

  @override
  String get settingsWhatYouSeeTitle => 'Ang nakikita mo';

  @override
  String get settingsCreateShareTitle => 'Gumawa at magbahagi';

  @override
  String get settingsPrivacySafetyTitle => 'Privacy at kaligtasan';

  @override
  String get settingsAppPreferencesTitle => 'Mga kagustuhan sa app';

  @override
  String get settingsConnectionsTitle => 'Mga koneksyon';

  @override
  String get settingsHelpAboutTitle => 'Tulong at tungkol sa Divine';

  @override
  String get settingsCreatorToolsSection => 'Mga tool ng creator';

  @override
  String get settingsNostrNetworkSection => 'Nostr network';

  @override
  String get settingsAboutDivineSection => 'Tungkol sa Divine';

  @override
  String get settingsAdvancedSection => 'Advanced';

  @override
  String get settingsAccountSubtitle =>
      'Pag-sign in, pagkakakilanlan, mga key, at data ng account';

  @override
  String get settingsWhatYouSeeSubtitle =>
      'Wika, caption, ayos ng video, at filter';

  @override
  String get settingsCreateShareSubtitle =>
      'Pag-record, pag-publish, at mga tool ng creator';

  @override
  String get settingsPrivacySafetySubtitle =>
      'Data ng paggamit, moderation, at mga naka-block na account';

  @override
  String get settingsAppPreferencesSubtitle =>
      'Hitsura, wika, storage, at advanced na opsyon';

  @override
  String get settingsConnectionsSubtitle =>
      'Mga app, relay, media server, at pahintulot';

  @override
  String get settingsHelpAboutSubtitle =>
      'Suporta, legal na impormasyon, at detalye ng app';

  @override
  String get settingsDiscordTitle => 'Sumali sa Discord server namin';

  @override
  String get settingsDiscordSubtitle =>
      'Makipag-usap sa team at komunidad ng Divine';

  @override
  String get settingsDiscordOpenError => 'Hindi mabuksan ang Discord';

  @override
  String listLoopsCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted loop',
      one: '$formatted loop',
    );
    return '$_temp0';
  }

  @override
  String peopleListsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tao',
      one: '$count tao',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count miyembro',
      one: '$count miyembro',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'Tingnan lahat';

  @override
  String get peopleListsLoadFailed => 'Hindi na-load ang list na ito.';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'Maglagay ng mga tao sa listahan at mapupunta ang mga pinakabago nilang video sa iisang feed na mapapanood ng kahit sino.';

  @override
  String get peopleListsPublicNotice =>
      'Pampubliko ang listahang ito. Makikita ng kahit sino ang pangalan, paglalarawan, at mga tao rito.';

  @override
  String get peopleListsPeopleLabel => 'Mga tao';

  @override
  String get peopleListsPeopleNone => 'Wala pang idinagdag na tao';

  @override
  String get peopleListsSessionChanged =>
      'Nagbago ang account mo o ang access sa listahan. Buksan ulit ang pahinang ito para magpatuloy.';

  @override
  String get listMemberNamesSeparator => ', ';

  @override
  String listCardSemanticLabel(String name, String visibility, String count) {
    String _temp0 = intl.Intl.selectLogic(
      visibility,
      {
        'private': '$name, Pribado, $count',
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
          'I-reconnect ang mga account na ito sa crossposting settings para makapag-post pa rin: $platforms.',
      one:
          'I-reconnect ang $platforms sa crossposting settings para makapag-post pa rin.',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => 'Awtomatikong isinalin';

  @override
  String get ideasNeedIdeas => 'Kailangan ng ideya?';

  @override
  String get ideasHide => 'Itago ang mga ideya';

  @override
  String get ideasFromVideo => 'Mula sa video ko';

  @override
  String get ideasSurprise => 'Sorpresahin ako';

  @override
  String get ideasPrepare => 'Ihanda ang mga mungkahi sa device';

  @override
  String get ideasUnavailable =>
      'Walang ideya mula sa video sa ngayon. Subukan ang Sorpresahin ako.';

  @override
  String get ideasSourceVideo => 'Batay sa video mo';

  @override
  String get ideasSourceTranscript => 'Batay sa transcript mo';

  @override
  String get ideasSourcePremade => 'Kaunting inspirasyon';

  @override
  String get ideasUseBoth => 'Gamitin pareho';

  @override
  String get ideasMore => 'Iba pang ideya';

  @override
  String get ideasGenerateTranscript => 'Gumawa ng transcript';

  @override
  String get ideasEditTranscript => 'I-edit ang transcript';

  @override
  String get ideasTranscript => 'Transcript para sa mga ideya';

  @override
  String get ideasTranscriptionNotice =>
      'Gumagamit ang transcription ng serbisyo ng Divine, na may pagproseso sa device bilang alternatibo. Nananatili sa telepono mo ang mga mungkahing teksto. Hindi ito magdaragdag ng subtitle sa post mo.';

  @override
  String get ideasApplied => 'Naidagdag ang ideya. Gawin mong sarili.';

  @override
  String get ideasUndo => 'I-undo';

  @override
  String get ideasTitleOne => 'Isang munting sandali';

  @override
  String get ideasDescriptionOne => 'Gusto ko lang ibahagi ito.';

  @override
  String get ideasTitleTwo => 'Eto na';

  @override
  String get ideasDescriptionTwo => 'Isang maliit na bahagi ng araw ko.';

  @override
  String get ideasTitleThree => 'Para sa paulit-ulit na panonood';

  @override
  String get ideasDescriptionThree => 'Sandaling sulit itago.';

  @override
  String get ideasTitleFour => 'Gawa ko ito';

  @override
  String get ideasDescriptionFour => 'Kaunting bagay mula sa akin.';

  @override
  String get ideasTitleFive => 'Walang mahabang paliwanag';

  @override
  String get ideasDescriptionFive => 'Gusto ko lang magbahagi.';

  @override
  String get ideasTitleSix => 'Kaunti mula sa araw na ito';

  @override
  String get ideasDescriptionSix => 'Iiwan ko ito rito.';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mga silid, $displayCount mensaheng hindi pa nababasa',
      one: 'Mga silid, $displayCount mensaheng hindi pa nababasa',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bago: $displayCount',
      one: 'Bago: $displayCount',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount mensaheng hindi pa nababasa',
      one: '$displayCount mensaheng hindi pa nababasa',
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
      other: '$displayCount tao',
      one: '$displayCount tao',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount mensahe',
      one: '$displayCount mensahe',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => 'Nakaraang 24 oras';

  @override
  String get messagesRoomLoading => 'Tinitingnan ang aktibidad…';

  @override
  String get messagesRoomLoadFailed => 'Hindi ma-load ang aktibidad.';

  @override
  String get messagesRoomEmpty => 'Walang kamakailang mensahe. Mag-hello ka.';

  @override
  String get messagesDirect => 'Direkta';

  @override
  String get messagesRooms => 'Mga silid';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'Mga silid ($badge)';
  }

  @override
  String get messagesPublicTestRooms =>
      'Mga pampublikong silid para sa pagsubok';

  @override
  String get messagesPublicTestDisclosure =>
      'Pampubliko ang mga silid na ito para sa pagsubok. Mababasa ng sinumang may access ang mga mensahe mo.';

  @override
  String get messagesNoRooms => 'Wala pang mga silid';

  @override
  String get messagesRoomConnectionError =>
      'Hindi makonekta sa silid na ito. Tingnan ang koneksyon mo at subukan ulit.';

  @override
  String get followedHashtagsTitle => 'Mga sinusundang hashtag';

  @override
  String get manageHashtags => 'Pamahalaan ang mga hashtag';

  @override
  String get followedHashtagsEmpty =>
      'Sundan ang isang hashtag sa pahina nito para makita ito rito.';

  @override
  String get soundRequestAction => 'Hilingin ang tunog na ito';

  @override
  String get soundRequestTitle => 'May gustong gumamit ng tunog mo';

  @override
  String get soundRequestDescription =>
      'Payagang gamitin muli ang tunog ng video na ito para makapag-remix ang kahit sino.';

  @override
  String get soundRequestEnable => 'Payagang gamitin muli ang tunog';

  @override
  String get soundRequestSent => 'Naipadala ang hiling sa tunog';

  @override
  String get soundReadyTitle => 'Handa na ang hiniling mong tunog';

  @override
  String get soundReadyDescription =>
      'Gamitin ito sa susunod mong video o i-save sa library ng mga tunog mo.';

  @override
  String get soundReadyUse => 'Gamitin ang tunog na ito';

  @override
  String get soundReadySave => 'I-save sa Mga Tunog Ko';

  @override
  String get soundRequestSaved => 'Na-save';

  @override
  String get inboxRequestsMarkAllReadShort => 'Markahang nabasa lahat';

  @override
  String get inboxRequestsDismissed => 'Nakatabi';

  @override
  String get inboxRequestsDismissedEmpty => 'Wala pang nakatabi';

  @override
  String get inboxRequestDismiss => 'Itabi';

  @override
  String get inboxRequestRestore => 'Ibalik';

  @override
  String get inboxThreadMarkRead => 'Markahang nabasa';

  @override
  String get inboxThreadMarkedRead => 'Minarkahang nabasa';

  @override
  String get videoEditorLayoutLabel => 'Layout';

  @override
  String get videoEditorOpenLayoutSemanticLabel =>
      'Ayusin ang mga clip sa split screen';

  @override
  String get videoEditorMakeSquareLabel => 'Parisukat';

  @override
  String get videoEditorMakeVerticalLabel => 'Patayo';

  @override
  String get videoEditorMakeSquareSemanticLabel => 'Gawing parisukat ang video';

  @override
  String get videoEditorMakeVerticalSemanticLabel => 'Gawing patayo ang video';

  @override
  String get videoEditorMadeSquareAnnouncement => 'Parisukat na ang video';

  @override
  String get videoEditorMadeVerticalAnnouncement => 'Patayo na ang video';

  @override
  String get videoEditorLayoutTitle => 'Layout';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'Isara ang layout';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'Ilagay ang layout';

  @override
  String get videoEditorLayoutPresetSideBySide => 'Magkatabi';

  @override
  String get videoEditorLayoutPresetStacked => 'Magkapatong';

  @override
  String get videoEditorLayoutPresetThreeStacked => 'Tatlong hilera';

  @override
  String get videoEditorLayoutPresetOneOverTwo => 'Isa sa ibabaw ng dalawa';

  @override
  String get videoEditorLayoutPresetGrid => 'Grid na apat';

  @override
  String get videoEditorLayoutPresetThreeColumns => 'Tatlong magkakatabi';

  @override
  String get videoEditorLayoutPresetTwoOverOne => 'Dalawa sa ibabaw ng isa';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => 'Isa sa tabi ng dalawa';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => 'Dalawa sa tabi ng isa';

  @override
  String get videoEditorLayoutPresetOneOverThree => 'Isa sa ibabaw ng tatlo';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft =>
      'Picture in picture, kaliwa sa itaas';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      'Picture in picture, kanan sa itaas';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      'Picture in picture, kaliwa sa ibaba';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      'Picture in picture, kanan sa ibaba';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide => 'Pahilig na magkatabi';

  @override
  String get videoEditorLayoutPresetSlantedStacked => 'Pahilig na magkapatong';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked =>
      'Tatlong pahilig na hilera';

  @override
  String get videoEditorLayoutPresetFourColumns => 'Apat na magkakatabi';

  @override
  String get videoEditorLayoutPresetFourStacked => 'Apat na hilera';

  @override
  String get videoEditorLayoutPresetThreeOverOne => 'Tatlo sa ibabaw ng isa';

  @override
  String get videoEditorLayoutPresetOneBesideThree => 'Isa sa tabi ng tatlo';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => 'Tatlo sa tabi ng isa';

  @override
  String get videoEditorLayoutPresetCircleTopLeft =>
      'Bilog na window, kaliwa sa itaas';

  @override
  String get videoEditorLayoutPresetCircleTopRight =>
      'Bilog na window, kanan sa itaas';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft =>
      'Bilog na window, kaliwa sa ibaba';

  @override
  String get videoEditorLayoutPresetCircleBottomRight =>
      'Bilog na window, kanan sa ibaba';

  @override
  String get videoEditorLayoutPresetTwoCircles => 'Dalawang bilog na window';

  @override
  String get videoEditorLayoutPresetThreeCircles => 'Tatlong bilog na window';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'Cell $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'Cell $number, walang laman';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel => 'Palitan ang clip sa cell';

  @override
  String get videoEditorLayoutRemoveClipLabel => 'Alisin ang clip sa cell';

  @override
  String get videoEditorLayoutGapLabel => 'Pagitan';

  @override
  String get videoEditorLayoutBorderColorLabel => 'Kulay ng border';

  @override
  String get videoEditorLayoutApplying => 'Inaayos ang layout mo…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'Hakbang $step sa $count';
  }

  @override
  String get videoEditorLayoutFailed =>
      'Hindi mailagay ang layout. Subukan ulit.';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      'May mga clip na hindi nagkasya — puno na lahat ng cell.';

  @override
  String userRowPosted(String time) {
    return 'Na-post $time';
  }

  @override
  String get inboxActionLeaveGroup => 'Umalis sa group';

  @override
  String get inboxGroupMemberNamesSeparator => ', ';

  @override
  String get inboxGroupMembers => 'Mga miyembro ng group';

  @override
  String get inboxRenameGroup => 'Palitan ang pangalan ng group';

  @override
  String get inboxGroupNameLabel => 'Pangalan ng group';

  @override
  String get inboxRenameGroupSave => 'I-save';

  @override
  String get inboxRenameGroupFailed =>
      'Hindi napalitan ang pangalan ng group. Subukan ulit.';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'Pinalitan mo ang pangalan ng group ng “$name”';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return 'Pinalitan ni $sender ang pangalan ng group ng “$name”';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'Pinalitan ang pangalan ng group ng “$name”';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => 'Umalis sa group?';

  @override
  String get inboxLeaveGroupConfirmBody =>
      'Mawawala ito sa inbox mo, at hindi na ito ibabalik ng mga bagong message. Mag-message ulit dito para bumalik. Hindi malalaman ng iba.';

  @override
  String get inboxLeaveGroupConfirmConfirm => 'Umalis';

  @override
  String get inboxLeftGroup => 'Umalis ka sa group';

  @override
  String get listPrivateConversionTooLarge =>
      'Masyadong malaki ang listahang ito para gawing pribado. Mag-alis muna ng ilang video. Nananatili rito ang mga pagbabago mo at hindi pa nase-save.';

  @override
  String get listsDiscoveryLoadingLabel => 'Naglo-load ng mga list';

  @override
  String get listsDiscoveryEmpty =>
      'Walang lumabas na list ngayon. Hilahin pababa para mag-refresh.';

  @override
  String get listSearchPeopleUnavailable =>
      'Hindi available ang mga listahan ng tao ngayon.';

  @override
  String get listSearchVideosUnavailable =>
      'Hindi available ang mga listahan ng video ngayon.';

  @override
  String get authAccountCleanupFailed =>
      'Hindi ma-clear ang data ng nakaraang account. Subukan ulit.';

  @override
  String get peopleListsAddPeopleSearchHint => 'Maghanap ng tao';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return 'Alisin si $name sa list';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      'Hindi na-update ang list. Subukan ulit.';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return 'Idagdag si $name sa list';
  }

  @override
  String get listMakePublicLabel => 'Gawing public';

  @override
  String get listMakePublicSubtitle => 'Hayaang makita ng iba ang list na ito';

  @override
  String get listVideoNotAdded =>
      'Nagawa ang listahan mo, pero hindi naidagdag ang video na ito.';

  @override
  String get listPrivateCollaboratorsWarning =>
      'Kapag ginawang pribado ang listahang ito, aalisin din ang mga collaborator nito.';

  @override
  String get listVideoPendingSync =>
      'Naka-save dito ang listahan at video mo. Naghihintay ang video na ma-sync.';

  @override
  String get listRetrySync => 'I-sync ngayon';

  @override
  String get listRelayBlocked =>
      'Tinanggihan ng relay ang pagbabagong ito. Naka-save sa device na ito ang mga edit mo.';

  @override
  String get listConflictNotice =>
      'Nabago ang listahang ito sa ibang lugar. Naka-save pa rin dito ang mga lokal mong pagbabago.';

  @override
  String get listUseLatestVersion =>
      'Gamitin ang pinakabagong naka-sync na listahan';

  @override
  String get listDiscardDraftConfirmation =>
      'Aalisin nito ang mga lokal mong pagbabago at papalitan ng pinakabagong naka-sync na listahan.';

  @override
  String get listDiscardLocalEdits => 'Alisin ang mga lokal na pagbabago';

  @override
  String get listPermissionsUnconfirmed =>
      'Hindi makumpirma ang pagbabagong ito. Subukan ulit.';

  @override
  String get listRecoveryPending =>
      'May mga pagbabago sa listahang ito na naghihintay ma-sync.';

  @override
  String get listPermissionsRecoveryPending =>
      'Tinanggap ang pagbabago mo. I-tap ang I-sync ngayon para tapusin ang pag-save. Naka-pause ang pag-edit hanggang matapos ito.';

  @override
  String get listRecoveryReadOnly =>
      'Kailangang i-recover ang ilang naka-save na pagbabago sa mga video list. Puwede mong tingnan ang mga video list, pero naka-pause ang pag-edit.';

  @override
  String get listAddToLists => 'Idagdag sa mga list';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'Pinoproseso ang pag-delete ng account mo, pero hindi ka namin ma-sign out. Subukan ulit.';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'Na-delete na ang Divine account mo, pero naka-sign in ka pa rin sa device na ito. Subukan ulit.';

  @override
  String get videoEditorLoopRepairSmoothed => 'Mas maayos na ang loop';

  @override
  String get videoEditorLoopRepairProgress => 'Inihahanay ang loop mo…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'Mas maayos na ang loop. Inalis ang $seconds s.';
  }

  @override
  String get notificationFromDivine => 'Mula sa Divine';

  @override
  String get announcementUnavailable => 'Hindi na available ang anunsyong ito.';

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
  String get creatorHighlightLabel => 'Highlight mo ngayong araw';

  @override
  String creatorHighlightCreatedToday(int count) {
    return 'Mga video na ginawa mo ngayon: $count.';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return 'Mga araw na gumawa ka ngayong linggo: $count. Tuloy lang.';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Kabuuang views sa ngayon ng mga video na pinost mo ngayong linggo: $countString.';
  }

  @override
  String get creatorHighlightTopVideo =>
      'Pinakapinanood sa mga video na pinost mo ngayong linggo';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Views sa ngayon: $countString, at dumarami pa.';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Kabuuang like sa ngayon ng mga video na pinost mo ngayong linggo: $countString.';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Kabuuang komento sa ngayon ng mga video na pinost mo ngayong linggo: $countString.';
  }

  @override
  String get creatorHighlightAnalytics => 'Tingnan ang stats mo';

  @override
  String get creatorHighlightInvite => 'Isama ang mga kaibigan mo';

  @override
  String get inviteFriendsTitle => 'Isama ang mga kaibigan mo';

  @override
  String get inviteFriendsMessageLabel => 'Ang message mo';

  @override
  String get inviteFriendsDefaultMessage =>
      'Naalala mo pa ang Vine? Balik na, at bawal na ang AI!';

  @override
  String inviteFriendsLinkNote(String url) {
    return 'Idadagdag ang link mo sa dulo: $url';
  }

  @override
  String get inviteFriendsShare => 'I-share';

  @override
  String get inviteFriendsShareFailed =>
      'Hindi ma-open ang share. Subukan ulit.';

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
      'Gawa tayo ng video nang sabay! I-open ang Divine, sumali sa room ko, at i-film ang part mo.';

  @override
  String get collabRoomJoinDmBody =>
      'Game ako! Excited na akong i-film ang part ko.';

  @override
  String get collabRoomDeclineDmBody =>
      'Hindi ako makakasama ngayon. Enjoy kayo!';

  @override
  String get collabRoomLeaveDmBody => 'Umalis na ako sa video room natin.';

  @override
  String get collabRoomStartedDmBody =>
      'Nagfi-film na tayo! I-open ang Divine at i-film ang part mo.';

  @override
  String get collabRoomPostedDmBody =>
      'Live na ang video natin! Salamat sa pagsali.';

  @override
  String get collabRoomCancelledDmBody => 'Kinansela ko ang video room natin.';

  @override
  String get collabRoomUpdatedDmBody =>
      'May nagbago sa video room natin. I-open ang Divine para makita.';

  @override
  String get collabRoomCameraMode => 'Magkasama';

  @override
  String get collabRoomTitle => 'Gawin nang sabay-sabay';

  @override
  String get collabRoomMissing => 'Wala na ang room na ito.';

  @override
  String get collabRoomYou => 'Ikaw';

  @override
  String get collabRoomHost => 'Host';

  @override
  String get collabRoomStatusInvited => 'Inimbita';

  @override
  String get collabRoomStatusJoined => 'Kasali';

  @override
  String get collabRoomStatusPartIn => 'Nandito na ang part';

  @override
  String get collabRoomStatusDeclined => 'Hindi makakasama';

  @override
  String get collabRoomStatusLeft => 'Umalis';

  @override
  String get collabRoomStatusRemoved => 'Hindi kasali ngayon';

  @override
  String get collabRoomPickLayout => 'Pumili ng layout';

  @override
  String get collabRoomStartButton => 'Simulan ang pag-film';

  @override
  String get collabRoomStartHint =>
      'Magsimula kapag may sumali na. Ang hindi pa sumasali noon ay hindi muna kasama ngayon.';

  @override
  String get collabRoomWaitingForHost =>
      'Hinihintay na simulan ng host ang pag-film.';

  @override
  String get collabRoomJoinButton => 'Sumali';

  @override
  String get collabRoomLeaveButton => 'Umalis sa room';

  @override
  String get collabRoomFilmPartButton => 'I-film ang part ko';

  @override
  String get collabRoomRefilmPartButton => 'I-film ulit';

  @override
  String get collabRoomFilmHint =>
      'Bawat isa ay nagfi-film ng sariling part. Kino-crop ito sa hugis ng cell mo.';

  @override
  String get collabRoomComposeButton => 'Pagsamahin';

  @override
  String get collabRoomComposeWaiting => 'Hinihintay ang part ng lahat.';

  @override
  String get collabRoomSoundHint =>
      'I-tap ang isang part para gamitin ang tunog nito.';

  @override
  String get collabRoomSoundSemanticLabel => 'Gamitin ang tunog ng part na ito';

  @override
  String get collabRoomRemoveMember => 'Alisin';

  @override
  String get collabRoomCancelButton => 'Kanselahin';

  @override
  String get collabRoomCancelConfirmTitle => 'Kanselahin ang video na ito?';

  @override
  String get collabRoomCancelConfirmBody => 'Magsasara ang room para sa lahat.';

  @override
  String get collabRoomPickNewLayout =>
      'May umalis. Pumili ng layout para sa mga natira.';

  @override
  String get collabRoomPickLayoutForAll =>
      'May sumali. Pumili ng layout para sa lahat.';

  @override
  String get collabRoomComposing => 'Pinagsasama…';

  @override
  String get collabRoomComposeFailed =>
      'Hindi napagsama ang video. Subukan ulit.';

  @override
  String get collabRoomPosted =>
      'Live na ang video na ito. Ang galing ninyong lahat!';

  @override
  String get collabRoomCancelled => 'Kinansela ang room na ito.';

  @override
  String get collabRoomActionFailed =>
      'Hindi ito natuloy. I-check ang connection mo at subukan ulit.';

  @override
  String get collabRoomRemovedYou => 'Hindi ka kasali ngayon.';

  @override
  String get collabRoomDeclinedYou => 'Tinanggihan mo ito.';

  @override
  String get collabRoomPartSent =>
      'Nandito na ang part mo. Pagsasamahin ng host ang lahat.';

  @override
  String get collabRoomPartTitle => 'Ang part mo';

  @override
  String get collabRoomPartRendering => 'Inihahanda ang part mo…';

  @override
  String get collabRoomPartRenderFailed => 'Hindi naihanda ang part mo.';

  @override
  String get collabRoomPartSendButton => 'Ipadala ang part ko';

  @override
  String collabRoomPartUploading(String progress) {
    return 'Ina-upload ang part mo… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'Na-upload na. Handa nang ipadala.';

  @override
  String get collabRoomInviteAgain => 'Imbitahan ulit';

  @override
  String get collabRoomLeaveConfirmTitle => 'Umalis sa room na ito?';

  @override
  String get collabRoomLeaveConfirmBody =>
      'Ang host lang ang puwedeng mag-imbita ulit sa iyo.';

  @override
  String get collabRoomPartSendFailed =>
      'Hindi naipadala ang part mo. Subukan ulit.';

  @override
  String get collabRoomLobbyTitle => 'Gumawa ng video nang sabay-sabay';

  @override
  String get collabRoomLobbyBody =>
      'Mag-imbita ng hanggang 3 kaibigan. Bawat isa ay nagfi-film ng sariling part, at magsasama-sama ito sa isang split-screen na video.';

  @override
  String get collabRoomLobbyBodyShort =>
      'Hanggang 3 kaibigan. Isang split-screen na video.';

  @override
  String get collabRoomLobbyInvite => 'Mag-imbita ng mga kaibigan';

  @override
  String get collabRoomInvitePickerTitle => 'Sino ang kasali?';

  @override
  String get collabRoomTileHosting => 'Room mo';

  @override
  String get collabRoomTileGuest => 'Room ng kaibigan';

  @override
  String collabRoomTileOwner(String name) {
    return 'Room ni $name';
  }

  @override
  String get collabRoomTileInvited => 'Inimbitahan ka';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'Nagfi-film ng mga part · $done sa $total';
  }

  @override
  String get collabRoomPhaseLobby => 'Hinihintay na may sumali';

  @override
  String get collabRoomPhaseReady => 'Handa nang mag-film';

  @override
  String get collabRoomPhaseWaitingForHost =>
      'Hinihintay na simulan ng host ang pag-film';

  @override
  String get collabRoomCreateFailed =>
      'Hindi naipadala ang mga imbitasyon. Subukan ulit.';

  @override
  String get collabRoomInviteCardTitle => 'Gawa tayo ng video nang sabay';

  @override
  String get collabRoomInviteCardBody =>
      'Sumali sa room, at bawat isa ay magfi-film ng sariling part.';

  @override
  String get collabRoomOpenButton => 'Buksan ang room';

  @override
  String get collabRoomCallMute => 'I-mute';

  @override
  String get collabRoomCallUnmute => 'I-unmute';

  @override
  String get collabRoomCallCameraOn => 'I-on ang camera';

  @override
  String get collabRoomCallCameraOff => 'I-off ang camera';

  @override
  String get collabRoomCallConnecting => 'Kinokonekta ang call mo…';

  @override
  String get collabRoomCallFailed =>
      'Hindi masimulan ang call. I-check kung puwedeng gamitin ng Divine ang mic mo.';

  @override
  String get collabRoomCallUnreachable =>
      'Hindi maabot ang iba. I-check ang connection mo at subukan ulit.';

  @override
  String get collabRoomCallJoin => 'Sumali sa call';

  @override
  String get collabRoomCallCameraFailed => 'Hindi ma-on ang camera mo.';

  @override
  String get collabRoomCallMuted => 'Naka-mute';

  @override
  String get collabRoomSwapSeatHint =>
      'I-tap ang dalawang puwesto sa layout para pagpalitin sila.';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'Palitan ang puwestong ito';

  @override
  String get collabRoomArrangementSideBySide => 'Magkatabi';

  @override
  String get collabRoomArrangementSeries => 'Sunud-sunod';

  @override
  String get collabRoomPartLengthLabel => 'Bawat part';

  @override
  String get collabRoomSwapOrderHint =>
      'I-tap ang dalawang part para pagpalitin ang pagkakasunod nila.';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'Bawat isa ay nagfi-film ng sariling part, hanggang ${seconds}s. Sunud-sunod silang ipe-play.';
  }

  @override
  String get collabRoomSeriesReadyHint =>
      'Nandito na lahat ng part. Pagsamahin na!';

  @override
  String get badgeDiscoveryTitle => 'Pinagsasama ng mga badge ang mga tao';

  @override
  String get badgeDiscoveryBody =>
      'Kahit sino ay puwedeng gumawa at magbigay ng mga badge. Ikaw ang pipili kung alin ang lalabas sa profile mo. Tingnan ang isang badge para makilala ang community nito at i-follow ang mga tao rito.';

  @override
  String get badgeDiscoveryMyBadges => 'Mga badge ko';

  @override
  String get badgeDiscoveryEmpty =>
      'Wala pang nakitang community. Hilahin pababa para subukan ulit.';

  @override
  String get badgeCommunityFollowHint =>
      'Idinadagdag ang mga video ng community sa Following feed mo. I-follow ang mga tao nang paisa-isa.';

  @override
  String get badgeOfficialLabel => 'Opisyal';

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
    return 'Alamin pa sa $website';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return 'Mga video mula sa $badgeName';
  }

  @override
  String get menuBarEdit => 'Edit';

  @override
  String get menuBarUndo => 'I-undo';

  @override
  String get menuBarRedo => 'I-redo';

  @override
  String get menuBarCut => 'I-cut';

  @override
  String get menuBarCopy => 'Kopyahin';

  @override
  String get menuBarPaste => 'I-paste';

  @override
  String get menuBarSelectAll => 'Piliin Lahat';

  @override
  String get menuBarView => 'View';

  @override
  String get menuBarVideo => 'Video';

  @override
  String get menuBarPreviousVideo => 'Nakaraang Video';

  @override
  String get menuBarNextVideo => 'Susunod na Video';

  @override
  String get menuBarPlayPause => 'I-play/I-pause';

  @override
  String get menuBarMute => 'I-mute';

  @override
  String get menuBarUnmute => 'I-unmute';

  @override
  String get menuBarWindow => 'Window';

  @override
  String get menuBarHelp => 'Tulong';

  @override
  String get emailConfirmationTitle => 'I-confirm ang email mo';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return 'Nagpadala kami ng link sa $email. I-tap ito para ma-unlock ang mga mensahe at siguradong makakabalik ka lagi sa account mo.';
  }

  @override
  String get emailConfirmationResendButton => 'Ipadala ulit ang email';

  @override
  String emailConfirmationNotice(String email) {
    return 'Pasok ka na! Tingnan ang $email para i-confirm ang account mo.';
  }

  @override
  String get emailConfirmationResendSent =>
      'Na-request na ang confirmation. Tingnan ang inbox mo.';

  @override
  String get emailConfirmationResendFailed =>
      'Hindi namin naipadala. Subukan ulit mamaya.';

  @override
  String get emailConfirmationMessagesTitle =>
      'I-confirm ang email mo para makapagsimulang mag-message';

  @override
  String emailConfirmationMessagesBody(String email) {
    return 'I-tap ang link na pinadala namin sa $email. Tapos, sa\'yo na ang mga mensahe.';
  }

  @override
  String get emailConfirmationCheckInbox =>
      'Hanapin ang confirmation link sa inbox mo.';

  @override
  String get emailConfirmationDone =>
      'Na-confirm na ang email. Naka-unlock na ang mga mensahe.';

  @override
  String get emailConfirmationLinkConfirmed => 'Na-confirm na ang email.';

  @override
  String get emailConfirmationAddEmailTitle => 'Magdagdag ng email';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      'Walang email ang account mo ngayon. Magdagdag ka ng isa para lagi kang makakabalik.';

  @override
  String get emailConfirmationAddEmailButton => 'Magdagdag ng email';

  @override
  String get emailConfirmationSendBlocked =>
      'I-confirm ang email mo para makapagpadala ng mga mensahe.';

  @override
  String get emailConfirmationCapReached =>
      'Iyan na ang limit kada oras para sa mga bagong account. I-confirm ang email mo para matanggal ito.';

  @override
  String get findPeopleTitle => 'Maghanap ng mga tao';

  @override
  String get findPeopleDescription =>
      'Sundan ang mga aktibong creator at naibalik na archive ng Vine.';

  @override
  String get findPeopleSuggested => 'Iminungkahi para sa iyo';

  @override
  String get findPeopleArchive => 'Naibalik na archive ng Vine';

  @override
  String get findPeopleEmpty =>
      'Wala nang mungkahi ngayon. Subukang maghanap ng isang tao.';

  @override
  String get findPeopleDismiss => 'Alisin ang mungkahi';

  @override
  String get findPeopleLoadMore => 'Mag-load pa';

  @override
  String get findPeopleContinueWatching => 'Magpatuloy sa panonood';

  @override
  String get settingsSearchHint => 'Maghanap sa mga setting';

  @override
  String get settingsSearchNoResults =>
      'Walang nahanap na setting. Subukan ang ibang salita.';

  @override
  String get settingsSearchTextSizeKeywords =>
      'laki ng font zoom palakihin paliitin mas malaking letra accessibility';

  @override
  String get settingsSearchAppearanceKeywords =>
      'tema madilim na mode maliwanag na mode mga kulay';

  @override
  String get libraryBackupTitle => 'Backup ng library';

  @override
  String get settingsStorageBackupDescription =>
      'Ilipat ang mga clip at draft mo sa ibang device. Kasama nilang lilipat ang content credentials nila.';

  @override
  String get settingsStorageBackupButton => 'Mag-back up o mag-restore';

  @override
  String get libraryBackupIntro =>
      'I-save ang mga clip at draft mo sa iisang file, tapos i-restore ito sa ibang device. Mananatili ang content credentials sa mga clip mo.';

  @override
  String get libraryBackupEncryptionNote =>
      'Naka-encrypt ang file. Ang account mo lang ang makakapagbukas nito.';

  @override
  String get libraryBackupBackUpButton => 'I-back up ang library';

  @override
  String get libraryBackupRestoreButton => 'I-restore mula sa backup';

  @override
  String get libraryBackupPreparing => 'Inihahanda ang library mo…';

  @override
  String get libraryBackupWriting => 'Sine-save ang backup…';

  @override
  String get libraryBackupReading => 'Binubuksan ang backup…';

  @override
  String get libraryBackupRestoring => 'Nire-restore ang library…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done sa $total';
  }

  @override
  String get libraryBackupKeepOpen =>
      'Panatilihing bukas ang Divine hanggang matapos.';

  @override
  String get libraryBackupSavedTitle => 'Na-save ang backup';

  @override
  String get libraryBackupRestoredTitle => 'Na-restore ang library';

  @override
  String get libraryBackupSizeLabel => 'Laki';

  @override
  String get libraryBackupLeftOutTitle => 'May mga clip na hindi isasama';

  @override
  String get libraryBackupLeftOutIntro =>
      'Mga clip lang na may content credentials at mga draft na may content credentials ang lahat ng clip ang laman ng backup, para patunay pa rin ang lahat ng na-restore na kinunan ito gamit ang Divine. Hindi maisasama ang mga ito:';

  @override
  String get libraryBackupLeftOutLabel => 'Mga clip na hindi isinama';

  @override
  String get libraryBackupBackUpRestButton => 'I-back up ang natitira';

  @override
  String get libraryBackupNothingLeft => 'Wala pang puwedeng isama sa backup.';

  @override
  String get libraryBackupLeftOutMissingFootage =>
      'Wala na sa device na ito ang video file nito.';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      'Hindi pa maidagdag ngayon ang content credentials nito, baka dahil offline ka. Mag-back up ulit mamaya para maisama ito.';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'Hindi makakapagdagdag ng content credentials ang bersyong ito ng Divine.';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'Gawa sa mga litrato ang mga stop-motion clip, at hindi puwedeng magdala ng content credentials ang mga iyon.';

  @override
  String get libraryBackupLeftOutNoProof =>
      'Wala itong content credentials, at hindi na ito madadagdagan ng Divine.';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'Hindi kinukumpirma ng content credentials nito na kinunan ito gamit ang Divine.';

  @override
  String get libraryBackupLeftOutDraftsLabel => 'Mga draft na hindi isinama';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'Wala na sa device na ito ang isa sa mga clip nito.';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'Hindi pa maidagdag ngayon ang content credentials sa isa sa mga clip nito, baka dahil offline ka. Mag-back up ulit mamaya para maisama ito.';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'Walang content credentials ang isa sa mga clip nito, at hindi na ito madadagdagan ng Divine.';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'Hindi kinukumpirma ng content credentials ng isa sa mga clip nito na kinunan ito gamit ang Divine.';

  @override
  String get libraryBackupAlreadyHereLabel => 'Nasa device na ito na';

  @override
  String get libraryBackupUnreadableLabel => 'Nilaktawan, hindi mabasa';

  @override
  String get libraryBackupUnprovenLabel =>
      'Nilaktawan, walang valid na content credentials';

  @override
  String get libraryBackupDoneButton => 'Tapos na';

  @override
  String get libraryBackupUnavailable =>
      'Hindi pa handa ang account mo. Subukan ulit maya-maya.';

  @override
  String get libraryBackupNothingToBackUp => 'Wala pang maba-back up.';

  @override
  String get libraryBackupSignerFailed =>
      'Hindi maabot ang key ng account mo. Tingnan ang koneksyon mo at subukan ulit.';

  @override
  String get libraryBackupCheckUnavailable =>
      'Hindi masuri ang content credentials. Kumonekta sa internet at subukan ulit.';

  @override
  String get libraryBackupWrongAccount =>
      'Para sa ibang account ang backup na ito. Mag-sign in gamit ang account na iyon para i-restore ito.';

  @override
  String get libraryBackupNotABackup => 'Hindi Divine backup ang file na ito.';

  @override
  String get libraryBackupNewerVersion =>
      'Galing ang backup na ito sa mas bagong bersyon ng Divine. I-update ang app at subukan ulit.';

  @override
  String get libraryBackupDamaged =>
      'Sira ang backup na ito. Walang na-restore.';

  @override
  String get libraryBackupStorageFailed =>
      'Hindi mabasa o maisulat ang file. Tingnan kung may sapat na space at subukan ulit.';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'Pinamamahalaan ang mga setting ng NSFW content sa divine.video.';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'Ang video na ito ay may limitasyon sa edad. Pamahalaan ang mga setting ng pang-adultong content sa divine.video.';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' Walang toleransiya ang Divine sa hindi katanggap-tanggap na content o mapang-abusong user.';

  @override
  String get cameraTipsOpenLabel => 'Mga tip na 6 segundo';

  @override
  String get cameraTipsSheetTitle => 'Mga Tip na 6 Segundo';

  @override
  String get cameraTipsAttribution => 'Mga tutorial mula kay @howtodivine';

  @override
  String get cameraTipsRecommendedSection => 'Para sa tool na ito';

  @override
  String get cameraTipsMoreSection => 'Higit pang 6-segundong tip';

  @override
  String get cameraTipsAllSection => 'Manood ng 6-segundong tutorial';

  @override
  String get cameraTipsLoadErrorTitle => 'Hindi ma-load ang mga video tutorial';

  @override
  String get cameraTipsLoadErrorRetry => 'Subukan ulit';

  @override
  String get cameraTipsEmptyMessage =>
      'Bumalik muli para sa mga bagong 6-segundong tutorial mula kay @howtodivine.';

  @override
  String get cameraTipsPlayVideoLabel => 'I-play ang tutorial';

  @override
  String get cameraTipsPauseVideoLabel => 'I-pause ang tutorial';

  @override
  String get cameraTipsClosePlayerLabel => 'Isara ang tutorial player';

  @override
  String get cameraTipsFullscreenLabel =>
      'Panoorin ang tutorial nang full screen';

  @override
  String get cameraTipsExitFullscreenLabel => 'Lumabas sa full screen';

  @override
  String get cameraTipsLoadingLabel => 'Nilo-load ang mga tutorial';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return 'Musika: $work ni $author';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'Gumawa';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$author sa $source';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'Lisensya';

  @override
  String get cameraTipsCreditEdited => 'Inedit para sa tutorial na ito';

  @override
  String get cameraTipsVideoUnavailable => 'Hindi available ang preview ngayon';

  @override
  String get cameraTipsQuickTipCapture =>
      'I-tap o pindutin nang matagal ang shutter para mag-shoot ng clip hanggang 6 segundo, saka ayusin sa editor.';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'I-tap ang shutter para kumuha ng isang frame bawat pindot at gumawa ng umiikot na animation.';

  @override
  String get cameraTipsQuickTipTogether =>
      'Mag-imbita ng mga kaibigan para mag-film ng split-screen na 6-segundong loop nang sabay.';

  @override
  String get cameraTipsQuickTipClassic =>
      'I-tap at hawakan kahit saan sa parisukat na preview para sa mabilisang 6-segundong loop.';

  @override
  String get cameraTipsQuickTipUpload =>
      'Kinukunan sa loob ng app ang bawat Divine video para manatiling gawa ng tao ang feed.';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'Mag-trim ng clip, magdagdag ng tunog, gumuhit, o maglagay ng sticker — ligtas ang draft mo habang nag-e-explore.';

  @override
  String get cameraTipsQuickTipEditorText =>
      'I-style ang mga text overlay at i-drag ang mga ito kahit saan sa frame mo.';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      'Gumuhit direkta sa video mo, mag-highlight ng eksena, o takpan ang mga bahaging gusto mong itago.';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'Magdagdag ng mention, prompt, o reply sticker para makisali ang iba sa loop mo.';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      'Magpatong ng musika, sariling tunog, o voice-over at itugma ang tiyempo sa mga clip mo.';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'Ayusin ang mga clip sa split-screen layout o ihiwalay ang mga clip bilang lumulutang na overlay.';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'Pagsamahin ang mga visual effect, filter, o kulay para bigyan ng sariling istilo ang loop mo.';

  @override
  String get videoRecorderShutterHintCapture => 'I-tap o hawakan para mag-film';

  @override
  String get videoRecorderShutterHintStopMotion => 'I-tap para kumuha ng frame';

  @override
  String get videoRecorderShutterHintClassic =>
      'I-tap at hawakan kahit saan para mag-film';

  @override
  String get walletTitle => 'Wallet';

  @override
  String get walletSettingsSubtitle => 'Cashu ecash at mga Zap';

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
  String get walletDisabledMessage =>
      'Hindi available ang wallet para sa account na ito.';

  @override
  String get walletApprovalNeededTitle => 'Aprubahan ang setup ng wallet';

  @override
  String get walletApprovalNeededBody =>
      'Kailangan ng pahintulot ng iyong signer para i-setup ang iyong Cashu wallet.';

  @override
  String get walletApprovalNeededAction => 'Subukan muli';

  @override
  String get walletPendingRecoveryNotice =>
      'Sinusuri ang nakaraang bayad sa background. I-refresh kung mukhang kulang ang balanse mo.';

  @override
  String get walletRefreshTooltip => 'I-refresh ang wallet';

  @override
  String get walletDepositAction => 'Magdeposito';

  @override
  String get walletWithdrawAction => 'Mag-withdraw';

  @override
  String get walletReceiveTokenAction => 'Tumanggap ng token';

  @override
  String get walletSendTokenAction => 'Magpadala ng token';

  @override
  String get walletDepositTitle => 'Magdeposito sa Lightning';

  @override
  String get walletAmountSatsLabel => 'Halaga (sats)';

  @override
  String get walletCreateInvoiceAction => 'Gumawa ng invoice';

  @override
  String get walletInvoiceReadyTitle => 'Lightning invoice';

  @override
  String get walletCopyInvoiceAction => 'Kopyahin ang invoice';

  @override
  String get walletInvoiceCopied => 'Nakopya ang invoice sa clipboard';

  @override
  String get walletCheckPaymentAction => 'Suriin ang bayad';

  @override
  String get walletDismissAction => 'Isara';

  @override
  String get walletWithdrawTitle => 'Magbayad ng Lightning invoice';

  @override
  String get walletInvoiceInputLabel => 'BOLT11 invoice';

  @override
  String get walletPayInvoiceAction => 'Bayaran ang invoice';

  @override
  String get walletReceiveTokenTitle => 'I-redeem ang Cashu token';

  @override
  String get walletTokenInputLabel => 'Cashu token (cashuB...)';

  @override
  String get walletRedeemAction => 'I-redeem';

  @override
  String get walletSendTokenTitle => 'Gumawa ng Cashu token';

  @override
  String get walletExportTokenAction => 'Gumawa ng token';

  @override
  String get walletExportedTokenTitle => 'Handa na ang Cashu token';

  @override
  String get walletCopyTokenAction => 'Kopyahin ang token';

  @override
  String get walletTokenCopied => 'Nakopya ang token sa clipboard';

  @override
  String get walletLightningAddressCopied => 'Nakopya ang Lightning address';

  @override
  String get walletMintsSectionTitle => 'Mga Mint';

  @override
  String get walletNoMintsConfigured => 'Wala pang naka-configure na mint.';

  @override
  String get walletAddMintAction => 'Magdagdag ng mint';

  @override
  String get walletAddMintTitle => 'Magdagdag ng Cashu mint';

  @override
  String get walletMintUrlLabel => 'URL ng mint';

  @override
  String get walletHistorySectionTitle => 'Kamakailang aktibidad';

  @override
  String get walletHistoryEmpty => 'Wala pang aktibidad sa wallet.';

  @override
  String get walletHistoryReceived => 'Natanggap';

  @override
  String get walletHistorySent => 'Ipinadala';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nagdagdag ng $count sats sa iyong wallet',
      one: 'Nagdagdag ng $count sat sa iyong wallet',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'Hindi pa nababayaran ang invoice. Bayaran ito at suriin muli.';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Na-redeem ang $count sats',
      one: 'Na-redeem ang $count sat',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nakagawa ng $count sats na token',
      one: 'Nakagawa ng $count sat na token',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nabayaran ang $count sats',
      one: 'Nabayaran ang $count sat',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending =>
      'Naghihintay ng kumpirmasyon ang bayad.';

  @override
  String get walletFeedbackWithdrawUncertain =>
      'Hindi tiyak ang status ng bayad — maaaring nasa proseso pa ang pondo. I-refresh muna ang wallet bago subukan muli.';

  @override
  String get walletFeedbackMintAdded => 'Naidagdag ang mint';

  @override
  String get walletPaymentInsufficientBalance =>
      'Kulang ang sats para sa halaga at mga bayarin.';

  @override
  String get zapRecipientWalletUnavailable =>
      'Hindi makakatanggap ng Zaps ang taong ito.';

  @override
  String get walletGenericError => 'Nabigo ang operasyon sa wallet';

  @override
  String get walletNotReadyError =>
      'Hindi pa handa ang wallet. Buksan ang Wallet sa Mga Setting para tapusin ang setup.';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return 'Mag-Zap kay $recipient';
  }

  @override
  String get zapSheetTitleFallback => 'Magpadala ng Zap';

  @override
  String get zapCustomAmountLabel => 'Custom na halaga (sats)';

  @override
  String get zapCommentLabel => 'Tala (maaaring makita ng publiko)';

  @override
  String zapSendButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mag-Zap ng $count sats',
      one: 'Mag-Zap ng $count sat',
    );
    return '$_temp0';
  }

  @override
  String get zapInsufficientBalance =>
      'Kulang ang balanse. Magdeposito ng sats sa Lightning para magpatuloy.';

  @override
  String get zapAddSatsAction => 'Magdagdag ng sats sa Lightning';

  @override
  String get zapSendingLabel => 'Nagpapadala ng Zap...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nag-Zap ng $count sats',
      one: 'Nag-Zap ng $count sat',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Naghihintay ng kumpirmasyon ang Zap';

  @override
  String get zapUncertainTitle => 'Hindi tiyak ang status ng Zap';

  @override
  String get zapUncertainBody =>
      'Maaaring nasa proseso pa ang bayad na ito. Huwag basta subukan muli — i-refresh muna ang iyong wallet.';

  @override
  String get zapFailedTitle => 'Nabigo ang Zap';

  @override
  String get zapDoneAction => 'Tapos na';

  @override
  String get zapRetryAction => 'Subukan muli';

  @override
  String get zapCancelAction => 'Kanselahin';

  @override
  String get walletPaymentSendingDisabled =>
      'Naka-disable ang pagpapadala ng Zaps para sa account na ito.';

  @override
  String get walletPaymentInvalidInput =>
      'Pakitingnan ang invoice o token at subukang muli.';

  @override
  String get walletDeleteAccountBlockedTitle =>
      'Ilipat muna ang pondo ng iyong wallet';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'May natitira pang ecash sats sa iyong wallet. I-withdraw o i-export muna ang iyong balanse bago burahin ang account na ito — hindi na maibabalik ang naburang signing keys.';

  @override
  String get walletDeleteAccountBlockedPending =>
      'May bayad sa wallet na tinatapos pa sa background. Buksan ang iyong wallet at i-refresh hanggang matapos bago burahin ang account na ito.';

  @override
  String get walletDeleteAccountBlockedExport =>
      'May na-export kang Cashu token na hindi pa nakukuha. Tingnan ang status nito o bawiin muna bago burahin ang account na ito.';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'May lokal na wallet file sa device na ito, ngunit hindi mabasa ang encryption key nito. Suriin muna ang iyong wallet bago burahin ang account na ito.';

  @override
  String get walletOpenWalletAction => 'Buksan ang Wallet';

  @override
  String get walletCustodyDisclosure =>
      'Ang mga balanse ng ecash ay hawak ng iyong Cashu mint, hindi ng Divine. Hindi maibabalik ng Divine ang pondo kung magsara o huminto ang isang mint sa pagtanggap ng mga token.';

  @override
  String get walletWithdrawOnlyNotice =>
      'Naka-disable ang pagpapadala ng Zaps at bagong deposito para sa account na ito. Maaari mo pa ring i-withdraw o i-export ang natitira mong balanse.';

  @override
  String get walletTakeBackTokenAction => 'Bawiin';

  @override
  String get walletReviewPaymentAction => 'Suriin ang bayad';

  @override
  String get walletReviewTokenAction => 'Suriin ang token';

  @override
  String get walletPreviewAmountLabel => 'Halaga';

  @override
  String get walletWithdrawFeeReserveLabel => 'Max na reserbang bayarin';

  @override
  String get walletPreviewMintLabel => 'Mint';

  @override
  String get walletEditInputAction => 'I-edit';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'Ang token na ito ay mula sa hindi pamilyar na mint ($mintHost). Mag-redeem lamang ng mga token mula sa mga mint na pinagkakatiwalaan mo.';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'May aktibo kang Lightning deposit invoice na hindi pa nag-e-expire. Buksan ang iyong wallet at tingnan ang bayad bago burahin ang account na ito.';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'May natitira pang $count sats sa iyong wallet. I-withdraw o i-export muna ang balanse mo bago burahin ang account na ito — hindi na maibabalik ang naburang signing keys.',
      one:
          'May natitira pang $count sat sa iyong wallet. I-withdraw o i-export muna ang balanse mo bago burahin ang account na ito — hindi na maibabalik ang naburang signing keys.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'Burahin pa rin';

  @override
  String get walletDeleteAccountForfeitTitle =>
      'Permanenteng mawala ang pondo sa wallet?';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'Permanenteng binubura ng pagbura sa account na ito ang signing keys nito. Ang anumang natitirang ecash balanse o nakabinbing bayad ay mawawala nang tuluyan at hindi maibabalik ng Divine.';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Permanenteng binubura ng pagbura sa account na ito ang signing keys nito. Ang natitira mong $count sats ay mawawala nang tuluyan at hindi maibabalik ng Divine.',
      one:
          'Permanenteng binubura ng pagbura sa account na ito ang signing keys nito. Ang natitira mong $count sat ay mawawala nang tuluyan at hindi maibabalik ng Divine.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction =>
      'Burahin at mawala ang pondo';

  @override
  String get yearInReviewTitle => '2026 sa Mga Loop';

  @override
  String get yearInReviewUnavailable => 'Hindi available ang buod mo.';

  @override
  String yearInReviewThrough(String date) {
    return 'Hanggang $date';
  }

  @override
  String get yearInReviewIncludeStats => 'Ipakita ang stats ko';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Ang $countString video ko na may pinakamaraming likes';
  }

  @override
  String get yearInReviewTagline => 'Kita tayo sa susunod na loop.';

  @override
  String get yearInReviewPreview => 'Gawin ang buod ko';

  @override
  String get yearInReviewSharePost => 'I-share ang post';

  @override
  String get yearInReviewPublicPost =>
      'Puwedeng panoorin at i-share ng kahit sino ang post na ito.';

  @override
  String get yearInReviewPost => 'I-post sa Divine';

  @override
  String get yearInReviewCommunity => 'Ang taon ng Divine sa mga loop';

  @override
  String get yearInReviewPosts => 'Mga video na pinost ko';

  @override
  String yearInReviewApproximateValue(String count) {
    return '≈$count';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return 'Mga taong nanood mula $date';
  }

  @override
  String get yearInReviewClipsUnavailable =>
      'May ilang video na hindi available kaya hindi naisama sa buod.';

  @override
  String get watchHistoryTitle => 'History ng panonood';

  @override
  String get watchHistorySettingsSubtitle =>
      'Mga video na pinanood mo sa device na ito';

  @override
  String get watchHistoryEmptyTitle => 'Wala pang napanood';

  @override
  String get watchHistoryEmptyMessage =>
      'Lalabas dito ang mga video na pinapanood mo para mahanap mo ulit.';

  @override
  String get watchHistoryClearLabel => 'I-clear ang history ng panonood';

  @override
  String get watchHistoryClearConfirmTitle =>
      'I-clear ang history ng panonood mo?';

  @override
  String get watchHistoryClearConfirmMessage =>
      'Mabubura ito sa device na ito at hindi na maibabalik. Puwedeng lumabas ulit sa mga feed mo ang mga video na napanood mo na.';

  @override
  String get watchHistoryClearConfirmButton => 'I-clear';

  @override
  String get watchHistoryClearFailed =>
      'Hindi ma-clear ang history ng panonood mo. Subukan ulit.';

  @override
  String get desktopRailActivity => 'Activity';

  @override
  String get desktopRailLibrary => 'Library';

  @override
  String get desktopRailCreate => 'Gumawa';

  @override
  String get desktopToggleAutoAdvance => 'Auto advance';

  @override
  String get desktopToggleReactions => 'Reactions';

  @override
  String get desktopAboutMadeWith => 'Kasamang gumawa';

  @override
  String get desktopProvenanceVerified => 'Beripikado';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'Kinunan sa Divine camera at nilagdaan sa device.';

  @override
  String get desktopProvenanceHowWeVerify => 'Paano kami nagbeberipika';

  @override
  String get desktopMenuComment => 'Magkomento';

  @override
  String get desktopCopyLink => 'Kopyahin ang link';

  @override
  String get desktopShareTitle => 'I-share ang loop';

  @override
  String get desktopShareSendTo => 'Ipadala kay';

  @override
  String get desktopShareSaveToLibrary => 'I-save sa Library';

  @override
  String get desktopShareEscToClose => 'Esc para isara';

  @override
  String get desktopCreatorLatestLoops => 'Pinakabagong loops';

  @override
  String get desktopCreatorOpenProfile => 'Buksan ang profile';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return 'Sinusundan ni $name';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return 'Sinusundan nina $first at $second';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return 'Sinusundan nina $first, $second at $count pa';
  }

  @override
  String get profileConfirmedBadgeTitle => 'Kumpirmadong profile';

  @override
  String get profileConfirmedBadgeSemanticHint =>
      'Tingnan kung paano nakumpirma ang profile na ito';

  @override
  String get profileConfirmedSheetSubtitle =>
      'Nakumpirma ng profile na ito ang kontrol sa mga account sa ibaba.';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'Kinukumpirma ng Divine Confirmation ang kontrol sa mga naka-link na account, hindi ang legal na pagkakakilanlan.';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return 'Buksan ang $platform profile para sa $identity';
  }

  @override
  String get profileLinkedAccountsHeading => 'Mga naka-link na account';
}
