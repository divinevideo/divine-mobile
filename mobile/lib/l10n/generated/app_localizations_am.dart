// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Amharic (`am`).
class AppLocalizationsAm extends AppLocalizations {
  AppLocalizationsAm([String locale = 'am']) : super(locale);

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
  String get homeNewCreator => 'አዲስ ፈጣሪ';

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
    return 'ይህን መልዕክት ለመክፈት ወደ $account ይቀየር?';
  }

  @override
  String get notificationSettingsDirectMessages => 'የግል መልዕክቶች';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      'የላኪውን ስም ወይም መልዕክቱን ሳያሳዩ የግል ማሳወቂያ ያሳዩ።';

  @override
  String get dmNotificationMessageUnavailable => 'ይህ መልዕክት አይገኝም።';

  @override
  String get devOptionsClipRecovery => 'የክሊፕ መልሶ ማግኛ';

  @override
  String get devOptionsClipRecoveryDescription =>
      'በሌላ መለያ ስር የተቀመጡ ቀረጻዎችን እና ማንኛውም ግቤት የማይጠቅሳቸውን የቪዲዮ ፋይሎችን ያገኛል።';

  @override
  String get devOptionsClipRecoveryScan => 'ቃኝ';

  @override
  String get devOptionsClipRecoveryFailure => 'የክሊፕ መልሶ ማግኘት አልተሳካም';

  @override
  String devOptionsClipRecoveryVisible(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips ክሊፖች',
      one: '$clips ክሊፕ',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts ረቂቆች',
      one: '$drafts ረቂቅ',
    );
    return 'አሁን የሚታዩ፦ $_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts => 'በሌሎች መለያዎች ስር የተደበቁ';

  @override
  String devOptionsClipRecoveryCounts(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips ክሊፖች',
      one: '$clips ክሊፕ',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts ረቂቆች',
      one: '$drafts ረቂቅ',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'ወደዚህ መለያ አዛውር';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return 'ያልተጠቀሱ ፋይሎች፦ $count ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => 'በቤተ-መጻሕፍት ውስጥ መልሶ ገንባ';

  @override
  String get devOptionsClipRecoveryEmpty => 'መልሶ የሚገኝ ነገር የለም';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ክሊፖች ተመልሰዋል',
      one: '$count ክሊፕ ተመልሷል',
    );
    return '$_temp0';
  }

  @override
  String get devOptionsClipRecoveryCopied => 'የመልሶ ማግኛ ሪፖርት ተቀድቷል';

  @override
  String get devOptionsStorageFootprint => 'የማከማቻ አጠቃቀም';

  @override
  String get devOptionsStorageFootprintDescription =>
      'መተግበሪያው የሚጽፍበት እያንዳንዱ አቃፊ። መሸጎጫን ማጽዳት ከዚህ ውስጥ የተወሰነውን ብቻ ነው የሚለቀው።';

  @override
  String get devOptionsStorageFootprintMeasure => 'ለካ';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return 'ጠቅላላ፦ $size';
  }

  @override
  String get devOptionsStorageFootprintCopied => 'የማከማቻ ሪፖርት ተቀድቷል';

  @override
  String get devOptionsStorageFootprintFailure => 'ማከማቻውን መለካት አልተቻለም';

  @override
  String get feedTuningMoreLabel => 'እንደዚህ ያሉ ተጨማሪ';

  @override
  String get feedTuningLessLabel => 'እንደዚህ ያሉ ያነሱ';

  @override
  String get feedTuningUndo => 'መልስ';

  @override
  String get dmMessageBubbleVideoReplyHint => 'የተጠቀሰውን ቪዲዮ ክፈት';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => 'ቅንብሮች';

  @override
  String get settingsSecureAccount => 'የመለያዎን ደህንነት ይጠብቁ';

  @override
  String get settingsSessionExpired => 'ክፍለ ጊዜው አልፎበታል።';

  @override
  String get settingsSessionExpiredSubtitle => 'ሙሉ መዳረሻን ለመመለስ እንደገና ይግቡ';

  @override
  String get settingsAccountRestoreFailed => 'የመለያ መመለስ አልተሳካም';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'በዚህ መሣሪያ ላይ ያንን መለያ መክፈት አልቻልንም። እንደገና ወደ እሱ መግባት ማለት አሁን ካሉበት መለያ መውጣት ማለት ነው።';

  @override
  String get settingsCreatorAnalytics => 'የፈጣሪ ትንታኔ';

  @override
  String get settingsSupportCenter => 'የድጋፍ ማዕከል';

  @override
  String get settingsNotifications => 'ማሳወቂያዎች';

  @override
  String get settingsBlueskyPublishing => 'Bluesky ማተም';

  @override
  String get settingsBlueskyPublishingSubtitle => 'ወደ Bluesky መለጠፍን ያስተዳድሩ';

  @override
  String get settingsNostrSettings => 'Nostr ቅንብሮች';

  @override
  String get settingsIntegratedApps => 'የተዋሃዱ መተግበሪያዎች';

  @override
  String get settingsIntegratedAppsSubtitle =>
      'በDivine ውስጥ የሚሰሩ የጸደቁ የሶስተኛ ወገን መተግበሪያዎች';

  @override
  String get settingsExperimentalFeatures => 'የሙከራ ባህሪያት';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      'ሊያደናቅፉ የሚችሉ ለውጦች - ለማወቅ ከፈለጉ ይሞክሩት።';

  @override
  String get settingsLegal => 'ህጋዊ';

  @override
  String get settingsIntegrationPermissions => 'የውህደት ፈቃዶች';

  @override
  String get settingsIntegrationPermissionsSubtitle =>
      'የሚታወሱ የውህደት ማጽደቆችን ይገምግሙ እና ይሽሩ';

  @override
  String settingsVersion(String version) {
    return 'ስሪት $version';
  }

  @override
  String get settingsVersionEmpty => 'ሥሪት';

  @override
  String get settingsDeveloperModeAlreadyEnabled => 'የገንቢ ሁነታ አስቀድሞ ነቅቷል።';

  @override
  String get settingsDeveloperModeEnabled => 'የገንቢ ሁነታ ነቅቷል!';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    return '$count የገንቢ ሁነታን ለማንቃት ተጨማሪ መታ ማድረግ';
  }

  @override
  String get settingsShareDivine => 'Divineን ከጓደኞችዎ ጋር ያጋሩ';

  @override
  String get settingsSwitchAccount => 'መለያ ቀይር';

  @override
  String get settingsAddAnotherAccount => 'ሌላ መለያ ያክሉ';

  @override
  String get settingsAccountSwitchFailed =>
      'መለያዎችን መቀየር አልተቻለም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get settingsUnsavedDraftsTitle => 'ያልተቀመጡ ረቂቆች';

  @override
  String get settingsUploadInProgressTitle => 'ስቀላ በሂደት ላይ';

  @override
  String settingsUploadInProgressMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ቪዲዮዎች',
      one: 'ቪዲዮ',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ናቸው',
      one: 'ነው',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ቪዲዮዎችህ እንደ ረቂቆች',
      one: 'ቪዲዮህ እንደ ረቂቅ',
    );
    return 'አሁንም $count $_temp0 በመስቀል ላይ $_temp1። አካውንት መቀየር ስቀላውን ያቆማል — $_temp2 በዚህ አካውንት ውስጥ ይቀራሉ።';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ረቂቆች',
      one: 'ረቂቅ',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ረቂቆቹ',
      one: 'ረቂቁ',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ልታትማቸው ወይም ልትመለከታቸው',
      one: 'ልታትመው ወይም ልትመለከተው',
    );
    return 'ያልተቀመጡ $count $_temp0 አሉህ። አካውንት ስትቀይር $_temp1 ይቀመጣሉ፣ ግን መጀመሪያ $_temp2 ትችላለህ።';
  }

  @override
  String get settingsCancel => 'ተወው';

  @override
  String get settingsSwitchAnyway => 'ለማንኛውም ቀይር';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'የዚያ መለያ ክፍለ ጊዜ አብቅቷል። እንደገና ወደ እሱ መግባት ማለት አሁን ካሉበት መለያ መውጣት ማለት ነው።';

  @override
  String get settingsAppVersionLabel => 'የመተግበሪያ ስሪት';

  @override
  String get settingsAppLanguage => 'የመተግበሪያ ቋንቋ';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (የመሣሪያ ነባሪ)';
  }

  @override
  String get settingsAppLanguageTitle => 'የመተግበሪያ ቋንቋ';

  @override
  String get settingsAppLanguageDescription => 'የመተግበሪያውን በይነገጽ ቋንቋ ምረጥ';

  @override
  String get settingsAppLanguageUseDeviceLanguage => 'የመሣሪያውን ቋንቋ ተጠቀም';

  @override
  String get settingsGeneralTitle => 'አጠቃላይ ቅንብሮች';

  @override
  String get settingsContentSafetyTitle => 'ይዘት እና ደህንነት';

  @override
  String get settingsPrivacySubtitle => 'የትኞቹን የአጠቃቀም ውሂብ እንደሚያጋሩ ይምረጡ';

  @override
  String get privacySettingsAnalyticsSection => 'ትንታኔ';

  @override
  String get privacySettingsShareUsage => 'የአጠቃቀም ውሂብ ያጋሩ';

  @override
  String get privacySettingsShareUsageSubtitle =>
      'ሰዎች በእውነት ምን እንደሚጠቀሙ እንድናይ ይረዳናል። ካጠፉት በዚህ መሣሪያ ላይ የተሰለፈው ውሂብ ይሰረዛል። ስህተቶችን ለማስተካከል የብልሽት ሪፖርቶች አሁንም ይላካሉ።';

  @override
  String get privacySettingsSaveFailed =>
      'ይህን ማስቀመጥ አልቻልንም። የአጠቃቀም መረጃ ለጊዜው ጠፍቶ ይቆያል።';

  @override
  String get privacySettingsMessagesSection => 'መልእክቶች';

  @override
  String get privacySettingsTypingIndicators => 'የመተየብ አመልካቾች';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      'አንድ ሰው ወደ እርስዎ ሲተይብ ይመልከቱ። ዝማኔ Divine ይህን እንዲያጋራ ሲፈቅድ፣ እርስዎ ሲተይቡም እነሱ ያያሉ።';

  @override
  String get privacySettingsTypingSaveFailed =>
      'ይህን ማስቀመጥ አልቻልንም። የመተየብ አመልካቾች እንደነበሩ ይቆያሉ።';

  @override
  String get generalSettingsSectionIntegrations => 'ውህደቶች';

  @override
  String get generalSettingsSectionViewing => 'ማየት';

  @override
  String get generalSettingsSectionCreating => 'መፍጠር';

  @override
  String get generalSettingsSectionApp => 'መተግበሪያ';

  @override
  String get appearanceSettingsTitle => 'መልክ';

  @override
  String get appearanceSettingsSubtitle =>
      'Divine በዚህ መሣሪያ ላይ እንዴት እንደሚታይ ይምረጡ';

  @override
  String get appearanceSettingsSystem => 'የሥርዓት ነባሪ';

  @override
  String get appearanceSettingsLight => 'ብሩህ';

  @override
  String get appearanceSettingsDark => 'ጨለማ';

  @override
  String get appearanceSettingsTextSize => 'የጽሑፍ መጠን';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle =>
      'በመሣሪያዎ ላይ የተቀመጠውን የጽሑፍ መጠን ይከተላል';

  @override
  String get appearanceSettingsTextSizeSmall => 'ትንሽ';

  @override
  String get appearanceSettingsTextSizeMedium => 'መካከለኛ';

  @override
  String get appearanceSettingsTextSizeLarge => 'ትልቅ';

  @override
  String get appearanceSettingsTextSizeExtraLarge => 'በጣም ትልቅ';

  @override
  String get generalSettingsClosedCaptions => 'የተዘጉ መግለጫዎች';

  @override
  String get generalSettingsClosedCaptionsSubtitle => 'ቪዲዮዎች መግለጫዎችን ሲያካትቱ አሳይ';

  @override
  String get generalSettingsVideoShapeSquareOnly => 'ካሬ ቪዲዮዎች ብቻ';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'ምግቦችን በክላሲክ ካሬ ቅርጽ ያቆዩ';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ሉፖች',
      one: 'ሉፕ',
    );
    return '$compactCount ጠቅላላ $_temp0';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '$compactCount ጠቅላላ';
  }

  @override
  String get generalSettingsShowTotalLoops => 'ጠቅላላ ሉፖችን ያሳዩ';

  @override
  String get generalSettingsShowTotalLoopsSubtitle =>
      'ቪዲዮዎቹን የፈጠሩት ሰው በሁሉም ቪዲዮዎቻቸው ላይ ያላቸው የሉፕ ብዛት';

  @override
  String get generalSettingsShowVideoLoops => 'የቪዲዮ ሉፖችን ያሳዩ';

  @override
  String get generalSettingsShowVideoLoopsSubtitle =>
      'የሚመለከቱት ቪዲዮ ስንት ጊዜ ተደግሞ እንደታየ';

  @override
  String get generalSettingsShowPublishedDate => 'የተለጠፈበትን ቀን ያሳዩ';

  @override
  String get generalSettingsShowPublishedDateSubtitle =>
      'የሚመለከቱት ቪዲዮ መቼ እንደተለጠፈ';

  @override
  String get contentPreferencesTitle => 'የይዘት ምርጫዎች';

  @override
  String get contentPreferencesContentFilters => 'የይዘት ማጣሪያዎች';

  @override
  String get contentPreferencesContentFiltersSubtitle =>
      'የይዘት ማስጠንቀቂያ ማጣሪያዎችን ያቀናብሩ';

  @override
  String get contentPreferencesContentLanguage => 'የይዘት ቋንቋ';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (የመሣሪያ ነባሪ)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      'ተመልካቾች ይዘትን ማጣራት እንዲችሉ ቪዲዮዎችዎን በቋንቋ መለያ ይስጡ።';

  @override
  String get contentPreferencesUseDeviceLanguage => 'የመሣሪያውን ቋንቋ ተጠቀም (ነባሪ)';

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
      'የእኔን ኦዲዮ ለእንደገና ጥቅም ላይ እንዲውል አድርግ';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'ሲነቃ ሌሎች ከቪዲዮዎችዎ ኦዲዮን መጠቀም ይችላሉ።';

  @override
  String get contentPreferencesMusicMode => 'የሙዚቃ ሁነታ';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      'የሙዚቃ መሣሪያዎችን የሚያደበዝዘውን የድምፅ ማጽጃ ያጠፋል። ለሙዚቃ የተሻለ፣ ለድምፅ ግን ትንሽ ሻካራ።';

  @override
  String get contentPreferencesAccountLabels => 'መለያ መለያዎች';

  @override
  String get contentPreferencesAccountLabelsEmpty => 'ይዘትዎን በራስ-ይሰይሙ';

  @override
  String get contentPreferencesAccountContentLabels => 'የመለያ ይዘት መለያዎች';

  @override
  String get contentPreferencesClearAll => 'ሁሉንም አጽዳ';

  @override
  String get contentPreferencesSelectAllThatApply => 'በመለያህ ላይ የሚመለከተውን ሁሉ ምረጥ';

  @override
  String get contentPreferencesDoneNoLabels => 'ተከናውኗል (ምንም መለያዎች የሉም)';

  @override
  String contentPreferencesDoneCount(int count) {
    return 'ተከናውኗል ($count ተመርጧል)';
  }

  @override
  String get contentFiltersAdultContent => 'የአዋቂዎች ይዘት';

  @override
  String get contentFiltersViolenceGore => 'ግፍ እና ደም';

  @override
  String get contentFiltersSubstances => 'ንጥረ ነገሮች';

  @override
  String get contentFiltersOther => 'ሌላ';

  @override
  String get contentFiltersShow => 'አሳይ';

  @override
  String get contentFiltersWarn => 'አስጠንቅቅ';

  @override
  String get contentFiltersFilterOut => 'አጣራ';

  @override
  String get contentFiltersShowDescription => 'እንደተለመደው ይጫወታል';

  @override
  String get contentFiltersWarnDescription => 'አስቀድሞ ይጠይቃል';

  @override
  String get contentFiltersFilterOutDescription => 'በጭራሽ አይታይም';

  @override
  String get contentFiltersAgeGateTitle => 'ዕድሜዎ 18 ወይም ከዚያ በላይ መሆኑን ያረጋግጡ';

  @override
  String get contentFiltersAgeGateBody => 'ይህ የቁልፍ ምልክት ያላቸውን ማጣሪያዎች ይከፍታል።';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return '$settingsPage ይክፈቱ';
  }

  @override
  String get profileBlockedAccountNotAvailable => 'ይህ መለያ አይገኝም';

  @override
  String get profileInvalidId => 'ልክ ያልሆነ የመገለጫ መታወቂያ';

  @override
  String profileShareSubject(String displayName) {
    return '$displayName በ Divine ላይ';
  }

  @override
  String get profileShareFailed => 'መገለጫን ማጋራት አልተሳካም። እባክህ እንደገና ሞክር።';

  @override
  String get profileShowLessForYou => 'በ«ለእርስዎ» ውስጥ ከዚህ መለያ ያነሱ ቪዲዮዎችን ያሳዩ';

  @override
  String get profileRestoreForYou => 'ይህን መለያ በ«ለእርስዎ» ውስጥ እንደበፊቱ ያሳዩ';

  @override
  String get profileCopyPublicKey => 'የህዝብ ቁልፍ ቅዳ (npub)';

  @override
  String get profileGetEmbedCode => 'የተከተተ ኮድ ያግኙ';

  @override
  String get profilePublicKeyCopied => 'የህዝብ ቁልፍ ወደ ቅንጥብ ሰሌዳ ተቀድቷል።';

  @override
  String get profileEmbedCodeCopied => 'ኮድ ክተት ወደ ቅንጥብ ሰሌዳ ተቀድቷል።';

  @override
  String get profileMoreTooltip => 'ተጨማሪ';

  @override
  String get profileMoreSemanticLabel => 'ተጨማሪ አማራጮች';

  @override
  String get profileAvatarLightboxBarrierLabel => 'አምሳያ ዝጋ';

  @override
  String get profileAvatarLightboxCloseSemanticLabel => 'የአቫታር ቅድመ እይታን ዝጋ';

  @override
  String get profileFollowingLabel => 'በመከተል ላይ';

  @override
  String get profileFollowLabel => 'ተከተል';

  @override
  String get profileBlockedLabel => 'ታግዷል';

  @override
  String get profileFollowersLabel => 'ተከታዮች';

  @override
  String get profileFollowingStatLabel => 'በመከተል ላይ';

  @override
  String get profileVideosLabel => 'ቪዲዮዎች';

  @override
  String get profileCollabsLabel => 'ትብብሮች';

  @override
  String get profileLikedLabel => 'የተወደዱ';

  @override
  String get profileRepostsLabel => 'ድጋሚ ልጥፎች';

  @override
  String get profileListsLabel => 'ዝርዝሮች';

  @override
  String get profileCommentsLabel => 'አስተያየቶች';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count የተባባሪ ግብዣዎች አሁንም መላክ ይፈልጋሉ',
      one: '$count የተባባሪ ግብዣ አሁንም መላክ ይፈልጋል',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      'ግብዣውን በወረፋ አስቀምጠነዋል። እዚህ እንደገና ይሞክሩት።';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return 'ለ\"$title\"። እዚህ እንደገና ይሞክሩት።';
  }

  @override
  String get profileCollaboratorInviteRetryAction => 'እንደገና ሞክር';

  @override
  String get profileCollaboratorInviteRetryingAction => 'እንደገና በመሞከር ላይ';

  @override
  String get profileSaveFailedTitle => 'የመገለጫ ለውጦችዎ አልተላኩም';

  @override
  String get profileSaveFailedDetail => 'አስቀምጠናቸዋል። አሁን ለመላክ እንደገና ይሞክሩ።';

  @override
  String get profileSaveRetryAction => 'እንደገና ይሞክሩ';

  @override
  String get profileSaveRetryingAction => 'እንደገና በመሞከር ላይ';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays ምላሽ አልሰጡም፣ ስለዚህ በመገለጫዎ ላይ አዳዲስ ለውጦች መኖራቸውን ማረጋገጥ አንችልም። እንደገና ይሞክሩ ወይም እነዚያን ቅብብሎሾች ያስወግዱ።',
      one:
          '$relays ምላሽ አልሰጠም፣ ስለዚህ በመገለጫዎ ላይ አዳዲስ ለውጦች መኖራቸውን ማረጋገጥ አንችልም። እንደገና ይሞክሩ ወይም ያንን ቅብብሎሽ ያስወግዱ።',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'የDivine ቅብብሎሽ ምላሽ አልሰጠም፣ ስለዚህ በመገለጫዎ ላይ አዳዲስ ለውጦች መኖራቸውን ማረጋገጥ አንችልም። ከጥቂት ቆይታ በኋላ እንደገና ይሞክሩ።';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      'የተባባሪ ግብዣ እንደገና መሞከር አሁን አይገኝም።';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count የተባባሪ ግብዣዎች አሁንም መላክ ይፈልጋሉ።',
      one: '$count የተባባሪ ግብዣ አሁንም መላክ ይፈልጋል።',
      zero: 'የተባባሪ ግብዣዎች ተልከዋል።',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ተባባሪዎች ግብዣ መቀበል አይችሉም።',
      one: '$count ተባባሪ ግብዣ መቀበል አይችልም።',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    return '$count ተጠቃሚዎች';
  }

  @override
  String profileBlockTitle(String displayName) {
    return 'አግድ $displayName?';
  }

  @override
  String get profileBlockExplanation => 'ተጠቃሚን ሲያግዱ፡-';

  @override
  String get profileBlockBulletHidePosts => 'ልጥፎቻቸው በምግብዎ ውስጥ አይታዩም።';

  @override
  String get profileBlockBulletCantView =>
      'መገለጫዎን ሊመለከቱዎት፣ እርስዎን መከተል ወይም ልጥፎችዎን ማየት አይችሉም።';

  @override
  String get profileBlockBulletNoNotify => 'ስለዚህ ለውጥ ማሳወቂያ አይደርሳቸውም።';

  @override
  String get profileBlockBulletYouCanView => 'አሁንም መገለጫቸውን ማየት ይችላሉ።';

  @override
  String profileBlockConfirmButton(String displayName) {
    return 'አግድ $displayName';
  }

  @override
  String get profileCancelButton => 'ሰርዝ';

  @override
  String get profileLearnMore => 'የበለጠ ተማር';

  @override
  String profileUnblockTitle(String displayName) {
    return 'የ$displayNameን እገዳ ልታነሳ?';
  }

  @override
  String get profileUnblockExplanation => 'የዚህን ተጠቃሚ እገዳ ስታነቁ፡-';

  @override
  String get profileUnblockBulletShowPosts => 'ልጥፎቻቸው በምግብዎ ውስጥ ይታያሉ።';

  @override
  String get profileUnblockBulletCanView =>
      'እነሱ የእርስዎን መገለጫ ማየት፣ እርስዎን መከተል እና ልጥፎችዎን ማየት ይችላሉ።';

  @override
  String get profileUnblockBulletNoNotify => 'ስለዚህ ለውጥ ማሳወቂያ አይደርሳቸውም።';

  @override
  String get profileLearnMoreAt => 'በ ላይ የበለጠ ይረዱ';

  @override
  String get profileUnblockButton => 'እገዳ አንሳ';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return '$displayNameን አትከተል';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return 'አግድ $displayName';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return 'እገዳን አንሳ $displayName';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return '$displayNameን ሪፖርት አድርግ';
  }

  @override
  String get profileCardAwardBadge => 'ባጅ ስጥ';

  @override
  String get profileCardUnwatched => 'ገና ያላየሃቸው ቪዲዮዎች';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return 'ለ$displayName ባጅ ስጥ';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return '$displayNameን ወደ ዝርዝር ጨምር';
  }

  @override
  String get profileNoCollabsTitle => 'እስካሁን ምንም ትብብር የለም።';

  @override
  String get profileCollabsOwnEmpty => 'የምትተባበሩባቸው ቪዲዮዎች እዚህ ይታያሉ።';

  @override
  String get profileCollabsOtherEmpty => 'የሚተባበሩባቸው ቪዲዮዎች እዚህ ይታያሉ።';

  @override
  String get profileErrorLoadingCollabs => 'የትብብር ቪዲዮዎችን መጫን ላይ ስህተት';

  @override
  String get profileNoSavedVideosTitle => 'እስካሁን ምንም አልተቀመጠም።';

  @override
  String get profileSavedOwnEmpty =>
      'ቪዲዮዎችን ከማጋሪያ ሉህ ላይ ዕልባት አድርግ እና እዚህ ይታያሉ።';

  @override
  String get profileErrorLoadingSaved => 'የተቀመጡ ቪዲዮዎችን መጫን ላይ ስህተት';

  @override
  String get profileSavedPrivateItemsLocked =>
      'የግል ዕልባቶችዎን መክፈት አልተቻለም፣ ስለዚህ አንዳንዶቹ ላይታዩ ይችላሉ። እንደገና ለመሞከር ወደ ታች ይጎትቱ።';

  @override
  String get profileNoCommentsOwnTitle => 'እስካሁን ምንም አስተያየት የለም።';

  @override
  String get profileNoCommentsOtherTitle => 'እስካሁን ምንም አስተያየት የለም።';

  @override
  String get profileCommentsOwnEmpty => 'የእርስዎ አስተያየቶች እና ምላሾች እዚህ ይታያሉ።';

  @override
  String get profileCommentsOtherEmpty => 'የእነሱ አስተያየት እና ምላሾች እዚህ ይታያሉ.';

  @override
  String get profileErrorLoadingComments => 'አስተያየቶችን መጫን ላይ ስህተት';

  @override
  String get profileVideoRepliesSection => 'የቪዲዮ መልሶች';

  @override
  String get profileCommentsSection => 'አስተያየቶች';

  @override
  String get profileEditLabel => 'አርትዕ';

  @override
  String get profileLibraryLabel => 'ቤተ መፃህፍት';

  @override
  String get profileNoLikedVideosTitle => 'እስካሁን ምንም መውደዶች የሉም';

  @override
  String get profileLikedOwnEmpty =>
      'የሆነ ነገር ዓይንዎን ሲይዝ, ልብን ይንኩ. መውደዶችዎ እዚህ ይታያሉ።';

  @override
  String get profileLikedOtherEmpty => 'እስካሁን ዓይናቸውን የሳበ ነገር የለም። ጊዜ ስጠው።';

  @override
  String get profileErrorLoadingLiked => 'የተወደዱ ቪዲዮዎችን መጫን ላይ ስህተት';

  @override
  String get profileNoRepostsTitle => 'እስካሁን ምንም ድጋሚ የተለጠፈ የለም።';

  @override
  String get profileRepostsOwnEmpty =>
      'ማጋራት የሚገባ ነገር አየህ? እንደገና ይለጥፉት እና እዚህ ይታያል።';

  @override
  String get profileRepostsOtherEmpty => 'እስካሁን ምንም አላለፉም። ሲያደርጉ፣ እዚህ ይታያል።';

  @override
  String get profileErrorLoadingReposts => 'እንደገና የተለጠፉ ቪዲዮዎችን መጫን ላይ ስህተት';

  @override
  String get profileNoVideosTitle => 'እስካሁን ምንም ቪዲዮዎች የሉም';

  @override
  String get profileVideoSearchLabel => 'ቪዲዮዎችን ፈልግ';

  @override
  String get profileVideoSearchOwnTitle => 'ቪዲዮዎችዎን ይፈልጉ';

  @override
  String profileVideoSearchTitle(String name) {
    return 'የ$nameን ቪዲዮዎች ይፈልጉ';
  }

  @override
  String get profileVideoSearchSubtitle =>
      'ማንኛውንም ቪዲዮ በርዕሱ፣ በመግለጫው ወይም በሃሽታጎቹ ያግኙ።';

  @override
  String get profileNoVideosOwnSubtitle =>
      'መድረክህ ተዘጋጅቷል። መለጠፍ ይጀምሩ እና ቪዲዮዎችዎ እዚህ ይኖራሉ።';

  @override
  String get profileNoVideosOtherSubtitle => 'አለም እየጠበቀች ነው። እንዳያመልጥዎ ይከተሏቸው።';

  @override
  String profileVideoThumbnailLabel(int number) {
    return 'የቪዲዮ ድንክዬ $number';
  }

  @override
  String get profileVideoPinnedValue => 'የተሰካ';

  @override
  String get profilePinSuccess => 'በመገለጫዎ አናት ላይ ተሰክቷል።';

  @override
  String get profileUnpinSuccess => 'ተነስቷል። ወደ ተለመደው ቦታው ተመልሷል።';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'እስከ $count ቪዲዮዎችን መስካት ይችላሉ። ቦታ ለማስለቀቅ አንዱን ያንሱ።',
      one: '$count ቪዲዮ መስካት ይችላሉ። ቦታ ለማስለቀቅ ያንሱት።',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      'አውታረ መረቡ ላይ መድረስ አልተቻለም። ግንኙነትዎን ይፈትሹ እና እንደገና ይሞክሩ።';

  @override
  String get profilePinFailed => 'ያንን ቪዲዮ መስካት አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get profileUnpinFailed => 'ያንን ቪዲዮ ማንሳት አልተቻለም። እንደገና ይሞክሩ።';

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
  String get profileShowMore => 'ተጨማሪ አሳይ';

  @override
  String get profileShowLess => 'ያነሰ አሳይ';

  @override
  String get dmMessageDisplayLimitReached => 'የቀረው መልዕክት አይታይም።';

  @override
  String get profileCompleteYourProfile => 'መገለጫዎን ያጠናቅቁ';

  @override
  String get profileCompleteSubtitle => 'ለመጀመር የእርስዎን ስም፣ የህይወት ታሪክ እና ምስል ያክሉ';

  @override
  String get profilePleaseTryAgain => 'እባክህ እንደገና ሞክር';

  @override
  String get profileSecureYourAccount => 'የመለያዎን ደህንነት ይጠብቁ';

  @override
  String get profileSecureSubtitle =>
      'መለያዎን በማንኛውም መሳሪያ ላይ ለማግኘት ኢሜይል እና የይለፍ ቃል ያክሉ';

  @override
  String get profileRetryButton => 'እንደገና ይሞክሩ';

  @override
  String get profileSessionExpired => 'ክፍለ ጊዜው አልፎበታል።';

  @override
  String get profileSignInToRestore => 'ሙሉ መዳረሻን ለመመለስ እንደገና ይግቡ';

  @override
  String get profileSignInButton => 'ይግቡ';

  @override
  String get profileMaybeLaterLabel => 'ምናልባት በኋላ';

  @override
  String get profileSecurePrimaryButton => 'ኢሜይል እና የይለፍ ቃል ያክሉ';

  @override
  String get profileCompletePrimaryButton => 'መገለጫዎን ያዘምኑ';

  @override
  String get profileLoopsLabel => 'ቀለበቶች';

  @override
  String get profileLikesLabel => 'መውደዶች';

  @override
  String get profileMyLibraryLabel => 'የእኔ ቤተ-መጽሐፍት';

  @override
  String get profileMessageLabel => 'መልእክት';

  @override
  String get profileShareLabel => 'መገለጫ ማጋራት';

  @override
  String get profileDeletedAccountName => 'የተሰረዘ መለያ';

  @override
  String get inboxActionReportVanishedAccount => 'ሪፖርት ይህን መለያ';

  @override
  String get inboxActionBlockVanishedAccount => 'አግድ ይህን መለያ';

  @override
  String get inboxActionUnblockVanishedAccount => 'እገዳን አንሳ ይህን መለያ';

  @override
  String get inboxBlockedVanishedAccount => 'ታግዷል ይህን መለያ';

  @override
  String get inboxUnblockedVanishedAccount => 'እገዳው ተነስቷል ይህን መለያ';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'ይህ ውይይቱን ከመልእክት ሳጥንህ ያስወግዳል። እንደገና መልእክት ከላከልህ አዲስ ውይይት ይጀምራል።';

  @override
  String get inboxConversationDeletedAccountSubtitle => 'ይህ መለያ ተሰርዟል';

  @override
  String get profileUserFallback => 'ተጠቃሚ';

  @override
  String get profileLinkCopied => 'የመገለጫ አገናኝ ተቀድቷል።';

  @override
  String get profileSetupEditProfileTitle => 'መገለጫ አርትዕ';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'የNIP-05 አድራሻ ከማከልዎ በፊት መገለጫዎን ያዘጋጁ።';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'መገለጫ ይፍጠሩ';

  @override
  String get profileSetupBackLabel => 'ተመለስ';

  @override
  String get profileSetupAboutNostr => 'ስለ Nostr';

  @override
  String get profileSetupProfilePublished => 'መገለጫ በተሳካ ሁኔታ ታትሟል!';

  @override
  String get profileSetupUnsavedChangesTitle => 'ለውጦቹ ይቀመጡ?';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      'ከመውጣትህ በፊት ለውጦችህን አስቀምጥ፣ ወይም ጣላቸውና ቀጥል።';

  @override
  String get profileSetupUnsavedChangesSaveButton => 'ለውጦቹን አስቀምጥ';

  @override
  String get profileSetupUnsavedChangesDiscardButton => 'ለውጦቹን ጣል';

  @override
  String get profileSetupUnsavedChangesKeepButton => 'አርትዖቱን ቀጥል';

  @override
  String get profileSetupCreateNewProfile => 'አዲስ መገለጫ ይፈጠር?';

  @override
  String get profileSetupNoExistingProfile =>
      'በእርስዎ ማስተላለፊያዎች ላይ ነባር መገለጫ አላገኘንም። ማተም አዲስ መገለጫ ይፈጥራል። ይቀጥል?';

  @override
  String get profileSetupPublishButton => 'አትም';

  @override
  String get profileSetupUsernameTaken => 'የተጠቃሚ ስም አሁን ተወስዷል። እባክዎ ሌላ ይምረጡ።';

  @override
  String get profileSetupClaimFailed =>
      'የተጠቃሚ ስም መጠየቅ አልተሳካም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get profileSetupPublishFailed => 'መገለጫን ማተም አልተሳካም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get profileSetupNoRelaysConnected =>
      'አውታረ መረቡ ላይ መድረስ አልተቻለም። ግንኙነትዎን ይፈትሹ እና እንደገና ይሞክሩ።';

  @override
  String get profileSetupDisplayNameLabel => 'የማሳያ ስም';

  @override
  String get profileSetupDisplayNameRequired => 'እባክዎ የማሳያ ስም ያስገቡ';

  @override
  String get profileSetupBioLabel => 'ባዮ (አማራጭ)';

  @override
  String get profileSetupWebsiteLabel => 'ድረ-ገጽ (አማራጭ)';

  @override
  String get profileSetupPublicKeyLabel => 'የህዝብ ቁልፍ (npub)';

  @override
  String get profileSetupUsernameLabel => 'የተጠቃሚ ስም (አማራጭ)';

  @override
  String get profileSetupUsernameHelper =>
      'a-z ፊደላትን፣ ቁጥሮችን እና ሰረዞችን (-) ብቻ ይጠቀሙ፦ ይህ የድር አድራሻዎ ይሆናል፣ yourname.divine.video። ክፍተቶችን እና ምልክቶችን በ\"የማሳያ ስም\" ውስጥ መጠቀም ይቻላል።';

  @override
  String get profileSetupSaveButton => 'አስቀምጥ';

  @override
  String get profileSetupSavingButton => 'በማስቀመጥ ላይ...';

  @override
  String get profileSetupImageUrlTitle => 'ምስል ያክሉ URL';

  @override
  String get profileSetupImageSelectionFailed =>
      'የምስል ምርጫ አልተሳካም። እባክህ በምትኩ ምስል URL ከታች ለጥፍ።';

  @override
  String get profileSetupImagesTypeGroup => 'ምስሎች';

  @override
  String get cameraPickErrorPermissionDenied =>
      'የካሜራ መዳረሻ ጠፍቷል። ፎቶ ለማንሳት ከቅንብሮች አብራው።';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'በዚህ መሣሪያ ላይ የካሜራ መዳረሻ አይፈቀድም።';

  @override
  String get cameraPickErrorBusy => 'መምረጫው አስቀድሞ ተከፍቷል። ዝጋውና እንደገና ሞክር።';

  @override
  String get cameraPickErrorGeneric => 'ካሜራውን መክፈት አልተቻለም። እንደገና ሞክር።';

  @override
  String get profileSetupGotItButton => 'ገባኝ';

  @override
  String get profileSetupUploadFailedGeneric =>
      'ምስል መስቀል አልተሳካም። ቆይተህ እንደገና ሞክር።';

  @override
  String get profileSetupUploadNetworkError =>
      'የአውታረ መረብ ስህተት፡ እባክህ የበይነመረብ ግንኙነትህን ፈትሽ እና እንደገና ሞክር።';

  @override
  String get profileSetupUploadAuthError =>
      'የማረጋገጫ ስህተት፡ እባክዎ ዘግተው ለመውጣት ይሞክሩ።';

  @override
  String get profileSetupUploadFileTooLarge =>
      'ፋይሉ በጣም ትልቅ ነው፡ እባክዎን ትንሽ ምስል ይምረጡ (ከፍተኛ 10 ሜባ)።';

  @override
  String get profileSetupUploadServerError =>
      'ምስል መስቀል አልተሳካም። አገልጋዮቻችን ለጊዜው አይገኙም። ትንሽ ቆይተህ እንደገና ሞክር።';

  @override
  String get profileSetupBannerClearButton => 'ባነርን አጥፋ';

  @override
  String get profileSetupBannerChangeColor => 'የባነር ቀለም';

  @override
  String get profileSetupChangeBannerTitle => 'ባነር ቀይር';

  @override
  String get profileSetupBannerColorPickerTitle => 'የባነር ቀለም ቀይር';

  @override
  String get profileSetupBannerColorCustom => 'ብጁ';

  @override
  String get profileSetupBannerColorNone => 'ቀለም የለም';

  @override
  String get profileSetupBannerColorLime => 'ላይም';

  @override
  String get profileSetupBannerColorYellow => 'ቢጫ';

  @override
  String get profileSetupBannerColorViolet => 'ቫዮሌት';

  @override
  String get profileSetupBannerColorPink => 'ሮዝ';

  @override
  String get profileSetupBannerColorOrange => 'ብርቱካናማ';

  @override
  String get profileSetupBannerColorPurple => 'ወይን ጠጅ';

  @override
  String get profileSetupAvatarClearButton => 'ፎቶ አስወግድ';

  @override
  String get profileSetupImageTakePhoto => 'ፎቶ አንሳ';

  @override
  String get profileSetupImageUploadFromCameraRoll => 'ከካሜራ ሮል ስቀል';

  @override
  String get profileSetupImagePasteLink => 'የምስል አገናኝ ለጥፍ';

  @override
  String get profileSetupEditAvatarLabel => 'የመገለጫ ፎቶ አርትዕ';

  @override
  String get profileSetupEditBannerLabel => 'ባነር አርትዕ';

  @override
  String get profileSetupUsernameChecking => 'ተገኝነትን በማጣራት ላይ...';

  @override
  String get profileSetupUsernameAvailable => 'የተጠቃሚ ስም አለ!';

  @override
  String get profileSetupUsernameTakenIndicator => 'የተጠቃሚ ስም አስቀድሞ ተወስዷል';

  @override
  String get profileSetupUsernameReserved => 'የተጠቃሚ ስም የተጠበቀ ነው።';

  @override
  String get profileSetupContactSupport => 'ድጋፍን ያነጋግሩ';

  @override
  String get profileSetupCheckAgain => 'እንደገና ያረጋግጡ';

  @override
  String get profileSetupUsernameBurned => 'ይህ የተጠቃሚ ስም ከአሁን በኋላ አይገኝም';

  @override
  String get profileSetupUsernameInvalidFormat =>
      'a-z ፊደላት፣ ቁጥሮች እና ሰረዞች (-) ብቻ ይፈቀዳሉ።';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'የተጠቃሚ ስም በሀሰረ መስመር ሊጀምር ወይም ሊጨርስ አይችልም።';

  @override
  String get profileSetupUsernameInvalidLength =>
      'የተጠቃሚ ስም 3-63 ቁምፊዎች መሆን አለበት።';

  @override
  String get profileSetupUsernameNetworkError =>
      'ተገኝነትን ማረጋገጥ አልተቻለም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get profileSetupUsernameInvalidFormatGeneric => 'የተሳሳተ የተጠቃሚ ስም ቅርጸት';

  @override
  String get profileSetupUsernameCheckFailed => 'ተገኝነትን ማረጋገጥ አልተሳካም።';

  @override
  String get profileSetupUsernameReservedTitle => 'የተጠቃሚ ስም ተቀምጧል';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return 'ስሙ $username የተጠበቀ ነው። ለምን ያንተ መሆን እንዳለበት ንገረን።';
  }

  @override
  String get profileSetupUsernameReservedHint =>
      'ለምሳሌ. የእኔ የምርት ስም፣ የመድረክ ስም፣ ወዘተ ነው።';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      'ድጋፍን አስቀድመው አነጋግረዋል? ለእርስዎ እንደተለቀቀ ለማየት \"እንደገና አረጋግጥ\" ን መታ ያድርጉ።';

  @override
  String get profileSetupSupportRequestSent => 'የድጋፍ ጥያቄ ተልኳል! በቅርቡ እንመለስዎታለን።';

  @override
  String get profileSetupCouldntOpenEmail =>
      'ኢሜይል መክፈት አልተቻለም። ወደ names@divine.video ላክ';

  @override
  String get profileSetupSendRequest => 'ጥያቄ ላክ';

  @override
  String get profileSetupUseOwnNip05 => 'የራስህን NIP-05 አድራሻ ተጠቀም';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'እንደ you@yourdomain.com ያለ፣ ወደ Nostr መለያዎ የሚያመራ ስም። የራስዎ ጎራ የለዎትም? ይህን ይዝለሉት፦ የdivine.video የተጠቃሚ ስምዎ ቀድሞውኑ ያገለግላል።';

  @override
  String get profileSetupNip05AddressLabel => 'NIP-05 አድራሻ';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'ልክ ያልሆነ NIP-05 ቅርጸት (ለምሳሌ name@domain.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'ለdivine.video ከላይ ያለውን የተጠቃሚ ስም መስክ ይጠቀሙ';

  @override
  String get nostrSettingsNip05Address => 'የNIP-05 አድራሻ';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'የdivine.video የተጠቃሚ ስምህን ተጠቀም፣ ወይም መለያህን በምትቆጣጠረው ጎራ ላይ ወዳለ የNIP-05 አድራሻ አመልክት።';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'NIP-05 አስቀምጥ';

  @override
  String get nostrSettingsNip05Saved => 'NIP-05 ተቀምጧል';

  @override
  String get nostrSettingsNip05SaveFailed =>
      'NIP-05 ማስቀመጥ አልተቻለም። እባክህ እንደገና ሞክር።';

  @override
  String get profileSetupNip05ConfirmTitle => 'የራስህን NIP-05 ትጠቀማለህ?';

  @override
  String get profileSetupNip05ConfirmBody =>
      'NIP-05 እንደ you@yourdomain.com ያለ ስምን ከNostr ማንነትህ ጋር ያገናኛል። ጎራውን መቆጣጠርና የማረጋገጫ ፋይል በትክክለኛው መንገድ ማስቀመጥ አለብህ። ስህተት ካለ ሰዎች ሊያገኙህ አይችሉም፣ የተረጋገጠው መለያህም ይጠፋል። ይህን አዘጋጅተህ ከሆነ ብቻ ቀጥል።';

  @override
  String get profileSetupNip05ConfirmContinue => 'ቀጥል';

  @override
  String get profileSetupNip05ConfirmCancel => 'ሰርዝ';

  @override
  String get profileSetupProfilePicturePreview => 'የመገለጫ ስዕል ቅድመ እይታ';

  @override
  String get nostrInfoIntroBuiltOn => 'ዳይቪን የተገነባው በNostr ላይ ነው፣';

  @override
  String get nostrInfoIntroDescription =>
      'ሳንሱርን የሚቋቋም ክፍት ፕሮቶኮል ሰዎች በአንድ ኩባንያ ወይም መድረክ ላይ ሳይመሰረቱ በመስመር ላይ እንዲግባቡ ያስችላቸዋል።';

  @override
  String get nostrInfoIntroIdentity => 'ለDivine ሲመዘገቡ አዲስ Nostr መታወቂያ ያገኛሉ።';

  @override
  String get nostrInfoOwnership =>
      'Nostr የእርስዎን ይዘት፣ ማንነት እና ማህበራዊ ግራፍ በባለቤትነት እንዲይዙ ያስችልዎታል፣ ይህም በብዙ መተግበሪያዎች ላይ ሊጠቀሙበት ይችላሉ። ውጤቱ የበለጠ ምርጫ፣ መቆለፊያው ያነሰ እና ጤናማ፣ የበለጠ ጠንካራ ማህበራዊ ኢንተርኔት ነው።';

  @override
  String get nostrInfoLingo => 'Nostr ሊንጎ፡-';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      ' የህዝብ Nostr አድራሻህ። ማጋራት ደህና ነው፣ ሌሎችም በNostr መተግበሪያዎች ላይ እንዲያገኙህ፣ እንዲከተሉህ ወይም መልዕክት እንዲልኩልህ ያስችላል።';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      'የእርስዎ የግል ቁልፍ እና የባለቤትነት ማረጋገጫ። የእርስዎን Nostr ማንነት ሙሉ ቁጥጥር ይሰጣል፣ ስለዚህ';

  @override
  String get nostrInfoNsecWarning => 'ሁልጊዜ በሚስጥር ይያዙት!';

  @override
  String get nostrInfoUsernameLabel => 'Nostr የተጠቃሚ ስም (የNIP-05 አድራሻ)፡-';

  @override
  String get nostrInfoUsernameDescription =>
      ' ለሰው የሚነበብ ስም (እንደ @name.divine.video) ከnpubህ ጋር የሚገናኝ። የNostr ማንነትህን እንደ ኢሜይል አድራሻ ለመለየትና ለማረጋገጥ ያቀላል።';

  @override
  String get nostrInfoLearnMoreAt => 'በ ላይ የበለጠ ይረዱ';

  @override
  String get nostrInfoGotIt => 'ገባኝ!';

  @override
  String get videoGridRefreshLabel => 'ተጨማሪ ቪዲዮዎችን በመፈለግ ላይ';

  @override
  String get videoGridOptionsTitle => 'የቪዲዮ አማራጮች';

  @override
  String get videoGridEditVideo => 'ቪዲዮ አርትዕ';

  @override
  String get videoGridPinVideo => 'ቪዲዮ ስካ';

  @override
  String get videoGridUnpinVideo => 'ቪዲዮ አንሳ';

  @override
  String get videoGridDeleteVideo => 'ቪዲዮ ሰርዝ';

  @override
  String get videoGridDeletingContent => 'ይዘትን በመሰረዝ ላይ...';

  @override
  String get exploreTabFeatured => 'ተለይተው የቀረቡ';

  @override
  String get exploreTabClassics => 'ክላሲኮች';

  @override
  String get exploreTabLatest => 'የቅርብ ጊዜ';

  @override
  String get exploreTabNew => 'አዲስ';

  @override
  String get exploreTabNewDiviners => 'አዲስ Diviners';

  @override
  String get exploreTabPopular => 'ታዋቂ';

  @override
  String get exploreTabCategories => 'ምድቦች';

  @override
  String get exploreTabForYou => 'ለእርስዎ';

  @override
  String get exploreTabLists => 'ዝርዝሮች';

  @override
  String get exploreTabIntegratedApps => 'የተዋሃዱ መተግበሪያዎች';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return 'ስፖንሰር፦ $sponsor';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name፣ ስፖንሰር የተደረገ';
  }

  @override
  String get featuredTabEmpty => 'እስካሁን እዚህ ምንም የለም። በቅርቡ ተመልሰህ ተመልከት።';

  @override
  String get featuredTabLoadFailed => 'ይህን ስብስብ መጫን አልተቻለም።';

  @override
  String get featuredTabRetry => 'እንደገና ሞክር';

  @override
  String get exploreNoVideosAvailable => 'ምንም ቪዲዮዎች የሉም';

  @override
  String get exploreErrorLoadingLists => 'ዝርዝሮችን መጫን ላይ ስህተት። እባክህ እንደገና ሞክር።';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count አዳዲስ ቪዲዮዎች',
      one: '$count አዲስ ቪዲዮ',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => 'ቪዲዮ አጫውት።';

  @override
  String get videoPlayerMute => 'ቪዲዮ ድምጸ-ከል አድርግ';

  @override
  String get videoPlayerUnmute => 'የቪዲዮ ድምጸ-ከል አንሳ';

  @override
  String get videoPlayerTapHint => 'ለማጫወት ወይም ለማቆም ይንኩ። ለመውደድ ሁለት ጊዜ ይንኩ።';

  @override
  String get videoSettingsMenuOpen => 'የመልሶ ማጫወቻ ቅንብሮችን ክፈት';

  @override
  String get videoSettingsMenuClose => 'የመልሶ ማጫወቻ ቅንብሮችን ዝጋ';

  @override
  String get videoSettingsCaptionsEnable => 'መግለጫ ጽሑፎችን አንቃ';

  @override
  String get videoSettingsCaptionsDisable => 'መግለጫ ጽሑፎችን አሰናክል';

  @override
  String get videoSettingsAutoAdvanceOn => 'ራስ-ሰር ማስቀደም በርቷል';

  @override
  String get videoSettingsAutoAdvanceOff => 'ራስ-ሰር ማስቀደም ጠፍቷል';

  @override
  String get videoSettingsCaptionsOn => 'መግለጫ ጽሑፎች በርተዋል';

  @override
  String get videoSettingsCaptionsOff => 'መግለጫ ጽሑፎች ጠፍተዋል';

  @override
  String get videoSettingsReactionsOn => 'ምላሾች በርተዋል';

  @override
  String get videoSettingsReactionsOff => 'ምላሾች ጠፍተዋል';

  @override
  String get videoSettingsReactionsEnable => 'ምላሾችን አሳይ';

  @override
  String get videoSettingsReactionsDisable => 'ምላሾችን ደብቅ';

  @override
  String get feedReactionDismiss => 'ምላሹን ደብቅ';

  @override
  String get feedReactionOpenComment => 'በአስተያየቶች ውስጥ ክፈት';

  @override
  String get contentWarningLabel => 'የይዘት ማስጠንቀቂያ';

  @override
  String get contentWarningNudity => 'እርቃንነት';

  @override
  String get contentWarningSexualContent => 'ወሲባዊ ይዘት';

  @override
  String get contentWarningPornography => 'የብልግና ሥዕሎች';

  @override
  String get contentWarningGraphicMedia => 'ግራፊክ ሚዲያ';

  @override
  String get contentWarningViolence => 'ብጥብጥ';

  @override
  String get contentWarningSelfHarm => 'ራስን መጉዳት።';

  @override
  String get contentWarningDrugUse => 'የመድሃኒት አጠቃቀም';

  @override
  String get contentWarningAlcohol => 'አልኮል';

  @override
  String get contentWarningTobacco => 'ትምባሆ';

  @override
  String get contentWarningGambling => 'ቁማር';

  @override
  String get contentWarningProfanity => 'ስድብ';

  @override
  String get contentWarningFlashingLights => 'ብልጭ ድርግም የሚሉ መብራቶች';

  @override
  String get contentWarningAiGenerated => 'በAI የተፈጠረ';

  @override
  String get contentWarningSpoiler => 'ስፒለር';

  @override
  String get contentWarningSensitiveContent => 'ሚስጥራዊነት ያለው ይዘት';

  @override
  String get contentWarningDescNudity => 'እርቃን ወይም ከፊል እርቃንነትን ይይዛል';

  @override
  String get contentWarningDescSexual => 'ወሲባዊ ይዘት ይዟል';

  @override
  String get contentWarningDescPorn => 'ግልጽ የሆነ የወሲብ ስራ ይዘት ይዟል';

  @override
  String get contentWarningDescGraphicMedia => 'ግራፊክ ወይም የሚረብሽ ምስሎችን ይዟል';

  @override
  String get contentWarningDescViolence => 'የጥቃት ይዘት ይዟል';

  @override
  String get contentWarningDescSelfHarm => 'ራስን መጉዳት ማጣቀሻዎችን ይዟል';

  @override
  String get contentWarningDescDrugs => 'ከመድኃኒት ጋር የተያያዘ ይዘት ይዟል';

  @override
  String get contentWarningDescAlcohol => 'ከአልኮል ጋር የተያያዘ ይዘት ይዟል';

  @override
  String get contentWarningDescTobacco => 'ከትንባሆ ጋር የተያያዘ ይዘት ይዟል';

  @override
  String get contentWarningDescGambling => 'ከቁማር ጋር የተያያዘ ይዘት ይዟል';

  @override
  String get contentWarningDescProfanity => 'ጠንካራ ቋንቋ ይይዛል';

  @override
  String get contentWarningDescFlashingLights =>
      'ብልጭ ድርግም የሚሉ መብራቶችን ይዟል (የፎቶ ትብነት ማስጠንቀቂያ)';

  @override
  String get contentWarningDescAiGenerated => 'ይህ ይዘት በ AI የመነጨ ነው።';

  @override
  String get contentWarningDescSpoiler => 'አጥፊዎችን ይይዛል';

  @override
  String get contentWarningDescContentWarning =>
      'ፈጣሪ ይህንን እንደ ሚስጥራዊነት ምልክት አድርጎታል።';

  @override
  String get contentWarningDescDefault => 'ፈጣሪ ይህንን ይዘት ጠቁሟል';

  @override
  String get contentWarningDetailsTitle => 'የይዘት ማስጠንቀቂያዎች';

  @override
  String get contentWarningDetailsSubtitle => 'ፈጣሪው እነዚህን መለያዎች ተግባራዊ አድርጓል፡-';

  @override
  String get contentWarningManageFilters => 'የይዘት ማጣሪያዎችን ያቀናብሩ';

  @override
  String get contentWarningViewAnyway => 'ለማንኛውም ይመልከቱ';

  @override
  String get contentWarningReportContentTooltip => 'ይዘትን ሪፖርት አድርግ';

  @override
  String get contentWarningBlockUserTooltip => 'ተጠቃሚን አግድ';

  @override
  String get contentWarningBlockedTitle => 'ይዘት ታግዷል';

  @override
  String get contentWarningBlockedPolicy => 'ይህ ይዘት በፖሊሲ ጥሰቶች ምክንያት ታግዷል።';

  @override
  String get contentWarningNoticeTitle => 'የይዘት ማሳሰቢያ';

  @override
  String get contentWarningPotentiallyHarmfulTitle => 'ሊጎዳ የሚችል ይዘት';

  @override
  String get contentWarningView => 'ይመልከቱ';

  @override
  String get contentWarningReportAction => 'ሪፖርት';

  @override
  String get contentWarningHideAllLikeThis => 'ሁሉንም እንደዚህ ያሉ ይዘቶችን ደብቅ';

  @override
  String get contentWarningNoFilterYet =>
      'ለዚህ ማስጠንቀቂያ እስካሁን ምንም የተቀመጠ ማጣሪያ የለም።';

  @override
  String get contentWarningHiddenConfirmation =>
      'ከአሁን በኋላ እንደዚህ አይነት ልጥፎችን እንደብቃለን።';

  @override
  String get communitySuggestTitle => 'ለመመደብ ያግዙን';

  @override
  String get communitySuggestSubtitle =>
      'የይዘት ማስጠንቀቂያ ይጎድለዋል? ጥቆማዎ የሕዝባዊ፣ የተፈረመ እና ወደ ኋላ መመለስ የማይችል ነው።';

  @override
  String get communitySuggestSubmit => 'ጥቆማ አድርግ';

  @override
  String get communitySuggestSuccess => 'እናመሰግናለን። ጥቆማዎ ተልኳል።';

  @override
  String get communitySuggestFailure => 'ጥቆማዎን መላክ አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get communitySuggestAlready => 'ይህንን ጥቆማ አድርገዋል';

  @override
  String get videoErrorNotFound => 'ቪዲዮ አልተገኘም።';

  @override
  String get videoErrorPlayback => 'የቪዲዮ መልሶ ማጫወት ስህተት';

  @override
  String get videoErrorAgeRestricted => 'በእድሜ የተገደበ ይዘት';

  @override
  String get videoErrorUnavailable => 'ቪዲዮ አይገኝም';

  @override
  String get videoErrorUnavailableBody => 'ይህ ቪዲዮ አሁን አይገኝም።';

  @override
  String get videoErrorRetry => 'እንደገና ይሞክሩ';

  @override
  String get videoErrorContentRestricted => 'ይዘት ተገድቧል';

  @override
  String get videoErrorContentRestrictedBody =>
      'ይህ ቪዲዮ የይዘት ደንቦቻችንን በመጣሱ ተወግዷል።';

  @override
  String get videoErrorVerifyAgeBody => 'ይህን ቪዲዮ ለማየት እድሜዎን ያረጋግጡ።';

  @override
  String get videoErrorSkip => 'ዝለል';

  @override
  String get videoErrorVerifyAgeButton => 'ዕድሜን ያረጋግጡ';

  @override
  String get videoErrorVerifyAgeFailed => 'ዕድሜህን ማረጋገጥ አልተቻለም። እባክህ እንደገና ሞክር';

  @override
  String get videoErrorPlaybackStartFailed =>
      'ይህን ቪዲዮ ማስጀመር አልቻልንም። እባክህ እንደገና ሞክር።';

  @override
  String get videoErrorAdultContentLocked => 'ይህ ቪዲዮ ለአዋቂዎች ብቻ ይገኛል።';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      'ማረጋገጡ ጊዜው አልፎበታል። ግንኙነትህን አረጋግጥ ወይም ትንሽ ቆይተህ እንደገና ሞክር።';

  @override
  String get videoErrorAdultContentHiddenTitle => 'የአዋቂዎች ይዘት ጠፍቷል';

  @override
  String get videoErrorAdultContentHiddenBody =>
      'ይህን ቪዲዮ ለማየት በይዘት ማጣሪያዎችዎ ውስጥ ያብሩት።';

  @override
  String get videoErrorAdultContentHiddenAction => 'የይዘት ማጣሪያዎችን ክፈት';

  @override
  String get videoDetailLoadError => 'ቪዲዮ መጫን አልተሳካም';

  @override
  String get videoDetailLoadErrorBody => 'እዚህ ሲደርስ የሆነ ችግር ተፈጥሯል። እንደገና ሞክር።';

  @override
  String get videoDetailNotFoundBody =>
      'ተሰርዞ ሊሆን ይችላል፣ ከአቅም ውጭ ሊሆን ይችላል፣ ወይም በቅንብሮችህ ተደብቆ ሊሆን ይችላል።';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'የአካባቢዎ ውሂብ ተበላሽቷል';

  @override
  String get databaseCorruptionBody =>
      'Divine ን ዘግተው እንደገና ይክፈቱት — በራስ-ሰር እናስተካክለዋለን። የቻልነውን ያህል ረቂቆችዎን እና ክሊፖችዎን እናስቀራለን፣ የቀረው እንደገና ይጫናል።';

  @override
  String get databaseCorruptionCloseButton => 'Divine ን ዝጋ';

  @override
  String get videoDetailContextTitle => 'የተጋራ ቪዲዮ';

  @override
  String get videoDetailCloseSemanticLabel => 'የቪዲዮ ማጫወቻን ዝጋ';

  @override
  String get videoFollowButtonFollow => 'ተከተል';

  @override
  String get audioAttributionOriginalSound => 'ኦሪጅናል ድምጽ';

  @override
  String get audioAttributionUnavailableSound => 'ድምጽ አይገኝም';

  @override
  String videoCollaboratorWithOne(String name) {
    return 'ከ@$name ጋር';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return 'ከ@$name +$count ጋር';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ተባባሪዎች',
      one: '$count ተባባሪ',
    );
    return '$_temp0። መገለጫውን ለማየት መታ አድርግ።';
  }

  @override
  String get videoCollaboratorPendingDecoration => 'በመጠባበቅ ላይ';

  @override
  String get videoCollaboratorPendingSemanticLabel => 'በመጠባበቅ ላይ ያለ ተባባሪ';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pending በመጠባበቅ ላይ)';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name። መገለጫውን ለማየት ንካ።';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag። ይህን ሃሽታግ ያላቸውን ቪዲዮዎች ለማየት መታ ያድርጉ።';
  }

  @override
  String get listAttributionFallback => 'ዝርዝር';

  @override
  String get shareVideoLabel => 'ቪዲዮ አጋራ';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return 'ለ$recipientName መላክ አልተቻለም';
  }

  @override
  String get shareFailedToSend => 'ቪዲዮ መላክ አልተሳካም።';

  @override
  String get shareAddedToBookmarks => 'ወደ ዕልባቶች ታክሏል።';

  @override
  String get shareRemovedFromBookmarks => 'ከዕልባቶች ተወግዷል';

  @override
  String get shareFailedToAddBookmark => 'ዕልባት ማከል አልተሳካም።';

  @override
  String get shareFailedToRemoveBookmark => 'ዕልባትን ማስወገድ አልተሳካም።';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      'የግል ዕልባቶችዎን መክፈት አልተቻለም፣ ስለዚህ ምንም አልተለወጠም። ትንሽ ቆይተው እንደገና ይሞክሩ።';

  @override
  String get shareActionFailed => 'እርምጃ አልተሳካም።';

  @override
  String get shareWithTitle => 'ሼር በማድረግ ያካፍሉ።';

  @override
  String get shareFindPeople => 'ሰዎችን ያግኙ';

  @override
  String get shareFindPeopleMultiline => 'አግኝ\nሰዎች';

  @override
  String get shareDeliveryFailed => 'መላክ ገና አልተቻለም';

  @override
  String shareDeliveryHeld(String name) {
    return '$name ሊደረስበት ሲችል ይላካል';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => 'ተልኳል።';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return '$name ተመርጧል';
  }

  @override
  String shareRecipientSendTo(String name) {
    return 'ወደ $name ላክ';
  }

  @override
  String get shareRecipientGestureHint => 'ለመላክ ይንኩ። መልእክት ለመጨመር ተጭነው ይያዙ።';

  @override
  String get shareMessageHint => 'አማራጭ መልእክት አክል...';

  @override
  String get videoActionUnlike => 'ከቪዲዮ በተቃራኒ';

  @override
  String get videoActionLike => 'ልክ እንደ ቪዲዮ';

  @override
  String get videoActionAutoLabel => 'ማጠናቀር';

  @override
  String get videoActionLikeLabel => 'እንደ';

  @override
  String get videoActionRepostLabel => 'እንደገና ይለጥፉ';

  @override
  String get videoActionShareLabel => 'አጋራ';

  @override
  String get videoActionReportLabel => 'ሪፖርት';

  @override
  String get videoActionReport => 'ቪዲዮውን ሪፖርት አድርግ';

  @override
  String get videoActionSave => 'ቪዲዮውን አስቀምጥ';

  @override
  String get videoActionEdit => 'ቪዲዮውን አርትዕ';

  @override
  String get videoActionAboutLabel => 'ስለ';

  @override
  String get videoActionEnableAutoAdvance => 'አውቶማቲክ ማስቀደምን አንቃ';

  @override
  String get videoActionDisableAutoAdvance => 'ራስ-ሰር ማስቀደምን አሰናክል';

  @override
  String get videoActionRemoveRepost => 'ድጋሚ ልጥፍን ያስወግዱ';

  @override
  String get videoActionRepost => 'ቪዲዮውን እንደገና ይለጥፉ';

  @override
  String get videoActionViewComments => 'አስተያየቶችን ይመልከቱ';

  @override
  String get videoActionMoreOptions => 'ተጨማሪ አማራጮች';

  @override
  String get videoEngagementLikersTitle => 'የወደዱት';

  @override
  String get videoEngagementRepostersTitle => 'እንደገና ያጋሩት';

  @override
  String get videoEngagementLikersEmpty => 'እስካሁን ምንም ምልክት የለም';

  @override
  String get videoEngagementRepostersEmpty => 'እስካሁን ምንም ድጋሚ ጋራ የለም';

  @override
  String get videoEngagementLoadFailed => 'ዝርዝሩን መጫን አልተቻለም';

  @override
  String get videoEngagementListIncomplete => 'ሁሉንም መጫን አልተቻለም';

  @override
  String get videoOverlayOpenMetadataFromTitle => 'የቪዲዮ ዝርዝሮችን ይክፈቱ';

  @override
  String get videoOverlayOpenMetadataFromDescription => 'የቪዲዮ ዝርዝሮችን ይክፈቱ';

  @override
  String get videoOverlayCommentBarHint => 'አስተያየት አክል...';

  @override
  String get videoOverlayCommentBarSemanticLabel => 'አስተያየት አክል';

  @override
  String get videoOverlayCommentBarSendLabel => 'አስተያየት ላክ';

  @override
  String get videoOverlayCommentPostedSnackbar => 'አስተያየት ተለጠፈ';

  @override
  String get videoOverlayCommentPostFailedSnackbar => 'አስተያየት መለጠፍ አልተቻለም';

  @override
  String videoFeedLoopCountLine(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ሉፖች',
      one: 'ሉፕ',
    );
    return '$compactCount $_temp0';
  }

  @override
  String get metadataBadgeNotDivine => 'አይደለም Divine';

  @override
  String get metadataBadgeHumanMade => 'ሰው ሰራሽ';

  @override
  String get metadataSoundsLabel => 'ይሰማል።';

  @override
  String get metadataLinksLabel => 'ሊንኮች';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'የሊንክ ተለጣፊ፣ $url ይከፍታል';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'የፕሌይሊስት ተለጣፊ፣ $title ይከፍታል';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'የቻሌንጅ ተለጣፊ፣ $title ይከፍታል';
  }

  @override
  String get videoStickerMentionSemanticLabel => 'የመጥቀሻ ተለጣፊ፣ መገለጫውን ይከፍታል';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'የሃሽታግ ተለጣፊ፣ #$hashtag ይከፍታል';
  }

  @override
  String get videoStickerSoundSemanticLabel => 'የድምጽ ተለጣፊ፣ ድምጹን ይከፍታል';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return 'የቦታ ተለጣፊ፣ $placeን በካርታ ይከፍታል';
  }

  @override
  String get videoStickerCountdownSemanticLabel => 'የኋሊት ቆጠራ ተለጣፊ፣ ማስታወሻ ያዘጋጃል';

  @override
  String get videoStickerReplySemanticLabel =>
      'የምላሽ ተለጣፊ፣ ይህ ቪዲዮ የሚመልሰውን ይከፍታል';

  @override
  String get videoStickerCrewSemanticLabel =>
      'የቡድን ተለጣፊ፣ በዚህ ቪዲዮ ውስጥ ያሉትን ያሳያል';

  @override
  String get videoStickerCrewSheetTitle => 'በዚህ ቪዲዮ ውስጥ';

  @override
  String get videoStickerCrewSheetEmpty => 'እዚህ የሚታይ ሰው የለም።';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ቀናት',
      one: '$count ቀን',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet =>
      'ማስታወሻ ተዘጋጅቷል። ጊዜው ሲደርስ እናሳውቅዎታለን።';

  @override
  String get videoStickerCountdownReminderRemoved => 'ማስታወሻው ተወግዷል።';

  @override
  String get videoStickerCountdownOver => 'ይህ የኋሊት ቆጠራ አልቋል።';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'ማስታወሻውን ለማግኘት የDivine ማሳወቂያዎችን ያብሩ።';

  @override
  String get videoStickerCountdownReminderBody =>
      'ጊዜው ደርሷል! ያስቀመጡት የኋሊት ቆጠራ አሁን አልቋል።';

  @override
  String get videoStickerRsvpButton => 'እገኛለሁ';

  @override
  String get videoStickerRsvpGoingButton => 'ተመዝግበዋል';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ተሳታፊዎች',
      one: '$count ተሳታፊ',
      zero: 'ቀድመው ይመዝገቡ',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count ተሳታፊዎች';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return 'እገኛለሁ፦ $title';
  }

  @override
  String get videoStickerRsvpSignIn => 'እንደሚገኙ ለማሳወቅ ይግቡ።';

  @override
  String get videoStickerRsvpUnavailable => 'ዝግጅቶችን መቀላቀል ለመለያዎ አይገኝም።';

  @override
  String get videoStickerRsvpFailed => 'አልደረሰም። እንደገና ይሞክሩ።';

  @override
  String get videoStickerRsvpJoined => 'ተመዝግበዋል! ሲጀምር እናስታውስዎታለን።';

  @override
  String get videoStickerRsvpReminderBody => 'አሁን እየጀመረ ነው። እንደሚገኙ አሳውቀዋል።';

  @override
  String get videoStickerQuizRightAnswer => 'ትክክለኛ መልስ';

  @override
  String get videoStickerQuizWrongAnswer => 'የተሳሳተ መልስ';

  @override
  String get videoStickerPollSignInToVote => 'ድምፅ ለመስጠት ይግቡ።';

  @override
  String get videoStickerPollNotReady => 'አሁንም በመገናኘት ላይ። ትንሽ ቆይተው እንደገና ይሞክሩ።';

  @override
  String get videoStickerPollVoteFailed => 'ድምፅዎ አልደረሰም። እንደገና ይሞክሩ።';

  @override
  String get videoStickerPollVotesArePublic =>
      'ድምፆች ይፋዊ ናቸው። ማንኛውም ሰው የመረጡትን ማየት ይችላል።';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ድምፆች',
      one: '$count ድምፅ',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => 'ለመመለስ ይንኩ';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return 'መልስ፦ $question';
  }

  @override
  String get videoStickerAddYoursButton => 'የእርስዎ ተራ';

  @override
  String get videoStickerAddYoursWatchSeries => 'ተከታታዩን ይመልከቱ';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'ተከታታዩን ይመልከቱ፦ $prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return 'ክፍል $episode ከ$total';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return 'ተከታታይ $seriesName፣ ክፍል $episode ከ$total';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return 'ክፍል $episode';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return 'ክፍል $episode';
  }

  @override
  String get seriesStripLabel => 'ክፍሎች';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return 'ክፍል $episode፣ የታየ';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return 'ክፍል $episode፣ እየተጫወተ ነው';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return 'ክፍል $episode፣ ገና ያልታየ';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return 'ክፍል $episode፣ አዲስ';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return 'ክፍል $episode፣ አይገኝም';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted ክፍሎች',
      one: '$formatted ክፍል',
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
  String get seriesSheetSeriesPage => 'የተከታታዩ ገጽ';

  @override
  String get seriesSheetPlaying => 'እየተጫወተ ነው';

  @override
  String get seriesSheetNew => 'አዲስ';

  @override
  String get seriesStripShowAllEpisodes => 'ሁሉንም ክፍሎች አሳይ';

  @override
  String seriesStartNudgeMessage(String episode) {
    return 'ከክፍል $episode ይጀምራሉ?';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return 'ከክፍል $first ይጀምሩ';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return 'ክፍል $episode ሲወጣ ማሳወቂያ ያግኙ';
  }

  @override
  String get seriesNotifyBellSubscribed => 'አዲስ ክፍሎች ሲወጡ እናሳውቅዎታለን።';

  @override
  String get seriesShelfTitle => 'ተከታታዮች';

  @override
  String get seriesShelfSeeAll => 'ሁሉንም ይመልከቱ';

  @override
  String seriesShelfProgress(String episode, String total) {
    return 'እስከ ክፍል $episode ከ$total';
  }

  @override
  String get seriesShelfEmpty => 'እስካሁን ተከታታይ የለም';

  @override
  String get exploreTabSeries => 'ተከታታዮች';

  @override
  String get seriesDiscoveryEmptyTitle => 'እስካሁን ተከታታይ የለም';

  @override
  String get seriesDiscoveryEmptyBody =>
      'ፈጣሪዎች ክፍሎችን መለጠፍ ሲጀምሩ ተከታታዮቻቸው እዚህ ይታያሉ።';

  @override
  String get seriesDiscoveryErrorTitle => 'ተከታታዮችን መጫን አልተቻለም';

  @override
  String get seriesDiscoveryErrorBody => 'ግንኙነትዎን ያረጋግጡና እንደገና ይሞክሩ።';

  @override
  String get seriesDiscoveryRetry => 'እንደገና ይሞክሩ';

  @override
  String get seriesDiscoveryLoadingLabel => 'ተከታታዮችን በመጫን ላይ';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return 'ክፍል $episode፣ ቀጣይ';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status: $title';
  }

  @override
  String get videoSeriesNotCreated =>
      'ተከታታዩን መፍጠር አልተቻለም። ግንኙነትዎን ያረጋግጡና እንደገና ይሞክሩ።';

  @override
  String get videoSeriesPartTooShort =>
      'ከመለጠፍዎ በፊት እያንዳንዱ ክፍል ቢያንስ ግማሽ ሰከንድ እንዲቆይ ያድርጉ።';

  @override
  String get videoSeriesScheduled =>
      'የ60s ተከታታይ ወዲያውኑ ይለጠፋል፣ ስለዚህ የመለጠፊያ ሰዓት ሊኖረው አይችልም። የመለጠፊያ ሰዓቱን ወደ «አሁን» ይቀይሩት።';

  @override
  String get videoMetadataSeriesLabel => 'ተከታታይ';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'ተከታታይ ይምረጡ';

  @override
  String get videoMetadataSeriesNone => 'ምንም';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · እንደ ክፍል $episode ይለጠፋል';
  }

  @override
  String get videoMetadataSeriesUnnamed => 'ስም የሌለው ተከታታይ';

  @override
  String get videoSeriesPickerTitle => 'ወደ ተከታታይ ያክሉ';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ክፍሎች',
      one: '$count ክፍል',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'ይህ ቪዲዮ ክፍል $episode ይሆናል';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return 'ክፍል $episode ይሆናል';
  }

  @override
  String get videoSeriesPickerNoSeries => 'ተከታታይ የለም';

  @override
  String get seriesAddEpisodesAction => 'ክፍሎችን ያክሉ';

  @override
  String get seriesAddEpisodesHint => 'ቪዲዮዎቹን እንዲጫወቱ በሚፈልጉት ቅደም ተከተል ይንኩ።';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ክፍሎች ያክሉ',
      one: '$count ክፍል ያክሉ',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ክፍሎች ታክለዋል',
      one: '$count ክፍል ታክሏል',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ቪዲዮዎችን ማከል አልተቻለም። እንደገና ይሞክሩ።',
      one: '$count ቪዲዮ ማከል አልተቻለም። እንደገና ይሞክሩ።',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => 'የሚታከል ሌላ ቪዲዮ የለም';

  @override
  String get seriesCreateNext => 'ቀጣይ';

  @override
  String get seriesCreateSkip => 'ዝለል';

  @override
  String get seriesCreateEmptyTitle => 'ክፍሎችን በኋላ ያክላሉ?';

  @override
  String get seriesCreateEmptyBody =>
      'ባዶ ተከታታዮች በ«ያስሱ» ገጽ እና በሕዝባዊ መገለጫዎ ላይ አይታዩም። አገናኙ ያለው ማንኛውም ሰው ሊከፍታቸው ይችላል።';

  @override
  String get seriesManageEpisodesTitle => 'ክፍሎችን ያስተዳድሩ';

  @override
  String get seriesManageEpisodesEmpty => 'ምንም ክፍል አልቀረም';

  @override
  String get seriesManageEpisodesSuccess => 'ክፍሎቹ ተዘምነዋል';

  @override
  String get seriesManageEpisodesFailure => 'ለውጦችዎን ማስቀመጥ አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String seriesEpisodePosted(String date) {
    return 'የተለጠፈው $date';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return 'ክፍል $episodeን ያስወግዱ';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return 'ክፍል $episode ይወገድ?';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody =>
      'ለውጦቹን ሲያስቀምጡ ከተከታታዩ ይወጣል። ቪዲዮው አይሰረዝም።';

  @override
  String get seriesRemoveEpisodeConfirmButton => 'ያስወግዱ';

  @override
  String get seriesMoveEpisodesTitle => 'ወደዚህ ተከታታይ ይዛወር?';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ቪዲዮዎች የሌላ ተከታታይ ክፍሎች ናቸው። ከዚያ ይወገዳሉ።',
      one: '$count ቪዲዮ የሌላ ተከታታይ ክፍል ነው። ከዚያ ይወገዳል።',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => 'አዛውር';

  @override
  String get videoSeriesNewSeries => 'አዲስ ተከታታይ';

  @override
  String get videoSeriesNameLabel => 'የተከታታዩ ስም';

  @override
  String get videoSeriesEpisodeTagsLabel => 'የክፍሎች መለያዎች';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      'አዲስ ክፍሎች በእነዚህ መለያዎች ይጀምራሉ። በእያንዳንዱ ልጥፍ ላይ አሁንም መቀየር ይችላሉ።';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ተሳታፊዎች',
      one: '$count ተሳታፊ',
      zero: 'ቀድመው ይጀምሩ',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count ተሳታፊዎች';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel => 'ተሳታፊዎችን ይመልከቱ';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'የእርስዎ ተራ፦ $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ምላሾች',
      one: '$count ምላሽ',
      zero: 'እስካሁን ምንም ምላሽ የለም',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '$count ምላሾች';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count የቪዲዮ ምላሾችን ይመልከቱ',
      one: '$count የቪዲዮ ምላሽ ይመልከቱ',
      zero: 'የቪዲዮ ምላሾች፣ እስካሁን የሉም',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return '$count የቪዲዮ ምላሾችን ይመልከቱ';
  }

  @override
  String get videoStickerQuestionSignIn => 'ለመመለስ ይግቡ።';

  @override
  String get videoStickerQuestionUnavailable => 'ጥያቄዎችን መመለስ ለመለያዎ አይገኝም።';

  @override
  String get videoStickerQuestionAnswerTitle => 'መልስ';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'የእርስዎ መልስ';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return 'መልስዎ ለ$name ብቻ ይታያል። ስምዎ ሳይጠቀስ በቪዲዮ ሊጋራ ይችላል።';
  }

  @override
  String get videoStickerQuestionAnswerSend => 'ይላኩ';

  @override
  String get videoStickerQuestionAnswerSent => 'መልሱ ተልኳል።';

  @override
  String get videoStickerQuestionAnswerTooLong => 'ያ መልስ ለመላክ በጣም ረጅም ነው።';

  @override
  String get videoStickerQuestionAnswerFailed => 'መልስዎ አልደረሰም። እንደገና ይሞክሩ።';

  @override
  String get videoStickerAddYoursSignIn => 'ለመሳተፍ ይግቡ።';

  @override
  String get videoStickerRepliesManageTitle => 'የቪዲዮ ምላሾች';

  @override
  String get videoStickerRepliesEmpty => 'እስካሁን የቪዲዮ ምላሾች የሉም።';

  @override
  String get videoStickerRepliesLoadFailed => 'ምላሾቹን መጫን አልተቻለም።';

  @override
  String get videoStickerRepliesRetry => 'እንደገና ይሞክሩ';

  @override
  String get videoStickerRepliesPin => 'ይሰኩ';

  @override
  String get videoStickerRepliesUnpin => 'ያንሱ';

  @override
  String get videoStickerRepliesHide => 'ይደብቁ';

  @override
  String get videoStickerRepliesShow => 'ያሳዩ';

  @override
  String get videoStickerRepliesPinned => 'የተሰካ';

  @override
  String get videoStickerRepliesHidden => 'የተደበቀ';

  @override
  String get videoStickerRepliesSaveFailed => 'ማስቀመጥ አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return 'የ$nameን ምላሽ ይመልከቱ';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'ይህ ሊንክ ከDivine ውጭ ይከፈታል። ከመሄድዎ በፊት አድራሻውን ያረጋግጡ።';

  @override
  String get metadataOriginalSound => 'ኦሪጅናል ድምጽ';

  @override
  String get metadataVerificationLabel => 'ማረጋገጥ';

  @override
  String get metadataDeviceAttestation => 'የመሣሪያ ማረጋገጫ';

  @override
  String get metadataPgpSignature => 'PGP ፊርማ';

  @override
  String get metadataC2paCredentials => 'C2PA የይዘት ምስክርነቶች';

  @override
  String get metadataProofManifest => 'ማረጋገጫ አንጸባራቂ';

  @override
  String get metadataVerificationInfoTooltip => 'እነዚህ ማረጋገጫዎች ምን ማለት ናቸው?';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle => 'እነዚህ ማረጋገጫዎች ምን ማለት እንደሆኑ';

  @override
  String get metadataVerificationInfoIntro =>
      'የማረጋገጫ ምልክት ያ የማስረጃው ክፍል ምርመራውን ማለፉን ያሳያል።';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'ትክክለኛ የመሣሪያ ማረጋገጫ እውነተኛው የDivine መተግበሪያ ይህን ፋይል እንዳስተናገደ ሊያሳይ ይችላል። ቀረጻው እንዴት እንደተቀረጸ ግን አያሳይም።';

  @override
  String get metadataVerificationInfoPgpSignature =>
      'ትክክለኛ የPGP ፊርማ የተጠናቀቀው ቪዲዮ ከተፈረመ በኋላ እንዳልተለወጠ ለማረጋገጥ ይረዳል።';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      'በፋይሉ ውስጥ አብሮ የሚጓዝ የኢንዱስትሪ ደረጃ የመነሻ መዝገብ — ስለዚህ ከDivine ውጪ ያሉ መተግበሪያዎችም ሊያረጋግጡት ይችላሉ።';

  @override
  String get metadataVerificationInfoProofManifest =>
      'ከቪዲዮው ጋር የታተመው የProofMode መዝገብ፦ የፋይሉ አሻራ እና አብረውት ያሉት ማረጋገጫዎች።';

  @override
  String get metadataVerificationInfoFootnote =>
      'ምልክቱ ከሌለ ያንን ክፍል ማረጋገጥ አልቻልንም። ቪዲዮው ሐሰተኛ ነው ማለት አይደለም።';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return 'ተጨማሪ በ$url ይመልከቱ';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check: አልፏል';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check: አልተረጋገጠም';
  }

  @override
  String get metadataCreatorLabel => 'ፈጣሪ';

  @override
  String get metadataCollaboratorsLabel => 'ተባባሪዎች';

  @override
  String get metadataInspiredByLabel => 'ተመስጦ';

  @override
  String get metadataRepostedByLabel => 'በድጋሚ የተለጠፈው በ';

  @override
  String get metadataInListsLabel => 'በዝርዝሮች ውስጥ';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count ተጨማሪ',
      one: '+$count ተጨማሪ',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'ሁሉንም ይመልከቱ';

  @override
  String get videoListsTitle => 'ይህ ቪዲዮ ያለባቸው ዝርዝሮች';

  @override
  String get videoListsEmpty => 'ምንም ይፋዊ ዝርዝሮች አልተገኙም';

  @override
  String get videoListsIncomplete => 'በቅርብ የተዘመኑት ዝርዝሮች እየታዩ ነው።';

  @override
  String metadataMoreReposters(int count) {
    return '+$count ተጨማሪ';
  }

  @override
  String metadataLoopsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ሉፖች',
      one: 'ሉፕ',
    );
    return '$_temp0';
  }

  @override
  String get metadataLikesLabel => 'መውደዶች';

  @override
  String get metadataCommentsLabel => 'አስተያየቶች';

  @override
  String get metadataRepostsLabel => 'ድጋሚ ልጥፎች';

  @override
  String get metadataVineStatsLabel => 'በVine';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops ሉፖች · $likes መውደዶች · $comments አስተያየቶች · $reposts ድጋሚ ልጥፎች';
  }

  @override
  String get metadataDivineStatsLabel => 'በDivine';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views እይታዎች · $likes መውደዶች · $comments አስተያየቶች · $reposts ድጋሚ ልጥፎች';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes መውደዶች · $comments አስተያየቶች · $reposts ድጋሚ ልጥፎች';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return 'የተለጠፈው $date ላይ ነው።';
  }

  @override
  String get devOptionsTitle => 'የገንቢ አማራጮች';

  @override
  String get devOptionsDisableDeveloperMode => 'የገንቢ ሁነታን አሰናክል';

  @override
  String get devOptionsDisableDeveloperModeSubtitle => 'የገንቢ አማራጮችን ከቅንብሮች ደብቅ';

  @override
  String get devOptionsDisableDeveloperModeToast => 'የገንቢ ሁነታ ተሰናክሏል';

  @override
  String get devOptionsShorebirdTitle => 'የShorebird ማስተካከያዎች';

  @override
  String get devOptionsShorebirdPatchLabel => 'እየሰራ ያለ ማስተካከያ';

  @override
  String get devOptionsShorebirdNoPatch => 'ምንም ማስተካከያ አልተጫነም';

  @override
  String get devOptionsShorebirdUnavailable => 'በዚህ ግንባታ ውስጥ አይገኝም';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'ማስተካከያዎች በshorebird release በተፈጠረ ግንባታ ውስጥ ብቻ ይሰራሉ።';

  @override
  String get devOptionsShorebirdLoading => 'የማስተካከያ ሁኔታ እየተነበበ ነው…';

  @override
  String get devOptionsShorebirdNotChecked => 'የሙከራ ትራኩ ገና አልተፈተሸም።';

  @override
  String get devOptionsShorebirdCheck => 'የሙከራ ትራኩን ፈትሽ';

  @override
  String get devOptionsShorebirdApply => 'የሙከራ ማስተካከያውን ተግብር';

  @override
  String get devOptionsShorebirdUseStable => 'ወደ የተረጋጋ ዝማኔዎች ተመለስ';

  @override
  String get devOptionsShorebirdChecking => 'የሙከራ ትራኩ እየተፈተሸ ነው…';

  @override
  String get devOptionsShorebirdUpdateAvailable => 'የሙከራ ማስተካከያ ለመተግበር ዝግጁ ነው።';

  @override
  String get devOptionsShorebirdUpToDate => 'ለዚህ ልቀት የሙከራ ማስተካከያ የለም።';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'ወርዷል። ለመጫን መተግበሪያውን እንደገና ያስጀምሩ።';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'መመለሻ ዝግጁ ነው። ወደ መሰረታዊ ልቀት ለመመለስ እንደገና ያስጀምሩ።';

  @override
  String get devOptionsShorebirdApplying => 'እየወረደ እና እየተጫነ ነው…';

  @override
  String get devOptionsShorebirdApplied => 'ተጭኗል። ለመጫን መተግበሪያውን እንደገና ያስጀምሩ።';

  @override
  String get devOptionsShorebirdUnchanged =>
      'ምንም አልተጫነም። የሙከራ ትራኩን ፈትሸው እንደገና ይሞክሩ።';

  @override
  String get devOptionsShorebirdSelectingStableTrack => 'የተረጋጋ ትራክ በመምረጥ ላይ…';

  @override
  String get devOptionsShorebirdStableRestored =>
      'የተረጋጋ ትራክ ተመርጧል። የተረጋጋ ፓች ለመፈተሽ መተግበሪያውን ዳግም ያስጀምሩ።';

  @override
  String get devOptionsShorebirdFailure => 'አልተሳካም። ለዝርዝሮች ምዝግቦቹን ይመልከቱ።';

  @override
  String get devOptionsPageLoadTimes => 'የገጽ ጭነት ጊዜያት';

  @override
  String get devOptionsNoPageLoads =>
      'እስካሁን ምንም የገጽ ጭነቶች አልተመዘገበም።\nየጊዜ ውሂብን ለማየት በመተግበሪያው ውስጥ ያስሱ።';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return 'የሚታይ፡ ${visibleMs}ms | ውሂብ፡ ${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => 'በጣም ቀርፋፋ ስክሪኖች';

  @override
  String get devOptionsVideoPlaybackFormat => 'የቪዲዮ መልሶ ማጫወት ቅርጸት';

  @override
  String get devOptionsSwitchEnvironmentTitle => 'አካባቢ ይቀየር?';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return 'ወደ $envName ቀይር?\n\nይህ የተሸጎጠ የቪዲዮ ውሂብን ያጸዳል እና ከአዲሱ ሪሌይ ጋር እንደገና ይገናኛል።';
  }

  @override
  String get devOptionsCancel => 'ሰርዝ';

  @override
  String get devOptionsSwitch => 'ቀይር';

  @override
  String devOptionsSwitchedTo(String envName) {
    return 'ወደ $envName ተቀይሯል';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return 'ወደ $formatName ተቀይሯል - መሸጎጫ ጸድቷል።';
  }

  @override
  String get featureFlagTitle => 'የባህሪ ባንዲራዎች';

  @override
  String get featureFlagResetAllTooltip => 'ሁሉንም ባንዲራዎች ወደ ነባሪዎች ዳግም ያስጀምሩ';

  @override
  String get featureFlagError => 'ስህተት';

  @override
  String get relaySettingsTitle => 'ቅብብሎሽ';

  @override
  String get relaySettingsInfoTitle => 'Divine ክፍት ስርዓት ነው - ግንኙነቶችዎን ይቆጣጠራሉ።';

  @override
  String get relaySettingsInfoDescription =>
      'እነዚህ ማስተላለፊያዎች የእርስዎን ይዘት ባልተማከለው Nostr አውታረ መረብ ላይ ያሰራጫሉ። እንደፈለጉ ማሰራጫዎችን ማከል ወይም ማስወገድ ይችላሉ።';

  @override
  String get relaySettingsLearnMoreNostr => 'ስለ Nostr ተጨማሪ ተማር →';

  @override
  String get relaySettingsFindPublicRelays => 'የህዝብ ሪሌዮችን በ nostr.co.uk ፈልግ →';

  @override
  String get relaySettingsAppNotFunctional => 'መተግበሪያ ተግባራዊ አይደለም።';

  @override
  String get relaySettingsRequiresRelay =>
      'Divine ቪዲዮዎችን ለመጫን፣ ይዘትን ለመለጠፍ እና ውሂብ ለማመሳሰል ቢያንስ አንድ ቅብብል ያስፈልገዋል።';

  @override
  String get relaySettingsRestoreDefaultRelay => 'ነባሪ ቅብብሎሽ እነበረበት መልስ';

  @override
  String get relaySettingsAddCustomRelay => 'ብጁ ቅብብል ያክሉ';

  @override
  String get relaySettingsAddRelay => 'ቅብብል ጨምር';

  @override
  String get relaySettingsRetry => 'እንደገና ይሞክሩ';

  @override
  String get relaySettingsNoStats => 'እስካሁን ምንም ስታቲስቲክስ የለም።';

  @override
  String get relaySettingsConnection => 'ግንኙነት';

  @override
  String get relaySettingsConnected => 'ተገናኝቷል።';

  @override
  String get relaySettingsDisconnected => 'ግንኙነቱ ተቋርጧል';

  @override
  String get relaySettingsSessionDuration => 'የክፍለ ጊዜው ቆይታ';

  @override
  String get relaySettingsLastConnected => 'መጨረሻ የተገናኘው።';

  @override
  String get relaySettingsDisconnectedLabel => 'ግንኙነቱ ተቋርጧል';

  @override
  String get relaySettingsReason => 'ምክንያት';

  @override
  String get relaySettingsActiveSubscriptions => 'ንቁ የደንበኝነት ምዝገባዎች';

  @override
  String get relaySettingsTotalSubscriptions => 'ጠቅላላ የደንበኝነት ምዝገባዎች';

  @override
  String get relaySettingsEventsReceived => 'ክስተቶች ተቀብለዋል';

  @override
  String get relaySettingsEventsSent => 'ክስተቶች ተልከዋል።';

  @override
  String get relaySettingsRequestsThisSession => 'ይህንን ክፍለ ጊዜ ጠይቋል';

  @override
  String get relaySettingsFailedRequests => 'ያልተሳኩ ጥያቄዎች';

  @override
  String get relaySettingsLoadingRelayInfo => 'የማስተላለፊያ መረጃን በመጫን ላይ...';

  @override
  String get relaySettingsAboutRelay => 'ስለ ሪሌይ';

  @override
  String get relaySettingsSupportedNips => 'የሚደገፉ NIPዎች';

  @override
  String get relaySettingsSoftware => 'ሶፍትዌር';

  @override
  String get relaySettingsViewWebsite => 'ድህረ ገጽ ይመልከቱ';

  @override
  String get relaySettingsRemoveRelayTitle => 'ሪሌይ ይወገድ?';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return 'እርግጠኛ ነዎት ይህን ቅብብል ማስወገድ ይፈልጋሉ?\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle => 'የDivine ቅብብሎሽ ይወገድ?';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'የDivine ቅብብሎሽን ማስወገድ የመተግበሪያውን አጠቃቀም ያዳክማል። ቪዲዮዎች፣ ልጥፎች እና ማመሳሰል አስተማማኝ ላይሆኑ ይችላሉ። ይህን ማድረግ ያለባቸው ልምድ ያላቸው የNostr ተጠቃሚዎች ብቻ ናቸው።\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'ቅብብሎሽ አስወግድ';

  @override
  String get relaySettingsCancel => 'ሰርዝ';

  @override
  String get relaySettingsRemove => 'አስወግድ';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'የተወገደ ቅብብል፡ $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay => 'ቅብብሎሽ ማስወገድ አልተሳካም።';

  @override
  String get relaySettingsForcingReconnection =>
      'የዝውውር ዳግም ግንኙነትን በማስገደድ ላይ...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    return 'ከ $count ሪሌይ(ዎች) ጋር ተገናኝቷል!';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      'ከቅብብሎሽ ጋር መገናኘት አልተሳካም። እባክዎ የአውታረ መረብ ግንኙነትዎን ያረጋግጡ።';

  @override
  String get relaySettingsStillConnecting =>
      'አሁንም ከቅብብሎሽ ጋር በመገናኘት ላይ ነው። እባክዎ ትንሽ ይጠብቁ።';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'በዚህ መሣሪያ ላይ ተቀምጧል። ማተም እንደገና ሲሰራ ወደ መለያዎ እናስመሳስለዋለን።';

  @override
  String get relaySettingsAddRelayTitle => 'ቅብብል ጨምር';

  @override
  String get relaySettingsAddRelayPrompt =>
      'ማከል የምትፈልገውን የሪሌይ WebSocket URL አስገባ:';

  @override
  String get relaySettingsBrowsePublicRelays =>
      'በ nostr.co.uk ላይ የህዝብ ማሰራጫዎችን ያስሱ';

  @override
  String get relaySettingsAdd => 'አክል';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'የተጨመረው ቅብብሎሽ፡ $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'ቅብብሎሽ ማከል አልተሳካም። እባክህ URLን ተመልከት እና እንደገና ሞክር።';

  @override
  String get relaySettingsInvalidUrl => 'ሪሌይ URL በ wss:// ወይም ws:// መጀመር አለበት።';

  @override
  String get relaySettingsInsecureUrl =>
      'የሪሌይ URL wss:// መጠቀም አለበት (ws:// ለlocalhost ብቻ ይፈቀዳል)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return 'ወደነበረበት የተመለሰ ነባሪ ቅብብሎሽ፡ $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      'ነባሪ ቅብብሎሽ ወደነበረበት መመለስ አልተሳካም። እባክዎ የአውታረ መረብ ግንኙነትዎን ያረጋግጡ።';

  @override
  String get relaySettingsCouldNotOpenBrowser => 'አሳሽ መክፈት አልተቻለም';

  @override
  String get relaySettingsFailedToOpenLink => 'አገናኝ መክፈት አልተሳካም።';

  @override
  String get relaySettingsExternalRelay => 'ውጫዊ ቅብብሎሽ';

  @override
  String get relaySettingsNotConnected => 'አልተገናኘም';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return 'ከ$duration በፊት ተቋርጧል';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    return '$count ደንበኝነቶች';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '$count ክስተቶች';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return 'ከ$duration በፊት';
  }

  @override
  String get nostrSettingsIntro =>
      'Divine ለያልተማከለ ማተም Nostr ፕሮቶኮልን ይጠቀማል። ይዘትዎ በሚመርጧቸው ቅብብሎሾች ላይ ይኖራል፣ ቁልፎችዎም ማንነትዎ ናቸው።';

  @override
  String get nostrSettingsSectionNetwork => 'አውታረ መረብ';

  @override
  String get nostrSettingsSectionAccount => 'መለያ';

  @override
  String get nostrSettingsSectionDangerZone => 'አደገኛ ቦታ';

  @override
  String get nostrSettingsRelays => 'ቅብብሎሾች';

  @override
  String get nostrSettingsRelaysSubtitle => 'የNostr ቅብብሎሽ ግንኙነቶችን ያስተዳድሩ';

  @override
  String get nostrSettingsRelayDiagnostics => 'የቅብብሎሽ ምርመራ';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle =>
      'የቅብብሎሽ ግንኙነትን እና የአውታረ መረብ ችግሮችን ያስሱ';

  @override
  String get nostrSettingsMediaServers => 'የሚዲያ አገልጋዮች';

  @override
  String get nostrSettingsMediaServersSubtitle => 'የBlossom ማስጫኛ አገልጋዮችን ያቀናብሩ';

  @override
  String get settingsDeveloperOptions => 'የገንቢ አማራጮች';

  @override
  String get settingsDeveloperOptionsSubtitle => 'የአካባቢ መቀየሪያ እና የማረሚያ ቅንብሮች';

  @override
  String get nostrSettingsKeyManagement => 'የቁልፍ አስተዳደር';

  @override
  String get nostrSettingsKeyManagementSubtitle =>
      'የNostr ቁልፎችዎን ወደ ውጭ ይላኩ፣ ምትኬ ያስቀምጡ እና ይመልሱ';

  @override
  String get nostrSettingsClientAttribution => 'የደንበኛ መለያ';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      'በሚያትሟቸው ክስተቶች ላይ የDivine ደንበኛ መለያ ያክሉ፣ ሌሎች የNostr መተግበሪያዎች በትክክል እንዲጠቅሷቸው። ያለሱ፣ የሚልኳቸው ሪፖርቶች አወያዮቻችን ሲገመግሟቸው ያነሰ ክብደት ይኖራቸዋል። ያለሱ የሚያስቀምጧቸው ዝርዝሮች በያስሱ ክፍል ውስጥ አይታዩም።';

  @override
  String get nostrSettingsMoveAccount => 'መለያዎን ያንቀሳቅሱ';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'ማህደርዎን ያውርዱ እና ልጥፎችዎን እና ቪዲዮዎችዎን ወደ ሌላ relay ወይም የሚዲያ አገልጋይ ያንቀሳቅሱ።';

  @override
  String get nostrSettingsRemoveKeys => 'ቁልፎችን ከመሣሪያው አስወግድ';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'የግል ቁልፍዎን ከዚህ መሣሪያ ብቻ ይሰርዙ። ይዘትዎ በቅብብሎሾች ላይ ይቆያል፣ ግን መለያዎን እንደገና ለመጠቀም የnsec ምትኬዎን ያስፈልግዎታል።';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'ይህን መለያ ከዚህ መሣሪያ ማስወገድ አልተቻለም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get nostrSettingsDeleteAccount => 'መለያ እና ውሂብ ሰርዝ';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'የይዘትዎን የመሰረዝ ጥያቄዎች ይልካል እና ከዚህ መሣሪያ ያስወጣዎታል። ቅብብሎሾች፣ ደንበኞች፣ የፍለጋ ማውጫዎች እና ሌሎች የገቡ መሣሪያዎች ቅጂዎችን ሊይዙ ይችላሉ።';

  @override
  String get relayDiagnosticTitle => 'ቅብብል ምርመራዎች';

  @override
  String get relayDiagnosticRefreshTooltip => 'ምርመራዎችን ያድሱ';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return 'የመጨረሻው መታደስ፡ $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'የማስተላለፊያ ሁኔታ';

  @override
  String get relayDiagnosticInitialized => 'ተጀመረ';

  @override
  String get relayDiagnosticReady => 'ዝግጁ';

  @override
  String get relayDiagnosticNotInitialized => 'አልተጀመረም።';

  @override
  String get relayDiagnosticDatabaseEvents => 'የውሂብ ጎታ ክስተቶች';

  @override
  String get relayDiagnosticActiveSubscriptions => 'ንቁ የደንበኝነት ምዝገባዎች';

  @override
  String get relayDiagnosticExternalRelays => 'የውጭ ማስተላለፊያዎች';

  @override
  String get relayDiagnosticConfigured => 'የተዋቀረ';

  @override
  String relayDiagnosticRelayCount(int count) {
    return '$count ቅብብል(ዎች)';
  }

  @override
  String get relayDiagnosticConnectedLabel => 'ተገናኝቷል።';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => 'የቪዲዮ ዝግጅቶች';

  @override
  String get relayDiagnosticHomeFeed => 'የቤት ምግብ';

  @override
  String relayDiagnosticVideosCount(int count) {
    return '$count ቪዲዮዎች';
  }

  @override
  String get relayDiagnosticDiscovery => 'ግኝት';

  @override
  String get relayDiagnosticLoading => 'በመጫን ላይ';

  @override
  String get relayDiagnosticYes => 'አዎ';

  @override
  String get relayDiagnosticNo => 'አይ';

  @override
  String get relayDiagnosticTestDirectQuery => 'ቀጥተኛ መጠይቅን ሞክር';

  @override
  String get relayDiagnosticNetworkConnectivity => 'የአውታረ መረብ ግንኙነት';

  @override
  String get relayDiagnosticRunNetworkTest => 'የአውታረ መረብ ሙከራን አሂድ';

  @override
  String get relayDiagnosticBlossomServer => 'Blossom አገልጋይ';

  @override
  String get relayDiagnosticTestAllEndpoints => 'ሁሉንም የመጨረሻ ነጥቦችን ይሞክሩ';

  @override
  String get relayDiagnosticStatus => 'ሁኔታ';

  @override
  String get relayDiagnosticUrl => 'URL';

  @override
  String get relayDiagnosticError => 'ስህተት';

  @override
  String get relayDiagnosticFunnelCakeApi => 'FunnelCake ኤፒአይ';

  @override
  String get relayDiagnosticBaseUrl => 'መሰረታዊ URL';

  @override
  String get relayDiagnosticSummary => 'ማጠቃለያ';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount እሺ (አማካኝ ${avgMs}ms)';
  }

  @override
  String get relayDiagnosticRetestAll => 'ሁሉንም እንደገና ሞክር';

  @override
  String get relayDiagnosticRetrying => 'እንደገና በመሞከር ላይ...';

  @override
  String get relayDiagnosticRetryConnection => 'ግንኙነትን እንደገና ይሞክሩ';

  @override
  String get relayDiagnosticTroubleshooting => 'መላ መፈለግ';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• አረንጓዴ ሁኔታ = የተገናኘ እና የሚሰራ\n• ቀይ ሁኔታ = ግንኙነት አልተሳካም።\n• የአውታረ መረብ ሙከራ ካልተሳካ የበይነመረብ ግንኙነትን ያረጋግጡ\n• ማስተላለፎች ከተዋቀሩ ግን ካልተገናኙ \"ግንኙነቱን እንደገና ሞክር\" ን ይንኩ።\n• ለማረም ይህንን ስክሪን ያንሱ';

  @override
  String get relayDiagnosticAllEndpointsHealthy =>
      'ሁሉም REST የመጨረሻ ነጥቦች ጤናማ ናቸው!';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      'አንዳንድ REST የመጨረሻ ነጥቦች አልተሳኩም - ዝርዝሮችን ከላይ ይመልከቱ';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    return 'በመረጃ ቋት ውስጥ $count የቪዲዮ ክስተቶች ተገኝተዋል';
  }

  @override
  String get relayDiagnosticQueryFailed => 'መጠይቁ አልተሳካም፡። እባክህ እንደገና ሞክር።';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    return 'ከ $count ሪሌይ(ዎች) ጋር ተገናኝቷል!';
  }

  @override
  String get relayDiagnosticFailedToConnect =>
      'ከማንኛውም ማስተላለፊያዎች ጋር መገናኘት አልተሳካም።';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      'የግንኙነት ድጋሚ መሞከር አልተሳካም። እባክህ እንደገና ሞክር።';

  @override
  String get relayDiagnosticConnectedAuthenticated => 'ተገናኝቷል እና የተረጋገጠ';

  @override
  String get relayDiagnosticConnectedOnly => 'ተገናኝቷል።';

  @override
  String get relayDiagnosticNotConnected => 'አልተገናኘም።';

  @override
  String get relayDiagnosticNoRelaysConfigured => 'ምንም ቅብብሎሽ አልተዋቀረም።';

  @override
  String get relayDiagnosticFailed => 'አልተሳካም።';

  @override
  String get notificationSettingsTitle => 'ማሳወቂያዎች';

  @override
  String get notificationSettingsResetTooltip => 'ወደ ነባሪዎች ዳግም አስጀምር';

  @override
  String get notificationSettingsDelivery => 'አቀራረብ';

  @override
  String get notificationSettingsDeliveryInstant => 'ወዲያውኑ';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      'እያንዳንዱ ማሳወቂያ፣ ልክ ሲከሰት';

  @override
  String get notificationSettingsDeliverySummarized => 'ማጠቃለያ';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      'ያነሱ ማሳወቂያዎች፦ መውደዶችንና ድጋሚ ልጥፎችን እናሰባስባለን፣ ማታ ጸጥ እንላለን';

  @override
  String get notificationSettingsTypes => 'የማሳወቂያ ዓይነቶች';

  @override
  String get notificationSettingsLikes => 'መውደዶች';

  @override
  String get notificationSettingsLikesSubtitle => 'አንድ ሰው ቪዲዮዎችዎን ሲወድ';

  @override
  String get notificationSettingsComments => 'አስተያየቶች';

  @override
  String get notificationSettingsCommentsSubtitle =>
      'አንድ ሰው በቪዲዮዎችዎ ላይ አስተያየት ሲሰጥ';

  @override
  String get notificationSettingsFollows => 'ይከተላል';

  @override
  String get notificationSettingsFollowsSubtitle => 'ሰው ሲከተልህ';

  @override
  String get notificationSettingsMentions => 'ይጠቅሳል';

  @override
  String get notificationSettingsMentionsSubtitle => 'እርስዎ ሲጠቀሱ';

  @override
  String get notificationSettingsReposts => 'ድጋሚ ልጥፎች';

  @override
  String get notificationSettingsRepostsSubtitle => 'አንድ ሰው ቪዲዮዎችህን በድጋሚ ሲለጥፍ';

  @override
  String get notificationSettingsNewPosts => 'አዲስ ቫይኖች';

  @override
  String get notificationSettingsNewPostsSubtitle => 'የምትከታተለው ሰው ሲለጥፍ';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle =>
      'በመቆለፊያ ማያ ገጽ ላይ የአዲስ ልጥፍ እንቅስቃሴን አሳይ';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      'ለልጥፍዎ የመጀመሪያ ሰዓት እይታዎች፣ መውደዶች እና አስተያየቶች';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'Live Activities ለ Divine በ iPhone ቅንብሮች ውስጥ ጠፍተዋል';

  @override
  String get notificationSettingsActions => 'ድርጊቶች';

  @override
  String get notificationSettingsMarkAllAsRead => 'ሁሉንም እንደተነበቡ ምልክት ያድርጉበት';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle =>
      'ሁሉንም ማሳወቂያዎች እንደተነበቡ ምልክት ያድርጉባቸው';

  @override
  String get notificationSettingsAllMarkedAsRead =>
      'ሁሉም ማሳወቂያዎች እንደተነበቡ ምልክት ተደርጎባቸዋል';

  @override
  String get notificationSettingsMarkAllAsReadFailed =>
      'ሁሉንም እንደተነበቡ ለማመልከት አልተሳካም';

  @override
  String get notificationSettingsResetToDefaults =>
      'ቅንብሮች ወደ ነባሪዎች ዳግም ተጀምረዋል።';

  @override
  String get notificationSettingsAbout => 'ስለ ማሳወቂያዎች';

  @override
  String get notificationSettingsAboutDescription =>
      'ማሳወቂያዎች የተጎላበተው በNostr ፕሮቶኮል ነው። የቅጽበታዊ ዝማኔዎች ከNostr ቅብብሎሽ ጋር ባለዎት ግንኙነት ይወሰናል። አንዳንድ ማሳወቂያዎች መዘግየቶች ሊኖራቸው ይችላል።';

  @override
  String get safetySettingsShowDivineHostedOnly =>
      'በDivine የተስተናገዱ ቪዲዮዎችን ብቻ አሳይ';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      'ከሌሎች የሚዲያ አስተናጋጆች የቀረቡ ቪዲዮዎችን ደብቅ';

  @override
  String get safetySettingsModeration => 'ሞደሬሽን';

  @override
  String get safetySettingsBlockedUsers => 'የታገዱ ተጠቃሚዎች';

  @override
  String get safetySettingsAgeVerification => 'የዕድሜ ማረጋገጫ';

  @override
  String get safetySettingsAgeConfirmation =>
      '18 ዓመት ወይም ከዚያ በላይ መሆኔን አረጋግጣለሁ።';

  @override
  String get safetySettingsAgeRequired => 'የአዋቂ ይዘት ለማየት ያስፈልጋል';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'የአልኮል፣ የትምባሆ፣ የአደንዛዥ ዕፅ፣ የስድብ እና የቁማር ማጣሪያዎችን ይከፍታል። የNSFW ይዘት ቅንብሮች በdivine.video ላይ ይተዳደራሉ።';

  @override
  String get safetySettingsAgeLockedForMinor => 'ለመለያዎ ተቆልፏል';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'መለያዎ ገና አልተረጋገጠም፣ ስለዚህ ይህ ቅንብር ለጊዜው ተይዟል።';

  @override
  String get safetySettingsAgeCheckTryAgain => 'እንደገና ይሞክሩ';

  @override
  String get safetySettingsAgeCheckInProgress => 'በመፈተሽ ላይ...';

  @override
  String get safetySettingsAgeCheckFailed =>
      'አሁን መለያዎን ማረጋገጥ አልተቻለም። ትንሽ ቆይተው እንደገና ይሞክሩ።';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle => 'ይፋዊ የሽምግልና አገልግሎት (በነባሪ)';

  @override
  String get safetySettingsPeopleIFollow => 'የምከተላቸው ሰዎች';

  @override
  String get safetySettingsPeopleIFollowSubtitle => 'ለሚከተሏቸው ሰዎች መለያዎች ይመዝገቡ';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler => 'ብጁ መሰየሚያ ያክሉ';

  @override
  String get safetySettingsAddCustomLabelerHint => 'npub አስገባ...';

  @override
  String get safetySettingsAddCustomLabelerListTitle => 'ብጁ መለያ አክል';

  @override
  String get safetySettingsRemoveLabeler => 'መለያ አስወግድ';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle => 'npub አድራሻ አስገባ';

  @override
  String get safetySettingsNoBlockedUsers => 'ምንም የታገዱ ተጠቃሚዎች የሉም';

  @override
  String get safetySettingsUnblock => 'እገዳ አንሳ';

  @override
  String get safetySettingsUserUnblocked => 'ተጠቃሚው ታግዷል';

  @override
  String get safetySettingsCancel => 'ሰርዝ';

  @override
  String get safetySettingsAdd => 'አክል';

  @override
  String get analyticsTitle => 'የፈጣሪ ትንታኔ';

  @override
  String get analyticsDiagnosticsTooltip => 'ምርመራዎች';

  @override
  String get analyticsDiagnosticsSemanticLabel => 'ምርመራዎችን ቀያይር';

  @override
  String get analyticsRetry => 'እንደገና ይሞክሩ';

  @override
  String get analyticsUnableToLoad => 'ትንታኔዎችን መጫን አልተቻለም።';

  @override
  String get analyticsServerUnavailable =>
      'የፈጣሪ ትንታኔ የአገልጋይ ችግር አጋጥሞታል። እባክዎ ከትንሽ ጊዜ በኋላ እንደገና ይሞክሩ።';

  @override
  String get analyticsConnectionIssue =>
      'የፈጣሪ ትንታኔ መገናኘት አልቻለም። ግንኙነትዎን ያረጋግጡና እንደገና ይሞክሩ።';

  @override
  String get analyticsSignInRequired => 'የፈጣሪ ትንታኔን ለማየት ይግቡ።';

  @override
  String get analyticsViewDataUnavailable =>
      'ለእነዚህ ልጥፎች ከቅብብሎሽ እይታዎች በአሁኑ ጊዜ አይገኙም። መውደድ/አስተያየት/እንደገና መለጠፍ መለኪያዎች አሁንም ትክክል ናቸው።';

  @override
  String get analyticsViewDataTitle => 'ውሂብ ይመልከቱ';

  @override
  String get analyticsOlderVideosMissing =>
      'እዚህ የተቆጠሩት አዳዲሶቹ ቪዲዮዎችዎ ብቻ ናቸው። የቆዩት አልተጫኑም።';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return 'ተዘምኗል $time • ውጤቶች ሲገኙ መውደዶችን፣ አስተያየቶችን፣ ድጋሚ ልጥፎችን እና እይታዎችን ከFunnelcake ይጠቀማሉ።';
  }

  @override
  String get analyticsVideos => 'ቪዲዮዎች';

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
  String get analyticsViews => 'እይታዎች';

  @override
  String get analyticsUniqueViewers => 'ልዩ ተመልካቾች';

  @override
  String get analyticsInteractions => 'መስተጋብር';

  @override
  String get analyticsEngagement => 'ተሳትፎ';

  @override
  String get analyticsFollowers => 'ተከታዮች';

  @override
  String get analyticsAvgPerPost => 'አማካኝ/ልጥፍ';

  @override
  String get analyticsInteractionMix => 'መስተጋብር ድብልቅ';

  @override
  String get analyticsLikes => 'መውደዶች';

  @override
  String get analyticsComments => 'አስተያየቶች';

  @override
  String get analyticsReposts => 'ድጋሚ ልጥፎች';

  @override
  String get analyticsPerformanceHighlights => 'የአፈጻጸም ድምቀቶች';

  @override
  String get analyticsMostViewed => 'በብዛት የታዩት።';

  @override
  String get analyticsMostDiscussed => 'በብዛት ተወያይተዋል።';

  @override
  String get analyticsMostReposted => 'በጣም በድጋሚ የተለጠፈ';

  @override
  String get analyticsNoVideosYet => 'እስካሁን ምንም ቪዲዮዎች የሉም';

  @override
  String get analyticsViewDataUnavailableShort => 'የእይታ ውሂብ አይገኝም';

  @override
  String analyticsViewsCount(int countValue, String count) {
    return '$count እይታዎች';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    return '$count አስተያየቶች';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '$count ድጋሚ ልጥፎች';
  }

  @override
  String get analyticsTopContent => 'ከፍተኛ ይዘት';

  @override
  String get analyticsPublishPrompt => 'ደረጃዎችን ለማየት ጥቂት ቪዲዮዎችን ያትሙ።';

  @override
  String get analyticsYourSounds => 'የእርስዎ ድምፆች';

  @override
  String get analyticsYourSoundsExplainer =>
      'እያንዳንዱን ድምፅዎን የሚጠቀሙ ቪዲዮዎች፣ ከመጀመሪያው ጀምሮ። በብዛት ጥቅም ላይ የዋሉት መጀመሪያ።';

  @override
  String get analyticsYourSoundsEmpty =>
      'እስካሁን ምንም ድምፆች የሉም። አንዱን ይስቀሉ ወይም ኦዲዮዎን ለዳግም ጥቅም ያቅርቡ፣ ከዚያ ምን ያህል እንደሚሄድ ይመልከቱ።';

  @override
  String get analyticsEngagementRateExplainer =>
      'የቀኝ ጎን % = የተሳትፎ መጠን (ግንኙነቶች በእይታዎች የተከፋፈሉ)።';

  @override
  String get analyticsEngagementRateNoViews =>
      'የተሳትፎ መጠን የእይታ ውሂብ ያስፈልገዋል; እይታዎች እስኪገኙ ድረስ እሴቶች እንደ N/A ያሳያሉ።';

  @override
  String get analyticsEngagementLabel => 'ተሳትፎ';

  @override
  String get analyticsViewsUnavailable => 'እይታዎች አይገኙም።';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '$count መስተጋብር';
  }

  @override
  String get analyticsPostAnalytics => 'ትንታኔ ይለጥፉ';

  @override
  String get analyticsOpenPost => 'ፖስት ክፈት';

  @override
  String get analyticsStatsOnTheirWay => 'ስታቲስቲክስ በቅርቡ ይደርሳል';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'እስካሁን ምንም እይታ የለም · ከታተመ $minutes ደቂቃ',
      one: 'እስካሁን ምንም እይታ የለም · ከታተመ $minutes ደቂቃ',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats => 'ለዚህ ልጥፍ ስታቲስቲክስ ማግኘት አልቻልንም';

  @override
  String get analyticsViewPost => 'ልጥፉን ይመልከቱ';

  @override
  String get analyticsStopLiveActivity => 'የመቆለፊያ ማያ ገጽ እንቅስቃሴን ያቁሙ';

  @override
  String get analyticsRecentDailyInteractions => 'የቅርብ ጊዜ ዕለታዊ ግንኙነቶች';

  @override
  String get analyticsNoActivityYet => 'በዚህ ክልል ውስጥ እስካሁን ምንም እንቅስቃሴ የለም።';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'መስተጋብር = መውደዶች + አስተያየቶች + በፖስታ ቀን የተለጠፈ።';

  @override
  String get analyticsDailyBarExplainer =>
      'የአሞሌ ርዝመት በዚህ መስኮት ውስጥ ካለህ ከፍተኛ ቀን ጋር አንጻራዊ ነው።';

  @override
  String get analyticsAudienceSnapshot => 'የታዳሚዎች ቅጽበታዊ ገጽ እይታ';

  @override
  String analyticsFollowersCount(String count) {
    return 'ተከታዮች፡ $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return 'በመከተል፡ $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'Funnelcake የታዳሚ ትንታኔ መጨረሻ ነጥቦችን ሲጨምር፣ የታዳሚ ምንጭ/ጂኦ/ጊዜ ዝርዝሮች ይሞላሉ።';

  @override
  String get analyticsSocialCountsInfoLabel => 'ስለ ተከታዮችዎ ብዛት';

  @override
  String get analyticsSocialCountsInfoTitle => 'ስለ ተከታዮችዎ ብዛት';

  @override
  String get analyticsFollowerCountsBody =>
      'የተከታዮችዎ ብዛት በDivine ላይ የሚከተሉዎትን ሰዎች ያሳያል።';

  @override
  String get analyticsSocialCountsLearnMore => 'ተጨማሪ ይወቁ';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return 'ተጨማሪ በ$url ይመልከቱ';
  }

  @override
  String get analyticsRetention => 'ማቆየት።';

  @override
  String get analyticsRetentionWithViews =>
      'የማቆያ ኩርባ እና የምልከታ ጊዜ መከፋፈል በሰከንድ/በባልዲ ማቆየት ከFunnelcake ሲመጣ ይታያል።';

  @override
  String get analyticsRetentionWithoutViews =>
      'የእይታ+ሰዓት-ጊዜ ትንታኔ በFunnelcake እስኪመለስ ድረስ የማቆየት ውሂብ አይገኝም።';

  @override
  String get analyticsDiagnostics => 'ምርመራዎች';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return 'ጠቅላላ ቪዲዮዎች፡ $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return 'ከእይታዎች ጋር፡ $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return 'የጎደሉ እይታዎች፡ $count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return 'ሃይድሬድ (ጅምላ)፡ $count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return 'የደረቀ (/እይታዎች)፡ $count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return 'ምንጮች፡ $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return 'ያልተሳኩ ምንጮች፦ $sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => 'የቋሚ መረጃን ተጠቀም';

  @override
  String get analyticsNa => 'N/A';

  @override
  String get authCreateNewAccount => 'አዲስ Divine መለያ ይፍጠሩ';

  @override
  String get authCreateNewAccountShort => 'አዲስ መለያ ፍጠር';

  @override
  String get authSignInDifferentAccount => 'በተለየ መለያ ይግቡ';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'ይህ ቁልፍ አስቀድሞ ከDivine መለያ ጋር ተገናኝቷል። መለያውን ለመመለስ በኢሜይልዎ ይግቡ።';

  @override
  String get authUseAnotherAccount => 'ሌላ መለያ ተጠቀም';

  @override
  String authContinueAs(String displayName) {
    return 'እንደ $displayName ቀጥል';
  }

  @override
  String get authRecoveryDraftsOwner => 'ረቂቆችዎ እና ክሊፖችዎ ለዚህ መለያ ተቀምጠዋል';

  @override
  String get authRecoveryOtherAccountWarning =>
      'እዚህ መግባት እነዚያ ረቂቆች እና ክሊፖች ይደብቃቸዋል';

  @override
  String get authWatchClassicsAsGuest => 'ክላሲኮችን እንደ እንግዳ ይመልከቱ';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => 'የአገልግሎት ውል';

  @override
  String get authPrivacyPolicy => 'የግላዊነት ፖሊሲ';

  @override
  String get authTermsAnd => ', እና';

  @override
  String get authSafetyStandards => 'የደህንነት ደረጃዎች';

  @override
  String get authAmberNotInstalled => 'Amber መተግበሪያ አልተጫነም።';

  @override
  String get authAmberConnectionFailed => 'ከAmber ጋር መገናኘት አልተሳካም';

  @override
  String get authPasswordResetSent =>
      'በዚያ ኢሜይል መለያ ካለ፣ የይለፍ ቃል ዳግም ማስጀመሪያ አገናኝ ተልኳል።';

  @override
  String get authSignInTitle => 'ይግቡ';

  @override
  String get authEmailLabel => 'ኢሜይል';

  @override
  String get authPasswordLabel => 'የይለፍ ቃል';

  @override
  String get authConfirmPasswordLabel => 'የይለፍ ቃል አረጋግጥ';

  @override
  String get authEmailRequired => 'ኢሜይል ያስፈልጋል';

  @override
  String get authEmailInvalid => 'እባክህ ትክክለኛ ኢሜይል አስገባ';

  @override
  String get authPasswordRequired => 'የይለፍ ቃል ያስፈልጋል';

  @override
  String get authConfirmPasswordRequired => 'እባክህ የይለፍ ቃልህን አረጋግጥ';

  @override
  String get authPasswordsDoNotMatch => 'የይለፍ ቃሎቹ አይዛመዱም';

  @override
  String get authForgotPassword => 'የይለፍ ቃል ረሱ?';

  @override
  String get authImportNostrKey => 'አስመጣ Nostr ቁልፍ';

  @override
  String get authConnectSignerApp => 'ከፈራሚ መተግበሪያ ጋር ይገናኙ';

  @override
  String get authSignInWithAmber => 'በAmber ግባ';

  @override
  String get authSignInWithBrowserExtension => 'በአሳሽ ቅጥያ ይግቡ';

  @override
  String get authNip07ConnectionFailed => 'ከአሳሽ ቅጥያዎ ጋር መገናኘት አልተቻለም።';

  @override
  String get authNip07ExtensionNotFound =>
      'የአሳሽ ቅጥያ አልተገኘም። Alby፣ nos2x ወይም ሌላ ከ NIP-07 ጋር ተኳሃኝ የሆነ ቅጥያ ይጫኑ።';

  @override
  String get authSignInOptionsTitle => 'የመግባት አማራጮች';

  @override
  String get authInfoEmailPasswordTitle => 'ኢሜይል እና የይለፍ ቃል';

  @override
  String get authInfoEmailPasswordDescription =>
      'በDivine መለያህ ግባ። በኢሜይል እና በይለፍ ቃል ከተመዘገብክ፣ እዚህ ተጠቀማቸው።';

  @override
  String get authInfoImportNostrKeyDescription =>
      'አስቀድሞ Nostr ማንነት አለህ? የእርስዎን nsec የግል ቁልፍ ከሌላ ደንበኛ ያስመጡ።';

  @override
  String get authInfoSignerAppTitle => 'Signer መተግበሪያ';

  @override
  String get authInfoSignerAppDescription =>
      'ለተሻሻለ ቁልፍ ደህንነት እንደ NIP-46 ተስማሚ የርቀት ፈራሚ በመጠቀም ይገናኙ።';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      'የእርስዎን Nostr ቁልፎች ደህንነቱ በተጠበቀ ሁኔታ ለማስተዳደር የAmber ፈራሚ መተግበሪያን በAndroid ይጠቀሙ።';

  @override
  String get authInfoBrowserExtensionTitle => 'አሳሽ ቅጥያ';

  @override
  String get authInfoBrowserExtensionDescription =>
      'እንደ Alby ወይም nos2x ያሉ የ NIP-07 አሳሽ ቅጥያ በመጠቀም ይግቡ። ቁልፎችዎ በቅጥያው ውስጥ ይቀራሉ — Divine በፍፁም አያያቸውም።';

  @override
  String get authSignInErrorInvalidCredentials =>
      'የተሳሳተ ኢሜይል ወይም የይለፍ ቃል። እንደገና ይሞክሩ።';

  @override
  String get authSignInErrorEmailNotVerified =>
      'ከመግባትዎ በፊት ኢሜይልዎን ያረጋግጡ — ለአገናኙ የገቢ መልእክት ሳጥንዎን ይመልከቱ።';

  @override
  String get authSignInErrorInvalidEmail => 'ይህ ትክክለኛ የኢሜይል አድራሻ አይመስልም።';

  @override
  String get authSignInErrorNetwork =>
      'አገልጋዩ ጋር መድረስ አልተቻለም። ግንኙነትዎን አረጋግጠው እንደገና ይሞክሩ።';

  @override
  String get authSignInErrorGeneric => 'የሆነ ችግር ተፈጥሯል። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get authContinueWithApple => 'በApple ይቀጥሉ';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple => 'በGoogle ወይም በApple ይቀጥሉ';

  @override
  String get authContinueWithGoogle => 'በGoogle ይቀጥሉ';

  @override
  String get authContinueWithNostr => 'በNostr ይቀጥሉ';

  @override
  String get authSocialSignInUnavailable => 'ይህ የመግቢያ አማራጭ በዚህ መሣሪያ ላይ አይገኝም።';

  @override
  String get authSocialMailboxCodeTitle => 'ኢሜይልዎን ይመልከቱ';

  @override
  String get authSocialMailboxCodeBody =>
      'ይህ አድራሻ የእርስዎ መሆኑን ለማረጋገጥ አሁን ኮድ ልከንልዎታል። መግባትን ለመጨረስ ኮዱን ያስገቡ። ኮዱ ለ5 ደቂቃዎች ያገለግላል።';

  @override
  String get authSocialMailboxCodeLabel => 'ኮድ';

  @override
  String get authSocialMailboxCodeSubmit => 'ይቀጥሉ';

  @override
  String get authSocialMailboxCodeInvalid =>
      'ኮዱ አልሰራም ወይም ጊዜው አልፎበታል። ያረጋግጡት፣ ወይም ተመልሰው እንደገና ይጀምሩ።';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'ይህ ኢሜይል አስቀድሞ የDivine መለያ አለው። በኢሜይልዎ እና በይለፍ ቃልዎ ይግቡ።';

  @override
  String get authSocialSignInEmailMissing =>
      'መለያዎን ለማዘጋጀት ኢሜይልዎ ያስፈልገናል። ሲገቡ ያጋሩት፣ ወይም ኢሜይል እና የይለፍ ቃል ይጠቀሙ።';

  @override
  String get authSocialSignInEmailNotVerified =>
      'ይህ ኢሜይል ገና አልተረጋገጠም። መጀመሪያ በGoogle ወይም በApple ያረጋግጡት፣ ከዚያ እንደገና ይሞክሩ።';

  @override
  String get authSignInOptionsHintPrefix => 'ባለፈው ጊዜ እንዴት እንደገቡ እርግጠኛ አይደሉም? ';

  @override
  String get authSignInOptionsHintCta => 'ሁሉንም የመግቢያ አማራጮች ይመልከቱ';

  @override
  String get authCreateAccountTitle => 'መለያ ይፍጠሩ';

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
  String get authContinueWithEmail => 'በኢሜይል ይቀጥሉ';

  @override
  String get authSkipConfirmTitle => 'ያለ መጠባበቂያ ቅጂ';

  @override
  String get authSkipConfirmRecommendEmail =>
      'ይህን መሣሪያ ካጡ ወይም የመተግበሪያውን ወይም የአሳሹን ውሂብ ካጸዱ ወደ መለያዎ ዳግም መግባት ላይችሉ ይችላሉ።';

  @override
  String get authRecoveryReminder =>
      'ይህን መሣሪያ መጠቀም እስከቻሉ ድረስ በቅንብሮች ውስጥ ኢሜይል እና የይለፍ ቃል ማከል ይችላሉ።';

  @override
  String get authAddEmailPassword => 'ኢሜይል እና የይለፍ ቃል ያክሉ';

  @override
  String get authUseThisDeviceOnly => 'ይህንን መሳሪያ ብቻ ይጠቀሙ';

  @override
  String get authCompleteRegistration => 'ምዝገባዎን ያጠናቅቁ';

  @override
  String get authVerifying => 'በማረጋገጥ ላይ...';

  @override
  String get authVerificationLinkSent => 'የማረጋገጫ አገናኝ ልከናል ወደ፡-';

  @override
  String get authClickVerificationLink =>
      'እባክዎን በኢሜልዎ ውስጥ ያለውን አገናኝ ጠቅ ያድርጉ\nምዝገባዎን ያጠናቅቁ.';

  @override
  String get authPleaseWaitVerifying => 'እባክህ ኢሜልህን እስክናረጋግጥ ጠብቅ...';

  @override
  String get authWaitingForVerification => 'ማረጋገጫን በመጠበቅ ላይ';

  @override
  String get authOpenEmailApp => 'የኢሜል መተግበሪያን ይክፈቱ';

  @override
  String get authVerificationPinPrompt => 'ወይም ከኢሜይልዎ የ6-አሃዝ ኮድ ያስገቡ';

  @override
  String get authVerificationPinFieldLabel => 'የ6-አሃዝ ኮድ';

  @override
  String get authVerificationPinSubmit => 'ኮዱን አረጋግጥ';

  @override
  String get authVerificationResendPrompt => 'አልደረሰዎትም?';

  @override
  String get authVerificationResend => 'እንደገና ላክ';

  @override
  String authVerificationResendCooldown(String time) {
    return 'ከ$time በኋላ እንደገና ላክ';
  }

  @override
  String get authVerificationResendFailed =>
      'ኢሜይሉን እንደገና መላክ አልቻልንም። እንደገና ይሞክሩ።';

  @override
  String get authVerificationResendExpired =>
      'ያ ምዝገባ ጊዜው አልፎበታል። አዲስ ኮድ ለማግኘት እንደገና ጀምር።';

  @override
  String get authVerificationResendUnavailable =>
      'አሁን እንደገና መላክ አይቻልም። ቀደም ብለን በላክንልህ ኢሜይል ውስጥ ያለውን የ6 አኃዝ ኮድ ተጠቀም።';

  @override
  String get authVerificationPollingStopped =>
      'ስለአንተ ማረጋገጡን አቁመናል። መግባትን ለማጠናቀቅ ከኢሜይልህ ውስጥ ያለውን የ6 አኃዝ ኮድ አስገባ።';

  @override
  String get authWelcomeToDivine => 'እንኳን ወደ Divine በደህና መጣህ!';

  @override
  String get authEmailVerified => 'ኢሜይልህ ተረጋግጧል።';

  @override
  String get authSigningYouIn => 'እርስዎን በማስገባት ላይ';

  @override
  String get authErrorTitle => 'ኧረ ወይኔ.';

  @override
  String get authVerificationFailed => 'ኢሜልህን ማረጋገጥ አልቻልንም።\nእባክዎ እንደገና ይሞክሩ።';

  @override
  String get authStartOver => 'እንደገና ጀምር';

  @override
  String get authEmailVerifiedLogin => 'ኢሜል ተረጋግጧል! ለመቀጠል እባክዎ ይግቡ።';

  @override
  String get authVerificationLinkExpired =>
      'ይህ የማረጋገጫ አገናኝ ከአሁን በኋላ የሚሰራ አይደለም።';

  @override
  String get authVerificationConnectionError =>
      'ኢሜይል ማረጋገጥ አልተቻለም። እባክዎ ግንኙነትዎን ያረጋግጡ እና እንደገና ይሞክሩ።';

  @override
  String get authTryAgain => 'እንደገና ይሞክሩ';

  @override
  String get authContactSupport => 'ድጋፍን ያነጋግሩ';

  @override
  String authCouldNotOpenEmail(String email) {
    return '$email መክፈት አልተቻለም';
  }

  @override
  String get authGeneratingConnection => 'ግንኙነት በማመንጨት ላይ...';

  @override
  String get authConnectedAuthenticating => 'ተገናኝቷል! በማረጋገጥ ላይ...';

  @override
  String get authConnectionTimedOut => 'ግንኙነቱ ጊዜው አልፎበታል።';

  @override
  String get authApproveConnection =>
      'በፈራሚ መተግበሪያዎ ውስጥ ያለውን ግንኙነት ማጽደቁን ያረጋግጡ።';

  @override
  String get authConnectionCancelled => 'ግንኙነት ተሰርዟል።';

  @override
  String get authConnectionCancelledMessage => 'ግንኙነቱ ተሰርዟል።';

  @override
  String get authConnectionFailed => 'ግንኙነት አልተሳካም።';

  @override
  String get authUnknownError => 'ያልታወቀ ስህተት ተከስቷል።';

  @override
  String get authNostrConnectStartFailed =>
      'ፈራሚውን ማግኘት አልተቻለም። ግንኙነትዎን ያረጋግጡ እና እንደገና ይሞክሩ።';

  @override
  String get authNostrConnectInvalidSession =>
      'ይህ የግንኙነት አገናኝ ከአሁን በኋላ የሚሰራ አይደለም። አዲስ ይጀምሩ።';

  @override
  String get authNostrConnectSetupFailed =>
      'ጥቂት ቀርቷል — መግባትዎን ማጠናቀቅ አልቻልንም። እንደገና ይሞክሩ።';

  @override
  String get authUrlCopied => 'URL ወደ ቅንጥብ ሰሌዳ ተቀድቷል።';

  @override
  String get authConnectToDivine => 'ከDivine ጋር ተገናኝ';

  @override
  String get authPasteBunkerUrl => 'bunker:// URL ለጥፍ';

  @override
  String get authBunkerUrlHint => 'bunker:// URL';

  @override
  String get authInvalidBunkerUrl =>
      'ልክ ያልሆነ Bunker URL። በ bunker:// መጀመር አለበት';

  @override
  String get authScanSignerApp => 'ከእርስዎ ጋር ይቃኙ\nለማገናኘት ፈራሚ መተግበሪያ።';

  @override
  String authWaitingForConnection(int seconds) {
    return 'ግንኙነትን በመጠበቅ ላይ... $secondsዎች';
  }

  @override
  String get authCopyUrl => 'ቅዳ URL';

  @override
  String get authShare => 'አጋራ';

  @override
  String get authAddBunker => 'ማሰሪያ ጨምር';

  @override
  String get authCompatibleSignerApps => 'ተኳኋኝ Signer መተግበሪያዎች';

  @override
  String get authFailedToConnect => 'መገናኘት አልተሳካም።';

  @override
  String get authResetPasswordTitle => 'የይለፍ ቃል ዳግም አስጀምር';

  @override
  String get authResetPasswordSubtitle =>
      'እባክዎ አዲሱን የይለፍ ቃልዎን ያስገቡ። ርዝመቱ ቢያንስ 8 ቁምፊዎች መሆን አለበት።';

  @override
  String get authNewPasswordLabel => 'አዲስ የይለፍ ቃል';

  @override
  String get authConfirmNewPasswordLabel => 'አዲሱን የይለፍ ቃል አረጋግጥ';

  @override
  String get authPasswordTooShort => 'የይለፍ ቃል ቢያንስ 8 ቁምፊዎች መሆን አለበት።';

  @override
  String get authPasswordTooWeak =>
      'ያ የይለፍ ቃል ለመገመት በጣም ቀላል ነው። ቢያንስ 8 ቁምፊዎች ይጠቀሙ፤ የተለመዱ የይለፍ ቃላትን አይጠቀሙ።';

  @override
  String get authPasswordResetSuccess => 'የይለፍ ቃል ዳግም ማስጀመር ተሳክቷል። እባክዎ ይግቡ።';

  @override
  String get authPasswordResetFailed => 'የይለፍ ቃል ዳግም ማስጀመር አልተሳካም።';

  @override
  String get authUnexpectedError => 'ያልተጠበቀ ስህተት ተከስቷል። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get authUpdatePassword => 'የይለፍ ቃል አዘምን';

  @override
  String get authSecureAccountTitle => 'ደህንነቱ የተጠበቀ መለያ';

  @override
  String get authUnableToAccessKeys => 'ቁልፎችዎን መድረስ አልተቻለም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get authRegistrationFailed => 'ምዝገባ አልተሳካም።';

  @override
  String get authRegistrationComplete => 'ምዝገባው ተጠናቅቋል። እባክህ ኢሜልህን አረጋግጥ።';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail => 'ዳግም ማስጀመር ኢሜይል መላክ አልተሳካም።';

  @override
  String get authSending => 'በመላክ ላይ...';

  @override
  String get authSignInButton => 'ይግቡ';

  @override
  String get authVerificationErrorTimeout =>
      'የማረጋገጫ ጊዜ አልቋል። እባክዎ እንደገና ለመመዝገብ ይሞክሩ።';

  @override
  String get authVerificationErrorMissingCode => 'ማረጋገጥ አልተሳካም - የፈቀዳ ኮድ ጠፍቷል።';

  @override
  String get authVerificationErrorPollFailed =>
      'ማረጋገጥ አልተሳካም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get authVerificationErrorNetworkExchange =>
      'በመለያ መግቢያ ጊዜ የአውታረ መረብ ስህተት። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get authVerificationErrorOAuthExchange =>
      'ማረጋገጥ አልተሳካም። እባክዎ እንደገና ለመመዝገብ ይሞክሩ።';

  @override
  String get authVerificationErrorSignInFailed =>
      'መግባት አልተሳካም። እባክህ ራስህ ለመግባት ሞክር።';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'ይህ ኢሜይል አስቀድሞ ተመዝግቧል። በምትኩ ግባ።';

  @override
  String get authVerificationErrorPinInvalid =>
      'ያ ኮድ አልተዛመደም። ደግመው ያረጋግጡት እና እንደገና ይሞክሩ።';

  @override
  String get authVerificationErrorPinExpired =>
      'ያ ኮድ ጊዜው አልፎበታል። አዲስ ለማግኘት እንደገና ላክ የሚለውን ይንኩ።';

  @override
  String get authVerificationErrorPinLocked =>
      'በጣም ብዙ ሙከራዎች። አዲስ ኮድ ለማግኘት እንደገና ላክ የሚለውን ይንኩ።';

  @override
  String get authVerificationErrorPinFailed =>
      'ያን ኮድ ማረጋገጥ አልቻልንም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get authVerificationErrorPinUnavailable =>
      'የኮድ ማስገቢያ አሁን አይገኝም። በኢሜይልዎ ውስጥ ያለውን አገናኝ ይንኩ፣ ወይም አዲስ ለማግኘት እንደገና ይላኩ።';

  @override
  String get shareSheetSave => 'አስቀምጥ';

  @override
  String get shareSheetRemoveFromSaved => 'ከዕልባቶች አስወግድ';

  @override
  String get shareSheetSaveToGallery => 'ወደ ማዕከለ-ስዕላት አስቀምጥ';

  @override
  String get shareSheetSaveWithWatermark => 'በውሃ ምልክት አስቀምጥ';

  @override
  String get dmVideoUnavailable => 'ይህን ቪዲዮ መክፈት አልተቻለም';

  @override
  String get dmVideoSent => 'ቪዲዮ ተልኳል';

  @override
  String get dmVideoSendFailed => 'ቪዲዮ መላክ አልተቻለም';

  @override
  String get dmVideoSendConnectionLost =>
      'በመላክ ላይ ሳለ ግንኙነትዎ ተቋርጧል። እንደገና ይሞክሩ።';

  @override
  String get dmDraftSendConnectionLost =>
      'ረቂቁን በመላክ ላይ ሳለ ግንኙነትዎ ተቋርጧል። እንደገና ይሞክሩ።';

  @override
  String get dmVideoSendServerError =>
      'አገልጋያችን ችግር አጋጥሞታል። ትንሽ ቆይተው እንደገና ይሞክሩ።';

  @override
  String get dmDraftSendServerError =>
      'ረቂቁን በመላክ ላይ ሳለ አገልጋያችን ችግር አጋጥሞታል። ትንሽ ቆይተው እንደገና ይሞክሩ።';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'ይህ ቪዲዮ ለመላክ በጣም ትልቅ ነው። ከ$maxMegabytes MB በታች የሆነ ይምረጡ';
  }

  @override
  String get dmAttachClipFromLibrary => 'ክሊፕ ከቤተ-መጽሐፍትዎ';

  @override
  String get dmAttachVideoFromGallery => 'ቪዲዮ ከጋለሪዎ';

  @override
  String get dmAttachDraftFromLibrary => 'ረቂቅ ከቤተ-መጽሐፍትዎ';

  @override
  String get dmDraftPickerTitle => 'ረቂቅ ያክሉ';

  @override
  String get dmComposerShowEmoji => 'ኢሞጂ አሳይ';

  @override
  String get dmComposerShowKeyboard => 'የቁልፍ ሰሌዳ አሳይ';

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
  String get dmAttachRecordVideo => 'ቪዲዮ ቅረጽ';

  @override
  String get dmComposerAttachmentVideo => 'ቪዲዮ';

  @override
  String get dmComposerAttachmentDraft => 'ረቂቅ';

  @override
  String get dmAttachSticker => 'ተለጣፊ ያክሉ';

  @override
  String get dmSticker => 'ተለጣፊ';

  @override
  String dmStickerLabel(String name) {
    return 'ተለጣፊ: $name';
  }

  @override
  String get dmShareNoticeTitle => 'የሚልኩትን መጠቀም ይችላሉ';

  @override
  String get dmClipBadge => 'ክሊፕ';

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
  String get dmClipChecking => 'ይህ ክሊፕ በDivine መቀረጹን በማረጋገጥ ላይ…';

  @override
  String get dmClipNotVerified =>
      'ይህ በDivine ካሜራ መቀረጹን ማረጋገጥ አልቻልንም፣ ስለዚህ ወደ ክሊፖችዎ አልተጨመረም።';

  @override
  String get dmClipCheckUnavailable =>
      'አሁን ይህን ክሊፕ ማረጋገጥ አልተቻለም። ትንሽ ቆይተው እንደገና ይሞክሩ።';

  @override
  String get dmPendingVideoWaiting => 'በመጠባበቅ ላይ…';

  @override
  String get dmPendingVideoPreparing => 'በማዘጋጀት ላይ…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'በመስቀል ላይ $percent';
  }

  @override
  String get dmPendingVideoSending => 'በመላክ ላይ…';

  @override
  String get dmPendingVideoRemove => 'ማስወገድ';

  @override
  String dmPendingVideoSemantics(String percent) {
    return 'ቪዲዮ በመላክ ላይ፣ $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics => 'ቪዲዮው አልተላከም';

  @override
  String get dmClipNotVerifiedWarning =>
      'ይህ ክሊፕ በDivine ካሜራ መቀረጹን ማረጋገጥ አልቻልንም፣ ስለዚህ ወደ ክሊፖቻቸው መጨመር አይችሉም።';

  @override
  String get dmClipSendAnyway => 'ቢሆንም ላክ';

  @override
  String get dmClipNotVerifiedOutcome =>
      'አንድ ክሊፕ ማረጋገጥ አልተቻለም። ቢሆንም ለመላክ ውይይቱን ይክፈቱ።';

  @override
  String get dmPendingClipNotVerifiedSemantics => 'ክሊፑ ገና አልተላከም';

  @override
  String get dmAttachReuseNotice =>
      'የሚልኩትን ወደ ክሊፖቻቸው ጨምረው መለጠፍ ይችላሉ። እርስዎ ይጠቀሳሉ።';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'ከ$total ክሊፖች ውስጥ $sent ተልከዋል። የቀሩት አልተላኩም።',
      one: 'ከ$total ክሊፕ ውስጥ $sent ተልኳል። የቀሩት አልተላኩም።',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => 'ቪዲዮ አስቀምጥ';

  @override
  String get shareSheetAddToClips => 'ወደ ቅንጥቦች ያክሉ';

  @override
  String get shareSheetNameClipTitle => 'ይህን ክሊፕ ሰይም';

  @override
  String get shareSheetNameClipSubtitle => 'በቤተ-መጻሕፍትዎ ውስጥ የሚያውቁትን ስም ይምረጡ።';

  @override
  String get shareSheetClipTitleLabel => 'የክሊፕ ርዕስ';

  @override
  String get shareSheetSaveClip => 'ክሊፕ አስቀምጥ';

  @override
  String shareSheetSavedClipToClips(String title) {
    return '\"$title\" ወደ ክሊፖች ተቀምጧል';
  }

  @override
  String get shareSheetUntitledClip => 'ያለ ርዕስ ክሊፕ';

  @override
  String get shareSheetAddToClipsFailed => 'ወደ ቅንጥቦች ማከል አልተቻለም';

  @override
  String get remixBlockedByCreator => 'ይህ ፈጣሪ መቀላቀልን አይፈቅድም።';

  @override
  String get remixConsentCheckFailed =>
      'ይህ ቪዲዮ መቀላቀል ይችል እንደሆነ ማረጋገጥ አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get remixStartFailed => 'ሪሚክሱን መጀመር አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get remixNoCameraProofTitle => 'የካሜራ ማረጋገጫ ይጎድላል';

  @override
  String get remixNoCameraProofBody =>
      'ይህ ቪዲዮ በDivine ካሜራ መቀረጹን የሚያሳይ የC2PA ማረጋገጫ ማግኘት አልቻልንም። ያለዚያ ማረጋገጫ መቀላቀል ወይም ወደ ክሊፖችዎ መጨመር አይቻልም።';

  @override
  String get libraryClipNoCameraProof =>
      'ይህ ክሊፕ በDivine ካሜራ መቀረጹን የሚያሳይ የC2PA ማረጋገጫ ማግኘት አልቻልንም። ያለዚያ ማረጋገጫ ሊጠቀሙበት አይችሉም። በቤተ-መጻሕፍትዎ ውስጥ ይቆያል።';

  @override
  String get libraryClipsNoCameraProof =>
      'ከእነዚህ ክሊፖች አንዳንዶቹ በDivine ካሜራ መቀረጻቸውን የሚያሳይ የC2PA ማረጋገጫ ማግኘት አልቻልንም። ከምርጫዎ አውጥተናቸዋል። በቤተ-መጻሕፍትዎ ውስጥ ይቆያሉ።';

  @override
  String get remixSettingSaveFailed => 'የሪሚክስ ቅንብርዎን ማዘመን አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get remixSettingAllowTitle => 'ሌሎች ቪዲዮዎቼን እንዲቀላቅሉ መፍቀድ';

  @override
  String get remixSettingAllowSubtitle =>
      'ሌሎች ቪዲዮዎችዎን በራሳቸው ልጥፎች ውስጥ እንደ ቅንጥብ መጠቀም ይችላሉ።';

  @override
  String videoMetadataClipCreditRow(String name) {
    return 'የ$name ክሊፕ ይጠቀማል';
  }

  @override
  String get metadataRemixAction => 'ይቀላቅሉ';

  @override
  String get remixWebAppNudge => 'መቀላቀል የሚከናወነው በDivine መተግበሪያ ውስጥ ነው።';

  @override
  String get remixWebGetTheApp => 'መተግበሪያውን ያግኙ';

  @override
  String get metadataRemixesLabel => 'ቅልቅሎች';

  @override
  String get metadataReportRemix => 'ይህን ቅልቅል ሪፖርት ያድርጉ';

  @override
  String get shareSheetAddToList => 'ወደ ዝርዝር ያክሉ';

  @override
  String get shareSheetCopy => 'ቅዳ';

  @override
  String get shareSheetShareVia => 'በ በኩል አጋራ';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'ክስተት JSON';

  @override
  String get shareSheetEventId => 'የክስተት መታወቂያ';

  @override
  String get shareSheetMoreActions => 'ተጨማሪ ድርጊቶች';

  @override
  String get shareSheetCrosspost => 'ተሻግሮ ማተም';

  @override
  String get crosspostSheetTitle => 'ይህን ቪዲዮ ተሻግሮ ማተም';

  @override
  String get crosspostSheetSubtitle =>
      'ወደ የተገናኙ መድረኮችዎ ይላኩት። ማተሙ ጥቂት ደቂቃዎች ሊወስድ ይችላል።';

  @override
  String get crosspostStarted => 'ቪዲዮው በጀርባ ወደ ሌሎች መድረኮች እየተለጠፈ ነው።';

  @override
  String get crosspostSubmit => 'ተሻግሮ ማተም';

  @override
  String get crosspostStatusQueued => 'ተሰልፏል';

  @override
  String get crosspostStatusUploading => 'በመስቀል ላይ';

  @override
  String get crosspostStatusProcessing => 'በማቀነባበር ላይ';

  @override
  String get crosspostStatusPosted => 'ታትሟል';

  @override
  String get crosspostStatusFailed => 'አልተሳካም';

  @override
  String get crosspostStatusSkipped => 'ተዝሏል';

  @override
  String get crosspostStatusNeedsReauth => 'እንደገና መገናኘት ያስፈልጋል';

  @override
  String get crosspostViewPost => 'ልጥፉን ይመልከቱ';

  @override
  String crosspostReconnectPrompt(String platform) {
    return 'መለጠፍን ለመቀጠል $platformን በተሻግሮ ማተም ቅንብሮች እንደገና ይገናኙ።';
  }

  @override
  String get crosspostReconnect => 'እንደገና ይገናኙ';

  @override
  String get crosspostErrorNotOwner => 'የራስዎ ቪዲዮዎች ብቻ ናቸው ተሻግሮ መታተም የሚችሉት።';

  @override
  String get crosspostErrorNotEligible => 'ይህ ቪዲዮ ለተሻግሮ ማተም አይበቃም።';

  @override
  String get crosspostErrorNotConnected => 'ያ መድረክ አልተገናኘም።';

  @override
  String get crosspostErrorUnauthorized => 'መለያዎን እንደገና ይገናኙ፣ ከዚያ እንደገና ይሞክሩ።';

  @override
  String get crosspostErrorNetwork =>
      'ተሻግሮ ማተሚያው ላይ መድረስ አልተቻለም። ከአፍታ በኋላ እንደገና ይሞክሩ።';

  @override
  String get crosspostFailedGeneric => 'ተሻግሮ ማተም አልተሳካም።';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform: $reason';
  }

  @override
  String get crosspostStillWorking =>
      'አሁንም በሥራ ላይ ነው። ይህንን መዝጋት ይችላሉ — ማተሙ በጀርባ ይቀጥላል።';

  @override
  String get crosspostDone => 'ተከናውኗል';

  @override
  String get watermarkDownloadSavedToCameraRoll => 'ወደ ካሜራ ጥቅል ተቀምጧል';

  @override
  String get watermarkDownloadShare => 'አጋራ';

  @override
  String get watermarkDownloadDone => 'ተከናውኗል';

  @override
  String get watermarkDownloadPhotosAccessNeeded => 'የፎቶዎች መዳረሻ ያስፈልጋል';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      'ቪዲዮዎችን ለማስቀመጥ በቅንብሮች ውስጥ የፎቶዎች መዳረሻ ፍቀድ።';

  @override
  String get watermarkDownloadOpenSettings => 'ቅንብሮችን ይክፈቱ';

  @override
  String get watermarkDownloadNotNow => 'አሁን አይደለም';

  @override
  String get watermarkDownloadFailed => 'ማውረድ አልተሳካም።';

  @override
  String get watermarkDownloadDismiss => 'አሰናብት';

  @override
  String get watermarkDownloadStageDownloading => 'ቪዲዮን በማውረድ ላይ';

  @override
  String get watermarkDownloadStageWatermarking => 'የውሃ ምልክት ማከል';

  @override
  String get watermarkDownloadStageSaving => 'ወደ ካሜራ ጥቅል በማስቀመጥ ላይ';

  @override
  String get watermarkDownloadStageDownloadingDesc =>
      'ቪዲዮውን ከአውታረ መረብ በማምጣት ላይ...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'የDivine የውሃ ምልክትን በመተግበር ላይ...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'በውሃ ምልክት የተደረገበትን ቪዲዮ ወደ ካሜራ ጥቅልዎ በማስቀመጥ ላይ...';

  @override
  String get instagramStoryShareOpening => 'Instagram በመክፈት ላይ';

  @override
  String get instagramStoryShareFailed => 'ወደ Instagram ማጋራት አልተሳካም።';

  @override
  String get shareMenuBookmarks => 'ዕልባቶች';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    return '$count የሚገኙ ስብስቦችን ይከተሉ';
  }

  @override
  String get peopleListsAddToList => 'ወደ ዝርዝር ያክሉ';

  @override
  String get peopleListsEmptyTitle => 'እስካሁን ምንም ዝርዝሮች የሉም';

  @override
  String get peopleListsEmptySubtitle => 'ሰዎችን መቧደን ለመጀመር ዝርዝር ይፍጠሩ።';

  @override
  String get peopleListsNewListTitle => 'አዲስ ዝርዝር';

  @override
  String get peopleListsRouteTitle => 'የሰዎች ዝርዝር';

  @override
  String get peopleListsListNameLabel => 'የዝርዝር ስም';

  @override
  String get peopleListsListNameHint => 'የቅርብ ጓደኞች';

  @override
  String get peopleListsCreateButton => 'ፍጠር';

  @override
  String get peopleListsAddPeopleTitle => 'ሰዎችን ጨምር';

  @override
  String get peopleListsAddPeopleTooltip => 'ሰዎችን ጨምር';

  @override
  String get peopleListsAddPeopleSemanticLabel => 'ሰዎችን ወደ ዝርዝር ያክሉ';

  @override
  String get peopleListsListNotFoundTitle => 'ዝርዝር አልተገኘም።';

  @override
  String get peopleListsListNotFoundSubtitle => 'ዝርዝር አልተገኘም። ተሰርዞ ሊሆን ይችላል።';

  @override
  String get peopleListsListDeletedSubtitle => 'ይህ ዝርዝር ተሰርዞ ሊሆን ይችላል።';

  @override
  String get peopleListsNoPeopleTitle => 'በዚህ ዝርዝር ውስጥ ምንም ሰዎች የሉም';

  @override
  String get peopleListsNoPeopleSubtitle => 'ለመጀመር አንዳንድ ሰዎችን ያክሉ';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'እስካሁን ምንም ቪዲዮዎች የሉም';

  @override
  String get peopleListsNoVideosSubtitle => 'ከዝርዝር አባላት የመጡ ቪዲዮዎች እዚህ ይታያሉ';

  @override
  String get peopleListsFailedToLoadVideos => 'ቪዲዮዎችን መጫን አልተሳካም።';

  @override
  String get peopleListsVideoNotAvailable => 'ቪዲዮ አይገኝም';

  @override
  String get peopleListsErrorLoadingVideos => 'ቪዲዮዎችን መጫን ላይ ስህተት';

  @override
  String get peopleListsNoPeopleToAdd => 'ምንም የሚታከሉ ሰዎች የሉም።';

  @override
  String peopleListsAddToListName(String name) {
    return 'ወደ $name ጨምር';
  }

  @override
  String get peopleListsAddPeopleError => 'ሰዎችን መጫን አልተቻለም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get peopleListsAddPeopleRetry => 'እንደገና ይሞክሩ';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'በ$count ዝርዝሮች ውስጥ',
      one: 'በ$count ዝርዝር ውስጥ',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return 'ይወገድ $name?';
  }

  @override
  String get peopleListsRemoveConfirmBody => 'ከዚህ ዝርዝር ውስጥ ይወገዳሉ.';

  @override
  String get peopleListsRemove => 'አስወግድ';

  @override
  String peopleListsRemovedFromList(String name) {
    return '$name ከዝርዝሩ ተወግዷል';
  }

  @override
  String get peopleListsUndo => 'ቀልብስ';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return 'መገለጫ ለ$name። ለማስወገድ በረጅሙ ተጫን።';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return 'ለ$name መገለጫ ይመልከቱ';
  }

  @override
  String get shareMenuEditVideo => 'ቪዲዮ አርትዕ';

  @override
  String get shareMenuDeleteVideo => 'ቪዲዮ ሰርዝ';

  @override
  String shareMenuVideoCount(int count) {
    return '$count ቪዲዮዎች';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'ይሄ ይህን ቪዲዮ ከDivine እስከመጨረሻው ይሰርዘዋል። አሁንም ሌሎች ማስተላለፊያዎችን በሚጠቀሙ የሶስተኛ ወገን Nostr ደንበኞች ላይ ሊታይ ይችላል።';

  @override
  String get shareMenuCancel => 'ሰርዝ';

  @override
  String get shareMenuDelete => 'ሰርዝ';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      'መሰረዝ ገና ዝግጁ አይደለም። ከአፍታ በኋላ እንደገና ይሞክሩ።';

  @override
  String get shareMenuDeleteFailedNotOwner => 'የእራስዎን ቪዲዮዎች ብቻ መሰረዝ ይችላሉ.';

  @override
  String get shareMenuDeleteFailedNotAuthenticated =>
      'እንደገና ይግቡ፣ ከዚያ ለመሰረዝ ይሞክሩ።';

  @override
  String get shareMenuDeleteFailedCouldNotSign =>
      'የመሰረዝ ጥያቄውን መፈረም አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'ሪሌው ይህን የመሰረዝ ጥያቄ አልተቀበለውም። ከጥቂት ቆይታ በኋላ እንደገና ሞክር።';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'ሪሌውን ማግኘት አልተቻለም። ግንኙነትህን አረጋግጥና እንደገና ሞክር።';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      'ተሰርዟል። ሁሉም ሪሌዎች አላረጋገጡም፣ ስለዚህ በሌሎች መተግበሪያዎች ላይ አሁንም ሊታይ ይችላል።';

  @override
  String get shareMenuDeleteFailedGeneric => 'ይህን ቪዲዮ መሰረዝ አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get shareMenuUpdate => 'አዘምን';

  @override
  String get shareMenuChangeCover => 'ሽፋን ቀይር';

  @override
  String get shareMenuVideoUpdated => 'ቪዲዮው በተሳካ ሁኔታ ተዘምኗል';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count የተባባሪ ግብዣዎች አልተላኩም።',
      one: '$count የተባባሪ ግብዣ አልተላከም።',
    );
    return 'ቪዲዮ ተዘምኗል፣ ግን $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated => 'እንደገና ግባ፣ ከዚያ ደግመህ ሞክር።';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      'ይህ ቪዲዮ ሊጫወት የሚችል ምንጭ የለውም፣ ስለዚህ ሊስተካከል አይችልም።';

  @override
  String get videoUpdateErrorCouldNotSign => 'ማዘመኛውን መፈረም አልተቻለም። እንደገና ሞክር።';

  @override
  String get videoUpdateErrorPublishRejected =>
      'ማስተላለፊያው ማዘመኛውን አልተቀበለም። ትንሽ ቆይተህ እንደገና ሞክር።';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'ይህ ቪዲዮ በሌላ መሣሪያ ላይ ተቀይሯል፤ አሁን በጣም ብዙ መለያዎች ወይም ተባባሪዎች አሉት። እንደገና ከፍተው ጥቂቶቹን ያስወግዱ።';

  @override
  String get videoUpdateErrorGeneric => 'ይህን ቪዲዮ ማዘመን አልተቻለም። እንደገና ሞክር።';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => 'ቪዲዮ ይሰረዝ?';

  @override
  String get shareMenuDeleteCleanupInProgress => 'ቪዲዮው እየተወገደ ነው…';

  @override
  String get shareMenuDeleteCleanupConfirmed => 'ቪዲዮው ተሰርዟል።';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      'ቪዲዮው ተሰርዟል። ከሁሉም ቦታ ለመጥፋት ትንሽ ጊዜ ሊወስድ ይችላል።';

  @override
  String get shareMenuDeleteCleanupFailed =>
      'ቪዲዮው ተሰርዟል። አንዳንድ ቅጂዎች አሁንም ሊገኙ ይችላሉ።';

  @override
  String get authSessionExpired => 'ክፍለ ጊዜዎ ጊዜው አልፎበታል። እባክዎ እንደገና ይግቡ።';

  @override
  String get authAccountRestoreFailed =>
      'በዚህ መሣሪያ ላይ ያንን መለያ መክፈት አልቻልንም። እንደገና ይግቡ።';

  @override
  String get authSignInFailed => 'መግባት አልተሳካም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get webAuthNotSupportedSecureMode =>
      'የድር ማረጋገጥ በአስተማማኝ ሁነታ አይደገፍም። እባክዎን ደህንነቱ የተጠበቀ ቁልፍ አስተዳደር ለማግኘት የሞባይል መተግበሪያን ይጠቀሙ።';

  @override
  String get webAuthEnterBunkerUri => 'እባክህ ማስቀመጫ አስገባ URI';

  @override
  String get webAuthConnectTitle => 'ከDivine ጋር ተገናኝ';

  @override
  String get webAuthChooseMethod => 'የመረጡትን Nostr የማረጋገጫ ዘዴ ይምረጡ';

  @override
  String get webAuthBrowserExtension => 'የአሳሽ ቅጥያ';

  @override
  String get webAuthRecommended => 'የሚመከር';

  @override
  String get webAuthNsecBunker => 'nsec ማሰሪያ';

  @override
  String get webAuthConnectRemoteSigner => 'ከርቀት ፈራሚ ጋር ይገናኙ';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'ከቅንጥብ ሰሌዳ ለጥፍ';

  @override
  String get webAuthConnectToBunker => 'ከBunker ጋር ተገናኝ';

  @override
  String get webAuthNewToNostr => 'ለNostr አዲስ?';

  @override
  String get webAuthNostrHelp =>
      'በጣም ቀላሉን ለማግኘት እንደ Alby ወይም nos2x ያለ አሳሽ ቅጥያ ጫን ወይም ደህንነቱ የተጠበቀ የርቀት ፊርማ nsec ተጠቀም።';

  @override
  String get soundsTitle => 'ይሰማል።';

  @override
  String get soundsSearchHint => 'ድምፆችን ፈልግ...';

  @override
  String get soundsSearchResults => 'የፍለጋ ውጤቶች';

  @override
  String get soundsNoSoundsFound => 'ምንም ድምፆች አልተገኙም።';

  @override
  String get soundsNoSoundsFoundDescription => 'የተለየ የፍለጋ ቃል ይሞክሩ';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ድምፆች ተገኝተዋል',
      one: '$count ድምፅ ተገኝቷል',
      zero: 'ምንም ድምፆች አልተገኙም',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'ወደ ድምፆች ተቀመጠ';

  @override
  String get soundsAlreadySavedToLibrary => 'ቀድሞውኑ በድምፆች ውስጥ';

  @override
  String get soundsSavedEmptyTitle => 'ገና የተቀመጠ ድምፅ የለም';

  @override
  String get soundsSavedEmptyDescription =>
      'ድምፅን እዚህ ለማስቀመጥ በቪዲዮ ላይ ያለውን ድምፅ ይክፈቱና አስቀምጥ የሚለውን ይንኩ።';

  @override
  String get soundsAddSound => 'ድምፅ ያክሉ';

  @override
  String get soundsAddSoundHint => 'ፋይል ያስገቡ ወይም ይቅዱ';

  @override
  String get soundsAddSharePublicly => 'በይፋ ያጋሩ';

  @override
  String get soundsAddPromptDescription =>
      'የድምፅ ፋይል ይምረጡ ወይም ድምፅ ይቅዱ። በየእኔ ድምፆች ውስጥ በግል ያስቀምጡት ወይም በ Divine ላይ ማንኛውም ሰው እንዲጠቀምበት ያጋሩት።';

  @override
  String get soundsRecordAction => 'ድምፅ ይቅዱ';

  @override
  String get soundsRecordAgainAction => 'እንደገና ይቅዱ';

  @override
  String soundsRecordingTitle(String dateTime) {
    return 'ቅረጻ $dateTime';
  }

  @override
  String get soundsRecordPermissionBody => 'ድምፅ ለመቅዳት የማይክሮፎን መዳረሻ ይፍቀዱ።';

  @override
  String get soundsRecordFailed => 'መቅዳት አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get soundsShareTitleRequiredHint => 'ለማጋራት ለድምፅዎ ርዕስ ይስጡት።';

  @override
  String get soundsShareCoverLabel => 'ሽፋን';

  @override
  String get soundsShareCoverDescription =>
      'አማራጭ። ሰዎች ድምፅ ሲመርጡ ከድምፅዎ አጠገብ ያዩታል።';

  @override
  String get soundsShareCoverAdd => 'ሽፋን ጨምር';

  @override
  String get soundsShareCoverReplace => 'ተካ';

  @override
  String get soundsShareCoverRemove => 'ሽፋኑን አስወግድ';

  @override
  String get soundsShareCoverSheetTitle => 'የድምፅ ሽፋን';

  @override
  String get soundsImportUnsupportedFormat =>
      'ይህ የፋይል አይነት አይደገፍም። MP3፣ M4A፣ AAC፣ WAV ወይም FLAC ይሞክሩ።';

  @override
  String get soundsImportUnreadable => 'ያ የድምፅ ፋይል ሊነበብ አልቻለም።';

  @override
  String get soundsAddSilent => 'በዚህ ድምፅ ውስጥ የሚሰማ ነገር የለም፣ ስለዚህ ማከል አይቻልም።';

  @override
  String get soundsImportAccountChanged => 'መለያ ስለቀየሩ ይህ ድምፅ አልታከለም።';

  @override
  String get soundsRemoveSavedSound => 'ድምፁን አስወግድ';

  @override
  String get savedSoundSaveAction => 'አስቀምጥ';

  @override
  String get savedSoundPausePreviewAction => 'ቅድመ ዕይታን አቁም';

  @override
  String get savedSoundResumePreviewAction => 'ቅድመ ዕይታን ቀጥል';

  @override
  String get savedSoundDetailsSheetTitle => 'የድምፅ ዝርዝሮች';

  @override
  String get savedSoundRemoveConfirmTitle => 'ይህን ድምፅ ላስወግድ?';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'ከቤተ መጻሕፍትህ ይጠፋል፣ ግን እሱን ከሚጠቀም ማንኛውም ቪዲዮ እንደገና ማስቀመጥ ትችላለህ።';

  @override
  String get soundsRemovedFromLibrary => 'ከድምፆች ተወገደ';

  @override
  String get soundsSaveFailed => 'ያን ድምፅ ማስቀመጥ አልተቻለም። እንደገና ሞክር።';

  @override
  String get soundsRemoveFailed => 'ያን ድምፅ ማስወገድ አልተቻለም። እንደገና ሞክር።';

  @override
  String get soundSyncStatusFailed => 'ድምፆችዎን ማመሳሰል አልተቻለም። እንደገና እንሞክራለን።';

  @override
  String get soundSyncStatusLocked =>
      'በዚህ መሣሪያ ላይ የተመሳሰለ ቤተ-መጻሕፍትዎን መክፈት አልተቻለም።';

  @override
  String get profileTitle => 'መገለጫ';

  @override
  String get profileMoreOptions => 'ተጨማሪ አማራጮች';

  @override
  String profileBlockedUser(String name) {
    return 'ታግዷል $name';
  }

  @override
  String profileUnblockedUser(String name) {
    return 'ታግዷል $name';
  }

  @override
  String profileUnfollowedUser(String name) {
    return 'ያልተከተለ $name';
  }

  @override
  String get profileVideosLoadFailedTitle => 'ቪዲዮዎችዎን መጫን አልተቻለም';

  @override
  String get profileVideosLoadFailedOtherTitle => 'ቪዲዮዎችን መጫን አልተቻለም';

  @override
  String get profileVideosLoadFailedSubtitle => 'ግንኙነትዎን አረጋግጠው እንደገና ይሞክሩ።';

  @override
  String get profileVideosLoadFailedRetry => 'እንደገና ይሞክሩ';

  @override
  String get profileFeedLoadMoreError =>
      'ተጨማሪ ቪዲዮዎችን መጫን አልተቻለም። ለማደስ ወደታች ሳብ።';

  @override
  String get notificationsTabAll => 'ሁሉም';

  @override
  String get notificationsTabLikes => 'መውደዶች';

  @override
  String get notificationsTabComments => 'አስተያየቶች';

  @override
  String get notificationsTabFollows => 'ይከተላል';

  @override
  String get notificationsTabReposts => 'ድጋሚ ልጥፎች';

  @override
  String get notificationsFailedToLoad => 'ማሳወቂያዎችን መጫን አልተሳካም።';

  @override
  String get notificationsRetry => 'እንደገና ይሞክሩ';

  @override
  String get notificationsRefreshError => 'ማደስ አልተቻለም — ያለዎትን እያሳየ ነው';

  @override
  String get notificationsUnreadPrefix => 'ያልተነበበ ማስታወቂያ';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ያልተነበቡ ማሳወቂያዎች',
      one: '$count ያልተነበበ ማሳወቂያ',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return 'የ$displayName መገለጫ ይመልከቱ';
  }

  @override
  String get notificationsViewProfilesSemanticLabel => 'መገለጫዎችን ይመልከቱ';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return 'የ$title ቪዲዮ ድንክዬ';
  }

  @override
  String get notificationsVideoThumbnail => 'የቪዲዮ ድንክዬ';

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
  String get notificationsVideoUnavailable => 'ቪዲዮ አይገኝም';

  @override
  String get feedFailedToLoadVideos => 'ቪዲዮዎችን መጫን አልተሳካም።';

  @override
  String get feedRetry => 'እንደገና ይሞክሩ';

  @override
  String get feedNoFollowedUsers =>
      'ምንም የተከተሉት ተጠቃሚዎች የሉም።\nቪዲዮዎቻቸውን እዚህ ለማየት አንድ ሰው ይከተሉ።';

  @override
  String get feedModeForYou => 'ለእርስዎ';

  @override
  String get feedModeNew => 'አዲስ';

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
  String get feedModeFollowing => 'እየተከተሉ';

  @override
  String get feedModeClassics => 'ክላሲኮች';

  @override
  String feedModeSemanticLabel(String label) {
    return 'የፊድ ሁነታ: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return 'የቪድዮ ፈጣሪ: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => 'የፈጣሪ ፎቶ';

  @override
  String get userAvatarLabel => 'የመገለጫ ፎቶ';

  @override
  String userAvatarNamedLabel(String name) {
    return 'የ$name ፎቶ';
  }

  @override
  String get feedFilteredTitle => 'የሚታይ ቪዲዮ አልቀረም';

  @override
  String get feedHiddenCamera =>
      'ቅንብሮችዎ በካሜራ መቀረጻቸው የተረጋገጠ ቪዲዮዎችን ብቻ ያሳያሉ። እነዚህ ቪዲዮዎች በካሜራ መቀረጻቸውን ማረጋገጥ አልቻልንም።';

  @override
  String get feedHiddenHost =>
      'ቅንብሮችዎ በDivine የተስተናገዱ ቪዲዮዎችን ብቻ ያሳያሉ። እነዚህ ቪዲዮዎች በሌላ ቦታ ይስተናገዳሉ።';

  @override
  String get feedHiddenShape =>
      'ቅንብሮችዎ ካሬ ቪዲዮዎችን ብቻ ያሳያሉ። እነዚህ ቪዲዮዎች ሌላ ቅርጽ አላቸው።';

  @override
  String get feedHiddenLabels => 'የይዘት እና የደህንነት ማጣሪያዎች እዚህ ያሉትን ቪዲዮዎች ደብቀዋል።';

  @override
  String get feedHiddenBlocked =>
      'የማገድ ወይም ዝም የማድረግ ቅንብሮች እዚህ ያሉትን ቪዲዮዎች ደብቀዋል።';

  @override
  String get feedHiddenUnavailable =>
      'እነዚህ ቪዲዮዎች ከእንግዲህ አይገኙም ወይም በዚህ መሣሪያ ላይ ሊጫወቱ አይችሉም። ሌላ ፊድ ይሞክሩ።';

  @override
  String get feedReviewSettings => 'ቅንብሮችን ይመልከቱ';

  @override
  String get feedForYouEmpty =>
      'የእርስዎ ለአንተ ምግብ ባዶ ነው።\nቪዲዮዎችን ያስሱ እና ለመቅረጽ ፈጣሪዎችን ይከተሉ።';

  @override
  String get feedFollowingNothingNew =>
      'ከሚከተሏቸው ሰዎች አዲስ ነገር የለም።\nተጨማሪ የሚወዷቸውን ፈጣሪዎች ያግኙ እና ይከተሉዋቸው።';

  @override
  String get feedFollowingAllSeen =>
      'ሁሉንም አይተዋል።\nከሚከተሏቸው ሰዎች ያሉትን ሁሉንም ቪዲዮዎች አይተዋል።';

  @override
  String get feedFollowingShowSeen => 'እንደገና ይመልከቱ';

  @override
  String get feedLatestEmpty => 'እስካሁን ምንም አዲስ ቪዲዮዎች የሉም።\nበቅርቡ ተመልሰው ይመልከቱ።';

  @override
  String get feedClassicEmpty => 'እስካሁን ምንም ክላሲኮች የሉም።\nበቅርቡ ተመልሰው ይመልከቱ።';

  @override
  String get feedExploreVideos => 'ቪዲዮዎችን ያስሱ';

  @override
  String get feedLoadingMore => 'ተጨማሪ ቪዲዮዎችን በመጫን ላይ…';

  @override
  String get feedRefreshed => 'ፊድ ታድሷል';

  @override
  String get uploadUploadingVideo => 'ቪዲዮ በመስቀል ላይ';

  @override
  String get postPublishConfirmationTitle => 'ወደ መገለጫዎ ታትሟል';

  @override
  String get postPublishConfirmationView => 'ይመልከቱ';

  @override
  String get postPublishConfirmationShare => 'አጋራ';

  @override
  String get postPublishConfirmationThumbnailLabel => 'አሁን ያሳተሙት ቪዲዮ ድንክዬ';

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
  String get userSearchNoResults => 'ምንም ተጠቃሚዎች አልተገኙም።';

  @override
  String get userPickerFilterByNameHint => 'በስም አጣራ...';

  @override
  String get userPickerSearchByNameHint => 'በስም ፈልግ...';

  @override
  String get userPickerClearSearchSemantics => 'ፍለጋን አጽዳ';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$name አስቀድሞ ታክሏል።';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return '$name ምረጥ';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return 'Remove $name';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'የእርስዎ ሠራተኞች እዚያ አሉ።';

  @override
  String get userPickerEmptyFollowListBody =>
      'የሚወዷቸውን ሰዎች ይከተሉ። ተመልሰው ሲከተሉ፣ መተባበር ይችላሉ።';

  @override
  String get userPickerGoBack => 'ተመለስ';

  @override
  String get userPickerTypeNameToSearch => 'ለመፈለግ ስም ይተይቡ';

  @override
  String get userPickerUnavailable => 'የተጠቃሚ ፍለጋ አይገኝም። እባክዎ ቆይተው እንደገና ይሞክሩ።';

  @override
  String get userPickerSearchFailedTryAgain => 'ፍለጋ አልተሳካም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get forgotPasswordTitle => 'የይለፍ ቃል ዳግም አስጀምር';

  @override
  String get forgotPasswordDescription =>
      'የኢሜል አድራሻዎን ያስገቡ እና የይለፍ ቃልዎን እንደገና የሚያስጀምሩበት አገናኝ እንልክልዎታለን።';

  @override
  String get forgotPasswordEmailLabel => 'ኢሜል አድራሻ';

  @override
  String get forgotPasswordCancel => 'ሰርዝ';

  @override
  String get forgotPasswordSendLink => 'የኢሜል ዳግም ማስጀመሪያ አገናኝ';

  @override
  String get ageVerificationContentWarning => 'የይዘት ማስጠንቀቂያ';

  @override
  String get ageVerificationTitle => 'የዕድሜ ማረጋገጫ';

  @override
  String get ageVerificationAdultDescription =>
      'ይህ ይዘት የጎልማሳ ቁሳቁስ ሊይዝ እንደሚችል ተጠቁሟል። እሱን ለማየት 18 ወይም ከዚያ በላይ መሆን አለቦት።';

  @override
  String get ageVerificationCreationDescription =>
      'ካሜራውን ለመጠቀም እና ይዘት ለመፍጠር ዕድሜዎ ቢያንስ 16 ዓመት መሆን አለበት።';

  @override
  String get ageVerificationAdultQuestion => 'ዕድሜዎ 18 ዓመት ወይም ከዚያ በላይ ነው?';

  @override
  String get ageVerificationCreationQuestion => 'ዕድሜዎ 16 ወይም ከዚያ በላይ ነው?';

  @override
  String get ageVerificationNo => 'አይ';

  @override
  String get ageVerificationYes => 'አዎ';

  @override
  String get navHome => 'ቤት';

  @override
  String get navExplore => 'ያስሱ';

  @override
  String get navInbox => 'የገቢ መልእክት ሳጥን';

  @override
  String get navProfile => 'መገለጫ';

  @override
  String get navProfileLongPressHint => 'ሳንካ ሪፖርት';

  @override
  String get navMyProfile => 'የእኔ መገለጫ';

  @override
  String get navNotifications => 'ማሳወቂያዎች';

  @override
  String get navOpenCamera => 'ካሜራ ክፈት';

  @override
  String get navExploreClassics => 'ክላሲኮች';

  @override
  String get navExploreTrending => 'በመታየት ላይ ያለ';

  @override
  String get navExploreForYou => 'ለእርስዎ';

  @override
  String get navExploreLists => 'ዝርዝሮች';

  @override
  String get routeErrorTitle => 'ስህተት';

  @override
  String get routeInvalidHashtag => 'ልክ ያልሆነ ሃሽታግ';

  @override
  String get routeInvalidConversationId => 'ልክ ያልሆነ የውይይት መታወቂያ';

  @override
  String get routeInvalidRequestId => 'ልክ ያልሆነ የጥያቄ መታወቂያ';

  @override
  String get routeInvalidListId => 'ልክ ያልሆነ ዝርዝር መታወቂያ';

  @override
  String get routeInvalidUserId => 'የተሳሳተ የተጠቃሚ መታወቂያ';

  @override
  String get routeInvalidVideoId => 'ልክ ያልሆነ የቪዲዮ መታወቂያ';

  @override
  String get routeInvalidSoundId => 'ልክ ያልሆነ የድምጽ መታወቂያ';

  @override
  String get routeInvalidQuestion => 'ልክ ያልሆነ የጥያቄ አገናኝ';

  @override
  String get routeInvalidCategory => 'ልክ ያልሆነ ምድብ';

  @override
  String get routeNoVideosToDisplay => 'ምንም የሚታዩ ቪዲዮዎች የሉም';

  @override
  String get routeGoHome => 'ወደ ቤት ሂድ';

  @override
  String get routeInvalidProfileId => 'ልክ ያልሆነ የመገለጫ መታወቂያ';

  @override
  String get routeUnknownPath => 'ያ ገጽ በመተግበሪያው ውስጥ የለም።';

  @override
  String get routeDefaultListName => 'ዝርዝር';

  @override
  String get supportTitle => 'የድጋፍ ማዕከል';

  @override
  String get supportContactSupport => 'ድጋፍን ያነጋግሩ';

  @override
  String get supportAppealEmailSubject => 'የመለያ ይግባኝ';

  @override
  String get supportAppealEmailBody =>
      'እባክዎ በመለያዬ ላይ የተሰጠውን ውሳኔ እንደገና ይመልከቱ።\n\nየተጠቃሚ ስሜ (አማራጭ)\n\nየተፈጠረው ነገር';

  @override
  String get supportContactSupportSubtitle => 'ውይይት ይጀምሩ ወይም ያለፉ መልዕክቶችን ይመልከቱ';

  @override
  String get supportReportBug => 'ሳንካ ሪፖርት አድርግ';

  @override
  String get supportReportBugSubtitle => 'ከመተግበሪያው ጋር ቴክኒካዊ ጉዳዮች';

  @override
  String get supportRequestFeature => 'ባህሪ ይጠይቁ';

  @override
  String get supportRequestFeatureSubtitle => 'ማሻሻያ ወይም አዲስ ባህሪን ይጠቁሙ';

  @override
  String get supportSaveLogs => 'ምዝግብ ማስታወሻዎችን ያስቀምጡ';

  @override
  String get supportSaveLogsSubtitle => 'በእጅ ለመላክ የምዝግብ ማስታወሻዎችን ወደ ፋይል ይላኩ።';

  @override
  String get supportClearLogs => 'ምዝግብ ማስታወሻዎችን ያጽዱ';

  @override
  String get supportClearLogsSubtitle => 'የተያዙትን ምዝግብ ማስታወሻዎች አጥፍተው እንደገና ይጀምሩ';

  @override
  String get supportClearLogsConfirmTitle => 'የተያዙት ምዝግብ ማስታወሻዎች ይጽዱ?';

  @override
  String get supportClearLogsConfirmButton => 'ያጽዱ';

  @override
  String get supportLogsCleared => 'ምዝግብ ማስታወሻዎች ጸድተዋል';

  @override
  String get supportFaq => 'የሚጠየቁ ጥያቄዎች';

  @override
  String get supportFaqSubtitle => 'የተለመዱ ጥያቄዎች እና መልሶች';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle =>
      'ወላጆችና ታዳጊዎች በመስመር ላይ ጤናማ ልማዶችን እንዲገነቡ መርዳት';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle => 'መለያዎችን በዕድሜ መሠረት እንዴት እንደምናስተዳድር';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle => 'ስለ ማረጋገጫ እና ትክክለኛነት ይወቁ';

  @override
  String get supportLoginRequired => 'ድጋፍን ለማግኘት ይግቡ';

  @override
  String get supportExportingLogs => 'ምዝግብ ማስታወሻዎችን በመላክ ላይ...';

  @override
  String get supportExportLogsFailed => 'ምዝግብ ማስታወሻዎችን ወደ ውጭ መላክ አልተሳካም።';

  @override
  String get supportNoLogsToExport =>
      'እስካሁን ምዝግብ ማስታወሻዎች የሉም — መተግበሪያው በተከፈተ ቁጥር እንደገና ይጀምራሉ። ችግሩን እንደገና ያስከትሉ፣ ከዚያ መተግበሪያውን እንደገና ሳያስጀምሩ ወደዚህ ይመለሱ።';

  @override
  String get supportExportLogsUnconfirmed =>
      'ምዝግብ ማስታወሻዎቹ ተላልፈዋል። ያጋሩበትን መተግበሪያ ያረጋግጡ።';

  @override
  String supportLogsSavedTo(String path) {
    return 'ምዝግቦች ተቀምጠዋል በ $path';
  }

  @override
  String get supportRevealLogsAction => 'በአቃፊ ውስጥ አሳይ';

  @override
  String get supportCouldNotOpenMessages => 'የድጋፍ መልዕክቶችን መክፈት አልተቻለም';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return '$pageName መክፈት አልተቻለም';
  }

  @override
  String get reportWhyReporting => 'ይህን ይዘት ለምን ሪፖርት ያደርጋሉ?';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Divine ይዘቱን በማስወገድ እና አጸያፊ ይዘቱን ያቀረበውን ተጠቃሚ በማስወጣት የይዘት ሪፖርቶችን በ24 ሰዓታት ውስጥ ይሰራል።';

  @override
  String get reportPrivateNotice =>
      'ይህ ሪፖርት በግል ወደ Divine ቁጥጥር ቡድን ይላካል። በይፋ አይለጠፍም።';

  @override
  String get reportIncludeMessageTitle => 'ይህን መልእክት ያካትቱ';

  @override
  String get reportIncludeMessageDescription =>
      'የDivine ቁጥጥር ቡድን ያየዋል። በግል ይቆያል፣ በይፋም አይለጠፍም።';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'ይህ መልእክት ለማካተት በጣም ረጅም ነው። «$optionTitle»ን ያጥፉና እንደገና ይሞክሩ።';
  }

  @override
  String get reportDetailsTooLong =>
      'ዝርዝሮችዎ ለመላክ በጣም ረጅም ናቸው። ያሳጥሯቸውና እንደገና ይሞክሩ።';

  @override
  String get reportBlockUser => 'ይህን ተጠቃሚ አግድ';

  @override
  String get reportCancel => 'ሰርዝ';

  @override
  String get reportSubmit => 'ሪፖርት አድርግ';

  @override
  String get reportSelectReason => 'እባክዎ ይህን ይዘት ሪፖርት ለማድረግ ምክንያት ይምረጡ';

  @override
  String get reportOtherRequiresDetails => '«ሌላ» ስትመርጥ እባክህ ችግሩን ግለጽ';

  @override
  String get reportDetailsRequired => 'እባክህ ችግሩን ግለጽ';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      'ጽሑፍ ብቻ — ፎቶዎችን እና GIF-ዎችን እዚህ ማያያዝ አይቻልም።';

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
  String get reportReasonSpam => 'አይፈለጌ መልእክት ወይም የማይፈለግ ይዘት';

  @override
  String get reportReasonSpamSubtitle => 'ያልተፈለገ ወይም ተደጋጋሚ ይዘት';

  @override
  String get reportReasonImpersonation => 'ሌላ ሰው መምሰል';

  @override
  String get reportReasonImpersonationSubtitle => 'ሌላ ሰው እንደሆነ ማስመሰል';

  @override
  String get reportReasonHarassment => 'ማስፈራራት፣ ማስፈራራት ወይም ማስፈራራት';

  @override
  String get reportReasonHarassmentSubtitle => 'ጎጂ እና ያልተፈለጉ መልሶች ወይም ጥቅሶች';

  @override
  String get reportReasonViolence => 'የጥቃት ወይም ጽንፈኛ ይዘት';

  @override
  String get reportReasonViolenceSubtitle => 'ጥቃት፣ ጽንፈኛ፣ ወይም ጎጂ ይዘት';

  @override
  String get reportReasonSexualContent => 'ወሲባዊ ወይም የአዋቂ ይዘት';

  @override
  String get reportReasonSexualContentSubtitle => 'እርቃንነት፣ ወሲባዊ፣ ወይም ግልጽ ይዘት';

  @override
  String get reportReasonCopyright => 'የቅጂ መብት ጥሰት';

  @override
  String get reportReasonCopyrightSubtitle => 'የአዕምሯዊ ንብረትን ሳይፈቀድ መጠቀም';

  @override
  String get reportReasonFalseInfo => 'የውሸት መረጃ';

  @override
  String get reportReasonFalseInfoSubtitle => 'አሳሳች ወይም የውሸት ማስታወቂያዎች';

  @override
  String get reportReasonChildSafety => 'የልጆች ደህንነት ጥሰት';

  @override
  String get reportReasonChildSafetySubtitle => 'ስለ ታዳጊዎች ደህንነት አጠቃላይ ስጋቶች';

  @override
  String get reportReasonCsam => 'የህጻናት ወሲባዊ ጥቃት';

  @override
  String get reportReasonCsamSubtitle =>
      'ለአካለ መጠን ያልደረሱ ልጆች ላይ የሚፈጸም ወሲባዊ ጥቃትን የሚያሳይ ይዘት';

  @override
  String get reportReasonUnderageUser => 'ተጠቃሚው ከ16 ዓመት በታች ይመስላል';

  @override
  String get reportReasonUnderageUserSubtitle => 'የመለያው ባለቤት ዕድሜው ያልደረሰ ይመስላል';

  @override
  String get reportReasonAiGenerated => 'በAI የተፈጠረ ይዘት';

  @override
  String get reportReasonAiGeneratedSubtitle => 'AI የመነጨ ሊሆን የሚችል ይዘት';

  @override
  String get reportReasonOther => 'ሌላ የፖሊሲ ጥሰት';

  @override
  String get reportReasonOtherSubtitle => 'ከላይ ያልተዘረዘሩ ጥሰቶች';

  @override
  String get reportFailed => 'ይዘትን ሪፖርት ማድረግ አልተሳካም። እባክህ እንደገና ሞክር።';

  @override
  String get reportReceivedTitle => 'ሪፖርቱ ተቀምጧል';

  @override
  String get reportReceivedThankYou => 'Divine ደህንነትን ለመጠበቅ ስለረዱዎት እናመሰግናለን።';

  @override
  String get reportReceivedReviewNotice =>
      'ከበይነመረብ ጋር ስትገናኝ በራስ-ሰር እንልከዋለን። ቡድናችን የእርስዎን ሪፖርት ተመልክቶ ተገቢውን እርምጃ ይወስዳል። ዝማኔዎችን በቀጥታ መልእክት ሊቀበሉ ይችላሉ።';

  @override
  String get reportContactModeration => 'የልከኝነት ቡድኑን መልእክት ላክ';

  @override
  String get reportLearnMoreAt => 'የበለጠ ይወቁ በ';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => 'ገጠመ';

  @override
  String listVideoCount(int count) {
    return '$count ቪዲዮዎች';
  }

  @override
  String listByAuthor(String name) {
    return 'በ$name';
  }

  @override
  String get listDone => 'ተከናውኗል';

  @override
  String get listErrorLoading => 'ዝርዝሮችን መጫን ላይ ስህተት';

  @override
  String get listCreateNewList => 'አዲስ ዝርዝር ይፍጠሩ';

  @override
  String get listTypeSheetTitle => 'አዲስ ዝርዝር';

  @override
  String get listTypeVideoList => 'የቪዲዮ ዝርዝር';

  @override
  String get listTypePeopleList => 'የሰዎች ዝርዝር';

  @override
  String get listNewPeopleList => 'አዲስ ሰዎች ዝርዝር';

  @override
  String get listNameLabel => 'የዝርዝር ስም';

  @override
  String get listDescriptionLabel => 'መግለጫ (አማራጭ)';

  @override
  String get listPrivateListSubtitle =>
      'ቪዲዮዎቹ የግል ሆነው ይቆያሉ። ስም፣ መግለጫ፣ መለያዎች እና ሽፋን ይታያሉ።';

  @override
  String get listVisibilityPublic => 'ይፋዊ';

  @override
  String get listVisibilityPrivate => 'የግል';

  @override
  String get profileListsEmpty =>
      'እስካሁን ዝርዝር የለም። አብረው እንዲቆዩ የሚፈልጓቸውን ሉፖች የሚያሰባስብ ዝርዝር ይፍጠሩ።';

  @override
  String get seriesCoverLabel => 'ሽፋን';

  @override
  String get seriesCoverPickerTitle => 'ሽፋን ይምረጡ';

  @override
  String get seriesEditInfoAction => 'የተከታታይ መረጃ አርትዕ';

  @override
  String get seriesNameLabel => 'የተከታታይ ስም';

  @override
  String get seriesMakePublicSubtitle => 'ሌሎች ይህን ተከታታይ እንዲያዩ ይፍቀዱ';

  @override
  String get seriesSaveVideoAction => 'እንደ አንድ ቪዲዮ አስቀምጥ';

  @override
  String get seriesSaveVideoBody => 'ሁሉም ክፍሎችዎ በተከታታይ፣ በአንድ ቪዲዮ ውስጥ።';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return 'አሁን የሚገኙ ክፍሎች፦ $available ከ$total። ሌሎቹ በቪዲዮው ውስጥ አይካተቱም።';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'ክፍሎችን በማውረድ ላይ፦ $done ከ$total';
  }

  @override
  String get seriesSaveVideoJoining => 'ክፍሎችዎን በማገናኘት ላይ';

  @override
  String get seriesSaveVideoKeepOpen => 'እስኪጨርስ ድረስ Divineን ክፍት ያድርጉት።';

  @override
  String get seriesSaveVideoDownloadFailed =>
      'ሁሉንም ክፍሎች ማውረድ አልተቻለም። ግንኙነትዎን ያረጋግጡና እንደገና ይሞክሩ።';

  @override
  String get seriesSaveVideoFailed =>
      'ተከታታይዎን እንደ አንድ ቪዲዮ ማስቀመጥ አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get seriesEditVideoAction => 'ከማስቀመጥዎ በፊት ያርትዑ';

  @override
  String get seriesEditVideoPreparing => 'ክፍሎችዎን በማዘጋጀት ላይ';

  @override
  String get seriesEditVideoFailed =>
      'ተከታታይዎን በአርታዒው ውስጥ መክፈት አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get seriesDeleteAction => 'ተከታታይ ሰርዝ';

  @override
  String get seriesDeleteConfirmTitle => 'ተከታታዩ ይሰረዝ?';

  @override
  String get seriesDeleteConfirmBody =>
      'ይህ ተከታታዩን ከማስተላለፊያዎች ያስወግዳል። በውስጡ ያሉ ቪዲዮዎች አይሰረዙም።';

  @override
  String get seriesDeleteFailed => 'ተከታታዩን መሰረዝ አልተቻለም';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      'ሲያስቀምጡ የመረጡት ሽፋን ይወገዳል። የክፍሎቹን ዝርዝር እርስዎ ብቻ ማየት ይችላሉ። ስም፣ መግለጫ እና መለያዎች ይታያሉ።';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      'ሲያስቀምጡ የመረጡት ሽፋን ይወገዳል። የክፍሎቹ ዝርዝር እርስዎ ብቻ እንዲያዩት ይመሰጠራል። ስም፣ መግለጫ እና መለያዎች ይታያሉ፣ እስካሁን የተጋሩ ቅጂዎችም ሊቀሩ ይችላሉ።';

  @override
  String get seriesEditTitle => 'ተከታታይ አርትዕ';

  @override
  String get listEditTitle => 'ዝርዝር አርትዕ';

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
  String get listShareButton => 'አጋራ';

  @override
  String get listManageButton => 'አስተዳድር';

  @override
  String get peopleListsManagePeopleButton => 'ሰዎችን አስተዳድር';

  @override
  String get listShareFailed => 'ይህን ዝርዝር ማጋራት አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get listSave => 'አስቀምጥ';

  @override
  String get listContinue => 'ቀጥል';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed => 'ይህን ዝርዝር ማዘመን አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get listMakePrivateTitle => 'ይህ ዝርዝር የግል ይሁን?';

  @override
  String get listMakePrivateWarning =>
      'ቪዲዮዎቹ ይመሰጠራሉ፤ ስለዚህ እርስዎ ብቻ ማየት ይችላሉ። ስም፣ መግለጫ፣ መለያዎች እና ሽፋን ይታያሉ፣ እስካሁን የተጋሩ ቅጂዎችም ሊቀሩ ይችላሉ።';

  @override
  String get listMakePublicTitle => 'ይህ ዝርዝር ይፋዊ ይሁን?';

  @override
  String get listMakePublicWarning =>
      'አገናኙ ያለው ማንኛውም ሰው ይህን ዝርዝርና ቪዲዮዎቹን ማየት ይችላል።';

  @override
  String listShareSubject(String name) {
    return '$name በDivine ላይ';
  }

  @override
  String get listCreate => 'ፍጠር';

  @override
  String get listCreateFailed => 'ዝርዝር መፍጠር አልተሳካም።';

  @override
  String get keyManagementTitle => 'Nostr ቁልፎች';

  @override
  String get keyManagementWhatAreKeys => 'Nostr ቁልፎች ምንድን ናቸው?';

  @override
  String get keyManagementExplanation =>
      'የNostr ማንነትህ የክሪፕቶግራፊ ቁልፍ ጥንድ ነው፡\n\n• የህዝብ ቁልፍህ (npub) እንደ ተጠቃሚ ስምህ ነው - በነጻ አጋራው\n• የግል ቁልፍህ (nsec) እንደ ይለፍ ቃልህ ነው - በሚስጥር ያዘው!\n\nnsecህ በማንኛውም Nostr መተግበሪያ ላይ መለያህን እንድትጠቀም ያስችልሃል።';

  @override
  String get keyManagementImportTitle => 'ነባር ቁልፍ አስመጣ';

  @override
  String get keyManagementImportSubtitle =>
      'Nostr መለያ አለህ? እዚህ ለመጠቀም የግል ቁልፍህን (nsec) ለጥፍ።';

  @override
  String get keyManagementImportButton => 'የማስመጣት ቁልፍ';

  @override
  String get keyManagementImportWarning => 'ይህ የአሁኑን ቁልፍ ይተካዋል!';

  @override
  String get keyManagementBackupTitle => 'የእርስዎን ቁልፍ ምትኬ ያስቀምጡ';

  @override
  String get keyManagementBackupSubtitle =>
      'መለያዎን በሌሎች Nostr መተግበሪያዎች ለመጠቀም የግል ቁልፍዎን (nsec) ያስቀምጡ።';

  @override
  String get keyManagementCopyNsec => 'የእኔን የግል ቁልፍ ቅዳ (nsec)';

  @override
  String get keyManagementNeverShare => 'የእርስዎን nsec ለማንም አያካፍሉ!';

  @override
  String get keyManagementKeycastRemoteSigning =>
      'ቁልፍዎ በዚህ መሣሪያ ላይ አይደለም፤ በDivine የመግቢያ አገልግሎት ውስጥ ተቀምጧል። የይለፍ ቃልዎን ያረጋግጡ፤ እኛም እናመጣዋለን።';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      'ቁልፍዎ በDivine የመግቢያ አገልግሎት ተቀምጧል። የመለያዎን የይለፍ ቃል ያስገቡ፤ እኛም እናመጣዋለን።';

  @override
  String get keyManagementKeycastCopyKey => 'ቁልፍ ቅዳ';

  @override
  String get keyManagementKeycastCopyBlocked =>
      'መሣሪያዎ ቅጂውን አግዷል፣ ስለዚህ ቁልፍዎ ወደ ቅንጥብ ሰሌዳ አልደረሰም።';

  @override
  String get keyManagementKeycastWrongPassword => 'የይለፍ ቃሉ አይዛመድም። እንደገና ይሞክሩ።';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      'በጣም ብዙ ሙከራዎች። ይህን ዝጋና ከመጀመሪያው ጀምር።';

  @override
  String get keyManagementKeycastRateLimited =>
      'በጣም ብዙ የቁልፍ ጥያቄዎች። ጥቂት ደቂቃዎች ጠብቀው እንደገና ይሞክሩ።';

  @override
  String get keyManagementKeycastSignInAgain =>
      'ክፍለ ጊዜዎ አልቋል። ቁልፍዎን ለመቅዳት እንደገና ይግቡ።';

  @override
  String get keyManagementKeycastEmailUnverified =>
      'ቁልፍዎን ከመቅዳት በፊት የኢሜይል አድራሻዎን ያረጋግጡ።';

  @override
  String get keyManagementKeycastDenied =>
      'የዚህ መለያ ቁልፎች በDivine ይተዳደራሉ፤ ስለዚህ በዚህ ቦታ መቅዳት አይቻልም።';

  @override
  String get keyManagementKeycastNoKey => 'ለዚህ መለያ የተመዘገበ ቁልፍ የለም።';

  @override
  String get keyManagementKeycastGenericFailure =>
      'የመግቢያ አገልግሎቱን ማግኘት አልተቻለም። እንደገና ሞክር።';

  @override
  String get keyManagementRestrictedTitle => 'ቁልፎችህ በDivine ይተዳደራሉ';

  @override
  String get keyManagementRestrictedBody =>
      'መለያህን ደኅንነቱ የተጠበቀ ለማድረግ፣ የቁልፍ ምትኬና ሌላ ቁልፍ ማስመጣት እዚህ አይገኙም።';

  @override
  String get keyManagementPasteKey => 'እባክህ የግል ቁልፍህን ለጥፍ';

  @override
  String get keyManagementInvalidFormat =>
      'ልክ ያልሆነ የቁልፍ ቅርጸት። በ\"nsec1\" መጀመር አለበት';

  @override
  String get keyManagementConfirmImportTitle => 'ይህ ቁልፍ ይምጣ?';

  @override
  String get keyManagementConfirmImportBody =>
      'ይህ አሁን ያለዎትን ማንነት ከውጪ በመጣው ይተካዋል።\n\nመጀመሪያ ምትኬ ካላስቀመጥከው በስተቀር የአሁኑ ቁልፍህ ይጠፋል።';

  @override
  String get keyManagementImportConfirm => 'አስመጣ';

  @override
  String get keyManagementImportSuccess => 'ቁልፍ በተሳካ ሁኔታ ገብቷል!';

  @override
  String get keyManagementImportFailed => 'ቁልፍ ማስመጣት አልተሳካም። እባክህ እንደገና ሞክር።';

  @override
  String get keyManagementExportSuccess =>
      'የግል ቁልፍ ወደ ቅንጥብ ሰሌዳ ተቀድቷል!\n\nደህንነቱ በተጠበቀ ቦታ ያስቀምጡት።';

  @override
  String get keyManagementExportFailed =>
      'ቁልፉን ወደ ውጭ መላክ አልተሳካም። እባክህ እንደገና ሞክር።';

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
  String get keyManagementYourPublicKeyLabel => 'የህዝብ ቁልፍህ (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => 'የህዝብ ቁልፍ ቅዳ';

  @override
  String get keyManagementPublicKeyCopied => 'የህዝብ ቁልፍ ተቀድቷል';

  @override
  String get saveOriginalSavedToCameraRoll => 'ወደ ካሜራ ጥቅል ተቀምጧል';

  @override
  String get saveOriginalShare => 'አጋራ';

  @override
  String get saveOriginalDone => 'ተከናውኗል';

  @override
  String get saveOriginalPhotosAccessNeeded => 'የፎቶዎች መዳረሻ ያስፈልጋል';

  @override
  String get saveOriginalPhotosAccessMessage =>
      'ቪዲዮዎችን ለማስቀመጥ በቅንብሮች ውስጥ የፎቶዎች መዳረሻ ፍቀድ።';

  @override
  String get saveOriginalOpenSettings => 'ቅንብሮችን ይክፈቱ';

  @override
  String get saveOriginalNotNow => 'አሁን አይደለም';

  @override
  String get saveOriginalDownloadFailed => 'ማውረድ አልተሳካም።';

  @override
  String get saveOriginalDismiss => 'አሰናብት';

  @override
  String get saveOriginalDownloadingVideo => 'ቪዲዮን በማውረድ ላይ';

  @override
  String get saveOriginalSavingToCameraRoll => 'ወደ ካሜራ ጥቅል በማስቀመጥ ላይ';

  @override
  String get saveOriginalFetchingVideo => 'ቪዲዮውን ከአውታረ መረብ በማምጣት ላይ...';

  @override
  String get saveOriginalSavingVideo => 'የመጀመሪያውን ቪዲዮ ወደ ካሜራ ጥቅልዎ በማስቀመጥ ላይ...';

  @override
  String get soundTitle => 'ድምፅ';

  @override
  String get soundOriginalSound => 'ኦሪጅናል ድምጽ';

  @override
  String get soundSourceVideo => 'ምንጭ ቪዲዮ';

  @override
  String get soundNoVideosYet => 'እስካሁን ምንም ቪዲዮዎች የሉም';

  @override
  String get soundBeFirstToUse => 'ይህን ድምጽ ለመጠቀም የመጀመሪያው ይሁኑ!';

  @override
  String get soundFailedToLoadVideos => 'ቪዲዮዎችን መጫን አልተሳካም።';

  @override
  String get soundRetry => 'እንደገና ይሞክሩ';

  @override
  String get soundVideosUnavailable => 'ቪዲዮዎች አይገኙም።';

  @override
  String get soundCouldNotLoadDetails => 'የቪዲዮ ዝርዝሮችን መጫን አልተቻለም';

  @override
  String get soundPreview => 'ቅድመ እይታ';

  @override
  String get soundStop => 'ተወ';

  @override
  String get soundUseSound => 'ድምጽን ተጠቀም';

  @override
  String get soundNoVideoCount => 'እስካሁን ምንም ቪዲዮዎች የሉም';

  @override
  String get soundOneVideo => '1 ቪዲዮ';

  @override
  String soundVideoCount(int count) {
    return '$count ቪዲዮዎች';
  }

  @override
  String get soundUnableToPreview => 'ድምጽን አስቀድሞ ማየት አልተቻለም - ምንም ኦዲዮ የለም።';

  @override
  String get soundPreviewFailed => 'ቅድመ እይታን ማጫወት አልተሳካም። እባክህ እንደገና ሞክር።';

  @override
  String get soundViewSource => 'ምንጭ ይመልከቱ';

  @override
  String get soundCreditEdited => 'የተስተካከለ';

  @override
  String get soundCloseTooltip => 'ገጠመ';

  @override
  String get legalTitle => 'ህጋዊ';

  @override
  String get legalTermsOfService => 'የአገልግሎት ውል';

  @override
  String get legalTermsOfServiceSubtitle => 'የአጠቃቀም ደንቦች እና ሁኔታዎች';

  @override
  String get legalPrivacyPolicy => 'የግላዊነት ፖሊሲ';

  @override
  String get legalPrivacyPolicySubtitle => 'የእርስዎን ውሂብ እንዴት እንደምንይዝ';

  @override
  String get legalSafetyStandards => 'የደህንነት ደረጃዎች';

  @override
  String get legalSafetyStandardsSubtitle => 'የማህበረሰብ መመሪያዎች እና ደህንነት';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => 'የቅጂ መብት እና የማውረድ ፖሊሲ';

  @override
  String get legalOpenSourceLicenses => 'ክፍት ምንጭ ፍቃዶች';

  @override
  String get legalOpenSourceLicensesSubtitle => 'የሶስተኛ ወገን ጥቅል ባህሪያት';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return '$pageName መክፈት አልተቻለም';
  }

  @override
  String get categoryAction => 'ድርጊት';

  @override
  String get categoryAdventure => 'ጀብዱ';

  @override
  String get categoryAnimals => 'እንስሳት';

  @override
  String get categoryAnimation => 'አኒሜሽን';

  @override
  String get categoryArchitecture => 'አርክቴክቸር';

  @override
  String get categoryArt => 'ስነ ጥበብ';

  @override
  String get categoryAutomotive => 'አውቶሞቲቭ';

  @override
  String get categoryAwardShow => 'የሽልማት ትርዒት';

  @override
  String get categoryAwards => 'ሽልማቶች';

  @override
  String get categoryBaseball => 'ቤዝቦል';

  @override
  String get categoryBasketball => 'የቅርጫት ኳስ';

  @override
  String get categoryBeauty => 'ውበት';

  @override
  String get categoryBeverage => 'መጠጥ';

  @override
  String get categoryCars => 'መኪኖች';

  @override
  String get categoryCelebration => 'አከባበር';

  @override
  String get categoryCelebrities => 'ታዋቂ ሰዎች';

  @override
  String get categoryCelebrity => 'ታዋቂ ሰው';

  @override
  String get categoryCityscape => 'የከተማ ገጽታ';

  @override
  String get categoryComedy => 'አስቂኝ';

  @override
  String get categoryConcert => 'ኮንሰርት';

  @override
  String get categoryCooking => 'ምግብ ማብሰል';

  @override
  String get categoryCostume => 'አልባሳት';

  @override
  String get categoryCrafts => 'የእጅ ሥራዎች';

  @override
  String get categoryCrime => 'ወንጀል';

  @override
  String get categoryCulture => 'ባህል';

  @override
  String get categoryDance => 'ዳንስ';

  @override
  String get categoryDiy => 'DIY';

  @override
  String get categoryDrama => 'ድራማ';

  @override
  String get categoryEducation => 'ትምህርት';

  @override
  String get categoryEmotional => 'ስሜታዊ';

  @override
  String get categoryEmotions => 'ስሜቶች';

  @override
  String get categoryEntertainment => 'መዝናኛ';

  @override
  String get categoryEvent => 'ክስተት';

  @override
  String get categoryFamily => 'ቤተሰብ';

  @override
  String get categoryFans => 'ደጋፊዎች';

  @override
  String get categoryFantasy => 'ምናባዊ';

  @override
  String get categoryFashion => 'ቅጥ';

  @override
  String get categoryFestival => 'በዓል';

  @override
  String get categoryFilm => 'ፊልም';

  @override
  String get categoryFitness => 'የአካል ብቃት';

  @override
  String get categoryFood => 'ምግብ';

  @override
  String get categoryFootball => 'እግር ኳስ';

  @override
  String get categoryFurniture => 'የቤት ዕቃዎች';

  @override
  String get categoryGaming => 'ጨዋታ';

  @override
  String get categoryGolf => 'ጎልፍ';

  @override
  String get categoryGrooming => 'ማበጠር';

  @override
  String get categoryGuitar => 'ጊታር';

  @override
  String get categoryHalloween => 'ሃሎዊን';

  @override
  String get categoryHealth => 'ጤና';

  @override
  String get categoryHockey => 'ሆኪ';

  @override
  String get categoryHoliday => 'በዓል';

  @override
  String get categoryHome => 'ቤት';

  @override
  String get categoryHomeImprovement => 'የቤት መሻሻል';

  @override
  String get categoryHorror => 'አስፈሪ';

  @override
  String get categoryHospital => 'ሆስፒታል';

  @override
  String get categoryHumor => 'ቀልድ';

  @override
  String get categoryInteriorDesign => 'የውስጥ ንድፍ';

  @override
  String get categoryInterview => 'ቃለ መጠይቅ';

  @override
  String get categoryKids => 'ልጆች';

  @override
  String get categoryLifestyle => 'የአኗኗር ዘይቤ';

  @override
  String get categoryMagic => 'አስማት';

  @override
  String get categoryMakeup => 'ሜካፕ';

  @override
  String get categoryMedical => 'ሕክምና';

  @override
  String get categoryMusic => 'ሙዚቃ';

  @override
  String get categoryMystery => 'ምስጢር';

  @override
  String get categoryNature => 'ተፈጥሮ';

  @override
  String get categoryNews => 'ዜና';

  @override
  String get categoryOutdoor => 'ከቤት ውጭ';

  @override
  String get categoryParty => 'ፓርቲ';

  @override
  String get categoryPeople => 'ሰዎች';

  @override
  String get categoryPerformance => 'አፈጻጸም';

  @override
  String get categoryPets => 'የቤት እንስሳት';

  @override
  String get categoryPolitics => 'ፖለቲካ';

  @override
  String get categoryPrank => 'ፕራንክ';

  @override
  String get categoryPranks => 'ፕራንክ';

  @override
  String get categoryRealityShow => 'የእውነታ ትርኢት';

  @override
  String get categoryRelationship => 'ግንኙነት';

  @override
  String get categoryRelationships => 'ግንኙነቶች';

  @override
  String get categoryRomance => 'የፍቅር ጓደኝነት';

  @override
  String get categorySchool => 'ትምህርት ቤት';

  @override
  String get categoryScienceFiction => 'የሳይንስ ልብወለድ';

  @override
  String get categorySelfie => 'የራስ ፎቶ';

  @override
  String get categoryShopping => 'ግዢ';

  @override
  String get categorySkateboarding => 'የስኬትቦርዲንግ';

  @override
  String get categorySkincare => 'የቆዳ እንክብካቤ';

  @override
  String get categorySoccer => 'እግር ኳስ';

  @override
  String get categorySocialGathering => 'ማህበራዊ ስብሰባ';

  @override
  String get categorySocialMedia => 'ማህበራዊ ሚዲያ';

  @override
  String get categorySports => 'ስፖርት';

  @override
  String get categoryTalkShow => 'የውይይት ትዕይንት';

  @override
  String get categoryTech => 'ቴክ';

  @override
  String get categoryTechnology => 'ቴክኖሎጂ';

  @override
  String get categoryTelevision => 'ቴሌቪዥን';

  @override
  String get categoryToys => 'መጫወቻዎች';

  @override
  String get categoryTransportation => 'መጓጓዣ';

  @override
  String get categoryTravel => 'ጉዞ';

  @override
  String get categoryUrban => 'ከተማ';

  @override
  String get categoryViolence => 'ብጥብጥ';

  @override
  String get categoryVlog => 'ቪሎግ';

  @override
  String get categoryVlogging => 'ቭሎግ ማድረግ';

  @override
  String get categoryWrestling => 'ትግል';

  @override
  String get profileSetupUploadStaged => 'ተሰቅሏል — ለመተግበር አስቀምጥን ጠቅ ያድርጉ';

  @override
  String inboxBlockedUser(String displayName) {
    return 'ታግዷል $displayName';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return 'ታግዷል $displayName';
  }

  @override
  String get inboxRemovedConversation => 'ውይይት ተወግዷል';

  @override
  String get inboxRestorePausedTitle => 'አንዳንድ ውይይቶች ወደነበሩበት መመለስ አላጠናቀቁም';

  @override
  String get conversationRestorePausedTitle => 'ይህ ውይይት ወደነበረበት መመለስ አላጠናቀቀም';

  @override
  String get inboxRestoreRetryAction => 'እንደገና ሞክር';

  @override
  String get inboxRestoringMessages => 'መልዕክቶችዎን ወደነበሩበት በመመለስ ላይ…';

  @override
  String get inboxEmptyTitle => 'እስካሁን ምንም መልዕክቶች የሉም';

  @override
  String get inboxEmptySubtitle => 'ያ + ቁልፍ አይነክሰውም።';

  @override
  String get inboxLoadErrorTitle => 'መልዕክቶቹ አልተጫኑም';

  @override
  String get inboxLoadErrorSubtitle => 'ግንኙነትህን አረጋግጠህ እንደገና ሞክር።';

  @override
  String get inboxFilterAll => 'ሁሉም';

  @override
  String get inboxFilterUnread => 'ያልተነበቡ';

  @override
  String get dmBlockedThreadTitle => 'ይህን መለያ አግደዋል';

  @override
  String get dmBlockedThreadBody =>
      'መልእክቶቹ እዚህ ይቆያሉ፣ ስለዚህ ማንበብ ወይም ቅጽበታዊ ገጽ እይታ ማንሳት ይችላሉ። ለመመለስ እገዳውን ያንሱ።';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return '$nameን አግደዋል';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'እዚህ $count ሰዎችን አግደዋል',
      one: 'እዚህ $count ሰው አግደዋል',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'መልእክቶቹ እዚህ ይቆያሉ፣ ስለዚህ ማንበብ ወይም ቅጽበታዊ ገጽ እይታ ማንሳት ይችላሉ። ለመመለስ ከመገለጫቸው እገዳውን ያንሱ።';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'መልእክቶቻቸው እዚህ ተደብቀዋል። እነሱ ግን እርስዎ የሚልኩትን አሁንም ማየት ይችላሉ።',
      one: 'መልእክቶቻቸው እዚህ ተደብቀዋል። እሳቸው ግን እርስዎ የሚልኩትን አሁንም ማየት ይችላሉ።',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ያለ እነሱ አዲስ ውይይት ይጀምሩ',
      one: 'ያለ እሳቸው አዲስ ውይይት ይጀምሩ',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => 'የተደበቀ መልእክት';

  @override
  String get dmHiddenMessageShowAction => 'ያሳዩ';

  @override
  String get dmUnresolvedThreadTitle => 'ይህን ውይይት መጫን አልተቻለም';

  @override
  String get dmUnresolvedThreadBody =>
      'ተመልሰው ውይይቱን እንደገና ይክፈቱ። ከተጫነ በኋላ መልስ መስጠት ይችላሉ።';

  @override
  String get inboxFilterBlocked => 'የታገዱ';

  @override
  String get inboxBlockedEmptyTitle => 'የታገዱ ውይይቶች የሉም';

  @override
  String get inboxBlockedEmptySubtitle => 'የሚያግዷቸው መለያዎች እዚህ ይታያሉ።';

  @override
  String get inboxBlockedNoMessages => 'መልእክቶች የሉም';

  @override
  String get inboxUnreadEmptyTitle => 'ሁሉንም አንብበሃል';

  @override
  String get inboxUnreadEmptySubtitle => 'አሁን ያልተነበበ መልዕክት የለም።';

  @override
  String get inboxSearchHint => 'መልዕክቶችን ፈልግ';

  @override
  String get inboxSupportRowTitle => 'የDivine ቁጥጥር';

  @override
  String get inboxSupportRowSubtitle => 'ሳንካዎች፣ ማጣራት፣ የመለያ ጉዳዮች — እያዳመጥን ነው።';

  @override
  String get inboxSearchEmptyTitle => 'ምንም አልተገኘም';

  @override
  String get inboxSearchEmptySubtitle => 'ሌላ ስም ወይም ቃል ሞክር።';

  @override
  String inboxActionReport(String displayName) {
    return 'ሪፖርት $displayName';
  }

  @override
  String inboxActionBlock(String displayName) {
    return 'አግድ $displayName';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return 'እገዳን አንሳ $displayName';
  }

  @override
  String get inboxActionRemove => 'ውይይት አስወግድ';

  @override
  String get inboxRemoveConfirmTitle => 'ውይይት ይወገድ?';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return 'ይህ ከ$displayName ጋር ያለህን ውይይት ከመልእክት ሳጥንህ ያስወግዳል። እንደገና መልእክት ከላከልህ አዲስ ውይይት ይጀምራል።';
  }

  @override
  String get inboxRemoveConfirmConfirm => 'አስወግድ';

  @override
  String get inboxCollabInviteCardTitle => 'የተባባሪ ግብዣ';

  @override
  String get inboxCollabInviteCardUntitledVideo => 'ርዕስ የሌለው ቪዲዮ';

  @override
  String get clickableTextViewVideoLink => 'ቪዲዮውን ይመልከቱ';

  @override
  String get messageExternalLinkDialogTitle => 'ውጫዊ ሊንክ ይክፈቱ?';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'ይህ ሊንክ ወደ ውጫዊ ድረ-ገጽ ይሄዳል እና ደህንነቱ አልተረጋገጠም:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => 'ክፈት';

  @override
  String get inboxCollabInviteCoPostButton => 'አብረህ ለጥፍ';

  @override
  String get inboxCollabInviteNotMineButton => 'የኔ አይደለም';

  @override
  String get inboxCollabInvitePreviewTitle => 'የጋራ ልጥፍ ግብዣ';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return 'ከ$displayName የጋራ ልጥፍ ግብዣ';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      'አብሮ መለጠፍ ይህን ቪዲዮ እንደ ትብብር ወደ የጊዜ መስመርህ ያክለዋል።';

  @override
  String get inboxCollabInviteAcceptedStatus => 'ተቀባይነት አግኝቷል';

  @override
  String get inboxCollabInviteIgnoredStatus => 'ችላ ተብሏል';

  @override
  String get inboxCollabInviteAcceptError => 'መቀበል አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get inboxCollabInviteSentStatus => 'ግብዣ ተልኳል።';

  @override
  String get inboxSharedVideoPreview => 'ቪዲዮ አጋርቷል';

  @override
  String get inboxFileMessageFile => 'ፋይል';

  @override
  String get inboxFileMessagePhoto => 'ፎቶ';

  @override
  String get inboxFileMessageUnopenable => 'Divine ይህን ገና መክፈት አይችልም።';

  @override
  String get inboxFilePreviewFile => 'ፋይል ተልኳል';

  @override
  String get inboxFilePreviewPhoto => 'ፎቶ ተልኳል';

  @override
  String get inboxFilePreviewVideo => 'ቪዲዮ ተልኳል';

  @override
  String get inboxFilePreviewAudio => 'የድምፅ መልእክት ተልኳል';

  @override
  String get inboxVoiceMessageLabel => 'የድምፅ መልእክት';

  @override
  String get inboxVoiceMessagePlay => 'የድምፅ መልእክቱን አጫውት';

  @override
  String get inboxVoiceMessagePause => 'የድምፅ መልእክቱን ለአፍታ አቁም';

  @override
  String get inboxVoiceMessageLoading => 'የድምፅ መልእክት በመጫን ላይ';

  @override
  String get inboxVoiceMessagePosition => 'በድምፅ መልእክቱ ውስጥ ያለ ቦታ';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$position ከ$duration';
  }

  @override
  String get inboxVoiceMessageFailed =>
      'ይህን የድምፅ መልእክት መጫን አልተቻለም። እንደገና ለመሞከር አጫውትን ይንኩ።';

  @override
  String get inboxVoiceMessageGone => 'ይህ የድምፅ መልእክት ከአሁን በኋላ አይገኝም።';

  @override
  String get inboxVoiceMessageUnplayable => 'ይህ የድምፅ መልእክት እዚህ ሊጫወት አይችልም።';

  @override
  String get inboxConversationCollabInvitePreview => 'የተባባሪ ግብዣ';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return 'በ$title ላይ እንድትተባበር ተጋብዘሃል፦ $url\n\nOpen Divine to review and accept.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return 'በቪዲዮ ላይ እንድትተባበር ተጋብዘሃል፦ $url\n\nOpen Divine to review and accept.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count የተባባሪ ግብዣዎች አልተላኩም።',
      one: '$count የተባባሪ ግብዣ አልተላከም።',
    );
    return 'ቪዲዮ ተለጠፈ፣ ግን $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      'ይህ ውይይት ከማን ጋር እንደሆነ ማወቅ አልቻልንም። ከመልእክት ሳጥንህ እንደገና ክፈተው።';

  @override
  String get dmSendBlockedMessage =>
      'መልእክት መላክ የምትችለው ለኦፊሴላዊ የDivine መለያዎች ብቻ ነው';

  @override
  String get dmSendBlockedRetiredMessage =>
      'ይህን ውይይት የሚያነበው የለም። በምትኩ Divine Moderation ላይ መልእክት ይላኩ።';

  @override
  String get dmDeleteRefusedMessage => 'ለሁሉም ሰው መሰረዝ አልተቻለም።';

  @override
  String get dmDeleteRefusedDetails => 'አንዳንድ ሰዎች አሁንም ይህን መልእክት ማየት ይችላሉ።';

  @override
  String get dmRetiredThreadClosedTitle => 'ይህ ውይይት ተዘግቷል።';

  @override
  String get dmFormerModerationAccountName => 'የቀድሞ የቁጥጥር መለያ';

  @override
  String get dmNoteToSelfName => 'እኔ';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'ይህ የDivine Moderation ማሳወቂያ ሊወገድ አይችልም።';

  @override
  String get dmRetiredThreadClosedBody =>
      'Divine Moderation ወደ አዲስ መለያ አዛውረናል። ይህን መለያ የሚያነበው የለም።';

  @override
  String get dmRetiredThreadOpenSupport => 'Divine Moderation ላይ መልእክት ይላኩ';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'መልዕክቱ መላክ አልተሳካም';

  @override
  String get dmResendFailedMessage => 'አሁንም መላክ አልተሳካም';

  @override
  String get dmSendFailedSubtitle => 'አሁን እንደገና ላክ ወይም መሞከር አቁም።';

  @override
  String get dmSendFailedRetry => 'እንደገና ይሞክሩ';

  @override
  String get dmSendPartialMessage => 'ተልኳል፣ ግን ወደ ሌሎች መሣሪያዎች አልተመሳሰለም';

  @override
  String get dmConversationLoadError => 'መልዕክቶችን መጫን አልተቻለም';

  @override
  String get dmConversationTyping => 'በመተየብ ላይ…';

  @override
  String get dmMessageInputHint => 'አንድ ነገር በል…';

  @override
  String get dmMessageBubbleSentHint => 'የተላከ መልእክት';

  @override
  String get dmMessageBubbleReceivedHint => 'የተቀበለ መልእክት';

  @override
  String get dmMessageBubbleLongPressHint => 'የመልእክት እርምጃዎች';

  @override
  String get dmMessageBubbleFailedTapHint => 'መልእክቱን እንደገና ይላኩ ወይም ይሰርዙ';

  @override
  String get dmMessageActionCopyText => 'ጽሑፍ ቅዳ';

  @override
  String get dmMessageActionCopyVideoUrl => 'የቪዲዮ URL ቅዳ';

  @override
  String get dmMessageActionDeleteForEveryone => 'ለሁሉም ሰው ሰርዝ';

  @override
  String get dmMessageActionReport => 'ሪፖርት አድርግ';

  @override
  String get dmMessageActionRetrySend => 'እንደገና ላክ';

  @override
  String get dmMessageActionCancelSend => 'መሞከር አቁም';

  @override
  String get dmReactionAddCustomA11yLabel => 'ብጁ የኢሞጂ ምላሽ አክል';

  @override
  String dmReelReplyComposerHint(String name) {
    return 'ለ$name መልእክት…';
  }

  @override
  String get dmReelReplyComposerHintSelf => 'ለራስዎ ይመልሱ…';

  @override
  String get dmReelReplyComposerSemanticLabel => 'ለዚህ ሪል ይመልሱ';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'ለጥያቄዎ መልስ፦ $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return 'የእርስዎ መልስ፦ $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => 'በቪዲዮ ይመልሱ';

  @override
  String get dmReelReplyViewChat => 'ውይይት ይመልከቱ';

  @override
  String get dmReelReplySentAnnouncement => 'መልስ ተልኳል';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return 'በ$emoji ምላሽ ሰጥተዋል';
  }

  @override
  String get dmReelReplyFailed => 'መላክ አልተቻለም';

  @override
  String get dmReelReplyUnverified => 'መላኩን ማረጋገጥ አልተቻለም';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'የአንተ ምላሽ፦ $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$name በ$emoji ምላሽ ሰጥቷል';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'ምላሽ በመላክ ላይ፦ $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return 'የ$emoji ምላሽዎን መላክ አልተቻለም። እንደገና ለመሞከር ሁለቴ ይንኩ';
  }

  @override
  String get dmReactionChipRetryAnnouncement => 'ምላሹን እንደገና በመሞከር ላይ';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      'ሌላ ምላሽ ከማከልዎ በፊት የቀድሞውን ምላሽዎን ማስወገድ ያጠናቅቁ።';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'ምላሾች';

  @override
  String get dmReactionsViewA11yLabel => 'ማን ምላሽ እንደሰጠ ይመልከቱ';

  @override
  String get dmReactionRemoveAction => 'አስወግድ';

  @override
  String get dmReactionRetryAction => 'እንደገና ሞክር';

  @override
  String get dmFormatBold => 'ደማቅ';

  @override
  String get dmFormatItalic => 'አዘንብል';

  @override
  String get dmFormatStrikethrough => 'መሰረዝ';

  @override
  String get dmFormatCode => 'ኮድ';

  @override
  String get dmStatusFailed => 'መላክ አልተሳካም';

  @override
  String get dmStatusNotSentToEveryone => 'ለሁሉም ሰው አልተላከም';

  @override
  String get dmStatusNotSent => 'አልተላከም';

  @override
  String get inboxConversationActionsSheetLabel => 'የውይይት እርምጃዎች';

  @override
  String inboxConversationTileLabel(String displayName) {
    return 'የ$displayName ውይይት';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return 'ያልተነበበ፣ የ$displayName ውይይት';
  }

  @override
  String get inboxConversationTileLongPressHint => 'የውይይት እርምጃዎችን አሳይ';

  @override
  String get exploreSearchHint => 'ይፈልጉ...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '$count ቪዲዮዎች';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'የደንበኝነት ምዝገባን ማዘመን አልተሳካም። እባክህ እንደገና ሞክር።';

  @override
  String get curatedListEmptyTitle => 'በዚህ ዝርዝር ውስጥ ምንም ቪዲዮዎች የሉም';

  @override
  String get curatedListEmptySubtitle => 'ለመጀመር ቪዲዮዎችን ያክሉ';

  @override
  String get curatedListLoadingVideos => 'ቪዲዮዎችን በመጫን ላይ...';

  @override
  String get curatedListFailedToLoad => 'ዝርዝሩን መጫን አልተሳካም';

  @override
  String get curatedListVideoNotAvailable => 'ቪዲዮው አይገኝም';

  @override
  String get curatedListActionsTooltip => 'የዝርዝር እርምጃዎች';

  @override
  String get curatedListDeleteConfirmTitle => 'ዝርዝር ይሰረዝ?';

  @override
  String get curatedListDeleteConfirmBody =>
      'ይህ ዝርዝሩን ከማስተላለፊያዎች ያስወግዳል። በዝርዝሩ ውስጥ ያሉ ቪዲዮዎች አይሰረዙም።';

  @override
  String get curatedListDeletedSnack => 'ዝርዝሩ ተሰርዟል';

  @override
  String get curatedListDeleteFailed => 'ዝርዝሩን መሰረዝ አልተቻለም';

  @override
  String get peopleListsActionsTooltip => 'የዝርዝር እርምጃዎች';

  @override
  String get listDeleteAction => 'ዝርዝር ሰርዝ';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => 'ዝርዝር ይሰረዝ?';

  @override
  String get peopleListsDeleteConfirmBody =>
      'ይህ ዝርዝሩን ለሁሉም ሰው ያስወግዳል። በውስጡ ያሉ ሰዎች ክትትል አይቋረጥም።';

  @override
  String get peopleListsDeleteFailed => 'ዝርዝሩን መሰረዝ አልተቻለም';

  @override
  String get commonRetry => 'እንደገና ይሞክሩ';

  @override
  String get commonSomethingWentWrong => 'የሆነ ችግር ተፈጥሯል';

  @override
  String get commonDelete => 'ሰርዝ';

  @override
  String get commonCancel => 'ሰርዝ';

  @override
  String get commonBack => 'ተመለስ';

  @override
  String get commonReload => 'እንደገና ይጫኑ';

  @override
  String get commonClose => 'ዝጋ';

  @override
  String get commonNotNow => 'አሁን አይደለም';

  @override
  String get commonLoading => 'በመጫን ላይ';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'ሽፋኑን ማዘመን አልተቻለም። እንደገና ሞክር።';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement => 'ሽፋን ተዘምኗል';

  @override
  String get videoMetadataC2paMissingTitle => 'ያለ የይዘት መታወቂያዎች ይለጠፍ?';

  @override
  String get videoMetadataC2paMissingBody =>
      'ለዚህ ቪዲዮ የይዘት መታወቂያዎችን መጨመር አልቻልንም። እንደገና ለመሞከር እንደገና ይፍጠሩ ወይም እንዳለ ይለጥፉ።';

  @override
  String get videoMetadataC2paMissingNote =>
      'የይዘት መታወቂያዎች የበይነመረብ ግንኙነት ያስፈልጋቸዋል።';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'የይዘት ማረጋገጫ አገልግሎቱ ምላሽ አልሰጠም። ይህ የአንተ ግንኙነት ችግር አይደለም።';

  @override
  String get videoMetadataC2paMissingRegenerate => 'እንደገና ፍጠር';

  @override
  String get videoMetadataC2paMissingSkip => 'ዝለል';

  @override
  String get videoMetadataC2paUnavailableTitle => 'በዚህ ስሪት የይዘት መታወቂያዎች የሉም';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'ይህ የDivine ስሪት በቪዲዮዎችዎ ውስጥ የይዘት መታወቂያዎችን ማካተት አይችልም። አሁንም እንደተለመደው መለጠፍ ይችላሉ።';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'የይዘት መታወቂያዎችን ለማከል Divineን ከZapstore ወይም ከGoogle Play ይጫኑ።';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'የይዘት መታወቂያዎችን ለማከል Divineን ከApp Store ይጫኑ።';

  @override
  String get videoMetadataAnimatedStickersMissingTitle => 'እንቅስቃሴው አልወረደም';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return 'የ$names እንቅስቃሴን ማውረድ አልቻልንም። እንደገና ይሞክሩ፣ ወይም በማይንቀሳቀሰው ስሪት ይቀጥሉ።';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill => 'የማይንቀሳቀሰውን ተጠቀም';

  @override
  String get videoMetadataLooksMissingTitle => 'ተፅዕኖው አልወረደም';

  @override
  String get videoMetadataLooksMissingBody =>
      'በዚህ ቪዲዮ ውስጥ ያለ ተፅዕኖ ማውረድ አልቻልንም። እንደገና ይሞክሩ፣ ወይም ያለ እሱ ይቀጥሉ።';

  @override
  String get videoMetadataLooksMissingLeaveOut => 'ያለ እሱ ቀጥል';

  @override
  String get videoMetadataGenerationFailed => 'ማመንጨት አልተሳካም';

  @override
  String get videoMetadataTags => 'መለያዎች';

  @override
  String get videoMetadataExpiration => 'የማለቂያ ጊዜ';

  @override
  String get videoMetadataExpirationNotExpire => 'ጊዜው አያልቅም።';

  @override
  String get videoMetadataExpirationOneDay => '1 ቀን';

  @override
  String get videoMetadataExpirationOneWeek => '1 ሳምንት';

  @override
  String get videoMetadataExpirationOneMonth => '1 ወር';

  @override
  String get videoMetadataExpirationOneYear => '1 አመት';

  @override
  String get videoMetadataExpirationOneDecade => '1 አስርት አመታት';

  @override
  String get videoMetadataContentWarnings => 'የይዘት ማስጠንቀቂያዎች';

  @override
  String get videoEditorStickers => 'ተለጣፊዎች';

  @override
  String get trendingTitle => 'በመታየት ላይ ያለ';

  @override
  String get libraryDeleteConfirm => 'ሰርዝ';

  @override
  String get libraryWebUnavailableHeadline => 'ቤተ-መጽሐፍት በሞባይል መተግበሪያ ውስጥ ይገኛል።';

  @override
  String get libraryWebUnavailableDescription =>
      'ረቂቆች እና ክሊፖች በመሳሪያዎ ላይ ተቀምጠዋል፣ስለዚህ እነሱን ለማስተዳደር በስልክዎ ላይ Divineን ይክፈቱ።';

  @override
  String get librarySeriesGuideTitle => 'ተከታታይ እንዴት እንደሚሠራ';

  @override
  String get librarySeriesIntro =>
      'ተከታታይ ሰዎች በቅደም ተከተል ሊመለከቷቸው የሚችሉ የቪዲዮዎችዎ ስብስብ ነው።';

  @override
  String get librarySeriesVisibility =>
      'አንድም ክፍል ከማከልዎ በፊትም እንኳ የተከታታይዎን ስምና መግለጫ ማንኛውም ሰው ማየት ይችላል።';

  @override
  String get librarySeriesAddHelp =>
      'የለጠፏቸውን ቪዲዮዎች እንዲጫወቱ በሚፈልጉት ቅደም ተከተል ይምረጡ። አንድን ቪዲዮ ወደ ሌላ ተከታታይ ሲያዛውሩ ከመጀመሪያው ተከታታይ ይወጣል።';

  @override
  String get librarySeriesPostHelp =>
      'በ«ዝርዝሮችን ይለጥፉ» ውስጥ ተከታታይ ይምረጡ። ረቂቅ ክፍል የሚሆነው ሲለጥፉት ብቻ ነው።';

  @override
  String get librarySeriesManageHelp =>
      'የተከታታዩን ዝርዝሮች ለማርትዕ ተከታታዩን ይንኩ። አንድን ክፍል ከተከታታዩ ቢያስወግዱም ቪዲዮው በመገለጫዎ ላይ ይቆያል።';

  @override
  String get librarySeriesOrderHelp =>
      'አንድን ክፍል ለማንቀሳቀስ ከጎኑ ያሉትን ስድስት ነጥቦች ይጎትቱ። ከዚያ ለውጦቹን ለማስቀመጥ የማረጋገጫ ምልክቱን ይንኩ። የመጀመሪያው ቪዲዮ ክፍል 1 ነው።';

  @override
  String get librarySeriesSignIn => 'ተከታታዮችን ለመፍጠርና ለማስተዳደር ይግቡ።';

  @override
  String get librarySeriesEdit => 'ተከታታይ ያርትዑ';

  @override
  String get libraryNoDraftsForSeries => 'የሚታከል ረቂቅ የለም';

  @override
  String get librarySeriesAddDrafts => 'ረቂቆችን ያክሉ';

  @override
  String get libraryTabDrafts => 'ረቂቆች';

  @override
  String get libraryTabClips => 'ክሊፖች';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => 'ከሌሎች';

  @override
  String get libraryScheduledSectionTitle => 'የታቀዱ';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return '$time ይወጣል';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'አገልጋይ በመጠበቅ ላይ';

  @override
  String get libraryScheduledBadgeFailed => 'አልወጣም';

  @override
  String get libraryScheduledBadgeUploading => 'በመስቀል ላይ';

  @override
  String get libraryScheduledRemoteTitle => 'በሌላ መሣሪያ ላይ የታቀደ';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return 'ለ$title ተጨማሪ እርምጃዎች';
  }

  @override
  String get libraryScheduledActionReschedule => 'ሰዓቱን ይቀይሩ';

  @override
  String get libraryScheduledActionPublishNow => 'አሁን ይለጥፉ';

  @override
  String get libraryScheduledActionRetry => 'እንደገና ይሞክሩ';

  @override
  String get libraryScheduledActionCancel => 'ልጥፉን ይሰርዙ';

  @override
  String get libraryScheduledCancelTitle => 'ይህን ልጥፍ ይሰርዙ?';

  @override
  String get libraryScheduledCancelMessage => 'ወደ ረቂቆችዎ ይመለሳል። ምንም አይታተምም።';

  @override
  String get libraryScheduledCancelConfirm => 'አዎ፣ ይሰረዝ';

  @override
  String get libraryScheduledCancelKeep => 'ይቆይ';

  @override
  String get libraryScheduledCancelledSnackbar => 'ተሰርዟል። ወደ ረቂቆችዎ ተመልሷል።';

  @override
  String get libraryScheduledRescheduledSnackbar => 'ወደ አዲሱ ሰዓት ተዛውሯል።';

  @override
  String get libraryScheduledPublishedNowSnackbar => 'ተለጥፏል።';

  @override
  String get libraryScheduledRetryQueuedSnackbar => 'እንደገና በመሞከር ላይ።';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar =>
      'ዘግይቷል — ያ አስቀድሞ ወጥቷል።';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'ቅብብሎሹ ላይ መድረስ አልተቻለም። ከጥቂት ቆይታ በኋላ እንደገና ይሞክሩ።';

  @override
  String get libraryScheduledActionFailedSnackbar => 'አልሰራም። እንደገና ይሞክሩ።';

  @override
  String get libraryDeleteSelectedClipsTooltip => 'የተመረጡ ቅንጥቦችን ሰርዝ';

  @override
  String get libraryCloseSemanticLabel => 'ቤተ-መጻሕፍቱን ዝጋ';

  @override
  String get libraryStopSelectingClipsSemanticLabel => 'ቅንጥቦችን መምረጥ አቁም';

  @override
  String get librarySelectClipsSemanticLabel => 'ቅንጥቦችን ምረጥ';

  @override
  String get libraryGridSizeLabel => 'የፍርግርግ መጠን';

  @override
  String get libraryDisplayOptionsLabel => 'መደርደር እና የፍርግርግ መጠን';

  @override
  String get libraryMoreActionsSemanticLabel => 'ተጨማሪ የቤተ-መጽሐፍት እርምጃዎች';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count አምዶች',
      one: '$count አምድ',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'ምረጥ';

  @override
  String get librarySortNewestCreation => 'በጣም አዲስ የተፈጠረ';

  @override
  String get librarySortOldestCreation => 'በጣም አሮጌ የተፈጠረ';

  @override
  String get librarySortLongestClip => 'ረጅሙ ክሊፕ';

  @override
  String get librarySortShortestClip => 'አጭሩ ክሊፕ';

  @override
  String get librarySortSquareFirst => 'ካሬ በመጀመሪያ';

  @override
  String get librarySortVerticalFirst => 'ቁመት በመጀመሪያ';

  @override
  String get libraryDeleteClipsWarning => 'ይህ እርምጃ ሊቀለበስ አይችልም።';

  @override
  String get libraryPreparingVideo => 'ቪዲዮ በማዘጋጀት ላይ...';

  @override
  String libraryCreateVideo(int count) {
    return 'ቪዲዮ ፍጠር ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ክሊፖች',
      one: '$count ክሊፕ',
    );
    return '$_temp0 ወደ $destination ተቀምጠዋል';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return '$successCount ተቀምጧል፣ $failureCount አልተሳካም።';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return 'ወደ $destination ማስቀመጥ አልተቻለም';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return '$destination ፍቃድ ተከልክሏል።';
  }

  @override
  String get libraryGalleryImportLabel => 'ክሊፖችን ከጋለሪዎ ያክሉ';

  @override
  String get libraryGalleryImportExplainerTitle => 'ክሊፖችዎን ይመልሱ';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'መመለስ የሚችሉት በDivine ካሜራ የቀረጿቸውን ክሊፖች ብቻ ነው። ሌላ ነገር ወደ ክሊፖችዎ እንዳይገባ እያንዳንዱን በመጀመሪያ በC2PA እናረጋግጣለን።';

  @override
  String get libraryGalleryImportExplainerButton => 'ክሊፖችን ይምረጡ';

  @override
  String get libraryGalleryImportTitle => 'ከጋለሪ ያክሉ';

  @override
  String get libraryGalleryImportItemWaiting => 'በመጠባበቅ ላይ…';

  @override
  String get libraryGalleryImportItemChecking => 'በማረጋገጥ ላይ…';

  @override
  String get libraryGalleryImportItemAdded => 'ወደ ክሊፖችዎ ታክሏል';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary => 'አስቀድሞ በክሊፖችዎ ውስጥ አለ';

  @override
  String get libraryGalleryImportItemNotVerified =>
      'በDivine መቀረጹን ማረጋገጥ አልተቻለም';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      'አሁን ማረጋገጥ አልተቻለም። ቆይተው እንደገና ይሞክሩ።';

  @override
  String get libraryGalleryImportDone => 'ተጠናቋል';

  @override
  String get librarySaveSelectedClipsTooltip => 'የተመረጡ ክሊፖችን ወደ ጋለሪዎ ያስቀምጡ';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ክሊፖች ያለ ማረጋገጫቸው ተቀምጠዋል፣ ስለዚህ ወደ ክሊፖችዎ መመለስ አይችሉም።',
      one: '$count ክሊፕ ያለ ማረጋገጫው ተቀምጧል፣ ስለዚህ ወደ ክሊፖችዎ መመለስ አይችልም።',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => 'ዝርዝሮች';

  @override
  String get libraryGallerySaveWarningTitle => 'ያለ ማረጋገጫ ተቀምጧል';

  @override
  String get libraryGallerySaveWarningIntro =>
      'ከጋለሪዎ መመለስ የሚችሉት በDivine እንደተቀረጹ ማረጋገጫ ያላቸው ክሊፖች ብቻ ናቸው። የእነዚህ ክሊፖች ቅጂዎች ያለዚያ ማረጋገጫ ተቀምጠዋል።';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'ማረጋገጫው አሁን ሊታከል አልቻለም፣ ምናልባት ከመስመር ውጭ ስለነበሩ ይሆናል። ማረጋገጫ ያለው ቅጂ ለማስቀመጥ እንደገና ይሞክሩ።';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'የስቶፕ ሞሽን ክሊፖች ከፎቶዎች የተሠሩ ናቸው፣ ፎቶዎች ደግሞ ማረጋገጫ መያዝ አይችሉም።';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'ይህ የDivine ስሪት ለክሊፖች ማረጋገጫ ማከል አይችልም።';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'ይህ ክሊፕ ማረጋገጫ የለውም፣ Divine ደግሞ በኋላ ሊያክልለት አይችልም።';

  @override
  String get libraryGallerySaveWarningSavedWithProof => 'ከማረጋገጫው ጋር ተቀምጧል';

  @override
  String get libraryGallerySaveSigning => 'ለክሊፖችዎ ማረጋገጫ እየታከለ ነው…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'ክሊፕ $current ከ$total እየተቀመጠ ነው…',
      one: 'ክሊፕዎ እየተቀመጠ ነው…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ክሊፖች ተሰርዘዋል',
      one: '$count ክሊፕ ተሰርዟል',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => 'ቀልብስ';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: 'በ$daysLeft ቀናት ውስጥ በራስ-ሰር ይሰረዛል',
      one: 'ነገ በራስ-ሰር ይሰረዛል',
      zero: 'ዛሬ በራስ-ሰር ይሰረዛል',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts => 'ረቂቆችን መጫን አልተቻለም';

  @override
  String get libraryCouldNotLoadClips => 'ቅንጥቦችን መጫን አልተቻለም';

  @override
  String get libraryOpenErrorDescription =>
      'ቤተ-መጽሐፍትህን በመክፈት ላይ ሳለ የሆነ ችግር ተፈጥሯል። እንደገና መሞከር ይችላሉ።';

  @override
  String get libraryNoDraftsYetTitle => 'እስካሁን ምንም ረቂቅ የለም።';

  @override
  String get libraryNoDraftsYetSubtitle => 'እንደ ረቂቅ ያስቀመጥካቸው ቪዲዮዎች እዚህ ይታያሉ';

  @override
  String get libraryNoSavedClipsTitle => 'እስካሁን የተቀመጡ ክሊፖች የሉም';

  @override
  String get libraryNoSavedClipsSubtitle => 'ከሌሎች ሰዎች የሚያስቀምጧቸው ክሊፖች እዚህ ይታያሉ።';

  @override
  String get libraryNoClipsYetTitle => 'እስካሁን ምንም ክሊፖች የሉም';

  @override
  String get libraryNoClipsYetSubtitle => 'የተቀዱ የቪዲዮ ቅንጥቦችህ እዚህ ይታያሉ';

  @override
  String get libraryDraftDeletedSnackbar => 'ረቂቅ ተሰርዟል።';

  @override
  String get libraryDraftDeleteFailedSnackbar => 'ረቂቅን መሰረዝ አልተሳካም።';

  @override
  String get libraryDraftDuplicatedSnackbar => 'ረቂቅ ተባዝቷል።';

  @override
  String get libraryDraftDuplicateFailedSnackbar => 'ረቂቅን ማባዛት አልተሳካም።';

  @override
  String get libraryDraftInProgressBadge => 'በሂደት ላይ';

  @override
  String get libraryDraftActionPost => 'ለጥፍ';

  @override
  String get libraryDraftActionEdit => 'አርትዕ';

  @override
  String get libraryDraftActionDuplicate => 'አባዛ';

  @override
  String get libraryDraftActionConvertToClip => 'ወደ ክሊፕ ቀይር';

  @override
  String get libraryDraftConvertingToClip => 'ወደ ክሊፕ በመቀየር ላይ...';

  @override
  String get libraryDraftConvertedToClipSnackbar => 'ረቂቅ ወደ ክሊፕ ተቀይሯል።';

  @override
  String get libraryDraftConvertToClipFailedSnackbar => 'ረቂቅን መቀየር አልተሳካም።';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'የዚህ ረቂቅ ጽሑፍና ተለጣፊዎች ሊዘጋጁ አልቻሉም። በአራሚው ውስጥ ይክፈቱት፣ ከዚያ እንደገና ይሞክሩ።';

  @override
  String get libraryDraftActionShare => 'ረቂቅ አጋራ';

  @override
  String libraryDraftShareConfirm(String name) {
    return 'ሊታረም የሚችል ረቂቅ ለ$name ይላክ?';
  }

  @override
  String get libraryDraftShareNotice =>
      'ዋናዎቹ ክሊፖችና የአርትዖት ታሪኩ ይላካሉ። ተቀባዩ የተቆረጡትን ክፍሎች ማየት፣ ቅጂውን ማርትዕ፣ መለጠፍ ወይም መልሶ መላክ ይችላል።';

  @override
  String get libraryDraftShareFailed => 'ረቂቁን መላክ አልተቻለም።';

  @override
  String get libraryDraftShareTooLarge => 'ረቂቁ ለመላክ በጣም ትልቅ ነው።';

  @override
  String get dmSharedDraft => 'የተጋራ ረቂቅ';

  @override
  String get dmOpenDraft => 'አስገባና አርም';

  @override
  String get dmDraftImportFailed => 'ረቂቁን ማስገባት አልተቻለም።';

  @override
  String get libraryDraftSent => 'ረቂቁ ተልኳል';

  @override
  String get libraryDraftActionDelete => 'ረቂቅ ሰርዝ';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title (ቅጂ $number)';
  }

  @override
  String get libraryDeleteDraftTitle => 'ረቂቅ ሰርዝ';

  @override
  String libraryDeleteDraftMessage(String title) {
    return 'እርግጠኛ ነህ \"$title\" መሰረዝ ትፈልጋለህ?';
  }

  @override
  String get libraryDeleteClipTitle => 'ክሊፕን ሰርዝ';

  @override
  String get libraryDeleteClipMessage => 'እርግጠኛ ነዎት ይህን ክሊፕ መሰረዝ ይፈልጋሉ?';

  @override
  String get libraryDeleteClipTrashNote =>
      'ክሊፑ መጀመሪያ ወደ ቆሻሻ መጣያው ይሄዳል፣ ስለዚህ አሁንም መመለስ ይችላሉ።';

  @override
  String libraryClipDuration(String seconds) {
    return '$seconds ሰከ';
  }

  @override
  String get libraryRecordVideo => 'ቪዲዮ ይቅረጹ';

  @override
  String videoClipSemanticLabel(String duration) {
    return 'የቪዲዮ ክሊፕ፣ $duration ሰከንድ';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'መዝገብ ውስጥ ተቀምጧል። $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'ገና በጋለሪዎ ውስጥ የለም። $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'ያለ የይዘት መታወቂያዎች በጋለሪዎ ውስጥ አለ። $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'የእንቅስቃሴ-አልባ ቅንጥብ፣ $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return 'ተመርጧል፣ ቁጥር $position';
  }

  @override
  String get videoClipSemanticValueNotSelected => 'አልተመረጠም';

  @override
  String get videoClipSemanticHintDisabled => 'ተሰናክሏል';

  @override
  String get videoClipSemanticHintSelect => 'ለመምረጥ ነካ ያድርጉ';

  @override
  String get videoClipSemanticHintDeselect => 'ለማቋረጥ ነካ ያድርጉ';

  @override
  String get videoClipSemanticHintPreview => 'ቅድሚያ ለማሳየት ነካ ያድርጉ';

  @override
  String get routerInvalidCreator => 'ልክ ያልሆነ ፈጣሪ';

  @override
  String get routerInvalidHashtagRoute => 'ልክ ያልሆነ የሃሽታግ መስመር';

  @override
  String get categoryGalleryCouldNotLoadVideos => 'ቪዲዮዎችን መጫን አልተቻለም';

  @override
  String get categoryGalleryNoVideosInCategory => 'በዚህ ምድብ ውስጥ ምንም ቪዲዮዎች የሉም';

  @override
  String get categoryGallerySortOptionsLabel => 'የምድብ መደርደሪያ አማራጮች';

  @override
  String get categoryGallerySortHot => 'ታዋቂ';

  @override
  String get categoryGallerySortNew => 'አዲስ';

  @override
  String get categoryGallerySortClassic => 'ክላሲክ';

  @override
  String get categoryGallerySortForYou => 'ለእርስዎ';

  @override
  String get categoriesCouldNotLoadCategories => 'ምድቦችን መጫን አልተቻለም';

  @override
  String get categoriesNoCategoriesAvailable => 'ምንም ምድቦች የሉም';

  @override
  String get notificationsEmptyTitle => 'እስካሁን እንቅስቃሴ የለም';

  @override
  String get notificationsEmptySubtitle => 'ሰዎች ከይዘትዎ ጋር ሲገናኙ እዚህ ያያሉ';

  @override
  String get appsPermissionsTitle => 'የተዋሃዱ መተግበሪያዎች ፈቃዶች';

  @override
  String get appsPermissionsRevoke => 'ሰርዝ';

  @override
  String get appsPermissionsEmptyTitle => 'ምንም የተቀመጡ የተዋሃዱ መተግበሪያ ፈቃዶች የሉም';

  @override
  String get appsPermissionsEmptySubtitle =>
      'አንድ የመዳረሻ ፈቃድ እንዲታወስ ከፈቀዱ በኋላ የተፈቀዱ መተግበሪያዎች እዚህ ይታያሉ።';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appName ፈቃድዎን ይፈልጋል';
  }

  @override
  String get nostrAppPermissionDescription =>
      'ይህ መተግበሪያ በDivine የተመረመረ sandbox በኩል መዳረሻ ይጠይቃል።';

  @override
  String get nostrAppPermissionOrigin => 'መነሻ';

  @override
  String get nostrAppPermissionMethod => 'ዘዴ';

  @override
  String get nostrAppPermissionCapability => 'ችሎታ';

  @override
  String get nostrAppPermissionEventKind => 'የክስተት አይነት';

  @override
  String get nostrAppPermissionAllow => 'ፍቀድ';

  @override
  String get appsDetailDefaultTitle => 'የተዋሃደ መተግበሪያ';

  @override
  String get appsDetailNotFoundTitle => 'ውህደት አልተገኘም';

  @override
  String get appsDetailNotFoundSubtitle =>
      'ይህ የጸደቀ ውህደት ከአሁን በኋላ በDivine ውስጥ አይገኝም።';

  @override
  String get appsDetailHowItWorksTitle => 'እንዴት እንደሚሰራ';

  @override
  String get appsDetailHowItWorksBody =>
      'ይህ በDivine ውስጥ የሚሰራ የጸደቀ የሶስተኛ ወገን መተግበሪያ ነው። Divine ለዚህ ውህደት የተገመገሙ አቅሞችን ብቻ ይሰጣል፣ እና ከጸደቁ ምንጮቹ ውጭ የሚደረግ አሰሳን ያግዳል።';

  @override
  String get appsDetailAboutTitle => 'ስለ';

  @override
  String get appsDetailPrimaryOriginTitle => 'ዋና ምንጭ';

  @override
  String get appsDetailApprovedOriginsTitle => 'የጸደቁ ምንጮች';

  @override
  String get appsDetailCapabilitiesTitle => 'የሚገኙ አቅሞች';

  @override
  String get appsDetailAskBeforeTitle => 'ከዚህ በፊት ጠይቅ';

  @override
  String get appsDetailOpenButton => 'ውህደት ክፈት';

  @override
  String get appsDetailNoneDeclared => 'እስካሁን ምንም አልተገለጸም';

  @override
  String get appsDirectoryTitle => 'የተዋሃዱ መተግበሪያዎች';

  @override
  String get appsDirectoryIntroTitle => 'የጸደቁ የሶስተኛ ወገን መተግበሪያዎች';

  @override
  String get appsDirectoryIntroBody =>
      'በDivine ውስጥ የሚሰሩ የጸደቁ የሶስተኛ ወገን መተግበሪያዎች';

  @override
  String get appsDirectoryErrorTitle => 'የተዋሃዱ መተግበሪያዎችን መጫን አልተቻለም';

  @override
  String get appsDirectoryErrorSubtitle => 'የጸደቁ ውህደቶችን እንደገና ለመሞከር ይጎትቱ።';

  @override
  String get appsDirectoryEmptyTitle => 'እስካሁን ምንም የጸደቁ ውህደቶች የሉም';

  @override
  String get appsDirectoryEmptySubtitle =>
      'Divine ሲጨምራቸው የጸደቁ የሶስተኛ ወገን መተግበሪያዎች እዚህ ይታያሉ።';

  @override
  String get appsDirectoryRefresh => 'አድስ';

  @override
  String get appsDirectoryUnsupportedTitle =>
      'የተዋሃዱ መተግበሪያዎች በDivine ሞባይል ውስጥ ይሰራሉ';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      'የጸደቁ ውህደቶች ለአሁን በሞባይል ላይ ብቻ ይገኛሉ።';

  @override
  String get appsSandboxUnavailableTitle => 'ውህደት አይገኝም';

  @override
  String get appsSandboxUnavailableBody =>
      'Divine ትክክለኛውን የመዳረሻ ፖሊሲ እንዲተገብር የጸደቁ ውህደቶችን ከተዋሃዱ መተግበሪያዎች ትር ይክፈቱ።';

  @override
  String get appsSandboxLoadingTitle => 'ውህደት በመጫን ላይ';

  @override
  String get appsSandboxLoadingSubtitle => 'ከመጀመሩ በፊት የጸደቀውን ውህደት በመፈተሽ ላይ።';

  @override
  String get appsSandboxBlockedTitle => 'ለደህንነት ታግዷል';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'ይህ ውህደት ከጸደቀው ምንጩ ለመውጣት ሞክሯል።\n\n$uri';
  }

  @override
  String get shareCopiedPostLink => 'የልጥፉ አገናኝ ወደ ቅንጥብ ሰሌዳ ተቀድቷል';

  @override
  String get shareCopiedEventJson => 'የNostr ክስተት JSON ወደ ቅንጥብ ሰሌዳ ተቀድቷል';

  @override
  String get shareCopiedEventId => 'የNostr ክስተት መለያ ወደ ቅንጥብ ሰሌዳ ተቀድቷል';

  @override
  String get authHeroTaglineAuthentic => 'እውነተኛ አፍታዎች።';

  @override
  String get authHeroTaglineHuman => 'የሰው ፈጠራ።';

  @override
  String get keyImportFailedToImport => 'ቁልፍ ማስመጣት ወይም ከቡንከር ጋር መገናኘት አልተሳካም';

  @override
  String get keyImportInvalidBunkerUrl => 'ልክ ያልሆነ የቡንከር URL';

  @override
  String get keyImportInvalidFormat =>
      'ልክ ያልሆነ ቅርጸት። nsec...፣ hex፣ ncryptsec1...፣ ወይም bunker://... ይጠቀሙ';

  @override
  String get keyImportInvalidNsecFormat =>
      'ልክ ያልሆነ የnsec ቅርጸት። 63 ቁምፊዎች መሆን አለበት';

  @override
  String get keyImportKeyFieldLabel => 'የግል ቁልፍ ወይም የቡንከር URL';

  @override
  String get keyImportKeyRequired => 'እባክዎ የግል ቁልፍዎን ወይም የቡንከር URL ያስገቡ';

  @override
  String get keyImportPasswordRequired => 'እባክዎ ለዚህ የተመሰጠረ ቁልፍ የይለፍ ቃል ያስገቡ';

  @override
  String get keyImportSecurityWarningBody =>
      'የግል ቁልፍዎን ከማንም ሰው ጋር በጭራሽ አያጋሩ። ይህ ቁልፍ ለNostr ማንነትዎ ሙሉ መዳረሻ ይሰጣል።';

  @override
  String get keyImportSecurityWarningTitle => 'የግል ቁልፍዎን ደህንነቱ የተጠበቀ ያድርጉ!';

  @override
  String get keyImportSubtitle =>
      'ነባሩን የNostr ማንነትዎን የግል ቁልፍዎን ወይም የቡንከር URL በመጠቀም ያስመጡ።';

  @override
  String get keyImportTitle => 'የNostr ማንነትዎን\nያስመጡ';

  @override
  String get commentAuthorYouIndicator => 'እርስዎ';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return 'የ$nameን መገለጫ ይመልከቱ';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'አስተያየት ሰርዝ';

  @override
  String get commentOptionsEditSemanticLabel => 'አስተያየት አርትዕ';

  @override
  String get commentOptionsFlagContentLabel => 'ይዘት ምልክት አድርግ';

  @override
  String get commentOptionsFlagContentSemanticLabel => 'ይህን ይዘት ምልክት አድርግ';

  @override
  String get commentOptionsTitle => 'አማራጮች';

  @override
  String get commentsEmptyClassicVineMessage =>
      'አሮጌ አስተያየቶችን ከማህደሩ ማስመጣት ላይ አሁንም እየሰራን ነው። እስካሁን ዝግጁ አይደሉም።';

  @override
  String get commentsEmptyClassicVineTitle => 'ክላሲክ Vine';

  @override
  String get commentsInputEditingLabel => 'በማረም ላይ';

  @override
  String get commentsInputSemanticHint => 'አስተያየት አክል';

  @override
  String get commentsInputSemanticHintEdit => 'አስተያየት አርትዕ';

  @override
  String get commentsInputSemanticHintReply => 'ምላሽ አክል';

  @override
  String get commentsInputSemanticLabel => 'የአስተያየት ግቤት';

  @override
  String get commentsInputSemanticLabelEdit => 'የአርትዖት ግቤት';

  @override
  String get commentsInputSemanticLabelReply => 'የምላሽ ግቤት';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return 'የ$displayNameን መገለጫ ይመልከቱ';
  }

  @override
  String get classicsEmptyDescription => 'የክላሲኮች ማህደር በመጫን ላይ ነው';

  @override
  String get classicsEmptyTitle => 'ምንም ክላሲኮች አልተገኙም';

  @override
  String get classicsErrorTitle => 'ክላሲኮችን መጫን አልተሳካም';

  @override
  String get classicsUnavailableDescription =>
      'ክላሲኮች ከFunnelcake ማስተላለፊያዎች ጋር ሲገናኙ ብቻ ይገኛሉ።';

  @override
  String get classicsUnavailableSettingsHint =>
      'የክላሲኮች ማህደርን ለመድረስ በቅንብሮች ውስጥ ወደ Funnelcake-የነቃ ማስተላለፊያ ይቀይሩ።';

  @override
  String get classicsUnavailableTitle => 'ክላሲኮች አይገኙም';

  @override
  String get hashtagFeedEmptySubtitle => 'ይህን ሃሽታግ ያለው ቪዲዮ የመለጠፍ የመጀመሪያው ይሁኑ!';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return 'ለ#$hashtag ምንም ቪዲዮ አልተገኘም';
  }

  @override
  String get hashtagFeedLoadingSubtitle => 'ይህ ጥቂት ጊዜ ሊወስድ ይችላል';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return 'ስለ #$hashtag ቪዲዮዎችን በመጫን ላይ...';
  }

  @override
  String get hashtagInputHint => 'ሃሽታጎችን አክል... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle => 'አዲስ ይዘት ለማየት በኋላ ተመልሰው ይመልከቱ';

  @override
  String get newDivinersTabEmptyTitle => 'በአዲስ Diviners ውስጥ ምንም ቪዲዮ የለም';

  @override
  String get latestVideosTabEmptyTitle => 'በየቅርብ ጊዜ ውስጥ ምንም ቪዲዮ የለም';

  @override
  String get popularVideosContextTitle => 'ታዋቂ ቪዲዮዎች';

  @override
  String get popularVideosEmptySubtitle => 'አዲስ ይዘት ለማየት በኋላ ተመልሰው ይመልከቱ';

  @override
  String get popularVideosEmptyTitle => 'በታዋቂ ቪዲዮዎች ውስጥ ምንም ቪዲዮ የለም';

  @override
  String get popularVideosErrorTitle => 'በመታየት ላይ ያሉ ቪዲዮዎችን መጫን አልተሳካም';

  @override
  String get popularVideosFeedSourceLabel => 'የታዋቂ ምግብ ምንጭ';

  @override
  String get trendingHashtagsLoading => 'ሃሽታጎችን በመጫን ላይ...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return '$hashtag የተሰየሙ ቪዲዮዎችን ይመልከቱ';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return 'የቪዲዮ ደራሲ፡ $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return 'የቪዲዮ መግለጫ፡ $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'የDivine ራዕይ እውነተኛ የአልጎሪዝም ምርጫ እንዲኖርዎት ማድረግ ነው። በአንድ ጥቁር-ሳጥን አልጎሪዝም ውስጥ ከመታሰር ይልቅ፣ ከበርካታ የምክረ-ሃሳብ አቀራረቦች መምረጥ ትችላለህ፦';

  @override
  String get forYouAlgorithmChoiceChronological =>
      'ከምትከተላቸው ፈጣሪዎች በጊዜ ቅደም ተከተል የተደረደረ የጊዜ መስመር';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'ይህ ለመድረኩ ከመተው ይልቅ ትኩረትህን በእጅህ ያደርገዋል። ምግብህ እንዴት እንደሚዘጋጅ ማወቅ አለብህ እና በፈለግከው ጊዜ የመቀየር ኃይል ሊኖርህ ይገባል።';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      'እንደ ሙዚቃ፣ ኮሜዲ ወይም ስነ-ጥበብ ላሉ ርዕሶች በማህበረሰብ የተፈጠሩ ብጁ ምግቦች';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed => 'ግላዊ የተደረገ \"ላንተ\" ምግብ';

  @override
  String get forYouAlgorithmChoiceTitle => 'የአንተ አልጎሪዝም፣ የአንተ ምርጫ';

  @override
  String get forYouAlgorithmChoiceTrending => 'በመታየት ላይ ያለ እና ታዋቂ ይዘት';

  @override
  String get forYouAlgorithmCommentsDescription =>
      'ጠንካራ ምልክት — ምላሽ ለመስጠት በበቂ ሁኔታ ተሳትፈሃል';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Divine የምትደሰትበትን ለመረዳት ከይዘት ጋር እንዴት እንደምትገናኝ ትኩረት ይሰጣል። ቪዲዮ በተመለከትክ፣ ምላሽ በሰጠህ፣ አስተያየት በተውክ ወይም እንደገና በለጠፍክ ቁጥር ስርዓቱ ማስታወሻ ይይዛል።';

  @override
  String get forYouAlgorithmHowItWorksTitle => 'እንዴት እንደሚሰራ';

  @override
  String get forYouAlgorithmInteractionsIntro =>
      'የተለያዩ እርምጃዎች የተለያዩ የፍላጎት ደረጃዎችን ያመለክታሉ፦';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'እስካሁን የመመልከቻ ታሪክ ካልገነባህ፣ በአሁኑ ጊዜ ታዋቂ እና በመታየት ላይ ያለውን ከቅርብ ጊዜ ልጥፎች ጋር ቀላቅለን እናሳያለን። ይህ ለማሰስ ጥሩ መነሻ ይሰጥሃል።';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      'በምትመለከትበት፣ በምትወድበት እና ከይዘት ጋር በምትገናኝበት ጊዜ፣ ምክረ-ሃሳቦች ቀስ በቀስ ይበልጥ ግላዊ ይሆናሉ። ከጊዜ በኋላ የላንተ ምግብ በራስህ ልታገኛቸው የማትችላቸውን ፈጣሪዎች ቪዲዮዎች ያመጣል።';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'Divine አዲስ ነው?';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      'ገንቢዎች የራሳቸውን አልጎሪዝም መተግበር የሚችሉበት ክፍት ስርዓት እየገነባን ነው፣ እና የትኞቹን እንደምትጠቀም መምረጥ — ወይም ሙሉ በሙሉ ማቆም — ትችላለህ።';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'ክፍት ምንጭ እና ግልጽ';

  @override
  String get forYouAlgorithmReactionsDescription =>
      'መካከለኛ ምልክት — አድናቆትን ለማሳየት ፈጣን መንገድ';

  @override
  String get forYouAlgorithmReactionsTitle => 'ምላሾች';

  @override
  String get forYouAlgorithmRepostsDescription =>
      'በጣም ጠንካራ ምልክት — ከተከታዮችህ ጋር ማጋራት ኃይለኛ ማጽደቅ ነው';

  @override
  String get forYouAlgorithmSubtitle => 'በGorse የተጎላበተ፣ ክፍት-ምንጭ የምክረ-ሃሳብ ሞተር';

  @override
  String get forYouAlgorithmTitle => 'የDivine አልጎሪዝም';

  @override
  String get forYouAlgorithmViewsDescription => 'ቀላል ምልክት — መሰረታዊ ፍላጎትን ያመለክታል';

  @override
  String get forYouEmptyDescription =>
      'ግላዊ ምክረ-ሃሳቦችን ለማግኘት አንዳንድ ቪዲዮዎችን ይመልከቱ እና ይውደዱ።';

  @override
  String get forYouEmptyTitle => 'እስካሁን ምንም ምክረ-ሃሳብ የለም';

  @override
  String get forYouErrorTitle => 'ምክረ-ሃሳቦችን መጫን አልተሳካም';

  @override
  String get forYouUnavailableDescription =>
      'ግላዊ ምክረ-ሃሳቦች ከFunnelcake ጋር ግንኙነት ይፈልጋሉ።';

  @override
  String get forYouUnavailableTitle => 'ላንተ አይገኝም';

  @override
  String get inboxConversationOptionsLabel => 'አማራጮች';

  @override
  String get inboxConversationViewProfileButton => 'መገለጫ ይመልከቱ';

  @override
  String get inboxMessageRequestsEmpty => 'ምንም የመልእክት ጥያቄዎች የሉም';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'የመልእክት ጥያቄዎች፣ $count ያልተነበቡ',
      one: 'የመልእክት ጥያቄዎች፣ $count ያልተነበበ',
      zero: 'የመልእክት ጥያቄዎች',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'የመልእክት ጥያቄዎች';

  @override
  String get inboxMessagesTab => 'መልእክቶች';

  @override
  String inboxRequestTileLabel(String displayName) {
    return 'የ$displayName የመልእክት ጥያቄ';
  }

  @override
  String get inboxRequestTileSubtitle => 'የመልእክት ጥያቄ ልኳል';

  @override
  String get inboxRequestsMarkAllRead => 'ሁሉንም ጥያቄዎች እንደተነበቡ ምልክት አድርግ';

  @override
  String get inboxRequestsRemoveAll => 'ሁሉንም ጥያቄዎች አስወግድ';

  @override
  String get messageRequestDeclineAndRemoveButton => 'አትቀበል እና አስወግድ';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return 'የ$displayName ጥያቄ ውድቅ ተደርጓል';
  }

  @override
  String get messageRequestLoadFailed => 'ይህን ጥያቄ መጫን አልተቻለም።';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    return '$count ተከታዮች';
  }

  @override
  String messageRequestVideosCount(int countValue, String count) {
    return '$count ቪዲዮዎች';
  }

  @override
  String messageRequestMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count መልእክቶች',
      one: '$count መልእክት',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'መልእክቶችን ይመልከቱ';

  @override
  String get messageRequestViewProfileButton => 'መገለጫ ይመልከቱ';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayName ሊልክልህ ይፈልጋል፣ $messageText ልከዋል።';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'ይህ ቡድን ሊልክልህ ይፈልጋል፣ $messageText ልከዋል።';
  }

  @override
  String get messageRequestGroupMembersHeading => 'በዚህ ቡድን ውስጥ';

  @override
  String get deleteAccountAccountChanged =>
      'መለያዎችን ቀይረዋል፣ ስለዚህ ምንም አልተሰረዘም። ለማስወገድ ለሚፈልጉት መለያ ስረዛን እንደገና ይክፈቱ።';

  @override
  String get deleteAccountConfirmDeletePrompt => 'ለማረጋገጥ፣ ይተይቡ፦';

  @override
  String get deleteAccountConfirmUsernamePrompt => 'ለማረጋገጥ፣ የተጠቃሚ ስምዎን ይተይቡ፦';

  @override
  String get deleteAccountConfirmationHint => 'DELETE ብለው ይተይቡ';

  @override
  String get deleteAccountConfirmationHintUsername => 'የተጠቃሚ ስምዎን ይተይቡ';

  @override
  String get deleteAccountDeleteAllContentButton => 'ሁሉንም ይዘት ሰርዝ';

  @override
  String get accountDeletionRecoveryTitle => 'መለያዎ በመሰረዝ ላይ';

  @override
  String get accountDeletionRecoveryBody =>
      'መለያዎን መሰረዝ ማጠናቀቅ አልቻልንም። የተጠቃሚ ስምዎ ለእርስዎ ተይዞልዎታል፣ አሁንም መመለስ ይቻላል።';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername => 'የተጠቃሚ ስሜን ይመልሱ';

  @override
  String get accountDeletionProcessingBody =>
      'መለያዎን መሰረዝ እስከ አንድ ቀን ሊወስድ ይችላል። እስክናጠናቅቅ ድረስ መተግበሪያውን መዝጋት ወይም ሌላ መለያ መጠቀም ይችላሉ።';

  @override
  String get accountDeletionOverdueBody =>
      'መለያዎን መሰረዝ ከሚገባው በላይ እየዘገየ ነው። ድጋፍን ያግኙ፣ እኛም እናጠናቅቀዋለን።';

  @override
  String get accountDeletionOtherAccountPending =>
      'በዚህ መሣሪያ ላይ የሌላ መለያ ስረዛ አሁንም በሂደት ላይ ነው። ይህን መለያ ከመሰረዝዎ በፊት እስኪጠናቀቅ ይጠብቁ።';

  @override
  String get accountDeletionCancellingBody =>
      'የመሰረዝ ጥያቄዎን እየሰረዝን ነው። ይህን ማያ ገጽ ከመልቀቅዎ በፊት እንደገና ያረጋግጡ።';

  @override
  String get accountDeletionRecoveryFailed =>
      'የተጠቃሚ ስምዎን ገና መመለስ አልቻልንም። ግንኙነትዎን ያረጋግጡና እንደገና ይሞክሩ።';

  @override
  String get accountDeletionUsernameRestored =>
      'የተጠቃሚ ስምዎ ተመልሷል። መለያዎ አልተሰረዘም።';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      'የመሰረዙን ሁኔታ ማረጋገጥ አልቻልንም። ግንኙነትዎን ያረጋግጡና እንደገና ይሞክሩ።';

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
      'የመለያ ስረዛ አሁን አይገኝም። ምንም አልተሰረዘም።';

  @override
  String get deleteAccountDeletionIncomplete =>
      'መለያዎን መሰረዝ ማጠናቀቅ አልቻልንም። እንደገና ይሞክሩ።';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ የመጨረሻ ማረጋገጫ';

  @override
  String get deleteAccountKeyDeletionWarning =>
      'የመሰረዝ ጥያቄዎች ተልከዋል፣ ግን ቁልፎችዎ ከዚህ መሣሪያ ሙሉ በሙሉ ላይወገዱ ይችላሉ። እንደገና ለመሞከር ወደ ቅንብሮች → Nostr ቁልፎች → ቁልፎችን አስወግድ ይሂዱ።';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      'የመሰረዝ ጥያቄዎች ተልከዋል እና ወጥተዋል፣ ግን አንዳንድ የአካባቢ ውሂብ ከዚህ መሣሪያ ማስወገድ አልተቻለም።';

  @override
  String get deleteAccountPreparingDeletion => 'ስረዛን በማዘጋጀት ላይ...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total ክስተቶች';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'ይህ የዚህን መለያ የአካባቢ መግቢያ ከዚህ መሣሪያ ያስወግዳል። የDivine መለያዎን ወይም የNostr ማንነትዎን አይሰርዝም።\n\nየዚህ መለያ ረቂቆችዎ እና ክሊፖችዎ በዚህ መሣሪያ ላይ ተቀምጠው ይቆያሉ። ይህ የመጨረሻው የአካባቢ መለያዎ ከሆነ፣ ወደ መግቢያ ማያ ገጹ ይመለሳሉ።';

  @override
  String get deleteAccountRemoveKeysConfirm => 'ከመሣሪያ አስወግድ';

  @override
  String get deleteAccountRemoveKeysTitle => 'ይህን መለያ ከዚህ መሣሪያ ማስወገድ?';

  @override
  String get deleteAccountReauthRequired =>
      'መለያዎን ለመሰረዝ እንደገና ይግቡ። እስካሁን ምንም አልተሰረዘም።';

  @override
  String get deleteAccountServerDeletionFailed =>
      'የልጥፎችዎ የመሰረዝ ጥያቄዎች ተልከዋል፣ ነገር ግን መለያዎን መሰረዝ ማጠናቀቅ አልቻልንም። ትንሽ ቆይተው እንደገና ይሞክሩ።';

  @override
  String get deleteAccountSuccess =>
      'የDivine መለያዎ ተሰርዟል። ለNostr ልጥፎችዎ የስረዛ ጥያቄዎች ተልከዋል፣ ነገር ግን አንዳንድ ሪሌዎች፣ ደንበኞች ወይም መሸጎጫዎች ቅጂዎችን ሊያቆዩ ይችላሉ።';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'የመለያ ስረዛ ተጠይቋል። የአንዳንድ ነባር ልጥፎች ስረዛ በተናጠል ማረጋገጥ አልተቻለም።';

  @override
  String get deleteAccountWarningBody =>
      'ይህ ለመለያዎ እና ለይዘትዎ የመሰረዝ ጥያቄዎችን ይልካል፣ የሚቻል ከሆነ የDivine መለያዎን ይሰርዛል እና ከዚህ መሣሪያ ያስወጣዎታል። አንዳንድ ቅብብሎሾች፣ ደንበኞች እና የፍለጋ ማውጫዎች ቅጂዎችን ሊይዙ ይችላሉ። ሌሎች የገቡ መሣሪያዎች እዚያ ቁልፎችን እስኪያስወግዱ ድረስ ንቁ ሆነው ይቆያሉ። በዚህ መሣሪያ ላይ የተቀመጡ የዚህ መለያ ረቂቆች እና ክሊፖች ይሰረዛሉ።';

  @override
  String get findPeopleNoContacts =>
      'ምንም እውቂያዎች አልተገኙም።\nእዚህ ለማየት ሰዎችን መከተል ይጀምሩ።';

  @override
  String get geoBlockedCityLabel => 'ከተማ';

  @override
  String get geoBlockedCountryLabel => 'ሀገር';

  @override
  String get geoBlockedDefaultReason =>
      'ይህ አገልግሎት በአካባቢ ደንቦች ምክንያት በክልልዎ ውስጥ አይገኝም።';

  @override
  String get geoBlockedLegalNotice =>
      'የአካባቢ ህጎችዎን እና ደንቦችዎን እናከብራለን። ይህ ገደብ በIP አድራሻዎ አካባቢ ላይ የተመሰረተ ነው።';

  @override
  String get geoBlockedRegionLabel => 'ክልል';

  @override
  String get geoBlockedTitle => 'አገልግሎት አይገኝም';

  @override
  String get uploadFailureSheetRetryingSnackbar => 'ስቀላን እንደገና በመሞከር ላይ…';

  @override
  String get uploadFailureSheetSaveToDraftsButton => 'ወደ ረቂቆች አስቀምጥ';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar => 'ወደ ረቂቆች ተቀምጧል';

  @override
  String get uploadFailureSheetTitle => 'ስቀላ አልተሳካም';

  @override
  String get uploadFailureSheetTryAgainButton => 'እንደገና ይሞክሩ';

  @override
  String get videoEditorAudioImportAudio => 'ኦዲዮ አስመጣ';

  @override
  String get videoEditorAudioImportFailed => 'ኦዲዮ ማስመጣት አልተሳካም።';

  @override
  String get publishErrorNotSignedIn => 'ቪዲዮዎችን ለማተም እባክዎ ይግቡ።';

  @override
  String get publishErrorNoRetry => 'እንደገና የሚሞከር ስቀላ የለም።';

  @override
  String get publishErrorNoInternet =>
      'የበይነመረብ ግንኙነት የለም። ዋይ ፋይዎን ወይም የሞባይል ዳታዎን ይፈትሹ እና እንደገና ይሞክሩ።';

  @override
  String get publishErrorServerUnreachable =>
      'አገልጋዩ ላይ መድረስ አልተቻለም። እባክዎ ከአፍታ በኋላ እንደገና ይሞክሩ።';

  @override
  String get publishErrorTimeout =>
      'ስቀላው ጊዜው አልፎበታል። ጠንካራ ግንኙነት ወይም አነስ ያለ ቪዲዮ ይሞክሩ።';

  @override
  String get publishErrorTls =>
      'ደህንነቱ የተጠበቀ ግንኙነት አልተሳካም። አውታረ መረብዎን ይፈትሹ — የሕዝብ ዋይ ፋይ ስቀላዎችን ሊያግድ ይችላል።';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'የሚዲያ አገልጋዩ ($serverName) አይገኝም። በቅንብሮችዎ ውስጥ ሌላ መምረጥ ይችላሉ።';
  }

  @override
  String get publishErrorFileTooLarge =>
      'የቪዲዮ ፋይሉ ለአገልጋዩ በጣም ትልቅ ነው። ቆርጠው ለማሳጠር ወይም ጥራቱን ለመቀነስ ይሞክሩ።';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'የሚዲያ አገልጋዩ ($serverName) የውስጥ ስህተት አጋጥሞታል። በቅንብሮችዎ ውስጥ ሌላ መምረጥ ይችላሉ።';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'የሚዲያ አገልጋዩ ($serverName) ለጊዜው ተቋርጧል። ከጥቂት ጊዜ በኋላ እንደገና ይሞክሩ ወይም በቅንብሮችዎ ውስጥ ሌላ ይምረጡ።';
  }

  @override
  String get publishErrorForbidden => 'ወደዚህ አገልጋይ ለመስቀል ፈቃድ የለዎትም።';

  @override
  String get publishErrorFileNotFound =>
      'የቪዲዮ ፋይሉ ሊገኝ አልቻለም። ምናልባት ተሰርዞ ሊሆን ይችላል። እንደገና ይቅረጹ እና ይሞክሩ።';

  @override
  String get publishErrorLowStorage =>
      'በመሣሪያዎ ላይ በቂ ማከማቻ የለም። ትንሽ ቦታ ነፃ ያድርጉ እና እንደገና ይሞክሩ።';

  @override
  String get publishErrorThumbnailFailed =>
      'ቪዲዮው ተሰቅሏል፣ ነገር ግን ድንክዬው ሊዘጋጅ አልቻለም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get publishErrorNostrPublishFailed =>
      'ቪዲዮው ተሰቅሏል ነገር ግን ልጥፉ ሊታተም አልቻለም። የቅብብሎሽ ቅንብሮችዎን ይፈትሹ እና እንደገና ይሞክሩ።';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      'ቪዲዮው ተሰቅሏል፣ ነገር ግን ድምፁ ለዳግም ጥቅም አልተፈቀደም። ለመለጠፍ ሌላ ድምፅ ይምረጡ።';

  @override
  String get publishErrorInterrupted => 'ይህ ስቀላ ተቋርጧል። እንደገና መሞከር ይፈልጋሉ?';

  @override
  String get publishErrorAccountChanged =>
      'ይህ ቪዲዮ የሌላ መለያ ነው። ለመለጠፍ ወደዚያ መለያ ተመለስ።';

  @override
  String get publishErrorScheduleRejected =>
      'ቅብብሎሹ ይህን ልጥፍ ለቆይታ ማቆየት አልቻለም። ሌላ ሰዓት ይምረጡ ወይም አሁን ይለጥፉት።';

  @override
  String get publishErrorGeneric => 'የሆነ ችግር ተፈጥሯል። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'ይህ ክፍል ተለጥፏል፣ ነገር ግን ገና በተከታታዩ ውስጥ የለም። ለማከል እንደገና ይሞክሩ።';

  @override
  String get publishErrorRateLimited =>
      'አሁን በጣም ብዙ ስቀላዎች አሉ። ከአፍታ በኋላ እንደገና ይሞክሩ።';

  @override
  String get publishErrorUploadSessionExpired =>
      'የስቀላ ክፍለ ጊዜዎ አብቅቷል። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get publishErrorPermissionDenied =>
      'Divine ለመስቀል ፈቃድ የለውም። በቅንብሮችዎ ውስጥ የመተግበሪያ ፈቃዶችን ይፈትሹ እና እንደገና ይሞክሩ።';

  @override
  String get publishErrorOutOfMemory =>
      'የመሣሪያዎ ማህደረ ትውስታ እያለቀ ነው። አንዳንድ መተግበሪያዎችን ይዝጉ እና እንደገና ይሞክሩ።';

  @override
  String get publishErrorOverlaysUnavailable =>
      'የዚህ ረቂቅ ጽሑፍና ተለጣፊዎች ሊዘጋጁ አልቻሉም። በአራሚው ውስጥ ይክፈቱት፣ ከዚያ እንደገና ይለጥፉ።';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'መለያዎ የጥያቄ ተለጣፊ መለጠፍ አይችልም፣ ምክንያቱም መልሶቹ እንደ የግል መልዕክቶች ይመጣሉ። ያስወግዱት፣ ከዚያ እንደገና ይለጥፉ።';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'መለያዎ የዝግጅት ተለጣፊ መለጠፍ አይችልም። ያስወግዱት፣ ከዚያ እንደገና ይለጥፉ።';

  @override
  String get publishErrorTooManyDetachedClips =>
      'መሣሪያዎ ይህን ያህል የተነጠሉ ቅንጥቦችን በአንድ ጊዜ ወደ ውጭ መላክ አይችልም። ጥቂቶቹን ወደ ጊዜ መስመሩ ይመልሱ እና እንደገና ይሞክሩ።';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'መሣሪያዎ ይህን ያህል የተነጠሉ ቅንጥቦችን በአንድ ጊዜ ወደ ውጭ መላክ አይችልም። ረቂቁን በአራሚው ውስጥ ይክፈቱት፣ ጥቂቶቹን ወደ ጊዜ መስመሩ ይመልሱ፣ ከዚያ እንደገና ይለጥፉ።';

  @override
  String get publishErrorUnknownServer => 'ያልታወቀ አገልጋይ';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'ማጣሪያ፡ $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return 'ለ\"$query\" ምንም ውጤት አልተገኘም';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return '$tag የተሰየሙ ቪዲዮዎችን ይመልከቱ';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'ድምጽ፡ $soundName በ$creatorName። የድምጽ ዝርዝሮችን ለማየት መታ ያድርጉ።';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return 'በ$creatorName ኦሪጅናል ድምጽ። ይህን ድምጽ ለመጠቀም መታ ያድርጉ።';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'ድምጽ፡ $soundName በ$creatorName። ዝርዝሮችን ለማየት መታ ያድርጉ።';
  }

  @override
  String get soundDetailLoadError => 'ድምጽ መጫን አልተሳካም። እባክህ እንደገና ሞክር።';

  @override
  String get soundDetailNotFoundMessage => 'ይህ ድምጽ ሊገኝ አልቻለም';

  @override
  String get soundDetailNotFoundTitle => 'ድምጽ አልተገኘም';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 $count ሉፖች';
  }

  @override
  String get originalSoundUnavailableBody => 'ከዚህ ቪዲዮ የሚገኘው ኦዲዮ ለብቻው አይገኝም።';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'ኦሪጅናል ድምጽ - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      'ይህ ሰው Divine በማህደር ውስጥ ያገኘውን ዋና Vine ለጥፏል። ይህ የመለያ ማረጋገጫ ባጅ አይደለም።';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => 'የመገለጫ ምልክት';

  @override
  String get profileBadgeCheckmarkBody =>
      'Divine ይህን ምልክት ለቡድን መለያዎች ይሰጣል። ከNIP-05፣ ከተረጋገጡ የመለያ አገናኞች እና ከOG Viner ሁኔታ የተለየ ነው።';

  @override
  String get unfollowConfirmButton => 'አትከተል';

  @override
  String get videoClipSaveFailed => 'ክሊፕ ማስቀመጥ አልተሳካም';

  @override
  String videoClipSaveTo(String destination) {
    return 'ወደ $destination አስቀምጥ';
  }

  @override
  String get videoClipDelete => 'ክሊፕ ሰርዝ';

  @override
  String get bugReportSendReport => 'ሪፖርት ላክ';

  @override
  String get supportSubjectRequiredLabel => 'ርዕስ *';

  @override
  String get supportPublicSubmissionTitle => 'ይፋዊ የGitHub ልጥፍ';

  @override
  String get supportPublicSubmissionMessage =>
      'እዚህ የሚጽፉት፣ እንደ የስልክዎ ሞዴልና የመተግበሪያው ስሪት ካሉ መሠረታዊ የመሣሪያ መረጃዎች ጋር፣ ቡድኑ በይፋዊ ማከማቻዎቻችን ውስጥ ባሉ ችግሮች ላይ እንዲሰራ በGitHub ላይ ይለጠፋል። መለያዎና የመተግበሪያው የምርመራ መዝገቦች በድጋፍ ቡድናችን ዘንድ በግል ይቆያሉ። በይፋ እንዲታይ የማይፈልጉትን ምንም ነገር አያካትቱ።';

  @override
  String get supportRequiredHelper => 'ያስፈልጋል';

  @override
  String get supportFieldLimitReached =>
      'ይህ ከፍተኛው ርዝመት ነው። ከዚህ በኋላ ያለው አልተጨመረም።';

  @override
  String get bugReportSubjectHint => 'የችግሩ አጭር ማጠቃለያ';

  @override
  String get bugReportDescriptionRequiredLabel => 'ምን ተከሰተ? *';

  @override
  String get bugReportDescriptionHint => 'ያጋጠመዎትን ችግር ይግለጹ';

  @override
  String get bugReportStepsLabel => 'ለመድገም የሚወሰዱ እርምጃዎች';

  @override
  String get bugReportStepsHint =>
      '1. ወደ... ይሂዱ\n2. ... ላይ መታ ያድርጉ\n3. ስህተቱን ይመልከቱ';

  @override
  String get bugReportExpectedBehaviorLabel => 'የሚጠበቀው ባህሪ';

  @override
  String get bugReportExpectedBehaviorHint => 'በምትኩ ምን መሆን ነበረበት?';

  @override
  String get bugReportDiagnosticsNotice => 'የመሳሪያ መረጃ እና ሎጎች በራስ-ሰር ይካተታሉ።';

  @override
  String get bugReportProfileHoldTip =>
      'አቋራጭ: የታችኛው አሞሌ በሚታይበት ጊዜ፣ ከማንኛውም ስክሪን ሳንካ ሪፖርት ለማድረግ የመገለጫ ፎቶዎን በረጅሙ ይጫኑ።';

  @override
  String get bugReportSuccessMessage =>
      'እናመሰግናለን! ሪፖርትዎን ተቀብለናል፣ Divineን ለማሻሻል እንጠቀምበታለን።';

  @override
  String get bugReportAttachImages => 'ምስሎችን አያይዝ';

  @override
  String bugReportImagesCount(int count, int max) {
    return 'ከ$max ምስሎች $count ተመርጠዋል';
  }

  @override
  String get bugReportRemoveImage => 'ምስሉን አስወግድ';

  @override
  String get bugReportUploadFailed =>
      'የተመረጠውን ምስል መስቀል አልቻልንም። እንደገና ሞክር ወይም ሪፖርቱን ያለ እሱ ላክ።';

  @override
  String get bugReportSendFailed => 'የሳንካ ሪፖርት መላክ አልተሳካም። እባክዎ ቆይተው ይሞክሩ።';

  @override
  String get featureRequestSendRequest => 'ጥያቄ ላክ';

  @override
  String get featureRequestSubjectHint => 'የሀሳብዎ አጭር ማጠቃለያ';

  @override
  String get featureRequestDescriptionRequiredLabel => 'ምን ይፈልጋሉ? *';

  @override
  String get featureRequestDescriptionHint => 'የሚፈልጉትን ባህሪ ይግለጹ';

  @override
  String get featureRequestUsefulnessLabel => 'ይህ እንዴት ይጠቅማል?';

  @override
  String get featureRequestUsefulnessHint => 'ይህ ባህሪ የሚሰጠውን ጥቅም ያብራሩ';

  @override
  String get featureRequestWhenLabel => 'ይህን መቼ ይጠቀማሉ?';

  @override
  String get featureRequestWhenHint => 'ይህ የሚረዳባቸውን ሁኔታዎች ይግለጹ';

  @override
  String get featureRequestSuccessMessage =>
      'እናመሰግናለን! የባህሪ ጥያቄዎን ተቀብለናል፣ እንመለከተዋለን።';

  @override
  String get featureRequestSendFailed => 'የባህሪ ጥያቄ መላክ አልተሳካም። እባክዎ ቆይተው ይሞክሩ።';

  @override
  String get notificationFollowBack => 'ተመለስ ተከታተል።';

  @override
  String get followingTitle => 'የሚከተሉት';

  @override
  String followingTitleForName(String displayName) {
    return '$displayName የሚከተላቸው';
  }

  @override
  String get followingFailedToLoadList => 'የሚከተለውን ዝርዝር መጫን አልተሳካም።';

  @override
  String get followingEmptyTitle => 'እስካሁን ማንንም አይከተሉም';

  @override
  String get followersTitle => 'ተከታዮች';

  @override
  String followersTitleForName(String displayName) {
    return 'የ$displayName ተከታዮች';
  }

  @override
  String get followersFailedToLoadList => 'የተከታዮች ዝርዝርን መጫን አልተሳካም።';

  @override
  String get followersEmptyTitle => 'እስካሁን ምንም ተከታዮች የሉም';

  @override
  String get followersUpdateFollowFailed =>
      'የመከተል ሁኔታን ማዘመን አልተሳካም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get followersSortSemanticLabel => 'ተከታዮችን ደርድር';

  @override
  String get followingSortSemanticLabel => 'የሚከተሉትን ደርድር';

  @override
  String get followSortTitle => 'ደርድር በ';

  @override
  String get followSortSmart => 'ብልህ';

  @override
  String get followSortNewest => 'አዲሶቹ መጀመሪያ';

  @override
  String get followSortOldest => 'አሮጌዎቹ መጀመሪያ';

  @override
  String get newMessageTitle => 'አዲስ መልዕክት';

  @override
  String get newMessageFindPeople => 'ሰዎችን ይፈልጉ';

  @override
  String get newMessageNoContacts =>
      'ምንም እውቂያዎች አልተገኙም።\nሰዎችን ይከተሉ እና እዚህ ያያሉ።';

  @override
  String get newMessageNoUsersFound => 'ምንም ተጠቃሚዎች አልተገኙም';

  @override
  String get newMessageNewGroup => 'አዲስ ቡድን';

  @override
  String get newMessageStartChat => 'ውይይት ይጀምሩ';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ከፍተኛው ይህ ነው፦ እርስዎን ጨምሮ $count ሰዎች።',
      one: 'ከፍተኛው ይህ ነው፦ እርስዎን ጨምሮ $count ሰው።',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'መለያው አይገኝም';

  @override
  String get userNotAvailableBody => 'ይህ መለያ አሁን አይገኝም።';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings =>
      'ቅንብሮችን ማስቀመጥ አልተሳካም። እባክህ እንደገና ሞክር።';

  @override
  String get blossomValidServerUrl =>
      'እባክዎ ትክክለኛ የአገልጋይ URL ያስገቡ (ለምሳሌ፦ https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'የBlossom ቅንብሮች ተቀምጠዋል';

  @override
  String get blossomSaveTooltip => 'አስቀምጥ';

  @override
  String get blossomAboutTitle => 'ስለ Blossom';

  @override
  String get blossomAboutDescription =>
      'Blossom ቪዲዮዎችን ወደ ማንኛውም ተኳሃኝ አገልጋይ ለመስቀል የሚያስችል ያልተማከለ የሚዲያ ማከማቻ ፕሮቶኮል ነው። በነባሪነት ቪዲዮዎች ወደ Divine የBlossom አገልጋይ ይሰቀላሉ። በምትኩ ብጁ አገልጋይ ለመጠቀም ከታች ያለውን አማራጭ ያንቁ።';

  @override
  String get blossomUseCustomServer => 'ብጁ Blossom አገልጋይ ተጠቀም';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      'ቪዲዮዎች ወደ ብጁ Blossom አገልጋይዎ ይሰቀላሉ';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      'ቪዲዮዎችዎ አሁን ወደ Divine የBlossom አገልጋይ እየተሰቀሉ ናቸው';

  @override
  String get blossomCustomServerUrl => 'ብጁ Blossom አገልጋይ URL';

  @override
  String get blossomCustomServerHelper => 'የብጁ Blossom አገልጋይዎን URL ያስገቡ';

  @override
  String get blossomPopularServers => 'ታዋቂ የBlossom አገልጋዮች';

  @override
  String get blossomServerUrlMustUseHttps =>
      'የBlossom አገልጋይ URL https:// መጠቀም አለበት';

  @override
  String get blueskyFailedToUpdateCrosspost => 'መስቀለኛ መንገድን ማዘመን አልተሳካም።';

  @override
  String get blueskySignInRequired => 'የBluesky ቅንብሮችን ለማስተዳደር ይግቡ';

  @override
  String get blueskyPublishVideos => 'ቪዲዮዎችን ወደ Bluesky አትም';

  @override
  String get blueskyEnabledSubtitle => 'ቪዲዮዎችዎ ወደ Bluesky ይታተማሉ';

  @override
  String get blueskyDisabledSubtitle => 'ቪዲዮዎችዎ ወደ Bluesky አይታተሙም';

  @override
  String get blueskyBackfillDisclosureTitle => 'ያለፉ ቪዲዮዎችህም ይለጠፋሉ';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'ይህን ሲያበሩ፣ Divine የቆዩ ቪዲዮዎችህን ወደ Bluesky ከአሮጌዎቹ ጀምሮ፣ የቀን ገደቡን ሳይጣደፍ መላክ ይጀምራል።';

  @override
  String get blueskyHandle => 'የBluesky መያዣ';

  @override
  String get blueskyDid => 'Bluesky DID';

  @override
  String get blueskyStatus => 'ሁኔታ';

  @override
  String get blueskyStatusReady => 'መለያው ተዘጋጅቷል እና ዝግጁ ነው';

  @override
  String get blueskyStatusPending => 'መለያው በመዘጋጀት ላይ ነው...';

  @override
  String get blueskyStatusFailed => 'መለያውን ማዘጋጀት አልተሳካም';

  @override
  String get blueskyStatusDisabled => 'መለያው ተሰናክሏል';

  @override
  String get blueskyStatusNotLinked => 'ምንም የBluesky መለያ አልተገናኘም';

  @override
  String get blueskyUsernameRequired =>
      'ወደ Bluesky ከማተምህ በፊት የdivine.video መለያ አዘጋጅ';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'በBluesky ማተም የተያዘ username.divine.video መለያ ይፈልጋል።';

  @override
  String get blueskyUsernameSyncPending =>
      'የDivine መለያህ ተይዟል። ከBluesky ጋር በማገናኘት ላይ ነን — ከጥቂት ቆይታ በኋላ እንደገና ሞክር።';

  @override
  String get blueskyStatusUnavailableRetry =>
      'የDivine መለያህን ማረጋገጥ አልቻልንም። እንደገና ሞክር።';

  @override
  String get blueskySetUpHandle => 'አዘጋጅ';

  @override
  String get blueskyTemporarilyUnavailable =>
      'በBluesky ማተም ለጊዜው አይገኝም። እባክህ እንደገና ሞክር።';

  @override
  String get searchSomethingWentWrong => 'የሆነ ችግር ተፈጥሯል።';

  @override
  String get searchTryAgain => 'እንደገና ይሞክሩ';

  @override
  String get searchForLists => 'ዝርዝሮችን ይፈልጉ';

  @override
  String get searchFindCuratedVideoLists => 'የተመረጡ የቪዲዮ ዝርዝሮችን ያግኙ';

  @override
  String get searchEnterQuery => 'የፍለጋ ጥያቄ አስገባ';

  @override
  String get searchDiscoverSomethingInteresting => 'አንድ አስደሳች ነገር ያግኙ';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'ሰዎች';

  @override
  String get searchPeopleLoadingLabel => 'የሰዎች ውጤቶች በመጫን ላይ';

  @override
  String get searchTagsSectionHeader => 'መለያዎች';

  @override
  String get searchTagsLoadingLabel => 'የመለያ ውጤቶች በመጫን ላይ';

  @override
  String get searchVideosSectionHeader => 'ቪዲዮዎች';

  @override
  String get searchVideosLoadingLabel => 'የቪዲዮ ውጤቶች በመጫን ላይ';

  @override
  String get searchVideosSortOptionsLabel => 'የቪዲዮ ውጤቶችን ደርድር';

  @override
  String get searchVideosSortTrending => 'ትኩስ';

  @override
  String get searchVideosSortLoops => 'አብዛኛ ሉፖች';

  @override
  String get searchVideosSortEngagement => 'አብዛኛ ተሳትፎ';

  @override
  String get searchVideosSortRecent => 'የቅርብ ጊዜ';

  @override
  String get searchListsSectionHeader => 'ዝርዝሮች';

  @override
  String get searchListsLoadingLabel => 'የዝርዝር ውጤቶችን በመጫን ላይ';

  @override
  String get cameraAgeRestriction => 'ይዘት ለመፍጠር 16 ወይም ከዚያ በላይ መሆን አለቦት';

  @override
  String get keyImportInsecureBunkerRelay =>
      'የBunker ሪሌይ wss:// መጠቀም አለበት (ws:// ለlocalhost ብቻ ይፈቀዳል)';

  @override
  String get timeNow => 'አሁን';

  @override
  String timeShortMinutes(int count) {
    return '$countም';
  }

  @override
  String timeShortHours(int count) {
    return '$countሸ';
  }

  @override
  String timeShortDays(int count) {
    return '$countመ';
  }

  @override
  String timeShortWeeks(int count) {
    return '$countወ';
  }

  @override
  String timeShortMonths(int count) {
    return '$countሞ';
  }

  @override
  String timeShortYears(int count) {
    return '$countይ';
  }

  @override
  String get timeVerboseNow => 'አሁን';

  @override
  String timeAgo(String time) {
    return '$time በፊት';
  }

  @override
  String get timeToday => 'ዛሬ';

  @override
  String get timeYesterday => 'ትናንት';

  @override
  String get timeJustNow => 'ልክ አሁን';

  @override
  String timeMinutesAgo(int count) {
    return '$countደቂቃ በፊት';
  }

  @override
  String timeHoursAgo(int count) {
    return '$countሰ በፊት';
  }

  @override
  String timeDaysAgo(int count) {
    return '${count}d በፊት';
  }

  @override
  String get draftTimeJustNow => 'ልክ አሁን';

  @override
  String get contentLabelNudity => 'እርቃንነት';

  @override
  String get contentLabelSexualContent => 'ወሲባዊ ይዘት';

  @override
  String get contentLabelPornography => 'የብልግና ሥዕሎች';

  @override
  String get contentLabelGraphicMedia => 'ግራፊክ ሚዲያ';

  @override
  String get contentLabelViolence => 'ብጥብጥ';

  @override
  String get contentLabelSelfHarm => 'ራስን መጉዳት/ ራስን ማጥፋት';

  @override
  String get contentLabelDrugUse => 'የመድሃኒት አጠቃቀም';

  @override
  String get contentLabelAlcohol => 'አልኮል';

  @override
  String get contentLabelTobacco => 'ትምባሆ/ማጨስ';

  @override
  String get contentLabelGambling => 'ቁማር';

  @override
  String get contentLabelProfanity => 'ስድብ';

  @override
  String get contentLabelHateSpeech => 'የጥላቻ ንግግር';

  @override
  String get contentLabelHarassment => 'ትንኮሳ';

  @override
  String get contentLabelFlashingLights => 'ብልጭ ድርግም የሚሉ መብራቶች';

  @override
  String get contentLabelAiGenerated => 'በAI የተፈጠረ';

  @override
  String get contentLabelDeepfake => 'ጥልቅ ሐሰት';

  @override
  String get contentLabelSpam => 'አይፈለጌ መልእክት';

  @override
  String get contentLabelScam => 'ማጭበርበር/ማጭበርበር';

  @override
  String get contentLabelSpoiler => 'ስፒለር';

  @override
  String get contentLabelMisleading => 'አሳሳች';

  @override
  String get contentLabelSensitiveContent => 'ሚስጥራዊነት ያለው ይዘት';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorName ቪዲዮህን ወደውታል።';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName የተጠቀስክበትን ቪዲዮ ወደውታል።';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorName አስተያየትህን ወደውታል።';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorName አስተያየትህን ወደውታል።';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorName በቪዲዮዎ ላይ አስተያየት ሰጥቷል';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorName አንተን መከተል ጀመረ';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorName ጠቅሶሃል';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorName ቪዲዮህን በድጋሚ ለጥፏል';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorName አዲስ ቫይን ለጠፈ';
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
      other: '$count ቫይኖችህን',
      one: 'ቫይንህን',
    );
    return '$actorName $_temp0 ወደ $listName ጨምሯል';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorName ለአስተያየትዎ ምላሽ ሰጥተዋል';
  }

  @override
  String get notificationAndConnector => 'እና';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ሌሎች',
      one: '$count ሌላ',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => 'አዲስ ማሻሻያ አለህ።';

  @override
  String get commentReplyToPrefix => 'ድጋሚ፡';

  @override
  String get commentsErrorLoadFailed => 'አስተያየቶችን መጫን አልተሳካም';

  @override
  String get commentsErrorNotAuthenticatedComment => 'አስተያየት ለመስጠት እባክህ ግባ';

  @override
  String get commentsErrorPostCommentFailed => 'አስተያየቱን ማተም አልተሳካም';

  @override
  String get commentsErrorPostReplyFailed => 'ምላሹን ማተም አልተሳካም';

  @override
  String get commentsErrorEditFailed => 'አስተያየቱን ማረም አልተሳካም';

  @override
  String get commentsErrorNotAuthenticatedInteract => 'ለመሳተፍ እባክህ ግባ';

  @override
  String get commentsErrorVoteFailed => 'በአስተያየቱ ላይ መምረጥ አልተሳካም';

  @override
  String get commentsErrorBlockFailed => 'ተጠቃሚውን ማገድ አልተሳካም';

  @override
  String get commentsErrorDeleteFailed => 'አስተያየቱን መሰረዝ አልተሳካም';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count አስተያየቶች',
      one: '$count አስተያየት',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count አዳዲስ',
      one: '$count አዲስ',
    );
    return '$_temp0';
  }

  @override
  String get commentsVideoReplyPending => 'በመለጠፍ ላይ…';

  @override
  String get commentsVideoReplyPendingSemanticLabel => 'የቪዲዮ ምላሽዎ በመለጠፍ ላይ ነው';

  @override
  String get commentsSortRecent => 'የቅርብ ጊዜ';

  @override
  String get commentsSortTop => 'ከፍተኛ';

  @override
  String get commentsSortSemanticLabel => 'የአስተያየቶች ቅደም ተከተል';

  @override
  String get commentsHiddenToggleSemanticLabel => 'የተደበቁ አስተያየቶችን ማሳየት';

  @override
  String get commentsHiddenNotice => 'እነዚህ አስተያየቶች በፈጣሪው ሆን ተብሎ ተደብቀዋል።';

  @override
  String get commentsHiddenNoticeOwner =>
      'እነዚህን አስተያየቶች በDivine ውስጥ ደብቀዋቸዋል። ሌሎች መተግበሪያዎችና ድረ-ገጾች አሁንም ሊያሳዩዋቸው ይችላሉ፣ ስለዚህ ጎጂ የሆነውን ሁሉ ሪፖርት ያድርጉ።';

  @override
  String get commentHiddenReportPrompt => 'ይህንን አስተያየት ሪፖርትም ማድረግ ይፈልጋሉ?';

  @override
  String get commentHiddenReportAction => 'ሪፖርት አድርግ';

  @override
  String get commentHiddenByCreator => 'በፈጣሪው የተደበቀ';

  @override
  String get commentHiddenByYou => 'በእርስዎ የተደበቀ';

  @override
  String get commentOptionsHideLabel => 'አስተያየት መደበቅ';

  @override
  String get commentOptionsHideSemanticLabel => 'ይህን አስተያየት በቪዲዮዎ ላይ መደበቅ';

  @override
  String get commentOptionsShowLabel => 'አስተያየት ማሳየት';

  @override
  String get commentOptionsShowSemanticLabel =>
      'ይህን አስተያየት በቪዲዮዎ ላይ እንደገና ማሳየት';

  @override
  String get commentsErrorModerationFailed =>
      'የተደበቁ አስተያየቶችን ማዘመን አልተሳካም። እንደገና ይሞክሩ።';

  @override
  String get commentReply => 'መልስ';

  @override
  String get commentReplySemanticLabel => 'ለአስተያየቱ መልስ ስጥ';

  @override
  String get commentUpvoteLabel => 'አስተያየቱን ደግፍ';

  @override
  String get commentRemoveUpvoteLabel => 'ድጋፉን አስወግድ';

  @override
  String get commentDownvoteLabel => 'አስተያየቱን ተቃወም';

  @override
  String get commentRemoveDownvoteLabel => 'ተቃውሞውን አስወግድ';

  @override
  String get commentsInputHint => 'አስተያየት አክል...';

  @override
  String get commentsInputHintEdit => 'አስተያየቱን አርም...';

  @override
  String get commentsEmptyTitle => 'እስካሁን አስተያየት የለም';

  @override
  String get commentsEmptySubtitle => 'ድግሱን ጀምር!';

  @override
  String get draftUntitled => 'ርዕስ አልባ';

  @override
  String get contentWarningNone => 'ምንም';

  @override
  String get textBackgroundNone => 'ምንም';

  @override
  String get textBackgroundSolid => 'ድፍን';

  @override
  String get textBackgroundHighlight => 'አድምቅ';

  @override
  String get textBackgroundTransparent => 'ግልጽ';

  @override
  String get textAlignLeft => 'ግራ';

  @override
  String get textAlignRight => 'ቀኝ';

  @override
  String get textAlignCenter => 'መሃል';

  @override
  String get cameraPermissionWebUnsupportedTitle => 'ካሜራ እስካሁን በድር ላይ አይደገፍም።';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'የካሜራ ቀረጻ እና ቀረጻ እስካሁን በድር ስሪት ውስጥ አይገኙም።';

  @override
  String get cameraPermissionBackToFeed => 'ወደ ምግብ ተመለስ';

  @override
  String get cameraCouldNotStart => 'ካሜራውን ማስጀመር አልተቻለም';

  @override
  String get cameraNotAllowedOnMac =>
      'Divine የሚቀርጸው በMac ካሜራዎ ወይም በiPhoneዎ ብቻ ነው።\nMacBook ካለዎት ክዳኑን ይክፈቱ። ከሌለዎት iPhoneዎን ያቅርቡና እንደገና ይሞክሩ።';

  @override
  String get cameraUnsupportedPlatform =>
      'ካሜራው በዚህ መድረክ ላይ ገና አይገኝም።\nአሁንም ቪዲዮዎችን ማሰስና መመልከት ይችላሉ።';

  @override
  String get cameraPermissionErrorTitle => 'የፍቃድ ስህተት';

  @override
  String get cameraPermissionErrorDescription =>
      'ፈቃዶችን በመፈተሽ ላይ ሳለ የሆነ ችግር ተፈጥሯል።';

  @override
  String get cameraPermissionRetry => 'እንደገና ይሞክሩ';

  @override
  String get cameraPermissionAllowAccessTitle => 'የካሜራ እና ማይክሮፎን መዳረሻ ፍቀድ';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'ይህ በመተግበሪያው ውስጥ ቪዲዮዎችን እንዲቀርጹ እና እንዲያርትዑ ይፈቅድልዎታል፣ ምንም ተጨማሪ ነገር የለም።';

  @override
  String get cameraPermissionGoToSettings => 'ወደ ቅንብሮች ይሂዱ';

  @override
  String get videoRecorderWhySixSecondsTitle => 'ለምን ስድስት ሰከንዶች?';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      'ፈጣን ቅንጥቦች ለድንገተኛነት ቦታ ይፈጥራሉ። የ6 ሰከንድ ቅርጸት ትክክለኛ ጊዜዎችን በሚከሰቱበት ጊዜ እንዲይዙ ያግዝዎታል።';

  @override
  String get videoRecorderWhySixSecondsButton => 'ገባኝ!';

  @override
  String get videoRecorderUploadTitle => 'ለምን መጫን የለም?';

  @override
  String get videoRecorderUploadBody =>
      'በዲቫይን ላይ የምታየው በሰው የተሰራ ነው፦ ጥሬ እና በወቅቱ የተቀረጸ። በከፍተኛ የተዘጋጁ ወይም በAI የተፈጠሩ ጭነቶችን የሚፈቅዱ መድረኮች በተለየ መልኩ፣ የቀጥታ ካሜራ ተሞክሮን ትክክለኛነት እናስቀድማለን።';

  @override
  String get videoRecorderUploadBodyDetail =>
      'ፍጠራን ከመተግበሪያው ውስጥ በማቆየት፣ ይዘቱ እውነተኛ እና ያልተስተካከለ መሆኑን በተሻለ ሁኔታ ልንዋስ እንችላለን። ያን እውነተኛነት ለመጠበቅና ማህበረሰባችንን በተቻለ መጠን ከሰው ሰራሽ ይዘት ነጻ ለማድረግ፣ በአሁኑ ጊዜ ከውጪ ጋለሪ መጫን አንፈቅድም።';

  @override
  String get videoRecorderUploadBodyCta =>
      'እውነተኛ ነገር ለመቅረጽ ወደ Capture ወይም Classic ቀይር።';

  @override
  String get videoRecorderUploadLearnMore => 'ማረጋገጫ እንዴት እንደሚሰራ ተማር';

  @override
  String get videoRecorderAutosaveFoundTitle => 'በሂደት ላይ ያለ ስራ አግኝተናል';

  @override
  String get videoRecorderAutosaveFoundSubtitle => 'ካቆሙበት መቀጠል ይፈልጋሉ?';

  @override
  String get videoRecorderAutosaveContinueButton => 'አዎ ቀጥል።';

  @override
  String get videoRecorderAutosaveDiscardButton => 'አይ፣ አዲስ ቪዲዮ ጀምር';

  @override
  String get videoRecorderAutosaveRestoreFailure => 'ረቂቅዎን ወደነበረበት መመለስ አልተቻለም';

  @override
  String get videoRecorderStopRecordingTooltip => 'መቅዳት አቁም';

  @override
  String get videoRecorderStartRecordingTooltip => 'መቅዳት ጀምር';

  @override
  String get videoRecorderRecordingTapToStopLabel =>
      'መቅዳት. ለማቆም የትኛውም ቦታ ላይ መታ ያድርጉ';

  @override
  String get videoRecorderTapToStartLabel => 'መቅዳት ለመጀመር የትኛውም ቦታ ላይ መታ ያድርጉ';

  @override
  String get videoRecorderDeleteLastClipLabel => 'የመጨረሻውን ቅንጥብ ሰርዝ';

  @override
  String get videoRecorderSwitchCameraLabel => 'ካሜራ ቀይር';

  @override
  String get videoRecorderToggleDualCameraLabel => 'በሁለቱም ካሜራዎች ቅረጽ';

  @override
  String get videoRecorderDualCameraSwapLabel => 'ካሜራዎችን አቀያይር';

  @override
  String get videoRecorderDualCameraShapeHint => 'በቁም እና በካሬ መካከል ቀይር';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return 'ወደ $zoom× አጉላ';
  }

  @override
  String get videoRecorderToggleGridLabel => 'ፍርግርግ ቀያይር';

  @override
  String get videoRecorderSoundLockedHint =>
      'ክሊፖችዎ ከዚህ ድምፅ ጋር ተመሳስለዋል። ሌላ ድምፅ ለመምረጥ ክሊፖቹን ይሰርዙ።';

  @override
  String get videoRecorderClipDeletedMessage => 'ክሊፕ ወደ መጣያ ተንቀሳቅሷል።';

  @override
  String get videoRecorderClipUndoLabel => 'ቀልብስ';

  @override
  String get libraryTrashEmptyTitle => 'መጣያው ባዶ ነው።';

  @override
  String get libraryTrashEmptySubtitle =>
      'የተሰረዙ ክሊፖች ለ30 ቀናት እዚህ ይቆያሉ ከዚያም በቋሚነት ይወገዳሉ።';

  @override
  String get libraryTrashRestoreLabel => 'መልስ';

  @override
  String get libraryTrashDeleteNowLabel => 'አሁን ሰርዝ';

  @override
  String get libraryTrashEmptyAllLabel => 'መጣያን ባዶ አድርግ';

  @override
  String get libraryTrashDeleteConfirmTitle => 'አሁኑኑ ክሊፑን ሰርዝ?';

  @override
  String get libraryTrashDeleteConfirmMessage =>
      'ይህ ክሊፑን ከቆሻሻ መጣያው ወዲያውኑ ያስወግደዋል።';

  @override
  String get libraryTrashEmptyConfirmTitle => 'ቆሻሻ መጣያውን ባዶ አድርግ?';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ክሊፖች',
      one: '$count ክሊፕ',
    );
    return '$_temp0 ከቆሻሻ መጣያው ወዲያውኑ በቋሚነት ይሰረዛሉ።';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ክሊፖች ተመልሰዋል',
      one: 'ክሊፑ ተመልሷል',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ክሊፖች በቋሚነት ተሰርዘዋል',
      one: 'ክሊፑ በቋሚነት ተሰርዟል',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => 'የቪዲዮ መቅረጫ ዝጋ';

  @override
  String get videoRecorderContinueToEditorLabel => 'ወደ ቪዲዮ አርታዒ ይቀጥሉ';

  @override
  String get videoRecorderCameraPreviewLabel => 'የካሜራ ቅድመ እይታ';

  @override
  String get videoRecorderCameraPreviewFocusHint => 'ካሜራውን አተኩር';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return 'ወደ $mode ሁነታ ቀይር';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      'ቪዲዮውን መፍጠር አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ፎቶዎች ቀርተዋል',
      one: '$count ፎቶ ቀርቷል',
      zero: 'ምንም የቀረ ፎቶ የለም',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'ብልጭታ ቀያይር';

  @override
  String get videoRecorderCycleTimerLabel => 'የዑደት ሰዓት ቆጣሪ';

  @override
  String get videoRecorderToggleAspectRatioLabel => 'ምጥጥን ቀያይር';

  @override
  String get videoRecorderRailFlashLabel => 'ብልጭታ';

  @override
  String get videoRecorderRailFlipLabel => 'ካሜራ ቀይር';

  @override
  String get videoRecorderRailAspectRatioLabel => 'ምጥጥን';

  @override
  String get videoRecorderRailTimerLabel => 'ሰዓት ቆጣሪ';

  @override
  String get videoRecorderRailGhostFrameLabel => 'Ghost ፍሬም';

  @override
  String get videoRecorderGhostFrameOff => 'ጠፍቷል';

  @override
  String get videoRecorderGhostFrameLastTake => 'የመጨረሻ ቀረጻ';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      'የመጨረሻው ቀረጻ የት እንዳበቃ ያሳያል፤ ከዚያው ለመቀጠል።';

  @override
  String get videoRecorderGhostFrameLoopStart => 'የሉፕ መጀመሪያ';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      'የቪዲዮውን የመጀመሪያ ፍሬም ያሳያል፤ እዚያ ላይ በመጨረስ ሉፑ ያለ ክፍተት ይቀጥላል።';

  @override
  String get videoRecorderRailDualCameraLabel => 'ሁለት ካሜራ';

  @override
  String get videoRecorderRailShowOptionsLabel => 'የካሜራ አማራጮችን አሳይ';

  @override
  String get videoRecorderRailHideOptionsLabel => 'የካሜራ አማራጮችን ደብቅ';

  @override
  String get videoRecorderOpenCameraSettingsLabel => 'የካሜራ ቅንብሮችን ክፈት';

  @override
  String get videoRecorderRailCameraSettingsLabel => 'ቅንብሮች';

  @override
  String get videoRecorderCameraSettingsTitle => 'የካሜራ ቅንብሮች';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => 'መመልከቻ';

  @override
  String get videoRecorderCameraSettingsGridLabel => 'ፍርግርግ';

  @override
  String get videoRecorderCameraSettingsGridHint =>
      'ምስሉን በሦስት እኩል ክፍሎች የሚከፍሉ መስመሮችን ያሳያል';

  @override
  String get videoRecorderCameraSettingsGridThirds => 'በሦስት';

  @override
  String get videoRecorderCameraSettingsGridHalves => 'በሁለት';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      'ለተከፈለ ስክሪን በመሃል የሚያልፉ መስመሮችን ያሳያል';

  @override
  String get videoRecorderCameraSettingsGridQuarters => 'በአራት';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint =>
      'ምስሉን በአራት እኩል ክፍሎች የሚከፍሉ መስመሮችን ያሳያል';

  @override
  String get videoRecorderCameraSettingsGridSquares => 'ካሬዎች';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint =>
      'ትናንሽ ካሬዎች ያሉት ጥቅጥቅ ያለ ፍርግርግ ያሳያል';

  @override
  String get videoRecorderCameraSettingsLevelLabel => 'ውሃ ልክ';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'ካሜራው ቀጥ ሲሆን አረንጓዴ የሚሆን መስመር ያሳያል';

  @override
  String get videoRecorderCameraSettingsExposureSection => 'ተጋላጭነት';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => 'ብሩህነት';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel => 'የተጋላጭነት መቆለፊያ';

  @override
  String get videoRecorderCameraSettingsExposureLockHint =>
      'ብሩህነትን ከክሊፕ ወደ ክሊፕ አንድ አይነት ያደርጋል';

  @override
  String get videoRecorderCameraSettingsLowLightLabel => 'የዝቅተኛ ብርሃን ማጎልበቻ';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      'ጨለማ ቦታዎችን ያበራል፣ ግን ቪዲዮው እዚያ ሊቆራረጥ ይችላል';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => 'ዝግ እንቅስቃሴ';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => 'መደበኛ ፍጥነት';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => 'ግማሽ ፍጥነት';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter => 'ሩብ ፍጥነት';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth => 'ስምንተኛ ፍጥነት';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed በ$fps fps፣ ያለ ድምፅ';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint => 'ኦዲዮ ሲታከል አይገኝም';

  @override
  String get videoRecorderCameraSettingsModeAuto => 'ራስ-ሰር';

  @override
  String get videoRecorderCameraSettingsModeManual => 'በእጅ';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel =>
      'በእጅ የሚስተካከል ተጋላጭነት';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'ISO እና የሻተር ፍጥነትን በራስዎ ያስተካክሉ። ብሩህነት፣ የዝቅተኛ ብርሃን ማጎልበቻ እና ራስ-ሰር ፍላሽ ይጠፋሉ።';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => 'የሻተር ፍጥነት';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '1/$denominator ሰከንድ';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'ትኩረት';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel => 'የትኩረት መቆለፊያ';

  @override
  String get videoRecorderCameraSettingsFocusLockHint =>
      'ትኩረቱን አሁን ባለው ርቀት ያቆያል';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel => 'በእጅ የሚስተካከል ትኩረት';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'ትኩረቱን በራስዎ ያስተካክሉ። በሚጎትቱበት ጊዜ የጠሩ ጠርዞች በቀይ ያበራሉ።';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => 'ርቀት';

  @override
  String get videoRecorderCameraSettingsFocusNear => 'ቅርብ';

  @override
  String get videoRecorderCameraSettingsFocusFar => 'ሩቅ';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection => 'የነጭ ሚዛን';

  @override
  String get videoRecorderCameraSettingsLightLabel => 'ብርሃን';

  @override
  String get videoRecorderWhiteBalanceAuto => 'ራስ-ሰር';

  @override
  String get videoRecorderWhiteBalanceIncandescent => 'አምፖል';

  @override
  String get videoRecorderWhiteBalanceFluorescent => 'ፍሎረሰንት';

  @override
  String get videoRecorderWhiteBalanceDaylight => 'የቀን ብርሃን';

  @override
  String get videoRecorderWhiteBalanceCloudy => 'ደመናማ';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel =>
      'የነጭ ሚዛን መቆለፊያ';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'ቀለሞቹን ከክሊፕ ወደ ክሊፕ አንድ አይነት ያደርጋል';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      'በራስ-ሰር ብቻ ይሰራል';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'በእጅ የሚስተካከል የነጭ ሚዛን';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      'የቀለም ሙቀትንና ቲንትን በራስዎ ያስተካክሉ።';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'ገጽታ';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'በአራሚው ውስጥ ይታያል እንጂ በመመልከቻው ውስጥ አይደለም';

  @override
  String get videoRecorderFilterOriginal => 'ኦሪጅናል';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => 'ማጣሪያዎችን አሳይ';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      'በመቅጃ ቁልፉ አጠገብ ማጣሪያ ይምረጡ፣ ወይም በመመልከቻው ላይ ያንሸራትቱ';

  @override
  String get videoRecorderNextFilterAction => 'ቀጣይ ማጣሪያ';

  @override
  String get videoRecorderPreviousFilterAction => 'ቀዳሚ ማጣሪያ';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'ማጣሪያ፦ $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'ማይክሮፎን';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => 'ራስ-ሰር';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'ካሜራው ማይኩን ይመርጣል';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'የስልክ ማይክሮፎን';

  @override
  String get videoRecorderMicrophoneWired => 'ባለገመድ';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'ብሉቱዝ';

  @override
  String get videoRecorderMicrophoneBluetoothHint => 'ብሉቱዝ፣ በዝቅተኛ ጥራት ይቀዳል';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'ሁሉንም ዳግም ማስጀመር';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'ካሜራውን ሲቀይሩ ወይም ሲዘጉት ተጋላጭነት፣ ትኩረት እና የነጭ ሚዛን ወደ ራስ-ሰር ይመለሳሉ።';

  @override
  String get videoRecorderStabilizationLabel => 'ማረጋጊያ';

  @override
  String get videoRecorderStabilizationModeOff => 'ጠፍቷል';

  @override
  String get videoRecorderStabilizationModeStandard => 'መደበኛ';

  @override
  String get videoRecorderStabilizationModeCinematic => 'ሲኒማቲክ';

  @override
  String get videoRecorderStabilizationModeCinematicExtended => 'የተራዘመ ሲኒማቲክ';

  @override
  String get videoRecorderStabilizationModePreviewOptimized => 'ለቅድመ-እይታ የተመቻቸ';

  @override
  String get videoRecorderStabilizationModeLowLatency => 'ዝቅተኛ መዘግየት';

  @override
  String get videoRecorderStabilizationModeAuto => 'ራስ-ሰር';

  @override
  String get videoRecorderFlashValueOff => 'ጠፍቷል';

  @override
  String get videoRecorderFlashValueOn => 'በርቷል';

  @override
  String get videoRecorderFlashValueAuto => 'ራስ-ሰር';

  @override
  String get videoRecorderTimerValueOff => 'ጠፍቷል';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3 ሰከንድ';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5 ሰከንድ';

  @override
  String get videoRecorderTimerValueTenSeconds => '10 ሰከንድ';

  @override
  String get videoRecorderAspectRatioValueSquare => 'ካሬ';

  @override
  String get videoRecorderAspectRatioValueVertical => 'አቀባዊ';

  @override
  String get videoRecorderCameraValueFront => 'የፊት ካሜራ';

  @override
  String get videoRecorderCameraValueBack => 'የኋላ ካሜራ';

  @override
  String get videoRecorderLibraryEmptyLabel => 'ክሊፕ ቤተ-መጽሐፍት፣ ምንም ቅንጥቦች የሉም';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'የክሊፕ ቤተ-መዝገብ ክፈት፣ $clipCount ክሊፖች',
      one: 'የክሊፕ ቤተ-መዝገብ ክፈት፣ $clipCount ክሊፕ',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'የስቶፕ-ሞሽን ቤተ-መዝገብ ክፈት፣ $frameCount ፍሬሞች',
      one: 'የስቶፕ-ሞሽን ቤተ-መዝገብ ክፈት፣ $frameCount ፍሬም',
      zero: 'የስቶፕ-ሞሽን ቤተ-መዝገብ ክፈት',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'ካሜራ';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'ካሜራ ክፈት';

  @override
  String get videoEditorLibraryLabel => 'ቤተ መፃህፍት';

  @override
  String get videoEditorTextLabel => 'ጽሑፍ';

  @override
  String get videoEditorDrawLabel => 'ይሳሉ';

  @override
  String get videoEditorCensorLabel => 'ሳንሱር';

  @override
  String get videoEditorBlurLabel => 'ማደብዘዝ';

  @override
  String get videoEditorFilterLabel => 'አጣራ';

  @override
  String get videoEditorTuneLabel => 'አስተካክል';

  @override
  String get videoEditorEffectsLabel => 'ተፅዕኖዎች';

  @override
  String get videoEditorOpenEffectsSemanticLabel => 'የተፅዕኖዎች አርታዒን ክፈት';

  @override
  String get videoEditorEffectNone => 'ምንም';

  @override
  String get videoEditorEffectGlitch => 'ግሊች';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => 'ፒክሰሌት';

  @override
  String get videoEditorEffectRgbSplit => 'RGB መለያየት';

  @override
  String get videoEditorEffectTvStatic => 'ጫጫታ';

  @override
  String get videoEditorEffectPixelPulse => 'የፒክሰል ምት';

  @override
  String get videoEditorEffectOldFilm => 'አሮጌ ፊልም';

  @override
  String get videoEditorEffectStrobe => 'ስትሮብ';

  @override
  String get videoEditorEffectNegativeFlash => 'ኔጌቲቭ ብልጭታ';

  @override
  String get videoEditorEffectVignette => 'ቪኜት';

  @override
  String get videoEditorEffectBlockGlitch => 'ብሎክ ግሊች';

  @override
  String get videoEditorEffectFilmGrain => 'የፊልም ጥራጥሬ';

  @override
  String get videoEditorEffectSignalInterference => 'የሲግናል መቆራረጥ';

  @override
  String get videoEditorEffectCrt => 'CRT';

  @override
  String get videoEditorEffectShake => 'መንቀጥቀጥ';

  @override
  String get videoEditorEffectZoomPulse => 'የማጉላት ምት';

  @override
  String get videoEditorEffectMirror => 'መስታወት';

  @override
  String get videoEditorEffectKaleidoscope => 'ካላይዶስኮፕ';

  @override
  String get videoEditorEffectSplitScreen => 'የተከፈለ ስክሪን';

  @override
  String get videoEditorEffectWave => 'ሞገድ';

  @override
  String get videoEditorEffectGlow => 'ፍካት';

  @override
  String get videoEditorEffectEcho => 'ማሚቶ';

  @override
  String get videoEditorEffectTimeSplit => 'የጊዜ ክፍፍል';

  @override
  String get videoEditorEffectTimeMirror => 'የጊዜ መስታወት';

  @override
  String get videoEditorEffectLenticular => 'ተለዋዋጭ ምስል ካርድ';

  @override
  String get videoEditorEffectLongExposure => 'ረጅም ተጋላጭነት';

  @override
  String get videoEditorEffectMotionOnly => 'እንቅስቃሴ ብቻ';

  @override
  String get videoEditorEffectStutter => 'መንተባተብ';

  @override
  String get videoEditorEffectTimeWarp => 'የጊዜ መጣመም';

  @override
  String get videoEditorEffectCloneTrail => 'የቅጂዎች ዱካ';

  @override
  String get videoEditorEffectTapeRewind => 'ቴፕ ወደኋላ';

  @override
  String get videoEditorEffectDatamosh => 'ዳታሞሽ';

  @override
  String get videoEditorEffectPixelSort => 'የፒክሰል ድርደራ';

  @override
  String get videoEditorEffectDeepFried => 'ዲፕ ፍራይድ';

  @override
  String get videoEditorEffectPixelStretch => 'የፒክሰል መለጠጥ';

  @override
  String get videoEditorEffectFisheye => 'ፊሽአይ';

  @override
  String get videoEditorEffectPinch => 'መጭመቅ';

  @override
  String get videoEditorEffectDrops => 'ጠብታዎች';

  @override
  String get videoEditorEffectLightLeak => 'የብርሃን ፍሰት';

  @override
  String get videoEditorEffectLightRays => 'የብርሃን ጨረሮች';

  @override
  String get videoEditorEffectAnamorphic => 'አናሞርፊክ';

  @override
  String get videoEditorEffectPrism => 'ፕሪዝም';

  @override
  String get videoEditorEffectWindowLight => 'የመስኮት ብርሃን';

  @override
  String get videoEditorEffectSpotlight => 'ስፖትላይት';

  @override
  String get videoEditorEffectDisco => 'ዲስኮ';

  @override
  String get videoEditorEffectLaser => 'ሌዘር';

  @override
  String get videoEditorEffectLightning => 'መብረቅ';

  @override
  String get videoEditorEffectLensFlare => 'የሌንስ ነጸብራቅ';

  @override
  String get videoEditorEffectPoliceLights => 'የፖሊስ መብራቶች';

  @override
  String get videoEditorEffectAurora => 'የዋልታ ብርሃን';

  @override
  String get videoEditorEffectFirelight => 'የእሳት ብርሃን';

  @override
  String get videoEditorEffectBlackLight => 'ጥቁር ብርሃን';

  @override
  String get videoEditorEffectInstantPhoto => 'ፈጣን ፎቶ';

  @override
  String get videoEditorEffectWebcam => 'ዌብካም 2005';

  @override
  String get videoEditorEffectBrokenScreen => 'የተሰበረ ስክሪን';

  @override
  String get videoEditorEffectDigitalRain => 'ዲጂታል ዝናብ';

  @override
  String get videoEditorEffectChalkboard => 'ጥቁር ሰሌዳ';

  @override
  String get videoEditorEffectUnderwater => 'የውሃ ውስጥ';

  @override
  String get videoEditorEffectBlackHole => 'ጥቁር ጉድጓድ';

  @override
  String get videoEditorEffectInsectEye => 'የነፍሳት ዓይን';

  @override
  String get videoEditorEffectStarGlint => 'የኮከብ ብልጭታ';

  @override
  String get videoEditorEffectTilt3d => '3D ማዘንበል';

  @override
  String get videoEditorEffectFrozenWindow => 'የቀዘቀዘ መስኮት';

  @override
  String get videoEditorEffectPixelDust => 'የፒክሰል አቧራ';

  @override
  String get videoEditorEffectRobotVision => 'የሮቦት እይታ';

  @override
  String get videoEditorEffectKnitted => 'የሹራብ ጥልፍ';

  @override
  String get videoEditorEffectLineRelief => 'የመስመር ቅርጽ';

  @override
  String get videoEditorEffectFunhouseMirror => 'አዛቢ መስታወት';

  @override
  String get videoEditorEffectMirrorLake => 'የመስታወት ሐይቅ';

  @override
  String get videoEditorEffectFrost => 'የበረዶ አበባ';

  @override
  String get videoEditorEffectNeonFrame => 'የኒዮን ክፈፍ';

  @override
  String get videoEditorEffectPassingCar => 'የሚያልፍ መኪና';

  @override
  String get videoEditorEffectPhotoRain => 'የፎቶ ዝናብ';

  @override
  String get videoEditorEffectScratchArt => 'የጭረት ሥዕል';

  @override
  String get videoEditorEffectVinyl => 'የሙዚቃ ሸክላ';

  @override
  String get videoEditorEffectSandstorm => 'የአሸዋ አውሎ ነፋስ';

  @override
  String get videoEditorEffectSnow => 'በረዶ';

  @override
  String get videoEditorEffectConfetti => 'ኮንፈቲ';

  @override
  String get videoEditorEffectHearts => 'ልቦች';

  @override
  String get videoEditorEffectSparkles => 'ብልጭታዎች';

  @override
  String get videoEditorEffectRain => 'ዝናብ';

  @override
  String get videoEditorEffectLeaves => 'ቅጠሎች';

  @override
  String get videoEditorEffectBlossoms => 'የአበባ ቅጠሎች';

  @override
  String get videoEditorEffectBubbles => 'አረፋዎች';

  @override
  String get videoEditorEffectBokeh => 'ቦኬ';

  @override
  String get videoEditorEffectMusicNotes => 'ኖታዎች';

  @override
  String get videoEditorEffectStars => 'ኮከቦች';

  @override
  String get videoEditorEffectFireflies => 'የእሳት ዝንቦች';

  @override
  String get videoEditorEffectEmbers => 'ፍም';

  @override
  String get videoEditorEffectMoney => 'ገንዘብ';

  @override
  String get videoEditorEffectBalloons => 'ፊኛዎች';

  @override
  String get videoEditorEffectEmojiRain => 'የኢሞጂ ዝናብ';

  @override
  String get videoEditorEffectFireworks => 'ርችት';

  @override
  String get videoEditorEffectFog => 'ጭጋግ';

  @override
  String get videoEditorEffectButterflies => 'ቢራቢሮዎች';

  @override
  String get videoEditorEffectFlames => 'ነበልባል';

  @override
  String get videoEditorEffectShootingStars => 'ተወርዋሪ ኮከቦች';

  @override
  String get videoEditorEffectPaperPlanes => 'የወረቀት አውሮፕላኖች';

  @override
  String get videoEditorEffectStreamers => 'የወረቀት ሪባኖች';

  @override
  String get videoEditorEffectDandelions => 'የዳንዴሊዮን ዘሮች';

  @override
  String get videoEditorEffectBats => 'የሌሊት ወፎች';

  @override
  String get videoEditorEffectStarFlight => 'የኮከብ በረራ';

  @override
  String get videoEditorEffectColorPowder => 'የቀለም ዱቄት';

  @override
  String get videoEditorEffectTiltShift => 'ቲልት-ሺፍት';

  @override
  String get videoEditorEffectZoomBlur => 'የማጉላት ብዥታ';

  @override
  String get videoEditorEffectSpinBlur => 'የማሽከርከር ብዥታ';

  @override
  String get videoEditorEffectHandheldSway => 'የእጅ ካሜራ መወዛወዝ';

  @override
  String get videoEditorEffectSpeedLines => 'የፍጥነት መስመሮች';

  @override
  String get videoEditorEffectShockwave => 'የግፊት ሞገድ';

  @override
  String get videoEditorEffectSubwoofer => 'ሰብዉፈር';

  @override
  String get videoEditorEffectHeartbeat => 'የልብ ምት';

  @override
  String get videoEditorEffectSlowZoom => 'ቀስ ያለ ማጉላት';

  @override
  String get videoEditorEffectPlasma => 'ፕላዝማ';

  @override
  String get videoEditorEffectEnergyWave => 'የኃይል ሞገድ';

  @override
  String get videoEditorEffectSmokeBurst => 'የጭስ ፍንዳታ';

  @override
  String get videoEditorEffectComic => 'ኮሚክ';

  @override
  String get videoEditorEffectSwirl => 'ሽክርክሪት';

  @override
  String get videoEditorEffectRipple => 'ክብ ሞገዶች';

  @override
  String get videoEditorEffectFlutedGlass => 'ባለሸንተረር መስታወት';

  @override
  String get videoEditorEffectFrostedGlass => 'ደብዛዛ መስታወት';

  @override
  String get videoEditorEffectTunnel => 'ዋሻ';

  @override
  String get videoEditorEffectSpiralTunnel => 'ጠመዝማዛ ዋሻ';

  @override
  String get videoEditorEffectHeatHaze => 'የሙቀት ሞገድ';

  @override
  String get videoEditorEffectShatteredGlass => 'የተሰበረ መስታወት';

  @override
  String get videoEditorEffectTinyPlanet => 'ትንሽ ፕላኔት';

  @override
  String get videoEditorEffectEightBit => '8-ቢት';

  @override
  String get videoEditorEffectAnaglyph => '3D መነጽር';

  @override
  String get videoEditorEffectCamcorder => 'ካምኮርደር';

  @override
  String get videoEditorEffectHandheld => 'የእጅ ጌም ስክሪን';

  @override
  String get videoEditorEffectFilmBurn => 'የተቃጠለ ፊልም';

  @override
  String get videoEditorEffectLedWall => 'የLED ግድግዳ';

  @override
  String get videoEditorEffectCctv => 'የደህንነት ካሜራ';

  @override
  String get videoEditorEffectRiso => 'ሪሶ ህትመት';

  @override
  String get videoEditorEffectPopArt => 'ፖፕ አርት';

  @override
  String get videoEditorEffectPaperCut => 'የተቆረጠ ወረቀት';

  @override
  String get videoEditorEffectCrossStitch => 'የመስቀል ጥልፍ';

  @override
  String get videoEditorEffectBricks => 'የግንባታ ብሎኮች';

  @override
  String get videoEditorEffectWatercolor => 'የውሃ ቀለም';

  @override
  String get videoEditorEffectOilPaint => 'የዘይት ቀለም';

  @override
  String get videoEditorEffectPencilSketch => 'የእርሳስ ንድፍ';

  @override
  String get videoEditorEffectNeonEdges => 'የኒዮን ጠርዞች';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => 'ባለቀለም መስታወት';

  @override
  String get videoEditorEffectThermal => 'የሙቀት ካሜራ';

  @override
  String get videoEditorEffectNightVision => 'የምሽት እይታ';

  @override
  String get videoEditorEffectXRay => 'ኤክስሬይ';

  @override
  String get videoEditorEffectHologram => 'ሆሎግራም';

  @override
  String get videoEditorEffectEmboss => 'ጎልቶ የወጣ ቅርጽ';

  @override
  String get videoEditorEffectBlueprint => 'የሕንፃ ንድፍ';

  @override
  String get videoEditorEffectTealOrange => 'ቲል እና ብርቱካናማ';

  @override
  String get videoEditorEffectWarmFilm => 'ሞቃት ፊልም';

  @override
  String get videoEditorEffectSlideFilm => 'ስላይድ ፊልም';

  @override
  String get videoEditorEffectCoolFilm => 'ቀዝቃዛ ፊልም';

  @override
  String get videoEditorEffectMatte => 'ደብዛዛ';

  @override
  String get videoEditorEffectBleachBypass => 'ብሊች ባይፓስ';

  @override
  String get videoEditorEffectCrossProcess => 'ክሮስ ፕሮሰስ';

  @override
  String get videoEditorEffectGoldenHour => 'ወርቃማ ሰዓት';

  @override
  String get videoEditorEffectMoonlight => 'የጨረቃ ብርሃን';

  @override
  String get videoEditorEffectSilver => 'ብራማ';

  @override
  String get videoEditorEffectInfrared => 'ኢንፍራሬድ';

  @override
  String get videoEditorEffectHorror => 'አስፈሪ';

  @override
  String get videoEditorEffectColorSplash => 'የቀለም ፍንጣቂ';

  @override
  String get videoEditorEffectCyberpunk => 'ሳይበርፐንክ';

  @override
  String get videoEditorEffectVaporwave => 'ቬፐርዌቭ';

  @override
  String get videoEditorEffectRainbowCycle => 'የቀስተ ደመና ዑደት';

  @override
  String get videoEditorEffectCategoryRetro => 'ሬትሮ';

  @override
  String get videoEditorEffectCategoryArt => 'ጥበብ';

  @override
  String get videoEditorEffectCategoryGlitch => 'ግሊች';

  @override
  String get videoEditorEffectCategoryDistort => 'ማዛባት';

  @override
  String get videoEditorEffectCategoryLight => 'ብርሃን';

  @override
  String get videoEditorEffectCategoryMotion => 'እንቅስቃሴ';

  @override
  String get videoEditorEffectCategoryTime => 'ጊዜ';

  @override
  String get videoEditorEffectCategoryParticles => 'ቅንጣቶች';

  @override
  String get videoEditorEffectCategoryLooks => 'ገጽታዎች';

  @override
  String get videoEditorEffectCategoryIntro => 'መግቢያ';

  @override
  String get videoEditorEffectCategoryOutro => 'መዝጊያ';

  @override
  String get videoEditorEffectCategoryFavorites => 'ተወዳጆች';

  @override
  String get videoEditorEffectCategoryOnVideo => 'በዚህ ቪዲዮ ላይ';

  @override
  String get videoEditorEffectCategoryRecent => 'የቅርብ ጊዜ';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return '$effectን ወደ ተወዳጆች ያክሉ';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return '$effectን ከተወዳጆች ያስወግዱ';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return '$effect ወደ ተወዳጆች ታክሏል';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return '$effect ከተወዳጆች ተወግዷል';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      'ተወዳጆችዎን ማዘመን አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get videoEditorEffectShapeFadeColor => 'የመደብዘዝ ቀለም፣ ከጥቁር እስከ ነጭ';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'የጠርዝ ልስላሴ';

  @override
  String get videoEditorEffectShapeCinemaBars => 'የአሞሌዎች ብዛት';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'የእጥፋቶች ብዛት';

  @override
  String get videoEditorEffectShapeFocusBlur => 'የብዥታ መጠን';

  @override
  String get videoEditorEffectShapeTvGlow => 'የፍካት መጠን';

  @override
  String get videoEditorEffectShapeCountdownWear => 'የፊልም እርጅና';

  @override
  String get videoEditorEffectShapeGlitchBlocks => 'የብሎክ ቅርጽ፣ ከካሬ እስከ ቁራጭ';

  @override
  String get videoEditorEffectShapePixelateSize => 'የፒክሰል መጠን';

  @override
  String get videoEditorEffectShapeShutterBlades => 'የምላጮች ብዛት';

  @override
  String get videoEditorEffectShapeBlindsSlats => 'የሳንቃዎች ብዛት';

  @override
  String get videoEditorEffectShapeInkDrops => 'የቀለም ጠብታዎች ብዛት';

  @override
  String get videoEditorEffectShapeZipperTeeth => 'የጥርሶች መጠን';

  @override
  String get videoEditorEffectShapeFogDensity => 'የእንፋሎት ውፍረት';

  @override
  String get videoEditorEffectShapeWipes => 'የመጥረጊያ ብዛት';

  @override
  String get videoEditorEffectShapeFlakeSize => 'የበረዶ ቅንጣት መጠን';

  @override
  String get videoEditorEffectShapeCoinSize => 'የሳንቲም መጠን';

  @override
  String get videoEditorEffectShapeBalloonSize => 'የፊኛ መጠን';

  @override
  String get videoEditorEffectShapeCloudSize => 'የደመና መጠን';

  @override
  String get videoEditorEffectShapePetalSize => 'የአበባ ቅጠል መጠን';

  @override
  String get videoEditorEffectFadeIn => 'ቀስ ብሎ መታየት';

  @override
  String get videoEditorEffectFadeOut => 'ቀስ ብሎ መጥፋት';

  @override
  String get videoEditorEffectCircleOpen => 'ክብ መክፈቻ';

  @override
  String get videoEditorEffectCircleClose => 'ክብ መዝጊያ';

  @override
  String get videoEditorEffectCinemaOpen => 'ሲኒማ መክፈቻ';

  @override
  String get videoEditorEffectCinemaClose => 'ሲኒማ መዝጊያ';

  @override
  String get videoEditorEffectCurtainOpen => 'መጋረጃ መክፈቻ';

  @override
  String get videoEditorEffectCurtainClose => 'መጋረጃ መዝጊያ';

  @override
  String get videoEditorEffectFocusIn => 'ወደ ጥርትነት';

  @override
  String get videoEditorEffectFocusOut => 'ወደ ብዥታ';

  @override
  String get videoEditorEffectTvOn => 'ቲቪ ማብራት';

  @override
  String get videoEditorEffectTvOff => 'ቲቪ ማጥፋት';

  @override
  String get videoEditorEffectCountdown => 'የኋሊት ቆጠራ';

  @override
  String get videoEditorEffectGlitchIn => 'ግሊች መግቢያ';

  @override
  String get videoEditorEffectGlitchOut => 'ግሊች መውጫ';

  @override
  String get videoEditorEffectPixelateIn => 'ፒክሰሌት መግቢያ';

  @override
  String get videoEditorEffectPixelateOut => 'ፒክሰሌት መውጫ';

  @override
  String get videoEditorEffectShutterOpen => 'ሸተር መክፈቻ';

  @override
  String get videoEditorEffectShutterClose => 'ሸተር መዝጊያ';

  @override
  String get videoEditorEffectBlindsOpen => 'ብላይንድስ መክፈቻ';

  @override
  String get videoEditorEffectBlindsClose => 'ብላይንድስ መዝጊያ';

  @override
  String get videoEditorEffectEyesOpen => 'ዓይን መክፈቻ';

  @override
  String get videoEditorEffectEyesClose => 'ዓይን መዝጊያ';

  @override
  String get videoEditorEffectInkIn => 'የቀለም መግቢያ';

  @override
  String get videoEditorEffectInkOut => 'የቀለም መውጫ';

  @override
  String get videoEditorEffectZipperOpen => 'ዚፕ መክፈቻ';

  @override
  String get videoEditorEffectZipperClose => 'ዚፕ መዝጊያ';

  @override
  String get videoEditorEffectBurnIn => 'የመቃጠል መግቢያ';

  @override
  String get videoEditorEffectBurnOut => 'የመቃጠል መውጫ';

  @override
  String get videoEditorEffectFoggyGlass => 'እንፋሎት የሸፈነው መስታወት';

  @override
  String get videoEditorEffectFoggedUp => 'መስታወት በእንፋሎት ሲሸፈን';

  @override
  String get videoEditorEffectSnowWiper => 'የበረዶ መጥረጊያ';

  @override
  String get videoEditorEffectSnowedIn => 'በበረዶ የተሸፈነ';

  @override
  String get videoEditorEffectDayNight => 'ቀንና ሌሊት';

  @override
  String get videoEditorEffectFourSeasons => 'አራቱ ወቅቶች';

  @override
  String get videoEditorEffectCube => 'ኩብ';

  @override
  String get videoEditorEffectBurningMotion => 'የሚነድ እንቅስቃሴ';

  @override
  String get videoEditorEffectEmojiMosaic => 'የኢሞጂ ሞዛይክ';

  @override
  String get videoEditorEffectSandDrawing => 'የአሸዋ ሥዕል';

  @override
  String get videoEditorEffectSnowCover => 'የበረዶ ሽፋን';

  @override
  String get videoEditorEffectSparkler => 'የብልጭታ ሻማ';

  @override
  String get videoEditorEffectGhosts => 'መናፍስት';

  @override
  String get videoEditorEffectEndlessZoom => 'ማለቂያ የሌለው ማጉላት';

  @override
  String get videoEditorEffectZoetrope => 'የሚዞር የምስል ከበሮ';

  @override
  String get videoEditorEffectDoodleNotebook => 'የስዕል ደብተር';

  @override
  String get videoEditorEffectHeartBokeh => 'የልብ ቦኬ';

  @override
  String get videoEditorEffectConfettiCannon => 'የኮንፈቲ መድፍ';

  @override
  String get videoEditorEffectScratchOff => 'ፍቆ መግለጥ';

  @override
  String get videoEditorEffectScratchCard => 'የሚፋቅ ካርድ';

  @override
  String get videoEditorEffectBalloonsAway => 'ፊኛዎች ሲወጡ';

  @override
  String get videoEditorEffectBalloonWall => 'የፊኛ ግድግዳ';

  @override
  String get videoEditorEffectCloudsPart => 'ደመና ሲገለጥ';

  @override
  String get videoEditorEffectCloudsClose => 'ደመና ሲዘጋ';

  @override
  String get videoEditorEffectPetalsAway => 'የሚበሩ የአበባ ቅጠሎች';

  @override
  String get videoEditorEffectRosePetals => 'የጽጌረዳ ቅጠሎች';

  @override
  String get videoEditorFilterCategoryNatural => 'ተፈጥሯዊ';

  @override
  String get videoEditorFilterCategoryVibrant => 'ደማቅ';

  @override
  String get videoEditorFilterCategoryWarm => 'ሞቃት';

  @override
  String get videoEditorFilterCategoryCool => 'ቀዝቃዛ';

  @override
  String get videoEditorFilterCategoryVintage => 'ቪንቴጅ';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'ጥቁር እና ነጭ';

  @override
  String get videoEditorFilterCategoryTints => 'ቀለሞች';

  @override
  String get videoEditorEffectSearchHint => 'ተፅዕኖዎችን ፈልግ';

  @override
  String get videoEditorEffectSearchNoResults =>
      'ምንም ተፅዕኖዎች አልተገኙም። ሌላ ቃል ሞክር።';

  @override
  String get videoEditorFilterSearchHint => 'ማጣሪያዎችን ፈልግ';

  @override
  String get videoEditorFilterSearchNoResults =>
      'ምንም ማጣሪያዎች አልተገኙም። ሌላ ቃል ሞክር።';

  @override
  String get videoEditorPickerSearchClose => 'ፍለጋን ዝጋ';

  @override
  String get videoEditorFilterSettingsOpen => 'የማጣሪያ ቅንብሮች';

  @override
  String get videoEditorFilterLightTitle => 'ብርሃን';

  @override
  String get videoEditorFilterLightReset => 'ብርሃንን ዳግም አስጀምር';

  @override
  String get videoEditorFilterColorReset => 'ቀለምን ዳግም አስጀምር';

  @override
  String get videoEditorFilterOverlayTitle => 'ተደራቢ';

  @override
  String get videoEditorFilterOverlayReset => 'ተደራቢን ዳግም አስጀምር';

  @override
  String get videoEditorFilterCastTitle => 'የቀለም ቅልም';

  @override
  String get videoEditorFilterCastReset => 'የቀለም ቅልምን ዳግም አስጀምር';

  @override
  String get videoEditorFilterBalanceTitle => 'የቀለም ሚዛን';

  @override
  String get videoEditorFilterBalanceReset => 'የቀለም ሚዛንን ዳግም አስጀምር';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => 'ብዛት';

  @override
  String get videoEditorDropsSizeLabel => 'መጠን';

  @override
  String get videoEditorDropsSpeedLabel => 'ፍጥነት';

  @override
  String get videoEditorDropsFrostLabel => 'ብዥታ';

  @override
  String get videoEditorDropsFringesLabel => 'የቀለም ጠርዞች';

  @override
  String get videoEditorDropsShuffle => 'አደባልቅ';

  @override
  String get videoEditorEffectsTimeReplaced =>
      'አንድ የጊዜ ኢፌክት ወይም ዳታሞሽ በአንድ ጊዜ። ሁለቱ አብረው ሲሆኑ ከኤክስፖርት በኋላ የተለየ ይመስላሉ፣ ስለዚህ ሌላውን እዚህ ተክተነዋል።';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      'አንድ የጊዜ ኢፌክት ወይም ዳታሞሽ በአንድ ጊዜ። ሁለቱ አብረው ሲሆኑ ከኤክስፖርት በኋላ የተለየ ይመስላሉ።';

  @override
  String get videoEditorEffectsOnBeat => 'ከምቱ ጋር';

  @override
  String get videoEditorEffectsOnBeatFinding => 'ምቱን በመፈለግ ላይ…';

  @override
  String get videoEditorEffectsOnBeatNoBeat => 'በዚህ ድምፅ ውስጥ ቋሚ ምት የለም';

  @override
  String get videoEditorEffectsOnBeatNoSound => 'ሙዚቃ ያክሉ ወይም የአንድ ክሊፕ ድምፅ ያብሩ';

  @override
  String get videoEditorEffectsFollowSound => 'ድምፁን ተከተል';

  @override
  String get videoEditorEffectsFollowSoundOff => 'ጠፍቷል';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'ሁሉም';

  @override
  String get videoEditorEffectsFollowSoundBass => 'ባስ';

  @override
  String get videoEditorEffectsFollowSoundMids => 'መካከለኛ';

  @override
  String get videoEditorEffectsFollowSoundHighs => 'ከፍተኛ';

  @override
  String get videoEditorEffectsFollowSoundListening => 'ድምፁን በማዳመጥ ላይ…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'ድምፁን ማንበብ አልተቻለም፣ ስለዚህ ውጤቱ እንደነበረ ይቆያል';

  @override
  String get videoEditorEffectSettingsOpen => 'የኢፌክት ቅንብሮች';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return 'ቅንብሮች፦ $effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds ሰ';
  }

  @override
  String get videoEditorEffectHitDuration => 'ቆይታ';

  @override
  String get videoEditorEffectHitRepeat => 'ድገም';

  @override
  String get videoEditorEffectHitOnce => 'አንድ ጊዜ፣ ኢፌክቱ በጊዜ መስመሩ ላይ በሚጀምርበት';

  @override
  String get videoEditorEffectHitInterval => 'ክፍተት';

  @override
  String get videoEditorEffectLookTitle => 'መልክ';

  @override
  String get videoEditorEffectHitHorizontal => 'አግድም ቦታ';

  @override
  String get videoEditorEffectHitVertical => 'ቁም ቦታ';

  @override
  String get videoEditorEffectHitReach => 'ስፋት';

  @override
  String get videoEditorEffectHitShake => 'መንቀጥቀጥ';

  @override
  String get videoEditorEffectHitPunch => 'የማጉላት ምት';

  @override
  String get videoEditorEffectLookReset => 'መልክን ዳግም አስጀምር';

  @override
  String get videoEditorEffectTimingTitle => 'ጊዜ አቆጣጠር';

  @override
  String get videoEditorEffectTimingReset => 'ጊዜ አቆጣጠርን ዳግም አስጀምር';

  @override
  String get videoEditorEffectMotionTitle => 'እንቅስቃሴ';

  @override
  String get videoEditorEffectMotionReset => 'እንቅስቃሴን ዳግም አስጀምር';

  @override
  String get videoEditorEffectSettingFocus => 'ትኩረት';

  @override
  String get videoEditorEffectSettingWidth => 'ስፋት';

  @override
  String get videoEditorEffectSettingDirection => 'አቅጣጫ';

  @override
  String get videoEditorEffectSettingHorizontal => 'አግድም';

  @override
  String get videoEditorEffectSettingVertical => 'ቁልቁል';

  @override
  String get videoEditorEffectSettingClockwise => 'በሰዓት አቅጣጫ';

  @override
  String get videoEditorEffectSettingAnticlockwise => 'ከሰዓት አቅጣጫ ተቃራኒ';

  @override
  String get videoEditorEffectSettingZoomIn => 'አቅርብ';

  @override
  String get videoEditorEffectSettingZoomOut => 'አርቅ';

  @override
  String get videoEditorEffectSettingSpacing => 'ክፍተት';

  @override
  String get videoEditorEffectSettingAngle => 'ማዕዘን';

  @override
  String get videoEditorEffectSettingHue => 'ቀለም ዓይነት';

  @override
  String get videoEditorEffectSettingLength => 'ርዝመት';

  @override
  String get videoEditorEffectSettingSensitivity => 'ስሜታዊነት';

  @override
  String get videoEditorEffectSettingPosition => 'ቦታ';

  @override
  String get videoEditorEffectSettingWind => 'ነፋስ';

  @override
  String get videoEditorEffectSettingDotSize => 'የነጥብ መጠን';

  @override
  String get videoEditorEffectSettingOutline => 'ዝርዝር መስመር';

  @override
  String get videoEditorEffectSettingDepth => 'ጥልቀት';

  @override
  String get videoEditorEffectSettingLevels => 'ደረጃዎች';

  @override
  String get videoEditorEffectSettingPixelSize => 'የፒክሰል መጠን';

  @override
  String get videoEditorEffectSettingOffset => 'ማፈንገጥ';

  @override
  String get videoEditorEffectSettingBrushSize => 'የብሩሽ መጠን';

  @override
  String get videoEditorEffectSettingDensity => 'ጥግግት';

  @override
  String get videoEditorEffectSettingGrain => 'ጥራጥሬ';

  @override
  String get videoEditorEffectSettingGrid => 'ፍርግርግ';

  @override
  String get videoEditorEffectSettingLayers => 'ንብርብሮች';

  @override
  String get videoEditorEffectSettingShadow => 'ጥላ';

  @override
  String get videoEditorEffectSettingFirstInk => 'የመጀመሪያ ቀለም';

  @override
  String get videoEditorEffectSettingSecondInk => 'ሁለተኛ ቀለም';

  @override
  String get videoEditorEffectSettingLeftLight => 'የግራ መብራት';

  @override
  String get videoEditorEffectSettingRightLight => 'የቀኝ መብራት';

  @override
  String get videoEditorEffectSettingColors => 'ቀለሞች';

  @override
  String get videoEditorEffectSettingOriginalColors => 'የመጀመሪያ';

  @override
  String get videoEditorEffectSettingSingleColor => 'አንድ ቀለም';

  @override
  String get videoEditorEffectSettingDelay => 'መዘግየት';

  @override
  String get videoEditorEffectSettingDown => 'ወደ ታች';

  @override
  String get videoEditorEffectSettingUp => 'ወደ ላይ';

  @override
  String get videoEditorEffectSettingRight => 'ወደ ቀኝ';

  @override
  String get videoEditorEffectSettingLeft => 'ወደ ግራ';

  @override
  String get videoEditorEffectSettingFrequency => 'ድግግሞሽ';

  @override
  String get videoEditorEffectSettingDistance => 'ርቀት';

  @override
  String get videoEditorEffectSettingScanlines => 'የፍተሻ መስመሮች';

  @override
  String get videoEditorEffectSettingGrainSize => 'የጥራጥሬ መጠን';

  @override
  String get videoEditorEffectSettingSepia => 'ሴፒያ';

  @override
  String get videoEditorEffectSettingFlicker => 'ብልጭታ';

  @override
  String get videoEditorEffectSettingGlow => 'ፍካት';

  @override
  String get videoEditorEffectSettingVignette => 'ጠርዝ ጨለማ';

  @override
  String get videoEditorEffectSettingTempo => 'ፍጥነት';

  @override
  String get videoEditorEffectSettingWavelength => 'የሞገድ ርዝመት';

  @override
  String get videoEditorEffectSettingRecLight => 'ብልጭ ድርግም የሚል REC';

  @override
  String get videoEditorEffectSettingDateStamp => 'የቀን ማህተም';

  @override
  String get videoEditorEffectSettingDate => 'ቀን';

  @override
  String get videoEditorEffectSettingDateFormat => 'ቅርጸት';

  @override
  String get videoEditorEffectSettingTime => 'ሰዓት';

  @override
  String get videoEditorEffectSettingLightShade => 'ፈዛዛ ቀለም';

  @override
  String get videoEditorEffectSettingDarkShade => 'ጥቁር ቀለም';

  @override
  String get videoEditorEffectSettingRange => 'ክልል';

  @override
  String get videoEditorEffectSettingSoftness => 'ልስላሴ';

  @override
  String get videoEditorEffectSettingShape => 'ቅርጽ';

  @override
  String get videoEditorEffectSettingLoop => 'ጥምዝ';

  @override
  String get videoEditorEffectSettingEmoji => 'ኢሞጂ';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'ተጨማሪ ኢሞጂዎች';

  @override
  String get videoEditorEffectSettingRoll => 'ማዘንበል';

  @override
  String get videoEditorEffectSettingStrength => 'ጥንካሬ';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect ከምቱ ጋር';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel => 'የማስተካከያ አርታዒን ክፈት';

  @override
  String get videoEditorTuneBrightness => 'ብሩህነት';

  @override
  String get videoEditorTuneContrast => 'ንፅፅር';

  @override
  String get videoEditorTuneSaturation => 'ሙሌት';

  @override
  String get videoEditorTuneExposure => 'ተጋላጭነት';

  @override
  String get videoEditorTuneHue => 'ቀለም';

  @override
  String get videoEditorTuneTemperature => 'ሙቀት';

  @override
  String get videoEditorTuneTint => 'ቲንት';

  @override
  String get videoEditorTuneFade => 'መደብዘዝ';

  @override
  String get videoEditorTuneHighlights => 'ብሩህ ክፍሎች';

  @override
  String get videoEditorTuneShadows => 'ጥላዎች';

  @override
  String get videoEditorTuneVibrance => 'ሕያውነት';

  @override
  String get videoEditorTuneSharpen => 'ጥርትነት';

  @override
  String get videoEditorTuneColor => 'ቀለማት';

  @override
  String get videoEditorTuneCurve => 'ኩርባ';

  @override
  String get videoEditorTuneLightness => 'ፈካነት';

  @override
  String get videoEditorTuneColorRed => 'ቀይ';

  @override
  String get videoEditorTuneColorOrange => 'ብርቱካናማ';

  @override
  String get videoEditorTuneColorYellow => 'ቢጫ';

  @override
  String get videoEditorTuneColorGreen => 'አረንጓዴ';

  @override
  String get videoEditorTuneColorAqua => 'ውሃ ሰማያዊ';

  @override
  String get videoEditorTuneColorBlue => 'ሰማያዊ';

  @override
  String get videoEditorTuneColorPurple => 'ሐምራዊ';

  @override
  String get videoEditorTuneColorMagenta => 'ማጀንታ';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => 'ጥቁሮች';

  @override
  String get videoEditorTuneCurveMidtones => 'መካከለኛ ቃናዎች';

  @override
  String get videoEditorTuneCurveWhites => 'ነጮች';

  @override
  String get videoEditorTuneChanged => 'ተቀይሯል';

  @override
  String get videoEditorAudioLabel => 'ኦዲዮ';

  @override
  String get videoEditorAddTitle => 'አክል';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'ቤተ መፃህፍት ክፈት';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'የድምጽ አርታዒን ክፈት';

  @override
  String get videoEditorCaptionsLabel => 'የግርጌ ጽሑፎች';

  @override
  String get videoEditorOpenCaptionsSemanticLabel => 'የግርጌ ጽሑፍ አርታዒን ክፈት';

  @override
  String get videoEditorCaptionsStyleTab => 'ቅጥ';

  @override
  String get videoEditorCaptionsCcOnly => 'CC ብቻ';

  @override
  String get videoEditorCaptionsCcOnlyHint =>
      'ተመልካቾች የግርጌ ጽሑፎቹን ማብራትና ማጥፋት ይችላሉ።';

  @override
  String get videoEditorCaptionsBurnedInHint =>
      'የግርጌ ጽሑፎቹ የቪዲዮው አካል ናቸው፣ ሁልጊዜም ይታያሉ።';

  @override
  String get videoEditorCaptionsCueStart => 'መጀመሪያ';

  @override
  String get videoEditorCaptionsCueEnd => 'መጨረሻ';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel => 'በቪዲዮው ውስጥ ያለ ቦታ';

  @override
  String get videoEditorCaptionsPresetCustom => 'ብጁ';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'ብጁ ቅጥ';

  @override
  String get videoEditorCaptionsCustomApply => 'ተግብር';

  @override
  String get videoEditorCaptionsCustomFont => 'ቅርጸ-ቁምፊ';

  @override
  String get videoEditorCaptionsCustomTextColor => 'የጽሑፍ ቀለም';

  @override
  String get videoEditorCaptionsCustomBackground => 'ዳራ';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => 'የዳራ ቀለም';

  @override
  String get videoEditorCaptionsCustomHighlightColor => 'የማድመቂያ ቀለም';

  @override
  String get videoEditorCaptionsCustomAnimation => 'እነማ';

  @override
  String get videoEditorCaptionsAnimationNone => 'የለም';

  @override
  String get videoEditorCaptionsAnimationFade => 'መደብዘዝ';

  @override
  String get videoEditorCaptionsAnimationPop => 'ፖፕ';

  @override
  String get videoEditorCaptionsAnimationSpring => 'ስፕሪንግ';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'ካራኦኬ';

  @override
  String get videoEditorCaptionsEditTitle => 'የግርጌ ጽሑፎች';

  @override
  String get videoEditorCaptionsGeneratingTitle => 'እያዳመጥን ነው…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle =>
      'ድምጽህን ወደ የግርጌ ጽሑፍ ሐሳቦች እየቀየርን ነው።';

  @override
  String get videoEditorCaptionsReadyAnnouncement => 'የግርጌ ጽሑፎቹ ዝግጁ ናቸው';

  @override
  String get videoEditorCaptionsNoSpeechTitle => 'ምንም ንግግር አልሰማንም';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle =>
      'አሁንም የግርጌ ጽሑፎቹን ራስህ መጻፍ ትችላለህ።';

  @override
  String get videoEditorCaptionsUnavailableTitle =>
      'በዚህ መሣሪያ ላይ የንግግር ማወቂያ አይገኝም';

  @override
  String get videoEditorCaptionsUnavailableSubtitle =>
      'የግርጌ ጽሑፎቹን ራስህ መጻፍ ትችላለህ።';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle => 'የንግግር ማወቂያ አልተፈቀደም';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      'በቅንብሮች ውስጥ አብራው ወይም የግርጌ ጽሑፎቹን ራስህ ጻፍ።';

  @override
  String get videoEditorCaptionsFailedTitle => 'ወደ ጽሑፍ መቀየሩ በዚህ ጊዜ አልሰራም';

  @override
  String get videoEditorCaptionsFailedSubtitle => 'የግርጌ ጽሑፎቹን ራስህ መጻፍ ትችላለህ።';

  @override
  String get videoEditorCaptionsStartEmptyButton => 'የግርጌ ጽሑፎቹን ራሴ እጽፋለሁ';

  @override
  String get videoEditorCaptionsAddCue => 'የግርጌ ጽሑፍ ጨምር';

  @override
  String get videoEditorCaptionsCueTextHint => 'የግርጌ ጽሑፍ';

  @override
  String get videoEditorCaptionsDeleteTrack => 'ሁሉንም የግርጌ ጽሑፎች አስወግድ';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle => 'የግርጌ ጽሑፎቹ ይወገዱ?';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'ሁሉም ጽሑፍ እና ጊዜዎች ይጠፋሉ።';

  @override
  String get videoEditorCaptionsCloseSemanticLabel => 'የግርጌ ጽሑፍ አርታዒን ዝጋ';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => 'የግርጌ ጽሑፎችን አረጋግጥ';

  @override
  String get videoEditorCaptionsPresetTitle => 'የግርጌ ጽሑፍ ቅጥ';

  @override
  String get videoEditorCaptionsPresetSaved => 'የተቀመጡ';

  @override
  String get videoEditorCaptionsSavedStylesTitle => 'የተቀመጡ ስታይሎች';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent => 'አሁን ያለውን ስታይል ያስቀምጡ';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'እስካሁን ምንም አልተቀመጠም። የራስዎን ስታይል ያዘጋጁ፣ እዚህ ያስቀምጡት እና በሚቀጥለው ቪዲዮዎ ያንኑ መልክ እንደገና ይጠቀሙ።';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed =>
      'የተቀመጡ ስታይሎችዎን መጫን አልተቻለም።';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'የስታይል ስም';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'ስታይል ያስቀምጡ';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => 'ያስቀምጡ';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle => 'ስታይል ዳግም ይሰይሙ';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => 'ዳግም ይሰይሙ';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return '“$name”ን ይሰረዝ?';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'ይህን ስታይል አስቀድመው የሚጠቀሙ የግርጌ ጽሑፎች መልካቸውን ይይዛሉ።';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return '$nameን ይተግብሩ';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return 'ለ $name ተጨማሪ አማራጮች';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return '$nameን ለማስተካከል ይጎትቱ';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return 'እንደ “$name” ተቀምጧል';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed => 'ስታይሉን ማስቀመጥ አልተቻለም።';

  @override
  String get videoEditorTitleStylesLabel => 'ስታይሎች';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel => 'ለዚህ ጽሑፍ የተቀመጡ ስታይሎች';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'እስካሁን ምንም አልተቀመጠም። ጽሑፍዎን በሚወዱት መንገድ ያስውቡት፣ እዚህ ያስቀምጡት እና በሚቀጥለው ቪዲዮዎ ያንኑ መልክ እንደገና ይጠቀሙ።';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'ይህን ስታይል አስቀድሞ የሚጠቀም ጽሑፍ መልኩን ይይዛል።';

  @override
  String get videoEditorEffectStylesTitle => 'የተፅዕኖ ስታይሎች';

  @override
  String get videoEditorEffectStylesReadyMade => 'የተዘጋጁ';

  @override
  String get videoEditorEffectStyleHomeVideo => 'የቤት ቪዲዮ';

  @override
  String get videoEditorEffectStyleSilentMovie => 'ድምፅ አልባ ፊልም';

  @override
  String get videoEditorEffectStyleDaydream => 'የቀን ህልም';

  @override
  String get videoEditorEffectStyleSummerEvening => 'የበጋ ምሽት';

  @override
  String get videoEditorEffectStyleClubNight => 'የክለብ ምሽት';

  @override
  String get videoEditorEffectStyleNeonRain => 'የኒዮን ዝናብ';

  @override
  String get videoEditorEffectStyleHauntedNight => 'አስፈሪ ምሽት';

  @override
  String get videoEditorEffectStyleComicAction => 'የኮሚክ አክሽን';

  @override
  String get videoEditorEffectStylesSaveCurrent => 'የዚህን ቪዲዮ ተፅዕኖዎች ያስቀምጡ';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'ስታይል መተግበር የዚህን ቪዲዮ ተፅዕኖዎች ይተካል። በመቀልበስ መመለስ ይችላሉ።';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'መጀመሪያ ለዚህ ቪዲዮ ተፅዕኖ ያክሉ፣ ከዚያ መልኩን እዚህ ያስቀምጡ።';

  @override
  String get videoEditorEffectStylesEmpty =>
      'እስካሁን ምንም አልተቀመጠም። የተፅዕኖዎችዎን ቅንብር እዚህ ያስቀምጡ እና ለሚቀጥለው ቪዲዮዎ በአንድ መንካት ያንኑ መልክ ይስጡ።';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'ይህን ስታይል አስቀድመው የሚጠቀሙ ቪዲዮዎች ተፅዕኖዎቻቸውን ይይዛሉ።';

  @override
  String get videoEditorCaptionsPresetClassic => 'ክላሲክ';

  @override
  String get videoEditorCaptionsPresetKaraoke => 'ካራኦኬ';

  @override
  String get videoEditorCaptionsPresetPop => 'ፖፕ';

  @override
  String get videoEditorCaptionsPresetZoom => 'Zoom';

  @override
  String get videoEditorCaptionsPresetSpring => 'ስፕሪንግ';

  @override
  String get videoEditorCaptionsPresetMono => 'ሞኖ';

  @override
  String get videoEditorCaptionsPresetHeadline => 'አርዕስት';

  @override
  String get videoEditorCaptionsPresetTypewriter => 'የጽሕፈት መኪና';

  @override
  String get videoEditorCaptionsPresetMarker => 'ማርከር';

  @override
  String get videoEditorCaptionsPresetScript => 'ካሊግራፊ';

  @override
  String get videoEditorCaptionsPresetRetro => 'ሬትሮ';

  @override
  String get videoEditorCaptionsPresetElegant => 'ቄንጠኛ';

  @override
  String get videoEditorCaptionsPresetBubble => 'አረፋ';

  @override
  String get videoEditorCaptionsPresetNeon => 'ኒዮን';

  @override
  String get videoEditorCaptionsPresetBold => 'ደማቅ';

  @override
  String get videoEditorCaptionsPresetDreamy => 'ህልማዊ';

  @override
  String get videoEditorCaptionsPresetOcean => 'ውቅያኖስ';

  @override
  String get videoEditorCaptionsPresetSunny => 'ፀሐያማ';

  @override
  String get videoEditorCaptionsPresetHandwritten => 'የእጅ ጽሑፍ';

  @override
  String get videoEditorCaptionsPresetSerif => 'ሴሪፍ';

  @override
  String get videoEditorCaptionsPresetStamp => 'ማህተም';

  @override
  String get videoEditorCaptionsPresetOutline => 'ጠርዝ';

  @override
  String get videoEditorCaptionsPresetSpotlight => 'ስፖትላይት';

  @override
  String get videoEditorCaptionsPresetHype => 'ሃይፕ';

  @override
  String get videoEditorCaptionsPresetMinimal => 'ቀላል';

  @override
  String get videoEditorCaptionsPresetHighlighter => 'ማድመቂያ';

  @override
  String get videoEditorCaptionsPresetGlow => 'ፍካት';

  @override
  String get videoEditorCaptionsPresetComic => 'ኮሚክ';

  @override
  String get videoEditorCaptionsPresetCandy => 'ከረሜላ';

  @override
  String get videoEditorCaptionsPresetArcade => 'አርኬድ';

  @override
  String get videoEditorCaptionsPresetCinema => 'ሲኒማ';

  @override
  String get videoEditorCaptionsPresetWordBox => 'የቃል ሳጥን';

  @override
  String get videoEditorCaptionsPresetWordPop => 'ብቅ የሚል ቃል';

  @override
  String get videoEditorCaptionsPresetSingAlong => 'አብረው ይዘምሩ';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'ቴሌፕሮምፕተር';

  @override
  String get videoEditorCaptionsPresetOneWord => 'አንድ ቃል';

  @override
  String get videoEditorCaptionsPresetTyping => 'ትየባ';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'የሲኒማ ቢጫ';

  @override
  String get videoEditorCaptionsPresetTerminal => 'ተርሚናል';

  @override
  String get videoEditorOpenTextSemanticLabel => 'የጽሑፍ አርታዒን ክፈት';

  @override
  String get videoEditorOpenDrawSemanticLabel => 'የስዕል አርታዒን ክፈት';

  @override
  String get videoEditorOpenBlurSemanticLabel =>
      'የቪዲዮውን ክፍል አደብዝዝ ወይም ፒክሰሌት አድርግ';

  @override
  String get videoEditorOpenFilterSemanticLabel => 'የማጣሪያ አርታዒን ክፈት';

  @override
  String get videoEditorOpenStickerSemanticLabel => 'ተለጣፊ አርታዒን ክፈት';

  @override
  String get videoEditorAudioVisualizerLabel => 'የድምፅ ምስላዊ';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      'ከድምፁ ጋር የሚንቀሳቀስ ምስላዊ ማከል';

  @override
  String get videoEditorAudioVisualizerColorLabel => 'የምስላዊው ቀለም';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'አሞሌዎች';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'መስታወት';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'ሞገድ';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'ክብ';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'ድምፅ';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'ብሎኮች';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'ብሎብ';

  @override
  String get videoEditorAudioVisualizerAdd => 'ምስላዊ ያክሉ';

  @override
  String get videoEditorAudioVisualizerDensityLabel => 'ጥግግት';

  @override
  String get videoEditorAudioVisualizerDensityFewer => 'ያነሰ';

  @override
  String get videoEditorAudioVisualizerDensityMore => 'ብዙ';

  @override
  String get videoEditorAudioVisualizerReactionLabel => 'ምላሽ';

  @override
  String get videoEditorAudioVisualizerReactionCalm => 'ረጋ ያለ';

  @override
  String get videoEditorAudioVisualizerReactionLively => 'ሕያው';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'የአሞሌ ስፋት';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => 'ቀጭን';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => 'ሰፊ';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'የናሙና ምት';

  @override
  String get videoEditorSaveDraftTitle => 'ረቂቅዎን ይቆጥቡ?';

  @override
  String get videoEditorSaveDraftSubtitle =>
      'አርትዖቶችዎን ለበለጠ ጊዜ ያቆዩት ወይም ያስወግዱዋቸው እና አርታዒውን ይተዉት።';

  @override
  String get videoEditorSaveDraftButton => 'ረቂቅ አስቀምጥ';

  @override
  String get videoEditorDiscardChangesButton => 'ለውጦችን አስወግድ';

  @override
  String get videoEditorKeepEditingButton => 'ማረምዎን ይቀጥሉ';

  @override
  String get videoEditorDeleteLayerDropZone => 'የንብርብር ጠብታ ዞን ሰርዝ';

  @override
  String get videoEditorReleaseToDeleteLayer => 'ንብርብር ለመሰረዝ ይልቀቁ';

  @override
  String get videoEditorDoneLabel => 'ተከናውኗል';

  @override
  String get videoEditorPlayPauseSemanticLabel => 'ቪዲዮን ያጫውቱ ወይም ለአፍታ ያቁሙ';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return 'የመክፈል ቦታው ልክ አይደለም። ሁለቱም ክሊፖች ቢያንስ ${minDurationMs}ms ርዝመት ሊኖራቸው ይገባል።';
  }

  @override
  String get videoEditorSaveSelectedClip => 'የተመረጠውን ቅንጥብ ያስቀምጡ';

  @override
  String get videoEditorSaveClip => 'ቅንጥብ ያስቀምጡ';

  @override
  String get videoEditorClipSavedSuccess => 'ክሊፕ ወደ ቤተ-መጽሐፍት ተቀምጧል';

  @override
  String get videoEditorClipSaveFailed => 'ቅንጥብ ማስቀመጥ አልተሳካም።';

  @override
  String get videoEditorColorPickerSemanticLabel => 'ቀለም መራጭ';

  @override
  String get videoEditorUndoSemanticLabel => 'ቀልብስ';

  @override
  String get videoEditorRedoSemanticLabel => 'ድገም';

  @override
  String get videoEditorTextColorSemanticLabel => 'የጽሑፍ ቀለም';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'የጽሑፍ አሰላለፍ';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'የጽሑፍ ዳራ';

  @override
  String get videoEditorTextDontWrap => 'ያለ መጠቅለል';

  @override
  String get videoEditorTextWrapAtEdges => 'በጠርዞች ላይ መጠቅለል';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'የጽሑፍ ቅጥ';

  @override
  String get videoEditorTextOutline => 'የጠርዝ መስመር';

  @override
  String get videoEditorTextOutlineThickness => 'የጠርዝ መስመር ውፍረት';

  @override
  String get videoEditorTextOutlineColor => 'የጠርዝ መስመር ቀለም';

  @override
  String get videoEditorTextShadow => 'ጥላ';

  @override
  String get videoEditorTextShadowStrength => 'የጥላ ጥንካሬ';

  @override
  String get videoEditorTextShadowColor => 'የጥላ ቀለም';

  @override
  String get videoEditorTextLook => 'ውጤት';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'አንጸባራቂ';

  @override
  String get videoEditorTextLookHollow => 'ባዶ';

  @override
  String get videoEditorTextLookChrome => 'ክሮም';

  @override
  String get videoEditorTextLookBreathe => 'እስትንፋስ';

  @override
  String get videoEditorTextLookEclipse => 'ግርዶሽ';

  @override
  String get videoEditorTextLookOnFire => 'በእሳት';

  @override
  String get videoEditorTextLookGold => 'ወርቅ';

  @override
  String get videoEditorTextLookFillUp => 'መሙላት';

  @override
  String get videoEditorTextLookDrip => 'ጠብታ';

  @override
  String get videoEditorTextLookPixel => 'ፒክሰል';

  @override
  String get videoEditorTextLookJelly => 'ጄሊ';

  @override
  String get videoEditorTextLookZoomTrail => 'የማጉላት ዱካ';

  @override
  String get videoEditorTextLookSnowedIn => 'በረዶ የለበሰ';

  @override
  String get videoEditorTextLookDancing => 'ዳንስ';

  @override
  String get videoEditorTextLookScramble => 'የተዘበራረቀ';

  @override
  String get videoEditorTextLookLava => 'ላቫ';

  @override
  String get videoEditorTextLookCodeRain => 'የኮድ ዝናብ';

  @override
  String get videoEditorTextLookSplitFlap => 'ተገልባጭ ሰሌዳ';

  @override
  String get videoEditorTextLookEarthquake => 'የመሬት መንቀጥቀጥ';

  @override
  String get videoEditorTextLookShatter => 'ስብርባሪ';

  @override
  String get videoEditorTextLookCoinFlip => 'ሳንቲም';

  @override
  String get videoEditorTextLookDomino => 'ዶሚኖ';

  @override
  String get videoEditorTextLookOnStrings => 'በክር ላይ';

  @override
  String get videoEditorTextLookRansomNote => 'የጋዜጣ ቁራጭ';

  @override
  String get videoEditorTextLookMagnifier => 'ማጉያ መነጽር';

  @override
  String get videoEditorTextLookLeopard => 'ነብር';

  @override
  String get videoEditorTextLookDiscoBall => 'ዲስኮ ኳስ';

  @override
  String get videoEditorTextLookSprayPaint => 'የሚረጭ ቀለም';

  @override
  String get videoEditorTextLookSynthwave => 'ሲንዝዌቭ';

  @override
  String get videoEditorTextLookTumble => 'መውደቅ';

  @override
  String get videoEditorTextLookBlownAway => 'በነፋስ';

  @override
  String get videoEditorTextLookGooglyEyes => 'ተንከባላይ ዓይኖች';

  @override
  String get videoEditorTextLookLittleLegs => 'ትንንሽ እግሮች';

  @override
  String get videoEditorTextLookRedacted => 'የተሸፈነ';

  @override
  String get videoEditorTextLookClouds => 'ደመና';

  @override
  String get videoEditorTextLookWordTiles => 'የፊደል ሰሌዳዎች';

  @override
  String get videoEditorTextLookSparkler => 'የብልጭታ ዘንግ';

  @override
  String get videoEditorTextLookContourLines => 'የከፍታ መስመሮች';

  @override
  String get videoEditorTextLookSlotMachine => 'ስሎት ማሽን';

  @override
  String get videoEditorTextLookPopcorn => 'ፈንድሻ';

  @override
  String get videoEditorTextLookWhirlwind => 'አውሎ ነፋስ';

  @override
  String get videoEditorTextLookParachutes => 'ፓራሹቶች';

  @override
  String get videoEditorTextLookStrength => 'የውጤት ጥንካሬ';

  @override
  String get videoEditorTextLineHeight => 'የመስመር ቁመት';

  @override
  String get videoEditorTextLetterSpacing => 'የፊደል ክፍተት';

  @override
  String get videoEditorTextBold => 'ደማቅ';

  @override
  String get videoEditorTextItalic => 'ሰያፍ';

  @override
  String get videoEditorTextUnderline => 'ከስር ማስመር';

  @override
  String get videoEditorTextStrikethrough => 'በመሃል ማስመር';

  @override
  String get videoEditorTextUppercase => 'ሁሉም በትልቅ ፊደል';

  @override
  String get videoEditorTextCurve => 'ጥምዝ';

  @override
  String get videoEditorTextStyleFormat => 'ቅርጸት';

  @override
  String get videoEditorTextThickness => 'ውፍረት';

  @override
  String get videoEditorTextStrength => 'ጥንካሬ';

  @override
  String get videoEditorTextStyleInUse => 'በጥቅም ላይ';

  @override
  String get videoEditorTextFillSolid => 'ነጠላ ቀለም';

  @override
  String get videoEditorTextFillGradient => 'ግራዲየንት';

  @override
  String get videoEditorTextGradientPresets => 'ዝግጁ ቅንብሮች';

  @override
  String get videoEditorTextGradientColors => 'ቀለሞች';

  @override
  String get videoEditorTextGradientAddColor => 'ቀለም ያክሉ';

  @override
  String get videoEditorTextGradientRemoveColor => 'የመጨረሻውን ቀለም ያስወግዱ';

  @override
  String get videoEditorTextGradientSunset => 'ጀንበር ስትጠልቅ';

  @override
  String get videoEditorTextGradientOcean => 'ውቅያኖስ';

  @override
  String get videoEditorTextGradientRainbow => 'ቀስተ ደመና';

  @override
  String get videoEditorTextGradientMint => 'ናና';

  @override
  String get videoEditorTextGradientCandy => 'ከረሜላ';

  @override
  String get videoEditorTextGradientAurora => 'የዋልታ ብርሃን';

  @override
  String get videoEditorTextGradientLeftToRight => 'ከግራ ወደ ቀኝ';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight => 'ከላይ ግራ ወደ ታች ቀኝ';

  @override
  String get videoEditorTextGradientTopToBottom => 'ከላይ ወደ ታች';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft => 'ከላይ ቀኝ ወደ ታች ግራ';

  @override
  String get videoEditorTextGradientRightToLeft => 'ከቀኝ ወደ ግራ';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft => 'ከታች ቀኝ ወደ ላይ ግራ';

  @override
  String get videoEditorTextGradientBottomToTop => 'ከታች ወደ ላይ';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight => 'ከታች ግራ ወደ ላይ ቀኝ';

  @override
  String get videoEditorFontSemanticLabel => 'ቅርጸ-ቁምፊ';

  @override
  String get videoEditorFontCategorySans => 'ሳንስ ሰሪፍ';

  @override
  String get videoEditorFontCategoryHeadline => 'ርዕሶች';

  @override
  String get videoEditorFontCategoryScript => 'የእጅ ጽሑፍ';

  @override
  String get videoEditorFontCategorySerif => 'ሰሪፍ';

  @override
  String get videoEditorFontCategoryEffect => 'ጠርዝ እና ውጤቶች';

  @override
  String get videoEditorFontCategoryMono => 'ሞኖ እና ቴክ';

  @override
  String get videoEditorFontCategoryThemed => 'ጭብጥ ያላቸው';

  @override
  String get videoEditorFontCategoryOtherScripts => 'ሌሎች የአጻጻፍ ሥርዓቶች';

  @override
  String get videoEditorStickerCategoryParty => 'ፓርቲ እና ሙዚቃ';

  @override
  String get videoEditorStickerCategoryHands => 'እጆች እና ፊቶች';

  @override
  String get videoEditorStickerCategoryRetro => 'ሬትሮ እና ቴክኖሎጂ';

  @override
  String get videoEditorStickerCategoryTravel => 'ስፖርት እና ጉዞ';

  @override
  String get videoEditorStickerCategorySigns => 'የመንገድ ምልክቶች';

  @override
  String get videoEditorStickerCategoryEveryday => 'ዕለታዊ እና ውበት';

  @override
  String get videoEditorNoStickersFound => 'ምንም ተለጣፊዎች አልተገኙም።';

  @override
  String get videoEditorNoStickersAvailable => 'ምንም ተለጣፊዎች አይገኙም።';

  @override
  String get videoEditorFailedLoadStickers => 'ተለጣፊዎችን መጫን አልተሳካም።';

  @override
  String get videoEditorVoiceOverLabel => 'የድምፅ ትረካ';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return 'ቅረጻ $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel => 'የድምፅ ትረካ ቅዳ';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel => 'ቅረጻ ጀምር';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => 'ቅረጻ አቁም';

  @override
  String get videoEditorVoiceOverHint => 'ለመቅዳት ንካ። የፈለግከውን ያህል ቅረጻዎች አክል።';

  @override
  String get videoEditorCensorHint => 'መደበቅ በምትፈልገው ላይ ጎትት።';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ቅረጻዎች',
      one: '$count ቅረጻ',
      zero: 'እስካሁን ቅረጻ የለም',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => 'የመጨረሻውን ቅረጻ ሰርዝ';

  @override
  String get videoEditorVoiceOverPermissionTitle => 'የማይክሮፎን መዳረሻ ያስፈልጋል';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'የድምፅ ትረካ ለመቅዳት የማይክሮፎን መዳረሻ ፍቀድ።';

  @override
  String get videoEditorVoiceOverOpenSettings => 'ቅንብሮችን ክፈት';

  @override
  String get videoEditorVoiceOverRecordingStarted => 'ቅረጻ ተጀመረ';

  @override
  String get videoEditorVoiceOverRecordingSaved => 'ቅረጻ ተቀምጧል';

  @override
  String get videoEditorVoiceOverTooLong => 'ቅረጻው ከቪዲዮዎ ይረዝማል';

  @override
  String get videoEditorPlaySemanticLabel => 'ይጫወቱ';

  @override
  String get videoEditorPauseSemanticLabel => 'ለአፍታ አቁም';

  @override
  String get videoEditorVolumeSemanticLabel => 'ድምጽ አስተካክል';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return 'ድምጽ $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => 'ለማስተካከል ያንሸራትቱ';

  @override
  String get videoEditorDetachLabel => 'ነጥል';

  @override
  String get videoEditorDetachSemanticLabel => 'የተመረጠውን ቅንጥብ ከጊዜ መስመሩ ይንጠሉ';

  @override
  String get videoEditorDetachTitle => 'ቅንጥብ መንጠል';

  @override
  String get videoEditorDetachDescription =>
      'ቅንጥቡ ወደ ሸራው ይሄዳል፣ እዚያም የፈለጉበት ቦታ ማስቀመጥ ይችላሉ። በጊዜ መስመሩ ላይ ቦታውን ማን ይይዘዋል?';

  @override
  String get videoEditorDetachReplaceRemove => 'ምንም';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'ክፍተቱን ይዝጉ – ከዚያ በኋላ ያለው ሁሉ ቀድሞ ይጀምራል።';

  @override
  String get videoEditorDetachReplaceColor => 'ቀለም';

  @override
  String get videoEditorDetachReplaceColorDetail =>
      'ቅንጥቡ በሄደበት ያህል ጊዜ አንድ ሙሉ ቀለም ይይዛል።';

  @override
  String get videoEditorDetachReplaceImage => 'ፎቶ';

  @override
  String get videoEditorDetachReplaceImageDetail => 'ቦታውን የሚይዝ ፎቶ ያንሱ።';

  @override
  String get videoEditorDetachedClipLabel => 'የተነጠለ ቅንጥብ';

  @override
  String get videoEditorDetachProgressLabel => 'ቅንጥብዎ እየተለየ ነው…';

  @override
  String get videoEditorDetachFailed =>
      'ያንን ቅንጥብ መንጠል አልተቻለም። የጊዜ መስመርዎ ሳይለወጥ ይቆያል።';

  @override
  String get videoEditorFreezeFrameLabel => 'አቁም';

  @override
  String get videoEditorFreezeFrameSemanticLabel => 'በመጫወቻ ቦታው ላይ ያለውን ፍሬም አቁም';

  @override
  String get videoEditorFreezeFrameProgressLabel => 'ፍሬሙ እየቆመ ነው…';

  @override
  String get videoEditorFreezeFrameFailed =>
      'ያንን ፍሬም ማቆም አልተቻለም። የጊዜ መስመርዎ ሳይለወጥ ይቆያል።';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'ፍሬም ለማቆም የመጫወቻ ቦታውን ወደ ተመረጠው ቅንጥብ ያንቀሳቅሱ።';

  @override
  String get videoEditorDetachImagePickFailed => 'ያንን ፎቶ መጫን አልተቻለም።';

  @override
  String get videoEditorReattachLabel => 'ወደ ጊዜ መስመር';

  @override
  String get videoEditorReattachSemanticLabel => 'የተመረጠውን ቅንጥብ ወደ ጊዜ መስመሩ መመለስ';

  @override
  String get videoEditorBackdropLabel => 'ዳራ';

  @override
  String get videoEditorBackdropSemanticLabel => 'ይህን ቦታ የያዘውን ዳራ ይቀይሩ';

  @override
  String get videoEditorBackdropTitle => 'ዳራ ይቀይሩ';

  @override
  String get videoEditorBackdropDescription =>
      'ይህ ቦታ የነጠሉት ቅንጥብ በሄደበት ያህል ጊዜ አንድ ቋሚ ምስል ይይዛል። ምን ያሳይ?';

  @override
  String get videoEditorBackdropColorDetail =>
      'አንድ ሙሉ ቀለም ይምረጡ፣ ወይም አሁን ያለውን ያስተካክሉ።';

  @override
  String get videoEditorBackdropImageDetail => 'ቦታውን የሚይዝ አዲስ ፎቶ ያንሱ።';

  @override
  String get videoEditorBackdropProgressLabel => 'ዳራው እየተቀየረ ነው…';

  @override
  String get videoEditorBackdropFailed =>
      'ያንን ዳራ መቀየር አልተቻለም። ቦታው የቀድሞውን ይዞ ይቆያል።';

  @override
  String get videoEditorChromaKeyLabel => 'የቀለም ጭንብል';

  @override
  String get videoEditorChromaKeyTitle => 'የቀለም ጭንብል';

  @override
  String get videoEditorChromaKeySemanticLabel => 'ለዚህ ቅንጥብ የቀለም ጭንብል ማዘጋጀት';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel => 'የቀለም ጭንብል ለውጦችን መተው';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel => 'የቀለም ጭንብሉን መተግበር';

  @override
  String get videoEditorOpacityLabel => 'ታይነት';

  @override
  String get videoEditorOpacitySemanticLabel =>
      'የተመረጠው ንብርብር ምን ያህል እንደሚታይ ማዘጋጀት';

  @override
  String get videoEditorBlendLabel => 'መቀላቀል';

  @override
  String get videoEditorBlendSemanticLabel =>
      'የተመረጠውን ንብርብር ከስሩ ካለው ቪዲዮ ጋር ማቀላቀል';

  @override
  String get videoEditorBlendModeNormal => 'መደበኛ';

  @override
  String get videoEditorBlendModeMultiply => 'ማባዛት';

  @override
  String get videoEditorBlendModeScreen => 'ስክሪን';

  @override
  String get videoEditorBlendModeOverlay => 'ተደራቢ';

  @override
  String get videoEditorBlendModeSoftLight => 'ለስላሳ ብርሃን';

  @override
  String get videoEditorBlendModeDarken => 'ማጨለም';

  @override
  String get videoEditorBlendModeLighten => 'ማቅለል';

  @override
  String get videoEditorBlendModeAdd => 'መደመር';

  @override
  String get videoEditorBlendModeDifference => 'ልዩነት';

  @override
  String get videoEditorShapeMaskLabel => 'የቅርጽ ጭንብል';

  @override
  String get videoEditorShapeMaskSemanticLabel => 'የተመረጠውን ንጥል በቅርጽ ውስጥ ያሳዩ';

  @override
  String get videoEditorShapeMaskHint =>
      'ቅርጹን ለማንቀሳቀስ ይጎትቱ። መጠኑን ለመቀየር ወይም ለማዞር በሁለት ጣቶች ይቆንጥጡ፣ ወይም ለመዘርጋት መያዣውን ይጎትቱ።';

  @override
  String get videoEditorShapeMaskNone => 'ምንም';

  @override
  String get videoEditorShapeMaskCustom => 'ብጁ';

  @override
  String get videoEditorShapeMaskDrawHint => 'ነጥቦችን ለማስቀመጥ በአካባቢው ዙሪያ ይንኩ።';

  @override
  String get videoEditorShapeMaskCloseHint => 'ቅርጹን ለመዝጋት የመጀመሪያውን ነጥብ ይንኩ።';

  @override
  String get videoEditorShapeMaskPointsHint =>
      'ነጥብን ለማንቀሳቀስ ይጎትቱት። ነጥብ ለመጨመር ትንሹን ክብ ይጎትቱ።';

  @override
  String get videoEditorShapeMaskDeletePoint => 'ነጥብ ሰርዝ';

  @override
  String get videoEditorShapeMaskCircle => 'ክብ';

  @override
  String get videoEditorShapeMaskRectangle => 'አራት ማዕዘን';

  @override
  String get videoEditorShapeMaskHeart => 'ልብ';

  @override
  String get videoEditorShapeMaskStar => 'ኮከብ';

  @override
  String get videoEditorShapeMaskTriangle => 'ሦስት ማዕዘን';

  @override
  String get videoEditorShapeMaskDiamond => 'አልማዝ';

  @override
  String get videoEditorShapeMaskHexagon => 'ስድስት ማዕዘን';

  @override
  String get videoEditorShapeMaskSpeechBubble => 'የንግግር አረፋ';

  @override
  String get videoEditorShapeMaskLinear => 'መስመራዊ';

  @override
  String get videoEditorShapeMaskInvert => 'መገልበጥ';

  @override
  String get videoEditorShapeMaskSoftnessLabel => 'ልስላሴ';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'ሹል';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'ለስላሳ';

  @override
  String get videoEditorShapeMaskCornersLabel => 'ማዕዘኖች';

  @override
  String get videoEditorShapeMaskCornersSquare => 'ካሬ';

  @override
  String get videoEditorShapeMaskCornersRound => 'የተጠጋጋ';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'ቁልፍ ፍሬም ያክሉ፣ የመጫወቻ ቦታውን ያንቀሳቅሱ፣ ከዚያ ቅርጹን ለማንቀሳቀስ፣ መጠኑን ለመቀየር፣ ለማሽከርከር ወይም ለማለስለስ ጭንብሉን እንደገና ይክፈቱ። ቅርጹ ከቁልፍ ፍሬም ወደ ቁልፍ ፍሬም ይንሸራተታል።';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel =>
      'የቅርጽ ጭንብሉን ቁልፍ ፍሬሞች ማስተካከያ';

  @override
  String get videoEditorShapeMaskBackgroundLabel => 'ዳራ';

  @override
  String get videoEditorChromaKeyAutoDetect => 'በራስ-ሰር ለይ';

  @override
  String get videoEditorChromaKeyPresetGreen => 'አረንጓዴ';

  @override
  String get videoEditorChromaKeyPresetBlue => 'ሰማያዊ';

  @override
  String get videoEditorChromaKeyScreenColorLabel => 'የሚወገደው ቀለም';

  @override
  String get videoEditorChromaKeyAmountLabel => 'መጠን';

  @override
  String get videoEditorChromaKeyAmountHint => 'ከሚወገደው ቀለም ምን ያህል እንደሚጠፋ';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'ለስላሳ ጠርዝ';

  @override
  String get videoEditorChromaKeyEdgeHint => 'ፀጉር እንዳይሸበሸብ መቁረጡን ያለሰልሳል';

  @override
  String get videoEditorChromaKeySpillLabel => 'ቅልሙን ያስወግዱ';

  @override
  String get videoEditorChromaKeySpillHint => 'የሚወገደውን ቀለም ቅልም ከሰውዬው ላይ ያነሳል';

  @override
  String get videoEditorChromaKeyFineTune => 'ጥሩ ማስተካከያ';

  @override
  String get videoEditorChromaKeyBackgroundLabel => 'በዚህ ተካ';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'ምንም';

  @override
  String get videoEditorChromaKeyBackgroundBlack => 'ጥቁር';

  @override
  String get videoEditorChromaKeyBackgroundColor => 'ቀለም';

  @override
  String get videoEditorChromaKeyBackgroundImage => 'ፎቶ';

  @override
  String get videoEditorChromaKeyBackgroundVideo => 'ቅንጥብ';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      'ከቅንጥቡ ጀርባ ያለው ነገር በውስጡ ይታያል።';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      'ዳራዎን መቀየር ይፈልጋሉ? ደማቅ ቀለም ወይም በእኩል የበራ ነጭ ግድግዳ ይሰራል፤ ሙሉ ፍሬሙን እስከሸፈነና እርስዎ እስካልለበሱት ድረስ።';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      'በፍሬሙ ጠርዞች ዙሪያ አንድ ወጥ ቀለም አልተገኘም። በምትኩ ቀለሙን በእጅ ይምረጡ።';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'ቅንጥቡን ለማንበብ ብዙ ጊዜ ወስዷል። «በራስ-ሰር ለይ»ን እንደገና ይሞክሩ፣ ወይም ቀለሙን በእጅ ይምረጡ።';

  @override
  String get videoEditorChromaKeyTapToPick => 'ሊያስወግዱት የሚፈልጉትን ቀለም ይንኩ';

  @override
  String get videoEditorChromaKeyDetecting => 'የሚወገደውን ቀለም በመፈለግ ላይ…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'ቅንጥብ ምረጥ';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'ቤተ-መጻሕፍትህ ባዶ ነው። መጀመሪያ ቅንጥብ አስቀምጥ፣ ከዚያ እንደ ዳራ ተጠቀምበት።';

  @override
  String get videoEditorChromaKeyImagePickFailed => 'ያንን ምስል መጫን አልተቻለም።';

  @override
  String get videoEditorChromaKeyRemove => 'የቀለም ጭንብሉን ማስወገድ';

  @override
  String get videoEditorChromaKeyFailed =>
      'የቀለም ጭንብሉን መተግበር አልተቻለም። ቅንጥብዎ ሳይለወጥ ይቆያል።';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'የቀለም ጭንብሉን ማስወገድ አልተቻለም። ቅንጥብዎ ሳይለወጥ ይቆያል።';

  @override
  String get videoEditorChromaKeyApplying => 'የቀለም ጭንብል እየተተገበረ ነው…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'ይህ መሣሪያ ቀጥታ ቅድመ-እይታን ማሳየት አይችልም። ቅንብሮችህ ግን ወደ ውጭ ሲወጣ ይሠራሉ።';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'ቅንጥብ $index';
  }

  @override
  String get videoEditorDeleteLabel => 'ሰርዝ';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel => 'የተመረጠውን ንጥል ሰርዝ';

  @override
  String get videoEditorStopMotionFramesPerImageLabel => 'በአንድ ምስል ፍሬሞች';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ፍሬሞች',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => 'ፍሬሞች';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    return 'በአንድ ምስል $count ፍሬሞች';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'የስቶፕ-ሞሽን ፍሬም $position ከ$total';
  }

  @override
  String get videoEditorEditLabel => 'አርትዕ';

  @override
  String get videoEditorEditSelectedItemSemanticLabel => 'የተመረጠውን ንጥል ያርትዑ';

  @override
  String get videoEditorDuplicateLabel => 'ማባዛት።';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel => 'የተመረጠውን ንጥል ያባዛ';

  @override
  String get videoEditorCombineLabel => 'አዋህድ';

  @override
  String get videoEditorSeparateLabel => 'ለያይ';

  @override
  String get videoEditorSeparateDrawingSemanticLabel => 'ስዕሉን ወደ መስመሮቹ ለያይ';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      'የተመረጡ ስዕሎችን ወደ አንድ ንብርብር አዋህድ';

  @override
  String get videoEditorSplitLabel => 'ተከፈለ';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel => 'የተመረጠውን ቅንጥብ ክፈል።';

  @override
  String get videoEditorExtractAudioLabel => 'ኦዲዮ ያውጡ';

  @override
  String get videoEditorClipAudioTitle => 'ክሊፕ ኦዲዮ';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'ከቅንጥብ ኦዲዮ ያውጡ እና ኦሪጅናሉን ያጥፉ';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      'ድምፅ ማዎጣት አልተቻለም፤ ቅንጥቡ በሀገር ዉስጥ አይገኝም።';

  @override
  String get videoEditorExtractAudioFailed => 'ድምፅ ማዎጣት አልተቻለም። እንደገና ሞክር።';

  @override
  String get videoEditorSpeedLabel => 'ፍጥነት';

  @override
  String get videoEditorSetClipSpeedSemanticLabel =>
      'ለተመረጠው ክሊፕ የማጫወቻ ፍጥነት ያዘጋጁ';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel =>
      'ለተመረጠው ድምጽ የማጫወቻ ፍጥነት ያዘጋጁ';

  @override
  String get videoEditorReverseLabel => 'ወደ ኋላ';

  @override
  String get videoEditorReverseClipSemanticLabel =>
      'ለተመረጠው ክሊፕ የኋላ ወደ ፊት ማጫወቻ ቀይር';

  @override
  String get videoEditorReverseProgressLabel =>
      'አንድ ትንሽ ቆይ፣ ክሊፕዎን ወደ ኋላ እየቀየርን ነው';

  @override
  String get videoEditorTransformLabel => 'መለወጥ';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      'የተመረጠውን ክሊፕ ይከርክሙ፣ ያሽከርክሩ ወይም ይገልብጡ';

  @override
  String get videoEditorTransformProgressLabel => 'አንድ አፍታ፣ ክሊፕዎን እያስተካከልን ነው';

  @override
  String get videoEditorTransformFailed => 'ክሊፑን መለወጥ አልተቻለም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get videoEditorTransformNoLocalFile => 'መለወጥ አይቻልም፦ ክሊፑ በአካባቢው አይገኝም።';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      'የተመረጠውን ፍሬም ቁረጥ፣ አሽከርክር ወይም ገልብጥ';

  @override
  String get videoEditorTransformFrameProgressLabel =>
      'ትንሽ ይቆዩ፣ ፍሬምዎን እየለወጥን ነው';

  @override
  String get videoEditorTransformFrameFailed =>
      'ፍሬሙን መለወጥ አልተቻለም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get videoEditorTransformRotateLabel => 'አሽከርክር';

  @override
  String get videoEditorTransformFlipLabel => 'ግልብጥ';

  @override
  String get videoEditorTransformResetLabel => 'ዳግም አስጀምር';

  @override
  String get videoEditorTransformApplySemanticLabel => 'ለውጥን ተግብር';

  @override
  String get videoEditorTransformCancelSemanticLabel => 'ለውጥን ሰርዝ';

  @override
  String get videoEditorTransformPlayLabel => 'አጫውት';

  @override
  String get videoEditorTransformPauseLabel => 'ለአፍታ አቁም';

  @override
  String get videoEditorReverseNoLocalFile =>
      'ወደ ኋላ መቀየር አልተቻለም፤ ቅንጥቡ በሀገር ዉስጥ አይገኝም።';

  @override
  String get videoEditorReverseFailed => 'ቅንጥቡን ወደ ኋላ መቀየር አልተቻለም። እንደገና ሞክር።';

  @override
  String get videoEditorBoomerangLabel => 'ቡሜራንግ';

  @override
  String get videoEditorBoomerangClipSemanticLabel =>
      'ለተመረጠው ክሊፕ ቡሜራንግ ማብራት ወይም ማጥፋት';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      'የተመረጡ ክሊፖችን ወደ አንድ ቡሜራንግ መቀየር';

  @override
  String get videoEditorBoomerangProgressLabel =>
      'አንድ ትንሽ ይቆዩ፣ ቡሜራንግዎን እየሠራን ነው';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'ቡሜራንግ ቀረጻውን ሁለት ጊዜ ያጫውታል። በመጀመሪያ ወደ $seconds ሰ ወይም ከዚያ በታች ይቁረጡት።';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'ቡሜራንግ መሥራት አልተቻለም፤ ቅንጥቡ በሀገር ዉስጥ አይገኝም።';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      'የመጀመሪያው ቀረጻ ስለጠፋ ይህ ክሊፕ ቡሜራንግ ሆኖ ይቆያል።';

  @override
  String get videoEditorBoomerangFailed =>
      'ቡሜራንግ መሥራት አልተቻለም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get videoEditorStabilizeLabel => 'ማረጋጋት';

  @override
  String get videoEditorStabilizeSemanticLabel =>
      'ለተመረጠው ክሊፕ ማረጋጊያን ያብሩ ወይም ያጥፉ';

  @override
  String get videoEditorStabilizeProgressLabel =>
      'አንድ ትንሽ ይቆዩ፣ ክሊፕዎን እያረጋጋን ነው';

  @override
  String get videoEditorStabilizeZoomHint => 'ቀረጻውን ለማረጋጋት ምስሉን በትንሹ ያቀርባል።';

  @override
  String get videoEditorUnstabilizeProgressLabel =>
      'አንድ ትንሽ ይቆዩ፣ የመጀመሪያውን እየመለስን ነው';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      'ማረጋጋት አልተቻለም፤ ክሊፑ በመሣሪያው ላይ አይገኝም።';

  @override
  String get videoEditorStabilizeFailed =>
      'ክሊፑን ማረጋጋት አልተቻለም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      'የመጀመሪያው ቀረጻ ስለጠፋ ይህ ክሊፕ እንደተረጋጋ ይቆያል።';

  @override
  String get videoEditorUnstabilizeFailed =>
      'ማረጋጋትን ማጥፋት አልተቻለም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get videoEditorSpeedSheetTitle => 'የክሊፕ ፍጥነት';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'የድምጽ ፍጥነት';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return 'ፍጥነት $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => 'ቋሚ';

  @override
  String get videoEditorSpeedModeCurve => 'ኩርባ';

  @override
  String get videoEditorSpeedSmoothTitle => 'ለስላሳ ዝግታ';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'ዝግ ያለው እንቅስቃሴ እንዲፈስ ፍሬሞችን ያዋህዳል። ፈጣን እንቅስቃሴ ጥላ ሊተው ይችላል።';

  @override
  String get videoEditorSpeedSmoothUnavailable => 'ክሊፑ ከ1× በታች ሲዘገይ ይሰራል።';

  @override
  String get videoEditorSpeedCurveCustom => 'ብጁ';

  @override
  String get videoEditorSpeedCurveMontage => 'ሞንታዥ';

  @override
  String get videoEditorSpeedCurveHero => 'ጀግና';

  @override
  String get videoEditorSpeedCurveBullet => 'ቡሌት ታይም';

  @override
  String get videoEditorSpeedCurveFlashIn => 'ፈጣን መግቢያ';

  @override
  String get videoEditorSpeedCurveFlashOut => 'ፈጣን መውጫ';

  @override
  String get videoEditorSpeedCurveHint => 'ለማፍጠን ነጥብን ወደ ላይ፣ ለማዘግየት ወደ ታች ይጎትቱ';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return 'የፍጥነት ነጥብ $index ከ$total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return 'ለ$seconds ሰከንድ ይጫወታል';
  }

  @override
  String get videoEditorFadeLabel => 'ፌድ';

  @override
  String get videoEditorFadeSoundSemanticLabel =>
      'ለተመረጠው ድምጽ ቀስ ብሎ መግባትና መውጣት ያዘጋጁ';

  @override
  String get videoEditorFadeEffectSemanticLabel =>
      'ለተመረጠው ኢፌክት ቀስ ብሎ መግባትና መውጣት ያዘጋጁ';

  @override
  String get videoEditorFadeSheetTitle => 'ቀስ ብሎ መግባትና መውጣት';

  @override
  String get videoEditorFadeInLabel => 'ቀስ ብሎ መግባት';

  @override
  String get videoEditorFadeOutLabel => 'ቀስ ብሎ መውጣት';

  @override
  String get videoEditorDuckingLabel => 'ድምፅ ማሳነስ';

  @override
  String get videoEditorDuckingSemanticLabel => 'አንድ ሰው ሲናገር የተመረጠውን ድምፅ ይቀንሱ';

  @override
  String get videoEditorFitClipsLabel => 'ቅንጥቦችን ማስማማት';

  @override
  String get videoEditorFitClipsSemanticLabel => 'ቅንጥቦቹን ከዚህ ድምፅ ጋር ማስማማት';

  @override
  String get videoEditorUnlockClipsSemanticLabel => 'ቅንጥቦቹን ከዚህ ድምፅ መለየት';

  @override
  String get videoEditorClipsFitToSound =>
      'ቅንጥቦቹ ከድምፁ ጋር ተስማምተዋል። አንዱን ሲከርክሙ ሌሎቹ ይስተካከላሉ።';

  @override
  String get videoEditorClipsUnlockedFromSound => 'ቅንጥቦቹ ከድምፁ ተለይተዋል።';

  @override
  String get videoEditorClipsCannotFitSound => 'ለዚህ ድምፅ በጣም ብዙ ቅንጥቦች አሉ።';

  @override
  String get videoEditorSoundLockedSemanticLabel => 'ቅንጥቦቹ ከዚህ ድምፅ ጋር ተቆልፈዋል';

  @override
  String get videoEditorDuckingSheetTitle => 'ለድምፆች ቦታ ይስጡ';

  @override
  String get videoEditorDuckingSwitchLabel => 'አንድ ሰው ሲናገር ይቀንሱ';

  @override
  String get videoEditorDuckingDescription =>
      'የድምፅ ትረካው በሚናገርበት ጊዜ ሁሉ ይቀንሳል፣ ከዚያም ይመለሳል።';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'የድምፅ ትረካ ይቅረጹ፣ እና ይህ ድምፅ በሚናገሩበት ጊዜ ሁሉ ይቀንሳል።';

  @override
  String get videoEditorDuckingStrengthLabel => 'ምን ያህል ይቀንስ';

  @override
  String get videoEditorVoiceEffectLabel => 'ድምፅ';

  @override
  String get videoEditorVoiceEffectSemanticLabel => 'ለተመረጠው ድምጽ የድምፅ ተፅዕኖ ያክሉ';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'የድምፅ ተፅዕኖዎች';

  @override
  String get videoEditorVoiceEffectOriginal => 'ዋናው';

  @override
  String get videoEditorVoiceEffectHighPitch => 'ቀጭን ድምፅ';

  @override
  String get videoEditorVoiceEffectLowPitch => 'ወፍራም ድምፅ';

  @override
  String get videoEditorVoiceEffectRobot => 'ሮቦት';

  @override
  String get videoEditorVoiceEffectEcho => 'ማሚቶ';

  @override
  String get videoEditorVoiceEffectReverb => 'ሪቨርብ';

  @override
  String get videoEditorVoiceEffectTelephone => 'ስልክ';

  @override
  String get videoEditorVoiceEffectMegaphone => 'ድምፅ ማጉያ';

  @override
  String get videoEditorVoiceEffectUnderwater => 'በውሃ ውስጥ';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'ስሎውድ + ሪቨርብ';

  @override
  String get videoEditorVoiceEffectPitch => 'የድምፅ ከፍታ';

  @override
  String get videoEditorVoiceEffectOriginalDescription => 'ልክ እንደተቀረጸው';

  @override
  String get videoEditorVoiceEffectHighPitchDescription => 'ከፍ ያለ እና ቀጭን';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => 'ዝቅ ያለ እና ኃይለኛ';

  @override
  String get videoEditorVoiceEffectRobotDescription => 'ወጥ እና ብረታማ';

  @override
  String get videoEditorVoiceEffectEchoDescription => 'ደጋግሞ ይመለሳል';

  @override
  String get videoEditorVoiceEffectReverbDescription => 'በትልቅ አዳራሽ እንዳለ ያስተጋባል';

  @override
  String get videoEditorVoiceEffectTelephoneDescription => 'ቀጭን፣ እንደ አሮጌ ስልክ';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription => 'ከፍተኛ እና ሻካራ';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription => 'የታፈነ እና የሚወዛወዝ';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription =>
      'ዝግ ያለ፣ ወፍራም እና ህልም መሳይ';

  @override
  String get videoEditorVoiceEffectLessNoise => 'ያነሰ ጫጫታ';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'ፉጨትን፣ የማራገቢያ እና የክፍል ጫጫታን ያስወግዳል';

  @override
  String get videoEditorVoiceEffectApplying => 'የድምፅ ተፅዕኖ በመተግበር ላይ';

  @override
  String get videoEditorVoiceEffectFailed =>
      'ድምፁን መቀየር አልተቻለም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel =>
      'ለተመረጠው ቅንጥብ ባስ፣ መካከለኛና ትሬብል ይቀይሩ';

  @override
  String get videoEditorEqualizerSoundSemanticLabel =>
      'ለተመረጠው ድምጽ ባስ፣ መካከለኛና ትሬብል ይቀይሩ';

  @override
  String get videoEditorEqualizerSheetTitle => 'ኢኳላይዘር';

  @override
  String get videoEditorEqualizerVoice => 'ግልጽ ድምጽ';

  @override
  String get videoEditorEqualizerBassy => 'ብዙ ባስ';

  @override
  String get videoEditorEqualizerBright => 'ደማቅ';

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
  String get videoEditorEqualizerCurveHint => 'ነጥብ ወደ ላይ ወይም ወደ ታች ይጎትቱ';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return '$frequency ዝቅ አድርግ';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return '$frequency ከፍ አድርግ';
  }

  @override
  String get videoEditorTransitionSheetTitle => 'ሽግግር';

  @override
  String get videoEditorTransitionNone => 'ምንም';

  @override
  String get videoEditorTransitionDissolve => 'መሟሟት';

  @override
  String get videoEditorTransitionFadeToBlack => 'ወደ ጥቁር መደብዘዝ';

  @override
  String get videoEditorTransitionFadeToWhite => 'ወደ ነጭ መደብዘዝ';

  @override
  String get videoEditorTransitionSlide => 'ማንሸራተት';

  @override
  String get videoEditorTransitionPush => 'መግፋት';

  @override
  String get videoEditorTransitionWipe => 'ማበስ';

  @override
  String get videoEditorTransitionZoomIn => 'ማጉላት';

  @override
  String get videoEditorTransitionZoomOut => 'ማሳነስ';

  @override
  String get videoEditorTransitionSpin => 'ማሽከርከር';

  @override
  String get videoEditorTransitionWhipPan => 'ፈጣን ማንሸራተት';

  @override
  String get videoEditorTransitionBlur => 'ማደብዘዝ';

  @override
  String get videoEditorTransitionGlitch => 'ግሊች';

  @override
  String get videoEditorTransitionFlash => 'ብልጭታ';

  @override
  String get videoEditorTransitionIris => 'ክብ መግለጫ';

  @override
  String get videoEditorTransitionStretch => 'መለጠጥ';

  @override
  String get videoEditorTransitionLightLeak => 'የብርሃን ፍሰት';

  @override
  String get videoEditorTransitionClockWipe => 'የሰዓት ማበስ';

  @override
  String get videoEditorTransitionDiagonalWipe => 'ሰያፍ ማበስ';

  @override
  String get videoEditorTransitionFlip => 'መገልበጥ';

  @override
  String get videoEditorTransitionCube => 'ኩብ';

  @override
  String get videoEditorTransitionInk => 'ቀለም';

  @override
  String get videoEditorTransitionGlass => 'የተሰበረ መስታወት';

  @override
  String get videoEditorTransitionWave => 'የውሃ ሞገድ';

  @override
  String get videoEditorTransitionSmoke => 'ጭስ';

  @override
  String get videoEditorTransitionButtonSemanticLabel => 'ሽግግርን አርትዕ';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'የዙር ሽግግር';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel => 'የዙር ሽግግርን አርትዕ';

  @override
  String get videoEditorTransitionDuration => 'ቆይታ';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      'በአጎራባች ሽግግር ላይ እንዳይደራረብ ተቀንሷል።';

  @override
  String get videoEditorTransitionCurve => 'ኩርባ';

  @override
  String get videoEditorTransitionDirection => 'አቅጣጫ';

  @override
  String get videoEditorTransitionDirectionLeft => 'ግራ';

  @override
  String get videoEditorTransitionDirectionRight => 'ቀኝ';

  @override
  String get videoEditorTransitionDirectionUp => 'ላይ';

  @override
  String get videoEditorTransitionDirectionDown => 'ታች';

  @override
  String get videoEditorTransitionDirectionUpLeft => 'ላይ ግራ';

  @override
  String get videoEditorTransitionDirectionUpRight => 'ላይ ቀኝ';

  @override
  String get videoEditorTransitionDirectionDownLeft => 'ታች ግራ';

  @override
  String get videoEditorTransitionDirectionDownRight => 'ታች ቀኝ';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return 'የአኒሜሽን ከርቭ $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'እነማ';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel => 'የንብርብር እነማ አርትዕ';

  @override
  String get videoEditorKeyframeAdd => 'ቁልፍ ፍሬም አክል';

  @override
  String get videoEditorKeyframeRemove => 'ቁልፍ ፍሬም አስወግድ';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return 'በ$time ወዳለው ቁልፍ ፍሬም ሂድ';
  }

  @override
  String get videoEditorKeyframesLabel => 'ቁልፍ ፍሬሞች';

  @override
  String get videoEditorKeyframesButtonSemanticLabel =>
      'የንብርብሩን ቁልፍ ፍሬሞች ማስተካከያ';

  @override
  String get videoEditorKeyframesHint =>
      'ቁልፍ ፍሬም ያክሉ፣ የመጫወቻ ቦታውን ያንቀሳቅሱ፣ ከዚያ ንብርብሩን ያንቀሳቅሱ፣ መጠኑን ይቀይሩ ወይም ያሽከርክሩ። ንብርብሩ ከቁልፍ ፍሬም ወደ ቁልፍ ፍሬም ይንሸራተታል።';

  @override
  String get videoEditorClipKeyframesHint =>
      'ቁልፍ ፍሬም ያክሉ፣ የመጫወቻ ቦታውን ያንቀሳቅሱ፣ ከዚያ ቪዲዮውን ይጎትቱ፣ ያጉሉ ወይም ያሽከርክሩ። ከቁልፍ ፍሬም ወደ ቁልፍ ፍሬም ይንሸራተታል።';

  @override
  String get videoEditorClipKeyframesSemanticLabel =>
      'ክሊፑን ያንቀሳቅሱ፣ ያጉሉ እና ያሽከርክሩ';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel =>
      'በክሊፑ ውስጥ ያለው የመጫወቻ ቦታ';

  @override
  String get videoEditorTrackLabel => 'መከታተል';

  @override
  String get videoEditorTrackButtonSemanticLabel =>
      'ንብርብሩ የሚንቀሳቀስን ነገር እንዲከተል ማድረግ';

  @override
  String get videoEditorTrackRegionHint => 'መከተል ያለበትን ነገር በክፈፍ ያስገቡ';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel => 'የክፈፉን መጠን መቀየር';

  @override
  String get videoEditorTrackStartSemanticLabel => 'መከታተል መጀመር';

  @override
  String get videoEditorTrackProgressLabel => 'በቅንጥቡ ውስጥ እየተከታተለ ነው…';

  @override
  String get videoEditorTrackUnavailable => 'በዚህ ቅንጥብ ላይ መከታተል አይሰራም።';

  @override
  String get videoEditorTrackNotFollowed =>
      'ሊከተለው አልተቻለም። ብዙ ዝርዝር ያለውን ነገር በክፈፍ ያስገቡ።';

  @override
  String get videoEditorTrackFailed => 'መከታተሉ አልተሳካም። እንደገና ይሞክሩ።';

  @override
  String get videoEditorTrackLostPartway =>
      'በመሃል ጠፋ። ከዚያ በኋላ ንብርብሩ እንደቆመ ይቆያል።';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      'ኢፌክቱ የሚንቀሳቀስን ነገር እንዲከተል ማድረግ';

  @override
  String get videoEditorTrackEffectLostPartway =>
      'በመሃል ጠፋ። ከዚያ በኋላ ኢፌክቱ እንደቆመ ይቆያል።';

  @override
  String get videoEditorEffectFollowsFramed => 'በፍሬም ያስገቡትን ይከተላል';

  @override
  String get videoEditorEffectStopFollowing => 'መከተል አቁም';

  @override
  String get videoEditorLoopLabel => 'ዙሩን አስተካክል';

  @override
  String get videoEditorLoopSemanticLabel => 'ዙሩን አስተካክል';

  @override
  String get videoEditorLoopAlreadySmooth => 'ይህ አስቀድሞ ለስላሳ ሆኖ ይዞራል።';

  @override
  String get videoEditorLoopFailed => 'ዙሩን ማረጋገጥ አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get videoEditorLoopUnavailableTitle => 'ይህን ዙር ማስተካከል አይቻልም';

  @override
  String get videoEditorLoopUnavailableBody =>
      'ዙሩን አስተካክል የቪዲዮዎን መጨረሻ ከመጀመሪያው ጋር ያዛምዳል፣ ስለዚህ ያለ የሚታይ መዝለል ይደጋገማል።';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'እዚህ የመጨረሻው ምስል ከመጀመሪያው በጣም ይለያል። ቪዲዮው እንደጀመረው ሲጨርስ በተሻለ ይሠራል።';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'ሽግግሮች፣ የፍጥነት ኩርባዎች፣ ጭንብሎች፣ ቁልፍ ፍሬሞች፣ ፎቶዎች ወይም ስቶፕ-ሞሽን የሌላቸው ቀላል የቪዲዮ ቅንጥቦች ያስፈልጉታል።';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return 'እስከ $seconds ሰከንድ ለሚደርሱ ቪዲዮዎች ብቻ ይሠራል።';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      'የመጨረሻው አርትዖትዎ ገና በሂደት ላይ ነው። ከጥቂት ጊዜ በኋላ እንደገና ይሞክሩ።';

  @override
  String get videoEditorKeyframeEffect => 'ውጤት';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return 'እንቅስቃሴ ከቁልፍ ፍሬም $from እስከ $to';
  }

  @override
  String get videoEditorLayerAnimationEnter => 'መግቢያ';

  @override
  String get videoEditorLayerAnimationLeave => 'መውጫ';

  @override
  String get videoEditorLayerAnimationFade => 'ፌድ';

  @override
  String get videoEditorLayerAnimationScale => 'መጠን';

  @override
  String get videoEditorLayerAnimationScaleFrom => 'ከመጠን';

  @override
  String get videoEditorLayerAnimationZoom => 'ማጉላት';

  @override
  String get videoEditorLayerAnimationLoop => 'ድግግሞሽ';

  @override
  String get videoEditorLayerAnimationWiggle => 'መወዛወዝ';

  @override
  String get videoEditorLayerAnimationBounce => 'መዝለል';

  @override
  String get videoEditorLayerAnimationTypewriter => 'የጽሕፈት መኪና';

  @override
  String get videoEditorLayerAnimationWordByWord => 'ቃል በቃል';

  @override
  String get videoEditorLayerAnimationDrawOn => 'መስመር በመስመር';

  @override
  String get videoEditorLayerAnimationPulse => 'ምት';

  @override
  String get videoEditorLayerAnimationPulseTo => 'አሳንስ እስከ';

  @override
  String get videoEditorLayerAnimationWiggleAngle => 'ዘንበል';

  @override
  String get videoEditorLayerAnimationBounceHeight => 'ቁመት';

  @override
  String get videoEditorLayerAnimationFlipSideways => 'ወደ ጎን';

  @override
  String get videoEditorLayerAnimationFlipOver => 'ከላይ ወደ ታች';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'ብጁ';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'ይህ ከየት እንደሚገባ ቪዲዮው ላይ ይንኩ';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'ይህ ወዴት እንደሚወጣ ቪዲዮው ላይ ይንኩ';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel =>
      'የጊዜ መስመር አርትዖትን ጨርስ';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel => 'ቅድመ እይታን አጫውት።';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel => 'ቅድመ እይታን ባለበት አቁም';

  @override
  String get videoEditorAudioUntitledSound => 'ርዕስ አልባ ድምጽ';

  @override
  String get videoEditorAudioUseSound => 'ተጠቀም';

  @override
  String get videoEditorAudioOpenSoundDetails => 'የድምፅ ዝርዝሮችን ይክፈቱ';

  @override
  String get videoEditorAudioFileMissing => 'የድምፅ ፋይሉ በዚህ መሣሪያ ላይ የለም';

  @override
  String get videoEditorAudioUntitled => 'ርዕስ አልባ';

  @override
  String get videoEditorAudioAddAudio => 'ኦዲዮ ያክሉ';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle => 'ምንም ድምፆች የሉም';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'ፈጣሪዎች ኦዲዮን ሲያጋሩ ድምጾች እዚህ ይታያሉ';

  @override
  String get videoEditorAudioFailedToLoadTitle => 'ድምጾችን መጫን አልተሳካም።';

  @override
  String get videoEditorAudioSegmentInstruction => 'ለቪዲዮዎ የድምጽ ክፍሉን ይምረጡ';

  @override
  String get videoEditorAudioSnapToBeat => 'ከምቱ ጋር አሰልፍ';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ምቶች',
      one: '$count ምት',
    );
    return '$seconds ሰ · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'የሉፕ ርዝመት';

  @override
  String get videoEditorAudioCategoryCommunity => 'ማህበረሰብ';

  @override
  String get videoEditorAudioCategoryMySounds => 'የእኔ ድምፆች';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => 'የድምፅ ውጤቶች';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => 'መጥረጊያ መሳሪያ';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => 'ምልክት ማድረጊያ መሳሪያ';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => 'የእርሳስ መሳሪያ';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'የኒዮን መሳሪያ';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'የቀስተ ደመና መሳሪያ';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel => 'የካሊግራፊ መሳሪያ';

  @override
  String get videoEditorTimelineLabel => 'የጊዜ መስመር';

  @override
  String get videoEditorVideoLabel => 'ቪዲዮ';

  @override
  String get videoEditorFeedPreviewContent =>
      'ከእነዚህ አካባቢዎች በስተጀርባ ይዘትን ከማስቀመጥ ተቆጠብ።';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine ኦሪጅናል';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return 'የ$names እንቅስቃሴን ማውረድ አልቻልንም።';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'በዚህ ቪዲዮ ውስጥ ያለ ተፅዕኖ ማውረድ አልቻልንም። ቅድመ እይታው ያለ እሱ ይጫወታል።';

  @override
  String get videoEditorLookBlocked =>
      'በዚህ ቪዲዮ ውስጥ ያለ አንድ ተፅዕኖ ከእንግዲህ አይገኝም፣ ስለዚህ አይታይም።';

  @override
  String get videoEditorEffectUnsupported =>
      'በዚህ ቪዲዮ ውስጥ ያለ አንድ ተፅዕኖ በዚህ መሣሪያ ላይ አይሰራም፣ ስለዚህ አይታይም።';

  @override
  String get videoEditorStickersStill => 'የማይንቀሳቀሱ';

  @override
  String get videoEditorStickersAnimated => 'የሚንቀሳቀሱ';

  @override
  String get videoEditorStickersModeSemanticLabel =>
      'የማይንቀሳቀሱ ወይም የሚንቀሳቀሱ ተለጣፊዎች';

  @override
  String get videoEditorStickerSearchHint => 'ተለጣፊዎችን ፈልግ...';

  @override
  String get videoEditorInfoStickersTitle => 'መረጃ';

  @override
  String get videoEditorSocialStickersTitle => 'ማኅበራዊ';

  @override
  String get videoEditorSocialStickerMention => 'መጥቀስ';

  @override
  String get videoEditorSocialStickerHashtag => 'ሃሽታግ';

  @override
  String get videoEditorSocialStickerSoundCredit => 'ድምፅ';

  @override
  String get videoEditorSocialStickerMentionSample => 'ስምዎ';

  @override
  String get videoEditorSocialStickerHashtagSample => 'ሃሽታግ';

  @override
  String get videoEditorSocialStickerChoosePerson => 'ሰው ይምረጡ';

  @override
  String get videoEditorSocialStickerMentionNote =>
      'በልጥፍዎ ውስጥ ይጠቀሳሉ፣ ማሳወቂያም ይደርሳቸዋል።';

  @override
  String get videoEditorSocialStickerCrew => 'ቡድን';

  @override
  String videoEditorSocialStickerCrewNames(String first, String second) {
    return '$first እና $second';
  }

  @override
  String videoEditorSocialStickerCrewOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count ሌሎች',
      one: '+$count ሌላ',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'ሀና';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'ዳዊት';

  @override
  String get videoEditorSocialStickerCrewAdd => 'ሰው ያክሉ';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return '$nameን ያስወግዱ';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return '$nameን ለማስተካከል ይጎትቱ';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum => 'ቢያንስ ሁለት ሰዎችን ያክሉ።';

  @override
  String get videoEditorSocialStickerCrewFull =>
      'አንድ ተለጣፊ ከዚህ በላይ ሰዎችን መያዝ አይችልም።';

  @override
  String get videoEditorSocialStickerCrewNote =>
      'በላዩ ላይ ያሉት ሁሉ በልጥፍዎ ውስጥ ይጠቀሳሉ፣ ማሳወቂያም ይደርሳቸዋል።';

  @override
  String get videoEditorSocialStickerHashtagHint => 'ሃሽታግ ይጻፉ';

  @override
  String get videoEditorSocialStickerHashtagNote => 'ወደ ልጥፍዎ ሃሽታጎችም ይታከላል።';

  @override
  String get videoEditorSocialStickerLyricHint => 'የዘፈን ግጥም መስመር (አማራጭ)';

  @override
  String get videoEditorSocialStickerLink => 'ሊንክ';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'የድር አድራሻ';

  @override
  String get videoEditorSocialStickerLinkTitleHint => 'ርዕስ (አማራጭ)';

  @override
  String get videoEditorSocialStickerLinkNote => 'አድራሻው ወደ ልጥፍዎ ይታከላል።';

  @override
  String get videoEditorSocialStickerLinkInvalid => 'ይህ ገና የድር አድራሻ አይደለም።';

  @override
  String get videoEditorSocialStickerPlaylist => 'ፕሌይሊስት';

  @override
  String get videoEditorSocialStickerPlaylistSample => 'ሁሉም የምግብ አዘገጃጀቶቼ';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'ርዕስ';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      'ከይፋዊ ዝርዝሮችዎ አንዱን ይምረጡ። ተመልካቾች ተለጣፊውን ሲነኩት ዝርዝሩ ይከፈታል።';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      'እስካሁን ይፋዊ ዝርዝር የለም። በመገለጫዎ ላይ ይፋ ያደረጓቸው ዝርዝሮች እዚህ ይታያሉ።';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      'ተመልካቾች የግል ዝርዝሮችን አያዩም። እዚህ ለመምረጥ በመገለጫዎ ላይ አንዱን ይፋዊ ያድርጉት።';

  @override
  String get videoEditorSocialStickerChallenge => 'ቻሌንጅ';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      'ተመልካቾች ሲነኩት ቻሌንጁ ይከፈታል፣ መሳተፍም ይችላሉ።';

  @override
  String get videoEditorInteractiveStickersTitle => 'መስተጋብራዊ';

  @override
  String get videoEditorSocialStickerCountdown => 'የኋሊት ቆጠራ';

  @override
  String get videoEditorSocialStickerCountdownSample => 'በጋ';

  @override
  String get videoEditorSocialStickerCountdownTitleHint => 'ወደ ምን እየቆጠሩ ነው?';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      'ተመልካቾች የቀረውን ጊዜ ያያሉ፤ ማስታወሻም ማዘጋጀት ይችላሉ።';

  @override
  String get videoEditorSocialStickerCountdownOver => 'ያ ጊዜ አልፏል። አዲስ ይምረጡ።';

  @override
  String get videoEditorSocialStickerRsvp => 'እገኛለሁ';

  @override
  String get videoEditorSocialStickerRsvpSample => 'የስኬትቦርድ ቀን';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => 'ምን እየሆነ ነው?';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      'ተመልካቾች እንደሚገኙ ማሳወቅ እና ሲጀምር ማስታወሻ ማግኘት ይችላሉ።';

  @override
  String get videoEditorSocialStickerReply => 'ምላሽ';

  @override
  String get videoEditorSocialStickerReplyNote =>
      'ተመልካቾች ሲነኩት ምን ላይ ምላሽ እንደሚሰጡ ያያሉ።';

  @override
  String get videoEditorSocialStickerPoll => 'ድምፅ መስጫ';

  @override
  String get videoEditorSocialStickerQuiz => 'ፈተና';

  @override
  String get videoEditorSocialStickerSlider => 'ተንሸራታች';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => 'የትኛው?';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'አዎ';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'አይ';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion => 'Vine የተጀመረው በ…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion => 'ምን ያህል ርቦዎታል?';

  @override
  String get videoEditorSocialStickerPollQuestionHint => 'ጥያቄ ይጠይቁ';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return 'መልስ $number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return 'መልስ $numberን ያስወግዱ';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return 'መልስ $numberን ትክክለኛ ብለው ይምረጡ';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => 'መልስ ያክሉ';

  @override
  String get videoEditorSocialStickerPollNote =>
      'ተመልካቾች ድምፅ ከሰጡ በኋላ ውጤቱን ያያሉ። ድምፆች ይፋዊ ናቸው።';

  @override
  String get videoEditorSocialStickerQuizNote =>
      'ትክክለኛውን መልስ ምልክት ያድርጉ። ተመልካቾች መልስ ከመረጡ በኋላ ያዩታል።';

  @override
  String get videoEditorSocialStickerSliderNote =>
      'ተመልካቾች ለመመለስ ኢሞጂውን ይጎትታሉ፣ አማካዩም የት እንደሚያርፍ ያያሉ።';

  @override
  String get videoEditorSocialStickerQuestion => 'ጥያቄ';

  @override
  String get videoEditorSocialStickerAddYours => 'የእርስዎ ተራ';

  @override
  String get videoEditorSocialStickerReplies => 'ምላሾች';

  @override
  String get videoEditorSocialStickerQuestionSample => 'ማንኛውንም ነገር ይጠይቁኝ';

  @override
  String get videoEditorSocialStickerAddYoursSample => 'የጠረጴዛዎን አደረጃጀት ያሳዩ';

  @override
  String get videoEditorSocialStickerRepliesSample => 'በቪዲዮ ምላሽ ይስጡ';

  @override
  String get videoEditorSocialStickerQuestionHint => 'የእርስዎ ጥያቄ';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint => 'ሰዎች ምን ያሳዩ?';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'ሃሽታግ';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'ርዕስ';

  @override
  String get videoEditorSocialStickerQuestionNote =>
      'መልሶች እንደ የግል መልእክት ይደርሱዎታል።';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      'ተመልካቾች በራሳቸው ቪዲዮ ይመልሳሉ። እያንዳንዱ መልስ ይህን ሃሽታግ ያገኛል፣ ወደ ቪዲዮዎም ይመራል።';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'ለዚህ ቪዲዮ በቪዲዮ ምላሽ የሰጡትን ያሳያል። ተመልካቾች ምላሾቹን ለማየት ይነኩታል።';

  @override
  String get videoEditorSocialStickerAudienceTitle => 'ማን መመለስ ይችላል';

  @override
  String get videoEditorSocialStickerAudienceEveryone => 'ሁሉም';

  @override
  String get videoEditorSocialStickerAudienceFollowing => 'ጓደኞች';

  @override
  String get videoEditorSocialStickerAudienceCreator => 'እኔ ብቻ';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'የሚከተሏቸው ሰዎች ብቻ ሊሳተፉ ይችላሉ። ሌሎች ሁሉ አንድ ሰው ከተሳተፈ በኋላ ተለጣፊውን ያያሉ።';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'ተለጣፊው የሚያሳየው እርስዎ ከሚከተሏቸው ሰዎች የመጡ የቪዲዮ ምላሾችን ብቻ ነው። ሌሎች ሁሉ ከእነሱ አንዱ ምላሽ ከሰጠ በኋላ ያዩታል።';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      'እርስዎ ብቻ መሳተፍ ይችላሉ። እርስዎ እስኪሳተፉ ድረስ ሌላ ማንም ተለጣፊውን አያይም።';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'ተለጣፊው የሚያሳየው የእርስዎን የቪዲዮ ምላሾች ብቻ ነው። እርስዎ ምላሽ እስኪሰጡ ድረስ ሌላ ማንም አያየውም።';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      'ተመልካቾች መንካት እንዲችሉ ይህ ተለጣፊ በዚህ ሳጥን ውስጥ ይቆያል';

  @override
  String get videoEditorSocialStickerSoundNote => 'ኖታ';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'የሙዚቃ ሸክላ';

  @override
  String get videoEditorSocialStickerSoundCassette => 'ካሴት';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'ኢኳላይዘር';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'ማጫወቻ';

  @override
  String get videoEditorInfoStickerTime => 'ሰዓት';

  @override
  String get videoEditorInfoStickerDate => 'ቀን';

  @override
  String get videoEditorInfoStickerLocation => 'ቦታ';

  @override
  String get videoEditorInfoStickerWeather => 'የአየር ሁኔታ';

  @override
  String get videoEditorInfoStickerAltitude => 'ከፍታ';

  @override
  String get videoEditorInfoStickerBattery => 'ባትሪ';

  @override
  String get videoEditorInfoStickerStyleLight => 'ፈዛዛ';

  @override
  String get videoEditorInfoStickerStyleDark => 'ጨለማ';

  @override
  String get videoEditorInfoStickerStyleBrand => 'አረንጓዴ';

  @override
  String get videoEditorInfoStickerStyleOutline => 'ዝርዝር መስመር';

  @override
  String get videoEditorInfoStickerStyleDigital => 'ዲጂታል';

  @override
  String get videoEditorInfoStickerStyleAnalog => 'አናሎግ';

  @override
  String get videoEditorInfoStickerStyleGlass => 'መስታወት';

  @override
  String get videoEditorInfoStickerStyleHighlight => 'ቢጫ';

  @override
  String get videoEditorInfoStickerStyleNeon => 'ኒዮን';

  @override
  String get videoEditorInfoStickerStylePlain => 'ቀላል';

  @override
  String get videoEditorInfoStickerChangePlace => 'ቦታ ይቀይሩ';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'በዚህ መሣሪያ ላይ የቦታ ፍለጋ አይገኝም።';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return 'የተቀረጸበት · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return 'አሁን · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return 'ዛሬ · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => 'የቀን ቆጣሪ';

  @override
  String get videoEditorInfoStickerSun => 'ፀሐይ';

  @override
  String get videoEditorInfoStickerMoon => 'ጨረቃ';

  @override
  String get videoEditorInfoStickerRecTimer => 'REC ሰዓት ቆጣሪ';

  @override
  String get videoEditorInfoStickerStyleFilm => 'ፊልም';

  @override
  String get videoEditorInfoStickerStyleCamcorder => 'ካምኮርደር';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return 'ቀን $day';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return 'ቀን $day ከ$total';
  }

  @override
  String get videoEditorInfoStickerDayLabel => 'ቀን';

  @override
  String get videoEditorInfoStickerDayTotalLabel => 'ጠቅላላ ቀናት (አማራጭ)';

  @override
  String get videoEditorInfoStickerSymbolPin => 'ፒን';

  @override
  String get videoEditorInfoStickerSymbolFlag => 'ባንዲራ';

  @override
  String get videoEditorInfoStickerSymbolGlobe => 'ሉል';

  @override
  String get videoEditorInfoStickerSymbolMap => 'ካርታ';

  @override
  String get videoEditorInfoStickerMoonNew => 'አዲስ ጨረቃ';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => 'እያደገ ያለ ቀጭን ጨረቃ';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => 'የመጀመሪያ ሩብ';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => 'እያደገ ያለ ጨረቃ';

  @override
  String get videoEditorInfoStickerMoonFull => 'ሙሉ ጨረቃ';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => 'እየቀነሰ ያለ ጨረቃ';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => 'የመጨረሻ ሩብ';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => 'እየቀነሰ ያለ ቀጭን ጨረቃ';

  @override
  String get videoEditorInfoStickerPlaceSearchHint => 'ከተማ ወይም ቦታ ይፈልጉ';

  @override
  String get videoEditorInfoStickerPlaceNoResults => 'ምንም ቦታ አልተገኘም';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      'ቦታዎችን መፈለግ አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      'በቪዲዮዎ ውስጥ የሚገባው የቦታው ስም ብቻ ነው፤ ትክክለኛው አካባቢዎ በጭራሽ አይገባም።';

  @override
  String get videoEditorInfoStickerLoading => 'በመጫን ላይ…';

  @override
  String get videoEditorInfoStickerLoadFailed => 'መጫን አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get videoEditorInfoStickerMetAttribution => 'መረጃ ከ MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      'ለቆዩ ቪዲዮዎች የአየር ሁኔታ መረጃ የለም፤ ይህ የአሁኑ የአየር ሁኔታ ነው።';

  @override
  String get videoEditorInfoStickerWeatherSunny => 'ፀሐያማ';

  @override
  String get videoEditorInfoStickerWeatherClearNight => 'ጥርት ያለ ሌሊት';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy => 'በከፊል ደመናማ';

  @override
  String get videoEditorInfoStickerWeatherCloudy => 'ደመናማ';

  @override
  String get videoEditorInfoStickerWeatherFog => 'ጭጋግ';

  @override
  String get videoEditorInfoStickerWeatherRain => 'ዝናብ';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'ካፊያ';

  @override
  String get videoEditorInfoStickerWeatherSnow => 'በረዶ';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => 'ነጎድጓድ';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote => 'ሰዓቶቹ በስልክዎ የሰዓት ሰቅ ናቸው።';

  @override
  String get videoEditorInfoStickerTemperatureLabel => 'የሙቀት መጠን';

  @override
  String get videoEditorInfoStickerUnitLabel => 'መለኪያ';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'የባትሪ መጠን';

  @override
  String get videoEditorInfoStickerAdd => 'ተለጣፊ ያክሉ';

  @override
  String get videoEditorSelectFontSemanticLabel => 'ቅርጸ-ቁምፊ ይምረጡ';

  @override
  String get videoEditorFontUnknown => 'ያልታወቀ';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      'የመጫወቻ ቦታ ለመከፋፈል በተመረጠው ቅንጥብ ውስጥ መሆን አለበት።';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => 'ጅምር ይከርክሙ';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => 'መጨረሻውን ይከርክሙ';

  @override
  String get videoEditorTimelineTrimClipHint => 'የቅንጥብ ቆይታ ለማስተካከል መያዣዎችን ይጎትቱ';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return 'ቅንጥብ መጎተት $index';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return 'የ$index የ$total፣ $duration ሴኮንዶች ቅንጥብ';
  }

  @override
  String get videoEditorTimelineClipReorderHint => 'እንደገና ለመደርደር በረጅሙ ተጫን';

  @override
  String get videoEditorTimelineClipMoveLeft => 'ወደ ግራ ውሰድ';

  @override
  String get videoEditorTimelineClipMoveRight => 'ወደ ቀኝ አንቀሳቅስ';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'ቅንጥብ $index ከ $total፣ ተመርጧል';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'ቅንጥብ $index ከ $total፣ አልተመረጠም';
  }

  @override
  String get videoEditorMultiSelectLabel => 'ምረጥ';

  @override
  String get videoEditorMultiSelectSemanticLabel => 'ብዙ ቅንጥቦችን ምረጥ';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => 'ምርጫን ጨርስ';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ቅንጥቦች ተመርጠዋል',
      one: '$count ቅንጥብ ተመርጧል',
      zero: 'ምንም ቅንጥብ አልተመረጠም',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel => 'ስዕሎችን መምረጥ ጨርስ';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel =>
      'የተመረጡ ስዕሎችን ሰርዝ';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ስዕሎች ተመርጠዋል',
      one: '$count ስዕል ተመርጧል',
      zero: 'ምንም ስዕል አልተመረጠም',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel =>
      'ተለጣፊዎችን መምረጥ ጨርስ';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel =>
      'የተመረጡ ተለጣፊዎችን ሰርዝ';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ተለጣፊዎች ተመርጠዋል',
      one: '$count ተለጣፊ ተመርጧል',
      zero: 'ምንም ተለጣፊ አልተመረጠም',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      'የተመረጡ ተለጣፊዎችን ወደ አንድ ንብርብር አዋህድ';

  @override
  String get videoEditorCopyStyleLabel => 'ስታይል ቅዳ';

  @override
  String get videoEditorPasteStyleLabel => 'ስታይል ለጥፍ';

  @override
  String get videoEditorCopyClipStyleSemanticLabel => 'የዚህን ቅንጥብ ስታይል ቅዳ';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel => 'የዚህን ንብርብር ስታይል ቅዳ';

  @override
  String get videoEditorPasteClipStyleSemanticLabel =>
      'የተቀዳውን ስታይል በዚህ ቅንጥብ ላይ ለጥፍ';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel =>
      'የተቀዳውን ስታይል በዚህ ንብርብር ላይ ለጥፍ';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'የተቀዳውን ስታይል በተመረጡት ቅንጥቦች ላይ ለጥፍ';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'የተቀዳውን ስታይል በተመረጡት ንብርብሮች ላይ ለጥፍ';

  @override
  String get videoEditorStyleCopied => 'ስታይሉ ተቀድቷል';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'የቀለም ጭንብሉን በ$count ቅንጥቦች ላይ መለጠፍ አልተቻለም። የቀረው ስታይል ተተግብሯል።',
      one: 'የቀለም ጭንብሉን በ$count ቅንጥብ ላይ መለጠፍ አልተቻለም። የቀረው ስታይል ተተግብሯል።',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ንብርብሮች ተመርጠዋል',
      one: '$count ንብርብር ተመርጧል',
      zero: 'ምንም ንብርብር አልተመረጠም',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel =>
      'የተመረጡ ንብርብሮችን ሰርዝ';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel =>
      'ንብርብሮችን መምረጥ ጨርስ';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel => 'ብዙ ንብርብሮችን ምረጥ';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ተለጣፊዎች',
      one: '$count ተለጣፊ',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => 'አዋህድ';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel => 'የተመረጡ ቅንጥቦችን አዋህድ';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel => 'የተመረጡ ቅንጥቦችን ሰርዝ';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel => 'የተመረጡ ፍሬሞችን ሰርዝ';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel =>
      'የተመረጡ ፍሬሞችን አገላብጥ';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel =>
      'የተመረጡ ፍሬሞችን ያባዛ';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return 'ቪዲዮው ቢያንስ $seconds ሰከንድ መሆን አለበት — ጥቂት ተጨማሪ ፍሬሞችን ያንሱ።';
  }

  @override
  String get videoEditorMergeProgressLabel => 'ትንሽ ይቆዩ፣ ቅንጥቦችዎን እያዋሃድን ነው';

  @override
  String get videoEditorMergeFailed => 'ቅንጥቦችን ማዋሃድ አልተቻለም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      'ትንሽ ይቆዩ፣ ፎቶዎችዎን ወደ ቅንጥብ እየቀየርን ነው';

  @override
  String get videoEditorLibraryImportFailed =>
      'እነዚያን ፎቶዎች ወደ ቅንጥብ መቀየር አልተቻለም። የጊዜ መስመርዎ ሳይለወጥ ይቆያል።';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      'ትንሽ ይቆዩ፣ ቅንጥብዎን ወደ ፎቶዎች እየቀየርን ነው';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'ያንን ቅንጥብ ወደ ፎቶዎች መቀየር አልተቻለም። የጊዜ መስመርዎ ሳይለወጥ ይቆያል።';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      'እነዚያን ፎቶዎች ማግኘት አልተቻለም። የጊዜ መስመርዎ ሳይለወጥ ይቆያል።';

  @override
  String get videoEditorTimelineLongPressToDragHint => 'ለመጎተት በረጅሙ ተጫን';

  @override
  String get videoEditorVideoTimelineSemanticLabel => 'የቪዲዮ የጊዜ መስመር';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '${minutes}m ${seconds}s';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName፣ ተመርጧል';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel => 'የቀለም መራጭን ይዝጉ';

  @override
  String get videoEditorPickColorTitle => 'ቀለም ይምረጡ';

  @override
  String get videoEditorConfirmColorSemanticLabel => 'ቀለም ያረጋግጡ';

  @override
  String get videoEditorEyedropperSemanticLabel => 'ከቪዲዮው ቀለም ይምረጡ';

  @override
  String get videoEditorEyedropperHint => 'ቀለም ለመምረጥ ይንኩና ይጎትቱ';

  @override
  String get videoEditorEyedropperCancelSemanticLabel => 'ቀለም መምረጥን ያቁሙ';

  @override
  String get videoEditorHueSemanticLabel => 'ሁ';

  @override
  String get videoEditorLevelSemanticLabel => 'ደረጃ';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'የብሩሽ መጠን';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel => 'የአኒሜሽን ቅንብሮች';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'አኒሜሽን';

  @override
  String get videoEditorDrawFrameModeLabel => 'ፍሬም በፍሬም ይሳሉ';

  @override
  String get videoEditorDrawFrameModeDescription =>
      'እያንዳንዱ ስዕል ለአፍታ ይታያል፣ ከዚያ ቀጣዩ ይተካዋል፤ ልክ እንደ መገለባበጫ መጽሐፍ።';

  @override
  String get videoEditorDrawFrameLengthLabel => 'የፍሬም ርዝመት';

  @override
  String get videoEditorDrawFrameLengthToEnd => 'እስከ መጨረሻው';

  @override
  String get videoEditorDrawOnionSkinLabel => 'ቀዳሚ ፍሬሞችን አሳይ';

  @override
  String get videoEditorDrawOnionSkinOff => 'ጠፍቷል';

  @override
  String videoEditorDrawOptionSemanticLabel(String setting, String value) {
    return '$setting፦ $value';
  }

  @override
  String videoEditorDrawFrameIndicator(String current, String total) {
    return 'ፍሬም $current/$total';
  }

  @override
  String videoEditorDrawFrameIndicatorSemanticLabel(
    String current,
    String total,
  ) {
    return 'ፍሬም $current ከ$total';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => 'ቀዳሚ ፍሬም';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => 'ቀጣይ ፍሬም';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel => 'የልጥፍ ዝርዝሮችን ዝጋ';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel => 'የእገዛ ንግግርን አሰናብት';

  @override
  String get videoMetadataGotItButton => 'ገባኝ!';

  @override
  String get videoMetadataLimitReachedWarning =>
      '64KB ገደብ ላይ ደርሷል። ለመቀጠል አንዳንድ ይዘቶችን ያስወግዱ።';

  @override
  String get videoMetadataExpirationLabel => 'የማለቂያ ጊዜ';

  @override
  String get videoMetadataSelectExpirationSemanticLabel => 'የማለቂያ ጊዜን ይምረጡ';

  @override
  String get videoMetadataScheduleLabel => 'የመለጠፊያ ሰዓት';

  @override
  String get videoMetadataSelectScheduleSemanticLabel => 'የመለጠፊያ ሰዓት ይምረጡ';

  @override
  String get videoMetadataScheduleNow => 'አሁን';

  @override
  String videoMetadataScheduleTonight(String time) {
    return 'ዛሬ ማታ $time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return 'ነገ $time';
  }

  @override
  String get videoMetadataSchedulePickDateTime => 'ቀን እና ሰዓት ይምረጡ';

  @override
  String get videoMetadataSchedulePickerTitle => 'መቼ ይውጣ?';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'ቢያንስ $minutes ደቂቃ ይተዉ።',
      one: 'ቢያንስ $minutes ደቂቃ ይተዉ።',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'ይህ ከ$days ቀናት በላይ ነው። ቅርብ የሆነ ጊዜ ይምረጡ።',
      one: 'ይህ ከ$days ቀን በላይ ነው። ቅርብ የሆነ ጊዜ ይምረጡ።',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => 'ያቅዱ';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'ይህን ቪዲዮ ለ$time ያቅዳል';
  }

  @override
  String get videoAudienceLabel => 'ታዳሚዎች';

  @override
  String get videoAudienceEveryone => 'ሁሉም';

  @override
  String get videoAudienceOnlyMe => 'እኔ ብቻ';

  @override
  String get videoAudienceLocalHelp =>
      'በዚህ መሣሪያ ላይ ብቻ በረቂቆች ውስጥ ይቀመጣል። ለመለጠፍ ሁሉም የሚለውን ይምረጡ።';

  @override
  String get videoAudiencePrivateHelp =>
      'ቪዲዮውን ይጭናል፣ ግን Divine ላይ ሊያዩት የሚችሉት እርስዎ ብቻ ነዎት። በኋላ ይፋዊ ማድረግ ይችላሉ።';

  @override
  String get privateVideoUploaded =>
      'ቪዲዮዎ ተጭኗል፣ እና እርስዎ ብቻ ነዎት ሊያዩት የሚችሉት። በመገለጫዎ ላይ ቁልፍ አለው።';

  @override
  String get privateVideoHideTitle => 'ይህ ቪዲዮ የግል ይሁን?';

  @override
  String get privateVideoHideMessage =>
      'በDivine ላይ ከምግቦች፣ ከፍለጋ እና ከይፋዊ መገለጫዎ ይጠፋል። መውደዶች፣ አስተያየቶች እና ሉፖች ይቆያሉ፤ እንደገና ይፋዊ ሲያደርጉት ይመለሳሉ። ከDivine ውጭ ያሉ ወይም ሌሎች ሰዎች ያስቀመጧቸው ቅጂዎች በመስመር ላይ ሊቆዩ ይችላሉ።';

  @override
  String get privateVideoHideConfirm => 'የግል ያድርጉ';

  @override
  String get privateVideoHidden =>
      'አሁን ይህን ቪዲዮ በDivine ላይ ማየት የሚችሉት እርስዎ ብቻ ነዎት። በመገለጫዎ ላይ የቁልፍ ምልክት አለው።';

  @override
  String get privateVideoHiddenLinkWorks =>
      'ቪዲዮው አሁን በDivine ላይ ተደብቋል፣ ግን ፋይሉ በቀጥታ ሊንኩ አሁንም ይከፈታል።';

  @override
  String get privateVideoFileOpenTitle => 'የቪዲዮ ፋይሉ አሁንም ክፍት ነው';

  @override
  String get privateVideoFileOpenMessage =>
      'ልጥፉ ተደብቋል፣ ግን ፋይሉ በቀጥታ ሊንኩ አሁንም ሊጫወት ይችላል።';

  @override
  String get privateVideoNotFullyHiddenTitle => 'ይህ ቪዲዮ ሙሉ በሙሉ ላይደበቅ ይችላል';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'ሌሎች አሁንም ሊያዩት ወይም ፋይሉን በቀጥታ ሊንኩ ሊከፍቱት ይችላሉ። እንደገና መሞከር ካልረዳ፣ ጥቂት ደቂቃዎች ይጠብቁ።';

  @override
  String get privateVideoChangeFailed =>
      'ይህን ቪዲዮ ማን ማየት እንደሚችል መቀየር አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get privateVideoLimitReached =>
      'የግል ቪዲዮዎች ገደብ ላይ ደርሰዋል። መጀመሪያ አንዱን ይፋዊ ያድርጉ።';

  @override
  String get privateVideoNotOnDivine =>
      'ይህ ቪዲዮ በDivine ላይ ስለሌለ ሊደበቅ አይችልም። አሁን የለጠፉት ከሆነ፣ ከጥቂት ደቂቃዎች በኋላ እንደገና ይሞክሩ።';

  @override
  String get privateVideoShowTitle => 'ይህ ቪዲዮ ይፋዊ ይሁን?';

  @override
  String get privateVideoShowMessage =>
      'ሁሉም ሰው ከመውደዶች፣ ከአስተያየቶች እና ከሉፖች ጋር እንደገና ሊያየው ይችላል። በሁሉም ቦታ እስኪታይ እስከ 10 ደቂቃ ሊወስድ ይችላል።';

  @override
  String get privateVideoPostMessage => 'አሁን ይለጠፋል፣ እና ሁሉም ሰው ሊያየው ይችላል።';

  @override
  String get privateVideoShowConfirm => 'ይፋዊ ያድርጉ';

  @override
  String get privateVideoPublicAgain =>
      'ቪዲዮዎ እንደገና ይፋዊ ሆኗል። በሁሉም ቦታ እስኪታይ እስከ 10 ደቂቃ ሊወስድ ይችላል።';

  @override
  String get privateVideoNotice => 'ይህን ቪዲዮ በDivine ላይ ማየት የሚችሉት እርስዎ ብቻ ነዎት።';

  @override
  String get privateVideoNotFound => 'ይህ ከግል ቪዲዮዎችዎ አንዱ አይደለም።';

  @override
  String get profilePrivateLabel => 'የግል';

  @override
  String get profilePrivateLoadFailed => 'የግል ቪዲዮዎችዎን መጫን አልተቻለም';

  @override
  String get videoMetadataTitleLabel => 'ርዕስ';

  @override
  String get videoMetadataDescriptionLabel => 'መግለጫ';

  @override
  String get videoMetadataTagsLabel => 'መለያዎች';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return 'መለያን ሰርዝ $tag';
  }

  @override
  String get videoMetadataContentWarningLabel => 'የይዘት ማስጠንቀቂያ';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel =>
      'የይዘት ማስጠንቀቂያዎችን ይምረጡ';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'በይዘትህ ላይ የሚመለከተውን ሁሉ ምረጥ';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'እንደበራ ይቆያል፦ ቪዲዮዎ ብልጭ ድርግም የሚል ኢፌክት አለው';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'እንደበራ ይቆያል፦ ቪዲዮዎ በፍጥነት ብልጭ ድርግም ይላል';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      'ቪዲዮዎ ብልጭ ድርግም የሚል መብራት እንዳለው በመፈተሽ ላይ…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'እንደበራ ይቆያል፦ ቪዲዮዎን ለብልጭ ድርግም መፈተሽ አልተቻለም';

  @override
  String get videoMetadataFlashingNoticeTitle =>
      'የብልጭ ድርግም መብራቶች ማስጠንቀቂያ አክለናል';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'ቪዲዮዎ ለብልጭታ ብርሃን ተጋላጭ የሆኑ ሰዎችን ሊጎዳ በሚችል ፍጥነት ብልጭ ድርግም ይላል።';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      'ሌሎች የዚህን ቪዲዮ ድምፅ እንዲያስቀምጡ እና እንደገና እንዲጠቀሙ ፍቀድ።';

  @override
  String get videoMetadataVideoReuseTitle => 'ሌሎች ይህን ቪዲዮ እንዲጠቀሙ ፍቀድ';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      'ወደ ክሊፖቻቸው ጨምረው መለጠፍ ይችላሉ። እርስዎ ይጠቀሳሉ።';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'የዚህ ድምፅ ፈቃድ እንደገና መጠቀምን አይፈቅድም።';

  @override
  String get publishAudioReuseDegradedWarning =>
      'ቪዲዮህ ወጥቷል፣ ነገር ግን ድምፁ አልታተመም። ለማጋራት ቪዲዮውን አርም።';

  @override
  String get videoMetadataCollaboratorsLabel => 'ተባባሪዎች';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel => 'ተባባሪ ጋብዝ';

  @override
  String get videoMetadataMutualFollowersSearchText => 'የጋራ ተከታዮች';

  @override
  String get videoMetadataInspiredByLabel => 'ተመስጦ';

  @override
  String get videoMetadataSetInspiredBySemanticLabel => 'ተመስጦ የተዘጋጀ';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'ይህ ፈጣሪ ሊጠቀስ አይችልም።';

  @override
  String get videoMetadataPostDetailsTitle => 'ዝርዝሮችን ይለጥፉ';

  @override
  String get videoMetadataSavedToLibrarySnackbar => 'ወደ ቤተ-መጽሐፍት ተቀምጧል';

  @override
  String get videoMetadataFailedToSaveSnackbar => 'ማስቀመጥ አልተሳካም።';

  @override
  String get videoMetadataGoToLibraryButton => 'ወደ ቤተ-መጽሐፍት ሂድ';

  @override
  String get videoMetadataSaveForLaterSemanticLabel => 'ለበኋላ አዝራር አስቀምጥ';

  @override
  String get videoMetadataSavingVideoHint => 'ቪዲዮ በማስቀመጥ ላይ...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return 'ቪዲዮን ወደ ረቂቆች እና $destination አስቀምጥ';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return 'ቪዲዮውን ወደ ረቂቆች አስቀምጥ። ገና የተዘጋጀ ቪዲዮ ስለሌለ ወደ $destination ቅጂ አይታከልም።';
  }

  @override
  String get videoMetadataSaveForLaterButton => 'በኋላ ላይ አስቀምጥ';

  @override
  String get videoMetadataPostSemanticLabel => 'የመለጠፍ ቁልፍ';

  @override
  String get videoMetadataPublishVideoHint => 'ለመመገብ ቪዲዮ ያትሙ';

  @override
  String get videoMetadataPostingVideoHint => 'ቪዲዮህ እየተዘጋጀ ነው';

  @override
  String get videoMetadataShareReplyToFeedTitle => 'በፊዴ ላይም አጋራ';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'ሲጠፋ ይህ ቪዲዮ በአስተያየት ክር ውስጥ ብቻ ይቀራል።';

  @override
  String get videoMetadataFormNotReadyHint => 'ለማንቃት ቅጹን ይሙሉ';

  @override
  String get videoMetadataPostButton => 'ለጥፍ';

  @override
  String get videoMetadataOpenPreviewSemanticLabel => 'የልጥፍ ቅድመ እይታ ማያን ክፈት';

  @override
  String get videoMetadataShareTitle => 'አጋራ';

  @override
  String get videoMetadataVideoDetailsSubtitle => 'የቪዲዮ ዝርዝሮች';

  @override
  String get videoMetadataClassicDoneButton => 'ተከናውኗል';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => 'ቅድመ እይታን አጫውት።';

  @override
  String get videoMetadataPausePreviewSemanticLabel => 'ቅድመ እይታን ባለበት አቁም';

  @override
  String get videoMetadataClosePreviewSemanticLabel => 'የቪዲዮ ቅድመ እይታን ዝጋ';

  @override
  String get videoMetadataRemoveSemanticLabel => 'አስወግድ';

  @override
  String get fullscreenFeedRemovedMessage => 'ቪዲዮ ተወግዷል';

  @override
  String get fullscreenFeedEmptyMessage => 'እዚህ የሚጫወት ምንም አልቀረም';

  @override
  String get settingsBadgesTitle => 'ባጆች';

  @override
  String get settingsBadgesSubtitle => 'ሽልማቶችን ተቀበል እና የተሰጡ ባጆችን ሁኔታ ተመልከት።';

  @override
  String get badgesTitle => 'ባጆች';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'ማህበረሰቡን ይከተሉ';

  @override
  String get badgeSubscribedAction => 'ማህበረሰቡን እየተከተሉ ነው';

  @override
  String get badgeAcceptedHoldersTitle => 'በዚህ ማህበረሰብ ያሉ ሰዎች';

  @override
  String get badgeSubscriptionLoadError =>
      'የባጅ ምዝገባዎችዎን መጫን አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get badgesLoadError => 'ባጆችን መጫን አልተቻለም';

  @override
  String get badgesUpdateError => 'ባጅን ማዘመን አልተቻለም';

  @override
  String get badgesAwardedEmptyTitle => 'እስካሁን ምንም የባጅ ሽልማት የለም';

  @override
  String get badgesAwardedEmptySubtitle => 'አንድ ሰው የNostr ባጅ ሲሸልምህ፣ እዚህ ይታያል።';

  @override
  String get badgesStatusAccepted => 'ተቀብሏል';

  @override
  String get badgesStatusNotAccepted => 'አልተቀበለም';

  @override
  String get badgesActionRemove => 'አስወግድ';

  @override
  String get badgesActionAccept => 'ተቀበል';

  @override
  String get badgesActionReject => 'አትቀበል';

  @override
  String get badgesIssuedEmptyTitle => 'እስካሁን ምንም የተሰጡ ባጆች የሉም';

  @override
  String get badgesIssuedEmptySubtitle => 'የምትሰጣቸው ባጆች የመቀበል ሁኔታቸውን እዚህ ያሳያሉ።';

  @override
  String get badgesIssuedNoRecipients => 'ለዚህ ሽልማት ምንም ተቀባዮች አልተገኙም።';

  @override
  String get badgesRecipientAcceptedStatus => 'ተቀባዩ ተቀብሎታል';

  @override
  String get badgesRecipientWaitingStatus => 'ተቀባይን በመጠባበቅ ላይ';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'የተደበቁ ($count)',
      one: 'የተደበቀ ($count)',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => 'መልስ';

  @override
  String get badgesHiddenSnackbar => 'ባጁ ተደብቋል';

  @override
  String get badgesHiddenSnackbarUndo => 'ቀልብስ';

  @override
  String get badgesTabAwarded => 'የተቀበልካቸው';

  @override
  String get badgesTabCreated => 'የፈጠርካቸው';

  @override
  String get badgesTabIssued => 'የሰጠሃቸው';

  @override
  String get badgesCreateAction => 'አዲስ ባጅ';

  @override
  String get badgesCreatedEmptyTitle => 'እስካሁን ባጅ አልሠራህም';

  @override
  String get badgesCreatedEmptySubtitle => 'አንድ ሥራና ለሚገባው ሰው ስጠው።';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ለ$count ሰዎች ተሰጥቷል',
      one: 'ለ$count ሰው ተሰጥቷል',
      zero: 'እስካሁን አልተሰጠም',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'አዲስ ባጅ';

  @override
  String get badgeEditorEditTitle => 'ባጅ አርትዕ';

  @override
  String get badgeEditorNameLabel => 'ስም';

  @override
  String get badgeEditorNameHint => 'ትዕይንት ሰርቆ';

  @override
  String get badgeEditorIdentifierLabel => 'መለያ';

  @override
  String get badgeEditorIdentifierHelp =>
      'የባጁ አድራሻ አካል ነው፤ ስለዚህ ባጁ ከተፈጠረ በኋላ አይለወጥም።';

  @override
  String get badgeEditorIdentifierTaken =>
      'በዚህ መለያ ያለህ ባጅ አስቀድሞ አለ። እዚህ ማተም እሱን ስለሚተካ ያንን አርትዕ አድርግ።';

  @override
  String get badgeEditorIdentifierRequired =>
      'እያንዳንዱ ባጅ መለያ ያስፈልገዋል — ስሙ ካልሞላው በእጅ ጻፍ።';

  @override
  String get badgeEditorDescriptionLabel => 'መግለጫ';

  @override
  String get badgeEditorDescriptionHint => 'በአንድ ሉፕ ብቻ ትዕይንቱን ለሚሰርቀው።';

  @override
  String get badgeEditorArtworkLabel => 'ሥዕል';

  @override
  String get badgeEditorArtworkAdd => 'ሥዕል ጨምር';

  @override
  String get badgeEditorArtworkReplace => 'ተካ';

  @override
  String get badgeEditorArtworkError => 'ያንን ምስል መጫን አልተቻለም';

  @override
  String get badgeEditorArtworkRequired => 'እያንዳንዱ ባጅ ሥዕል ያስፈልገዋል።';

  @override
  String get badgeEditorArtworkRemove => 'ሥዕሉን አስወግድ';

  @override
  String get badgeEditorArtworkSheetTitle => 'የባጅ ሥዕል';

  @override
  String get badgeDetailDeleteAction => 'ባጅ ሰርዝ';

  @override
  String get badgeDetailDeleteTitle => 'ይህን ባጅ ልሰርዘው?';

  @override
  String get badgeDetailDeleteBody =>
      'ይህ ሪሌዮች ባጁንና የሰጠሃቸውን ሁሉንም ሽልማቶች እንዲያስወግዱ ይጠይቃል። ሪሌዮች ሊከለክሉ ይችላሉ፣ በመገለጫቸው ላይ የሰኩትም እስኪያስወግዱት ድረስ ይይዙታል።';

  @override
  String get badgeDetailDeleteConfirm => 'ሰርዝ';

  @override
  String get badgeEditorSaveAction => 'ባጁን አትም';

  @override
  String get badgeEditorSaveError => 'ባጁን ማተም አልተቻለም';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays ምላሽ አልሰጡም፣ ስለዚህ ማተም እኛ የማናየውን ባጅ ሊተካ ይችላል። ምንም አልታተመም። እንደገና ይሞክሩ ወይም እነዚያን ቅብብሎሾች ያስወግዱ።',
      one:
          '$relays ምላሽ አልሰጠም፣ ስለዚህ ማተም እኛ የማናየውን ባጅ ሊተካ ይችላል። ምንም አልታተመም። እንደገና ይሞክሩ ወይም ያንን ቅብብሎሽ ያስወግዱ።',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'የDivine ቅብብሎሽ ምላሽ አልሰጠም፣ ስለዚህ ማተም እኛ የማናየውን ባጅ ሊተካ ይችላል። ምንም አልታተመም። ከጥቂት ቆይታ በኋላ እንደገና ይሞክሩ።';

  @override
  String get badgeEditorRelaysUnreachable =>
      'ከቅብብሎሾችዎ አንዱንም ማግኘት አልተቻለም፣ ስለዚህ ምንም አልታተመም። ግንኙነትዎን ያረጋግጡና እንደገና ይሞክሩ።';

  @override
  String get badgeEditorDefinitionMissing =>
      'ይህ ባጅ ከአሁን በኋላ በቅብብሎሾችዎ ላይ የለም፣ ስለዚህ የሚዘመን ነገር የለም። በሌላ መተግበሪያ ተሰርዞ ሊሆን ይችላል።';

  @override
  String get relaysManageAction => 'ቅብብሎሾችን ያስተዳድሩ';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays ምላሽ አልሰጡም፣ ስለዚህ ምንም አልተቀየረም። እንደገና ይሞክሩ ወይም እነዚያን ቅብብሎሾች ያስወግዱ።',
      one:
          '$relays ምላሽ አልሰጠም፣ ስለዚህ ምንም አልተቀየረም። እንደገና ይሞክሩ ወይም ያንን ቅብብሎሽ ያስወግዱ።',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'የDivine ቅብብሎሽ ምላሽ አልሰጠም፣ ስለዚህ ምንም አልተቀየረም። ከጥቂት ቆይታ በኋላ እንደገና ይሞክሩ።';

  @override
  String get relaysUnreachableNothingChanged =>
      'ከቅብብሎሾችዎ አንዱንም ማግኘት አልተቻለም፣ ስለዚህ ምንም አልተቀየረም። ግንኙነትዎን ያረጋግጡና እንደገና ይሞክሩ።';

  @override
  String get badgeEditorLoadError => 'ይህን ባጅ መጫን አልተቻለም';

  @override
  String get badgeDetailTitle => 'ባጅ';

  @override
  String get badgeDetailMadeBy => 'የሠራው';

  @override
  String get badgeDetailWatchSeriesAction => 'የድምቀቶች ተከታታይ ቪዲዮዎችን ይመልከቱ';

  @override
  String get badgeDetailRecipientsTitle => 'የተሰጠው ለ';

  @override
  String get badgeDetailNoRecipients => 'እስካሁን ማንም የለውም።';

  @override
  String get badgeDetailAwardAction => 'ይህን ባጅ ስጥ';

  @override
  String get badgeDetailEditAction => 'ባጅ አርትዕ';

  @override
  String get badgeDetailShareAction => 'አጋራ';

  @override
  String badgeDetailShareMessage(String link) {
    return 'ይህን ባጅ በDivine ተመልከት፦ $link';
  }

  @override
  String get badgeDetailRevokeAction => 'ባጁን መልስ';

  @override
  String get badgeDetailRevokeTitle => 'ይህን ባጅ ትመልሰዋለህ?';

  @override
  String get badgeDetailRevokeBody =>
      'ይህ ሪሌዮች ለዚህ ሰው የሰጠኸውን ሽልማት እንዲያስወግዱ ይጠይቃል። ሪሌዮች ሊከለክሉ ይችላሉ፣ ባጁን በመገለጫቸው ላይ ሰክተውት ከሆነም እስኪያስወግዱት ድረስ እዚያው ይቆያል። ለማንኛውም አይነገራቸውም።';

  @override
  String get badgeDetailRevokeSelfBody =>
      'ይህ ሪሌዮች ለራስህ የሰጠኸውን ሽልማት እንዲያስወግዱ ይጠይቃል፣ ባጁንም ከመገለጫህ ላይ ያነሳል። ሪሌዮቹ ስረዛውን ካልተቀበሉት ምንም አይለወጥም።';

  @override
  String get badgeDetailRevokeConfirm => 'መልስ';

  @override
  String get badgeDetailRevokeSuccess => 'ባጁ ተመልሷል';

  @override
  String get badgeDetailBlockClaimantsAction => 'የባጅ ጠያቂዎችን አግድ';

  @override
  String get badgeDetailBlockClaimantsTitle => 'የባጅ ጠያቂዎችን አግድ';

  @override
  String get badgeDetailBlockClaimantsLoadError => 'ይህን ባጅ የጠየቁትን መጫን አልተቻለም';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle => 'አሁን ይህን ባጅ የጠየቀ የለም';

  @override
  String get badgeDetailBlockClaimantsEmptyBody => 'ለማገድ የአሁን ጠያቂዎችን አላገኘንም።';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count መለያዎች ይታገዱ?',
      one: '$count መለያ ይታገድ?',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'ይህ አሁን ይህን ባጅ የጠየቁትን $count መለያዎች ያግዳል። ፖስቶቻቸው ከፊዶችህ ይጠፋሉ፣ ማሳወቂያም አይደርሳቸውም።',
      one: 'ይህ አሁን ይህን ባጅ የጠየቀውን መለያ ያግዳል። ፖስቶቹ ከፊዶችህ ይጠፋሉ፣ ማሳወቂያም አይደርሰውም።',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count መለያዎች አግድ',
      one: '$count መለያ አግድ',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => 'ወደፊት ባጁን የሚቀበሉትን አግድ';

  @override
  String get badgeAutoBlockHelp =>
      'ሲመለሱ ይህ መሣሪያ ባጁን አዲስ የተቀበሉትን ይፈትሻል። እገዳዎች በመሣሪያዎች መካከል ይመሳሰላሉ። በደህንነት ውስጥ ቢያጠፉትም ነባር እገዳዎች ይቆያሉ።';

  @override
  String get badgeAutoBlockEnabled => 'ለዚህ ባጅ ራስሰር እገዳ በርቷል።';

  @override
  String get badgeDetailBlockClaimantsSuccess => 'የባጅ ጠያቂዎች ታግደዋል';

  @override
  String get badgeDetailBlockClaimantsFailure => 'የባጅ ጠያቂዎችን ማገድ አልተቻለም';

  @override
  String get badgeDetailLoadError => 'ይህን ባጅ መጫን አልተቻለም';

  @override
  String get badgeDetailMissing => 'ይህን ባጅ በየትኛውም ሪሌይ ላይ አላገኘነውም።';

  @override
  String get badgeDetailActionError => 'አልተሳካም';

  @override
  String get badgeAwardTitle => 'ባጅ ስጥ';

  @override
  String get badgeAwardPickAction => 'ሰዎችን ምረጥ';

  @override
  String get badgeAwardManualLabel => 'ወይም ቁልፎችን ለጥፍ';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => 'ቢያንስ አንድ ሰው ምረጥ።';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ለ$count ሰዎች ስጥ',
      one: 'ለ$count ሰው ስጥ',
      zero: 'ባጅ ስጥ',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => 'ስጥ';

  @override
  String get badgeAwardToProfileAwarded => 'ተሰጥቷል';

  @override
  String get badgeAwardToProfileSuccess => 'ባጁ ተሰጥቷል';

  @override
  String get profileBadgeAwardedBy => 'የሰጠው';

  @override
  String get profileBadgeRecipients => 'ተቀባዮች';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '+$count ተጨማሪ';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return '$name ባጅ';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => 'ባጅ';

  @override
  String get profileBadgeFooterBody =>
      'ባጆች በNostr ላይ ማንኛውም ሰው መፍጠር የሚችላቸው ትንንሽ ሽልማቶች ናቸው። ለጓደኛ፣ ለፈጣሪ ወይም ቀንህን ላሳመረልህ ሰው አንዷን ስጥ።';

  @override
  String get profileBadgeFooterLink => 'የራስህን ባጅ ሥራ';

  @override
  String get minorAccountReviewWelcomePageTitle => 'የቤተሰብ መመሪያ';

  @override
  String get minorAccountReviewWelcomeTitle => 'እስካሁን 16 አልሞላህም? ችግር የለም።';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle => 'አንድ ተጨማሪ ደረጃ ያስፈልገናል';

  @override
  String get minorAccountReviewModerationBody =>
      'ይህ መለያ ከ16 ዓመት በታች የሆነ ሰው ሊሆን ስለሚችል በጥልቀት እንድንመለከተው ተጠይቀናል። ይህ ሂደት ቀጣይ ደረጃዎችን በግል ይይዛል፣ ለዕድሜህ ወደሚስማማው መንገድም ይመራሃል።';

  @override
  String get minorAccountReviewRulesTitle => 'ደንቦቹ በሁሉም ቦታ አንድ አይደሉም';

  @override
  String get minorAccountReviewRulesBody =>
      'የተለያዩ አገሮችና ክልሎች ታዳጊዎች ማኅበራዊ ሚዲያን እንዴት እንደሚጠቀሙ በተለያየ መንገድ ይመለከቱታል። ስለዚህ ቤተሰቦች ትንሽ እንዲረጋጉ፣ እውነታዎቹን እንዲያረጋግጡና ቀጣዩን ደረጃ አብረው እንዲመርጡ እንጠይቃለን።';

  @override
  String get minorAccountReviewApproachTitle => 'Divine እንዴት እንደሚያየው';

  @override
  String get minorAccountReviewApproachBody =>
      'ጤናማ የቴክኖሎጂ ልማዶች የሚመጡት ቆም ብሎ በማሰብና ትኩረትን ወደ የተሻሉ ነገሮች በመመለስ እንጂ ልጆችን በመሰለልና ወላጆችን ጠባቂ በማድረግ አይደለም ብለን እናምናለን። ጥናቶችም ይህንኑ ይደግፋሉ።';

  @override
  String get minorAccountReviewLearnMoreTitle => 'ለቤተሰቦች ተጨማሪ';

  @override
  String get minorAccountReviewKidsPolicyCta => 'የDivineን የልጆች ፖሊሲ አንብብ';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      'ታዳጊዎች ማኅበራዊ ሚዲያን በበለጠ ደኅንነት እንዲጠቀሙ የሚረዱ ተግባራዊ ምክሮችን፣ የውይይት መሣሪያዎችንና ግብዓቶችን ለማግኘት የDivine የቤተሰብ መመሪያን ጎብኝ።';

  @override
  String get minorAccountReviewFamilyResourcesCta => 'የቤተሰብ መመሪያዎችንና ምክሮችን አግኝ';

  @override
  String get minorAccountReviewFooter =>
      '16 ወይም ከዚያ በላይ ከሆንህና በስህተት እዚህ ከደረስክ፣ እውነተኛ ሰው እንዲመረምረው የDivine ድጋፍን አግኝ።';

  @override
  String get minorAccountReviewTitle => 'የመለያ ግምገማ';

  @override
  String get minorAccountReviewCheckingStatusTitle => 'የመለያ ሁኔታ በመፈተሽ ላይ...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'የዚህን መለያ የአሁኑን የግምገማ ሁኔታ እስክናረጋግጥ እባክህ ጠብቅ።';

  @override
  String get minorAccountReviewDefaultTitle => 'የመለያ ግምገማ ያስፈልጋል';

  @override
  String get minorAccountReviewDefaultBody =>
      'ይህ መለያ Divineን በመደበኛነት ከመጠቀሙ በፊት ልንገመግመው ይገባል።';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'የጉዳይ መለያ፦ $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'የጉዳይ መለያ';

  @override
  String get minorAccountReviewRestrictionsTitle => 'አሁን የተገደበው ምንድን ነው';

  @override
  String get minorAccountReviewRestrictionPosting => 'መለጠፍና ማተም ቆመዋል';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'አስተያየቶች፣ መውደዶች፣ ድጋሚ ልጥፎችና መከታተያዎች ቆመዋል';

  @override
  String get minorAccountReviewRestrictionMessaging =>
      'መደበኛ መልእክቶችን መጀመር ወይም መመለስ ቆሟል';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'ድጋፍና የቁጥጥር መልእክትህ አሁንም ይገኛሉ';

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
  String get minorAccountReviewOpenModerationMessage => 'የቁጥጥር መልእክቱን ክፈት';

  @override
  String get minorAccountReviewOpenReviewPage => 'የግምገማ ገጹን ክፈት';

  @override
  String get minorAccountReviewCheckAgain => 'እንደገና ፈትሽ';

  @override
  String get minorAccountReviewLogOut => 'ውጣ';

  @override
  String get minorAccountReviewNextStepTitle => 'ቀጣይ ደረጃ';

  @override
  String get minorAccountReviewNextStepBody =>
      'በዚህ ግምገማ እርዳታ ከፈለግህ የድጋፍ ማዕከሉን ወይም የቁጥጥር መልእክትህን ክፈት።';

  @override
  String get minorAccountReviewInProgressTitle => 'ግምገማው በሂደት ላይ ነው';

  @override
  String get minorAccountReviewInProgressBody =>
      'ለአሁኑ የሚያስፈልገን አለን። መደበኛውን የመለያ መዳረሻ ከመመለሱ በፊት ቡድናችን ይህን ጉዳይ እየገመገመ ነው።';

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
  String get minorAccountReviewUnder13Title => 'ከ13 ዓመት በታች መለያዎች';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'ይህ መለያ ከ13 ዓመት በታች የሆነ ሰው ከሆነ፣ ወላጅ ወይም አሳዳጊ ወደ $supportEmail ኢሜይል መላክና የጉዳይ መለያውን ማካተት አለበት።';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle => 'ገና መለያ ልንሰጥህ አንችልም';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine ከ13 ዓመት በታች ላሉ ልጆች የተሠራ አይደለም፣ በዓለም ዙሪያ ያሉ የማኅበራዊ ሚዲያ ደንቦችም እጃችንን ያስራሉ።\n\nበኢንተርኔት ላይ ብዙ ነገሮች የፈለግከውን ለማግኘት እንድትዋሽ ይገፋፉሃል፣ እኛ ደግሞ ይህን እንጠላለን። ለሕይወት የተሳሳተ ትምህርት ነው፣ እዚህም አናስተምርህም።';

  @override
  String get minorAccountReviewUnder13FamilyTitle => 'ቤተሰብህ በምትኩ ምን ማድረግ ይችላል';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      'ወላጅ ወይም አሳዳጊ መለያውን ይዞ መለጠፍ ይችላል፣ አንተም ከእነሱ ጋር በቪዲዮዎቹ ውስጥ በእርግጠኝነት መሆን ትችላለህ። ቤተሰቦች Divineን ለእነሱ በሚስማማ መንገድ እንዲደሰቱበት እንፈልጋለን።';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => '13 ዓመት ስትሞላህ';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'በምትኖርበት ቦታ ባሉ ደንቦች መሠረት፣ ተመልሰህ የራስህን መለያ ማመልከት ትችል ይሆናል። በዚያን ጊዜ ከ13 እስከ 15 ከሆንክ የወላጅ ወይም የአሳዳጊ ፈቃድ ያስፈልግሃል።';

  @override
  String get minorAccountReviewUnder13HonestyTitle =>
      'ለምን ወደ ኋላ ጠቅ አድርግ ብቻ እንደማንልህ';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'አብዛኛው የበይነመረብ ክፍል ሰዎችን በሩን ለማለፍ የሚያስፈልገውን ማንኛውንም ነገር በመናገር እንዲሸለሙ ተዘጋጅቷል። ይህ ጥሩ ነው ብለን አናስብም። አዎ፣ ወደ ኋላ ተመልሰህ ከዕድሜህ በላይ ነኝ ልትል ትችላለህ፣ ግን ያ ታማኝ አይሆንም፣ እናም የፈለግከውን ለማግኘት ውሸት እንድትዋሽ አናሠለጥንህም።';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      'ወጣቶች Divine ን ለእነሱ እና በዙሪያቸው ላሉ ሰዎች ጤናማ እና አዎንታዊ በሆኑ መንገዶች እንዲጠቀሙ ለመርዳት እየሞከርን ነው። እንዲሁም በተለያዩ ቦታዎች የተለያዩ ህጎችን መከተል አለብን። ስለዚህ ዕድሜህ ከ13 በታች ከሆነ፣ መልሱ ዛሬ የራስህ መለያ ሊኖርህ አይችልም የሚል ነው።';

  @override
  String get minorAccountReviewParentSupportInstructions => 'የወላጅ ድጋፍ መመሪያዎች';

  @override
  String get minorAccountReviewErrorTitle => 'የመለያህን የግምገማ ሁኔታ መጫን አልቻልንም።';

  @override
  String get minorAccountReviewErrorBody => 'እባክህ ከጥቂት ቆይታ በኋላ እንደገና ሞክር።';

  @override
  String get minorAccountReviewTryAgain => 'እንደገና ሞክር';

  @override
  String get minorAccountReviewBackToReview => 'ወደ መለያ ግምገማ ተመለስ';

  @override
  String get minorAccountReviewUnder13SupportTitle => 'የወላጅ ድጋፍ';

  @override
  String get minorAccountReviewUnder13Heading =>
      'ወላጅ ወይም አሳዳጊ Divineን ማግኘት አለበት';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      'ከ13 ዓመት በታች ሳይሆኑ ለማይቀሩ መለያዎች፣ ቀጣዩ ደረጃ የወላጅ ወይም የአሳዳጊ ኢሜይል ግንኙነት ነው።';

  @override
  String get minorAccountReviewSupportEmailLabel => 'የድጋፍ ኢሜይል';

  @override
  String get minorAccountReviewCopySupportEmail => 'የድጋፍ ኢሜይሉን ቅዳ';

  @override
  String get minorAccountReviewSupportEmailCopied => 'የድጋፍ ኢሜይሉ ተቀድቷል';

  @override
  String get minorAccountReviewCopyCaseId => 'የጉዳይ መለያውን ቅዳ';

  @override
  String get minorAccountReviewCaseIdCopied => 'የጉዳይ መለያው ተቀድቷል';

  @override
  String get minorAccountReviewUnavailable => 'አይገኝም';

  @override
  String get minorAccountReviewUnder13Instructions =>
      'ወላጁ ወይም አሳዳጊው የጉዳይ መለያውን እንዲያካትትና ስለዚህ የመለያ ግምገማ Divineን እያገኘ መሆኑን እንዲያብራራ ጠይቅ።';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return 'ለጉዳይ $caseId ከ13 ዓመት በታች የመለያ ግምገማ';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'ሰላም የDivine ድጋፍ ቡድን፣\n\nከ13 ዓመት በታች የሆነ ልጅ ወላጅ ወይም አሳዳጊ ነኝ፣ ስለ መለያ ግምገማ ጉዳይ $caseId እያገኘኋችሁ ነው።\n\nአመሰግናለሁ።';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle =>
      'የአካለ መጠን ያልደረሰ መለያ ግምገማ ማስመሰያ';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => 'የአሁኑ ሁኔታ';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return 'የተገደበ ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'ንቁ';

  @override
  String get devOptionsMinorReviewStateLoading => 'በመጫን ላይ...';

  @override
  String get devOptionsMinorReviewStateError => 'ሁኔታውን በመጫን ላይ ስህተት';

  @override
  String get devOptionsMinorReviewClearTitle => 'የማስመሰያ ሽፋንን አጽዳ';

  @override
  String get devOptionsMinorReviewClearSubtitle =>
      'እንደገና የኋላ አገልግሎቱን ወይም ነባሪውን ንቁ ሁኔታ ተጠቀም';

  @override
  String get devOptionsMinorReviewTeenTitle => 'የ13–15 ግምገማ ጉዳይ አስመስል';

  @override
  String get devOptionsMinorReviewTeenSubtitle => 'የተገደበ መለያ ከወላጅ አድራሻ መንገድ ጋር';

  @override
  String get devOptionsMinorReviewUnder13Title => 'ከ13 በታች የድጋፍ ጉዳይ አስመስል';

  @override
  String get devOptionsMinorReviewUnder13Subtitle =>
      'የተገደበ መለያ በወላጅ ኢሜይል ብቻ መመሪያዎች';

  @override
  String get devOptionsMinorReviewClearedToast =>
      'የአካለ መጠን ያልደረሰ መለያ ግምገማ ማስመሰያ ጸድቷል';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      'የተመሰለው ከ13 በታች የድጋፍ ጉዳይ በርቷል';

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
  String get devOptionsProtectedMinorSimulationTitle => 'የተጠበቀ ታዳጊ ማስመሰያ';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => 'የአሁኑ ሁኔታ';

  @override
  String get devOptionsProtectedMinorStateProtected => 'የተጠበቀ ታዳጊ (13–15)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => 'ያልተጠበቀ';

  @override
  String get devOptionsProtectedMinorStateLoading => 'በመጫን ላይ…';

  @override
  String get devOptionsProtectedMinorStateError => 'ሁኔታውን በማንበብ ላይ ስህተት';

  @override
  String get devOptionsProtectedMinorOverrideNone => 'ሽፋን የለም (እውነተኛ የመለያ ሁኔታ)';

  @override
  String get devOptionsProtectedMinorOverrideProtected => 'ሽፋን፦ የተጠበቀ ተገዷል';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected => 'ሽፋን፦ ያልተጠበቀ ተገዷል';

  @override
  String get devOptionsProtectedMinorSimulateTitle => 'የተጠበቀ ታዳጊ አስመስል (13–15)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      'የ#175/#176 ጥበቃዎችን ለመፈተሽ የተጠበቀ-ታዳጊ ሁኔታን አስገድድ';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle => 'አዋቂ አስመስል';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      'ያልተጠበቀን አስገድድ (ግልጽ አሉታዊ፣ ሽፋን ከሌለው የተለየ)';

  @override
  String get devOptionsProtectedMinorClearTitle => 'ሽፋኑን አጽዳ';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'ወደ እውነተኛው በKeycast የሚመራ የመለያ ሁኔታ ተመለስ';

  @override
  String get devOptionsProtectedMinorEnabledToast => 'የተጠበቀ-ታዳጊ ሁኔታ ተገዷል';

  @override
  String get devOptionsProtectedMinorNonMinorToast => 'የተጠበቀ-ታዳጊ ሁኔታ ጠፍቷል';

  @override
  String get devOptionsProtectedMinorClearedToast => 'የተጠበቀ-ታዳጊ ሽፋን ጸድቷል';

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
  String get commentsRecordVideoButtonLabel => 'የቪዲዮ አስተያየት ቅረጽ';

  @override
  String get commentsOpenVideoLabel => 'የቪዲዮ አስተያየት ክፈት';

  @override
  String get commentsMuteVideoReplyLabel => 'የቪዲዮ ምላሽን ዝም አድርግ';

  @override
  String get commentsUnmuteVideoReplyLabel => 'የቪዲዮ ምላሽን ድምጽ አስጀምር';

  @override
  String get commentsOpenReplyParentLabel => 'ይህ የሚመልስበትን ቪዲዮ ክፈት';

  @override
  String get commentsReplyParentSectionTitle => 'ምላሽ ለ';

  @override
  String commentsReplyParentLabel(String target) {
    return 'ምላሽ ለ $target';
  }

  @override
  String get commentsReplyParentFallbackLabel => 'ምላሽ ለ ቪዲዮ';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return 'የተረጋገጠ $platform መለያ: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => 'የተረጋገጡ መለያዎች';

  @override
  String get profileEditGetVerifiedCta => 'ተረጋግጥ';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'ሰዎች በእርግጥ አንተ መሆንህን እንዲያውቁ የማህበራዊ ሚዲያ መለያዎችህን አገናኝ።';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'ድረ-ገጹን ጎብኝ፦ $url';
  }

  @override
  String get profileCouldNotOpenWebsite => 'ድረ-ገጹን መክፈት አልተቻለም';

  @override
  String get videoMetadataEditCoverTitle => 'ሽፋን አርትዕ';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel => 'የሽፋን ለውጦችን አስወግድ';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      'የተመረጠውን ፍሬም እንደ ቪዲዮ ሽፋን ተጠቀም';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'የሽፋን ፍሬም ለመምረጥ በቪዲዮው ውስጥ ፈልግ';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return 'ክፍል $number ከ$count';
  }

  @override
  String get videoEditorSeriesAddCut => 'እዚህ ቁረጥ';

  @override
  String get videoEditorSeriesRemoveCut => 'ቁርጥን አስወግድ';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return 'በክፍል $first እና በክፍል $second መካከል ያለ ቁርጥ';
  }

  @override
  String get videoRecorderSixtySecondsMode => '60s ተከታታይ';

  @override
  String get videoRecorderSixtySecondsTitle => 'አንድ ደቂቃ፣ በክፍሎች';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'የDivine ቪዲዮዎች ቢበዛ 6.3 ሰከንድ ናቸው፣ ስለዚህ ደቂቃህ ተቆርጦ በቅደም ተከተል እንደ ተከታታይ በሚለጠፉ ክፍሎች ይከፈላል። ሌላ አቆራረጥ ትፈልጋለህ? በአርታዒው ውስጥ ቁርጦቹን አንቀሳቅስ ወይም ጨምር።';

  @override
  String get videoMetadataTagsPickerSearchHint => 'መለያዎችን ይፈልጉ ወይም ያክሉ';

  @override
  String get videoMetadataTagsPickerEmptyHint => 'ሰዎች ቪዲዮዎን እንዲያገኙ መለያዎችን ያክሉ';

  @override
  String get videoMetadataTagsPickerNoResults => 'ተዛማጅ መለያዎች የሉም';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'ሃሽታጎች እስከ $max ቁምፊዎች ሊኖራቸው ይችላሉ።',
      one: 'ሃሽታጎች እስከ $max ቁምፊ ሊኖራቸው ይችላሉ።',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'እስከ $max ሃሽታጎች ማከል ይችላሉ።',
      one: 'እስከ $max ሃሽታግ ማከል ይችላሉ።',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'እስከ $max ሃሽታጎች ማከል ይችላሉ።',
      one: 'እስከ $max ሃሽታግ ማከል ይችላሉ።',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ቦታ ለማስለቀቅ $count ሃሽታጎችን ያስወግዱ።',
      one: 'ቦታ ለማስለቀቅ አንዱን ያስወግዱ።',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'ከ$max ቁምፊዎች $count',
      one: 'ከ$max ቁምፊ $count',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return '\"#$tag\" ያክሉ';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag፣ በቪዲዮዎ ውስጥ ካለ ስቲከር';
  }

  @override
  String get authUnder16Prefix => 'እስካሁን 16 አልሆንክም? ችግር የለም። ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'ምክንያቱ ይኸው';

  @override
  String get generalSettingsHoldToRecord => 'ለቀረጻ ይያዙ';

  @override
  String get generalSettingsHoldToRecordSubtitle => 'ሲይዙ ቀረጻ ይጀምራል፣ ሲለቁ ይቆማል';

  @override
  String get settingsBackUpRecordings => 'ቀረጻዎችን ወደ ጋለሪ ምትኬ ማስቀመጥ';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      'የእያንዳንዱን አዲስ ቀረጻ ቅጂ በጋለሪዎ ያስቀምጣል። ሌሎች መተግበሪያዎች እና የደመና የፎቶ ምትኬዎች እዚያ ሊያዩት ይችላሉ።';

  @override
  String get settingsMirrorFrontCamera => 'የፊት ካሜራ ማንጸባረቅ';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      'የፊት ካሜራ ቅንጥቦችን ቅድመ ዕይታው በሚያሳያቸው መልኩ ያስቀምጣል። በቀረጻው ውስጥ ያለ ጽሑፍ ተገልብጦ ይነበባል።';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ቪዲዮዎች ወደ መገለጫዎ ታትሟቸዋል',
      one: 'ቪዲዮ ወደ መገለጫዎ ታትሟል',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'መልእክት ላክ';

  @override
  String get emojiPickerSearchHint => 'ፍለጋ';

  @override
  String get emojiCategoryRecent => 'የቅርብ ጊዜ';

  @override
  String get emojiCategorySmileys => 'ፈገግታዎች እና ሰዎች';

  @override
  String get emojiCategoryAnimals => 'እንስሳት እና ተፈጥሮ';

  @override
  String get emojiCategoryFood => 'ምግብ እና መጠጥ';

  @override
  String get emojiCategoryActivities => 'እንቅስቃሴዎች';

  @override
  String get emojiCategoryTravel => 'ጉዞ እና ቦታዎች';

  @override
  String get emojiCategoryObjects => 'ቁሶች';

  @override
  String get emojiCategorySymbols => 'ምልክቶች';

  @override
  String get emojiCategoryFlags => 'ባንዲራዎች';

  @override
  String get videoEditorMarkerLabel => 'ማርከር';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel => 'የጊዜ መስመር ማርከር አክል';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel =>
      'የጊዜ መስመር ማርከር አስወግድ';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      'በማጫወቻ ቦታ ያለውን ማርከር አስወግድ';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => 'ማርከሩን ይሰርዙ?';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'ይህ ማርከሩን ከጊዜ መስመሩ ያስወግዳል። አርትዖትዎ እንዳለ ይቀራል።';

  @override
  String get videoEditorVolumeLongPressHint => 'ሁሉንም ትራኮች ያጥፉ ወይም ያብሩ';

  @override
  String get videoEditorSplitFailed => 'መከፋፈሉ አልተሳካም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get videoEditEditSubtitles => 'የትርጉም ጽሑፎችን አርትዕ';

  @override
  String get subtitleEditorTitle => 'የትርጉም ጽሑፎችን አርትዕ';

  @override
  String get subtitleEditorSave => 'አስቀምጥ';

  @override
  String get subtitleEditorProcessing =>
      'የትርጉም ጽሑፎች አሁንም እየተፈጠሩ ነው። ከአፍታ በኋላ ተመልሰው ይመልከቱ።';

  @override
  String get subtitleEditorNoSpeech =>
      'በዚህ ቪዲዮ ውስጥ ንግግር አልተገኘም፤ ስለዚህ የሚጻፍ ትርጉም የለም።';

  @override
  String get subtitleEditorWriteOwn => 'እራስዎ ይጻፉ';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'ይህ ቪዲዮ አስቀድሞ የትርጉም ጽሑፎች አሉት። አዲስ ከጻፉ፣ ማስቀመጥ የቀድሞዎቹን ይተካል።';

  @override
  String get subtitleEditorAddCue => 'መስመር ያክሉ';

  @override
  String get subtitleEditorRemoveCue => 'ይህን መስመር ያስወግዱ';

  @override
  String get subtitleEditorPreviewUnavailable =>
      'ቪዲዮው አሁን ሊጫወት አልቻለም፣ ግን አሁንም መግለጫ ጽሑፎቹን ማስተካከል ይችላሉ።';

  @override
  String get subtitleEditorPlayPreview => 'ቪዲዮውን ያጫውቱ';

  @override
  String get subtitleEditorPausePreview => 'ቪዲዮውን ያቁሙ';

  @override
  String get subtitleEditorInvalidHint =>
      'እያንዳንዱ መስመር ጽሑፍና ከመጀመሪያው በኋላ የሆነ መጨረሻ ያስፈልገዋል።';

  @override
  String get subtitleEditorLoadError => 'የትርጉም ጽሑፎችን መጫን አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get subtitleEditorSaveSuccess => 'የትርጉም ጽሑፎች ተዘምነዋል';

  @override
  String get subtitleEditorSaveError => 'የትርጉም ጽሑፎችን ማስቀመጥ አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get subtitleEditorRetry => 'እንደገና ሞክር';

  @override
  String get subtitleEditorCueHint => 'የመግለጫ ጽሑፍ';

  @override
  String get imageCropEditorRotateLabel => 'አሽከርክር';

  @override
  String get imageCropEditorFlipLabel => 'ግልብጥ';

  @override
  String get imageCropEditorResetLabel => 'ዳግም አስጀምር';

  @override
  String get imageCropEditorCloseSemanticLabel => 'መከርከምን ሰርዝ';

  @override
  String get imageCropEditorDoneSemanticLabel => 'መከርከምን ተግብር';

  @override
  String get imageCropEditorProcessing => 'መከርከም በመተግበር ላይ…';

  @override
  String get backgroundUploadNotificationTitle => 'ቪዲዮ በመስቀል ላይ';

  @override
  String get monetizationSettingsTitle => 'የፈጣሪ ድጋፍ';

  @override
  String get monetizationSettingsSubtitle => 'የጉርሻና የደንበኝነት ምዝገባ አገናኞችን አክል';

  @override
  String get monetizationSettingsIntroTitle => 'የውጭ አገናኞች ብቻ';

  @override
  String get monetizationSettingsIntroBody =>
      'አንተ የምትቆጣጠራቸውን መድረሻዎች አክል። Divine ክፍያውን ፈጽሞ አያስተናግድም፣ በእነዚህ አገናኞችም በመተግበሪያ ውስጥ ያለ ይዘት አይከፍትም።';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'በመገለጫህ ላይ $count ንቁ አገናኞች',
      one: 'በመገለጫህ ላይ $count ንቁ አገናኝ',
    );
    return '$_temp0';
  }

  @override
  String get monetizationSettingsTipSection => 'ጉርሻ ላክ';

  @override
  String get monetizationSettingsSubscriptionSection => 'ደንበኛ ሁን / ደግፍ';

  @override
  String get monetizationSettingsSave => 'የድጋፍ አገናኞችን አስቀምጥ';

  @override
  String get monetizationSettingsSaving => 'በማስቀመጥ ላይ...';

  @override
  String get monetizationSettingsSaved => 'የድጋፍ አገናኞች ተዘምነዋል';

  @override
  String get monetizationSettingsSaveFailed =>
      'የድጋፍ አገናኞችን ማስቀመጥ አልተቻለም። ግንኙነትህን አረጋግጥና እንደገና ሞክር።';

  @override
  String get monetizationSettingsErrorEmpty => 'መለያ ወይም URL አክል።';

  @override
  String get monetizationSettingsErrorInvalid => 'ይህ አገናኝ ትክክል አይመስልም።';

  @override
  String get monetizationSettingsErrorWrongProvider =>
      'ለዚህ አቅራቢ የሚሆን አገናኝ ተጠቀም።';

  @override
  String get monetizationSettingsHintCashApp => '\$cashtag ወይም የcash.app አገናኝ';

  @override
  String get monetizationSettingsHintPayPal => 'የPayPal.me መለያ ወይም አገናኝ';

  @override
  String get monetizationSettingsHintVenmo => 'የVenmo መለያ ወይም አገናኝ';

  @override
  String get monetizationSettingsHintPatreon => 'የPatreon መለያ ወይም አገናኝ';

  @override
  String get monetizationSettingsHintSubstack => 'የSubstack ጎራ ወይም አገናኝ';

  @override
  String get monetizationSettingsHintMedium => 'የMedium መለያ ወይም አገናኝ';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'የOpen Collective መለያ ወይም አገናኝ';

  @override
  String get profileSupportSheetTitle => 'ይህን ፈጣሪ ደግፍ';

  @override
  String get profileSupportSheetBody =>
      'እነዚህ አገናኞች ከDivine ውጭ ይከፈታሉ። እዚህ ያለ ምንም ነገር በመተግበሪያው ውስጥ ይዘት አይከፍትም።';

  @override
  String get profileSupportTipSection => 'ጉርሻ ላክ';

  @override
  String get profileSupportSubscriptionSection => 'ደንበኛ ሁን / ደግፍ';

  @override
  String get profileSupportButtonLabel => 'ደግፍ';

  @override
  String get monetizationTipsSettingsTitle => 'ጉርሻዎች';

  @override
  String get monetizationTipsSettingsSubtitle => 'አማራጭ የጉርሻ አገናኞችን አክል';

  @override
  String get monetizationTipsSettingsIntroTitle => 'አማራጭ ጉርሻዎች ብቻ';

  @override
  String get monetizationTipsSettingsIntroBody =>
      'ጉርሻዎች በተጠቃሚዎች መካከል የሚደረጉ አማራጭ ስጦታዎች ናቸው። በDivine ውስጥ ይዘት፣ የደንበኝነት ምዝገባ፣ ባህሪያት፣ ደረጃ፣ ታይነት ወይም መዳረሻ አይከፍቱም።';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'በመገለጫህ ላይ $count ንቁ የጉርሻ አገናኞች',
      one: 'በመገለጫህ ላይ $count ንቁ የጉርሻ አገናኝ',
    );
    return '$_temp0';
  }

  @override
  String get monetizationTipsSettingsSave => 'የጉርሻ አገናኞችን አስቀምጥ';

  @override
  String get monetizationTipsSettingsSaved => 'የጉርሻ አገናኞች ተዘምነዋል';

  @override
  String get profileTipButtonLabel => 'ጉርሻ';

  @override
  String get profileTipSheetTitle => 'ለዚህ ፈጣሪ ጉርሻ ስጥ';

  @override
  String get profileTipSheetBody =>
      'የጉርሻ አገናኞች ከDivine ውጭ ይከፈታሉ። አማራጭ ናቸው፣ በDivine ውስጥም ይዘት፣ የደንበኝነት ምዝገባ፣ ባህሪያት ወይም መዳረሻ አይከፍቱም።';

  @override
  String get settingsStorageTitle => 'ማከማቻ';

  @override
  String get settingsStorageUsedByDivine => 'Divine የሚጠቀመው';

  @override
  String get settingsStorageCacheLegend => 'መሸጎጫ';

  @override
  String get settingsStorageOtherLegend => 'ሌሎች መተግበሪያዎችና ሲስተም';

  @override
  String get settingsStorageFreeLegend => 'ነፃ ቦታ';

  @override
  String get settingsStorageFreeUpSpace => 'ቦታ አስለቅቅ';

  @override
  String settingsStorageFreeUpButton(String size) {
    return '$size አስለቅቅ';
  }

  @override
  String get settingsStorageFreeUpHint => 'የእርስዎ ክሊፖችና ረቂቆች ይቆያሉ።';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return '$size ይለቀቅ?';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'ይህ የተሸጎጡ ቪዲዮዎችን፣ ድንክዬዎችን እና ማንኛውም ክሊፕ ወይም ረቂቅ የማይጠቀምባቸውን ፋይሎች ያስወግዳል። የእርስዎ ክሊፖችና ረቂቆች ይቆያሉ።';

  @override
  String get settingsStorageFreeUpConfirmAction => 'አስለቅቅ';

  @override
  String settingsStorageFreedUp(String size) {
    return '$size ተለቋል';
  }

  @override
  String get settingsStorageVideoCacheTitle => 'የቪዲዮ መሸጎጫ';

  @override
  String get settingsStorageVideoCacheDescription =>
      'የሚመለከቷቸው ቪዲዮዎች በሚቀጥለው ጊዜ ወዲያውኑ እንዲጀምሩ ለተወሰነ ጊዜ ይቀመጣሉ።';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return 'ራስ-ሰር፣ እስከ $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return 'እስከ $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => 'ችግሮችን ፍታ';

  @override
  String get settingsStorageFixProblemsSubtitle =>
      'ክሊፖችዎን ይፈትሹ ወይም የመተግበሪያ ውሂብን ዳግም ያስጀምሩ';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ክሊፖች መጫወት አይችሉም',
      one: '$count ክሊፕ መጫወት አይችልም',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle =>
      'የቪዲዮ ፋይሉ የለም። ለማስወገድ መታ ያድርጉ።';

  @override
  String settingsStorageTrashTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count የተሰረዙ ክሊፖች',
      one: '$count የተሰረዘ ክሊፕ',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'አሁንም $size ይይዛሉ። መጣያውን ባዶ ለማድረግ መታ ያድርጉ።';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'ይህ በዚህ መሣሪያ ላይ ካሉ ሌሎች መለያዎችዎ የመጡ ክሊፖችንም ያካትታል።';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ቅጂዎች በቤተ-መጻሕፍትዎ ውስጥ የሉም',
      one: '$count ቅጂ በቤተ-መጻሕፍትዎ ውስጥ የለም',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '$size ጥቅም ላይ ውሏል። ለመሰረዝ መታ ያድርጉ።';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ቅጂዎች ይሰረዙ?',
      one: '$count ቅጂ ይሰረዝ?',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'እነዚህን ቅጂዎች ምንም ክሊፕ ወይም ረቂቅ አይጠቀማቸውም፣ ግን አሁንም የእርስዎ ቪዲዮዎች ናቸው። መሰረዛቸው $size ያስለቅቃል። ይህ መመለስ አይቻልም።',
      one:
          'ይህን ቅጂ ምንም ክሊፕ ወይም ረቂቅ አይጠቀመውም፣ ግን አሁንም የእርስዎ ቪዲዮ ነው። መሰረዙ $size ያስለቅቃል። ይህ መመለስ አይቻልም።',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => 'ቅጂዎቹ ተሰርዘዋል';

  @override
  String get settingsStorageChecking => 'በመፈተሽ ላይ…';

  @override
  String get settingsStorageMeasuring => 'በማስላት ላይ…';

  @override
  String get settingsStorageContentSectionTitle => 'የእርስዎ ክሊፖችና ረቂቆች';

  @override
  String get settingsStorageLibraryDescription =>
      'የቪዲዮ ፋይላቸው የጠፋ የተበላሹ ክሊፖችን ፈትሽ።';

  @override
  String get settingsStorageScanButton => 'ቤተ-መጻሕፍትን ፈትሽ';

  @override
  String get settingsStorageLibraryHealthy => 'የተበላሹ ክሊፖች አልተገኙም';

  @override
  String get settingsStorageBrokenClipsRemoved => 'የተበላሹ ክሊፖች ተወግደዋል';

  @override
  String get settingsStorageError => 'የሆነ ችግር ተፈጥሯል';

  @override
  String get settingsStorageMaxVideoCacheLabel => 'ከፍተኛ የቪዲዮ መሸጎጫ';

  @override
  String get settingsStorageAutoCacheTitle => 'መጠኑን በራስ-ሰር ያስተካክሉ';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'ስልክዎ ሲሞላ ነፃ የማከማቻ ቦታ እንዲኖር ለማገዝ ይቀንሳል።';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return 'እስከ $size ለቪዲዮዎች በመጠቀም ላይ';
  }

  @override
  String get settingsStorageAutoCacheLowSpace =>
      'ስልክዎ ቦታ እያለቀበት ስለሆነ ከተለመደው ያነሰ';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ $count ቪዲዮዎች';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle => 'የተበላሹ ክሊፖችን ማስወገድ?';

  @override
  String get settingsStorageRepairDescription =>
      'መተግበሪያው በተደጋጋሚ የሚቋረጥ ወይም እንግዳ ባህሪ የሚያሳይ ከሆነ፣ የአካባቢ ውሂቡን ዳግም ማስጀመር አብዛኛውን ጊዜ ይፈታዋል። ክሊፖችህና ረቂቆችህ ይቀራሉ።';

  @override
  String get settingsStorageRepairButton => 'የመተግበሪያ ውሂብ ዳግም አስጀምር';

  @override
  String get settingsStorageRepairConfirmTitle => 'የመተግበሪያ ውሂብ ዳግም ይጀመር?';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'ይህ የተቀመጠ የፊድ ውሂብንና ጊዜያዊ ፋይሎችን ያጸዳል። ክሊፖችህ፣ ረቂቆችህ፣ ቅንብሮችህና መግቢያህ ይቀራሉ፣ ነገር ግን ከዚያ በኋላ መተግበሪያውን እንደገና ማስጀመር አለብህ።';

  @override
  String settingsStorageRepairFootprint(String size) {
    return '$size ይሰረዛል';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'ዳግም አስጀምር';

  @override
  String get settingsStorageRepairInProgress => 'ዳግም በማስጀመር ላይ…';

  @override
  String get settingsStorageRepairSuccess =>
      'ተጠናቋል — ለማጠናቀቅ መተግበሪያውን እንደገና አስጀምር።';

  @override
  String get settingsStorageRepairFailure =>
      'ሁሉንም ዳግም ማስጀመር አልተቻለም። እንደገና ካስጀመርክ በኋላ ሞክር።';

  @override
  String get nostrSettingsSignatureVerification => 'የፊርማ ማረጋገጫ';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'Divine የሬሌይ ክስተት ፊርማዎችን መቼ እንደሚፈትሽ ይምረጡ። የክስተት IDዎች ሁልጊዜ መጀመሪያ ይረጋገጣሉ።';

  @override
  String get nostrSettingsSignatureVerificationAll => 'ሁሉም ሬሌዮች';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      'በጣም ደህና። የእያንዳንዱን ሬሌይ ክስተት ፊርማ አረጋግጥ።';

  @override
  String get nostrSettingsSignatureVerificationUntrusted => 'ያልታመኑ ሬሌዮች';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      'ቀድሞ በተዋቀረው የሬሌይ ስብስብዎ ውስጥ ላሉ ሬሌዮች ፍተሻዎችን ዝለል።';

  @override
  String get nostrSettingsSignatureVerificationNonDivine => 'Divine ያልሆኑ ሬሌዮች';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'የDivine ሬሌዮችን እመን፣ የቀሩትን አረጋግጥ።';

  @override
  String get settingsCrosspostingTitle => 'ተሻግሮ ማተም';

  @override
  String get settingsCrosspostingSubtitle => 'ቪዲዮዎችዎን ወደ ሌሎች መድረኮች ያጋሩ';

  @override
  String get crosspostingSignInRequired => 'ተሻግሮ ማተምን ለማስተዳደር በDivine ይግቡ';

  @override
  String get crosspostingLoadFailed => 'የተሻግሮ ማተም ቅንብሮችዎ መጫን አልተቻለም';

  @override
  String get crosspostingNoPlatforms => 'አሁን ምንም የተሻግሮ ማተሚያ መድረክ የለም';

  @override
  String get crosspostingRetry => 'እንደገና ይሞክሩ';

  @override
  String get crosspostingNotConnected => 'አልተገናኘም';

  @override
  String get crosspostingConnected => 'ተገናኝቷል።';

  @override
  String get crosspostingNeedsReconnect => 'እንደገና መገናኘት ያስፈልገዋል';

  @override
  String get crosspostingConnect => 'ያገናኙ';

  @override
  String get crosspostingReconnect => 'እንደገና ገና';

  @override
  String get crosspostingDisconnect => 'ግንኙነቱን ያቋርጡ';

  @override
  String get crosspostingModeOff => 'ጠፍቷል';

  @override
  String get crosspostingModeManual => 'በእጅ';

  @override
  String get crosspostingModeManualSubtitle => 'ለእያንዳንዱ ቪዲዮ እርስዎ ይመርጣሉ';

  @override
  String get crosspostingModeAutomatic => 'ራስ-ሰር';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'ወደፊት የሚወጡ ቪዲዮዎች በራሳቸው ይለጠፋሉ — ይህን ካበሩ በኋላ የሚያትሙት ብቻ';

  @override
  String get crosspostingNotConnectedError =>
      'እንዴት እንደሚለጥፍ ለመቀየር መጀመሪያ ይህን መድረክ ያገናኙ።';

  @override
  String get crosspostingGenericError => 'የሆነ ችግር ተፈጥሯል። እንደገና ይሞክሩ።';

  @override
  String get crosspostingCallbackTimeoutError =>
      'ከመግቢያ ገጹ ምንም ምላሽ አልደረሰንም። እዚያ ጨርሰው ከሆነ ያድሱ — መለያዎ አስቀድሞ ተያይዞ ሊሆን ይችላል።';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return '$platform ተገናኝቷል';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return '$platform ማገናኘት አልተቻለም';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return 'ግንኙነቱ በ$platform ላይ ተሰርዟል';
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
      'ደጋፊዎች ለቪዲዮዎችና ለውይይት ተጨማሪ የተለጣፊ ስብስቦችን ያገኛሉ።';

  @override
  String get supporterJoinLabel => 'የDivine ደጋፊ ይሁኑ';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name $badge ናቸው';
  }

  @override
  String get supporterLightboxBadge => 'የDivine ደጋፊ';

  @override
  String get supporterLightboxBody =>
      'የበለጠ ክፍት እና ፈጠራ የተሞላ ኢንተርኔት እንዲኖር ራሱን የቻለውን መተግበሪያ ይደግፋሉ።';

  @override
  String get supporterLightboxBenefitIndependent => 'Divine ራሱን ችሎ እንዲቆይ ይረዳል';

  @override
  String get supporterLightboxBenefitFeatures => 'አዳዲስ አስደሳች ባህሪያትን ይደግፋል';

  @override
  String get supporterLightboxBenefitCommunity => 'የበለጠ ፈጠራ ያለው ማህበረሰብን ያጎለብታል';

  @override
  String get supporterLightboxMaybeLater => 'ምናልባት በኋላ';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'የDivine ደጋፊዎች';

  @override
  String get supporterTileSubtitle => 'Divineን በአማራጭ የደንበኝነት ምዝገባ ይደግፉ።';

  @override
  String get supporterHeroTitle => 'Divineን እንዲቀጥል ያድርጉ';

  @override
  String get supporterActiveBadge => 'የDivine ደጋፊ ነዎት። ይህንን ስላስቀጠሉ እናመሰግናለን።';

  @override
  String get supporterPreparingCheckout => 'ክፍያ እየተዘጋጀ ነው…';

  @override
  String get supporterPurchasePending => 'ግዢዎ ፈቃድ በመጠባበቅ ላይ ነው።';

  @override
  String get supporterPurchaseConfirming => 'ድጋፍዎን በማረጋገጥ ላይ…';

  @override
  String get supporterStoreChecking => 'መደብሩን በመፈተሽ ላይ…';

  @override
  String get supporterUnavailable => 'የደጋፊ የደንበኝነት ምዝገባዎች እዚህ ለአሁኑ አይገኙም።';

  @override
  String get supporterStoreNotInThisBuild =>
      'በዚህ የDivine ስሪት አባልነቶች በGoogle Play ወይም በApp Store በኩል ብቻ ናቸው። Divineን የሚደግፉበት ሌሎች መንገዶች በመምጣት ላይ ናቸው።';

  @override
  String get supporterPricePerMonth => 'በወር';

  @override
  String get supporterPricePerYear => 'በዓመት';

  @override
  String supporterSavePercent(String percent) {
    return '$percent ይቆጥቡ';
  }

  @override
  String get supporterRestorePurchases => 'ግዢዎችን መልስ';

  @override
  String get supporterTermsOfUse => 'የአጠቃቀም ውሎች';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'ዕቅዶች እስኪሰረዙ ድረስ በሚታየው ዋጋ በራስ-ሰር ይታደሳሉ። ከሚቀጥለው እድሳት ቢያንስ 24 ሰዓት በፊት በApp Store የደንበኝነት ምዝገባ ቅንብሮች ውስጥ በማንኛውም ጊዜ መሰረዝ ይቻላል።';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'ዕቅዶች እስኪሰረዙ ድረስ በሚታየው ዋጋ በራስ-ሰር ይታደሳሉ። ከሚቀጥለው እድሳት ቢያንስ 24 ሰዓት በፊት በGoogle Play የደንበኝነት ምዝገባ ቅንብሮች ውስጥ በማንኛውም ጊዜ መሰረዝ ይቻላል።';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'የDivine ደጋፊ ሲሆኑ Divine ማረጋገጫ ይካተታል። ለሁለቱም እንዳይከፍሉ ደጋፊ ከሆኑ በኋላ በApp Store ቅንብሮች ውስጥ የተለየውን የDivine ማረጋገጫ ምዝገባ ይሰርዙ።';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'የDivine ደጋፊ ሲሆኑ Divine ማረጋገጫ ይካተታል። ለሁለቱም እንዳይከፍሉ ደጋፊ ከሆኑ በኋላ በGoogle Play ቅንብሮች ውስጥ የተለየውን የDivine ማረጋገጫ ምዝገባ ይሰርዙ።';

  @override
  String get supporterDismissError => 'ስህተቱን አሰናብት';

  @override
  String get supporterErrorStoreUnavailable => 'መደብሩ በዚህ መሣሪያ ላይ አይገኝም።';

  @override
  String get supporterErrorPurchaseFailed =>
      'ግዢው አልተጠናቀቀም። ምንም ክፍያ አልተጠየቀብዎትም።';

  @override
  String get supporterErrorOfferChanged =>
      'ዋጋው ወይም ቅናሹ ከመክፈልዎ በፊት ተቀይሯል። ምንም ክፍያ አልተጠየቀብዎትም። ዕቅዶቹን ይመልከቱና እንደገና ይሞክሩ።';

  @override
  String get supporterErrorPurchasePending => 'ግዢዎ ፈቃድ በመጠባበቅ ላይ ነው።';

  @override
  String get supporterErrorRestoreFailed => 'የሚመለስ የደጋፊ የደንበኝነት ምዝገባ አልተገኘም።';

  @override
  String get supporterErrorOwnershipConflict => 'ይህ ግዢ የሌላ የDivine መለያ ነው።';

  @override
  String get supporterErrorVerificationUnavailable =>
      'Divine የደጋፊ ሁኔታን አሁን ማረጋገጥ አልቻለም።';

  @override
  String get supporterErrorUnknown => 'የሆነ ችግር ተፈጥሯል። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get profileNotifyBellOff => 'ስለ አዲስ ቫይኖች አሳውቀኝ';

  @override
  String get profileNotifyBellOn => 'ስለ አዲስ ቫይኖች አታሳውቀኝ';

  @override
  String get profileNotifyUpdateFailed => 'ማስቀመጥ አልተቻለም። እንደገና ይሞክሩ?';

  @override
  String get savedSoundYourLabel => 'የአንተ መለያ ጽሑፍ';

  @override
  String get savedSoundAddHashtags => 'ሃሽታጎችን አክል';

  @override
  String get savedSoundDeviceOnly => 'በዚህ መሣሪያ ላይ ተቀምጧል';

  @override
  String get savedSoundDetailsRetry =>
      'እነዚያን ዝርዝሮች ማስቀመጥ አልተቻለም። እንደገና ለመሞከር ንካ።';

  @override
  String get savedSoundFallbackTitle => 'የተቀመጠ ድምፅ';

  @override
  String get savedSoundPreviewAction => 'ድምፁን አዳምጥ';

  @override
  String get savedSoundEditAction => 'የድምፅ ዝርዝሮችን አርም';

  @override
  String get savedSoundRemoveAction => 'የተቀመጠውን ድምፅ አስወግድ';

  @override
  String get savedSoundOpenAction => 'ድምፁን ይክፈቱ';

  @override
  String get savedSoundReuseUnavailable => 'ከእንግዲህ በአዲስ ቪዲዮዎች ውስጥ መጠቀም አይቻልም';

  @override
  String get savedSoundClearHashtagFilter => 'የሃሽታግ ማጣሪያን አጽዳ';

  @override
  String get soundAllowRemix => 'ሌሎች ይህን ድምፅ እንዲቀላቅሉ ፍቀድ';

  @override
  String get soundReuseUnavailable => 'ይህ ድምፅ አሁን መቀላቀል አይችልም።';

  @override
  String get soundPublicCredit => 'የይፋ ድምፅ ምስጋና';

  @override
  String get soundCreditRequired => 'ከመለጠፍህ በፊት የይፋ ድምፅ ምስጋና አክል።';

  @override
  String get soundSharedAs => 'የተጋራው እንደ';

  @override
  String get soundOwnWork => 'ይህን ድምፅ የሠራሁት እኔ ነኝ';

  @override
  String soundCreatorBy(String creator) {
    return 'በ$creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return 'በ$publisher ተጋርቷል';
  }

  @override
  String get soundRemixingAllowed => 'መቀላቀል ተፈቅዷል';

  @override
  String get soundCreditOnly => 'ምስጋና ብቻ';

  @override
  String get soundCreditTitleLabel => 'የድምፅ ርዕስ';

  @override
  String get soundCreditCreatorLabel => 'ፈጣሪ';

  @override
  String get soundCreditSourceUrlLabel => 'የምንጭ URL';

  @override
  String get soundCreditPublicHashtagsLabel => 'የይፋ ሃሽታጎች';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel => 'የመለያ ምርጫን ሰርዝ';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel => 'የተመረጡ መለያዎችን ተግብር';

  @override
  String get userPickerCancelSemanticLabel => 'የተጠቃሚ ምርጫን ሰርዝ';

  @override
  String get userPickerConfirmSemanticLabel => 'የተመረጡ ተጠቃሚዎችን አረጋግጥ';

  @override
  String get userPickerClearSelectionSemanticLabel => 'የተጠቃሚ ምርጫን አጽዳ';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'የይዘት ማስጠንቀቂያ ምርጫን ሰርዝ';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      'የተመረጡ የይዘት ማስጠንቀቂያዎችን ተግብር';

  @override
  String get videoEditorCloseEditorSemanticLabel => 'የቪዲዮ አርታዒውን ዝጋ';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel =>
      'ወደ ልጥፍ ዝርዝሮች ቀጥል';

  @override
  String get videoEditorWatermarkLabel => 'የውሃ ምልክት';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return 'በ$tool ውስጥ የተደረጉ ለውጦችን አስወግድ';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return 'በ$tool ውስጥ የተደረጉ ለውጦችን ተግብር';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => 'ኦዲዮን አስወግድ';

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
  String get verifyTitle => 'የተረጋገጡ መለያዎች';

  @override
  String get verifySignedOutMessage => 'መለያዎችህን ለማገናኘት ግባ።';

  @override
  String get verifyIntro =>
      'አስቀድመህ ያሉህን መለያዎች አገናኝ፣ ሰዎች በእርግጥ አንተ መሆንህን እንዲያውቁ።';

  @override
  String get verifyLoadFailed => 'ግንኙነቶችህን መጫን አልተቻለም።';

  @override
  String get verifyRetry => 'እንደገና ሞክር';

  @override
  String get verifyLinkedSectionTitle => 'የተገናኙ';

  @override
  String get verifyVerifierUnreachable =>
      'አረጋጋጩ አልተገኘም፣ ስለዚህ ሁሉም ያልተመረመሩ ሆነው ይታያሉ።';

  @override
  String get verifyAddSectionTitle => 'መለያ ጨምር';

  @override
  String get verifyAllPlatformsLinked => 'የምንደግፈውን ሁሉ አገናኝተሃል።';

  @override
  String get verifyStatusVerified => 'የተረጋገጠ';

  @override
  String get verifyStatusUnverified => 'ያልተረጋገጠ';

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
      'በመገለጫዎ ላይ የተገናኙ መለያዎችዎን የሚያሳይ የማረጋገጫ ምልክት ያግኙ። ወደ መለያዎችዎ በመግባት ያገናኟቸው።';

  @override
  String get verifyConfirmationIncludedTitle => 'ምን ይካተታል?';

  @override
  String get verifyConfirmationIncludedCheckmark => 'በመገለጫዎ ላይ የማረጋገጫ ምልክት';

  @override
  String get verifyConfirmationIncludedSignIn => 'በመግባት መለያዎችን ማገናኘት';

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
  String get verifyGetConfirmation => 'Divine ማረጋገጫ ያግኙ';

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
    return 'የ$platform መለያ $identity ግንኙነት አቋርጥ';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return 'የ$platform ግንኙነት ይቋረጥ?';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identity ከመገለጫህ ላይ መታየቱ ይቆማል። በኋላ እንደገና ማገናኘት ትችላለህ፣ ግን እንደገና መግባት ወይም አዲስ ማረጋገጫ መለጠፍ ይኖርብሃል።';
  }

  @override
  String get verifyUnlinkConfirmCta => 'ግንኙነት አቋርጥ';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return 'የ$platform መለያህን አገናኝ';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => 'አንድ ንክኪ';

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
    return 'ወደ $platform ግባ፣ የቀረውን እኛ እንሠራዋለን። ምንም አይለጠፍም።';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return 'በ$platform ቀጥል';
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
  String get verifyConnectProofTitle => 'ወይም ማስረጃ ለጥፍ';

  @override
  String get verifyConnectProofExplainer =>
      'npub ህን በመለያህ ላይ ለጥፍ፣ ከዚያ የዚያን ልጥፍ አገናኝ ለጥፍ።';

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
  String get verifyNpubLabel => 'የአንተ npub';

  @override
  String get verifyCopyNpubSemanticLabel => 'npub ህን ቅዳ';

  @override
  String get verifyNpubCopied => 'npub ተቀድቷል';

  @override
  String get verifyIdentityLabel => 'የመለያ ስም';

  @override
  String get verifyProofLabel => 'የልጥፍህ አገናኝ';

  @override
  String get verifyConnectProofCta => 'መርምር እና አገናኝ';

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
  String get verifyErrorVerifierUnreachable => 'አረጋጋጩ አልተገኘም። ትንሽ ቆይተህ ሞክር።';

  @override
  String get verifyErrorOauthFailed => 'አልተሳካም። እንደገና ሞክር።';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => 'መጀመሪያ ሃንድልህን አስገባ።';

  @override
  String get verifyErrorPublishFailed =>
      'ተረጋግጧል፣ ግን ማንኛውም ሪሌይ ዝማኔውን አልተቀበለም። እንደገና ሞክር።';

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
      'የአንድ ንክኪ መግቢያ ለዚህ ገና አልተዘጋጀም። ከታች ያለውን ማስረጃ ተጠቀም።';

  @override
  String get verifyConnectProofExplainerGithub =>
      'npub ህ በመጀመሪያው ፋይል ውስጥ ያለበት ይፋዊ gist ፍጠር፣ ከዚያ የgist አገናኝ ለጥፍ።';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'ቦታችን ሊያነበው በሚችል የDiscord ቻናል ውስጥ npub ህን ለጥፍ፣ ከዚያ የመልእክቱን አገናኝ ለጥፍ። የአገልጋይ ግብዣ ምንም አያረጋግጥም።';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'npub ህን ከዚያ መለያ ለጥፍ፣ ከዚያ የtweet ኡን አገናኝ ለጥፍ።';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'npub ህን ከዚያ መለያ ለጥፍ፣ ከዚያ አገናኙን ለጥፍ። የመለያው ስም ኢንስታንሱን ይፈልጋል — example ብቻ ሳይሆን mastodon.social/@example።';

  @override
  String get verifyConnectProofExplainerTelegram =>
      'የሚገናኘው ቻናሉ ነው፣ የቴሌግራም መለያህ አይደለም። ቻናሉ መጀመሪያ ይፋዊ አገናኝ ያስፈልገዋል (ቴሌግራም አዲሶቹን የግል ያደርጋቸዋል)። npub ህን እዚያ ለጥፍ እና የመልእክቱን አገናኝ ለጥፍ።';

  @override
  String get verifyConnectProofExplainerBluesky =>
      'ከላይ ገብተሃል? ከዚያ ሌላ ምንም አያስፈልግም። ካልሆነ npub ህን ለጥፍ እና የዚያን ልጥፍ አገናኝ ለጥፍ።';

  @override
  String get verifyConnectProofExplainerTiktok =>
      'npub ህን በቪዲዮ መግለጫ ውስጥ አስገባ፣ ከዚያ የዚያን ቪዲዮ አገናኝ ለጥፍ።';

  @override
  String get verifyConnectProofExplainerYoutube =>
      'npub ህን በቪዲዮ መግለጫ ውስጥ አስገባ፣ ከዚያ የዚያን ቪዲዮ አገናኝ ለጥፍ።';

  @override
  String verifyLinkedConfirmation(String platform) {
    return '$platform ተገናኝቷል።';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'ያ የግል ቻናል ወይም ግብዣ ነው። ለቻናሉ ይፋዊ አገናኝ ስጠው፣ ከዚያ የመልእክቱን አገናኝ ለጥፍ።';

  @override
  String get verifyErrorRemoveFailed => 'ግንኙነቱ አልተቋረጠም። እንደገና ሞክር።';

  @override
  String get verifyErrorLinksUnreadable =>
      'አሁን ያሉህ ግንኙነቶች ሊነበቡ አልቻሉም፣ ስለዚህ ምንም አልተቀየረም። ግንኙነትህን አረጋግጠህ እንደገና ሞክር።';

  @override
  String get verifyChannelLabel => 'የቻናል ስም';

  @override
  String get verifyHowItWorksTitle => 'ይህ እንዴት ይሠራል?';

  @override
  String get verifyHowItWorksIntro => 'እንደ ሁለት መለያዎች መጨባበጥ አስበው፦';

  @override
  String get verifyHowItWorksYourSide =>
      'የDivine መገለጫህ „በTwitter ላይ @example እኔ ነኝ“ ይላል።';

  @override
  String get verifyHowItWorksOtherSide =>
      'የTwitter መለያህ „አዎ፣ ያ የDivine መገለጫ የእኔ ነው“ ብሎ ያረጋግጣል።';

  @override
  String get verifyHowItWorksBothSides =>
      'ሁለቱንም ወገን እንመረምራለን። ከተዛመዱ ተረጋግጠሃል። ማጭበርበር አይቻልም — ስምህንና ፎቶህን መቅዳት ይቻላል፣ ከእውነተኛ መለያህ መለጠፍ ግን አይቻልም።';

  @override
  String get verifyHowItWorksOwnership =>
      'ግንኙነቶቹ በራስህ የNostr ማንነት ላይ ናቸው፣ ስለዚህ በፈለግህ ጊዜ ከዚህ ማስወገድ ትችላለህ።';

  @override
  String get generalSettingsSectionIdentity => 'ማንነት';

  @override
  String get libraryFilterAll => 'ሁሉም';

  @override
  String get libraryFilterArchive => 'መዝገብ';

  @override
  String get libraryFilterDeleted => 'የተሰረዙ';

  @override
  String get libraryCategoryNewChipLabel => 'አዲስ';

  @override
  String get libraryCategoryCreateSemanticLabel => 'ምድብ ይፍጠሩ';

  @override
  String get libraryCategoryCreateTitle => 'አዲስ ምድብ';

  @override
  String get libraryCategoryCreateAction => 'ፍጠር';

  @override
  String get libraryCategoryRenameTitle => 'የምድቡን ስም ቀይር';

  @override
  String get libraryCategoryRenameAction => 'ስም ቀይር';

  @override
  String get libraryCategoryDeleteAction => 'ምድብ ሰርዝ';

  @override
  String get libraryCategoryNameLabel => 'የምድብ ስም';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return '“$name”ን ይሰረዝ?';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'ክሊፖችዎ እንደነበሩ ይቆያሉ። ወደ “ሁሉም” ብቻ ይመለሳሉ።';

  @override
  String get libraryCategoryManageSemanticLabel => 'ይህን ምድብ ስም ይቀይሩ ወይም ይሰርዙ';

  @override
  String get libraryCategoryMoveTitle => 'ወደዚህ አንቀሳቅስ';

  @override
  String get libraryCategoryMoveNone => 'ምድብ የለም';

  @override
  String get libraryCategoryMoveNewCategory => 'አዲስ ምድብ';

  @override
  String get libraryArchiveAction => 'መዝገብ ውስጥ አስቀምጥ';

  @override
  String get libraryUnarchiveAction => 'ከመዝገብ አውጣ';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'በእነዚህ ምድቦች ውስጥ ማቆየት?',
      one: 'በዚህ ምድብ ውስጥ ማቆየት?',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return 'በ$name ውስጥ አቆይ';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed => 'በምድቦቻቸው ውስጥ አቆይ';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return 'ከ$name አስወግድ';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed => 'ከምድቦቻቸው አስወግድ';

  @override
  String get libraryMoveSelectedClipsTooltip => 'የተመረጡ ክሊፖችን አንቀሳቅስ';

  @override
  String get libraryCategoryEmptyTitle => 'እዚህ እስካሁን ምንም የለም';

  @override
  String get libraryCategoryEmptySubtitle => 'ጥቂት ክሊፖችን ይምረጡና ወደዚህ ምድብ ያንቀሳቅሱ።';

  @override
  String get libraryArchiveEmptyTitle => 'በመዝገብ ውስጥ ምንም የለም';

  @override
  String get libraryArchiveEmptySubtitle =>
      'በመዝገብ የተቀመጡ ክሊፖች ከዋናው ቤተ-መጻሕፍትዎ ተለይተው እዚህ ይጠብቃሉ።';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ክሊፖች ወደ $name ተንቀሳቅሰዋል',
      one: '$count ክሊፕ ወደ $name ተንቀሳቅሷል',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ክሊፖች ከምድባቸው ወጥተዋል',
      one: '$count ክሊፕ ከምድቡ ወጥቷል',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ክሊፖች በመዝገብ ተቀምጠዋል',
      one: '$count ክሊፕ በመዝገብ ተቀምጧል',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ክሊፖች ወደ ቤተ-መጻሕፍትዎ ተመልሰዋል',
      one: '$count ክሊፕ ወደ ቤተ-መጻሕፍትዎ ተመልሷል',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'ኢሜይል ቀይር';

  @override
  String get accountSettingsChangeEmailSubtitle => 'መለያህን ወደ ሌላ አድራሻ አዛውር';

  @override
  String get accountSettingsChangePassword => 'የይለፍ ቃል ቀይር';

  @override
  String get accountSettingsChangePasswordSubtitle => 'ለመግቢያ አዲስ የይለፍ ቃል ምረጥ';

  @override
  String get accountCredentialsNeedsSignIn =>
      'ክፍለ ጊዜህ አልቋል። ይህን ለመቀየር እንደገና ግባ።';

  @override
  String get accountCredentialsPasswordNotSet =>
      'በGoogle ወይም በApple ስለገቡ እስካሁን የይለፍ ቃል የለም። የይለፍ ቃል ለማዘጋጀት የሚያስችል ሊንክ በኢሜይል ልንልክልዎ እንችላለን።';

  @override
  String get accountCredentialsPasswordSetupSend => 'ሊንክ በኢሜይል ላኩልኝ';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'የይለፍ ቃልዎን ለማዘጋጀት የሚያስችለውን ሊንክ በኢሜይልዎ ውስጥ ይፈልጉ።';

  @override
  String get accountCredentialsRateLimited => 'በጣም ብዙ ሙከራ። ጥቂት ደቂቃ ቆይ።';

  @override
  String get accountCredentialsNetwork =>
      'Divine ላይ መድረስ አልተቻለም። ግንኙነትህን አረጋግጠህ እንደገና ሞክር።';

  @override
  String get accountCredentialsUnknown => 'አልተሳካም። እባክህ እንደገና ሞክር።';

  @override
  String get changePasswordSubtitle => 'አሁን ያለህን የይለፍ ቃል ጻፍ፣ ከዚያ አዲስ ምረጥ።';

  @override
  String get changePasswordCurrentLabel => 'አሁን ያለ የይለፍ ቃል';

  @override
  String get changePasswordWrongCurrent => 'ይህ አሁን ያለህ የይለፍ ቃል አይደለም።';

  @override
  String get changePasswordSuccess => 'የይለፍ ቃል ተቀይሯል።';

  @override
  String get changeEmailSubtitle =>
      'ወደ አዲሱ ኢሜይል አድራሻዎ አገናኝ እንልካለን። በመለያዎ ላይ ኢሜይል ካለ፣ ወደዚያም እንልካለን።';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'በመለያህ ላይ: $email';
  }

  @override
  String get changeEmailNewLabel => 'አዲስ ኢሜይል';

  @override
  String get changeEmailPasswordLabel => 'የይለፍ ቃልህ';

  @override
  String get changeEmailSameAsCurrent => 'ይህ አስቀድሞ የኢሜይል አድራሻህ ነው።';

  @override
  String get changeEmailWrongPassword => 'ይህ የይለፍ ቃልህ አይደለም።';

  @override
  String get changeEmailSubmit => 'ማረጋገጫ መጠየቅ';

  @override
  String get changeEmailSentTitle => 'ኢሜይልዎን ይመልከቱ';

  @override
  String changeEmailSentMessage(String email) {
    return 'በ$email የደረሰውን አገናኝ ይክፈቱ። በመለያዎ ላይ ኢሜይል ካለ፣ እዚያ የደረሰውንም አገናኝ ይክፈቱ።';
  }

  @override
  String get changeEmailSentExpiry => 'የእያንዳንዱ አገናኝ ጊዜ ከ24 ሰዓት በኋላ ያበቃል።';

  @override
  String get changeEmailSentDone => 'ገባኝ';

  @override
  String searchUserVideoCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount ቪዲዮዎች',
      one: '$formattedCount ቪዲዮ',
    );
    return '$_temp0';
  }

  @override
  String get socialProofMutual => 'እርስ በርስ';

  @override
  String get socialProofFollowsYou => 'ይከተልዎታል';

  @override
  String get socialProofYouFollow => 'ይከተላሉ';

  @override
  String socialProofFollowerCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount ተከታዮች',
      one: '$formattedCount ተከታይ',
    );
    return '$_temp0';
  }

  @override
  String get feedOutageMessage =>
      'ቪዲዮዎች አሁን እየተጫኑ አይደሉም።\nችግሩ የእኛ ነው፤ እየሠራንበት ነው።';

  @override
  String get feedOfflineMessage => 'ከመስመር ውጭ ነዎት።\nግንኙነትዎን አረጋግጠው እንደገና ይሞክሩ።';

  @override
  String get dbFailureTitle => 'የአካባቢ ዳታቤዝዎን መክፈት አልተቻለም';

  @override
  String get dbFailureAdviceResettable =>
      'እንደገና ማስጀመር ይህን አያስተካክለውም። ከታች ያለውን የአካባቢ ዳታቤዝ ዳግም ማስጀመር ለDivine ንጹህ ጅምር ይሰጣል — መለያዎ ይቀራል።';

  @override
  String get dbFailureAdviceRestart =>
      'መሣሪያዎን ከከፈቱ በኋላ Divineን እንደገና ያስጀምሩ። ይህ የሚቀጥል ከሆነ መተግበሪያውን ያዘምኑ ወይም ድጋፍን ያግኙ።';

  @override
  String get dbFailureAdviceHotJournal =>
      'Divineን አንድ ጊዜ እንደገና ለማስጀመር ይሞክሩ። ይህ ከቀጠለ መተግበሪያውን ያዘምኑ ወይም ድጋፍን ያነጋግሩ። የአካባቢዎ ውሂብ አሁንም አለ።';

  @override
  String dbFailureDiagnostic(String code) {
    return 'ምርመራ: $code';
  }

  @override
  String get dbFailureCloseApp => 'Divineን ዝጋ';

  @override
  String get dbFailureResetAction => 'የአካባቢ ዳታቤዝ ዳግም አስጀምር';

  @override
  String get dbFailureConfirmTitle => 'የአካባቢ ዳታቤዝዎን ዳግም ያስጀምሩ?';

  @override
  String get dbFailureConfirmBody =>
      'መለያዎ ይቀራል። በዚህ መሣሪያ ላይ የተቀመጡ ረቂቆች እና ክሊፖች ይሰረዛሉ — መልእክቶች እና ምግቦች ከአውታረ መረቡ ይመለሳሉ።';

  @override
  String get dbFailureResetConfirm => 'የአካባቢ ዳታቤዝ አሁን ዳግም አስጀምር';

  @override
  String get dbFailureCancel => 'ሰርዝ';

  @override
  String get dbFailureResetFailed => 'ያ አልሰራም። Divineን ዘግተው እንደገና ይሞክሩ።';

  @override
  String get dbFailureResetDoneTitle => 'የአካባቢ ዳታቤዝ ዳግም ተጀምሯል';

  @override
  String get dbFailureResetDoneBody =>
      'Divineን ዝጋ እና እንደገና ክፈተው — ቀጣዩ ጅምር አዲስ የአካባቢ ዳታቤዝ ይገነባል።';

  @override
  String get authSignInOptionsInfo => 'ስለ መግቢያ አማራጮች';

  @override
  String get authShowPassword => 'የይለፍ ቃል አሳይ';

  @override
  String get authHidePassword => 'የይለፍ ቃል ደብቅ';

  @override
  String get followUserSemanticLabel => 'ተጠቃሚን ተከታተል';

  @override
  String get unfollowUserSemanticLabel => 'ተጠቃሚን መከታተል አቁም';

  @override
  String get commentsLoadingSemanticLabel => 'አስተያየቶች በመጫን ላይ';

  @override
  String get analyticsWindowAll => 'ሁሉም';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'ተጠቃሚን ተከታተል $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'ተጠቃሚን መከታተል አቁም $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price / በወር';
  }

  @override
  String supporterTierAnnualLabel(String title, String price) {
    return '$title — $price / በዓመት';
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
  String get updateGentleTitle => 'አዲስ ዝማኔ';

  @override
  String updateGentleBody(String version) {
    return 'ስሪት $version ወጥቷል';
  }

  @override
  String get updateModerateTitle => 'ካለፈው ጊዜ ጀምሮ አዲስ ዝማኔ አለ';

  @override
  String get updateUrgentTitle => 'አስፈላጊ ማስተካከያዎች እያመለጡዎት ነው';

  @override
  String get requiredUpdateTitle => 'Divine ን ማዘመን ያስፈልጋል';

  @override
  String get requiredUpdateBody =>
      'ይህ ስሪት እንዲቀጥል ልንተወው የማንችለው ችግር አለበት። ለመቀጠል ያዘምኑ። ረቂቆችዎ እና ክሊፖችዎ በዚህ መሣሪያ ላይ ይቆያሉ።';

  @override
  String get requiredUpdateUnavailableTitle => 'ይህን ስሪት ከእንግዲህ መጠቀም አይቻልም';

  @override
  String get requiredUpdateUnavailableBody =>
      'እንዲቀጥል ልንተወው የማንችለው ችግር አለበት፣ ለዚህ መሣሪያም ገና ማዘመኛ አላገኘንም። ቆይተው እንደገና ይሞክሩ ወይም ድጋፍን ያነጋግሩ። መተግበሪያውን አይሰርዙ፤ አለበለዚያ ረቂቆችዎን እና ክሊፖችዎን ያጣሉ።';

  @override
  String get updateNotNow => 'አሁን አይደለም';

  @override
  String get updateAction => 'ያዘምኑ';

  @override
  String get announcementViewContest => 'ውድድሩን ይመልከቱ';

  @override
  String get featuredFeedUnavailable => 'ይህ ተለይቶ የቀረበ ፊድ ከእንግዲህ አይገኝም።';

  @override
  String updateNewIn(String version) {
    return 'በ$version አዲስ፦';
  }

  @override
  String get settingsUpdateAvailable => 'ዝማኔ አለ';

  @override
  String get soundUploadChooseFile => 'የኦዲዮ ፋይል ይምረጡ';

  @override
  String get soundUploadSupportedFormats => 'AAC፣ M4A፣ MP3፣ WAV ወይም FLAC';

  @override
  String get soundUploadChangeFile => 'ይቀይሩ';

  @override
  String get soundUploadReuseNotice =>
      'በ Divine ላይ ማንኛውም ሰው ይህን ድምፅ በቪዲዮዎቹ ውስጥ መጠቀም ይችላል። በእያንዳንዱ ጊዜ ስምዎ ይጠቀሳል።';

  @override
  String get soundUploadShareAction => 'ድምፅ ያጋሩ';

  @override
  String get soundUploadShared => 'ድምፅዎ ታትሟል እና ወደ ድምፆች ተቀምጧል።';

  @override
  String get soundUploadFailed => 'ያን ድምፅ ማጋራት አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get soundUploadSignInFirst => 'ድምፅ ለማጋራት ይግቡ።';

  @override
  String get soundUploadAccountRestricted =>
      'መለያዎ የተገደበ ስለሆነ ይህ ድምፅ ሊጋራ አልቻለም።';

  @override
  String get savedSoundDeleteConfirmTitle => 'ይህን ድምፅ ይሰረዝ?';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'የእርስዎ ስለሆነ ለሁሉም ሰው ከ Divine የድምፅ ዝርዝሮች እና ክሬዲቶች ይወጣል። የኦዲዮ ፋይሉ ራሱ ለጊዜው በአገናኙ ላይ ይቆያል፣ አስቀድመው የሚጠቀሙበት ቪዲዮዎችም ኦዲዮቸውን ይይዛሉ።';

  @override
  String get savedSoundDeleteForEveryone => 'ለሁሉም ይሰርዙ';

  @override
  String get savedSoundRemoveLocallyOnly => 'ከድምፆች ብቻ ያስወግዱ';

  @override
  String get savedSoundDeleted => 'ድምፁ ተሰርዟል';

  @override
  String get savedSoundDeleteFailed => 'ያን ድምፅ መሰረዝ አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get savedSoundDeleteFailedNotOwner => 'እርስዎ ያጋሯቸውን ድምፆች ብቻ መሰረዝ ይችላሉ።';

  @override
  String get audioPickerTypeGroup => 'ኦዲዮ';

  @override
  String get soundUploadRetrySaveAction => 'ወደ ድምፆች እንደገና ያስቀምጡ';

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
  String get settingsAccountTitle => 'መለያ';

  @override
  String get settingsWhatYouSeeTitle => 'የሚያዩት';

  @override
  String get settingsCreateShareTitle => 'ይፍጠሩ እና ያጋሩ';

  @override
  String get settingsPrivacySafetyTitle => 'ግላዊነት እና ደህንነት';

  @override
  String get settingsAppPreferencesTitle => 'የመተግበሪያ ምርጫዎች';

  @override
  String get settingsConnectionsTitle => 'ግንኙነቶች';

  @override
  String get settingsHelpAboutTitle => 'እገዛ እና ስለ Divine';

  @override
  String get settingsCreatorToolsSection => 'የፈጣሪ መሣሪያዎች';

  @override
  String get settingsNostrNetworkSection => 'Nostr አውታረ መረብ';

  @override
  String get settingsAboutDivineSection => 'ስለ Divine';

  @override
  String get settingsAdvancedSection => 'የላቀ';

  @override
  String get settingsAccountSubtitle => 'መግቢያ፣ ማንነት፣ ቁልፎች እና የመለያ ውሂብ';

  @override
  String get settingsWhatYouSeeSubtitle =>
      'ቋንቋ፣ ንዑስ ርዕሶች፣ የቪዲዮ አቀማመጥ እና ማጣሪያዎች';

  @override
  String get settingsCreateShareSubtitle => 'ቀረጻ፣ ማተም እና የፈጣሪ መሣሪያዎች';

  @override
  String get settingsPrivacySafetySubtitle => 'የአጠቃቀም ውሂብ፣ ሞደሬሽን እና የታገዱ መለያዎች';

  @override
  String get settingsAppPreferencesSubtitle => 'መልክ፣ ቋንቋ፣ ማከማቻ እና የላቁ አማራጮች';

  @override
  String get settingsConnectionsSubtitle =>
      'መተግበሪያዎች፣ ሬሌዎች፣ የሚዲያ አገልጋዮች እና ፈቃዶች';

  @override
  String get settingsHelpAboutSubtitle => 'ድጋፍ፣ ሕጋዊ መረጃ እና የመተግበሪያ ዝርዝሮች';

  @override
  String get settingsDiscordTitle => 'የDiscord ሰርቨራችንን ይቀላቀሉ';

  @override
  String get settingsDiscordSubtitle => 'ከDivine ቡድን እና ማኅበረሰብ ጋር ይወያዩ';

  @override
  String get settingsDiscordOpenError => 'Discordን መክፈት አልተቻለም';

  @override
  String listLoopsCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted ሉፖች',
      one: '$formatted ሉፕ',
    );
    return '$_temp0';
  }

  @override
  String peopleListsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ሰዎች',
      one: '$count ሰው',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count አባላት',
      one: '$count አባል',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'ሁሉንም ይመልከቱ';

  @override
  String get peopleListsLoadFailed => 'ይህን ዝርዝር መጫን አልተቻለም።';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'ሰዎችን ወደ ዝርዝር ሲያክሉ አዳዲስ ቪዲዮዎቻቸው ማንም ሰው ሊያየው በሚችል አንድ ቦታ ይሰባሰባሉ።';

  @override
  String get peopleListsPublicNotice =>
      'ይህ ዝርዝር ይፋዊ ነው። ማንም ሰው ስሙን፣ መግለጫውን እና በውስጡ ያሉትን ሰዎች ማየት ይችላል።';

  @override
  String get peopleListsPeopleLabel => 'ሰዎች';

  @override
  String get peopleListsPeopleNone => 'ምንም ሰዎች አልተጨመሩም';

  @override
  String get peopleListsSessionChanged =>
      'መለያህ ወይም የዝርዝሩ መዳረሻ ተቀይሯል። ለመቀጠል ይህን ገጽ እንደገና ክፈት።';

  @override
  String get listMemberNamesSeparator => '፣ ';

  @override
  String listCardSemanticLabel(String name, String visibility, String count) {
    String _temp0 = intl.Intl.selectLogic(
      visibility,
      {
        'private': '$name፣ የግል፣ $count',
        'other': '$name፣ $count',
      },
    );
    return '$_temp0';
  }

  @override
  String postPublishCrosspostReconnect(int count, String platforms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'መለጠፍን ለመቀጠል እነዚህን መለያዎች በተሻግሮ ማተም ቅንብሮች እንደገና ያገናኙ፦ $platforms።',
      one: 'መለጠፍን ለመቀጠል $platformsን በተሻግሮ ማተም ቅንብሮች እንደገና ይገናኙ።',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => 'በማሽን የተተረጎመ';

  @override
  String get ideasNeedIdeas => 'ሀሳብ ይፈልጋሉ?';

  @override
  String get ideasHide => 'ሀሳቦችን ደብቅ';

  @override
  String get ideasFromVideo => 'ከእኔ ቪዲዮ';

  @override
  String get ideasSurprise => 'አስደንቀኝ';

  @override
  String get ideasPrepare => 'በመሣሪያው ላይ ጥቆማዎችን አዘጋጅ';

  @override
  String get ideasUnavailable => 'የቪዲዮ ሀሳቦች አሁን አይገኙም። አስደንቀኝን ይሞክሩ።';

  @override
  String get ideasSourceVideo => 'በእርስዎ ቪዲዮ መሠረት';

  @override
  String get ideasSourceTranscript => 'በእርስዎ የጽሑፍ ግልባጭ መሠረት';

  @override
  String get ideasSourcePremade => 'ትንሽ መነሳሳት';

  @override
  String get ideasUseBoth => 'ሁለቱንም ተጠቀም';

  @override
  String get ideasMore => 'ተጨማሪ ሀሳቦች';

  @override
  String get ideasGenerateTranscript => 'ንግግርን ወደ ጽሑፍ ቀይር';

  @override
  String get ideasEditTranscript => 'ጽሑፉን አርትዕ';

  @override
  String get ideasTranscript => 'ለሀሳቦች የተጻፈ ንግግር';

  @override
  String get ideasTranscriptionNotice =>
      'ንግግርን ወደ ጽሑፍ ለመቀየር የDivine አገልግሎት ይጠቀማል፤ ካልተቻለ በመሣሪያው ላይ ይሠራል። የቃላት ጥቆማዎች በስልክዎ ላይ ይቀራሉ። ይህ በልጥፍዎ ላይ ንዑስ ርዕሶችን አይጨምርም።';

  @override
  String get ideasApplied => 'ሀሳቡ ተጨምሯል። የራስዎን ቅርጽ ይስጡት።';

  @override
  String get ideasUndo => 'ቀልብስ';

  @override
  String get ideasTitleOne => 'ትንሽ ቅጽበት';

  @override
  String get ideasDescriptionOne => 'ይህን ማጋራት ፈለግሁ።';

  @override
  String get ideasTitleTwo => 'እነሆ';

  @override
  String get ideasDescriptionTwo => 'ከቀኔ ትንሽ ክፍል።';

  @override
  String get ideasTitleThree => 'ደጋግሞ ለማየት';

  @override
  String get ideasDescriptionThree => 'ሊቀመጥ የሚገባ ቅጽበት።';

  @override
  String get ideasTitleFour => 'ይህን ሠራሁ';

  @override
  String get ideasDescriptionFour => 'ከእኔ ትንሽ ነገር።';

  @override
  String get ideasTitleFive => 'ያለ ረጅም ማብራሪያ';

  @override
  String get ideasDescriptionFive => 'ማጋራት ብቻ ፈለግሁ።';

  @override
  String get ideasTitleSix => 'ከዛሬ ትንሽ';

  @override
  String get ideasDescriptionSix => 'ይህን እዚህ እተዋለሁ።';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ክፍሎች፣ $displayCount ያልተነበቡ መልእክቶች',
      one: 'ክፍሎች፣ $displayCount ያልተነበበ መልእክት',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'አዳዲስ፦ $displayCount',
      one: 'አዲስ፦ $displayCount',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount ያልተነበቡ መልእክቶች',
      one: '$displayCount ያልተነበበ መልእክት',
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
      other: '$displayCount ሰዎች',
      one: '$displayCount ሰው',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount መልእክቶች',
      one: '$displayCount መልእክት',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => 'ባለፉት 24 ሰዓታት';

  @override
  String get messagesRoomLoading => 'እንቅስቃሴ በመፈተሽ ላይ…';

  @override
  String get messagesRoomLoadFailed => 'እንቅስቃሴውን መጫን አልተቻለም።';

  @override
  String get messagesRoomEmpty => 'የቅርብ ጊዜ መልእክቶች የሉም። ሰላም ይበሉ።';

  @override
  String get messagesDirect => 'ቀጥታ';

  @override
  String get messagesRooms => 'ክፍሎች';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'ክፍሎች ($badge)';
  }

  @override
  String get messagesPublicTestRooms => 'ይፋዊ የሙከራ ክፍሎች';

  @override
  String get messagesPublicTestDisclosure =>
      'እነዚህ የሙከራ ክፍሎች ይፋዊ ናቸው። መዳረሻ ያለው ማንኛውም ሰው መልዕክቶችዎን ማንበብ ይችላል።';

  @override
  String get messagesNoRooms => 'ገና ምንም ክፍሎች የሉም';

  @override
  String get messagesRoomConnectionError =>
      'ይህን ክፍል መድረስ አልተቻለም። ግንኙነትዎን ይፈትሹ እና እንደገና ይሞክሩ።';

  @override
  String get followedHashtagsTitle => 'የተከተሏቸው ሃሽታጎች';

  @override
  String get manageHashtags => 'ሃሽታጎችን ያስተዳድሩ';

  @override
  String get followedHashtagsEmpty => 'እዚህ ለማግኘት ሃሽታጉን ከገጹ ይከተሉ።';

  @override
  String get soundRequestAction => 'ይህን ድምፅ ጠይቅ';

  @override
  String get soundRequestTitle => 'አንድ ሰው ድምፅህን መጠቀም ይፈልጋል';

  @override
  String get soundRequestDescription =>
      'ማንም ሰው በዚህ ድምፅ ሪሚክስ እንዲሠራ የዚህን ቪዲዮ ድምፅ እንደገና መጠቀም ፍቀድ።';

  @override
  String get soundRequestEnable => 'ድምፁን እንደገና መጠቀም ፍቀድ';

  @override
  String get soundRequestSent => 'ድምፁ ተጠይቋል';

  @override
  String get soundReadyTitle => 'የጠየቅከው ድምፅ ዝግጁ ነው';

  @override
  String get soundReadyDescription =>
      'በሚቀጥለው ቪዲዮህ ተጠቀምበት ወይም በድምፅ ቤተ መጻሕፍትህ ውስጥ አስቀምጠው።';

  @override
  String get soundReadyUse => 'ይህን ድምፅ ተጠቀም';

  @override
  String get soundReadySave => 'በእኔ ድምፆች ውስጥ አስቀምጥ';

  @override
  String get soundRequestSaved => 'ተቀምጧል';

  @override
  String get inboxRequestsMarkAllReadShort => 'ሁሉንም እንደተነበቡ ምልክት ማድረግ';

  @override
  String get inboxRequestsDismissed => 'ወደ ጎን የተቀመጡ';

  @override
  String get inboxRequestsDismissedEmpty => 'ወደ ጎን የተቀመጠ ነገር የለም';

  @override
  String get inboxRequestDismiss => 'ወደ ጎን ማስቀመጥ';

  @override
  String get inboxRequestRestore => 'መመለስ';

  @override
  String get inboxThreadMarkRead => 'እንደተነበበ ምልክት ማድረግ';

  @override
  String get inboxThreadMarkedRead => 'እንደተነበበ ምልክት ተደርጓል';

  @override
  String get videoEditorLayoutLabel => 'አቀማመጥ';

  @override
  String get videoEditorOpenLayoutSemanticLabel => 'ቅንጥቦችን በተከፈለ ማያ ማደራጀት';

  @override
  String get videoEditorMakeSquareLabel => 'ካሬ';

  @override
  String get videoEditorMakeVerticalLabel => 'አቀባዊ';

  @override
  String get videoEditorMakeSquareSemanticLabel => 'ቪዲዮውን ካሬ አድርግ';

  @override
  String get videoEditorMakeVerticalSemanticLabel => 'ቪዲዮውን አቀባዊ አድርግ';

  @override
  String get videoEditorMadeSquareAnnouncement => 'ቪዲዮው አሁን ካሬ ነው';

  @override
  String get videoEditorMadeVerticalAnnouncement => 'ቪዲዮው አሁን አቀባዊ ነው';

  @override
  String get videoEditorLayoutTitle => 'አቀማመጥ';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'አቀማመጡን መዝጋት';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'አቀማመጡን ማስገባት';

  @override
  String get videoEditorLayoutPresetSideBySide => 'ጎን ለጎን';

  @override
  String get videoEditorLayoutPresetStacked => 'አንዱ በሌላው ላይ';

  @override
  String get videoEditorLayoutPresetThreeStacked => 'ሶስት ረድፎች';

  @override
  String get videoEditorLayoutPresetOneOverTwo => 'አንድ ከሁለት በላይ';

  @override
  String get videoEditorLayoutPresetGrid => 'የአራት ፍርግርግ';

  @override
  String get videoEditorLayoutPresetThreeColumns => 'ሶስት ጎን ለጎን';

  @override
  String get videoEditorLayoutPresetTwoOverOne => 'ሁለት ከአንድ በላይ';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => 'አንድ ከሁለት ጎን';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => 'ሁለት ከአንድ ጎን';

  @override
  String get videoEditorLayoutPresetOneOverThree => 'አንድ ከሶስት በላይ';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft =>
      'ምስል በምስል ውስጥ፣ ከላይ በግራ';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      'ምስል በምስል ውስጥ፣ ከላይ በቀኝ';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      'ምስል በምስል ውስጥ፣ ከታች በግራ';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      'ምስል በምስል ውስጥ፣ ከታች በቀኝ';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide => 'ዘመም ያለ ጎን ለጎን';

  @override
  String get videoEditorLayoutPresetSlantedStacked => 'ዘመም ያለ አንዱ በሌላው ላይ';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked => 'ሶስት ዘመም ያሉ ረድፎች';

  @override
  String get videoEditorLayoutPresetFourColumns => 'አራት ጎን ለጎን';

  @override
  String get videoEditorLayoutPresetFourStacked => 'አራት ረድፎች';

  @override
  String get videoEditorLayoutPresetThreeOverOne => 'ሶስት ከአንድ በላይ';

  @override
  String get videoEditorLayoutPresetOneBesideThree => 'አንድ ከሶስት ጎን';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => 'ሶስት ከአንድ ጎን';

  @override
  String get videoEditorLayoutPresetCircleTopLeft => 'ክብ መስኮት፣ ከላይ በግራ';

  @override
  String get videoEditorLayoutPresetCircleTopRight => 'ክብ መስኮት፣ ከላይ በቀኝ';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft => 'ክብ መስኮት፣ ከታች በግራ';

  @override
  String get videoEditorLayoutPresetCircleBottomRight => 'ክብ መስኮት፣ ከታች በቀኝ';

  @override
  String get videoEditorLayoutPresetTwoCircles => 'ሁለት ክብ መስኮቶች';

  @override
  String get videoEditorLayoutPresetThreeCircles => 'ሶስት ክብ መስኮቶች';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'ሕዋስ $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'ሕዋስ $number፣ ባዶ';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel => 'በሕዋሱ ውስጥ ያለውን ቅንጥብ መተካት';

  @override
  String get videoEditorLayoutRemoveClipLabel => 'ቅንጥቡን ከሕዋሱ ማስወገድ';

  @override
  String get videoEditorLayoutGapLabel => 'ክፍተት';

  @override
  String get videoEditorLayoutBorderColorLabel => 'የድንበር ቀለም';

  @override
  String get videoEditorLayoutApplying => 'አቀማመጥዎ እየተደራጀ ነው…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'ደረጃ $step ከ$count';
  }

  @override
  String get videoEditorLayoutFailed => 'አቀማመጡን ማስገባት አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      'አንዳንድ ቅንጥቦች አልገቡም — ሁሉም ሕዋሶች ሞልተዋል።';

  @override
  String userRowPosted(String time) {
    return 'የተለጠፈው $time';
  }

  @override
  String get inboxActionLeaveGroup => 'ከቡድኑ መውጣት';

  @override
  String get inboxGroupMemberNamesSeparator => ', ';

  @override
  String get inboxGroupMembers => 'የቡድን አባላት';

  @override
  String get inboxRenameGroup => 'የቡድን ስም ቀይር';

  @override
  String get inboxGroupNameLabel => 'የቡድን ስም';

  @override
  String get inboxRenameGroupSave => 'አስቀምጥ';

  @override
  String get inboxRenameGroupFailed => 'የቡድኑን ስም መቀየር አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'የቡድኑን ስም ወደ “$name” ቀይረዋል';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender የቡድኑን ስም ወደ “$name” ቀይረዋል';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'የቡድኑ ስም ወደ “$name” ተቀይሯል';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => 'ከቡድኑ ይውጡ?';

  @override
  String get inboxLeaveGroupConfirmBody =>
      'ከመልእክት ሳጥንዎ ይወገዳል፣ አዲስ መልእክቶችም አይመልሱትም። እንደገና ለመቀላቀል በውስጡ ይጻፉ። ሌሎቹ አይነገራቸውም።';

  @override
  String get inboxLeaveGroupConfirmConfirm => 'ይውጡ';

  @override
  String get inboxLeftGroup => 'ከቡድኑ ወጥተዋል';

  @override
  String get listPrivateConversionTooLarge =>
      'ይህ ዝርዝር የግል ለማድረግ በጣም ትልቅ ነው። መጀመሪያ አንዳንድ ቪዲዮዎችን ያስወግዱ። ለውጦችዎ እዚህ ይቆያሉ፤ ገና አልተቀመጡም።';

  @override
  String get listsDiscoveryLoadingLabel => 'ዝርዝሮችን በመጫን ላይ';

  @override
  String get listsDiscoveryEmpty => 'በዚህ ጊዜ ምንም ዝርዝሮች አልተገኙም። ለማደስ ወደታች ይጎትቱ።';

  @override
  String get listSearchPeopleUnavailable => 'የሰዎች ዝርዝሮች በአሁኑ ጊዜ አይገኙም።';

  @override
  String get listSearchVideosUnavailable => 'የቪዲዮ ዝርዝሮች በአሁኑ ጊዜ አይገኙም።';

  @override
  String get authAccountCleanupFailed =>
      'የቀድሞውን መለያ ውሂብ ማጽዳት አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get peopleListsAddPeopleSearchHint => 'ሰዎችን ፈልግ';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return '$nameን ከዝርዝር ያስወግዱ';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      'ዝርዝሩን ማዘመን አልተቻለም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return '$nameን ወደ ዝርዝር ያክሉ';
  }

  @override
  String get listMakePublicLabel => 'ይፋዊ ያድርጉ';

  @override
  String get listMakePublicSubtitle => 'ሌሎች ይህን ዝርዝር እንዲያዩ ይፍቀዱ';

  @override
  String get listVideoNotAdded => 'ዝርዝርዎ ተፈጥሯል፣ ግን ይህ ቪዲዮ አልተጨመረም።';

  @override
  String get listPrivateCollaboratorsWarning =>
      'ይህን ዝርዝር የግል ማድረግ ተባባሪዎቹንም ያስወግዳል።';

  @override
  String get listVideoPendingSync =>
      'ዝርዝርዎ እና ቪዲዮዎ እዚህ ተቀምጠዋል። ቪዲዮው ለመመሳሰል በመጠባበቅ ላይ ነው።';

  @override
  String get listRetrySync => 'አሁን አመሳስል';

  @override
  String get listRelayBlocked =>
      'ሪሌው ይህን ለውጥ አልተቀበለም። ማስተካከያዎችዎ በዚህ መሣሪያ ላይ ተቀምጠዋል።';

  @override
  String get listConflictNotice =>
      'ይህ ዝርዝር በሌላ ቦታ ተቀይሯል። የእርስዎ አርትዖቶች አሁንም እዚህ ተቀምጠዋል።';

  @override
  String get listUseLatestVersion => 'የቅርብ ጊዜውን የተመሳሰለ ዝርዝር ይጠቀሙ';

  @override
  String get listDiscardDraftConfirmation =>
      'ይህ በመሣሪያዎ ላይ ያሉትን አርትዖቶች ሰርዞ በቅርብ ጊዜው የተመሳሰለ ዝርዝር ይተካቸዋል።';

  @override
  String get listDiscardLocalEdits => 'በመሣሪያዎ ላይ ያሉትን አርትዖቶች ይሰርዙ';

  @override
  String get listPermissionsUnconfirmed => 'ይህን ለውጥ ማረጋገጥ አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get listRecoveryPending => 'ይህ ዝርዝር መመሳሰል የሚጠብቁ ለውጦች አሉት።';

  @override
  String get listPermissionsRecoveryPending =>
      'ለውጥዎ ተቀባይነት አግኝቷል። ማስቀመጡን ለማጠናቀቅ አሁን አመሳስልን ይንኩ። እስከዚያ ድረስ ማርትዕ ቆሟል።';

  @override
  String get listRecoveryReadOnly =>
      'በቪዲዮ ዝርዝሮች ላይ የተቀመጡ አንዳንድ ለውጦች መመለስ ያስፈልጋቸዋል። የቪዲዮ ዝርዝሮችን ማየት ይችላሉ፣ ግን ማርትዕ ለጊዜው ቆሟል።';

  @override
  String get listAddToLists => 'ወደ ዝርዝሮች ያክሉ';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'መለያዎን የመሰረዝ ሂደት በመካሄድ ላይ ነው፣ ግን ማስወጣት አልቻልንም። እንደገና ይሞክሩ።';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'የDivine መለያዎ ተሰርዟል፣ ግን በዚህ መሣሪያ ላይ አሁንም ከመለያዎ አልወጡም። እንደገና ይሞክሩ።';

  @override
  String get videoEditorLoopRepairSmoothed => 'ሉፑ ተስተካክሏል';

  @override
  String get videoEditorLoopRepairProgress => 'ዙርህን በማስተካከል ላይ…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'ሉፑ ተስተካክሏል። $seconds ሰከንድ ተወግዷል።';
  }

  @override
  String get notificationFromDivine => 'ከDivine';

  @override
  String get announcementUnavailable => 'ይህ ማስታወቂያ ከእንግዲህ የለም።';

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
  String get creatorHighlightLabel => 'የዛሬ ድምቀትዎ';

  @override
  String creatorHighlightCreatedToday(int count) {
    return 'ዛሬ የፈጠሯቸው ቪዲዮዎች፦ $count።';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return 'በዚህ ሳምንት የፈጠሩባቸው ቀናት፦ $count። ይቀጥሉ።';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'በዚህ ሳምንት ያሳተሟቸው ቪዲዮዎች እስካሁን ያገኟቸው ጠቅላላ እይታዎች፦ $countString።';
  }

  @override
  String get creatorHighlightTopVideo => 'በዚህ ሳምንት ካሳተሟቸው ቪዲዮዎች በብዛት የታየው';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'እስካሁን ያገኙት እይታዎች፦ $countString፤ አሁንም እየጨመሩ ነው።';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'በዚህ ሳምንት ያሳተሟቸው ቪዲዮዎች እስካሁን ያገኟቸው ጠቅላላ መውደዶች፦ $countString።';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'በዚህ ሳምንት ያሳተሟቸው ቪዲዮዎች እስካሁን ያገኟቸው ጠቅላላ አስተያየቶች፦ $countString።';
  }

  @override
  String get creatorHighlightAnalytics => 'ስታቲስቲክስዎን ይመልከቱ';

  @override
  String get creatorHighlightInvite => 'ጓደኞችዎን ይጋብዙ';

  @override
  String get inviteFriendsTitle => 'ጓደኞችዎን ይጋብዙ';

  @override
  String get inviteFriendsMessageLabel => 'መልዕክትዎ';

  @override
  String get inviteFriendsDefaultMessage => 'Vine ያስታውሱታል? ተመልሷል፣ AIንም ከልክለዋል!';

  @override
  String inviteFriendsLinkNote(String url) {
    return 'አገናኝዎ መጨረሻ ላይ ይጨመራል፦ $url';
  }

  @override
  String get inviteFriendsShare => 'ያጋሩ';

  @override
  String get inviteFriendsShareFailed => 'ማጋራት አልተቻለም። እንደገና ይሞክሩ።';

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
    return '$chat፦ $outcome';
  }

  @override
  String get collabRoomInviteDmBody =>
      'አብረን ቪዲዮ እንሥራ! Divineን ይክፈቱ፣ ክፍሌን ይቀላቀሉ እና የእርስዎን ክፍል ይቅረጹ።';

  @override
  String get collabRoomJoinDmBody => 'እኔ አለሁ! የኔን ክፍል ለመቅረጽ ጓጉቻለሁ።';

  @override
  String get collabRoomDeclineDmBody => 'በዚህኛው መሳተፍ አልችልም። መልካም ጊዜ!';

  @override
  String get collabRoomLeaveDmBody => 'የቪዲዮ ክፍላችንን ለቅቄያለሁ።';

  @override
  String get collabRoomStartedDmBody =>
      'መቅረጽ ጀምረናል! Divineን ይክፈቱ እና የእርስዎን ክፍል ይቅረጹ።';

  @override
  String get collabRoomPostedDmBody => 'ቪዲዮአችን ታትሟል! ስለተሳተፉ እናመሰግናለን።';

  @override
  String get collabRoomCancelledDmBody => 'የቪዲዮ ክፍላችንን ሰርዣለሁ።';

  @override
  String get collabRoomUpdatedDmBody => 'በቪዲዮ ክፍላችን ለውጥ አለ። ለማየት Divineን ይክፈቱ።';

  @override
  String get collabRoomCameraMode => 'በጋራ';

  @override
  String get collabRoomTitle => 'አብሮ መሥራት';

  @override
  String get collabRoomMissing => 'ይህ ክፍል ከአሁን በኋላ የለም።';

  @override
  String get collabRoomYou => 'እርስዎ';

  @override
  String get collabRoomHost => 'አስተናጋጅ';

  @override
  String get collabRoomStatusInvited => 'ተጋብዘዋል';

  @override
  String get collabRoomStatusJoined => 'ተቀላቅለዋል';

  @override
  String get collabRoomStatusPartIn => 'ክፍሉ ደርሷል';

  @override
  String get collabRoomStatusDeclined => 'መሳተፍ አይችሉም';

  @override
  String get collabRoomStatusLeft => 'ለቅቀዋል';

  @override
  String get collabRoomStatusRemoved => 'በዚህኛው የሉም';

  @override
  String get collabRoomPickLayout => 'አቀማመጥ ይምረጡ';

  @override
  String get collabRoomStartButton => 'መቅረጽ ይጀምሩ';

  @override
  String get collabRoomStartHint =>
      'አንድ ሰው እንደተቀላቀለ ይጀምሩ። እስከዚያ ያልተቀላቀለ በዚህኛው አይሳተፍም።';

  @override
  String get collabRoomWaitingForHost => 'አስተናጋጁ መቅረጽ እስኪጀምር በመጠበቅ ላይ።';

  @override
  String get collabRoomJoinButton => 'ይቀላቀሉ';

  @override
  String get collabRoomLeaveButton => 'ክፍሉን ይልቀቁ';

  @override
  String get collabRoomFilmPartButton => 'የኔን ክፍል ልቅረጽ';

  @override
  String get collabRoomRefilmPartButton => 'እንደገና ይቅረጹ';

  @override
  String get collabRoomFilmHint =>
      'እያንዳንዱ ሰው የራሱን ክፍል ይቀርጻል። ክፍሉ በእርስዎ ሕዋስ ቅርጽ ይቆረጣል።';

  @override
  String get collabRoomComposeButton => 'ያገናኙ';

  @override
  String get collabRoomComposeWaiting => 'የሁሉንም ክፍሎች በመጠበቅ ላይ።';

  @override
  String get collabRoomSoundHint => 'ድምፁን ለመጠቀም አንድ ክፍል ይንኩ።';

  @override
  String get collabRoomSoundSemanticLabel => 'የዚህን ክፍል ድምፅ ይጠቀሙ';

  @override
  String get collabRoomRemoveMember => 'ያስወግዱ';

  @override
  String get collabRoomCancelButton => 'ይሰርዙ';

  @override
  String get collabRoomCancelConfirmTitle => 'ይህ ቪዲዮ ይሰረዝ?';

  @override
  String get collabRoomCancelConfirmBody => 'ክፍሉ ለሁሉም ይዘጋል።';

  @override
  String get collabRoomPickNewLayout => 'አንድ ሰው ወጥቷል። ለቀሩት ሰዎች አቀማመጥ ይምረጡ።';

  @override
  String get collabRoomPickLayoutForAll =>
      'አንድ ሰው ተቀላቅሏል። ለሁሉም የሚስማማ አቀማመጥ ይምረጡ።';

  @override
  String get collabRoomComposing => 'በማገናኘት ላይ…';

  @override
  String get collabRoomComposeFailed => 'ቪዲዮውን ማገናኘት አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get collabRoomPosted => 'ይህ ቪዲዮ ታትሟል። ሁላችሁም ጥሩ ሠርታችኋል!';

  @override
  String get collabRoomCancelled => 'ይህ ክፍል ተሰርዟል።';

  @override
  String get collabRoomActionFailed => 'አልተሳካም። ግንኙነትዎን ያረጋግጡ እና እንደገና ይሞክሩ።';

  @override
  String get collabRoomRemovedYou => 'በዚህኛው የሉበትም።';

  @override
  String get collabRoomDeclinedYou => 'ይህን ግብዣ አልተቀበሉም።';

  @override
  String get collabRoomPartSent => 'ክፍልዎ ደርሷል። አስተናጋጁ ሁሉንም ያገናኛል።';

  @override
  String get collabRoomPartTitle => 'የእርስዎ ክፍል';

  @override
  String get collabRoomPartRendering => 'ክፍልዎ በመዘጋጀት ላይ…';

  @override
  String get collabRoomPartRenderFailed => 'ክፍልዎን ማዘጋጀት አልተቻለም።';

  @override
  String get collabRoomPartSendButton => 'ክፍሌን ላክ';

  @override
  String collabRoomPartUploading(String progress) {
    return 'ክፍልዎ በመጫን ላይ… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'ተጭኗል። ለመላክ ዝግጁ ነው።';

  @override
  String get collabRoomInviteAgain => 'እንደገና ጋብዝ';

  @override
  String get collabRoomLeaveConfirmTitle => 'ይህን ክፍል ይልቀቁ?';

  @override
  String get collabRoomLeaveConfirmBody => 'ተመልሰው እንዲገቡ መጋበዝ የሚችለው አዘጋጁ ብቻ ነው።';

  @override
  String get collabRoomPartSendFailed => 'ክፍልዎን መላክ አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get collabRoomLobbyTitle => 'አብሮ ቪዲዮ መሥራት';

  @override
  String get collabRoomLobbyBody =>
      'እስከ 3 ጓደኞች ይጋብዙ። እያንዳንዱ ሰው የራሱን ክፍል ይቀርጻል፣ ሁሉም በአንድ የተከፈለ ማያ ቪዲዮ ይገናኛል።';

  @override
  String get collabRoomLobbyBodyShort => 'እስከ 3 ጓደኞች። አንድ የተከፈለ ማያ ቪዲዮ።';

  @override
  String get collabRoomLobbyInvite => 'ጓደኞችን ይጋብዙ';

  @override
  String get collabRoomInvitePickerTitle => 'ማን ይሳተፋል?';

  @override
  String get collabRoomTileHosting => 'የእርስዎ ክፍል';

  @override
  String get collabRoomTileGuest => 'የጓደኛ ክፍል';

  @override
  String collabRoomTileOwner(String name) {
    return 'የ$name ክፍል';
  }

  @override
  String get collabRoomTileInvited => 'ተጋብዘዋል';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'ክፍሎች እየተቀረጹ ነው · $done ከ$total';
  }

  @override
  String get collabRoomPhaseLobby => 'ሰዎች እስኪቀላቀሉ በመጠበቅ ላይ';

  @override
  String get collabRoomPhaseReady => 'ለመቅረጽ ዝግጁ';

  @override
  String get collabRoomPhaseWaitingForHost => 'አስተናጋጁ መቅረጽ እስኪጀምር በመጠበቅ ላይ';

  @override
  String get collabRoomCreateFailed => 'ግብዣዎቹን መላክ አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get collabRoomInviteCardTitle => 'አብረን ቪዲዮ እንሥራ';

  @override
  String get collabRoomInviteCardBody => 'ክፍሉን ይቀላቀሉ፣ እያንዳንዱም የራሱን ክፍል ይቀርጻል።';

  @override
  String get collabRoomOpenButton => 'ክፍሉን ይክፈቱ';

  @override
  String get collabRoomCallMute => 'ድምፅ ያጥፉ';

  @override
  String get collabRoomCallUnmute => 'ድምፅ ይክፈቱ';

  @override
  String get collabRoomCallCameraOn => 'ካሜራ ያብሩ';

  @override
  String get collabRoomCallCameraOff => 'ካሜራ ያጥፉ';

  @override
  String get collabRoomCallConnecting => 'ጥሪዎ በመገናኘት ላይ…';

  @override
  String get collabRoomCallFailed =>
      'ጥሪውን መጀመር አልተቻለም። Divine ማይክሮፎንዎን መጠቀም መፈቀዱን ያረጋግጡ።';

  @override
  String get collabRoomCallUnreachable =>
      'ሌሎቹን ማግኘት አልተቻለም። ግንኙነትዎን ያረጋግጡ እና እንደገና ይሞክሩ።';

  @override
  String get collabRoomCallJoin => 'ጥሪውን ተቀላቀል';

  @override
  String get collabRoomCallCameraFailed => 'ካሜራዎን ማብራት አልተቻለም።';

  @override
  String get collabRoomCallMuted => 'ድምፅ ጠፍቷል';

  @override
  String get collabRoomSwapSeatHint => 'ቦታዎቹን ለመቀያየር በአቀማመጡ ላይ ሁለት ቦታዎችን ይንኩ።';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'ይህን ቦታ ይቀይሩ';

  @override
  String get collabRoomArrangementSideBySide => 'ጎን ለጎን';

  @override
  String get collabRoomArrangementSeries => 'አንዱ ከሌላው በኋላ';

  @override
  String get collabRoomPartLengthLabel => 'እያንዳንዱ ክፍል';

  @override
  String get collabRoomSwapOrderHint => 'ቅደም ተከተሉን ለመቀያየር ሁለት ክፍሎችን ይንኩ።';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'እያንዳንዱ ሰው የራሱን ክፍል እስከ $seconds ሰከንድ ይቀርጻል። ክፍሎቹ አንዱ ከሌላው በኋላ ይጫወታሉ።';
  }

  @override
  String get collabRoomSeriesReadyHint => 'ሁሉም ክፍሎች ደርሰዋል። ያገናኙት!';

  @override
  String get badgeDiscoveryTitle => 'ባጆች ሰዎችን ያገናኛሉ';

  @override
  String get badgeDiscoveryBody =>
      'ማንኛውም ሰው ባጆችን መፍጠር እና መሸለም ይችላል። በመገለጫዎ ላይ የሚታዩትን እርስዎ ይመርጣሉ። ማህበረሰቡን ለማወቅ እና አባላቱን ለመከተል ባጅ ያስሱ።';

  @override
  String get badgeDiscoveryMyBadges => 'የእኔ ባጆች';

  @override
  String get badgeDiscoveryEmpty =>
      'እስካሁን ማህበረሰቦች አልተገኙም። እንደገና ለመሞከር ወደ ታች ይጎትቱ።';

  @override
  String get badgeCommunityFollowHint =>
      'የማህበረሰቡን ቪዲዮዎች ወደሚከተሏቸው ዝርዝር ያክላል። ሰዎችን በተናጠል ይከተሉ።';

  @override
  String get badgeOfficialLabel => 'ይፋዊ';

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
    return 'በ$website ላይ ተጨማሪ ይወቁ';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return 'የ$badgeName ቪዲዮዎች';
  }

  @override
  String get menuBarEdit => 'አርትዕ';

  @override
  String get menuBarUndo => 'ቀልብስ';

  @override
  String get menuBarRedo => 'ድገም';

  @override
  String get menuBarCut => 'ቁረጥ';

  @override
  String get menuBarCopy => 'ቅዳ';

  @override
  String get menuBarPaste => 'ለጥፍ';

  @override
  String get menuBarSelectAll => 'ሁሉንም ምረጥ';

  @override
  String get menuBarView => 'እይታ';

  @override
  String get menuBarVideo => 'ቪዲዮ';

  @override
  String get menuBarPreviousVideo => 'ቀዳሚ ቪዲዮ';

  @override
  String get menuBarNextVideo => 'ቀጣይ ቪዲዮ';

  @override
  String get menuBarPlayPause => 'አጫውት/ለአፍታ አቁም';

  @override
  String get menuBarMute => 'ድምጸ-ከል አድርግ';

  @override
  String get menuBarUnmute => 'ድምጸ-ከል አንሳ';

  @override
  String get menuBarWindow => 'መስኮት';

  @override
  String get menuBarHelp => 'እገዛ';

  @override
  String get emailConfirmationTitle => 'ኢሜይልዎን ያረጋግጡ';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return 'ወደ $email አገናኝ ልከናል። መልእክቶችን ለመክፈት እና ሁልጊዜ ወደ መለያዎ መመለስ እንዲችሉ አገናኙን ይንኩ።';
  }

  @override
  String get emailConfirmationResendButton => 'ኢሜይሉን እንደገና ይላኩ';

  @override
  String emailConfirmationNotice(String email) {
    return 'ገብተዋል! መለያዎን ለማረጋገጥ ወደ $email የተላከውን ኢሜይል ይመልከቱ።';
  }

  @override
  String get emailConfirmationResendSent =>
      'የማረጋገጫ ጥያቄዎን ተቀብለናል። ኢሜይልዎን ይመልከቱ።';

  @override
  String get emailConfirmationResendFailed =>
      'መላክ አልተቻለም። ትንሽ ቆይተው እንደገና ይሞክሩ።';

  @override
  String get emailConfirmationMessagesTitle => 'መልእክት መላክ ለመጀመር ኢሜይልዎን ያረጋግጡ';

  @override
  String emailConfirmationMessagesBody(String email) {
    return 'ወደ $email የላክነውን አገናኝ ይንኩ። ከዚያ መልእክቶች ሙሉ በሙሉ የእርስዎ ናቸው።';
  }

  @override
  String get emailConfirmationCheckInbox => 'የማረጋገጫ ሊንኩን በገቢ መልዕክቶችዎ ውስጥ ይፈልጉ።';

  @override
  String get emailConfirmationDone => 'ኢሜይሉ ተረጋግጧል። መልእክቶች ተከፍተዋል።';

  @override
  String get emailConfirmationLinkConfirmed => 'ኢሜይሉ ተረጋግጧል።';

  @override
  String get emailConfirmationAddEmailTitle => 'ኢሜይል ያክሉ';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      'መለያዎ አሁን ኢሜይል የለውም። ሁልጊዜ ተመልሰው መግባት እንዲችሉ አንድ ያክሉ።';

  @override
  String get emailConfirmationAddEmailButton => 'ኢሜይል ያክሉ';

  @override
  String get emailConfirmationSendBlocked => 'መልእክቶችን ለመላክ ኢሜይልዎን ያረጋግጡ።';

  @override
  String get emailConfirmationCapReached =>
      'ለአዲስ መለያዎች የሰዓት ገደቡ ይህ ነው። ገደቡን ለማንሳት ኢሜይልዎን ያረጋግጡ።';

  @override
  String get findPeopleTitle => 'ሰዎችን ፈልግ';

  @override
  String get findPeopleDescription => 'ንቁ ፈጣሪዎችን እና የተመለሱ የVine ማህደሮችን ተከተል።';

  @override
  String get findPeopleSuggested => 'ለእርስዎ የተጠቆመ';

  @override
  String get findPeopleArchive => 'የተመለሰ የVine ማህደር';

  @override
  String get findPeopleEmpty => 'አሁን ተጨማሪ ጥቆማዎች የሉም። አንድ ሰው ለመፈለግ ይሞክሩ።';

  @override
  String get findPeopleDismiss => 'ጥቆማውን አስወግድ';

  @override
  String get findPeopleLoadMore => 'ተጨማሪ ጫን';

  @override
  String get findPeopleContinueWatching => 'መመልከትዎን ይቀጥሉ';

  @override
  String get settingsSearchHint => 'ቅንብሮችን ፈልግ';

  @override
  String get settingsSearchNoResults => 'ምንም ቅንብሮች አልተገኙም። ሌላ ቃል ሞክር።';

  @override
  String get settingsSearchTextSizeKeywords =>
      'የፊደል መጠን ማጉላት ትልቅ ትንሽ ፊደላት ተደራሽነት';

  @override
  String get settingsSearchAppearanceKeywords => 'ገጽታ ጨለማ ሁነታ ብርሃን ሁነታ ቀለሞች';

  @override
  String get libraryBackupTitle => 'የቤተ-መጻሕፍት ምትኬ';

  @override
  String get settingsStorageBackupDescription =>
      'ክሊፖችዎን እና ረቂቆችዎን ወደ ሌላ መሣሪያ ያዛውሩ። የይዘት መታወቂያዎቻቸው አብረዋቸው ይሄዳሉ።';

  @override
  String get settingsStorageBackupButton => 'ምትኬ ማስቀመጥ ወይም መመለስ';

  @override
  String get libraryBackupIntro =>
      'ክሊፖችዎን እና ረቂቆችዎን በአንድ ፋይል ያስቀምጡ፣ ከዚያ በሌላ መሣሪያ ላይ ይመልሱት። የይዘት መታወቂያዎች ከክሊፖችዎ ጋር ይቆያሉ።';

  @override
  String get libraryBackupEncryptionNote =>
      'ፋይሉ የተመሰጠረ ነው። ሊከፍተው የሚችለው የእርስዎ መለያ ብቻ ነው።';

  @override
  String get libraryBackupBackUpButton => 'የቤተ-መጻሕፍት ምትኬ ማስቀመጥ';

  @override
  String get libraryBackupRestoreButton => 'ከምትኬ መመለስ';

  @override
  String get libraryBackupPreparing => 'ቤተ-መጻሕፍትዎ እየተዘጋጀ ነው…';

  @override
  String get libraryBackupWriting => 'ምትኬው እየተቀመጠ ነው…';

  @override
  String get libraryBackupReading => 'ምትኬው እየተከፈተ ነው…';

  @override
  String get libraryBackupRestoring => 'ቤተ-መጻሕፍቱ እየተመለሰ ነው…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done ከ$total';
  }

  @override
  String get libraryBackupKeepOpen => 'እስኪጠናቀቅ ድረስ Divineን ክፍት ያድርጉ።';

  @override
  String get libraryBackupSavedTitle => 'ምትኬው ተቀምጧል';

  @override
  String get libraryBackupRestoredTitle => 'ቤተ-መጻሕፍቱ ተመልሷል';

  @override
  String get libraryBackupSizeLabel => 'መጠን';

  @override
  String get libraryBackupLeftOutTitle => 'አንዳንድ ክሊፖች በምትኬው ውስጥ አይካተቱም';

  @override
  String get libraryBackupLeftOutIntro =>
      'ምትኬ የሚይዘው የይዘት መታወቂያ ያላቸውን ክሊፖች እና ሁሉም ክሊፖቻቸው መታወቂያ ያላቸውን ረቂቆች ብቻ ነው፤ ይህም የሚመለሰው ሁሉ በDivine መቀረጹን ማረጋገጡን እንዲቀጥል ነው። እነዚህ ሊካተቱ አይችሉም፦';

  @override
  String get libraryBackupLeftOutLabel => 'የተተዉ ክሊፖች';

  @override
  String get libraryBackupBackUpRestButton => 'የቀሩትን ምትኬ ማስቀመጥ';

  @override
  String get libraryBackupNothingLeft => 'እስካሁን ምትኬ ውስጥ ሊገባ የሚችል ነገር የለም።';

  @override
  String get libraryBackupLeftOutMissingFootage =>
      'የቪዲዮ ፋይሉ ከእንግዲህ በዚህ መሣሪያ ላይ የለም።';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      'የይዘት መታወቂያዎቹ አሁን ሊታከሉ አልቻሉም፣ ምናልባት ከመስመር ውጭ ስለሆኑ ሊሆን ይችላል። ለማካተት ቆይተው እንደገና ምትኬ ያስቀምጡ።';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'ይህ የDivine ስሪት የይዘት መታወቂያዎችን ማከል አይችልም።';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'የስቶፕ ሞሽን ክሊፖች ከፎቶዎች የተሠሩ ናቸው፣ ፎቶዎች ደግሞ የይዘት መታወቂያ መያዝ አይችሉም።';

  @override
  String get libraryBackupLeftOutNoProof =>
      'የይዘት መታወቂያ የለውም፣ Divineም በኋላ ሊያክለው አይችልም።';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'የይዘት መታወቂያዎቹ በDivine መቀረጹን አያረጋግጡም።';

  @override
  String get libraryBackupLeftOutDraftsLabel => 'የተተዉ ረቂቆች';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'ከክሊፖቹ አንዱ ከእንግዲህ በዚህ መሣሪያ ላይ የለም።';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'ለአንዱ ክሊፑ የይዘት መታወቂያዎች አሁን ሊታከሉ አልቻሉም፣ ምናልባት ከመስመር ውጭ ስለሆኑ ሊሆን ይችላል። ለማካተት ቆይተው እንደገና ምትኬ ያስቀምጡ።';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'ከክሊፖቹ አንዱ የይዘት መታወቂያ የለውም፣ Divineም በኋላ ሊያክለው አይችልም።';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'የአንዱ ክሊፑ የይዘት መታወቂያዎች በDivine መቀረጹን አያረጋግጡም።';

  @override
  String get libraryBackupAlreadyHereLabel => 'በዚህ መሣሪያ ላይ አስቀድሞ አለ';

  @override
  String get libraryBackupUnreadableLabel => 'ተዘሏል፣ ሊነበብ አልቻለም';

  @override
  String get libraryBackupUnprovenLabel => 'ተዘሏል፣ ትክክለኛ የይዘት መታወቂያ የለውም';

  @override
  String get libraryBackupDoneButton => 'ተጠናቋል';

  @override
  String get libraryBackupUnavailable =>
      'መለያዎ ገና ዝግጁ አይደለም። ከትንሽ ቆይታ በኋላ እንደገና ይሞክሩ።';

  @override
  String get libraryBackupNothingToBackUp => 'እስካሁን ምትኬ የሚቀመጥለት ነገር የለም።';

  @override
  String get libraryBackupSignerFailed =>
      'የመለያዎን ቁልፍ ማግኘት አልተቻለም። ግንኙነትዎን ያረጋግጡና እንደገና ይሞክሩ።';

  @override
  String get libraryBackupCheckUnavailable =>
      'የይዘት መታወቂያዎችን ማረጋገጥ አልተቻለም። ከበይነመረብ ጋር ይገናኙና እንደገና ይሞክሩ።';

  @override
  String get libraryBackupWrongAccount =>
      'ይህ ምትኬ የሌላ መለያ ነው። ለመመለስ በዚያ መለያ ይግቡ።';

  @override
  String get libraryBackupNotABackup => 'ይህ ፋይል የDivine ምትኬ አይደለም።';

  @override
  String get libraryBackupNewerVersion =>
      'ይህ ምትኬ ከአዲስ የDivine ስሪት የመጣ ነው። መተግበሪያውን ያዘምኑና እንደገና ይሞክሩ።';

  @override
  String get libraryBackupDamaged => 'ይህ ምትኬ ተበላሽቷል። ምንም ነገር አልተመለሰም።';

  @override
  String get libraryBackupStorageFailed =>
      'ፋይሉን ማንበብ ወይም መጻፍ አልተቻለም። በቂ ቦታ መኖሩን ያረጋግጡና እንደገና ይሞክሩ።';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'የNSFW ይዘት ቅንብሮች በdivine.video ላይ ይተዳደራሉ።';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'ይህ ቪዲዮ በዕድሜ የተገደበ ነው። የአዋቂዎች ይዘት ቅንብሮችን በdivine.video ላይ ያስተዳድሩ።';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' Divine ለተቃውሞ የሚዳርግ ይዘት ወይም ተሳዳቢ ተጠቃሚዎች ምንም ትዕግሥት የለውም።';

  @override
  String get cameraTipsOpenLabel => 'የ6 ሰከንድ ምክሮች';

  @override
  String get cameraTipsSheetTitle => 'የ6 ሰከንድ ምክሮች';

  @override
  String get cameraTipsAttribution => 'ትምህርቶች በ @howtodivine';

  @override
  String get cameraTipsRecommendedSection => 'ለዚህ መሳሪያ';

  @override
  String get cameraTipsMoreSection => 'ተጨማሪ የ6 ሰከንድ ምክሮች';

  @override
  String get cameraTipsAllSection => 'የ6 ሰከንድ ትምህርቶችን ይመልከቱ';

  @override
  String get cameraTipsLoadErrorTitle => 'የቪዲዮ ትምህርቶችን መጫን አልተቻለም';

  @override
  String get cameraTipsLoadErrorRetry => 'እንደገና ሞክር';

  @override
  String get cameraTipsEmptyMessage =>
      'ከ @howtodivine አዳዲስ የ6 ሰከንድ ትምህርቶችን ለማግኘት በቅርቡ ተመልሰው ይመልከቱ።';

  @override
  String get cameraTipsPlayVideoLabel => 'ትምህርቱን አጫውት';

  @override
  String get cameraTipsPauseVideoLabel => 'ትምህርቱን ለጊዜው አቁም';

  @override
  String get cameraTipsClosePlayerLabel => 'የትምህርት ማጫወቻውን ዝጋ';

  @override
  String get cameraTipsFullscreenLabel => 'ትምህርቱን በሙሉ ማያ ገጽ ይመልከቱ';

  @override
  String get cameraTipsExitFullscreenLabel => 'ከሙሉ ማያ ገጽ ውጣ';

  @override
  String get cameraTipsLoadingLabel => 'ትምህርቶችን በመጫን ላይ';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return 'ሙዚቃ፦ $work በ$author';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'ፈጣሪ';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$author በ$source ላይ';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'ፈቃድ';

  @override
  String get cameraTipsCreditEdited => 'ለዚህ ትምህርት ተስተካክሏል';

  @override
  String get cameraTipsVideoUnavailable => 'ቅድመ እይታ አሁን አይገኝም';

  @override
  String get cameraTipsQuickTipCapture =>
      'እስከ 6 ሰከንድ የሚደርሱ ክሊፖችን ለመቅረጽ መቅረጫውን ይንኩ ወይም ይያዙ፣ ከዚያ በአርታኢው ውስጥ ያስተካክሉ።';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'በአንድ ጊዜ አንድ ፍሬም ለማንሳት እና ተደጋጋሚ አኒሜሽን ለመገንባት መቅረጫውን ይንኩ።';

  @override
  String get cameraTipsQuickTipTogether =>
      'ጓደኞችን በጋራ የተከፈለ ማያ ገጽ የ6 ሰከንድ ሉፕ እንዲቀርጹ ይጋብዙ።';

  @override
  String get cameraTipsQuickTipClassic =>
      'ፈጣን የ6 ሰከንድ ሉፖችን ለመቅረጽ በካሬ ቅድመ እይታው ላይ የትኛውም ቦታ ነክተው ይያዙ።';

  @override
  String get cameraTipsQuickTipUpload =>
      'ምግቡ በሰው የተሰራ ሆኖ እንዲቆይ እያንዳንዱ የDivine ቪዲዮ በመተግበሪያው ውስጥ ይቀረጻል።';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'ክሊፖችን ይቁረጡ፣ ድምጾችን ያክሉ፣ ይሳሉ ወይም ተለጣፊዎችን ያስቀምጡ — ሲፈልጉ ረቂቅዎ ደህንነቱ የተጠበቀ ነው።';

  @override
  String get cameraTipsQuickTipEditorText =>
      'የጽሑፍ ሽፋኖችን ያስውቡ እና በፍሬምዎ ላይ ወደፈለጉት ቦታ ይጎትቷቸው።';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      'በቪዲዮዎ ላይ በቀጥታ ይሳሉ፣ አፍታዎችን ያጉሉ ወይም መደበቅ የሚፈልጓቸውን ቦታዎች ይሸፍኑ።';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'ሌሎች ወደ ሉፕዎ እንዲቀላቀሉ ጥቅሶችን፣ ጥያቄዎችን ወይም የምላሽ ተለጣፊዎችን ያክሉ።';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      'ሙዚቃን፣ ብጁ ድምጾችን ወይም የድምጽ መግለጫን ያክሉ እና ከክሊፖችዎ ጋር ያስተካክሏቸው።';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'ክሊፖችን በተከፈለ ማያ ገጽ አቀማመጥ ያደራጁ ወይም እንደ ተንሳፋፊ ሽፋን ይለዩዋቸው።';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'ለሉፕዎ የራሱ የሆነ መልክ ለመስጠት የእይታ ተጽዕኖዎችን፣ ማጣሪያዎችን ወይም የቀለም ማስተካከያዎችን ያጣምሩ።';

  @override
  String get videoRecorderShutterHintCapture => 'ለመቅረጽ ይንኩ ወይም ይያዙ';

  @override
  String get videoRecorderShutterHintStopMotion => 'ፍሬም ለማንሳት ይንኩ';

  @override
  String get videoRecorderShutterHintClassic => 'ለመቅረጽ የትኛውም ቦታ ነክተው ይያዙ';

  @override
  String get walletTitle => 'ቦርሳ';

  @override
  String get walletSettingsSubtitle => 'Cashu ecash እና Zaps';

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
  String get walletDisabledMessage => 'ቦርሳ ለዚህ መለያ አይገኝም።';

  @override
  String get walletApprovalNeededTitle => 'የቦርሳ ዝግጅትን ያጽድቁ';

  @override
  String get walletApprovalNeededBody =>
      'የእርስዎን Cashu ቦርሳ ለማዘጋጀት ፈራሚዎ ፈቃድ ያስፈልገዋል።';

  @override
  String get walletApprovalNeededAction => 'እንደገና ሞክር';

  @override
  String get walletPendingRecoveryNotice =>
      'የቀደመ ክፍያ ከበስተጀርባ እየተረጋገጠ ነው። ቀሪ ሂሳብዎ ካልተሟላ ያድሱ።';

  @override
  String get walletRefreshTooltip => 'ቦርሳን አድስ';

  @override
  String get walletDepositAction => 'ገቢ አድርግ';

  @override
  String get walletWithdrawAction => 'አውጣ';

  @override
  String get walletReceiveTokenAction => 'ቶከን ተቀበል';

  @override
  String get walletSendTokenAction => 'ቶከን ላክ';

  @override
  String get walletDepositTitle => 'በLightning ገቢ አድርግ';

  @override
  String get walletAmountSatsLabel => 'መጠን (sats)';

  @override
  String get walletCreateInvoiceAction => 'ደረሰኝ ፍጠር';

  @override
  String get walletInvoiceReadyTitle => 'የLightning ደረሰኝ';

  @override
  String get walletCopyInvoiceAction => 'ደረሰኝ ቅዳ';

  @override
  String get walletInvoiceCopied => 'ደረሰኙ ተቀድቷል';

  @override
  String get walletCheckPaymentAction => 'ክፍያውን አረጋግጥ';

  @override
  String get walletDismissAction => 'ዝጋ';

  @override
  String get walletWithdrawTitle => 'የLightning ደረሰኝ ክፈል';

  @override
  String get walletInvoiceInputLabel => 'የBOLT11 ደረሰኝ';

  @override
  String get walletPayInvoiceAction => 'ደረሰኝ ክፈል';

  @override
  String get walletReceiveTokenTitle => 'የCashu ቶከን አስገባ';

  @override
  String get walletTokenInputLabel => 'የCashu ቶከን (cashuB...)';

  @override
  String get walletRedeemAction => 'አስገባ';

  @override
  String get walletSendTokenTitle => 'የCashu ቶከን ፍጠር';

  @override
  String get walletExportTokenAction => 'ቶከን ፍጠር';

  @override
  String get walletExportedTokenTitle => 'የCashu ቶከን ዝግጁ ነው';

  @override
  String get walletCopyTokenAction => 'ቶከን ቅዳ';

  @override
  String get walletTokenCopied => 'ቶከኑ ተቀድቷል';

  @override
  String get walletLightningAddressCopied => 'የLightning አድራሻ ተቀድቷል';

  @override
  String get walletMintsSectionTitle => 'ሚንቶች';

  @override
  String get walletNoMintsConfigured => 'እስካሁን የተዋቀረ ሚንት የለም።';

  @override
  String get walletAddMintAction => 'ሚንት ጨምር';

  @override
  String get walletAddMintTitle => 'የCashu ሚንት ጨምር';

  @override
  String get walletMintUrlLabel => 'የሚንት URL';

  @override
  String get walletHistorySectionTitle => 'የቅርብ ጊዜ እንቅስቃሴ';

  @override
  String get walletHistoryEmpty => 'እስካሁን የቦርሳ እንቅስቃሴ የለም።';

  @override
  String get walletHistoryReceived => 'ተቀብሏል';

  @override
  String get walletHistorySent => 'ተልኳል';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats ወደ ቦርሳዎ ተጨምረዋል',
      one: '$count sat ወደ ቦርሳዎ ተጨምሯል',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'ደረሰኙ ገና አልተከፈለም። ከከፈሉ በኋላ እንደገና ያረጋግጡ።';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats ገብተዋል',
      one: '$count sat ገብቷል',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'የ$count sats ቶከን ተፈጥሯል',
      one: 'የ$count sat ቶከን ተፈጥሯል',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats ተከፍለዋል',
      one: '$count sat ተከፍሏል',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending => 'ክፍያው ማረጋገጫ እየጠበቀ ነው።';

  @override
  String get walletFeedbackWithdrawUncertain =>
      'የክፍያው ሁኔታ ግልጽ አይደለም — ገንዘቡ አሁንም በሂደት ላይ ሊሆን ይችላል። እንደገና ከመሞከርዎ በፊት ቦርሳዎን ያድሱ።';

  @override
  String get walletFeedbackMintAdded => 'ሚንት ተጨምሯል';

  @override
  String get walletPaymentInsufficientBalance =>
      'ክፍያውንና ክፍያ አገልግሎት ወጪውን ለመሸፈን በቂ ሳቶች የሉም።';

  @override
  String get zapRecipientWalletUnavailable => 'ተቀባዩ Zaps ሊቀበል አይችልም።';

  @override
  String get walletGenericError => 'የቦርሳ ክንውኑ አልተሳካም';

  @override
  String get walletNotReadyError =>
      'ቦርሳው ገና ዝግጁ አይደለም። ዝግጅቱን ለመጨረስ በቅንብሮች ውስጥ ቦርሳን ይክፈቱ።';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return 'ለ$recipient Zap ላክ';
  }

  @override
  String get zapSheetTitleFallback => 'Zap ላክ';

  @override
  String get zapCustomAmountLabel => 'ብጁ መጠን (sats)';

  @override
  String get zapCommentLabel => 'ማስታወሻ (ይፋ ሊሆን ይችላል)';

  @override
  String zapSendButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats Zap ላክ',
      one: '$count sat Zap ላክ',
    );
    return '$_temp0';
  }

  @override
  String get zapInsufficientBalance =>
      'በቂ ቀሪ ሂሳብ የለም። ለመቀጠል በLightning sats ገቢ ያድርጉ።';

  @override
  String get zapAddSatsAction => 'በLightning sats ጨምር';

  @override
  String get zapSendingLabel => 'Zap እየተላከ ነው...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats ተልከዋል',
      one: '$count sat ተልኳል',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap ማረጋገጫ እየጠበቀ ነው';

  @override
  String get zapUncertainTitle => 'የZap ሁኔታ ግልጽ አይደለም';

  @override
  String get zapUncertainBody =>
      'ይህ ክፍያ አሁንም በሂደት ላይ ሊሆን ይችላል። በጭፍን አይሞክሩ — እንደገና ከመላክዎ በፊት ቦርሳዎን ያድሱ።';

  @override
  String get zapFailedTitle => 'Zap አልተሳካም';

  @override
  String get zapDoneAction => 'ተከናውኗል';

  @override
  String get zapRetryAction => 'እንደገና ሞክር';

  @override
  String get zapCancelAction => 'ሰርዝ';

  @override
  String get walletPaymentSendingDisabled => 'ለዚህ መለያ Zap መላክ ተሰናክሏል።';

  @override
  String get walletPaymentInvalidInput =>
      'እባክዎ ደረሰኙን ወይም ቶከኑን ያረጋግጡና እንደገና ይሞክሩ።';

  @override
  String get walletDeleteAccountBlockedTitle => 'መጀመሪያ የዋሌት ገንዘብዎን ያውጡ';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'ዋሌትዎ አሁንም ecash sats ይዟል። ይህን መለያ ከመሰረዝዎ በፊት ቀሪ ሂሳብዎን ያውጡ ወይም ይላኩ — የተሰረዙ የፊርማ ቁልፎች ሊመለሱ አይችሉም።';

  @override
  String get walletDeleteAccountBlockedPending =>
      'የዋሌት ክፍያ አሁንም ከበስተጀርባ እየተጠናቀቀ ነው። ይህን መለያ ከመሰረዝዎ በፊት ዋሌትዎን ይክፈቱና እስኪጠናቀቅ ያድሱ።';

  @override
  String get walletDeleteAccountBlockedExport =>
      'ገና ያልተወሰደ የተላከ Cashu ቶከን አለዎት። ይህን መለያ ከመሰረዝዎ በፊት ሁኔታውን ያረጋግጡ ወይም መልሰው ይውሰዱት።';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'በዚህ መሣሪያ ላይ የአካባቢ ዋሌት ፋይል አለ፣ ነገር ግን የምስጠራ ቁልፉ ሊነበብ አልቻለም። ይህን መለያ ከመሰረዝዎ በፊት ዋሌትዎን ያረጋግጡ።';

  @override
  String get walletOpenWalletAction => 'ዋሌት ክፈት';

  @override
  String get walletCustodyDisclosure =>
      'የecash ቀሪ ሂሳብ የሚያዘው በCashu mintዎ እንጂ በDivine አይደለም። mint ቢዘጋ ወይም ቶከኖችን መቀበል ቢያቆም Divine ገንዘብ መመለስ አይችልም።';

  @override
  String get walletWithdrawOnlyNotice =>
      'ለዚህ መለያ Zap መላክ እና አዲስ ማስቀመጫዎች ተሰናክለዋል። አሁንም ቀሪ ሂሳብዎን ማውጣት ወይም መላክ ይችላሉ።';

  @override
  String get walletTakeBackTokenAction => 'መልሰህ ውሰድ';

  @override
  String get walletReviewPaymentAction => 'ክፍያን ገምግም';

  @override
  String get walletReviewTokenAction => 'ቶከንን ገምግም';

  @override
  String get walletPreviewAmountLabel => 'መጠን';

  @override
  String get walletWithdrawFeeReserveLabel => 'ከፍተኛ የክፍያ መጠባበቂያ';

  @override
  String get walletPreviewMintLabel => 'ሚንት';

  @override
  String get walletEditInputAction => 'አርትዕ';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'ይህ ቶከን ከማይታወቅ mint ($mintHost) የመጣ ነው። ከሚያምኑዋቸው mints ብቻ ቶከኖችን ይውሰዱ።';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'ገና ጊዜው ያላለፈበት ንቁ የLightning ማስቀመጫ ደረሰኝ አለዎት። ይህን መለያ ከመሰረዝዎ በፊት ዋሌትዎን ይክፈቱና ክፍያውን ያረጋግጡ።';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'ዋሌትዎ አሁንም $count sats ይዟል። ይህን መለያ ከመሰረዝዎ በፊት ቀሪ ሂሳብዎን ያውጡ ወይም ይላኩ — የተሰረዙ የፊርማ ቁልፎች ሊመለሱ አይችሉም።',
      one:
          'ዋሌትዎ አሁንም $count sat ይዟል። ይህን መለያ ከመሰረዝዎ በፊት ቀሪ ሂሳብዎን ያውጡ ወይም ይላኩ — የተሰረዙ የፊርማ ቁልፎች ሊመለሱ አይችሉም።',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'ለማንኛውም ሰርዝ';

  @override
  String get walletDeleteAccountForfeitTitle => 'የዋሌት ገንዘብን በቋሚነት ይጣሉ?';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'ይህን መለያ መሰረዝ የፊርማ ቁልፎቹን በቋሚነት ይሰርዛል። ማንኛውም ቀሪ የecash ሂሳብ ወይም በመጠባበቅ ላይ ያለ ክፍያ ለዘላለም ይጠፋል እና በDivine ሊመለስ አይችልም።';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'ይህን መለያ መሰረዝ የፊርማ ቁልፎቹን በቋሚነት ይሰርዛል። ቀሪው $count sats ለዘላለም ይጠፋል እና በDivine ሊመለስ አይችልም።',
      one:
          'ይህን መለያ መሰረዝ የፊርማ ቁልፎቹን በቋሚነት ይሰርዛል። ቀሪው $count sat ለዘላለም ይጠፋል እና በDivine ሊመለስ አይችልም።',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction => 'ሰርዝ እና ገንዘቡን ጣል';

  @override
  String get yearInReviewTitle => '2026 በሉፖች';

  @override
  String get yearInReviewUnavailable => 'የዓመቱ ማጠቃለያዎ አይገኝም።';

  @override
  String yearInReviewThrough(String date) {
    return 'እስከ $date';
  }

  @override
  String get yearInReviewIncludeStats => 'ስታቲስቲክሴን ማሳየት';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ብዙ ሰዎች የወደዷቸው $countString ቪዲዮዎቼ',
      one: 'ብዙ ሰዎች የወደዱት ቪዲዮዬ',
    );
    return '$_temp0';
  }

  @override
  String get yearInReviewTagline => 'በሚቀጥለው ሉፕ እንገናኝ።';

  @override
  String get yearInReviewPreview => 'ማጠቃለያዬን ፍጠር';

  @override
  String get yearInReviewSharePost => 'ልጥፉን አጋራ';

  @override
  String get yearInReviewPublicPost => 'ማንኛውም ሰው ይህን ልጥፍ ማየትና ማጋራት ይችላል።';

  @override
  String get yearInReviewPost => 'በDivine ላይ ለጥፍ';

  @override
  String get yearInReviewCommunity => 'የDivine ዓመት በሉፖች';

  @override
  String get yearInReviewPosts => 'የለጠፍኳቸው ቪዲዮዎች';

  @override
  String yearInReviewApproximateValue(String count) {
    return '≈$count';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return 'ከ$date ጀምሮ የተመለከቱ ሰዎች';
  }

  @override
  String get yearInReviewClipsUnavailable =>
      'አንዳንድ ቪዲዮዎች ስላልተገኙ ከማጠቃለያው ቀርተዋል።';

  @override
  String get watchHistoryTitle => 'የእይታ ታሪክ';

  @override
  String get watchHistorySettingsSubtitle => 'በዚህ መሣሪያ ላይ የተመለከቷቸው ቪዲዮዎች';

  @override
  String get watchHistoryEmptyTitle => 'እስካሁን ምንም አልታየም';

  @override
  String get watchHistoryEmptyMessage =>
      'የሚመለከቷቸው ቪዲዮዎች እንደገና እንዲያገኟቸው እዚህ ይታያሉ።';

  @override
  String get watchHistoryClearLabel => 'የእይታ ታሪክን ያጽዱ';

  @override
  String get watchHistoryClearConfirmTitle => 'የእይታ ታሪክዎ ይጽዳ?';

  @override
  String get watchHistoryClearConfirmMessage =>
      'ከዚህ መሣሪያ ላይ ይሰረዛል፣ መመለስም አይቻልም። አስቀድመው ያዩዋቸው ቪዲዮዎች በምግብዎ ውስጥ እንደገና ሊታዩ ይችላሉ።';

  @override
  String get watchHistoryClearConfirmButton => 'ያጽዱ';

  @override
  String get watchHistoryClearFailed => 'የእይታ ታሪክዎን ማጽዳት አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get desktopRailActivity => 'እንቅስቃሴ';

  @override
  String get desktopRailLibrary => 'ቤተ መፃህፍት';

  @override
  String get desktopRailCreate => 'ፍጠር';

  @override
  String get desktopToggleAutoAdvance => 'ራስ-ሰር ማስቀደም';

  @override
  String get desktopToggleReactions => 'ምላሾች';

  @override
  String get desktopAboutMadeWith => 'አብረው የሠሩት';

  @override
  String get desktopProvenanceVerified => 'ተረጋግጧል';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'በDivine ካሜራ ተቀርጾ በመሣሪያው ላይ ተፈርሟል።';

  @override
  String get desktopProvenanceHowWeVerify => 'እንዴት እንደምናረጋግጥ';

  @override
  String get desktopMenuComment => 'አስተያየት ይስጡ';

  @override
  String get desktopCopyLink => 'አገናኝ ይቅዱ';

  @override
  String get desktopShareTitle => 'ቀለበት ያጋሩ';

  @override
  String get desktopShareSendTo => 'ይላኩ ለ';

  @override
  String get desktopShareSaveToLibrary => 'ወደ ቤተ-መጽሐፍት ያስቀምጡ';

  @override
  String get desktopShareEscToClose => 'ለመዝጋት Esc';

  @override
  String get desktopCreatorLatestLoops => 'የቅርብ ጊዜ ቀለበቶች';

  @override
  String get desktopCreatorOpenProfile => 'መገለጫ ይክፈቱ';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return '$name ይከተላቸዋል';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return '$first እና $second ይከተሏቸዋል';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return '$first፣ $second እና ሌሎች $count ይከተሏቸዋል';
  }

  @override
  String get profileConfirmedBadgeTitle => 'የተረጋገጠ መገለጫ';

  @override
  String get profileConfirmedBadgeSemanticHint => 'ይህ መገለጫ እንዴት እንደተረጋገጠ ይመልከቱ';

  @override
  String get profileConfirmedSheetSubtitle =>
      'ይህ መገለጫ ከታች ያሉትን መለያዎች መቆጣጠሩን አረጋግጧል።';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'Divine ማረጋገጫ የተገናኙ መለያዎችን መቆጣጠር እንጂ ሕጋዊ ማንነትን አያረጋግጥም።';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return 'የ$identityን የ$platform መገለጫ ይክፈቱ';
  }

  @override
  String get profileLinkedAccountsHeading => 'የተገናኙ መለያዎች';
}
