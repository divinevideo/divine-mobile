// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Telugu (`te`).
class AppLocalizationsTe extends AppLocalizations {
  AppLocalizationsTe([String locale = 'te']) : super(locale);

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
  String get homeNewCreator => 'కొత్త సృష్టికర్త';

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
    return 'ఈ సందేశాన్ని తెరవడానికి $account ఖాతాకు మారాలా?';
  }

  @override
  String get notificationSettingsDirectMessages => 'ప్రత్యక్ష సందేశాలు';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      'పంపినవారి పేరు లేదా సందేశం చూపకుండా నోటిఫికేషన్ ఇవ్వండి.';

  @override
  String get dmNotificationMessageUnavailable => 'ఈ సందేశం అందుబాటులో లేదు.';

  @override
  String get devOptionsClipRecovery => 'క్లిప్ రికవరీ';

  @override
  String get devOptionsClipRecoveryDescription =>
      'మరొక ఖాతా క్రింద నిల్వ చేయబడిన రికార్డింగ్‌లను కనుగొంటుంది మరియు వీడియో ఫైల్‌లు ఇకపై ఎంట్రీ రిఫరెన్స్‌లు లేవు.';

  @override
  String get devOptionsClipRecoveryScan => 'స్కాన్';

  @override
  String get devOptionsClipRecoveryFailure => 'క్లిప్ రికవరీ విఫలమైంది';

  @override
  String devOptionsClipRecoveryVisible(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clipsక్లిప్‌లు',
      one: '$clipsక్లిప్',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$draftsచిత్తుప్రతులు',
      one: '$draftsడ్రాఫ్ట్',
    );
    return 'ఇప్పుడు కనిపిస్తుంది: $_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts =>
      'ఇతర ఖాతాల క్రింద దాచబడింది';

  @override
  String devOptionsClipRecoveryCounts(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clipsక్లిప్‌లు',
      one: '$clipsక్లిప్',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$draftsచిత్తుప్రతులు',
      one: '$draftsడ్రాఫ్ట్',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'ఈ ఖాతాకు తరలించండి';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return 'ప్రస్తావించని ఫైల్‌లు: $count ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => 'లైబ్రరీలో పునర్నిర్మించండి';

  @override
  String get devOptionsClipRecoveryEmpty => 'కోలుకోవడానికి ఏమీ లేదు';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'పునరుద్ధరించబడింది $countక్లిప్‌లు',
      one: 'పునరుద్ధరించబడింది $countక్లిప్',
    );
    return '$_temp0';
  }

  @override
  String get devOptionsClipRecoveryCopied => 'రికవరీ నివేదిక కాపీ చేయబడింది';

  @override
  String get devOptionsStorageFootprint => 'నిల్వ పాదముద్ర';

  @override
  String get devOptionsStorageFootprintDescription =>
      'యాప్ వ్రాసే ప్రతి డైరెక్టరీ. కాష్‌లను క్లియర్ చేయడం వల్ల ఇందులో కొంత భాగాన్ని మాత్రమే తిరిగి పొందుతుంది.';

  @override
  String get devOptionsStorageFootprintMeasure => 'కొలత';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return 'మొత్తం: $size';
  }

  @override
  String get devOptionsStorageFootprintCopied => 'నిల్వ నివేదిక కాపీ చేయబడింది';

  @override
  String get devOptionsStorageFootprintFailure => 'నిల్వను కొలవలేకపోయింది';

  @override
  String get feedTuningMoreLabel => 'ఇలాంటివి మరిన్ని';

  @override
  String get feedTuningLessLabel => 'ఇలాంటివి తక్కువ';

  @override
  String get feedTuningUndo => 'అన్డు';

  @override
  String get dmMessageBubbleVideoReplyHint => 'సూచించబడిన వీడియోను తెరవండి';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => 'సెట్టింగ్‌లు';

  @override
  String get settingsSecureAccount => 'మీ ఖాతాను సురక్షితం చేసుకోండి';

  @override
  String get settingsSessionExpired => 'సెషన్ గడువు ముగిసింది';

  @override
  String get settingsSessionExpiredSubtitle =>
      'పూర్తి యాక్సెస్‌ని పునరుద్ధరించడానికి మళ్లీ సైన్ ఇన్ చేయండి';

  @override
  String get settingsAccountRestoreFailed => 'ఖాతా పునరుద్ధరణ విఫలమైంది';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'మేము ఈ పరికరంలో ఆ ఖాతాను అన్‌లాక్ చేయలేకపోయాము. దానిలోకి తిరిగి సైన్ ఇన్ చేయడం అంటే మీరు ఇప్పుడు ఉన్న దాని నుండి సైన్ అవుట్ చేయడం.';

  @override
  String get settingsCreatorAnalytics => 'క్రియేటర్ అనలిటిక్స్';

  @override
  String get settingsSupportCenter => 'మద్దతు కేంద్రం';

  @override
  String get settingsNotifications => 'నోటిఫికేషన్‌లు';

  @override
  String get settingsBlueskyPublishing => 'Bluesky పబ్లిషింగ్';

  @override
  String get settingsBlueskyPublishingSubtitle =>
      'క్రాస్‌పోస్టింగ్‌ని Blueskyకి నిర్వహించండి';

  @override
  String get settingsNostrSettings => 'Nostr సెట్టింగ్‌లు';

  @override
  String get settingsIntegratedApps => 'ఇంటిగ్రేటెడ్ యాప్‌లు';

  @override
  String get settingsIntegratedAppsSubtitle =>
      'Divine లోపల అమలు చేసే ఆమోదించబడిన మూడవ పక్ష యాప్‌లు';

  @override
  String get settingsExperimentalFeatures => 'ప్రయోగాత్మక లక్షణాలు';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      'ఎక్కిళ్ళు కలిగించే ట్వీక్‌లు—మీకు ఆసక్తి ఉంటే వాటిని ప్రయత్నించండి.';

  @override
  String get settingsLegal => 'చట్టపరమైన';

  @override
  String get settingsIntegrationPermissions => 'ఇంటిగ్రేషన్ అనుమతులు';

  @override
  String get settingsIntegrationPermissionsSubtitle =>
      'గుర్తుంచుకోబడిన ఇంటిగ్రేషన్ ఆమోదాలను సమీక్షించండి మరియు ఉపసంహరించుకోండి';

  @override
  String settingsVersion(String version) {
    return 'వెర్షన్ $version';
  }

  @override
  String get settingsVersionEmpty => 'వెర్షన్';

  @override
  String get settingsDeveloperModeAlreadyEnabled =>
      'డెవలపర్ మోడ్ ఇప్పటికే ప్రారంభించబడింది';

  @override
  String get settingsDeveloperModeEnabled =>
      'డెవలపర్ మోడ్ ప్రారంభించబడింది!\nడెవలపర్ మోడ్‌ని ప్రారంభించడానికి ';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countమరిన్ని నొక్కండి',
      one: '$countమరింత నొక్కండి\nడెవలపర్ మోడ్‌ని ప్రారంభించడానికి ',
    );
    return '$_temp0';
  }

  @override
  String get settingsShareDivine => 'Divineని మీ స్నేహితులతో పంచుకోండి';

  @override
  String get settingsSwitchAccount => 'ఖాతాను మార్చండి';

  @override
  String get settingsAddAnotherAccount => 'మరొక ఖాతాను జోడించండి';

  @override
  String get settingsAccountSwitchFailed =>
      'ఖాతాలను మార్చడం సాధ్యపడలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get settingsUnsavedDraftsTitle => 'సేవ్ చేయని చిత్తుప్రతులు';

  @override
  String get settingsUploadInProgressTitle => 'అప్‌లోడ్ ప్రోగ్రెస్‌లో ఉంది';

  @override
  String settingsUploadInProgressMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'వీడియోలు',
      one: 'వీడియో',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'వీడియోలు చిత్తుప్రతులుగా ఉంటాయి\nఈ ఖాతాలో ',
      one: 'వీడియో డ్రాఫ్ట్‌గా ఉంటుంది',
    );
    return 'మీకు ఇంకా ఉంది $count $_temp0అప్‌లోడ్ అవుతోంది. ఖాతాలను మార్చడం వలన అప్‌లోడ్ ఆగిపోతుంది — మీ $_temp1.';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'చిత్తుప్రతులు',
      one: 'డ్రాఫ్ట్',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'చిత్తుప్రతులు',
      one: 'డ్రాఫ్ట్',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'వాటిని\nముందుగా ',
      one: 'అది',
    );
    return 'మీరు కలిగి ఉన్నారు $countసేవ్ చేయబడలేదు $_temp0. ఖాతాలను మార్చడం మీ ఉంచుతుంది $_temp1, కానీ మీరు ప్రచురించవచ్చు లేదా సమీక్షించవచ్చు $_temp2.';
  }

  @override
  String get settingsCancel => 'రద్దు';

  @override
  String get settingsSwitchAnyway => 'ఎలాగైనా మారండి';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'ఆ ఖాతా సెషన్ అయిపోయింది. దానిలోకి తిరిగి సైన్ ఇన్ చేయడం అంటే మీరు ఇప్పుడు ఉన్న దాని నుండి సైన్ అవుట్ చేయడం.';

  @override
  String get settingsAppVersionLabel => 'యాప్ వెర్షన్';

  @override
  String get settingsAppLanguage => 'యాప్ లాంగ్వేజ్';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language(పరికరం డిఫాల్ట్)';
  }

  @override
  String get settingsAppLanguageTitle => 'యాప్ భాష';

  @override
  String get settingsAppLanguageDescription =>
      'యాప్ ఇంటర్‌ఫేస్ కోసం భాషను ఎంచుకోండి';

  @override
  String get settingsAppLanguageUseDeviceLanguage => 'పరికర భాషను ఉపయోగించండి';

  @override
  String get settingsGeneralTitle => 'సాధారణ సెట్టింగ్‌లు';

  @override
  String get settingsContentSafetyTitle => 'కంటెంట్ & భద్రత';

  @override
  String get settingsPrivacySubtitle =>
      'మీరు పంచుకునే వినియోగ డేటాను ఎంచుకోండి';

  @override
  String get privacySettingsAnalyticsSection => 'అనలిటిక్స్';

  @override
  String get privacySettingsShareUsage => 'వినియోగ డేటాను పంచుకోండి';

  @override
  String get privacySettingsShareUsageSubtitle =>
      'ప్రజలు నిజంగా ఏమి వాడుతున్నారో చూడటానికి ఇది మాకు సహాయపడుతుంది. దీన్ని ఆఫ్ చేస్తే, ఈ పరికరంలో వేచి ఉన్న డేటా తొలగించబడుతుంది. బగ్‌లను సరిచేయడానికి క్రాష్ నివేదికలు ఇప్పటికీ పంపబడతాయి.';

  @override
  String get privacySettingsSaveFailed =>
      'దీన్ని సేవ్ చేయలేకపోయాం. వినియోగ డేటా ప్రస్తుతానికి ఆఫ్‌లోనే ఉంటుంది.';

  @override
  String get privacySettingsMessagesSection => 'సందేశాలు';

  @override
  String get privacySettingsTypingIndicators => 'టైపింగ్ సూచికలు';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      'ఎవరైనా మీకు టైప్ చేస్తున్నప్పుడు చూడండి. ఒక అప్‌డేట్ ద్వారా Divine దీన్ని షేర్ చేయగలిగాక, మీరు టైప్ చేస్తున్నప్పుడు వారికి కూడా కనిపిస్తుంది.';

  @override
  String get privacySettingsTypingSaveFailed =>
      'దీన్ని సేవ్ చేయలేకపోయాం. టైపింగ్ సూచికలు ఇంతకు ముందులాగే ఉంటాయి.';

  @override
  String get generalSettingsSectionIntegrations => 'ఇంటిగ్రేషన్‌లు';

  @override
  String get generalSettingsSectionViewing => 'వీక్షణ';

  @override
  String get generalSettingsSectionCreating => 'సృష్టిస్తోంది';

  @override
  String get generalSettingsSectionApp => 'App';

  @override
  String get appearanceSettingsTitle => 'స్వరూపం';

  @override
  String get appearanceSettingsSubtitle =>
      'ఈ పరికరంలో Divine ఎలా కనిపిస్తుందో ఎంచుకోండి';

  @override
  String get appearanceSettingsSystem => 'సిస్టమ్ డిఫాల్ట్';

  @override
  String get appearanceSettingsLight => 'కాంతి';

  @override
  String get appearanceSettingsDark => 'చీకటి';

  @override
  String get appearanceSettingsTextSize => 'వచన పరిమాణం';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle =>
      'మీ పరికరంలో సెట్ చేసిన వచన పరిమాణాన్ని అనుసరిస్తుంది';

  @override
  String get appearanceSettingsTextSizeSmall => 'చిన్నది';

  @override
  String get appearanceSettingsTextSizeMedium => 'మధ్యస్థం';

  @override
  String get appearanceSettingsTextSizeLarge => 'పెద్దది';

  @override
  String get appearanceSettingsTextSizeExtraLarge => 'చాలా పెద్దది';

  @override
  String get generalSettingsClosedCaptions => 'సంవృత శీర్షికలు';

  @override
  String get generalSettingsClosedCaptionsSubtitle =>
      'వీడియోలు వాటిని చేర్చినప్పుడు వాటిని చూపండి';

  @override
  String get generalSettingsVideoShapeSquareOnly => 'స్క్వేర్ వీడియోలు మాత్రమే';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'ఫీడ్‌లను క్లాసిక్ స్క్వేర్ ఫార్మాట్‌లో ఉంచండి';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'లూప్‌లు',
      one: 'లూప్',
    );
    return '$compactCount $_temp0 మొత్తం';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '$compactCount మొత్తం';
  }

  @override
  String get generalSettingsShowTotalLoops => 'మొత్తం లూప్‌లను చూపించండి';

  @override
  String get generalSettingsShowTotalLoopsSubtitle =>
      'క్రియేటర్ అన్ని వీడియోలలోని లూప్‌ల సంఖ్య';

  @override
  String get generalSettingsShowVideoLoops => 'వీడియో లూప్‌లను చూపించండి';

  @override
  String get generalSettingsShowVideoLoopsSubtitle =>
      'మీరు చూస్తున్న వీడియో ఎన్నిసార్లు లూప్ అయిందో';

  @override
  String get generalSettingsShowPublishedDate => 'ప్రచురించిన తేదీని చూపించండి';

  @override
  String get generalSettingsShowPublishedDateSubtitle =>
      'మీరు చూస్తున్న వీడియో ఎప్పుడు ప్రచురించబడిందో';

  @override
  String get contentPreferencesTitle => 'కంటెంట్ ప్రాధాన్యతలు';

  @override
  String get contentPreferencesContentFilters => 'కంటెంట్ ఫిల్టర్‌లు';

  @override
  String get contentPreferencesContentFiltersSubtitle =>
      'కంటెంట్ హెచ్చరిక ఫిల్టర్‌లను నిర్వహించండి';

  @override
  String get contentPreferencesContentLanguage => 'కంటెంట్ భాష';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language(పరికరం డిఫాల్ట్)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      'మీ వీడియోలను భాషతో ట్యాగ్ చేయండి, తద్వారా వీక్షకులు కంటెంట్‌ని ఫిల్టర్ చేయవచ్చు.';

  @override
  String get contentPreferencesUseDeviceLanguage =>
      'పరికర భాషను ఉపయోగించండి (డిఫాల్ట్)';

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
      'పునర్వినియోగం కోసం నా ఆడియోను అందుబాటులో ఉంచు';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'ప్రారంభించబడినప్పుడు, ఇతరులు మీ వీడియోల నుండి ఆడియోను ఉపయోగించవచ్చు';

  @override
  String get contentPreferencesMusicMode => 'మ్యూజిక్ మోడ్';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      'పరికరాలను చదును చేసే నాయిస్ క్లీనప్‌ను దాటవేస్తుంది. సంగీతానికి ఉత్తమమైనది, స్వరాలకు కఠినమైనది.';

  @override
  String get contentPreferencesAccountLabels => 'ఖాతా లేబుల్‌లు';

  @override
  String get contentPreferencesAccountLabelsEmpty =>
      'మీ కంటెంట్‌ను స్వీయ-లేబుల్ చేయండి';

  @override
  String get contentPreferencesAccountContentLabels => 'ఖాతా కంటెంట్ లేబుల్‌లు';

  @override
  String get contentPreferencesClearAll => 'అన్నింటినీ క్లియర్ చేయండి';

  @override
  String get contentPreferencesSelectAllThatApply =>
      'మీ ఖాతాకు వర్తించే అన్నింటినీ ఎంచుకోండి';

  @override
  String get contentPreferencesDoneNoLabels => 'పూర్తయింది (లేబుల్‌లు లేవు)';

  @override
  String contentPreferencesDoneCount(int count) {
    return 'పూర్తయింది ($countఎంచుకోబడింది)';
  }

  @override
  String get contentFiltersAdultContent => 'పెద్దల కంటెంట్';

  @override
  String get contentFiltersViolenceGore => 'హింస & గోరే';

  @override
  String get contentFiltersSubstances => 'పదార్థాలు';

  @override
  String get contentFiltersOther => 'ఇతర';

  @override
  String get contentFiltersShow => 'చూపించు';

  @override
  String get contentFiltersWarn => 'హెచ్చరించండి';

  @override
  String get contentFiltersFilterOut => 'ఫిల్టర్ అవుట్';

  @override
  String get contentFiltersShowDescription => 'ఎప్పటిలాగే ప్లే అవుతుంది';

  @override
  String get contentFiltersWarnDescription => 'ముందు మిమ్మల్ని అడుగుతుంది';

  @override
  String get contentFiltersFilterOutDescription => 'ఎప్పుడూ కనిపించదు';

  @override
  String get contentFiltersAgeGateTitle =>
      'మీ వయస్సు 18 ఏళ్లు లేదా అంతకంటే ఎక్కువ అని నిర్ధారించండి';

  @override
  String get contentFiltersAgeGateBody =>
      'ఇది లాక్ గుర్తు ఉన్న ఫిల్టర్‌లను అన్‌లాక్ చేస్తుంది.';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return '$settingsPage తెరవండి';
  }

  @override
  String get profileBlockedAccountNotAvailable => 'ఈ ఖాతా అందుబాటులో లేదు';

  @override
  String get profileInvalidId => 'చెల్లని ప్రొఫైల్ ID';

  @override
  String profileShareSubject(String displayName) {
    return 'Divineలో $displayName';
  }

  @override
  String get profileShareFailed =>
      'ప్రొఫైల్‌ను భాగస్వామ్యం చేయడంలో విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get profileShowLessForYou =>
      'మీ కోసం విభాగంలో ఈ ఖాతా వీడియోలను తగ్గించండి';

  @override
  String get profileRestoreForYou =>
      'మీ కోసం విభాగంలో ఈ ఖాతా వీడియోలను మునుపటిలా చూపించండి';

  @override
  String get profileCopyPublicKey => 'పబ్లిక్ కీని కాపీ చేయండి (npub)';

  @override
  String get profileGetEmbedCode => 'పొందుపరిచిన కోడ్‌ని పొందండి';

  @override
  String get profilePublicKeyCopied =>
      'పబ్లిక్ కీ క్లిప్‌బోర్డ్‌కి కాపీ చేయబడింది';

  @override
  String get profileEmbedCodeCopied =>
      'పొందుపరిచిన కోడ్ క్లిప్‌బోర్డ్‌కి కాపీ చేయబడింది';

  @override
  String get profileMoreTooltip => 'మరిన్ని';

  @override
  String get profileMoreSemanticLabel => 'మరిన్ని ఎంపికలు';

  @override
  String get profileAvatarLightboxBarrierLabel => 'అవతార్‌ను మూసివేయండి';

  @override
  String get profileAvatarLightboxCloseSemanticLabel =>
      'అవతార్ ప్రివ్యూను మూసివేయండి';

  @override
  String get profileFollowingLabel => 'అనుసరిస్తున్నారు';

  @override
  String get profileFollowLabel => 'అనుసరించండి';

  @override
  String get profileBlockedLabel => 'నిరోధించబడింది';

  @override
  String get profileFollowersLabel => 'అనుచరులు';

  @override
  String get profileFollowingStatLabel => 'అనుసరిస్తున్నారు';

  @override
  String get profileVideosLabel => 'వీడియోలు';

  @override
  String get profileCollabsLabel => 'సహకరిస్తుంది';

  @override
  String get profileLikedLabel => 'ఇష్టపడ్డారు';

  @override
  String get profileRepostsLabel => 'రీపోస్ట్‌లు';

  @override
  String get profileListsLabel => 'జాబితాలు';

  @override
  String get profileCommentsLabel => 'వ్యాఖ్యలు';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countసహకారి ఆహ్వానాలను ఇంకా పంపాలి',
      one: '1 సహకారి ఆహ్వానాన్ని ఇంకా పంపాలి',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      'మేము ఆహ్వానాన్ని క్యూలో ఉంచాము. ఇక్కడ మళ్లీ ప్రయత్నించండి.';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return '\"కోసం$title\". ఇక్కడ మళ్లీ ప్రయత్నించండి.';
  }

  @override
  String get profileCollaboratorInviteRetryAction => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get profileCollaboratorInviteRetryingAction => 'మళ్లీ ప్రయత్నిస్తోంది';

  @override
  String get profileSaveFailedTitle => 'మీ ప్రొఫైల్ మార్పులు పంపబడలేదు';

  @override
  String get profileSaveFailedDetail =>
      'మేము వాటిని ఉంచాము. ఇప్పుడే పంపడానికి మళ్లీ ప్రయత్నించండి.';

  @override
  String get profileSaveRetryAction => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get profileSaveRetryingAction => 'మళ్లీ ప్రయత్నిస్తోంది';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays స్పందించలేదు, కాబట్టి మీ ప్రొఫైల్‌లో కొత్త మార్పులు ఉన్నాయో లేదో మేము తనిఖీ చేయలేకపోతున్నాము. మళ్లీ ప్రయత్నించండి లేదా ఆ రిలేలను తీసివేయండి.',
      one:
          '$relays స్పందించలేదు, కాబట్టి మీ ప్రొఫైల్‌లో కొత్త మార్పులు ఉన్నాయో లేదో మేము తనిఖీ చేయలేకపోతున్నాము. మళ్లీ ప్రయత్నించండి లేదా ఆ రిలేని తీసివేయండి.',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'Divine రిలే స్పందించలేదు, కాబట్టి మీ ప్రొఫైల్‌లో కొత్త మార్పులు ఉన్నాయో లేదో మేము తనిఖీ చేయలేకపోతున్నాము. కాసేపటి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      'సహకారి ఆహ్వానం మళ్లీ ప్రయత్నించడం ప్రస్తుతం అందుబాటులో లేదు.';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countసహకారి ఆహ్వానాలను ఇంకా పంపాలి.',
      one: '1 సహకారి ఆహ్వానాన్ని ఇంకా పంపవలసి ఉంది.',
      zero: 'సహకారి ఆహ్వానాలు పంపబడ్డాయి.',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countసహకారులు ఆహ్వానాలను స్వీకరించలేరు.',
      one: '1 సహకారి ఆహ్వానాలను స్వీకరించలేరు.',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countవినియోగదారులు',
      one: '$countవినియోగదారు',
    );
    return '$_temp0';
  }

  @override
  String profileBlockTitle(String displayName) {
    return 'బ్లాక్ $displayName?';
  }

  @override
  String get profileBlockExplanation =>
      'మీరు వినియోగదారుని బ్లాక్ చేసినప్పుడు:';

  @override
  String get profileBlockBulletHidePosts =>
      'వారి పోస్ట్‌లు మీ ఫీడ్‌లలో కనిపించవు.';

  @override
  String get profileBlockBulletCantView =>
      'వారు మీ ప్రొఫైల్‌ను వీక్షించలేరు, మిమ్మల్ని అనుసరించలేరు లేదా మీ పోస్ట్‌లను వీక్షించలేరు.';

  @override
  String get profileBlockBulletNoNotify =>
      'ఈ మార్పు గురించి వారికి తెలియజేయబడదు.';

  @override
  String get profileBlockBulletYouCanView =>
      'మీరు ఇప్పటికీ వారి ప్రొఫైల్‌ను వీక్షించగలరు.';

  @override
  String profileBlockConfirmButton(String displayName) {
    return 'బ్లాక్ $displayName';
  }

  @override
  String get profileCancelButton => 'రద్దు';

  @override
  String get profileLearnMore => 'మరింత తెలుసుకోండి';

  @override
  String profileUnblockTitle(String displayName) {
    return 'అన్‌బ్లాక్ చేయండి $displayName?';
  }

  @override
  String get profileUnblockExplanation =>
      'మీరు ఈ వినియోగదారుని అన్‌బ్లాక్ చేసినప్పుడు:';

  @override
  String get profileUnblockBulletShowPosts =>
      'వారి పోస్ట్‌లు మీ ఫీడ్‌లలో కనిపిస్తాయి.';

  @override
  String get profileUnblockBulletCanView =>
      'వారు మీ ప్రొఫైల్‌ను వీక్షించగలరు, మిమ్మల్ని అనుసరించగలరు మరియు మీ పోస్ట్‌లను వీక్షించగలరు.';

  @override
  String get profileUnblockBulletNoNotify =>
      'ఈ మార్పు గురించి వారికి తెలియజేయబడదు.';

  @override
  String get profileLearnMoreAt => 'ఇక్కడ మరింత తెలుసుకోండి ';

  @override
  String get profileUnblockButton => 'అన్‌బ్లాక్ చేయండి';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return 'అనుసరించవద్దు $displayName';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return 'బ్లాక్ $displayName';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return 'అన్‌బ్లాక్ చేయండి $displayName';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return 'నివేదిక $displayName';
  }

  @override
  String get profileCardAwardBadge => 'బ్యాడ్జ్ ఇవ్వండి';

  @override
  String get profileCardUnwatched => 'మీరు ఇంకా చూడని వీడియోలు';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return '$displayNameకి బ్యాడ్జ్ ఇవ్వండి';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return 'జోడించండి \nజాబితాకు $displayName';
  }

  @override
  String get profileNoCollabsTitle => 'ఇంకా కొల్లాబ్‌లు లేవు';

  @override
  String get profileCollabsOwnEmpty =>
      'మీరు సహకరించే వీడియోలు ఇక్కడ కనిపిస్తాయి.';

  @override
  String get profileCollabsOtherEmpty =>
      'వారు సహకరించే వీడియోలు ఇక్కడ కనిపిస్తాయి.';

  @override
  String get profileErrorLoadingCollabs =>
      'కొల్లాబ్ వీడియోలను లోడ్ చేయడంలో లోపం';

  @override
  String get profileNoSavedVideosTitle => 'ఇంకా ఏదీ సేవ్ చేయబడలేదు';

  @override
  String get profileSavedOwnEmpty =>
      'షేర్ షీట్ నుండి వీడియోలను బుక్‌మార్క్ చేయండి మరియు అవి ఇక్కడ చూపబడతాయి.';

  @override
  String get profileErrorLoadingSaved =>
      'సేవ్ చేసిన వీడియోలను లోడ్ చేయడంలో లోపం';

  @override
  String get profileSavedPrivateItemsLocked =>
      'మీ ప్రైవేట్ బుక్‌మార్క్‌లను అన్‌లాక్ చేయడం సాధ్యపడలేదు, కాబట్టి కొన్ని కనిపించకపోవచ్చు. మళ్లీ ప్రయత్నించడానికి కిందికి లాగండి.';

  @override
  String get profileNoCommentsOwnTitle => 'ఇంకా వ్యాఖ్యలు లేవు';

  @override
  String get profileNoCommentsOtherTitle => 'ఇంకా వ్యాఖ్యలు లేవు';

  @override
  String get profileCommentsOwnEmpty =>
      'మీ వ్యాఖ్యలు మరియు ప్రత్యుత్తరాలు ఇక్కడ కనిపిస్తాయి.';

  @override
  String get profileCommentsOtherEmpty =>
      'వారి వ్యాఖ్యలు మరియు ప్రత్యుత్తరాలు ఇక్కడ కనిపిస్తాయి.';

  @override
  String get profileErrorLoadingComments => 'వ్యాఖ్యలను లోడ్ చేయడంలో లోపం';

  @override
  String get profileVideoRepliesSection => 'వీడియో ప్రత్యుత్తరాలు';

  @override
  String get profileCommentsSection => 'వ్యాఖ్యలు';

  @override
  String get profileEditLabel => 'సవరించండి';

  @override
  String get profileLibraryLabel => 'లైబ్రరీ';

  @override
  String get profileNoLikedVideosTitle => 'ఇంకా ఇష్టాలు లేవు';

  @override
  String get profileLikedOwnEmpty =>
      'ఏదైనా మీ దృష్టిని ఆకర్షించినప్పుడు, హృదయాన్ని నొక్కండి. మీ ఇష్టాలు ఇక్కడ చూపబడతాయి.';

  @override
  String get profileLikedOtherEmpty =>
      'ఇంకా ఏదీ వారి దృష్టిని ఆకర్షించలేదు. సమయం ఇవ్వండి.';

  @override
  String get profileErrorLoadingLiked => 'ఇష్టపడిన వీడియోలను లోడ్ చేయడంలో లోపం';

  @override
  String get profileNoRepostsTitle => 'ఇంకా రీపోస్ట్‌లు లేవు';

  @override
  String get profileRepostsOwnEmpty =>
      'భాగస్వామ్యం చేయదగినది ఏదైనా చూసారా? దాన్ని మళ్లీ పోస్ట్ చేయండి మరియు అది ఇక్కడ కనిపిస్తుంది.';

  @override
  String get profileRepostsOtherEmpty =>
      'వారు ఇంకా ఏమీ పాస్ చేయలేదు. వారు చేసినప్పుడు, అది ఇక్కడ చూపబడుతుంది.';

  @override
  String get profileErrorLoadingReposts =>
      'రీపోస్ట్ చేసిన వీడియోలను లోడ్ చేయడంలో లోపం';

  @override
  String get profileNoVideosTitle => 'ఇంకా వీడియోలు లేవు';

  @override
  String get profileVideoSearchLabel => 'వీడియోలను శోధించండి';

  @override
  String get profileVideoSearchOwnTitle => 'మీ వీడియోలను శోధించండి';

  @override
  String profileVideoSearchTitle(String name) {
    return '$name వీడియోలను శోధించండి';
  }

  @override
  String get profileVideoSearchSubtitle =>
      'శీర్షిక, వివరణ లేదా హ్యాష్‌ట్యాగ్‌ల ద్వారా ఏ వీడియోనైనా కనుగొనండి.';

  @override
  String get profileNoVideosOwnSubtitle =>
      'మీ వేదిక సెట్ చేయబడింది. పోస్ట్ చేయడం ప్రారంభించండి మరియు మీ వీడియోలు ఇక్కడ ప్రత్యక్షమవుతాయి.';

  @override
  String get profileNoVideosOtherSubtitle =>
      'ప్రపంచం ఎదురుచూస్తోంది. వాటిని అనుసరించండి, తద్వారా మీరు దానిని కోల్పోరు.';

  @override
  String profileVideoThumbnailLabel(int number) {
    return 'వీడియో సూక్ష్మచిత్రం $number';
  }

  @override
  String get profileVideoPinnedValue => 'పిన్ చేయబడింది';

  @override
  String get profilePinSuccess => 'మీ ప్రొఫైల్ పైభాగంలో పిన్ చేయబడింది.';

  @override
  String get profileUnpinSuccess =>
      'పిన్ తీసివేయబడింది. మళ్లీ దాని సాధారణ స్థానంలో ఉంది.';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'మీరు గరిష్టంగా $count వీడియోలను పిన్ చేయవచ్చు. చోటు కోసం ఒకదాని పిన్ తీసివేయండి.',
      one:
          'మీరు $count వీడియోను పిన్ చేయవచ్చు. చోటు కోసం దాని పిన్ తీసివేయండి.',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      'నెట్‌వర్క్‌ని చేరుకోవడం సాధ్యపడలేదు. మీ కనెక్షన్‌ని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get profilePinFailed =>
      'ఆ వీడియోను పిన్ చేయడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get profileUnpinFailed =>
      'ఆ వీడియో పిన్ తీసివేయడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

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
  String get profileShowMore => 'మరింత చూపించు';

  @override
  String get profileShowLess => 'తక్కువ చూపు';

  @override
  String get dmMessageDisplayLimitReached =>
      'ఈ సందేశంలోని మిగిలిన భాగం చూపబడదు.';

  @override
  String get profileCompleteYourProfile => 'మీ ప్రొఫైల్‌ను పూర్తి చేయండి';

  @override
  String get profileCompleteSubtitle =>
      'ప్రారంభించడానికి మీ పేరు, బయో మరియు చిత్రాన్ని జోడించండి';

  @override
  String get profilePleaseTryAgain => 'దయచేసి మళ్లీ ప్రయత్నించండి';

  @override
  String get profileSecureYourAccount => 'మీ ఖాతాను సురక్షితం చేసుకోండి';

  @override
  String get profileSecureSubtitle =>
      'ఏదైనా పరికరంలో మీ ఖాతాను పునరుద్ధరించడానికి ఇమెయిల్ & పాస్‌వర్డ్‌ను జోడించండి';

  @override
  String get profileRetryButton => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get profileSessionExpired => 'సెషన్ గడువు ముగిసింది';

  @override
  String get profileSignInToRestore =>
      'పూర్తి ప్రాప్యతను పునరుద్ధరించడానికి మళ్లీ సైన్ ఇన్ చేయండి';

  @override
  String get profileSignInButton => 'సైన్ ఇన్ చేయండి';

  @override
  String get profileMaybeLaterLabel => 'బహుశా తర్వాత';

  @override
  String get profileSecurePrimaryButton => 'ఇమెయిల్ & పాస్‌వర్డ్‌ను జోడించండి';

  @override
  String get profileCompletePrimaryButton => 'మీ ప్రొఫైల్‌ను అప్‌డేట్ చేయండి';

  @override
  String get profileLoopsLabel => 'లూప్స్';

  @override
  String get profileLikesLabel => 'ఇష్టాలు';

  @override
  String get profileMyLibraryLabel => 'నా లైబ్రరీ';

  @override
  String get profileMessageLabel => 'సందేశం';

  @override
  String get profileShareLabel => 'ప్రొఫైల్‌ను భాగస్వామ్యం చేయండి';

  @override
  String get profileDeletedAccountName => 'ఖాతా తొలగించబడింది';

  @override
  String get inboxActionReportVanishedAccount => 'ఈ ఖాతాను నివేదించండి';

  @override
  String get inboxActionBlockVanishedAccount => 'ఈ ఖాతాను బ్లాక్ చేయండి';

  @override
  String get inboxActionUnblockVanishedAccount => 'ఈ ఖాతాను అన్‌బ్లాక్ చేయండి';

  @override
  String get inboxBlockedVanishedAccount => 'ఈ ఖాతాను బ్లాక్ చేసారు';

  @override
  String get inboxUnblockedVanishedAccount => 'ఈ ఖాతాను అన్‌బ్లాక్ చేసారు';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'ఇది మీ ఇన్‌బాక్స్ నుండి సంభాషణను తీసివేస్తుంది. వారు మీకు మళ్లీ మెసేజ్ చేస్తే, కొత్త సంభాషణ ప్రారంభమవుతుంది.';

  @override
  String get inboxConversationDeletedAccountSubtitle => 'ఈ ఖాతా తొలగించబడింది';

  @override
  String get profileUserFallback => 'వినియోగదారు';

  @override
  String get profileLinkCopied => 'ప్రొఫైల్ లింక్ కాపీ చేయబడింది';

  @override
  String get profileSetupEditProfileTitle => 'ప్రొఫైల్‌ను సవరించండి';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'NIP-05 చిరునామాను జోడించే ముందు మీ ప్రొఫైల్‌ను సెటప్ చేయండి.';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'ప్రొఫైల్‌ను సృష్టించండి';

  @override
  String get profileSetupBackLabel => 'వెనుకకు';

  @override
  String get profileSetupAboutNostr => 'Nostr గురించి';

  @override
  String get profileSetupProfilePublished =>
      'ప్రొఫైల్ విజయవంతంగా ప్రచురించబడింది!';

  @override
  String get profileSetupUnsavedChangesTitle => 'మార్పులను సేవ్ చేయాలా?';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      'నిష్క్రమించే ముందు మీ సవరణలను సేవ్ చేయండి లేదా వాటిని విస్మరించి, కదులుతూ ఉండండి.';

  @override
  String get profileSetupUnsavedChangesSaveButton => 'మార్పులను సేవ్ చేయండి';

  @override
  String get profileSetupUnsavedChangesDiscardButton =>
      'మార్పులను విస్మరించండి';

  @override
  String get profileSetupUnsavedChangesKeepButton => 'ఎడిటింగ్ చేస్తూ ఉండండి';

  @override
  String get profileSetupCreateNewProfile => 'కొత్త ప్రొఫైల్‌ని సృష్టించాలా?';

  @override
  String get profileSetupNoExistingProfile =>
      'మేము మీ రిలేలలో ఇప్పటికే ఉన్న ప్రొఫైల్‌ని కనుగొనలేదు. ప్రచురించడం వలన కొత్త ప్రొఫైల్ సృష్టించబడుతుంది. కొనసాగించాలా?';

  @override
  String get profileSetupPublishButton => 'ప్రచురించండి';

  @override
  String get profileSetupUsernameTaken =>
      'వినియోగదారు పేరు ఇప్పుడే తీసుకోబడింది. దయచేసి మరొకటి ఎంచుకోండి.';

  @override
  String get profileSetupClaimFailed =>
      'వినియోగదారు పేరును క్లెయిమ్ చేయడంలో విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get profileSetupPublishFailed =>
      'ప్రొఫైల్‌ను ప్రచురించడంలో విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get profileSetupNoRelaysConnected =>
      'నెట్‌వర్క్‌ని చేరుకోవడం సాధ్యపడలేదు. మీ కనెక్షన్‌ని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get profileSetupDisplayNameLabel => 'ప్రదర్శన పేరు';

  @override
  String get profileSetupDisplayNameRequired =>
      'దయచేసి ప్రదర్శన పేరును నమోదు చేయండి';

  @override
  String get profileSetupBioLabel => 'బయో (ఐచ్ఛికం)';

  @override
  String get profileSetupWebsiteLabel => 'వెబ్‌సైట్ (ఐచ్ఛికం)';

  @override
  String get profileSetupPublicKeyLabel => 'పబ్లిక్ కీ (npub)';

  @override
  String get profileSetupUsernameLabel => 'వినియోగదారు పేరు (ఐచ్ఛికం)';

  @override
  String get profileSetupUsernameHelper =>
      'ఇంగ్లీష్ అక్షరాలు (a-z), సంఖ్యలు మరియు హైఫన్‌లను మాత్రమే ఉపయోగించండి: ఇది మీ వెబ్ చిరునామా అవుతుంది, yourname.divine.video. ఖాళీలు మరియు చిహ్నాలను \"ప్రదర్శన పేరు\"లో ఉపయోగించవచ్చు.';

  @override
  String get profileSetupSaveButton => 'సేవ్ చేయండి';

  @override
  String get profileSetupSavingButton => 'సేవ్ చేస్తోంది...';

  @override
  String get profileSetupImageUrlTitle => 'చిత్రం URLని జోడించండి';

  @override
  String get profileSetupImageSelectionFailed =>
      'చిత్రం ఎంపిక విఫలమైంది. దయచేసి బదులుగా ఒక చిత్ర URLను దిగువన అతికించండి.';

  @override
  String get profileSetupImagesTypeGroup => 'చిత్రాలు';

  @override
  String get cameraPickErrorPermissionDenied =>
      'కెమెరా యాక్సెస్ ఆఫ్ చేయబడింది. ఫోటో తీయడానికి సెట్టింగ్‌లలో దాన్ని ఆన్ చేయండి.';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'ఈ పరికరంలో కెమెరా యాక్సెస్ అనుమతించబడదు.';

  @override
  String get cameraPickErrorBusy =>
      'పికర్ ఇప్పటికే తెరిచి ఉంది. దాన్ని మూసివేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get cameraPickErrorGeneric =>
      'కెమెరాను తెరవడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get profileSetupGotItButton => 'అర్థమైంది';

  @override
  String get profileSetupUploadFailedGeneric =>
      'అప్‌లోడ్ విఫలమైంది. దయచేసి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get profileSetupUploadNetworkError =>
      'నెట్‌వర్క్ లోపం: దయచేసి మీ ఇంటర్నెట్ కనెక్షన్‌ని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get profileSetupUploadAuthError =>
      'ప్రామాణీకరణ లోపం: దయచేసి లాగ్ అవుట్ చేసి, తిరిగి ప్రవేశించడానికి ప్రయత్నించండి.';

  @override
  String get profileSetupUploadFileTooLarge =>
      'ఫైల్ చాలా పెద్దది: దయచేసి చిన్న చిత్రాన్ని ఎంచుకోండి (గరిష్టంగా 10MB).';

  @override
  String get profileSetupUploadServerError =>
      'అప్‌లోడ్ విఫలమైంది. మా సర్వర్లు తాత్కాలికంగా అందుబాటులో లేవు. దయచేసి ఒక క్షణంలో మళ్లీ ప్రయత్నించండి.';

  @override
  String get profileSetupBannerClearButton => 'బ్యానర్‌ను క్లియర్ చేయండి';

  @override
  String get profileSetupBannerChangeColor => 'బ్యానర్ రంగు';

  @override
  String get profileSetupChangeBannerTitle => 'బ్యానర్‌ని మార్చండి';

  @override
  String get profileSetupBannerColorPickerTitle => 'బ్యానర్ రంగును మార్చండి';

  @override
  String get profileSetupBannerColorCustom => 'కస్టమ్';

  @override
  String get profileSetupBannerColorNone => 'రంగు లేదు';

  @override
  String get profileSetupBannerColorLime => 'సున్నం';

  @override
  String get profileSetupBannerColorYellow => 'పసుపు';

  @override
  String get profileSetupBannerColorViolet => 'వైలెట్';

  @override
  String get profileSetupBannerColorPink => 'పింక్';

  @override
  String get profileSetupBannerColorOrange => 'ఆరెంజ్';

  @override
  String get profileSetupBannerColorPurple => 'పర్పుల్';

  @override
  String get profileSetupAvatarClearButton => 'ఫోటోను తీసివేయండి';

  @override
  String get profileSetupImageTakePhoto => 'ఫోటో తీయండి';

  @override
  String get profileSetupImageUploadFromCameraRoll =>
      'కెమెరా రోల్ నుండి అప్‌లోడ్ చేయండి';

  @override
  String get profileSetupImagePasteLink => 'చిత్రం లింక్‌ను అతికించండి';

  @override
  String get profileSetupEditAvatarLabel => 'ప్రొఫైల్ చిత్రాన్ని సవరించండి';

  @override
  String get profileSetupEditBannerLabel => 'బ్యానర్‌ని సవరించండి';

  @override
  String get profileSetupUsernameChecking => 'లభ్యతను తనిఖీ చేస్తోంది...';

  @override
  String get profileSetupUsernameAvailable =>
      'వినియోగదారు పేరు అందుబాటులో ఉంది!';

  @override
  String get profileSetupUsernameTakenIndicator =>
      'వినియోగదారు పేరు ఇప్పటికే తీసుకోబడింది';

  @override
  String get profileSetupUsernameReserved =>
      'వినియోగదారు పేరు రిజర్వ్ చేయబడింది';

  @override
  String get profileSetupContactSupport => 'మద్దతును సంప్రదించండి';

  @override
  String get profileSetupCheckAgain => 'మళ్లీ తనిఖీ చేయండి';

  @override
  String get profileSetupUsernameBurned =>
      'ఈ వినియోగదారు పేరు ఇప్పుడు అందుబాటులో లేదు';

  @override
  String get profileSetupUsernameInvalidFormat =>
      'ఇంగ్లీష్ అక్షరాలు (a-z), సంఖ్యలు మరియు హైఫన్‌లు మాత్రమే అనుమతించబడతాయి';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'వినియోగదారు పేరు హైఫన్‌తో ప్రారంభించబడదు లేదా ముగించదు';

  @override
  String get profileSetupUsernameInvalidLength =>
      'వినియోగదారు పేరు తప్పనిసరిగా 3-63 అక్షరాలు ఉండాలి';

  @override
  String get profileSetupUsernameNetworkError =>
      'లభ్యతను తనిఖీ చేయడం సాధ్యపడలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get profileSetupUsernameInvalidFormatGeneric =>
      'చెల్లని వినియోగదారు పేరు ఫార్మాట్';

  @override
  String get profileSetupUsernameCheckFailed =>
      'లభ్యతను తనిఖీ చేయడంలో విఫలమైంది';

  @override
  String get profileSetupUsernameReservedTitle =>
      'వినియోగదారు పేరు రిజర్వ్ చేయబడింది';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return 'పేరు $usernameరిజర్వ్ చేయబడింది. ఇది ఎందుకు మీదే అవ్వాలో మాకు చెప్పండి.';
  }

  @override
  String get profileSetupUsernameReservedHint =>
      'ఉదా. ఇది నా బ్రాండ్ పేరు, స్టేజ్ పేరు మొదలైనవి.';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      'ఇప్పటికే మద్దతును సంప్రదించారా? ఇది మీకు విడుదల చేయబడిందో లేదో చూడటానికి \"మళ్లీ తనిఖీ చేయి\" నొక్కండి.';

  @override
  String get profileSetupSupportRequestSent =>
      'మద్దతు అభ్యర్థన పంపబడింది! మేము త్వరలో మిమ్మల్ని సంప్రదిస్తాము.';

  @override
  String get profileSetupCouldntOpenEmail =>
      'ఇమెయిల్‌ను తెరవడం సాధ్యపడలేదు. దీనికి పంపండి: names@divine.video';

  @override
  String get profileSetupSendRequest => 'అభ్యర్థన పంపండి';

  @override
  String get profileSetupUseOwnNip05 =>
      'మీ స్వంత NIP-05 చిరునామాను ఉపయోగించండి';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'you@yourdomain.com వంటి, మీ Nostr ఖాతాను సూచించే పేరు. మీకు సొంత డొమైన్ లేదా? దీన్ని దాటవేయండి: మీ divine.video వినియోగదారు పేరు ఇప్పటికే ఆ పని చేస్తోంది.';

  @override
  String get profileSetupNip05AddressLabel => 'NIP-05 చిరునామా';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'చెల్లని NIP-05 ఫార్మాట్ (ఉదా., name@domain.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'divine.video కోసం ఎగువన ఉన్న వినియోగదారు పేరు ఫీల్డ్‌ని ఉపయోగించండి';

  @override
  String get nostrSettingsNip05Address => 'NIP-05 చిరునామా';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'మీ divine.వీడియో వినియోగదారు పేరును ఉపయోగించండి లేదా మీరు నియంత్రించే డొమైన్‌లో NIP-05 చిరునామాలో మీ హ్యాండిల్‌ను సూచించండి.';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'సేవ్ NIP-05';

  @override
  String get nostrSettingsNip05Saved => 'NIP-05 సేవ్ చేయబడింది';

  @override
  String get nostrSettingsNip05SaveFailed =>
      'NIP-05ని సేవ్ చేయడం సాధ్యపడలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get profileSetupNip05ConfirmTitle => 'మీ స్వంత NIP-05ని ఉపయోగించాలా?';

  @override
  String get profileSetupNip05ConfirmBody =>
      'NIP-05 మీ Nostr గుర్తింపుకు you@yourdomain.com వంటి పేరును మ్యాప్ చేస్తుంది. మీరు డొమైన్‌ను నియంత్రించాలి మరియు సరైన మార్గంలో ధృవీకరణ ఫైల్‌ను హోస్ట్ చేయాలి. ఇది తప్పు అయితే, వ్యక్తులు మిమ్మల్ని కనుగొనలేరు మరియు మీ ధృవీకరించబడిన హ్యాండిల్ అదృశ్యమవుతుంది. మీరు దీన్ని సెటప్ చేసి ఉంటే మాత్రమే కొనసాగించండి.';

  @override
  String get profileSetupNip05ConfirmContinue => 'కొనసాగించండి';

  @override
  String get profileSetupNip05ConfirmCancel => 'రద్దు';

  @override
  String get profileSetupProfilePicturePreview => 'ప్రొఫైల్ చిత్ర పరిదృశ్యం';

  @override
  String get nostrInfoIntroBuiltOn => 'Divine Nostrపై నిర్మించబడింది,';

  @override
  String get nostrInfoIntroDescription =>
      'సెన్సార్‌షిప్-నిరోధక ఓపెన్ ప్రోటోకాల్, ఇది ఒకే కంపెనీ లేదా ప్లాట్‌ఫారమ్‌పై ఆధారపడకుండా ఆన్‌లైన్‌లో కమ్యూనికేట్ చేయడానికి వ్యక్తులను అనుమతిస్తుంది. ';

  @override
  String get nostrInfoIntroIdentity =>
      'మీరు Divine కోసం సైన్ అప్ చేసినప్పుడు, మీరు కొత్త Nostr గుర్తింపును పొందుతారు.';

  @override
  String get nostrInfoOwnership =>
      'Nostr మీ కంటెంట్, గుర్తింపు మరియు సామాజిక గ్రాఫ్‌ను మీరు స్వంతం చేసుకోవడానికి అనుమతిస్తుంది, వీటిని మీరు అనేక యాప్‌లలో ఉపయోగించవచ్చు. ఫలితం మరింత ఎంపిక, తక్కువ లాక్-ఇన్ మరియు ఆరోగ్యకరమైన, మరింత స్థితిస్థాపకమైన సామాజిక ఇంటర్నెట్.';

  @override
  String get nostrInfoLingo => 'Nostr లింగో:';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      'మీ పబ్లిక్ Nostr చిరునామా. ఇది భాగస్వామ్యం చేయడం సురక్షితం మరియు ఇతరులు Nostr యాప్‌లలో మిమ్మల్ని కనుగొనడానికి, అనుసరించడానికి లేదా సందేశం పంపడానికి అనుమతిస్తుంది.';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      'మీ ప్రైవేట్ కీ మరియు యాజమాన్య రుజువు. ఇది మీ Nostr గుర్తింపుపై పూర్తి నియంత్రణను ఇస్తుంది, కాబట్టి ';

  @override
  String get nostrInfoNsecWarning => 'దీన్ని ఎల్లప్పుడూ రహస్యంగా ఉంచండి!';

  @override
  String get nostrInfoUsernameLabel =>
      'Nostr వినియోగదారు పేరు (NIP-05 చిరునామా):';

  @override
  String get nostrInfoUsernameDescription =>
      'మీ npubకి లింక్ చేసే మానవులు చదవగలిగే పేరు (@name.divine.video వంటివి). ఇది ఇమెయిల్ చిరునామా మాదిరిగానే మీ Nostr గుర్తింపును గుర్తించడం మరియు ధృవీకరించడం సులభం చేస్తుంది.';

  @override
  String get nostrInfoLearnMoreAt => 'ఇక్కడ మరింత తెలుసుకోండి ';

  @override
  String get nostrInfoGotIt => 'అర్థమైంది!';

  @override
  String get videoGridRefreshLabel => 'మరిన్ని వీడియోల కోసం శోధిస్తోంది';

  @override
  String get videoGridOptionsTitle => 'వీడియో ఎంపికలు';

  @override
  String get videoGridEditVideo => 'వీడియోను సవరించండి';

  @override
  String get videoGridPinVideo => 'వీడియోను పిన్ చేయండి';

  @override
  String get videoGridUnpinVideo => 'పిన్ తీసివేయండి';

  @override
  String get videoGridDeleteVideo => 'వీడియోని తొలగించండి';

  @override
  String get videoGridDeletingContent => 'కంటెంట్‌ని తొలగిస్తోంది...';

  @override
  String get exploreTabFeatured => 'ఫీచర్ చేయబడింది';

  @override
  String get exploreTabClassics => 'క్లాసిక్స్';

  @override
  String get exploreTabLatest => 'తాజావి';

  @override
  String get exploreTabNew => 'కొత్తది';

  @override
  String get exploreTabNewDiviners => 'కొత్త Diviners';

  @override
  String get exploreTabPopular => 'జనాదరణ పొందినది';

  @override
  String get exploreTabCategories => 'వర్గాలు';

  @override
  String get exploreTabForYou => 'మీ కోసం';

  @override
  String get exploreTabLists => 'జాబితాలు';

  @override
  String get exploreTabIntegratedApps => 'ఇంటిగ్రేటెడ్ యాప్‌లు';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return '$sponsor ద్వారా స్పాన్సర్ చేయబడింది';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name, స్పాన్సర్ చేయబడింది';
  }

  @override
  String get featuredTabEmpty =>
      'ఇక్కడ ఇంకా ఏమీ లేదు. త్వరలో తిరిగి తనిఖీ చేయండి.';

  @override
  String get featuredTabLoadFailed => 'ఈ సేకరణను లోడ్ చేయడం సాధ్యపడలేదు.';

  @override
  String get featuredTabRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get exploreNoVideosAvailable => 'వీడియోలు అందుబాటులో లేవు';

  @override
  String get exploreErrorLoadingLists =>
      'జాబితాలను లోడ్ చేయడంలో లోపం. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countకొత్త వీడియోలు',
      one: '1 కొత్త వీడియో',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => 'వీడియోని ప్లే చేయండి';

  @override
  String get videoPlayerMute => 'వీడియోను మ్యూట్ చేయండి';

  @override
  String get videoPlayerUnmute => 'వీడియోను అన్‌మ్యూట్ చేయండి';

  @override
  String get videoPlayerTapHint =>
      'ప్లే చేయడానికి లేదా పాజ్ చేయడానికి నొక్కండి. లైక్ చేయడానికి రెండుసార్లు నొక్కండి.';

  @override
  String get videoSettingsMenuOpen => 'ప్లేబ్యాక్ సెట్టింగ్‌లను తెరవండి';

  @override
  String get videoSettingsMenuClose => 'ప్లేబ్యాక్ సెట్టింగ్‌లను మూసివేయండి';

  @override
  String get videoSettingsCaptionsEnable => 'శీర్షికలను ప్రారంభించండి';

  @override
  String get videoSettingsCaptionsDisable => 'శీర్షికలను నిలిపివేయండి';

  @override
  String get videoSettingsAutoAdvanceOn => 'ఆటో అడ్వాన్స్ ఆన్';

  @override
  String get videoSettingsAutoAdvanceOff => 'ఆటో అడ్వాన్స్ ఆఫ్';

  @override
  String get videoSettingsCaptionsOn => 'శీర్షికలు ఆన్‌లో ఉన్నాయి';

  @override
  String get videoSettingsCaptionsOff => 'శీర్షికలు ఆఫ్';

  @override
  String get videoSettingsReactionsOn => 'ప్రతిస్పందనలు ఆన్‌లో ఉన్నాయి';

  @override
  String get videoSettingsReactionsOff => 'ప్రతిస్పందనలు ఆఫ్';

  @override
  String get videoSettingsReactionsEnable => 'ప్రతిస్పందనలను చూపించు';

  @override
  String get videoSettingsReactionsDisable => 'ప్రతిస్పందనలను దాచు';

  @override
  String get feedReactionDismiss => 'ప్రతిస్పందనను దాచు';

  @override
  String get feedReactionOpenComment => 'వ్యాఖ్యలలో తెరవండి';

  @override
  String get contentWarningLabel => 'కంటెంట్ హెచ్చరిక';

  @override
  String get contentWarningNudity => 'నగ్నత్వం';

  @override
  String get contentWarningSexualContent => 'లైంగిక కంటెంట్';

  @override
  String get contentWarningPornography => 'అశ్లీలత';

  @override
  String get contentWarningGraphicMedia => 'గ్రాఫిక్ మీడియా';

  @override
  String get contentWarningViolence => 'హింస';

  @override
  String get contentWarningSelfHarm => 'స్వీయ-హాని';

  @override
  String get contentWarningDrugUse => 'ఔషధ వినియోగం';

  @override
  String get contentWarningAlcohol => 'మద్యం';

  @override
  String get contentWarningTobacco => 'పొగాకు';

  @override
  String get contentWarningGambling => 'జూదం';

  @override
  String get contentWarningProfanity => 'అసభ్యత';

  @override
  String get contentWarningFlashingLights => 'ఫ్లాషింగ్ లైట్లు';

  @override
  String get contentWarningAiGenerated => 'AI-ఉత్పత్తి';

  @override
  String get contentWarningSpoiler => 'స్పాయిలర్';

  @override
  String get contentWarningSensitiveContent => 'సున్నితమైన కంటెంట్';

  @override
  String get contentWarningDescNudity =>
      'నగ్నత్వం లేదా పాక్షిక నగ్నత్వం కలిగి ఉంటుంది';

  @override
  String get contentWarningDescSexual => 'లైంగిక కంటెంట్‌ను కలిగి ఉంది';

  @override
  String get contentWarningDescPorn => 'స్పష్టమైన అశ్లీల కంటెంట్‌ని కలిగి ఉంది';

  @override
  String get contentWarningDescGraphicMedia =>
      'గ్రాఫిక్ లేదా అవాంతర చిత్రాలను కలిగి ఉంది';

  @override
  String get contentWarningDescViolence => 'హింసాత్మక కంటెంట్‌ని కలిగి ఉంది';

  @override
  String get contentWarningDescSelfHarm => 'స్వీయ-హాని సూచనలను కలిగి ఉంది';

  @override
  String get contentWarningDescDrugs => 'ఔషధ సంబంధిత కంటెంట్‌ని కలిగి ఉంది';

  @override
  String get contentWarningDescAlcohol =>
      'ఆల్కహాల్ సంబంధిత కంటెంట్‌ను కలిగి ఉంది';

  @override
  String get contentWarningDescTobacco =>
      'పొగాకు సంబంధిత కంటెంట్‌ని కలిగి ఉంది';

  @override
  String get contentWarningDescGambling =>
      'జూదానికి సంబంధించిన కంటెంట్‌ను కలిగి ఉంది';

  @override
  String get contentWarningDescProfanity => 'బలమైన భాషను కలిగి ఉంది';

  @override
  String get contentWarningDescFlashingLights =>
      'ఫ్లాషింగ్ లైట్‌లను కలిగి ఉంది (ఫోటోసెన్సిటివిటీ హెచ్చరిక)';

  @override
  String get contentWarningDescAiGenerated =>
      'ఈ కంటెంట్ AI ద్వారా రూపొందించబడింది';

  @override
  String get contentWarningDescSpoiler => 'స్పాయిలర్‌లను కలిగి ఉంటుంది';

  @override
  String get contentWarningDescContentWarning =>
      'సృష్టికర్త దీన్ని సెన్సిటివ్‌గా గుర్తు పెట్టారు';

  @override
  String get contentWarningDescDefault =>
      'సృష్టికర్త ఈ కంటెంట్‌ను ఫ్లాగ్ చేసారు';

  @override
  String get contentWarningDetailsTitle => 'కంటెంట్ హెచ్చరికలు';

  @override
  String get contentWarningDetailsSubtitle =>
      'సృష్టికర్త ఈ లేబుల్‌లను వర్తింపజేశారు:';

  @override
  String get contentWarningManageFilters => 'కంటెంట్ ఫిల్టర్‌లను నిర్వహించండి';

  @override
  String get contentWarningViewAnyway => 'ఏమైనప్పటికీ వీక్షించండి';

  @override
  String get contentWarningReportContentTooltip => 'రిపోర్ట్ కంటెంట్';

  @override
  String get contentWarningBlockUserTooltip => 'వినియోగదారుని నిరోధించండి';

  @override
  String get contentWarningBlockedTitle => 'కంటెంట్ బ్లాక్ చేయబడింది';

  @override
  String get contentWarningBlockedPolicy =>
      'విధాన ఉల్లంఘనల కారణంగా ఈ కంటెంట్ బ్లాక్ చేయబడింది.';

  @override
  String get contentWarningNoticeTitle => 'కంటెంట్ నోటీసు';

  @override
  String get contentWarningPotentiallyHarmfulTitle =>
      'సంభావ్య హానికరమైన కంటెంట్';

  @override
  String get contentWarningView => 'వీక్షించండి';

  @override
  String get contentWarningReportAction => 'నివేదిక';

  @override
  String get contentWarningHideAllLikeThis => 'ఇలా మొత్తం కంటెంట్‌ను దాచండి';

  @override
  String get contentWarningNoFilterYet =>
      'ఈ హెచ్చరిక కోసం ఇంకా సేవ్ చేయబడిన ఫిల్టర్ లేదు.';

  @override
  String get contentWarningHiddenConfirmation =>
      'మేము ఇక నుండి ఇలాంటి పోస్ట్‌లను దాచిపెడతాము.';

  @override
  String get communitySuggestTitle => 'దీన్ని వర్గీకరించడంలో సహాయం చేయండి';

  @override
  String get communitySuggestSubtitle =>
      'కంటెంట్ హెచ్చరికను కోల్పోయారా? మీ సూచన పబ్లిక్, సంతకం చేయబడింది మరియు తిరిగి తీసుకోబడదు.';

  @override
  String get communitySuggestSubmit => 'సూచించండి';

  @override
  String get communitySuggestSuccess => 'ధన్యవాదాలు. మీ సూచన పంపబడింది.';

  @override
  String get communitySuggestFailure =>
      'మీ సూచనను పంపడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get communitySuggestAlready => 'మీరు దీన్ని సూచించారు';

  @override
  String get videoErrorNotFound => 'వీడియో కనుగొనబడలేదు';

  @override
  String get videoErrorPlayback => 'వీడియో ప్లేబ్యాక్ లోపం';

  @override
  String get videoErrorAgeRestricted => 'వయో-పరిమితి కంటెంట్';

  @override
  String get videoErrorUnavailable => 'వీడియో అందుబాటులో లేదు';

  @override
  String get videoErrorUnavailableBody => 'ఈ వీడియో ప్రస్తుతం అందుబాటులో లేదు.';

  @override
  String get videoErrorRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get videoErrorContentRestricted => 'కంటెంట్ పరిమితం చేయబడింది';

  @override
  String get videoErrorContentRestrictedBody =>
      'మా కంటెంట్ నియమాలను ఉల్లంఘించినందుకు ఈ వీడియో తీసివేయబడింది.';

  @override
  String get videoErrorVerifyAgeBody =>
      'ఈ వీడియోను వీక్షించడానికి మీ వయస్సును ధృవీకరించండి.';

  @override
  String get videoErrorSkip => 'దాటవేయి';

  @override
  String get videoErrorVerifyAgeButton => 'వయస్సుని ధృవీకరించండి';

  @override
  String get videoErrorVerifyAgeFailed =>
      'మీ వయస్సుని ధృవీకరించడం సాధ్యపడలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoErrorPlaybackStartFailed =>
      'ఈ వీడియోను ప్రారంభించలేకపోయాం. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoErrorAdultContentLocked =>
      'ఈ వీడియో పెద్దలకు మాత్రమే అందుబాటులో ఉంది.';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      'ధృవీకరణ సమయం ముగిసింది. మీ కనెక్షన్‌ని తనిఖీ చేయండి లేదా త్వరలో మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoErrorAdultContentHiddenTitle =>
      'వయోజన కంటెంట్ స్విచ్ ఆఫ్ చేయబడింది';

  @override
  String get videoErrorAdultContentHiddenBody =>
      'దీన్ని చూడటానికి మీ కంటెంట్ ఫిల్టర్‌లలో దీన్ని ఆన్ చేయండి.';

  @override
  String get videoErrorAdultContentHiddenAction =>
      'కంటెంట్ ఫిల్టర్‌లను తెరవండి';

  @override
  String get videoDetailLoadError => 'వీడియోను లోడ్ చేయడంలో విఫలమైంది';

  @override
  String get videoDetailLoadErrorBody =>
      'ఇక్కడ దారిలో ఏదో పక్కకు పోయింది. మరొకసారి ప్రయత్నించండి.';

  @override
  String get videoDetailNotFoundBody =>
      'ఇది మీ సెట్టింగ్‌ల ద్వారా పోయి ఉండవచ్చు, అందుబాటులో లేకుండా ఉండవచ్చు లేదా దాచబడవచ్చు.';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'మీ స్థానిక డేటా స్క్రాంబుల్ చేయబడింది';

  @override
  String get databaseCorruptionBody =>
      'Divineని మూసివేసి, దాన్ని మళ్లీ తెరవండి — మేము దానిని స్వయంచాలకంగా ప్యాచ్ చేస్తాము. మేము చేయగలిగిన చిత్తుప్రతులు మరియు క్లిప్‌లను సేవ్ చేస్తాము, మిగతావన్నీ మళ్లీ లోడ్ అవుతాయి.';

  @override
  String get databaseCorruptionCloseButton => 'మూసివేయి Divine';

  @override
  String get videoDetailContextTitle => 'భాగస్వామ్యం చేసిన వీడియో';

  @override
  String get videoDetailCloseSemanticLabel => 'వీడియో ప్లేయర్‌ని మూసివేయండి';

  @override
  String get videoFollowButtonFollow => 'అనుసరించండి';

  @override
  String get audioAttributionOriginalSound => 'అసలు ధ్వని';

  @override
  String get audioAttributionUnavailableSound => 'సౌండ్ అందుబాటులో లేదు';

  @override
  String videoCollaboratorWithOne(String name) {
    return '\n@ తో $name';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return '$name +$count';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countసహకారులు',
      one: '1 సహకారి',
    );
    return '$_temp0. ప్రొఫైల్ వీక్షించడానికి నొక్కండి.';
  }

  @override
  String get videoCollaboratorPendingDecoration => 'పెండింగ్‌లో ఉంది';

  @override
  String get videoCollaboratorPendingSemanticLabel => 'పెండింగ్ సహకారి';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pendingపెండింగ్‌లో ఉంది)';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name. ప్రొఫైల్ వీక్షించడానికి నొక్కండి.';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag. ఈ హ్యాష్‌ట్యాగ్‌తో వీడియోలను వీక్షించడానికి నొక్కండి.';
  }

  @override
  String get listAttributionFallback => 'జాబితా';

  @override
  String get shareVideoLabel => 'వీడియోను భాగస్వామ్యం చేయండి';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return '$recipientNameకు పంపడం సాధ్యపడలేదు';
  }

  @override
  String get shareFailedToSend => 'వీడియోను పంపడంలో విఫలమైంది';

  @override
  String get shareAddedToBookmarks => 'బుక్‌మార్క్‌లకు జోడించబడింది';

  @override
  String get shareRemovedFromBookmarks => 'బుక్‌మార్క్‌ల నుండి తీసివేయబడింది';

  @override
  String get shareFailedToAddBookmark => 'బుక్‌మార్క్‌ని జోడించడంలో విఫలమైంది';

  @override
  String get shareFailedToRemoveBookmark =>
      'బుక్‌మార్క్‌ని తీసివేయడంలో విఫలమైంది';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      'మీ ప్రైవేట్ బుక్‌మార్క్‌లను అన్‌లాక్ చేయడం సాధ్యపడలేదు, కాబట్టి ఏమీ మారలేదు. కాసేపటి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get shareActionFailed => 'చర్య విఫలమైంది';

  @override
  String get shareWithTitle => 'వీరితో భాగస్వామ్యం చేయండి';

  @override
  String get shareFindPeople => 'వ్యక్తులను కనుగొనండి';

  @override
  String get shareFindPeopleMultiline => '\nవ్యక్తులను కనుగొనండి';

  @override
  String get shareDeliveryFailed => 'ఇంకా పంపలేకపోయాం';

  @override
  String shareDeliveryHeld(String name) {
    return '$name అందుబాటులోకి వచ్చినప్పుడు పంపుతాం';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => 'పంపబడింది';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return 'ఎంచుకోబడింది$name';
  }

  @override
  String shareRecipientSendTo(String name) {
    return '$nameకు పంపు';
  }

  @override
  String get shareRecipientGestureHint =>
      'పంపడానికి తట్టండి. సందేశాన్ని జోడించడానికి నొక్కి పట్టుకోండి.';

  @override
  String get shareMessageHint => 'ఐచ్ఛిక సందేశాన్ని జోడించండి...';

  @override
  String get videoActionUnlike => 'వీడియో కాకుండా';

  @override
  String get videoActionLike => 'వీడియోని ఇష్టపడండి';

  @override
  String get videoActionAutoLabel => 'సంకలనం';

  @override
  String get videoActionLikeLabel => 'ఇష్టం';

  @override
  String get videoActionRepostLabel => 'రివైన్';

  @override
  String get videoActionShareLabel => 'భాగస్వామ్యం చేయండి';

  @override
  String get videoActionReportLabel => 'నివేదిక';

  @override
  String get videoActionReport => 'వీడియోను నివేదించండి';

  @override
  String get videoActionSave => 'వీడియోను సేవ్ చేయండి';

  @override
  String get videoActionEdit => 'వీడియోను సవరించండి';

  @override
  String get videoActionAboutLabel => 'గురించి';

  @override
  String get videoActionEnableAutoAdvance => 'ఆటో అడ్వాన్స్‌ని ప్రారంభించండి';

  @override
  String get videoActionDisableAutoAdvance => 'ఆటో అడ్వాన్స్‌ని నిలిపివేయండి';

  @override
  String get videoActionRemoveRepost => 'రీపోస్ట్‌ని తీసివేయండి';

  @override
  String get videoActionRepost => 'వీడియోను రీపోస్ట్ చేయండి';

  @override
  String get videoActionViewComments => 'వ్యాఖ్యలను వీక్షించండి';

  @override
  String get videoActionMoreOptions => 'మరిన్ని ఎంపికలు';

  @override
  String get videoEngagementLikersTitle => 'దీన్ని ఇష్టపడ్డారు';

  @override
  String get videoEngagementRepostersTitle => 'ద్వారా మళ్లీ పోస్ట్ చేయబడింది';

  @override
  String get videoEngagementLikersEmpty => 'ఇంకా ఇష్టాలు లేవు';

  @override
  String get videoEngagementRepostersEmpty => 'ఇంకా రీపోస్ట్‌లు లేవు';

  @override
  String get videoEngagementLoadFailed => 'ఆ జాబితాను లోడ్ చేయడం సాధ్యపడలేదు';

  @override
  String get videoEngagementListIncomplete => 'అందరినీ లోడ్ చేయడం సాధ్యపడలేదు';

  @override
  String get videoOverlayOpenMetadataFromTitle => 'వీడియో వివరాలను తెరవండి';

  @override
  String get videoOverlayOpenMetadataFromDescription =>
      'వీడియో వివరాలను తెరవండి';

  @override
  String get videoOverlayCommentBarHint => 'వ్యాఖ్యను జోడించండి...';

  @override
  String get videoOverlayCommentBarSemanticLabel => 'వ్యాఖ్యను జోడించండి';

  @override
  String get videoOverlayCommentBarSendLabel => 'వ్యాఖ్యను పంపండి';

  @override
  String get videoOverlayCommentPostedSnackbar => 'వ్యాఖ్య పోస్ట్ చేయబడింది';

  @override
  String get videoOverlayCommentPostFailedSnackbar =>
      'వ్యాఖ్యను పోస్ట్ చేయడం సాధ్యపడలేదు';

  @override
  String videoFeedLoopCountLine(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'లూప్‌లు',
      one: 'లూప్',
    );
    return '$compactCount $_temp0';
  }

  @override
  String get metadataBadgeNotDivine => 'కాదు Divine';

  @override
  String get metadataBadgeHumanMade => 'మానవ నిర్మిత';

  @override
  String get metadataSoundsLabel => 'శబ్దాలు';

  @override
  String get metadataLinksLabel => 'లింక్‌లు';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'లింక్ స్టిక్కర్, $url తెరుస్తుంది';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'ప్లేలిస్ట్ స్టిక్కర్, $title తెరుస్తుంది';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'ఛాలెంజ్ స్టిక్కర్, $title తెరుస్తుంది';
  }

  @override
  String get videoStickerMentionSemanticLabel =>
      'ప్రస్తావన స్టిక్కర్, ప్రొఫైల్ తెరుస్తుంది';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'హ్యాష్‌ట్యాగ్ స్టిక్కర్, #$hashtag తెరుస్తుంది';
  }

  @override
  String get videoStickerSoundSemanticLabel =>
      'సౌండ్ స్టిక్కర్, సౌండ్‌ను తెరుస్తుంది';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return 'స్థల స్టిక్కర్, $placeని మ్యాప్‌లో తెరుస్తుంది';
  }

  @override
  String get videoStickerCountdownSemanticLabel =>
      'కౌంట్‌డౌన్ స్టిక్కర్, రిమైండర్ సెట్ చేస్తుంది';

  @override
  String get videoStickerReplySemanticLabel =>
      'ప్రత్యుత్తర స్టిక్కర్, ఈ వీడియో దేనికి ప్రత్యుత్తరమో దాన్ని తెరుస్తుంది';

  @override
  String get videoStickerCrewSemanticLabel =>
      'బృందం స్టిక్కర్, ఈ వీడియోలో ఎవరున్నారో చూపిస్తుంది';

  @override
  String get videoStickerCrewSheetTitle => 'ఈ వీడియోలో';

  @override
  String get videoStickerCrewSheetEmpty => 'ఇక్కడ చూపించడానికి ఎవరూ లేరు.';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count రోజులు',
      one: '$count రోజు',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet =>
      'రిమైండర్ సెట్ అయింది. సమయం వచ్చినప్పుడు మీకు తెలియజేస్తాం.';

  @override
  String get videoStickerCountdownReminderRemoved => 'రిమైండర్ తీసివేయబడింది.';

  @override
  String get videoStickerCountdownOver => 'ఈ కౌంట్‌డౌన్ ముగిసింది.';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'రిమైండర్ పొందడానికి Divine నోటిఫికేషన్‌లను ఆన్ చేయండి.';

  @override
  String get videoStickerCountdownReminderBody =>
      'సమయం వచ్చింది! మీరు సేవ్ చేసిన కౌంట్‌డౌన్ ఇప్పుడే ముగిసింది.';

  @override
  String get videoStickerRsvpButton => 'వస్తాను';

  @override
  String get videoStickerRsvpGoingButton => 'మీరు వస్తున్నారు';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count మంది వస్తున్నారు',
      one: '$count మంది వస్తున్నారు',
      zero: 'ఇంకా ఎవరూ లేరు',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count మంది వస్తున్నారు';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return 'వస్తాను: $title';
  }

  @override
  String get videoStickerRsvpSignIn =>
      'మీరు వస్తున్నారని చెప్పడానికి సైన్ ఇన్ చేయండి.';

  @override
  String get videoStickerRsvpUnavailable =>
      'మీ ఖాతాకు ఈవెంట్‌లలో చేరడం అందుబాటులో లేదు.';

  @override
  String get videoStickerRsvpFailed => 'అది చేరలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoStickerRsvpJoined =>
      'మీరు వస్తున్నారు! మొదలైనప్పుడు గుర్తు చేస్తాం.';

  @override
  String get videoStickerRsvpReminderBody =>
      'ఇప్పుడే మొదలవుతోంది. మీరు వస్తానని చెప్పారు.';

  @override
  String get videoStickerQuizRightAnswer => 'సరైన సమాధానం';

  @override
  String get videoStickerQuizWrongAnswer => 'తప్పు సమాధానం';

  @override
  String get videoStickerPollSignInToVote => 'ఓటు వేయడానికి సైన్ ఇన్ చేయండి.';

  @override
  String get videoStickerPollNotReady =>
      'ఇంకా కనెక్ట్ అవుతోంది. కొద్దిసేపటి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoStickerPollVoteFailed =>
      'మీ ఓటు చేరలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoStickerPollVotesArePublic =>
      'ఓట్లు పబ్లిక్‌గా ఉంటాయి. మీరు ఏమి ఎంచుకున్నారో ఎవరైనా చూడగలరు.';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ఓట్లు',
      one: '1 ఓటు',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint =>
      'సమాధానం ఇవ్వడానికి ట్యాప్ చేయండి';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return 'సమాధానం: $question';
  }

  @override
  String get videoStickerAddYoursButton => 'మీ వంతు';

  @override
  String get videoStickerAddYoursWatchSeries => 'సిరీస్ చూడండి';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'సిరీస్ చూడండి: $prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return '$totalలో ఎపిసోడ్ $episode';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return 'సిరీస్ $seriesName, $totalలో ఎపిసోడ్ $episode';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return 'ఎపిసోడ్ $episode';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return 'ఎపిసోడ్ $episode';
  }

  @override
  String get seriesStripLabel => 'ఎపిసోడ్‌లు';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return 'ఎపిసోడ్ $episode, చూశారు';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return 'ఎపిసోడ్ $episode, ప్లే అవుతోంది';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return 'ఎపిసోడ్ $episode, ఇంకా చూడలేదు';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return 'ఎపిసోడ్ $episode, కొత్తది';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return 'ఎపిసోడ్ $episode, అందుబాటులో లేదు';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted ఎపిసోడ్‌లు',
      one: '$formatted ఎపిసోడ్',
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
  String get seriesSheetSeriesPage => 'సిరీస్ పేజీ';

  @override
  String get seriesSheetPlaying => 'ప్లే అవుతోంది';

  @override
  String get seriesSheetNew => 'కొత్తది';

  @override
  String get seriesStripShowAllEpisodes => 'అన్ని ఎపిసోడ్‌లను చూపించు';

  @override
  String seriesStartNudgeMessage(String episode) {
    return 'ఎపిసోడ్ $episode నుంచి మొదలుపెడుతున్నారా?';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return 'ఎపిసోడ్ $first నుంచి మొదలుపెట్టండి';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return 'ఎపిసోడ్ $episode వచ్చినప్పుడు నోటిఫికేషన్ పొందండి';
  }

  @override
  String get seriesNotifyBellSubscribed =>
      'కొత్త ఎపిసోడ్‌లు వచ్చినప్పుడు మీకు తెలియజేస్తాము.';

  @override
  String get seriesShelfTitle => 'సిరీస్‌లు';

  @override
  String get seriesShelfSeeAll => 'అన్నీ చూడండి';

  @override
  String seriesShelfProgress(String episode, String total) {
    return '$totalలో ఎపిసోడ్ $episode వరకు';
  }

  @override
  String get seriesShelfEmpty => 'ఇంకా సిరీస్‌లు లేవు';

  @override
  String get exploreTabSeries => 'సిరీస్‌లు';

  @override
  String get seriesDiscoveryEmptyTitle => 'ఇంకా సిరీస్‌లు లేవు';

  @override
  String get seriesDiscoveryEmptyBody =>
      'క్రియేటర్లు ఎపిసోడ్‌లు పోస్ట్ చేయడం మొదలుపెట్టినప్పుడు, వారి సిరీస్‌లు ఇక్కడ కనిపిస్తాయి.';

  @override
  String get seriesDiscoveryErrorTitle => 'సిరీస్‌లను లోడ్ చేయలేకపోయాము';

  @override
  String get seriesDiscoveryErrorBody =>
      'మీ కనెక్షన్‌ను తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get seriesDiscoveryRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get seriesDiscoveryLoadingLabel => 'సిరీస్‌లను లోడ్ చేస్తోంది';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return 'ఎపిసోడ్ $episode, తదుపరి';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status: $title';
  }

  @override
  String get videoSeriesNotCreated =>
      'మీ సిరీస్‌ను సృష్టించలేకపోయాము. మీ కనెక్షన్‌ను తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoSeriesPartTooShort =>
      'పోస్ట్ చేసే ముందు ప్రతి ఎపిసోడ్ కనీసం అర సెకను ఉండేలా చూడండి.';

  @override
  String get videoSeriesScheduled =>
      '60s సిరీస్ వెంటనే పోస్ట్ అవుతుంది, కాబట్టి దీనికి పోస్ట్ సమయం ఉండకూడదు. పోస్ట్ సమయాన్ని “ఇప్పుడు”కి మార్చండి.';

  @override
  String get videoMetadataSeriesLabel => 'సిరీస్';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'సిరీస్‌ను ఎంచుకోండి';

  @override
  String get videoMetadataSeriesNone => 'ఏదీ లేదు';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · ఎపిసోడ్ $episodeగా పోస్ట్ అవుతుంది';
  }

  @override
  String get videoMetadataSeriesUnnamed => 'పేరులేని సిరీస్';

  @override
  String get videoSeriesPickerTitle => 'సిరీస్‌కు జోడించండి';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ఎపిసోడ్‌లు',
      one: '$count ఎపిసోడ్',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'ఈ వీడియో ఎపిసోడ్ $episode అవుతుంది';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return 'ఎపిసోడ్ $episode అవుతుంది';
  }

  @override
  String get videoSeriesPickerNoSeries => 'సిరీస్ లేదు';

  @override
  String get seriesAddEpisodesAction => 'ఎపిసోడ్‌లను జోడించండి';

  @override
  String get seriesAddEpisodesHint =>
      'మీరు ప్లే కావాలనుకునే క్రమంలో వీడియోలను ట్యాప్ చేయండి.';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ఎపిసోడ్‌లను జోడించండి',
      one: '$count ఎపిసోడ్‌ను జోడించండి',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ఎపిసోడ్‌లు జోడించబడ్డాయి',
      one: '$count ఎపిసోడ్ జోడించబడింది',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count వీడియోలను జోడించలేకపోయాము. మళ్లీ ప్రయత్నించండి.',
      one: '$count వీడియోను జోడించలేకపోయాము. మళ్లీ ప్రయత్నించండి.',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => 'జోడించడానికి వేరే వీడియోలు లేవు';

  @override
  String get seriesCreateNext => 'తదుపరి';

  @override
  String get seriesCreateSkip => 'దాటవేయండి';

  @override
  String get seriesCreateEmptyTitle => 'ఎపిసోడ్‌లను తర్వాత జోడించాలా?';

  @override
  String get seriesCreateEmptyBody =>
      'ఖాళీ సిరీస్‌లు అన్వేషించండి విభాగంలో లేదా మీ పబ్లిక్ ప్రొఫైల్‌లో కనిపించవు. లింక్ ఉన్న ఎవరైనా వాటిని తెరవవచ్చు.';

  @override
  String get seriesManageEpisodesTitle => 'ఎపిసోడ్‌లను నిర్వహించండి';

  @override
  String get seriesManageEpisodesEmpty => 'ఎపిసోడ్‌లు ఏవీ మిగల్లేదు';

  @override
  String get seriesManageEpisodesSuccess => 'ఎపిసోడ్‌లు నవీకరించబడ్డాయి';

  @override
  String get seriesManageEpisodesFailure =>
      'మీ మార్పులను సేవ్ చేయలేకపోయాము. మళ్లీ ప్రయత్నించండి.';

  @override
  String seriesEpisodePosted(String date) {
    return 'పోస్ట్ చేయబడింది $date';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return 'ఎపిసోడ్ $episodeను తీసివేయండి';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return 'ఎపిసోడ్ $episodeను తీసివేయాలా?';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody =>
      'మీరు సేవ్ చేసినప్పుడు ఇది సిరీస్ నుండి తీసివేయబడుతుంది. వీడియో తొలగించబడదు.';

  @override
  String get seriesRemoveEpisodeConfirmButton => 'తీసివేయండి';

  @override
  String get seriesMoveEpisodesTitle => 'ఈ సిరీస్‌కు తరలించాలా?';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count వీడియోలు వేరే సిరీస్‌లోని ఎపిసోడ్‌లు. అవి ఆ సిరీస్ నుండి తీసివేయబడతాయి.',
      one:
          '$count వీడియో వేరే సిరీస్‌లోని ఎపిసోడ్. అది ఆ సిరీస్ నుండి తీసివేయబడుతుంది.',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => 'తరలించండి';

  @override
  String get videoSeriesNewSeries => 'కొత్త సిరీస్';

  @override
  String get videoSeriesNameLabel => 'సిరీస్ పేరు';

  @override
  String get videoSeriesEpisodeTagsLabel => 'ఎపిసోడ్ ట్యాగ్‌లు';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      'కొత్త ఎపిసోడ్‌లు ఈ ట్యాగ్‌లతో మొదలవుతాయి. ప్రతి పోస్ట్‌లో మీరు వాటిని ఇంకా మార్చవచ్చు.';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count మంది చేరారు',
      one: '$count మంది చేరారు',
      zero: 'మొదట మీరే చేరండి',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count మంది చేరారు';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel => 'ఎవరు చేరారో చూడండి';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'మీ వంతు: $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ప్రత్యుత్తరాలు',
      one: '$count ప్రత్యుత్తరం',
      zero: 'ఇంకా ప్రత్యుత్తరాలు లేవు',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '$count ప్రత్యుత్తరాలు';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count వీడియో ప్రత్యుత్తరాలు చూడండి',
      one: '$count వీడియో ప్రత్యుత్తరం చూడండి',
      zero: 'వీడియో ప్రత్యుత్తరాలు, ఇంకా ఏవీ లేవు',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return '$count వీడియో ప్రత్యుత్తరాలు చూడండి';
  }

  @override
  String get videoStickerQuestionSignIn =>
      'సమాధానం ఇవ్వడానికి సైన్ ఇన్ చేయండి.';

  @override
  String get videoStickerQuestionUnavailable =>
      'మీ ఖాతాకు ప్రశ్నలకు సమాధానం ఇవ్వడం అందుబాటులో లేదు.';

  @override
  String get videoStickerQuestionAnswerTitle => 'సమాధానం';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'మీ సమాధానం';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return 'మీ సమాధానం $nameకి మాత్రమే కనిపిస్తుంది. వారు దాన్ని మీ పేరు లేకుండా ఒక వీడియోలో పంచుకోవచ్చు.';
  }

  @override
  String get videoStickerQuestionAnswerSend => 'పంపండి';

  @override
  String get videoStickerQuestionAnswerSent => 'సమాధానం పంపబడింది.';

  @override
  String get videoStickerQuestionAnswerTooLong =>
      'ఆ సమాధానం పంపడానికి చాలా పొడవుగా ఉంది.';

  @override
  String get videoStickerQuestionAnswerFailed =>
      'మీ సమాధానం చేరలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoStickerAddYoursSignIn => 'పాల్గొనడానికి సైన్ ఇన్ చేయండి.';

  @override
  String get videoStickerRepliesManageTitle => 'వీడియో ప్రత్యుత్తరాలు';

  @override
  String get videoStickerRepliesEmpty => 'ఇంకా వీడియో ప్రత్యుత్తరాలు లేవు.';

  @override
  String get videoStickerRepliesLoadFailed =>
      'ప్రత్యుత్తరాలను లోడ్ చేయడం సాధ్యపడలేదు.';

  @override
  String get videoStickerRepliesRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get videoStickerRepliesPin => 'పిన్ చేయండి';

  @override
  String get videoStickerRepliesUnpin => 'పిన్ తీసివేయండి';

  @override
  String get videoStickerRepliesHide => 'దాచండి';

  @override
  String get videoStickerRepliesShow => 'చూపించండి';

  @override
  String get videoStickerRepliesPinned => 'పిన్ చేయబడింది';

  @override
  String get videoStickerRepliesHidden => 'దాచబడింది';

  @override
  String get videoStickerRepliesSaveFailed =>
      'సేవ్ చేయడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return '$name ఇచ్చిన ప్రత్యుత్తరాన్ని చూడండి';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'ఈ లింక్ Divine వెలుపల తెరుచుకుంటుంది. వెళ్లే ముందు చిరునామాను తనిఖీ చేయండి.';

  @override
  String get metadataOriginalSound => 'అసలు ధ్వని';

  @override
  String get metadataVerificationLabel => 'ధృవీకరణ';

  @override
  String get metadataDeviceAttestation => 'పరికర ధృవీకరణ';

  @override
  String get metadataPgpSignature => 'PGP సంతకం';

  @override
  String get metadataC2paCredentials => 'C2PA కంటెంట్ ఆధారాలు';

  @override
  String get metadataProofManifest => 'ప్రూఫ్ మానిఫెస్ట్';

  @override
  String get metadataVerificationInfoTooltip => 'ఈ తనిఖీల అర్థం ఏమిటి?';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle => 'ఈ తనిఖీల అర్థం ఏమిటి';

  @override
  String get metadataVerificationInfoIntro =>
      'టిక్ గుర్తు అంటే రుజువులోని ఆ భాగం తనిఖీలో ఉత్తీర్ణమైందని అర్థం.';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'చెల్లుబాటు అయ్యే పరికర ధృవీకరణ ఈ ఫైల్‌ను అసలైన Divine యాప్ నిర్వహించిందని చూపగలదు. దృశ్యాలను ఎలా చిత్రీకరించారో ఇది చూపదు.';

  @override
  String get metadataVerificationInfoPgpSignature =>
      'చెల్లుబాటు అయ్యే PGP సంతకం పూర్తయిన వీడియోపై సంతకం చేసినప్పటి నుంచి అది మారలేదని నిర్ధారించడానికి సహాయపడుతుంది.';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      'వీడియో ఎక్కడి నుండి వచ్చింది అనేదానికి సంబంధించిన పరిశ్రమ-ప్రామాణిక రికార్డ్, ఫైల్ లోపల తీసుకువెళ్లబడుతుంది — కాబట్టి Divine కాకుండా ఇతర యాప్‌లు కూడా దీన్ని తనిఖీ చేయగలవు.';

  @override
  String get metadataVerificationInfoProofManifest =>
      'వీడియోతో పాటు ప్రచురించిన ProofMode రికార్డ్: ఫైల్ ఫింగర్‌ప్రింట్ మరియు దానితో వచ్చే రుజువులు.';

  @override
  String get metadataVerificationInfoFootnote =>
      'టిక్ గుర్తు లేకపోతే ఆ భాగాన్ని మేము నిర్ధారించలేకపోయాం. అంతమాత్రాన వీడియో నకిలీ అని కాదు.';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return 'ఇక్కడ మరింత తెలుసుకోండి $url';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check: ఉత్తీర్ణమైంది';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check: నిర్ధారించబడలేదు';
  }

  @override
  String get metadataCreatorLabel => 'సృష్టికర్త';

  @override
  String get metadataCollaboratorsLabel => 'సహకారులు';

  @override
  String get metadataInspiredByLabel => 'ప్రేరణ';

  @override
  String get metadataRepostedByLabel => 'ద్వారా మళ్లీ పోస్ట్ చేయబడింది';

  @override
  String get metadataInListsLabel => 'జాబితాలలో';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$countమరిన్ని',
      one: '+$countమరిన్ని',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'అన్నీ చూడండి';

  @override
  String get videoListsTitle => 'ఈ వీడియో ఉన్న జాబితాలు';

  @override
  String get videoListsEmpty => 'పబ్లిక్ జాబితాలు ఏవీ కనుగొనబడలేదు';

  @override
  String get videoListsIncomplete =>
      'ఇటీవల అప్‌డేట్ చేసిన జాబితాలు చూపబడుతున్నాయి.';

  @override
  String metadataMoreReposters(int count) {
    return '+$countమరిన్ని';
  }

  @override
  String metadataLoopsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'లూప్‌లు',
      one: 'లూప్',
    );
    return '$_temp0';
  }

  @override
  String get metadataLikesLabel => 'ఇష్టాలు';

  @override
  String get metadataCommentsLabel => 'వ్యాఖ్యలు';

  @override
  String get metadataRepostsLabel => 'రీపోస్ట్‌లు';

  @override
  String get metadataVineStatsLabel => 'Vineలో';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loopsలూప్‌లు · $likesఇష్టాలు · $commentsవ్యాఖ్యలు · $repostsరీపోస్ట్‌లు';
  }

  @override
  String get metadataDivineStatsLabel => 'Divineలో';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$viewsవీక్షణలు · $likesఇష్టాలు · $commentsవ్యాఖ్యలు · $repostsరీపోస్ట్‌లు';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likesఇష్టాలు · $commentsవ్యాఖ్యలు · $repostsరీపోస్ట్‌లు';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return 'పోస్ట్ చేయబడింది $date';
  }

  @override
  String get devOptionsTitle => 'డెవలపర్ ఎంపికలు';

  @override
  String get devOptionsDisableDeveloperMode => 'డెవలపర్ మోడ్‌ని నిలిపివేయండి';

  @override
  String get devOptionsDisableDeveloperModeSubtitle =>
      'సెట్టింగ్‌ల నుండి డెవలపర్ ఎంపికలను దాచండి';

  @override
  String get devOptionsDisableDeveloperModeToast =>
      'డెవలపర్ మోడ్ నిలిపివేయబడింది';

  @override
  String get devOptionsShorebirdTitle => 'షోర్‌బర్డ్ పాచెస్';

  @override
  String get devOptionsShorebirdPatchLabel => 'రన్నింగ్ ప్యాచ్';

  @override
  String get devOptionsShorebirdNoPatch => 'ప్యాచ్ ఏదీ ఇన్‌స్టాల్ చేయబడలేదు';

  @override
  String get devOptionsShorebirdUnavailable => 'ఈ బిల్డ్‌లో అందుబాటులో లేదు';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'ప్యాచ్‌లు షోర్‌బర్డ్ విడుదల చేసిన బిల్డ్‌లో మాత్రమే అమలవుతాయి.';

  @override
  String get devOptionsShorebirdLoading => 'రీడింగ్ ప్యాచ్ స్థితి…';

  @override
  String get devOptionsShorebirdNotChecked =>
      'స్టేజింగ్ ట్రాక్ ఇంకా తనిఖీ చేయబడలేదు.';

  @override
  String get devOptionsShorebirdCheck => 'స్టేజింగ్ ట్రాక్‌ని తనిఖీ చేయండి';

  @override
  String get devOptionsShorebirdApply => 'స్టేజ్డ్ ప్యాచ్‌ని వర్తింపజేయండి';

  @override
  String get devOptionsShorebirdUseStable => 'స్థిరమైన నవీకరణలకు తిరిగి వెళ్ళు';

  @override
  String get devOptionsShorebirdChecking =>
      'స్టేజింగ్ ట్రాక్‌ని తనిఖీ చేస్తోంది…';

  @override
  String get devOptionsShorebirdUpdateAvailable =>
      'దశలవారీ ప్యాచ్ దరఖాస్తు చేయడానికి సిద్ధంగా ఉంది.';

  @override
  String get devOptionsShorebirdUpToDate =>
      'ఈ విడుదల కోసం స్టేజ్డ్ ప్యాచ్ లేదు.';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'డౌన్‌లోడ్ చేయబడింది. యాప్‌ను లోడ్ చేయడానికి దాన్ని రీస్టార్ట్ చేయండి.';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'రోల్‌బ్యాక్ సిద్ధంగా ఉంది. బేస్ విడుదలకు తిరిగి రావడానికి పునఃప్రారంభించండి.';

  @override
  String get devOptionsShorebirdApplying =>
      'డౌన్‌లోడ్ చేస్తోంది మరియు ఇన్‌స్టాల్ చేస్తోంది…';

  @override
  String get devOptionsShorebirdApplied =>
      'ఇన్‌స్టాల్ చేయబడింది. యాప్‌ను లోడ్ చేయడానికి దాన్ని రీస్టార్ట్ చేయండి.';

  @override
  String get devOptionsShorebirdUnchanged =>
      'ఏదీ ఇన్‌స్టాల్ చేయబడలేదు. స్టేజింగ్ ట్రాక్‌ని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get devOptionsShorebirdSelectingStableTrack =>
      'స్థిరమైన ట్రాక్‌ని ఎంచుకోవడం...';

  @override
  String get devOptionsShorebirdStableRestored =>
      'స్థిరమైన ట్రాక్ ఎంచుకోబడింది. స్థిరమైన ప్యాచ్ కోసం తనిఖీ చేయడానికి పునఃప్రారంభించండి.';

  @override
  String get devOptionsShorebirdFailure =>
      'అది పని చేయలేదు. వివరాల కోసం లాగ్‌లను తనిఖీ చేయండి.';

  @override
  String get devOptionsPageLoadTimes => 'పేజీ లోడ్ సమయాలు';

  @override
  String get devOptionsNoPageLoads =>
      'ఇంకా ఏ పేజీ లోడ్‌లు రికార్డ్ చేయబడలేదు.\n సమయ డేటాను చూడటానికి యాప్ చుట్టూ నావిగేట్ చేయండి.';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return 'కనిపిస్తుంది: ${visibleMs}ms |  డేటా: ${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => 'నెమ్మదైన స్క్రీన్‌లు';

  @override
  String get devOptionsVideoPlaybackFormat => 'వీడియో ప్లేబ్యాక్ ఫార్మాట్';

  @override
  String get devOptionsSwitchEnvironmentTitle => 'పర్యావరణాన్ని మార్చాలా?';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return 'కి మారండి $envName?\n\nఇది కాష్ చేసిన వీడియో డేటాను క్లియర్ చేస్తుంది మరియు కొత్త రిలేకి మళ్లీ కనెక్ట్ చేస్తుంది.';
  }

  @override
  String get devOptionsCancel => 'రద్దు';

  @override
  String get devOptionsSwitch => 'మారండి';

  @override
  String devOptionsSwitchedTo(String envName) {
    return 'కి మార్చబడింది $envName';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return 'కి మార్చబడింది $formatName— కాష్ క్లియర్ చేయబడింది';
  }

  @override
  String get featureFlagTitle => 'ఫీచర్ ఫ్లాగ్‌లు';

  @override
  String get featureFlagResetAllTooltip =>
      'అన్ని ఫ్లాగ్‌లను డిఫాల్ట్‌లకు రీసెట్ చేయండి';

  @override
  String get featureFlagError => 'లోపం';

  @override
  String get relaySettingsTitle => 'రిలేలు';

  @override
  String get relaySettingsInfoTitle =>
      'Divine ఒక ఓపెన్ సిస్టమ్ - మీరు మీ కనెక్షన్‌లను నియంత్రిస్తారు';

  @override
  String get relaySettingsInfoDescription =>
      'ఈ రిలేలు మీ కంటెంట్‌ను వికేంద్రీకృత Nostr నెట్‌వర్క్‌లో పంపిణీ చేస్తాయి. మీరు కోరుకున్న విధంగా రిలేలను జోడించవచ్చు లేదా తీసివేయవచ్చు.';

  @override
  String get relaySettingsLearnMoreNostr => 'Nostr → గురించి మరింత తెలుసుకోండి';

  @override
  String get relaySettingsFindPublicRelays =>
      'nostr.co.uk →లో పబ్లిక్ రిలేలను కనుగొనండి';

  @override
  String get relaySettingsAppNotFunctional => 'యాప్ పని చేయదు';

  @override
  String get relaySettingsRequiresRelay =>
      'Divine వీడియోలను లోడ్ చేయడానికి, కంటెంట్‌ను పోస్ట్ చేయడానికి మరియు డేటాను సమకాలీకరించడానికి కనీసం ఒక రిలే అవసరం.';

  @override
  String get relaySettingsRestoreDefaultRelay =>
      'డిఫాల్ట్ రిలేని పునరుద్ధరించండి';

  @override
  String get relaySettingsAddCustomRelay => 'కస్టమ్ రిలేని జోడించండి';

  @override
  String get relaySettingsAddRelay => 'రిలేని జోడించండి';

  @override
  String get relaySettingsRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get relaySettingsNoStats => 'ఇంకా గణాంకాలు అందుబాటులో లేవు';

  @override
  String get relaySettingsConnection => 'కనెక్షన్';

  @override
  String get relaySettingsConnected => 'కనెక్ట్ చేయబడింది';

  @override
  String get relaySettingsDisconnected => 'డిస్‌కనెక్ట్ చేయబడింది';

  @override
  String get relaySettingsSessionDuration => 'సెషన్ వ్యవధి';

  @override
  String get relaySettingsLastConnected => 'చివరిగా కనెక్ట్ చేయబడింది';

  @override
  String get relaySettingsDisconnectedLabel => 'డిస్‌కనెక్ట్ చేయబడింది';

  @override
  String get relaySettingsReason => 'కారణం';

  @override
  String get relaySettingsActiveSubscriptions => 'సక్రియ సభ్యత్వాలు';

  @override
  String get relaySettingsTotalSubscriptions => 'మొత్తం సభ్యత్వాలు';

  @override
  String get relaySettingsEventsReceived => 'ఈవెంట్‌లు స్వీకరించబడ్డాయి';

  @override
  String get relaySettingsEventsSent => 'ఈవెంట్‌లు పంపబడ్డాయి';

  @override
  String get relaySettingsRequestsThisSession => 'ఈ సెషన్‌ను అభ్యర్థిస్తుంది';

  @override
  String get relaySettingsFailedRequests => 'విఫలమైన అభ్యర్థనలు';

  @override
  String get relaySettingsLoadingRelayInfo => 'రిలే సమాచారం లోడ్ అవుతోంది...';

  @override
  String get relaySettingsAboutRelay => 'రిలే గురించి';

  @override
  String get relaySettingsSupportedNips => 'మద్దతు ఉన్న NIPలు';

  @override
  String get relaySettingsSoftware => 'సాఫ్ట్‌వేర్';

  @override
  String get relaySettingsViewWebsite => 'వెబ్‌సైట్‌ను వీక్షించండి';

  @override
  String get relaySettingsRemoveRelayTitle => 'రిలేని తీసివేయాలా?';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return 'మీరు ఖచ్చితంగా ఈ రిలేని తీసివేయాలనుకుంటున్నారా?\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle =>
      'Divine రిలేని తీసివేయాలా?';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'Divine యొక్క రిలేని తీసివేయడం యాప్ అనుభవాన్ని క్షీణింపజేస్తుంది. వీడియోలు, పోస్టింగ్ మరియు సమకాలీకరణ తక్కువ విశ్వసనీయంగా ఉండవచ్చు. ఇది అనుభవజ్ఞులైన Nostr వినియోగదారులు మాత్రమే చేయాలి.\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'రిలేని తీసివేయండి';

  @override
  String get relaySettingsCancel => 'రద్దు';

  @override
  String get relaySettingsRemove => 'తీసివేయి';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'తీసివేయబడిన రిలే: $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay => 'రిలేని తీసివేయడంలో విఫలమైంది';

  @override
  String get relaySettingsForcingReconnection => 'రిలే రీకనెక్షన్ బలవంతంగా...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'దీనికి కనెక్ట్ చేయబడింది $countరిలేలు!',
      one: 'కి కనెక్ట్ చేయబడింది $countరిలే!',
    );
    return '$_temp0';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      'రిలేలకు కనెక్ట్ చేయడంలో విఫలమైంది. దయచేసి మీ నెట్‌వర్క్ కనెక్షన్‌ని తనిఖీ చేయండి.';

  @override
  String get relaySettingsStillConnecting =>
      'ఇంకా రిలేలకు కనెక్ట్ అవుతోంది. దయచేసి కొంచెం సేపు వేచి ఉండండి.';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'ఈ పరికరంలో సేవ్ చేయబడింది. రచనలను మళ్లీ ప్రచురించేటప్పుడు మేము దానిని మీ ఖాతాకు సమకాలీకరిస్తాము.';

  @override
  String get relaySettingsAddRelayTitle => 'రిలేని జోడించండి';

  @override
  String get relaySettingsAddRelayPrompt =>
      'మీరు జోడించాలనుకుంటున్న రిలే యొక్క WebSocket URLని నమోదు చేయండి:';

  @override
  String get relaySettingsBrowsePublicRelays =>
      'nostr.co.ukలో పబ్లిక్ రిలేలను బ్రౌజ్ చేయండి';

  @override
  String get relaySettingsAdd => 'జోడించండి';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'రిలే జోడించబడింది: $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'రిలేని జోడించడంలో విఫలమైంది. దయచేసి URLని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get relaySettingsInvalidUrl =>
      'రిలే URL తప్పనిసరిగా wss:// లేదా ws://తో ప్రారంభం కావాలి';

  @override
  String get relaySettingsInsecureUrl =>
      'రిలే URL తప్పనిసరిగా wss://ని ఉపయోగించాలి (ws:// లోకల్ హోస్ట్ కోసం మాత్రమే అనుమతించబడుతుంది)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return 'డిఫాల్ట్ రిలే పునరుద్ధరించబడింది: $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      'డిఫాల్ట్ రిలేని పునరుద్ధరించడంలో విఫలమైంది. దయచేసి మీ నెట్‌వర్క్ కనెక్షన్‌ని తనిఖీ చేయండి.';

  @override
  String get relaySettingsCouldNotOpenBrowser =>
      'బ్రౌజర్‌ని తెరవడం సాధ్యపడలేదు';

  @override
  String get relaySettingsFailedToOpenLink => 'లింక్‌ని తెరవడంలో విఫలమైంది';

  @override
  String get relaySettingsExternalRelay => 'బాహ్య రిలే';

  @override
  String get relaySettingsNotConnected => 'కనెక్ట్ కాలేదు';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return 'డిస్‌కనెక్ట్ చేయబడింది$durationక్రితం';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countసబ్‌లు',
      one: '$countఉప',
    );
    return '$_temp0';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      countValue,
      locale: localeName,
      other: '$countఈవెంట్‌లు',
      one: '$countఈవెంట్',
    );
    return '$_temp0';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return '$durationక్రితం';
  }

  @override
  String get nostrSettingsIntro =>
      'Divine వికేంద్రీకృత ప్రచురణ కోసం Nostr ప్రోటోకాల్‌ను ఉపయోగిస్తుంది. మీ కంటెంట్ మీరు ఎంచుకున్న రిలేలలో నివసిస్తుంది మరియు మీ కీలు మీ గుర్తింపు.';

  @override
  String get nostrSettingsSectionNetwork => 'నెట్‌వర్క్';

  @override
  String get nostrSettingsSectionAccount => 'ఖాతా';

  @override
  String get nostrSettingsSectionDangerZone => 'డేంజర్ జోన్';

  @override
  String get nostrSettingsRelays => 'రిలేలు';

  @override
  String get nostrSettingsRelaysSubtitle =>
      'Nostr రిలే కనెక్షన్‌లను నిర్వహించండి';

  @override
  String get nostrSettingsRelayDiagnostics => 'రిలే డయాగ్నోస్టిక్స్';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle =>
      'డీబగ్ రిలే కనెక్టివిటీ మరియు నెట్‌వర్క్ సమస్యలు';

  @override
  String get nostrSettingsMediaServers => 'మీడియా సర్వర్లు';

  @override
  String get nostrSettingsMediaServersSubtitle =>
      'Blossom అప్‌లోడ్ సర్వర్‌లను కాన్ఫిగర్ చేయండి';

  @override
  String get settingsDeveloperOptions => 'డెవలపర్ ఎంపికలు';

  @override
  String get settingsDeveloperOptionsSubtitle =>
      'ఎన్విరాన్‌మెంట్ స్విచ్చర్ మరియు డీబగ్ సెట్టింగ్‌లు';

  @override
  String get nostrSettingsKeyManagement => 'కీ నిర్వహణ';

  @override
  String get nostrSettingsKeyManagementSubtitle =>
      'మీ Nostr కీలను ఎగుమతి చేయండి, బ్యాకప్ చేయండి మరియు పునరుద్ధరించండి';

  @override
  String get nostrSettingsClientAttribution => 'క్లయింట్ అట్రిబ్యూషన్';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      'మీరు ప్రచురించే ఈవెంట్‌లపై Divine క్లయింట్ ట్యాగ్‌ని చేర్చండి, తద్వారా ఇతర Nostr యాప్‌లు వాటిని సరిగ్గా ఆపాదించగలవు. అది లేకుండా, మా మోడరేటర్‌లు సమీక్షించినప్పుడు మీరు పంపే నివేదికలు తక్కువ బరువును కలిగి ఉంటాయి. అది లేకుండా మీరు సేవ్ చేసే జాబితాలు అన్వేషించండి విభాగంలో కనిపించవు.';

  @override
  String get nostrSettingsMoveAccount => 'మీ ఖాతాను తరలించండి';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'మీ ఆర్కైవ్‌ని డౌన్‌లోడ్ చేసుకోండి మరియు మీ పోస్ట్‌లు మరియు వీడియోలను మరొక రిలే లేదా మీడియా సర్వర్‌కి తరలించండి.';

  @override
  String get nostrSettingsRemoveKeys => 'ఈ పరికరం నుండి ఈ ఖాతాను తీసివేయండి';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'ఈ పరికరం నుండి ఈ ఖాతా యొక్క స్థానిక లాగిన్‌ని తీసివేయండి. మీ స్థానిక చిత్తుప్రతులు మరియు క్లిప్‌లు ఈ ఖాతా కోసం సేవ్ చేయబడతాయి.';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'ఈ పరికరం నుండి ఈ ఖాతాను తీసివేయడం సాధ్యపడలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get nostrSettingsDeleteAccount => 'ఖాతా మరియు డేటాను తొలగించండి';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'మీ కంటెంట్ కోసం తొలగింపు అభ్యర్థనలను పంపుతుంది మరియు ఈ పరికరంలో మిమ్మల్ని సైన్ అవుట్ చేస్తుంది. రిలేలు, క్లయింట్లు, శోధన సూచికలు మరియు ఇతర సైన్ ఇన్ చేసిన పరికరాలు కాపీలను ఉంచవచ్చు.';

  @override
  String get relayDiagnosticTitle => 'రిలే డయాగ్నోస్టిక్స్';

  @override
  String get relayDiagnosticRefreshTooltip =>
      'డయాగ్నోస్టిక్‌లను రిఫ్రెష్ చేయండి';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return 'చివరి రిఫ్రెష్: $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'రిలే స్థితి';

  @override
  String get relayDiagnosticInitialized => 'ప్రారంభించబడింది';

  @override
  String get relayDiagnosticReady => 'సిద్ధంగా ఉంది';

  @override
  String get relayDiagnosticNotInitialized => 'ప్రారంభించబడలేదు';

  @override
  String get relayDiagnosticDatabaseEvents => 'డేటాబేస్ ఈవెంట్‌లు';

  @override
  String get relayDiagnosticActiveSubscriptions =>
      'యాక్టివ్ సబ్‌స్క్రిప్షన్‌లు';

  @override
  String get relayDiagnosticExternalRelays => 'బాహ్య రిలేలు';

  @override
  String get relayDiagnosticConfigured => 'కాన్ఫిగర్ చేయబడింది';

  @override
  String relayDiagnosticRelayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countరిలేలు',
      one: '$countరిలే',
    );
    return '$_temp0';
  }

  @override
  String get relayDiagnosticConnectedLabel => 'కనెక్ట్ చేయబడింది';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => 'వీడియో ఈవెంట్‌లు';

  @override
  String get relayDiagnosticHomeFeed => 'హోమ్ ఫీడ్';

  @override
  String relayDiagnosticVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countవీడియోలు',
      one: '$countవీడియో',
    );
    return '$_temp0';
  }

  @override
  String get relayDiagnosticDiscovery => 'డిస్కవరీ';

  @override
  String get relayDiagnosticLoading => 'లోడ్ అవుతోంది';

  @override
  String get relayDiagnosticYes => 'అవును';

  @override
  String get relayDiagnosticNo => 'నం';

  @override
  String get relayDiagnosticTestDirectQuery =>
      'ప్రత్యక్ష ప్రశ్నను పరీక్షించండి';

  @override
  String get relayDiagnosticNetworkConnectivity => 'నెట్‌వర్క్ కనెక్టివిటీ';

  @override
  String get relayDiagnosticRunNetworkTest => 'నెట్‌వర్క్ పరీక్షను అమలు చేయండి';

  @override
  String get relayDiagnosticBlossomServer => 'Blossom సర్వర్';

  @override
  String get relayDiagnosticTestAllEndpoints =>
      'అన్ని ఎండ్ పాయింట్లను పరీక్షించండి';

  @override
  String get relayDiagnosticStatus => 'స్థితి';

  @override
  String get relayDiagnosticUrl => 'URL';

  @override
  String get relayDiagnosticError => 'లోపం';

  @override
  String get relayDiagnosticFunnelCakeApi => 'FunnelCake API';

  @override
  String get relayDiagnosticBaseUrl => 'బేస్ URL';

  @override
  String get relayDiagnosticSummary => 'సారాంశం';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCountసరే (సగటు ${avgMs}ms)';
  }

  @override
  String get relayDiagnosticRetestAll => 'అన్నింటినీ మళ్లీ పరీక్షించండి';

  @override
  String get relayDiagnosticRetrying => 'మళ్లీ ప్రయత్నిస్తోంది...';

  @override
  String get relayDiagnosticRetryConnection =>
      'కనెక్షన్‌ని మళ్లీ ప్రయత్నించండి';

  @override
  String get relayDiagnosticTroubleshooting => 'ట్రబుల్షూటింగ్';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• గ్రీన్ స్టేటస్ = కనెక్ట్ చేయబడింది మరియు పని చేస్తోంది\n• రెడ్ స్టేటస్ = కనెక్షన్ విఫలమైంది\n• నెట్‌వర్క్ పరీక్ష విఫలమైతే, ఇంటర్నెట్ కనెక్షన్‌ని తనిఖీ చేయండి\n• రిలేలు కాన్ఫిగర్ చేయబడి ఉంటే కానీ కనెక్ట్ కానట్లయితే, ఈ స్క్రీన్‌ని డీబగ్ చేయడం కోసం \"కనెక్షన్‌ని మళ్లీ ప్రయత్నించండి\"\nని ట్యాప్ చేయండి';

  @override
  String get relayDiagnosticAllEndpointsHealthy =>
      'అన్ని REST ముగింపు పాయింట్‌లు ఆరోగ్యంగా ఉన్నాయి!';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      'కొన్ని REST ముగింపు పాయింట్‌లు విఫలమయ్యాయి - ఎగువన వివరాలను చూడండి';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'కనుగొనబడింది \nడేటాబేస్‌లో $countవీడియో ఈవెంట్‌లు',
      one: 'కనుగొనబడింది \nడేటాబేస్‌లో $countవీడియో ఈవెంట్',
    );
    return '$_temp0';
  }

  @override
  String get relayDiagnosticQueryFailed =>
      'ప్రశ్న విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'దీనికి కనెక్ట్ చేయబడింది $countరిలేలు!',
      one: 'దీనికి కనెక్ట్ చేయబడింది $countరిలే!',
    );
    return '$_temp0';
  }

  @override
  String get relayDiagnosticFailedToConnect =>
      'ఏ రిలేలకు కనెక్ట్ చేయడంలో విఫలమైంది';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      'కనెక్షన్ పునఃప్రయత్నం విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get relayDiagnosticConnectedAuthenticated =>
      'కనెక్ట్ చేయబడింది & ప్రామాణీకరించబడింది';

  @override
  String get relayDiagnosticConnectedOnly => 'కనెక్ట్ చేయబడింది';

  @override
  String get relayDiagnosticNotConnected => 'కనెక్ట్ కాలేదు';

  @override
  String get relayDiagnosticNoRelaysConfigured =>
      'ఏ రిలేలు కాన్ఫిగర్ చేయబడలేదు';

  @override
  String get relayDiagnosticFailed => 'విఫలమైంది';

  @override
  String get notificationSettingsTitle => 'నోటిఫికేషన్‌లు';

  @override
  String get notificationSettingsResetTooltip => 'డిఫాల్ట్‌లకు రీసెట్ చేయండి';

  @override
  String get notificationSettingsDelivery => 'డెలివరీ';

  @override
  String get notificationSettingsDeliveryInstant => 'వెంటనే';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      'ప్రతి నోటిఫికేషన్, జరిగిన క్షణంలోనే';

  @override
  String get notificationSettingsDeliverySummarized => 'సారాంశం';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      'తక్కువ నోటిఫికేషన్‌లు: ఇష్టాలు, రీపోస్ట్‌లను కలిపి పంపుతాం, రాత్రి నిశ్శబ్దంగా ఉంటాం';

  @override
  String get notificationSettingsTypes => 'నోటిఫికేషన్ రకాలు';

  @override
  String get notificationSettingsLikes => 'ఇష్టాలు';

  @override
  String get notificationSettingsLikesSubtitle =>
      'ఎవరైనా మీ వీడియోలను లైక్ చేసినప్పుడు';

  @override
  String get notificationSettingsComments => 'వ్యాఖ్యలు';

  @override
  String get notificationSettingsCommentsSubtitle =>
      'ఎవరైనా మీ వీడియోలపై వ్యాఖ్యానించినప్పుడు';

  @override
  String get notificationSettingsFollows => 'అనుసరిస్తుంది';

  @override
  String get notificationSettingsFollowsSubtitle =>
      'ఎవరైనా మిమ్మల్ని అనుసరించినప్పుడు';

  @override
  String get notificationSettingsMentions => 'ప్రస్తావనలు';

  @override
  String get notificationSettingsMentionsSubtitle =>
      'మీరు ప్రస్తావించబడినప్పుడు';

  @override
  String get notificationSettingsReposts => 'రీపోస్ట్‌లు';

  @override
  String get notificationSettingsRepostsSubtitle =>
      'ఎవరైనా మీ వీడియోలను రీపోస్ట్ చేసినప్పుడు';

  @override
  String get notificationSettingsNewPosts => 'కొత్త తీగలు';

  @override
  String get notificationSettingsNewPostsSubtitle =>
      'ఎవరైనా మీరు పోస్ట్‌లను చూస్తున్నప్పుడు';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle =>
      'కొత్త పోస్ట్ యాక్టివిటీని లాక్ స్క్రీన్‌పై చూపించండి';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      'మీ పోస్ట్ మొదటి గంటలో వీక్షణలు, లైక్‌లు మరియు కామెంట్‌లు';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'iPhone సెట్టింగ్‌లలో Divine కోసం Live Activities ఆఫ్‌లో ఉన్నాయి';

  @override
  String get notificationSettingsActions => 'చర్యలు';

  @override
  String get notificationSettingsMarkAllAsRead =>
      'అన్నింటినీ చదివినట్లుగా గుర్తించండి';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle =>
      'అన్ని నోటిఫికేషన్‌లను చదివినట్లుగా మార్క్ చేయండి';

  @override
  String get notificationSettingsAllMarkedAsRead =>
      'అన్ని నోటిఫికేషన్‌లు చదివినట్లు గుర్తు పెట్టబడ్డాయి';

  @override
  String get notificationSettingsMarkAllAsReadFailed =>
      'అన్నింటినీ చదివినట్లు గుర్తించడంలో విఫలమైంది';

  @override
  String get notificationSettingsResetToDefaults =>
      'సెట్టింగ్‌లు డిఫాల్ట్‌లకు రీసెట్ చేయబడ్డాయి';

  @override
  String get notificationSettingsAbout => 'నోటిఫికేషన్‌ల గురించి';

  @override
  String get notificationSettingsAboutDescription =>
      'నోటిఫికేషన్‌లు Nostr ప్రోటోకాల్ ద్వారా అందించబడతాయి. నిజ-సమయ నవీకరణలు Nostr రిలేలకు మీ కనెక్షన్‌పై ఆధారపడి ఉంటాయి. కొన్ని నోటిఫికేషన్‌లు ఆలస్యం కావచ్చు.';

  @override
  String get safetySettingsShowDivineHostedOnly =>
      'Divine-హోస్ట్ చేసిన వీడియోలను మాత్రమే చూపు';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      'ఇతర మీడియా హోస్ట్‌ల నుండి అందించబడిన వీడియోలను దాచండి';

  @override
  String get safetySettingsModeration => 'మోడరేషన్';

  @override
  String get safetySettingsBlockedUsers => 'బ్లాక్ చేయబడిన వినియోగదారులు';

  @override
  String get safetySettingsAgeVerification => 'వయస్సు ధృవీకరణ';

  @override
  String get safetySettingsAgeConfirmation =>
      'నాకు 18 సంవత్సరాలు లేదా అంతకంటే ఎక్కువ వయస్సు ఉందని నేను ధృవీకరిస్తున్నాను';

  @override
  String get safetySettingsAgeRequired =>
      'పెద్దల కంటెంట్‌ని వీక్షించడానికి అవసరం';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'మద్యం, పొగాకు, మాదకద్రవ్యాలు, అసభ్య పదజాలం, జూదానికి సంబంధించిన ఫిల్టర్‌లను అన్‌లాక్ చేస్తుంది. NSFW కంటెంట్ సెట్టింగ్‌లు divine.video లో నిర్వహించబడతాయి.';

  @override
  String get safetySettingsAgeLockedForMinor => 'మీ ఖాతా కోసం లాక్ చేయబడింది';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'మీ ఖాతా ఇంకా నిర్ధారించబడలేదు, కాబట్టి ఈ సెట్టింగ్ నిలిపివేయబడింది.';

  @override
  String get safetySettingsAgeCheckTryAgain => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get safetySettingsAgeCheckInProgress => 'తనిఖీ చేస్తోంది...';

  @override
  String get safetySettingsAgeCheckFailed =>
      'ప్రస్తుతం మీ ఖాతాను తనిఖీ చేయడం సాధ్యపడలేదు. కాసేపటి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle =>
      'అధికారిక మోడరేషన్ సేవ (డిఫాల్ట్‌గా ఆన్)';

  @override
  String get safetySettingsPeopleIFollow => 'నేను అనుసరించే వ్యక్తులు';

  @override
  String get safetySettingsPeopleIFollowSubtitle =>
      'మీరు అనుసరించే వ్యక్తుల నుండి లేబుల్‌లకు సభ్యత్వం పొందండి';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler => 'కస్టమ్ లేబులర్‌ని జోడించండి';

  @override
  String get safetySettingsAddCustomLabelerHint => 'npub నమోదు చేయండి...';

  @override
  String get safetySettingsAddCustomLabelerListTitle =>
      'అనుకూల లేబులర్‌ని జోడించండి';

  @override
  String get safetySettingsRemoveLabeler => 'లేబులర్‌ను తీసివేయండి';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle =>
      'npub చిరునామాను నమోదు చేయండి';

  @override
  String get safetySettingsNoBlockedUsers =>
      'బ్లాక్ చేయబడిన వినియోగదారులు లేరు';

  @override
  String get safetySettingsUnblock => 'అన్‌బ్లాక్ చేయండి';

  @override
  String get safetySettingsUserUnblocked => 'వినియోగదారు అన్‌బ్లాక్ చేయబడ్డారు';

  @override
  String get safetySettingsCancel => 'రద్దు';

  @override
  String get safetySettingsAdd => 'జోడించండి';

  @override
  String get analyticsTitle => 'క్రియేటర్ అనలిటిక్స్';

  @override
  String get analyticsDiagnosticsTooltip => 'డయాగ్నోస్టిక్స్';

  @override
  String get analyticsDiagnosticsSemanticLabel =>
      'డయాగ్నస్టిక్‌లను టోగుల్ చేయండి';

  @override
  String get analyticsRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get analyticsUnableToLoad => 'విశ్లేషణలను లోడ్ చేయడం సాధ్యపడలేదు.';

  @override
  String get analyticsServerUnavailable =>
      'క్రియేటర్ అనలిటిక్స్ సర్వర్ సమస్యను ఎదుర్కొంటోంది. దయచేసి ఒక క్షణంలో మళ్లీ ప్రయత్నించండి.';

  @override
  String get analyticsConnectionIssue =>
      'క్రియేటర్ అనలిటిక్స్ కనెక్ట్ కాలేదు. మీ కనెక్షన్‌ని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get analyticsSignInRequired =>
      'సృష్టికర్త విశ్లేషణలను వీక్షించడానికి సైన్ ఇన్ చేయండి.';

  @override
  String get analyticsViewDataUnavailable =>
      'ఈ పోస్ట్‌ల కోసం రిలే నుండి వీక్షణలు ప్రస్తుతం అందుబాటులో లేవు. లైక్/కామెంట్/రీపోస్ట్ మెట్రిక్‌లు ఇప్పటికీ ఖచ్చితమైనవి.';

  @override
  String get analyticsViewDataTitle => 'డేటాను వీక్షించండి';

  @override
  String get analyticsOlderVideosMissing =>
      'ఇక్కడ మీ కొత్త వీడియోలు మాత్రమే లెక్కించబడ్డాయి. పాతవి లోడ్ కాలేదు.';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return 'నవీకరించబడింది $time• అందుబాటులో ఉన్నప్పుడు ఫన్నెల్‌కేక్ నుండి స్కోర్‌లు ఇష్టాలు, వ్యాఖ్యలు, రీపోస్ట్‌లు మరియు వీక్షణలు/లూప్‌లను ఉపయోగిస్తాయి.';
  }

  @override
  String get analyticsVideos => 'వీడియోలు';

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
  String get analyticsViews => 'వీక్షణలు';

  @override
  String get analyticsUniqueViewers => 'ప్రత్యేక వీక్షకులు';

  @override
  String get analyticsInteractions => 'పరస్పర చర్యలు';

  @override
  String get analyticsEngagement => 'నిశ్చితార్థం';

  @override
  String get analyticsFollowers => 'అనుచరులు';

  @override
  String get analyticsAvgPerPost => 'సగటు/పోస్ట్';

  @override
  String get analyticsInteractionMix => 'ఇంటరాక్షన్ మిక్స్';

  @override
  String get analyticsLikes => 'ఇష్టాలు';

  @override
  String get analyticsComments => 'వ్యాఖ్యలు';

  @override
  String get analyticsReposts => 'రీపోస్ట్‌లు';

  @override
  String get analyticsPerformanceHighlights => 'పనితీరు ముఖ్యాంశాలు';

  @override
  String get analyticsMostViewed => 'ఎక్కువగా వీక్షించారు';

  @override
  String get analyticsMostDiscussed => 'ఎక్కువగా చర్చించబడింది';

  @override
  String get analyticsMostReposted => 'చాలా రీపోస్ట్ చేయబడింది';

  @override
  String get analyticsNoVideosYet => 'ఇంకా వీడియోలు లేవు';

  @override
  String get analyticsViewDataUnavailableShort => 'డేటా అందుబాటులో లేదు';

  @override
  String analyticsViewsCount(int countValue, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      countValue,
      locale: localeName,
      other: '$countవీక్షణలు',
      one: '$countవీక్షణ',
    );
    return '$_temp0';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      countValue,
      locale: localeName,
      other: '$countవ్యాఖ్యలు',
      one: '$countవ్యాఖ్య',
    );
    return '$_temp0';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      countValue,
      locale: localeName,
      other: '$countరీపోస్ట్‌లు',
      one: '$countరీపోస్ట్',
    );
    return '$_temp0';
  }

  @override
  String get analyticsTopContent => 'అగ్ర కంటెంట్';

  @override
  String get analyticsPublishPrompt =>
      'ర్యాంకింగ్‌లను చూడటానికి కొన్ని వీడియోలను ప్రచురించండి.';

  @override
  String get analyticsYourSounds => 'మీ సౌండ్స్';

  @override
  String get analyticsYourSoundsExplainer =>
      'మీ ప్రతి సౌండ్‌ను ఉపయోగించిన వీడియోలు, మొత్తం కాలానికి. ఎక్కువగా ఉపయోగించినవి ముందు.';

  @override
  String get analyticsYourSoundsEmpty =>
      'ఇంకా సౌండ్స్ లేవు. ఒకటి అప్‌లోడ్ చేయండి లేదా మీ ఆడియోను తిరిగి ఉపయోగించడానికి అందుబాటులో ఉంచండి, ఆపై అది ఎంత దూరం వెళ్తుందో చూడండి.';

  @override
  String get analyticsEngagementRateExplainer =>
      'కుడివైపు % = ఎంగేజ్‌మెంట్ రేటు (ఇంటరాక్షన్‌లు వీక్షణల ద్వారా విభజించబడ్డాయి).';

  @override
  String get analyticsEngagementRateNoViews =>
      'ఎంగేజ్‌మెంట్ రేటుకు డేటాను వీక్షించడం అవసరం; వీక్షణలు అందుబాటులోకి వచ్చే వరకు విలువలు N/Aగా చూపబడతాయి.';

  @override
  String get analyticsEngagementLabel => 'నిశ్చితార్థం';

  @override
  String get analyticsViewsUnavailable => 'వీక్షణలు అందుబాటులో లేవు';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      countValue,
      locale: localeName,
      other: '$countపరస్పర చర్యలు',
      one: '$countపరస్పర చర్య',
    );
    return '$_temp0';
  }

  @override
  String get analyticsPostAnalytics => 'పోస్ట్ ఎనలిటిక్స్';

  @override
  String get analyticsOpenPost => 'ఓపెన్ పోస్ట్';

  @override
  String get analyticsStatsOnTheirWay => 'గణాంకాలు త్వరలో వస్తాయి';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'ఇంకా వీక్షణలు లేవు · $minutes నిమిషాలుగా లైవ్‌లో ఉంది',
      one: 'ఇంకా వీక్షణలు లేవు · $minutes నిమిషంగా లైవ్‌లో ఉంది',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats => 'ఈ పోస్ట్‌కు గణాంకాలు కనుగొనలేకపోయాము';

  @override
  String get analyticsViewPost => 'పోస్ట్ చూడండి';

  @override
  String get analyticsStopLiveActivity => 'లాక్ స్క్రీన్ యాక్టివిటీని ఆపండి';

  @override
  String get analyticsRecentDailyInteractions =>
      'ఇటీవలి రోజువారీ పరస్పర చర్యలు';

  @override
  String get analyticsNoActivityYet => 'ఈ పరిధిలో ఇంకా కార్యాచరణ లేదు.';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'పరస్పర చర్యలు = లైక్‌లు + కామెంట్‌లు + పోస్ట్ తేదీ వారీగా రీపోస్ట్‌లు.';

  @override
  String get analyticsDailyBarExplainer =>
      'బార్ పొడవు ఈ విండోలో మీ అత్యధిక రోజుకు సంబంధించి ఉంటుంది.';

  @override
  String get analyticsAudienceSnapshot => 'ప్రేక్షకుల స్నాప్‌షాట్';

  @override
  String analyticsFollowersCount(String count) {
    return 'అనుచరులు: $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return 'క్రిందివి: $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'ఫన్నెల్‌కేక్ ఆడియన్స్ అనలిటిక్స్ ఎండ్ పాయింట్‌లను జోడిస్తుంది కాబట్టి ప్రేక్షకుల మూలం/భూగోళం/సమయం బ్రేక్‌డౌన్‌లు జనాదరణ పొందుతాయి.';

  @override
  String get analyticsSocialCountsInfoLabel => 'మీ అనుచరుల సంఖ్య గురించి';

  @override
  String get analyticsSocialCountsInfoTitle => 'మీ అనుచరుల సంఖ్య గురించి';

  @override
  String get analyticsFollowerCountsBody =>
      'మీ అనుచరుల సంఖ్య Divineలో మిమ్మల్ని అనుసరించే వ్యక్తుల సంఖ్యను చూపిస్తుంది.';

  @override
  String get analyticsSocialCountsLearnMore => 'మరింత తెలుసుకోండి';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return 'ఇక్కడ మరింత తెలుసుకోండి $url';
  }

  @override
  String get analyticsRetention => 'నిలుపుదల';

  @override
  String get analyticsRetentionWithViews =>
      'ఫన్నెల్‌కేక్ నుండి సెకనుకు/బకెట్‌కు రిటెన్షన్ వచ్చిన తర్వాత రిటెన్షన్ కర్వ్ మరియు వాచ్-టైమ్ బ్రేక్‌డౌన్ కనిపిస్తుంది.';

  @override
  String get analyticsRetentionWithoutViews =>
      'Funnelcake ద్వారా వీక్షణ+వాచ్-టైమ్ అనలిటిక్స్ తిరిగి వచ్చే వరకు రిటెన్షన్ డేటా అందుబాటులో ఉండదు.';

  @override
  String get analyticsDiagnostics => 'డయాగ్నోస్టిక్స్';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return 'మొత్తం వీడియోలు: $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return 'వీక్షణలతో: $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return 'వీక్షణలు లేవు: $count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return 'హైడ్రేటెడ్ (బల్క్): $count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return 'హైడ్రేటెడ్ (/వీక్షణలు): $count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return 'మూలాలు: $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return 'విఫలమైన మూలాలు: $sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => 'ఫిక్చర్ డేటాను ఉపయోగించండి';

  @override
  String get analyticsNa => 'N/A';

  @override
  String get authCreateNewAccount => 'కొత్త Divine ఖాతాను సృష్టించండి';

  @override
  String get authCreateNewAccountShort => 'కొత్త ఖాతాను సృష్టించండి';

  @override
  String get authSignInDifferentAccount =>
      'ఇప్పటికే ఉన్న ఖాతాతో సైన్ ఇన్ చేయండి';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'ఈ కీ ఇప్పటికే ఒక Divine ఖాతాకు లింక్ అయింది. దాన్ని పునరుద్ధరించడానికి మీ ఈమెయిల్‌తో సైన్ ఇన్ చేయండి.';

  @override
  String get authUseAnotherAccount => 'మరొక ఖాతాను ఉపయోగించండి';

  @override
  String authContinueAs(String displayName) {
    return 'ఇలా కొనసాగించండి $displayName';
  }

  @override
  String get authRecoveryDraftsOwner =>
      'ఈ ఖాతా కోసం మీ చిత్తుప్రతులు మరియు క్లిప్‌లు సేవ్ చేయబడ్డాయి';

  @override
  String get authRecoveryOtherAccountWarning =>
      'ఇక్కడ సైన్ ఇన్ చేయడం వల్ల ఆ చిత్తుప్రతులు మరియు క్లిప్‌లు దాచబడతాయి';

  @override
  String get authWatchClassicsAsGuest => 'అతిథిగా క్లాసిక్స్ చూడండి';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => 'సేవా నిబంధనలు';

  @override
  String get authPrivacyPolicy => 'గోప్యతా విధానం';

  @override
  String get authTermsAnd => ', మరియు ';

  @override
  String get authSafetyStandards => 'భద్రతా ప్రమాణాలు';

  @override
  String get authAmberNotInstalled => 'అంబర్ యాప్ ఇన్‌స్టాల్ చేయబడలేదు';

  @override
  String get authAmberConnectionFailed => 'Amberతో కనెక్ట్ చేయడంలో విఫలమైంది';

  @override
  String get authPasswordResetSent =>
      'ఆ ఇమెయిల్‌తో ఖాతా ఉన్నట్లయితే, పాస్‌వర్డ్ రీసెట్ లింక్ పంపబడింది.';

  @override
  String get authSignInTitle => 'సైన్ ఇన్ చేయండి';

  @override
  String get authEmailLabel => 'ఇమెయిల్';

  @override
  String get authPasswordLabel => 'పాస్‌వర్డ్';

  @override
  String get authConfirmPasswordLabel => 'పాస్‌వర్డ్‌ను నిర్ధారించండి';

  @override
  String get authEmailRequired => 'ఇమెయిల్ అవసరం';

  @override
  String get authEmailInvalid =>
      'దయచేసి చెల్లుబాటు అయ్యే ఇమెయిల్‌ను నమోదు చేయండి';

  @override
  String get authPasswordRequired => 'పాస్‌వర్డ్ అవసరం';

  @override
  String get authConfirmPasswordRequired =>
      'దయచేసి మీ పాస్‌వర్డ్‌ను నిర్ధారించండి';

  @override
  String get authPasswordsDoNotMatch => 'పాస్‌వర్డ్‌లు సరిపోలడం లేదు';

  @override
  String get authForgotPassword => 'పాస్‌వర్డ్ మర్చిపోయారా?';

  @override
  String get authImportNostrKey => 'దిగుమతి Nostr కీ';

  @override
  String get authConnectSignerApp => 'సంతకం చేసే యాప్‌తో కనెక్ట్ అవ్వండి';

  @override
  String get authSignInWithAmber => 'అంబర్‌తో సైన్ ఇన్ చేయండి';

  @override
  String get authSignInWithBrowserExtension =>
      'బ్రౌజర్ పొడిగింపుతో సైన్ ఇన్ చేయండి';

  @override
  String get authNip07ConnectionFailed =>
      'మీ బ్రౌజర్ పొడిగింపుకు కనెక్ట్ చేయడం సాధ్యపడలేదు.';

  @override
  String get authNip07ExtensionNotFound =>
      'బ్రౌజర్ పొడిగింపు కనుగొనబడలేదు. Alby, nos2x లేదా మరొక NIP-07 అనుకూల పొడిగింపును ఇన్‌స్టాల్ చేయండి.';

  @override
  String get authSignInOptionsTitle => 'సైన్-ఇన్ ఎంపికలు';

  @override
  String get authInfoEmailPasswordTitle => 'ఇమెయిల్ & పాస్‌వర్డ్';

  @override
  String get authInfoEmailPasswordDescription =>
      'మీ Divine ఖాతాతో సైన్ ఇన్ చేయండి. మీరు ఇమెయిల్ మరియు పాస్‌వర్డ్‌తో నమోదు చేసుకున్నట్లయితే, వాటిని ఇక్కడ ఉపయోగించండి.';

  @override
  String get authInfoImportNostrKeyDescription =>
      'ఇప్పటికే Nostr గుర్తింపు ఉందా? మరొక క్లయింట్ నుండి మీ nsec ప్రైవేట్ కీని దిగుమతి చేయండి.';

  @override
  String get authInfoSignerAppTitle => 'సైనర్ యాప్';

  @override
  String get authInfoSignerAppDescription =>
      'మెరుగైన కీ భద్రత కోసం nsecBunker వంటి NIP-46 అనుకూల రిమోట్ సైనర్‌ని ఉపయోగించి కనెక్ట్ చేయండి.';

  @override
  String get authInfoAmberTitle => 'అంబర్';

  @override
  String get authInfoAmberDescription =>
      'మీ Nostr కీలను సురక్షితంగా నిర్వహించడానికి Androidలో అంబర్ సైనర్ యాప్‌ని ఉపయోగించండి.';

  @override
  String get authInfoBrowserExtensionTitle => 'బ్రౌజర్ పొడిగింపు';

  @override
  String get authInfoBrowserExtensionDescription =>
      'Alby లేదా nos2x వంటి NIP-07 బ్రౌజర్ పొడిగింపుతో సైన్ ఇన్ చేయండి. మీ కీలు పొడిగింపులో ఉంటాయి - Divine వాటిని ఎప్పటికీ చూడవు.';

  @override
  String get authSignInErrorInvalidCredentials =>
      'తప్పు ఇమెయిల్ లేదా పాస్‌వర్డ్. మరొకసారి ప్రయత్నించండి.';

  @override
  String get authSignInErrorEmailNotVerified =>
      'సైన్ ఇన్ చేయడానికి ముందు మీ ఇమెయిల్‌ను ధృవీకరించండి — లింక్ కోసం మీ ఇన్‌బాక్స్‌ని తనిఖీ చేయండి.';

  @override
  String get authSignInErrorInvalidEmail =>
      'అది చెల్లుబాటు అయ్యే ఇమెయిల్ చిరునామాలా కనిపించడం లేదు.';

  @override
  String get authSignInErrorNetwork =>
      'సర్వర్‌ని చేరుకోలేకపోయింది. మీ కనెక్షన్‌ని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get authSignInErrorGeneric =>
      'ఏదో తప్పు జరిగింది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get authContinueWithApple => 'Appleతో కొనసాగండి';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple => 'Google లేదా Appleతో కొనసాగండి';

  @override
  String get authContinueWithGoogle => 'Googleతో కొనసాగండి';

  @override
  String get authContinueWithNostr => 'Nostrతో కొనసాగండి';

  @override
  String get authSocialSignInUnavailable =>
      'ఈ సైన్ ఇన్ ఎంపిక ఈ పరికరంలో అందుబాటులో లేదు.';

  @override
  String get authSocialMailboxCodeTitle => 'మీ ఇమెయిల్‌ను చూడండి';

  @override
  String get authSocialMailboxCodeBody =>
      'ఈ చిరునామా మీదేనని నిర్ధారించడానికి మేము ఇప్పుడే మీకు ఒక కోడ్ పంపాము. సైన్ ఇన్ పూర్తి చేయడానికి దాన్ని నమోదు చేయండి. ఇది 5 నిమిషాలు చెల్లుతుంది.';

  @override
  String get authSocialMailboxCodeLabel => 'కోడ్';

  @override
  String get authSocialMailboxCodeSubmit => 'కొనసాగించండి';

  @override
  String get authSocialMailboxCodeInvalid =>
      'ఆ కోడ్ పని చేయలేదు లేదా గడువు ముగిసింది. దాన్ని తనిఖీ చేయండి, లేదా వెనక్కి వెళ్లి మళ్లీ ప్రారంభించండి.';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'ఈ ఇమెయిల్‌తో ఇప్పటికే Divine ఖాతా ఉంది. మీ ఇమెయిల్ మరియు పాస్‌వర్డ్‌తో సైన్ ఇన్ చేయండి.';

  @override
  String get authSocialSignInEmailMissing =>
      'మీ ఖాతాను సెటప్ చేయడానికి మాకు మీ ఇమెయిల్ అవసరం. సైన్ ఇన్ చేసేటప్పుడు దాన్ని షేర్ చేయండి, లేదా ఇమెయిల్ మరియు పాస్‌వర్డ్ ఉపయోగించండి.';

  @override
  String get authSocialSignInEmailNotVerified =>
      'ఈ ఇమెయిల్ ఇంకా ధృవీకరించబడలేదు. ముందుగా Google లేదా Appleలో దాన్ని ధృవీకరించి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get authSignInOptionsHintPrefix =>
      'మీరు చివరిసారి ఎలా పొందారో ఖచ్చితంగా తెలియదా? ';

  @override
  String get authSignInOptionsHintCta => 'ప్రతి సైన్-ఇన్ ఎంపికను చూడండి';

  @override
  String get authCreateAccountTitle => 'ఖాతాను సృష్టించండి';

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
  String get authContinueWithEmail => 'ఇమెయిల్‌తో కొనసాగండి';

  @override
  String get authSkipConfirmTitle => 'ఖాతాకు బ్యాకప్ లేదు';

  @override
  String get authSkipConfirmRecommendEmail =>
      'ఈ పరికరాన్ని పోగొట్టుకున్నా, యాప్ లేదా బ్రౌజర్ డేటాను తొలగించినా మీ ఖాతాను మళ్లీ యాక్సెస్ చేయలేకపోవచ్చు.';

  @override
  String get authRecoveryReminder =>
      'ఈ పరికరాన్ని ఉపయోగించగలిగినప్పుడే సెట్టింగ్‌లలో ఇమెయిల్, పాస్‌వర్డ్ జోడించవచ్చు.';

  @override
  String get authAddEmailPassword => 'ఇమెయిల్ & పాస్‌వర్డ్‌ని జోడించండి';

  @override
  String get authUseThisDeviceOnly => 'ఈ పరికరాన్ని మాత్రమే ఉపయోగించండి';

  @override
  String get authCompleteRegistration => 'మీ రిజిస్ట్రేషన్‌ను పూర్తి చేయండి';

  @override
  String get authVerifying => 'ధృవీకరిస్తోంది...';

  @override
  String get authVerificationLinkSent => 'మేము వీరికి ధృవీకరణ లింక్‌ని పంపాము:';

  @override
  String get authClickVerificationLink =>
      'దయచేసి మీ నమోదును పూర్తి చేయడానికి మీ ఇమెయిల్‌లోని లింక్‌ను క్లిక్ చేయండి.';

  @override
  String get authPleaseWaitVerifying =>
      'దయచేసి మేము మీ ఇమెయిల్‌ని ధృవీకరించే వరకు వేచి ఉండండి...';

  @override
  String get authWaitingForVerification => 'ధృవీకరణ కోసం వేచి ఉంది';

  @override
  String get authOpenEmailApp => 'ఇమెయిల్ యాప్‌ను తెరవండి';

  @override
  String get authVerificationPinPrompt =>
      'లేదా మీ ఇమెయిల్ నుండి 6-అంకెల కోడ్‌ను నమోదు చేయండి';

  @override
  String get authVerificationPinFieldLabel => '6-అంకెల కోడ్';

  @override
  String get authVerificationPinSubmit => 'కోడ్‌ని ధృవీకరించండి';

  @override
  String get authVerificationResendPrompt => 'అది అర్థం కాలేదా?';

  @override
  String get authVerificationResend => 'మళ్లీ పంపండి';

  @override
  String authVerificationResendCooldown(String time) {
    return 'మళ్లీ పంపండి $time';
  }

  @override
  String get authVerificationResendFailed =>
      'మేము ఇమెయిల్‌ను మళ్లీ పంపలేకపోయాము. మళ్లీ ప్రయత్నించండి.';

  @override
  String get authVerificationResendExpired =>
      'ఆ సైన్అప్ గడువు ముగిసింది. తాజా కోడ్‌ని పొందడానికి మళ్లీ ప్రారంభించండి.';

  @override
  String get authVerificationResendUnavailable =>
      'మళ్లీ పంపడం ప్రస్తుతం అందుబాటులో లేదు. మేము ఇప్పటికే మీకు పంపిన ఇమెయిల్ నుండి 6-అంకెల కోడ్‌ని ఉపయోగించండి.';

  @override
  String get authVerificationPollingStopped =>
      'మేము మీ కోసం తనిఖీ చేయడం ఆపివేసాము. సైన్ ఇన్ చేయడం పూర్తి చేయడానికి మీ ఇమెయిల్ నుండి 6-అంకెల కోడ్‌ను నమోదు చేయండి.';

  @override
  String get authWelcomeToDivine => 'Divineకి స్వాగతం!';

  @override
  String get authEmailVerified => 'మీ ఇమెయిల్ ధృవీకరించబడింది.';

  @override
  String get authSigningYouIn => 'మిమ్మల్ని సైన్ ఇన్ చేస్తున్నాను';

  @override
  String get authErrorTitle => 'అయ్యో.';

  @override
  String get authVerificationFailed =>
      'మేము మీ ఇమెయిల్‌ని ధృవీకరించడంలో విఫలమయ్యాము.\nదయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get authStartOver => 'మళ్లీ ప్రారంభించండి';

  @override
  String get authEmailVerifiedLogin =>
      'ఇమెయిల్ ధృవీకరించబడింది! దయచేసి కొనసాగించడానికి లాగిన్ చేయండి.';

  @override
  String get authVerificationLinkExpired => 'ఈ ధృవీకరణ లింక్ ఇకపై చెల్లదు.';

  @override
  String get authVerificationConnectionError =>
      'ఇమెయిల్‌ని ధృవీకరించడం సాధ్యం కాలేదు. దయచేసి మీ కనెక్షన్‌ని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get authTryAgain => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get authContactSupport => 'మద్దతును సంప్రదించండి';

  @override
  String authCouldNotOpenEmail(String email) {
    return 'తెరవడం సాధ్యపడలేదు $email';
  }

  @override
  String get authGeneratingConnection => 'కనెక్షన్‌ని రూపొందిస్తోంది...';

  @override
  String get authConnectedAuthenticating =>
      'కనెక్ట్ చేయబడింది! ప్రమాణీకరిస్తోంది...';

  @override
  String get authConnectionTimedOut => 'కనెక్షన్ సమయం ముగిసింది';

  @override
  String get authApproveConnection =>
      'మీరు మీ సంతకం చేసే యాప్‌లో కనెక్షన్‌ని ఆమోదించారని నిర్ధారించుకోండి.';

  @override
  String get authConnectionCancelled => 'కనెక్షన్ రద్దు చేయబడింది';

  @override
  String get authConnectionCancelledMessage => 'కనెక్షన్ రద్దు చేయబడింది.';

  @override
  String get authConnectionFailed => 'కనెక్షన్ విఫలమైంది';

  @override
  String get authUnknownError => 'తెలియని లోపం సంభవించింది.';

  @override
  String get authNostrConnectStartFailed =>
      'సంతకం చేసిన వ్యక్తిని చేరుకోలేకపోయింది. మీ కనెక్షన్‌ని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get authNostrConnectInvalidSession =>
      'ఈ కనెక్షన్ లింక్ ఇకపై చెల్లదు. కొత్తది ప్రారంభించండి.';

  @override
  String get authNostrConnectSetupFailed =>
      'దాదాపు పూర్తయింది — మేము మిమ్మల్ని సైన్ ఇన్ చేయడం పూర్తి చేయలేకపోయాము. మళ్లీ ప్రయత్నించండి.';

  @override
  String get authUrlCopied => 'URL క్లిప్‌బోర్డ్‌కి కాపీ చేయబడింది';

  @override
  String get authConnectToDivine => 'Divineకి కనెక్ట్ చేయండి';

  @override
  String get authPasteBunkerUrl => 'అతికించండి bunker:// URL';

  @override
  String get authBunkerUrlHint => 'bunker:// URL';

  @override
  String get authInvalidBunkerUrl =>
      'చెల్లని bunker URL. ఇది bunker://తో ప్రారంభం కావాలి\nకనెక్ట్ చేయడానికి ';

  @override
  String get authScanSignerApp => 'మీ\nsigner యాప్‌తో స్కాన్ చేయండి.';

  @override
  String authWaitingForConnection(int seconds) {
    return 'కనెక్షన్ కోసం వేచి ఉంది... $secondsసె';
  }

  @override
  String get authCopyUrl => 'URLని కాపీ చేయండి';

  @override
  String get authShare => 'భాగస్వామ్యం చేయండి';

  @override
  String get authAddBunker => 'bunkerని జోడించండి';

  @override
  String get authCompatibleSignerApps => 'అనుకూల సంతకం చేసే యాప్‌లు';

  @override
  String get authFailedToConnect => 'కనెక్ట్ చేయడంలో విఫలమైంది';

  @override
  String get authResetPasswordTitle => 'పాస్‌వర్డ్‌ని రీసెట్ చేయండి';

  @override
  String get authResetPasswordSubtitle =>
      'దయచేసి మీ కొత్త పాస్‌వర్డ్‌ను నమోదు చేయండి. ఇది తప్పనిసరిగా కనీసం 8 అక్షరాల పొడవు ఉండాలి.';

  @override
  String get authNewPasswordLabel => 'కొత్త పాస్‌వర్డ్';

  @override
  String get authConfirmNewPasswordLabel => 'కొత్త పాస్‌వర్డ్‌ను నిర్ధారించండి';

  @override
  String get authPasswordTooShort =>
      'పాస్‌వర్డ్ తప్పనిసరిగా కనీసం 8 అక్షరాలు ఉండాలి';

  @override
  String get authPasswordTooWeak =>
      'ఆ పాస్‌వర్డ్‌ను ఊహించడం చాలా సులభం. కనీసం 8 అక్షరాలు ఉపయోగించండి, అందరూ వాడే సాధారణ పాస్‌వర్డ్‌లను వాడకండి.';

  @override
  String get authPasswordResetSuccess =>
      'పాస్‌వర్డ్ రీసెట్ విజయవంతమైంది. దయచేసి లాగిన్ అవ్వండి.';

  @override
  String get authPasswordResetFailed => 'పాస్‌వర్డ్ రీసెట్ విఫలమైంది';

  @override
  String get authUnexpectedError =>
      'ఊహించని లోపం సంభవించింది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get authUpdatePassword => 'పాస్‌వర్డ్‌ను నవీకరించండి';

  @override
  String get authSecureAccountTitle => 'సురక్షిత ఖాతా';

  @override
  String get authUnableToAccessKeys =>
      'మీ కీలను యాక్సెస్ చేయడం సాధ్యపడలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get authRegistrationFailed => 'నమోదు విఫలమైంది';

  @override
  String get authRegistrationComplete =>
      'నమోదు పూర్తయింది. దయచేసి మీ ఇమెయిల్‌ని తనిఖీ చేయండి.';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'ఖాతా ఇప్పటికే ఉన్నట్లు కనిపిస్తోంది. వేరే ఇమెయిల్‌ని ప్రయత్నించండి లేదా ఈ ఇమెయిల్ చిరునామాతో ఇప్పటికే ఉన్న ఖాతాకు సైన్ ఇన్ చేయండి. రెండూ పని చేయకపోతే, మద్దతును సంప్రదించండి.';

  @override
  String get authFailedToSendResetEmail => 'రీసెట్ ఇమెయిల్ పంపడంలో విఫలమైంది.';

  @override
  String get authSending => 'పంపుతోంది...';

  @override
  String get authSignInButton => 'సైన్ ఇన్ చేయండి';

  @override
  String get authVerificationErrorTimeout =>
      'ధృవీకరణ సమయం ముగిసింది. దయచేసి మళ్లీ నమోదు చేసుకోవడానికి ప్రయత్నించండి.';

  @override
  String get authVerificationErrorMissingCode =>
      'ధృవీకరణ విఫలమైంది — అధికార కోడ్ లేదు.';

  @override
  String get authVerificationErrorPollFailed =>
      'ధృవీకరణ విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get authVerificationErrorNetworkExchange =>
      'సైన్-ఇన్ సమయంలో నెట్‌వర్క్ లోపం. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get authVerificationErrorOAuthExchange =>
      'ధృవీకరణ విఫలమైంది. దయచేసి మళ్లీ నమోదు చేసుకోవడానికి ప్రయత్నించండి.';

  @override
  String get authVerificationErrorSignInFailed =>
      'సైన్-ఇన్ విఫలమైంది. దయచేసి మాన్యువల్‌గా లాగిన్ అవ్వడానికి ప్రయత్నించండి.';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'ఈ ఇమెయిల్ ఇప్పటికే నమోదు చేయబడింది. బదులుగా సైన్ ఇన్ చేయండి.';

  @override
  String get authVerificationErrorPinInvalid =>
      'ఆ కోడ్ సరిపోలలేదు. దీన్ని ఒకటికి రెండుసార్లు తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get authVerificationErrorPinExpired =>
      'ఆ కోడ్ గడువు ముగిసింది. కొత్తదాన్ని పొందడానికి మళ్లీ పంపు నొక్కండి.';

  @override
  String get authVerificationErrorPinLocked =>
      'చాలా ప్రయత్నాలు చేసారు. తాజా కోడ్‌ని పొందడానికి మళ్లీ పంపు నొక్కండి.';

  @override
  String get authVerificationErrorPinFailed =>
      'మేము ఆ కోడ్‌ని ధృవీకరించలేకపోయాము. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get authVerificationErrorPinUnavailable =>
      'కోడ్ నమోదు ప్రస్తుతం అందుబాటులో లేదు. మీ ఇమెయిల్‌లోని లింక్‌ను నొక్కండి లేదా తాజాదాన్ని పొందడానికి మళ్లీ పంపండి.';

  @override
  String get shareSheetSave => 'సేవ్ చేయండి';

  @override
  String get shareSheetRemoveFromSaved => 'సేవ్ చేయబడిన వాటి నుండి తీసివేయండి';

  @override
  String get shareSheetSaveToGallery => 'గ్యాలరీకి సేవ్ చేయండి';

  @override
  String get shareSheetSaveWithWatermark => 'వాటర్‌మార్క్‌తో సేవ్ చేయండి';

  @override
  String get dmVideoUnavailable => 'ఈ వీడియోను తెరవడం సాధ్యపడలేదు';

  @override
  String get dmVideoSent => 'వీడియో పంపబడింది';

  @override
  String get dmVideoSendFailed => 'వీడియోను పంపడం సాధ్యపడలేదు';

  @override
  String get dmVideoSendConnectionLost =>
      'పంపుతున్నప్పుడు మీ కనెక్షన్ తెగిపోయింది. మళ్లీ ప్రయత్నించండి.';

  @override
  String get dmDraftSendConnectionLost =>
      'డ్రాఫ్ట్‌ను పంపుతున్నప్పుడు మీ కనెక్షన్ తెగిపోయింది. మళ్లీ ప్రయత్నించండి.';

  @override
  String get dmVideoSendServerError =>
      'మా సర్వర్‌లో సమస్య వచ్చింది. కొద్దిసేపటి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get dmDraftSendServerError =>
      'డ్రాఫ్ట్‌ను పంపుతున్నప్పుడు మా సర్వర్‌లో సమస్య వచ్చింది. కొద్దిసేపటి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'ఈ వీడియో పంపడానికి చాలా పెద్దది. $maxMegabytes MB కంటే తక్కువ ఉన్నదాన్ని ఎంచుకోండి';
  }

  @override
  String get dmAttachClipFromLibrary => 'మీ లైబ్రరీ నుండి క్లిప్';

  @override
  String get dmAttachVideoFromGallery => 'మీ గ్యాలరీ నుండి వీడియో';

  @override
  String get dmAttachDraftFromLibrary => 'మీ లైబ్రరీ నుండి డ్రాఫ్ట్';

  @override
  String get dmDraftPickerTitle => 'డ్రాఫ్ట్ జోడించండి';

  @override
  String get dmComposerShowEmoji => 'ఎమోజీలను చూపించు';

  @override
  String get dmComposerShowKeyboard => 'కీబోర్డ్ చూపించు';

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
  String get dmAttachRecordVideo => 'వీడియో రికార్డ్ చేయండి';

  @override
  String get dmComposerAttachmentVideo => 'వీడియో';

  @override
  String get dmComposerAttachmentDraft => 'డ్రాఫ్ట్';

  @override
  String get dmAttachSticker => 'స్టిక్కర్ జోడించండి';

  @override
  String get dmSticker => 'స్టిక్కర్';

  @override
  String dmStickerLabel(String name) {
    return 'స్టిక్కర్: $name';
  }

  @override
  String get dmShareNoticeTitle => 'మీరు పంపినదాన్ని వారు ఉపయోగించవచ్చు';

  @override
  String get dmClipBadge => 'క్లిప్';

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
      'ఈ క్లిప్ Divineతో చిత్రీకరించబడిందో లేదో తనిఖీ చేస్తున్నాం…';

  @override
  String get dmClipNotVerified =>
      'ఇది Divine కెమెరాతో చిత్రీకరించబడిందని నిర్ధారించలేకపోయాం, కాబట్టి ఇది మీ క్లిప్‌లకు జోడించబడలేదు.';

  @override
  String get dmClipCheckUnavailable =>
      'ప్రస్తుతం ఈ క్లిప్‌ను తనిఖీ చేయడం సాధ్యపడలేదు. కాసేపటి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get dmPendingVideoWaiting => 'వేచి ఉంది…';

  @override
  String get dmPendingVideoPreparing => 'సిద్ధం చేస్తోంది…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'అప్‌లోడ్ అవుతోంది $percent';
  }

  @override
  String get dmPendingVideoSending => 'పంపుతోంది…';

  @override
  String get dmPendingVideoRemove => 'తొలగించు';

  @override
  String dmPendingVideoSemantics(String percent) {
    return 'వీడియో పంపుతోంది, $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics => 'వీడియో పంపడం విఫలమైంది';

  @override
  String get dmClipNotVerifiedWarning =>
      'ఈ క్లిప్ Divine కెమెరాతో చిత్రీకరించబడిందని నిర్ధారించలేకపోయాం, కాబట్టి వారు దీన్ని తమ క్లిప్‌లకు జోడించలేరు.';

  @override
  String get dmClipSendAnyway => 'అయినా పంపండి';

  @override
  String get dmClipNotVerifiedOutcome =>
      'ఒక క్లిప్‌ను నిర్ధారించలేకపోయాం. అయినా పంపడానికి చాట్‌ను తెరవండి.';

  @override
  String get dmPendingClipNotVerifiedSemantics => 'క్లిప్ ఇంకా పంపబడలేదు';

  @override
  String get dmAttachReuseNotice =>
      'మీరు పంపినదాన్ని వారు తమ క్లిప్‌లకు జోడించి పోస్ట్ చేయవచ్చు, మీకు క్రెడిట్ ఇస్తారు.';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total క్లిప్‌లలో $sent పంపబడ్డాయి. మిగిలినవి వెళ్లలేదు.',
      one: '$total క్లిప్‌లో $sent పంపబడింది. మిగిలినవి వెళ్లలేదు.',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => 'వీడియోను సేవ్ చేయండి';

  @override
  String get shareSheetAddToClips => 'క్లిప్‌లకు జోడించండి';

  @override
  String get shareSheetNameClipTitle => 'ఈ క్లిప్‌కు పేరు పెట్టండి';

  @override
  String get shareSheetNameClipSubtitle =>
      'మీ లైబ్రరీలో మీరు గుర్తించే పేరును ఎంచుకోండి.';

  @override
  String get shareSheetClipTitleLabel => 'క్లిప్ శీర్షిక';

  @override
  String get shareSheetSaveClip => 'క్లిప్‌ను సేవ్ చేయండి';

  @override
  String shareSheetSavedClipToClips(String title) {
    return 'సేవ్ చేయబడింది \"$title\"';
  }

  @override
  String get shareSheetUntitledClip => 'శీర్షికలేని క్లిప్';

  @override
  String get shareSheetAddToClipsFailed => 'క్లిప్‌లకు జోడించడం సాధ్యపడలేదు';

  @override
  String get remixBlockedByCreator => 'ఈ క్రియేటర్ రీమిక్స్‌లను అనుమతించరు.';

  @override
  String get remixConsentCheckFailed =>
      'ఈ వీడియోను రీమిక్స్ చేయవచ్చో లేదో తనిఖీ చేయలేకపోయాము. మళ్లీ ప్రయత్నించండి.';

  @override
  String get remixStartFailed =>
      'రీమిక్స్‌ను ప్రారంభించలేకపోయాము. మళ్లీ ప్రయత్నించండి.';

  @override
  String get remixNoCameraProofTitle => 'కెమెరా రుజువు లేదు';

  @override
  String get remixNoCameraProofBody =>
      'ఈ వీడియో Divine కెమెరాతో చిత్రీకరించబడిందని చూపే C2PA రుజువు మాకు దొరకలేదు. ఆ రుజువు లేకుండా మీరు దీన్ని రీమిక్స్ చేయలేరు లేదా మీ క్లిప్‌లకు జోడించలేరు.';

  @override
  String get libraryClipNoCameraProof =>
      'ఈ క్లిప్ Divine కెమెరాతో చిత్రీకరించబడిందని చూపే C2PA రుజువు మాకు దొరకలేదు. ఆ రుజువు లేకుండా మీరు దీన్ని ఉపయోగించలేరు. ఇది మీ లైబ్రరీలోనే ఉంటుంది.';

  @override
  String get libraryClipsNoCameraProof =>
      'ఈ క్లిప్‌లలో కొన్ని Divine కెమెరాతో చిత్రీకరించబడ్డాయని చూపే C2PA రుజువు మాకు దొరకలేదు. వాటిని మీ ఎంపిక నుండి తీసివేశాం. అవి మీ లైబ్రరీలోనే ఉంటాయి.';

  @override
  String get remixSettingSaveFailed =>
      'మీ రీమిక్స్ సెట్టింగ్‌ను అప్‌డేట్ చేయలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get remixSettingAllowTitle =>
      'నా వీడియోలను రీమిక్స్ చేయడానికి ఇతరులను అనుమతించండి';

  @override
  String get remixSettingAllowSubtitle =>
      'ఇతరులు మీ వీడియోలను వారి స్వంత పోస్ట్‌లలో క్లిప్‌లుగా ఉపయోగించవచ్చు.';

  @override
  String videoMetadataClipCreditRow(String name) {
    return '$name క్లిప్‌ను ఉపయోగిస్తోంది';
  }

  @override
  String get metadataRemixAction => 'రీమిక్స్ చేయండి';

  @override
  String get remixWebAppNudge => 'రీమిక్స్ Divine యాప్‌లో జరుగుతుంది.';

  @override
  String get remixWebGetTheApp => 'యాప్ పొందండి';

  @override
  String get metadataRemixesLabel => 'రీమిక్స్‌లు';

  @override
  String get metadataReportRemix => 'ఈ రీమిక్స్‌ను నివేదించండి';

  @override
  String get shareSheetAddToList => 'జాబితాకు జోడించండి';

  @override
  String get shareSheetCopy => 'కాపీ';

  @override
  String get shareSheetShareVia => 'ద్వారా భాగస్వామ్యం చేయండి';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'ఈవెంట్ JSON';

  @override
  String get shareSheetEventId => 'ఈవెంట్ ID';

  @override
  String get shareSheetMoreActions => 'మరిన్ని చర్యలు';

  @override
  String get shareSheetCrosspost => 'క్రాస్‌పోస్ట్';

  @override
  String get crosspostSheetTitle => 'ఈ వీడియోను క్రాస్‌పోస్ట్ చేయండి';

  @override
  String get crosspostSheetSubtitle =>
      'దీన్ని మీ కనెక్ట్ చేయబడిన ప్లాట్‌ఫారమ్‌లకు పంపండి. పోస్ట్ చేయడానికి కొన్ని నిమిషాలు పట్టవచ్చు.';

  @override
  String get crosspostStarted =>
      'బ్యాక్‌గ్రౌండ్‌లో ఇతర ప్లాట్‌ఫారమ్‌లకు పోస్ట్ చేస్తోంది.';

  @override
  String get crosspostSubmit => 'క్రాస్‌పోస్ట్';

  @override
  String get crosspostStatusQueued => 'క్యూలో ఉంది';

  @override
  String get crosspostStatusUploading => 'అప్‌లోడ్ అవుతోంది';

  @override
  String get crosspostStatusProcessing => 'ప్రాసెసింగ్';

  @override
  String get crosspostStatusPosted => 'పోస్ట్ చేయబడింది';

  @override
  String get crosspostStatusFailed => 'విఫలమైంది';

  @override
  String get crosspostStatusSkipped => 'దాటవేయబడింది';

  @override
  String get crosspostStatusNeedsReauth => 'మళ్లీ కనెక్ట్ కావాలి';

  @override
  String get crosspostViewPost => 'పోస్ట్‌ను వీక్షించండి';

  @override
  String crosspostReconnectPrompt(String platform) {
    return 'మళ్లీ కనెక్ట్ చేయండి \nపోస్ట్ చేయడం కొనసాగించడానికి క్రాస్‌పోస్టింగ్ సెట్టింగ్‌లలో $platform.';
  }

  @override
  String get crosspostReconnect => 'మళ్లీ కనెక్ట్ చేయండి';

  @override
  String get crosspostErrorNotOwner =>
      'మీ స్వంత వీడియోలు మాత్రమే క్రాస్‌పోస్ట్ చేయబడతాయి.';

  @override
  String get crosspostErrorNotEligible =>
      'ఈ వీడియో క్రాస్‌పోస్టింగ్‌కు అర్హత లేదు.';

  @override
  String get crosspostErrorNotConnected => 'ఆ ప్లాట్‌ఫారమ్ కనెక్ట్ చేయబడలేదు.';

  @override
  String get crosspostErrorUnauthorized =>
      'మీ ఖాతాను మళ్లీ కనెక్ట్ చేసి, ఆపై మళ్లీ ప్రయత్నించండి.';

  @override
  String get crosspostErrorNetwork =>
      'క్రాస్‌పోస్టర్‌ని చేరుకోలేకపోయింది. క్షణంలో మళ్లీ ప్రయత్నించండి.';

  @override
  String get crosspostFailedGeneric => 'క్రాస్‌పోస్ట్ విఫలమైంది.';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform: $reason';
  }

  @override
  String get crosspostStillWorking =>
      'ఇంకా పని చేస్తోంది. మీరు దీన్ని మూసివేయవచ్చు - నేపథ్యంలో పోస్టింగ్ కొనసాగుతుంది.';

  @override
  String get crosspostDone => 'పూర్తయింది';

  @override
  String get watermarkDownloadSavedToCameraRoll =>
      'కెమెరా రోల్‌కి సేవ్ చేయబడింది';

  @override
  String get watermarkDownloadShare => 'భాగస్వామ్యం చేయండి';

  @override
  String get watermarkDownloadDone => 'పూర్తయింది';

  @override
  String get watermarkDownloadPhotosAccessNeeded => 'ఫోటోల యాక్సెస్ అవసరం';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      'వీడియోలను సేవ్ చేయడానికి, సెట్టింగ్‌లలో ఫోటోల యాక్సెస్‌ను అనుమతించండి.';

  @override
  String get watermarkDownloadOpenSettings => 'సెట్టింగ్‌లను తెరవండి';

  @override
  String get watermarkDownloadNotNow => 'ఇప్పుడు కాదు';

  @override
  String get watermarkDownloadFailed => 'డౌన్‌లోడ్ విఫలమైంది';

  @override
  String get watermarkDownloadDismiss => 'తీసివేయండి';

  @override
  String get watermarkDownloadStageDownloading => 'వీడియో డౌన్‌లోడ్ అవుతోంది';

  @override
  String get watermarkDownloadStageWatermarking => 'వాటర్‌మార్క్ కలుపుతోంది';

  @override
  String get watermarkDownloadStageSaving => 'కెమెరా రోల్‌కు సేవ్ చేస్తోంది';

  @override
  String get watermarkDownloadStageDownloadingDesc =>
      'నెట్‌వర్క్ నుండి వీడియోని పొందుతోంది...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'Divine వాటర్‌మార్క్‌ని వర్తింపజేస్తోంది...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'వాటర్‌మార్క్ చేసిన వీడియోను మీ కెమెరా రోల్‌లో సేవ్ చేస్తోంది...';

  @override
  String get instagramStoryShareOpening => 'Instagram తెరుచుకుంటోంది';

  @override
  String get instagramStoryShareFailed => 'Instagramకు షేర్ చేయడం విఫలమైంది';

  @override
  String get shareMenuBookmarks => 'బుక్‌మార్క్‌లు';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countఫాలో సెట్‌లు అందుబాటులో ఉన్నాయి',
      one: '$countఫాలో సెట్ అందుబాటులో ఉంది',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsAddToList => 'జాబితాకు జోడించండి';

  @override
  String get peopleListsEmptyTitle => 'ఇంకా జాబితాలు లేవు';

  @override
  String get peopleListsEmptySubtitle =>
      'వ్యక్తులను సమూహపరచడం ప్రారంభించడానికి జాబితాను సృష్టించండి.';

  @override
  String get peopleListsNewListTitle => 'కొత్త జాబితా';

  @override
  String get peopleListsRouteTitle => 'వ్యక్తుల జాబితా';

  @override
  String get peopleListsListNameLabel => 'జాబితా పేరు';

  @override
  String get peopleListsListNameHint => 'సన్నిహిత స్నేహితులు';

  @override
  String get peopleListsCreateButton => 'సృష్టించు';

  @override
  String get peopleListsAddPeopleTitle => 'వ్యక్తులను జోడించండి';

  @override
  String get peopleListsAddPeopleTooltip => 'వ్యక్తులను జోడించండి';

  @override
  String get peopleListsAddPeopleSemanticLabel =>
      'జాబితాకు వ్యక్తులను జోడించండి';

  @override
  String get peopleListsListNotFoundTitle => 'జాబితా కనుగొనబడలేదు';

  @override
  String get peopleListsListNotFoundSubtitle =>
      'జాబితా కనుగొనబడలేదు. ఇది తొలగించబడి ఉండవచ్చు.';

  @override
  String get peopleListsListDeletedSubtitle => 'ఈ జాబితా తొలగించబడి ఉండవచ్చు.';

  @override
  String get peopleListsNoPeopleTitle => 'ఈ జాబితాలో వ్యక్తులు లేరు';

  @override
  String get peopleListsNoPeopleSubtitle =>
      'ప్రారంభించడానికి కొంతమంది వ్యక్తులను జోడించండి';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'ఇంకా వీడియోలు లేవు';

  @override
  String get peopleListsNoVideosSubtitle =>
      'జాబితా సభ్యుల నుండి వీడియోలు ఇక్కడ కనిపిస్తాయి';

  @override
  String get peopleListsFailedToLoadVideos =>
      'వీడియోలను లోడ్ చేయడంలో విఫలమైంది';

  @override
  String get peopleListsVideoNotAvailable => 'వీడియో అందుబాటులో లేదు';

  @override
  String get peopleListsErrorLoadingVideos => 'వీడియోలను లోడ్ చేయడంలో లోపం';

  @override
  String get peopleListsNoPeopleToAdd =>
      'జోడించడానికి వ్యక్తులు ఎవరూ అందుబాటులో లేరు.';

  @override
  String peopleListsAddToListName(String name) {
    return 'దీనికి జోడించండి $name';
  }

  @override
  String get peopleListsAddPeopleError =>
      'వ్యక్తులను లోడ్ చేయడం సాధ్యపడలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get peopleListsAddPeopleRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count జాబితాల్లో',
      one: '1 జాబితాలో',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return 'తీసివేయి $name?';
  }

  @override
  String get peopleListsRemoveConfirmBody =>
      'వారు ఈ జాబితా నుండి తీసివేయబడతారు.';

  @override
  String get peopleListsRemove => 'తీసివేయి';

  @override
  String peopleListsRemovedFromList(String name) {
    return 'తీసివేయబడింది \nజాబితా నుండి $name';
  }

  @override
  String get peopleListsUndo => 'అన్డు';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return 'ప్రొఫైల్ $name. తీసివేయడానికి ఎక్కువసేపు నొక్కండి.';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return 'దీని కోసం ప్రొఫైల్‌ని వీక్షించండి $name';
  }

  @override
  String get shareMenuEditVideo => 'వీడియోను సవరించండి';

  @override
  String get shareMenuDeleteVideo => 'వీడియోని తొలగించండి';

  @override
  String shareMenuVideoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countవీడియోలు',
      one: '$countవీడియో',
    );
    return '$_temp0';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'ఇది Divine నుండి ఈ వీడియోని శాశ్వతంగా తొలగిస్తుంది. ఇది ఇప్పటికీ ఇతర రిలేలను ఉపయోగించే మూడవ పక్షం Nostr క్లయింట్‌లలో కనిపించవచ్చు.';

  @override
  String get shareMenuCancel => 'రద్దు';

  @override
  String get shareMenuDelete => 'తొలగించు';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      'తొలగింపు ఇంకా సిద్ధంగా లేదు. క్షణంలో మళ్లీ ప్రయత్నించండి.';

  @override
  String get shareMenuDeleteFailedNotOwner =>
      'మీరు మీ స్వంత వీడియోలను మాత్రమే తొలగించగలరు.';

  @override
  String get shareMenuDeleteFailedNotAuthenticated =>
      'మళ్లీ సైన్ ఇన్ చేసి, ఆపై తొలగించడానికి ప్రయత్నించండి.';

  @override
  String get shareMenuDeleteFailedCouldNotSign =>
      'తొలగింపు అభ్యర్థనపై సంతకం చేయడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'రిలే ఈ తొలగింపు అభ్యర్థనను అంగీకరించదు. క్షణంలో మళ్లీ ప్రయత్నించండి.';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'మీ ఖాతా పరిమితం చేయబడింది, కాబట్టి ఈ తొలగింపు అభ్యర్థన పంపబడదు. దీన్ని తొలగించడంలో సహాయం కోసం మద్దతును సంప్రదించండి.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'రిలేను చేరుకోలేకపోయింది. మీ కనెక్షన్‌ని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      'తొలగించబడింది. ప్రతి రిలే నిర్ధారించబడలేదు, కనుక ఇది ఇప్పటికీ ఇతర యాప్‌లలో చూపబడవచ్చు.';

  @override
  String get shareMenuDeleteFailedGeneric =>
      'ఈ వీడియోని తొలగించడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get shareMenuUpdate => 'నవీకరణ';

  @override
  String get shareMenuChangeCover => 'కవర్ మార్చండి';

  @override
  String get shareMenuVideoUpdated => 'వీడియో విజయవంతంగా నవీకరించబడింది';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countసహకారి ఆహ్వానాలు పంపలేదు.',
      one: '1 సహకారి ఆహ్వానం పంపలేదు.',
    );
    return 'వీడియో నవీకరించబడింది, కానీ $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated =>
      'మళ్లీ సైన్ ఇన్ చేసి, అప్‌డేట్ చేయడానికి ప్రయత్నించండి.';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      'ఈ వీడియోలో ప్లే చేయదగిన మూలం లేదు, కనుక ఇది నవీకరించబడదు.';

  @override
  String get videoUpdateErrorCouldNotSign =>
      'నవీకరణపై సంతకం చేయడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoUpdateErrorPublishRejected =>
      'రిలే నవీకరణను అంగీకరించదు. క్షణంలో మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'ఈ వీడియో మరొక పరికరంలో మార్చబడింది, ఇప్పుడు దీనికి చాలా ఎక్కువ ట్యాగ్‌లు లేదా సహకారులు ఉన్నాయి. దాన్ని మళ్లీ తెరిచి కొన్నింటిని తీసివేయండి.';

  @override
  String get videoUpdateErrorGeneric =>
      'ఈ వీడియోని అప్‌డేట్ చేయడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'అసలు వీడియోను లోడ్ చేయడం సాధ్యపడలేదు. క్షణంలో మళ్లీ ప్రయత్నించండి.';

  @override
  String get shareMenuDeleteVideoQuestion => 'వీడియోని తొలగించాలా?';

  @override
  String get shareMenuDeleteCleanupInProgress => 'వీడియోని తీసివేస్తోంది…';

  @override
  String get shareMenuDeleteCleanupConfirmed => 'వీడియో తొలగించబడింది.';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      'వీడియో తొలగించబడింది. ప్రతిచోటా అదృశ్యం కావడానికి కొంచెం సమయం పట్టవచ్చు.';

  @override
  String get shareMenuDeleteCleanupFailed =>
      'వీడియో తొలగించబడింది. కొన్ని కాపీలు ఇప్పటికీ అందుబాటులో ఉండవచ్చు.';

  @override
  String get authSessionExpired =>
      'మీ సెషన్ గడువు ముగిసింది. దయచేసి మళ్లీ సైన్ ఇన్ చేయండి.';

  @override
  String get authAccountRestoreFailed =>
      'మేము ఈ పరికరంలో ఆ ఖాతాను అన్‌లాక్ చేయలేకపోయాము. మళ్లీ సైన్ ఇన్ చేయండి.';

  @override
  String get authSignInFailed =>
      'సైన్ ఇన్ చేయడంలో విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get webAuthNotSupportedSecureMode =>
      'సురక్షిత మోడ్‌లో వెబ్ ప్రమాణీకరణకు మద్దతు లేదు. సురక్షిత కీ నిర్వహణ కోసం దయచేసి మొబైల్ యాప్‌ని ఉపయోగించండి.';

  @override
  String get webAuthEnterBunkerUri => 'దయచేసి bunker URIని నమోదు చేయండి';

  @override
  String get webAuthConnectTitle => 'Divineకి కనెక్ట్ చేయండి';

  @override
  String get webAuthChooseMethod =>
      'మీకు ఇష్టమైన Nostr ప్రమాణీకరణ పద్ధతిని ఎంచుకోండి';

  @override
  String get webAuthBrowserExtension => 'బ్రౌజర్ పొడిగింపు';

  @override
  String get webAuthRecommended => 'సిఫార్సు చేయబడింది';

  @override
  String get webAuthNsecBunker => 'nsec bunker';

  @override
  String get webAuthConnectRemoteSigner => 'రిమోట్ సైనర్‌కి కనెక్ట్ చేయండి';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'క్లిప్‌బోర్డ్ నుండి అతికించండి';

  @override
  String get webAuthConnectToBunker => 'Bunkerకి కనెక్ట్ చేయండి';

  @override
  String get webAuthNewToNostr => 'Nostrకి కొత్తదా?';

  @override
  String get webAuthNostrHelp =>
      'సులభమైన అనుభవం కోసం Alby లేదా nos2x వంటి బ్రౌజర్ పొడిగింపును ఇన్‌స్టాల్ చేయండి లేదా సురక్షితమైన రిమోట్ సంతకం కోసం nsec bunkerని ఉపయోగించండి.';

  @override
  String get soundsTitle => 'శబ్దాలు';

  @override
  String get soundsSearchHint => 'శోధన శబ్దాలు...';

  @override
  String get soundsSearchResults => 'శోధన ఫలితాలు';

  @override
  String get soundsNoSoundsFound => 'శబ్దాలు ఏవీ కనుగొనబడలేదు';

  @override
  String get soundsNoSoundsFoundDescription =>
      'వేరొక శోధన పదాన్ని ప్రయత్నించండి';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count శబ్దాలు కనుగొనబడ్డాయి',
      one: '$count శబ్దం కనుగొనబడింది',
      zero: 'శబ్దాలు ఏవీ కనుగొనబడలేదు',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'సౌండ్‌లకు సేవ్ చేయబడింది';

  @override
  String get soundsAlreadySavedToLibrary => 'ఇప్పటికే సౌండ్స్‌లో ఉన్నాయి';

  @override
  String get soundsSavedEmptyTitle => 'ఇంకా సేవ్ చేయబడిన శబ్దాలు లేవు';

  @override
  String get soundsSavedEmptyDescription =>
      'వీడియోలోని సౌండ్‌ను తెరిచి, దాన్ని ఇక్కడ ఉంచడానికి సేవ్ చేయండి నొక్కండి.';

  @override
  String get soundsAddSound => 'సౌండ్ జోడించండి';

  @override
  String get soundsAddSoundHint =>
      'ఫైల్‌ను దిగుమతి చేయండి లేదా రికార్డ్ చేయండి';

  @override
  String get soundsAddSharePublicly => 'బహిరంగంగా పంచుకోండి';

  @override
  String get soundsAddPromptDescription =>
      'ఒక ఆడియో ఫైల్‌ను ఎంచుకోండి లేదా ఒక సౌండ్‌ను రికార్డ్ చేయండి. దాన్ని నా సౌండ్స్‌లో ప్రైవేట్‌గా ఉంచండి లేదా Divine లో ఎవరైనా వాడేలా పంచుకోండి.';

  @override
  String get soundsRecordAction => 'సౌండ్‌ను రికార్డ్ చేయండి';

  @override
  String get soundsRecordAgainAction => 'మళ్లీ రికార్డ్ చేయండి';

  @override
  String soundsRecordingTitle(String dateTime) {
    return 'రికార్డింగ్ $dateTime';
  }

  @override
  String get soundsRecordPermissionBody =>
      'సౌండ్ రికార్డ్ చేయడానికి మైక్రోఫోన్ యాక్సెస్‌ని అనుమతించండి.';

  @override
  String get soundsRecordFailed =>
      'రికార్డ్ చేయడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get soundsShareTitleRequiredHint =>
      'పంచుకోవడానికి మీ సౌండ్‌కు ఒక శీర్షిక ఇవ్వండి.';

  @override
  String get soundsShareCoverLabel => 'కవర్';

  @override
  String get soundsShareCoverDescription =>
      'ఐచ్ఛికం. ఇతరులు సౌండ్ ఎంచుకునేటప్పుడు మీ సౌండ్ పక్కన దీన్ని చూస్తారు.';

  @override
  String get soundsShareCoverAdd => 'కవర్ జోడించండి';

  @override
  String get soundsShareCoverReplace => 'భర్తీ చేయండి';

  @override
  String get soundsShareCoverRemove => 'కవర్‌ను తీసివేయండి';

  @override
  String get soundsShareCoverSheetTitle => 'సౌండ్ కవర్';

  @override
  String get soundsImportUnsupportedFormat =>
      'ఆ ఫైల్ రకానికి మద్దతు లేదు. MP3, M4A, AAC, WAV లేదా FLAC ప్రయత్నించండి.';

  @override
  String get soundsImportUnreadable => 'ఆ ఆడియో ఫైల్‌ను చదవడం సాధ్యపడలేదు.';

  @override
  String get soundsAddSilent =>
      'ఈ సౌండ్‌లో ఏమీ వినిపించదు, కాబట్టి దీన్ని జోడించడం సాధ్యం కాదు.';

  @override
  String get soundsImportAccountChanged =>
      'మీరు ఖాతా మార్చారు, కాబట్టి ఈ సౌండ్ జోడించబడలేదు.';

  @override
  String get soundsRemoveSavedSound => 'ధ్వనిని తీసివేయండి';

  @override
  String get savedSoundSaveAction => 'సేవ్ చేయండి';

  @override
  String get savedSoundPausePreviewAction => 'ప్రివ్యూను పాజ్ చేయండి';

  @override
  String get savedSoundResumePreviewAction => 'ప్రివ్యూను పునఃప్రారంభించండి';

  @override
  String get savedSoundDetailsSheetTitle => 'ధ్వని వివరాలు';

  @override
  String get savedSoundRemoveConfirmTitle => 'ఈ ధ్వనిని తీసివేయాలా?';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'ఇది మీ లైబ్రరీని వదిలివేస్తుంది, కానీ మీరు దాన్ని ఉపయోగించే ఏదైనా వీడియో నుండి దాన్ని మళ్లీ సేవ్ చేయవచ్చు.';

  @override
  String get soundsRemovedFromLibrary => 'సౌండ్స్ నుండి తీసివేయబడింది';

  @override
  String get soundsSaveFailed =>
      'ఆ ధ్వనిని సేవ్ చేయడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get soundsRemoveFailed =>
      'ఆ ధ్వనిని తీసివేయడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get soundSyncStatusFailed =>
      'మీ సౌండ్‌లను సింక్ చేయడం సాధ్యపడలేదు. మేము మళ్లీ ప్రయత్నిస్తాము.';

  @override
  String get soundSyncStatusLocked =>
      'ఈ పరికరంలో మీ సమకాలీకరించబడిన లైబ్రరీని అన్‌లాక్ చేయడం సాధ్యపడదు.';

  @override
  String get profileTitle => 'ప్రొఫైల్';

  @override
  String get profileMoreOptions => 'మరిన్ని ఎంపికలు';

  @override
  String profileBlockedUser(String name) {
    return 'నిరోధించబడింది $name';
  }

  @override
  String profileUnblockedUser(String name) {
    return 'అన్‌బ్లాక్ చేయబడింది $name';
  }

  @override
  String profileUnfollowedUser(String name) {
    return 'అనుసరించలేదు $name';
  }

  @override
  String get profileVideosLoadFailedTitle =>
      'మీ వీడియోలను లోడ్ చేయడం సాధ్యపడలేదు';

  @override
  String get profileVideosLoadFailedOtherTitle =>
      'వీడియోలను లోడ్ చేయడం సాధ్యపడలేదు';

  @override
  String get profileVideosLoadFailedSubtitle =>
      'మీ కనెక్షన్‌ని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get profileVideosLoadFailedRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get profileFeedLoadMoreError =>
      'మరిన్ని వీడియోలను లోడ్ చేయడం సాధ్యపడలేదు. రిఫ్రెష్ చేయడానికి లాగండి.';

  @override
  String get notificationsTabAll => 'అన్నీ';

  @override
  String get notificationsTabLikes => 'ఇష్టాలు';

  @override
  String get notificationsTabComments => 'వ్యాఖ్యలు';

  @override
  String get notificationsTabFollows => 'అనుసరిస్తుంది';

  @override
  String get notificationsTabReposts => 'రీపోస్ట్‌లు';

  @override
  String get notificationsFailedToLoad =>
      'నోటిఫికేషన్‌లను లోడ్ చేయడంలో విఫలమైంది';

  @override
  String get notificationsRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get notificationsRefreshError =>
      'రిఫ్రెష్ చేయడం సాధ్యపడలేదు — మీ వద్ద ఉన్న వాటిని చూపుతోంది';

  @override
  String get notificationsUnreadPrefix => 'చదవని నోటిఫికేషన్';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countచదవని నోటిఫికేషన్‌లు',
      one: '1 చదవని నోటిఫికేషన్',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return 'వీక్షించండి $displayNameప్రొఫైల్';
  }

  @override
  String get notificationsViewProfilesSemanticLabel =>
      'ప్రొఫైల్‌లను వీక్షించండి';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return 'వీడియో సూక్ష్మచిత్రం కోసం $title';
  }

  @override
  String get notificationsVideoThumbnail => 'వీడియో సూక్ష్మచిత్రం';

  @override
  String notificationsTabBadges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'బ్యాడ్జ్‌లు ($count)',
      zero: 'బ్యాడ్జ్‌లు',
    );
    return '$_temp0';
  }

  @override
  String notificationsPendingBadges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countబ్యాడ్జ్‌లు వేచి ఉన్నాయి',
      one: 'మీరు ఆమోదించడానికి బ్యాడ్జ్ వేచి ఉంది\nమీరు వాటిని ఆమోదించడానికి ',
    );
    return '$_temp0';
  }

  @override
  String get notificationsBadgesEmpty =>
      'బ్యాడ్జ్‌లు ఏవీ వేచి ఉండవు. ఎవరైనా మీకు అవార్డు ఇస్తే, అది ఇక్కడకు వస్తుంది.';

  @override
  String get notificationsVideoUnavailable => 'వీడియో అందుబాటులో లేదు';

  @override
  String get feedFailedToLoadVideos => 'వీడియోలను లోడ్ చేయడంలో విఫలమైంది';

  @override
  String get feedRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get feedNoFollowedUsers =>
      'అనుసరించే వినియోగదారులు లేరు.\nఎవరైనా వారి వీడియోలను ఇక్కడ చూడటానికి వారిని అనుసరించండి.';

  @override
  String get feedModeForYou => 'మీ కోసం';

  @override
  String get feedModeNew => 'కొత్తది';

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
  String get feedModeFollowing => 'అనుసరిస్తున్నారు';

  @override
  String get feedModeClassics => 'క్లాసిక్స్';

  @override
  String feedModeSemanticLabel(String label) {
    return 'ఫీడ్ మోడ్: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return 'వీడియో రచయిత: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => 'రచయిత అవతార్';

  @override
  String get userAvatarLabel => 'వినియోగదారు అవతార్';

  @override
  String userAvatarNamedLabel(String name) {
    return '$name అవతార్';
  }

  @override
  String get feedFilteredTitle => 'చూపించడానికి వీడియోలేవీ మిగల్లేదు';

  @override
  String get feedHiddenCamera =>
      'కెమెరాతో తీశారని నిర్ధారించిన వీడియోలు మాత్రమే కనిపించేలా మీ సెట్టింగ్‌లు ఉన్నాయి. ఈ వీడియోలను కెమెరాతో తీశారో లేదో మేము నిర్ధారించలేకపోయాం.';

  @override
  String get feedHiddenHost =>
      'Divine హోస్ట్ చేసిన వీడియోలు మాత్రమే మీకు కనిపిస్తాయి. ఈ వీడియోలను వేరే చోట హోస్ట్ చేశారు.';

  @override
  String get feedHiddenShape =>
      'స్క్వేర్ వీడియోలు మాత్రమే మీకు కనిపిస్తాయి. ఈ వీడియోల ఆకారం వేరుగా ఉంది.';

  @override
  String get feedHiddenLabels =>
      'కంటెంట్, భద్రతా ఫిల్టర్‌లు ఇక్కడ వీడియోలను దాచాయి.';

  @override
  String get feedHiddenBlocked =>
      'బ్లాక్ లేదా మ్యూట్ సెట్టింగ్‌ల వల్ల ఇక్కడ వీడియోలు కనిపించడం లేదు.';

  @override
  String get feedHiddenUnavailable =>
      'ఈ వీడియోలు ఇక అందుబాటులో లేవు లేదా ఈ పరికరంలో ప్లే కావు. మరో ఫీడ్‌ని ప్రయత్నించండి.';

  @override
  String get feedReviewSettings => 'సెట్టింగ్‌లను పరిశీలించండి';

  @override
  String get feedForYouEmpty =>
      'మీ కోసం మీ ఫీడ్ ఖాళీగా ఉంది.\nవీడియోలను అన్వేషించండి మరియు దానిని ఆకృతి చేయడానికి సృష్టికర్తలను అనుసరించండి.';

  @override
  String get feedFollowingNothingNew =>
      'మీరు అనుసరించే వ్యక్తుల నుండి కొత్తగా ఏమీ లేదు.\nమీకు నచ్చిన మరిన్ని సృష్టికర్తలను కనుగొని వారిని అనుసరించండి.';

  @override
  String get feedFollowingAllSeen =>
      'మీరు అన్నీ చూశారు.\nమీరు అనుసరించే వ్యక్తుల అన్ని వీడియోలను మీరు ఇప్పటికే చూశారు.';

  @override
  String get feedFollowingShowSeen => 'మళ్లీ చూడండి';

  @override
  String get feedLatestEmpty =>
      'ఇంకా కొత్త వీడియోలు లేవు.\nత్వరలో మళ్లీ తనిఖీ చేయండి.';

  @override
  String get feedClassicEmpty =>
      'ఇంకా క్లాసిక్ వైన్‌లు లేవు.\nత్వరలో మళ్లీ తనిఖీ చేయండి.';

  @override
  String get feedExploreVideos => 'వీడియోలను అన్వేషించండి';

  @override
  String get feedLoadingMore => 'మరిన్ని వీడియోలను లోడ్ చేస్తోంది…';

  @override
  String get feedRefreshed => 'ఫీడ్ రిఫ్రెష్ చేయబడింది';

  @override
  String get uploadUploadingVideo => 'వీడియోను అప్‌లోడ్ చేస్తోంది';

  @override
  String get postPublishConfirmationTitle => 'మీ ప్రొఫైల్‌లో ప్రచురించబడింది';

  @override
  String get postPublishConfirmationView => 'వీక్షించండి';

  @override
  String get postPublishConfirmationShare => 'భాగస్వామ్యం చేయండి';

  @override
  String get postPublishConfirmationThumbnailLabel =>
      'మీరు ఇప్పుడే ప్రచురించిన వీడియో యొక్క సూక్ష్మచిత్రం';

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
  String get userSearchNoResults => 'వినియోగదారులు ఎవరూ కనుగొనబడలేదు';

  @override
  String get userPickerFilterByNameHint => 'పేరుతో ఫిల్టర్ చేయండి...';

  @override
  String get userPickerSearchByNameHint => 'పేరుతో శోధించండి...';

  @override
  String get userPickerClearSearchSemantics => 'శోధనను క్లియర్ చేయండి';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$nameఇప్పటికే జోడించబడింది';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return 'ఎంచుకోండి $name';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return 'తీసివేయి $name';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'మీ సిబ్బంది అక్కడ ఉన్నారు';

  @override
  String get userPickerEmptyFollowListBody =>
      'మీరు వైబ్ చేసే వ్యక్తులను అనుసరించండి. వారు తిరిగి అనుసరించినప్పుడు, మీరు సహకరించవచ్చు.';

  @override
  String get userPickerGoBack => 'వెనక్కి వెళ్లండి';

  @override
  String get userPickerTypeNameToSearch => 'శోధించడానికి పేరును టైప్ చేయండి';

  @override
  String get userPickerUnavailable =>
      'వినియోగదారు శోధన అందుబాటులో లేదు. దయచేసి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get userPickerSearchFailedTryAgain =>
      'శోధన విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get forgotPasswordTitle => 'పాస్‌వర్డ్‌ని రీసెట్ చేయండి';

  @override
  String get forgotPasswordDescription =>
      'మీ ఇమెయిల్ చిరునామాను నమోదు చేయండి మరియు మీ పాస్‌వర్డ్‌ని రీసెట్ చేయడానికి మేము మీకు లింక్‌ను పంపుతాము.';

  @override
  String get forgotPasswordEmailLabel => 'ఇమెయిల్ చిరునామా';

  @override
  String get forgotPasswordCancel => 'రద్దు';

  @override
  String get forgotPasswordSendLink => 'ఇమెయిల్ రీసెట్ లింక్';

  @override
  String get ageVerificationContentWarning => 'కంటెంట్ హెచ్చరిక';

  @override
  String get ageVerificationTitle => 'వయస్సు ధృవీకరణ';

  @override
  String get ageVerificationAdultDescription =>
      'ఈ కంటెంట్ అడల్ట్ మెటీరియల్‌ని కలిగి ఉండే అవకాశం ఉందని ఫ్లాగ్ చేయబడింది. దీన్ని వీక్షించడానికి మీకు 18 లేదా అంతకంటే ఎక్కువ వయస్సు ఉండాలి.';

  @override
  String get ageVerificationCreationDescription =>
      'కెమెరాను ఉపయోగించడానికి మరియు కంటెంట్‌ని సృష్టించడానికి, మీకు కనీసం 16 ఏళ్లు ఉండాలి.';

  @override
  String get ageVerificationAdultQuestion =>
      'మీ వయస్సు 18 సంవత్సరాలు లేదా అంతకంటే ఎక్కువ?';

  @override
  String get ageVerificationCreationQuestion =>
      'మీ వయస్సు 16 సంవత్సరాలు లేదా అంతకంటే ఎక్కువ?';

  @override
  String get ageVerificationNo => 'నం';

  @override
  String get ageVerificationYes => 'అవును';

  @override
  String get navHome => 'హోమ్';

  @override
  String get navExplore => 'అన్వేషించండి';

  @override
  String get navInbox => 'ఇన్‌బాక్స్';

  @override
  String get navProfile => 'ప్రొఫైల్';

  @override
  String get navProfileLongPressHint => 'బగ్‌ను నివేదించడం';

  @override
  String get navMyProfile => 'నా ప్రొఫైల్';

  @override
  String get navNotifications => 'నోటిఫికేషన్‌లు';

  @override
  String get navOpenCamera => 'కెమెరా తెరవండి';

  @override
  String get navExploreClassics => 'క్లాసిక్స్';

  @override
  String get navExploreTrending => 'ట్రెండింగ్';

  @override
  String get navExploreForYou => 'మీ కోసం';

  @override
  String get navExploreLists => 'జాబితాలు';

  @override
  String get routeErrorTitle => 'లోపం';

  @override
  String get routeInvalidHashtag => 'హ్యాష్‌ట్యాగ్ చెల్లదు';

  @override
  String get routeInvalidConversationId => 'చెల్లని సంభాషణ ID';

  @override
  String get routeInvalidRequestId => 'చెల్లని అభ్యర్థన ID';

  @override
  String get routeInvalidListId => 'చెల్లని జాబితా ID';

  @override
  String get routeInvalidUserId => 'చెల్లని వినియోగదారు ID';

  @override
  String get routeInvalidVideoId => 'చెల్లని వీడియో ID';

  @override
  String get routeInvalidSoundId => 'చెల్లని ధ్వని ID';

  @override
  String get routeInvalidQuestion => 'చెల్లని ప్రశ్న లింక్';

  @override
  String get routeInvalidCategory => 'చెల్లని వర్గం';

  @override
  String get routeNoVideosToDisplay => 'ప్రదర్శించడానికి వీడియోలు లేవు';

  @override
  String get routeGoHome => 'ఇంటికి వెళ్లండి';

  @override
  String get routeInvalidProfileId => 'చెల్లని ప్రొఫైల్ ID';

  @override
  String get routeUnknownPath => 'ఆ పేజీ యాప్‌లో లేదు.';

  @override
  String get routeDefaultListName => 'జాబితా';

  @override
  String get supportTitle => 'మద్దతు కేంద్రం';

  @override
  String get supportContactSupport => 'మద్దతును సంప్రదించండి';

  @override
  String get supportAppealEmailSubject => 'ఖాతాపై అప్పీల్';

  @override
  String get supportAppealEmailBody =>
      'దయచేసి నా ఖాతాకు సంబంధించిన నిర్ణయాన్ని మళ్లీ సమీక్షించండి.\n\nనా వినియోగదారు పేరు (ఐచ్ఛికం)\n\nఏం జరిగింది';

  @override
  String get supportContactSupportSubtitle =>
      'సంభాషణను ప్రారంభించండి లేదా గత సందేశాలను వీక్షించండి';

  @override
  String get supportReportBug => 'బగ్‌ను నివేదించండి';

  @override
  String get supportReportBugSubtitle => 'యాప్‌తో సాంకేతిక సమస్యలు';

  @override
  String get supportRequestFeature => 'లక్షణాన్ని అభ్యర్థించండి';

  @override
  String get supportRequestFeatureSubtitle =>
      'మెరుగుదల లేదా కొత్త ఫీచర్‌ను సూచించండి';

  @override
  String get supportSaveLogs => 'లాగ్‌లను సేవ్ చేయండి';

  @override
  String get supportSaveLogsSubtitle =>
      'మాన్యువల్ పంపడం కోసం ఫైల్‌కి లాగ్‌లను ఎగుమతి చేయండి';

  @override
  String get supportClearLogs => 'లాగ్‌లను క్లియర్ చేయండి';

  @override
  String get supportClearLogsSubtitle =>
      'సేకరించిన లాగ్‌లను తొలగించి కొత్తగా ప్రారంభించండి';

  @override
  String get supportClearLogsConfirmTitle =>
      'సేకరించిన లాగ్‌లను క్లియర్ చేయాలా?';

  @override
  String get supportClearLogsConfirmButton => 'క్లియర్ చేయండి';

  @override
  String get supportLogsCleared => 'లాగ్‌లు క్లియర్ అయ్యాయి';

  @override
  String get supportFaq => 'తరచుగా అడిగే ప్రశ్నలు';

  @override
  String get supportFaqSubtitle => 'సాధారణ ప్రశ్నలు & సమాధానాలు';

  @override
  String get supportFamily => 'Divine కుటుంబం';

  @override
  String get supportFamilySubtitle =>
      'తల్లిదండ్రులు మరియు యుక్తవయస్కులు ఆన్‌లైన్‌లో ఆరోగ్యకరమైన అలవాట్లను ఏర్పరచుకోవడంలో సహాయపడటం';

  @override
  String get supportKids => 'Divine పిల్లలు';

  @override
  String get supportKidsSubtitle =>
      'మేము వయస్సు ఆధారంగా ఖాతాలను ఎలా నిర్వహిస్తాము';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle =>
      'ధృవీకరణ మరియు ప్రామాణికత గురించి తెలుసుకోండి';

  @override
  String get supportLoginRequired => 'మద్దతును సంప్రదించడానికి లాగిన్ చేయండి';

  @override
  String get supportExportingLogs => 'లాగ్‌లను ఎగుమతి చేస్తోంది...';

  @override
  String get supportExportLogsFailed => 'లాగ్‌లను ఎగుమతి చేయడంలో విఫలమైంది';

  @override
  String get supportNoLogsToExport =>
      'ఇంకా లాగ్‌లు లేవు — అవి ప్రతి ప్రయోగాన్ని తాజాగా ప్రారంభిస్తాయి. సమస్యను పునరుత్పత్తి చేసి, ఆపై పునఃప్రారంభించకుండానే తిరిగి రండి.';

  @override
  String get supportExportLogsUnconfirmed =>
      'లాగ్‌లు అందజేయబడ్డాయి. మీరు భాగస్వామ్యం చేసిన యాప్‌ను తనిఖీ చేయండి.';

  @override
  String supportLogsSavedTo(String path) {
    return 'లాగ్‌లు దీనికి సేవ్ చేయబడ్డాయి $path';
  }

  @override
  String get supportRevealLogsAction => 'ఫోల్డర్‌లో చూపించు';

  @override
  String get supportCouldNotOpenMessages =>
      'మద్దతు సందేశాలను తెరవడం సాధ్యపడలేదు';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return 'తెరవడం సాధ్యపడలేదు $pageName';
  }

  @override
  String get reportWhyReporting => 'మీరు ఈ కంటెంట్‌ను ఎందుకు నివేదిస్తున్నారు?';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Divine కంటెంట్‌ని తీసివేసి, ఆక్షేపణీయ కంటెంట్‌ని అందించిన వినియోగదారుని ఎజెక్ట్ చేయడం ద్వారా 24 గంటలలోపు కంటెంట్ నివేదికలపై పని చేస్తుంది.';

  @override
  String get reportPrivateNotice =>
      'ఈ నివేదిక ప్రైవేట్‌గా Divine మోడరేషన్ బృందానికి వెళ్తుంది. ఇది పబ్లిక్‌గా పోస్ట్ చేయబడదు.';

  @override
  String get reportIncludeMessageTitle => 'ఈ సందేశాన్ని చేర్చండి';

  @override
  String get reportIncludeMessageDescription =>
      'Divine మోడరేషన్ బృందం దీన్ని చూస్తుంది. ఇది ప్రైవేట్‌గా ఉంటుంది, పబ్లిక్‌గా పోస్ట్ చేయబడదు.';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'ఈ సందేశం చేర్చడానికి చాలా పొడవుగా ఉంది. “$optionTitle” ఎంపికను తీసివేసి, మళ్లీ ప్రయత్నించండి.';
  }

  @override
  String get reportDetailsTooLong =>
      'మీ వివరాలు పంపడానికి చాలా పొడవుగా ఉన్నాయి. వాటిని కుదించి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get reportBlockUser => 'ఈ వినియోగదారుని బ్లాక్ చేయండి';

  @override
  String get reportCancel => 'రద్దు';

  @override
  String get reportSubmit => 'నివేదిక';

  @override
  String get reportSelectReason =>
      'దయచేసి ఈ కంటెంట్‌ని నివేదించడానికి కారణాన్ని ఎంచుకోండి';

  @override
  String get reportOtherRequiresDetails =>
      'దయచేసి ఇతర వాటిని ఎంచుకున్నప్పుడు సమస్యను వివరించండి';

  @override
  String get reportDetailsRequired => 'దయచేసి సమస్యను వివరించండి';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      'వచనం మాత్రమే — ఫోటోలు మరియు GIFలు ఇక్కడ జోడించబడవు.';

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
  String get reportReasonSpam => 'స్పామ్ లేదా అవాంఛిత కంటెంట్';

  @override
  String get reportReasonSpamSubtitle => 'అవాంఛిత లేదా పునరావృత కంటెంట్';

  @override
  String get reportReasonImpersonation => 'వేరొకరిలా నటించడం';

  @override
  String get reportReasonImpersonationSubtitle =>
      'మరొక వ్యక్తిగా నటిస్తున్న ఖాతా';

  @override
  String get reportReasonHarassment =>
      'వేధింపులు, బెదిరింపులు లేదా బెదిరింపులు';

  @override
  String get reportReasonHarassmentSubtitle =>
      'హానికరమైన మరియు అవాంఛిత ప్రత్యుత్తరాలు లేదా ప్రస్తావనలు';

  @override
  String get reportReasonViolence => 'హింసాత్మక లేదా తీవ్రవాద కంటెంట్';

  @override
  String get reportReasonViolenceSubtitle =>
      'హింసాత్మక, తీవ్రవాద లేదా హానికరమైన కంటెంట్';

  @override
  String get reportReasonSexualContent => 'లైంగిక లేదా వయోజన కంటెంట్';

  @override
  String get reportReasonSexualContentSubtitle =>
      'నగ్నత్వం, అశ్లీలత లేదా స్పష్టమైన కంటెంట్';

  @override
  String get reportReasonCopyright => 'కాపీరైట్ ఉల్లంఘన';

  @override
  String get reportReasonCopyrightSubtitle =>
      'మేధో సంపత్తిని అనధికారికంగా ఉపయోగించడం';

  @override
  String get reportReasonFalseInfo => 'తప్పుడు సమాచారం';

  @override
  String get reportReasonFalseInfoSubtitle =>
      'తప్పుదారి పట్టించే లేదా తప్పుడు దావాలు';

  @override
  String get reportReasonChildSafety => 'పిల్లల భద్రత ఉల్లంఘన';

  @override
  String get reportReasonChildSafetySubtitle =>
      'మైనర్‌ల భద్రత గురించిన సాధారణ ఆందోళనలు';

  @override
  String get reportReasonCsam => 'పిల్లల లైంగిక దుర్వినియోగం';

  @override
  String get reportReasonCsamSubtitle =>
      'మైనర్‌లపై లైంగిక వేధింపులను వర్ణించే కంటెంట్';

  @override
  String get reportReasonUnderageUser => 'వినియోగదారు 16 ఏళ్లలోపు కనిపిస్తారు';

  @override
  String get reportReasonUnderageUserSubtitle =>
      'ఖాతాదారుడు వయస్సు తక్కువగా ఉన్నట్లు కనిపిస్తోంది';

  @override
  String get reportReasonAiGenerated => 'AI-సృష్టించిన కంటెంట్';

  @override
  String get reportReasonAiGeneratedSubtitle => 'అనుమానిత AI-ఉత్పత్తి కంటెంట్';

  @override
  String get reportReasonOther => 'ఇతర పాలసీ ఉల్లంఘన';

  @override
  String get reportReasonOtherSubtitle => 'ఉల్లంఘనలు పైన జాబితా చేయబడలేదు';

  @override
  String get reportFailed =>
      'కంటెంట్‌ని నివేదించడంలో విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get reportReceivedTitle => 'రిపోర్ట్ సేవ్ అయింది';

  @override
  String get reportReceivedThankYou =>
      'Divineని సురక్షితంగా ఉంచడంలో సహాయం చేసినందుకు ధన్యవాదాలు.';

  @override
  String get reportReceivedReviewNotice =>
      'నువ్వు ఇంటర్నెట్‌కు కనెక్ట్ అయినప్పుడు మేము దాన్ని ఆటోమేటిక్‌గా పంపుతాం. మా బృందం మీ నివేదికను సమీక్షించి తగిన చర్య తీసుకుంటుంది. మీరు ప్రత్యక్ష సందేశం ద్వారా నవీకరణలను స్వీకరించవచ్చు.';

  @override
  String get reportContactModeration => 'మోడరేషన్ బృందానికి సందేశం పంపండి';

  @override
  String get reportLearnMoreAt => 'ఇక్కడ మరింత తెలుసుకోండి';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => 'మూసివేయండి';

  @override
  String listVideoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countవీడియోలు',
      one: '$countవీడియో',
    );
    return '$_temp0';
  }

  @override
  String listByAuthor(String name) {
    return '$name ద్వారా';
  }

  @override
  String get listDone => 'పూర్తయింది';

  @override
  String get listErrorLoading => 'జాబితాలను లోడ్ చేయడంలో లోపం';

  @override
  String get listCreateNewList => 'కొత్త జాబితాను సృష్టించండి';

  @override
  String get listTypeSheetTitle => 'కొత్త జాబితా';

  @override
  String get listTypeVideoList => 'వీడియో జాబితా';

  @override
  String get listTypePeopleList => 'వ్యక్తుల జాబితా';

  @override
  String get listNewPeopleList => 'కొత్త వ్యక్తుల జాబితా';

  @override
  String get listNameLabel => 'జాబితా పేరు';

  @override
  String get listDescriptionLabel => 'వివరణ (ఐచ్ఛికం)';

  @override
  String get listPrivateListSubtitle =>
      'వీడియోలు ప్రైవేట్‌గా ఉంటాయి. పేరు, వివరణ, ట్యాగ్‌లు మరియు కవర్ కనిపించేలా ఉంటాయి.';

  @override
  String get listVisibilityPublic => 'పబ్లిక్';

  @override
  String get listVisibilityPrivate => 'ప్రైవేట్';

  @override
  String get profileListsEmpty =>
      'ఇంకా జాబితాలు లేవు. మీరు కలిసి ఉంచాలనుకుంటున్న లూప్‌ల కోసం ఒకదాన్ని తయారు చేయండి.';

  @override
  String get seriesCoverLabel => 'కవర్';

  @override
  String get seriesCoverPickerTitle => 'కవర్‌ను ఎంచుకోండి';

  @override
  String get seriesEditInfoAction => 'సిరీస్ సమాచారాన్ని సవరించండి';

  @override
  String get seriesNameLabel => 'సిరీస్ పేరు';

  @override
  String get seriesMakePublicSubtitle => 'ఇతరులు ఈ సిరీస్‌ను చూడనివ్వండి';

  @override
  String get seriesSaveVideoAction => 'ఒకే వీడియోగా సేవ్ చేయండి';

  @override
  String get seriesSaveVideoBody => 'మీ ఎపిసోడ్‌లన్నీ వరుసగా, ఒకే వీడియోలో.';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return 'ప్రస్తుతం $totalలో $available ఎపిసోడ్‌లు మాత్రమే అందుబాటులో ఉన్నాయి. మిగతావి వీడియోలో ఉండవు.';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'ఎపిసోడ్‌లు డౌన్‌లోడ్ అవుతున్నాయి: $totalలో $done';
  }

  @override
  String get seriesSaveVideoJoining => 'మీ ఎపిసోడ్‌లను కలుపుతున్నాం';

  @override
  String get seriesSaveVideoKeepOpen =>
      'పూర్తయ్యే వరకు Divineను తెరిచి ఉంచండి.';

  @override
  String get seriesSaveVideoDownloadFailed =>
      'అన్ని ఎపిసోడ్‌లను డౌన్‌లోడ్ చేయలేకపోయాము. మీ కనెక్షన్‌ను తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get seriesSaveVideoFailed =>
      'మీ సిరీస్‌ను ఒకే వీడియోగా సేవ్ చేయలేకపోయాము. మళ్లీ ప్రయత్నించండి.';

  @override
  String get seriesEditVideoAction => 'సేవ్ చేసే ముందు ఎడిట్ చేయండి';

  @override
  String get seriesEditVideoPreparing => 'మీ ఎపిసోడ్‌లను సిద్ధం చేస్తున్నాం';

  @override
  String get seriesEditVideoFailed =>
      'మీ సిరీస్‌ను ఎడిటర్‌లో తెరవలేకపోయాము. మళ్లీ ప్రయత్నించండి.';

  @override
  String get seriesDeleteAction => 'సిరీస్‌ను తొలగించండి';

  @override
  String get seriesDeleteConfirmTitle => 'సిరీస్‌ను తొలగించాలా?';

  @override
  String get seriesDeleteConfirmBody =>
      'ఇది రిలేల నుండి సిరీస్‌ను తీసివేస్తుంది. సిరీస్‌లోని వీడియోలు తొలగించబడవు.';

  @override
  String get seriesDeleteFailed => 'సిరీస్‌ను తొలగించడం సాధ్యపడలేదు';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      'సేవ్ చేస్తే మీరు ఎంచుకున్న కవర్ తీసివేయబడుతుంది. ఎపిసోడ్‌ల జాబితాను మీరు మాత్రమే చూడగలరు. పేరు, వివరణ మరియు ట్యాగ్‌లు కనిపించేలా ఉంటాయి.';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      'సేవ్ చేస్తే మీరు ఎంచుకున్న కవర్ తీసివేయబడుతుంది. మీరు మాత్రమే చూడగలిగేలా ఎపిసోడ్‌ల జాబితా గుప్తీకరించబడుతుంది. పేరు, వివరణ మరియు ట్యాగ్‌లు కనిపిస్తాయి మరియు ఇంతకు ముందు భాగస్వామ్యం చేసిన కాపీలు అలాగే ఉండవచ్చు.';

  @override
  String get seriesEditTitle => 'సిరీస్‌ను సవరించండి';

  @override
  String get listEditTitle => 'జాబితాను సవరించండి';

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
  String get listShareButton => 'భాగస్వామ్యం చేయండి';

  @override
  String get listManageButton => 'నిర్వహించండి';

  @override
  String get peopleListsManagePeopleButton => 'వ్యక్తులను నిర్వహించండి';

  @override
  String get listShareFailed =>
      'ఈ జాబితాను భాగస్వామ్యం చేయడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get listSave => 'సేవ్ చేయండి';

  @override
  String get listContinue => 'కొనసాగించండి';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed =>
      'ఈ జాబితాను నవీకరించడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get listMakePrivateTitle => 'ఈ జాబితాను ప్రైవేట్‌గా చేయాలా?';

  @override
  String get listMakePrivateWarning =>
      'దీని వీడియోలు గుప్తీకరించబడతాయి కాబట్టి మీరు మాత్రమే వాటిని చూడగలరు. పేరు, వివరణ, ట్యాగ్‌లు మరియు కవర్ కనిపిస్తాయి మరియు ఇంతకు ముందు భాగస్వామ్యం చేసిన కాపీలు అలాగే ఉండవచ్చు.';

  @override
  String get listMakePublicTitle => 'ఈ జాబితాను పబ్లిక్‌గా చేయాలా?';

  @override
  String get listMakePublicWarning =>
      'లింక్‌ని కలిగి ఉన్న ఎవరైనా ఈ జాబితాను మరియు దాని వీడియోలను చూడగలరు.';

  @override
  String listShareSubject(String name) {
    return 'Divineలో $name';
  }

  @override
  String get listCreate => 'సృష్టించు';

  @override
  String get listCreateFailed => 'జాబితాను రూపొందించడంలో విఫలమైంది';

  @override
  String get keyManagementTitle => 'Nostr కీలు';

  @override
  String get keyManagementWhatAreKeys => 'Nostr కీలు అంటే ఏమిటి?';

  @override
  String get keyManagementExplanation =>
      'మీ Nostr గుర్తింపు ఒక క్రిప్టోగ్రాఫిక్ కీ జత: రహస్యం!\n\nమీ nsec ఏదైనా Nostr యాప్‌లో మీ ఖాతాను యాక్సెస్ చేయడానికి మిమ్మల్ని అనుమతిస్తుంది.';

  @override
  String get keyManagementImportTitle => 'ఇప్పటికే ఉన్న కీని దిగుమతి చేయండి';

  @override
  String get keyManagementImportSubtitle =>
      'ఇప్పటికే Nostr ఖాతా ఉందా? దీన్ని ఇక్కడ యాక్సెస్ చేయడానికి మీ ప్రైవేట్ కీని (nsec) అతికించండి.';

  @override
  String get keyManagementImportButton => 'దిగుమతి కీ';

  @override
  String get keyManagementImportWarning =>
      'ఇది మీ ప్రస్తుత కీని భర్తీ చేస్తుంది!';

  @override
  String get keyManagementBackupTitle => 'మీ కీని బ్యాకప్ చేయండి';

  @override
  String get keyManagementBackupSubtitle =>
      'ఇతర Nostr యాప్‌లలో మీ ఖాతాను ఉపయోగించడానికి మీ ప్రైవేట్ కీ (nsec)ని సేవ్ చేయండి.';

  @override
  String get keyManagementCopyNsec => 'నా ప్రైవేట్ కీని కాపీ చేయండి (nsec)';

  @override
  String get keyManagementNeverShare =>
      'మీ nsecని ఎవరితోనూ భాగస్వామ్యం చేయవద్దు!';

  @override
  String get keyManagementKeycastRemoteSigning =>
      'మీ కీ ఈ పరికరంలో కాకుండా Divine లాగిన్ సేవలో ఉంటుంది. మీ పాస్‌వర్డ్‌ను నిర్ధారించండి మరియు మేము దానిని మీ కోసం తీసుకువస్తాము.';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      'మీ కీ Divine యొక్క లాగిన్ సేవ ద్వారా ఉంచబడుతుంది. మీ ఖాతా పాస్‌వర్డ్‌ని నమోదు చేయండి మరియు మేము దానిని పొందుతాము.';

  @override
  String get keyManagementKeycastCopyKey => 'కాపీ కీ';

  @override
  String get keyManagementKeycastCopyBlocked =>
      'మీ పరికరం కాపీని బ్లాక్ చేసింది, కాబట్టి మీ కీ క్లిప్‌బోర్డ్‌కు చేరలేదు.';

  @override
  String get keyManagementKeycastWrongPassword =>
      'ఆ పాస్‌వర్డ్ సరిపోలలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      'చాలా ప్రయత్నాలు చేసారు. దీన్ని మూసివేసి మళ్లీ ప్రారంభించండి.';

  @override
  String get keyManagementKeycastRateLimited =>
      'చాలా కీలక అభ్యర్థనలు. కొన్ని నిమిషాలు వేచి ఉండి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get keyManagementKeycastSignInAgain =>
      'మీ సెషన్ గడువు ముగిసింది. మీ కీని కాపీ చేయడానికి మళ్లీ సైన్ ఇన్ చేయండి.';

  @override
  String get keyManagementKeycastEmailUnverified =>
      'మీ కీని కాపీ చేయడానికి ముందు మీ ఇమెయిల్ చిరునామాను ధృవీకరించండి.';

  @override
  String get keyManagementKeycastDenied =>
      'Divine ఈ ఖాతా కీలను చూసుకుంటుంది, కాబట్టి వాటిని ఇక్కడ కాపీ చేయడం సాధ్యం కాదు.';

  @override
  String get keyManagementKeycastNoKey =>
      'ఈ ఖాతా కోసం రికార్డ్‌లో కీ ఏదీ లేదు.';

  @override
  String get keyManagementKeycastGenericFailure =>
      'లాగిన్ సేవను చేరుకోలేకపోయింది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get keyManagementRestrictedTitle =>
      'మీ కీలు Divine ద్వారా నిర్వహించబడుతున్నాయి';

  @override
  String get keyManagementRestrictedBody =>
      'మీ ఖాతాను సురక్షితంగా ఉంచడానికి, కీ బ్యాకప్ మరియు వేరే కీని దిగుమతి చేయడం ఇక్కడ అందుబాటులో లేదు.';

  @override
  String get keyManagementPasteKey => 'దయచేసి మీ ప్రైవేట్ కీని అతికించండి';

  @override
  String get keyManagementInvalidFormat =>
      'చెల్లని కీ ఫార్మాట్. తప్పనిసరిగా \"nsec1\"తో ప్రారంభం కావాలి';

  @override
  String get keyManagementConfirmImportTitle => 'ఈ కీని దిగుమతి చేయాలా?';

  @override
  String get keyManagementConfirmImportBody =>
      'ఇది మీ ప్రస్తుత గుర్తింపును దిగుమతి చేసుకున్న దానితో భర్తీ చేస్తుంది.';

  @override
  String get keyManagementImportConfirm => 'దిగుమతి';

  @override
  String get keyManagementImportSuccess => 'కీ విజయవంతంగా దిగుమతి చేయబడింది!';

  @override
  String get keyManagementImportFailed =>
      'కీని దిగుమతి చేయడంలో విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get keyManagementExportSuccess =>
      'ప్రైవేట్ కీ క్లిప్‌బోర్డ్‌కి కాపీ చేయబడింది!\n\nదాన్ని ఎక్కడైనా సురక్షితంగా నిల్వ చేయండి.';

  @override
  String get keyManagementExportFailed =>
      'కీని ఎగుమతి చేయడంలో విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.';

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
  String get keyManagementYourPublicKeyLabel => 'మీ పబ్లిక్ కీ (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => 'పబ్లిక్ కీని కాపీ చేయండి';

  @override
  String get keyManagementPublicKeyCopied => 'పబ్లిక్ కీ కాపీ చేయబడింది';

  @override
  String get saveOriginalSavedToCameraRoll => 'కెమెరా రోల్‌కి సేవ్ చేయబడింది';

  @override
  String get saveOriginalShare => 'భాగస్వామ్యం చేయండి';

  @override
  String get saveOriginalDone => 'పూర్తయింది';

  @override
  String get saveOriginalPhotosAccessNeeded => 'ఫోటోల యాక్సెస్ అవసరం';

  @override
  String get saveOriginalPhotosAccessMessage =>
      'వీడియోలను సేవ్ చేయడానికి, సెట్టింగ్‌లలో ఫోటోల యాక్సెస్‌ను అనుమతించండి.';

  @override
  String get saveOriginalOpenSettings => 'సెట్టింగ్‌లను తెరవండి';

  @override
  String get saveOriginalNotNow => 'ఇప్పుడు కాదు';

  @override
  String get saveOriginalDownloadFailed => 'డౌన్‌లోడ్ విఫలమైంది';

  @override
  String get saveOriginalDismiss => 'తీసివేయండి';

  @override
  String get saveOriginalDownloadingVideo => 'వీడియో డౌన్‌లోడ్ అవుతోంది';

  @override
  String get saveOriginalSavingToCameraRoll => 'కెమెరా రోల్‌కు సేవ్ చేస్తోంది';

  @override
  String get saveOriginalFetchingVideo =>
      'నెట్‌వర్క్ నుండి వీడియోని పొందుతోంది...';

  @override
  String get saveOriginalSavingVideo =>
      'ఒరిజినల్ వీడియోని మీ కెమెరా రోల్‌లో సేవ్ చేస్తోంది...';

  @override
  String get soundTitle => 'ధ్వని';

  @override
  String get soundOriginalSound => 'అసలు ధ్వని';

  @override
  String get soundSourceVideo => 'మూల వీడియో';

  @override
  String get soundNoVideosYet => 'ఇంకా వీడియోలు లేవు';

  @override
  String get soundBeFirstToUse => 'ఈ ధ్వనిని ఉపయోగించిన మొదటి వ్యక్తి అవ్వండి!';

  @override
  String get soundFailedToLoadVideos => 'వీడియోలను లోడ్ చేయడంలో విఫలమైంది';

  @override
  String get soundRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get soundVideosUnavailable => 'వీడియోలు అందుబాటులో లేవు';

  @override
  String get soundCouldNotLoadDetails =>
      'వీడియో వివరాలను లోడ్ చేయడం సాధ్యపడలేదు';

  @override
  String get soundPreview => 'ప్రివ్యూ';

  @override
  String get soundStop => 'ఆపు';

  @override
  String get soundUseSound => 'సౌండ్ ఉపయోగించండి';

  @override
  String get soundNoVideoCount => 'ఇంకా వీడియోలు లేవు';

  @override
  String get soundOneVideo => '1 వీడియో';

  @override
  String soundVideoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countవీడియోలు',
      one: '$countవీడియో',
    );
    return '$_temp0';
  }

  @override
  String get soundUnableToPreview =>
      'ధ్వనిని ప్రివ్యూ చేయడం సాధ్యపడలేదు - ఆడియో అందుబాటులో లేదు';

  @override
  String get soundPreviewFailed =>
      'ప్రివ్యూని ప్లే చేయడంలో విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get soundViewSource => 'మూలాన్ని వీక్షించండి';

  @override
  String get soundCreditEdited => 'సవరించబడింది';

  @override
  String get soundCloseTooltip => 'మూసివేయండి';

  @override
  String get legalTitle => 'చట్టపరమైన';

  @override
  String get legalTermsOfService => 'సేవా నిబంధనలు';

  @override
  String get legalTermsOfServiceSubtitle => 'వినియోగ నిబంధనలు మరియు షరతులు';

  @override
  String get legalPrivacyPolicy => 'గోప్యతా విధానం';

  @override
  String get legalPrivacyPolicySubtitle => 'మేము మీ డేటాను ఎలా నిర్వహిస్తాము';

  @override
  String get legalSafetyStandards => 'భద్రతా ప్రమాణాలు';

  @override
  String get legalSafetyStandardsSubtitle => 'సంఘం మార్గదర్శకాలు మరియు భద్రత';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => 'కాపీరైట్ మరియు తొలగింపు విధానం';

  @override
  String get legalOpenSourceLicenses => 'ఓపెన్ సోర్స్ లైసెన్స్‌లు';

  @override
  String get legalOpenSourceLicensesSubtitle =>
      'థర్డ్-పార్టీ ప్యాకేజీ అట్రిబ్యూషన్‌లు';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return 'తెరవడం సాధ్యపడలేదు $pageName';
  }

  @override
  String get categoryAction => 'చర్య';

  @override
  String get categoryAdventure => 'సాహసం';

  @override
  String get categoryAnimals => 'జంతువులు';

  @override
  String get categoryAnimation => 'యానిమేషన్';

  @override
  String get categoryArchitecture => 'ఆర్కిటెక్చర్';

  @override
  String get categoryArt => 'కళ';

  @override
  String get categoryAutomotive => 'ఆటోమోటివ్';

  @override
  String get categoryAwardShow => 'అవార్డ్ షో';

  @override
  String get categoryAwards => 'అవార్డులు';

  @override
  String get categoryBaseball => 'బేస్‌బాల్';

  @override
  String get categoryBasketball => 'బాస్కెట్‌బాల్';

  @override
  String get categoryBeauty => 'అందం';

  @override
  String get categoryBeverage => 'పానీయం';

  @override
  String get categoryCars => 'కార్లు';

  @override
  String get categoryCelebration => 'వేడుక';

  @override
  String get categoryCelebrities => 'ప్రముఖులు';

  @override
  String get categoryCelebrity => 'సెలబ్రిటీ';

  @override
  String get categoryCityscape => 'సిటీస్కేప్';

  @override
  String get categoryComedy => 'కామెడీ';

  @override
  String get categoryConcert => 'కచేరీ';

  @override
  String get categoryCooking => 'వంట';

  @override
  String get categoryCostume => 'కాస్ట్యూమ్';

  @override
  String get categoryCrafts => 'క్రాఫ్ట్స్';

  @override
  String get categoryCrime => 'నేరం';

  @override
  String get categoryCulture => 'సంస్కృతి';

  @override
  String get categoryDance => 'డాన్స్';

  @override
  String get categoryDiy => 'DIY';

  @override
  String get categoryDrama => 'డ్రామా';

  @override
  String get categoryEducation => 'విద్య';

  @override
  String get categoryEmotional => 'భావోద్వేగ';

  @override
  String get categoryEmotions => 'భావోద్వేగాలు';

  @override
  String get categoryEntertainment => 'వినోదం';

  @override
  String get categoryEvent => 'ఈవెంట్';

  @override
  String get categoryFamily => 'కుటుంబం';

  @override
  String get categoryFans => 'అభిమానులు';

  @override
  String get categoryFantasy => 'ఫాంటసీ';

  @override
  String get categoryFashion => 'శైలి';

  @override
  String get categoryFestival => 'పండుగ';

  @override
  String get categoryFilm => 'ఫిల్మ్';

  @override
  String get categoryFitness => 'ఫిట్‌నెస్';

  @override
  String get categoryFood => 'ఆహారం';

  @override
  String get categoryFootball => 'ఫుట్‌బాల్';

  @override
  String get categoryFurniture => 'ఫర్నిచర్';

  @override
  String get categoryGaming => 'గేమింగ్';

  @override
  String get categoryGolf => 'గోల్ఫ్';

  @override
  String get categoryGrooming => 'గ్రూమింగ్';

  @override
  String get categoryGuitar => 'గిటార్';

  @override
  String get categoryHalloween => 'హాలోవీన్';

  @override
  String get categoryHealth => 'ఆరోగ్యం';

  @override
  String get categoryHockey => 'హాకీ';

  @override
  String get categoryHoliday => 'సెలవు';

  @override
  String get categoryHome => 'హోమ్';

  @override
  String get categoryHomeImprovement => 'గృహ మెరుగుదల';

  @override
  String get categoryHorror => 'హర్రర్';

  @override
  String get categoryHospital => 'హాస్పిటల్';

  @override
  String get categoryHumor => 'హాస్యం';

  @override
  String get categoryInteriorDesign => 'ఇంటీరియర్ డిజైన్';

  @override
  String get categoryInterview => 'ఇంటర్వ్యూ';

  @override
  String get categoryKids => 'పిల్లలు';

  @override
  String get categoryLifestyle => 'జీవనశైలి';

  @override
  String get categoryMagic => 'మ్యాజిక్';

  @override
  String get categoryMakeup => 'మేకప్';

  @override
  String get categoryMedical => 'మెడికల్';

  @override
  String get categoryMusic => 'సంగీతం';

  @override
  String get categoryMystery => 'మిస్టరీ';

  @override
  String get categoryNature => 'ప్రకృతి';

  @override
  String get categoryNews => 'వార్తలు';

  @override
  String get categoryOutdoor => 'అవుట్‌డోర్';

  @override
  String get categoryParty => 'పార్టీ';

  @override
  String get categoryPeople => 'వ్యక్తులు';

  @override
  String get categoryPerformance => 'పనితీరు';

  @override
  String get categoryPets => 'పెంపుడు జంతువులు';

  @override
  String get categoryPolitics => 'రాజకీయాలు';

  @override
  String get categoryPrank => 'చిలిపి';

  @override
  String get categoryPranks => 'చిలిపి పనులు';

  @override
  String get categoryRealityShow => 'రియాలిటీ షో';

  @override
  String get categoryRelationship => 'సంబంధం';

  @override
  String get categoryRelationships => 'సంబంధాలు';

  @override
  String get categoryRomance => 'శృంగారం';

  @override
  String get categorySchool => 'స్కూల్';

  @override
  String get categoryScienceFiction => 'సైన్స్ ఫిక్షన్';

  @override
  String get categorySelfie => 'సెల్ఫీ';

  @override
  String get categoryShopping => 'షాపింగ్';

  @override
  String get categorySkateboarding => 'స్కేట్‌బోర్డింగ్';

  @override
  String get categorySkincare => 'చర్మ సంరక్షణ';

  @override
  String get categorySoccer => 'సాకర్';

  @override
  String get categorySocialGathering => 'సామాజిక సేకరణ';

  @override
  String get categorySocialMedia => 'సోషల్ మీడియా';

  @override
  String get categorySports => 'క్రీడలు';

  @override
  String get categoryTalkShow => 'టాక్ షో';

  @override
  String get categoryTech => 'టెక్';

  @override
  String get categoryTechnology => 'టెక్నాలజీ';

  @override
  String get categoryTelevision => 'టెలివిజన్';

  @override
  String get categoryToys => 'బొమ్మలు';

  @override
  String get categoryTransportation => 'రవాణా';

  @override
  String get categoryTravel => 'ప్రయాణం';

  @override
  String get categoryUrban => 'అర్బన్';

  @override
  String get categoryViolence => 'హింస';

  @override
  String get categoryVlog => 'వ్లాగ్';

  @override
  String get categoryVlogging => 'వ్లాగింగ్';

  @override
  String get categoryWrestling => 'రెజ్లింగ్';

  @override
  String get profileSetupUploadStaged =>
      'అప్‌లోడ్ చేయబడింది — దరఖాస్తు చేయడానికి సేవ్ చేయి నొక్కండి';

  @override
  String inboxBlockedUser(String displayName) {
    return 'నిరోధించబడింది $displayName';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return 'అన్‌బ్లాక్ చేయబడింది $displayName';
  }

  @override
  String get inboxRemovedConversation => 'సంభాషణ తీసివేయబడింది';

  @override
  String get inboxRestorePausedTitle =>
      'కొన్ని చాట్‌ల పునరుద్ధరణ పూర్తి కాలేదు';

  @override
  String get conversationRestorePausedTitle =>
      'ఈ చాట్ పునరుద్ధరణ పూర్తి కాలేదు';

  @override
  String get inboxRestoreRetryAction => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get inboxRestoringMessages => 'మీ సందేశాలను పునరుద్ధరిస్తోంది…';

  @override
  String get inboxEmptyTitle => 'ఇంకా సందేశాలు లేవు';

  @override
  String get inboxEmptySubtitle => 'ఆ + బటన్ కాటు వేయదు.';

  @override
  String get inboxLoadErrorTitle => 'సందేశాలు లోడ్ కాలేదు';

  @override
  String get inboxLoadErrorSubtitle =>
      'మీ కనెక్షన్‌ని తనిఖీ చేసి, మరొకసారి ప్రయత్నించండి.';

  @override
  String get inboxFilterAll => 'అన్నీ';

  @override
  String get inboxFilterUnread => 'చదవలేదు';

  @override
  String get dmBlockedThreadTitle => 'మీరు ఈ ఖాతాను బ్లాక్ చేసారు';

  @override
  String get dmBlockedThreadBody =>
      'సందేశాలు ఇక్కడ ఉంటాయి కాబట్టి మీరు వాటిని చదవవచ్చు లేదా స్క్రీన్‌షాట్ చేయవచ్చు. ప్రత్యుత్తరం ఇవ్వడానికి అన్‌బ్లాక్ చేయండి.';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return 'మీరు $nameని బ్లాక్ చేసారు';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'మీరు ఇక్కడ $count మందిని బ్లాక్ చేసారు',
      one: 'మీరు ఇక్కడ $count వ్యక్తిని బ్లాక్ చేసారు',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'సందేశాలు ఇక్కడ ఉంటాయి కాబట్టి మీరు వాటిని చదవవచ్చు లేదా స్క్రీన్‌షాట్ చేయవచ్చు. ప్రత్యుత్తరం ఇవ్వడానికి వారి ప్రొఫైల్ నుండి అన్‌బ్లాక్ చేయండి.';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'వారి సందేశాలు ఇక్కడ దాచబడ్డాయి. మీరు పంపేవి వారు ఇప్పటికీ చూడగలరు.',
      one: 'వారి సందేశాలు ఇక్కడ దాచబడ్డాయి. మీరు పంపేవి వారు ఇప్పటికీ చూడగలరు.',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'వారు లేకుండా కొత్త చాట్ ప్రారంభించండి',
      one: 'వారు లేకుండా కొత్త చాట్ ప్రారంభించండి',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => 'దాచబడిన సందేశం';

  @override
  String get dmHiddenMessageShowAction => 'చూపించండి';

  @override
  String get dmUnresolvedThreadTitle => 'ఈ సంభాషణను లోడ్ చేయడం సాధ్యపడలేదు';

  @override
  String get dmUnresolvedThreadBody =>
      'వెనక్కి వెళ్లి దాన్ని మళ్లీ తెరవండి. లోడ్ అయిన తర్వాత మీరు ప్రత్యుత్తరం ఇవ్వవచ్చు.';

  @override
  String get inboxFilterBlocked => 'నిరోధించబడింది';

  @override
  String get inboxBlockedEmptyTitle => 'బ్లాక్ చేయబడిన చాట్‌లు లేవు';

  @override
  String get inboxBlockedEmptySubtitle =>
      'మీరు బ్లాక్ చేసిన ఖాతాలు ఇక్కడ చూపబడతాయి.';

  @override
  String get inboxBlockedNoMessages => 'సందేశాలు లేవు';

  @override
  String get inboxUnreadEmptyTitle => 'మీరంతా పట్టుకున్నారు';

  @override
  String get inboxUnreadEmptySubtitle => 'ప్రస్తుతం చదవని సందేశాలు లేవు.';

  @override
  String get inboxSearchHint => 'సందేశాలను శోధించండి';

  @override
  String get inboxSupportRowTitle => 'Divine మోడరేషన్';

  @override
  String get inboxSupportRowSubtitle =>
      'బగ్‌లు, నియంత్రణ, ఖాతా అంశాలు — మేము వింటున్నాము.';

  @override
  String get inboxSearchEmptyTitle => 'సరిపోలికలు లేవు';

  @override
  String get inboxSearchEmptySubtitle =>
      'వేరే పేరు లేదా పదాన్ని ప్రయత్నించండి.';

  @override
  String inboxActionReport(String displayName) {
    return 'నివేదిక $displayName';
  }

  @override
  String inboxActionBlock(String displayName) {
    return 'బ్లాక్ $displayName';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return 'అన్‌బ్లాక్ చేయండి $displayName';
  }

  @override
  String get inboxActionRemove => 'సంభాషణను తీసివేయండి';

  @override
  String get inboxRemoveConfirmTitle => 'సంభాషణను తీసివేయాలా?';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return 'ఇది వారితో మీ సంభాషణను తీసివేస్తుంది$displayName. వారు మీకు మళ్లీ మెసేజ్ చేస్తే, కొత్త సంభాషణ ప్రారంభమవుతుంది.';
  }

  @override
  String get inboxRemoveConfirmConfirm => 'తీసివేయి';

  @override
  String get inboxCollabInviteCardTitle => 'సహకారి ఆహ్వానం';

  @override
  String get inboxCollabInviteCardUntitledVideo => 'శీర్షికలేని వీడియో';

  @override
  String get clickableTextViewVideoLink => 'వీడియోని వీక్షించండి';

  @override
  String get messageExternalLinkDialogTitle => 'బాహ్య లింక్‌ను తెరవాలా?';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'ఈ లింక్ బాహ్య సైట్‌కి వెళుతుంది మరియు సురక్షితంగా ఉండకపోవచ్చు:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => 'తెరవండి';

  @override
  String get inboxCollabInviteCoPostButton => 'కో-పోస్ట్';

  @override
  String get inboxCollabInviteNotMineButton => 'నాది కాదు';

  @override
  String get inboxCollabInvitePreviewTitle => 'కో-పోస్ట్ ఆహ్వానం';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return 'సహ-పోస్ట్ నుండి ఆహ్వానం $displayName';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      'సహ-పోస్టింగ్ ఈ వీడియోను మీ టైమ్‌లైన్‌కి సహకారంగా జోడిస్తుంది.';

  @override
  String get inboxCollabInviteAcceptedStatus => 'ఆమోదించబడింది';

  @override
  String get inboxCollabInviteIgnoredStatus => 'విస్మరించబడింది';

  @override
  String get inboxCollabInviteAcceptError =>
      'అంగీకరించడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get inboxCollabInviteSentStatus => 'ఆహ్వానం పంపబడింది';

  @override
  String get inboxSharedVideoPreview => 'వీడియోను పంచుకున్నారు';

  @override
  String get inboxFileMessageFile => 'ఫైల్';

  @override
  String get inboxFileMessagePhoto => 'ఫోటో';

  @override
  String get inboxFileMessageUnopenable =>
      'దీన్ని Divineలో ఇంకా తెరవడం సాధ్యం కాదు.';

  @override
  String get inboxFilePreviewFile => 'ఫైల్‌ను పంపారు';

  @override
  String get inboxFilePreviewPhoto => 'ఫోటోను పంపారు';

  @override
  String get inboxFilePreviewVideo => 'వీడియోను పంపారు';

  @override
  String get inboxFilePreviewAudio => 'ఆడియో సందేశాన్ని పంపారు';

  @override
  String get inboxVoiceMessageLabel => 'వాయిస్ సందేశం';

  @override
  String get inboxVoiceMessagePlay => 'వాయిస్ సందేశాన్ని ప్లే చేయండి';

  @override
  String get inboxVoiceMessagePause => 'వాయిస్ సందేశాన్ని పాజ్ చేయండి';

  @override
  String get inboxVoiceMessageLoading => 'వాయిస్ సందేశం లోడ్ అవుతోంది';

  @override
  String get inboxVoiceMessagePosition => 'వాయిస్ సందేశంలో స్థానం';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$durationలో $position';
  }

  @override
  String get inboxVoiceMessageFailed =>
      'ఈ వాయిస్ సందేశాన్ని లోడ్ చేయలేకపోయాం. మళ్లీ ప్రయత్నించడానికి ప్లే నొక్కండి.';

  @override
  String get inboxVoiceMessageGone => 'ఈ వాయిస్ సందేశం ఇక అందుబాటులో లేదు.';

  @override
  String get inboxVoiceMessageUnplayable =>
      'ఈ వాయిస్ సందేశాన్ని ఇక్కడ ప్లే చేయలేరు.';

  @override
  String get inboxConversationCollabInvitePreview => 'సహకారి ఆహ్వానం';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return 'మీరు సహకరించడానికి ఆహ్వానించబడ్డారు $title: $url\n\nని సమీక్షించడానికి మరియు ఆమోదించడానికి Divineని తెరవండి.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return 'మీరు వీడియోలో సహకరించడానికి ఆహ్వానించబడ్డారు: $url\n\nని సమీక్షించడానికి మరియు ఆమోదించడానికి Divineని తెరవండి.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countసహకారి ఆహ్వానాలు పంపలేదు.',
      one: '1 సహకారి ఆహ్వానం పంపలేదు.',
    );
    return 'వీడియో పోస్ట్ చేయబడింది, కానీ $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      'ఈ థ్రెడ్ ఎవరితో ఉందో మేము చెప్పలేకపోయాము. మీ ఇన్‌బాక్స్ నుండి దాన్ని మళ్లీ తెరవండి.';

  @override
  String get dmSendBlockedMessage =>
      'మీరు అధికారిక Divine ఖాతాలకు మాత్రమే సందేశం పంపగలరు';

  @override
  String get dmSendBlockedRetiredMessage =>
      'ఈ సంభాషణను ఎవరూ చదవడం లేదు. బదులుగా Divine మోడరేషన్ అని సందేశం పంపండి.';

  @override
  String get dmDeleteRefusedMessage => 'అందరి కోసం తొలగించడం సాధ్యపడలేదు.';

  @override
  String get dmDeleteRefusedDetails =>
      'కొంతమంది ఇప్పటికీ ఈ సందేశాన్ని చూడగలిగే అవకాశం ఉంది.';

  @override
  String get dmRetiredThreadClosedTitle => 'ఈ సంభాషణ మూసివేయబడింది.';

  @override
  String get dmFormerModerationAccountName => 'మునుపటి మోడరేషన్ ఖాతా';

  @override
  String get dmNoteToSelfName => 'నేను';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'ఈ Divine మోడరేషన్ నోటీసు తీసివేయబడదు.';

  @override
  String get dmRetiredThreadClosedBody =>
      'మేము Divine మోడరేషన్‌ని కొత్త ఖాతాకు తరలించాము. దీన్ని ఇకపై ఎవరూ చదవరు.';

  @override
  String get dmRetiredThreadOpenSupport => 'సందేశం Divine మోడరేషన్';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'సందేశాన్ని పంపడం సాధ్యపడలేదు';

  @override
  String get dmResendFailedMessage => 'ఇంకా పంపలేకపోయాం';

  @override
  String get dmSendFailedSubtitle =>
      'దీన్ని ఇప్పుడే మళ్లీ పంపండి లేదా ప్రయత్నాన్ని ఆపివేయండి.';

  @override
  String get dmSendFailedRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get dmSendPartialMessage =>
      'పంపబడింది, కానీ మీ ఇతర పరికరాలకు సమకాలీకరించబడలేదు';

  @override
  String get dmConversationLoadError => 'సందేశాలను లోడ్ చేయడం సాధ్యపడలేదు';

  @override
  String get dmConversationTyping => 'టైప్ చేస్తున్నారు…';

  @override
  String get dmMessageInputHint => 'ఏదైనా చెప్పండి...';

  @override
  String get dmMessageBubbleSentHint => 'సందేశం పంపబడింది';

  @override
  String get dmMessageBubbleReceivedHint => 'సందేశం స్వీకరించబడింది';

  @override
  String get dmMessageBubbleLongPressHint => 'సందేశ చర్యలు';

  @override
  String get dmMessageBubbleFailedTapHint =>
      'ఈ సందేశాన్ని మళ్లీ పంపండి లేదా తొలగించండి';

  @override
  String get dmMessageActionCopyText => 'వచనాన్ని కాపీ చేయండి';

  @override
  String get dmMessageActionCopyVideoUrl => 'వీడియో URLని కాపీ చేయండి';

  @override
  String get dmMessageActionDeleteForEveryone => 'అందరి కోసం తొలగించండి';

  @override
  String get dmMessageActionReport => 'నివేదిక';

  @override
  String get dmMessageActionRetrySend => 'మళ్లీ పంపండి';

  @override
  String get dmMessageActionCancelSend => 'ప్రయత్నించడం ఆపు';

  @override
  String get dmReactionAddCustomA11yLabel =>
      'అనుకూల ఎమోజి ప్రతిచర్యను జోడించండి';

  @override
  String dmReelReplyComposerHint(String name) {
    return 'సందేశం $name…';
  }

  @override
  String get dmReelReplyComposerHintSelf => 'మీకు మీరే ప్రత్యుత్తరం ఇవ్వండి...';

  @override
  String get dmReelReplyComposerSemanticLabel =>
      'ఈ రీల్‌కి ప్రత్యుత్తరం ఇవ్వండి';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'మీ ప్రశ్నకు సమాధానం ఇచ్చారు: $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return 'మీరు సమాధానం ఇచ్చారు: $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => 'వీడియోతో సమాధానం ఇవ్వండి';

  @override
  String get dmReelReplyViewChat => 'చాట్‌ని వీక్షించండి';

  @override
  String get dmReelReplySentAnnouncement => 'ప్రత్యుత్తరం పంపబడింది';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return 'ప్రతిస్పందించారు $emoji';
  }

  @override
  String get dmReelReplyFailed => 'పంపడం సాధ్యపడలేదు';

  @override
  String get dmReelReplyUnverified => 'పంపినట్లు నిర్ధారించడం సాధ్యపడలేదు';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'మీ స్పందన: $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$nameదీనితో ప్రతిస్పందించారు $emoji';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'ప్రతిస్పందనను పంపుతోంది: $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return 'మీ $emoji ప్రతిచర్యను పంపడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించడానికి రెండుసార్లు నొక్కండి';
  }

  @override
  String get dmReactionChipRetryAnnouncement =>
      'ప్రతిచర్యను మళ్లీ ప్రయత్నిస్తోంది';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      'మరొక ప్రతిస్పందనను జోడించే ముందు మీ మునుపటి ప్రతిస్పందనను తొలగించడం పూర్తి చేయండి.';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'ప్రతిచర్యలు';

  @override
  String get dmReactionsViewA11yLabel => 'ఎవరు స్పందించారో చూడండి';

  @override
  String get dmReactionRemoveAction => 'తీసివేయి';

  @override
  String get dmReactionRetryAction => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get dmFormatBold => 'బోల్డ్';

  @override
  String get dmFormatItalic => 'ఇటాలిక్';

  @override
  String get dmFormatStrikethrough => 'స్ట్రైక్‌త్రూ';

  @override
  String get dmFormatCode => 'కోడ్';

  @override
  String get dmStatusFailed => 'పంపడంలో విఫలమైంది';

  @override
  String get dmStatusNotSentToEveryone => 'అందరికీ పంపబడలేదు';

  @override
  String get dmStatusNotSent => 'పంపబడలేదు';

  @override
  String get inboxConversationActionsSheetLabel => 'సంభాషణ చర్యలు';

  @override
  String inboxConversationTileLabel(String displayName) {
    return '$displayNameసంభాషణ';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return 'చదవలేదు, $displayNameసంభాషణ';
  }

  @override
  String get inboxConversationTileLongPressHint => 'సంభాషణ చర్యలను చూపు';

  @override
  String get exploreSearchHint => 'శోధన...';

  @override
  String categoryVideoCount(int countValue, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      countValue,
      locale: localeName,
      other: '$countవీడియోలు',
      one: '$countవీడియో',
    );
    return '$_temp0';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'సభ్యత్వాన్ని నవీకరించడంలో విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get curatedListEmptyTitle => 'ఈ జాబితాలో వీడియోలు లేవు';

  @override
  String get curatedListEmptySubtitle =>
      'ప్రారంభించడానికి కొన్ని వీడియోలను జోడించండి';

  @override
  String get curatedListLoadingVideos => 'వీడియోలు లోడ్ అవుతోంది...';

  @override
  String get curatedListFailedToLoad => 'జాబితాను లోడ్ చేయడంలో విఫలమైంది';

  @override
  String get curatedListVideoNotAvailable => 'వీడియో అందుబాటులో లేదు';

  @override
  String get curatedListActionsTooltip => 'జాబితా చర్యలు';

  @override
  String get curatedListDeleteConfirmTitle => 'జాబితాను తొలగించాలా?';

  @override
  String get curatedListDeleteConfirmBody =>
      'ఇది రిలేల నుండి జాబితాను తీసివేస్తుంది. జాబితాలోని వీడియోలు తొలగించబడవు.';

  @override
  String get curatedListDeletedSnack => 'తొలగించబడిన జాబితా';

  @override
  String get curatedListDeleteFailed => 'జాబితాను తొలగించడం సాధ్యపడలేదు';

  @override
  String get peopleListsActionsTooltip => 'జాబితా చర్యలు';

  @override
  String get listDeleteAction => 'జాబితాను తొలగించండి';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => 'జాబితాను తొలగించాలా?';

  @override
  String get peopleListsDeleteConfirmBody =>
      'ఇది అందరి కోసం జాబితాను తీసివేస్తుంది. అందులోని వ్యక్తులు అన్ ఫాలో అవ్వరు.';

  @override
  String get peopleListsDeleteFailed => 'జాబితాను తొలగించడం సాధ్యపడలేదు';

  @override
  String get commonRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get commonSomethingWentWrong => 'ఏదో తప్పు జరిగింది';

  @override
  String get commonDelete => 'తొలగించు';

  @override
  String get commonCancel => 'రద్దు';

  @override
  String get commonBack => 'వెనుకకు';

  @override
  String get commonReload => 'మళ్లీ లోడ్ చేయండి';

  @override
  String get commonClose => 'మూసివేయండి';

  @override
  String get commonNotNow => 'ఇప్పుడు కాదు';

  @override
  String get commonLoading => 'లోడ్ అవుతోంది';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'కవర్‌ను అప్‌డేట్ చేయడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement => 'కవర్ నవీకరించబడింది';

  @override
  String get videoMetadataC2paMissingTitle =>
      'కంటెంట్ ఆధారాలు లేకుండా పోస్ట్ చేయాలా?';

  @override
  String get videoMetadataC2paMissingBody =>
      'ఈ వీడియోకు మేము కంటెంట్ ఆధారాలను జోడించలేకపోయాము. మళ్లీ ప్రయత్నించడానికి రీజెనరేట్ చేయండి లేదా దాన్ని అలాగే పోస్ట్ చేయండి.';

  @override
  String get videoMetadataC2paMissingNote =>
      'కంటెంట్ ఆధారాలకు ఇంటర్నెట్ కనెక్షన్ అవసరం.';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'కంటెంట్ క్రెడెన్షియల్ సర్వీస్ స్పందించలేదు. ఇది మీ కనెక్షన్ కాదు.';

  @override
  String get videoMetadataC2paMissingRegenerate => 'పునరుత్పత్తి';

  @override
  String get videoMetadataC2paMissingSkip => 'దాటవేయి';

  @override
  String get videoMetadataC2paUnavailableTitle =>
      'ఈ వెర్షన్‌లో కంటెంట్ ఆధారాలు లేవు';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'ఈ Divine వెర్షన్ మీ వీడియోలలో కంటెంట్ ఆధారాలను జోడించలేదు. మీరు వాటిని ఎప్పటిలాగే పోస్ట్ చేయవచ్చు.';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'కంటెంట్ ఆధారాలను జోడించడానికి Zapstore లేదా Google Play నుండి Divineని ఇన్‌స్టాల్ చేయండి.';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'కంటెంట్ ఆధారాలను జోడించడానికి App Store నుండి Divineని ఇన్‌స్టాల్ చేయండి.';

  @override
  String get videoMetadataAnimatedStickersMissingTitle =>
      'యానిమేషన్ డౌన్‌లోడ్ కాలేదు';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return '$names యానిమేషన్‌ను డౌన్‌లోడ్ చేయలేకపోయాం. మళ్లీ ప్రయత్నించండి లేదా స్థిర వెర్షన్‌తో కొనసాగించండి.';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill =>
      'స్థిర వెర్షన్ వాడండి';

  @override
  String get videoMetadataLooksMissingTitle => 'ఎఫెక్ట్ డౌన్‌లోడ్ కాలేదు';

  @override
  String get videoMetadataLooksMissingBody =>
      'ఈ వీడియోలోని ఒక ఎఫెక్ట్‌ను డౌన్‌లోడ్ చేయలేకపోయాం. మళ్లీ ప్రయత్నించండి లేదా అది లేకుండా కొనసాగించండి.';

  @override
  String get videoMetadataLooksMissingLeaveOut =>
      'ఎఫెక్ట్ లేకుండా కొనసాగించండి';

  @override
  String get videoMetadataGenerationFailed => 'జనరేషన్ విఫలమైంది';

  @override
  String get videoMetadataTags => 'ట్యాగ్‌లు';

  @override
  String get videoMetadataExpiration => 'గడువు';

  @override
  String get videoMetadataExpirationNotExpire => 'గడువు ముగియదు';

  @override
  String get videoMetadataExpirationOneDay => '1 రోజు';

  @override
  String get videoMetadataExpirationOneWeek => '1 వారం';

  @override
  String get videoMetadataExpirationOneMonth => '1 నెల';

  @override
  String get videoMetadataExpirationOneYear => '1 సంవత్సరం';

  @override
  String get videoMetadataExpirationOneDecade => '1 దశాబ్దం';

  @override
  String get videoMetadataContentWarnings => 'కంటెంట్ హెచ్చరికలు';

  @override
  String get videoEditorStickers => 'స్టిక్కర్లు';

  @override
  String get trendingTitle => 'ట్రెండింగ్';

  @override
  String get libraryDeleteConfirm => 'తొలగించు';

  @override
  String get libraryWebUnavailableHeadline =>
      'లైబ్రరీ మొబైల్ యాప్‌లో అందుబాటులో ఉంది';

  @override
  String get libraryWebUnavailableDescription =>
      'చిత్తుప్రతులు మరియు క్లిప్‌లు మీ పరికరంలో సేవ్ చేయబడ్డాయి, కాబట్టి వాటిని నిర్వహించడానికి మీ ఫోన్‌లో Divineని తెరవండి.';

  @override
  String get librarySeriesGuideTitle => 'సిరీస్ ఎలా పని చేస్తుంది';

  @override
  String get librarySeriesIntro =>
      'సిరీస్ అంటే ఇతరులు వరుసగా చూడగలిగే మీ వీడియోల సమాహారం.';

  @override
  String get librarySeriesVisibility =>
      'మీరు మొదటి ఎపిసోడ్‌ను జోడించక ముందే మీ సిరీస్ పేరు, వివరణ అందరికీ కనిపిస్తాయి.';

  @override
  String get librarySeriesAddHelp =>
      'మీరు ఇప్పటికే పోస్ట్ చేసిన వీడియోలను అవి ప్లే కావాలనుకునే క్రమంలో ఎంచుకోండి. వీడియోను మరో సిరీస్‌కు తరలిస్తే అది మొదటి సిరీస్ నుంచి తొలగిపోతుంది.';

  @override
  String get librarySeriesPostHelp =>
      '“పోస్ట్ వివరాలు”లో సిరీస్‌ను ఎంచుకోండి. చిత్తుప్రతిని పోస్ట్ చేసినప్పుడే అది ఎపిసోడ్ అవుతుంది.';

  @override
  String get librarySeriesManageHelp =>
      'సిరీస్ వివరాలను సవరించడానికి దానిపై ట్యాప్ చేయండి. సిరీస్ నుంచి ఎపిసోడ్‌ను తీసివేసినా వీడియో మీ ప్రొఫైల్‌లోనే ఉంటుంది.';

  @override
  String get librarySeriesOrderHelp =>
      'ఎపిసోడ్‌ను తరలించడానికి దాని పక్కన ఉన్న ఆరు చుక్కలను లాగండి. ఆపై మార్పులను సేవ్ చేయడానికి టిక్ గుర్తును ట్యాప్ చేయండి. మొదటి వీడియో ఎపిసోడ్ 1 అవుతుంది.';

  @override
  String get librarySeriesSignIn =>
      'సిరీస్‌లను సృష్టించడానికి, నిర్వహించడానికి సైన్ ఇన్ చేయండి.';

  @override
  String get librarySeriesEdit => 'సిరీస్‌ను సవరించండి';

  @override
  String get libraryNoDraftsForSeries => 'జోడించడానికి చిత్తుప్రతులు ఏవీ లేవు';

  @override
  String get librarySeriesAddDrafts => 'చిత్తుప్రతులను జోడించండి';

  @override
  String get libraryTabDrafts => 'చిత్తుప్రతులు';

  @override
  String get libraryTabClips => 'క్లిప్‌లు';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => 'ఇతరుల నుండి';

  @override
  String get libraryScheduledSectionTitle => 'షెడ్యూల్ చేసినవి';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return '$timeకి వెళ్తుంది';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'సర్వర్ కోసం వేచి ఉంది';

  @override
  String get libraryScheduledBadgeFailed => 'వెళ్లలేదు';

  @override
  String get libraryScheduledBadgeUploading => 'అప్‌లోడ్ అవుతోంది';

  @override
  String get libraryScheduledRemoteTitle => 'మరో పరికరంలో షెడ్యూల్ చేయబడింది';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return '$title కోసం మరిన్ని చర్యలు';
  }

  @override
  String get libraryScheduledActionReschedule => 'సమయం మార్చండి';

  @override
  String get libraryScheduledActionPublishNow => 'ఇప్పుడే పోస్ట్ చేయండి';

  @override
  String get libraryScheduledActionRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get libraryScheduledActionCancel => 'పోస్ట్‌ను రద్దు చేయండి';

  @override
  String get libraryScheduledCancelTitle => 'ఈ పోస్ట్‌ను రద్దు చేయాలా?';

  @override
  String get libraryScheduledCancelMessage =>
      'ఇది మీ డ్రాఫ్ట్‌లకు తిరిగి వెళ్తుంది. ఏదీ ప్రచురించబడదు.';

  @override
  String get libraryScheduledCancelConfirm => 'అవును, రద్దు చేయండి';

  @override
  String get libraryScheduledCancelKeep => 'ఉంచండి';

  @override
  String get libraryScheduledCancelledSnackbar =>
      'రద్దు చేయబడింది. ఇది మీ డ్రాఫ్ట్‌లలో తిరిగి ఉంది.';

  @override
  String get libraryScheduledRescheduledSnackbar =>
      'కొత్త సమయానికి మార్చబడింది.';

  @override
  String get libraryScheduledPublishedNowSnackbar => 'పోస్ట్ చేయబడింది.';

  @override
  String get libraryScheduledRetryQueuedSnackbar => 'మళ్లీ ప్రయత్నిస్తోంది.';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar =>
      'ఆలస్యమైంది — అది ఇప్పటికే వెళ్లిపోయింది.';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'రిలేను చేరుకోలేకపోయాం. కాసేపటి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get libraryScheduledActionFailedSnackbar =>
      'అది పని చేయలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get libraryDeleteSelectedClipsTooltip =>
      'ఎంచుకున్న క్లిప్‌లను తొలగించండి';

  @override
  String get libraryCloseSemanticLabel => 'లైబ్రరీని మూసివేయండి';

  @override
  String get libraryStopSelectingClipsSemanticLabel =>
      'క్లిప్‌లను ఎంచుకోవడం ఆపివేయండి';

  @override
  String get librarySelectClipsSemanticLabel => 'క్లిప్‌లను ఎంచుకోండి';

  @override
  String get libraryGridSizeLabel => 'గ్రిడ్ పరిమాణం';

  @override
  String get libraryDisplayOptionsLabel => 'క్రమబద్ధీకరించు & గ్రిడ్ పరిమాణం';

  @override
  String get libraryMoreActionsSemanticLabel => 'మరిన్ని లైబ్రరీ చర్యలు';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countనిలువు వరుసలు',
      one: '1 నిలువు వరుస',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'ఎంచుకోండి';

  @override
  String get librarySortNewestCreation => 'సరికొత్త సృష్టి';

  @override
  String get librarySortOldestCreation => 'పురాతన సృష్టి';

  @override
  String get librarySortLongestClip => 'పొడవైన క్లిప్';

  @override
  String get librarySortShortestClip => 'చిన్నదైన క్లిప్';

  @override
  String get librarySortSquareFirst => 'స్క్వేర్ మొదట';

  @override
  String get librarySortVerticalFirst => 'వర్టికల్ ఫస్ట్';

  @override
  String get libraryDeleteClipsWarning => 'ఈ చర్య రద్దు చేయబడదు.';

  @override
  String get libraryPreparingVideo => 'వీడియోని సిద్ధం చేస్తోంది...';

  @override
  String libraryCreateVideo(int count) {
    return 'వీడియోని సృష్టించండి ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countక్లిప్‌లు',
      one: '1 క్లిప్',
    );
    return '$_temp0కి సేవ్ చేయబడింది $destination';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return '$successCountసేవ్ చేయబడింది, $failureCountవిఫలమైంది';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return 'కి సేవ్ చేయడం సాధ్యపడలేదు $destination';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return '$destinationఅనుమతి నిరాకరించబడింది';
  }

  @override
  String get libraryGalleryImportLabel =>
      'మీ గ్యాలరీ నుండి క్లిప్‌లను జోడించండి';

  @override
  String get libraryGalleryImportExplainerTitle =>
      'మీ క్లిప్‌లను తిరిగి తెచ్చుకోండి';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'Divine కెమెరాతో మీరు చిత్రీకరించిన క్లిప్‌లను మాత్రమే తిరిగి తెచ్చుకోవచ్చు. మీ క్లిప్‌లలో వేరేదీ చేరకుండా ముందుగా ప్రతి దాన్ని C2PAతో ధృవీకరిస్తాం.';

  @override
  String get libraryGalleryImportExplainerButton => 'క్లిప్‌లను ఎంచుకోండి';

  @override
  String get libraryGalleryImportTitle => 'గ్యాలరీ నుండి జోడించండి';

  @override
  String get libraryGalleryImportItemWaiting => 'వేచి ఉంది…';

  @override
  String get libraryGalleryImportItemChecking => 'తనిఖీ చేస్తోంది…';

  @override
  String get libraryGalleryImportItemAdded => 'మీ క్లిప్‌లకు జోడించబడింది';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary =>
      'ఇప్పటికే మీ క్లిప్‌లలో ఉంది';

  @override
  String get libraryGalleryImportItemNotVerified =>
      'Divineతో చిత్రీకరించబడిందని నిర్ధారించలేకపోయాం';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      'ప్రస్తుతం తనిఖీ చేయడం సాధ్యపడలేదు. తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get libraryGalleryImportDone => 'పూర్తయింది';

  @override
  String get librarySaveSelectedClipsTooltip =>
      'ఎంచుకున్న క్లిప్‌లను మీ గ్యాలరీలో సేవ్ చేయండి';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count క్లిప్‌లు వాటి రుజువు లేకుండా సేవ్ అయ్యాయి, కాబట్టి అవి మీ క్లిప్‌లలోకి తిరిగి రాలేవు.',
      one: '1 క్లిప్ దాని రుజువు లేకుండా సేవ్ అయింది, కాబట్టి అది మీ క్లిప్‌లలోకి తిరిగి రాలేదు.',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => 'వివరాలు';

  @override
  String get libraryGallerySaveWarningTitle => 'రుజువు లేకుండా సేవ్ అయ్యాయి';

  @override
  String get libraryGallerySaveWarningIntro =>
      'Divineతో చిత్రీకరించినట్లు రుజువు ఉన్న క్లిప్‌లు మాత్రమే మీ గ్యాలరీ నుండి తిరిగి రాగలవు. ఈ క్లిప్‌ల కాపీలు ఆ రుజువు లేకుండా సేవ్ అయ్యాయి.';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'దీని రుజువును ఇప్పుడు జోడించలేకపోయాం, బహుశా మీరు ఆఫ్‌లైన్‌లో ఉన్నందుకు కావచ్చు. రుజువు ఉన్న కాపీని సేవ్ చేయడానికి మళ్లీ ప్రయత్నించండి.';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'స్టాప్-మోషన్ క్లిప్‌లు ఫోటోలతో తయారవుతాయి, ఫోటోలు రుజువును మోయలేవు.';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'Divine యొక్క ఈ వెర్షన్ క్లిప్‌లకు రుజువును జోడించలేదు.';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'ఈ క్లిప్‌కు రుజువు లేదు, Divine దాన్ని తర్వాత జోడించలేదు.';

  @override
  String get libraryGallerySaveWarningSavedWithProof =>
      'దాని రుజువుతో సేవ్ అయింది';

  @override
  String get libraryGallerySaveSigning => 'మీ క్లిప్‌లకు రుజువు జోడిస్తున్నాం…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$totalలో క్లిప్ $currentని సేవ్ చేస్తున్నాం…',
      one: 'మీ క్లిప్‌ను సేవ్ చేస్తున్నాం…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countక్లిప్‌లు తొలగించబడ్డాయి',
      one: '1 క్లిప్ తొలగించబడింది',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => 'అన్డు';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: 'స్వీయ-తొలగింపులు $daysLeftరోజులు',
      one: 'రేపు స్వయంచాలకంగా తొలగించబడుతుంది',
      zero: 'ఈరోజు స్వయంచాలకంగా తొలగించబడుతుంది',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts => 'డ్రాఫ్ట్‌లను లోడ్ చేయడం సాధ్యపడలేదు';

  @override
  String get libraryCouldNotLoadClips => 'క్లిప్‌లను లోడ్ చేయడం సాధ్యపడలేదు';

  @override
  String get libraryOpenErrorDescription =>
      'మీ లైబ్రరీని తెరిచేటప్పుడు ఏదో తప్పు జరిగింది. మీరు మళ్లీ ప్రయత్నించవచ్చు.';

  @override
  String get libraryNoDraftsYetTitle => 'ఇంకా చిత్తుప్రతులు లేవు';

  @override
  String get libraryNoDraftsYetSubtitle =>
      'మీరు డ్రాఫ్ట్‌గా సేవ్ చేసిన వీడియోలు ఇక్కడ కనిపిస్తాయి';

  @override
  String get libraryNoSavedClipsTitle => 'ఇంకా సేవ్ చేసిన క్లిప్‌లు లేవు';

  @override
  String get libraryNoSavedClipsSubtitle =>
      'మీరు సేవ్ చేసిన ఇతరుల క్లిప్‌లు ఇక్కడ కనిపిస్తాయి.';

  @override
  String get libraryNoClipsYetTitle => 'ఇంకా క్లిప్‌లు లేవు';

  @override
  String get libraryNoClipsYetSubtitle =>
      'మీ రికార్డ్ చేసిన వీడియో క్లిప్‌లు ఇక్కడ కనిపిస్తాయి';

  @override
  String get libraryDraftDeletedSnackbar => 'డ్రాఫ్ట్ తొలగించబడింది';

  @override
  String get libraryDraftDeleteFailedSnackbar =>
      'చిత్తుప్రతిని తొలగించడంలో విఫలమైంది';

  @override
  String get libraryDraftDuplicatedSnackbar => 'డ్రాఫ్ట్ నకిలీ చేయబడింది';

  @override
  String get libraryDraftDuplicateFailedSnackbar =>
      'డ్రాఫ్ట్‌ను నకిలీ చేయడంలో విఫలమైంది';

  @override
  String get libraryDraftInProgressBadge => 'ప్రోగ్రెస్‌లో ఉంది';

  @override
  String get libraryDraftActionPost => 'పోస్ట్';

  @override
  String get libraryDraftActionEdit => 'సవరించండి';

  @override
  String get libraryDraftActionDuplicate => 'నకిలీ';

  @override
  String get libraryDraftActionConvertToClip => 'క్లిప్‌గా మార్చు';

  @override
  String get libraryDraftConvertingToClip => 'క్లిప్‌గా మారుస్తోంది...';

  @override
  String get libraryDraftConvertedToClipSnackbar =>
      'డ్రాఫ్ట్ క్లిప్‌గా మార్చబడింది';

  @override
  String get libraryDraftConvertToClipFailedSnackbar =>
      'డ్రాఫ్ట్‌ను మార్చడంలో విఫలమైంది';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'ఈ డ్రాఫ్ట్‌లోని టెక్స్ట్ మరియు స్టిక్కర్‌లను సిద్ధం చేయడం సాధ్యపడలేదు. దాన్ని ఎడిటర్‌లో తెరిచి, ఆపై మళ్లీ ప్రయత్నించండి.';

  @override
  String get libraryDraftActionShare => 'డ్రాఫ్ట్ షేర్ చేయి';

  @override
  String libraryDraftShareConfirm(String name) {
    return '$nameకు ఎడిట్ చేయగల డ్రాఫ్ట్ పంపాలా?';
  }

  @override
  String get libraryDraftShareNotice =>
      'అసలు క్లిప్‌లు, ఎడిటింగ్ చరిత్ర రెండూ షేర్ అవుతాయి. అందుకున్నవారు మీరు కత్తిరించిన భాగాలను చూడవచ్చు. తమ కాపీని ఎడిట్ చేయవచ్చు, పోస్ట్ చేయవచ్చు లేదా తిరిగి పంపవచ్చు.';

  @override
  String get libraryDraftShareFailed => 'డ్రాఫ్ట్ పంపలేకపోయాం.';

  @override
  String get libraryDraftShareTooLarge =>
      'డ్రాఫ్ట్ పంపడానికి చాలా పెద్దగా ఉంది.';

  @override
  String get dmSharedDraft => 'షేర్ చేసిన డ్రాఫ్ట్';

  @override
  String get dmOpenDraft => 'ఇంపోర్ట్ చేసి ఎడిట్ చేయి';

  @override
  String get dmDraftImportFailed => 'డ్రాఫ్ట్ ఇంపోర్ట్ చేయలేకపోయాం.';

  @override
  String get libraryDraftSent => 'డ్రాఫ్ట్ పంపాం';

  @override
  String get libraryDraftActionDelete => 'డ్రాఫ్ట్‌ను తొలగించండి';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title(కాపీ $number)';
  }

  @override
  String get libraryDeleteDraftTitle => 'డ్రాఫ్ట్‌ను తొలగించండి';

  @override
  String libraryDeleteDraftMessage(String title) {
    return 'మీరు ఖచ్చితంగా తొలగించాలనుకుంటున్నారా \"$title\"?';
  }

  @override
  String get libraryDeleteClipTitle => 'క్లిప్‌ను తొలగించండి';

  @override
  String get libraryDeleteClipMessage =>
      'మీరు ఖచ్చితంగా ఈ క్లిప్‌ని తొలగించాలనుకుంటున్నారా?';

  @override
  String get libraryDeleteClipTrashNote =>
      'క్లిప్ ముందుగా ట్రాష్‌లోకి వెళ్తుంది, కాబట్టి మీరు దాన్ని ఇంకా పునరుద్ధరించవచ్చు.';

  @override
  String libraryClipDuration(String seconds) {
    return '$secondsసె';
  }

  @override
  String get libraryRecordVideo => 'వీడియోను రికార్డ్ చేయండి';

  @override
  String videoClipSemanticLabel(String duration) {
    return 'వీడియో క్లిప్, $durationసెకన్లు';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'ఆర్కైవ్ చేయబడింది. $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'ఇంకా మీ గ్యాలరీలో లేదు. $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'కంటెంట్ ఆధారాలు లేకుండా మీ గ్యాలరీలో ఉంది. $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'స్టాప్-మోషన్ క్లిప్, $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return 'ఎంచుకోబడింది, నంబర్ $position';
  }

  @override
  String get videoClipSemanticValueNotSelected => 'ఎంచుకోబడలేదు';

  @override
  String get videoClipSemanticHintDisabled => 'నిలిపివేయబడింది';

  @override
  String get videoClipSemanticHintSelect => 'ఎంచుకోవడానికి నొక్కండి';

  @override
  String get videoClipSemanticHintDeselect => 'ఎంపికను తీసివేయడానికి నొక్కండి';

  @override
  String get videoClipSemanticHintPreview => 'ప్రివ్యూ చేయడానికి నొక్కండి';

  @override
  String get routerInvalidCreator => 'చెల్లని సృష్టికర్త';

  @override
  String get routerInvalidHashtagRoute => 'హ్యాష్‌ట్యాగ్ మార్గం చెల్లదు';

  @override
  String get categoryGalleryCouldNotLoadVideos =>
      'వీడియోలను లోడ్ చేయడం సాధ్యపడలేదు';

  @override
  String get categoryGalleryNoVideosInCategory => 'ఈ వర్గంలో వీడియోలు లేవు';

  @override
  String get categoryGallerySortOptionsLabel => 'వర్గం క్రమబద్ధీకరణ ఎంపికలు';

  @override
  String get categoryGallerySortHot => 'హాట్';

  @override
  String get categoryGallerySortNew => 'కొత్తది';

  @override
  String get categoryGallerySortClassic => 'క్లాసిక్';

  @override
  String get categoryGallerySortForYou => 'మీ కోసం';

  @override
  String get categoriesCouldNotLoadCategories =>
      'వర్గాలను లోడ్ చేయడం సాధ్యపడలేదు';

  @override
  String get categoriesNoCategoriesAvailable => 'వర్గాలు ఏవీ అందుబాటులో లేవు';

  @override
  String get notificationsEmptyTitle => 'ఇంకా కార్యాచరణ లేదు';

  @override
  String get notificationsEmptySubtitle =>
      'వ్యక్తులు మీ కంటెంట్‌తో పరస్పర చర్య చేసినప్పుడు, మీరు దాన్ని ఇక్కడ చూస్తారు';

  @override
  String get appsPermissionsTitle => 'ఇంటిగ్రేషన్ అనుమతులు';

  @override
  String get appsPermissionsRevoke => 'రద్దు';

  @override
  String get appsPermissionsEmptyTitle =>
      'సేవ్ చేయబడిన ఇంటిగ్రేషన్ అనుమతులు లేవు';

  @override
  String get appsPermissionsEmptySubtitle =>
      'మీరు యాక్సెస్ ఆమోదాన్ని గుర్తుంచుకున్న తర్వాత ఆమోదించబడిన ఇంటిగ్రేషన్‌లు ఇక్కడ కనిపిస్తాయి.';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appNameమీ ఆమోదం కావాలి';
  }

  @override
  String get nostrAppPermissionDescription =>
      'ఈ యాప్ Divine యొక్క పరిశీలించబడిన శాండ్‌బాక్స్ ద్వారా యాక్సెస్‌ను అభ్యర్థిస్తోంది.';

  @override
  String get nostrAppPermissionOrigin => 'మూలం';

  @override
  String get nostrAppPermissionMethod => 'పద్ధతి';

  @override
  String get nostrAppPermissionCapability => 'సామర్థ్యం';

  @override
  String get nostrAppPermissionEventKind => 'ఈవెంట్ రకం';

  @override
  String get nostrAppPermissionAllow => 'అనుమతించండి';

  @override
  String get appsDetailDefaultTitle => 'ఇంటిగ్రేటెడ్ యాప్';

  @override
  String get appsDetailNotFoundTitle => 'ఇంటిగ్రేషన్ కనుగొనబడలేదు';

  @override
  String get appsDetailNotFoundSubtitle =>
      'ఈ ఆమోదించబడిన ఇంటిగ్రేషన్ Divineలో అందుబాటులో ఉండదు.';

  @override
  String get appsDetailHowItWorksTitle => 'ఇది ఎలా పని చేస్తుంది';

  @override
  String get appsDetailHowItWorksBody =>
      'ఇది Divine లోపల రన్ అయ్యే ఆమోదించబడిన మూడవ పక్ష యాప్. Divine ఈ ఏకీకరణ కోసం సమీక్షించబడిన సామర్థ్యాలను మాత్రమే మంజూరు చేస్తుంది మరియు దాని ఆమోదించబడిన మూలాల వెలుపల నావిగేషన్‌ను బ్లాక్ చేస్తుంది.';

  @override
  String get appsDetailAboutTitle => 'గురించి';

  @override
  String get appsDetailPrimaryOriginTitle => 'ప్రాథమిక మూలం';

  @override
  String get appsDetailApprovedOriginsTitle => 'ఆమోదించబడిన మూలాలు';

  @override
  String get appsDetailCapabilitiesTitle => 'అందుబాటులో ఉన్న సామర్థ్యాలు';

  @override
  String get appsDetailAskBeforeTitle => 'ముందు అడగండి';

  @override
  String get appsDetailOpenButton => 'ఓపెన్ ఇంటిగ్రేషన్';

  @override
  String get appsDetailNoneDeclared => 'ఏదీ ఇంకా ప్రకటించబడలేదు';

  @override
  String get appsDirectoryTitle => 'ఇంటిగ్రేటెడ్ యాప్‌లు';

  @override
  String get appsDirectoryIntroTitle => 'ఆమోదించబడిన మూడవ పక్ష యాప్‌లు';

  @override
  String get appsDirectoryIntroBody =>
      'Divine లోపల అమలు చేసే ఆమోదించబడిన మూడవ పక్ష యాప్‌లు';

  @override
  String get appsDirectoryErrorTitle =>
      'ఇంటిగ్రేటెడ్ యాప్‌లను లోడ్ చేయడం సాధ్యపడలేదు';

  @override
  String get appsDirectoryErrorSubtitle =>
      'ఆమోదించబడిన ఇంటిగ్రేషన్‌లను మళ్లీ ప్రయత్నించడానికి లాగండి.';

  @override
  String get appsDirectoryEmptyTitle => 'ఇంకా ఆమోదించబడిన ఇంటిగ్రేషన్‌లు లేవు';

  @override
  String get appsDirectoryEmptySubtitle =>
      'ఆమోదించబడిన థర్డ్-పార్టీ యాప్‌లు Divine జోడించినందున ఇక్కడ కనిపిస్తాయి.';

  @override
  String get appsDirectoryRefresh => 'రిఫ్రెష్';

  @override
  String get appsDirectoryUnsupportedTitle =>
      'ఇంటిగ్రేటెడ్ యాప్‌లు Divine మొబైల్‌లో రన్ అవుతాయి';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      'ఆమోదించబడిన ఇంటిగ్రేషన్‌లు ప్రస్తుతానికి మొబైల్‌లో మాత్రమే అందుబాటులో ఉన్నాయి.';

  @override
  String get appsSandboxUnavailableTitle => 'ఇంటిగ్రేషన్ అందుబాటులో లేదు';

  @override
  String get appsSandboxUnavailableBody =>
      'ఇంటిగ్రేటెడ్ యాప్‌ల ట్యాబ్ నుండి ఆమోదించబడిన ఇంటిగ్రేషన్‌లను తెరవండి, తద్వారా Divine సరైన యాక్సెస్ విధానాన్ని వర్తింపజేయవచ్చు.';

  @override
  String get appsSandboxLoadingTitle => 'ఇంటిగ్రేషన్ లోడ్ అవుతోంది';

  @override
  String get appsSandboxLoadingSubtitle =>
      'ప్రారంభించే ముందు ఆమోదించబడిన ఇంటిగ్రేషన్‌ను తనిఖీ చేస్తోంది.';

  @override
  String get appsSandboxBlockedTitle => 'భద్రత కోసం బ్లాక్ చేయబడింది';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'ఈ ఏకీకరణ దాని ఆమోదించబడిన మూలాన్ని వదిలివేయడానికి ప్రయత్నించింది.\n\n$uri';
  }

  @override
  String get shareCopiedPostLink =>
      'పోస్ట్‌కి లింక్ క్లిప్‌బోర్డ్‌కి కాపీ చేయబడింది';

  @override
  String get shareCopiedEventJson =>
      'Nostr ఈవెంట్ JSON క్లిప్‌బోర్డ్‌కి కాపీ చేయబడింది';

  @override
  String get shareCopiedEventId =>
      'Nostr ఈవెంట్ ID క్లిప్‌బోర్డ్‌కి కాపీ చేయబడింది';

  @override
  String get authHeroTaglineAuthentic => 'ప్రామాణికమైన క్షణాలు.';

  @override
  String get authHeroTaglineHuman => 'మానవ సృజనాత్మకత.';

  @override
  String get keyImportFailedToImport =>
      'కీని దిగుమతి చేయడం లేదా కనెక్ట్ చేయడంలో విఫలమైంది bunker';

  @override
  String get keyImportInvalidBunkerUrl => 'చెల్లదు bunker URL';

  @override
  String get keyImportInvalidFormat =>
      'చెల్లని ఫార్మాట్. nsec..., hex, ncryptsec1..., లేదా bunker://...ని ఉపయోగించండి';

  @override
  String get keyImportInvalidNsecFormat =>
      'చెల్లని nsec ఫార్మాట్. 63 అక్షరాలు ఉండాలి';

  @override
  String get keyImportKeyFieldLabel => 'ప్రైవేట్ కీ లేదా bunker URL';

  @override
  String get keyImportKeyRequired =>
      'దయచేసి మీ ప్రైవేట్ కీ లేదా bunker URLని నమోదు చేయండి';

  @override
  String get keyImportPasswordRequired =>
      'దయచేసి ఈ ఎన్‌క్రిప్టెడ్ కీ కోసం పాస్‌వర్డ్‌ను నమోదు చేయండి';

  @override
  String get keyImportSecurityWarningBody =>
      'మీ ప్రైవేట్ కీని ఎవరితోనూ పంచుకోవద్దు. ఈ కీ మీ Nostr గుర్తింపుకు పూర్తి ప్రాప్తిని ఇస్తుంది.';

  @override
  String get keyImportSecurityWarningTitle =>
      'మీ ప్రైవేట్ కీని సురక్షితంగా ఉంచండి!';

  @override
  String get keyImportSubtitle =>
      'మీ ప్రైవేట్ కీ లేదా bunker URLని ఉపయోగించి మీ ప్రస్తుత Nostr గుర్తింపును దిగుమతి చేయండి.';

  @override
  String get keyImportTitle => 'మీ\nNostr గుర్తింపును దిగుమతి చేసుకోండి';

  @override
  String get commentAuthorYouIndicator => 'మీరు';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return 'వీక్షించండి $nameయొక్క ప్రొఫైల్';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'వ్యాఖ్యను తొలగించండి';

  @override
  String get commentOptionsEditSemanticLabel => 'వ్యాఖ్యను సవరించండి';

  @override
  String get commentOptionsFlagContentLabel => 'ఫ్లాగ్ కంటెంట్';

  @override
  String get commentOptionsFlagContentSemanticLabel =>
      'ఈ కంటెంట్‌ను ఫ్లాగ్ చేయండి';

  @override
  String get commentOptionsTitle => 'ఎంపికలు';

  @override
  String get commentsEmptyClassicVineMessage =>
      'మేము ఇప్పటికీ ఆర్కైవ్ నుండి పాత వ్యాఖ్యలను దిగుమతి చేసే పనిలో ఉన్నాము. వారు ఇంకా సిద్ధంగా లేరు.';

  @override
  String get commentsEmptyClassicVineTitle => 'క్లాసిక్ Vine';

  @override
  String get commentsInputEditingLabel => 'సవరణ';

  @override
  String get commentsInputSemanticHint => 'వ్యాఖ్యను జోడించండి';

  @override
  String get commentsInputSemanticHintEdit => 'వ్యాఖ్యను సవరించండి';

  @override
  String get commentsInputSemanticHintReply => 'ప్రత్యుత్తరాన్ని జోడించండి';

  @override
  String get commentsInputSemanticLabel => 'వ్యాఖ్య ఇన్‌పుట్';

  @override
  String get commentsInputSemanticLabelEdit => 'ఇన్‌పుట్‌ని సవరించండి';

  @override
  String get commentsInputSemanticLabelReply => 'ప్రత్యుత్తర ఇన్‌పుట్';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return 'దీని కోసం ప్రొఫైల్‌ని వీక్షించండి$displayName';
  }

  @override
  String get classicsEmptyDescription => 'క్లాసిక్స్ ఆర్కైవ్ లోడ్ అవుతోంది';

  @override
  String get classicsEmptyTitle => 'క్లాసిక్‌లు ఏవీ కనుగొనబడలేదు';

  @override
  String get classicsErrorTitle => 'క్లాసిక్‌లను లోడ్ చేయడంలో విఫలమైంది';

  @override
  String get classicsUnavailableDescription =>
      'క్లాసిక్‌లు ఫన్నెల్‌కేక్ రిలేలకు కనెక్ట్ చేసినప్పుడు మాత్రమే అందుబాటులో ఉంటాయి.';

  @override
  String get classicsUnavailableSettingsHint =>
      'క్లాసిక్స్ ఆర్కైవ్‌ను యాక్సెస్ చేయడానికి సెట్టింగ్‌లలో ఫన్నెల్‌కేక్-ప్రారంభించబడిన రిలేకి మారండి.';

  @override
  String get classicsUnavailableTitle => 'క్లాసిక్‌లు అందుబాటులో లేవు';

  @override
  String get hashtagFeedEmptySubtitle =>
      'ఈ హ్యాష్‌ట్యాగ్‌తో వీడియోను పోస్ట్ చేసిన మొదటి వ్యక్తి అవ్వండి!';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return '# కోసం వీడియోలు ఏవీ కనుగొనబడలేదు$hashtag';
  }

  @override
  String get hashtagFeedLoadingSubtitle => 'దీనికి కొన్ని క్షణాలు పట్టవచ్చు';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return '# గురించిన వీడియోలను లోడ్ చేస్తోంది$hashtag...';
  }

  @override
  String get hashtagInputHint => 'హ్యాష్‌ట్యాగ్‌లను జోడించండి... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle =>
      'కొత్త కంటెంట్ కోసం తర్వాత మళ్లీ తనిఖీ చేయండి';

  @override
  String get newDivinersTabEmptyTitle => 'కొత్త Divinersలో వీడియోలు లేవు';

  @override
  String get latestVideosTabEmptyTitle => 'తాజావిలో వీడియోలు లేవు';

  @override
  String get popularVideosContextTitle => 'జనాదరణ పొందిన వీడియోలు';

  @override
  String get popularVideosEmptySubtitle =>
      'కొత్త కంటెంట్ కోసం తర్వాత మళ్లీ తనిఖీ చేయండి';

  @override
  String get popularVideosEmptyTitle => 'జనాదరణ పొందిన వీడియోలలో వీడియోలు లేవు';

  @override
  String get popularVideosErrorTitle =>
      'ట్రెండింగ్ వీడియోలను లోడ్ చేయడంలో విఫలమైంది';

  @override
  String get popularVideosFeedSourceLabel => 'జనాదరణ పొందిన ఫీడ్ సోర్స్';

  @override
  String get trendingHashtagsLoading => 'హ్యాష్‌ట్యాగ్‌లను లోడ్ చేస్తోంది...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return 'ట్యాగ్ చేయబడిన వీడియోలను వీక్షించండి $hashtag';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return 'వీడియో రచయిత: $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return 'వీడియో వివరణ: $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'Divine దృష్టి మీకు నిజమైన అల్గారిథమిక్ ఎంపికను అందించడం. ఒకే బ్లాక్-బాక్స్ అల్గారిథమ్‌లోకి లాక్ చేయబడటానికి బదులుగా, మీరు బహుళ సిఫార్సు విధానాల నుండి ఎంచుకోవచ్చు:';

  @override
  String get forYouAlgorithmChoiceChronological =>
      'మీరు అనుసరించే సృష్టికర్తల నుండి కాలక్రమానుసారం';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'ఇది మీ దృష్టిని ప్లాట్‌ఫారమ్‌కు వదిలివేయకుండా మీపై నియంత్రణలో ఉంచుతుంది. మీ ఫీడ్ ఎలా క్యూరేట్ చేయబడిందో మీరు తెలుసుకోవాలి మరియు మీకు కావలసినప్పుడు దాన్ని మార్చుకునే అధికారం ఉండాలి.';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      'సంగీతం, హాస్యం లేదా కళ వంటి అంశాల కోసం సంఘం సృష్టించిన అనుకూల ఫీడ్‌లు';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed =>
      '\"మీ కోసం\" ఫీడ్ వ్యక్తిగతీకరించబడింది';

  @override
  String get forYouAlgorithmChoiceTitle => 'మీ అల్గోరిథం, మీ ఎంపిక';

  @override
  String get forYouAlgorithmChoiceTrending =>
      'ట్రెండింగ్ మరియు జనాదరణ పొందిన కంటెంట్';

  @override
  String get forYouAlgorithmCommentsDescription =>
      'బలమైన సంకేతం — మీరు ప్రతిస్పందించడానికి తగినంత నిమగ్నమై ఉన్నారు';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Divine మీరు ఆనందించే వాటిని అర్థం చేసుకోవడానికి మీరు కంటెంట్‌తో ఎలా పరస్పర చర్య చేస్తారనే దానిపై శ్రద్ధ చూపుతుంది. మీరు వీడియోను చూసిన ప్రతిసారీ, దానికి ప్రతిస్పందన ఇవ్వండి, వ్యాఖ్యానించండి లేదా దాన్ని మళ్లీ పోస్ట్ చేయండి, సిస్టమ్ గమనిస్తుంది.';

  @override
  String get forYouAlgorithmHowItWorksTitle => 'ఇది ఎలా పని చేస్తుంది';

  @override
  String get forYouAlgorithmInteractionsIntro =>
      'విభిన్న చర్యలు వివిధ స్థాయిల ఆసక్తిని సూచిస్తాయి:';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'మీరు వీక్షణ చరిత్రను ఇంకా నిర్మించకుంటే, మేము ఇటీవలి అప్‌లోడ్‌లతో పాటు ప్రస్తుతం జనాదరణ పొందిన మరియు ట్రెండింగ్‌లో ఉన్న వాటి మిశ్రమాన్ని చూపుతాము. ఇది అన్వేషించడానికి మీకు గొప్ప ప్రారంభ స్థానం ఇస్తుంది.';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      'మీరు కంటెంట్‌ని వీక్షిస్తున్నప్పుడు, ఇష్టపడుతున్నప్పుడు మరియు దానితో నిమగ్నమై ఉన్నప్పుడు, సిఫార్సులు క్రమంగా మరింత వ్యక్తిగతీకరించబడతాయి. కాలక్రమేణా, సృష్టికర్తల నుండి మీ కోసం మీ ఫీడ్ ఉపరితలాల వీడియోలను మీరు మీ స్వంతంగా ఎప్పటికీ కనుగొని ఉండకపోవచ్చు.';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'Divineకి కొత్తవా?';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      'డెవలపర్‌లు వారి స్వంత అల్గారిథమ్‌లను అమలు చేయగల ఓపెన్ సిస్టమ్‌ను మేము రూపొందిస్తున్నాము మరియు మీరు ఏవి ఉపయోగించాలో ఎంచుకోవచ్చు — లేదా పూర్తిగా నిలిపివేయండి.';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'ఓపెన్ సోర్స్ & పారదర్శకం';

  @override
  String get forYouAlgorithmReactionsDescription =>
      'మీడియం సిగ్నల్ — ప్రశంసలను చూపించడానికి శీఘ్ర మార్గం';

  @override
  String get forYouAlgorithmReactionsTitle => 'ప్రతిచర్యలు';

  @override
  String get forYouAlgorithmRepostsDescription =>
      'బలమైన సంకేతం — మీ అనుచరులతో భాగస్వామ్యం చేయడం ఒక శక్తివంతమైన ఆమోదం';

  @override
  String get forYouAlgorithmSubtitle =>
      'ఓపెన్ సోర్స్ సిఫార్సు ఇంజిన్ అయిన గోర్స్ ద్వారా ఆధారితం';

  @override
  String get forYouAlgorithmTitle => 'Divine అల్గోరిథం';

  @override
  String get forYouAlgorithmViewsDescription =>
      'లైట్ సిగ్నల్ — ప్రాథమిక ఆసక్తిని సూచిస్తుంది';

  @override
  String get forYouEmptyDescription =>
      'వ్యక్తిగతీకరించిన సిఫార్సులను పొందడానికి కొన్ని వీడియోలను చూడండి మరియు లైక్ చేయండి.';

  @override
  String get forYouEmptyTitle => 'ఇంకా ఎటువంటి సిఫార్సులు లేవు';

  @override
  String get forYouErrorTitle => 'సిఫార్సులను లోడ్ చేయడంలో విఫలమైంది';

  @override
  String get forYouUnavailableDescription =>
      'వ్యక్తిగతీకరించిన సిఫార్సులకు Funnelcakeకి కనెక్షన్ అవసరం.';

  @override
  String get forYouUnavailableTitle => 'మీ కోసం అందుబాటులో లేదు';

  @override
  String get inboxConversationOptionsLabel => 'ఎంపికలు';

  @override
  String get inboxConversationViewProfileButton => 'ప్రొఫైల్‌ని వీక్షించండి';

  @override
  String get inboxMessageRequestsEmpty => 'సందేశ అభ్యర్థనలు లేవు';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'సందేశ అభ్యర్థనలు, $count చదవని అభ్యర్థనలు',
      one: 'సందేశ అభ్యర్థనలు, $count చదవని అభ్యర్థన',
      zero: 'సందేశ అభ్యర్థనలు',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'సందేశ అభ్యర్థనలు';

  @override
  String get inboxMessagesTab => 'సందేశాలు';

  @override
  String inboxRequestTileLabel(String displayName) {
    return '$displayNameసందేశ అభ్యర్థన';
  }

  @override
  String get inboxRequestTileSubtitle => 'సందేశ అభ్యర్థన పంపబడింది';

  @override
  String get inboxRequestsMarkAllRead =>
      'అన్ని అభ్యర్థనలను చదివినట్లుగా గుర్తించండి';

  @override
  String get inboxRequestsRemoveAll => 'అన్ని అభ్యర్థనలను తీసివేయండి';

  @override
  String get messageRequestDeclineAndRemoveButton =>
      'తిరస్కరించండి మరియు తీసివేయండి';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return 'తిరస్కరించబడింది $displayNameయొక్క అభ్యర్థన';
  }

  @override
  String get messageRequestLoadFailed => 'ఈ అభ్యర్థనను లోడ్ చేయడం సాధ్యపడలేదు.';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      countValue,
      locale: localeName,
      other: '$countఅనుచరులు',
      one: '$countఅనుచరుడు',
    );
    return '$_temp0';
  }

  @override
  String messageRequestVideosCount(int countValue, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      countValue,
      locale: localeName,
      other: '$countవీడియోలు',
      one: '$countవీడియో',
    );
    return '$_temp0';
  }

  @override
  String messageRequestMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countసందేశాలు',
      one: '1 సందేశం',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'సందేశాలను వీక్షించండి';

  @override
  String get messageRequestViewProfileButton => 'ప్రొఫైల్‌ని వీక్షించండి';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayNameమీకు సందేశం పంపాలనుకుంటున్నారు, వారు పంపారు $messageText.';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'ఈ గ్రూప్ మీకు సందేశం పంపాలనుకుంటోంది, వారు పంపారు $messageText.';
  }

  @override
  String get messageRequestGroupMembersHeading => 'ఈ గ్రూప్‌లో';

  @override
  String get deleteAccountAccountChanged =>
      'మీరు ఖాతాలను మార్చారు, కాబట్టి ఏదీ తొలగించబడలేదు. మీరు తీసివేయాలనుకుంటున్న ఖాతా కోసం తొలగింపును మళ్లీ తెరవండి.';

  @override
  String get deleteAccountConfirmDeletePrompt =>
      'నిర్ధారించడానికి, టైప్ చేయండి:';

  @override
  String get deleteAccountConfirmUsernamePrompt =>
      'నిర్ధారించడానికి, మీ వినియోగదారు పేరును టైప్ చేయండి:';

  @override
  String get deleteAccountConfirmationHint => 'DELETE అని టైప్ చేయండి';

  @override
  String get deleteAccountConfirmationHintUsername =>
      'మీ వినియోగదారు పేరును టైప్ చేయండి';

  @override
  String get deleteAccountDeleteAllContentButton =>
      'మొత్తం కంటెంట్‌ను తొలగించండి';

  @override
  String get accountDeletionRecoveryTitle => 'మీ ఖాతా తొలగించబడుతోంది';

  @override
  String get accountDeletionRecoveryBody =>
      'మేము మీ ఖాతాను తొలగించడాన్ని పూర్తి చేయలేకపోయాము. మీ వినియోగదారు పేరు మీ కోసం ప్రత్యేకించబడింది మరియు ఇప్పటికీ పునరుద్ధరించబడవచ్చు.';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'మేము మీ ఖాతాను తొలగించడాన్ని పూర్తి చేయలేకపోయాము. మీ వినియోగదారు పేరు మీ కోసం రిజర్వ్ చేయబడింది $expiryDateమరియు ఇప్పటికీ పునరుద్ధరించబడవచ్చు.';
  }

  @override
  String get accountDeletionRestoreUsername =>
      'నా వినియోగదారు పేరును పునరుద్ధరించండి';

  @override
  String get accountDeletionProcessingBody =>
      'మీ ఖాతాను తొలగించడానికి ఒక రోజు వరకు పట్టవచ్చు. మేము పూర్తి చేసే వరకు మీరు యాప్‌ను మూసివేయవచ్చు లేదా మరొక ఖాతాను ఉపయోగించవచ్చు.';

  @override
  String get accountDeletionOverdueBody =>
      'మీ ఖాతా తొలగింపుకు అనుకున్నదానికంటే ఎక్కువ సమయం పడుతోంది. సపోర్ట్‌ను సంప్రదించండి, మేము దాన్ని పూర్తి చేస్తాము.';

  @override
  String get accountDeletionOtherAccountPending =>
      'ఈ పరికరంలో మరొక ఖాతా తొలగింపు ఇప్పటికీ ప్రాసెస్ చేయబడుతోంది. ఈ ఖాతాను తొలగించే ముందు అది పూర్తయ్యే వరకు వేచి ఉండండి.';

  @override
  String get accountDeletionCancellingBody =>
      'మేము మీ తొలగింపును రద్దు చేస్తున్నాము. ఈ స్క్రీన్ నుండి నిష్క్రమించే ముందు మళ్లీ తనిఖీ చేయండి.';

  @override
  String get accountDeletionRecoveryFailed =>
      'మేము మీ వినియోగదారు పేరును ఇంకా పునరుద్ధరించలేకపోయాము. మీ కనెక్షన్‌ని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get accountDeletionUsernameRestored =>
      'మీ వినియోగదారు పేరు పునరుద్ధరించబడింది. మీ ఖాతా తొలగించబడలేదు.';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      'మేము మీ తొలగింపు స్థితిని తనిఖీ చేయలేకపోయాము. మీ కనెక్షన్‌ని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get accountDeletionCancelAttemptBody =>
      'మేము మీ ఖాతాను తొలగించడాన్ని పూర్తి చేయలేకపోయాము. మీరు ఈ ప్రయత్నాన్ని రద్దు చేసి, మీ ఖాతాను ఉంచుకోవచ్చు.';

  @override
  String get accountDeletionCancelAttempt => 'నా ఖాతాను ఉంచండి';

  @override
  String get accountDeletionAttemptCancelled =>
      'ఖాతా తొలగింపు రద్దు చేయబడింది. మీ ఖాతా తొలగించబడలేదు.';

  @override
  String get accountDeletionTerminalFailureBody =>
      'మేము మీ ఖాతాను తొలగించలేకపోయాము. సహాయం కోసం మద్దతును సంప్రదించండి లేదా ఈ స్క్రీన్ నుండి నిష్క్రమించడానికి సైన్ అవుట్ చేయండి.';

  @override
  String get accountDeletionSignOut => 'సైన్ అవుట్ చేయండి';

  @override
  String get deleteAccountDeletionUnavailable =>
      'ఖాతా తొలగింపు ప్రస్తుతం అందుబాటులో లేదు. ఏదీ తొలగించబడలేదు.';

  @override
  String get deleteAccountDeletionIncomplete =>
      'మేము మీ ఖాతాను తొలగించడాన్ని పూర్తి చేయలేకపోయాము. మళ్లీ ప్రయత్నించండి.';

  @override
  String get deleteAccountDeletionNotStarted =>
      'మేము మీ ఖాతాను తొలగించడం ప్రారంభించలేకపోయాము. ఏదీ తొలగించబడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ తుది నిర్ధారణ';

  @override
  String get deleteAccountKeyDeletionWarning =>
      'తొలగింపు అభ్యర్థనలు పంపబడ్డాయి, కానీ మీ కీలు ఈ పరికరం నుండి పూర్తిగా తీసివేయబడి ఉండకపోవచ్చు. మళ్లీ ప్రయత్నించడానికి సెట్టింగ్‌లు → Nostr కీలు → కీలను తీసివేయండి.';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      'తొలగింపు అభ్యర్థనలు పంపబడ్డాయి మరియు మీరు సైన్ అవుట్ చేసారు, కానీ ఈ పరికరం నుండి కొంత స్థానిక డేటా తీసివేయబడలేదు.';

  @override
  String get deleteAccountPreparingDeletion => 'తొలగింపును సిద్ధం చేస్తోంది...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $totalఈవెంట్‌లు';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'ఇది ఈ పరికరం నుండి ఈ ఖాతా కోసం స్థానిక లాగిన్‌ను తీసివేస్తుంది. ఇది మీ Divine ఖాతాను లేదా Nostr గుర్తింపును తొలగించదు. ఇది మీ చివరి స్థానిక ఖాతా అయితే, మీరు లాగిన్ స్క్రీన్‌కి తిరిగి వస్తారు.';

  @override
  String get deleteAccountRemoveKeysConfirm => 'పరికరం నుండి తీసివేయండి';

  @override
  String get deleteAccountRemoveKeysTitle =>
      'ఈ పరికరం నుండి ఈ ఖాతాను తీసివేయాలా?';

  @override
  String get deleteAccountReauthRequired =>
      'మీ ఖాతాను తొలగించడానికి మళ్లీ సైన్ ఇన్ చేయండి. ఇంకా ఏదీ తొలగించబడలేదు.';

  @override
  String get deleteAccountServerDeletionFailed =>
      'మీ పోస్ట్‌ల కోసం తొలగింపు అభ్యర్థనలు పంపబడ్డాయి, కానీ మేము మీ ఖాతాను తొలగించడాన్ని పూర్తి చేయలేకపోయాము. కొంచెం తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get deleteAccountSuccess =>
      'మీ Divine ఖాతా తొలగించబడింది. మీ Nostr పోస్ట్‌ల కోసం తొలగింపు అభ్యర్థనలు పంపబడ్డాయి, కానీ కొన్ని రిలేలు, క్లయింట్లు లేదా క్యాష్‌లు కాపీలను ఉంచవచ్చు.';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'ఖాతా తొలగింపు అభ్యర్థించబడింది. ఇప్పటికే ఉన్న కొన్ని పోస్ట్‌లు తొలగింపు కోసం వ్యక్తిగతంగా నిర్ధారించబడలేదు.';

  @override
  String get deleteAccountWarningBody =>
      'ఇది మీ ఖాతా మరియు కంటెంట్ కోసం తొలగింపు అభ్యర్థనలను పంపుతుంది, సాధ్యమైనప్పుడు మీ Divine ఖాతాను తొలగిస్తుంది మరియు ఈ పరికరంలో మిమ్మల్ని సైన్ అవుట్ చేస్తుంది. కొన్ని రిలేలు, క్లయింట్లు మరియు శోధన సూచికలు కాపీలను ఉంచవచ్చు. మీరు అక్కడ ఉన్న కీలను తీసివేసే వరకు ఇతర సైన్ ఇన్ చేసిన పరికరాలు సక్రియంగా ఉంటాయి. ఈ ఖాతా కోసం ఈ పరికరంలో సేవ్ చేయబడిన చిత్తుప్రతులు మరియు క్లిప్‌లు తొలగించబడతాయి.';

  @override
  String get findPeopleNoContacts =>
      'పరిచయాలు ఏవీ కనుగొనబడలేదు.\nవ్యక్తులను ఇక్కడ చూడటానికి వారిని అనుసరించడం ప్రారంభించండి.';

  @override
  String get geoBlockedCityLabel => 'నగరం';

  @override
  String get geoBlockedCountryLabel => 'దేశం';

  @override
  String get geoBlockedDefaultReason =>
      'స్థానిక నిబంధనల కారణంగా ఈ సేవ మీ ప్రాంతంలో అందుబాటులో లేదు.';

  @override
  String get geoBlockedLegalNotice =>
      'మేము మీ స్థానిక చట్టాలు మరియు నిబంధనలను గౌరవిస్తాము. ఈ పరిమితి మీ IP చిరునామా స్థానం ఆధారంగా ఉంటుంది.';

  @override
  String get geoBlockedRegionLabel => 'ప్రాంతం';

  @override
  String get geoBlockedTitle => 'సేవ అందుబాటులో లేదు';

  @override
  String get uploadFailureSheetRetryingSnackbar =>
      'అప్‌లోడ్ చేయడానికి మళ్లీ ప్రయత్నిస్తోంది…';

  @override
  String get uploadFailureSheetSaveToDraftsButton => 'డ్రాఫ్ట్‌లకు సేవ్ చేయండి';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar =>
      'చిత్తుప్రతులకు సేవ్ చేయబడింది';

  @override
  String get uploadFailureSheetTitle => 'అప్‌లోడ్ విఫలమైంది';

  @override
  String get uploadFailureSheetTryAgainButton => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get videoEditorAudioImportAudio => 'ఆడియోను దిగుమతి చేయండి';

  @override
  String get videoEditorAudioImportFailed => 'ఆడియో దిగుమతి విఫలమైంది.';

  @override
  String get publishErrorNotSignedIn =>
      'దయచేసి వీడియోలను ప్రచురించడానికి సైన్ ఇన్ చేయండి.';

  @override
  String get publishErrorNoRetry => 'మళ్లీ ప్రయత్నించడానికి అప్‌లోడ్ లేదు.';

  @override
  String get publishErrorNoInternet =>
      'ఇంటర్నెట్ కనెక్షన్ లేదు. మీ Wi-Fi లేదా మొబైల్ డేటాను తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get publishErrorServerUnreachable =>
      'సర్వర్‌ని చేరుకోలేకపోయింది. దయచేసి ఒక క్షణంలో మళ్లీ ప్రయత్నించండి.';

  @override
  String get publishErrorTimeout =>
      'అప్‌లోడ్ సమయం ముగిసింది. బలమైన కనెక్షన్ లేదా చిన్న వీడియోని ప్రయత్నించండి.';

  @override
  String get publishErrorTls =>
      'సురక్షిత కనెక్షన్ విఫలమైంది. మీ నెట్‌వర్క్‌ని తనిఖీ చేయండి — పబ్లిక్ Wi-Fi అప్‌లోడ్‌లను నిరోధించగలదు.';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'మీడియా సర్వర్ ($serverName) అందుబాటులో లేదు. మీరు మీ సెట్టింగ్‌లలో మరొకటి ఎంచుకోవచ్చు.';
  }

  @override
  String get publishErrorFileTooLarge =>
      'వీడియో ఫైల్ సర్వర్‌కు చాలా పెద్దదిగా ఉంది. దాన్ని కత్తిరించడం లేదా నాణ్యతను తగ్గించడం ప్రయత్నించండి.';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'మీడియా సర్వర్ ($serverName) అంతర్గత లోపాన్ని కలిగి ఉంది. మీరు మీ సెట్టింగ్‌లలో మరొకటి ఎంచుకోవచ్చు.';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'మీడియా సర్వర్ ($serverName) తాత్కాలికంగా తగ్గింది. త్వరలో మళ్లీ ప్రయత్నించండి లేదా మీ సెట్టింగ్‌లలో మరొకదాన్ని ఎంచుకోండి.';
  }

  @override
  String get publishErrorForbidden =>
      'ఈ సర్వర్‌కి అప్‌లోడ్ చేయడానికి మీకు అనుమతి లేదు.';

  @override
  String get publishErrorFileNotFound =>
      'వీడియో ఫైల్ కనుగొనబడలేదు. ఇది తొలగించబడి ఉండవచ్చు. మళ్లీ రికార్డ్ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get publishErrorLowStorage =>
      'మీ పరికరంలో తగినంత నిల్వ లేదు. కొంత స్థలాన్ని ఖాళీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get publishErrorThumbnailFailed =>
      'వీడియో అప్‌లోడ్ చేయబడింది, కానీ సూక్ష్మచిత్రాన్ని సిద్ధం చేయడం సాధ్యపడలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get publishErrorNostrPublishFailed =>
      'వీడియో అప్‌లోడ్ చేయబడింది కానీ పోస్ట్ ప్రచురించబడలేదు. మీ రిలే సెట్టింగ్‌లను తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get publishErrorAccountRestricted =>
      'మీ ఖాతా పరిమితం చేయబడింది, కాబట్టి ఈ పోస్ట్ ప్రచురించబడదు.';

  @override
  String get uploadFailureSheetAccountStatusButton =>
      'ఖాతా స్థితిని వీక్షించండి';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      'వీడియో అప్‌లోడ్ చేయబడింది, కానీ దాని ధ్వని పునర్వినియోగం కోసం క్లియర్ చేయబడలేదు. దాన్ని పోస్ట్ చేయడానికి వేరే ధ్వనిని ఎంచుకోండి.';

  @override
  String get publishErrorInterrupted =>
      'ఈ అప్‌లోడ్ అంతరాయం కలిగింది. మీరు మళ్లీ ప్రయత్నించాలనుకుంటున్నారా?';

  @override
  String get publishErrorAccountChanged =>
      'ఈ వీడియో వేరే ఖాతాకు చెందినది. దాన్ని పోస్ట్ చేయడానికి ఆ ఖాతాకు తిరిగి మారండి.';

  @override
  String get publishErrorScheduleRejected =>
      'రిలే ఈ పోస్ట్‌ను తర్వాతి కోసం ఉంచలేకపోయింది. మరో సమయాన్ని ఎంచుకోండి లేదా ఇప్పుడే పోస్ట్ చేయండి.';

  @override
  String get publishErrorGeneric =>
      'ఏదో తప్పు జరిగింది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'ఈ ఎపిసోడ్ పోస్ట్ అయ్యింది, కానీ ఇంకా మీ సిరీస్‌లో లేదు. దాన్ని జోడించడానికి మళ్లీ ప్రయత్నించండి.';

  @override
  String get publishErrorRateLimited =>
      'ప్రస్తుతం చాలా ఎక్కువ అప్‌లోడ్‌లు ఉన్నాయి. ఒక క్షణం వేచి ఉండి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get publishErrorUploadSessionExpired =>
      'మీ అప్‌లోడ్ సెషన్ గడువు ముగిసింది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get publishErrorPermissionDenied =>
      'Divineకి అప్‌లోడ్ చేయడానికి అనుమతి లేదు. మీ సెట్టింగ్‌లలో యాప్ అనుమతులను తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get publishErrorOutOfMemory =>
      'మీ పరికరంలో మెమరీ తక్కువగా ఉంది. కొన్ని యాప్‌లను మూసివేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get publishErrorOverlaysUnavailable =>
      'ఈ డ్రాఫ్ట్‌లోని టెక్స్ట్ మరియు స్టిక్కర్‌లను సిద్ధం చేయడం సాధ్యపడలేదు. దాన్ని ఎడిటర్‌లో తెరిచి, ఆపై మళ్లీ పోస్ట్ చేయండి.';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'మీ ఖాతా ప్రశ్న స్టిక్కర్‌ను పోస్ట్ చేయలేదు, ఎందుకంటే సమాధానాలు ప్రైవేట్ సందేశాలుగా వస్తాయి. దాన్ని తీసివేసి, మళ్లీ పోస్ట్ చేయండి.';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'మీ ఖాతా ఈవెంట్ స్టిక్కర్‌ను పోస్ట్ చేయలేదు. దాన్ని తీసివేసి, మళ్లీ పోస్ట్ చేయండి.';

  @override
  String get publishErrorTooManyDetachedClips =>
      'మీ పరికరం ఇన్ని వేరు చేసిన క్లిప్‌లను ఒకేసారి ఎగుమతి చేయలేదు. కొన్నింటిని తిరిగి టైమ్‌లైన్‌లో ఉంచి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'మీ పరికరం ఇన్ని వేరు చేసిన క్లిప్‌లను ఒకేసారి ఎగుమతి చేయలేదు. డ్రాఫ్ట్‌ని ఎడిటర్‌లో తెరిచి, కొన్నింటిని తిరిగి టైమ్‌లైన్‌లో ఉంచి, ఆపై మళ్లీ పోస్ట్ చేయండి.';

  @override
  String get publishErrorUnknownServer => 'తెలియని సర్వర్';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'ఫిల్టర్: $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return '\" కోసం ఫలితాలు కనుగొనబడలేదు$query\"';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return 'ట్యాగ్ చేయబడిన వీడియోలను వీక్షించండి $tag';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'ధ్వని: $soundNameద్వారా $creatorName. ధ్వని వివరాలను వీక్షించడానికి నొక్కండి.';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return 'ద్వారా అసలు ధ్వని $creatorName. ఈ ధ్వనిని ఉపయోగించడానికి నొక్కండి.';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'ధ్వని: $soundNameద్వారా$creatorName. వివరాలను వీక్షించడానికి నొక్కండి.';
  }

  @override
  String get soundDetailLoadError =>
      'ధ్వనిని లోడ్ చేయడంలో విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get soundDetailNotFoundMessage => 'ఈ ధ్వని కనుగొనబడలేదు';

  @override
  String get soundDetailNotFoundTitle => 'ధ్వని కనుగొనబడలేదు';

  @override
  String videoFeedLoopCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '🔁 $countలూప్‌లు',
      one: '🔁 $countలూప్',
    );
    return '$_temp0';
  }

  @override
  String get originalSoundUnavailableBody =>
      'ఈ వీడియో నుండి ఆడియో విడిగా అందుబాటులో లేదు.';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'అసలు ధ్వని - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      'ఈ వ్యక్తి ఆర్కైవ్‌లో Divine కనుగొనబడిన అసలైన Vineని పోస్ట్ చేసారు. ఇది ఖాతా ధృవీకరణ బ్యాడ్జ్ కాదు.';

  @override
  String get ogBetaTesterBadgeLabel => 'OG బీటా టెస్టర్';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'ఈ వ్యక్తి బీటా సమయంలో Divineని ప్రతి ఒక్కరికీ తెరవడానికి ముందు పరీక్షిస్తున్నారు. ఇది ఖాతా ధృవీకరణ బ్యాడ్జ్ కాదు.';

  @override
  String get profileBadgeCheckmarkTitle => 'ప్రొఫైల్ చెక్‌మార్క్';

  @override
  String get profileBadgeCheckmarkBody =>
      'Divine జట్టు ఖాతాలకు ఈ చెక్‌మార్క్ ఇస్తుంది. ఇది NIP-05, ధృవీకరించబడిన ఖాతా లింక్‌లు మరియు OG Viner స్థితి నుండి వేరుగా ఉంటుంది.';

  @override
  String get unfollowConfirmButton => 'అనుసరించవద్దు';

  @override
  String get videoClipSaveFailed => 'క్లిప్‌ను సేవ్ చేయడంలో విఫలమైంది';

  @override
  String videoClipSaveTo(String destination) {
    return 'కు సేవ్ చేయండి $destination';
  }

  @override
  String get videoClipDelete => 'క్లిప్‌ను తొలగించండి';

  @override
  String get bugReportSendReport => 'నివేదిక పంపండి';

  @override
  String get supportSubjectRequiredLabel => 'విషయం *';

  @override
  String get supportPublicSubmissionTitle => 'పబ్లిక్ GitHub పోస్ట్';

  @override
  String get supportPublicSubmissionMessage =>
      'మీరు ఇక్కడ రాసేది, మీ ఫోన్ మోడల్, యాప్ వెర్షన్ వంటి ప్రాథమిక పరికర సమాచారంతో పాటు, GitHubలో పోస్ట్ చేయబడుతుంది, తద్వారా బృందం మా పబ్లిక్ రిపోజిటరీలలోని సమస్యలపై పని చేయగలదు. మీ ఖాతా మరియు యాప్ డయాగ్నస్టిక్ లాగ్‌లు మా సపోర్ట్ బృందం వద్ద ప్రైవేట్‌గా ఉంటాయి. పబ్లిక్‌గా ఉండకూడదని మీరు కోరుకునే దేనినీ చేర్చకండి.';

  @override
  String get supportRequiredHelper => 'అవసరం';

  @override
  String get supportFieldLimitReached =>
      'ఇది గరిష్ట పొడవు. ఇంతకు ముందు ఏదీ జోడించబడలేదు.';

  @override
  String get bugReportSubjectHint => 'సమస్య యొక్క సంక్షిప్త సారాంశం';

  @override
  String get bugReportDescriptionRequiredLabel => 'ఏం జరిగింది? *';

  @override
  String get bugReportDescriptionHint => 'మీరు ఎదుర్కొన్న సమస్యను వివరించండి';

  @override
  String get bugReportStepsLabel => 'పునరుత్పత్తికి దశలు';

  @override
  String get bugReportStepsHint =>
      '1. దీనికి వెళ్లండి...\n2. నొక్కండి...\n3. లోపం చూడండి';

  @override
  String get bugReportExpectedBehaviorLabel => 'ఊహించిన ప్రవర్తన';

  @override
  String get bugReportExpectedBehaviorHint => 'బదులుగా ఏమి జరిగి ఉండాలి?';

  @override
  String get bugReportDiagnosticsNotice =>
      'పరికర సమాచారం మరియు లాగ్‌లు స్వయంచాలకంగా చేర్చబడతాయి.';

  @override
  String get bugReportProfileHoldTip =>
      'షార్ట్‌కట్: దిగువన ఉన్న బార్ కనిపిస్తున్నప్పుడు, ఏ స్క్రీన్ నుండైనా బగ్‌ను నివేదించడానికి మీ ప్రొఫైల్ చిత్రాన్ని నొక్కి ఉంచండి.';

  @override
  String get bugReportSuccessMessage =>
      'ధన్యవాదాలు! మేము మీ నివేదికను స్వీకరించాము మరియు Divineని మెరుగుపరచడానికి దాన్ని ఉపయోగిస్తాము.';

  @override
  String get bugReportAttachImages => 'చిత్రాలను అటాచ్ చేయండి\nయొక్క ';

  @override
  String bugReportImagesCount(int count, int max) {
    return '$count$maxచిత్రాలు ఎంచుకోబడ్డాయి';
  }

  @override
  String get bugReportRemoveImage => 'చిత్రాన్ని తీసివేయండి';

  @override
  String get bugReportUploadFailed =>
      'మేము ఎంచుకున్న చిత్రాన్ని అప్‌లోడ్ చేయలేకపోయాము. మళ్లీ ప్రయత్నించండి లేదా నివేదిక లేకుండానే పంపండి.';

  @override
  String get bugReportSendFailed =>
      'బగ్ నివేదికను పంపడంలో విఫలమైంది. దయచేసి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get featureRequestSendRequest => 'అభ్యర్థన పంపండి';

  @override
  String get featureRequestSubjectHint => 'మీ ఆలోచన యొక్క సంక్షిప్త సారాంశం';

  @override
  String get featureRequestDescriptionRequiredLabel =>
      'మీరు ఏమి కోరుకుంటున్నారు? *';

  @override
  String get featureRequestDescriptionHint =>
      'మీకు కావలసిన లక్షణాన్ని వివరించండి';

  @override
  String get featureRequestUsefulnessLabel => 'ఇది ఎలా ఉపయోగపడుతుంది?';

  @override
  String get featureRequestUsefulnessHint =>
      'ఈ ఫీచర్ అందించే ప్రయోజనాన్ని వివరించండి';

  @override
  String get featureRequestWhenLabel => 'మీరు దీన్ని ఎప్పుడు ఉపయోగిస్తారు?';

  @override
  String get featureRequestWhenHint => 'ఇది సహాయపడే పరిస్థితులను వివరించండి';

  @override
  String get featureRequestSuccessMessage =>
      'ధన్యవాదాలు! మేము మీ ఫీచర్ అభ్యర్థనను స్వీకరించాము మరియు దానిని సమీక్షిస్తాము.';

  @override
  String get featureRequestSendFailed =>
      'ఫీచర్ అభ్యర్థనను పంపడంలో విఫలమైంది. దయచేసి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get notificationFollowBack => 'తిరిగి అనుసరించండి';

  @override
  String get followingTitle => 'అనుసరిస్తున్నారు';

  @override
  String followingTitleForName(String displayName) {
    return '$displayName\'లు అనుసరిస్తున్నారు';
  }

  @override
  String get followingFailedToLoadList =>
      'క్రింది జాబితాను లోడ్ చేయడంలో విఫలమైంది';

  @override
  String get followingEmptyTitle => 'ఇంకా ఎవరినీ అనుసరించడం లేదు';

  @override
  String get followersTitle => 'అనుచరులు';

  @override
  String followersTitleForName(String displayName) {
    return '$displayNameయొక్క అనుచరులు';
  }

  @override
  String get followersFailedToLoadList =>
      'అనుచరుల జాబితాను లోడ్ చేయడంలో విఫలమైంది';

  @override
  String get followersEmptyTitle => 'ఇంకా అనుచరులు లేరు';

  @override
  String get followersUpdateFollowFailed =>
      'ఫాలో స్థితిని నవీకరించడంలో విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get followersSortSemanticLabel => 'అనుచరులను క్రమబద్ధీకరించండి';

  @override
  String get followingSortSemanticLabel => 'కింది వాటిని క్రమబద్ధీకరించండి';

  @override
  String get followSortTitle => 'క్రమబద్ధీకరించండి';

  @override
  String get followSortSmart => 'తెలివైన క్రమం';

  @override
  String get followSortNewest => 'కొత్తది మొదటిది';

  @override
  String get followSortOldest => 'పాతది మొదటిది';

  @override
  String get newMessageTitle => 'కొత్త సందేశం';

  @override
  String get newMessageFindPeople => 'వ్యక్తులను కనుగొనండి';

  @override
  String get newMessageNoContacts =>
      'పరిచయాలు ఏవీ కనుగొనబడలేదు.\nవ్యక్తులను ఇక్కడ చూడటానికి వారిని అనుసరించండి.';

  @override
  String get newMessageNoUsersFound => 'వినియోగదారులు ఎవరూ కనుగొనబడలేదు';

  @override
  String get newMessageNewGroup => 'కొత్త గ్రూప్';

  @override
  String get newMessageStartChat => 'చాట్ ప్రారంభించండి';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ఇదే గరిష్ఠం: మీతో సహా $count మంది.',
      one: 'ఇదే గరిష్ఠం: మీతో సహా $count వ్యక్తి.',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'ఖాతా అందుబాటులో లేదు';

  @override
  String get userNotAvailableBody => 'ఈ ఖాతా ప్రస్తుతం అందుబాటులో లేదు.';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings =>
      'సెట్టింగ్‌లను సేవ్ చేయడంలో విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get blossomValidServerUrl =>
      'దయచేసి చెల్లుబాటు అయ్యే సర్వర్ URLని నమోదు చేయండి (ఉదా., https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'Blossom సెట్టింగ్‌లు సేవ్ చేయబడ్డాయి';

  @override
  String get blossomSaveTooltip => 'సేవ్ చేయండి';

  @override
  String get blossomAboutTitle => 'Blossom గురించి';

  @override
  String get blossomAboutDescription =>
      'Blossom అనేది వికేంద్రీకృత మీడియా నిల్వ ప్రోటోకాల్, ఇది ఏదైనా అనుకూలమైన సర్వర్‌కి వీడియోలను అప్‌లోడ్ చేయడానికి మిమ్మల్ని అనుమతిస్తుంది. డిఫాల్ట్‌గా, వీడియోలు Divine యొక్క Blossom సర్వర్‌కి అప్‌లోడ్ చేయబడతాయి. బదులుగా అనుకూల సర్వర్‌ని ఉపయోగించడానికి దిగువ ఎంపికను ప్రారంభించండి.';

  @override
  String get blossomUseCustomServer => 'కస్టమ్ Blossom సర్వర్ ఉపయోగించండి';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      'వీడియోలు మీ అనుకూల Blossom సర్వర్‌కి అప్‌లోడ్ చేయబడతాయి';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      'మీ వీడియోలు ప్రస్తుతం Divine యొక్క Blossom సర్వర్‌కి అప్‌లోడ్ చేయబడుతున్నాయి';

  @override
  String get blossomCustomServerUrl => 'కస్టమ్ Blossom సర్వర్ URL';

  @override
  String get blossomCustomServerHelper =>
      'మీ అనుకూల Blossom సర్వర్ యొక్క URLని నమోదు చేయండి';

  @override
  String get blossomPopularServers => 'జనాదరణ పొందిన Blossom సర్వర్లు';

  @override
  String get blossomServerUrlMustUseHttps =>
      'Blossom సర్వర్ URL తప్పనిసరిగా https://ని ఉపయోగించాలి';

  @override
  String get blueskyFailedToUpdateCrosspost =>
      'క్రాస్‌పోస్ట్ సెట్టింగ్‌ని నవీకరించడంలో విఫలమైంది';

  @override
  String get blueskySignInRequired =>
      'Bluesky సెట్టింగ్‌లను నిర్వహించడానికి సైన్ ఇన్ చేయండి';

  @override
  String get blueskyPublishVideos => 'వీడియోలను Blueskyకి ప్రచురించండి';

  @override
  String get blueskyEnabledSubtitle => 'మీ వీడియోలు Blueskyకి ప్రచురించబడతాయి';

  @override
  String get blueskyDisabledSubtitle => 'మీ వీడియోలు Blueskyకి ప్రచురించబడవు';

  @override
  String get blueskyBackfillDisclosureTitle =>
      'మీ గత వీడియోలు కూడా పోస్ట్ చేయబడతాయి';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'మీరు దీన్ని ఆన్ చేసినప్పుడు, Divine మీ పాత వీడియోలను Blueskyకి పంపడం ప్రారంభిస్తుంది.';

  @override
  String get blueskyHandle => 'Bluesky హ్యాండిల్';

  @override
  String get blueskyDid => 'Bluesky DID';

  @override
  String get blueskyStatus => 'స్థితి';

  @override
  String get blueskyStatusReady => 'ఖాతా అందించబడింది మరియు సిద్ధంగా ఉంది';

  @override
  String get blueskyStatusPending => 'ఖాతా ప్రొవిజనింగ్ ప్రోగ్రెస్‌లో ఉంది...';

  @override
  String get blueskyStatusFailed => 'ఖాతా కేటాయింపు విఫలమైంది';

  @override
  String get blueskyStatusDisabled => 'ఖాతా నిలిపివేయబడింది';

  @override
  String get blueskyStatusNotLinked => 'సంఖ్య Bluesky ఖాతా లింక్ చేయబడింది';

  @override
  String get blueskyUsernameRequired =>
      'Blueskyకి ప్రచురించే ముందు divine.వీడియో హ్యాండిల్‌ని సెటప్ చేయండి';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'Bluesky ప్రచురణకు క్లెయిమ్ చేయబడిన వినియోగదారు పేరు అవసరం.divine.వీడియో హ్యాండిల్.';

  @override
  String get blueskyUsernameSyncPending =>
      'మీ Divine హ్యాండిల్ క్లెయిమ్ చేయబడింది. మేము దీన్ని Blueskyకి లింక్ చేస్తున్నాము - క్షణంలో మళ్లీ ప్రయత్నించండి.';

  @override
  String get blueskyStatusUnavailableRetry =>
      'మేము మీ Divine హ్యాండిల్‌ని తనిఖీ చేయలేకపోయాము. మళ్లీ ప్రయత్నించండి.';

  @override
  String get blueskySetUpHandle => 'సెటప్';

  @override
  String get blueskyTemporarilyUnavailable =>
      'Bluesky ప్రచురణ తాత్కాలికంగా అందుబాటులో లేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get searchSomethingWentWrong => 'ఏదో తప్పు జరిగింది';

  @override
  String get searchTryAgain => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get searchForLists => 'జాబితాల కోసం శోధించండి';

  @override
  String get searchFindCuratedVideoLists =>
      'క్యూరేటెడ్ వీడియో జాబితాలను కనుగొనండి';

  @override
  String get searchEnterQuery => 'శోధన ప్రశ్నను నమోదు చేయండి';

  @override
  String get searchDiscoverSomethingInteresting =>
      'ఆసక్తికరమైనదాన్ని కనుగొనండి';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'వ్యక్తులు';

  @override
  String get searchPeopleLoadingLabel => 'వ్యక్తుల ఫలితాలను లోడ్ చేస్తోంది';

  @override
  String get searchTagsSectionHeader => 'ట్యాగ్‌లు';

  @override
  String get searchTagsLoadingLabel => 'ట్యాగ్ ఫలితాలు లోడ్ అవుతోంది';

  @override
  String get searchVideosSectionHeader => 'వీడియోలు';

  @override
  String get searchVideosLoadingLabel => 'వీడియో ఫలితాలు లోడ్ అవుతోంది';

  @override
  String get searchVideosSortOptionsLabel =>
      'వీడియో ఫలితాలను క్రమబద్ధీకరించండి';

  @override
  String get searchVideosSortTrending => 'హాట్';

  @override
  String get searchVideosSortLoops => 'చాలా లూప్‌లు';

  @override
  String get searchVideosSortEngagement => 'అత్యంత నిశ్చితార్థం';

  @override
  String get searchVideosSortRecent => 'ఇటీవలిది';

  @override
  String get searchListsSectionHeader => 'జాబితాలు';

  @override
  String get searchListsLoadingLabel => 'జాబితా ఫలితాలు లోడ్ అవుతోంది';

  @override
  String get cameraAgeRestriction =>
      'కంటెంట్‌ని సృష్టించడానికి మీకు 16 లేదా అంతకంటే ఎక్కువ వయస్సు ఉండాలి';

  @override
  String get keyImportInsecureBunkerRelay =>
      'Bunker రిలే తప్పనిసరిగా wss://ని ఉపయోగించాలి (ws:// లోకల్ హోస్ట్ కోసం మాత్రమే అనుమతించబడుతుంది)';

  @override
  String get timeNow => 'ఇప్పుడు';

  @override
  String timeShortMinutes(int count) {
    return '$countమీ';
  }

  @override
  String timeShortHours(int count) {
    return '${count}h';
  }

  @override
  String timeShortDays(int count) {
    return '$countడి';
  }

  @override
  String timeShortWeeks(int count) {
    return '${count}w';
  }

  @override
  String timeShortMonths(int count) {
    return '$countమో';
  }

  @override
  String timeShortYears(int count) {
    return '$countవై';
  }

  @override
  String get timeVerboseNow => 'ఇప్పుడు';

  @override
  String timeAgo(String time) {
    return '$timeక్రితం';
  }

  @override
  String get timeToday => 'ఈరోజు';

  @override
  String get timeYesterday => 'నిన్న';

  @override
  String get timeJustNow => 'ఇప్పుడే';

  @override
  String timeMinutesAgo(int count) {
    return '$countమీ క్రితం';
  }

  @override
  String timeHoursAgo(int count) {
    return '${count}h క్రితం';
  }

  @override
  String timeDaysAgo(int count) {
    return '${count}d క్రితం';
  }

  @override
  String get draftTimeJustNow => 'ఇప్పుడే';

  @override
  String get contentLabelNudity => 'నగ్నత్వం';

  @override
  String get contentLabelSexualContent => 'లైంగిక కంటెంట్';

  @override
  String get contentLabelPornography => 'అశ్లీలత';

  @override
  String get contentLabelGraphicMedia => 'గ్రాఫిక్ మీడియా';

  @override
  String get contentLabelViolence => 'హింస';

  @override
  String get contentLabelSelfHarm => 'స్వీయ-హాని/ఆత్మహత్య';

  @override
  String get contentLabelDrugUse => 'డ్రగ్ వాడకం';

  @override
  String get contentLabelAlcohol => 'మద్యం';

  @override
  String get contentLabelTobacco => 'పొగాకు/ధూమపానం';

  @override
  String get contentLabelGambling => 'జూదం';

  @override
  String get contentLabelProfanity => 'అసభ్యత';

  @override
  String get contentLabelHateSpeech => 'ద్వేషపూరిత ప్రసంగం';

  @override
  String get contentLabelHarassment => 'వేధింపు';

  @override
  String get contentLabelFlashingLights => 'ఫ్లాషింగ్ లైట్లు';

  @override
  String get contentLabelAiGenerated => 'AI-జనరేటెడ్';

  @override
  String get contentLabelDeepfake => 'డీప్‌ఫేక్';

  @override
  String get contentLabelSpam => 'స్పామ్';

  @override
  String get contentLabelScam => 'స్కామ్/మోసం';

  @override
  String get contentLabelSpoiler => 'స్పాయిలర్';

  @override
  String get contentLabelMisleading => 'తప్పుదారి పట్టించేది';

  @override
  String get contentLabelSensitiveContent => 'సున్నితమైన కంటెంట్';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorNameమీ వీడియోను ఇష్టపడ్డారు';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName మిమ్మల్ని ట్యాగ్ చేసిన వీడియోను ఇష్టపడ్డారు';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorNameమీ వ్యాఖ్యను ఇష్టపడ్డారు';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorNameమీ వ్యాఖ్యను ఇష్టపడ్డారు';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorNameమీ వీడియోపై వ్యాఖ్యానించారు';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorNameమిమ్మల్ని అనుసరించడం ప్రారంభించారు';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorNameమిమ్మల్ని పేర్కొన్నారు';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorNameమీ వీడియోను మళ్లీ పోస్ట్ చేసారు';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorNameకొత్త vineని పోస్ట్ చేసారు';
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
      other: '$count',
      one: 'మీ vine\nమీ తీగల్లో ',
    );
    return '$actorNameజోడించబడింది $_temp0వరకు $listName';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorNameమీ వ్యాఖ్యకు ప్రత్యుత్తరం ఇచ్చారు';
  }

  @override
  String get notificationAndConnector => 'మరియు';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countఇతరులు',
      one: '1 ఇతర',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => 'మీకు కొత్త అప్‌డేట్ ఉంది';

  @override
  String get commentReplyToPrefix => 'Re:';

  @override
  String get commentsErrorLoadFailed => 'వ్యాఖ్యలను లోడ్ చేయడంలో విఫలమైంది';

  @override
  String get commentsErrorNotAuthenticatedComment =>
      'దయచేసి వ్యాఖ్యానించడానికి సైన్ ఇన్ చేయండి';

  @override
  String get commentsErrorPostCommentFailed =>
      'వ్యాఖ్యను పోస్ట్ చేయడంలో విఫలమైంది';

  @override
  String get commentsErrorPostReplyFailed =>
      'ప్రత్యుత్తరాన్ని పోస్ట్ చేయడంలో విఫలమైంది';

  @override
  String get commentsErrorEditFailed => 'వ్యాఖ్యను సవరించడంలో విఫలమైంది';

  @override
  String get commentsErrorNotAuthenticatedInteract =>
      'పరస్పర చర్య చేయడానికి దయచేసి సైన్ ఇన్ చేయండి';

  @override
  String get commentsErrorVoteFailed => 'వ్యాఖ్యపై ఓటు వేయడం విఫలమైంది';

  @override
  String get commentsErrorBlockFailed => 'వినియోగదారుని నిరోధించడంలో విఫలమైంది';

  @override
  String get commentsErrorDeleteFailed => 'వ్యాఖ్యను తొలగించడంలో విఫలమైంది';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countవ్యాఖ్యలు',
      one: '$countవ్యాఖ్య',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count కొత్తవి',
      one: '$count కొత్తది',
    );
    return '$_temp0';
  }

  @override
  String get commentsVideoReplyPending => 'పోస్టింగ్…';

  @override
  String get commentsVideoReplyPendingSemanticLabel =>
      'మీ వీడియో ప్రత్యుత్తరం పోస్ట్ చేయబడుతోంది';

  @override
  String get commentsSortRecent => 'ఇటీవలిది';

  @override
  String get commentsSortTop => 'టాప్';

  @override
  String get commentsSortSemanticLabel => 'వ్యాఖ్యల క్రమబద్ధీకరణ';

  @override
  String get commentsHiddenToggleSemanticLabel => 'దాచిన వ్యాఖ్యలను చూపించండి';

  @override
  String get commentsHiddenNotice =>
      'సృష్టికర్త ఈ వ్యాఖ్యలను ఉద్దేశపూర్వకంగా దాచారు.';

  @override
  String get commentsHiddenNoticeOwner =>
      'మీరు ఈ వ్యాఖ్యలను Divineలో దాచారు. ఇతర యాప్‌లు, సైట్‌లు వాటిని ఇంకా చూపించవచ్చు, కాబట్టి హానికరమైనదేదైనా నివేదించండి.';

  @override
  String get commentHiddenReportPrompt =>
      'ఈ వ్యాఖ్యను కూడా నివేదించాలనుకుంటున్నారా?';

  @override
  String get commentHiddenReportAction => 'నివేదించు';

  @override
  String get commentHiddenByCreator => 'సృష్టికర్త దాచారు';

  @override
  String get commentHiddenByYou => 'మీరు దాచారు';

  @override
  String get commentOptionsHideLabel => 'వ్యాఖ్యను దాచండి';

  @override
  String get commentOptionsHideSemanticLabel =>
      'మీ వీడియోలో ఈ వ్యాఖ్యను దాచండి';

  @override
  String get commentOptionsShowLabel => 'వ్యాఖ్యను చూపించండి';

  @override
  String get commentOptionsShowSemanticLabel =>
      'మీ వీడియోలో ఈ వ్యాఖ్యను మళ్లీ చూపించండి';

  @override
  String get commentsErrorModerationFailed =>
      'దాచిన వ్యాఖ్యలను అప్‌డేట్ చేయడం విఫలమైంది. మళ్లీ ప్రయత్నించండి.';

  @override
  String get commentReply => 'ప్రత్యుత్తరం ఇవ్వండి';

  @override
  String get commentReplySemanticLabel => 'వ్యాఖ్యకు ప్రత్యుత్తరం ఇవ్వండి';

  @override
  String get commentUpvoteLabel => 'వ్యాఖ్యను అనుకూల ఓటు వేయండి';

  @override
  String get commentRemoveUpvoteLabel => 'అప్‌వోట్‌ను తీసివేయండి';

  @override
  String get commentDownvoteLabel => 'వ్యాఖ్యను డౌన్‌వోట్ చేయండి';

  @override
  String get commentRemoveDownvoteLabel => 'డౌన్‌వోట్‌ను తీసివేయండి';

  @override
  String get commentsInputHint => 'వ్యాఖ్యను జోడించండి...';

  @override
  String get commentsInputHintEdit => 'వ్యాఖ్యను సవరించండి...';

  @override
  String get commentsEmptyTitle => 'ఇంకా వ్యాఖ్యలు లేవు';

  @override
  String get commentsEmptySubtitle => 'పార్టీని ప్రారంభించండి!';

  @override
  String get draftUntitled => 'శీర్షిక లేదు';

  @override
  String get contentWarningNone => 'ఏదీ లేదు';

  @override
  String get textBackgroundNone => 'ఏదీ లేదు';

  @override
  String get textBackgroundSolid => 'ఘన';

  @override
  String get textBackgroundHighlight => 'హైలైట్';

  @override
  String get textBackgroundTransparent => 'పారదర్శకం';

  @override
  String get textAlignLeft => 'ఎడమ';

  @override
  String get textAlignRight => 'కుడి';

  @override
  String get textAlignCenter => 'కేంద్రం';

  @override
  String get cameraPermissionWebUnsupportedTitle =>
      'కెమెరాకు వెబ్‌లో ఇంకా మద్దతు లేదు';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'వెబ్ వెర్షన్‌లో కెమెరా క్యాప్చర్ మరియు రికార్డింగ్ ఇంకా అందుబాటులో లేవు.';

  @override
  String get cameraPermissionBackToFeed => 'ఫీడ్‌కి తిరిగి వెళ్ళు';

  @override
  String get cameraCouldNotStart => 'కెమెరాను ప్రారంభించడం సాధ్యపడలేదు';

  @override
  String get cameraNotAllowedOnMac =>
      'Divine మీ Mac కెమెరాతో లేదా మీ iPhoneతో మాత్రమే రికార్డ్ చేస్తుంది.\nమీ దగ్గర MacBook ఉంటే, దాని మూత తెరవండి. లేకపోతే, మీ iPhoneను దగ్గరకు తీసుకువచ్చి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get cameraUnsupportedPlatform =>
      'ఈ ప్లాట్‌ఫారమ్‌లో కెమెరా ఇంకా అందుబాటులో లేదు.\nమీరు ఇప్పటికీ వీడియోలను బ్రౌజ్ చేయవచ్చు మరియు చూడవచ్చు.';

  @override
  String get cameraPermissionErrorTitle => 'అనుమతి లోపం';

  @override
  String get cameraPermissionErrorDescription =>
      'అనుమతులను తనిఖీ చేస్తున్నప్పుడు ఏదో తప్పు జరిగింది.';

  @override
  String get cameraPermissionRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get cameraPermissionAllowAccessTitle =>
      'కెమెరా & మైక్రోఫోన్ యాక్సెస్‌ను అనుమతించండి';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'ఇది యాప్‌లోనే వీడియోలను క్యాప్చర్ చేయడానికి మరియు సవరించడానికి మిమ్మల్ని అనుమతిస్తుంది, మరేమీ లేదు.';

  @override
  String get cameraPermissionGoToSettings => 'సెట్టింగ్‌లకు వెళ్లండి';

  @override
  String get videoRecorderWhySixSecondsTitle => 'ఆరు సెకన్లు ఎందుకు?';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      'త్వరిత క్లిప్‌లు ఆకస్మికతను కలిగి ఉంటాయి. 6-సెకన్ల ఫార్మాట్ మీకు ప్రామాణికమైన క్షణాలు జరిగినప్పుడు వాటిని క్యాప్చర్ చేయడంలో సహాయపడుతుంది.';

  @override
  String get videoRecorderWhySixSecondsButton => 'అర్థమైంది!';

  @override
  String get videoRecorderUploadTitle => 'ఎందుకు అప్‌లోడ్ చేయలేదు?';

  @override
  String get videoRecorderUploadBody =>
      'Divineలో మీరు చూసేది మానవ నిర్మితమైనది: ముడి మరియు క్షణంలో సంగ్రహించబడింది. అత్యధికంగా ఉత్పత్తి చేయబడిన లేదా AI-సృష్టించిన అప్‌లోడ్‌లను అనుమతించే ప్లాట్‌ఫారమ్‌ల వలె కాకుండా, మేము కెమెరా-ప్రత్యక్ష అనుభవం యొక్క ప్రామాణికతకు ప్రాధాన్యతనిస్తాము.';

  @override
  String get videoRecorderUploadBodyDetail =>
      'యాప్‌లో సృష్టిని ఉంచడం ద్వారా, కంటెంట్ నిజమైనదని మరియు సవరించబడలేదని మేము మెరుగ్గా హామీ ఇవ్వగలము. మేము ఈ సమయంలో బాహ్య గ్యాలరీ అప్‌లోడ్‌లను తెరవడం లేదు, ఆ వాస్తవికతను రక్షించడానికి మరియు మా కమ్యూనిటీని మనకు వీలైనంత వరకు సింథటిక్ కంటెంట్ లేకుండా ఉంచడానికి.';

  @override
  String get videoRecorderUploadBodyCta =>
      'వాస్తవమైనదాన్ని రోల్ చేయడానికి క్యాప్చర్ లేదా క్లాసిక్‌కి మారండి.';

  @override
  String get videoRecorderUploadLearnMore =>
      'ధృవీకరణ ఎలా పని చేస్తుందో తెలుసుకోండి';

  @override
  String get videoRecorderAutosaveFoundTitle =>
      'మేము పని పురోగతిలో ఉన్నట్లు గుర్తించాము';

  @override
  String get videoRecorderAutosaveFoundSubtitle =>
      'మీరు ఎక్కడ ఆపారో అక్కడ కొనసాగించాలనుకుంటున్నారా?';

  @override
  String get videoRecorderAutosaveContinueButton => 'అవును, కొనసాగించండి';

  @override
  String get videoRecorderAutosaveDiscardButton =>
      'లేదు, కొత్త వీడియోని ప్రారంభించండి';

  @override
  String get videoRecorderAutosaveRestoreFailure =>
      'మీ చిత్తుప్రతిని పునరుద్ధరించడం సాధ్యపడలేదు';

  @override
  String get videoRecorderStopRecordingTooltip => 'రికార్డింగ్‌ను ఆపివేయండి';

  @override
  String get videoRecorderStartRecordingTooltip => 'రికార్డింగ్ ప్రారంభించండి';

  @override
  String get videoRecorderRecordingTapToStopLabel =>
      'రికార్డింగ్. ఆపడానికి ఎక్కడైనా నొక్కండి';

  @override
  String get videoRecorderTapToStartLabel =>
      'రికార్డింగ్ ప్రారంభించడానికి ఎక్కడైనా నొక్కండి';

  @override
  String get videoRecorderDeleteLastClipLabel => 'చివరి క్లిప్‌ను తొలగించండి';

  @override
  String get videoRecorderSwitchCameraLabel => 'కెమెరాను మార్చండి';

  @override
  String get videoRecorderToggleDualCameraLabel =>
      'రెండు కెమెరాలతో రికార్డ్ చేయండి';

  @override
  String get videoRecorderDualCameraSwapLabel => 'కెమెరాలను మార్చుకోండి';

  @override
  String get videoRecorderDualCameraShapeHint =>
      'నిలువు మరియు చతురస్రం మధ్య మార్చండి';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return 'దీనికి జూమ్ చేయండి $zoom×';
  }

  @override
  String get videoRecorderToggleGridLabel => 'టోగుల్ గ్రిడ్';

  @override
  String get videoRecorderSoundLockedHint =>
      'మీ క్లిప్‌లు ఈ శబ్దంతో సింక్ అయ్యాయి. వేరే శబ్దాన్ని ఎంచుకోవడానికి వాటిని తొలగించండి.';

  @override
  String get videoRecorderClipDeletedMessage => 'క్లిప్ ట్రాష్‌కి తరలించబడింది';

  @override
  String get videoRecorderClipUndoLabel => 'అన్డు';

  @override
  String get libraryTrashEmptyTitle => 'ట్రాష్ ఖాళీగా ఉంది';

  @override
  String get libraryTrashEmptySubtitle =>
      'తొలగించబడిన క్లిప్‌లు మంచి కోసం తీసివేయబడటానికి ముందు 30 రోజుల పాటు ఇక్కడ ప్రత్యక్షంగా ఉంటాయి.';

  @override
  String get libraryTrashRestoreLabel => 'పునరుద్ధరించు';

  @override
  String get libraryTrashDeleteNowLabel => 'ఇప్పుడే తొలగించండి';

  @override
  String get libraryTrashEmptyAllLabel => 'ట్రాష్‌ను ఖాళీ చేయండి';

  @override
  String get libraryTrashDeleteConfirmTitle => 'క్లిప్‌ని ఇప్పుడే తొలగించాలా?';

  @override
  String get libraryTrashDeleteConfirmMessage =>
      'ఇది వెంటనే ట్రాష్ నుండి క్లిప్‌ను తీసివేస్తుంది.';

  @override
  String get libraryTrashEmptyConfirmTitle => 'చెత్తను ఖాళీ చేయాలా?';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countక్లిప్‌లు\nవెంటనే ట్రాష్ నుండి ',
      one: '1 క్లిప్',
    );
    return 'ఇది శాశ్వతంగా తొలగిస్తుంది$_temp0.';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count క్లిప్‌లు పునరుద్ధరించబడ్డాయి',
      one: 'క్లిప్ పునరుద్ధరించబడింది',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count క్లిప్‌లు శాశ్వతంగా తొలగించబడ్డాయి',
      one: 'క్లిప్ శాశ్వతంగా తొలగించబడింది',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => 'వీడియో రికార్డర్‌ను మూసివేయండి';

  @override
  String get videoRecorderContinueToEditorLabel => 'వీడియో ఎడిటర్‌కి కొనసాగండి';

  @override
  String get videoRecorderCameraPreviewLabel => 'కెమెరా ప్రివ్యూ';

  @override
  String get videoRecorderCameraPreviewFocusHint => 'ఫోకస్ కెమెరా';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return 'కి మారండి $modeమోడ్';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      'వీడియోని సృష్టించడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countషాట్లు మిగిలి ఉన్నాయి',
      one: '1 షాట్ మిగిలి ఉంది',
      zero: 'షాట్‌లు లేవు',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'ఫ్లాష్‌ని టోగుల్ చేయండి';

  @override
  String get videoRecorderCycleTimerLabel => 'సైకిల్ టైమర్';

  @override
  String get videoRecorderToggleAspectRatioLabel =>
      'కారక నిష్పత్తిని టోగుల్ చేయండి';

  @override
  String get videoRecorderRailFlashLabel => 'ఫ్లాష్';

  @override
  String get videoRecorderRailFlipLabel => 'ఫ్లిప్';

  @override
  String get videoRecorderRailAspectRatioLabel => 'కారక నిష్పత్తి';

  @override
  String get videoRecorderRailTimerLabel => 'టైమర్';

  @override
  String get videoRecorderRailGhostFrameLabel => 'గోస్ట్ ఫ్రేమ్';

  @override
  String get videoRecorderGhostFrameOff => 'ఆఫ్';

  @override
  String get videoRecorderGhostFrameLastTake => 'చివరి షాట్';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      'మీ చివరి షాట్ ఎక్కడ ముగిసిందో చూసి, సరిగ్గా అక్కడి నుంచే కొనసాగించండి.';

  @override
  String get videoRecorderGhostFrameLoopStart => 'లూప్ ప్రారంభం';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      'మీ వీడియో మొదటి ఫ్రేమ్‌ను చూసి, అక్కడే ముగించండి, లూప్ సాఫీగా కలుస్తుంది.';

  @override
  String get videoRecorderRailDualCameraLabel => 'డ్యూయల్ కెమెరా';

  @override
  String get videoRecorderRailShowOptionsLabel => 'కెమెరా ఎంపికలను చూపించు';

  @override
  String get videoRecorderRailHideOptionsLabel => 'కెమెరా ఎంపికలను దాచు';

  @override
  String get videoRecorderOpenCameraSettingsLabel =>
      'కెమెరా సెట్టింగ్‌లను తెరవండి';

  @override
  String get videoRecorderRailCameraSettingsLabel => 'సెట్టింగ్‌లు';

  @override
  String get videoRecorderCameraSettingsTitle => 'కెమెరా సెట్టింగ్‌లు';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => 'వ్యూఫైండర్';

  @override
  String get videoRecorderCameraSettingsGridLabel => 'గ్రిడ్';

  @override
  String get videoRecorderCameraSettingsGridHint =>
      'చిత్రాన్ని మూడు భాగాలుగా విభజించే గీతలను చూపిస్తుంది';

  @override
  String get videoRecorderCameraSettingsGridThirds => 'మూడు భాగాలు';

  @override
  String get videoRecorderCameraSettingsGridHalves => 'రెండు భాగాలు';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      'స్ప్లిట్ స్క్రీన్ కోసం మధ్యలో గీతలను చూపిస్తుంది';

  @override
  String get videoRecorderCameraSettingsGridQuarters => 'నాలుగు భాగాలు';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint =>
      'చిత్రాన్ని నాలుగు భాగాలుగా విభజించే గీతలను చూపిస్తుంది';

  @override
  String get videoRecorderCameraSettingsGridSquares => 'చదరాలు';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint =>
      'చిన్న చదరాలతో దట్టమైన గ్రిడ్‌ను చూపిస్తుంది';

  @override
  String get videoRecorderCameraSettingsLevelLabel => 'లెవెల్';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'కెమెరా నిటారుగా ఉన్నప్పుడు ఆకుపచ్చగా మారే గీతను చూపిస్తుంది';

  @override
  String get videoRecorderCameraSettingsExposureSection => 'ఎక్స్పోజర్';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => 'ప్రకాశం';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel =>
      'ఎక్స్పోజర్‌ను లాక్ చేయండి';

  @override
  String get videoRecorderCameraSettingsExposureLockHint =>
      'క్లిప్ నుండి క్లిప్‌కు ప్రకాశాన్ని ఒకేలా ఉంచుతుంది';

  @override
  String get videoRecorderCameraSettingsLowLightLabel =>
      'తక్కువ వెలుతురు బూస్ట్';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      'చీకటి దృశ్యాలను ప్రకాశవంతం చేస్తుంది, కానీ అక్కడ వీడియో ఆగి ఆగి కనిపించవచ్చు';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => 'స్లో మోషన్';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => 'సాధారణ వేగం';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => 'సగం వేగం';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter => 'పావు వేగం';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth => 'ఎనిమిదో వంతు వేగం';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed, $fps fps వద్ద, శబ్దం లేకుండా';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      'ఆడియో జోడించి ఉన్నప్పుడు అందుబాటులో లేదు';

  @override
  String get videoRecorderCameraSettingsModeAuto => 'ఆటో';

  @override
  String get videoRecorderCameraSettingsModeManual => 'మాన్యువల్';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel =>
      'మాన్యువల్ ఎక్స్‌పోజర్';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'ISO మరియు షట్టర్ స్పీడ్‌ను మీరే సెట్ చేయండి. ప్రకాశం, తక్కువ వెలుతురు బూస్ట్ మరియు ఆటో ఫ్లాష్ ఆఫ్ అవుతాయి.';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => 'షట్టర్ స్పీడ్';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return 'సెకనులో 1/$denominator వంతు';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'ఫోకస్';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel =>
      'ఫోకస్‌ను లాక్ చేయండి';

  @override
  String get videoRecorderCameraSettingsFocusLockHint =>
      'ఫోకస్‌ను ప్రస్తుత దూరంలో ఉంచుతుంది';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel => 'మాన్యువల్ ఫోకస్';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'ఫోకస్‌ను మీరే సెట్ చేయండి. మీరు లాగుతున్నప్పుడు పదునైన అంచులు ఎరుపు రంగులో వెలుగుతాయి.';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => 'దూరం';

  @override
  String get videoRecorderCameraSettingsFocusNear => 'దగ్గర';

  @override
  String get videoRecorderCameraSettingsFocusFar => 'దూరంగా';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection =>
      'వైట్ బ్యాలెన్స్';

  @override
  String get videoRecorderCameraSettingsLightLabel => 'కాంతి';

  @override
  String get videoRecorderWhiteBalanceAuto => 'ఆటో';

  @override
  String get videoRecorderWhiteBalanceIncandescent => 'బల్బ్';

  @override
  String get videoRecorderWhiteBalanceFluorescent => 'ఫ్లోరోసెంట్';

  @override
  String get videoRecorderWhiteBalanceDaylight => 'పగటి వెలుతురు';

  @override
  String get videoRecorderWhiteBalanceCloudy => 'మేఘావృతం';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel =>
      'వైట్ బ్యాలెన్స్‌ను లాక్ చేయండి';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'క్లిప్ నుండి క్లిప్‌కు రంగులను ఒకేలా ఉంచుతుంది';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      'ఆటోతో మాత్రమే పనిచేస్తుంది';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'మాన్యువల్ వైట్ బ్యాలెన్స్';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      'రంగు ఉష్ణోగ్రత మరియు టింట్‌ను మీరే సెట్ చేయండి.';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'లుక్';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'వ్యూఫైండర్‌లో కాదు, ఎడిటర్‌లో కనిపిస్తుంది';

  @override
  String get videoRecorderFilterOriginal => 'అసలు';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => 'ఫిల్టర్‌లను చూపించు';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      'రికార్డ్ బటన్ పక్కన ఫిల్టర్‌ను ఎంచుకోండి, లేదా వ్యూఫైండర్‌పై స్వైప్ చేయండి';

  @override
  String get videoRecorderNextFilterAction => 'తదుపరి ఫిల్టర్';

  @override
  String get videoRecorderPreviousFilterAction => 'మునుపటి ఫిల్టర్';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'ఫిల్టర్: $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'మైక్రోఫోన్';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => 'ఆటోమేటిక్';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'కెమెరా మైక్‌ను ఎంచుకుంటుంది';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'ఫోన్ మైక్రోఫోన్';

  @override
  String get videoRecorderMicrophoneWired => 'వైర్డ్';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'బ్లూటూత్';

  @override
  String get videoRecorderMicrophoneBluetoothHint =>
      'బ్లూటూత్, తక్కువ నాణ్యతతో రికార్డ్ చేస్తుంది';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'అన్నీ రీసెట్ చేయండి';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'మీరు కెమెరాను ఫ్లిప్ చేసినప్పుడు లేదా మూసివేసినప్పుడు ఎక్స్పోజర్, ఫోకస్ మరియు వైట్ బ్యాలెన్స్ ఆటోకు తిరిగి వస్తాయి.';

  @override
  String get videoRecorderStabilizationLabel => 'స్థిరీకరణ';

  @override
  String get videoRecorderStabilizationModeOff => 'ఆఫ్';

  @override
  String get videoRecorderStabilizationModeStandard => 'ప్రమాణం';

  @override
  String get videoRecorderStabilizationModeCinematic => 'సినిమాటిక్';

  @override
  String get videoRecorderStabilizationModeCinematicExtended =>
      'సినిమాటిక్ విస్తరించబడింది';

  @override
  String get videoRecorderStabilizationModePreviewOptimized =>
      'ప్రివ్యూ ఆప్టిమైజ్ చేయబడింది';

  @override
  String get videoRecorderStabilizationModeLowLatency => 'తక్కువ జాప్యం';

  @override
  String get videoRecorderStabilizationModeAuto => 'ఆటో';

  @override
  String get videoRecorderFlashValueOff => 'ఆఫ్';

  @override
  String get videoRecorderFlashValueOn => 'ఆన్';

  @override
  String get videoRecorderFlashValueAuto => 'ఆటో';

  @override
  String get videoRecorderTimerValueOff => 'ఆఫ్';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3 సెకన్లు';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5 సెకన్లు';

  @override
  String get videoRecorderTimerValueTenSeconds => '10 సెకన్లు';

  @override
  String get videoRecorderAspectRatioValueSquare => 'స్క్వేర్';

  @override
  String get videoRecorderAspectRatioValueVertical => 'నిలువు';

  @override
  String get videoRecorderCameraValueFront => 'ఫ్రంట్ కెమెరా';

  @override
  String get videoRecorderCameraValueBack => 'వెనుక కెమెరా';

  @override
  String get videoRecorderLibraryEmptyLabel => 'క్లిప్ లైబ్రరీ, క్లిప్‌లు లేవు';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'క్లిప్ లైబ్రరీని తెరవండి, $clipCountక్లిప్‌లు',
      one: 'క్లిప్ లైబ్రరీని తెరవండి, 1 క్లిప్',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'స్టాప్-మోషన్ లైబ్రరీని తెరవండి, $frameCountఫ్రేమ్‌లు',
      one: 'స్టాప్-మోషన్ లైబ్రరీని తెరవండి, 1 ఫ్రేమ్',
      zero: 'స్టాప్-మోషన్ లైబ్రరీని తెరవండి',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'కెమెరా';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'కెమెరా తెరవండి';

  @override
  String get videoEditorLibraryLabel => 'లైబ్రరీ';

  @override
  String get videoEditorTextLabel => 'వచనం';

  @override
  String get videoEditorDrawLabel => 'డ్రా';

  @override
  String get videoEditorCensorLabel => 'సెన్సార్';

  @override
  String get videoEditorBlurLabel => 'బ్లర్';

  @override
  String get videoEditorFilterLabel => 'ఫిల్టర్';

  @override
  String get videoEditorTuneLabel => 'సర్దుబాటు';

  @override
  String get videoEditorEffectsLabel => 'ఎఫెక్ట్‌లు';

  @override
  String get videoEditorOpenEffectsSemanticLabel =>
      'ఎఫెక్ట్‌ల ఎడిటర్‌ను తెరవండి';

  @override
  String get videoEditorEffectNone => 'ఏదీ లేదు';

  @override
  String get videoEditorEffectGlitch => 'గ్లిచ్';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => 'పిక్సలేట్';

  @override
  String get videoEditorEffectRgbSplit => 'RGB విభజన';

  @override
  String get videoEditorEffectTvStatic => 'స్టాటిక్';

  @override
  String get videoEditorEffectPixelPulse => 'పిక్సెల్ పల్స్';

  @override
  String get videoEditorEffectOldFilm => 'పాత ఫిల్మ్';

  @override
  String get videoEditorEffectStrobe => 'స్ట్రోబ్';

  @override
  String get videoEditorEffectNegativeFlash => 'నెగటివ్ ఫ్లాష్';

  @override
  String get videoEditorEffectVignette => 'విగ్నెట్';

  @override
  String get videoEditorEffectBlockGlitch => 'బ్లాక్ గ్లిచ్';

  @override
  String get videoEditorEffectFilmGrain => 'ఫిల్మ్ గ్రెయిన్';

  @override
  String get videoEditorEffectSignalInterference => 'సిగ్నల్ అంతరాయం';

  @override
  String get videoEditorEffectCrt => 'CRT';

  @override
  String get videoEditorEffectShake => 'షేక్';

  @override
  String get videoEditorEffectZoomPulse => 'జూమ్ పల్స్';

  @override
  String get videoEditorEffectMirror => 'అద్దం';

  @override
  String get videoEditorEffectKaleidoscope => 'కలైడోస్కోప్';

  @override
  String get videoEditorEffectSplitScreen => 'స్ప్లిట్ స్క్రీన్';

  @override
  String get videoEditorEffectWave => 'వేవ్';

  @override
  String get videoEditorEffectGlow => 'మెరుపు';

  @override
  String get videoEditorEffectEcho => 'ప్రతిధ్వని';

  @override
  String get videoEditorEffectTimeSplit => 'టైమ్ స్ప్లిట్';

  @override
  String get videoEditorEffectTimeMirror => 'టైమ్ మిర్రర్';

  @override
  String get videoEditorEffectLenticular => 'లెంటిక్యులర్ కార్డ్';

  @override
  String get videoEditorEffectLongExposure => 'లాంగ్ ఎక్స్‌పోజర్';

  @override
  String get videoEditorEffectMotionOnly => 'కదలిక మాత్రమే';

  @override
  String get videoEditorEffectStutter => 'తడబాటు';

  @override
  String get videoEditorEffectTimeWarp => 'టైమ్ వార్ప్';

  @override
  String get videoEditorEffectCloneTrail => 'క్లోన్ ట్రెయిల్';

  @override
  String get videoEditorEffectTapeRewind => 'టేప్ రివైండ్';

  @override
  String get videoEditorEffectDatamosh => 'డేటామోష్';

  @override
  String get videoEditorEffectPixelSort => 'పిక్సెల్ సార్ట్';

  @override
  String get videoEditorEffectDeepFried => 'డీప్ ఫ్రైడ్';

  @override
  String get videoEditorEffectPixelStretch => 'పిక్సెల్ స్ట్రెచ్';

  @override
  String get videoEditorEffectFisheye => 'ఫిష్‌ఐ';

  @override
  String get videoEditorEffectPinch => 'పించ్';

  @override
  String get videoEditorEffectDrops => 'బిందువులు';

  @override
  String get videoEditorEffectLightLeak => 'కాంతి లీక్';

  @override
  String get videoEditorEffectLightRays => 'కాంతి కిరణాలు';

  @override
  String get videoEditorEffectAnamorphic => 'అనామార్ఫిక్';

  @override
  String get videoEditorEffectPrism => 'ప్రిజం';

  @override
  String get videoEditorEffectWindowLight => 'కిటికీ కాంతి';

  @override
  String get videoEditorEffectSpotlight => 'స్పాట్‌లైట్';

  @override
  String get videoEditorEffectDisco => 'డిస్కో';

  @override
  String get videoEditorEffectLaser => 'లేజర్';

  @override
  String get videoEditorEffectLightning => 'మెరుపు';

  @override
  String get videoEditorEffectLensFlare => 'లెన్స్ ఫ్లేర్';

  @override
  String get videoEditorEffectPoliceLights => 'పోలీస్ లైట్లు';

  @override
  String get videoEditorEffectAurora => 'ధ్రువ కాంతి';

  @override
  String get videoEditorEffectFirelight => 'నిప్పు వెలుగు';

  @override
  String get videoEditorEffectBlackLight => 'బ్లాక్ లైట్';

  @override
  String get videoEditorEffectInstantPhoto => 'ఇన్‌స్టంట్ ఫోటో';

  @override
  String get videoEditorEffectWebcam => 'వెబ్‌క్యామ్ 2005';

  @override
  String get videoEditorEffectBrokenScreen => 'పగిలిన స్క్రీన్';

  @override
  String get videoEditorEffectDigitalRain => 'డిజిటల్ వర్షం';

  @override
  String get videoEditorEffectChalkboard => 'నల్లబల్ల';

  @override
  String get videoEditorEffectUnderwater => 'నీటి అడుగున';

  @override
  String get videoEditorEffectBlackHole => 'బ్లాక్ హోల్';

  @override
  String get videoEditorEffectInsectEye => 'కీటకం కన్ను';

  @override
  String get videoEditorEffectStarGlint => 'నక్షత్ర మెరుపు';

  @override
  String get videoEditorEffectTilt3d => '3D వంపు';

  @override
  String get videoEditorEffectFrozenWindow => 'స్తంభించిన విండో';

  @override
  String get videoEditorEffectPixelDust => 'పిక్సెల్ ధూళి';

  @override
  String get videoEditorEffectRobotVision => 'రోబో చూపు';

  @override
  String get videoEditorEffectKnitted => 'అల్లిక';

  @override
  String get videoEditorEffectLineRelief => 'గీతల ఉబ్బు';

  @override
  String get videoEditorEffectFunhouseMirror => 'వంకర అద్దం';

  @override
  String get videoEditorEffectMirrorLake => 'అద్దం సరస్సు';

  @override
  String get videoEditorEffectFrost => 'మంచు పూలు';

  @override
  String get videoEditorEffectNeonFrame => 'నియాన్ ఫ్రేమ్';

  @override
  String get videoEditorEffectPassingCar => 'వెళ్తున్న కారు';

  @override
  String get videoEditorEffectPhotoRain => 'ఫోటోల వర్షం';

  @override
  String get videoEditorEffectScratchArt => 'స్క్రాచ్ ఆర్ట్';

  @override
  String get videoEditorEffectVinyl => 'వినైల్ రికార్డ్';

  @override
  String get videoEditorEffectSandstorm => 'ఇసుక తుఫాను';

  @override
  String get videoEditorEffectSnow => 'మంచు';

  @override
  String get videoEditorEffectConfetti => 'కాన్ఫెట్టి';

  @override
  String get videoEditorEffectHearts => 'హృదయాలు';

  @override
  String get videoEditorEffectSparkles => 'మెరుపులు';

  @override
  String get videoEditorEffectRain => 'వర్షం';

  @override
  String get videoEditorEffectLeaves => 'ఆకులు';

  @override
  String get videoEditorEffectBlossoms => 'పూరేకులు';

  @override
  String get videoEditorEffectBubbles => 'బుడగలు';

  @override
  String get videoEditorEffectBokeh => 'బోకే';

  @override
  String get videoEditorEffectMusicNotes => 'స్వరాలు';

  @override
  String get videoEditorEffectStars => 'నక్షత్రాలు';

  @override
  String get videoEditorEffectFireflies => 'మిణుగురులు';

  @override
  String get videoEditorEffectEmbers => 'నిప్పుకణికలు';

  @override
  String get videoEditorEffectMoney => 'డబ్బు';

  @override
  String get videoEditorEffectBalloons => 'బెలూన్లు';

  @override
  String get videoEditorEffectEmojiRain => 'ఎమోజీ వర్షం';

  @override
  String get videoEditorEffectFireworks => 'బాణసంచా';

  @override
  String get videoEditorEffectFog => 'పొగమంచు';

  @override
  String get videoEditorEffectButterflies => 'సీతాకోకచిలుకలు';

  @override
  String get videoEditorEffectFlames => 'మంటలు';

  @override
  String get videoEditorEffectShootingStars => 'రాలే నక్షత్రాలు';

  @override
  String get videoEditorEffectPaperPlanes => 'కాగితపు విమానాలు';

  @override
  String get videoEditorEffectStreamers => 'కాగితపు రిబ్బన్లు';

  @override
  String get videoEditorEffectDandelions => 'డాండెలైన్లు';

  @override
  String get videoEditorEffectBats => 'గబ్బిలాలు';

  @override
  String get videoEditorEffectStarFlight => 'నక్షత్రాల ప్రయాణం';

  @override
  String get videoEditorEffectColorPowder => 'రంగుల పొడి';

  @override
  String get videoEditorEffectTiltShift => 'టిల్ట్-షిఫ్ట్';

  @override
  String get videoEditorEffectZoomBlur => 'జూమ్ బ్లర్';

  @override
  String get videoEditorEffectSpinBlur => 'స్పిన్ బ్లర్';

  @override
  String get videoEditorEffectHandheldSway => 'హ్యాండ్‌హెల్డ్ స్వే';

  @override
  String get videoEditorEffectSpeedLines => 'స్పీడ్ లైన్స్';

  @override
  String get videoEditorEffectShockwave => 'షాక్‌వేవ్';

  @override
  String get videoEditorEffectSubwoofer => 'సబ్‌వూఫర్';

  @override
  String get videoEditorEffectHeartbeat => 'గుండె చప్పుడు';

  @override
  String get videoEditorEffectSlowZoom => 'స్లో జూమ్';

  @override
  String get videoEditorEffectPlasma => 'ప్లాస్మా';

  @override
  String get videoEditorEffectEnergyWave => 'శక్తి తరంగం';

  @override
  String get videoEditorEffectSmokeBurst => 'పొగ పేలుడు';

  @override
  String get videoEditorEffectComic => 'కామిక్';

  @override
  String get videoEditorEffectSwirl => 'సుడిగుండం';

  @override
  String get videoEditorEffectRipple => 'అలలు';

  @override
  String get videoEditorEffectFlutedGlass => 'ఫ్లూటెడ్ గ్లాస్';

  @override
  String get videoEditorEffectFrostedGlass => 'మసక గాజు';

  @override
  String get videoEditorEffectTunnel => 'సొరంగం';

  @override
  String get videoEditorEffectSpiralTunnel => 'సర్పిలాకార సొరంగం';

  @override
  String get videoEditorEffectHeatHaze => 'వేడి అలలు';

  @override
  String get videoEditorEffectShatteredGlass => 'పగిలిన గాజు';

  @override
  String get videoEditorEffectTinyPlanet => 'చిన్న గ్రహం';

  @override
  String get videoEditorEffectEightBit => '8-బిట్';

  @override
  String get videoEditorEffectAnaglyph => '3D కళ్లద్దాలు';

  @override
  String get videoEditorEffectCamcorder => 'క్యామ్‌కార్డర్';

  @override
  String get videoEditorEffectHandheld => 'హ్యాండ్‌హెల్డ్ గేమ్ స్క్రీన్';

  @override
  String get videoEditorEffectFilmBurn => 'కాలిన ఫిల్మ్';

  @override
  String get videoEditorEffectLedWall => 'LED వాల్';

  @override
  String get videoEditorEffectCctv => 'సీసీటీవీ కెమెరా';

  @override
  String get videoEditorEffectRiso => 'రిసో ప్రింట్';

  @override
  String get videoEditorEffectPopArt => 'పాప్ ఆర్ట్';

  @override
  String get videoEditorEffectPaperCut => 'పేపర్ కట్';

  @override
  String get videoEditorEffectCrossStitch => 'క్రాస్ స్టిచ్';

  @override
  String get videoEditorEffectBricks => 'బ్లాక్స్';

  @override
  String get videoEditorEffectWatercolor => 'వాటర్‌కలర్';

  @override
  String get videoEditorEffectOilPaint => 'ఆయిల్ పెయింట్';

  @override
  String get videoEditorEffectPencilSketch => 'పెన్సిల్ స్కెచ్';

  @override
  String get videoEditorEffectNeonEdges => 'నియాన్ అంచులు';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => 'స్టెయిన్డ్ గ్లాస్';

  @override
  String get videoEditorEffectThermal => 'థర్మల్';

  @override
  String get videoEditorEffectNightVision => 'నైట్ విజన్';

  @override
  String get videoEditorEffectXRay => 'ఎక్స్-రే';

  @override
  String get videoEditorEffectHologram => 'హోలోగ్రామ్';

  @override
  String get videoEditorEffectEmboss => 'ఎంబాస్';

  @override
  String get videoEditorEffectBlueprint => 'బ్లూప్రింట్';

  @override
  String get videoEditorEffectTealOrange => 'టీల్ & ఆరెంజ్';

  @override
  String get videoEditorEffectWarmFilm => 'వెచ్చని ఫిల్మ్';

  @override
  String get videoEditorEffectSlideFilm => 'స్లైడ్ ఫిల్మ్';

  @override
  String get videoEditorEffectCoolFilm => 'చల్లని ఫిల్మ్';

  @override
  String get videoEditorEffectMatte => 'మ్యాట్';

  @override
  String get videoEditorEffectBleachBypass => 'బ్లీచ్ బైపాస్';

  @override
  String get videoEditorEffectCrossProcess => 'క్రాస్ ప్రాసెస్';

  @override
  String get videoEditorEffectGoldenHour => 'గోల్డెన్ అవర్';

  @override
  String get videoEditorEffectMoonlight => 'వెన్నెల';

  @override
  String get videoEditorEffectSilver => 'వెండి';

  @override
  String get videoEditorEffectInfrared => 'ఇన్‌ఫ్రారెడ్';

  @override
  String get videoEditorEffectHorror => 'హారర్';

  @override
  String get videoEditorEffectColorSplash => 'కలర్ స్ప్లాష్';

  @override
  String get videoEditorEffectCyberpunk => 'సైబర్‌పంక్';

  @override
  String get videoEditorEffectVaporwave => 'వేపర్‌వేవ్';

  @override
  String get videoEditorEffectRainbowCycle => 'ఇంద్రధనస్సు చక్రం';

  @override
  String get videoEditorEffectCategoryRetro => 'రెట్రో';

  @override
  String get videoEditorEffectCategoryArt => 'ఆర్ట్';

  @override
  String get videoEditorEffectCategoryGlitch => 'గ్లిచ్';

  @override
  String get videoEditorEffectCategoryDistort => 'వక్రీకరణ';

  @override
  String get videoEditorEffectCategoryLight => 'కాంతి';

  @override
  String get videoEditorEffectCategoryMotion => 'కదలిక';

  @override
  String get videoEditorEffectCategoryTime => 'సమయం';

  @override
  String get videoEditorEffectCategoryParticles => 'కణాలు';

  @override
  String get videoEditorEffectCategoryLooks => 'లుక్స్';

  @override
  String get videoEditorEffectCategoryIntro => 'ఇంట్రో';

  @override
  String get videoEditorEffectCategoryOutro => 'అవుట్రో';

  @override
  String get videoEditorEffectCategoryFavorites => 'ఇష్టమైనవి';

  @override
  String get videoEditorEffectCategoryOnVideo => 'ఈ వీడియోలో';

  @override
  String get videoEditorEffectCategoryRecent => 'ఇటీవలివి';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return '$effectను ఇష్టమైనవాటికి జోడించండి';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return '$effectను ఇష్టమైనవాటి నుండి తీసివేయండి';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return '$effect ఇష్టమైనవాటికి జోడించబడింది';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return '$effect ఇష్టమైనవాటి నుండి తీసివేయబడింది';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      'మీ ఇష్టమైనవాటిని అప్‌డేట్ చేయడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoEditorEffectShapeFadeColor => 'ఫేడ్ రంగు, నలుపు నుండి తెలుపు';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'అంచు మృదుత్వం';

  @override
  String get videoEditorEffectShapeCinemaBars => 'బార్‌ల సంఖ్య';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'మడతల సంఖ్య';

  @override
  String get videoEditorEffectShapeFocusBlur => 'బ్లర్ తీవ్రత';

  @override
  String get videoEditorEffectShapeTvGlow => 'గ్లో పరిమాణం';

  @override
  String get videoEditorEffectShapeCountdownWear => 'ఫిల్మ్ అరుగుదల';

  @override
  String get videoEditorEffectShapeGlitchBlocks =>
      'బ్లాక్ ఆకారం, చతురస్రాల నుండి పట్టీల వరకు';

  @override
  String get videoEditorEffectShapePixelateSize => 'పిక్సెల్ పరిమాణం';

  @override
  String get videoEditorEffectShapeShutterBlades => 'బ్లేడ్‌ల సంఖ్య';

  @override
  String get videoEditorEffectShapeBlindsSlats => 'పలకల సంఖ్య';

  @override
  String get videoEditorEffectShapeInkDrops => 'ఇంక్ చుక్కల సంఖ్య';

  @override
  String get videoEditorEffectShapeZipperTeeth => 'పళ్ల పరిమాణం';

  @override
  String get videoEditorEffectShapeFogDensity => 'ఆవిరి సాంద్రత';

  @override
  String get videoEditorEffectShapeWipes => 'తుడుపుల సంఖ్య';

  @override
  String get videoEditorEffectShapeFlakeSize => 'మంచు రేకుల పరిమాణం';

  @override
  String get videoEditorEffectShapeCoinSize => 'నాణెం పరిమాణం';

  @override
  String get videoEditorEffectShapeBalloonSize => 'బెలూన్ల పరిమాణం';

  @override
  String get videoEditorEffectShapeCloudSize => 'మేఘాల పరిమాణం';

  @override
  String get videoEditorEffectShapePetalSize => 'రేకుల పరిమాణం';

  @override
  String get videoEditorEffectFadeIn => 'ఫేడ్ ఇన్';

  @override
  String get videoEditorEffectFadeOut => 'ఫేడ్ అవుట్';

  @override
  String get videoEditorEffectCircleOpen => 'వృత్తం తెరుచుకోవడం';

  @override
  String get videoEditorEffectCircleClose => 'వృత్తం మూసుకోవడం';

  @override
  String get videoEditorEffectCinemaOpen => 'సినిమా తెరుచుకోవడం';

  @override
  String get videoEditorEffectCinemaClose => 'సినిమా మూసుకోవడం';

  @override
  String get videoEditorEffectCurtainOpen => 'తెర తెరుచుకోవడం';

  @override
  String get videoEditorEffectCurtainClose => 'తెర మూసుకోవడం';

  @override
  String get videoEditorEffectFocusIn => 'ఫోకస్ ఇన్';

  @override
  String get videoEditorEffectFocusOut => 'ఫోకస్ అవుట్';

  @override
  String get videoEditorEffectTvOn => 'టీవీ ఆన్';

  @override
  String get videoEditorEffectTvOff => 'టీవీ ఆఫ్';

  @override
  String get videoEditorEffectCountdown => 'కౌంట్‌డౌన్';

  @override
  String get videoEditorEffectGlitchIn => 'గ్లిచ్ ఇన్';

  @override
  String get videoEditorEffectGlitchOut => 'గ్లిచ్ అవుట్';

  @override
  String get videoEditorEffectPixelateIn => 'పిక్సలేట్ ఇన్';

  @override
  String get videoEditorEffectPixelateOut => 'పిక్సలేట్ అవుట్';

  @override
  String get videoEditorEffectShutterOpen => 'షట్టర్ తెరుచుకోవడం';

  @override
  String get videoEditorEffectShutterClose => 'షట్టర్ మూసుకోవడం';

  @override
  String get videoEditorEffectBlindsOpen => 'బ్లైండ్స్ తెరుచుకోవడం';

  @override
  String get videoEditorEffectBlindsClose => 'బ్లైండ్స్ మూసుకోవడం';

  @override
  String get videoEditorEffectEyesOpen => 'కళ్లు తెరుచుకోవడం';

  @override
  String get videoEditorEffectEyesClose => 'కళ్లు మూసుకోవడం';

  @override
  String get videoEditorEffectInkIn => 'ఇంక్ ఇన్';

  @override
  String get videoEditorEffectInkOut => 'ఇంక్ అవుట్';

  @override
  String get videoEditorEffectZipperOpen => 'జిప్ తెరుచుకోవడం';

  @override
  String get videoEditorEffectZipperClose => 'జిప్ మూసుకోవడం';

  @override
  String get videoEditorEffectBurnIn => 'బర్న్ ఇన్';

  @override
  String get videoEditorEffectBurnOut => 'బర్న్ అవుట్';

  @override
  String get videoEditorEffectFoggyGlass => 'ఆవిరి పట్టిన అద్దం';

  @override
  String get videoEditorEffectFoggedUp => 'అద్దానికి ఆవిరి పట్టడం';

  @override
  String get videoEditorEffectSnowWiper => 'మంచు వైపర్';

  @override
  String get videoEditorEffectSnowedIn => 'మంచుతో కప్పబడింది';

  @override
  String get videoEditorEffectDayNight => 'పగలు రాత్రి';

  @override
  String get videoEditorEffectFourSeasons => 'నాలుగు రుతువులు';

  @override
  String get videoEditorEffectCube => 'క్యూబ్';

  @override
  String get videoEditorEffectBurningMotion => 'మండే కదలిక';

  @override
  String get videoEditorEffectEmojiMosaic => 'ఎమోజీ మొజాయిక్';

  @override
  String get videoEditorEffectSandDrawing => 'ఇసుక చిత్రం';

  @override
  String get videoEditorEffectSnowCover => 'మంచు దుప్పటి';

  @override
  String get videoEditorEffectSparkler => 'కాకరపువ్వొత్తి';

  @override
  String get videoEditorEffectGhosts => 'దెయ్యాలు';

  @override
  String get videoEditorEffectEndlessZoom => 'అంతులేని జూమ్';

  @override
  String get videoEditorEffectZoetrope => 'జోయిట్రోప్';

  @override
  String get videoEditorEffectDoodleNotebook => 'గీతల నోట్‌బుక్';

  @override
  String get videoEditorEffectHeartBokeh => 'హృదయాల బోకే';

  @override
  String get videoEditorEffectConfettiCannon => 'కాన్ఫెట్టి ఫిరంగి';

  @override
  String get videoEditorEffectScratchOff => 'గీకి చూడటం';

  @override
  String get videoEditorEffectScratchCard => 'స్క్రాచ్ కార్డ్';

  @override
  String get videoEditorEffectBalloonsAway => 'ఎగిరిపోయే బెలూన్లు';

  @override
  String get videoEditorEffectBalloonWall => 'బెలూన్ల గోడ';

  @override
  String get videoEditorEffectCloudsPart => 'మేఘాలు విడిపోవడం';

  @override
  String get videoEditorEffectCloudsClose => 'మేఘాలు మూసుకోవడం';

  @override
  String get videoEditorEffectPetalsAway => 'ఎగిరిపోయే రేకులు';

  @override
  String get videoEditorEffectRosePetals => 'గులాబీ రేకులు';

  @override
  String get videoEditorFilterCategoryNatural => 'సహజం';

  @override
  String get videoEditorFilterCategoryVibrant => 'ప్రకాశవంతం';

  @override
  String get videoEditorFilterCategoryWarm => 'వెచ్చని';

  @override
  String get videoEditorFilterCategoryCool => 'చల్లని';

  @override
  String get videoEditorFilterCategoryVintage => 'వింటేజ్';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'నలుపు తెలుపు';

  @override
  String get videoEditorFilterCategoryTints => 'రంగులు';

  @override
  String get videoEditorEffectSearchHint => 'ఎఫెక్ట్‌లను శోధించండి';

  @override
  String get videoEditorEffectSearchNoResults =>
      'ఎఫెక్ట్‌లు కనుగొనబడలేదు. మరో పదంతో ప్రయత్నించు.';

  @override
  String get videoEditorFilterSearchHint => 'ఫిల్టర్‌లను శోధించండి';

  @override
  String get videoEditorFilterSearchNoResults =>
      'ఫిల్టర్‌లు కనుగొనబడలేదు. మరో పదంతో ప్రయత్నించు.';

  @override
  String get videoEditorPickerSearchClose => 'శోధనను మూసివేయండి';

  @override
  String get videoEditorFilterSettingsOpen => 'ఫిల్టర్ సెట్టింగ్‌లు';

  @override
  String get videoEditorFilterLightTitle => 'వెలుతురు';

  @override
  String get videoEditorFilterLightReset => 'వెలుతురును రీసెట్ చేయి';

  @override
  String get videoEditorFilterColorReset => 'రంగును రీసెట్ చేయి';

  @override
  String get videoEditorFilterOverlayTitle => 'ఓవర్‌లే';

  @override
  String get videoEditorFilterOverlayReset => 'ఓవర్‌లేను రీసెట్ చేయి';

  @override
  String get videoEditorFilterCastTitle => 'రంగు ఛాయ';

  @override
  String get videoEditorFilterCastReset => 'రంగు ఛాయను రీసెట్ చేయి';

  @override
  String get videoEditorFilterBalanceTitle => 'రంగుల సమతుల్యత';

  @override
  String get videoEditorFilterBalanceReset => 'రంగుల సమతుల్యతను రీసెట్ చేయి';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => 'సంఖ్య';

  @override
  String get videoEditorDropsSizeLabel => 'పరిమాణం';

  @override
  String get videoEditorDropsSpeedLabel => 'వేగం';

  @override
  String get videoEditorDropsFrostLabel => 'మసక గాజు';

  @override
  String get videoEditorDropsFringesLabel => 'రంగు అంచులు';

  @override
  String get videoEditorDropsShuffle => 'కలపండి';

  @override
  String get videoEditorEffectsTimeReplaced =>
      'ఒకసారి ఒక సమయం ఎఫెక్ట్ లేదా డేటామోష్ మాత్రమే. రెండు కలిపితే ఎక్స్‌పోర్ట్ తర్వాత వేరేలా కనిపిస్తాయి, అందుకే ఇక్కడ మరొకదాన్ని మార్చాం.';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      'ఒకసారి ఒక సమయం ఎఫెక్ట్ లేదా డేటామోష్ మాత్రమే. రెండు కలిపితే ఎక్స్‌పోర్ట్ తర్వాత వేరేలా కనిపిస్తాయి.';

  @override
  String get videoEditorEffectsOnBeat => 'బీట్‌కు అనుగుణంగా';

  @override
  String get videoEditorEffectsOnBeatFinding => 'బీట్‌ను వెతుకుతోంది…';

  @override
  String get videoEditorEffectsOnBeatNoBeat => 'ఈ ధ్వనిలో స్థిరమైన బీట్ లేదు';

  @override
  String get videoEditorEffectsOnBeatNoSound =>
      'సంగీతాన్ని జోడించండి లేదా ఒక క్లిప్ ధ్వనిని ఆన్ చేయండి';

  @override
  String get videoEditorEffectsFollowSound => 'ధ్వనిని అనుసరించండి';

  @override
  String get videoEditorEffectsFollowSoundOff => 'ఆఫ్';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'అన్నీ';

  @override
  String get videoEditorEffectsFollowSoundBass => 'బాస్';

  @override
  String get videoEditorEffectsFollowSoundMids => 'మధ్యస్థం';

  @override
  String get videoEditorEffectsFollowSoundHighs => 'హై';

  @override
  String get videoEditorEffectsFollowSoundListening => 'ధ్వనిని వింటోంది…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'ధ్వనిని చదవలేకపోయాం, కాబట్టి ఎఫెక్ట్ స్థిరంగా ఉంటుంది';

  @override
  String get videoEditorEffectSettingsOpen => 'ఎఫెక్ట్ సెట్టింగ్‌లు';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return 'సెట్టింగ్‌లు: $effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds సె';
  }

  @override
  String get videoEditorEffectHitDuration => 'వ్యవధి';

  @override
  String get videoEditorEffectHitRepeat => 'పునరావృతం';

  @override
  String get videoEditorEffectHitOnce =>
      'ఒకసారి, టైమ్‌లైన్‌లో ఎఫెక్ట్ మొదలయ్యే చోట';

  @override
  String get videoEditorEffectHitInterval => 'విరామం';

  @override
  String get videoEditorEffectLookTitle => 'రూపం';

  @override
  String get videoEditorEffectHitHorizontal => 'అడ్డ స్థానం';

  @override
  String get videoEditorEffectHitVertical => 'నిలువు స్థానం';

  @override
  String get videoEditorEffectHitReach => 'పరిధి';

  @override
  String get videoEditorEffectHitShake => 'కుదుపు';

  @override
  String get videoEditorEffectHitPunch => 'జూమ్ పంచ్';

  @override
  String get videoEditorEffectLookReset => 'రూపాన్ని రీసెట్ చేయి';

  @override
  String get videoEditorEffectTimingTitle => 'సమయం';

  @override
  String get videoEditorEffectTimingReset => 'సమయాన్ని రీసెట్ చేయి';

  @override
  String get videoEditorEffectMotionTitle => 'కదలిక';

  @override
  String get videoEditorEffectMotionReset => 'కదలికను రీసెట్ చేయి';

  @override
  String get videoEditorEffectSettingFocus => 'ఫోకస్';

  @override
  String get videoEditorEffectSettingWidth => 'వెడల్పు';

  @override
  String get videoEditorEffectSettingDirection => 'దిశ';

  @override
  String get videoEditorEffectSettingHorizontal => 'అడ్డంగా';

  @override
  String get videoEditorEffectSettingVertical => 'నిలువుగా';

  @override
  String get videoEditorEffectSettingClockwise => 'సవ్యదిశలో';

  @override
  String get videoEditorEffectSettingAnticlockwise => 'అపసవ్యదిశలో';

  @override
  String get videoEditorEffectSettingZoomIn => 'జూమ్ ఇన్';

  @override
  String get videoEditorEffectSettingZoomOut => 'జూమ్ అవుట్';

  @override
  String get videoEditorEffectSettingSpacing => 'అంతరం';

  @override
  String get videoEditorEffectSettingAngle => 'కోణం';

  @override
  String get videoEditorEffectSettingHue => 'వర్ణం';

  @override
  String get videoEditorEffectSettingLength => 'పొడవు';

  @override
  String get videoEditorEffectSettingSensitivity => 'సున్నితత్వం';

  @override
  String get videoEditorEffectSettingPosition => 'స్థానం';

  @override
  String get videoEditorEffectSettingWind => 'గాలి';

  @override
  String get videoEditorEffectSettingDotSize => 'చుక్కల పరిమాణం';

  @override
  String get videoEditorEffectSettingOutline => 'అవుట్‌లైన్';

  @override
  String get videoEditorEffectSettingDepth => 'లోతు';

  @override
  String get videoEditorEffectSettingLevels => 'స్థాయిలు';

  @override
  String get videoEditorEffectSettingPixelSize => 'పిక్సెల్ పరిమాణం';

  @override
  String get videoEditorEffectSettingOffset => 'తేడా';

  @override
  String get videoEditorEffectSettingBrushSize => 'బ్రష్ పరిమాణం';

  @override
  String get videoEditorEffectSettingDensity => 'సాంద్రత';

  @override
  String get videoEditorEffectSettingGrain => 'గ్రెయిన్';

  @override
  String get videoEditorEffectSettingGrid => 'గ్రిడ్';

  @override
  String get videoEditorEffectSettingLayers => 'పొరలు';

  @override
  String get videoEditorEffectSettingShadow => 'నీడ';

  @override
  String get videoEditorEffectSettingFirstInk => 'మొదటి ఇంక్';

  @override
  String get videoEditorEffectSettingSecondInk => 'రెండవ ఇంక్';

  @override
  String get videoEditorEffectSettingLeftLight => 'ఎడమ లైట్';

  @override
  String get videoEditorEffectSettingRightLight => 'కుడి లైట్';

  @override
  String get videoEditorEffectSettingColors => 'రంగులు';

  @override
  String get videoEditorEffectSettingOriginalColors => 'అసలు';

  @override
  String get videoEditorEffectSettingSingleColor => 'ఒకే రంగు';

  @override
  String get videoEditorEffectSettingDelay => 'ఆలస్యం';

  @override
  String get videoEditorEffectSettingDown => 'కిందికి';

  @override
  String get videoEditorEffectSettingUp => 'పైకి';

  @override
  String get videoEditorEffectSettingRight => 'కుడికి';

  @override
  String get videoEditorEffectSettingLeft => 'ఎడమకు';

  @override
  String get videoEditorEffectSettingFrequency => 'తరచుదనం';

  @override
  String get videoEditorEffectSettingDistance => 'దూరం';

  @override
  String get videoEditorEffectSettingScanlines => 'స్కాన్‌లైన్‌లు';

  @override
  String get videoEditorEffectSettingGrainSize => 'గ్రెయిన్ పరిమాణం';

  @override
  String get videoEditorEffectSettingSepia => 'సెపియా';

  @override
  String get videoEditorEffectSettingFlicker => 'మిణుకు';

  @override
  String get videoEditorEffectSettingGlow => 'మెరుపు';

  @override
  String get videoEditorEffectSettingVignette => 'విగ్నెట్';

  @override
  String get videoEditorEffectSettingTempo => 'టెంపో';

  @override
  String get videoEditorEffectSettingWavelength => 'తరంగదైర్ఘ్యం';

  @override
  String get videoEditorEffectSettingRecLight => 'మెరిసే REC';

  @override
  String get videoEditorEffectSettingDateStamp => 'తేదీ ముద్ర';

  @override
  String get videoEditorEffectSettingDate => 'తేదీ';

  @override
  String get videoEditorEffectSettingDateFormat => 'ఫార్మాట్';

  @override
  String get videoEditorEffectSettingTime => 'సమయం';

  @override
  String get videoEditorEffectSettingLightShade => 'లేత రంగు';

  @override
  String get videoEditorEffectSettingDarkShade => 'ముదురు రంగు';

  @override
  String get videoEditorEffectSettingRange => 'పరిధి';

  @override
  String get videoEditorEffectSettingSoftness => 'మృదుత్వం';

  @override
  String get videoEditorEffectSettingShape => 'ఆకారం';

  @override
  String get videoEditorEffectSettingLoop => 'అనంతం';

  @override
  String get videoEditorEffectSettingEmoji => 'ఎమోజీ';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'మరిన్ని ఎమోజీలు';

  @override
  String get videoEditorEffectSettingRoll => 'వంపు';

  @override
  String get videoEditorEffectSettingStrength => 'తీవ్రత';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect బీట్‌కు అనుగుణంగా';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel => 'సర్దుబాట్ల ఎడిటర్‌ను తెరవండి';

  @override
  String get videoEditorTuneBrightness => 'ప్రకాశం';

  @override
  String get videoEditorTuneContrast => 'కాంట్రాస్ట్';

  @override
  String get videoEditorTuneSaturation => 'సంతృప్తత';

  @override
  String get videoEditorTuneExposure => 'ఎక్స్పోజర్';

  @override
  String get videoEditorTuneHue => 'రంగు';

  @override
  String get videoEditorTuneTemperature => 'ఉష్ణోగ్రత';

  @override
  String get videoEditorTuneTint => 'టింట్';

  @override
  String get videoEditorTuneFade => 'ఫేడ్';

  @override
  String get videoEditorTuneHighlights => 'హైలైట్స్';

  @override
  String get videoEditorTuneShadows => 'నీడలు';

  @override
  String get videoEditorTuneVibrance => 'వైబ్రెన్స్';

  @override
  String get videoEditorTuneSharpen => 'పదును';

  @override
  String get videoEditorTuneColor => 'రంగులు';

  @override
  String get videoEditorTuneCurve => 'వక్రరేఖ';

  @override
  String get videoEditorTuneLightness => 'తేలికదనం';

  @override
  String get videoEditorTuneColorRed => 'ఎరుపు';

  @override
  String get videoEditorTuneColorOrange => 'నారింజ';

  @override
  String get videoEditorTuneColorYellow => 'పసుపు';

  @override
  String get videoEditorTuneColorGreen => 'ఆకుపచ్చ';

  @override
  String get videoEditorTuneColorAqua => 'నీలి ఆకుపచ్చ';

  @override
  String get videoEditorTuneColorBlue => 'నీలం';

  @override
  String get videoEditorTuneColorPurple => 'ఊదా';

  @override
  String get videoEditorTuneColorMagenta => 'మెజెంటా';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => 'నలుపులు';

  @override
  String get videoEditorTuneCurveMidtones => 'మధ్యస్థ టోన్లు';

  @override
  String get videoEditorTuneCurveWhites => 'తెలుపులు';

  @override
  String get videoEditorTuneChanged => 'మార్చబడింది';

  @override
  String get videoEditorAudioLabel => 'ఆడియో';

  @override
  String get videoEditorAddTitle => 'జోడించండి';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'లైబ్రరీని తెరవండి';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'ఆడియో ఎడిటర్‌ను తెరవండి';

  @override
  String get videoEditorCaptionsLabel => 'శీర్షికలు';

  @override
  String get videoEditorOpenCaptionsSemanticLabel =>
      'శీర్షికల ఎడిటర్‌ను తెరవండి';

  @override
  String get videoEditorCaptionsStyleTab => 'శైలి';

  @override
  String get videoEditorCaptionsCcOnly => 'CC మాత్రమే';

  @override
  String get videoEditorCaptionsCcOnlyHint =>
      'వీక్షకులు శీర్షికలను ఆన్, ఆఫ్ చేయవచ్చు.';

  @override
  String get videoEditorCaptionsBurnedInHint =>
      'శీర్షికలు వీడియోలో భాగంగా ఉంటాయి, ఎప్పుడూ కనిపిస్తాయి.';

  @override
  String get videoEditorCaptionsCueStart => 'ప్రారంభం';

  @override
  String get videoEditorCaptionsCueEnd => 'ముగింపు';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel => 'వీడియోలో స్థానం';

  @override
  String get videoEditorCaptionsPresetCustom => 'కస్టమ్';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'అనుకూల శైలి';

  @override
  String get videoEditorCaptionsCustomApply => 'వర్తించు';

  @override
  String get videoEditorCaptionsCustomFont => 'ఫాంట్';

  @override
  String get videoEditorCaptionsCustomTextColor => 'వచన రంగు';

  @override
  String get videoEditorCaptionsCustomBackground => 'నేపథ్యం';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => 'నేపథ్య రంగు';

  @override
  String get videoEditorCaptionsCustomHighlightColor => 'హైలైట్ రంగు';

  @override
  String get videoEditorCaptionsCustomAnimation => 'యానిమేషన్';

  @override
  String get videoEditorCaptionsAnimationNone => 'ఏదీ లేదు';

  @override
  String get videoEditorCaptionsAnimationFade => 'ఫేడ్';

  @override
  String get videoEditorCaptionsAnimationPop => 'పాప్';

  @override
  String get videoEditorCaptionsAnimationSpring => 'వసంతకాలం';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'కరోకే';

  @override
  String get videoEditorCaptionsEditTitle => 'శీర్షికలు';

  @override
  String get videoEditorCaptionsGeneratingTitle => 'ప్రసంగం వింటోంది…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle =>
      'మీ ఆడియోను శీర్షిక సూచనలుగా మారుస్తోంది.';

  @override
  String get videoEditorCaptionsReadyAnnouncement =>
      'శీర్షికలు సిద్ధంగా ఉన్నాయి';

  @override
  String get videoEditorCaptionsNoSpeechTitle =>
      'మేము ఏ ప్రసంగాన్ని వినలేకపోయాము';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle =>
      'మీరు ఇప్పటికీ మీరే శీర్షికలను వ్రాయవచ్చు.';

  @override
  String get videoEditorCaptionsUnavailableTitle =>
      'ఈ పరికరంలో ప్రసంగ గుర్తింపు అందుబాటులో లేదు';

  @override
  String get videoEditorCaptionsUnavailableSubtitle =>
      'మీరు మీరే శీర్షికలు వ్రాయవచ్చు.';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle =>
      'ప్రసంగ గుర్తింపు అనుమతించబడదు';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      'దీన్ని సెట్టింగ్‌లలో ప్రారంభించండి లేదా మీరే శీర్షికలను వ్రాయండి.';

  @override
  String get videoEditorCaptionsFailedTitle => 'లిప్యంతరీకరణ ఈసారి పని చేయలేదు';

  @override
  String get videoEditorCaptionsFailedSubtitle =>
      'మీరు మీరే శీర్షికలు వ్రాయవచ్చు.';

  @override
  String get videoEditorCaptionsStartEmptyButton =>
      'క్యాప్షన్‌లను నేనే వ్రాయండి';

  @override
  String get videoEditorCaptionsAddCue => 'శీర్షికను జోడించండి';

  @override
  String get videoEditorCaptionsCueTextHint => 'శీర్షిక వచనం';

  @override
  String get videoEditorCaptionsDeleteTrack => 'అన్ని శీర్షికలను తీసివేయండి';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle =>
      'శీర్షికలను తీసివేయాలా?';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'మొత్తం క్యాప్షన్ టెక్స్ట్ మరియు టైమింగ్ పోతాయి.';

  @override
  String get videoEditorCaptionsCloseSemanticLabel =>
      'శీర్షికల ఎడిటర్‌ను మూసివేయండి';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => 'శీర్షికలను నిర్ధారించండి';

  @override
  String get videoEditorCaptionsPresetTitle => 'శీర్షిక శైలి';

  @override
  String get videoEditorCaptionsPresetSaved => 'సేవ్ చేసినవి';

  @override
  String get videoEditorCaptionsSavedStylesTitle => 'సేవ్ చేసిన శైలులు';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent =>
      'ప్రస్తుత శైలిని సేవ్ చేయండి';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'ఇంకా ఏమీ సేవ్ చేయలేదు. మీకు నచ్చిన కస్టమ్ శైలిని సిద్ధం చేసి, ఇక్కడ సేవ్ చేయండి; తర్వాతి వీడియోలో అదే లుక్‌ను మళ్లీ వాడుకోవచ్చు.';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed =>
      'మీరు సేవ్ చేసిన శైలులను లోడ్ చేయలేకపోయాం.';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'శైలి పేరు';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'శైలిని సేవ్ చేయండి';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => 'సేవ్ చేయండి';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle => 'శైలి పేరు మార్చండి';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => 'పేరు మార్చండి';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return '\"$name\"ను తొలగించాలా?';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'ఈ శైలిని ఇప్పటికే వాడుతున్న క్యాప్షన్లు వాటి లుక్‌ను అలాగే ఉంచుకుంటాయి.';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return '$name వర్తింపజేయండి';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return '$name కోసం మరిన్ని ఎంపికలు';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return '$name క్రమాన్ని మార్చడానికి లాగండి';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return '\"$name\" గా సేవ్ చేయబడింది';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed =>
      'శైలిని సేవ్ చేయలేకపోయాం.';

  @override
  String get videoEditorTitleStylesLabel => 'శైలులు';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel =>
      'ఈ వచనానికి సేవ్ చేసిన శైలులు';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'ఇంకా ఏమీ సేవ్ చేయలేదు. మీ వచనానికి నచ్చిన లుక్ ఇచ్చి, ఇక్కడ సేవ్ చేయండి; తర్వాతి వీడియోలో అదే లుక్‌ను మళ్లీ వాడుకోవచ్చు.';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'ఈ శైలిని ఇప్పటికే వాడుతున్న వచనం తన లుక్‌ను అలాగే ఉంచుకుంటుంది.';

  @override
  String get videoEditorEffectStylesTitle => 'ఎఫెక్ట్ శైలులు';

  @override
  String get videoEditorEffectStylesReadyMade => 'సిద్ధంగా ఉన్నవి';

  @override
  String get videoEditorEffectStyleHomeVideo => 'హోమ్ వీడియో';

  @override
  String get videoEditorEffectStyleSilentMovie => 'మూకీ సినిమా';

  @override
  String get videoEditorEffectStyleDaydream => 'పగటి కల';

  @override
  String get videoEditorEffectStyleSummerEvening => 'వేసవి సాయంత్రం';

  @override
  String get videoEditorEffectStyleClubNight => 'క్లబ్ నైట్';

  @override
  String get videoEditorEffectStyleNeonRain => 'నియాన్ వర్షం';

  @override
  String get videoEditorEffectStyleHauntedNight => 'దెయ్యాల రాత్రి';

  @override
  String get videoEditorEffectStyleComicAction => 'కామిక్ యాక్షన్';

  @override
  String get videoEditorEffectStylesSaveCurrent =>
      'ఈ వీడియో ఎఫెక్ట్‌లను సేవ్ చేయండి';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'శైలిని వర్తింపజేస్తే ఈ వీడియో ఎఫెక్ట్‌లు మారిపోతాయి. అన్డుతో వాటిని తిరిగి పొందవచ్చు.';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'ముందుగా ఈ వీడియోకు ఒక ఎఫెక్ట్‌ను జోడించండి, తర్వాత ఆ లుక్‌ను ఇక్కడ సేవ్ చేయండి.';

  @override
  String get videoEditorEffectStylesEmpty =>
      'ఇంకా ఏమీ సేవ్ చేయలేదు. మీ ఎఫెక్ట్‌ల మిక్స్‌ను ఇక్కడ సేవ్ చేసి, తర్వాతి వీడియోకు ఒక్క ట్యాప్‌తో అదే లుక్ ఇవ్వండి.';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'ఈ శైలిని ఇప్పటికే వాడుతున్న వీడియోలు తమ ఎఫెక్ట్‌లను అలాగే ఉంచుకుంటాయి.';

  @override
  String get videoEditorCaptionsPresetClassic => 'క్లాసిక్';

  @override
  String get videoEditorCaptionsPresetKaraoke => 'కరోకే';

  @override
  String get videoEditorCaptionsPresetPop => 'పాప్';

  @override
  String get videoEditorCaptionsPresetZoom => 'జూమ్';

  @override
  String get videoEditorCaptionsPresetSpring => 'వసంతకాలం';

  @override
  String get videoEditorCaptionsPresetMono => 'మోనో';

  @override
  String get videoEditorCaptionsPresetHeadline => 'హెడ్‌లైన్';

  @override
  String get videoEditorCaptionsPresetTypewriter => 'టైప్‌రైటర్';

  @override
  String get videoEditorCaptionsPresetMarker => 'మార్కర్';

  @override
  String get videoEditorCaptionsPresetScript => 'స్క్రిప్ట్';

  @override
  String get videoEditorCaptionsPresetRetro => 'రెట్రో';

  @override
  String get videoEditorCaptionsPresetElegant => 'సొగసైన';

  @override
  String get videoEditorCaptionsPresetBubble => 'బబుల్';

  @override
  String get videoEditorCaptionsPresetNeon => 'నియాన్';

  @override
  String get videoEditorCaptionsPresetBold => 'బోల్డ్';

  @override
  String get videoEditorCaptionsPresetDreamy => 'కలలు కనే';

  @override
  String get videoEditorCaptionsPresetOcean => 'మహాసముద్రం';

  @override
  String get videoEditorCaptionsPresetSunny => 'సన్నీ';

  @override
  String get videoEditorCaptionsPresetHandwritten => 'చేతిరాత';

  @override
  String get videoEditorCaptionsPresetSerif => 'సెరిఫ్';

  @override
  String get videoEditorCaptionsPresetStamp => 'స్టాంప్';

  @override
  String get videoEditorCaptionsPresetOutline => 'అవుట్‌లైన్';

  @override
  String get videoEditorCaptionsPresetSpotlight => 'స్పాట్‌లైట్';

  @override
  String get videoEditorCaptionsPresetHype => 'హైప్';

  @override
  String get videoEditorCaptionsPresetMinimal => 'మినిమల్';

  @override
  String get videoEditorCaptionsPresetHighlighter => 'హైలైటర్';

  @override
  String get videoEditorCaptionsPresetGlow => 'గ్లో';

  @override
  String get videoEditorCaptionsPresetComic => 'కామిక్';

  @override
  String get videoEditorCaptionsPresetCandy => 'క్యాండీ';

  @override
  String get videoEditorCaptionsPresetArcade => 'ఆర్కేడ్';

  @override
  String get videoEditorCaptionsPresetCinema => 'సినిమా';

  @override
  String get videoEditorCaptionsPresetWordBox => 'పద పెట్టె';

  @override
  String get videoEditorCaptionsPresetWordPop => 'పద పాప్';

  @override
  String get videoEditorCaptionsPresetSingAlong => 'కలిసి పాడండి';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'టెలిప్రాంప్టర్';

  @override
  String get videoEditorCaptionsPresetOneWord => 'ఒక్క పదం';

  @override
  String get videoEditorCaptionsPresetTyping => 'టైపింగ్';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'సినిమా పసుపు';

  @override
  String get videoEditorCaptionsPresetTerminal => 'టెర్మినల్';

  @override
  String get videoEditorOpenTextSemanticLabel => 'టెక్స్ట్ ఎడిటర్‌ను తెరవండి';

  @override
  String get videoEditorOpenDrawSemanticLabel => 'డ్రా ఎడిటర్‌ను తెరవండి';

  @override
  String get videoEditorOpenBlurSemanticLabel =>
      'వీడియోలోని కొంత భాగాన్ని బ్లర్ లేదా పిక్సలేట్ చేయండి';

  @override
  String get videoEditorOpenFilterSemanticLabel => 'ఫిల్టర్ ఎడిటర్‌ను తెరవండి';

  @override
  String get videoEditorOpenStickerSemanticLabel =>
      'స్టిక్కర్ ఎడిటర్‌ను తెరవండి';

  @override
  String get videoEditorAudioVisualizerLabel => 'ఆడియో విజువలైజర్';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      'శబ్దంతో పాటు కదిలే విజువలైజర్‌ను జోడించండి';

  @override
  String get videoEditorAudioVisualizerColorLabel => 'విజువలైజర్ రంగు';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'బార్‌లు';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'అద్దం';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'తరంగం';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'వృత్తం';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'స్వరం';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'బ్లాక్‌లు';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'బుడగ';

  @override
  String get videoEditorAudioVisualizerAdd => 'విజువలైజర్ జోడించండి';

  @override
  String get videoEditorAudioVisualizerDensityLabel => 'సాంద్రత';

  @override
  String get videoEditorAudioVisualizerDensityFewer => 'తక్కువ';

  @override
  String get videoEditorAudioVisualizerDensityMore => 'ఎక్కువ';

  @override
  String get videoEditorAudioVisualizerReactionLabel => 'స్పందన';

  @override
  String get videoEditorAudioVisualizerReactionCalm => 'ప్రశాంతం';

  @override
  String get videoEditorAudioVisualizerReactionLively => 'ఉత్సాహం';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'బార్ వెడల్పు';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => 'సన్నని';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => 'వెడల్పాటి';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'నమూనా బీట్';

  @override
  String get videoEditorSaveDraftTitle => 'మీ చిత్తుప్రతిని సేవ్ చేయాలా?';

  @override
  String get videoEditorSaveDraftSubtitle =>
      'మీ సవరణలను తర్వాత కోసం ఉంచండి లేదా వాటిని విస్మరించి, ఎడిటర్‌ను వదిలివేయండి.';

  @override
  String get videoEditorSaveDraftButton => 'డ్రాఫ్ట్‌ను సేవ్ చేయండి';

  @override
  String get videoEditorDiscardChangesButton => 'మార్పులను విస్మరించండి';

  @override
  String get videoEditorKeepEditingButton => 'ఎడిటింగ్ చేస్తూ ఉండండి';

  @override
  String get videoEditorDeleteLayerDropZone =>
      'లేయర్ డ్రాప్ జోన్‌ను తొలగించండి';

  @override
  String get videoEditorReleaseToDeleteLayer =>
      'లేయర్‌ని తొలగించడానికి విడుదల చేయండి';

  @override
  String get videoEditorDoneLabel => 'పూర్తయింది';

  @override
  String get videoEditorPlayPauseSemanticLabel =>
      'వీడియోని ప్లే చేయండి లేదా పాజ్ చేయండి';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return 'స్ప్లిట్ స్థానం చెల్లదు. రెండు క్లిప్‌లు కనీసం ఉండాలి ${minDurationMs}ms పొడవు.';
  }

  @override
  String get videoEditorSaveSelectedClip => 'ఎంచుకున్న క్లిప్‌ను సేవ్ చేయండి';

  @override
  String get videoEditorSaveClip => 'క్లిప్‌ను సేవ్ చేయండి';

  @override
  String get videoEditorClipSavedSuccess => 'క్లిప్ లైబ్రరీకి సేవ్ చేయబడింది';

  @override
  String get videoEditorClipSaveFailed => 'క్లిప్‌ను సేవ్ చేయడంలో విఫలమైంది';

  @override
  String get videoEditorColorPickerSemanticLabel => 'కలర్ పికర్';

  @override
  String get videoEditorUndoSemanticLabel => 'అన్డు';

  @override
  String get videoEditorRedoSemanticLabel => 'పునరావృతం';

  @override
  String get videoEditorTextColorSemanticLabel => 'వచన రంగు';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'వచన అమరిక';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'వచన నేపథ్యం';

  @override
  String get videoEditorTextDontWrap => 'చుట్టకండి';

  @override
  String get videoEditorTextWrapAtEdges => 'అంచుల వద్ద చుట్టండి';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'టెక్స్ట్ శైలి';

  @override
  String get videoEditorTextOutline => 'అంచు గీత';

  @override
  String get videoEditorTextOutlineThickness => 'అంచు గీత మందం';

  @override
  String get videoEditorTextOutlineColor => 'అంచు గీత రంగు';

  @override
  String get videoEditorTextShadow => 'నీడ';

  @override
  String get videoEditorTextShadowStrength => 'నీడ తీవ్రత';

  @override
  String get videoEditorTextShadowColor => 'నీడ రంగు';

  @override
  String get videoEditorTextLook => 'ఎఫెక్ట్';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'షైన్';

  @override
  String get videoEditorTextLookHollow => 'బోలు';

  @override
  String get videoEditorTextLookChrome => 'క్రోమ్';

  @override
  String get videoEditorTextLookBreathe => 'శ్వాస';

  @override
  String get videoEditorTextLookEclipse => 'గ్రహణం';

  @override
  String get videoEditorTextLookOnFire => 'మంటల్లో';

  @override
  String get videoEditorTextLookGold => 'బంగారం';

  @override
  String get videoEditorTextLookFillUp => 'నిండుతూ';

  @override
  String get videoEditorTextLookDrip => 'కారుతూ';

  @override
  String get videoEditorTextLookPixel => 'పిక్సెల్';

  @override
  String get videoEditorTextLookJelly => 'జెల్లీ';

  @override
  String get videoEditorTextLookZoomTrail => 'జూమ్ ట్రెయిల్';

  @override
  String get videoEditorTextLookSnowedIn => 'మంచు కప్పిన';

  @override
  String get videoEditorTextLookDancing => 'డ్యాన్స్';

  @override
  String get videoEditorTextLookScramble => 'గజిబిజి';

  @override
  String get videoEditorTextLookLava => 'లావా';

  @override
  String get videoEditorTextLookCodeRain => 'కోడ్ వాన';

  @override
  String get videoEditorTextLookSplitFlap => 'ఫ్లిప్ బోర్డ్';

  @override
  String get videoEditorTextLookEarthquake => 'భూకంపం';

  @override
  String get videoEditorTextLookShatter => 'ముక్కలు';

  @override
  String get videoEditorTextLookCoinFlip => 'నాణెం';

  @override
  String get videoEditorTextLookDomino => 'డొమినో';

  @override
  String get videoEditorTextLookOnStrings => 'దారాలపై';

  @override
  String get videoEditorTextLookRansomNote => 'కత్తిరింపులు';

  @override
  String get videoEditorTextLookMagnifier => 'భూతద్దం';

  @override
  String get videoEditorTextLookLeopard => 'చిరుత';

  @override
  String get videoEditorTextLookDiscoBall => 'డిస్కో బాల్';

  @override
  String get videoEditorTextLookSprayPaint => 'స్ప్రే పెయింట్';

  @override
  String get videoEditorTextLookSynthwave => 'సింథ్‌వేవ్';

  @override
  String get videoEditorTextLookTumble => 'పడిపోతూ';

  @override
  String get videoEditorTextLookBlownAway => 'గాలిలో';

  @override
  String get videoEditorTextLookGooglyEyes => 'గుండ్రని కళ్లు';

  @override
  String get videoEditorTextLookLittleLegs => 'చిన్ని కాళ్లు';

  @override
  String get videoEditorTextLookRedacted => 'దాచినది';

  @override
  String get videoEditorTextLookClouds => 'మేఘాలు';

  @override
  String get videoEditorTextLookWordTiles => 'అక్షర పలకలు';

  @override
  String get videoEditorTextLookSparkler => 'కాకరపువ్వొత్తి';

  @override
  String get videoEditorTextLookContourLines => 'కాంటూర్ గీతలు';

  @override
  String get videoEditorTextLookSlotMachine => 'స్లాట్ మెషీన్';

  @override
  String get videoEditorTextLookPopcorn => 'పాప్‌కార్న్';

  @override
  String get videoEditorTextLookWhirlwind => 'సుడిగాలి';

  @override
  String get videoEditorTextLookParachutes => 'పారాచూట్లు';

  @override
  String get videoEditorTextLookStrength => 'ఎఫెక్ట్ తీవ్రత';

  @override
  String get videoEditorTextLineHeight => 'లైన్ ఎత్తు';

  @override
  String get videoEditorTextLetterSpacing => 'అక్షరాల మధ్య దూరం';

  @override
  String get videoEditorTextBold => 'బోల్డ్';

  @override
  String get videoEditorTextItalic => 'ఇటాలిక్';

  @override
  String get videoEditorTextUnderline => 'అండర్‌లైన్';

  @override
  String get videoEditorTextStrikethrough => 'స్ట్రైక్‌త్రూ';

  @override
  String get videoEditorTextUppercase => 'అన్నీ పెద్ద అక్షరాలు';

  @override
  String get videoEditorTextCurve => 'వంపు';

  @override
  String get videoEditorTextStyleFormat => 'ఫార్మాట్';

  @override
  String get videoEditorTextThickness => 'మందం';

  @override
  String get videoEditorTextStrength => 'తీవ్రత';

  @override
  String get videoEditorTextStyleInUse => 'వాడుకలో ఉంది';

  @override
  String get videoEditorTextFillSolid => 'ఒకే రంగు';

  @override
  String get videoEditorTextFillGradient => 'గ్రేడియంట్';

  @override
  String get videoEditorTextGradientPresets => 'ప్రీసెట్‌లు';

  @override
  String get videoEditorTextGradientColors => 'రంగులు';

  @override
  String get videoEditorTextGradientAddColor => 'రంగును జోడించండి';

  @override
  String get videoEditorTextGradientRemoveColor => 'చివరి రంగును తీసివేయండి';

  @override
  String get videoEditorTextGradientSunset => 'సూర్యాస్తమయం';

  @override
  String get videoEditorTextGradientOcean => 'సముద్రం';

  @override
  String get videoEditorTextGradientRainbow => 'ఇంద్రధనుస్సు';

  @override
  String get videoEditorTextGradientMint => 'పుదీనా';

  @override
  String get videoEditorTextGradientCandy => 'క్యాండీ';

  @override
  String get videoEditorTextGradientAurora => 'అరోరా';

  @override
  String get videoEditorTextGradientLeftToRight => 'ఎడమ నుండి కుడికి';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight =>
      'పై ఎడమ నుండి కింది కుడికి';

  @override
  String get videoEditorTextGradientTopToBottom => 'పై నుండి కిందికి';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft =>
      'పై కుడి నుండి కింది ఎడమకు';

  @override
  String get videoEditorTextGradientRightToLeft => 'కుడి నుండి ఎడమకు';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft =>
      'కింది కుడి నుండి పై ఎడమకు';

  @override
  String get videoEditorTextGradientBottomToTop => 'కింది నుండి పైకి';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight =>
      'కింది ఎడమ నుండి పై కుడికి';

  @override
  String get videoEditorFontSemanticLabel => 'ఫాంట్';

  @override
  String get videoEditorFontCategorySans => 'సాన్స్ సెరిఫ్';

  @override
  String get videoEditorFontCategoryHeadline => 'శీర్షికలు';

  @override
  String get videoEditorFontCategoryScript => 'చేతిరాత';

  @override
  String get videoEditorFontCategorySerif => 'సెరిఫ్';

  @override
  String get videoEditorFontCategoryEffect => 'అవుట్‌లైన్ & ఎఫెక్ట్';

  @override
  String get videoEditorFontCategoryMono => 'మోనో & టెక్';

  @override
  String get videoEditorFontCategoryThemed => 'థీమ్';

  @override
  String get videoEditorFontCategoryOtherScripts => 'ఇతర లిపులు';

  @override
  String get videoEditorStickerCategoryParty => 'పార్టీ & సంగీతం';

  @override
  String get videoEditorStickerCategoryHands => 'చేతులు & ముఖాలు';

  @override
  String get videoEditorStickerCategoryRetro => 'రెట్రో & టెక్';

  @override
  String get videoEditorStickerCategoryTravel => 'క్రీడలు & ప్రయాణం';

  @override
  String get videoEditorStickerCategorySigns => 'సూచిక బోర్డులు';

  @override
  String get videoEditorStickerCategoryEveryday => 'రోజువారీ & అందం';

  @override
  String get videoEditorNoStickersFound => 'స్టిక్కర్‌లు ఏవీ కనుగొనబడలేదు';

  @override
  String get videoEditorNoStickersAvailable => 'స్టిక్కర్‌లు అందుబాటులో లేవు';

  @override
  String get videoEditorFailedLoadStickers =>
      'స్టిక్కర్‌లను లోడ్ చేయడంలో విఫలమైంది';

  @override
  String get videoEditorVoiceOverLabel => 'వాయిస్ ఓవర్';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return 'రికార్డింగ్ $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel =>
      'వాయిస్ ఓవర్‌ను రికార్డ్ చేయండి';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel =>
      'రికార్డింగ్ ప్రారంభించండి';

  @override
  String get videoEditorVoiceOverStopSemanticLabel =>
      'రికార్డింగ్‌ను ఆపివేయండి';

  @override
  String get videoEditorVoiceOverHint =>
      'రికార్డ్ చేయడానికి నొక్కండి. మీకు నచ్చినన్ని టేక్‌లను జోడించండి.';

  @override
  String get videoEditorCensorHint => 'మీరు దాచాలనుకునే దానిపై లాగండి.';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countరికార్డింగ్‌లు',
      one: '1 రికార్డింగ్',
      zero: 'ఇంకా రికార్డింగ్‌లు లేవు',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast =>
      'చివరి రికార్డింగ్‌ను తొలగించండి';

  @override
  String get videoEditorVoiceOverPermissionTitle => 'మైక్రోఫోన్ యాక్సెస్ అవసరం';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'వాయిస్ ఓవర్ రికార్డ్ చేయడానికి మైక్రోఫోన్ యాక్సెస్‌ని అనుమతించండి.';

  @override
  String get videoEditorVoiceOverOpenSettings => 'సెట్టింగ్‌లను తెరవండి';

  @override
  String get videoEditorVoiceOverRecordingStarted => 'రికార్డింగ్ ప్రారంభమైంది';

  @override
  String get videoEditorVoiceOverRecordingSaved => 'రికార్డింగ్ సేవ్ చేయబడింది';

  @override
  String get videoEditorVoiceOverTooLong =>
      'రికార్డింగ్ మీ వీడియో కంటే పొడవుగా ఉంది';

  @override
  String get videoEditorPlaySemanticLabel => 'ప్లే';

  @override
  String get videoEditorPauseSemanticLabel => 'పాజ్';

  @override
  String get videoEditorVolumeSemanticLabel => 'వాల్యూమ్‌ని సర్దుబాటు చేయండి';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return 'వాల్యూమ్ $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust =>
      'సర్దుబాటు చేయడానికి స్లయిడ్ చేయండి';

  @override
  String get videoEditorDetachLabel => 'వేరు చేయి';

  @override
  String get videoEditorDetachSemanticLabel =>
      'ఎంచుకున్న క్లిప్‌ని టైమ్‌లైన్ నుండి వేరు చేయండి';

  @override
  String get videoEditorDetachTitle => 'క్లిప్‌ని వేరు చేయండి';

  @override
  String get videoEditorDetachDescription =>
      'క్లిప్ కాన్వాస్‌కి వెళ్తుంది, అక్కడ మీరు దానిని ఎక్కడైనా ఉంచవచ్చు. టైమ్‌లైన్‌లో దాని స్థానాన్ని ఏది తీసుకుంటుంది?';

  @override
  String get videoEditorDetachReplaceRemove => 'ఏమీ లేదు';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'ఖాళీని మూసివేయండి – ఆ తర్వాతివన్నీ ముందుగా మొదలవుతాయి.';

  @override
  String get videoEditorDetachReplaceColor => 'రంగు';

  @override
  String get videoEditorDetachReplaceColorDetail =>
      'క్లిప్ నడిచినంత సేపు ఒకే రంగును ఉంచుతుంది.';

  @override
  String get videoEditorDetachReplaceImage => 'ఫోటో';

  @override
  String get videoEditorDetachReplaceImageDetail =>
      'దాని స్థానాన్ని నిలిపే ఫోటో తీయండి.';

  @override
  String get videoEditorDetachedClipLabel => 'వేరు చేసిన క్లిప్';

  @override
  String get videoEditorDetachProgressLabel => 'మీ క్లిప్‌ను వేరు చేస్తోంది…';

  @override
  String get videoEditorDetachFailed =>
      'ఆ క్లిప్‌ని వేరు చేయడం సాధ్యపడలేదు. మీ టైమ్‌లైన్ మారలేదు.';

  @override
  String get videoEditorFreezeFrameLabel => 'ఫ్రీజ్';

  @override
  String get videoEditorFreezeFrameSemanticLabel =>
      'ప్లేహెడ్ కింద ఉన్న ఫ్రేమ్‌ను ఫ్రీజ్ చేయండి';

  @override
  String get videoEditorFreezeFrameProgressLabel =>
      'ఫ్రేమ్‌ను ఫ్రీజ్ చేస్తోంది…';

  @override
  String get videoEditorFreezeFrameFailed =>
      'ఆ ఫ్రేమ్‌ను ఫ్రీజ్ చేయడం సాధ్యపడలేదు. మీ టైమ్‌లైన్ మారలేదు.';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'ఫ్రేమ్‌ను ఫ్రీజ్ చేయడానికి ప్లేహెడ్‌ను ఎంచుకున్న క్లిప్‌లోకి తరలించండి.';

  @override
  String get videoEditorDetachImagePickFailed =>
      'ఆ ఫోటోను లోడ్ చేయడం సాధ్యపడలేదు.';

  @override
  String get videoEditorReattachLabel => 'టైమ్‌లైన్‌కు';

  @override
  String get videoEditorReattachSemanticLabel =>
      'ఎంచుకున్న క్లిప్‌ని తిరిగి టైమ్‌లైన్‌లో ఉంచండి';

  @override
  String get videoEditorBackdropLabel => 'నేపథ్యం';

  @override
  String get videoEditorBackdropSemanticLabel =>
      'ఈ స్థానాన్ని నింపిన నేపథ్యాన్ని మార్చండి';

  @override
  String get videoEditorBackdropTitle => 'నేపథ్యం మార్చండి';

  @override
  String get videoEditorBackdropDescription =>
      'మీరు వేరు చేసిన క్లిప్ నడిచినంత సేపు ఈ స్థానం ఒక స్థిర చిత్రాన్ని ఉంచుతుంది. అది ఏం చూపాలి?';

  @override
  String get videoEditorBackdropColorDetail =>
      'ఒకే రంగును ఎంచుకోండి, లేదా ఇప్పుడున్న దాన్ని సర్దుబాటు చేయండి.';

  @override
  String get videoEditorBackdropImageDetail =>
      'స్థానాన్ని నిలిపేందుకు కొత్త ఫోటో తీయండి.';

  @override
  String get videoEditorBackdropProgressLabel => 'నేపథ్యాన్ని మారుస్తోంది…';

  @override
  String get videoEditorBackdropFailed =>
      'ఆ నేపథ్యాన్ని మార్చడం సాధ్యపడలేదు. స్థానంలో పాతదే ఉంది.';

  @override
  String get videoEditorChromaKeyLabel => 'రంగు మాస్క్';

  @override
  String get videoEditorChromaKeyTitle => 'రంగు మాస్క్';

  @override
  String get videoEditorChromaKeySemanticLabel =>
      'ఈ క్లిప్ కోసం రంగు మాస్క్‌ను సెటప్ చేయండి';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel =>
      'రంగు మాస్క్ మార్పులను విస్మరించండి';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel =>
      'రంగు మాస్క్‌ను వర్తింపజేయండి';

  @override
  String get videoEditorOpacityLabel => 'అపారదర్శకత';

  @override
  String get videoEditorOpacitySemanticLabel =>
      'ఎంచుకున్న లేయర్ ఎంత పారదర్శకంగా ఉండాలో సెట్ చేయండి';

  @override
  String get videoEditorBlendLabel => 'మిళితం';

  @override
  String get videoEditorBlendSemanticLabel =>
      'ఎంచుకున్న లేయర్‌ను కింద ఉన్న వీడియోతో మిళితం చేయండి';

  @override
  String get videoEditorBlendModeNormal => 'సాధారణం';

  @override
  String get videoEditorBlendModeMultiply => 'గుణించు';

  @override
  String get videoEditorBlendModeScreen => 'స్క్రీన్';

  @override
  String get videoEditorBlendModeOverlay => 'ఓవర్‌లే';

  @override
  String get videoEditorBlendModeSoftLight => 'మృదువైన కాంతి';

  @override
  String get videoEditorBlendModeDarken => 'ముదురు చేయి';

  @override
  String get videoEditorBlendModeLighten => 'లేత చేయి';

  @override
  String get videoEditorBlendModeAdd => 'కలుపు';

  @override
  String get videoEditorBlendModeDifference => 'తేడా';

  @override
  String get videoEditorShapeMaskLabel => 'ఆకార మాస్క్';

  @override
  String get videoEditorShapeMaskSemanticLabel =>
      'ఎంచుకున్న అంశాన్ని ఒక ఆకారంలో చూపించండి';

  @override
  String get videoEditorShapeMaskHint =>
      'ఆకారాన్ని కదిలించడానికి లాగండి. పరిమాణం మార్చడానికి లేదా తిప్పడానికి పించ్ చేయండి, లేదా సాగదీయడానికి హ్యాండిల్‌ను లాగండి.';

  @override
  String get videoEditorShapeMaskNone => 'ఏదీ లేదు';

  @override
  String get videoEditorShapeMaskCustom => 'కస్టమ్';

  @override
  String get videoEditorShapeMaskDrawHint =>
      'ప్రాంతం చుట్టూ పాయింట్లు పెట్టడానికి నొక్కండి.';

  @override
  String get videoEditorShapeMaskCloseHint =>
      'ఆకారాన్ని మూసివేయడానికి మొదటి పాయింట్‌ను నొక్కండి.';

  @override
  String get videoEditorShapeMaskPointsHint =>
      'పాయింట్‌ను కదిలించడానికి లాగండి. పాయింట్ జోడించడానికి చిన్న వృత్తాన్ని లాగండి.';

  @override
  String get videoEditorShapeMaskDeletePoint => 'పాయింట్ తొలగించు';

  @override
  String get videoEditorShapeMaskCircle => 'వృత్తం';

  @override
  String get videoEditorShapeMaskRectangle => 'దీర్ఘచతురస్రం';

  @override
  String get videoEditorShapeMaskHeart => 'హృదయం';

  @override
  String get videoEditorShapeMaskStar => 'నక్షత్రం';

  @override
  String get videoEditorShapeMaskTriangle => 'త్రిభుజం';

  @override
  String get videoEditorShapeMaskDiamond => 'వజ్రాకారం';

  @override
  String get videoEditorShapeMaskHexagon => 'షడ్భుజి';

  @override
  String get videoEditorShapeMaskSpeechBubble => 'మాటల బుడగ';

  @override
  String get videoEditorShapeMaskLinear => 'రేఖీయ';

  @override
  String get videoEditorShapeMaskInvert => 'విలోమం';

  @override
  String get videoEditorShapeMaskSoftnessLabel => 'మృదుత్వం';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'పదునైన';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'మృదువైన';

  @override
  String get videoEditorShapeMaskCornersLabel => 'మూలలు';

  @override
  String get videoEditorShapeMaskCornersSquare => 'చతురస్రం';

  @override
  String get videoEditorShapeMaskCornersRound => 'గుండ్రని';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'కీఫ్రేమ్‌ను జోడించండి, ప్లేహెడ్‌ను కదిలించండి, ఆపై ఆకారాన్ని కదిలించడానికి, పరిమాణం మార్చడానికి, తిప్పడానికి లేదా మృదువుగా చేయడానికి మాస్క్‌ను మళ్లీ తెరవండి. అది ఒక కీఫ్రేమ్ నుండి తదుపరి కీఫ్రేమ్‌కు సాఫీగా కదులుతుంది.';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel =>
      'ఆకార మాస్క్ కీఫ్రేమ్‌లను సవరించండి';

  @override
  String get videoEditorShapeMaskBackgroundLabel => 'నేపథ్యం';

  @override
  String get videoEditorChromaKeyAutoDetect => 'ఆటో-డిటెక్ట్';

  @override
  String get videoEditorChromaKeyPresetGreen => 'ఆకుపచ్చ';

  @override
  String get videoEditorChromaKeyPresetBlue => 'నీలం';

  @override
  String get videoEditorChromaKeyScreenColorLabel => 'మాస్క్ చేయాల్సిన రంగు';

  @override
  String get videoEditorChromaKeyAmountLabel => 'మొత్తం';

  @override
  String get videoEditorChromaKeyAmountHint =>
      'మాస్క్ చేసిన రంగులో ఎంత భాగం అదృశ్యమవుతుంది';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'మృదువైన అంచు';

  @override
  String get videoEditorChromaKeyEdgeHint =>
      'కటౌట్‌ను మృదువుగా చేస్తుంది కాబట్టి జుట్టు బెల్లం రంగులోకి మారదు';

  @override
  String get videoEditorChromaKeySpillLabel => 'రంగు ఛాయను తొలగించండి';

  @override
  String get videoEditorChromaKeySpillHint =>
      'మాస్క్ చేసిన రంగు ఛాయను మీ సబ్జెక్ట్ నుండి తొలగిస్తుంది';

  @override
  String get videoEditorChromaKeyFineTune => 'సూక్ష్మ సర్దుబాటు';

  @override
  String get videoEditorChromaKeyBackgroundLabel => 'దీనితో భర్తీ చేయండి';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'ఏమీ లేదు';

  @override
  String get videoEditorChromaKeyBackgroundBlack => 'నలుపు';

  @override
  String get videoEditorChromaKeyBackgroundColor => 'రంగు';

  @override
  String get videoEditorChromaKeyBackgroundImage => 'ఫోటో';

  @override
  String get videoEditorChromaKeyBackgroundVideo => 'క్లిప్';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      'క్లిప్ వెనుక ఉన్నది దాని ద్వారా కనిపిస్తుంది.';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      'మీ బ్యాక్‌గ్రౌండ్ మార్చాలనుకుంటున్నారా? గాఢమైన రంగు లేదా సమానంగా వెలుతురు పడిన తెల్లని గోడ పనిచేస్తుంది, అది ఫ్రేమ్ మొత్తం నింపి, మీరు ఆ రంగు ధరించకపోతే చాలు.';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      'ఫ్రేమ్ అంచుల చుట్టూ ఒకే సమానమైన రంగు కనిపించలేదు. బదులుగా రంగును మీరే ఎంచుకోండి.';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'క్లిప్‌ను చదవడానికి చాలా సమయం పట్టింది. ఆటో-డిటెక్ట్‌ను మళ్లీ ప్రయత్నించండి, లేదా రంగును మీరే ఎంచుకోండి.';

  @override
  String get videoEditorChromaKeyTapToPick =>
      'మీరు తొలగించాలనుకునే రంగుపై నొక్కండి';

  @override
  String get videoEditorChromaKeyDetecting =>
      'తొలగించాల్సిన రంగును వెతుకుతోంది…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'క్లిప్‌ను ఎంచుకోండి';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'మీ లైబ్రరీ ఖాళీగా ఉంది. ముందుగా క్లిప్‌ను సేవ్ చేసి, ఆపై దాన్ని నేపథ్యంగా ఉపయోగించండి.';

  @override
  String get videoEditorChromaKeyImagePickFailed =>
      'ఆ చిత్రాన్ని లోడ్ చేయడం సాధ్యపడలేదు.';

  @override
  String get videoEditorChromaKeyRemove => 'రంగు మాస్క్‌ను తీసివేయండి';

  @override
  String get videoEditorChromaKeyFailed =>
      'రంగు మాస్క్‌ను వర్తింపజేయడం సాధ్యపడలేదు. మీ క్లిప్ మారలేదు.';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'రంగు మాస్క్‌ను తీసివేయడం సాధ్యపడలేదు. మీ క్లిప్ మారలేదు.';

  @override
  String get videoEditorChromaKeyApplying => 'రంగు మాస్క్‌ను వర్తింపజేస్తోంది…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'ఈ పరికరం ప్రత్యక్ష పరిదృశ్యాన్ని చూపలేదు. మీరు ఎగుమతి చేసినప్పుడు మీ సెట్టింగ్‌లు ఇప్పటికీ వర్తిస్తాయి.';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'క్లిప్ $index';
  }

  @override
  String get videoEditorDeleteLabel => 'తొలగించు';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel =>
      'ఎంచుకున్న అంశాన్ని తొలగించండి\nప్రతి చిత్రానికి ';

  @override
  String get videoEditorStopMotionFramesPerImageLabel => 'ఫ్రేమ్‌లు';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countఫ్రేమ్‌లు',
      one: '1 ఫ్రేమ్',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel =>
      'ఫ్రేమ్‌లు\nప్రతి చిత్రానికి ';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countఫ్రేమ్‌లు',
      one: '$countఫ్రేమ్\nప్రతి చిత్రానికి ',
    );
    return '$_temp0';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'స్టాప్-మోషన్ ఫ్రేమ్ \nయొక్క $position$total';
  }

  @override
  String get videoEditorEditLabel => 'సవరించండి';

  @override
  String get videoEditorEditSelectedItemSemanticLabel =>
      'ఎంచుకున్న అంశాన్ని సవరించండి';

  @override
  String get videoEditorDuplicateLabel => 'నకిలీ';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel =>
      'ఎంచుకున్న అంశం నకిలీ';

  @override
  String get videoEditorCombineLabel => 'కలపండి';

  @override
  String get videoEditorSeparateLabel => 'విడదీయండి';

  @override
  String get videoEditorSeparateDrawingSemanticLabel =>
      'డ్రాయింగ్‌ను దాని గీతలుగా విడదీయండి';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      'ఎంచుకున్న డ్రాయింగ్‌లను ఒక లేయర్‌గా కలపండి';

  @override
  String get videoEditorSplitLabel => 'స్ప్లిట్';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel =>
      'ఎంచుకున్న క్లిప్‌ని విభజించండి';

  @override
  String get videoEditorExtractAudioLabel => 'ఆడియోను సంగ్రహించండి';

  @override
  String get videoEditorClipAudioTitle => 'క్లిప్ ఆడియో';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'క్లిప్ నుండి ఆడియోను సంగ్రహించి అసలైన దాన్ని మ్యూట్ చేయండి';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      'ఆడియోను సంగ్రహించడం సాధ్యం కాదు: క్లిప్ స్థానికంగా అందుబాటులో లేదు.';

  @override
  String get videoEditorExtractAudioFailed =>
      'ఆడియోను సంగ్రహించడం సాధ్యపడలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoEditorSpeedLabel => 'వేగం';

  @override
  String get videoEditorSetClipSpeedSemanticLabel =>
      'ఎంచుకున్న క్లిప్ కోసం ప్లేబ్యాక్ వేగాన్ని సెట్ చేయండి';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel =>
      'ఎంచుకున్న ధ్వని కోసం ప్లేబ్యాక్ వేగాన్ని సెట్ చేయండి';

  @override
  String get videoEditorReverseLabel => 'రివర్స్';

  @override
  String get videoEditorReverseClipSemanticLabel =>
      'ఎంచుకున్న క్లిప్ కోసం రివర్స్ ప్లేబ్యాక్‌ని టోగుల్ చేయండి';

  @override
  String get videoEditorReverseProgressLabel =>
      'ఒక్క క్షణం, మేము మీ క్లిప్‌ను రివర్స్ చేస్తున్నాము';

  @override
  String get videoEditorTransformLabel => 'రూపాంతరం';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      'ఎంచుకున్న క్లిప్‌ను కత్తిరించండి, తిప్పండి లేదా తిప్పండి';

  @override
  String get videoEditorTransformProgressLabel =>
      'ఒక్క క్షణం, మేము మీ క్లిప్‌ని మారుస్తున్నాము';

  @override
  String get videoEditorTransformFailed =>
      'క్లిప్‌ని మార్చడం సాధ్యపడలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoEditorTransformNoLocalFile =>
      'రూపాంతరం చెందదు: క్లిప్ స్థానికంగా అందుబాటులో లేదు.';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      'ఎంచుకున్న ఫ్రేమ్‌ను కత్తిరించండి, తిప్పండి లేదా తిప్పండి';

  @override
  String get videoEditorTransformFrameProgressLabel =>
      'ఒక్క క్షణం, మేము మీ ఫ్రేమ్‌ని మారుస్తున్నాము';

  @override
  String get videoEditorTransformFrameFailed =>
      'ఫ్రేమ్‌ని మార్చడం సాధ్యపడలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoEditorTransformRotateLabel => 'తిప్పండి';

  @override
  String get videoEditorTransformFlipLabel => 'ఫ్లిప్';

  @override
  String get videoEditorTransformResetLabel => 'రీసెట్';

  @override
  String get videoEditorTransformApplySemanticLabel =>
      'రూపాంతరాన్ని వర్తింపజేయండి';

  @override
  String get videoEditorTransformCancelSemanticLabel =>
      'రూపాంతరాన్ని రద్దు చేయండి';

  @override
  String get videoEditorTransformPlayLabel => 'ప్లే';

  @override
  String get videoEditorTransformPauseLabel => 'పాజ్';

  @override
  String get videoEditorReverseNoLocalFile =>
      'రివర్స్ చేయలేరు: క్లిప్ స్థానికంగా అందుబాటులో లేదు.';

  @override
  String get videoEditorReverseFailed =>
      'క్లిప్‌ను రివర్స్ చేయడం సాధ్యపడలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoEditorBoomerangLabel => 'బూమరాంగ్';

  @override
  String get videoEditorBoomerangClipSemanticLabel =>
      'ఎంచుకున్న క్లిప్ కోసం బూమరాంగ్‌ని టోగుల్ చేయండి';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      'ఎంచుకున్న క్లిప్‌లను ఒకే బూమరాంగ్‌గా మార్చండి';

  @override
  String get videoEditorBoomerangProgressLabel =>
      'ఒక్క క్షణం, మేము మీ బూమరాంగ్‌ను తయారు చేస్తున్నాము';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'బూమరాంగ్ మీ ఫుటేజ్‌ను రెండుసార్లు ప్లే చేస్తుంది. ముందుగా దీన్ని $seconds సె లేదా అంతకంటే తక్కువకు ట్రిమ్ చేయండి.';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'బూమరాంగ్ చేయలేరు: క్లిప్ స్థానికంగా అందుబాటులో లేదు.';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      'అసలు ఫుటేజ్ ఇక లేదు, కాబట్టి ఈ క్లిప్ బూమరాంగ్‌గానే ఉంటుంది.';

  @override
  String get videoEditorBoomerangFailed =>
      'బూమరాంగ్ చేయడం సాధ్యపడలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoEditorStabilizeLabel => 'స్థిరీకరించు';

  @override
  String get videoEditorStabilizeSemanticLabel =>
      'ఎంచుకున్న క్లిప్ కోసం స్థిరీకరణను టోగుల్ చేయండి';

  @override
  String get videoEditorStabilizeProgressLabel =>
      'ఒక్క క్షణం, మేము మీ క్లిప్‌ను స్థిరీకరిస్తున్నాము';

  @override
  String get videoEditorStabilizeZoomHint =>
      'షాట్‌ను స్థిరంగా ఉంచడానికి కొంచెం జూమ్ చేస్తుంది.';

  @override
  String get videoEditorUnstabilizeProgressLabel =>
      'ఒక్క క్షణం, మేము అసలును తిరిగి తెస్తున్నాము';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      'స్థిరీకరించలేరు: క్లిప్ స్థానికంగా అందుబాటులో లేదు.';

  @override
  String get videoEditorStabilizeFailed =>
      'క్లిప్‌ను స్థిరీకరించడం సాధ్యపడలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      'అసలు ఫుటేజ్ ఇక లేదు, కాబట్టి ఈ క్లిప్ స్థిరీకరించబడినదిగానే ఉంటుంది.';

  @override
  String get videoEditorUnstabilizeFailed =>
      'స్థిరీకరణను ఆఫ్ చేయడం సాధ్యపడలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoEditorSpeedSheetTitle => 'క్లిప్ స్పీడ్';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'ధ్వని స్పీడ్';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return 'వేగం $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => 'స్థిరం';

  @override
  String get videoEditorSpeedModeCurve => 'వక్రం';

  @override
  String get videoEditorSpeedSmoothTitle => 'మృదువైన స్లో-మో';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'స్లో మోషన్ సాఫీగా సాగేలా ఫ్రేమ్‌లను కలుపుతుంది. వేగవంతమైన కదలికలు నీడలను వదలవచ్చు.';

  @override
  String get videoEditorSpeedSmoothUnavailable =>
      'క్లిప్‌ను 1× కంటే నెమ్మదిగా చేసినప్పుడు ఇది పనిచేస్తుంది.';

  @override
  String get videoEditorSpeedCurveCustom => 'అనుకూలం';

  @override
  String get videoEditorSpeedCurveMontage => 'మాంటేజ్';

  @override
  String get videoEditorSpeedCurveHero => 'హీరో';

  @override
  String get videoEditorSpeedCurveBullet => 'బుల్లెట్ టైమ్';

  @override
  String get videoEditorSpeedCurveFlashIn => 'ఫ్లాష్ ఇన్';

  @override
  String get videoEditorSpeedCurveFlashOut => 'ఫ్లాష్ అవుట్';

  @override
  String get videoEditorSpeedCurveHint =>
      'వేగం పెంచడానికి పాయింట్‌ను పైకి, తగ్గించడానికి కిందికి లాగండి';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return 'వేగ పాయింట్ $index/$total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return '$seconds సెకన్లు ప్లే అవుతుంది';
  }

  @override
  String get videoEditorFadeLabel => 'ఫేడ్';

  @override
  String get videoEditorFadeSoundSemanticLabel =>
      'ఎంచుకున్న ధ్వని కోసం ఫేడ్ ఇన్, ఫేడ్ అవుట్ సెట్ చేయండి';

  @override
  String get videoEditorFadeEffectSemanticLabel =>
      'ఎంచుకున్న ఎఫెక్ట్ కోసం ఫేడ్ ఇన్, ఫేడ్ అవుట్ సెట్ చేయండి';

  @override
  String get videoEditorFadeSheetTitle => 'ఫేడ్ ఇన్ & అవుట్';

  @override
  String get videoEditorFadeInLabel => 'ఫేడ్ ఇన్';

  @override
  String get videoEditorFadeOutLabel => 'ఫేడ్ అవుట్';

  @override
  String get videoEditorDuckingLabel => 'డకింగ్';

  @override
  String get videoEditorDuckingSemanticLabel =>
      'ఎవరైనా మాట్లాడుతున్నప్పుడు ఎంచుకున్న సౌండ్‌ను తగ్గించండి';

  @override
  String get videoEditorFitClipsLabel => 'క్లిప్‌లను సరిపోల్చండి';

  @override
  String get videoEditorFitClipsSemanticLabel =>
      'క్లిప్‌లను ఈ సౌండ్‌కు సరిపోల్చండి';

  @override
  String get videoEditorUnlockClipsSemanticLabel =>
      'ఈ సౌండ్ నుండి క్లిప్‌లను అన్‌లాక్ చేయండి';

  @override
  String get videoEditorClipsFitToSound =>
      'క్లిప్‌లు సౌండ్‌కు సరిపోయాయి. మీరు ఒకదాన్ని ట్రిమ్ చేస్తే, మిగతావి సర్దుకుంటాయి.';

  @override
  String get videoEditorClipsUnlockedFromSound =>
      'సౌండ్ నుండి క్లిప్‌లు అన్‌లాక్ అయ్యాయి.';

  @override
  String get videoEditorClipsCannotFitSound =>
      'ఈ సౌండ్‌కు చాలా ఎక్కువ క్లిప్‌లు ఉన్నాయి.';

  @override
  String get videoEditorSoundLockedSemanticLabel =>
      'క్లిప్‌లు ఈ సౌండ్‌కు లాక్ అయ్యాయి';

  @override
  String get videoEditorDuckingSheetTitle => 'గొంతులకు చోటు ఇవ్వండి';

  @override
  String get videoEditorDuckingSwitchLabel =>
      'ఎవరైనా మాట్లాడుతున్నప్పుడు తగ్గించండి';

  @override
  String get videoEditorDuckingDescription =>
      'వాయిస్ ఓవర్ మాట్లాడిన ప్రతిసారి తగ్గుతుంది, తర్వాత మళ్లీ పెరుగుతుంది.';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'వాయిస్ ఓవర్ రికార్డ్ చేయండి, మీరు మాట్లాడిన ప్రతిసారి ఈ సౌండ్ తగ్గుతుంది.';

  @override
  String get videoEditorDuckingStrengthLabel => 'ఎంత తగ్గించాలి';

  @override
  String get videoEditorVoiceEffectLabel => 'వాయిస్';

  @override
  String get videoEditorVoiceEffectSemanticLabel =>
      'ఎంచుకున్న ధ్వనికి వాయిస్ ఎఫెక్ట్ జోడించండి';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'వాయిస్ ఎఫెక్ట్‌లు';

  @override
  String get videoEditorVoiceEffectOriginal => 'ఒరిజినల్';

  @override
  String get videoEditorVoiceEffectHighPitch => 'చిప్‌మంక్';

  @override
  String get videoEditorVoiceEffectLowPitch => 'గంభీరం';

  @override
  String get videoEditorVoiceEffectRobot => 'రోబోట్';

  @override
  String get videoEditorVoiceEffectEcho => 'ప్రతిధ్వని';

  @override
  String get videoEditorVoiceEffectReverb => 'రివర్బ్';

  @override
  String get videoEditorVoiceEffectTelephone => 'ఫోన్';

  @override
  String get videoEditorVoiceEffectMegaphone => 'మెగాఫోన్';

  @override
  String get videoEditorVoiceEffectUnderwater => 'నీటి అడుగున';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'స్లోడ్ + రివర్బ్';

  @override
  String get videoEditorVoiceEffectPitch => 'పిచ్';

  @override
  String get videoEditorVoiceEffectOriginalDescription => 'రికార్డ్ చేసినట్లే';

  @override
  String get videoEditorVoiceEffectHighPitchDescription =>
      'ఎత్తైన, కీచుమనే గొంతు';

  @override
  String get videoEditorVoiceEffectLowPitchDescription =>
      'లోతైన, శక్తివంతమైన గొంతు';

  @override
  String get videoEditorVoiceEffectRobotDescription => 'ఒకే స్థాయిలో, లోహంలా';

  @override
  String get videoEditorVoiceEffectEchoDescription =>
      'మళ్లీ మళ్లీ తిరిగి వస్తుంది';

  @override
  String get videoEditorVoiceEffectReverbDescription =>
      'పెద్ద హాల్‌లో లాగా మారుమోగుతుంది';

  @override
  String get videoEditorVoiceEffectTelephoneDescription =>
      'పాత ఫోన్‌లో లాగా సన్నగా';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription => 'బిగ్గరగా, గరగరగా';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription =>
      'మూసుకుపోయినట్లు, ఊగుతున్నట్లు';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription =>
      'నెమ్మదిగా, లోతుగా, కలలా';

  @override
  String get videoEditorVoiceEffectLessNoise => 'తక్కువ శబ్దం';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'హిస్, ఫ్యాన్‌లు, గది శబ్దాన్ని తొలగిస్తుంది';

  @override
  String get videoEditorVoiceEffectApplying =>
      'వాయిస్ ఎఫెక్ట్ వర్తింపజేస్తోంది';

  @override
  String get videoEditorVoiceEffectFailed =>
      'వాయిస్‌ను మార్చడం సాధ్యం కాలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel =>
      'ఎంచుకున్న క్లిప్ బాస్, మిడ్ మరియు ట్రెబుల్‌ను మార్చండి';

  @override
  String get videoEditorEqualizerSoundSemanticLabel =>
      'ఎంచుకున్న ధ్వని బాస్, మిడ్ మరియు ట్రెబుల్‌ను మార్చండి';

  @override
  String get videoEditorEqualizerSheetTitle => 'ఈక్వలైజర్';

  @override
  String get videoEditorEqualizerVoice => 'స్పష్టమైన స్వరం';

  @override
  String get videoEditorEqualizerBassy => 'ఎక్కువ బాస్';

  @override
  String get videoEditorEqualizerBright => 'ప్రకాశవంతం';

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
      'ఒక బిందువును పైకి లేదా కిందికి లాగండి';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return '$frequency తగ్గించండి';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return '$frequency పెంచండి';
  }

  @override
  String get videoEditorTransitionSheetTitle => 'పరివర్తన';

  @override
  String get videoEditorTransitionNone => 'ఏదీ లేదు';

  @override
  String get videoEditorTransitionDissolve => 'రద్దు';

  @override
  String get videoEditorTransitionFadeToBlack => 'నలుపు రంగులోకి మారండి';

  @override
  String get videoEditorTransitionFadeToWhite => 'తెల్లగా మారండి';

  @override
  String get videoEditorTransitionSlide => 'స్లయిడ్';

  @override
  String get videoEditorTransitionPush => 'పుష్';

  @override
  String get videoEditorTransitionWipe => 'తుడవడం';

  @override
  String get videoEditorTransitionZoomIn => 'జూమ్ ఇన్';

  @override
  String get videoEditorTransitionZoomOut => 'జూమ్ అవుట్';

  @override
  String get videoEditorTransitionSpin => 'తిప్పు';

  @override
  String get videoEditorTransitionWhipPan => 'వేగవంతమైన ప్యాన్';

  @override
  String get videoEditorTransitionBlur => 'బ్లర్';

  @override
  String get videoEditorTransitionGlitch => 'గ్లిచ్';

  @override
  String get videoEditorTransitionFlash => 'ఫ్లాష్';

  @override
  String get videoEditorTransitionIris => 'ఐరిస్';

  @override
  String get videoEditorTransitionStretch => 'సాగదీయు';

  @override
  String get videoEditorTransitionLightLeak => 'కాంతి లీక్';

  @override
  String get videoEditorTransitionClockWipe => 'గడియారం తుడవడం';

  @override
  String get videoEditorTransitionDiagonalWipe => 'వికర్ణ తుడవడం';

  @override
  String get videoEditorTransitionFlip => 'తిరగేయు';

  @override
  String get videoEditorTransitionCube => 'క్యూబ్';

  @override
  String get videoEditorTransitionInk => 'సిరా';

  @override
  String get videoEditorTransitionGlass => 'పగిలిన గాజు';

  @override
  String get videoEditorTransitionWave => 'నీటి అల';

  @override
  String get videoEditorTransitionSmoke => 'పొగ';

  @override
  String get videoEditorTransitionButtonSemanticLabel => 'పరివర్తనను సవరించండి';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'లూప్ ట్రాన్సిషన్';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel =>
      'లూప్ పరివర్తనను సవరించండి';

  @override
  String get videoEditorTransitionDuration => 'వ్యవధి';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      'పొరుగు పరివర్తన అతివ్యాప్తి చెందకుండా ఉండటానికి సంక్షిప్తీకరించబడింది.';

  @override
  String get videoEditorTransitionCurve => 'కర్వ్';

  @override
  String get videoEditorTransitionDirection => 'దిశ';

  @override
  String get videoEditorTransitionDirectionLeft => 'ఎడమ';

  @override
  String get videoEditorTransitionDirectionRight => 'కుడి';

  @override
  String get videoEditorTransitionDirectionUp => 'పైకి';

  @override
  String get videoEditorTransitionDirectionDown => 'డౌన్';

  @override
  String get videoEditorTransitionDirectionUpLeft => 'పైకి ఎడమ';

  @override
  String get videoEditorTransitionDirectionUpRight => 'పైకి కుడి';

  @override
  String get videoEditorTransitionDirectionDownLeft => 'క్రిందికి ఎడమ';

  @override
  String get videoEditorTransitionDirectionDownRight => 'క్రిందికి కుడి';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return 'ఈజింగ్ కర్వ్ $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'యానిమేషన్';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel =>
      'లేయర్ యానిమేషన్‌ను సవరించండి';

  @override
  String get videoEditorKeyframeAdd => 'కీఫ్రేమ్‌ను జోడించండి';

  @override
  String get videoEditorKeyframeRemove => 'కీఫ్రేమ్‌ను తీసివేయండి';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return '$time వద్ద ఉన్న కీఫ్రేమ్‌కు వెళ్ళండి';
  }

  @override
  String get videoEditorKeyframesLabel => 'కీఫ్రేమ్‌లు';

  @override
  String get videoEditorKeyframesButtonSemanticLabel =>
      'లేయర్ కీఫ్రేమ్‌లను సవరించండి';

  @override
  String get videoEditorKeyframesHint =>
      'కీఫ్రేమ్‌ను జోడించండి, ప్లేహెడ్‌ను కదిలించండి, ఆపై లేయర్‌ను కదిలించండి, పరిమాణం మార్చండి లేదా తిప్పండి. అది ఒక కీఫ్రేమ్ నుండి తదుపరి కీఫ్రేమ్‌కు సాఫీగా కదులుతుంది.';

  @override
  String get videoEditorClipKeyframesHint =>
      'కీఫ్రేమ్‌ను జోడించండి, ప్లేహెడ్‌ను కదిలించండి, ఆపై వీడియోను లాగండి, జూమ్ చేయండి లేదా తిప్పండి. అది ఒక కీఫ్రేమ్ నుండి తదుపరి కీఫ్రేమ్‌కు సాఫీగా కదులుతుంది.';

  @override
  String get videoEditorClipKeyframesSemanticLabel =>
      'క్లిప్‌ను కదిలించండి, జూమ్ చేయండి, తిప్పండి';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel =>
      'క్లిప్‌లో ప్లేహెడ్';

  @override
  String get videoEditorTrackLabel => 'ట్రాక్';

  @override
  String get videoEditorTrackButtonSemanticLabel =>
      'కదిలే దాన్ని లేయర్ అనుసరించేలా చేయండి';

  @override
  String get videoEditorTrackRegionHint =>
      'ఇది అనుసరించాల్సిన దాన్ని ఫ్రేమ్‌లో పెట్టండి';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel =>
      'ఫ్రేమ్ పరిమాణం మార్చండి';

  @override
  String get videoEditorTrackStartSemanticLabel => 'ట్రాకింగ్ ప్రారంభించండి';

  @override
  String get videoEditorTrackProgressLabel =>
      'క్లిప్ అంతటా దాన్ని అనుసరిస్తోంది…';

  @override
  String get videoEditorTrackUnavailable => 'ఈ క్లిప్‌లో ట్రాకింగ్ పని చేయదు.';

  @override
  String get videoEditorTrackNotFollowed =>
      'దాన్ని అనుసరించలేకపోయాము. మరింత వివరాలు ఉన్న దాన్ని ఫ్రేమ్‌లో పెట్టండి.';

  @override
  String get videoEditorTrackFailed =>
      'ట్రాకింగ్ పని చేయలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoEditorTrackLostPartway =>
      'మధ్యలో కనిపించకుండా పోయింది. అక్కడి నుండి లేయర్ కదలకుండా ఉంటుంది.';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      'కదిలే దాన్ని ఎఫెక్ట్ అనుసరించేలా చేయండి';

  @override
  String get videoEditorTrackEffectLostPartway =>
      'మధ్యలో కనిపించకుండా పోయింది. అక్కడి నుండి ఎఫెక్ట్ కదలకుండా ఉంటుంది.';

  @override
  String get videoEditorEffectFollowsFramed =>
      'మీరు ఫ్రేమ్ చేసిన దాన్ని అనుసరిస్తోంది';

  @override
  String get videoEditorEffectStopFollowing => 'అనుసరించడం ఆపండి';

  @override
  String get videoEditorLoopLabel => 'లూప్‌ను సమలేఖనం చేయి';

  @override
  String get videoEditorLoopSemanticLabel => 'లూప్‌ను సమలేఖనం చేయి';

  @override
  String get videoEditorLoopAlreadySmooth =>
      'ఇది ఇప్పటికే సాఫీగా లూప్ అవుతోంది.';

  @override
  String get videoEditorLoopFailed =>
      'లూప్‌ను తనిఖీ చేయలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoEditorLoopUnavailableTitle =>
      'ఈ లూప్‌ను సమలేఖనం చేయడం కుదరదు';

  @override
  String get videoEditorLoopUnavailableBody =>
      'లూప్‌ను సమలేఖనం చేయి మీ వీడియో ముగింపును ప్రారంభంతో సరిపోల్చుతుంది, కాబట్టి అది కనిపించే జంప్ లేకుండా పునరావృతమవుతుంది.';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'ఇక్కడ చివరి చిత్రం మొదటి దానికంటే చాలా భిన్నంగా ఉంది. వీడియో మొదలైనట్లుగానే ముగిసినప్పుడు ఇది బాగా పనిచేస్తుంది.';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'దీనికి ట్రాన్సిషన్‌లు, వేగ వక్రాలు, మాస్క్‌లు, కీఫ్రేమ్‌లు, ఫోటోలు లేదా స్టాప్-మోషన్ లేని సాధారణ వీడియో క్లిప్‌లు కావాలి.';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return 'ఇది $seconds సెకన్ల వరకు ఉన్న వీడియోలకు మాత్రమే పనిచేస్తుంది.';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      'మీ చివరి సవరణ ఇంకా ప్రాసెస్ అవుతోంది. కాసేపటి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoEditorKeyframeEffect => 'ఎఫెక్ట్';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return 'కీఫ్రేమ్ $from నుండి $to వరకు కదలిక';
  }

  @override
  String get videoEditorLayerAnimationEnter => 'నమోదు చేయండి';

  @override
  String get videoEditorLayerAnimationLeave => 'వదిలివేయండి';

  @override
  String get videoEditorLayerAnimationFade => 'ఫేడ్';

  @override
  String get videoEditorLayerAnimationScale => 'స్కేల్';

  @override
  String get videoEditorLayerAnimationScaleFrom => 'స్కేల్ నుండి';

  @override
  String get videoEditorLayerAnimationZoom => 'జూమ్';

  @override
  String get videoEditorLayerAnimationLoop => 'లూప్';

  @override
  String get videoEditorLayerAnimationWiggle => 'ఊగడం';

  @override
  String get videoEditorLayerAnimationBounce => 'ఎగరడం';

  @override
  String get videoEditorLayerAnimationTypewriter => 'టైప్‌రైటర్';

  @override
  String get videoEditorLayerAnimationWordByWord => 'పదం పదంగా';

  @override
  String get videoEditorLayerAnimationDrawOn => 'గీత గీతగా';

  @override
  String get videoEditorLayerAnimationPulse => 'పల్స్';

  @override
  String get videoEditorLayerAnimationPulseTo => 'ఇంతవరకు కుదించు';

  @override
  String get videoEditorLayerAnimationWiggleAngle => 'వంపు';

  @override
  String get videoEditorLayerAnimationBounceHeight => 'ఎత్తు';

  @override
  String get videoEditorLayerAnimationFlipSideways => 'పక్కకు';

  @override
  String get videoEditorLayerAnimationFlipOver => 'పై నుండి కిందికి';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'అనుకూలం';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'ఇది ఎక్కడి నుండి జారి రావాలో వీడియోలో నొక్కండి';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'ఇది ఎక్కడికి జారి పోవాలో వీడియోలో నొక్కండి';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel =>
      'టైమ్‌లైన్ సవరణను ముగించండి';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel =>
      'ప్రివ్యూని ప్లే చేయండి';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel =>
      'ప్రివ్యూను పాజ్ చేయండి';

  @override
  String get videoEditorAudioUntitledSound => 'శీర్షికలేని ధ్వని';

  @override
  String get videoEditorAudioUseSound => 'ఉపయోగించు';

  @override
  String get videoEditorAudioOpenSoundDetails => 'ధ్వని వివరాలను తెరవండి';

  @override
  String get videoEditorAudioFileMissing => 'ఆడియో ఫైల్ ఈ పరికరంలో లేదు';

  @override
  String get videoEditorAudioUntitled => 'శీర్షిక లేదు';

  @override
  String get videoEditorAudioAddAudio => 'ఆడియోని జోడించండి';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle =>
      'శబ్దాలు అందుబాటులో లేవు\nసృష్టికర్తలు ఆడియోను షేర్ చేసినప్పుడు ';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'సౌండ్‌లు ఇక్కడ కనిపిస్తాయి';

  @override
  String get videoEditorAudioFailedToLoadTitle =>
      'శబ్దాలను లోడ్ చేయడంలో విఫలమైంది';

  @override
  String get videoEditorAudioSegmentInstruction =>
      'మీ వీడియో కోసం ఆడియో విభాగాన్ని ఎంచుకోండి';

  @override
  String get videoEditorAudioSnapToBeat => 'బీట్‌కు జత చేయి';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count బీట్‌లు',
      one: '1 బీట్',
    );
    return '$seconds సె · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'లూప్ పొడవు';

  @override
  String get videoEditorAudioCategoryCommunity => 'సంఘం';

  @override
  String get videoEditorAudioCategoryMySounds => 'నా సౌండ్స్';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => 'సౌండ్ ఎఫెక్ట్స్';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => 'ఎరేజర్ సాధనం';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => 'మార్కర్ సాధనం';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => 'పెన్సిల్ సాధనం';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'నియాన్ సాధనం';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'ఇంద్రధనుస్సు సాధనం';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel => 'కాలిగ్రఫీ సాధనం';

  @override
  String get videoEditorTimelineLabel => 'కాలక్రమం';

  @override
  String get videoEditorVideoLabel => 'వీడియో';

  @override
  String get videoEditorFeedPreviewContent =>
      'ఈ ప్రాంతాల వెనుక కంటెంట్‌ను ఉంచడం మానుకోండి.';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine ఒరిజినల్‌లు';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return '$names యానిమేషన్‌ను డౌన్‌లోడ్ చేయలేకపోయాం.';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'ఈ వీడియోలోని ఒక ఎఫెక్ట్‌ను డౌన్‌లోడ్ చేయలేకపోయాం. ప్రివ్యూ అది లేకుండా ప్లే అవుతుంది.';

  @override
  String get videoEditorLookBlocked =>
      'ఈ వీడియోలోని ఒక ఎఫెక్ట్ ఇప్పుడు అందుబాటులో లేదు, కాబట్టి అది కనిపించదు.';

  @override
  String get videoEditorEffectUnsupported =>
      'ఈ వీడియోలోని ఒక ఎఫెక్ట్ ఈ పరికరంలో పని చేయదు, కాబట్టి అది కనిపించదు.';

  @override
  String get videoEditorStickersStill => 'స్థిరం';

  @override
  String get videoEditorStickersAnimated => 'యానిమేటెడ్';

  @override
  String get videoEditorStickersModeSemanticLabel =>
      'స్థిర లేదా యానిమేటెడ్ స్టిక్కర్లు';

  @override
  String get videoEditorStickerSearchHint => 'స్టిక్కర్‌లను శోధించండి...';

  @override
  String get videoEditorInfoStickersTitle => 'సమాచారం';

  @override
  String get videoEditorSocialStickersTitle => 'సామాజిక';

  @override
  String get videoEditorSocialStickerMention => 'ప్రస్తావన';

  @override
  String get videoEditorSocialStickerHashtag => 'హ్యాష్‌ట్యాగ్';

  @override
  String get videoEditorSocialStickerSoundCredit => 'ధ్వని';

  @override
  String get videoEditorSocialStickerMentionSample => 'మీపేరు';

  @override
  String get videoEditorSocialStickerHashtagSample => 'హ్యాష్‌ట్యాగ్';

  @override
  String get videoEditorSocialStickerChoosePerson => 'ఒకరిని ఎంచుకోండి';

  @override
  String get videoEditorSocialStickerMentionNote =>
      'మీ పోస్ట్‌లో వారి ప్రస్తావన ఉంటుంది, వారికి నోటిఫికేషన్ వస్తుంది.';

  @override
  String get videoEditorSocialStickerCrew => 'బృందం';

  @override
  String videoEditorSocialStickerCrewNames(String first, String second) {
    return '$first, $second';
  }

  @override
  String videoEditorSocialStickerCrewOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'మరో $count మంది',
      one: 'మరో $count వ్యక్తి',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'లక్ష్మి';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'రవి';

  @override
  String get videoEditorSocialStickerCrewAdd => 'ఎవరినైనా జోడించండి';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return '$nameను తీసివేయండి';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return '$name క్రమాన్ని మార్చడానికి లాగండి';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum => 'కనీసం ఇద్దరిని జోడించండి.';

  @override
  String get videoEditorSocialStickerCrewFull =>
      'ఒక స్టిక్కర్‌లో ఇంతకంటే ఎక్కువ మందిని జోడించలేరు.';

  @override
  String get videoEditorSocialStickerCrewNote =>
      'దీనిలోని అందరి ప్రస్తావన మీ పోస్ట్‌లో ఉంటుంది, అందరికీ నోటిఫికేషన్ వస్తుంది.';

  @override
  String get videoEditorSocialStickerHashtagHint => 'హ్యాష్‌ట్యాగ్ టైప్ చేయండి';

  @override
  String get videoEditorSocialStickerHashtagNote =>
      'మీ పోస్ట్ హ్యాష్‌ట్యాగ్‌లకు కూడా జోడించబడుతుంది.';

  @override
  String get videoEditorSocialStickerLyricHint =>
      'పాట సాహిత్యంలో ఒక లైన్ (ఐచ్ఛికం)';

  @override
  String get videoEditorSocialStickerLink => 'లింక్';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'వెబ్ చిరునామా';

  @override
  String get videoEditorSocialStickerLinkTitleHint => 'శీర్షిక (ఐచ్ఛికం)';

  @override
  String get videoEditorSocialStickerLinkNote =>
      'చిరునామా మీ పోస్ట్‌కు జోడించబడుతుంది.';

  @override
  String get videoEditorSocialStickerLinkInvalid =>
      'ఇది ఇంకా వెబ్ చిరునామా కాదు.';

  @override
  String get videoEditorSocialStickerPlaylist => 'ప్లేలిస్ట్';

  @override
  String get videoEditorSocialStickerPlaylistSample => 'నా వంటకాలన్నీ';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'శీర్షిక';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      'మీ పబ్లిక్ జాబితాలలో ఒకదాన్ని ఎంచుకోండి. వీక్షకులు స్టిక్కర్‌ను ట్యాప్ చేసి దాన్ని తెరుస్తారు.';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      'ఇంకా పబ్లిక్ జాబితాలు లేవు. మీ ప్రొఫైల్‌లో మీరు పబ్లిక్ చేసిన జాబితాలు ఇక్కడ కనిపిస్తాయి.';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      'వీక్షకులు ప్రైవేట్ జాబితాలను చూడలేరు. ఇక్కడ ఎంచుకోవడానికి మీ ప్రొఫైల్‌లో ఒకదాన్ని పబ్లిక్ చేయండి.';

  @override
  String get videoEditorSocialStickerChallenge => 'ఛాలెంజ్';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      'వీక్షకులు దాన్ని ట్యాప్ చేసి ఛాలెంజ్‌ను తెరిచి అందులో పాల్గొనవచ్చు.';

  @override
  String get videoEditorInteractiveStickersTitle => 'ఇంటరాక్టివ్';

  @override
  String get videoEditorSocialStickerCountdown => 'కౌంట్‌డౌన్';

  @override
  String get videoEditorSocialStickerCountdownSample => 'వేసవి';

  @override
  String get videoEditorSocialStickerCountdownTitleHint =>
      'మీరు దేనికి కౌంట్‌డౌన్ చేస్తున్నారు?';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      'వీక్షకులు మిగిలిన సమయాన్ని చూసి, రిమైండర్ పెట్టుకోవచ్చు.';

  @override
  String get videoEditorSocialStickerCountdownOver =>
      'ఆ సమయం గడిచిపోయింది. కొత్తది ఎంచుకోండి.';

  @override
  String get videoEditorSocialStickerRsvp => 'నేను వస్తాను';

  @override
  String get videoEditorSocialStickerRsvpSample => 'స్కేట్ సెషన్';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => 'ఏం జరుగుతోంది?';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      'వీక్షకులు తాము వస్తామని చెప్పవచ్చు, మొదలైనప్పుడు రిమైండర్ పొందవచ్చు.';

  @override
  String get videoEditorSocialStickerReply => 'ప్రత్యుత్తరం';

  @override
  String get videoEditorSocialStickerReplyNote =>
      'వీక్షకులు దాన్ని ట్యాప్ చేసి మీరు దేనికి ప్రత్యుత్తరం ఇస్తున్నారో చూస్తారు.';

  @override
  String get videoEditorSocialStickerPoll => 'పోల్';

  @override
  String get videoEditorSocialStickerQuiz => 'క్విజ్';

  @override
  String get videoEditorSocialStickerSlider => 'స్లయిడర్';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => 'ఏది?';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'అవును';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'కాదు';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion =>
      'Vine ప్రారంభమైన సంవత్సరం…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion =>
      'మీకు ఎంత ఆకలిగా ఉంది?';

  @override
  String get videoEditorSocialStickerPollQuestionHint => 'ఒక ప్రశ్న అడగండి';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return 'సమాధానం $number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return 'సమాధానం $number తీసివేయండి';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return 'సమాధానం $numberని సరైనదిగా గుర్తించండి';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => 'సమాధానం జోడించండి';

  @override
  String get videoEditorSocialStickerPollNote =>
      'వీక్షకులు ఓటు వేసిన తర్వాత ఫలితాలు చూస్తారు. ఓట్లు పబ్లిక్‌గా ఉంటాయి.';

  @override
  String get videoEditorSocialStickerQuizNote =>
      'సరైన సమాధానాన్ని టిక్ చేయండి. వీక్షకులు ఒకటి ఎంచుకున్న తర్వాత దాన్ని చూస్తారు.';

  @override
  String get videoEditorSocialStickerSliderNote =>
      'వీక్షకులు సమాధానం ఇవ్వడానికి ఎమోజీని లాగుతారు, సగటున అది ఎక్కడ ఆగిందో చూస్తారు.';

  @override
  String get videoEditorSocialStickerQuestion => 'ప్రశ్న';

  @override
  String get videoEditorSocialStickerAddYours => 'మీ వంతు';

  @override
  String get videoEditorSocialStickerReplies => 'ప్రత్యుత్తరాలు';

  @override
  String get videoEditorSocialStickerQuestionSample => 'నన్ను ఏదైనా అడగండి';

  @override
  String get videoEditorSocialStickerAddYoursSample =>
      'మీ డెస్క్ సెటప్ చూపించండి';

  @override
  String get videoEditorSocialStickerRepliesSample =>
      'వీడియోతో ప్రత్యుత్తరం ఇవ్వండి';

  @override
  String get videoEditorSocialStickerQuestionHint => 'మీ ప్రశ్న';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint =>
      'ప్రజలు ఏమి చూపించాలి?';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'హ్యాష్‌ట్యాగ్';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'శీర్షిక';

  @override
  String get videoEditorSocialStickerQuestionNote =>
      'సమాధానాలు మీకు ప్రైవేట్ సందేశాలుగా వస్తాయి.';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      'వీక్షకులు తమ సొంత వీడియోతో సమాధానం ఇస్తారు. ప్రతి సమాధానానికి ఈ హ్యాష్‌ట్యాగ్ వస్తుంది, అది మీ వీడియోకు లింక్ అవుతుంది.';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'ఈ వీడియోకు వీడియోతో ఎవరు ప్రత్యుత్తరం ఇచ్చారో చూపిస్తుంది. వీక్షకులు దాన్ని ట్యాప్ చేసి ప్రత్యుత్తరాలను చూస్తారు.';

  @override
  String get videoEditorSocialStickerAudienceTitle => 'ఎవరు సమాధానం ఇవ్వగలరు';

  @override
  String get videoEditorSocialStickerAudienceEveryone => 'అందరూ';

  @override
  String get videoEditorSocialStickerAudienceFollowing => 'స్నేహితులు';

  @override
  String get videoEditorSocialStickerAudienceCreator => 'నేను మాత్రమే';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'మీరు ఫాలో అయ్యేవారు మాత్రమే పాల్గొనగలరు. ఎవరైనా పాల్గొన్న తర్వాత మిగతా వారందరికీ స్టిక్కర్ కనిపిస్తుంది.';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'మీరు ఫాలో అయ్యేవారి వీడియో ప్రత్యుత్తరాలను మాత్రమే స్టిక్కర్ చూపిస్తుంది. వారిలో ఎవరైనా ప్రత్యుత్తరం ఇచ్చిన తర్వాత మిగతా వారందరికీ అది కనిపిస్తుంది.';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      'మీరు మాత్రమే పాల్గొనగలరు. మీరు పాల్గొనే వరకు ఇంకెవరికీ స్టిక్కర్ కనిపించదు.';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'మీ వీడియో ప్రత్యుత్తరాలను మాత్రమే స్టిక్కర్ చూపిస్తుంది. మీరు ప్రత్యుత్తరం ఇచ్చే వరకు ఇంకెవరికీ అది కనిపించదు.';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      'వీక్షకులు ట్యాప్ చేయగలిగేలా ఈ స్టిక్కర్ ఈ బాక్స్‌లోనే ఉంటుంది';

  @override
  String get videoEditorSocialStickerSoundNote => 'స్వరం';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'రికార్డ్';

  @override
  String get videoEditorSocialStickerSoundCassette => 'క్యాసెట్';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'ఈక్వలైజర్';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'ప్లేయర్';

  @override
  String get videoEditorInfoStickerTime => 'సమయం';

  @override
  String get videoEditorInfoStickerDate => 'తేదీ';

  @override
  String get videoEditorInfoStickerLocation => 'స్థలం';

  @override
  String get videoEditorInfoStickerWeather => 'వాతావరణం';

  @override
  String get videoEditorInfoStickerAltitude => 'ఎత్తు';

  @override
  String get videoEditorInfoStickerBattery => 'బ్యాటరీ';

  @override
  String get videoEditorInfoStickerStyleLight => 'లేత';

  @override
  String get videoEditorInfoStickerStyleDark => 'ముదురు';

  @override
  String get videoEditorInfoStickerStyleBrand => 'ఆకుపచ్చ';

  @override
  String get videoEditorInfoStickerStyleOutline => 'అవుట్‌లైన్';

  @override
  String get videoEditorInfoStickerStyleDigital => 'డిజిటల్';

  @override
  String get videoEditorInfoStickerStyleAnalog => 'అనలాగ్';

  @override
  String get videoEditorInfoStickerStyleGlass => 'గ్లాస్';

  @override
  String get videoEditorInfoStickerStyleHighlight => 'పసుపు';

  @override
  String get videoEditorInfoStickerStyleNeon => 'నియాన్';

  @override
  String get videoEditorInfoStickerStylePlain => 'సాదా';

  @override
  String get videoEditorInfoStickerChangePlace => 'స్థలం మార్చండి';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'ఈ పరికరంలో స్థల శోధన అందుబాటులో లేదు.';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return 'రికార్డింగ్ · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return 'ఇప్పుడు · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return 'ఈరోజు · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => 'రోజుల లెక్కింపు';

  @override
  String get videoEditorInfoStickerSun => 'సూర్యుడు';

  @override
  String get videoEditorInfoStickerMoon => 'చంద్రుడు';

  @override
  String get videoEditorInfoStickerRecTimer => 'REC టైమర్';

  @override
  String get videoEditorInfoStickerStyleFilm => 'ఫిల్మ్';

  @override
  String get videoEditorInfoStickerStyleCamcorder => 'కామ్‌కార్డర్';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return 'రోజు $day';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return '$totalలో రోజు $day';
  }

  @override
  String get videoEditorInfoStickerDayLabel => 'రోజు';

  @override
  String get videoEditorInfoStickerDayTotalLabel => 'మొత్తం రోజులు (ఐచ్ఛికం)';

  @override
  String get videoEditorInfoStickerSymbolPin => 'పిన్';

  @override
  String get videoEditorInfoStickerSymbolFlag => 'జెండా';

  @override
  String get videoEditorInfoStickerSymbolGlobe => 'గ్లోబ్';

  @override
  String get videoEditorInfoStickerSymbolMap => 'మ్యాప్';

  @override
  String get videoEditorInfoStickerMoonNew => 'అమావాస్య';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => 'పెరుగుతున్న నెలవంక';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => 'మొదటి పావు';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => 'పెరుగుతున్న చంద్రుడు';

  @override
  String get videoEditorInfoStickerMoonFull => 'పౌర్ణమి';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => 'తగ్గుతున్న చంద్రుడు';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => 'చివరి పావు';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => 'తగ్గుతున్న నెలవంక';

  @override
  String get videoEditorInfoStickerPlaceSearchHint =>
      'నగరం లేదా స్థలం కోసం వెతకండి';

  @override
  String get videoEditorInfoStickerPlaceNoResults => 'స్థలాలు ఏవీ కనుగొనబడలేదు';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      'స్థలాల కోసం వెతకడం సాధ్యం కాలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      'మీ వీడియోలో స్థలం పేరు మాత్రమే ఉంటుంది, మీ ఖచ్చితమైన స్థానం ఎప్పుడూ ఉండదు.';

  @override
  String get videoEditorInfoStickerLoading => 'లోడ్ అవుతోంది…';

  @override
  String get videoEditorInfoStickerLoadFailed =>
      'లోడ్ చేయడం సాధ్యం కాలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoEditorInfoStickerMetAttribution => 'డేటా: MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      'పాత వీడియోలకు వాతావరణ సమాచారం లేదు, కాబట్టి ఇది ఇప్పటి వాతావరణం.';

  @override
  String get videoEditorInfoStickerWeatherSunny => 'ఎండ';

  @override
  String get videoEditorInfoStickerWeatherClearNight => 'స్పష్టమైన రాత్రి';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy => 'పాక్షికంగా మేఘావృతం';

  @override
  String get videoEditorInfoStickerWeatherCloudy => 'మేఘావృతం';

  @override
  String get videoEditorInfoStickerWeatherFog => 'పొగమంచు';

  @override
  String get videoEditorInfoStickerWeatherRain => 'వర్షం';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'జల్లులు';

  @override
  String get videoEditorInfoStickerWeatherSnow => 'మంచు';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => 'ఉరుములతో వర్షం';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote =>
      'సమయాలు మీ ఫోన్ టైమ్ జోన్‌లో ఉన్నాయి.';

  @override
  String get videoEditorInfoStickerTemperatureLabel => 'ఉష్ణోగ్రత';

  @override
  String get videoEditorInfoStickerUnitLabel => 'యూనిట్';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'బ్యాటరీ స్థాయి';

  @override
  String get videoEditorInfoStickerAdd => 'స్టిక్కర్ జోడించండి';

  @override
  String get videoEditorSelectFontSemanticLabel => 'ఫాంట్‌ని ఎంచుకోండి';

  @override
  String get videoEditorFontUnknown => 'తెలియదు';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      'ప్లేహెడ్ విభజించడానికి ఎంచుకున్న క్లిప్‌లో ఉండాలి.';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => 'ట్రిమ్ ప్రారంభం';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => 'ట్రిమ్ ముగింపు';

  @override
  String get videoEditorTimelineTrimClipHint =>
      'క్లిప్ వ్యవధిని సర్దుబాటు చేయడానికి హ్యాండిల్‌లను లాగండి';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return 'డ్రాగింగ్ క్లిప్ $index';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return 'క్లిప్ $indexయొక్క $total, $durationసెకన్లు';
  }

  @override
  String get videoEditorTimelineClipReorderHint =>
      'మళ్లీ ఆర్డర్ చేయడానికి ఎక్కువసేపు నొక్కండి';

  @override
  String get videoEditorTimelineClipMoveLeft => 'ఎడమవైపుకు తరలించండి';

  @override
  String get videoEditorTimelineClipMoveRight => 'కుడివైపుకు తరలించండి';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'క్లిప్ \nయొక్క $index$total, ఎంచుకోబడింది';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'క్లిప్ \nయొక్క $index$total, ఎంచుకోబడలేదు';
  }

  @override
  String get videoEditorMultiSelectLabel => 'ఎంచుకోండి';

  @override
  String get videoEditorMultiSelectSemanticLabel => 'బహుళ క్లిప్‌లను ఎంచుకోండి';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel =>
      'క్లిప్‌లను ఎంచుకోవడం పూర్తయింది';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countక్లిప్‌లు ఎంచుకోబడ్డాయి',
      one: '1 క్లిప్ ఎంచుకోబడింది',
      zero: 'క్లిప్‌లు ఏవీ ఎంచుకోబడలేదు',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel =>
      'డ్రాయింగ్‌లను ఎంచుకోవడం పూర్తయింది';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel =>
      'ఎంచుకున్న డ్రాయింగ్‌లను తొలగించండి';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countడ్రాయింగ్‌లు ఎంచుకోబడ్డాయి',
      one: '1 డ్రాయింగ్ ఎంచుకోబడింది',
      zero: 'డ్రాయింగ్‌లు ఏవీ ఎంచుకోబడలేదు',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel =>
      'స్టిక్కర్లను ఎంచుకోవడం పూర్తయింది';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel =>
      'ఎంచుకున్న స్టిక్కర్లను తొలగించండి';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count స్టిక్కర్లు ఎంచుకోబడ్డాయి',
      one: '1 స్టిక్కర్ ఎంచుకోబడింది',
      zero: 'స్టిక్కర్లు ఏవీ ఎంచుకోబడలేదు',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      'ఎంచుకున్న స్టిక్కర్లను ఒక లేయర్‌గా కలపండి';

  @override
  String get videoEditorCopyStyleLabel => 'శైలిని కాపీ చేయండి';

  @override
  String get videoEditorPasteStyleLabel => 'శైలిని పేస్ట్ చేయండి';

  @override
  String get videoEditorCopyClipStyleSemanticLabel =>
      'ఈ క్లిప్ శైలిని కాపీ చేయండి';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel =>
      'ఈ లేయర్ శైలిని కాపీ చేయండి';

  @override
  String get videoEditorPasteClipStyleSemanticLabel =>
      'కాపీ చేసిన శైలిని ఈ క్లిప్‌పై పేస్ట్ చేయండి';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel =>
      'కాపీ చేసిన శైలిని ఈ లేయర్‌పై పేస్ట్ చేయండి';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'కాపీ చేసిన శైలిని ఎంచుకున్న క్లిప్‌లపై పేస్ట్ చేయండి';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'కాపీ చేసిన శైలిని ఎంచుకున్న లేయర్‌లపై పేస్ట్ చేయండి';

  @override
  String get videoEditorStyleCopied => 'శైలి కాపీ చేయబడింది';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count క్లిప్‌లపై రంగు మాస్క్‌ను పేస్ట్ చేయడం సాధ్యపడలేదు. మిగతా శైలి వర్తింపజేయబడింది.',
      one: '1 క్లిప్‌పై రంగు మాస్క్‌ను పేస్ట్ చేయడం సాధ్యపడలేదు. మిగతా శైలి వర్తింపజేయబడింది.',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count లేయర్‌లు ఎంచుకోబడ్డాయి',
      one: '1 లేయర్ ఎంచుకోబడింది',
      zero: 'లేయర్‌లు ఏవీ ఎంచుకోబడలేదు',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel =>
      'ఎంచుకున్న లేయర్‌లను తొలగించండి';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel =>
      'లేయర్‌లను ఎంచుకోవడం పూర్తయింది';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel =>
      'బహుళ లేయర్‌లను ఎంచుకోండి';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count స్టిక్కర్లు',
      one: '1 స్టిక్కర్',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => 'విలీనం';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel =>
      'ఎంచుకున్న క్లిప్‌లను విలీనం చేయండి';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel =>
      'ఎంచుకున్న క్లిప్‌లను తొలగించండి';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel =>
      'ఎంచుకున్న ఫ్రేమ్‌లను తొలగించండి';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel =>
      'ఎంచుకున్న ఫ్రేమ్‌లను రివర్స్ చేయండి';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel =>
      'ఎంచుకున్న ఫ్రేమ్‌లను నకిలీ చేయండి';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return 'మీ వీడియోకి కనీసం అవసరం ${seconds}s — మరికొన్ని ఫ్రేమ్‌లను క్యాప్చర్ చేయండి.';
  }

  @override
  String get videoEditorMergeProgressLabel =>
      'ఒక్క క్షణం, మేము మీ క్లిప్‌లను విలీనం చేస్తున్నాము';

  @override
  String get videoEditorMergeFailed =>
      'క్లిప్‌లను విలీనం చేయడం సాధ్యపడలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      'ఒక్క క్షణం, మేము మీ ఫోటోలను క్లిప్‌గా మారుస్తున్నాము';

  @override
  String get videoEditorLibraryImportFailed =>
      'ఆ ఫోటోలను క్లిప్‌గా మార్చడం సాధ్యపడలేదు. మీ టైమ్‌లైన్ మారలేదు.';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      'ఒక్క క్షణం, మేము మీ క్లిప్‌ను ఫోటోలుగా మారుస్తున్నాము';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'ఆ క్లిప్‌ను ఫోటోలుగా మార్చడం సాధ్యపడలేదు. మీ టైమ్‌లైన్ మారలేదు.';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      'ఆ ఫోటోలు కనిపించలేదు. మీ టైమ్‌లైన్ మారలేదు.';

  @override
  String get videoEditorTimelineLongPressToDragHint =>
      'లాగడానికి ఎక్కువసేపు నొక్కండి';

  @override
  String get videoEditorVideoTimelineSemanticLabel => 'వీడియో టైమ్‌లైన్';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '$minutesమీ $secondsసె';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName, ఎంచుకోబడింది';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel =>
      'రంగు ఎంపికను మూసివేయండి';

  @override
  String get videoEditorPickColorTitle => 'రంగును ఎంచుకోండి';

  @override
  String get videoEditorConfirmColorSemanticLabel => 'రంగును నిర్ధారించండి';

  @override
  String get videoEditorEyedropperSemanticLabel =>
      'వీడియో నుండి రంగును ఎంచుకోండి';

  @override
  String get videoEditorEyedropperHint => 'రంగును ఎంచుకోవడానికి తాకి లాగండి';

  @override
  String get videoEditorEyedropperCancelSemanticLabel => 'రంగు ఎంపికను ఆపండి';

  @override
  String get videoEditorHueSemanticLabel => 'రంగు';

  @override
  String get videoEditorLevelSemanticLabel => 'స్థాయి';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'బ్రష్ పరిమాణం';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel =>
      'యానిమేషన్ సెట్టింగ్‌లు';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'యానిమేషన్';

  @override
  String get videoEditorDrawFrameModeLabel => 'ఫ్రేమ్ తర్వాత ఫ్రేమ్ గీయండి';

  @override
  String get videoEditorDrawFrameModeDescription =>
      'ప్రతి డ్రాయింగ్ ఒక క్షణం కనిపిస్తుంది, ఆపై తదుపరిది దాని స్థానంలో వస్తుంది, ఫ్లిప్‌బుక్ లాగా.';

  @override
  String get videoEditorDrawFrameLengthLabel => 'ఫ్రేమ్ నిడివి';

  @override
  String get videoEditorDrawFrameLengthToEnd => 'చివరి వరకు';

  @override
  String get videoEditorDrawOnionSkinLabel => 'మునుపటి ఫ్రేమ్‌లను చూపండి';

  @override
  String get videoEditorDrawOnionSkinOff => 'ఆఫ్';

  @override
  String videoEditorDrawOptionSemanticLabel(String setting, String value) {
    return '$setting: $value';
  }

  @override
  String videoEditorDrawFrameIndicator(String current, String total) {
    return 'ఫ్రేమ్ $current/$total';
  }

  @override
  String videoEditorDrawFrameIndicatorSemanticLabel(
    String current,
    String total,
  ) {
    return '$totalలో ఫ్రేమ్ $current';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => 'మునుపటి ఫ్రేమ్';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => 'తదుపరి ఫ్రేమ్';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel =>
      'పోస్ట్ వివరాలను మూసివేయండి';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel =>
      'సహాయ డైలాగ్‌ను తీసివేయండి';

  @override
  String get videoMetadataGotItButton => 'అర్థమైంది!';

  @override
  String get videoMetadataLimitReachedWarning =>
      '64KB పరిమితిని చేరుకున్నారు. కొనసాగించడానికి కొంత కంటెంట్‌ని తీసివేయండి.';

  @override
  String get videoMetadataExpirationLabel => 'గడువు';

  @override
  String get videoMetadataSelectExpirationSemanticLabel =>
      'గడువు ముగింపు సమయాన్ని ఎంచుకోండి';

  @override
  String get videoMetadataScheduleLabel => 'పోస్ట్ సమయం';

  @override
  String get videoMetadataSelectScheduleSemanticLabel =>
      'పోస్ట్ సమయాన్ని ఎంచుకోండి';

  @override
  String get videoMetadataScheduleNow => 'ఇప్పుడు';

  @override
  String videoMetadataScheduleTonight(String time) {
    return 'ఈ రాత్రి $timeకి';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return 'రేపు $timeకి';
  }

  @override
  String get videoMetadataSchedulePickDateTime =>
      'తేదీ మరియు సమయాన్ని ఎంచుకోండి';

  @override
  String get videoMetadataSchedulePickerTitle => 'ఇది ఎప్పుడు వెళ్లాలి?';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'కనీసం $minutes నిమిషాలు ఇవ్వండి.',
      one: 'కనీసం $minutes నిమిషం ఇవ్వండి.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other:
          'అది $days రోజుల కంటే ఎక్కువ దూరంలో ఉంది. దగ్గరి సమయాన్ని ఎంచుకోండి.',
      one: 'అది $days రోజు కంటే ఎక్కువ దూరంలో ఉంది. దగ్గరి సమయాన్ని ఎంచుకోండి.',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => 'షెడ్యూల్ చేయండి';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'ఈ వీడియోను $timeకి షెడ్యూల్ చేస్తుంది';
  }

  @override
  String get videoAudienceLabel => 'ప్రేక్షకులు';

  @override
  String get videoAudienceEveryone => 'అందరూ';

  @override
  String get videoAudienceOnlyMe => 'నేను మాత్రమే';

  @override
  String get videoAudienceLocalHelp =>
      'ఈ పరికరంలో మాత్రమే డ్రాఫ్ట్‌లలో సేవ్ అవుతుంది. పోస్ట్ చేయడానికి అందరూ ఎంచుకోండి.';

  @override
  String get videoAudiencePrivateHelp =>
      'వీడియోను అప్‌లోడ్ చేస్తుంది, కానీ Divine‌లో మీరు మాత్రమే దాన్ని చూడగలరు. తర్వాత దాన్ని పబ్లిక్ చేయవచ్చు.';

  @override
  String get privateVideoUploaded =>
      'మీ వీడియో అప్‌లోడ్ అయింది, దాన్ని మీరు మాత్రమే చూడగలరు. మీ ప్రొఫైల్‌లో దానికి తాళం గుర్తు ఉంటుంది.';

  @override
  String get privateVideoHideTitle => 'ఈ వీడియోను ప్రైవేట్‌గా మార్చాలా?';

  @override
  String get privateVideoHideMessage =>
      'ఇది Divineలోని ఫీడ్‌లు, శోధన, మీ పబ్లిక్ ప్రొఫైల్ నుండి కనిపించకుండా పోతుంది. ఇష్టాలు, వ్యాఖ్యలు, లూప్‌లు అలాగే ఉంటాయి; మీరు దీన్ని మళ్లీ పబ్లిక్ చేస్తే తిరిగి వస్తాయి. Divine వెలుపల ఉన్న కాపీలు లేదా ఇతరులు సేవ్ చేసినవి ఆన్‌లైన్‌లో ఉండిపోవచ్చు.';

  @override
  String get privateVideoHideConfirm => 'ప్రైవేట్‌గా మార్చండి';

  @override
  String get privateVideoHidden =>
      'ఇప్పుడు Divineలో ఈ వీడియోను మీరు మాత్రమే చూడగలరు. మీ ప్రొఫైల్‌లో దీనిపై తాళం గుర్తు ఉంటుంది.';

  @override
  String get privateVideoHiddenLinkWorks =>
      'వీడియో ఇప్పుడు Divineలో దాచబడింది, కానీ నేరుగా ఉన్న లింక్‌తో దాని ఫైల్ ఇంకా తెరుచుకుంటుంది.';

  @override
  String get privateVideoFileOpenTitle => 'వీడియో ఫైల్ ఇంకా తెరిచే ఉంది';

  @override
  String get privateVideoFileOpenMessage =>
      'పోస్ట్ దాచబడింది, కానీ నేరుగా ఉన్న లింక్‌తో ఫైల్‌ను ఇంకా ప్లే చేయవచ్చు.';

  @override
  String get privateVideoNotFullyHiddenTitle =>
      'ఈ వీడియో పూర్తిగా దాచబడి ఉండకపోవచ్చు';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'ఇతరులు దీన్ని ఇంకా చూడగలగవచ్చు, లేదా నేరుగా ఉన్న లింక్‌తో దాని ఫైల్‌ను తెరవగలగవచ్చు. మళ్లీ ప్రయత్నించినా ఫలితం లేకపోతే, కొన్ని నిమిషాలు వేచి ఉండండి.';

  @override
  String get privateVideoChangeFailed =>
      'ఈ వీడియోను ఎవరు చూడగలరో మార్చలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get privateVideoLimitReached =>
      'మీరు ప్రైవేట్ వీడియోల పరిమితికి చేరుకున్నారు. ముందుగా ఒకదాన్ని పబ్లిక్ చేయండి.';

  @override
  String get privateVideoNotOnDivine =>
      'ఈ వీడియో Divineలో లేదు, కాబట్టి దాచడం కుదరదు. మీరు దీన్ని ఇప్పుడే పోస్ట్ చేసి ఉంటే, కొన్ని నిమిషాల తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get privateVideoShowTitle => 'ఈ వీడియోను పబ్లిక్ చేయాలా?';

  @override
  String get privateVideoShowMessage =>
      'ఇష్టాలు, వ్యాఖ్యలు, లూప్‌లతో సహా అందరూ దీన్ని మళ్లీ చూడగలరు. అన్ని చోట్లా కనిపించడానికి 10 నిమిషాల వరకు పట్టవచ్చు.';

  @override
  String get privateVideoPostMessage =>
      'ఇది ఇప్పుడు పోస్ట్ అవుతుంది, అందరూ దీన్ని చూడగలరు.';

  @override
  String get privateVideoShowConfirm => 'పబ్లిక్ చేయండి';

  @override
  String get privateVideoPublicAgain =>
      'మీ వీడియో మళ్లీ పబ్లిక్ అయింది. అన్ని చోట్లా కనిపించడానికి 10 నిమిషాల వరకు పట్టవచ్చు.';

  @override
  String get privateVideoNotice => 'Divineలో ఈ వీడియోను మీరు మాత్రమే చూడగలరు.';

  @override
  String get privateVideoNotFound => 'ఇది మీ ప్రైవేట్ వీడియోలలో ఒకటి కాదు.';

  @override
  String get profilePrivateLabel => 'ప్రైవేట్';

  @override
  String get profilePrivateLoadFailed =>
      'మీ ప్రైవేట్ వీడియోలను లోడ్ చేయలేకపోయాం';

  @override
  String get videoMetadataTitleLabel => 'శీర్షిక';

  @override
  String get videoMetadataDescriptionLabel => 'వివరణ';

  @override
  String get videoMetadataTagsLabel => 'ట్యాగ్‌లు';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return 'ట్యాగ్‌ని తొలగించండి $tag';
  }

  @override
  String get videoMetadataContentWarningLabel => 'కంటెంట్ హెచ్చరికను జోడించండి';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel =>
      'కంటెంట్ హెచ్చరికలను ఎంచుకోండి';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'వర్తించే అన్నింటినీ ఎంచుకోండి';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'ఆన్‌లోనే ఉంటుంది: మీ వీడియోలో మెరిసే ఎఫెక్ట్ ఉంది';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'ఆన్‌లోనే ఉంటుంది: మీ వీడియో వేగంగా మెరుస్తోంది';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      'మీ వీడియోలో మెరిసే లైట్లు ఉన్నాయో తనిఖీ చేస్తోంది…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'ఆన్‌లోనే ఉంటుంది: మీ వీడియోలో మెరిసే లైట్లను తనిఖీ చేయడం సాధ్యం కాలేదు';

  @override
  String get videoMetadataFlashingNoticeTitle =>
      'మేము ఫ్లాషింగ్ లైట్ల హెచ్చరికను జోడించాము';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'మెరిసే కాంతికి సున్నితంగా ఉండే వారిని ప్రభావితం చేసేంత వేగంగా మీ వీడియో మెరుస్తోంది.';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      'ఇతరులను ఈ వీడియో ఆడియోను సేవ్ చేసి, మళ్లీ ఉపయోగించనివ్వండి.';

  @override
  String get videoMetadataVideoReuseTitle =>
      'ఈ వీడియోను ఉపయోగించడానికి ఇతరులను అనుమతించండి';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      'వారు దీన్ని తమ క్లిప్‌లకు జోడించి పోస్ట్ చేయవచ్చు, మీకు క్రెడిట్ ఇస్తారు.';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'ఈ ధ్వని లైసెన్స్ మళ్లీ ఉపయోగించడాన్ని అనుమతించదు.';

  @override
  String get publishAudioReuseDegradedWarning =>
      'మీ వీడియో ముగిసింది, కానీ ధ్వని ప్రచురించబడలేదు. భాగస్వామ్యం చేయడానికి వీడియోను సవరించండి.';

  @override
  String get videoMetadataCollaboratorsLabel => 'సహకారులను జోడించండి';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel =>
      'సహకారిని ఆహ్వానించండి';

  @override
  String get videoMetadataMutualFollowersSearchText => 'పరస్పర అనుచరులు';

  @override
  String get videoMetadataInspiredByLabel => 'ప్రేరణతో జోడించండి';

  @override
  String get videoMetadataSetInspiredBySemanticLabel =>
      'ప్రేరణతో సెట్ చేయబడింది';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'ఈ సృష్టికర్తను సూచించడం సాధ్యం కాదు.';

  @override
  String get videoMetadataPostDetailsTitle => 'పోస్ట్ వివరాలు';

  @override
  String get videoMetadataSavedToLibrarySnackbar => 'లైబ్రరీకి సేవ్ చేయబడింది';

  @override
  String get videoMetadataFailedToSaveSnackbar => 'సేవ్ చేయడంలో విఫలమైంది';

  @override
  String get videoMetadataGoToLibraryButton => 'లైబ్రరీకి వెళ్లండి';

  @override
  String get videoMetadataSaveForLaterSemanticLabel =>
      'తర్వాత బటన్ కోసం సేవ్ చేయండి';

  @override
  String get videoMetadataSavingVideoHint => 'వీడియోను సేవ్ చేస్తోంది...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return 'వీడియోని డ్రాఫ్ట్‌లకు సేవ్ చేయండి మరియు $destination';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return 'వీడియోని డ్రాఫ్ట్‌లకు సేవ్ చేయండి. ఇంకా రెండర్ చేయబడిన వీడియో లేదు, కాబట్టి దీనికి కాపీ జోడించబడలేదు $destination.';
  }

  @override
  String get videoMetadataSaveForLaterButton => 'తర్వాత కోసం సేవ్ చేయండి';

  @override
  String get videoMetadataPostSemanticLabel => 'పోస్ట్ బటన్';

  @override
  String get videoMetadataPublishVideoHint => 'ఫీడ్ కోసం వీడియోను ప్రచురించండి';

  @override
  String get videoMetadataPostingVideoHint => 'మీ వీడియోను సిద్ధం చేస్తున్నాం';

  @override
  String get videoMetadataShareReplyToFeedTitle =>
      'నా ఫీడ్‌కి కూడా భాగస్వామ్యం చేయండి';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'ఆఫ్ ఈ వీడియోను వ్యాఖ్య థ్రెడ్‌లో మాత్రమే ఉంచుతుంది.';

  @override
  String get videoMetadataFormNotReadyHint =>
      'ఎనేబుల్ చేయడానికి ఫారమ్‌ను పూరించండి';

  @override
  String get videoMetadataPostButton => 'పోస్ట్';

  @override
  String get videoMetadataOpenPreviewSemanticLabel =>
      'పోస్ట్ ప్రివ్యూ స్క్రీన్‌ను తెరవండి';

  @override
  String get videoMetadataShareTitle => 'భాగస్వామ్యం చేయండి';

  @override
  String get videoMetadataVideoDetailsSubtitle => 'వీడియో వివరాలు';

  @override
  String get videoMetadataClassicDoneButton => 'పూర్తయింది';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => 'ప్రివ్యూని ప్లే చేయండి';

  @override
  String get videoMetadataPausePreviewSemanticLabel => 'ప్రివ్యూను పాజ్ చేయండి';

  @override
  String get videoMetadataClosePreviewSemanticLabel =>
      'వీడియో ప్రివ్యూను మూసివేయండి';

  @override
  String get videoMetadataRemoveSemanticLabel => 'తీసివేయి';

  @override
  String get fullscreenFeedRemovedMessage => 'వీడియో తీసివేయబడింది';

  @override
  String get fullscreenFeedEmptyMessage => 'ఇక్కడ ఆడటానికి ఏదీ లేదు';

  @override
  String get settingsBadgesTitle => 'బ్యాడ్జ్‌లు';

  @override
  String get settingsBadgesSubtitle =>
      'అవార్డులను అంగీకరించండి మరియు జారీ చేయబడిన బ్యాడ్జ్ స్థితిని తనిఖీ చేయండి.';

  @override
  String get badgesTitle => 'బ్యాడ్జ్‌లు';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'కమ్యూనిటీని ఫాలో అవ్వండి';

  @override
  String get badgeSubscribedAction => 'కమ్యూనిటీని ఫాలో అవుతున్నారు';

  @override
  String get badgeAcceptedHoldersTitle => 'ఈ కమ్యూనిటీలోని వ్యక్తులు';

  @override
  String get badgeSubscriptionLoadError =>
      'మీ బ్యాడ్జ్ సబ్‌స్క్రిప్షన్‌లను లోడ్ చేయలేకపోయాము. మళ్లీ ప్రయత్నించండి.';

  @override
  String get badgesLoadError => 'బ్యాడ్జ్‌లను లోడ్ చేయడం సాధ్యపడలేదు';

  @override
  String get badgesUpdateError => 'బ్యాడ్జ్‌ని అప్‌డేట్ చేయడం సాధ్యపడలేదు';

  @override
  String get badgesAwardedEmptyTitle => 'ఇంకా బ్యాడ్జ్ అవార్డులు లేవు';

  @override
  String get badgesAwardedEmptySubtitle =>
      'ఎవరైనా మీకు Nostr బ్యాడ్జ్‌ని ప్రదానం చేసినప్పుడు, అది ఇక్కడ ల్యాండ్ అవుతుంది.';

  @override
  String get badgesStatusAccepted => 'ఆమోదించబడింది';

  @override
  String get badgesStatusNotAccepted => 'ఆమోదించబడలేదు';

  @override
  String get badgesActionRemove => 'తీసివేయి';

  @override
  String get badgesActionAccept => 'అంగీకరించండి';

  @override
  String get badgesActionReject => 'తిరస్కరించండి';

  @override
  String get badgesIssuedEmptyTitle => 'ఇంకా జారీ చేయబడిన బ్యాడ్జ్‌లు లేవు';

  @override
  String get badgesIssuedEmptySubtitle =>
      'మీరు జారీ చేసే బ్యాడ్జ్‌లు ఇక్కడ అంగీకార స్థితిని చూపుతాయి.';

  @override
  String get badgesIssuedNoRecipients =>
      'ఈ అవార్డు కోసం గ్రహీతలు ఎవరూ కనుగొనబడలేదు.';

  @override
  String get badgesRecipientAcceptedStatus => 'గ్రహీత ద్వారా ఆమోదించబడింది';

  @override
  String get badgesRecipientWaitingStatus => 'గ్రహీత కోసం వేచి ఉంది';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'దాచబడింది ($count)',
      one: 'దాచబడింది (1)',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => 'పునరుద్ధరించండి';

  @override
  String get badgesHiddenSnackbar => 'బ్యాడ్జ్ దాచబడింది';

  @override
  String get badgesHiddenSnackbarUndo => 'అన్డు';

  @override
  String get badgesTabAwarded => 'ప్రదానం చేయబడింది';

  @override
  String get badgesTabCreated => 'సృష్టించబడింది';

  @override
  String get badgesTabIssued => 'జారీ చేయబడింది';

  @override
  String get badgesCreateAction => 'కొత్త బ్యాడ్జ్';

  @override
  String get badgesCreatedEmptyTitle => 'ఇంకా బ్యాడ్జ్‌లు రూపొందించబడలేదు';

  @override
  String get badgesCreatedEmptySubtitle =>
      'ఒకదాన్ని తయారు చేసి, దాన్ని సంపాదించిన వారికి అందజేయండి.';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'వీరికి ప్రదానం చేయబడింది $countవ్యక్తులు',
      one: '1 వ్యక్తికి అందించబడింది',
      zero: 'ఇంకా ప్రదానం చేయలేదు',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'కొత్త బ్యాడ్జ్';

  @override
  String get badgeEditorEditTitle => 'బ్యాడ్జ్‌ని సవరించండి';

  @override
  String get badgeEditorNameLabel => 'పేరు';

  @override
  String get badgeEditorNameHint => 'సీన్ స్టీలర్';

  @override
  String get badgeEditorIdentifierLabel => 'ఐడెంటిఫైయర్';

  @override
  String get badgeEditorIdentifierHelp =>
      'బ్యాడ్జ్ చిరునామాలో భాగం, కాబట్టి బ్యాడ్జ్ ఉనికిలో ఉన్న తర్వాత అది అలాగే ఉంటుంది.';

  @override
  String get badgeEditorIdentifierTaken =>
      'మీరు ఇప్పటికే ఈ ఐడెంటిఫైయర్‌తో బ్యాడ్జ్‌ని కలిగి ఉన్నారు. బదులుగా దాన్ని సవరించండి - ఇక్కడ ప్రచురించడం దానిని భర్తీ చేస్తుంది.';

  @override
  String get badgeEditorIdentifierRequired =>
      'ప్రతి బ్యాడ్జ్‌కు ఐడెంటిఫైయర్ అవసరం — పేరు దాన్ని పూరించకపోతే ఒకటి టైప్ చేయండి.';

  @override
  String get badgeEditorDescriptionLabel => 'వివరణ';

  @override
  String get badgeEditorDescriptionHint =>
      'ఒకే లూప్‌తో స్క్రోల్‌ను దొంగిలించే వారికి.';

  @override
  String get badgeEditorArtworkLabel => 'కళాకృతి';

  @override
  String get badgeEditorArtworkAdd => 'కళాకృతిని జోడించండి';

  @override
  String get badgeEditorArtworkReplace => 'భర్తీ చేయండి';

  @override
  String get badgeEditorArtworkError =>
      'ఆ చిత్రాన్ని అప్‌లోడ్ చేయడం సాధ్యపడలేదు';

  @override
  String get badgeEditorArtworkRequired =>
      'ప్రతి బ్యాడ్జ్‌కి ఆర్ట్‌వర్క్ అవసరం.';

  @override
  String get badgeEditorArtworkRemove => 'కళాకృతిని తీసివేయండి';

  @override
  String get badgeEditorArtworkSheetTitle => 'బ్యాడ్జ్ ఆర్ట్‌వర్క్';

  @override
  String get badgeDetailDeleteAction => 'బ్యాడ్జ్‌ని తొలగించండి';

  @override
  String get badgeDetailDeleteTitle => 'ఈ బ్యాడ్జ్‌ని తొలగించాలా?';

  @override
  String get badgeDetailDeleteBody =>
      'ఇది బ్యాడ్జ్‌ను మరియు దాని కోసం మీరు అందజేసే ప్రతి అవార్డును వదలమని రిలేలను అడుగుతుంది. రిలేలు తిరస్కరించవచ్చు మరియు దానిని పిన్ చేసిన ఎవరైనా దానిని తీసివేసే వరకు వారి ప్రొఫైల్‌లో ఉంచుతారు.';

  @override
  String get badgeDetailDeleteConfirm => 'తొలగించు';

  @override
  String get badgeEditorSaveAction => 'బ్యాడ్జ్‌ని ప్రచురించండి';

  @override
  String get badgeEditorSaveError => 'బ్యాడ్జ్‌ని ప్రచురించడం సాధ్యపడలేదు';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays స్పందించలేదు, కాబట్టి ప్రచురిస్తే మాకు కనిపించని బ్యాడ్జ్ భర్తీ చేయబడవచ్చు. ఏదీ ప్రచురించబడలేదు. మళ్లీ ప్రయత్నించండి లేదా ఆ రిలేలను తీసివేయండి.',
      one:
          '$relays స్పందించలేదు, కాబట్టి ప్రచురిస్తే మాకు కనిపించని బ్యాడ్జ్ భర్తీ చేయబడవచ్చు. ఏదీ ప్రచురించబడలేదు. మళ్లీ ప్రయత్నించండి లేదా ఆ రిలేని తీసివేయండి.',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'Divine రిలే స్పందించలేదు, కాబట్టి ప్రచురిస్తే మాకు కనిపించని బ్యాడ్జ్ భర్తీ చేయబడవచ్చు. ఏదీ ప్రచురించబడలేదు. కాసేపటి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get badgeEditorRelaysUnreachable =>
      'మీ రిలేలలో దేనినీ చేరుకోలేకపోయాం, కాబట్టి ఏదీ ప్రచురించబడలేదు. మీ కనెక్షన్‌ని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get badgeEditorDefinitionMissing =>
      'ఈ బ్యాడ్జ్ ఇకపై మీ రిలేలలో లేదు, కాబట్టి నవీకరించడానికి ఏమీ లేదు. ఇది మరొక యాప్‌లో తొలగించబడి ఉండవచ్చు.';

  @override
  String get relaysManageAction => 'రిలేలను నిర్వహించండి';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays స్పందించలేదు, కాబట్టి ఏమీ మార్చబడలేదు. మళ్లీ ప్రయత్నించండి లేదా ఆ రిలేలను తీసివేయండి.',
      one:
          '$relays స్పందించలేదు, కాబట్టి ఏమీ మార్చబడలేదు. మళ్లీ ప్రయత్నించండి లేదా ఆ రిలేని తీసివేయండి.',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'Divine రిలే స్పందించలేదు, కాబట్టి ఏమీ మార్చబడలేదు. కాసేపటి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get relaysUnreachableNothingChanged =>
      'మీ రిలేలలో దేనినీ చేరుకోలేకపోయాం, కాబట్టి ఏమీ మార్చబడలేదు. మీ కనెక్షన్‌ని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get badgeEditorLoadError => 'ఈ బ్యాడ్జ్‌ని లోడ్ చేయడం సాధ్యపడలేదు';

  @override
  String get badgeDetailTitle => 'బ్యాడ్జ్';

  @override
  String get badgeDetailMadeBy => 'ద్వారా తయారు చేయబడింది';

  @override
  String get badgeDetailWatchSeriesAction => 'ముఖ్యమైన క్షణాల సిరీస్ చూడండి';

  @override
  String get badgeDetailRecipientsTitle => 'వీరికి ప్రదానం చేయబడింది';

  @override
  String get badgeDetailNoRecipients => 'దీన్ని ఇంకా ఎవరూ కలిగి లేరు.';

  @override
  String get badgeDetailAwardAction => 'ఈ బ్యాడ్జ్‌ని ప్రదానం చేయండి';

  @override
  String get badgeDetailEditAction => 'బ్యాడ్జ్‌ని సవరించండి';

  @override
  String get badgeDetailShareAction => 'భాగస్వామ్యం చేయండి';

  @override
  String badgeDetailShareMessage(String link) {
    return 'Divineలో ఈ బ్యాడ్జ్‌ని చూడండి: $link';
  }

  @override
  String get badgeDetailRevokeAction => 'బ్యాడ్జ్‌ని వెనక్కి తీసుకోండి';

  @override
  String get badgeDetailRevokeTitle => 'ఈ బ్యాడ్జ్‌ని వెనక్కి తీసుకోవాలా?';

  @override
  String get badgeDetailRevokeBody =>
      'ఇది మీరు ఈ వ్యక్తికి ఇచ్చిన అవార్డును వదలమని రిలేలను అడుగుతుంది. రిలేలు తిరస్కరించవచ్చు మరియు వారు ఇప్పటికే బ్యాడ్జ్‌ని పిన్ చేసి ఉంటే, వారు దానిని తీసివేసే వరకు అది వారి ప్రొఫైల్‌లో ఉంటుంది. ఎలాగైనా, వారికి చెప్పలేదు.';

  @override
  String get badgeDetailRevokeSelfBody =>
      'ఇది మీకు మీరే ఇచ్చిన అవార్డును వదలమని రిలేలను అడుగుతుంది మరియు మీ ప్రొఫైల్ నుండి బ్యాడ్జ్‌ను తీసివేస్తుంది. రిలేలు తొలగింపును నిరాకరిస్తే, ఏమీ మారదు.';

  @override
  String get badgeDetailRevokeConfirm => 'దాన్ని వెనక్కి తీసుకోండి';

  @override
  String get badgeDetailRevokeSuccess => 'బ్యాడ్జ్ తిరిగి తీసుకోబడింది';

  @override
  String get badgeDetailBlockClaimantsAction =>
      'బ్యాడ్జ్ హక్కుదారులను బ్లాక్ చేయండి';

  @override
  String get badgeDetailBlockClaimantsTitle =>
      'బ్యాడ్జ్ హక్కుదారులను బ్లాక్ చేయండి';

  @override
  String get badgeDetailBlockClaimantsLoadError =>
      'ఈ బ్యాడ్జ్ కోసం హక్కుదారులను లోడ్ చేయడం సాధ్యపడలేదు';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle =>
      'ప్రస్తుతం ఈ బ్యాడ్జ్‌ని ఎవరూ క్లెయిమ్ చేయలేదు';

  @override
  String get badgeDetailBlockClaimantsEmptyBody =>
      'మేము బ్లాక్ చేయడానికి ప్రస్తుత హక్కుదారులెవరూ కనుగొనలేదు.';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'బ్లాక్ $countహక్కుదారులు?',
      one: 'బ్లాక్ 1 హక్కుదారు?',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'ఇది బ్లాక్ చేస్తుంది $countఖాతాలు ప్రస్తుతం ఈ బ్యాడ్జ్‌ను క్లెయిమ్ చేస్తున్నాయి. వారి పోస్ట్‌లు మీ ఫీడ్‌లను వదిలివేస్తాయి మరియు వారికి తెలియజేయబడదు.',
      one: 'ఇది ప్రస్తుతం ఈ బ్యాడ్జ్‌ను క్లెయిమ్ చేస్తున్న ఖాతాను బ్లాక్ చేస్తుంది. వారి పోస్ట్‌లు మీ ఫీడ్‌లను వదిలివేస్తాయి మరియు వారికి తెలియజేయబడదు.',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'బ్లాక్ $countఖాతాలు',
      one: '1 ఖాతాను బ్లాక్ చేయండి',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle =>
      'ఇకపై బ్యాడ్జ్‌ను క్లెయిమ్ చేసేవారిని బ్లాక్ చేయండి';

  @override
  String get badgeAutoBlockHelp =>
      'మీరు తిరిగి వచ్చినప్పుడు ఈ పరికరం కొత్తగా బ్యాడ్జ్‌ను క్లెయిమ్ చేసిన వారిని తనిఖీ చేస్తుంది. బ్లాక్‌లు పరికరాల మధ్య సమకాలీకరించబడతాయి. భద్రతలో దీన్ని ఆపినా ప్రస్తుత బ్లాక్‌లు కొనసాగుతాయి.';

  @override
  String get badgeAutoBlockEnabled =>
      'ఈ బ్యాడ్జ్‌కు ఆటోమేటిక్ బ్లాకింగ్ ఆన్ అయింది.';

  @override
  String get badgeDetailBlockClaimantsSuccess =>
      'బ్యాడ్జ్ హక్కుదారులు బ్లాక్ చేయబడ్డారు';

  @override
  String get badgeDetailBlockClaimantsFailure =>
      'బ్యాడ్జ్ హక్కుదారులను బ్లాక్ చేయడం సాధ్యపడలేదు';

  @override
  String get badgeDetailLoadError => 'ఈ బ్యాడ్జ్‌ని లోడ్ చేయడం సాధ్యపడలేదు';

  @override
  String get badgeDetailMissing =>
      'మేము ఈ బ్యాడ్జ్‌ని ఏ రిలేలో కనుగొనలేకపోయాము.';

  @override
  String get badgeDetailActionError => 'అది జరగలేదు';

  @override
  String get badgeAwardTitle => 'అవార్డు బ్యాడ్జ్';

  @override
  String get badgeAwardPickAction => 'వ్యక్తులను ఎంచుకోండి';

  @override
  String get badgeAwardManualLabel => 'లేదా కీలను అతికించండి';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => 'కనీసం ఒక వ్యక్తిని ఎంచుకోండి.';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'అవార్డు $countవ్యక్తులు',
      one: 'అవార్డు 1 వ్యక్తికి',
      zero: 'అవార్డు బ్యాడ్జ్',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => 'ఇవ్వండి';

  @override
  String get badgeAwardToProfileAwarded => 'ఇచ్చారు';

  @override
  String get badgeAwardToProfileSuccess => 'బ్యాడ్జ్ ఇవ్వబడింది';

  @override
  String get profileBadgeAwardedBy => 'ద్వారా ప్రదానం చేయబడింది';

  @override
  String get profileBadgeRecipients => 'గ్రహీతలు';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '+$countమరిన్ని';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return '$nameబ్యాడ్జ్';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => 'బ్యాడ్జ్';

  @override
  String get profileBadgeFooterBody =>
      'బ్యాడ్జ్‌లు Nostrలో ఎవరైనా పొందగలిగే చిన్న అవార్డులు. స్నేహితుడికి, సృష్టికర్తకు లేదా మీ రోజును సృష్టించిన వారికి ఒకదాన్ని అందించండి.';

  @override
  String get profileBadgeFooterLink => 'మీ స్వంత బ్యాడ్జ్‌ని తయారు చేసుకోండి';

  @override
  String get minorAccountReviewWelcomePageTitle => 'ఫ్యామిలీ గైడ్';

  @override
  String get minorAccountReviewWelcomeTitle => 'ఇంకా 16 కాదా? అది సరే.';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle => 'మాకు మరో అడుగు అవసరం';

  @override
  String get minorAccountReviewModerationBody =>
      'ఈ ఖాతాను నిశితంగా పరిశీలించాల్సిందిగా మేము కోరాము, ఎందుకంటే ఇది 16 ఏళ్లలోపు వారికి చెందినది కావచ్చు. ఈ విధానం తదుపరి దశలను ప్రైవేట్‌గా ఉంచుతుంది మరియు మీ వయస్సుకి సరైన మార్గాన్ని చూపుతుంది.';

  @override
  String get minorAccountReviewRulesTitle => 'నియమాలు ప్రతిచోటా ఒకేలా ఉండవు';

  @override
  String get minorAccountReviewRulesBody =>
      'వివిధ దేశాలు మరియు ప్రాంతాలు టీనేజ్ సోషల్ మీడియా వినియోగాన్ని విభిన్నంగా చూస్తాయి. అందుకే మేము కుటుంబాలు నెమ్మదించమని, వాస్తవాలను తనిఖీ చేసి, కలిసి తదుపరి దశను ఎంచుకోమని అడుగుతున్నాము.';

  @override
  String get minorAccountReviewApproachTitle =>
      'Divine దాని గురించి ఎలా ఆలోచిస్తుంది';

  @override
  String get minorAccountReviewApproachBody =>
      'ఆరోగ్యకరమైన సాంకేతిక అలవాట్లు పిల్లలపై గూఢచర్యం చేయడం లేదా తల్లిదండ్రులను హాల్ మానిటర్‌లుగా మార్చడం ద్వారా కాకుండా మెరుగైన విషయాల వైపు దృష్టిని పాజ్ చేయడం, ప్రతిబింబించడం మరియు మళ్లించడం ద్వారా వస్తాయని మేము భావిస్తున్నాము. పరిశోధన కూడా దానిని సమర్థిస్తుంది.';

  @override
  String get minorAccountReviewLearnMoreTitle => 'కుటుంబాల కోసం మరిన్ని';

  @override
  String get minorAccountReviewKidsPolicyCta => 'Divine పిల్లల పాలసీని చదవండి';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      'యువత సోషల్ మీడియాను మరింత సురక్షితంగా ఉపయోగించడం కోసం ఆచరణాత్మక చిట్కాలు, సంభాషణ సాధనాలు మరియు వనరుల కోసం Divine ఫ్యామిలీ గైడ్‌ని సందర్శించండి.';

  @override
  String get minorAccountReviewFamilyResourcesCta =>
      'కుటుంబ గైడ్‌లు మరియు చిట్కాలను పొందండి';

  @override
  String get minorAccountReviewFooter =>
      'మీకు 16 ఏళ్లు లేదా అంతకంటే ఎక్కువ వయస్సు ఉండి, పొరపాటున ఇక్కడకు పంపబడితే, Divine మద్దతును సంప్రదించండి, తద్వారా నిజమైన వ్యక్తి దీన్ని సమీక్షించవచ్చు.';

  @override
  String get minorAccountReviewTitle => 'ఖాతా సమీక్ష';

  @override
  String get minorAccountReviewCheckingStatusTitle =>
      'ఖాతా స్థితిని తనిఖీ చేస్తోంది...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'దయచేసి మేము ఈ ఖాతా యొక్క ప్రస్తుత సమీక్ష స్థితిని నిర్ధారించే వరకు వేచి ఉండండి.';

  @override
  String get minorAccountReviewDefaultTitle => 'ఖాతా సమీక్ష అవసరం';

  @override
  String get minorAccountReviewDefaultBody =>
      'సాధారణంగా Divineని ఉపయోగించే ముందు మేము ఈ ఖాతాను సమీక్షించాలి.';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'కేసు ID: $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'కేసు ID';

  @override
  String get minorAccountReviewRestrictionsTitle =>
      'ప్రస్తుతం ఏమి పరిమితం చేయబడింది';

  @override
  String get minorAccountReviewRestrictionPosting =>
      'పోస్టింగ్ మరియు పబ్లిషింగ్ పాజ్ చేయబడ్డాయి';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'వ్యాఖ్యలు, ఇష్టాలు, రీపోస్ట్‌లు మరియు ఫాలోలు పాజ్ చేయబడ్డాయి';

  @override
  String get minorAccountReviewRestrictionMessaging =>
      'సాధారణ సందేశాలను ప్రారంభించడం లేదా వాటికి ప్రత్యుత్తరం ఇవ్వడం పాజ్ చేయబడింది';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'మద్దతు మరియు మీ మోడరేషన్ సందేశం అందుబాటులో ఉన్నాయి';

  @override
  String get minorAccountReviewContentTitle => 'మీ వీడియోలకు ఏమి జరుగుతుంది';

  @override
  String get minorAccountReviewContentBody =>
      'ఈ సమీక్ష తెరిచి ఉన్నప్పుడు మీ వీడియోలు దాచబడతాయి. మీ ఖాతా క్లియర్ చేయబడితే, వారు తిరిగి వస్తారు. ప్రతిస్పందన లేకుండా సమీక్ష మూసివేయబడితే, మీ ఖాతా మూసివేయబడుతుంది మరియు మీ వీడియోలు తొలగించబడతాయి.';

  @override
  String get minorAccountReviewContentReviewBody =>
      'We\'ve hidden your videos while this review is open. If your account is cleared, they come back.';

  @override
  String get minorAccountReviewResponseClockRunningTitle =>
      'ప్రతిస్పందించడానికి సమయం';

  @override
  String minorAccountReviewResponseClockRunningDays(int days, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$daysరోజులు',
      one: '1 రోజు',
    );
    return '$_temp0ప్రతిస్పందించడానికి మిగిలి ఉంది. గడువు: $date.';
  }

  @override
  String minorAccountReviewResponseClockRunningHours(int hours, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hoursగంటలు\nప్రతిస్పందించడానికి ',
      one: '1 గంట',
    );
    return '$_temp0మిగిలి ఉంది. గడువు: $date.';
  }

  @override
  String get minorAccountReviewResponseClockPausedTitle =>
      'ప్రతిస్పందన గడియారం పాజ్ చేయబడింది';

  @override
  String minorAccountReviewResponseClockPausedBody(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$daysరోజులు',
      one: '1 రోజు',
    );
    return 'ప్రతిస్పందన గడియారం పాజ్ చేయబడింది. గురించి $_temp0పునఃప్రారంభించినప్పుడు అలాగే ఉంటుంది.';
  }

  @override
  String get minorAccountReviewResponseClockExpiredTitle =>
      'ప్రతిస్పందన గడువు ముగిసింది';

  @override
  String get minorAccountReviewResponseClockExpiredBody =>
      'The response deadline has passed. Contact support if you need help.';

  @override
  String get minorAccountReviewResponseClockUnavailableTitle =>
      'గడువు అందుబాటులో లేదు';

  @override
  String get minorAccountReviewResponseClockUnavailableBody =>
      'We can\'t show your response deadline right now. Contact support if you need help.';

  @override
  String get minorAccountReviewAppealUnder13Body =>
      'Your parent or guardian can email support and tell us what happened. We may take another look, but we can’t promise the decision will change.';

  @override
  String get minorAccountReviewOpenModerationMessage =>
      'మోడరేషన్ సందేశాన్ని తెరవండి';

  @override
  String get minorAccountReviewOpenReviewPage => 'సమీక్ష పేజీని తెరవండి';

  @override
  String get minorAccountReviewCheckAgain => 'మళ్లీ తనిఖీ చేయండి';

  @override
  String get minorAccountReviewLogOut => 'లాగ్ అవుట్ చేయండి';

  @override
  String get minorAccountReviewNextStepTitle => 'తదుపరి దశ';

  @override
  String get minorAccountReviewNextStepBody =>
      'మీకు ఈ సమీక్షలో సహాయం కావాలంటే మద్దతు కేంద్రాన్ని లేదా మీ మోడరేషన్ సందేశాన్ని తెరవండి.';

  @override
  String get minorAccountReviewInProgressTitle => 'సమీక్ష ప్రోగ్రెస్‌లో ఉంది';

  @override
  String get minorAccountReviewInProgressBody =>
      'ప్రస్తుతం మనకు కావాల్సినవి మా వద్ద ఉన్నాయి. సాధారణ ఖాతా యాక్సెస్‌ని పునరుద్ధరించడానికి ముందు మా బృందం ఈ కేసును సమీక్షిస్తోంది.';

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
  String get minorAccountReviewUnder13Title => 'అండర్-13 ఖాతాలు';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'ఈ ఖాతా 13 ఏళ్లలోపు వారిది అయితే, తల్లిదండ్రులు లేదా సంరక్షకులు తప్పనిసరిగా ఇమెయిల్ చేయాలి $supportEmailమరియు కేసు IDని చేర్చండి.';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle =>
      'మేము మీకు ఇంకా ఖాతాను అందించలేము';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine 13 ఏళ్లలోపు పిల్లల కోసం రూపొందించబడలేదు మరియు ప్రపంచవ్యాప్తంగా ఉన్న సోషల్ మీడియా నియమాలు మన చేతులను కట్టిపడేస్తాయి. ఇది జీవితానికి తప్పుడు పాఠం, మరియు మేము దానిని ఇక్కడ మీకు నేర్పడం లేదు.';

  @override
  String get minorAccountReviewUnder13FamilyTitle =>
      'బదులుగా మీ కుటుంబం ఏమి చేయగలదు';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      'తల్లిదండ్రులు లేదా సంరక్షకులు ఖాతాను కలిగి ఉంటారు మరియు పోస్టింగ్ చేయవచ్చు మరియు మీరు ఖచ్చితంగా వారితో వీడియోలలో ఉండవచ్చు. కుటుంబాలు వారికి సరైన విధంగా Divineని ఆస్వాదించాలని మేము కోరుకుంటున్నాము.';

  @override
  String get minorAccountReviewUnder13ComeBackTitle =>
      'మీకు 13 ఏళ్లు వచ్చినప్పుడు';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'మీరు నివసించే నియమాల ఆధారంగా, మీరు తిరిగి వచ్చి మీ స్వంత ఖాతా కోసం దరఖాస్తు చేసుకోవచ్చు. అలాంటప్పుడు, మీరు 13 మరియు 15 సంవత్సరాల మధ్య ఉన్నట్లయితే, మీకు తల్లిదండ్రులు లేదా సంరక్షకుల నుండి సమ్మతి అవసరం.';

  @override
  String get minorAccountReviewUnder13HonestyTitle =>
      'వెనుకకు క్లిక్ చేయమని మేము మీకు ఎందుకు చెప్పము';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'చాలా ఇంటర్నెట్‌లు గేట్ ద్వారా ప్రజలకు ఏది వచ్చినా వారికి రివార్డ్ చేయడానికి సెట్ చేయబడింది. మేము అది గొప్పగా భావించడం లేదు. అవును, మీరు తిరిగి వెళ్లి, మీరు మీ కంటే పెద్దవారని చెప్పవచ్చు, కానీ అది నిజాయితీగా ఉండదు, మరియు మీరు కోరుకున్నది పొందడానికి మేము మీకు అబద్ధం చెప్పడంలో శిక్షణ ఇవ్వబోము.';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      'మేము Divineని యువతకు మరియు వారి చుట్టూ ఉన్న వ్యక్తులకు ఆరోగ్యకరమైన మరియు అనుకూలమైన మార్గాలలో ఉపయోగించడంలో సహాయం చేయడానికి ప్రయత్నిస్తున్నాము. మేము కూడా వివిధ ప్రదేశాలలో వేర్వేరుగా ఉన్న చట్టాలను అనుసరించాలి. కాబట్టి, మీరు 13 ఏళ్లలోపు వారైతే, ఈరోజు మీకు మీ స్వంత ఖాతా ఉండదని సమాధానం.';

  @override
  String get minorAccountReviewParentSupportInstructions =>
      'పేరెంట్ సపోర్ట్ సూచనలు';

  @override
  String get minorAccountReviewErrorTitle =>
      'మేము మీ ఖాతా సమీక్ష స్థితిని లోడ్ చేయలేకపోయాము.';

  @override
  String get minorAccountReviewErrorBody =>
      'దయచేసి ఒక క్షణంలో మళ్లీ ప్రయత్నించండి.';

  @override
  String get minorAccountReviewTryAgain => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get minorAccountReviewBackToReview => 'ఖాతా సమీక్షకు తిరిగి వెళ్లండి';

  @override
  String get minorAccountReviewUnder13SupportTitle => 'పేరెంట్ సపోర్ట్';

  @override
  String get minorAccountReviewUnder13Heading =>
      'తల్లిదండ్రులు లేదా సంరక్షకులు తప్పనిసరిగా Divineని సంప్రదించాలి';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      '13 ఏళ్లలోపు ఖాతాల కోసం, తదుపరి దశ ఇమెయిల్ ద్వారా తల్లిదండ్రులు లేదా సంరక్షకుల సంప్రదింపు.';

  @override
  String get minorAccountReviewSupportEmailLabel => 'మద్దతు ఇమెయిల్';

  @override
  String get minorAccountReviewCopySupportEmail =>
      'మద్దతు ఇమెయిల్‌ను కాపీ చేయండి';

  @override
  String get minorAccountReviewSupportEmailCopied =>
      'మద్దతు ఇమెయిల్ కాపీ చేయబడింది';

  @override
  String get minorAccountReviewCopyCaseId => 'కేసు IDని కాపీ చేయండి';

  @override
  String get minorAccountReviewCaseIdCopied => 'కేస్ ID కాపీ చేయబడింది';

  @override
  String get minorAccountReviewUnavailable => 'అందుబాటులో లేదు';

  @override
  String get minorAccountReviewUnder13Instructions =>
      'కేసు IDని చేర్చమని తల్లిదండ్రులు లేదా సంరక్షకులను అడగండి మరియు వారు ఈ ఖాతా సమీక్ష గురించి Divineని సంప్రదిస్తున్నారని వివరించండి.\nకేసు కోసం ';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return 'అండర్-13 ఖాతా సమీక్ష $caseId';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'హాయ్ Divine సపోర్ట్,\n\nనేను 13 ఏళ్లలోపు పిల్లలకు తల్లిదండ్రులు లేదా సంరక్షకుడిని మరియు నేను ఖాతా సమీక్ష కేసు గురించి Divineని సంప్రదిస్తున్నాను $caseId.\n\nధన్యవాదాలు.';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle => 'చిన్న ఖాతా సమీక్ష అనుకరణ';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => 'ప్రస్తుత స్థితి';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return 'పరిమితం చేయబడింది ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'యాక్టివ్';

  @override
  String get devOptionsMinorReviewStateLoading => 'లోడ్ అవుతోంది...';

  @override
  String get devOptionsMinorReviewStateError => 'స్థితిని లోడ్ చేయడంలో లోపం';

  @override
  String get devOptionsMinorReviewClearTitle =>
      'అనుకరణ ఓవర్‌రైడ్‌ను క్లియర్ చేయండి';

  @override
  String get devOptionsMinorReviewClearSubtitle =>
      'బ్యాకెండ్ లేదా డిఫాల్ట్ క్రియాశీల స్థితిని మళ్లీ ఉపయోగించండి';

  @override
  String get devOptionsMinorReviewTeenTitle =>
      '13-15 సమీక్ష కేసును అనుకరించండి';

  @override
  String get devOptionsMinorReviewTeenSubtitle =>
      'మాతృ సంప్రదింపు మార్గంతో పరిమితం చేయబడిన ఖాతా';

  @override
  String get devOptionsMinorReviewUnder13Title =>
      'అండర్-13 సపోర్ట్ కేస్‌ను అనుకరించండి';

  @override
  String get devOptionsMinorReviewUnder13Subtitle =>
      'తల్లిదండ్రుల ఇమెయిల్-మాత్రమే సూచనలతో పరిమితం చేయబడిన ఖాతా';

  @override
  String get devOptionsMinorReviewClearedToast =>
      'చిన్న ఖాతా సమీక్ష అనుకరణ క్లియర్ చేయబడింది';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      'సిమ్యులేటెడ్ అండర్-13 సపోర్ట్ కేస్ ఎనేబుల్ చేయబడింది';

  @override
  String get devOptionsAgeReviewClosureTitle => 'Simulate age-review closure';

  @override
  String get devOptionsAgeReviewClosureSubtitle =>
      'Banned account closed by age review, as seen on Account status';

  @override
  String get devOptionsAgeReviewClosureEnabledToast =>
      'Simulated age-review closure enabled';

  @override
  String get devOptionsMinorReviewResponseClockTitle => 'ప్రతిస్పందన గడియారం';

  @override
  String get devOptionsMinorReviewResponseClockRunning => 'రన్ అవుతోంది';

  @override
  String get devOptionsMinorReviewResponseClockPaused => 'పాజ్ చేయబడింది';

  @override
  String get devOptionsMinorReviewResponseClockExpired => 'గడువు ముగిసింది';

  @override
  String get devOptionsMinorReviewResponseClockNotApplicable => 'వర్తించదు';

  @override
  String get devOptionsMinorReviewResponseClockMalformed =>
      'తప్పుగా రూపొందించిన పేలోడ్';

  @override
  String get devOptionsMinorReviewResponseClockRunningToast =>
      'అనుకరణ నడుస్తున్న ప్రతిస్పందన గడియారం';

  @override
  String get devOptionsMinorReviewResponseClockPausedToast =>
      'అనుకరణ పాజ్ చేయబడిన ప్రతిస్పందన గడియారం';

  @override
  String get devOptionsMinorReviewResponseClockExpiredToast =>
      'అనుకరణ గడువు ముగిసిన ప్రతిస్పందన గడియారం';

  @override
  String get devOptionsMinorReviewResponseClockNotApplicableToast =>
      'అనుకరణ వర్తించని ప్రతిస్పందన గడియారం';

  @override
  String get devOptionsMinorReviewResponseClockMalformedToast =>
      'తప్పుగా రూపొందించబడిన ప్రతిస్పందన గడియారం';

  @override
  String get devOptionsProtectedMinorSimulationTitle =>
      'రక్షిత మైనర్ సిమ్యులేషన్';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => 'ప్రస్తుత స్థితి';

  @override
  String get devOptionsProtectedMinorStateProtected => 'రక్షిత మైనర్ (13-15)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => 'రక్షించబడలేదు';

  @override
  String get devOptionsProtectedMinorStateLoading => 'లోడ్ అవుతోంది…';

  @override
  String get devOptionsProtectedMinorStateError => 'స్థితిని చదవడంలో లోపం';

  @override
  String get devOptionsProtectedMinorOverrideNone =>
      'ఓవర్‌రైడ్ లేదు (నిజ ఖాతా స్థితి)';

  @override
  String get devOptionsProtectedMinorOverrideProtected =>
      'ఓవర్‌రైడ్: బలవంతంగా రక్షించబడింది';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected =>
      'ఓవర్‌రైడ్: బలవంతంగా రక్షించబడలేదు';

  @override
  String get devOptionsProtectedMinorSimulateTitle =>
      'రక్షిత మైనర్‌ను అనుకరించండి (13-15)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      '#175/#176 రక్షణలను QAకి రక్షిత-మైనర్ స్థితిని బలవంతం చేయండి';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle =>
      'నాన్-మైనర్‌ను అనుకరించండి';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      'ఫోర్స్ నాట్-ప్రొటెక్టెడ్ (స్పష్టమైన ప్రతికూలమైనది, ఓవర్‌రైడ్‌కు భిన్నంగా ఉంటుంది)';

  @override
  String get devOptionsProtectedMinorClearTitle =>
      'ఓవర్‌రైడ్‌ను క్లియర్ చేయండి';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'వాస్తవ Keycast-ఆధారిత ఖాతా స్థితికి తిరిగి వెళ్లండి';

  @override
  String get devOptionsProtectedMinorEnabledToast =>
      'రక్షిత-మైనర్ రాష్ట్రం బలవంతంగా ఆన్ చేయబడింది';

  @override
  String get devOptionsProtectedMinorNonMinorToast =>
      'రక్షిత-మైనర్ రాష్ట్రం బలవంతంగా ఆఫ్ చేయబడింది';

  @override
  String get devOptionsProtectedMinorClearedToast =>
      'ప్రొటెక్టెడ్-మైనర్ ఓవర్‌రైడ్ క్లియర్ చేయబడింది';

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
  String get commentsRecordVideoButtonLabel =>
      'వీడియో వ్యాఖ్యను రికార్డ్ చేయండి';

  @override
  String get commentsOpenVideoLabel => 'వీడియో వ్యాఖ్యను తెరవండి';

  @override
  String get commentsMuteVideoReplyLabel =>
      'వీడియో ప్రత్యుత్తరాన్ని మ్యూట్ చేయండి';

  @override
  String get commentsUnmuteVideoReplyLabel =>
      'వీడియో ప్రత్యుత్తరాన్ని అన్‌మ్యూట్ చేయండి';

  @override
  String get commentsOpenReplyParentLabel =>
      'దీనికి ప్రత్యుత్తరం ఇచ్చే వీడియోని తెరవండి';

  @override
  String get commentsReplyParentSectionTitle => 'దీనికి సమాధానంగా';

  @override
  String commentsReplyParentLabel(String target) {
    return 'దీనికి ప్రత్యుత్తరం ఇవ్వండి $target';
  }

  @override
  String get commentsReplyParentFallbackLabel =>
      'వీడియోకి ప్రత్యుత్తరం ఇవ్వండి';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return 'ధృవీకరించబడింది $platformఖాతా: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => 'ధృవీకరించబడిన ఖాతాలు';

  @override
  String get profileEditGetVerifiedCta => 'ధృవీకరించండి';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'మీ సోషల్ మీడియా ఖాతాలను లింక్ చేయండి, తద్వారా ఇది నిజంగా మీరేనని ప్రజలు తెలుసుకుంటారు.';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'వెబ్‌సైట్‌ను సందర్శించండి: $url';
  }

  @override
  String get profileCouldNotOpenWebsite => 'వెబ్‌సైట్‌ను తెరవడం సాధ్యపడలేదు';

  @override
  String get videoMetadataEditCoverTitle => 'కవర్‌ని సవరించండి';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel =>
      'కవర్ మార్పులను విస్మరించండి';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      'ఎంచుకున్న ఫ్రేమ్‌ను వీడియో కవర్‌గా ఉపయోగించండి';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'కవర్ ఫ్రేమ్‌ని ఎంచుకోవడానికి వీడియో ద్వారా చూడండి';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return '$countలో ఎపిసోడ్ $number';
  }

  @override
  String get videoEditorSeriesAddCut => 'ఇక్కడ కత్తిరించండి';

  @override
  String get videoEditorSeriesRemoveCut => 'కట్ తీసివేయండి';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return 'ఎపిసోడ్ $first మరియు ఎపిసోడ్ $second మధ్య కట్';
  }

  @override
  String get videoRecorderSixtySecondsMode => '60s సిరీస్';

  @override
  String get videoRecorderSixtySecondsTitle => 'ఒక నిమిషం, ఎపిసోడ్‌లుగా';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'Divine వీడియోలు గరిష్టంగా 6.3 సెకన్లు, కాబట్టి మీ నిమిషం ఎపిసోడ్‌లుగా కత్తిరించబడి సిరీస్‌గా వరుసగా పోస్ట్ అవుతుంది. వేరే చోట కత్తిరించాలా? ఎడిటర్‌లో కట్‌లను జరపండి లేదా జోడించండి.';

  @override
  String get videoMetadataTagsPickerSearchHint =>
      'ట్యాగ్‌లను శోధించండి లేదా జోడించండి';

  @override
  String get videoMetadataTagsPickerEmptyHint =>
      'వ్యక్తులు మీ వీడియోను కనుగొనడంలో సహాయపడటానికి ట్యాగ్‌లను జోడించండి';

  @override
  String get videoMetadataTagsPickerNoResults => 'సరిపోలే ట్యాగ్‌లు లేవు';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'హ్యాష్‌ట్యాగ్‌లు గరిష్టంగా $max అక్షరాల వరకు ఉండవచ్చు.',
      one: 'హ్యాష్‌ట్యాగ్‌లు గరిష్టంగా $max అక్షరం వరకు ఉండవచ్చు.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'మీరు గరిష్టంగా $max హ్యాష్‌ట్యాగ్‌లు జోడించవచ్చు.',
      one: 'మీరు గరిష్టంగా $max హ్యాష్‌ట్యాగ్ జోడించవచ్చు.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'మీరు గరిష్టంగా $max హ్యాష్‌ట్యాగ్‌లు జోడించవచ్చు.',
      one: 'మీరు గరిష్టంగా $max హ్యాష్‌ట్యాగ్ జోడించవచ్చు.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'చోటు కోసం $count తీసివేయండి.',
      one: 'చోటు కోసం ఒకదాన్ని తీసివేయండి.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$max అక్షరాలలో $count',
      one: '$max అక్షరంలో $count',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return '\"# జోడించండి$tag\"';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag, మీ వీడియోలోని స్టిక్కర్ నుండి';
  }

  @override
  String get authUnder16Prefix => 'ఇంకా 16 కాదా? అది సరే. ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'ఇక్కడ ఎందుకు ఉంది';

  @override
  String get generalSettingsHoldToRecord => 'రికార్డ్ చేయడానికి పట్టుకోండి';

  @override
  String get generalSettingsHoldToRecordSubtitle =>
      'మీరు నొక్కి ఉంచినప్పుడు రికార్డింగ్ ప్రారంభించండి, ఆపై మీరు విడుదల చేసినప్పుడు ఆపివేయండి';

  @override
  String get settingsBackUpRecordings =>
      'రికార్డింగ్‌లను గ్యాలరీకి బ్యాకప్ చేయండి';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      'ప్రతి కొత్త రికార్డింగ్ కాపీని మీ గ్యాలరీలో సేవ్ చేస్తుంది. ఇతర యాప్‌లు మరియు క్లౌడ్ ఫోటో బ్యాకప్‌లు దాన్ని అక్కడ చూడగలవు.';

  @override
  String get settingsMirrorFrontCamera => 'ఫ్రంట్ కెమెరాను మిర్రర్ చేయండి';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      'ఫ్రంట్ కెమెరా క్లిప్‌లను ప్రివ్యూలో కనిపించినట్లే సేవ్ చేస్తుంది. షాట్‌లోని అక్షరాలు తిరగబడి కనిపిస్తాయి.';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countవీడియోలు మీ ప్రొఫైల్‌లో ప్రచురించబడ్డాయి',
      one: 'వీడియో మీ ప్రొఫైల్‌లో ప్రచురించబడింది',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'సందేశాన్ని పంపండి';

  @override
  String get emojiPickerSearchHint => 'శోధన';

  @override
  String get emojiCategoryRecent => 'ఇటీవలిది';

  @override
  String get emojiCategorySmileys => 'స్మైలీలు & వ్యక్తులు';

  @override
  String get emojiCategoryAnimals => 'జంతువులు & ప్రకృతి';

  @override
  String get emojiCategoryFood => 'ఆహారం & పానీయం';

  @override
  String get emojiCategoryActivities => 'కార్యకలాపాలు';

  @override
  String get emojiCategoryTravel => 'ప్రయాణం & స్థలాలు';

  @override
  String get emojiCategoryObjects => 'వస్తువులు';

  @override
  String get emojiCategorySymbols => 'చిహ్నాలు';

  @override
  String get emojiCategoryFlags => 'జెండాలు';

  @override
  String get videoEditorMarkerLabel => 'మార్కర్';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel =>
      'టైమ్‌లైన్ మార్కర్‌ను జోడించండి';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel =>
      'టైమ్‌లైన్ మార్కర్‌ను తీసివేయండి';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      'ప్లేహెడ్ వద్ద మార్కర్‌ను తీసివేయండి';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => 'మార్కర్‌ను తొలగించాలా?';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'ఇది టైమ్‌లైన్ నుండి మార్కర్‌ను తీసివేస్తుంది. మీ సవరణ చెక్కుచెదరకుండా ఉంటుంది.';

  @override
  String get videoEditorVolumeLongPressHint =>
      'అన్ని ట్రాక్‌లను మ్యూట్ చేయండి లేదా అన్‌మ్యూట్ చేయండి';

  @override
  String get videoEditorSplitFailed =>
      'విభజన విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoEditEditSubtitles => 'ఉపశీర్షికలను సవరించండి';

  @override
  String get subtitleEditorTitle => 'ఉపశీర్షికలను సవరించండి';

  @override
  String get subtitleEditorSave => 'సేవ్ చేయండి';

  @override
  String get subtitleEditorProcessing =>
      'ఉపశీర్షికలు ఇప్పటికీ రూపొందించబడుతున్నాయి. ఒక క్షణంలో తిరిగి తనిఖీ చేయండి.';

  @override
  String get subtitleEditorNoSpeech =>
      'ఈ వీడియోలో ప్రసంగం కనుగొనబడలేదు, కాబట్టి క్యాప్షన్ చేయడానికి ఏమీ లేదు.';

  @override
  String get subtitleEditorWriteOwn => 'వాటిని మీరే వ్రాయండి';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'ఈ వీడియోకు ఇప్పటికే ఉపశీర్షికలు ఉన్నాయి. మీరు కొత్తవి వ్రాస్తే, సేవ్ చేసినప్పుడు అవి పాతవాటి స్థానంలో వస్తాయి.';

  @override
  String get subtitleEditorAddCue => 'పంక్తిని జోడించండి';

  @override
  String get subtitleEditorRemoveCue => 'ఈ లైన్‌ని తీసివేయండి';

  @override
  String get subtitleEditorPreviewUnavailable =>
      'వీడియో ప్రస్తుతం ప్లే చేయబడదు, కానీ మీరు ఇప్పటికీ శీర్షికలను పరిష్కరించవచ్చు.';

  @override
  String get subtitleEditorPlayPreview => 'వీడియోని ప్లే చేయండి';

  @override
  String get subtitleEditorPausePreview => 'వీడియోను పాజ్ చేయండి';

  @override
  String get subtitleEditorInvalidHint =>
      'ప్రతి పంక్తికి టెక్స్ట్ మరియు దాని ప్రారంభం తర్వాత ముగింపు అవసరం.';

  @override
  String get subtitleEditorLoadError =>
      'ఉపశీర్షికలను లోడ్ చేయడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get subtitleEditorSaveSuccess => 'ఉపశీర్షికలు నవీకరించబడ్డాయి';

  @override
  String get subtitleEditorSaveError =>
      'ఉపశీర్షికలను సేవ్ చేయడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get subtitleEditorRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get subtitleEditorCueHint => 'శీర్షిక వచనం';

  @override
  String get imageCropEditorRotateLabel => 'తిప్పండి';

  @override
  String get imageCropEditorFlipLabel => 'ఫ్లిప్';

  @override
  String get imageCropEditorResetLabel => 'రీసెట్ చేయండి';

  @override
  String get imageCropEditorCloseSemanticLabel => 'క్రాపింగ్‌ని రద్దు చేయండి';

  @override
  String get imageCropEditorDoneSemanticLabel => 'పంటను వర్తింపజేయండి';

  @override
  String get imageCropEditorProcessing => 'పంటను వర్తింపజేస్తోంది…';

  @override
  String get backgroundUploadNotificationTitle => 'వీడియోను అప్‌లోడ్ చేస్తోంది';

  @override
  String get monetizationSettingsTitle => 'సృష్టికర్త మద్దతు';

  @override
  String get monetizationSettingsSubtitle =>
      'చిట్కా మరియు సబ్‌స్క్రిప్షన్ లింక్‌లను జోడించండి';

  @override
  String get monetizationSettingsIntroTitle => 'అవుట్‌బౌండ్ లింక్‌లు మాత్రమే';

  @override
  String get monetizationSettingsIntroBody =>
      'సృష్టికర్త-నియంత్రిత గమ్యస్థానాలను జోడించండి. Divine చెల్లింపును ఎప్పుడూ నిర్వహించదు లేదా ఈ లింక్‌ల నుండి యాప్‌లోని కంటెంట్‌ను అన్‌లాక్ చేయదు.\nమీ ప్రొఫైల్‌లో ';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countక్రియాశీల లింక్‌లు',
      one: '$countసక్రియ లింక్\nమీ ప్రొఫైల్‌లో ',
    );
    return '$_temp0';
  }

  @override
  String get monetizationSettingsTipSection => 'చిట్కా పంపండి';

  @override
  String get monetizationSettingsSubscriptionSection =>
      'సబ్స్క్రయిబ్ / సపోర్ట్ చేయండి';

  @override
  String get monetizationSettingsSave => 'మద్దతు లింక్‌లను సేవ్ చేయండి';

  @override
  String get monetizationSettingsSaving => 'సేవ్ చేస్తోంది...';

  @override
  String get monetizationSettingsSaved => 'మద్దతు లింక్‌లు నవీకరించబడ్డాయి';

  @override
  String get monetizationSettingsSaveFailed =>
      'మద్దతు లింక్‌లను సేవ్ చేయడం సాధ్యపడలేదు. మీ కనెక్షన్‌ని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get monetizationSettingsErrorEmpty =>
      'హ్యాండిల్ లేదా URLని జోడించండి.';

  @override
  String get monetizationSettingsErrorInvalid =>
      'ఆ లింక్ సరిగ్గా కనిపించడం లేదు.';

  @override
  String get monetizationSettingsErrorWrongProvider =>
      'ఈ ప్రొవైడర్ కోసం లింక్‌ని ఉపయోగించండి.';

  @override
  String get monetizationSettingsHintCashApp => '\$cashtag లేదా cash.app లింక్';

  @override
  String get monetizationSettingsHintPayPal => 'PayPal.me హ్యాండిల్ లేదా లింక్';

  @override
  String get monetizationSettingsHintVenmo => 'వెన్మో హ్యాండిల్ లేదా లింక్';

  @override
  String get monetizationSettingsHintPatreon => 'Patreon హ్యాండిల్ లేదా లింక్';

  @override
  String get monetizationSettingsHintSubstack => 'సబ్‌స్టాక్ డొమైన్ లేదా లింక్';

  @override
  String get monetizationSettingsHintMedium => 'మీడియం హ్యాండిల్ లేదా లింక్';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'కలెక్టివ్ స్లగ్ లేదా లింక్‌ని తెరవండి';

  @override
  String get profileSupportSheetTitle => 'ఈ సృష్టికర్తకు మద్దతు ఇవ్వండి';

  @override
  String get profileSupportSheetBody =>
      'ఈ లింక్‌లు Divine వెలుపల తెరవబడతాయి. ఇక్కడ ఏదీ యాప్‌లోని కంటెంట్‌ను అన్‌లాక్ చేయదు.';

  @override
  String get profileSupportTipSection => 'చిట్కా పంపండి';

  @override
  String get profileSupportSubscriptionSection =>
      'సబ్స్క్రయిబ్ / సపోర్ట్ చేయండి';

  @override
  String get profileSupportButtonLabel => 'మద్దతు';

  @override
  String get monetizationTipsSettingsTitle => 'చిట్కాలు';

  @override
  String get monetizationTipsSettingsSubtitle =>
      'ఐచ్ఛిక చిట్కా లింక్‌లను జోడించండి';

  @override
  String get monetizationTipsSettingsIntroTitle => 'ఐచ్ఛిక చిట్కాలు మాత్రమే';

  @override
  String get monetizationTipsSettingsIntroBody =>
      'చిట్కాలు వినియోగదారు నుండి వినియోగదారుకు ఐచ్ఛిక బహుమతులు. వారు Divineలో కంటెంట్, సబ్‌స్క్రిప్షన్‌లు, ఫీచర్‌లు, ర్యాంకింగ్, విజిబిలిటీ లేదా యాక్సెస్‌ని అన్‌లాక్ చేయరు.\nమీ ప్రొఫైల్‌లో ';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countసక్రియ చిట్కా లింక్‌లు',
      one: '$countసక్రియ చిట్కా లింక్\nమీ ప్రొఫైల్‌లో ',
    );
    return '$_temp0';
  }

  @override
  String get monetizationTipsSettingsSave => 'చిట్కా లింక్‌లను సేవ్ చేయండి';

  @override
  String get monetizationTipsSettingsSaved => 'చిట్కా లింక్‌లు నవీకరించబడ్డాయి';

  @override
  String get profileTipButtonLabel => 'చిట్కా';

  @override
  String get profileTipSheetTitle => 'ఈ సృష్టికర్తకు చిట్కా ఇవ్వండి';

  @override
  String get profileTipSheetBody =>
      'చిట్కాలు Divine వెలుపల తెరవబడతాయి. అవి ఐచ్ఛికం మరియు Divineలో కంటెంట్, సబ్‌స్క్రిప్షన్‌లు, ఫీచర్‌లు లేదా యాక్సెస్‌ను అన్‌లాక్ చేయవు.';

  @override
  String get settingsStorageTitle => 'నిల్వ';

  @override
  String get settingsStorageUsedByDivine => 'Divine ఉపయోగిస్తున్నది';

  @override
  String get settingsStorageCacheLegend => 'కాష్';

  @override
  String get settingsStorageOtherLegend => 'ఇతర యాప్‌లు మరియు సిస్టమ్';

  @override
  String get settingsStorageFreeLegend => 'ఖాళీ స్థలం';

  @override
  String get settingsStorageFreeUpSpace => 'స్థలాన్ని ఖాళీ చేయండి';

  @override
  String settingsStorageFreeUpButton(String size) {
    return '$size ఖాళీ చేయండి';
  }

  @override
  String get settingsStorageFreeUpHint =>
      'మీ క్లిప్‌లు మరియు చిత్తుప్రతులు అలాగే ఉంటాయి.';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return '$size ఖాళీ చేయాలా?';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'ఇది కాష్ చేసిన వీడియోలు, థంబ్‌నెయిల్‌లు మరియు ఏ క్లిప్ లేదా చిత్తుప్రతి ఇకపై ఉపయోగించని ఫైల్‌లను తొలగిస్తుంది. మీ క్లిప్‌లు మరియు చిత్తుప్రతులు అలాగే ఉంటాయి.';

  @override
  String get settingsStorageFreeUpConfirmAction => 'ఖాళీ చేయండి';

  @override
  String settingsStorageFreedUp(String size) {
    return '$size ఖాళీ చేయబడింది';
  }

  @override
  String get settingsStorageVideoCacheTitle => 'వీడియో కాష్';

  @override
  String get settingsStorageVideoCacheDescription =>
      'మీరు చూసే వీడియోలు కొంతకాలం భద్రపరచబడతాయి, కాబట్టి తదుపరిసారి వెంటనే ప్రారంభమవుతాయి.';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return 'ఆటోమేటిక్, గరిష్టంగా $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return 'గరిష్టంగా $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => 'సమస్యలను పరిష్కరించండి';

  @override
  String get settingsStorageFixProblemsSubtitle =>
      'మీ క్లిప్‌లను తనిఖీ చేయండి లేదా యాప్ డేటాను రీసెట్ చేయండి';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count క్లిప్‌లు ప్లే కావడం లేదు',
      one: '$count క్లిప్ ప్లే కావడం లేదు',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle =>
      'వీడియో ఫైల్ లేదు. తొలగించడానికి నొక్కండి.';

  @override
  String settingsStorageTrashTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count తొలగించిన క్లిప్‌లు',
      one: '$count తొలగించిన క్లిప్',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'ఇప్పటికీ $size ఉపయోగంలో ఉంది. ట్రాష్‌ను ఖాళీ చేయడానికి నొక్కండి.';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'ఇందులో ఈ పరికరంలోని మీ ఇతర ఖాతాల క్లిప్‌లు కూడా ఉన్నాయి.';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count రికార్డింగ్‌లు మీ లైబ్రరీలో లేవు',
      one: '$count రికార్డింగ్ మీ లైబ్రరీలో లేదు',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '$size ఉపయోగంలో ఉంది. తొలగించడానికి నొక్కండి.';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count రికార్డింగ్‌లను తొలగించాలా?',
      one: '$count రికార్డింగ్‌ను తొలగించాలా?',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'ఏ క్లిప్ లేదా చిత్తుప్రతి ఈ రికార్డింగ్‌లను ఉపయోగించడం లేదు, కానీ అవి ఇప్పటికీ మీ వీడియోలే. తొలగిస్తే $size ఖాళీ అవుతుంది. దీన్ని రద్దు చేయలేరు.',
      one:
          'ఏ క్లిప్ లేదా చిత్తుప్రతి ఈ రికార్డింగ్‌ను ఉపయోగించడం లేదు, కానీ ఇది ఇప్పటికీ మీ వీడియోనే. తొలగిస్తే $size ఖాళీ అవుతుంది. దీన్ని రద్దు చేయలేరు.',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved =>
      'రికార్డింగ్‌లు తొలగించబడ్డాయి';

  @override
  String get settingsStorageChecking => 'తనిఖీ చేస్తోంది…';

  @override
  String get settingsStorageMeasuring => 'కొలుస్తోంది…';

  @override
  String get settingsStorageContentSectionTitle =>
      'మీ క్లిప్‌లు మరియు చిత్తుప్రతులు';

  @override
  String get settingsStorageLibraryDescription =>
      'వీడియో ఫైల్ తప్పిపోయిన విరిగిన క్లిప్‌ల కోసం తనిఖీ చేయండి.';

  @override
  String get settingsStorageScanButton => 'లైబ్రరీని తనిఖీ చేయండి';

  @override
  String get settingsStorageLibraryHealthy =>
      'విరిగిన క్లిప్‌లు ఏవీ కనుగొనబడలేదు';

  @override
  String get settingsStorageBrokenClipsRemoved =>
      'విరిగిన క్లిప్‌లు తీసివేయబడ్డాయి';

  @override
  String get settingsStorageError => 'ఏదో తప్పు జరిగింది';

  @override
  String get settingsStorageMaxVideoCacheLabel => 'గరిష్ట వీడియో కాష్';

  @override
  String get settingsStorageAutoCacheTitle =>
      'పరిమాణాన్ని ఆటోమేటిక్‌గా సర్దుబాటు చేయండి';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'మీ ఫోన్ నిండుతున్న కొద్దీ, స్టోరేజ్‌లో ఖాళీ స్థలం ఉండేందుకు సహాయపడేలా తగ్గుతుంది.';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return 'వీడియోల కోసం $size వరకు ఉపయోగిస్తోంది';
  }

  @override
  String get settingsStorageAutoCacheLowSpace =>
      'మీ ఫోన్‌లో స్థలం తక్కువగా ఉన్నందున సాధారణం కంటే చిన్నది';

  @override
  String settingsStorageApproxVideos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '≈ $countవీడియోలు',
      one: '≈ $countవీడియో',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle =>
      'విరిగిన క్లిప్‌లను తీసివేయాలా?';

  @override
  String get settingsStorageRepairDescription =>
      'యాప్ క్రాష్ అవుతూ ఉంటే లేదా వింతగా వ్యవహరిస్తుంటే, దాని స్థానిక డేటాను రీసెట్ చేయడం సాధారణంగా దాన్ని పరిష్కరిస్తుంది. మీ క్లిప్‌లు మరియు చిత్తుప్రతులు అలాగే ఉంటాయి.';

  @override
  String get settingsStorageRepairButton => 'యాప్ డేటాను రీసెట్ చేయండి';

  @override
  String get settingsStorageRepairConfirmTitle => 'యాప్ డేటాను రీసెట్ చేయాలా?';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'ఇది కాష్ చేసిన ఫీడ్ డేటా మరియు తాత్కాలిక ఫైల్‌లను క్లియర్ చేస్తుంది. మీ క్లిప్‌లు, చిత్తుప్రతులు, సెట్టింగ్‌లు మరియు సైన్-ఇన్ స్టే, కానీ మీరు తర్వాత యాప్‌ని పునఃప్రారంభించాలి.';

  @override
  String settingsStorageRepairFootprint(String size) {
    return '$sizeతీసివేయబడుతుంది';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'రీసెట్';

  @override
  String get settingsStorageRepairInProgress => 'రీసెట్ చేస్తోంది…';

  @override
  String get settingsStorageRepairSuccess =>
      'పూర్తయింది — పూర్తి చేయడానికి యాప్‌ని పునఃప్రారంభించండి.';

  @override
  String get settingsStorageRepairFailure =>
      'అన్నింటినీ రీసెట్ చేయడం సాధ్యపడలేదు. పునఃప్రారంభించిన తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get nostrSettingsSignatureVerification => 'సంతకం ధృవీకరణ';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'Divine రిలే ఈవెంట్ సంతకాలను ఎప్పుడు తనిఖీ చేస్తుందో ఎంచుకోండి. ఈవెంట్ IDలు ఎల్లప్పుడూ ముందుగా ధృవీకరించబడతాయి.';

  @override
  String get nostrSettingsSignatureVerificationAll => 'అన్ని రిలేలు';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      'సురక్షితమైనది. ప్రతి రిలే ఈవెంట్ సంతకాన్ని ధృవీకరించండి.';

  @override
  String get nostrSettingsSignatureVerificationUntrusted => 'అవిశ్వసనీయ రిలేలు';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      'ఇప్పటికే మీ కాన్ఫిగర్ చేసిన పూల్‌లో ఉన్న రిలేల కోసం తనిఖీలను దాటవేయండి.';

  @override
  String get nostrSettingsSignatureVerificationNonDivine =>
      'నాన్-Divine రిలేలు';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'Divine రిలేలను నమ్మండి, మిగిలిన వాటిని ధృవీకరించండి.';

  @override
  String get settingsCrosspostingTitle => 'క్రాస్‌పోస్టింగ్';

  @override
  String get settingsCrosspostingSubtitle =>
      'మీ వీడియోలను ఇతర ప్లాట్‌ఫారమ్‌లకు భాగస్వామ్యం చేయండి\nక్రాస్‌పోస్టింగ్‌ని నిర్వహించడానికి ';

  @override
  String get crosspostingSignInRequired => 'Divineతో సైన్ ఇన్ చేయండి';

  @override
  String get crosspostingLoadFailed =>
      'మీ క్రాస్‌పోస్టింగ్ సెట్టింగ్‌లను లోడ్ చేయడం సాధ్యపడలేదు';

  @override
  String get crosspostingNoPlatforms =>
      'ప్రస్తుతం క్రాస్‌పోస్టింగ్ ప్లాట్‌ఫారమ్‌లు ఏవీ అందుబాటులో లేవు';

  @override
  String get crosspostingRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get crosspostingNotConnected => 'కనెక్ట్ కాలేదు';

  @override
  String get crosspostingConnected => 'కనెక్ట్ చేయబడింది';

  @override
  String get crosspostingNeedsReconnect => 'మళ్లీ కనెక్ట్ కావాలి';

  @override
  String get crosspostingConnect => 'కనెక్ట్ చేయండి';

  @override
  String get crosspostingReconnect => 'మళ్లీ కనెక్ట్ చేయండి';

  @override
  String get crosspostingDisconnect => 'డిస్‌కనెక్ట్';

  @override
  String get crosspostingModeOff => 'ఆఫ్';

  @override
  String get crosspostingModeManual => 'మాన్యువల్';

  @override
  String get crosspostingModeManualSubtitle =>
      'మీరు ఒక్కో వీడియోను ఎంచుకుంటారు';

  @override
  String get crosspostingModeAutomatic => 'ఆటోమేటిక్';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'భవిష్యత్ వీడియోలు స్వయంచాలకంగా పోస్ట్ చేయబడతాయి — మీరు దీన్ని ఆన్ చేసిన తర్వాత మాత్రమే ప్రచురించబడిన వీడియోలు';

  @override
  String get crosspostingNotConnectedError =>
      'ఈ ప్లాట్‌ఫారమ్ ఎలా పోస్ట్ చేస్తుందో మార్చడానికి ముందుగా దాన్ని కనెక్ట్ చేయండి.';

  @override
  String get crosspostingGenericError =>
      'ఏదో తప్పు జరిగింది. మళ్లీ ప్రయత్నించండి.';

  @override
  String get crosspostingCallbackTimeoutError =>
      'మేము సైన్-ఇన్ పేజీ నుండి తిరిగి వినలేదు. మీరు అక్కడ కనెక్ట్ చేయడం పూర్తి చేసినట్లయితే, రిఫ్రెష్ చేయండి - మీ ఖాతా ఇప్పటికే లింక్ చేయబడి ఉండవచ్చు.';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return '$platformకనెక్ట్ చేయబడింది';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return 'కనెక్ట్ చేయడం సాధ్యపడలేదు $platform';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return 'కనెక్షన్ రద్దు చేయబడింది $platform';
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
      'మద్దతుదారులకు వీడియోలు, చాట్‌ల కోసం అదనపు స్టిక్కర్ ప్యాక్‌లు లభిస్తాయి.';

  @override
  String get supporterJoinLabel => 'మద్దతుదారు అవ్వండి';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name ఒక $badge';
  }

  @override
  String get supporterLightboxBadge => 'Divine మద్దతుదారు';

  @override
  String get supporterLightboxBody =>
      'మరింత ఓపెన్, సృజనాత్మక ఇంటర్నెట్ కోసం స్వతంత్ర యాప్‌కు మద్దతు ఇస్తున్నారు.';

  @override
  String get supporterLightboxBenefitIndependent =>
      'Divine స్వతంత్రంగా ఉండేందుకు సహాయపడుతుంది';

  @override
  String get supporterLightboxBenefitFeatures =>
      'కొత్త ఆసక్తికరమైన ఫీచర్లకు మద్దతు ఇస్తుంది';

  @override
  String get supporterLightboxBenefitCommunity =>
      'మరింత సృజనాత్మక కమ్యూనిటీకి శక్తినిస్తుంది';

  @override
  String get supporterLightboxMaybeLater => 'బహుశా తర్వాత';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Divine మద్దతుదారులు';

  @override
  String get supporterTileSubtitle => 'మద్దతు Divine.';

  @override
  String get supporterHeroTitle => 'Divine రన్ చేస్తూ ఉండండి';

  @override
  String get supporterActiveBadge =>
      'మీరు Divine మద్దతుదారు. దీన్ని కొనసాగించినందుకు ధన్యవాదాలు.';

  @override
  String get supporterPreparingCheckout => 'చెల్లింపును సిద్ధం చేస్తున్నాం…';

  @override
  String get supporterPurchasePending => 'మీ కొనుగోలు ఆమోదం పెండింగ్‌లో ఉంది.';

  @override
  String get supporterPurchaseConfirming => 'మీ మద్దతును నిర్ధారిస్తోంది…';

  @override
  String get supporterStoreChecking => 'స్టోర్‌ని తనిఖీ చేస్తోంది…';

  @override
  String get supporterUnavailable =>
      'సపోర్టర్ సబ్‌స్క్రిప్షన్‌లు ప్రస్తుతం ఇక్కడ అందుబాటులో లేవు.';

  @override
  String get supporterStoreNotInThisBuild =>
      'ఈ Divine వెర్షన్‌లో మెంబర్‌షిప్‌లు Google Play లేదా App Store ద్వారా మాత్రమే. Divineకు మద్దతు ఇచ్చే ఇతర మార్గాలు త్వరలో వస్తున్నాయి.';

  @override
  String get supporterPricePerMonth => 'నెలకు';

  @override
  String get supporterPricePerYear => 'సంవత్సరానికి';

  @override
  String supporterSavePercent(String percent) {
    return '$percent ఆదా చేయండి';
  }

  @override
  String get supporterRestorePurchases => 'కొనుగోళ్లను పునరుద్ధరించండి';

  @override
  String get supporterTermsOfUse => 'వినియోగ నిబంధనలు';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'మీరు రద్దు చేసే వరకు ప్లాన్‌లు చూపిన ధరకు ఆటోమేటిక్‌గా పునరుద్ధరించబడతాయి. తదుపరి పునరుద్ధరణకు కనీసం 24 గంటల ముందు App Store సబ్‌స్క్రిప్షన్ సెట్టింగ్‌లలో మీరు ఎప్పుడైనా రద్దు చేయవచ్చు.';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'మీరు రద్దు చేసే వరకు ప్లాన్‌లు చూపిన ధరకు ఆటోమేటిక్‌గా పునరుద్ధరించబడతాయి. తదుపరి పునరుద్ధరణకు కనీసం 24 గంటల ముందు Google Play సబ్‌స్క్రిప్షన్ సెట్టింగ్‌లలో మీరు ఎప్పుడైనా రద్దు చేయవచ్చు.';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'మద్దతుదారుల సభ్యత్వంలో Divine Confirmation ఉంటుంది. మీరు మద్దతుదారుగా చేరిన తర్వాత, రెండింటికీ చెల్లించాల్సి రాకుండా App Store సెట్టింగ్‌లలో మీ ప్రత్యేక Divine Confirmation సభ్యత్వాన్ని రద్దు చేయండి.';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'మద్దతుదారుల సభ్యత్వంలో Divine Confirmation ఉంటుంది. మీరు మద్దతుదారుగా చేరిన తర్వాత, రెండింటికీ చెల్లించాల్సి రాకుండా Google Play సెట్టింగ్‌లలో మీ ప్రత్యేక Divine Confirmation సభ్యత్వాన్ని రద్దు చేయండి.';

  @override
  String get supporterDismissError => 'దోషాన్ని తీసివేయండి';

  @override
  String get supporterErrorStoreUnavailable =>
      'ఈ పరికరంలో స్టోర్ అందుబాటులో లేదు.';

  @override
  String get supporterErrorPurchaseFailed =>
      'కొనుగోలు పూర్తి కాలేదు. మీకు ఛార్జీ విధించబడలేదు.';

  @override
  String get supporterErrorOfferChanged =>
      'మీరు చెల్లించే ముందు ధర లేదా ఆఫర్ మారింది. మీకు ఛార్జీ విధించబడలేదు. ప్లాన్‌లను చూసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get supporterErrorPurchasePending =>
      'మీ కొనుగోలు ఆమోదం పెండింగ్‌లో ఉంది.';

  @override
  String get supporterErrorRestoreFailed =>
      'పునరుద్ధరించడానికి మద్దతుదారు సభ్యత్వం కనుగొనబడలేదు.';

  @override
  String get supporterErrorOwnershipConflict =>
      'ఈ కొనుగోలు మరొక Divine ఖాతాకు చెందినది.';

  @override
  String get supporterErrorVerificationUnavailable =>
      'Divine ప్రస్తుతం మద్దతుదారు స్థితిని నిర్ధారించలేకపోయింది.';

  @override
  String get supporterErrorUnknown =>
      'ఏదో తప్పు జరిగింది. దయచేసి మళ్లీ ప్రయత్నించండి.\nస్టోర్ మీ కొనుగోలును ధృవీకరించిన తర్వాత ';

  @override
  String get profileNotifyBellOff => 'కొత్త తీగల గురించి తెలియజేయండి';

  @override
  String get profileNotifyBellOn =>
      'కొత్త తీగల గురించి నాకు తెలియజేయడం ఆపివేయండి';

  @override
  String get profileNotifyUpdateFailed =>
      'దాన్ని సేవ్ చేయడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించాలా?';

  @override
  String get savedSoundYourLabel => 'మీ లేబుల్';

  @override
  String get savedSoundAddHashtags => 'హ్యాష్‌ట్యాగ్‌లను జోడించండి';

  @override
  String get savedSoundDeviceOnly => 'ఈ పరికరంలో సేవ్ చేయబడింది';

  @override
  String get savedSoundDetailsRetry =>
      'ఆ వివరాలను సేవ్ చేయడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించడానికి నొక్కండి.';

  @override
  String get savedSoundFallbackTitle => 'సేవ్ చేయబడిన ధ్వని';

  @override
  String get savedSoundPreviewAction => 'ప్రివ్యూ సౌండ్';

  @override
  String get savedSoundEditAction => 'ధ్వని వివరాలను సవరించండి';

  @override
  String get savedSoundRemoveAction => 'సేవ్ చేయబడిన ధ్వనిని తీసివేయండి';

  @override
  String get savedSoundOpenAction => 'ధ్వనిని తెరవండి';

  @override
  String get savedSoundReuseUnavailable => 'ఇకపై కొత్త వీడియోలలో ఉపయోగించలేరు';

  @override
  String get savedSoundClearHashtagFilter =>
      'హ్యాష్‌ట్యాగ్ ఫిల్టర్‌ను క్లియర్ చేయండి';

  @override
  String get soundAllowRemix =>
      'ఈ ధ్వనిని రీమిక్స్ చేయడానికి ఇతరులను అనుమతించండి';

  @override
  String get soundReuseUnavailable =>
      'ఈ ధ్వనిని ప్రస్తుతం రీమిక్స్ చేయడం సాధ్యం కాదు.';

  @override
  String get soundPublicCredit => 'పబ్లిక్ సౌండ్ క్రెడిట్';

  @override
  String get soundCreditRequired =>
      'పోస్ట్ చేయడానికి ముందు పబ్లిక్ సౌండ్ క్రెడిట్‌ను జోడించండి.';

  @override
  String get soundSharedAs => 'ఇలా భాగస్వామ్యం చేయబడింది';

  @override
  String get soundOwnWork => 'నేను ఈ ధ్వని చేసాను';

  @override
  String soundCreatorBy(String creator) {
    return 'ద్వారా $creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return 'భాగస్వామ్యం చేసారు $publisher';
  }

  @override
  String get soundRemixingAllowed => 'రీమిక్సింగ్ అనుమతించబడింది';

  @override
  String get soundCreditOnly => 'క్రెడిట్ మాత్రమే';

  @override
  String get soundCreditTitleLabel => 'ధ్వని శీర్షిక';

  @override
  String get soundCreditCreatorLabel => 'సృష్టికర్త';

  @override
  String get soundCreditSourceUrlLabel => 'మూల URL';

  @override
  String get soundCreditPublicHashtagsLabel => 'పబ్లిక్ హ్యాష్‌ట్యాగ్‌లు';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel =>
      'ట్యాగ్ ఎంపికను రద్దు చేయండి';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel =>
      'ఎంచుకున్న ట్యాగ్‌లను వర్తింపజేయండి';

  @override
  String get userPickerCancelSemanticLabel =>
      'వినియోగదారు ఎంపికను రద్దు చేయండి';

  @override
  String get userPickerConfirmSemanticLabel =>
      'ఎంచుకున్న వినియోగదారులను నిర్ధారించండి';

  @override
  String get userPickerClearSelectionSemanticLabel =>
      'వినియోగదారు ఎంపికను క్లియర్ చేయండి';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'కంటెంట్ హెచ్చరిక ఎంపికను రద్దు చేయండి';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      'ఎంచుకున్న కంటెంట్ హెచ్చరికలను వర్తింపజేయండి';

  @override
  String get videoEditorCloseEditorSemanticLabel =>
      'వీడియో ఎడిటర్‌ను మూసివేయండి';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel =>
      'వివరాలను పోస్ట్ చేయడం కొనసాగించండి';

  @override
  String get videoEditorWatermarkLabel => 'వాటర్‌మార్క్';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return 'లో మార్పులను విస్మరించండి $tool';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return 'లో మార్పులను వర్తింపజేయండి $tool';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => 'ఆడియోను తీసివేయండి';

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
  String get verifyTitle => 'ధృవీకరించబడిన ఖాతాలు';

  @override
  String get verifySignedOutMessage =>
      'మీ ఖాతాలను లింక్ చేయడానికి సైన్ ఇన్ చేయండి.';

  @override
  String get verifyIntro =>
      'మీరు ఇప్పటికే కలిగి ఉన్న ఖాతాలను లింక్ చేయండి, కాబట్టి ఇది నిజంగా మీరేనని వ్యక్తులు చెప్పగలరు.';

  @override
  String get verifyLoadFailed => 'మీ లింక్‌లను లోడ్ చేయడం సాధ్యపడలేదు.';

  @override
  String get verifyRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get verifyLinkedSectionTitle => 'లింక్ చేయబడింది';

  @override
  String get verifyVerifierUnreachable =>
      'వెరిఫైయర్‌ని చేరుకోలేకపోయింది, కాబట్టి ఇవి ఎంపిక చేయబడలేదు.';

  @override
  String get verifyAddSectionTitle => 'ఖాతాను జోడించండి';

  @override
  String get verifyAllPlatformsLinked =>
      'మేము మద్దతిచ్చే ప్రతిదానికీ మీరు లింక్ చేసారు.';

  @override
  String get verifyStatusVerified => 'ధృవీకరించబడింది';

  @override
  String get verifyStatusUnverified => 'ధృవీకరించబడలేదు';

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
      'మీరు లింక్ చేసిన ఖాతాలను చూపించే ధృవీకరణ గుర్తును మీ ప్రొఫైల్‌లో పొందండి. మీ ఖాతాలకు సైన్ ఇన్ చేసి వాటిని లింక్ చేయండి.';

  @override
  String get verifyConfirmationIncludedTitle => 'ఏమేమి ఉంటాయి';

  @override
  String get verifyConfirmationIncludedCheckmark =>
      'మీ ప్రొఫైల్‌లో ధృవీకరణ గుర్తు';

  @override
  String get verifyConfirmationIncludedSignIn =>
      'సైన్ ఇన్ చేసి ఖాతాలను లింక్ చేయడం';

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
  String get verifyGetConfirmation => 'Divine Confirmation పొందండి';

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
    return 'అన్‌లింక్ చేయండి $platformఖాతా $identity';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return 'అన్‌లింక్ చేయండి $platform?';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identityమీ ప్రొఫైల్‌లో చూపడం ఆగిపోతుంది. మీరు దీన్ని తర్వాత మళ్లీ లింక్ చేయవచ్చు, కానీ మీరు సైన్ ఇన్ చేయాలి లేదా కొత్త రుజువును పోస్ట్ చేయాలి.';
  }

  @override
  String get verifyUnlinkConfirmCta => 'అన్‌లింక్ చేయండి';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return 'లింక్ మీ $platformఖాతా';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => 'ఒక్కసారి నొక్కండి';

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
    return 'కు సైన్ ఇన్ చేయండి $platformమరియు మేము మిగిలిన వాటిని నిర్వహిస్తాము. ఏదీ పోస్ట్ చేయబడదు.';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return 'దీనితో కొనసాగించండి $platform';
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
  String get verifyConnectProofTitle => 'లేదా రుజువును పోస్ట్ చేయండి';

  @override
  String get verifyConnectProofExplainer =>
      'మీ ఖాతాలో మీ npubని పోస్ట్ చేసి, ఆ పోస్ట్‌కి లింక్‌ను అతికించండి.';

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
  String get verifyNpubLabel => 'మీ npub';

  @override
  String get verifyCopyNpubSemanticLabel => 'మీ npubని కాపీ చేయండి';

  @override
  String get verifyNpubCopied => 'npub కాపీ చేయబడింది';

  @override
  String get verifyIdentityLabel => 'ఖాతా పేరు';

  @override
  String get verifyProofLabel => 'మీ పోస్ట్‌కి లింక్';

  @override
  String get verifyConnectProofCta => 'తనిఖీ చేసి లింక్ చేయండి';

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
      'వెరిఫైయర్‌ని చేరుకోలేకపోయింది. క్షణంలో మళ్లీ ప్రయత్నించండి.';

  @override
  String get verifyErrorOauthFailed => 'అది జరగలేదు. మరొకసారి ఇవ్వండి.';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired =>
      'ముందుగా మీ హ్యాండిల్‌ని నమోదు చేయండి.';

  @override
  String get verifyErrorPublishFailed =>
      'ధృవీకరించబడింది, కానీ ఏ రిలే నవీకరణను తీసుకోలేదు. మళ్లీ ప్రయత్నించండి.';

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
      'దీని కోసం వన్-ట్యాప్ సైన్-ఇన్ ఇంకా సెటప్ చేయబడలేదు. దిగువ రుజువు పోస్ట్‌ను ఉపయోగించండి.';

  @override
  String get verifyConnectProofExplainerGithub =>
      'మొదటి ఫైల్‌లో మీ npubతో పబ్లిక్ సారాంశాన్ని రూపొందించండి, ఆపై సారాంశం లింక్‌ను అతికించండి.';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'మా బాట్ చదవగలిగే డిస్కార్డ్ ఛానెల్‌లో మీ npubని పోస్ట్ చేసి, ఆపై సందేశ లింక్‌ను అతికించండి. సర్వర్ ఆహ్వానం ఏమీ నిరూపించదు.';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'ఆ ఖాతా నుండి మీ npubని ట్వీట్ చేసి, ఆపై ట్వీట్‌కి లింక్‌ను అతికించండి.';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'ఆ ఖాతా నుండి మీ npubని పోస్ట్ చేసి, ఆపై లింక్‌ను అతికించండి. ఖాతా పేరుకు దాని ఉదాహరణ అవసరం - mastodon.social/@example, కేవలం example కాదు.';

  @override
  String get verifyConnectProofExplainerTelegram =>
      'ఛానెల్ లింక్ చేయబడింది, మీ టెలిగ్రామ్ ఖాతా కాదు. దీనికి ముందుగా పబ్లిక్ లింక్ అవసరం (టెలిగ్రామ్ కొత్త వాటిని ప్రైవేట్‌గా చేస్తుంది). మీ npubని అక్కడ పోస్ట్ చేసి, సందేశ లింక్‌ను అతికించండి.';

  @override
  String get verifyConnectProofExplainerBluesky =>
      'పైన సైన్ ఇన్ చేసారా? ఇంకేమీ అవసరం లేదు. లేదంటే మీ npubని పోస్ట్ చేసి, ఆ పోస్ట్‌కి లింక్‌ను అతికించండి.';

  @override
  String get verifyConnectProofExplainerTiktok =>
      'మీ npubని వీడియో శీర్షికలో ఉంచండి, ఆపై ఆ వీడియోకి లింక్‌ను అతికించండి.';

  @override
  String get verifyConnectProofExplainerYoutube =>
      'మీ npubని వీడియో వివరణలో ఉంచండి, ఆపై ఆ వీడియోకి లింక్‌ను అతికించండి.';

  @override
  String verifyLinkedConfirmation(String platform) {
    return '$platformలింక్ చేయబడింది.';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'అది ప్రైవేట్ ఛానెల్ లేదా ఆహ్వానం. ఛానెల్‌కు పబ్లిక్ లింక్‌ని అందించి, ఆపై సందేశ లింక్‌ను అతికించండి.';

  @override
  String get verifyErrorRemoveFailed =>
      '​​దాన్ని అన్‌లింక్ చేయడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get verifyErrorLinksUnreadable =>
      'మీ ప్రస్తుత లింక్‌లను చదవడం సాధ్యపడలేదు, కాబట్టి ఏమీ మార్చబడలేదు. మీ కనెక్షన్‌ని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get verifyChannelLabel => 'ఛానెల్ పేరు';

  @override
  String get verifyHowItWorksTitle => 'ఇది ఎలా పని చేస్తుంది?';

  @override
  String get verifyHowItWorksIntro =>
      'దీన్ని రెండు ఖాతాల మధ్య హ్యాండ్‌షేక్‌గా భావించండి:';

  @override
  String get verifyHowItWorksYourSide =>
      'మీ Divine ప్రొఫైల్ ఇలా చెబుతోంది: “Twitterలో నేను @example.”';

  @override
  String get verifyHowItWorksOtherSide =>
      'మీ Twitter ఖాతా నిర్ధారిస్తుంది: “అవును, ఆ Divine ప్రొఫైల్ నాదే.”';

  @override
  String get verifyHowItWorksBothSides =>
      'మేము రెండు వైపులా తనిఖీ చేస్తాము. అవి సరిపోలితే, మీరు ధృవీకరించబడతారు. ఎవరూ దీన్ని నకిలీ చేయలేరు — ఎవరైనా మీ పేరు మరియు ఫోటోను కాపీ చేయవచ్చు, కానీ వారు మీ నిజమైన ఖాతా నుండి పోస్ట్ చేయలేరు.';

  @override
  String get verifyHowItWorksOwnership =>
      'లింక్‌లు మీ స్వంత Nostr గుర్తింపుపై ఆధారపడి ఉంటాయి, కాబట్టి మీకు కావలసినప్పుడు వాటిలో దేనినైనా ఇక్కడ తీసివేయవచ్చు.';

  @override
  String get generalSettingsSectionIdentity => 'గుర్తింపు';

  @override
  String get libraryFilterAll => 'అన్నీ';

  @override
  String get libraryFilterArchive => 'ఆర్కైవ్';

  @override
  String get libraryFilterDeleted => 'తొలగించబడింది';

  @override
  String get libraryCategoryNewChipLabel => 'కొత్తది';

  @override
  String get libraryCategoryCreateSemanticLabel => 'వర్గాన్ని సృష్టించండి';

  @override
  String get libraryCategoryCreateTitle => 'కొత్త వర్గం';

  @override
  String get libraryCategoryCreateAction => 'సృష్టించు';

  @override
  String get libraryCategoryRenameTitle => 'వర్గం పేరు మార్చండి';

  @override
  String get libraryCategoryRenameAction => 'పేరు మార్చండి';

  @override
  String get libraryCategoryDeleteAction => 'వర్గాన్ని తొలగించండి';

  @override
  String get libraryCategoryNameLabel => 'వర్గం పేరు';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return 'తొలగించు \"$name”?';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'మీ క్లిప్‌లు అలాగే ఉంటాయి. వారు కేవలం అన్నింటికి తిరిగి వెళతారు.';

  @override
  String get libraryCategoryManageSemanticLabel =>
      'ఈ వర్గం పేరు మార్చండి లేదా తొలగించండి';

  @override
  String get libraryCategoryMoveTitle => 'ఇక్కడికి తరలించండి';

  @override
  String get libraryCategoryMoveNone => 'వర్గం లేదు';

  @override
  String get libraryCategoryMoveNewCategory => 'కొత్త వర్గం';

  @override
  String get libraryArchiveAction => 'ఆర్కైవ్';

  @override
  String get libraryUnarchiveAction => 'అన్‌ఆర్కైవ్';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ఈ వర్గాల్లో ఉంచాలా?',
      one: 'ఈ వర్గంలో ఉంచాలా?',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return 'లోపల ఉంచండి $name';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed => 'వారి వర్గాల్లో ఉంచండి';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return 'నుండి తీసివేయండి $name';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed =>
      'వారి వర్గాల నుండి తీసివేయండి';

  @override
  String get libraryMoveSelectedClipsTooltip =>
      'ఎంచుకున్న క్లిప్‌లను తరలించండి';

  @override
  String get libraryCategoryEmptyTitle => 'ఇక్కడ ఇంకా ఏదీ ఫైల్ చేయలేదు';

  @override
  String get libraryCategoryEmptySubtitle =>
      'కొన్ని క్లిప్‌లను ఎంచుకుని, వాటిని ఈ వర్గంలోకి తరలించండి.';

  @override
  String get libraryArchiveEmptyTitle => 'ఏదీ ఆర్కైవ్ చేయబడలేదు';

  @override
  String get libraryArchiveEmptySubtitle =>
      'ఆర్కైవ్ చేసిన క్లిప్‌లు మీ ప్రధాన లైబ్రరీకి దూరంగా ఇక్కడ వేచి ఉన్నాయి.';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countక్లిప్‌లు దీనికి తరలించబడ్డాయి $name',
      one: '1 క్లిప్ దీనికి తరలించబడింది $name',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countక్లిప్‌లు వాటి వర్గం నుండి తీసివేయబడ్డాయి',
      one: '1 క్లిప్ దాని వర్గం నుండి తీసివేయబడింది',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countక్లిప్‌లు ఆర్కైవ్ చేయబడ్డాయి',
      one: '1 క్లిప్ ఆర్కైవ్ చేయబడింది',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countక్లిప్‌లు మీ లైబ్రరీలో తిరిగి వచ్చాయి',
      one: '1 క్లిప్ మీ లైబ్రరీలో తిరిగి వచ్చింది',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'ఇమెయిల్ మార్చండి';

  @override
  String get accountSettingsChangeEmailSubtitle =>
      'మీ ఖాతాను వేరే చిరునామాకు తరలించండి';

  @override
  String get accountSettingsChangePassword => 'పాస్‌వర్డ్ మార్చండి';

  @override
  String get accountSettingsChangePasswordSubtitle =>
      'సైన్ ఇన్ చేయడానికి కొత్త పాస్‌వర్డ్‌ని ఎంచుకోండి';

  @override
  String get accountCredentialsNeedsSignIn =>
      'మీ సెషన్ అయిపోయింది. ఈ మార్పు చేయడానికి మళ్లీ సైన్ ఇన్ చేయండి.';

  @override
  String get accountCredentialsPasswordNotSet =>
      'మీరు Google లేదా Appleతో సైన్ ఇన్ చేశారు, కాబట్టి ఇంకా పాస్‌వర్డ్ లేదు. ఒకటి సెట్ చేయడానికి మేము మీకు ఈమెయిల్‌లో లింక్ పంపగలం.';

  @override
  String get accountCredentialsPasswordSetupSend =>
      'నాకు ఈమెయిల్‌లో లింక్ పంపండి';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'మీ పాస్‌వర్డ్ సెట్ చేసే లింక్ కోసం మీ ఈమెయిల్ చూడండి.';

  @override
  String get accountCredentialsRateLimited =>
      'చాలా ప్రయత్నాలు చేసారు. కొన్ని నిమిషాలు ఇవ్వండి.';

  @override
  String get accountCredentialsNetwork =>
      'Divineని చేరుకోలేకపోయింది. మీ కనెక్షన్‌ని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get accountCredentialsUnknown =>
      'అది పని చేయలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get changePasswordSubtitle =>
      'మీ ప్రస్తుత పాస్‌వర్డ్‌ని టైప్ చేసి, ఆపై కొత్తదాన్ని ఎంచుకోండి.';

  @override
  String get changePasswordCurrentLabel => 'ప్రస్తుత పాస్‌వర్డ్';

  @override
  String get changePasswordWrongCurrent => 'అది మీ ప్రస్తుత పాస్‌వర్డ్ కాదు.';

  @override
  String get changePasswordSuccess => 'పాస్‌వర్డ్ మార్చబడింది.';

  @override
  String get changeEmailSubtitle =>
      'మీ కొత్త ఇమెయిల్ చిరునామాకు లింక్ పంపుతాం. మీ ఖాతాలో ఇప్పటికే ఇమెయిల్ చిరునామా ఉంటే, దానికీ లింక్ పంపుతాం.';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'మీ ఖాతాలో: $email';
  }

  @override
  String get changeEmailNewLabel => 'కొత్త ఇమెయిల్';

  @override
  String get changeEmailPasswordLabel => 'మీ పాస్‌వర్డ్';

  @override
  String get changeEmailSameAsCurrent => 'ఇది ఇప్పటికే మీ ఇమెయిల్ చిరునామా.';

  @override
  String get changeEmailWrongPassword => 'అది మీ పాస్‌వర్డ్ కాదు.';

  @override
  String get changeEmailSubmit => 'నిర్ధారణ కోరండి';

  @override
  String get changeEmailSentTitle => 'మీ ఇమెయిల్ చూడండి';

  @override
  String changeEmailSentMessage(String email) {
    return '$emailకు వచ్చిన లింక్ తెరవండి. మీ ఖాతాలో ఇప్పటికే ఇమెయిల్ చిరునామా ఉంటే, దానికి వచ్చిన లింక్ కూడా తెరవండి.';
  }

  @override
  String get changeEmailSentExpiry =>
      'ప్రతి లింక్ గడువు 24 గంటల తర్వాత ముగుస్తుంది.';

  @override
  String get changeEmailSentDone => 'అర్థమైంది';

  @override
  String searchUserVideoCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCountవీడియోలు',
      one: '$formattedCountవీడియో',
    );
    return '$_temp0';
  }

  @override
  String get socialProofMutual => 'పరస్పరం';

  @override
  String get socialProofFollowsYou => 'మిమ్మల్ని అనుసరిస్తున్నారు';

  @override
  String get socialProofYouFollow => 'మీరు అనుసరించండి';

  @override
  String socialProofFollowerCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCountఅనుచరులు',
      one: '$formattedCountఅనుచరుడు',
    );
    return '$_temp0';
  }

  @override
  String get feedOutageMessage => 'వీడియోలు ప్రస్తుతం లోడ్ కావడం లేదు.';

  @override
  String get feedOfflineMessage =>
      'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు.\nమీ కనెక్షన్‌ని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get dbFailureTitle => 'మీ స్థానిక డేటాబేస్‌ని అన్‌లాక్ చేయలేకపోయింది';

  @override
  String get dbFailureAdviceResettable =>
      'పునఃప్రారంభం దీనిని పరిష్కరించదు. దిగువ స్థానిక డేటాబేస్‌ని రీసెట్ చేయడం వలన Divine క్లీన్ స్టార్ట్ అవుతుంది — మీ ఖాతా అలాగే ఉంటుంది.';

  @override
  String get dbFailureAdviceRestart =>
      'మీ పరికరాన్ని అన్‌లాక్ చేసిన తర్వాత Divineని పునఃప్రారంభించండి. ఇలాగే జరుగుతూ ఉంటే, యాప్‌ని అప్‌డేట్ చేయండి లేదా సపోర్ట్‌ని సంప్రదించండి.';

  @override
  String get dbFailureAdviceHotJournal =>
      'Divineని ఒకసారి పునఃప్రారంభించి చూడండి. ఇది కొనసాగితే, యాప్‌ని అప్‌డేట్ చేయండి లేదా సపోర్ట్‌ని సంప్రదించండి. మీ స్థానిక డేటా ఇంకా భద్రంగా ఉంది.';

  @override
  String dbFailureDiagnostic(String code) {
    return 'డయాగ్నోస్టిక్: $code';
  }

  @override
  String get dbFailureCloseApp => 'మూసివేయండి Divine';

  @override
  String get dbFailureResetAction => 'స్థానిక డేటాబేస్ రీసెట్ చేయండి';

  @override
  String get dbFailureConfirmTitle => 'మీ స్థానిక డేటాబేస్‌ని రీసెట్ చేయాలా?';

  @override
  String get dbFailureConfirmBody =>
      'మీ ఖాతా అలాగే ఉంటుంది. ఈ పరికరంలో సేవ్ చేయబడిన చిత్తుప్రతులు మరియు క్లిప్‌లు తొలగించబడతాయి - సందేశాలు మరియు ఫీడ్‌లు నెట్‌వర్క్ నుండి తిరిగి వస్తాయి.';

  @override
  String get dbFailureResetConfirm =>
      'ఇప్పుడు స్థానిక డేటాబేస్‌ని రీసెట్ చేయండి';

  @override
  String get dbFailureCancel => 'రద్దు';

  @override
  String get dbFailureResetFailed =>
      'అది పని చేయలేదు. Divineని మూసివేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get dbFailureResetDoneTitle => 'స్థానిక డేటాబేస్ రీసెట్';

  @override
  String get dbFailureResetDoneBody =>
      'Divineని మూసివేసి, దాన్ని మళ్లీ తెరవండి — తదుపరి ప్రయోగం తాజా స్థానిక డేటాబేస్‌ను రూపొందిస్తుంది.';

  @override
  String get authSignInOptionsInfo => 'సైన్-ఇన్ ఎంపికల గురించి';

  @override
  String get authShowPassword => 'పాస్‌వర్డ్ చూపించు';

  @override
  String get authHidePassword => 'పాస్‌వర్డ్‌ను దాచండి';

  @override
  String get followUserSemanticLabel => 'వినియోగదారుని అనుసరించండి';

  @override
  String get unfollowUserSemanticLabel => 'వినియోగదారుని అనుసరించవద్దు';

  @override
  String get commentsLoadingSemanticLabel => 'వ్యాఖ్యలు లోడ్ అవుతోంది';

  @override
  String get analyticsWindowAll => 'అన్నీ';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'వినియోగదారుని అనుసరించండి $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'వినియోగదారుని అనుసరించవద్దు $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price/ నెల';
  }

  @override
  String supporterTierAnnualLabel(String title, String price) {
    return '$title — $price/ సంవత్సరం';
  }

  @override
  String supporterTierLabel(String title, String price) {
    return '$title — $price';
  }

  @override
  String get videoDetailHiddenBySettingsTitle =>
      'మీ సెట్టింగ్‌ల ద్వారా దాచబడింది';

  @override
  String videoDetailHiddenByHostFilterBody(String host) {
    return 'ఇది హోస్ట్ చేయబడింది $host, మరియు మీరు Divine-హోస్ట్ చేసిన వీడియోలను మాత్రమే చూపించడానికి సెట్ చేసారు.';
  }

  @override
  String get videoDetailHiddenByContentFilterBody =>
      'మీ కంటెంట్ ఫిల్టర్‌లు దీన్ని దాచిపెడుతున్నాయి.';

  @override
  String get videoDetailHiddenByProvenanceFilterBody =>
      'ఇది కెమెరా నుండి వచ్చిందని మేము ధృవీకరించలేదు, మరియు మీరు కెమెరా-ధృవీకరించబడిన వీడియోలను మాత్రమే చూపించడానికి సెట్ చేసారు.';

  @override
  String get videoDetailHiddenShowAnyway => 'దీన్ని ఏమైనప్పటికీ చూపించు';

  @override
  String get videoDetailHiddenOpenSettings => 'సెట్టింగ్‌ని మార్చండి';

  @override
  String get safetySettingsShowVerifiedOnly =>
      'కెమెరా-ధృవీకరించబడిన వీడియోలను మాత్రమే చూపండి';

  @override
  String get safetySettingsShowVerifiedOnlySubtitle =>
      'కెమెరా రుజువును మేము ధృవీకరించని వీడియోలను దాచండి. Vine ఆర్కైవ్ వీడియోలు ఎల్లప్పుడూ చూపబడతాయి.';

  @override
  String get accountStatusTitle => 'ఖాతా స్థితి';

  @override
  String get accountStatusTileSubtitleRestricted => 'మీ ఖాతా పరిమితం చేయబడింది';

  @override
  String get accountStatusAllClearHeading => 'అంతా బాగానే ఉంది!';

  @override
  String get profileAccountRestricted => 'ఖాతా పరిమితం చేయబడింది';

  @override
  String get accountStatusSuspendedHeading =>
      'మీ ఖాతా తాత్కాలికంగా నిలిపివేయబడింది';

  @override
  String get accountStatusSuspendedBody =>
      'మీరు ప్రస్తుతం Divineలో పోస్ట్ చేయలేరు, వ్యాఖ్యానించలేరు లేదా సందేశాలను పంపలేరు. మీ వీడియోలు తొలగించబడకుండా దాచబడ్డాయి మరియు సస్పెన్షన్ ఎత్తివేయబడినట్లయితే అవి తిరిగి వస్తాయి.';

  @override
  String get accountStatusBannedHeading => 'మీ ఖాతా నిషేధించబడింది';

  @override
  String get accountStatusBannedBody =>
      'మీరు Divineలో పోస్ట్ చేయలేరు, వ్యాఖ్యానించలేరు లేదా సందేశాలను పంపలేరు మరియు మీ వీడియోలు Divine నుండి తీసివేయబడ్డాయి.';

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
  String get accountStatusRestrictedHeading => 'మీ ఖాతా పరిమితం చేయబడింది';

  @override
  String get accountStatusRestrictedBody =>
      'మీరు సాధారణంగా Divineలో చేయగలిగే కొన్ని పనులు ప్రస్తుతం అందుబాటులో లేవు. యాప్‌ను అప్‌డేట్ చేయడం వలన మీకు మరింత వివరాలు చూపవచ్చు.';

  @override
  String get accountStatusLastKnownBody =>
      'మేము మీ స్థితిని రిఫ్రెష్ చేయలేకపోయాము. ఇదే మాకు చివరి హోదా.';

  @override
  String get accountStatusUnavailableHeading =>
      'మేము మీ స్థితిని తనిఖీ చేయలేకపోయాము';

  @override
  String get accountStatusUnavailableBody =>
      'మీ కనెక్షన్‌ని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get accountStatusSignedOutHeading =>
      'మీ ఖాతా స్థితిని తనిఖీ చేయడానికి సైన్ ఇన్ చేయండి';

  @override
  String get accountStatusSignedOutBody =>
      'ప్రస్తుతం తనిఖీ చేయడానికి సైన్ ఇన్ చేసిన ఖాతా లేదు.';

  @override
  String get accountStatusKeysUnaffectedHeading =>
      'మీ ఖాతా ఇప్పటికీ మీకు చెందుతుంది';

  @override
  String get accountStatusKeysUnaffectedBody =>
      'ఈ పరిమితి Divineకి వర్తిస్తుంది. మీ కీలు మరియు మీ గుర్తింపు మీదే, మీ అనుచరులు వారితో పాటు ప్రయాణిస్తారు మరియు మీరు వాటిని Divine అమలు చేయని ఇతర యాప్‌లు మరియు సర్వర్‌లలో ఉపయోగించడం కొనసాగించవచ్చు.';

  @override
  String get accountAppealHeading =>
      'మేము దీన్ని తప్పుగా అర్థం చేసుకున్నామని అనుకుంటున్నారా?';

  @override
  String get accountAppealBody =>
      'Contact support and tell us what happened. We may take another look, but we can’t promise the decision will change.';

  @override
  String get accountStatusMoveAccount => 'మీ ఖాతాను తరలించండి';

  @override
  String get accountStatusRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get updateGentleTitle => 'కొత్త వెర్షన్';

  @override
  String updateGentleBody(String version) {
    return '$version వచ్చింది';
  }

  @override
  String get updateModerateTitle =>
      'మీరు చివరిసారి చూసిన తర్వాత ఒక అప్‌డేట్ వచ్చింది';

  @override
  String get updateUrgentTitle => 'మీకు ముఖ్యమైన పరిష్కారాలు అందడం లేదు';

  @override
  String get requiredUpdateTitle => 'Divineని అప్‌డేట్ చేయాల్సిన సమయం';

  @override
  String get requiredUpdateBody =>
      'ఈ వెర్షన్‌లో ఒక సమస్య ఉంది, దీన్ని ఇలాగే నడవనివ్వలేము. కొనసాగించడానికి అప్‌డేట్ చేయండి. మీ చిత్తుప్రతులు మరియు క్లిప్‌లు ఈ పరికరంలోనే ఉంటాయి.';

  @override
  String get requiredUpdateUnavailableTitle => 'ఈ వెర్షన్‌ను ఇకపై ఉపయోగించలేరు';

  @override
  String get requiredUpdateUnavailableBody =>
      'ఇందులో ఒక సమస్య ఉంది, దీన్ని ఇలాగే నడవనివ్వలేము. ఈ పరికరానికి అప్‌డేట్ ఇంకా కనబడలేదు. తర్వాత మళ్లీ ప్రయత్నించండి లేదా మద్దతును సంప్రదించండి. యాప్‌ను తొలగించకండి, లేకపోతే మీ చిత్తుప్రతులు మరియు క్లిప్‌లు పోతాయి.';

  @override
  String get updateNotNow => 'ఇప్పుడు వద్దు';

  @override
  String get updateAction => 'అప్‌డేట్ చేయండి';

  @override
  String get announcementViewContest => 'పోటీని చూడండి';

  @override
  String get featuredFeedUnavailable =>
      'ఈ ఫీచర్ చేసిన ఫీడ్ ఇక అందుబాటులో లేదు.';

  @override
  String updateNewIn(String version) {
    return '$versionలో కొత్తవి:';
  }

  @override
  String get settingsUpdateAvailable => 'అప్‌డేట్ అందుబాటులో ఉంది';

  @override
  String get soundUploadChooseFile => 'ఆడియో ఫైల్‌ను ఎంచుకోండి';

  @override
  String get soundUploadSupportedFormats => 'AAC, M4A, MP3, WAV లేదా FLAC';

  @override
  String get soundUploadChangeFile => 'మార్చండి';

  @override
  String get soundUploadReuseNotice =>
      'Divine లో ఎవరైనా ఈ సౌండ్‌ను వారి వీడియోల్లో వాడవచ్చు. ప్రతిసారీ మీ పేరు కనిపిస్తుంది.';

  @override
  String get soundUploadShareAction => 'సౌండ్ పంచుకోండి';

  @override
  String get soundUploadShared =>
      'మీ సౌండ్ ప్రచురించబడింది మరియు సౌండ్‌లకు సేవ్ చేయబడింది.';

  @override
  String get soundUploadFailed =>
      'ఆ సౌండ్‌ను పంచుకోవడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get soundUploadSignInFirst => 'సౌండ్ పంచుకోవడానికి సైన్ ఇన్ చేయండి.';

  @override
  String get soundUploadAccountRestricted =>
      'మీ ఖాతా పరిమితం చేయబడింది, కాబట్టి ఈ సౌండ్‌ను పంచుకోలేకపోయాం.';

  @override
  String get savedSoundDeleteConfirmTitle => 'ఈ సౌండ్‌ను తొలగించాలా?';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'ఇది మీది కాబట్టి అందరికీ Divine సౌండ్ జాబితాలు మరియు క్రెడిట్‌ల నుంచి తొలగిపోతుంది. ఆడియో ఫైల్ మాత్రం ప్రస్తుతానికి దాని లింక్‌లోనే ఉంటుంది, ఇప్పటికే దీన్ని వాడిన వీడియోల ఆడియో అలాగే ఉంటుంది.';

  @override
  String get savedSoundDeleteForEveryone => 'అందరికీ తొలగించండి';

  @override
  String get savedSoundRemoveLocallyOnly => 'సౌండ్‌ల నుంచి మాత్రమే తీసివేయండి';

  @override
  String get savedSoundDeleted => 'సౌండ్ తొలగించబడింది';

  @override
  String get savedSoundDeleteFailed =>
      'ఆ సౌండ్‌ను తొలగించడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get savedSoundDeleteFailedNotOwner =>
      'మీరు పంచుకున్న సౌండ్‌లను మాత్రమే తొలగించగలరు.';

  @override
  String get audioPickerTypeGroup => 'ఆడియో';

  @override
  String get soundUploadRetrySaveAction => 'సౌండ్‌లకు మళ్లీ సేవ్ చేయండి';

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
  String get settingsAccountTitle => 'ఖాతా';

  @override
  String get settingsWhatYouSeeTitle => 'మీరు చూసేవి';

  @override
  String get settingsCreateShareTitle => 'సృష్టించండి మరియు పంచుకోండి';

  @override
  String get settingsPrivacySafetyTitle => 'గోప్యత మరియు భద్రత';

  @override
  String get settingsAppPreferencesTitle => 'యాప్ ప్రాధాన్యతలు';

  @override
  String get settingsConnectionsTitle => 'కనెక్షన్‌లు';

  @override
  String get settingsHelpAboutTitle => 'సహాయం మరియు Divine గురించి';

  @override
  String get settingsCreatorToolsSection => 'సృష్టికర్త సాధనాలు';

  @override
  String get settingsNostrNetworkSection => 'Nostr నెట్‌వర్క్';

  @override
  String get settingsAboutDivineSection => 'Divine గురించి';

  @override
  String get settingsAdvancedSection => 'అధునాతన';

  @override
  String get settingsAccountSubtitle => 'సైన్ ఇన్, గుర్తింపు, కీలు, ఖాతా డేటా';

  @override
  String get settingsWhatYouSeeSubtitle =>
      'భాష, శీర్షికలు, వీడియో అమరిక, ఫిల్టర్లు';

  @override
  String get settingsCreateShareSubtitle =>
      'రికార్డింగ్, ప్రచురణ, సృష్టికర్త సాధనాలు';

  @override
  String get settingsPrivacySafetySubtitle =>
      'వినియోగ డేటా, నియంత్రణ, బ్లాక్ చేసిన ఖాతాలు';

  @override
  String get settingsAppPreferencesSubtitle =>
      'రూపం, భాష, నిల్వ, అధునాతన ఎంపికలు';

  @override
  String get settingsConnectionsSubtitle =>
      'యాప్‌లు, రిలేలు, మీడియా సర్వర్లు, అనుమతులు';

  @override
  String get settingsHelpAboutSubtitle =>
      'సహాయం, చట్టపరమైన సమాచారం, యాప్ వివరాలు';

  @override
  String get settingsDiscordTitle => 'మా Discord సర్వర్‌లో చేరండి';

  @override
  String get settingsDiscordSubtitle =>
      'Divine బృందం, కమ్యూనిటీ సభ్యులతో మాట్లాడండి';

  @override
  String get settingsDiscordOpenError => 'Discordను తెరవలేకపోయాం';

  @override
  String listLoopsCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted లూప్‌లు',
      one: '$formatted లూప్',
    );
    return '$_temp0';
  }

  @override
  String peopleListsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count వ్యక్తులు',
      one: '$count వ్యక్తి',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count సభ్యులు',
      one: '$count సభ్యులు',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'అన్నీ చూడండి';

  @override
  String get peopleListsLoadFailed => 'ఈ జాబితాను లోడ్ చేయడం సాధ్యపడలేదు.';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'వ్యక్తులను జాబితాకు జోడిస్తే, వారి సరికొత్త వీడియోలు ఎవరైనా చూడగలిగే ఒకే ఫీడ్‌లోకి వస్తాయి.';

  @override
  String get peopleListsPublicNotice =>
      'ఈ జాబితా పబ్లిక్. దీని పేరు, వివరణ మరియు ఇందులోని వ్యక్తులను ఎవరైనా చూడవచ్చు.';

  @override
  String get peopleListsPeopleLabel => 'వ్యక్తులు';

  @override
  String get peopleListsPeopleNone => 'ఇంకా ఎవరినీ జోడించలేదు';

  @override
  String get peopleListsSessionChanged =>
      'మీ ఖాతా లేదా జాబితా యాక్సెస్ మారింది. కొనసాగించడానికి ఈ పేజీని మళ్లీ తెరవండి.';

  @override
  String get listMemberNamesSeparator => ', ';

  @override
  String listCardSemanticLabel(String name, String visibility, String count) {
    String _temp0 = intl.Intl.selectLogic(
      visibility,
      {
        'private': '$name, ప్రైవేట్, $count',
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
          'పోస్ట్ చేయడం కొనసాగించడానికి క్రాస్‌పోస్టింగ్ సెట్టింగ్‌లలో ఈ ఖాతాలను మళ్లీ కనెక్ట్ చేయండి: $platforms.',
      one:
          'పోస్ట్ చేయడం కొనసాగించడానికి క్రాస్‌పోస్టింగ్ సెట్టింగ్‌లలో $platformsను మళ్లీ కనెక్ట్ చేయండి.',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => 'యంత్ర అనువాదం';

  @override
  String get ideasNeedIdeas => 'ఆలోచనలు కావాలా?';

  @override
  String get ideasHide => 'ఆలోచనలు దాచు';

  @override
  String get ideasFromVideo => 'నా వీడియో నుంచి';

  @override
  String get ideasSurprise => 'నన్ను ఆశ్చర్యపరచు';

  @override
  String get ideasPrepare => 'పరికరంలో సూచనలను సిద్ధం చేయి';

  @override
  String get ideasUnavailable =>
      'వీడియో ఆలోచనలు ఇప్పుడు అందుబాటులో లేవు. నన్ను ఆశ్చర్యపరచు ప్రయత్నించండి.';

  @override
  String get ideasSourceVideo => 'మీ వీడియో ఆధారంగా';

  @override
  String get ideasSourceTranscript => 'మీ లిప్యంతరీకరణ ఆధారంగా';

  @override
  String get ideasSourcePremade => 'కొంచెం స్ఫూర్తి';

  @override
  String get ideasUseBoth => 'రెండూ వాడు';

  @override
  String get ideasMore => 'మరిన్ని ఆలోచనలు';

  @override
  String get ideasGenerateTranscript => 'లిప్యంతరీకరణ సృష్టించు';

  @override
  String get ideasEditTranscript => 'లిప్యంతరీకరణ సవరించు';

  @override
  String get ideasTranscript => 'ఆలోచనల కోసం లిప్యంతరీకరణ';

  @override
  String get ideasTranscriptionNotice =>
      'లిప్యంతరీకరణ Divine సేవను వాడుతుంది; అవసరమైతే పరికరంలో ప్రాసెస్ చేస్తుంది. పదాల సూచనలు మీ ఫోన్‌లోనే ఉంటాయి. ఇది మీ పోస్ట్‌కు ఉపశీర్షికలను జోడించదు.';

  @override
  String get ideasApplied => 'ఆలోచన జోడించబడింది. మీ శైలిని చేర్చండి.';

  @override
  String get ideasUndo => 'రద్దు చేయి';

  @override
  String get ideasTitleOne => 'ఒక చిన్న క్షణం';

  @override
  String get ideasDescriptionOne => 'ఇది పంచుకోవాలనిపించింది.';

  @override
  String get ideasTitleTwo => 'ఇదిగో';

  @override
  String get ideasDescriptionTwo => 'నా రోజులో ఒక చిన్న భాగం.';

  @override
  String get ideasTitleThree => 'మళ్లీ మళ్లీ చూడటానికి';

  @override
  String get ideasDescriptionThree => 'దాచుకోదగిన క్షణం.';

  @override
  String get ideasTitleFour => 'నేను చేసినది';

  @override
  String get ideasDescriptionFour => 'నా నుంచి ఒక చిన్న విషయం.';

  @override
  String get ideasTitleFive => 'పెద్ద వివరణ లేకుండా';

  @override
  String get ideasDescriptionFive => 'ఊరికే పంచుకోవాలనుకున్నాను.';

  @override
  String get ideasTitleSix => 'ఈ రోజులో కొంత';

  @override
  String get ideasDescriptionSix => 'దీన్ని ఇక్కడ వదిలేస్తున్నాను.';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'గదులు, $displayCount చదవని సందేశాలు',
      one: 'గదులు, $displayCount చదవని సందేశం',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'కొత్తవి: $displayCount',
      one: 'కొత్తది: $displayCount',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount చదవని సందేశాలు',
      one: '$displayCount చదవని సందేశం',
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
      other: '$displayCount మంది',
      one: '$displayCount వ్యక్తి',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount సందేశాలు',
      one: '$displayCount సందేశం',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => 'గత 24 గంటల్లో';

  @override
  String get messagesRoomLoading => 'చాట్‌లో చురుకుదనాన్ని చూస్తున్నాం…';

  @override
  String get messagesRoomLoadFailed =>
      'చాట్‌లో చురుకుదనాన్ని లోడ్ చేయలేకపోయాం.';

  @override
  String get messagesRoomEmpty => 'ఇటీవల సందేశాలు లేవు. పలకరించండి.';

  @override
  String get messagesDirect => 'నేరుగా';

  @override
  String get messagesRooms => 'గదులు';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'గదులు ($badge)';
  }

  @override
  String get messagesPublicTestRooms => 'బహిరంగ పరీక్ష గదులు';

  @override
  String get messagesPublicTestDisclosure =>
      'ఈ పరీక్ష గదులు బహిరంగమైనవి. ప్రవేశం ఉన్న ఎవరైనా మీ సందేశాలను చదవగలరు.';

  @override
  String get messagesNoRooms => 'ఇంకా గదులు లేవు';

  @override
  String get messagesRoomConnectionError =>
      'ఈ గదిని చేరుకోవడం సాధ్యపడలేదు. మీ కనెక్షన్‌ని తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get followedHashtagsTitle => 'అనుసరిస్తున్న హ్యాష్‌ట్యాగ్‌లు';

  @override
  String get manageHashtags => 'హ్యాష్‌ట్యాగ్‌లను నిర్వహించండి';

  @override
  String get followedHashtagsEmpty =>
      'హ్యాష్‌ట్యాగ్‌ను ఇక్కడ చూడటానికి దాని పేజీలో అనుసరించండి.';

  @override
  String get soundRequestAction => 'ఈ సౌండ్‌ను అడగండి';

  @override
  String get soundRequestTitle => 'ఎవరో మీ సౌండ్‌ను ఉపయోగించాలనుకుంటున్నారు';

  @override
  String get soundRequestDescription =>
      'ఎవరైనా రీమిక్స్ చేయగలిగేలా ఈ వీడియో సౌండ్‌ను మళ్లీ ఉపయోగించడానికి అనుమతించండి.';

  @override
  String get soundRequestEnable => 'సౌండ్‌ను మళ్లీ ఉపయోగించడానికి అనుమతించండి';

  @override
  String get soundRequestSent => 'సౌండ్ కోసం అభ్యర్థన పంపబడింది';

  @override
  String get soundReadyTitle => 'మీరు అడిగిన సౌండ్ సిద్ధంగా ఉంది';

  @override
  String get soundReadyDescription =>
      'దీన్ని మీ తదుపరి వీడియోలో ఉపయోగించండి లేదా మీ సౌండ్ లైబ్రరీలో సేవ్ చేయండి.';

  @override
  String get soundReadyUse => 'ఈ సౌండ్‌ను ఉపయోగించండి';

  @override
  String get soundReadySave => 'నా సౌండ్స్‌లో సేవ్ చేయండి';

  @override
  String get soundRequestSaved => 'సేవ్ చేయబడింది';

  @override
  String get inboxRequestsMarkAllReadShort =>
      'అన్నింటినీ చదివినట్లు గుర్తించండి';

  @override
  String get inboxRequestsDismissed => 'పక్కన పెట్టినవి';

  @override
  String get inboxRequestsDismissedEmpty => 'పక్కన పెట్టిన సంభాషణలు లేవు';

  @override
  String get inboxRequestDismiss => 'పక్కన పెట్టండి';

  @override
  String get inboxRequestRestore => 'తిరిగి తీసుకురండి';

  @override
  String get inboxThreadMarkRead => 'చదివినట్లు గుర్తించండి';

  @override
  String get inboxThreadMarkedRead => 'చదివినట్లు గుర్తించబడింది';

  @override
  String get videoEditorLayoutLabel => 'లేఅవుట్';

  @override
  String get videoEditorOpenLayoutSemanticLabel =>
      'క్లిప్‌లను స్ప్లిట్ స్క్రీన్‌లో అమర్చండి';

  @override
  String get videoEditorMakeSquareLabel => 'స్క్వేర్';

  @override
  String get videoEditorMakeVerticalLabel => 'నిలువు';

  @override
  String get videoEditorMakeSquareSemanticLabel =>
      'వీడియోను స్క్వేర్‌గా మార్చండి';

  @override
  String get videoEditorMakeVerticalSemanticLabel =>
      'వీడియోను నిలువుగా మార్చండి';

  @override
  String get videoEditorMadeSquareAnnouncement =>
      'వీడియో ఇప్పుడు స్క్వేర్‌గా ఉంది';

  @override
  String get videoEditorMadeVerticalAnnouncement =>
      'వీడియో ఇప్పుడు నిలువుగా ఉంది';

  @override
  String get videoEditorLayoutTitle => 'లేఅవుట్';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'లేఅవుట్‌ను మూసివేయండి';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'లేఅవుట్‌ను ఉంచండి';

  @override
  String get videoEditorLayoutPresetSideBySide => 'పక్కపక్కనే';

  @override
  String get videoEditorLayoutPresetStacked => 'ఒకదానిపై ఒకటి';

  @override
  String get videoEditorLayoutPresetThreeStacked => 'మూడు వరుసలు';

  @override
  String get videoEditorLayoutPresetOneOverTwo => 'పైన ఒకటి, కింద రెండు';

  @override
  String get videoEditorLayoutPresetGrid => 'నాలుగు గడుల గ్రిడ్';

  @override
  String get videoEditorLayoutPresetThreeColumns => 'మూడు పక్కపక్కనే';

  @override
  String get videoEditorLayoutPresetTwoOverOne => 'పైన రెండు, కింద ఒకటి';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => 'ఎడమ ఒకటి, కుడి రెండు';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => 'ఎడమ రెండు, కుడి ఒకటి';

  @override
  String get videoEditorLayoutPresetOneOverThree => 'పైన ఒకటి, కింద మూడు';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft =>
      'పిక్చర్ ఇన్ పిక్చర్, ఎడమ పైన';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      'పిక్చర్ ఇన్ పిక్చర్, కుడి పైన';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      'పిక్చర్ ఇన్ పిక్చర్, ఎడమ కింద';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      'పిక్చర్ ఇన్ పిక్చర్, కుడి కింద';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide => 'వాలుగా పక్కపక్కనే';

  @override
  String get videoEditorLayoutPresetSlantedStacked => 'వాలుగా ఒకదానిపై ఒకటి';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked => 'మూడు వాలు వరుసలు';

  @override
  String get videoEditorLayoutPresetFourColumns => 'నాలుగు పక్కపక్కనే';

  @override
  String get videoEditorLayoutPresetFourStacked => 'నాలుగు వరుసలు';

  @override
  String get videoEditorLayoutPresetThreeOverOne => 'పైన మూడు, కింద ఒకటి';

  @override
  String get videoEditorLayoutPresetOneBesideThree => 'ఎడమ ఒకటి, కుడి మూడు';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => 'ఎడమ మూడు, కుడి ఒకటి';

  @override
  String get videoEditorLayoutPresetCircleTopLeft => 'గుండ్రని విండో, ఎడమ పైన';

  @override
  String get videoEditorLayoutPresetCircleTopRight =>
      'గుండ్రని విండో, కుడి పైన';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft =>
      'గుండ్రని విండో, ఎడమ కింద';

  @override
  String get videoEditorLayoutPresetCircleBottomRight =>
      'గుండ్రని విండో, కుడి కింద';

  @override
  String get videoEditorLayoutPresetTwoCircles => 'రెండు గుండ్రని విండోలు';

  @override
  String get videoEditorLayoutPresetThreeCircles => 'మూడు గుండ్రని విండోలు';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'గడి $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'గడి $number, ఖాళీ';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel =>
      'గడిలోని క్లిప్‌ను భర్తీ చేయండి';

  @override
  String get videoEditorLayoutRemoveClipLabel =>
      'గడి నుండి క్లిప్‌ను తీసివేయండి';

  @override
  String get videoEditorLayoutGapLabel => 'ఖాళీ స్థలం';

  @override
  String get videoEditorLayoutBorderColorLabel => 'అంచు రంగు';

  @override
  String get videoEditorLayoutApplying => 'మీ లేఅవుట్‌ను అమర్చుతోంది…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'దశ $step / $count';
  }

  @override
  String get videoEditorLayoutFailed =>
      'లేఅవుట్‌ను ఉంచలేకపోయాము. మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      'కొన్ని క్లిప్‌లు సరిపోలేదు — అన్ని గడులు నిండిపోయాయి.';

  @override
  String userRowPosted(String time) {
    return '$time పోస్ట్ చేయబడింది';
  }

  @override
  String get inboxActionLeaveGroup => 'గ్రూప్ నుండి నిష్క్రమించండి';

  @override
  String get inboxGroupMemberNamesSeparator => ', ';

  @override
  String get inboxGroupMembers => 'గ్రూప్ సభ్యులు';

  @override
  String get inboxRenameGroup => 'గ్రూప్ పేరు మార్చండి';

  @override
  String get inboxGroupNameLabel => 'గ్రూప్ పేరు';

  @override
  String get inboxRenameGroupSave => 'సేవ్ చేయండి';

  @override
  String get inboxRenameGroupFailed =>
      'గ్రూప్ పేరు మార్చడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'మీరు గ్రూప్ పేరును “$name”గా మార్చారు';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender గ్రూప్ పేరును “$name”గా మార్చారు';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'గ్రూప్ పేరు “$name”గా మారింది';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => 'గ్రూప్ నుండి నిష్క్రమించాలా?';

  @override
  String get inboxLeaveGroupConfirmBody =>
      'ఇది మీ ఇన్‌బాక్స్ నుండి తొలగిపోతుంది, కొత్త సందేశాలు దీన్ని తిరిగి తీసుకురావు. మళ్లీ చేరడానికి ఇందులో మళ్లీ రాయండి. ఇతరులకు తెలియజేయబడదు.';

  @override
  String get inboxLeaveGroupConfirmConfirm => 'నిష్క్రమించు';

  @override
  String get inboxLeftGroup => 'గ్రూప్ నుండి నిష్క్రమించారు';

  @override
  String get listPrivateConversionTooLarge =>
      'ఈ జాబితాను ప్రైవేట్‌గా చేయడానికి ఇది చాలా పెద్దది. ముందుగా కొన్ని వీడియోలను తీసివేయండి. మీ మార్పులు ఇక్కడే ఉంటాయి, ఇంకా సేవ్ కాలేదు.';

  @override
  String get listsDiscoveryLoadingLabel => 'జాబితాలను లోడ్ చేస్తోంది';

  @override
  String get listsDiscoveryEmpty =>
      'ఈసారి జాబితాలు ఏవీ దొరకలేదు. రిఫ్రెష్ చేయడానికి లాగండి.';

  @override
  String get listSearchPeopleUnavailable =>
      'ప్రస్తుతం వ్యక్తుల జాబితాలు అందుబాటులో లేవు.';

  @override
  String get listSearchVideosUnavailable =>
      'ప్రస్తుతం వీడియో జాబితాలు అందుబాటులో లేవు.';

  @override
  String get authAccountCleanupFailed =>
      'మునుపటి ఖాతా డేటాను తొలగించలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get peopleListsAddPeopleSearchHint => 'వ్యక్తులను శోధించండి';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return '$nameని జాబితా నుండి తీసివేయండి';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      'జాబితాను నవీకరించడం సాధ్యపడలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return '$nameని జాబితాకు జోడించండి';
  }

  @override
  String get listMakePublicLabel => 'పబ్లిక్‌గా చేయండి';

  @override
  String get listMakePublicSubtitle => 'ఇతరులు ఈ జాబితాను చూడనివ్వండి';

  @override
  String get listVideoNotAdded =>
      'మీ జాబితా సృష్టించబడింది, కానీ ఈ వీడియో జోడించబడలేదు.';

  @override
  String get listPrivateCollaboratorsWarning =>
      'ఈ జాబితాను ప్రైవేట్‌గా మార్చితే దాని సహకారులను కూడా తొలగిస్తుంది.';

  @override
  String get listVideoPendingSync =>
      'మీ జాబితా, వీడియో ఇక్కడ సేవ్ అయ్యాయి. వీడియో సింక్ కావడానికి వేచి ఉంది.';

  @override
  String get listRetrySync => 'ఇప్పుడే సింక్ చేయండి';

  @override
  String get listRelayBlocked =>
      'రిలే ఈ మార్పును తిరస్కరించింది. మీరు చేసిన సవరణలు ఈ పరికరంలో సేవ్ అయ్యాయి.';

  @override
  String get listConflictNotice =>
      'ఈ జాబితా మరోచోట మార్చబడింది. ఈ పరికరంలో మీరు చేసిన మార్పులు ఇంకా ఇక్కడ భద్రంగా ఉన్నాయి.';

  @override
  String get listUseLatestVersion => 'తాజాగా సమకాలీకరించిన జాబితాను వాడండి';

  @override
  String get listDiscardDraftConfirmation =>
      'ఇది ఈ పరికరంలో మీరు చేసిన మార్పులను తొలగించి, తాజాగా సమకాలీకరించిన జాబితాతో భర్తీ చేస్తుంది.';

  @override
  String get listDiscardLocalEdits => 'ఈ పరికరంలోని మార్పులను తొలగించండి';

  @override
  String get listPermissionsUnconfirmed =>
      'ఈ మార్పును నిర్ధారించలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get listRecoveryPending =>
      'ఈ జాబితాలో సమకాలీకరణ కోసం వేచి ఉన్న మార్పులు ఉన్నాయి.';

  @override
  String get listPermissionsRecoveryPending =>
      'మీ మార్పు ఆమోదించబడింది. దాన్ని సేవ్ చేయడం పూర్తి చేయడానికి ఇప్పుడే సింక్ చేయండి నొక్కండి. అప్పటి వరకు సవరణ నిలిపివేయబడుతుంది.';

  @override
  String get listRecoveryReadOnly =>
      'వీడియో జాబితాల్లో సేవ్ చేసిన కొన్ని మార్పులను పునరుద్ధరించాలి. మీరు వీడియో జాబితాలను చూడవచ్చు, కానీ సవరించడం తాత్కాలికంగా నిలిపివేయబడింది.';

  @override
  String get listAddToLists => 'జాబితాలకు జోడించండి';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'మీ ఖాతాను తొలగించే ప్రక్రియ కొనసాగుతోంది, కానీ మేము సైన్ అవుట్‌ను పూర్తి చేయలేకపోయాము. మళ్లీ ప్రయత్నించండి.';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'మీ Divine ఖాతా తొలగించబడింది, కానీ మీరు ఈ పరికరంలో ఇంకా సైన్ ఇన్ అయి ఉన్నారు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get videoEditorLoopRepairSmoothed => 'లూప్ సాఫీగా మారింది';

  @override
  String get videoEditorLoopRepairProgress => 'మీ లూప్‌ను సమలేఖనం చేస్తున్నాం…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'లూప్ సాఫీగా మారింది. $seconds సె. తొలగించాం.';
  }

  @override
  String get notificationFromDivine => 'Divine నుండి';

  @override
  String get announcementUnavailable => 'ఈ ప్రకటన ఇకపై అందుబాటులో లేదు.';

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
  String get creatorHighlightLabel => 'ఈ రోజు మీ హైలైట్';

  @override
  String creatorHighlightCreatedToday(int count) {
    return 'ఈ రోజు మీరు సృష్టించిన వీడియోలు: $count.';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return 'ఈ వారం మీరు సృష్టించిన రోజులు: $count. ఇలాగే కొనసాగించండి.';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'ఈ వారం మీరు పోస్ట్ చేసిన వీడియోలకు ఇప్పటివరకు వచ్చిన మొత్తం వీక్షణలు: $countString.';
  }

  @override
  String get creatorHighlightTopVideo =>
      'ఈ వారం మీరు పోస్ట్ చేసిన వీడియోల్లో అత్యధికంగా చూసిన వీడియో';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'ఇప్పటివరకు వీక్షణలు: $countString, ఇంకా కొనసాగుతున్నాయి.';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'ఈ వారం మీరు పోస్ట్ చేసిన వీడియోలకు ఇప్పటివరకు వచ్చిన మొత్తం ఇష్టాలు: $countString.';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'ఈ వారం మీరు పోస్ట్ చేసిన వీడియోలకు ఇప్పటివరకు వచ్చిన మొత్తం వ్యాఖ్యలు: $countString.';
  }

  @override
  String get creatorHighlightAnalytics => 'మీ గణాంకాలను చూడండి';

  @override
  String get creatorHighlightInvite => 'మీ స్నేహితులను ఆహ్వానించండి';

  @override
  String get inviteFriendsTitle => 'మీ స్నేహితులను ఆహ్వానించండి';

  @override
  String get inviteFriendsMessageLabel => 'మీ సందేశం';

  @override
  String get inviteFriendsDefaultMessage =>
      'Vine గుర్తుందా? మళ్లీ వచ్చింది, పైగా AIని నిషేధించారు!';

  @override
  String inviteFriendsLinkNote(String url) {
    return 'మీ లింక్ చివర్లో జోడించబడుతుంది: $url';
  }

  @override
  String get inviteFriendsShare => 'భాగస్వామ్యం చేయండి';

  @override
  String get inviteFriendsShareFailed =>
      'షేరింగ్‌ను తెరవలేకపోయాము. దయచేసి మళ్లీ ప్రయత్నించండి.';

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
      'కలిసి వీడియో చేద్దాం! Divine తెరిచి, నా రూమ్‌లో చేరి, మీ భాగాన్ని చిత్రీకరించండి.';

  @override
  String get collabRoomJoinDmBody =>
      'నేను ఉన్నాను! నా భాగాన్ని చిత్రీకరించడానికి ఎదురుచూస్తున్నాను.';

  @override
  String get collabRoomDeclineDmBody => 'ఈసారి రాలేను. ఆనందించండి!';

  @override
  String get collabRoomLeaveDmBody => 'మన వీడియో రూమ్ నుండి బయటకు వచ్చాను.';

  @override
  String get collabRoomStartedDmBody =>
      'చిత్రీకరణ మొదలైంది! Divine తెరిచి మీ భాగాన్ని చిత్రీకరించండి.';

  @override
  String get collabRoomPostedDmBody =>
      'మన వీడియో ప్రచురితమైంది! భాగమైనందుకు ధన్యవాదాలు.';

  @override
  String get collabRoomCancelledDmBody => 'మన వీడియో రూమ్‌ను రద్దు చేశాను.';

  @override
  String get collabRoomUpdatedDmBody =>
      'మన వీడియో రూమ్‌లో మార్పు వచ్చింది. చూడటానికి Divine తెరవండి.';

  @override
  String get collabRoomCameraMode => 'కలిసి';

  @override
  String get collabRoomTitle => 'కలిసి చేయండి';

  @override
  String get collabRoomMissing => 'ఈ రూమ్ ఇక లేదు.';

  @override
  String get collabRoomYou => 'మీరు';

  @override
  String get collabRoomHost => 'హోస్ట్';

  @override
  String get collabRoomStatusInvited => 'ఆహ్వానించబడ్డారు';

  @override
  String get collabRoomStatusJoined => 'చేరారు';

  @override
  String get collabRoomStatusPartIn => 'భాగం వచ్చింది';

  @override
  String get collabRoomStatusDeclined => 'రాలేరు';

  @override
  String get collabRoomStatusLeft => 'వెళ్లిపోయారు';

  @override
  String get collabRoomStatusRemoved => 'ఈసారి లేరు';

  @override
  String get collabRoomPickLayout => 'లేఅవుట్ ఎంచుకోండి';

  @override
  String get collabRoomStartButton => 'చిత్రీకరణ ప్రారంభించండి';

  @override
  String get collabRoomStartHint =>
      'ఎవరైనా చేరగానే ప్రారంభించండి. అప్పటికి చేరనివారు ఈసారి పాల్గొనరు.';

  @override
  String get collabRoomWaitingForHost =>
      'హోస్ట్ చిత్రీకరణ మొదలుపెట్టడం కోసం వేచి ఉంది.';

  @override
  String get collabRoomJoinButton => 'చేరండి';

  @override
  String get collabRoomLeaveButton => 'రూమ్ నుండి బయటకు వెళ్లండి';

  @override
  String get collabRoomFilmPartButton => 'నా భాగాన్ని చిత్రీకరించండి';

  @override
  String get collabRoomRefilmPartButton => 'మళ్లీ చిత్రీకరించండి';

  @override
  String get collabRoomFilmHint =>
      'ప్రతి ఒక్కరూ తమ భాగాన్ని తామే చిత్రీకరిస్తారు. అది మీ గడి ఆకారానికి కత్తిరించబడుతుంది.';

  @override
  String get collabRoomComposeButton => 'కలపండి';

  @override
  String get collabRoomComposeWaiting => 'అందరి భాగాల కోసం వేచి ఉంది.';

  @override
  String get collabRoomSoundHint =>
      'ఒక భాగం శబ్దాన్ని వాడటానికి దాన్ని తాకండి.';

  @override
  String get collabRoomSoundSemanticLabel => 'ఈ భాగం శబ్దాన్ని వాడండి';

  @override
  String get collabRoomRemoveMember => 'తీసివేయండి';

  @override
  String get collabRoomCancelButton => 'రద్దు చేయండి';

  @override
  String get collabRoomCancelConfirmTitle => 'ఈ వీడియోను రద్దు చేయాలా?';

  @override
  String get collabRoomCancelConfirmBody => 'రూమ్ అందరికీ మూసివేయబడుతుంది.';

  @override
  String get collabRoomPickNewLayout =>
      'ఎవరో వెళ్లిపోయారు. మిగిలినవారికి సరిపోయే లేఅవుట్ ఎంచుకోండి.';

  @override
  String get collabRoomPickLayoutForAll =>
      'ఎవరో చేరారు. అందరికీ సరిపోయే లేఅవుట్ ఎంచుకోండి.';

  @override
  String get collabRoomComposing => 'కలుపుతోంది…';

  @override
  String get collabRoomComposeFailed =>
      'వీడియోను కలపలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get collabRoomPosted => 'ఈ వీడియో ప్రచురితమైంది. అందరూ బాగా చేశారు!';

  @override
  String get collabRoomCancelled => 'ఈ రూమ్ రద్దు చేయబడింది.';

  @override
  String get collabRoomActionFailed =>
      'అది పంపబడలేదు. మీ కనెక్షన్ చూసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get collabRoomRemovedYou => 'ఈసారి మీరు ఇందులో లేరు.';

  @override
  String get collabRoomDeclinedYou => 'మీరు ఈసారి నిరాకరించారు.';

  @override
  String get collabRoomPartSent =>
      'మీ భాగం చేరింది. హోస్ట్ అన్నింటినీ కలుపుతారు.';

  @override
  String get collabRoomPartTitle => 'మీ భాగం';

  @override
  String get collabRoomPartRendering => 'మీ భాగాన్ని సిద్ధం చేస్తోంది…';

  @override
  String get collabRoomPartRenderFailed => 'మీ భాగాన్ని సిద్ధం చేయలేకపోయాం.';

  @override
  String get collabRoomPartSendButton => 'నా భాగాన్ని పంపండి';

  @override
  String collabRoomPartUploading(String progress) {
    return 'మీ భాగాన్ని అప్‌లోడ్ చేస్తోంది… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'అప్‌లోడ్ అయింది. పంపడానికి సిద్ధం.';

  @override
  String get collabRoomInviteAgain => 'మళ్లీ ఆహ్వానించండి';

  @override
  String get collabRoomLeaveConfirmTitle => 'ఈ రూమ్ నుండి వెళ్లాలా?';

  @override
  String get collabRoomLeaveConfirmBody =>
      'హోస్ట్ మాత్రమే మిమ్మల్ని మళ్లీ ఆహ్వానించగలరు.';

  @override
  String get collabRoomPartSendFailed =>
      'మీ భాగాన్ని పంపలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get collabRoomLobbyTitle => 'కలిసి వీడియో చేయండి';

  @override
  String get collabRoomLobbyBody =>
      'గరిష్టంగా 3 మంది స్నేహితులను ఆహ్వానించండి. ప్రతి ఒక్కరూ తమ భాగాన్ని చిత్రీకరిస్తారు, అన్నీ ఒక స్ప్లిట్-స్క్రీన్ వీడియోగా కలుస్తాయి.';

  @override
  String get collabRoomLobbyBodyShort =>
      'గరిష్టంగా 3 మంది స్నేహితులు. ఒకే స్ప్లిట్-స్క్రీన్ వీడియో.';

  @override
  String get collabRoomLobbyInvite => 'స్నేహితులను ఆహ్వానించండి';

  @override
  String get collabRoomInvitePickerTitle => 'ఎవరు ఉన్నారు?';

  @override
  String get collabRoomTileHosting => 'మీ రూమ్';

  @override
  String get collabRoomTileGuest => 'స్నేహితుని రూమ్';

  @override
  String collabRoomTileOwner(String name) {
    return '$name రూమ్';
  }

  @override
  String get collabRoomTileInvited => 'మీకు ఆహ్వానం వచ్చింది';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'భాగాలు చిత్రీకరించబడుతున్నాయి · $totalలో $done';
  }

  @override
  String get collabRoomPhaseLobby => 'ఇతరులు చేరడం కోసం వేచి ఉంది';

  @override
  String get collabRoomPhaseReady => 'చిత్రీకరణకు సిద్ధం';

  @override
  String get collabRoomPhaseWaitingForHost =>
      'హోస్ట్ చిత్రీకరణ మొదలుపెట్టడం కోసం వేచి ఉంది';

  @override
  String get collabRoomCreateFailed =>
      'ఆహ్వానాలను పంపలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get collabRoomInviteCardTitle => 'కలిసి వీడియో చేద్దాం';

  @override
  String get collabRoomInviteCardBody =>
      'రూమ్‌లో చేరండి, ప్రతి ఒక్కరూ తమ భాగాన్ని చిత్రీకరిస్తారు.';

  @override
  String get collabRoomOpenButton => 'రూమ్ తెరవండి';

  @override
  String get collabRoomCallMute => 'మ్యూట్ చేయండి';

  @override
  String get collabRoomCallUnmute => 'అన్‌మ్యూట్ చేయండి';

  @override
  String get collabRoomCallCameraOn => 'కెమెరా ఆన్ చేయండి';

  @override
  String get collabRoomCallCameraOff => 'కెమెరా ఆఫ్ చేయండి';

  @override
  String get collabRoomCallConnecting => 'మీ కాల్ కనెక్ట్ అవుతోంది…';

  @override
  String get collabRoomCallFailed =>
      'కాల్ ప్రారంభించలేకపోయాం. Divine మీ మైక్రోఫోన్ వాడగలదో చూడండి.';

  @override
  String get collabRoomCallUnreachable =>
      'ఇతరులను చేరుకోలేకపోయాం. మీ కనెక్షన్ చూసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get collabRoomCallJoin => 'కాల్‌లో చేరండి';

  @override
  String get collabRoomCallCameraFailed => 'మీ కెమెరా ఆన్ చేయలేకపోయాం.';

  @override
  String get collabRoomCallMuted => 'మ్యూట్ అయింది';

  @override
  String get collabRoomSwapSeatHint =>
      'స్థానాలు మార్చుకోవడానికి లేఅవుట్‌లో రెండు చోట్ల తాకండి.';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'ఈ స్థానాన్ని మార్చండి';

  @override
  String get collabRoomArrangementSideBySide => 'పక్కపక్కనే';

  @override
  String get collabRoomArrangementSeries => 'ఒకదాని తర్వాత ఒకటి';

  @override
  String get collabRoomPartLengthLabel => 'ప్రతి భాగం';

  @override
  String get collabRoomSwapOrderHint =>
      'క్రమాన్ని మార్చడానికి రెండు భాగాలను తాకండి.';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'ప్రతి ఒక్కరూ తమ భాగాన్ని $seconds సె. వరకు చిత్రీకరిస్తారు. భాగాలు ఒకదాని తర్వాత ఒకటి ప్లే అవుతాయి.';
  }

  @override
  String get collabRoomSeriesReadyHint =>
      'అన్ని భాగాలు వచ్చాయి. వాటిని కలపండి!';

  @override
  String get badgeDiscoveryTitle => 'బ్యాడ్జ్‌లు ప్రజలను కలుపుతాయి';

  @override
  String get badgeDiscoveryBody =>
      'ఎవరైనా బ్యాడ్జ్‌లను సృష్టించి అందించవచ్చు. మీ ప్రొఫైల్‌లో ఏవి కనిపించాలో మీరే ఎంచుకుంటారు. ఒక బ్యాడ్జ్‌ను అన్వేషించి, దాని కమ్యూనిటీని తెలుసుకుని, అందులోని వ్యక్తులను ఫాలో అవ్వండి.';

  @override
  String get badgeDiscoveryMyBadges => 'నా బ్యాడ్జ్‌లు';

  @override
  String get badgeDiscoveryEmpty =>
      'ఇంకా కమ్యూనిటీలు కనుగొనబడలేదు. మళ్లీ ప్రయత్నించడానికి కిందికి లాగండి.';

  @override
  String get badgeCommunityFollowHint =>
      'కమ్యూనిటీ వీడియోలను మీ ఫాలోయింగ్ ఫీడ్‌కు జోడిస్తుంది. వ్యక్తులను విడివిడిగా ఫాలో అవ్వండి.';

  @override
  String get badgeOfficialLabel => 'అధికారికం';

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
    return '$websiteలో మరింత తెలుసుకోండి';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return '$badgeName వీడియోలు';
  }

  @override
  String get menuBarEdit => 'సవరణ';

  @override
  String get menuBarUndo => 'అన్డు';

  @override
  String get menuBarRedo => 'పునరావృతం';

  @override
  String get menuBarCut => 'కత్తిరించండి';

  @override
  String get menuBarCopy => 'కాపీ';

  @override
  String get menuBarPaste => 'అతికించండి';

  @override
  String get menuBarSelectAll => 'అన్నీ ఎంచుకోండి';

  @override
  String get menuBarView => 'వీక్షణ';

  @override
  String get menuBarVideo => 'వీడియో';

  @override
  String get menuBarPreviousVideo => 'మునుపటి వీడియో';

  @override
  String get menuBarNextVideo => 'తదుపరి వీడియో';

  @override
  String get menuBarPlayPause => 'ప్లే/పాజ్';

  @override
  String get menuBarMute => 'మ్యూట్ చేయండి';

  @override
  String get menuBarUnmute => 'అన్‌మ్యూట్ చేయండి';

  @override
  String get menuBarWindow => 'విండో';

  @override
  String get menuBarHelp => 'సహాయం';

  @override
  String get emailConfirmationTitle => 'మీ ఇమెయిల్‌ను నిర్ధారించండి';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return 'మేము $email కి ఒక లింక్ పంపాము. సందేశాలను అన్‌లాక్ చేయడానికి, మీ ఖాతాలోకి ఎప్పుడైనా తిరిగి రాగలిగేలా చూసుకోవడానికి దాన్ని నొక్కండి.';
  }

  @override
  String get emailConfirmationResendButton => 'ఇమెయిల్‌ను మళ్లీ పంపండి';

  @override
  String emailConfirmationNotice(String email) {
    return 'మీరు లోపలికి వచ్చేశారు! మీ ఖాతాను నిర్ధారించడానికి $email ని చూడండి.';
  }

  @override
  String get emailConfirmationResendSent =>
      'నిర్ధారణ అభ్యర్థన అందింది. మీ ఇన్‌బాక్స్ చూడండి.';

  @override
  String get emailConfirmationResendFailed =>
      'దాన్ని పంపలేకపోయాము. కాసేపటి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get emailConfirmationMessagesTitle =>
      'సందేశాలు పంపడం మొదలుపెట్టడానికి మీ ఇమెయిల్‌ను నిర్ధారించండి';

  @override
  String emailConfirmationMessagesBody(String email) {
    return 'మేము $email కి పంపిన లింక్‌ను నొక్కండి. ఆ తర్వాత సందేశాలు పూర్తిగా మీవే.';
  }

  @override
  String get emailConfirmationCheckInbox =>
      'నిర్ధారణ లింక్ కోసం మీ ఇన్‌బాక్స్‌ను చూడండి.';

  @override
  String get emailConfirmationDone =>
      'ఇమెయిల్ నిర్ధారించబడింది. సందేశాలు అన్‌లాక్ అయ్యాయి.';

  @override
  String get emailConfirmationLinkConfirmed => 'ఇమెయిల్ నిర్ధారించబడింది.';

  @override
  String get emailConfirmationAddEmailTitle => 'ఇమెయిల్‌ను జోడించండి';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      'ప్రస్తుతం మీ ఖాతాకు ఇమెయిల్ లేదు. ఎప్పుడైనా తిరిగి లోపలికి రాగలిగేలా ఒక ఇమెయిల్‌ను జోడించండి.';

  @override
  String get emailConfirmationAddEmailButton => 'ఇమెయిల్ జోడించండి';

  @override
  String get emailConfirmationSendBlocked =>
      'సందేశాలు పంపడానికి మీ ఇమెయిల్‌ను నిర్ధారించండి.';

  @override
  String get emailConfirmationCapReached =>
      'కొత్త ఖాతాలకు గంటకు ఉన్న పరిమితి ఇదే. దాన్ని తొలగించడానికి మీ ఇమెయిల్‌ను నిర్ధారించండి.';

  @override
  String get findPeopleTitle => 'వ్యక్తులను కనుగొనండి';

  @override
  String get findPeopleDescription =>
      'చురుకైన సృష్టికర్తలను, పునరుద్ధరించిన Vine ఆర్కైవ్‌లను అనుసరించండి.';

  @override
  String get findPeopleSuggested => 'మీ కోసం సూచించబడింది';

  @override
  String get findPeopleArchive => 'పునరుద్ధరించిన Vine ఆర్కైవ్';

  @override
  String get findPeopleEmpty =>
      'ప్రస్తుతానికి మరిన్ని సూచనలు లేవు. ఎవరినైనా వెతకండి.';

  @override
  String get findPeopleDismiss => 'సూచనను తీసివేయండి';

  @override
  String get findPeopleLoadMore => 'మరిన్ని లోడ్ చేయండి';

  @override
  String get findPeopleContinueWatching => 'చూడటం కొనసాగించండి';

  @override
  String get settingsSearchHint => 'సెట్టింగ్‌లలో వెతుకు';

  @override
  String get settingsSearchNoResults =>
      'సెట్టింగ్‌లు కనుగొనబడలేదు. మరో పదంతో ప్రయత్నించు.';

  @override
  String get settingsSearchTextSizeKeywords =>
      'ఫాంట్ పరిమాణం జూమ్ పెద్ద అక్షరాలు చిన్న అక్షరాలు యాక్సెసిబిలిటీ';

  @override
  String get settingsSearchAppearanceKeywords =>
      'థీమ్ చీకటి మోడ్ కాంతి మోడ్ రంగులు';

  @override
  String get libraryBackupTitle => 'లైబ్రరీ బ్యాకప్';

  @override
  String get settingsStorageBackupDescription =>
      'మీ క్లిప్‌లు మరియు చిత్తుప్రతులను మరో పరికరానికి తరలించండి. వాటి కంటెంట్ ఆధారాలు కూడా వాటితో వస్తాయి.';

  @override
  String get settingsStorageBackupButton =>
      'బ్యాకప్ చేయండి లేదా పునరుద్ధరించండి';

  @override
  String get libraryBackupIntro =>
      'మీ క్లిప్‌లు మరియు చిత్తుప్రతులను ఒకే ఫైల్‌లో సేవ్ చేసి, మరో పరికరంలో పునరుద్ధరించండి. కంటెంట్ ఆధారాలు మీ క్లిప్‌లతోనే ఉంటాయి.';

  @override
  String get libraryBackupEncryptionNote =>
      'ఫైల్ ఎన్‌క్రిప్ట్ చేయబడింది. మీ ఖాతా మాత్రమే దాన్ని తెరవగలదు.';

  @override
  String get libraryBackupBackUpButton => 'లైబ్రరీని బ్యాకప్ చేయండి';

  @override
  String get libraryBackupRestoreButton => 'బ్యాకప్ నుండి పునరుద్ధరించండి';

  @override
  String get libraryBackupPreparing => 'మీ లైబ్రరీని సిద్ధం చేస్తోంది…';

  @override
  String get libraryBackupWriting => 'బ్యాకప్‌ను సేవ్ చేస్తోంది…';

  @override
  String get libraryBackupReading => 'బ్యాకప్‌ను తెరుస్తోంది…';

  @override
  String get libraryBackupRestoring => 'లైబ్రరీని పునరుద్ధరిస్తోంది…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$totalలో $done';
  }

  @override
  String get libraryBackupKeepOpen => 'పూర్తయ్యే వరకు Divineను తెరిచి ఉంచండి.';

  @override
  String get libraryBackupSavedTitle => 'బ్యాకప్ సేవ్ చేయబడింది';

  @override
  String get libraryBackupRestoredTitle => 'లైబ్రరీ పునరుద్ధరించబడింది';

  @override
  String get libraryBackupSizeLabel => 'పరిమాణం';

  @override
  String get libraryBackupLeftOutTitle => 'కొన్ని క్లిప్‌లు బ్యాకప్‌లో చేరవు';

  @override
  String get libraryBackupLeftOutIntro =>
      'కంటెంట్ ఆధారాలు ఉన్న క్లిప్‌లు, అన్ని క్లిప్‌లకు ఆధారాలు ఉన్న చిత్తుప్రతులు మాత్రమే బ్యాకప్‌లో ఉంటాయి, తద్వారా పునరుద్ధరించిన ప్రతిదీ Divineతో చిత్రీకరించబడిందని రుజువు చేస్తూనే ఉంటుంది. వీటిని చేర్చలేము:';

  @override
  String get libraryBackupLeftOutLabel => 'వదిలేసిన క్లిప్‌లు';

  @override
  String get libraryBackupBackUpRestButton => 'మిగిలినవాటిని బ్యాకప్ చేయండి';

  @override
  String get libraryBackupNothingLeft => 'ఇంకా ఏదీ బ్యాకప్‌లో చేరదు.';

  @override
  String get libraryBackupLeftOutMissingFootage =>
      'దీని వీడియో ఫైల్ ఇప్పుడు ఈ పరికరంలో లేదు.';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      'దీని కంటెంట్ ఆధారాలను ఇప్పుడు జోడించలేకపోయాం, బహుశా మీరు ఆఫ్‌లైన్‌లో ఉన్నందువల్ల. దీన్ని చేర్చడానికి తర్వాత మళ్లీ బ్యాకప్ చేయండి.';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'Divine యొక్క ఈ వెర్షన్ కంటెంట్ ఆధారాలను జోడించలేదు.';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'స్టాప్-మోషన్ క్లిప్‌లు ఫోటోలతో తయారవుతాయి, ఫోటోలు కంటెంట్ ఆధారాలను మోయలేవు.';

  @override
  String get libraryBackupLeftOutNoProof =>
      'దీనికి కంటెంట్ ఆధారాలు లేవు, Divine వాటిని తర్వాత జోడించలేదు.';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'దీని కంటెంట్ ఆధారాలు ఇది Divineతో చిత్రీకరించబడిందని నిర్ధారించవు.';

  @override
  String get libraryBackupLeftOutDraftsLabel => 'వదిలేసిన చిత్తుప్రతులు';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'దీనిలోని ఒక క్లిప్ ఇప్పుడు ఈ పరికరంలో లేదు.';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'దీనిలోని ఒక క్లిప్‌కు కంటెంట్ ఆధారాలను ఇప్పుడు జోడించలేకపోయాం, బహుశా మీరు ఆఫ్‌లైన్‌లో ఉన్నందువల్ల. దీన్ని చేర్చడానికి తర్వాత మళ్లీ బ్యాకప్ చేయండి.';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'దీనిలోని ఒక క్లిప్‌కు కంటెంట్ ఆధారాలు లేవు, Divine వాటిని తర్వాత జోడించలేదు.';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'దీనిలోని ఒక క్లిప్ కంటెంట్ ఆధారాలు అది Divineతో చిత్రీకరించబడిందని నిర్ధారించవు.';

  @override
  String get libraryBackupAlreadyHereLabel => 'ఇప్పటికే ఈ పరికరంలో ఉన్నాయి';

  @override
  String get libraryBackupUnreadableLabel => 'దాటవేయబడింది, చదవలేకపోయింది';

  @override
  String get libraryBackupUnprovenLabel =>
      'దాటవేయబడింది, చెల్లుబాటు అయ్యే కంటెంట్ ఆధారాలు లేవు';

  @override
  String get libraryBackupDoneButton => 'పూర్తయింది';

  @override
  String get libraryBackupUnavailable =>
      'మీ ఖాతా ఇంకా సిద్ధంగా లేదు. కొద్దిసేపటి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get libraryBackupNothingToBackUp => 'బ్యాకప్ చేయడానికి ఇంకా ఏమీ లేదు.';

  @override
  String get libraryBackupSignerFailed =>
      'మీ ఖాతా కీని చేరుకోలేకపోయాం. మీ కనెక్షన్‌ను తనిఖీ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get libraryBackupCheckUnavailable =>
      'కంటెంట్ ఆధారాలను తనిఖీ చేయలేకపోయాం. ఇంటర్నెట్‌కు కనెక్ట్ అయి మళ్లీ ప్రయత్నించండి.';

  @override
  String get libraryBackupWrongAccount =>
      'ఈ బ్యాకప్ మరో ఖాతాకు చెందినది. దాన్ని పునరుద్ధరించడానికి ఆ ఖాతాతో సైన్ ఇన్ చేయండి.';

  @override
  String get libraryBackupNotABackup => 'ఈ ఫైల్ Divine బ్యాకప్ కాదు.';

  @override
  String get libraryBackupNewerVersion =>
      'ఈ బ్యాకప్ Divine యొక్క కొత్త వెర్షన్ నుండి వచ్చింది. యాప్‌ను అప్‌డేట్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get libraryBackupDamaged =>
      'ఈ బ్యాకప్ పాడైంది. ఏమీ పునరుద్ధరించబడలేదు.';

  @override
  String get libraryBackupStorageFailed =>
      'ఫైల్‌ను చదవడం లేదా రాయడం సాధ్యం కాలేదు. తగినంత స్థలం ఉందో లేదో తనిఖీ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'NSFW కంటెంట్ సెట్టింగ్‌లు divine.video లో నిర్వహించబడతాయి.';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'ఈ వీడియో వయోపరిమితి కలిగినది. వయోజన కంటెంట్ సెట్టింగ్‌లను divine.video లో నిర్వహించండి.';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' అభ్యంతరకరమైన కంటెంట్ లేదా దుర్వినియోగ వినియోగదారుల పట్ల Divine కు ఎటువంటి సహనం లేదు.';

  @override
  String get cameraTipsOpenLabel => '6 సెకన్ల చిట్కాలు';

  @override
  String get cameraTipsSheetTitle => '6 సెకన్ల చిట్కాలు';

  @override
  String get cameraTipsAttribution => '@howtodivine ట్యుటోరియల్స్';

  @override
  String get cameraTipsRecommendedSection => 'ఈ టూల్ కోసం';

  @override
  String get cameraTipsMoreSection => 'మరిన్ని 6 సెకన్ల చిట్కాలు';

  @override
  String get cameraTipsAllSection => '6 సెకన్ల ట్యుటోరియల్స్ చూడండి';

  @override
  String get cameraTipsLoadErrorTitle =>
      'వీడియో ట్యుటోరియల్స్ లోడ్ చేయలేకపోయాము';

  @override
  String get cameraTipsLoadErrorRetry => 'మళ్ళీ ప్రయత్నించండి';

  @override
  String get cameraTipsEmptyMessage =>
      '@howtodivine నుండి కొత్త 6 సెకన్ల ట్యుటోరియల్స్ కోసం త్వరలో మళ్ళీ చూడండి.';

  @override
  String get cameraTipsPlayVideoLabel => 'ట్యుటోరియల్ ప్లే చేయండి';

  @override
  String get cameraTipsPauseVideoLabel => 'ట్యుటోరియల్ పాజ్ చేయండి';

  @override
  String get cameraTipsClosePlayerLabel => 'ట్యుటోరియల్ ప్లేయర్ మూసివేయండి';

  @override
  String get cameraTipsFullscreenLabel =>
      'ట్యుటోరియల్‌ను పూర్తి స్క్రీన్‌లో చూడండి';

  @override
  String get cameraTipsExitFullscreenLabel =>
      'పూర్తి స్క్రీన్ నుండి నిష్క్రమించండి';

  @override
  String get cameraTipsLoadingLabel => 'ట్యుటోరియల్స్ లోడ్ అవుతున్నాయి';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return 'సంగీతం: $author రూపొందించిన $work';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'సృష్టికర్త';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$sourceలో $author';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'లైసెన్స్';

  @override
  String get cameraTipsCreditEdited => 'ఈ ట్యుటోరియల్ కోసం సవరించబడింది';

  @override
  String get cameraTipsVideoUnavailable => 'ప్రివ్యూ ప్రస్తుతం అందుబాటులో లేదు';

  @override
  String get cameraTipsQuickTipCapture =>
      '6 సెకన్ల వరకు క్లిప్‌లు తీయడానికి షట్టర్‌ను ట్యాప్ చేయండి లేదా నొక్కి పట్టుకోండి, తర్వాత ఎడిటర్‌లో మెరుగుపరచండి.';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'ఒక్కో ఫ్రేమ్‌ను తీసి లూపింగ్ యానిమేషన్ రూపొందించడానికి షట్టర్‌ను ట్యాప్ చేయండి.';

  @override
  String get cameraTipsQuickTipTogether =>
      'స్ప్లిట్-స్క్రీన్ 6 సెకన్ల లూప్‌ను కలిసి చిత్రీకరించడానికి స్నేహితులను ఆహ్వానించండి.';

  @override
  String get cameraTipsQuickTipClassic =>
      'తక్షణ 6 సెకన్ల లూప్‌ల కోసం చతురస్ర ప్రివ్యూపై ఎక్కడైనా ట్యాప్ చేసి పట్టుకోండి.';

  @override
  String get cameraTipsQuickTipUpload =>
      'ఫీడ్ మానవ-నిర్మితంగా ఉండటానికి ప్రతి Divine వీడియో యాప్‌లోనే చిత్రీకరించబడుతుంది.';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'క్లిప్‌లను ట్రిమ్ చేయండి, శబ్దాలు జోడించండి, గీయండి లేదా స్టిక్కర్లు వేయండి — మీ డ్రాఫ్ట్ సురక్షితంగా ఉంటుంది.';

  @override
  String get cameraTipsQuickTipEditorText =>
      'టెక్స్ట్ ఓవర్‌లేలను స్టైల్ చేసి మీ ఫ్రేమ్‌లో ఎక్కడికైనా లాగండి.';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      'వీడియోపై నేరుగా గీయండి, క్షణాలను హైలైట్ చేయండి లేదా దాచాలనుకున్న భాగాలను కప్పివేయండి.';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'ఇతరులు మీ లూప్‌లో చేరడానికి మెన్షన్లు, ప్రాంప్ట్‌లు లేదా రిప్లై స్టిక్కర్లను జోడించండి.';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      'సంగీతం, కస్టమ్ శబ్దాలు లేదా వాయిస్-ఓవర్ జోడించి మీ క్లిప్‌లకు సరిపోయేలా టైమ్ చేయండి.';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'క్లిప్‌లను స్ప్లిట్-స్క్రీన్ లేఅవుట్‌లో అమర్చండి లేదా ఫ్లోటింగ్ ఓవర్‌లేలుగా వేరు చేయండి.';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'మీ లూప్‌కు ప్రత్యేక రూపం ఇవ్వడానికి విజువల్ ఎఫెక్ట్స్, ఫిల్టర్లు లేదా రంగు మార్పులను జత చేయండి.';

  @override
  String get videoRecorderShutterHintCapture =>
      'చిత్రీకరించడానికి ట్యాప్ చేయండి లేదా పట్టుకోండి';

  @override
  String get videoRecorderShutterHintStopMotion =>
      'ఫ్రేమ్ తీయడానికి ట్యాప్ చేయండి';

  @override
  String get videoRecorderShutterHintClassic =>
      'చిత్రీకరించడానికి ఎక్కడైనా ట్యాప్ చేసి పట్టుకోండి';

  @override
  String get walletTitle => 'వాలెట్';

  @override
  String get walletSettingsSubtitle => 'Cashu ecash మరియు Zaps';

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
  String get walletDisabledMessage => 'ఈ ఖాతాకు వాలెట్ అందుబాటులో లేదు.';

  @override
  String get walletApprovalNeededTitle => 'వాలెట్ సెటప్ ఆమోదించండి';

  @override
  String get walletApprovalNeededBody =>
      'మీ Cashu వాలెట్ సెటప్ చేయడానికి మీ సైనర్‌కు అనుమతి అవసరం.';

  @override
  String get walletApprovalNeededAction => 'మళ్ళీ ప్రయత్నించండి';

  @override
  String get walletPendingRecoveryNotice =>
      'మునుపటి చెల్లింపు నేపథ్యంలో తనిఖీ చేయబడుతోంది. బ్యాలెన్స్ అసంపూర్ణంగా కనిపిస్తే రిఫ్రెష్ చేయండి.';

  @override
  String get walletRefreshTooltip => 'వాలెట్ రిఫ్రెష్ చేయండి';

  @override
  String get walletDepositAction => 'డిపాజిట్';

  @override
  String get walletWithdrawAction => 'విత్‌డ్రా';

  @override
  String get walletReceiveTokenAction => 'టోకెన్ పొందండి';

  @override
  String get walletSendTokenAction => 'టోకెన్ పంపండి';

  @override
  String get walletDepositTitle => 'Lightning ద్వారా డిపాజిట్';

  @override
  String get walletAmountSatsLabel => 'మొత్తం (sats)';

  @override
  String get walletCreateInvoiceAction => 'ఇన్వాయిస్ సృష్టించండి';

  @override
  String get walletInvoiceReadyTitle => 'Lightning ఇన్వాయిస్';

  @override
  String get walletCopyInvoiceAction => 'ఇన్వాయిస్ కాపీ చేయండి';

  @override
  String get walletInvoiceCopied => 'ఇన్వాయిస్ క్లిప్‌బోర్డ్‌కు కాపీ చేయబడింది';

  @override
  String get walletCheckPaymentAction => 'చెల్లింపు తనిఖీ చేయండి';

  @override
  String get walletDismissAction => 'మూసివేయండి';

  @override
  String get walletWithdrawTitle => 'Lightning ఇన్వాయిస్ చెల్లించండి';

  @override
  String get walletInvoiceInputLabel => 'BOLT11 ఇన్వాయిస్';

  @override
  String get walletPayInvoiceAction => 'ఇన్వాయిస్ చెల్లించండి';

  @override
  String get walletReceiveTokenTitle => 'Cashu టోకెన్ రిడీమ్ చేయండి';

  @override
  String get walletTokenInputLabel => 'Cashu టోకెన్ (cashuB...)';

  @override
  String get walletRedeemAction => 'రిడీమ్ చేయండి';

  @override
  String get walletSendTokenTitle => 'Cashu టోకెన్ సృష్టించండి';

  @override
  String get walletExportTokenAction => 'టోకెన్ సృష్టించండి';

  @override
  String get walletExportedTokenTitle => 'Cashu టోకెన్ సిద్ధంగా ఉంది';

  @override
  String get walletCopyTokenAction => 'టోకెన్ కాపీ చేయండి';

  @override
  String get walletTokenCopied => 'టోకెన్ క్లిప్‌బోర్డ్‌కు కాపీ చేయబడింది';

  @override
  String get walletLightningAddressCopied =>
      'Lightning చిరునామా కాపీ చేయబడింది';

  @override
  String get walletMintsSectionTitle => 'మింట్లు';

  @override
  String get walletNoMintsConfigured => 'ఇంకా మింట్లు కాన్ఫిగర్ చేయబడలేదు.';

  @override
  String get walletAddMintAction => 'మింట్ జోడించండి';

  @override
  String get walletAddMintTitle => 'Cashu మింట్ జోడించండి';

  @override
  String get walletMintUrlLabel => 'మింట్ URL';

  @override
  String get walletHistorySectionTitle => 'ఇటీవలి కార్యకలాపం';

  @override
  String get walletHistoryEmpty => 'ఇంకా వాలెట్ కార్యకలాపం లేదు.';

  @override
  String get walletHistoryReceived => 'స్వీకరించబడింది';

  @override
  String get walletHistorySent => 'పంపబడింది';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'మీ వాలెట్‌లో $count sats జోడించబడ్డాయి',
      one: 'మీ వాలెట్‌లో $count sat జోడించబడింది',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'ఇన్వాయిస్ ఇంకా చెల్లించబడలేదు. చెల్లించి మళ్ళీ తనిఖీ చేయండి.';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats రిడీమ్ చేయబడ్డాయి',
      one: '$count sat రిడీమ్ చేయబడింది',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats టోకెన్ సృష్టించబడింది',
      one: '$count sat టోకెన్ సృష్టించబడింది',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats చెల్లించబడ్డాయి',
      one: '$count sat చెల్లించబడింది',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending =>
      'చెల్లింపు నిర్ధారణ కోసం వేచి ఉంది.';

  @override
  String get walletFeedbackWithdrawUncertain =>
      'చెల్లింపు స్థితి అనిశ్చితంగా ఉంది — నిధులు ఇంకా ప్రాసెస్‌లో ఉండవచ్చు. మళ్ళీ ప్రయత్నించే ముందు వాలెట్ రిఫ్రెష్ చేయండి.';

  @override
  String get walletFeedbackMintAdded => 'మింట్ జోడించబడింది';

  @override
  String get walletPaymentInsufficientBalance =>
      'మొత్తం, రుసుములు చెల్లించడానికి సరిపడా sats లేవు.';

  @override
  String get zapRecipientWalletUnavailable => 'ఈ వ్యక్తి Zaps స్వీకరించలేరు.';

  @override
  String get walletGenericError => 'వాలెట్ ఆపరేషన్ విఫలమైంది';

  @override
  String get walletNotReadyError =>
      'వాలెట్ ఇంకా సిద్ధంగా లేదు. సెటప్ పూర్తి చేయడానికి సెట్టింగ్‌లలో వాలెట్ తెరవండి.';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return '$recipient కు Zap పంపండి';
  }

  @override
  String get zapSheetTitleFallback => 'Zap పంపండి';

  @override
  String get zapCustomAmountLabel => 'కస్టమ్ మొత్తం (sats)';

  @override
  String get zapCommentLabel => 'గమనిక (అందరికీ కనిపించవచ్చు)';

  @override
  String zapSendButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats Zap పంపండి',
      one: '$count sat Zap పంపండి',
    );
    return '$_temp0';
  }

  @override
  String get zapInsufficientBalance =>
      'తగినంత బ్యాలెన్స్ లేదు. కొనసాగడానికి Lightning ద్వారా sats డిపాజిట్ చేయండి.';

  @override
  String get zapAddSatsAction => 'Lightning ద్వారా sats జోడించండి';

  @override
  String get zapSendingLabel => 'Zap పంపుతోంది...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats Zap పంపబడ్డాయి',
      one: '$count sat Zap పంపబడింది',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap నిర్ధారణ కోసం వేచి ఉంది';

  @override
  String get zapUncertainTitle => 'Zap స్థితి అనిశ్చితం';

  @override
  String get zapUncertainBody =>
      'ఈ చెల్లింపు ఇంకా ప్రాసెస్‌లో ఉండవచ్చు. వెంటనే మళ్ళీ ప్రయత్నించవద్దు — ముందుగా మీ వాలెట్ రిఫ్రెష్ చేయండి.';

  @override
  String get zapFailedTitle => 'Zap విఫలమైంది';

  @override
  String get zapDoneAction => 'పూర్తయింది';

  @override
  String get zapRetryAction => 'మళ్ళీ ప్రయత్నించండి';

  @override
  String get zapCancelAction => 'రద్దు చేయండి';

  @override
  String get walletPaymentSendingDisabled =>
      'ఈ ఖాతాకు Zaps పంపడం నిలిపివేయబడింది.';

  @override
  String get walletPaymentInvalidInput =>
      'దయచేసి ఇన్‌వాయిస్ లేదా టోకెన్‌ను తనిఖీ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get walletDeleteAccountBlockedTitle =>
      'ముందుగా మీ వాలెట్ నిధులను తరలించండి';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'మీ వాలెట్‌లో ఇంకా ecash sats ఉన్నాయి. ఈ ఖాతాను తొలగించే ముందు మీ బ్యాలెన్స్‌ను విత్‌డ్రా చేయండి లేదా ఎగుమతి చేయండి — తొలగించిన సైనింగ్ కీలను తిరిగి పొందలేము.';

  @override
  String get walletDeleteAccountBlockedPending =>
      'వాలెట్ చెల్లింపు ఇంకా నేపథ్యంలో పూర్తవుతోంది. ఈ ఖాతాను తొలగించే ముందు మీ వాలెట్‌ను తెరిచి అది పూర్తయ్యే వరకు రిఫ్రెష్ చేయండి.';

  @override
  String get walletDeleteAccountBlockedExport =>
      'ఇంకా క్లెయిమ్ చేయబడని ఎగుమతి చేసిన Cashu టోకెన్ మీ వద్ద ఉంది. ఈ ఖాతాను తొలగించే ముందు దాని స్థితిని తనిఖీ చేయండి లేదా వెనక్కి తీసుకోండి.';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'ఈ పరికరంలో స్థానిక వాలెట్ ఫైల్ ఉంది, కానీ దాని ఎన్‌క్రిప్షన్ కీని చదవడం సాధ్యం కాలేదు. ఈ ఖాతాను తొలగించే ముందు మీ వాలెట్‌ను తనిఖీ చేయండి.';

  @override
  String get walletOpenWalletAction => 'వాలెట్ తెరవండి';

  @override
  String get walletCustodyDisclosure =>
      'ecash బ్యాలెన్స్‌లు Divine వద్ద కాకుండా మీ Cashu మింట్ వద్ద ఉంచబడతాయి. ఒక మింట్ మూసివేయబడితే లేదా టోకెన్‌లను ఆమోదించడం ఆపివేస్తే Divine నిధులను తిరిగి పొందలేదు.';

  @override
  String get walletWithdrawOnlyNotice =>
      'ఈ ఖాతాకు Zaps పంపడం మరియు కొత్త డిపాజిట్లు నిలిపివేయబడ్డాయి. మీరు ఇప్పటికీ మీ మిగిలిన బ్యాలెన్స్‌ను విత్‌డ్రా చేయవచ్చు లేదా ఎగుమతి చేయవచ్చు.';

  @override
  String get walletTakeBackTokenAction => 'వెనక్కి తీసుకోండి';

  @override
  String get walletReviewPaymentAction => 'చెల్లింపును సమీక్షించండి';

  @override
  String get walletReviewTokenAction => 'టోకెన్‌ను సమీక్షించండి';

  @override
  String get walletPreviewAmountLabel => 'మొత్తం';

  @override
  String get walletWithdrawFeeReserveLabel => 'గరిష్ట రుసుము రిజర్వ్';

  @override
  String get walletPreviewMintLabel => 'మింట్';

  @override
  String get walletEditInputAction => 'సవరించండి';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'ఈ టోకెన్ తెలియని మింట్ ($mintHost) నుండి వచ్చింది. మీరు నమ్మే మింట్‌ల నుండి మాత్రమే టోకెన్‌లను రిడీమ్ చేయండి.';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'ఇంకా గడువు ముగియని క్రియాశీల Lightning డిపాజిట్ ఇన్‌వాయిస్ మీ వద్ద ఉంది. ఈ ఖాతాను తొలగించే ముందు మీ వాలెట్‌ను తెరిచి చెల్లింపును తనిఖీ చేయండి.';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'మీ వాలెట్‌లో ఇంకా $count sats ఉన్నాయి. ఈ ఖాతాను తొలగించే ముందు మీ బ్యాలెన్స్‌ను విత్‌డ్రా చేయండి లేదా ఎగుమతి చేయండి — తొలగించిన సైనింగ్ కీలను తిరిగి పొందలేము.',
      one:
          'మీ వాలెట్‌లో ఇంకా $count sat ఉంది. ఈ ఖాతాను తొలగించే ముందు మీ బ్యాలెన్స్‌ను విత్‌డ్రా చేయండి లేదా ఎగుమతి చేయండి — తొలగించిన సైనింగ్ కీలను తిరిగి పొందలేము.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'అయినా తొలగించండి';

  @override
  String get walletDeleteAccountForfeitTitle =>
      'వాలెట్ నిధులను శాశ్వతంగా కోల్పోవాలా?';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'ఈ ఖాతాను తొలగిస్తే దాని సైనింగ్ కీలు శాశ్వతంగా తొలగించబడతాయి. మిగిలిన ఏదైనా ecash బ్యాలెన్స్ లేదా పెండింగ్ చెల్లింపు ఎప్పటికీ పోతుంది మరియు Divine ద్వారా తిరిగి పొందలేము.';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'ఈ ఖాతాను తొలగిస్తే దాని సైనింగ్ కీలు శాశ్వతంగా తొలగించబడతాయి. మీ మిగిలిన $count sats ఎప్పటికీ పోతాయి మరియు Divine ద్వారా తిరిగి పొందలేము.',
      one:
          'ఈ ఖాతాను తొలగిస్తే దాని సైనింగ్ కీలు శాశ్వతంగా తొలగించబడతాయి. మీ మిగిలిన $count sat ఎప్పటికీ పోతుంది మరియు Divine ద్వారా తిరిగి పొందలేము.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction =>
      'తొలగించి నిధులను కోల్పోండి';

  @override
  String get yearInReviewTitle => 'లూప్‌లలో 2026';

  @override
  String get yearInReviewUnavailable => 'మీ వార్షిక సంగ్రహం అందుబాటులో లేదు.';

  @override
  String yearInReviewThrough(String date) {
    return '$date వరకు';
  }

  @override
  String get yearInReviewIncludeStats => 'నా గణాంకాలను చూపించు';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ఎక్కువ లైక్‌లు వచ్చిన నా $countString వీడియోలు',
      one: 'ఎక్కువ లైక్‌లు వచ్చిన నా వీడియో',
    );
    return '$_temp0';
  }

  @override
  String get yearInReviewTagline => 'తర్వాతి లూప్‌లో కలుద్దాం.';

  @override
  String get yearInReviewPreview => 'నా సంగ్రహాన్ని రూపొందించండి';

  @override
  String get yearInReviewSharePost => 'పోస్ట్‌ను షేర్ చేయండి';

  @override
  String get yearInReviewPublicPost =>
      'ఎవరైనా ఈ పోస్ట్‌ను చూడవచ్చు, షేర్ చేయవచ్చు.';

  @override
  String get yearInReviewPost => 'Divineలో పోస్ట్ చేయండి';

  @override
  String get yearInReviewCommunity => 'లూప్‌లలో Divine సంవత్సరం';

  @override
  String get yearInReviewPosts => 'నేను పోస్ట్ చేసిన వీడియోలు';

  @override
  String yearInReviewApproximateValue(String count) {
    return '≈$count';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return '$date నుంచి చూసినవారు';
  }

  @override
  String get yearInReviewClipsUnavailable =>
      'కొన్ని వీడియోలు అందుబాటులో లేక ఈ సంగ్రహంలో చేర్చలేదు.';

  @override
  String get watchHistoryTitle => 'వీక్షణ చరిత్ర';

  @override
  String get watchHistorySettingsSubtitle => 'ఈ పరికరంలో మీరు చూసిన వీడియోలు';

  @override
  String get watchHistoryEmptyTitle => 'ఇంకా ఏదీ చూడలేదు';

  @override
  String get watchHistoryEmptyMessage =>
      'మీరు చూసే వీడియోలు ఇక్కడ కనిపిస్తాయి, కాబట్టి వాటిని మళ్లీ కనుగొనవచ్చు.';

  @override
  String get watchHistoryClearLabel => 'వీక్షణ చరిత్రను క్లియర్ చేయండి';

  @override
  String get watchHistoryClearConfirmTitle =>
      'మీ వీక్షణ చరిత్రను క్లియర్ చేయాలా?';

  @override
  String get watchHistoryClearConfirmMessage =>
      'ఇది ఈ పరికరం నుండి తొలగించబడుతుంది, దీన్ని రద్దు చేయలేరు. మీరు ఇప్పటికే చూసిన వీడియోలు మీ ఫీడ్‌లలో మళ్లీ కనిపించవచ్చు.';

  @override
  String get watchHistoryClearConfirmButton => 'క్లియర్ చేయండి';

  @override
  String get watchHistoryClearFailed =>
      'మీ వీక్షణ చరిత్రను క్లియర్ చేయలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get desktopRailActivity => 'కార్యాచరణ';

  @override
  String get desktopRailLibrary => 'లైబ్రరీ';

  @override
  String get desktopRailCreate => 'సృష్టించు';

  @override
  String get desktopToggleAutoAdvance => 'ఆటో అడ్వాన్స్';

  @override
  String get desktopToggleReactions => 'ప్రతిస్పందనలు';

  @override
  String get desktopAboutMadeWith => 'కలిసి చేసినవారు';

  @override
  String get desktopProvenanceVerified => 'ధృవీకరించబడింది';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'Divine కెమెరాతో రికార్డ్ చేసి, పరికరంలోనే సంతకం చేయబడింది.';

  @override
  String get desktopProvenanceHowWeVerify => 'మేము ఎలా ధృవీకరిస్తాం';

  @override
  String get desktopMenuComment => 'కామెంట్ చేయండి';

  @override
  String get desktopCopyLink => 'లింక్ కాపీ చేయండి';

  @override
  String get desktopShareTitle => 'లూప్ షేర్ చేయండి';

  @override
  String get desktopShareSendTo => 'వీరికి పంపండి';

  @override
  String get desktopShareSaveToLibrary => 'లైబ్రరీలో సేవ్ చేయండి';

  @override
  String get desktopShareEscToClose => 'మూసేందుకు Esc';

  @override
  String get desktopCreatorLatestLoops => 'తాజా లూప్‌లు';

  @override
  String get desktopCreatorOpenProfile => 'ప్రొఫైల్ తెరవండి';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return '$name ఫాలో అవుతున్నారు';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return '$first, $second ఫాలో అవుతున్నారు';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return '$first, $second, మరో $count మంది ఫాలో అవుతున్నారు';
  }

  @override
  String get profileConfirmedBadgeTitle => 'ధృవీకరించబడిన ప్రొఫైల్';

  @override
  String get profileConfirmedBadgeSemanticHint =>
      'ఈ ప్రొఫైల్ ఎలా ధృవీకరించబడిందో చూడండి';

  @override
  String get profileConfirmedSheetSubtitle =>
      'ఈ ప్రొఫైల్ దిగువ ఉన్న ఖాతాలపై నియంత్రణను నిర్ధారించింది.';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'Divine Confirmation లింక్ చేసిన ఖాతాల నియంత్రణను మాత్రమే నిర్ధారిస్తుంది, చట్టపరమైన గుర్తింపును కాదు.';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return '$identity కోసం $platform ప్రొఫైల్ తెరవండి';
  }

  @override
  String get profileLinkedAccountsHeading => 'లింక్ చేసిన ఖాతాలు';
}
