// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Urdu (`ur`).
class AppLocalizationsUr extends AppLocalizations {
  AppLocalizationsUr([String locale = 'ur']) : super(locale);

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
  String get homeNewCreator => 'نیا تخلیق کار';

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
    return 'یہ پیغام کھولنے کے لیے $account پر سوئچ کریں؟';
  }

  @override
  String get notificationSettingsDirectMessages => 'براہ راست پیغامات';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      'بھیجنے والے کا نام یا پیغام کا متن دکھائے بغیر اطلاع دیں۔';

  @override
  String get dmNotificationMessageUnavailable => 'یہ پیغام دستیاب نہیں ہے۔';

  @override
  String get devOptionsClipRecovery => 'کلپ کی بازیابی';

  @override
  String get devOptionsClipRecoveryDescription =>
      'کسی دوسرے اکاؤنٹ کے تحت محفوظ ریکارڈنگز اور ایسی ویڈیو فائلیں تلاش کرتا ہے جن کا اب کوئی اندراج حوالہ نہیں دیتا۔';

  @override
  String get devOptionsClipRecoveryScan => 'اسکین کریں';

  @override
  String get devOptionsClipRecoveryFailure => 'کلپ بازیابی ناکام ہو گئی';

  @override
  String devOptionsClipRecoveryVisible(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips کلپس',
      one: '$clips کلپ',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts مسودے',
      one: '$drafts مسودہ',
    );
    return 'اس وقت نظر آنے والے: $_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts =>
      'دوسرے اکاؤنٹس میں چھپے ہوئے';

  @override
  String devOptionsClipRecoveryCounts(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips کلپس',
      one: '$clips کلپ',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts مسودے',
      one: '$drafts مسودہ',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'اس اکاؤنٹ میں منتقل کریں';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return 'بغیر حوالہ فائلیں: $count ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => 'لائبریری میں دوبارہ بنائیں';

  @override
  String get devOptionsClipRecoveryEmpty => 'بازیاب کرنے کو کچھ نہیں';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کلپس بازیاب ہو گئے',
      one: '$count کلپ بازیاب ہو گیا',
    );
    return '$_temp0';
  }

  @override
  String get devOptionsClipRecoveryCopied => 'بازیابی رپورٹ کاپی ہو گئی';

  @override
  String get devOptionsStorageFootprint => 'اسٹوریج کا استعمال';

  @override
  String get devOptionsStorageFootprintDescription =>
      'ہر وہ فولڈر جس میں ایپ لکھتی ہے۔ کیشے صاف کرنے سے اس کا صرف کچھ حصہ خالی ہوتا ہے۔';

  @override
  String get devOptionsStorageFootprintMeasure => 'پیمائش کریں';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return 'کل: $size';
  }

  @override
  String get devOptionsStorageFootprintCopied => 'اسٹوریج رپورٹ کاپی ہو گئی';

  @override
  String get devOptionsStorageFootprintFailure =>
      'اسٹوریج کی پیمائش نہیں ہو سکی';

  @override
  String get feedTuningMoreLabel => 'مزید اسی طرح کی';

  @override
  String get feedTuningLessLabel => 'کم اسی طرح کی';

  @override
  String get feedTuningUndo => 'واپس کریں';

  @override
  String get dmMessageBubbleVideoReplyHint => 'حوالہ والی ویڈیو کھولیں';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => 'ترتیبات';

  @override
  String get settingsSecureAccount => 'اپنا اکاؤنٹ محفوظ کریں';

  @override
  String get settingsSessionExpired => 'سیشن ختم ہو گیا';

  @override
  String get settingsSessionExpiredSubtitle =>
      'مکمل رسائی بحال کرنے کے لیے دوبارہ سائن ان کریں';

  @override
  String get settingsAccountRestoreFailed => 'اکاؤنٹ بحال نہیں ہو سکا';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'ہم اس ڈیوائس پر اس اکاؤنٹ کو اَن لاک نہیں کر سکے۔ اس میں دوبارہ سائن ان کرنے کا مطلب موجودہ اکاؤنٹ سے سائن آؤٹ ہونا ہے۔';

  @override
  String get settingsCreatorAnalytics => 'کریئیٹر تجزیات';

  @override
  String get settingsSupportCenter => 'مدد کا مرکز';

  @override
  String get settingsNotifications => 'اطلاعات';

  @override
  String get settingsBlueskyPublishing => 'Bluesky اشاعت';

  @override
  String get settingsBlueskyPublishingSubtitle =>
      'Bluesky پر کراس پوسٹنگ کا انتظام کریں';

  @override
  String get settingsNostrSettings => 'Nostr ترتیبات';

  @override
  String get settingsIntegratedApps => 'مربوط ایپس';

  @override
  String get settingsIntegratedAppsSubtitle =>
      'منظور شدہ تھرڈ پارٹی ایپس جو Divine کے اندر چلتی ہیں';

  @override
  String get settingsExperimentalFeatures => 'تجرباتی خصوصیات';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      'کچھ ٹویکس جو کبھی کبھار لڑکھڑا سکتے ہیں — تجسس ہو تو آزما لیں۔';

  @override
  String get settingsLegal => 'قانونی';

  @override
  String get settingsIntegrationPermissions => 'انضمام کی اجازتیں';

  @override
  String get settingsIntegrationPermissionsSubtitle =>
      'یاد رکھی گئی انضمام کی منظوریوں کا جائزہ لیں اور منسوخ کریں';

  @override
  String settingsVersion(String version) {
    return 'ورژن $version';
  }

  @override
  String get settingsVersionEmpty => 'ورژن';

  @override
  String get settingsDeveloperModeAlreadyEnabled =>
      'ڈویلپر موڈ پہلے ہی فعال ہے';

  @override
  String get settingsDeveloperModeEnabled => 'ڈویلپر موڈ فعال ہو گیا!';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    return 'ڈویلپر موڈ فعال کرنے کے لیے $count مزید ٹیپ درکار';
  }

  @override
  String get settingsShareDivine => 'Divine کو اپنے دوستوں کے ساتھ شیئر کریں';

  @override
  String get settingsSwitchAccount => 'اکاؤنٹ تبدیل کریں';

  @override
  String get settingsAddAnotherAccount => 'ایک اور اکاؤنٹ شامل کریں';

  @override
  String get settingsAccountSwitchFailed =>
      'اکاؤنٹ تبدیل نہیں ہو سکا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get settingsUnsavedDraftsTitle => 'غیر محفوظ مسودے';

  @override
  String get settingsUploadInProgressTitle => 'اپلوڈ جاری ہے';

  @override
  String settingsUploadInProgressMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ویڈیوز',
      one: 'ویڈیو',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'آپ کی ویڈیوز اس اکاؤنٹ میں مسودوں کے طور پر رہ جائیں گی',
      one: 'آپ کی ویڈیو اس اکاؤنٹ میں مسودے کے طور پر رہ جائے گی',
    );
    return 'آپ کی $count $_temp0 ابھی اپلوڈ ہو رہی ہیں۔ اکاؤنٹ تبدیل کرنے سے اپلوڈ رک جائے گا — $_temp1۔';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'مسودے',
      one: 'مسودہ',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'مسودے',
      one: 'مسودہ',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'انہیں',
      one: 'اسے',
    );
    return 'آپ کے پاس $count غیر محفوظ $_temp0 ہیں۔ اکاؤنٹ تبدیل کرنے سے آپ کے $_temp1 برقرار رہیں گے، لیکن بہتر ہوگا کہ پہلے $_temp2 شائع یا دیکھ لیں۔';
  }

  @override
  String get settingsCancel => 'منسوخ کریں';

  @override
  String get settingsSwitchAnyway => 'پھر بھی تبدیل کریں';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'اس اکاؤنٹ کا سیشن ختم ہو چکا ہے۔ اس میں دوبارہ سائن ان کرنے کا مطلب ہے کہ آپ اس اکاؤنٹ سے سائن آؤٹ ہو جائیں گے جو ابھی استعمال کر رہے ہیں۔';

  @override
  String get settingsAppVersionLabel => 'ایپ ورژن';

  @override
  String get settingsAppLanguage => 'ایپ کی زبان';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (ڈیوائس ڈیفالٹ)';
  }

  @override
  String get settingsAppLanguageTitle => 'ایپ کی زبان';

  @override
  String get settingsAppLanguageDescription => 'ایپ انٹرفیس کی زبان منتخب کریں';

  @override
  String get settingsAppLanguageUseDeviceLanguage =>
      'ڈیوائس کی زبان استعمال کریں';

  @override
  String get settingsGeneralTitle => 'عمومی ترتیبات';

  @override
  String get settingsContentSafetyTitle => 'مواد اور حفاظت';

  @override
  String get settingsPrivacySubtitle =>
      'منتخب کریں کہ آپ استعمال کا کون سا ڈیٹا شیئر کرتے ہیں';

  @override
  String get privacySettingsAnalyticsSection => 'تجزیات';

  @override
  String get privacySettingsShareUsage => 'استعمال کا ڈیٹا شیئر کریں';

  @override
  String get privacySettingsShareUsageSubtitle =>
      'یہ ہمیں دیکھنے میں مدد دیتا ہے کہ لوگ واقعی کیا استعمال کرتے ہیں۔ بند کرنے پر اس ڈیوائس پر قطار میں موجود ڈیٹا حذف ہو جاتا ہے۔ خرابیاں ٹھیک کرنے کے لیے کریش رپورٹس اب بھی بھیجی جاتی ہیں۔';

  @override
  String get privacySettingsSaveFailed =>
      'ہم اسے محفوظ نہیں کر سکے۔ استعمال کا ڈیٹا فی الحال بند رہے گا۔';

  @override
  String get privacySettingsMessagesSection => 'پیغامات';

  @override
  String get privacySettingsTypingIndicators => 'ٹائپنگ انڈیکیٹرز';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      'دیکھیں جب کوئی آپ کو ٹائپ کر رہا ہو۔ جب کوئی اپ ڈیٹ Divine کو اسے شیئر کرنے دے گی، تو دوسرے بھی دیکھ سکیں گے کہ آپ کب ٹائپ کر رہے ہیں۔';

  @override
  String get privacySettingsTypingSaveFailed =>
      'ہم اسے محفوظ نہیں کر سکے۔ ٹائپنگ انڈیکیٹرز پہلے جیسے ہی رہیں گے۔';

  @override
  String get generalSettingsSectionIntegrations => 'انضمام';

  @override
  String get generalSettingsSectionViewing => 'دیکھنا';

  @override
  String get generalSettingsSectionCreating => 'تخلیق';

  @override
  String get generalSettingsSectionApp => 'ایپ';

  @override
  String get appearanceSettingsTitle => 'ظاہری شکل';

  @override
  String get appearanceSettingsSubtitle =>
      'منتخب کریں کہ Divine اس ڈیوائس پر کیسا دکھے';

  @override
  String get appearanceSettingsSystem => 'سسٹم ڈیفالٹ';

  @override
  String get appearanceSettingsLight => 'لائٹ';

  @override
  String get appearanceSettingsDark => 'ڈارک';

  @override
  String get appearanceSettingsTextSize => 'متن کا سائز';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle =>
      'آپ کی ڈیوائس پر سیٹ متن کے سائز کے مطابق';

  @override
  String get appearanceSettingsTextSizeSmall => 'چھوٹا';

  @override
  String get appearanceSettingsTextSizeMedium => 'درمیانہ';

  @override
  String get appearanceSettingsTextSizeLarge => 'بڑا';

  @override
  String get appearanceSettingsTextSizeExtraLarge => 'بہت بڑا';

  @override
  String get generalSettingsClosedCaptions => 'کلوزڈ کیپشنز';

  @override
  String get generalSettingsClosedCaptionsSubtitle =>
      'جب ویڈیوز میں کیپشن شامل ہوں تو دکھائیں';

  @override
  String get generalSettingsVideoShapeSquareOnly => 'صرف چوکور ویڈیوز';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'فیڈز کو کلاسک چوکور فارمیٹ میں رکھیں';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لوپس',
      one: 'لوپ',
    );
    return '$compactCount $_temp0 کل';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '$compactCount کل';
  }

  @override
  String get generalSettingsShowTotalLoops => 'کل لوپ دکھائیں';

  @override
  String get generalSettingsShowTotalLoopsSubtitle =>
      'کریئیٹر کی تمام ویڈیوز کے لوپ کی تعداد';

  @override
  String get generalSettingsShowVideoLoops => 'ویڈیو کے لوپ دکھائیں';

  @override
  String get generalSettingsShowVideoLoopsSubtitle =>
      'اس وقت نظر آنے والی ویڈیو کتنی بار لوپ ہوئی ہے';

  @override
  String get generalSettingsShowPublishedDate => 'اشاعت کی تاریخ دکھائیں';

  @override
  String get generalSettingsShowPublishedDateSubtitle =>
      'اس وقت نظر آنے والی ویڈیو کب شائع ہوئی تھی';

  @override
  String get contentPreferencesTitle => 'مواد کی ترجیحات';

  @override
  String get contentPreferencesContentFilters => 'مواد فلٹرز';

  @override
  String get contentPreferencesContentFiltersSubtitle =>
      'مواد کے انتباہی فلٹرز کا انتظام کریں';

  @override
  String get contentPreferencesContentLanguage => 'مواد کی زبان';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (ڈیوائس ڈیفالٹ)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      'اپنی ویڈیوز پر زبان کا ٹیگ لگائیں تاکہ ناظرین مواد فلٹر کر سکیں۔';

  @override
  String get contentPreferencesUseDeviceLanguage =>
      'ڈیوائس کی زبان استعمال کریں (ڈیفالٹ)';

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
      'میری آڈیو دوبارہ استعمال کے لیے دستیاب کریں';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'فعال ہونے پر دوسرے لوگ آپ کی ویڈیوز کی آڈیو استعمال کر سکتے ہیں';

  @override
  String get contentPreferencesMusicMode => 'موسیقی موڈ';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      'شور کی وہ صفائی بند کر دیتا ہے جو سازوں کو دبا دیتی ہے۔ موسیقی کے لیے بہتر، آوازوں کے لیے کچھ کھردرا۔';

  @override
  String get contentPreferencesAccountLabels => 'اکاؤنٹ لیبلز';

  @override
  String get contentPreferencesAccountLabelsEmpty =>
      'اپنے مواد کو خود لیبل کریں';

  @override
  String get contentPreferencesAccountContentLabels => 'اکاؤنٹ مواد لیبلز';

  @override
  String get contentPreferencesClearAll => 'سب صاف کریں';

  @override
  String get contentPreferencesSelectAllThatApply =>
      'اپنے اکاؤنٹ پر لاگو سب کچھ منتخب کریں';

  @override
  String get contentPreferencesDoneNoLabels => 'ہو گیا (کوئی لیبل نہیں)';

  @override
  String contentPreferencesDoneCount(int count) {
    return 'ہو گیا ($count منتخب)';
  }

  @override
  String get contentFiltersAdultContent => 'بالغ مواد';

  @override
  String get contentFiltersViolenceGore => 'تشدد اور خون خرابا';

  @override
  String get contentFiltersSubstances => 'منشیات';

  @override
  String get contentFiltersOther => 'دیگر';

  @override
  String get contentFiltersShow => 'دکھائیں';

  @override
  String get contentFiltersWarn => 'انتباہ';

  @override
  String get contentFiltersFilterOut => 'فلٹر کریں';

  @override
  String get contentFiltersShowDescription => 'معمول کے مطابق چلتا ہے';

  @override
  String get contentFiltersWarnDescription => 'پہلے آپ سے پوچھتا ہے';

  @override
  String get contentFiltersFilterOutDescription => 'کبھی نظر نہیں آتا';

  @override
  String get contentFiltersAgeGateTitle =>
      'تصدیق کریں کہ آپ کی عمر 18 سال یا اس سے زیادہ ہے';

  @override
  String get contentFiltersAgeGateBody =>
      'اس سے تالے کے نشان والے فلٹرز کھل جاتے ہیں۔';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return '$settingsPage کھولیں';
  }

  @override
  String get profileBlockedAccountNotAvailable => 'یہ اکاؤنٹ دستیاب نہیں ہے';

  @override
  String get profileInvalidId => 'غلط پروفائل ID';

  @override
  String profileShareSubject(String displayName) {
    return 'Divine پر $displayName';
  }

  @override
  String get profileShareFailed =>
      'پروفائل شیئر نہیں ہو سکا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get profileShowLessForYou =>
      'آپ کے لیے میں اس اکاؤنٹ کی کم ویڈیوز دکھائیں';

  @override
  String get profileRestoreForYou =>
      'آپ کے لیے میں اس اکاؤنٹ کی ویڈیوز پہلے کی طرح دکھائیں';

  @override
  String get profileCopyPublicKey => 'عوامی کلید (npub) کاپی کریں';

  @override
  String get profileGetEmbedCode => 'ایمبیڈ کوڈ حاصل کریں';

  @override
  String get profilePublicKeyCopied => 'عوامی کلید کلپ بورڈ پر کاپی ہو گئی';

  @override
  String get profileEmbedCodeCopied => 'ایمبیڈ کوڈ کلپ بورڈ پر کاپی ہو گیا';

  @override
  String get profileMoreTooltip => 'مزید';

  @override
  String get profileMoreSemanticLabel => 'مزید اختیارات';

  @override
  String get profileAvatarLightboxBarrierLabel => 'اواتار بند کریں';

  @override
  String get profileAvatarLightboxCloseSemanticLabel =>
      'اواتار پیش منظر بند کریں';

  @override
  String get profileFollowingLabel => 'فالو کر رہے ہیں';

  @override
  String get profileFollowLabel => 'فالو کریں';

  @override
  String get profileBlockedLabel => 'بلاک شدہ';

  @override
  String get profileFollowersLabel => 'فالوورز';

  @override
  String get profileFollowingStatLabel => 'فالوئنگ';

  @override
  String get profileVideosLabel => 'ویڈیوز';

  @override
  String get profileCollabsLabel => 'اشتراکات';

  @override
  String get profileLikedLabel => 'پسندیدہ';

  @override
  String get profileRepostsLabel => 'ریپوسٹس';

  @override
  String get profileListsLabel => 'فہرستیں';

  @override
  String get profileCommentsLabel => 'تبصرے';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count شریک کار دعوتیں ابھی بھیجنی باقی ہیں',
      one: '1 شریک کار دعوت ابھی بھیجنا باقی ہے',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      'ہم نے دعوت قطار میں رکھی ہوئی ہے۔ یہاں دوبارہ کوشش کریں۔';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return '\"$title\" کے لیے۔ یہاں دوبارہ کوشش کریں۔';
  }

  @override
  String get profileCollaboratorInviteRetryAction => 'دوبارہ کوشش کریں';

  @override
  String get profileCollaboratorInviteRetryingAction => 'دوبارہ کوشش جاری ہے';

  @override
  String get profileSaveFailedTitle =>
      'آپ کی پروفائل کی تبدیلیاں نہیں بھیجی گئیں';

  @override
  String get profileSaveFailedDetail =>
      'ہم نے انہیں محفوظ رکھا ہے۔ ابھی بھیجنے کے لیے دوبارہ کوشش کریں۔';

  @override
  String get profileSaveRetryAction => 'دوبارہ کوشش کریں';

  @override
  String get profileSaveRetryingAction => 'دوبارہ کوشش جاری ہے';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays نے جواب نہیں دیا، اس لیے ہم یہ نہیں دیکھ سکتے کہ آپ کی پروفائل میں کوئی نئی تبدیلیاں ہیں یا نہیں۔ دوبارہ کوشش کریں یا ان ریلے کو ہٹا دیں۔',
      one:
          '$relays نے جواب نہیں دیا، اس لیے ہم یہ نہیں دیکھ سکتے کہ آپ کی پروفائل میں کوئی نئی تبدیلیاں ہیں یا نہیں۔ دوبارہ کوشش کریں یا اس ریلے کو ہٹا دیں۔',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'Divine کے ریلے نے جواب نہیں دیا، اس لیے ہم یہ نہیں دیکھ سکتے کہ آپ کی پروفائل میں کوئی نئی تبدیلیاں ہیں یا نہیں۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      'شریک کار دعوت کی دوبارہ کوشش فی الحال دستیاب نہیں ہے۔';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count شریک کار دعوتیں ابھی بھیجنی باقی ہیں۔',
      one: '1 شریک کار دعوت ابھی بھیجنا باقی ہے۔',
      zero: 'شریک کار دعوتیں بھیج دی گئیں۔',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count شریک کار دعوتیں وصول نہیں کر سکتے۔',
      one: '1 شریک کار دعوتیں وصول نہیں کر سکتا۔',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    return '$count صارفین';
  }

  @override
  String profileBlockTitle(String displayName) {
    return '$displayName کو بلاک کریں؟';
  }

  @override
  String get profileBlockExplanation => 'جب آپ کسی صارف کو بلاک کرتے ہیں:';

  @override
  String get profileBlockBulletHidePosts =>
      'ان کی پوسٹیں آپ کے فیڈز میں نظر نہیں آئیں گی۔';

  @override
  String get profileBlockBulletCantView =>
      'وہ آپ کا پروفائل نہیں دیکھ سکیں گے، نہ آپ کو فالو کر سکیں گے، نہ آپ کی پوسٹیں دیکھ سکیں گے۔';

  @override
  String get profileBlockBulletNoNotify =>
      'انہیں اس تبدیلی کی اطلاع نہیں دی جائے گی۔';

  @override
  String get profileBlockBulletYouCanView =>
      'آپ پھر بھی ان کا پروفائل دیکھ سکیں گے۔';

  @override
  String profileBlockConfirmButton(String displayName) {
    return '$displayName کو بلاک کریں';
  }

  @override
  String get profileCancelButton => 'منسوخ کریں';

  @override
  String get profileLearnMore => 'مزید جانیں';

  @override
  String profileUnblockTitle(String displayName) {
    return '$displayName کو ان بلاک کریں؟';
  }

  @override
  String get profileUnblockExplanation => 'جب آپ اس صارف کو ان بلاک کرتے ہیں:';

  @override
  String get profileUnblockBulletShowPosts =>
      'ان کی پوسٹیں آپ کے فیڈز میں نظر آئیں گی۔';

  @override
  String get profileUnblockBulletCanView =>
      'وہ آپ کا پروفائل دیکھ سکیں گے، آپ کو فالو کر سکیں گے، اور آپ کی پوسٹیں دیکھ سکیں گے۔';

  @override
  String get profileUnblockBulletNoNotify =>
      'انہیں اس تبدیلی کی اطلاع نہیں دی جائے گی۔';

  @override
  String get profileLearnMoreAt => 'مزید جانیں ';

  @override
  String get profileUnblockButton => 'ان بلاک کریں';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return '$displayName کو ان فالو کریں';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return '$displayName کو بلاک کریں';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return '$displayName کو ان بلاک کریں';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return '$displayName کی رپورٹ کریں';
  }

  @override
  String get profileCardAwardBadge => 'بیج دیں';

  @override
  String get profileCardUnwatched => 'ویڈیوز جو آپ نے ابھی تک نہیں دیکھیں';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return '$displayName کو بیج دیں';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return '$displayName کو فہرست میں شامل کریں';
  }

  @override
  String get profileNoCollabsTitle => 'ابھی کوئی کولیب نہیں';

  @override
  String get profileCollabsOwnEmpty =>
      'جن ویڈیوز میں آپ کولیب کریں گے وہ یہاں نظر آئیں گی۔';

  @override
  String get profileCollabsOtherEmpty =>
      'جن ویڈیوز میں وہ کولیب کریں گے وہ یہاں نظر آئیں گی۔';

  @override
  String get profileErrorLoadingCollabs => 'کولیب ویڈیوز لوڈ کرنے میں خرابی';

  @override
  String get profileNoSavedVideosTitle => 'ابھی کچھ محفوظ نہیں';

  @override
  String get profileSavedOwnEmpty =>
      'شیئر شیٹ سے ویڈیوز بک مارک کریں اور وہ یہاں نظر آئیں گی۔';

  @override
  String get profileErrorLoadingSaved => 'محفوظ ویڈیوز لوڈ کرنے میں خرابی';

  @override
  String get profileSavedPrivateItemsLocked =>
      'آپ کے نجی بک مارکس کھولے نہیں جا سکے، اس لیے کچھ غائب ہو سکتے ہیں۔ دوبارہ کوشش کرنے کے لیے نیچے کھینچیں۔';

  @override
  String get profileNoCommentsOwnTitle => 'ابھی کوئی تبصرہ نہیں';

  @override
  String get profileNoCommentsOtherTitle => 'ابھی کوئی تبصرہ نہیں';

  @override
  String get profileCommentsOwnEmpty =>
      'آپ کے تبصرے اور جوابات یہاں نظر آئیں گے۔';

  @override
  String get profileCommentsOtherEmpty =>
      'ان کے تبصرے اور جوابات یہاں نظر آئیں گے۔';

  @override
  String get profileErrorLoadingComments => 'تبصرے لوڈ کرنے میں خرابی';

  @override
  String get profileVideoRepliesSection => 'ویڈیو جوابات';

  @override
  String get profileCommentsSection => 'تبصرے';

  @override
  String get profileEditLabel => 'ترمیم';

  @override
  String get profileLibraryLabel => 'لائبریری';

  @override
  String get profileNoLikedVideosTitle => 'ابھی کوئی پسند نہیں';

  @override
  String get profileLikedOwnEmpty =>
      'جب کچھ نگاہ بھائے، دل پر ٹیپ کریں۔ آپ کی پسندیں یہاں نظر آئیں گی۔';

  @override
  String get profileLikedOtherEmpty =>
      'ابھی تک کچھ ان کی نگاہ نہیں بھایا۔ تھوڑا وقت دیں۔';

  @override
  String get profileErrorLoadingLiked => 'پسندیدہ ویڈیوز لوڈ کرنے میں خرابی';

  @override
  String get profileNoRepostsTitle => 'ابھی کوئی ریپوسٹ نہیں';

  @override
  String get profileRepostsOwnEmpty =>
      'کچھ شیئر کے قابل دکھے؟ ریپوسٹ کریں اور وہ یہاں نظر آئے گا۔';

  @override
  String get profileRepostsOtherEmpty =>
      'انہوں نے ابھی تک کچھ آگے نہیں بڑھایا۔ جب کریں گے تو یہاں نظر آئے گا۔';

  @override
  String get profileErrorLoadingReposts =>
      'ریپوسٹ شدہ ویڈیوز لوڈ کرنے میں خرابی';

  @override
  String get profileNoVideosTitle => 'ابھی کوئی ویڈیو نہیں';

  @override
  String get profileVideoSearchLabel => 'ویڈیوز تلاش کریں';

  @override
  String get profileVideoSearchOwnTitle => 'اپنی ویڈیوز میں تلاش کریں';

  @override
  String profileVideoSearchTitle(String name) {
    return '$name کی ویڈیوز میں تلاش کریں';
  }

  @override
  String get profileVideoSearchSubtitle =>
      'کسی بھی ویڈیو کو اس کے عنوان، تفصیل یا ہیش ٹیگز سے تلاش کریں۔';

  @override
  String get profileNoVideosOwnSubtitle =>
      'آپ کا اسٹیج تیار ہے۔ پوسٹ کرنا شروع کریں اور آپ کی ویڈیوز یہیں رہیں گی۔';

  @override
  String get profileNoVideosOtherSubtitle =>
      'دنیا انتظار کر رہی ہے۔ انہیں فالو کریں تاکہ کچھ نہ چھوٹے۔';

  @override
  String profileVideoThumbnailLabel(int number) {
    return 'ویڈیو تھمب نیل $number';
  }

  @override
  String get profileVideoPinnedValue => 'پن شدہ';

  @override
  String get profilePinSuccess => 'آپ کے پروفائل کے اوپر پن ہو گئی۔';

  @override
  String get profileUnpinSuccess =>
      'پن ہٹا دی گئی۔ اپنی معمول کی جگہ پر واپس آ گئی۔';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'آپ زیادہ سے زیادہ $count ویڈیوز پن کر سکتے ہیں۔ جگہ بنانے کے لیے ایک کی پن ہٹائیں۔',
      one: 'آپ $count ویڈیو پن کر سکتے ہیں۔ جگہ بنانے کے لیے اس کی پن ہٹائیں۔',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      'نیٹ ورک تک رسائی نہیں ہو سکی۔ اپنا کنکشن چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get profilePinFailed => 'وہ ویڈیو پن نہیں ہو سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get profileUnpinFailed =>
      'اس ویڈیو کی پن نہیں ہٹ سکی۔ دوبارہ کوشش کریں۔';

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
  String get profileShowMore => 'مزید دکھائیں';

  @override
  String get profileShowLess => 'کم دکھائیں';

  @override
  String get dmMessageDisplayLimitReached =>
      'اس پیغام کا باقی حصہ نہیں دکھایا گیا۔';

  @override
  String get profileCompleteYourProfile => 'اپنا پروفائل مکمل کریں';

  @override
  String get profileCompleteSubtitle =>
      'شروع کرنے کے لیے اپنا نام، بائیو اور تصویر شامل کریں';

  @override
  String get profilePleaseTryAgain => 'براہ کرم دوبارہ کوشش کریں';

  @override
  String get profileSecureYourAccount => 'اپنا اکاؤنٹ محفوظ کریں';

  @override
  String get profileSecureSubtitle =>
      'کسی بھی ڈیوائس پر اپنا اکاؤنٹ بحال کرنے کے لیے ای میل اور پاس ورڈ شامل کریں';

  @override
  String get profileRetryButton => 'دوبارہ کوشش کریں';

  @override
  String get profileSessionExpired => 'سیشن ختم ہو گیا';

  @override
  String get profileSignInToRestore =>
      'مکمل رسائی بحال کرنے کے لیے دوبارہ سائن ان کریں';

  @override
  String get profileSignInButton => 'سائن ان کریں';

  @override
  String get profileMaybeLaterLabel => 'شاید بعد میں';

  @override
  String get profileSecurePrimaryButton => 'ای میل اور پاس ورڈ شامل کریں';

  @override
  String get profileCompletePrimaryButton => 'اپنا پروفائل اپڈیٹ کریں';

  @override
  String get profileLoopsLabel => 'لوپ';

  @override
  String get profileLikesLabel => 'پسندیں';

  @override
  String get profileMyLibraryLabel => 'میری لائبریری';

  @override
  String get profileMessageLabel => 'پیغام';

  @override
  String get profileShareLabel => 'پروفائل شیئر کریں';

  @override
  String get profileDeletedAccountName => 'حذف شدہ اکاؤنٹ';

  @override
  String get inboxActionReportVanishedAccount => 'اس اکاؤنٹ کی رپورٹ کریں';

  @override
  String get inboxActionBlockVanishedAccount => 'اس اکاؤنٹ کو بلاک کریں';

  @override
  String get inboxActionUnblockVanishedAccount => 'اس اکاؤنٹ کو ان بلاک کریں';

  @override
  String get inboxBlockedVanishedAccount => 'اس اکاؤنٹ کو بلاک کیا';

  @override
  String get inboxUnblockedVanishedAccount => 'اس اکاؤنٹ کو ان بلاک کیا';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'اس سے گفتگو آپ کے ان باکس سے ہٹ جائے گی۔ اگر وہ آپ کو دوبارہ پیغام بھیجیں تو نئی گفتگو شروع ہو جائے گی۔';

  @override
  String get inboxConversationDeletedAccountSubtitle => 'یہ اکاؤنٹ حذف ہو گیا';

  @override
  String get profileUserFallback => 'صارف';

  @override
  String get profileLinkCopied => 'پروفائل لنک کاپی ہو گیا';

  @override
  String get profileSetupEditProfileTitle => 'پروفائل میں ترمیم کریں';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'NIP-05 پتہ شامل کرنے سے پہلے اپنا پروفائل ترتیب دیں۔';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'پروفائل بنائیں';

  @override
  String get profileSetupBackLabel => 'واپس';

  @override
  String get profileSetupAboutNostr => 'Nostr کے بارے میں';

  @override
  String get profileSetupProfilePublished => 'پروفائل کامیابی سے شائع ہو گیا!';

  @override
  String get profileSetupUnsavedChangesTitle => 'تبدیلیاں محفوظ کریں؟';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      'جانے سے پہلے اپنی تبدیلیاں محفوظ کریں، یا انہیں رد کر کے آگے بڑھیں۔';

  @override
  String get profileSetupUnsavedChangesSaveButton => 'تبدیلیاں محفوظ کریں';

  @override
  String get profileSetupUnsavedChangesDiscardButton => 'تبدیلیاں رد کریں';

  @override
  String get profileSetupUnsavedChangesKeepButton => 'ترمیم جاری رکھیں';

  @override
  String get profileSetupCreateNewProfile => 'نیا پروفائل بنائیں؟';

  @override
  String get profileSetupNoExistingProfile =>
      'آپ کے ریلے پر کوئی موجودہ پروفائل نہیں ملا۔ شائع کرنے سے نیا پروفائل بن جائے گا۔ جاری رکھیں؟';

  @override
  String get profileSetupPublishButton => 'شائع کریں';

  @override
  String get profileSetupUsernameTaken =>
      'صارف نام ابھی کسی اور نے لے لیا۔ براہ کرم کوئی اور منتخب کریں۔';

  @override
  String get profileSetupClaimFailed =>
      'صارف نام حاصل نہیں ہو سکا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get profileSetupPublishFailed =>
      'پروفائل شائع نہیں ہو سکا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get profileSetupNoRelaysConnected =>
      'نیٹ ورک تک رسائی نہیں ہو سکی۔ اپنا کنکشن چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get profileSetupDisplayNameLabel => 'ڈسپلے نام';

  @override
  String get profileSetupDisplayNameRequired => 'براہ کرم ڈسپلے نام درج کریں';

  @override
  String get profileSetupBioLabel => 'بائیو (اختیاری)';

  @override
  String get profileSetupWebsiteLabel => 'ویب سائٹ (اختیاری)';

  @override
  String get profileSetupPublicKeyLabel => 'عوامی کلید (npub)';

  @override
  String get profileSetupUsernameLabel => 'صارف نام (اختیاری)';

  @override
  String get profileSetupUsernameHelper =>
      'صرف انگریزی حروف (a-z)، ہندسے اور ہائفن استعمال کریں: یہی آپ کا ویب ایڈریس بنے گا، yourname.divine.video۔ خالی جگہ اور علامتیں \"ڈسپلے نام\" میں استعمال کی جا سکتی ہیں۔';

  @override
  String get profileSetupSaveButton => 'محفوظ کریں';

  @override
  String get profileSetupSavingButton => 'محفوظ ہو رہا ہے...';

  @override
  String get profileSetupImageUrlTitle => 'تصویر کا URL شامل کریں';

  @override
  String get profileSetupImageSelectionFailed =>
      'تصویر منتخب نہیں ہو سکی۔ اس کے بجائے نیچے تصویر کا URL پیسٹ کریں۔';

  @override
  String get profileSetupImagesTypeGroup => 'تصاویر';

  @override
  String get cameraPickErrorPermissionDenied =>
      'کیمرے تک رسائی بند ہے۔ تصویر لینے کے لیے ترتیبات میں اسے آن کریں۔';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'اس ڈیوائس پر کیمرے تک رسائی کی اجازت نہیں ہے۔';

  @override
  String get cameraPickErrorBusy =>
      'پکر پہلے سے کھلا ہے۔ اسے بند کر کے دوبارہ کوشش کریں۔';

  @override
  String get cameraPickErrorGeneric => 'کیمرہ نہیں کھل سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get profileSetupGotItButton => 'سمجھ گیا';

  @override
  String get profileSetupUploadFailedGeneric =>
      'اپلوڈ ناکام۔ براہ کرم بعد میں دوبارہ کوشش کریں۔';

  @override
  String get profileSetupUploadNetworkError =>
      'نیٹ ورک خرابی: براہ کرم اپنا انٹرنیٹ کنکشن چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get profileSetupUploadAuthError =>
      'تصدیق کی خرابی: براہ کرم لاگ آؤٹ کر کے دوبارہ لاگ ان کریں۔';

  @override
  String get profileSetupUploadFileTooLarge =>
      'فائل بہت بڑی ہے: براہ کرم چھوٹی تصویر منتخب کریں (زیادہ سے زیادہ 10MB)۔';

  @override
  String get profileSetupUploadServerError =>
      'اپلوڈ ناکام۔ ہمارے سرور عارضی طور پر دستیاب نہیں ہیں۔ براہ کرم تھوڑی دیر میں دوبارہ کوشش کریں۔';

  @override
  String get profileSetupBannerClearButton => 'بینر ہٹائیں';

  @override
  String get profileSetupBannerChangeColor => 'بینر کا رنگ';

  @override
  String get profileSetupChangeBannerTitle => 'بینر تبدیل کریں';

  @override
  String get profileSetupBannerColorPickerTitle => 'بینر کا رنگ تبدیل کریں';

  @override
  String get profileSetupBannerColorCustom => 'حسبِ ضرورت';

  @override
  String get profileSetupBannerColorNone => 'کوئی رنگ نہیں';

  @override
  String get profileSetupBannerColorLime => 'لائم';

  @override
  String get profileSetupBannerColorYellow => 'پیلا';

  @override
  String get profileSetupBannerColorViolet => 'بنفشی';

  @override
  String get profileSetupBannerColorPink => 'گلابی';

  @override
  String get profileSetupBannerColorOrange => 'نارنجی';

  @override
  String get profileSetupBannerColorPurple => 'جامنی';

  @override
  String get profileSetupAvatarClearButton => 'تصویر ہٹائیں';

  @override
  String get profileSetupImageTakePhoto => 'تصویر لیں';

  @override
  String get profileSetupImageUploadFromCameraRoll =>
      'کیمرہ رول سے اپ لوڈ کریں';

  @override
  String get profileSetupImagePasteLink => 'تصویر کا لنک چسپاں کریں';

  @override
  String get profileSetupEditAvatarLabel => 'پروفائل تصویر میں ترمیم کریں';

  @override
  String get profileSetupEditBannerLabel => 'بینر میں ترمیم کریں';

  @override
  String get profileSetupUsernameChecking => 'دستیابی چیک ہو رہی ہے...';

  @override
  String get profileSetupUsernameAvailable => 'صارف نام دستیاب ہے!';

  @override
  String get profileSetupUsernameTakenIndicator =>
      'صارف نام پہلے ہی لیا جا چکا ہے';

  @override
  String get profileSetupUsernameReserved => 'صارف نام مخصوص ہے';

  @override
  String get profileSetupContactSupport => 'سپورٹ سے رابطہ کریں';

  @override
  String get profileSetupCheckAgain => 'دوبارہ چیک کریں';

  @override
  String get profileSetupUsernameBurned => 'یہ صارف نام اب دستیاب نہیں ہے';

  @override
  String get profileSetupUsernameInvalidFormat =>
      'صرف انگریزی حروف (a-z)، ہندسوں اور ہائفن کی اجازت ہے';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'صارف نام ہائفن سے شروع یا ختم نہیں ہو سکتا';

  @override
  String get profileSetupUsernameInvalidLength =>
      'صارف نام 3 تا 63 حروف کا ہونا چاہیے';

  @override
  String get profileSetupUsernameNetworkError =>
      'دستیابی چیک نہیں ہو سکی۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get profileSetupUsernameInvalidFormatGeneric =>
      'صارف نام کا فارمیٹ غلط ہے';

  @override
  String get profileSetupUsernameCheckFailed => 'دستیابی چیک کرنے میں ناکامی';

  @override
  String get profileSetupUsernameReservedTitle => 'صارف نام مخصوص ہے';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return 'نام $username مخصوص ہے۔ بتائیں کہ یہ آپ کا کیوں ہونا چاہیے۔';
  }

  @override
  String get profileSetupUsernameReservedHint =>
      'مثلاً یہ میرے برانڈ کا نام ہے، اسٹیج نام ہے وغیرہ۔';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      'پہلے سے سپورٹ سے رابطہ کر چکے ہیں؟ دیکھنے کے لیے \"دوبارہ چیک کریں\" پر ٹیپ کریں کہ یہ آپ کو مل گیا ہے یا نہیں۔';

  @override
  String get profileSetupSupportRequestSent =>
      'سپورٹ درخواست بھیج دی گئی! ہم جلد آپ سے رابطہ کریں گے۔';

  @override
  String get profileSetupCouldntOpenEmail =>
      'ای میل نہیں کھل سکی۔ یہاں بھیجیں: names@divine.video';

  @override
  String get profileSetupSendRequest => 'درخواست بھیجیں';

  @override
  String get profileSetupUseOwnNip05 => 'اپنا NIP-05 ایڈریس استعمال کریں';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'you@yourdomain.com جیسا نام جو آپ کے Nostr اکاؤنٹ کی طرف اشارہ کرتا ہے۔ اپنا ڈومین نہیں ہے؟ اسے چھوڑ دیں: آپ کا divine.video صارف نام پہلے ہی یہ کام کر رہا ہے۔';

  @override
  String get profileSetupNip05AddressLabel => 'NIP-05 ایڈریس';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'NIP-05 فارمیٹ غلط ہے (مثلاً name@domain.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'divine.video کے لیے اوپر والا صارف نام فیلڈ استعمال کریں';

  @override
  String get nostrSettingsNip05Address => 'NIP-05 ایڈریس';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'اپنا divine.video صارف نام استعمال کریں، یا اپنے ہینڈل کو کسی ایسے ڈومین کے NIP-05 ایڈریس کی طرف اشارہ کریں جو آپ کے کنٹرول میں ہو۔';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'NIP-05 محفوظ کریں';

  @override
  String get nostrSettingsNip05Saved => 'NIP-05 محفوظ ہو گیا';

  @override
  String get nostrSettingsNip05SaveFailed =>
      'NIP-05 محفوظ نہیں ہو سکا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get profileSetupNip05ConfirmTitle => 'اپنا NIP-05 استعمال کریں؟';

  @override
  String get profileSetupNip05ConfirmBody =>
      'NIP-05 آپ کی Nostr شناخت کو you@yourdomain.com جیسے نام سے جوڑتا ہے۔ آپ کے پاس ڈومین کا کنٹرول ہونا چاہیے اور صحیح پاتھ پر تصدیقی فائل ہوسٹ کرنی ہوگی۔ اگر یہ غلط ہوا تو لوگ آپ کو نہیں ڈھونڈ سکیں گے اور آپ کا تصدیق شدہ ہینڈل غائب ہو جائے گا۔ صرف تب جاری رکھیں جب آپ نے یہ سیٹ اپ کر رکھا ہو۔';

  @override
  String get profileSetupNip05ConfirmContinue => 'جاری رکھیں';

  @override
  String get profileSetupNip05ConfirmCancel => 'منسوخ کریں';

  @override
  String get profileSetupProfilePicturePreview => 'پروفائل تصویر کا پیش منظر';

  @override
  String get nostrInfoIntroBuiltOn => 'Divine، Nostr پر بنا ہے،';

  @override
  String get nostrInfoIntroDescription =>
      ' ایک سنسرشپ مزاحم کھلا پروٹوکول ہے جو لوگوں کو کسی ایک کمپنی یا پلیٹ فارم پر انحصار کیے بغیر آن لائن بات چیت کرنے دیتا ہے۔ ';

  @override
  String get nostrInfoIntroIdentity =>
      'جب آپ Divine پر سائن اپ کرتے ہیں تو آپ کو ایک نئی Nostr شناخت ملتی ہے۔';

  @override
  String get nostrInfoOwnership =>
      'Nostr آپ کو اپنے مواد، شناخت اور سوشل گراف کی ملکیت دیتا ہے، جسے آپ کئی ایپس میں استعمال کر سکتے ہیں۔ نتیجہ: زیادہ چوائس، کم لاک اِن، اور ایک زیادہ صحت مند اور مضبوط سماجی انٹرنیٹ۔';

  @override
  String get nostrInfoLingo => 'Nostr کی اصطلاحات:';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      ' آپ کا عوامی Nostr ایڈریس۔ اسے شیئر کرنا محفوظ ہے اور اس سے دوسرے لوگ Nostr ایپس میں آپ کو ڈھونڈ سکتے ہیں، فالو کر سکتے ہیں یا پیغام بھیج سکتے ہیں۔';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      ' آپ کی نجی کلید اور ملکیت کا ثبوت۔ یہ آپ کی Nostr شناخت کا مکمل کنٹرول دیتی ہے، اس لیے ';

  @override
  String get nostrInfoNsecWarning => 'اسے ہمیشہ خفیہ رکھیں!';

  @override
  String get nostrInfoUsernameLabel => 'Nostr صارف نام (NIP-05 ایڈریس):';

  @override
  String get nostrInfoUsernameDescription =>
      ' ایک انسان کے پڑھنے کے قابل نام (جیسے @name.divine.video) جو آپ کے npub سے جڑتا ہے۔ یہ آپ کی Nostr شناخت کو پہچاننا اور تصدیق کرنا آسان بناتا ہے، بالکل ای میل ایڈریس کی طرح۔';

  @override
  String get nostrInfoLearnMoreAt => 'مزید جانیں ';

  @override
  String get nostrInfoGotIt => 'سمجھ گیا!';

  @override
  String get videoGridRefreshLabel => 'مزید ویڈیوز تلاش ہو رہی ہیں';

  @override
  String get videoGridOptionsTitle => 'ویڈیو اختیارات';

  @override
  String get videoGridEditVideo => 'ویڈیو میں ترمیم کریں';

  @override
  String get videoGridPinVideo => 'ویڈیو پن کریں';

  @override
  String get videoGridUnpinVideo => 'پن ہٹائیں';

  @override
  String get videoGridDeleteVideo => 'ویڈیو حذف کریں';

  @override
  String get videoGridDeletingContent => 'مواد حذف ہو رہا ہے...';

  @override
  String get exploreTabFeatured => 'نمایاں';

  @override
  String get exploreTabClassics => 'کلاسکس';

  @override
  String get exploreTabLatest => 'تازہ ترین';

  @override
  String get exploreTabNew => 'نئی';

  @override
  String get exploreTabNewDiviners => 'نئے Diviners';

  @override
  String get exploreTabPopular => 'مقبول';

  @override
  String get exploreTabCategories => 'زمرے';

  @override
  String get exploreTabForYou => 'آپ کے لیے';

  @override
  String get exploreTabLists => 'فہرستیں';

  @override
  String get exploreTabIntegratedApps => 'مربوط ایپس';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return '$sponsor کی جانب سے اسپانسر شدہ';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name، اسپانسر شدہ';
  }

  @override
  String get featuredTabEmpty => 'یہاں ابھی کچھ نہیں ہے۔ جلد دوبارہ دیکھیں۔';

  @override
  String get featuredTabLoadFailed => 'یہ مجموعہ لوڈ نہیں ہو سکا۔';

  @override
  String get featuredTabRetry => 'دوبارہ کوشش کریں';

  @override
  String get exploreNoVideosAvailable => 'کوئی ویڈیو دستیاب نہیں';

  @override
  String get exploreErrorLoadingLists =>
      'فہرستیں لوڈ کرنے میں خرابی۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نئی ویڈیوز',
      one: '1 نئی ویڈیو',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => 'ویڈیو چلائیں';

  @override
  String get videoPlayerMute => 'ویڈیو میوٹ کریں';

  @override
  String get videoPlayerUnmute => 'ویڈیو ان میوٹ کریں';

  @override
  String get videoPlayerTapHint =>
      'چلانے یا روکنے کے لیے ٹیپ کریں۔ پسند کے لیے ڈبل ٹیپ کریں۔';

  @override
  String get videoSettingsMenuOpen => 'پلے بیک ترتیبات کھولیں';

  @override
  String get videoSettingsMenuClose => 'پلے بیک ترتیبات بند کریں';

  @override
  String get videoSettingsCaptionsEnable => 'کیپشن فعال کریں';

  @override
  String get videoSettingsCaptionsDisable => 'کیپشن غیر فعال کریں';

  @override
  String get videoSettingsAutoAdvanceOn => 'خودکار آگے بڑھنا آن';

  @override
  String get videoSettingsAutoAdvanceOff => 'خودکار آگے بڑھنا آف';

  @override
  String get videoSettingsCaptionsOn => 'کیپشن آن';

  @override
  String get videoSettingsCaptionsOff => 'کیپشن آف';

  @override
  String get videoSettingsReactionsOn => 'ردعمل آن';

  @override
  String get videoSettingsReactionsOff => 'ردعمل آف';

  @override
  String get videoSettingsReactionsEnable => 'ردعمل دکھائیں';

  @override
  String get videoSettingsReactionsDisable => 'ردعمل چھپائیں';

  @override
  String get feedReactionDismiss => 'یہ ردعمل چھپائیں';

  @override
  String get feedReactionOpenComment => 'تبصروں میں کھولیں';

  @override
  String get contentWarningLabel => 'مواد انتباہ';

  @override
  String get contentWarningNudity => 'عریانیت';

  @override
  String get contentWarningSexualContent => 'جنسی مواد';

  @override
  String get contentWarningPornography => 'فحش مواد';

  @override
  String get contentWarningGraphicMedia => 'گرافک میڈیا';

  @override
  String get contentWarningViolence => 'تشدد';

  @override
  String get contentWarningSelfHarm => 'خود کو نقصان';

  @override
  String get contentWarningDrugUse => 'منشیات کا استعمال';

  @override
  String get contentWarningAlcohol => 'شراب';

  @override
  String get contentWarningTobacco => 'تمباکو';

  @override
  String get contentWarningGambling => 'جوا';

  @override
  String get contentWarningProfanity => 'گالم گلوچ';

  @override
  String get contentWarningFlashingLights => 'چمکتی روشنیاں';

  @override
  String get contentWarningAiGenerated => 'AI تیار کردہ';

  @override
  String get contentWarningSpoiler => 'اسپوائلر';

  @override
  String get contentWarningSensitiveContent => 'حساس مواد';

  @override
  String get contentWarningDescNudity => 'عریانیت یا جزوی عریانیت پر مشتمل';

  @override
  String get contentWarningDescSexual => 'جنسی مواد پر مشتمل';

  @override
  String get contentWarningDescPorn => 'صریح فحش مواد پر مشتمل';

  @override
  String get contentWarningDescGraphicMedia =>
      'گرافک یا پریشان کن مناظر پر مشتمل';

  @override
  String get contentWarningDescViolence => 'پرتشدد مواد پر مشتمل';

  @override
  String get contentWarningDescSelfHarm =>
      'خود کو نقصان پہنچانے کے حوالے پر مشتمل';

  @override
  String get contentWarningDescDrugs => 'منشیات سے متعلق مواد پر مشتمل';

  @override
  String get contentWarningDescAlcohol => 'شراب سے متعلق مواد پر مشتمل';

  @override
  String get contentWarningDescTobacco => 'تمباکو سے متعلق مواد پر مشتمل';

  @override
  String get contentWarningDescGambling => 'جوے سے متعلق مواد پر مشتمل';

  @override
  String get contentWarningDescProfanity => 'سخت زبان پر مشتمل';

  @override
  String get contentWarningDescFlashingLights =>
      'چمکتی روشنیاں پر مشتمل (روشنی سے حساسیت کا انتباہ)';

  @override
  String get contentWarningDescAiGenerated => 'یہ مواد AI نے تیار کیا ہے';

  @override
  String get contentWarningDescSpoiler => 'اسپوائلر پر مشتمل';

  @override
  String get contentWarningDescContentWarning =>
      'کریئیٹر نے اسے حساس قرار دیا ہے';

  @override
  String get contentWarningDescDefault => 'کریئیٹر نے اس مواد کو فلیگ کیا ہے';

  @override
  String get contentWarningDetailsTitle => 'مواد انتباہات';

  @override
  String get contentWarningDetailsSubtitle => 'کریئیٹر نے یہ لیبل لگائے ہیں:';

  @override
  String get contentWarningManageFilters => 'مواد فلٹرز کا انتظام کریں';

  @override
  String get contentWarningViewAnyway => 'پھر بھی دیکھیں';

  @override
  String get contentWarningReportContentTooltip => 'مواد کی رپورٹ کریں';

  @override
  String get contentWarningBlockUserTooltip => 'صارف کو بلاک کریں';

  @override
  String get contentWarningBlockedTitle => 'مواد بلاک شدہ';

  @override
  String get contentWarningBlockedPolicy =>
      'پالیسی خلاف ورزیوں کی وجہ سے یہ مواد بلاک کر دیا گیا ہے۔';

  @override
  String get contentWarningNoticeTitle => 'مواد نوٹس';

  @override
  String get contentWarningPotentiallyHarmfulTitle =>
      'ممکنہ طور پر نقصان دہ مواد';

  @override
  String get contentWarningView => 'دیکھیں';

  @override
  String get contentWarningReportAction => 'رپورٹ کریں';

  @override
  String get contentWarningHideAllLikeThis => 'اسی طرح کا تمام مواد چھپائیں';

  @override
  String get contentWarningNoFilterYet =>
      'اس انتباہ کے لیے ابھی کوئی محفوظ فلٹر نہیں۔';

  @override
  String get contentWarningHiddenConfirmation =>
      'اب سے ہم ایسی پوسٹیں چھپا دیں گے۔';

  @override
  String get communitySuggestTitle => 'اس کی درجہ بندی میں مدد کریں';

  @override
  String get communitySuggestSubtitle =>
      'مواد انتباہ غائب ہے؟ آپ کی تجویز عوامی، دستخط شدہ ہوگی اور واپس نہیں لی جا سکے گی۔';

  @override
  String get communitySuggestSubmit => 'تجویز کریں';

  @override
  String get communitySuggestSuccess => 'شکریہ۔ آپ کی تجویز بھیج دی گئی۔';

  @override
  String get communitySuggestFailure =>
      'آپ کی تجویز نہیں بھیجی جا سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get communitySuggestAlready => 'آپ یہ تجویز کر چکے ہیں';

  @override
  String get videoErrorNotFound => 'ویڈیو نہیں ملی';

  @override
  String get videoErrorPlayback => 'ویڈیو پلے بیک خرابی';

  @override
  String get videoErrorAgeRestricted => 'عمر محدود مواد';

  @override
  String get videoErrorUnavailable => 'ویڈیو دستیاب نہیں';

  @override
  String get videoErrorUnavailableBody => 'یہ ویڈیو اس وقت دستیاب نہیں ہے۔';

  @override
  String get videoErrorRetry => 'دوبارہ کوشش کریں';

  @override
  String get videoErrorContentRestricted => 'مواد محدود';

  @override
  String get videoErrorContentRestrictedBody =>
      'یہ ویڈیو ہمارے مواد کے قواعد توڑنے پر ہٹا دی گئی۔';

  @override
  String get videoErrorVerifyAgeBody =>
      'یہ ویڈیو دیکھنے کے لیے اپنی عمر کی تصدیق کریں۔';

  @override
  String get videoErrorSkip => 'چھوڑیں';

  @override
  String get videoErrorVerifyAgeButton => 'عمر کی تصدیق کریں';

  @override
  String get videoErrorVerifyAgeFailed =>
      'آپ کی عمر کی تصدیق نہیں ہو سکی۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get videoErrorPlaybackStartFailed =>
      'ہم یہ ویڈیو شروع نہیں کر سکے۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get videoErrorAdultContentLocked =>
      'یہ ویڈیو صرف بالغوں کے لیے دستیاب ہے۔';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      'تصدیق کا وقت ختم ہو گیا۔ اپنا کنکشن چیک کریں یا تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get videoErrorAdultContentHiddenTitle => 'بالغ مواد بند ہے';

  @override
  String get videoErrorAdultContentHiddenBody =>
      'یہ ویڈیو دیکھنے کے لیے اسے مواد فلٹرز میں چالو کریں۔';

  @override
  String get videoErrorAdultContentHiddenAction => 'مواد فلٹرز کھولیں';

  @override
  String get videoDetailLoadError => 'ویڈیو لوڈ نہیں ہو سکی';

  @override
  String get videoDetailLoadErrorBody =>
      'یہاں پہنچتے پہنچتے کچھ گڑبڑ ہو گئی۔ دوبارہ کوشش کریں۔';

  @override
  String get videoDetailNotFoundBody =>
      'ہو سکتا ہے یہ حذف ہو چکی ہو، ہماری پہنچ سے باہر ہو، یا آپ کی ترتیبات نے اسے چھپا دیا ہو۔';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'آپ کا مقامی ڈیٹا بگڑ گیا';

  @override
  String get databaseCorruptionBody =>
      'Divine بند کر کے دوبارہ کھولیں — ہم اسے خودکار طور پر ٹھیک کر دیں گے۔ ہم جتنے مسودے اور کلپس بچا سکیں گے بچا لیں گے، باقی سب دوبارہ لوڈ ہو جائے گا۔';

  @override
  String get databaseCorruptionCloseButton => 'Divine بند کریں';

  @override
  String get videoDetailContextTitle => 'شیئر شدہ ویڈیو';

  @override
  String get videoDetailCloseSemanticLabel => 'ویڈیو پلیئر بند کریں';

  @override
  String get videoFollowButtonFollow => 'فالو کریں';

  @override
  String get audioAttributionOriginalSound => 'اصل آواز';

  @override
  String get audioAttributionUnavailableSound => 'آواز دستیاب نہیں';

  @override
  String videoCollaboratorWithOne(String name) {
    return '@$name کے ساتھ';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return '@$name کے ساتھ +$count';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count شریک کار',
      one: '1 شریک کار',
    );
    return '$_temp0۔ پروفائل دیکھنے کے لیے ٹیپ کریں۔';
  }

  @override
  String get videoCollaboratorPendingDecoration => 'زیر التواء';

  @override
  String get videoCollaboratorPendingSemanticLabel => 'زیر التواء شریک کار';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pending زیر التواء)';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name۔ پروفائل دیکھنے کے لیے ٹیپ کریں۔';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag۔ اس ہیش ٹیگ والی ویڈیوز دیکھنے کے لیے ٹیپ کریں۔';
  }

  @override
  String get listAttributionFallback => 'فہرست';

  @override
  String get shareVideoLabel => 'ویڈیو شیئر کریں';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return '$recipientName کو نہیں بھیجا جا سکا';
  }

  @override
  String get shareFailedToSend => 'ویڈیو نہیں بھیجی جا سکی';

  @override
  String get shareAddedToBookmarks => 'بک مارکس میں شامل ہو گئی';

  @override
  String get shareRemovedFromBookmarks => 'بک مارکس سے ہٹا دی گئی';

  @override
  String get shareFailedToAddBookmark => 'بک مارک شامل نہیں ہو سکا';

  @override
  String get shareFailedToRemoveBookmark => 'بک مارک نہیں ہٹایا جا سکا';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      'آپ کے نجی بک مارکس کھولے نہیں جا سکے، اس لیے کچھ نہیں بدلا۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get shareActionFailed => 'کارروائی ناکام';

  @override
  String get shareWithTitle => 'کس کے ساتھ شیئر کریں';

  @override
  String get shareFindPeople => 'لوگ تلاش کریں';

  @override
  String get shareFindPeopleMultiline => 'لوگ\nتلاش کریں';

  @override
  String get shareDeliveryFailed => 'ابھی بھیجا نہیں جا سکا';

  @override
  String shareDeliveryHeld(String name) {
    return 'جب $name سے رابطہ ممکن ہوگا تو بھیج دیا جائے گا';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => 'بھیج دیا';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return '$name منتخب ہوئے';
  }

  @override
  String shareRecipientSendTo(String name) {
    return '$name کو بھیجیں';
  }

  @override
  String get shareRecipientGestureHint =>
      'بھیجنے کے لیے تھپتھپائیں۔ پیغام شامل کرنے کے لیے دبا کر رکھیں۔';

  @override
  String get shareMessageHint => 'اختیاری پیغام شامل کریں...';

  @override
  String get videoActionUnlike => 'ویڈیو ناپسند کریں';

  @override
  String get videoActionLike => 'ویڈیو پسند کریں';

  @override
  String get videoActionAutoLabel => 'تالیف';

  @override
  String get videoActionLikeLabel => 'پسند';

  @override
  String get videoActionRepostLabel => 'ریوائن';

  @override
  String get videoActionShareLabel => 'شیئر';

  @override
  String get videoActionReportLabel => 'رپورٹ';

  @override
  String get videoActionReport => 'ویڈیو کی رپورٹ کریں';

  @override
  String get videoActionSave => 'ویڈیو محفوظ کریں';

  @override
  String get videoActionEdit => 'ویڈیو میں ترمیم کریں';

  @override
  String get videoActionAboutLabel => 'تفصیلات';

  @override
  String get videoActionEnableAutoAdvance => 'خودکار آگے بڑھنا فعال کریں';

  @override
  String get videoActionDisableAutoAdvance => 'خودکار آگے بڑھنا غیر فعال کریں';

  @override
  String get videoActionRemoveRepost => 'ریپوسٹ ہٹائیں';

  @override
  String get videoActionRepost => 'ویڈیو ریپوسٹ کریں';

  @override
  String get videoActionViewComments => 'تبصرے دیکھیں';

  @override
  String get videoActionMoreOptions => 'مزید اختیارات';

  @override
  String get videoEngagementLikersTitle => 'پسند کرنے والے';

  @override
  String get videoEngagementRepostersTitle => 'ریپوسٹ کرنے والے';

  @override
  String get videoEngagementLikersEmpty => 'ابھی کوئی پسند نہیں';

  @override
  String get videoEngagementRepostersEmpty => 'ابھی کوئی ریپوسٹ نہیں';

  @override
  String get videoEngagementLoadFailed => 'وہ فہرست لوڈ نہیں ہو سکی';

  @override
  String get videoEngagementListIncomplete => 'سب کو لوڈ نہیں کیا جا سکا';

  @override
  String get videoOverlayOpenMetadataFromTitle => 'ویڈیو تفصیلات کھولیں';

  @override
  String get videoOverlayOpenMetadataFromDescription => 'ویڈیو تفصیلات کھولیں';

  @override
  String get videoOverlayCommentBarHint => 'تبصرہ شامل کریں...';

  @override
  String get videoOverlayCommentBarSemanticLabel => 'تبصرہ شامل کریں';

  @override
  String get videoOverlayCommentBarSendLabel => 'تبصرہ بھیجیں';

  @override
  String get videoOverlayCommentPostedSnackbar => 'تبصرہ پوسٹ ہو گیا';

  @override
  String get videoOverlayCommentPostFailedSnackbar => 'تبصرہ پوسٹ نہیں ہو سکا';

  @override
  String videoFeedLoopCountLine(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لوپ',
      one: 'لوپ',
    );
    return '$compactCount $_temp0';
  }

  @override
  String get metadataBadgeNotDivine => 'Divine نہیں';

  @override
  String get metadataBadgeHumanMade => 'انسان کی بنائی ہوئی';

  @override
  String get metadataSoundsLabel => 'آوازیں';

  @override
  String get metadataLinksLabel => 'لنکس';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'لنک اسٹیکر، $url کھولتا ہے';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'پلے لسٹ اسٹیکر، $title کھولتا ہے';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'چیلنج اسٹیکر، $title کھولتا ہے';
  }

  @override
  String get videoStickerMentionSemanticLabel =>
      'ذکر اسٹیکر، پروفائل کھولتا ہے';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'ہیش ٹیگ اسٹیکر، #$hashtag کھولتا ہے';
  }

  @override
  String get videoStickerSoundSemanticLabel => 'ساؤنڈ اسٹیکر، ساؤنڈ کھولتا ہے';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return 'مقام اسٹیکر، $place کو نقشے میں کھولتا ہے';
  }

  @override
  String get videoStickerCountdownSemanticLabel =>
      'الٹی گنتی اسٹیکر، یاد دہانی لگاتا ہے';

  @override
  String get videoStickerReplySemanticLabel =>
      'جواب اسٹیکر، وہ کھولتا ہے جس کا یہ ویڈیو جواب ہے';

  @override
  String get videoStickerCrewSemanticLabel =>
      'ٹولہ اسٹیکر، دکھاتا ہے کہ اس ویڈیو میں کون ہے';

  @override
  String get videoStickerCrewSheetTitle => 'اس ویڈیو میں';

  @override
  String get videoStickerCrewSheetEmpty => 'یہاں دکھانے کے لیے کوئی نہیں۔';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دن',
      one: '$count دن',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet =>
      'یاد دہانی لگ گئی۔ وقت آنے پر ہم آپ کو بتائیں گے۔';

  @override
  String get videoStickerCountdownReminderRemoved => 'یاد دہانی ہٹا دی گئی۔';

  @override
  String get videoStickerCountdownOver => 'یہ الٹی گنتی ختم ہو گئی۔';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'یاد دہانی پانے کے لیے Divine کی اطلاعات آن کریں۔';

  @override
  String get videoStickerCountdownReminderBody =>
      'وقت آ گیا! آپ کی محفوظ کی ہوئی الٹی گنتی ابھی ختم ہوئی۔';

  @override
  String get videoStickerRsvpButton => 'میں شامل ہوں';

  @override
  String get videoStickerRsvpGoingButton => 'آپ شامل ہیں';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count افراد شامل ہیں',
      one: '$count شخص شامل ہے',
      zero: 'ابھی کوئی نہیں',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count افراد شامل ہیں';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return 'میں شامل ہوں: $title';
  }

  @override
  String get videoStickerRsvpSignIn => 'شرکت بتانے کے لیے سائن ان کریں۔';

  @override
  String get videoStickerRsvpUnavailable =>
      'آپ کے اکاؤنٹ کے لیے ایونٹس میں شامل ہونا دستیاب نہیں ہے۔';

  @override
  String get videoStickerRsvpFailed => 'نہیں پہنچا۔ دوبارہ کوشش کریں۔';

  @override
  String get videoStickerRsvpJoined =>
      'آپ شامل ہیں! شروع ہونے پر ہم یاد دلائیں گے۔';

  @override
  String get videoStickerRsvpReminderBody =>
      'ابھی شروع ہو رہا ہے۔ آپ نے شرکت بتائی تھی۔';

  @override
  String get videoStickerQuizRightAnswer => 'درست جواب';

  @override
  String get videoStickerQuizWrongAnswer => 'غلط جواب';

  @override
  String get videoStickerPollSignInToVote => 'ووٹ دینے کے لیے سائن ان کریں۔';

  @override
  String get videoStickerPollNotReady =>
      'ابھی کنیکٹ ہو رہا ہے۔ تھوڑی دیر میں دوبارہ کوشش کریں۔';

  @override
  String get videoStickerPollVoteFailed =>
      'آپ کا ووٹ نہیں پہنچا۔ دوبارہ کوشش کریں۔';

  @override
  String get videoStickerPollVotesArePublic =>
      'ووٹ عوامی ہوتے ہیں۔ کوئی بھی دیکھ سکتا ہے کہ آپ نے کیا چنا۔';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ووٹ',
      one: '1 ووٹ',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => 'جواب دینے کے لیے ٹیپ کریں';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return 'جواب: $question';
  }

  @override
  String get videoStickerAddYoursButton => 'آپ کی باری';

  @override
  String get videoStickerAddYoursWatchSeries => 'سیریز دیکھیں';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'سیریز دیکھیں: $prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return 'قسط $episode از $total';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return 'سیریز $seriesName، قسط $episode از $total';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return 'قسط $episode';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return 'قسط $episode';
  }

  @override
  String get seriesStripLabel => 'اقساط';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return 'قسط $episode، دیکھی گئی';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return 'قسط $episode، چل رہی ہے';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return 'قسط $episode، ابھی نہیں دیکھی گئی';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return 'قسط $episode، نئی';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return 'قسط $episode، دستیاب نہیں';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted اقساط',
      one: '$formatted قسط',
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
  String get seriesSheetSeriesPage => 'سیریز کا صفحہ';

  @override
  String get seriesSheetPlaying => 'چل رہی ہے';

  @override
  String get seriesSheetNew => 'نئی';

  @override
  String get seriesStripShowAllEpisodes => 'تمام اقساط دکھائیں';

  @override
  String seriesStartNudgeMessage(String episode) {
    return 'قسط $episode سے شروع؟';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return 'قسط $first سے شروع کریں';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return 'قسط $episode آنے پر اطلاع حاصل کریں';
  }

  @override
  String get seriesNotifyBellSubscribed =>
      'نئی اقساط آنے پر ہم آپ کو بتائیں گے۔';

  @override
  String get seriesShelfTitle => 'سیریز';

  @override
  String get seriesShelfSeeAll => 'سب دیکھیں';

  @override
  String seriesShelfProgress(String episode, String total) {
    return '$total میں سے قسط $episode تک';
  }

  @override
  String get seriesShelfEmpty => 'ابھی کوئی سیریز نہیں';

  @override
  String get exploreTabSeries => 'سیریز';

  @override
  String get seriesDiscoveryEmptyTitle => 'ابھی کوئی سیریز نہیں';

  @override
  String get seriesDiscoveryEmptyBody =>
      'جب کری ایٹرز اقساط پوسٹ کرنا شروع کریں گے تو ان کی سیریز یہاں نظر آئیں گی۔';

  @override
  String get seriesDiscoveryErrorTitle => 'سیریز لوڈ نہیں ہو سکیں';

  @override
  String get seriesDiscoveryErrorBody =>
      'اپنا کنکشن چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get seriesDiscoveryRetry => 'دوبارہ کوشش کریں';

  @override
  String get seriesDiscoveryLoadingLabel => 'سیریز لوڈ ہو رہی ہیں';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return 'قسط $episode، اگلی';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status: $title';
  }

  @override
  String get videoSeriesNotCreated =>
      'آپ کی سیریز نہیں بن سکی۔ اپنا کنکشن چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get videoSeriesPartTooShort =>
      'پوسٹ کرنے سے پہلے ہر قسط کا دورانیہ کم از کم آدھا سیکنڈ رکھیں۔';

  @override
  String get videoSeriesScheduled =>
      '60s سیریز فوراً پوسٹ ہوتی ہے، اس لیے اس کا پوسٹ کا وقت نہیں ہو سکتا۔ پوسٹ کا وقت “ابھی” پر سیٹ کریں۔';

  @override
  String get videoMetadataSeriesLabel => 'سیریز';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'سیریز منتخب کریں';

  @override
  String get videoMetadataSeriesNone => 'کوئی نہیں';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · قسط $episode کے طور پر پوسٹ ہوگی';
  }

  @override
  String get videoMetadataSeriesUnnamed => 'بلا عنوان سیریز';

  @override
  String get videoSeriesPickerTitle => 'سیریز میں شامل کریں';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count اقساط',
      one: '$count قسط',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'یہ ویڈیو قسط $episode بنے گی';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return 'قسط $episode بنے گی';
  }

  @override
  String get videoSeriesPickerNoSeries => 'کوئی سیریز نہیں';

  @override
  String get seriesAddEpisodesAction => 'اقساط شامل کریں';

  @override
  String get seriesAddEpisodesHint =>
      'ویڈیوز پر اسی ترتیب سے ٹیپ کریں جس میں آپ انہیں چلانا چاہتے ہیں۔';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count اقساط شامل کریں',
      one: '$count قسط شامل کریں',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count اقساط شامل ہو گئیں',
      one: '$count قسط شامل ہو گئی',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ویڈیوز شامل نہیں ہو سکیں۔ دوبارہ کوشش کریں۔',
      one: '$count ویڈیو شامل نہیں ہو سکی۔ دوبارہ کوشش کریں۔',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => 'شامل کرنے کے لیے کوئی اور ویڈیو نہیں';

  @override
  String get seriesCreateNext => 'اگلا';

  @override
  String get seriesCreateSkip => 'چھوڑیں';

  @override
  String get seriesCreateEmptyTitle => 'اقساط بعد میں شامل کریں؟';

  @override
  String get seriesCreateEmptyBody =>
      'خالی سیریز دریافت یا آپ کے عوامی پروفائل میں نظر نہیں آتیں۔ لنک رکھنے والا کوئی بھی شخص انہیں کھول سکتا ہے۔';

  @override
  String get seriesManageEpisodesTitle => 'اقساط کا نظم کریں';

  @override
  String get seriesManageEpisodesEmpty => 'کوئی قسط باقی نہیں';

  @override
  String get seriesManageEpisodesSuccess => 'اقساط اپڈیٹ ہو گئیں';

  @override
  String get seriesManageEpisodesFailure =>
      'آپ کی تبدیلیاں محفوظ نہیں ہو سکیں۔ دوبارہ کوشش کریں۔';

  @override
  String seriesEpisodePosted(String date) {
    return '$date کو پوسٹ کیا گیا';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return 'قسط $episode ہٹائیں';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return 'قسط $episode ہٹائیں؟';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody =>
      'جب آپ محفوظ کریں گے تو یہ سیریز سے نکل جائے گی۔ ویڈیو حذف نہیں ہوگی۔';

  @override
  String get seriesRemoveEpisodeConfirmButton => 'ہٹائیں';

  @override
  String get seriesMoveEpisodesTitle => 'اس سیریز میں منتقل کریں؟';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count ویڈیوز کسی اور سیریز کی اقساط ہیں۔ وہ اس سیریز سے نکل جائیں گی۔',
      one: '$count ویڈیو کسی اور سیریز کی قسط ہے۔ وہ اس سیریز سے نکل جائے گی۔',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => 'منتقل کریں';

  @override
  String get videoSeriesNewSeries => 'نئی سیریز';

  @override
  String get videoSeriesNameLabel => 'سیریز کا نام';

  @override
  String get videoSeriesEpisodeTagsLabel => 'اقساط کے ٹیگز';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      'نئی اقساط انہی ٹیگز کے ساتھ شروع ہوں گی۔ آپ ہر پوسٹ پر انہیں اب بھی بدل سکتے ہیں۔';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نے حصہ لیا',
      one: '$count نے حصہ لیا',
      zero: 'پہلے آپ',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count نے حصہ لیا';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel => 'دیکھیں کس نے حصہ لیا';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'آپ کی باری: $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count جوابات',
      one: '$count جواب',
      zero: 'ابھی کوئی جواب نہیں',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '$count جوابات';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ویڈیو جوابات دیکھیں',
      one: '$count ویڈیو جواب دیکھیں',
      zero: 'ویڈیو جوابات، ابھی کوئی نہیں',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return '$count ویڈیو جوابات دیکھیں';
  }

  @override
  String get videoStickerQuestionSignIn => 'جواب دینے کے لیے سائن ان کریں۔';

  @override
  String get videoStickerQuestionUnavailable =>
      'آپ کے اکاؤنٹ کے لیے سوالوں کے جواب دینا دستیاب نہیں ہے۔';

  @override
  String get videoStickerQuestionAnswerTitle => 'جواب دیں';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'آپ کا جواب';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return 'آپ کا جواب صرف $name دیکھ سکتے ہیں۔ وہ اسے کسی ویڈیو میں، آپ کے نام کے بغیر، شیئر کر سکتے ہیں۔';
  }

  @override
  String get videoStickerQuestionAnswerSend => 'بھیجیں';

  @override
  String get videoStickerQuestionAnswerSent => 'جواب بھیج دیا گیا۔';

  @override
  String get videoStickerQuestionAnswerTooLong =>
      'یہ جواب بھیجنے کے لیے بہت لمبا ہے۔';

  @override
  String get videoStickerQuestionAnswerFailed =>
      'آپ کا جواب نہیں پہنچا۔ دوبارہ کوشش کریں۔';

  @override
  String get videoStickerAddYoursSignIn => 'حصہ لینے کے لیے سائن ان کریں۔';

  @override
  String get videoStickerRepliesManageTitle => 'ویڈیو جوابات';

  @override
  String get videoStickerRepliesEmpty => 'ابھی کوئی ویڈیو جواب نہیں۔';

  @override
  String get videoStickerRepliesLoadFailed => 'جوابات لوڈ نہیں ہو سکے۔';

  @override
  String get videoStickerRepliesRetry => 'دوبارہ کوشش کریں';

  @override
  String get videoStickerRepliesPin => 'پن کریں';

  @override
  String get videoStickerRepliesUnpin => 'پن ہٹائیں';

  @override
  String get videoStickerRepliesHide => 'چھپائیں';

  @override
  String get videoStickerRepliesShow => 'دکھائیں';

  @override
  String get videoStickerRepliesPinned => 'پن شدہ';

  @override
  String get videoStickerRepliesHidden => 'چھپا ہوا';

  @override
  String get videoStickerRepliesSaveFailed =>
      'محفوظ نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return '$name کا جواب دیکھیں';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'یہ لنک Divine سے باہر کھلتا ہے۔ آگے جانے سے پہلے ایڈریس دیکھ لیں۔';

  @override
  String get metadataOriginalSound => 'اصل آواز';

  @override
  String get metadataVerificationLabel => 'تصدیق';

  @override
  String get metadataDeviceAttestation => 'ڈیوائس تصدیق';

  @override
  String get metadataPgpSignature => 'PGP دستخط';

  @override
  String get metadataC2paCredentials => 'C2PA مواد اسناد';

  @override
  String get metadataProofManifest => 'ثبوت مینی فیسٹ';

  @override
  String get metadataVerificationInfoTooltip => 'ان جانچوں کا کیا مطلب ہے؟';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle => 'ان جانچوں کا مطلب';

  @override
  String get metadataVerificationInfoIntro =>
      'ٹک کا نشان بتاتا ہے کہ ثبوت کا یہ حصہ جانچ میں کامیاب رہا۔';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'ڈیوائس کی درست تصدیق یہ دکھا سکتی ہے کہ اصلی Divine ایپ نے اس فائل کو پروسیس کیا ہے۔ اس سے یہ پتا نہیں چلتا کہ ویڈیو کیسے فلمائی گئی۔';

  @override
  String get metadataVerificationInfoPgpSignature =>
      'درست PGP دستخط یہ ثابت کرنے میں مدد دیتے ہیں کہ تیار شدہ ویڈیو دستخط کیے جانے کے بعد سے نہیں بدلی۔';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      'صنعتی معیار کا ماخذ ریکارڈ جو فائل کے اندر ساتھ سفر کرتا ہے — اس لیے Divine کے علاوہ ایپس بھی اسے جانچ سکتی ہیں۔';

  @override
  String get metadataVerificationInfoProofManifest =>
      'ویڈیو کے ساتھ شائع کیا گیا ProofMode ریکارڈ: فائل کا فنگر پرنٹ اور اس سے منسلک ثبوت۔';

  @override
  String get metadataVerificationInfoFootnote =>
      'ٹک کا نشان نہ ہونے کا مطلب ہے کہ ہم اس حصے کی تصدیق نہیں کر سکے۔ اس کا مطلب یہ نہیں کہ ویڈیو جعلی ہے۔';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return '$url پر مزید جانیں';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check: کامیاب';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check: تصدیق نہیں ہو سکی';
  }

  @override
  String get metadataCreatorLabel => 'کریئیٹر';

  @override
  String get metadataCollaboratorsLabel => 'شریک کار';

  @override
  String get metadataInspiredByLabel => 'متاثر از';

  @override
  String get metadataRepostedByLabel => 'ریپوسٹ کرنے والے';

  @override
  String get metadataInListsLabel => 'فہرستوں میں';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count مزید',
      one: '+$count مزید',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'سب دیکھیں';

  @override
  String get videoListsTitle => 'اس ویڈیو والی فہرستیں';

  @override
  String get videoListsEmpty => 'کوئی عوامی فہرست نہیں ملی';

  @override
  String get videoListsIncomplete =>
      'حال ہی میں اپ ڈیٹ ہونے والی فہرستیں دکھائی جا رہی ہیں۔';

  @override
  String metadataMoreReposters(int count) {
    return '+$count مزید';
  }

  @override
  String metadataLoopsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لوپ',
      one: 'لوپ',
    );
    return '$_temp0';
  }

  @override
  String get metadataLikesLabel => 'پسندیں';

  @override
  String get metadataCommentsLabel => 'تبصرے';

  @override
  String get metadataRepostsLabel => 'ریپوسٹس';

  @override
  String get metadataVineStatsLabel => 'Vine پر';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops لوپ · $likes پسندیں · $comments تبصرے · $reposts ریپوسٹس';
  }

  @override
  String get metadataDivineStatsLabel => 'Divine پر';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views ویوز · $likes پسندیں · $comments تبصرے · $reposts ریپوسٹس';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes پسندیں · $comments تبصرے · $reposts ریپوسٹس';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return '$date کو پوسٹ کیا گیا';
  }

  @override
  String get devOptionsTitle => 'ڈویلپر اختیارات';

  @override
  String get devOptionsDisableDeveloperMode => 'ڈویلپر موڈ غیر فعال کریں';

  @override
  String get devOptionsDisableDeveloperModeSubtitle =>
      'ترتیبات سے ڈویلپر اختیارات چھپائیں';

  @override
  String get devOptionsDisableDeveloperModeToast =>
      'ڈویلپر موڈ غیر فعال ہو گیا';

  @override
  String get devOptionsShorebirdTitle => 'Shorebird پیچز';

  @override
  String get devOptionsShorebirdPatchLabel => 'چلتا ہوا پیچ';

  @override
  String get devOptionsShorebirdNoPatch => 'کوئی پیچ انسٹال نہیں';

  @override
  String get devOptionsShorebirdUnavailable => 'اس بلڈ میں دستیاب نہیں';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'پیچ صرف shorebird release سے بنائی گئی بلڈ میں کام کرتے ہیں۔';

  @override
  String get devOptionsShorebirdLoading => 'پیچ کی حالت پڑھی جا رہی ہے…';

  @override
  String get devOptionsShorebirdNotChecked =>
      'اسٹیجنگ ٹریک ابھی چیک نہیں کیا گیا۔';

  @override
  String get devOptionsShorebirdCheck => 'اسٹیجنگ ٹریک چیک کریں';

  @override
  String get devOptionsShorebirdApply => 'اسٹیجنگ پیچ لگائیں';

  @override
  String get devOptionsShorebirdUseStable => 'مستحکم اپ ڈیٹس پر واپس جائیں';

  @override
  String get devOptionsShorebirdChecking => 'اسٹیجنگ ٹریک چیک ہو رہا ہے…';

  @override
  String get devOptionsShorebirdUpdateAvailable =>
      'اسٹیجنگ پیچ لگانے کے لیے تیار ہے۔';

  @override
  String get devOptionsShorebirdUpToDate =>
      'اس ریلیز کے لیے کوئی اسٹیجنگ پیچ نہیں۔';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'ڈاؤن لوڈ ہو گیا۔ اسے لوڈ کرنے کے لیے ایپ دوبارہ شروع کریں۔';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'رول بیک تیار ہے۔ بنیادی ریلیز پر واپس جانے کے لیے دوبارہ شروع کریں۔';

  @override
  String get devOptionsShorebirdApplying => 'ڈاؤن لوڈ اور انسٹال ہو رہا ہے…';

  @override
  String get devOptionsShorebirdApplied =>
      'انسٹال ہو گیا۔ اسے لوڈ کرنے کے لیے ایپ دوبارہ شروع کریں۔';

  @override
  String get devOptionsShorebirdUnchanged =>
      'کچھ انسٹال نہیں ہوا۔ اسٹیجنگ ٹریک چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get devOptionsShorebirdSelectingStableTrack =>
      'مستحکم ٹریک منتخب کیا جا رہا ہے…';

  @override
  String get devOptionsShorebirdStableRestored =>
      'مستحکم ٹریک منتخب ہو گیا۔ مستحکم پیچ چیک کرنے کے لیے ایپ دوبارہ شروع کریں۔';

  @override
  String get devOptionsShorebirdFailure =>
      'یہ کام نہیں ہوا۔ تفصیلات کے لیے لاگز دیکھیں۔';

  @override
  String get devOptionsPageLoadTimes => 'صفحہ لوڈ اوقات';

  @override
  String get devOptionsNoPageLoads =>
      'ابھی کوئی صفحہ لوڈ ریکارڈ نہیں ہوا۔\nٹائمنگ ڈیٹا دیکھنے کے لیے ایپ میں یہاں وہاں جائیں۔';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return 'نظر آیا: ${visibleMs}ms  |  ڈیٹا: ${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => 'سب سے سست اسکرینیں';

  @override
  String get devOptionsVideoPlaybackFormat => 'ویڈیو پلے بیک فارمیٹ';

  @override
  String get devOptionsSwitchEnvironmentTitle => 'ماحول تبدیل کریں؟';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return '$envName پر جائیں؟\n\nاس سے کیش شدہ ویڈیو ڈیٹا صاف ہو جائے گا اور نئے ریلے سے دوبارہ کنکشن ہوگا۔';
  }

  @override
  String get devOptionsCancel => 'منسوخ کریں';

  @override
  String get devOptionsSwitch => 'تبدیل کریں';

  @override
  String devOptionsSwitchedTo(String envName) {
    return '$envName پر تبدیل ہو گیا';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return '$formatName پر تبدیل ہو گیا — کیش صاف ہو گئی';
  }

  @override
  String get featureFlagTitle => 'فیچر فلیگز';

  @override
  String get featureFlagResetAllTooltip => 'تمام فلیگز ڈیفالٹ پر ری سیٹ کریں';

  @override
  String get featureFlagError => 'خرابی';

  @override
  String get relaySettingsTitle => 'ریلے';

  @override
  String get relaySettingsInfoTitle =>
      'Divine ایک کھلا سسٹم ہے — آپ اپنے کنکشنز خود کنٹرول کرتے ہیں';

  @override
  String get relaySettingsInfoDescription =>
      'یہ ریلے آپ کے مواد کو غیر مرکزی Nostr نیٹ ورک میں تقسیم کرتے ہیں۔ آپ جیسی مرضی ریلے شامل یا ہٹا سکتے ہیں۔';

  @override
  String get relaySettingsLearnMoreNostr => 'Nostr کے بارے میں مزید جانیں →';

  @override
  String get relaySettingsFindPublicRelays =>
      'عوامی ریلے nostr.co.uk پر تلاش کریں →';

  @override
  String get relaySettingsAppNotFunctional => 'ایپ کام نہیں کر رہی';

  @override
  String get relaySettingsRequiresRelay =>
      'Divine کو ویڈیوز لوڈ کرنے، مواد پوسٹ کرنے اور ڈیٹا سنک کرنے کے لیے کم از کم ایک ریلے درکار ہے۔';

  @override
  String get relaySettingsRestoreDefaultRelay => 'ڈیفالٹ ریلے بحال کریں';

  @override
  String get relaySettingsAddCustomRelay => 'کسٹم ریلے شامل کریں';

  @override
  String get relaySettingsAddRelay => 'ریلے شامل کریں';

  @override
  String get relaySettingsRetry => 'دوبارہ کوشش کریں';

  @override
  String get relaySettingsNoStats => 'ابھی کوئی اعداد و شمار دستیاب نہیں';

  @override
  String get relaySettingsConnection => 'کنکشن';

  @override
  String get relaySettingsConnected => 'منسلک';

  @override
  String get relaySettingsDisconnected => 'منقطع';

  @override
  String get relaySettingsSessionDuration => 'سیشن دورانیہ';

  @override
  String get relaySettingsLastConnected => 'آخری منسلک';

  @override
  String get relaySettingsDisconnectedLabel => 'منقطع';

  @override
  String get relaySettingsReason => 'وجہ';

  @override
  String get relaySettingsActiveSubscriptions => 'فعال سبسکرپشنز';

  @override
  String get relaySettingsTotalSubscriptions => 'کل سبسکرپشنز';

  @override
  String get relaySettingsEventsReceived => 'موصول شدہ ایونٹس';

  @override
  String get relaySettingsEventsSent => 'بھیجے گئے ایونٹس';

  @override
  String get relaySettingsRequestsThisSession => 'اس سیشن کی درخواستیں';

  @override
  String get relaySettingsFailedRequests => 'ناکام درخواستیں';

  @override
  String get relaySettingsLoadingRelayInfo => 'ریلے معلومات لوڈ ہو رہی ہیں...';

  @override
  String get relaySettingsAboutRelay => 'ریلے کے بارے میں';

  @override
  String get relaySettingsSupportedNips => 'تعاون یافتہ NIPs';

  @override
  String get relaySettingsSoftware => 'سافٹ ویئر';

  @override
  String get relaySettingsViewWebsite => 'ویب سائٹ دیکھیں';

  @override
  String get relaySettingsRemoveRelayTitle => 'ریلے ہٹائیں؟';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return 'کیا آپ واقعی یہ ریلے ہٹانا چاہتے ہیں؟\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle => 'Divine کا ریلے ہٹائیں؟';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'Divine کا ریلے ہٹانے سے ایپ کا تجربہ خراب ہو جائے گا۔ ویڈیوز، پوسٹنگ اور سنک کم قابلِ بھروسہ ہو سکتے ہیں۔ یہ صرف تجربہ کار Nostr صارفین کو کرنا چاہیے۔\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'ریلے ہٹائیں';

  @override
  String get relaySettingsCancel => 'منسوخ کریں';

  @override
  String get relaySettingsRemove => 'ہٹائیں';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'ریلے ہٹا دیا گیا: $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay => 'ریلے نہیں ہٹایا جا سکا';

  @override
  String get relaySettingsForcingReconnection =>
      'ریلے دوبارہ کنکشن پر مجبور کیا جا رہا ہے...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    return '$count ریلے سے منسلک!';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      'ریلے سے منسلک نہیں ہو سکا۔ براہ کرم اپنا نیٹ ورک کنکشن چیک کریں۔';

  @override
  String get relaySettingsStillConnecting =>
      'ریلے سے ابھی بھی منسلک ہو رہا ہے۔ براہ کرم تھوڑا انتظار کریں۔';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'اس ڈیوائس پر محفوظ ہو گیا۔ اشاعت دوبارہ کام کرنے لگے تو ہم اسے آپ کے اکاؤنٹ سے ہم آہنگ کر دیں گے۔';

  @override
  String get relaySettingsAddRelayTitle => 'ریلے شامل کریں';

  @override
  String get relaySettingsAddRelayPrompt =>
      'جس ریلے کو شامل کرنا چاہتے ہیں اس کا WebSocket URL درج کریں:';

  @override
  String get relaySettingsBrowsePublicRelays =>
      'عوامی ریلے nostr.co.uk پر دیکھیں';

  @override
  String get relaySettingsAdd => 'شامل کریں';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'ریلے شامل ہو گیا: $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'ریلے شامل نہیں ہو سکا۔ براہ کرم URL چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get relaySettingsInvalidUrl =>
      'ریلے URL کا آغاز wss:// یا ws:// سے ہونا چاہیے';

  @override
  String get relaySettingsInsecureUrl =>
      'ریلے URL میں wss:// ہونا چاہیے (ws:// صرف localhost کے لیے جائز ہے)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return 'ڈیفالٹ ریلے بحال ہو گیا: $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      'ڈیفالٹ ریلے بحال نہیں ہو سکا۔ براہ کرم اپنا نیٹ ورک کنکشن چیک کریں۔';

  @override
  String get relaySettingsCouldNotOpenBrowser => 'براؤزر نہیں کھل سکا';

  @override
  String get relaySettingsFailedToOpenLink => 'لنک نہیں کھل سکا';

  @override
  String get relaySettingsExternalRelay => 'بیرونی ریلے';

  @override
  String get relaySettingsNotConnected => 'منسلک نہیں';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return '$duration پہلے منقطع';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    return '$count سبسکرپشنز';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '$count ایونٹس';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return '$duration پہلے';
  }

  @override
  String get nostrSettingsIntro =>
      'Divine غیر مرکزی اشاعت کے لیے Nostr پروٹوکول استعمال کرتا ہے۔ آپ کا مواد آپ کے منتخب کردہ ریلے پر رہتا ہے، اور آپ کی کلیدیں ہی آپ کی شناخت ہیں۔';

  @override
  String get nostrSettingsSectionNetwork => 'نیٹ ورک';

  @override
  String get nostrSettingsSectionAccount => 'اکاؤنٹ';

  @override
  String get nostrSettingsSectionDangerZone => 'خطرناک زون';

  @override
  String get nostrSettingsRelays => 'ریلے';

  @override
  String get nostrSettingsRelaysSubtitle => 'Nostr ریلے کنکشنز کا انتظام کریں';

  @override
  String get nostrSettingsRelayDiagnostics => 'ریلے تشخیص';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle =>
      'ریلے کنکٹیویٹی اور نیٹ ورک مسائل کی ڈیبگنگ کریں';

  @override
  String get nostrSettingsMediaServers => 'میڈیا سرورز';

  @override
  String get nostrSettingsMediaServersSubtitle =>
      'Blossom اپلوڈ سرورز کنفیگر کریں';

  @override
  String get settingsDeveloperOptions => 'ڈویلپر اختیارات';

  @override
  String get settingsDeveloperOptionsSubtitle => 'ماحول سوئچر اور ڈیبگ ترتیبات';

  @override
  String get nostrSettingsKeyManagement => 'کلید مینجمنٹ';

  @override
  String get nostrSettingsKeyManagementSubtitle =>
      'اپنی Nostr کلیدیں ایکسپورٹ، بیک اپ اور بحال کریں';

  @override
  String get nostrSettingsClientAttribution => 'کلائنٹ انتساب';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      'آپ کے شائع کردہ ایونٹس پر Divine کلائنٹ ٹیگ شامل کریں تاکہ دیگر Nostr ایپس انہیں درست طریقے سے منسوب کر سکیں۔ اس کے بغیر، آپ کی بھیجی گئی رپورٹس ہمارے ماڈریٹرز کے جائزے میں کم وزن رکھتی ہیں۔ اس کے بغیر محفوظ کی گئی آپ کی فہرستیں دریافت میں نظر نہیں آتیں۔';

  @override
  String get nostrSettingsMoveAccount => 'اپنا اکاؤنٹ منتقل کریں';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'اپنا آرکائیو ڈاؤن لوڈ کریں اور اپنی پوسٹس اور ویڈیوز کو کسی اور ریلے یا میڈیا سرور پر منتقل کریں۔';

  @override
  String get nostrSettingsRemoveKeys => 'اس اکاؤنٹ کو اس ڈیوائس سے ہٹائیں';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'اس ڈیوائس سے اس اکاؤنٹ کا مقامی لاگ اِن ہٹائیں۔ اس اکاؤنٹ کے مقامی مسودے اور کلپس محفوظ رہیں گے۔';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'اس اکاؤنٹ کو اس ڈیوائس سے نہیں ہٹایا جا سکا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get nostrSettingsDeleteAccount => 'اکاؤنٹ اور ڈیٹا حذف کریں';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'آپ کے مواد کے لیے حذف کی درخواستیں بھیجتا ہے اور اس ڈیوائس پر آپ کو سائن آؤٹ کرتا ہے۔ ریلے، کلائنٹس، سرچ انڈیکسز اور دیگر سائن اِن ڈیوائسز کے پاس کاپیاں رہ سکتی ہیں۔';

  @override
  String get relayDiagnosticTitle => 'ریلے تشخیص';

  @override
  String get relayDiagnosticRefreshTooltip => 'تشخیص ریفریش کریں';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return 'آخری ریفریش: $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'ریلے اسٹیٹس';

  @override
  String get relayDiagnosticInitialized => 'تیار شدہ';

  @override
  String get relayDiagnosticReady => 'تیار';

  @override
  String get relayDiagnosticNotInitialized => 'تیار نہیں ہوا';

  @override
  String get relayDiagnosticDatabaseEvents => 'ڈیٹابیس ایونٹس';

  @override
  String get relayDiagnosticActiveSubscriptions => 'فعال سبسکرپشنز';

  @override
  String get relayDiagnosticExternalRelays => 'بیرونی ریلے';

  @override
  String get relayDiagnosticConfigured => 'کنفیگر شدہ';

  @override
  String relayDiagnosticRelayCount(int count) {
    return '$count ریلے';
  }

  @override
  String get relayDiagnosticConnectedLabel => 'منسلک';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => 'ویڈیو ایونٹس';

  @override
  String get relayDiagnosticHomeFeed => 'ہوم فیڈ';

  @override
  String relayDiagnosticVideosCount(int count) {
    return '$count ویڈیوز';
  }

  @override
  String get relayDiagnosticDiscovery => 'دریافت';

  @override
  String get relayDiagnosticLoading => 'لوڈ ہو رہا ہے';

  @override
  String get relayDiagnosticYes => 'ہاں';

  @override
  String get relayDiagnosticNo => 'نہیں';

  @override
  String get relayDiagnosticTestDirectQuery => 'براہ راست استفسار ٹیسٹ کریں';

  @override
  String get relayDiagnosticNetworkConnectivity => 'نیٹ ورک کنکٹیویٹی';

  @override
  String get relayDiagnosticRunNetworkTest => 'نیٹ ورک ٹیسٹ چلائیں';

  @override
  String get relayDiagnosticBlossomServer => 'Blossom سرور';

  @override
  String get relayDiagnosticTestAllEndpoints => 'تمام اینڈ پوائنٹس ٹیسٹ کریں';

  @override
  String get relayDiagnosticStatus => 'اسٹیٹس';

  @override
  String get relayDiagnosticUrl => 'URL';

  @override
  String get relayDiagnosticError => 'خرابی';

  @override
  String get relayDiagnosticFunnelCakeApi => 'FunnelCake API';

  @override
  String get relayDiagnosticBaseUrl => 'بیس URL';

  @override
  String get relayDiagnosticSummary => 'خلاصہ';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount ٹھیک (اوسط ${avgMs}ms)';
  }

  @override
  String get relayDiagnosticRetestAll => 'سب دوبارہ ٹیسٹ کریں';

  @override
  String get relayDiagnosticRetrying => 'دوبارہ کوشش ہو رہی ہے...';

  @override
  String get relayDiagnosticRetryConnection => 'کنکشن دوبارہ کوشش کریں';

  @override
  String get relayDiagnosticTroubleshooting => 'خرابی کا ازالہ';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• سبز اسٹیٹس = منسلک اور کام کر رہا ہے\n• سرخ اسٹیٹس = کنکشن ناکام\n• اگر نیٹ ورک ٹیسٹ ناکام ہو تو انٹرنیٹ کنکشن چیک کریں\n• اگر ریلے کنفیگر ہیں مگر منسلک نہیں تو \"کنکشن دوبارہ کوشش کریں\" پر ٹیپ کریں\n• ڈیبگنگ کے لیے اس اسکرین کا اسکرین شاٹ لیں';

  @override
  String get relayDiagnosticAllEndpointsHealthy =>
      'تمام REST اینڈ پوائنٹس صحت مند ہیں!';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      'کچھ REST اینڈ پوائنٹس ناکام ہوئے — تفصیلات اوپر دیکھیں';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    return 'ڈیٹابیس میں $count ویڈیو ایونٹس ملے';
  }

  @override
  String get relayDiagnosticQueryFailed =>
      'استفسار ناکام۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    return '$count ریلے سے منسلک!';
  }

  @override
  String get relayDiagnosticFailedToConnect =>
      'کسی بھی ریلے سے منسلک نہیں ہو سکا';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      'کنکشن کی دوبارہ کوشش ناکام۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get relayDiagnosticConnectedAuthenticated => 'منسلک اور تصدیق شدہ';

  @override
  String get relayDiagnosticConnectedOnly => 'منسلک';

  @override
  String get relayDiagnosticNotConnected => 'منسلک نہیں';

  @override
  String get relayDiagnosticNoRelaysConfigured => 'کوئی ریلے کنفیگر نہیں';

  @override
  String get relayDiagnosticFailed => 'ناکام';

  @override
  String get notificationSettingsTitle => 'اطلاعات';

  @override
  String get notificationSettingsResetTooltip => 'ڈیفالٹ پر ری سیٹ کریں';

  @override
  String get notificationSettingsDelivery => 'ترسیل';

  @override
  String get notificationSettingsDeliveryInstant => 'فوری';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      'ہر اطلاع، جیسے ہی کچھ ہو';

  @override
  String get notificationSettingsDeliverySummarized => 'خلاصہ';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      'کم اطلاعات: ہم پسندوں اور ریپوسٹس کو اکٹھا کرتے ہیں اور رات کو خاموش رہتے ہیں';

  @override
  String get notificationSettingsTypes => 'اطلاعات کی اقسام';

  @override
  String get notificationSettingsLikes => 'پسندیں';

  @override
  String get notificationSettingsLikesSubtitle =>
      'جب کوئی آپ کی ویڈیوز پسند کرے';

  @override
  String get notificationSettingsComments => 'تبصرے';

  @override
  String get notificationSettingsCommentsSubtitle =>
      'جب کوئی آپ کی ویڈیوز پر تبصرہ کرے';

  @override
  String get notificationSettingsFollows => 'فالو';

  @override
  String get notificationSettingsFollowsSubtitle => 'جب کوئی آپ کو فالو کرے';

  @override
  String get notificationSettingsMentions => 'ذکر';

  @override
  String get notificationSettingsMentionsSubtitle => 'جب آپ کا ذکر ہو';

  @override
  String get notificationSettingsReposts => 'ریپوسٹس';

  @override
  String get notificationSettingsRepostsSubtitle =>
      'جب کوئی آپ کی ویڈیوز ریپوسٹ کرے';

  @override
  String get notificationSettingsNewPosts => 'نئی ویڈیوز';

  @override
  String get notificationSettingsNewPostsSubtitle =>
      'جب آپ کا فالو کردہ کوئی شخص پوسٹ کرے';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle =>
      'نئی پوسٹ کی سرگرمی لاک اسکرین پر دکھائیں';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      'آپ کی پوسٹ کے پہلے گھنٹے کے ویوز، لائکس اور تبصرے';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'iPhone کی ترتیبات میں Divine کے لیے Live Activities بند ہیں';

  @override
  String get notificationSettingsActions => 'کارروائیاں';

  @override
  String get notificationSettingsMarkAllAsRead => 'سب کو پڑھا ہوا قرار دیں';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle =>
      'تمام اطلاعات کو پڑھا ہوا قرار دیں';

  @override
  String get notificationSettingsAllMarkedAsRead =>
      'تمام اطلاعات پڑھی ہوئی قرار دے دی گئیں';

  @override
  String get notificationSettingsMarkAllAsReadFailed =>
      'سب کو پڑھا ہوا قرار دینا ناکام';

  @override
  String get notificationSettingsResetToDefaults =>
      'ترتیبات ڈیفالٹ پر ری سیٹ ہو گئیں';

  @override
  String get notificationSettingsAbout => 'اطلاعات کے بارے میں';

  @override
  String get notificationSettingsAboutDescription =>
      'اطلاعات Nostr پروٹوکول پر چلتی ہیں۔ ریئل ٹائم اپڈیٹس کا انحصار Nostr ریلے سے آپ کے کنکشن پر ہے۔ کچھ اطلاعات میں تاخیر ہو سکتی ہے۔';

  @override
  String get safetySettingsShowDivineHostedOnly =>
      'صرف Divine ہوسٹ شدہ ویڈیوز دکھائیں';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      'دیگر میڈیا ہوسٹس سے پیش کی جانے والی ویڈیوز چھپائیں';

  @override
  String get safetySettingsModeration => 'موڈریشن';

  @override
  String get safetySettingsBlockedUsers => 'بلاک شدہ صارفین';

  @override
  String get safetySettingsAgeVerification => 'عمر کی تصدیق';

  @override
  String get safetySettingsAgeConfirmation =>
      'میں تصدیق کرتا ہوں کہ میری عمر 18 سال یا اس سے زیادہ ہے';

  @override
  String get safetySettingsAgeRequired => 'بالغ مواد دیکھنے کے لیے درکار';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'شراب، تمباکو، منشیات، گالم گلوچ اور جوئے کے فلٹرز کھل جاتے ہیں۔ NSFW مواد کی ترتیبات divine.video پر منظم کی جاتی ہیں۔';

  @override
  String get safetySettingsAgeLockedForMinor => 'آپ کے اکاؤنٹ کے لیے مقفل';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'آپ کے اکاؤنٹ کی ابھی تصدیق نہیں ہوئی، اس لیے یہ سیٹنگ روکی ہوئی ہے۔';

  @override
  String get safetySettingsAgeCheckTryAgain => 'دوبارہ کوشش کریں';

  @override
  String get safetySettingsAgeCheckInProgress => 'چیک ہو رہا ہے...';

  @override
  String get safetySettingsAgeCheckFailed =>
      'ابھی آپ کے اکاؤنٹ کی جانچ نہیں ہو سکی۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle =>
      'سرکاری موڈریشن سروس (ڈیفالٹ طور پر فعال)';

  @override
  String get safetySettingsPeopleIFollow => 'میرے فالو کیے ہوئے لوگ';

  @override
  String get safetySettingsPeopleIFollowSubtitle =>
      'آپ کے فالو کیے ہوئے لوگوں کے لیبلز سبسکرائب کریں';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler => 'کسٹم لیبلر شامل کریں';

  @override
  String get safetySettingsAddCustomLabelerHint => 'npub درج کریں...';

  @override
  String get safetySettingsAddCustomLabelerListTitle => 'کسٹم لیبلر شامل کریں';

  @override
  String get safetySettingsRemoveLabeler => 'لیبلر ہٹائیں';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle =>
      'npub ایڈریس درج کریں';

  @override
  String get safetySettingsNoBlockedUsers => 'کوئی بلاک شدہ صارف نہیں';

  @override
  String get safetySettingsUnblock => 'ان بلاک کریں';

  @override
  String get safetySettingsUserUnblocked => 'صارف ان بلاک ہو گیا';

  @override
  String get safetySettingsCancel => 'منسوخ کریں';

  @override
  String get safetySettingsAdd => 'شامل کریں';

  @override
  String get analyticsTitle => 'کریئیٹر تجزیات';

  @override
  String get analyticsDiagnosticsTooltip => 'تشخیص';

  @override
  String get analyticsDiagnosticsSemanticLabel => 'تشخیص ٹوگل کریں';

  @override
  String get analyticsRetry => 'دوبارہ کوشش کریں';

  @override
  String get analyticsUnableToLoad => 'تجزیات لوڈ نہیں ہو سکے۔';

  @override
  String get analyticsServerUnavailable =>
      'کریئیٹر تجزیات کے سرور میں مسئلہ ہے۔ کچھ دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get analyticsConnectionIssue =>
      'کریئیٹر تجزیات سے رابطہ نہیں ہو سکا۔ اپنا کنکشن چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get analyticsSignInRequired =>
      'کریئیٹر تجزیات دیکھنے کے لیے سائن ان کریں۔';

  @override
  String get analyticsViewDataUnavailable =>
      'ان پوسٹس کے لیے ریلے سے ویوز فی الحال دستیاب نہیں ہیں۔ پسند/تبصرہ/ریپوسٹ میٹرکس پھر بھی درست ہیں۔';

  @override
  String get analyticsViewDataTitle => 'ویوز ڈیٹا';

  @override
  String get analyticsOlderVideosMissing =>
      'یہاں صرف آپ کی تازہ ترین ویڈیوز شمار کی گئی ہیں۔ پرانی ویڈیوز لوڈ نہیں ہوئیں۔';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return 'اپڈیٹ $time • اسکورز دستیاب ہونے پر Funnelcake سے پسندیں، تبصرے، ریپوسٹس اور ویوز/لوپ استعمال کرتے ہیں۔';
  }

  @override
  String get analyticsVideos => 'ویڈیوز';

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
  String get analyticsViews => 'ویوز';

  @override
  String get analyticsUniqueViewers => 'منفرد ناظرین';

  @override
  String get analyticsInteractions => 'تفاعلات';

  @override
  String get analyticsEngagement => 'مصروفیت';

  @override
  String get analyticsFollowers => 'فالوورز';

  @override
  String get analyticsAvgPerPost => 'اوسط/پوسٹ';

  @override
  String get analyticsInteractionMix => 'تفاعلات کا امتزاج';

  @override
  String get analyticsLikes => 'پسندیں';

  @override
  String get analyticsComments => 'تبصرے';

  @override
  String get analyticsReposts => 'ریپوسٹس';

  @override
  String get analyticsPerformanceHighlights => 'کارکردگی کی جھلکیاں';

  @override
  String get analyticsMostViewed => 'سب سے زیادہ دیکھی گئی';

  @override
  String get analyticsMostDiscussed => 'سب سے زیادہ زیر بحث';

  @override
  String get analyticsMostReposted => 'سب سے زیادہ ریپوسٹ شدہ';

  @override
  String get analyticsNoVideosYet => 'ابھی کوئی ویڈیو نہیں';

  @override
  String get analyticsViewDataUnavailableShort => 'ویوز ڈیٹا دستیاب نہیں';

  @override
  String analyticsViewsCount(int countValue, String count) {
    return '$count ویوز';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    return '$count تبصرے';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '$count ریپوسٹس';
  }

  @override
  String get analyticsTopContent => 'سرفہرست مواد';

  @override
  String get analyticsPublishPrompt =>
      'رینکنگ دیکھنے کے لیے کچھ ویڈیوز شائع کریں۔';

  @override
  String get analyticsYourSounds => 'آپ کی آوازیں';

  @override
  String get analyticsYourSoundsExplainer =>
      'آپ کی ہر آواز استعمال کرنے والی ویڈیوز، اب تک۔ سب سے زیادہ استعمال ہونے والی پہلے۔';

  @override
  String get analyticsYourSoundsEmpty =>
      'ابھی کوئی آواز نہیں۔ ایک اپ لوڈ کریں یا اپنی آڈیو دوبارہ استعمال کے لیے دستیاب کریں، پھر دیکھیں یہ کتنی دور جاتی ہے۔';

  @override
  String get analyticsEngagementRateExplainer =>
      'دائیں طرف کی % = مصروفیت کی شرح (تفاعلات تقسیم ویوز)۔';

  @override
  String get analyticsEngagementRateNoViews =>
      'مصروفیت کی شرح کو ویوز ڈیٹا درکار ہے؛ ویوز دستیاب ہونے تک اقدار N/A دکھائیں گی۔';

  @override
  String get analyticsEngagementLabel => 'مصروفیت';

  @override
  String get analyticsViewsUnavailable => 'ویوز دستیاب نہیں';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '$count تفاعلات';
  }

  @override
  String get analyticsPostAnalytics => 'پوسٹ تجزیات';

  @override
  String get analyticsOpenPost => 'پوسٹ کھولیں';

  @override
  String get analyticsStatsOnTheirWay => 'اعداد و شمار آ رہے ہیں';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'ابھی تک کوئی ویو نہیں · $minutes منٹ سے لائیو ہے',
      one: 'ابھی تک کوئی ویو نہیں · $minutes منٹ سے لائیو ہے',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats =>
      'ہمیں اس پوسٹ کے اعداد و شمار نہیں مل رہے';

  @override
  String get analyticsViewPost => 'پوسٹ دیکھیں';

  @override
  String get analyticsStopLiveActivity => 'لاک اسکرین کی سرگرمی روکیں';

  @override
  String get analyticsRecentDailyInteractions => 'حالیہ روزانہ تفاعلات';

  @override
  String get analyticsNoActivityYet => 'اس دورانیے میں ابھی کوئی سرگرمی نہیں۔';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'تفاعلات = پوسٹ کی تاریخ کے مطابق پسندیں + تبصرے + ریپوسٹس۔';

  @override
  String get analyticsDailyBarExplainer =>
      'بار کی لمبائی اس ونڈو میں آپ کے سب سے اونچے دن کے حساب سے ہے۔';

  @override
  String get analyticsAudienceSnapshot => 'سامعین کی جھلک';

  @override
  String analyticsFollowersCount(String count) {
    return 'فالوورز: $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return 'فالوئنگ: $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'جیسے جیسے Funnelcake سامعین کے تجزیات اینڈ پوائنٹس شامل کرے گا، سامعین کے ذریعہ/جغرافیہ/وقت کی تفصیلات بھر جائیں گی۔';

  @override
  String get analyticsSocialCountsInfoLabel =>
      'آپ کے فالوورز کی تعداد کے بارے میں';

  @override
  String get analyticsSocialCountsInfoTitle =>
      'آپ کے فالوورز کی تعداد کے بارے میں';

  @override
  String get analyticsFollowerCountsBody =>
      'آپ کے فالوورز کی تعداد ان لوگوں کو دکھاتی ہے جو Divine پر آپ کو فالو کرتے ہیں۔';

  @override
  String get analyticsSocialCountsLearnMore => 'مزید جانیں';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return '$url پر مزید جانیں';
  }

  @override
  String get analyticsRetention => 'برقراری';

  @override
  String get analyticsRetentionWithViews =>
      'جب Funnelcake سے فی سیکنڈ/فی بکٹ برقراری آ جائے گی تو برقراری منحنی اور دیکھنے کے وقت کی تفصیل نظر آئے گی۔';

  @override
  String get analyticsRetentionWithoutViews =>
      'جب تک Funnelcake ویوز + دیکھنے کے وقت کے تجزیات نہیں دیتا، برقراری ڈیٹا دستیاب نہیں ہوگا۔';

  @override
  String get analyticsDiagnostics => 'تشخیص';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return 'کل ویڈیوز: $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return 'ویوز والی: $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return 'غائب ویوز: $count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return 'ہائیڈریٹڈ (بلک): $count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return 'ہائیڈریٹڈ (/views): $count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return 'ذرائع: $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return 'ناکام ذرائع: $sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => 'فکسچر ڈیٹا استعمال کریں';

  @override
  String get analyticsNa => 'لاگو نہیں';

  @override
  String get authCreateNewAccount => 'نیا Divine اکاؤنٹ بنائیں';

  @override
  String get authCreateNewAccountShort => 'نیا اکاؤنٹ بنائیں';

  @override
  String get authSignInDifferentAccount => 'موجودہ اکاؤنٹ سے سائن ان کریں';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'یہ کلید پہلے ہی ایک Divine اکاؤنٹ سے منسلک ہے۔ اسے بازیافت کرنے کے لیے اپنے ای میل سے سائن ان کریں۔';

  @override
  String get authUseAnotherAccount => 'دوسرا اکاؤنٹ استعمال کریں';

  @override
  String authContinueAs(String displayName) {
    return '$displayName کے طور پر جاری رکھیں';
  }

  @override
  String get authRecoveryDraftsOwner =>
      'آپ کے مسودے اور کلپس اس اکاؤنٹ کے لیے محفوظ ہیں';

  @override
  String get authRecoveryOtherAccountWarning =>
      'یہاں سائن ان کرنے سے وہ مسودے اور کلپس چھپ جائیں گے';

  @override
  String get authWatchClassicsAsGuest => 'بطور مہمان کلاسکس دیکھیں';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => 'شرائطِ خدمت';

  @override
  String get authPrivacyPolicy => 'رازداری کی پالیسی';

  @override
  String get authTermsAnd => '، اور ';

  @override
  String get authSafetyStandards => 'حفاظتی معیارات سے متفق ہیں';

  @override
  String get authAmberNotInstalled => 'Amber ایپ انسٹال نہیں ہے';

  @override
  String get authAmberConnectionFailed => 'Amber سے منسلک نہیں ہو سکا';

  @override
  String get authPasswordResetSent =>
      'اگر اس ای میل سے کوئی اکاؤنٹ موجود ہے تو پاس ورڈ ری سیٹ لنک بھیج دیا گیا ہے۔';

  @override
  String get authSignInTitle => 'سائن ان کریں';

  @override
  String get authEmailLabel => 'ای میل';

  @override
  String get authPasswordLabel => 'پاس ورڈ';

  @override
  String get authConfirmPasswordLabel => 'پاس ورڈ کی تصدیق کریں';

  @override
  String get authEmailRequired => 'ای میل درکار ہے';

  @override
  String get authEmailInvalid => 'براہ کرم درست ای میل درج کریں';

  @override
  String get authPasswordRequired => 'پاس ورڈ درکار ہے';

  @override
  String get authConfirmPasswordRequired =>
      'براہ کرم اپنے پاس ورڈ کی تصدیق کریں';

  @override
  String get authPasswordsDoNotMatch => 'پاس ورڈ میل نہیں کھاتے';

  @override
  String get authForgotPassword => 'پاس ورڈ بھول گئے؟';

  @override
  String get authImportNostrKey => 'Nostr کلید درآمد کریں';

  @override
  String get authConnectSignerApp => 'سائنر ایپ سے منسلک ہوں';

  @override
  String get authSignInWithAmber => 'Amber سے سائن ان کریں';

  @override
  String get authSignInWithBrowserExtension =>
      'براؤزر ایکسٹینشن سے سائن ان کریں';

  @override
  String get authNip07ConnectionFailed =>
      'آپ کی براؤزر ایکسٹینشن سے منسلک نہیں ہو سکا۔';

  @override
  String get authNip07ExtensionNotFound =>
      'کوئی براؤزر ایکسٹینشن نہیں ملی۔ Alby، nos2x یا کوئی اور NIP-07 ہم آہنگ ایکسٹینشن انسٹال کریں۔';

  @override
  String get authSignInOptionsTitle => 'سائن ان اختیارات';

  @override
  String get authInfoEmailPasswordTitle => 'ای میل اور پاس ورڈ';

  @override
  String get authInfoEmailPasswordDescription =>
      'اپنے Divine اکاؤنٹ سے سائن ان کریں۔ اگر آپ نے ای میل اور پاس ورڈ سے رجسٹر کیا تھا تو وہ یہاں استعمال کریں۔';

  @override
  String get authInfoImportNostrKeyDescription =>
      'پہلے سے Nostr شناخت رکھتے ہیں؟ کسی اور کلائنٹ سے اپنی nsec نجی کلید درآمد کریں۔';

  @override
  String get authInfoSignerAppTitle => 'سائنر ایپ';

  @override
  String get authInfoSignerAppDescription =>
      'بہتر کلید سیکیورٹی کے لیے nsecBunker جیسے NIP-46 ہم آہنگ ریموٹ سائنر سے منسلک ہوں۔';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      'اپنی Nostr کلیدیں محفوظ طریقے سے سنبھالنے کے لیے Android پر Amber سائنر ایپ استعمال کریں۔';

  @override
  String get authInfoBrowserExtensionTitle => 'براؤزر ایکسٹینشن';

  @override
  String get authInfoBrowserExtensionDescription =>
      'Alby یا nos2x جیسی NIP-07 براؤزر ایکسٹینشن سے سائن ان کریں۔ آپ کی کلیدیں ایکسٹینشن میں ہی رہتی ہیں — Divine انہیں کبھی نہیں دیکھتا۔';

  @override
  String get authSignInErrorInvalidCredentials =>
      'ای میل یا پاس ورڈ غلط ہے۔ ایک بار پھر کوشش کریں۔';

  @override
  String get authSignInErrorEmailNotVerified =>
      'سائن ان سے پہلے اپنی ای میل کی تصدیق کریں — لنک کے لیے اپنا ان باکس چیک کریں۔';

  @override
  String get authSignInErrorInvalidEmail => 'یہ درست ای میل ایڈریس نہیں لگتا۔';

  @override
  String get authSignInErrorNetwork =>
      'سرور تک رسائی نہیں ہو رہی۔ اپنا کنکشن چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get authSignInErrorGeneric =>
      'کچھ غلط ہو گیا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get authContinueWithApple => 'Apple کے ساتھ جاری رکھیں';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple =>
      'Google یا Apple کے ساتھ جاری رکھیں';

  @override
  String get authContinueWithGoogle => 'Google کے ساتھ جاری رکھیں';

  @override
  String get authContinueWithNostr => 'Nostr کے ساتھ جاری رکھیں';

  @override
  String get authSocialSignInUnavailable =>
      'سائن ان کا یہ طریقہ اس ڈیوائس پر دستیاب نہیں ہے۔';

  @override
  String get authSocialMailboxCodeTitle => 'اپنا ای میل دیکھیں';

  @override
  String get authSocialMailboxCodeBody =>
      'یہ تصدیق کرنے کے لیے کہ یہ پتہ آپ کا ہے، ہم نے ابھی آپ کو ایک کوڈ ای میل کیا ہے۔ سائن ان مکمل کرنے کے لیے اسے درج کریں۔ یہ 5 منٹ تک کارآمد ہے۔';

  @override
  String get authSocialMailboxCodeLabel => 'کوڈ';

  @override
  String get authSocialMailboxCodeSubmit => 'جاری رکھیں';

  @override
  String get authSocialMailboxCodeInvalid =>
      'یہ کوڈ کام نہیں کیا یا اس کی میعاد ختم ہو گئی ہے۔ اسے چیک کریں، یا واپس جا کر دوبارہ شروع کریں۔';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'اس ای میل سے پہلے ہی ایک Divine اکاؤنٹ موجود ہے۔ اپنی ای میل اور پاس ورڈ سے سائن ان کریں۔';

  @override
  String get authSocialSignInEmailMissing =>
      'آپ کا اکاؤنٹ بنانے کے لیے ہمیں آپ کی ای میل درکار ہے۔ سائن ان کرتے وقت اسے شیئر کریں، یا ای میل اور پاس ورڈ استعمال کریں۔';

  @override
  String get authSocialSignInEmailNotVerified =>
      'یہ ای میل ابھی تصدیق شدہ نہیں ہے۔ پہلے Google یا Apple پر اس کی تصدیق کریں، پھر دوبارہ کوشش کریں۔';

  @override
  String get authSignInOptionsHintPrefix =>
      'پچھلی بار کیسے داخل ہوئے تھے، یاد نہیں؟ ';

  @override
  String get authSignInOptionsHintCta => 'ہر سائن ان آپشن دیکھیں';

  @override
  String get authCreateAccountTitle => 'اکاؤنٹ بنائیں';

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
  String get authContinueWithEmail => 'ای میل کے ساتھ جاری رکھیں';

  @override
  String get authSkipConfirmTitle => 'اکاؤنٹ کا بیک اپ نہیں ہے';

  @override
  String get authSkipConfirmRecommendEmail =>
      'اگر یہ ڈیوائس گم ہو جائے یا آپ ایپ یا براؤزر کا ڈیٹا مٹا دیں تو آپ اپنے اکاؤنٹ تک رسائی ہمیشہ کے لیے کھو سکتے ہیں۔';

  @override
  String get authRecoveryReminder =>
      'جب تک آپ کو اس ڈیوائس تک رسائی ہے، آپ سیٹنگز میں ای میل اور پاس ورڈ شامل کر سکتے ہیں۔';

  @override
  String get authAddEmailPassword => 'ای میل اور پاس ورڈ شامل کریں';

  @override
  String get authUseThisDeviceOnly => 'صرف اس ڈیوائس پر استعمال کریں';

  @override
  String get authCompleteRegistration => 'اپنی رجسٹریشن مکمل کریں';

  @override
  String get authVerifying => 'تصدیق ہو رہی ہے...';

  @override
  String get authVerificationLinkSent => 'ہم نے تصدیقی لنک بھیجا ہے:';

  @override
  String get authClickVerificationLink =>
      'اپنی رجسٹریشن مکمل کرنے کے لیے\nاپنی ای میل میں دیے گئے لنک پر کلک کریں۔';

  @override
  String get authPleaseWaitVerifying =>
      'براہ کرم انتظار کریں، ہم آپ کی ای میل کی تصدیق کر رہے ہیں...';

  @override
  String get authWaitingForVerification => 'تصدیق کا انتظار ہے';

  @override
  String get authOpenEmailApp => 'ای میل ایپ کھولیں';

  @override
  String get authVerificationPinPrompt =>
      'یا اپنی ای میل سے 6 ہندسوں کا کوڈ درج کریں';

  @override
  String get authVerificationPinFieldLabel => '6 ہندسوں کا کوڈ';

  @override
  String get authVerificationPinSubmit => 'کوڈ کی تصدیق کریں';

  @override
  String get authVerificationResendPrompt => 'نہیں ملا؟';

  @override
  String get authVerificationResend => 'دوبارہ بھیجیں';

  @override
  String authVerificationResendCooldown(String time) {
    return '$time میں دوبارہ بھیجیں';
  }

  @override
  String get authVerificationResendFailed =>
      'ہم ای میل دوبارہ نہیں بھیج سکے۔ دوبارہ کوشش کریں۔';

  @override
  String get authVerificationResendExpired =>
      'یہ سائن اپ ختم ہو گیا۔ نیا کوڈ حاصل کرنے کے لیے دوبارہ شروع کریں۔';

  @override
  String get authVerificationResendUnavailable =>
      'ابھی دوبارہ بھیجنا دستیاب نہیں ہے۔ جو ای میل ہم پہلے ہی بھیج چکے ہیں، اس میں موجود 6 ہندسوں کا کوڈ استعمال کریں۔';

  @override
  String get authVerificationPollingStopped =>
      'ہم نے آپ کے لیے چیک کرنا بند کر دیا ہے۔ سائن ان مکمل کرنے کے لیے اپنی ای میل میں موجود 6 ہندسوں کا کوڈ درج کریں۔';

  @override
  String get authWelcomeToDivine => 'Divine میں خوش آمدید!';

  @override
  String get authEmailVerified => 'آپ کی ای میل کی تصدیق ہو گئی ہے۔';

  @override
  String get authSigningYouIn => 'آپ کو سائن ان کیا جا رہا ہے';

  @override
  String get authErrorTitle => 'اوہ اوہ۔';

  @override
  String get authVerificationFailed =>
      'ہم آپ کی ای میل کی تصدیق نہیں کر سکے۔\nبراہ کرم دوبارہ کوشش کریں۔';

  @override
  String get authStartOver => 'دوبارہ شروع کریں';

  @override
  String get authEmailVerifiedLogin =>
      'ای میل تصدیق ہو گئی! جاری رکھنے کے لیے لاگ ان کریں۔';

  @override
  String get authVerificationLinkExpired => 'یہ تصدیقی لنک اب درست نہیں رہا۔';

  @override
  String get authVerificationConnectionError =>
      'ای میل کی تصدیق نہیں ہو سکی۔ براہ کرم اپنا کنکشن چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get authTryAgain => 'دوبارہ کوشش کریں';

  @override
  String get authContactSupport => 'سپورٹ سے رابطہ کریں';

  @override
  String authCouldNotOpenEmail(String email) {
    return '$email نہیں کھل سکا';
  }

  @override
  String get authGeneratingConnection => 'کنکشن بنایا جا رہا ہے...';

  @override
  String get authConnectedAuthenticating => 'منسلک! تصدیق ہو رہی ہے...';

  @override
  String get authConnectionTimedOut => 'کنکشن کا وقت ختم ہو گیا';

  @override
  String get authApproveConnection =>
      'یقینی بنائیں کہ آپ نے اپنی سائنر ایپ میں کنکشن کی منظوری دی ہے۔';

  @override
  String get authConnectionCancelled => 'کنکشن منسوخ ہو گیا';

  @override
  String get authConnectionCancelledMessage => 'کنکشن منسوخ کر دیا گیا۔';

  @override
  String get authConnectionFailed => 'کنکشن ناکام';

  @override
  String get authUnknownError => 'ایک نامعلوم خرابی پیش آئی۔';

  @override
  String get authNostrConnectStartFailed =>
      'سائنر تک رسائی نہیں ہو سکی۔ اپنا کنکشن چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get authNostrConnectInvalidSession =>
      'یہ کنکشن لنک اب درست نہیں رہا۔ نیا شروع کریں۔';

  @override
  String get authNostrConnectSetupFailed =>
      'بس قریب تھے — ہم آپ کا سائن ان مکمل نہیں کر سکے۔ دوبارہ کوشش کریں۔';

  @override
  String get authUrlCopied => 'URL کلپ بورڈ پر کاپی ہو گیا';

  @override
  String get authConnectToDivine => 'Divine سے منسلک ہوں';

  @override
  String get authPasteBunkerUrl => 'bunker:// URL پیسٹ کریں';

  @override
  String get authBunkerUrlHint => 'bunker:// URL';

  @override
  String get authInvalidBunkerUrl =>
      'bunker URL غلط ہے۔ اس کا آغاز bunker:// سے ہونا چاہیے';

  @override
  String get authScanSignerApp =>
      'منسلک ہونے کے لیے اپنی\nسائنر ایپ سے اسکین کریں۔';

  @override
  String authWaitingForConnection(int seconds) {
    return 'کنکشن کا انتظار... ${seconds}s';
  }

  @override
  String get authCopyUrl => 'URL کاپی کریں';

  @override
  String get authShare => 'شیئر';

  @override
  String get authAddBunker => 'bunker شامل کریں';

  @override
  String get authCompatibleSignerApps => 'ہم آہنگ سائنر ایپس';

  @override
  String get authFailedToConnect => 'منسلک نہیں ہو سکا';

  @override
  String get authResetPasswordTitle => 'پاس ورڈ ری سیٹ کریں';

  @override
  String get authResetPasswordSubtitle =>
      'براہ کرم اپنا نیا پاس ورڈ درج کریں۔ یہ کم از کم 8 حروف کا ہونا چاہیے۔';

  @override
  String get authNewPasswordLabel => 'نیا پاس ورڈ';

  @override
  String get authConfirmNewPasswordLabel => 'نئے پاس ورڈ کی تصدیق کریں';

  @override
  String get authPasswordTooShort => 'پاس ورڈ کم از کم 8 حروف کا ہونا چاہیے';

  @override
  String get authPasswordTooWeak =>
      'اس پاس ورڈ کا اندازہ لگانا بہت آسان ہے۔ کم از کم 8 حروف استعمال کریں اور عام پاس ورڈز سے بچیں۔';

  @override
  String get authPasswordResetSuccess =>
      'پاس ورڈ ری سیٹ کامیاب۔ براہ کرم لاگ ان کریں۔';

  @override
  String get authPasswordResetFailed => 'پاس ورڈ ری سیٹ ناکام';

  @override
  String get authUnexpectedError =>
      'ایک غیر متوقع خرابی پیش آئی۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get authUpdatePassword => 'پاس ورڈ اپڈیٹ کریں';

  @override
  String get authSecureAccountTitle => 'اکاؤنٹ محفوظ کریں';

  @override
  String get authUnableToAccessKeys =>
      'آپ کی کلیدوں تک رسائی نہیں ہو سکی۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get authRegistrationFailed => 'رجسٹریشن ناکام';

  @override
  String get authRegistrationComplete =>
      'رجسٹریشن مکمل۔ براہ کرم اپنی ای میل چیک کریں۔';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail => 'ری سیٹ ای میل نہیں بھیجی جا سکی۔';

  @override
  String get authSending => 'بھیجا جا رہا ہے...';

  @override
  String get authSignInButton => 'سائن ان کریں';

  @override
  String get authVerificationErrorTimeout =>
      'تصدیق کا وقت ختم ہو گیا۔ براہ کرم دوبارہ رجسٹر کریں۔';

  @override
  String get authVerificationErrorMissingCode =>
      'تصدیق ناکام — اجازتی کوڈ غائب ہے۔';

  @override
  String get authVerificationErrorPollFailed =>
      'تصدیق ناکام۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get authVerificationErrorNetworkExchange =>
      'سائن ان کے دوران نیٹ ورک خرابی۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get authVerificationErrorOAuthExchange =>
      'تصدیق ناکام۔ براہ کرم دوبارہ رجسٹر کریں۔';

  @override
  String get authVerificationErrorSignInFailed =>
      'سائن ان ناکام۔ براہ کرم دستی طور پر لاگ ان کر کے دیکھیں۔';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'یہ ای میل پہلے سے رجسٹر ہے۔ اس کے بجائے سائن ان کریں۔';

  @override
  String get authVerificationErrorPinInvalid =>
      'وہ کوڈ میل نہیں کھایا۔ اچھی طرح چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get authVerificationErrorPinExpired =>
      'اس کوڈ کی میعاد ختم ہو گئی ہے۔ نیا کوڈ پانے کے لیے دوبارہ بھیجیں پر ٹیپ کریں۔';

  @override
  String get authVerificationErrorPinLocked =>
      'بہت زیادہ کوششیں۔ تازہ کوڈ پانے کے لیے دوبارہ بھیجیں پر ٹیپ کریں۔';

  @override
  String get authVerificationErrorPinFailed =>
      'ہم اس کوڈ کی تصدیق نہیں کر سکے۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get authVerificationErrorPinUnavailable =>
      'کوڈ درج کرنا فی الحال دستیاب نہیں۔ اپنی ای میل میں دیا گیا لنک کھولیں، یا تازہ کوڈ کے لیے دوبارہ بھیجیں۔';

  @override
  String get shareSheetSave => 'محفوظ کریں';

  @override
  String get shareSheetRemoveFromSaved => 'محفوظات سے ہٹائیں';

  @override
  String get shareSheetSaveToGallery => 'گیلری میں محفوظ کریں';

  @override
  String get shareSheetSaveWithWatermark => 'واٹر مارک کے ساتھ محفوظ کریں';

  @override
  String get dmVideoUnavailable => 'یہ ویڈیو نہیں کھل سکی';

  @override
  String get dmVideoSent => 'ویڈیو بھیج دی گئی';

  @override
  String get dmVideoSendFailed => 'ویڈیو نہیں بھیجی جا سکی';

  @override
  String get dmVideoSendConnectionLost =>
      'بھیجتے وقت آپ کا کنکشن ٹوٹ گیا۔ دوبارہ کوشش کریں۔';

  @override
  String get dmDraftSendConnectionLost =>
      'مسودہ بھیجتے وقت آپ کا کنکشن ٹوٹ گیا۔ دوبارہ کوشش کریں۔';

  @override
  String get dmVideoSendServerError =>
      'ہمارے سرور میں مسئلہ آ گیا۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get dmDraftSendServerError =>
      'مسودہ بھیجتے وقت ہمارے سرور میں مسئلہ آ گیا۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'یہ ویڈیو بھیجنے کے لیے بہت بڑی ہے۔ $maxMegabytes MB سے چھوٹی ویڈیو منتخب کریں';
  }

  @override
  String get dmAttachClipFromLibrary => 'آپ کی لائبریری سے کلپ';

  @override
  String get dmAttachVideoFromGallery => 'آپ کی گیلری سے ویڈیو';

  @override
  String get dmAttachDraftFromLibrary => 'آپ کی لائبریری سے مسودہ';

  @override
  String get dmDraftPickerTitle => 'مسودہ شامل کریں';

  @override
  String get dmComposerShowEmoji => 'ایموجی دکھائیں';

  @override
  String get dmComposerShowKeyboard => 'کی بورڈ دکھائیں';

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
  String get dmAttachRecordVideo => 'ویڈیو ریکارڈ کریں';

  @override
  String get dmComposerAttachmentVideo => 'ویڈیو';

  @override
  String get dmComposerAttachmentDraft => 'مسودہ';

  @override
  String get dmAttachSticker => 'اسٹیکر شامل کریں';

  @override
  String get dmSticker => 'اسٹیکر';

  @override
  String dmStickerLabel(String name) {
    return 'اسٹیکر: $name';
  }

  @override
  String get dmShareNoticeTitle =>
      'وہ آپ کی بھیجی ہوئی چیز استعمال کر سکتے ہیں';

  @override
  String get dmClipBadge => 'کلپ';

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
  String get dmClipChecking => 'تصدیق کی جا رہی ہے کہ یہ کلپ Divine سے بنی ہے…';

  @override
  String get dmClipNotVerified =>
      'ہم تصدیق نہیں کر سکے کہ یہ Divine کیمرے سے بنی ہے، اس لیے اسے آپ کی کلپس میں شامل نہیں کیا گیا۔';

  @override
  String get dmClipCheckUnavailable =>
      'ابھی اس کلپ کی جانچ نہیں ہو سکی۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get dmPendingVideoWaiting => 'انتظار جاری ہے…';

  @override
  String get dmPendingVideoPreparing => 'تیار ہو رہا ہے…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'اپ لوڈ ہو رہا ہے $percent';
  }

  @override
  String get dmPendingVideoSending => 'بھیجا جا رہا ہے…';

  @override
  String get dmPendingVideoRemove => 'ہٹائیں';

  @override
  String dmPendingVideoSemantics(String percent) {
    return 'ویڈیو بھیجی جا رہی ہے، $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics => 'ویڈیو نہیں بھیجی جا سکی';

  @override
  String get dmClipNotVerifiedWarning =>
      'ہم تصدیق نہیں کر سکے کہ یہ کلپ Divine کیمرے سے بنی ہے، اس لیے وہ اسے اپنی کلپس میں شامل نہیں کر سکیں گے۔';

  @override
  String get dmClipSendAnyway => 'پھر بھی بھیجیں';

  @override
  String get dmClipNotVerifiedOutcome =>
      'ایک کلپ کی تصدیق نہیں ہو سکی۔ اسے پھر بھی بھیجنے کے لیے چیٹ کھولیں۔';

  @override
  String get dmPendingClipNotVerifiedSemantics => 'کلپ ابھی نہیں بھیجی گئی';

  @override
  String get dmAttachReuseNotice =>
      'وہ آپ کی بھیجی ہوئی چیز اپنی کلپس میں شامل کر کے پوسٹ کر سکتے ہیں، اور آپ کا نام دیا جائے گا۔';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total کلپس میں سے $sent بھیج دیے گئے۔ باقی نہیں جا سکے۔',
      one: '$total کلپ میں سے $sent بھیجا گیا۔ باقی نہیں جا سکے۔',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => 'ویڈیو محفوظ کریں';

  @override
  String get shareSheetAddToClips => 'کلپس میں شامل کریں';

  @override
  String get shareSheetNameClipTitle => 'اس کلپ کا نام رکھیں';

  @override
  String get shareSheetNameClipSubtitle =>
      'ایسا نام منتخب کریں جو آپ اپنی لائبریری میں پہچان سکیں۔';

  @override
  String get shareSheetClipTitleLabel => 'کلپ کا عنوان';

  @override
  String get shareSheetSaveClip => 'کلپ محفوظ کریں';

  @override
  String shareSheetSavedClipToClips(String title) {
    return '\"$title\" کلپس میں محفوظ ہو گیا';
  }

  @override
  String get shareSheetUntitledClip => 'بلا عنوان کلپ';

  @override
  String get shareSheetAddToClipsFailed => 'کلپس میں شامل نہیں ہو سکا';

  @override
  String get remixBlockedByCreator => 'یہ کریئیٹر ری مکس کی اجازت نہیں دیتے۔';

  @override
  String get remixConsentCheckFailed =>
      'یہ معلوم نہیں ہو سکا کہ اس ویڈیو کو ری مکس کیا جا سکتا ہے یا نہیں۔ دوبارہ کوشش کریں۔';

  @override
  String get remixStartFailed => 'ری مکس شروع نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get remixNoCameraProofTitle => 'کیمرے کا ثبوت موجود نہیں';

  @override
  String get remixNoCameraProofBody =>
      'ہمیں C2PA کا ایسا ثبوت نہیں ملا کہ یہ ویڈیو Divine کیمرے سے بنی ہے۔ اس ثبوت کے بغیر آپ اسے ری مکس یا اپنی کلپس میں شامل نہیں کر سکتے۔';

  @override
  String get libraryClipNoCameraProof =>
      'ہمیں C2PA کا ایسا ثبوت نہیں ملا کہ یہ کلپ Divine کیمرے سے بنی ہے۔ اس ثبوت کے بغیر آپ اسے استعمال نہیں کر سکتے۔ یہ آپ کی لائبریری میں رہے گی۔';

  @override
  String get libraryClipsNoCameraProof =>
      'ہمیں C2PA کا ایسا ثبوت نہیں ملا کہ ان میں سے کچھ کلپس Divine کیمرے سے بنی ہیں۔ ہم نے انہیں آپ کے انتخاب سے نکال دیا ہے۔ وہ آپ کی لائبریری میں رہیں گی۔';

  @override
  String get remixSettingSaveFailed =>
      'آپ کی ری مکس سیٹنگ اپ ڈیٹ نہیں ہو سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get remixSettingAllowTitle => 'دوسروں کو میری ویڈیوز ری مکس کرنے دیں';

  @override
  String get remixSettingAllowSubtitle =>
      'دوسرے لوگ آپ کی ویڈیوز کو اپنی پوسٹس میں کلپس کے طور پر استعمال کر سکتے ہیں۔';

  @override
  String videoMetadataClipCreditRow(String name) {
    return '$name کا کلپ استعمال کرتا ہے';
  }

  @override
  String get metadataRemixAction => 'ری مکس کریں';

  @override
  String get remixWebAppNudge => 'ری مکس Divine ایپ میں ہوتا ہے۔';

  @override
  String get remixWebGetTheApp => 'ایپ حاصل کریں';

  @override
  String get metadataRemixesLabel => 'ری مکسز';

  @override
  String get metadataReportRemix => 'اس ری مکس کی رپورٹ کریں';

  @override
  String get shareSheetAddToList => 'فہرست میں شامل کریں';

  @override
  String get shareSheetCopy => 'کاپی کریں';

  @override
  String get shareSheetShareVia => 'کے ذریعے شیئر کریں';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'ایونٹ JSON';

  @override
  String get shareSheetEventId => 'ایونٹ ID';

  @override
  String get shareSheetMoreActions => 'مزید کارروائیاں';

  @override
  String get shareSheetCrosspost => 'کراس پوسٹ';

  @override
  String get crosspostSheetTitle => 'یہ ویڈیو کراس پوسٹ کریں';

  @override
  String get crosspostSheetSubtitle =>
      'اسے اپنے منسلک پلیٹ فارمز پر بھیجیں۔ پوسٹنگ میں چند منٹ لگ سکتے ہیں۔';

  @override
  String get crosspostStarted =>
      'پس منظر میں دوسرے پلیٹ فارمز پر پوسٹ کیا جا رہا ہے۔';

  @override
  String get crosspostSubmit => 'کراس پوسٹ';

  @override
  String get crosspostStatusQueued => 'قطار میں';

  @override
  String get crosspostStatusUploading => 'اپلوڈ ہو رہا ہے';

  @override
  String get crosspostStatusProcessing => 'پروسیسنگ';

  @override
  String get crosspostStatusPosted => 'پوسٹ ہو گیا';

  @override
  String get crosspostStatusFailed => 'ناکام';

  @override
  String get crosspostStatusSkipped => 'چھوڑ دیا گیا';

  @override
  String get crosspostStatusNeedsReauth => 'دوبارہ منسلک کرنا ہوگا';

  @override
  String get crosspostViewPost => 'پوسٹ دیکھیں';

  @override
  String crosspostReconnectPrompt(String platform) {
    return 'پوسٹنگ جاری رکھنے کے لیے کراس پوسٹنگ ترتیبات میں $platform دوبارہ منسلک کریں۔';
  }

  @override
  String get crosspostReconnect => 'دوبارہ منسلک کریں';

  @override
  String get crosspostErrorNotOwner =>
      'صرف آپ کی اپنی ویڈیوز کراس پوسٹ ہو سکتی ہیں۔';

  @override
  String get crosspostErrorNotEligible =>
      'یہ ویڈیو کراس پوسٹنگ کی اہل نہیں ہے۔';

  @override
  String get crosspostErrorNotConnected => 'وہ پلیٹ فارم منسلک نہیں ہے۔';

  @override
  String get crosspostErrorUnauthorized =>
      'اپنا اکاؤنٹ دوبارہ منسلک کریں، پھر دوبارہ کوشش کریں۔';

  @override
  String get crosspostErrorNetwork =>
      'کراس پوسٹر تک رسائی نہیں ہو سکی۔ تھوڑی دیر میں دوبارہ کوشش کریں۔';

  @override
  String get crosspostFailedGeneric => 'کراس پوسٹ ناکام۔';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform: $reason';
  }

  @override
  String get crosspostStillWorking =>
      'کام جاری ہے۔ آپ یہ بند کر سکتے ہیں — پوسٹنگ پس منظر میں جاری رہے گی۔';

  @override
  String get crosspostDone => 'ہو گیا';

  @override
  String get watermarkDownloadSavedToCameraRoll => 'کیمرہ رول میں محفوظ ہو گئی';

  @override
  String get watermarkDownloadShare => 'شیئر';

  @override
  String get watermarkDownloadDone => 'ہو گیا';

  @override
  String get watermarkDownloadPhotosAccessNeeded => 'تصاویر تک رسائی درکار ہے';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      'ویڈیوز محفوظ کرنے کے لیے ترتیبات میں تصاویر تک رسائی کی اجازت دیں۔';

  @override
  String get watermarkDownloadOpenSettings => 'ترتیبات کھولیں';

  @override
  String get watermarkDownloadNotNow => 'ابھی نہیں';

  @override
  String get watermarkDownloadFailed => 'ڈاؤن لوڈ ناکام';

  @override
  String get watermarkDownloadDismiss => 'ہٹائیں';

  @override
  String get watermarkDownloadStageDownloading => 'ویڈیو ڈاؤن لوڈ ہو رہی ہے';

  @override
  String get watermarkDownloadStageWatermarking => 'واٹر مارک لگایا جا رہا ہے';

  @override
  String get watermarkDownloadStageSaving => 'کیمرہ رول میں محفوظ ہو رہی ہے';

  @override
  String get watermarkDownloadStageDownloadingDesc =>
      'نیٹ ورک سے ویڈیو حاصل کی جا رہی ہے...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'Divine واٹر مارک لگایا جا رہا ہے...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'واٹر مارک والی ویڈیو آپ کے کیمرہ رول میں محفوظ ہو رہی ہے...';

  @override
  String get instagramStoryShareOpening => 'Instagram کھل رہا ہے';

  @override
  String get instagramStoryShareFailed => 'Instagram پر شیئر نہیں ہو سکا';

  @override
  String get shareMenuBookmarks => 'بک مارکس';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    return '$count فالو سیٹس دستیاب ہیں';
  }

  @override
  String get peopleListsAddToList => 'فہرست میں شامل کریں';

  @override
  String get peopleListsEmptyTitle => 'ابھی کوئی فہرست نہیں';

  @override
  String get peopleListsEmptySubtitle =>
      'لوگوں کو گروہ میں باندھنے کے لیے فہرست بنائیں۔';

  @override
  String get peopleListsNewListTitle => 'نئی فہرست';

  @override
  String get peopleListsRouteTitle => 'لوگوں کی فہرست';

  @override
  String get peopleListsListNameLabel => 'فہرست کا نام';

  @override
  String get peopleListsListNameHint => 'قریبی دوست';

  @override
  String get peopleListsCreateButton => 'بنائیں';

  @override
  String get peopleListsAddPeopleTitle => 'لوگ شامل کریں';

  @override
  String get peopleListsAddPeopleTooltip => 'لوگ شامل کریں';

  @override
  String get peopleListsAddPeopleSemanticLabel => 'فہرست میں لوگ شامل کریں';

  @override
  String get peopleListsListNotFoundTitle => 'فہرست نہیں ملی';

  @override
  String get peopleListsListNotFoundSubtitle =>
      'فہرست نہیں ملی۔ ممکن ہے اسے حذف کر دیا گیا ہو۔';

  @override
  String get peopleListsListDeletedSubtitle =>
      'ممکن ہے یہ فہرست حذف کر دی گئی ہو۔';

  @override
  String get peopleListsNoPeopleTitle => 'اس فہرست میں کوئی نہیں';

  @override
  String get peopleListsNoPeopleSubtitle =>
      'شروع کرنے کے لیے کچھ لوگ شامل کریں';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'ابھی کوئی ویڈیو نہیں';

  @override
  String get peopleListsNoVideosSubtitle =>
      'فہرست کے ممبران کی ویڈیوز یہاں نظر آئیں گی';

  @override
  String get peopleListsFailedToLoadVideos => 'ویڈیوز لوڈ نہیں ہو سکیں';

  @override
  String get peopleListsVideoNotAvailable => 'ویڈیو دستیاب نہیں';

  @override
  String get peopleListsErrorLoadingVideos => 'ویڈیوز لوڈ کرنے میں خرابی';

  @override
  String get peopleListsNoPeopleToAdd =>
      'شامل کرنے کے لیے کوئی لوگ دستیاب نہیں۔';

  @override
  String peopleListsAddToListName(String name) {
    return '$name میں شامل کریں';
  }

  @override
  String get peopleListsAddPeopleError =>
      'لوگ لوڈ نہیں ہو سکے۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get peopleListsAddPeopleRetry => 'دوبارہ کوشش کریں';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فہرستوں میں',
      one: '1 فہرست میں',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return '$name کو ہٹائیں؟';
  }

  @override
  String get peopleListsRemoveConfirmBody =>
      'انہیں اس فہرست سے ہٹا دیا جائے گا۔';

  @override
  String get peopleListsRemove => 'ہٹائیں';

  @override
  String peopleListsRemovedFromList(String name) {
    return '$name کو فہرست سے ہٹا دیا گیا';
  }

  @override
  String get peopleListsUndo => 'واپس کریں';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return '$name کا پروفائل۔ ہٹانے کے لیے دیر تک دبائیں۔';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return '$name کا پروفائل دیکھیں';
  }

  @override
  String get shareMenuEditVideo => 'ویڈیو میں ترمیم کریں';

  @override
  String get shareMenuDeleteVideo => 'ویڈیو حذف کریں';

  @override
  String shareMenuVideoCount(int count) {
    return '$count ویڈیوز';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'یہ ویڈیو Divine سے مستقل طور پر حذف ہو جائے گی۔ دیگر ریلے استعمال کرنے والے تھرڈ پارٹی Nostr کلائنٹس پر یہ پھر بھی نظر آ سکتی ہے۔';

  @override
  String get shareMenuCancel => 'منسوخ کریں';

  @override
  String get shareMenuDelete => 'حذف کریں';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      'حذف کرنے کی سہولت ابھی تیار نہیں۔ تھوڑی دیر میں دوبارہ کوشش کریں۔';

  @override
  String get shareMenuDeleteFailedNotOwner =>
      'آپ صرف اپنی ویڈیوز حذف کر سکتے ہیں۔';

  @override
  String get shareMenuDeleteFailedNotAuthenticated =>
      'دوبارہ سائن ان کریں، پھر حذف کر کے دیکھیں۔';

  @override
  String get shareMenuDeleteFailedCouldNotSign =>
      'حذف کی درخواست پر دستخط نہیں ہو سکے۔ دوبارہ کوشش کریں۔';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'ریلے نے حذف کی یہ درخواست قبول نہیں کی۔ تھوڑی دیر میں دوبارہ کوشش کریں۔';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'ریلے تک رسائی نہیں ہو سکی۔ اپنا کنکشن چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      'حذف ہو گیا۔ سب ریلے نے تصدیق نہیں کی، اس لیے یہ اب بھی دوسری ایپس میں دکھائی دے سکتا ہے۔';

  @override
  String get shareMenuDeleteFailedGeneric =>
      'یہ ویڈیو حذف نہیں ہو سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get shareMenuUpdate => 'اپڈیٹ کریں';

  @override
  String get shareMenuChangeCover => 'کور تبدیل کریں';

  @override
  String get shareMenuVideoUpdated => 'ویڈیو کامیابی سے اپڈیٹ ہو گئی';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count شریک کار دعوتیں نہیں بھیجی جا سکیں۔',
      one: '1 شریک کار دعوت نہیں بھیجی جا سکی۔',
    );
    return 'ویڈیو اپڈیٹ ہو گئی، لیکن $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated =>
      'دوبارہ سائن ان کریں، پھر کوشش کریں۔';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      'اس ویڈیو کا کوئی قابلِ چلاؤ ماخذ نہیں، اس لیے اسے ایڈٹ نہیں کیا جا سکتا۔';

  @override
  String get videoUpdateErrorCouldNotSign =>
      'اپ ڈیٹ پر دستخط نہیں ہو سکے۔ دوبارہ کوشش کریں۔';

  @override
  String get videoUpdateErrorPublishRejected =>
      'ریلے نے اپ ڈیٹ قبول نہیں کی۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'یہ ویڈیو کسی دوسرے ڈیوائس پر بدلی گئی ہے اور اب اس میں بہت زیادہ ٹیگز یا شریک کار ہیں۔ اسے دوبارہ کھولیں اور کچھ ہٹا دیں۔';

  @override
  String get videoUpdateErrorGeneric =>
      'اس ویڈیو کو اپ ڈیٹ نہیں کیا جا سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => 'ویڈیو حذف کریں؟';

  @override
  String get shareMenuDeleteCleanupInProgress => 'ویڈیو ہٹائی جا رہی ہے…';

  @override
  String get shareMenuDeleteCleanupConfirmed => 'ویڈیو حذف کر دی گئی۔';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      'ویڈیو حذف کر دی گئی۔ اسے ہر جگہ سے غائب ہونے میں کچھ وقت لگ سکتا ہے۔';

  @override
  String get shareMenuDeleteCleanupFailed =>
      'ویڈیو حذف کر دی گئی۔ کچھ نقول اب بھی دستیاب ہو سکتی ہیں۔';

  @override
  String get authSessionExpired =>
      'آپ کا سیشن ختم ہو گیا ہے۔ براہ کرم دوبارہ سائن ان کریں۔';

  @override
  String get authAccountRestoreFailed =>
      'ہم اس ڈیوائس پر اس اکاؤنٹ کو اَن لاک نہیں کر سکے۔ دوبارہ سائن ان کریں۔';

  @override
  String get authSignInFailed =>
      'سائن ان نہیں ہو سکا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get webAuthNotSupportedSecureMode =>
      'محفوظ موڈ میں ویب تصدیق تعاون یافتہ نہیں ہے۔ محفوظ کلید مینجمنٹ کے لیے براہ کرم موبائل ایپ استعمال کریں۔';

  @override
  String get webAuthEnterBunkerUri => 'براہ کرم bunker URI درج کریں';

  @override
  String get webAuthConnectTitle => 'Divine سے منسلک ہوں';

  @override
  String get webAuthChooseMethod =>
      'اپنا پسندیدہ Nostr تصدیقی طریقہ منتخب کریں';

  @override
  String get webAuthBrowserExtension => 'براؤزر ایکسٹینشن';

  @override
  String get webAuthRecommended => 'تجویز کردہ';

  @override
  String get webAuthNsecBunker => 'nsec bunker';

  @override
  String get webAuthConnectRemoteSigner => 'ریموٹ سائنر سے منسلک ہوں';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'کلپ بورڈ سے پیسٹ کریں';

  @override
  String get webAuthConnectToBunker => 'Bunker سے منسلک ہوں';

  @override
  String get webAuthNewToNostr => 'Nostr پر نئے ہیں؟';

  @override
  String get webAuthNostrHelp =>
      'سب سے آسان تجربے کے لیے Alby یا nos2x جیسی براؤزر ایکسٹینشن انسٹال کریں، یا محفوظ ریموٹ سائننگ کے لیے nsec bunker استعمال کریں۔';

  @override
  String get soundsTitle => 'آوازیں';

  @override
  String get soundsSearchHint => 'آوازیں تلاش کریں...';

  @override
  String get soundsSearchResults => 'تلاش کے نتائج';

  @override
  String get soundsNoSoundsFound => 'کوئی آواز نہیں ملی';

  @override
  String get soundsNoSoundsFoundDescription =>
      'کوئی اور تلاش کی اصطلاح آزمائیں';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count آوازیں ملیں',
      one: '$count آواز ملی',
      zero: 'کوئی آواز نہیں ملی',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'آوازوں میں محفوظ ہو گئی';

  @override
  String get soundsAlreadySavedToLibrary => 'پہلے سے آوازوں میں ہے';

  @override
  String get soundsSavedEmptyTitle => 'ابھی کوئی محفوظ آواز نہیں';

  @override
  String get soundsSavedEmptyDescription =>
      'کسی ویڈیو کی آواز کھولیں اور اسے یہاں رکھنے کے لیے محفوظ کریں پر ٹیپ کریں۔';

  @override
  String get soundsAddSound => 'ساؤنڈ شامل کریں';

  @override
  String get soundsAddSoundHint => 'فائل درآمد کریں یا خود ریکارڈ کریں';

  @override
  String get soundsAddSharePublicly => 'عوامی طور پر شیئر کریں';

  @override
  String get soundsAddPromptDescription =>
      'کوئی آڈیو فائل منتخب کریں یا ساؤنڈ ریکارڈ کریں۔ اسے میری آوازیں میں نجی رکھیں یا شیئر کریں تاکہ Divine پر کوئی بھی اسے استعمال کر سکے۔';

  @override
  String get soundsRecordAction => 'ساؤنڈ ریکارڈ کریں';

  @override
  String get soundsRecordAgainAction => 'دوبارہ ریکارڈ کریں';

  @override
  String soundsRecordingTitle(String dateTime) {
    return 'ریکارڈنگ $dateTime';
  }

  @override
  String get soundsRecordPermissionBody =>
      'ساؤنڈ ریکارڈ کرنے کے لیے مائکروفون تک رسائی کی اجازت دیں۔';

  @override
  String get soundsRecordFailed => 'ریکارڈ نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get soundsShareTitleRequiredHint =>
      'شیئر کرنے کے لیے اپنی ساؤنڈ کو عنوان دیں۔';

  @override
  String get soundsShareCoverLabel => 'کور';

  @override
  String get soundsShareCoverDescription =>
      'اختیاری۔ لوگ ساؤنڈ چنتے وقت اسے آپ کے ساؤنڈ کے ساتھ دیکھتے ہیں۔';

  @override
  String get soundsShareCoverAdd => 'کور شامل کریں';

  @override
  String get soundsShareCoverReplace => 'بدلیں';

  @override
  String get soundsShareCoverRemove => 'کور ہٹائیں';

  @override
  String get soundsShareCoverSheetTitle => 'ساؤنڈ کا کور';

  @override
  String get soundsImportUnsupportedFormat =>
      'یہ فائل کی قسم سپورٹ نہیں ہے۔ MP3، M4A، AAC، WAV یا FLAC آزمائیں۔';

  @override
  String get soundsImportUnreadable => 'وہ آڈیو فائل پڑھی نہیں جا سکی۔';

  @override
  String get soundsAddSilent =>
      'اس ساؤنڈ میں کچھ سنائی نہیں دیتا، اس لیے اسے شامل نہیں کیا جا سکتا۔';

  @override
  String get soundsImportAccountChanged =>
      'آپ نے اکاؤنٹ بدل لیا، اس لیے یہ ساؤنڈ شامل نہیں ہوا۔';

  @override
  String get soundsRemoveSavedSound => 'آواز ہٹائیں';

  @override
  String get savedSoundSaveAction => 'محفوظ کریں';

  @override
  String get savedSoundPausePreviewAction => 'پیش نظارہ روکیں';

  @override
  String get savedSoundResumePreviewAction => 'پیش نظارہ دوبارہ چلائیں';

  @override
  String get savedSoundDetailsSheetTitle => 'آواز کی تفصیلات';

  @override
  String get savedSoundRemoveConfirmTitle => 'کیا یہ آواز ہٹا دیں؟';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'یہ آپ کی لائبریری سے ہٹ جائے گی، لیکن آپ اسے استعمال کرنے والی کسی بھی ویڈیو سے دوبارہ محفوظ کر سکتے ہیں۔';

  @override
  String get soundsRemovedFromLibrary => 'آوازوں سے ہٹا دی گئی';

  @override
  String get soundsSaveFailed =>
      'وہ ساؤنڈ محفوظ نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get soundsRemoveFailed =>
      'وہ ساؤنڈ ہٹایا نہیں جا سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get soundSyncStatusFailed =>
      'آپ کی آوازیں ہم آہنگ نہیں ہو سکیں۔ ہم دوبارہ کوشش کریں گے۔';

  @override
  String get soundSyncStatusLocked =>
      'اس ڈیوائس پر آپ کی ہم آہنگ لائبریری کھولی نہیں جا سکتی۔';

  @override
  String get profileTitle => 'پروفائل';

  @override
  String get profileMoreOptions => 'مزید اختیارات';

  @override
  String profileBlockedUser(String name) {
    return '$name بلاک ہو گیا';
  }

  @override
  String profileUnblockedUser(String name) {
    return '$name ان بلاک ہو گیا';
  }

  @override
  String profileUnfollowedUser(String name) {
    return '$name کو ان فالو کیا';
  }

  @override
  String get profileVideosLoadFailedTitle => 'آپ کی ویڈیوز لوڈ نہیں ہو سکیں';

  @override
  String get profileVideosLoadFailedOtherTitle => 'ویڈیوز لوڈ نہیں ہو سکیں';

  @override
  String get profileVideosLoadFailedSubtitle =>
      'اپنا کنکشن چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get profileVideosLoadFailedRetry => 'دوبارہ کوشش کریں';

  @override
  String get profileFeedLoadMoreError =>
      'مزید ویڈیوز لوڈ نہیں ہو سکیں۔ ریفریش کے لیے کھینچیں۔';

  @override
  String get notificationsTabAll => 'سب';

  @override
  String get notificationsTabLikes => 'پسندیں';

  @override
  String get notificationsTabComments => 'تبصرے';

  @override
  String get notificationsTabFollows => 'فالو';

  @override
  String get notificationsTabReposts => 'ریپوسٹس';

  @override
  String get notificationsFailedToLoad => 'اطلاعات لوڈ نہیں ہو سکیں';

  @override
  String get notificationsRetry => 'دوبارہ کوشش کریں';

  @override
  String get notificationsRefreshError =>
      'ریفریش نہیں ہو سکا — آپ کے پاس موجود مواد دکھا رہے ہیں';

  @override
  String get notificationsUnreadPrefix => 'غیر پڑھی ہوئی اطلاع';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count غیر پڑھی ہوئی اطلاعات',
      one: '1 غیر پڑھی ہوئی اطلاع',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return '$displayName کا پروفائل دیکھیں';
  }

  @override
  String get notificationsViewProfilesSemanticLabel => 'پروفائلز دیکھیں';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return '$title کا ویڈیو تھمب نیل';
  }

  @override
  String get notificationsVideoThumbnail => 'ویڈیو تھمب نیل';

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
  String get notificationsVideoUnavailable => 'ویڈیو دستیاب نہیں';

  @override
  String get feedFailedToLoadVideos => 'ویڈیوز لوڈ نہیں ہو سکیں';

  @override
  String get feedRetry => 'دوبارہ کوشش کریں';

  @override
  String get feedNoFollowedUsers =>
      'کوئی فالو شدہ صارف نہیں۔\nان کی ویڈیوز یہاں دیکھنے کے لیے کسی کو فالو کریں۔';

  @override
  String get feedModeForYou => 'آپ کے لیے';

  @override
  String get feedModeNew => 'نئی';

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
  String get feedModeFollowing => 'فالو کردہ';

  @override
  String get feedModeClassics => 'کلاسکس';

  @override
  String feedModeSemanticLabel(String label) {
    return 'فیڈ موڈ: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return 'ویڈیو تخلیق کار: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => 'تخلیق کار کا اواتار';

  @override
  String get userAvatarLabel => 'پروفائل اواتار';

  @override
  String userAvatarNamedLabel(String name) {
    return '$name کا اواتار';
  }

  @override
  String get feedFilteredTitle => 'دکھانے کے لیے کوئی ویڈیو باقی نہیں رہی';

  @override
  String get feedHiddenCamera =>
      'آپ کو صرف وہ ویڈیوز دکھائی جاتی ہیں جن کی کیمرے سے ریکارڈنگ کی ہم تصدیق کر چکے ہیں۔ ان ویڈیوز کے لیے ہم اس کی تصدیق نہیں کر سکے۔';

  @override
  String get feedHiddenHost =>
      'آپ کو صرف Divine پر ہوسٹ کی گئی ویڈیوز دکھائی جاتی ہیں۔ یہ ویڈیوز کہیں اور ہوسٹ کی گئی ہیں۔';

  @override
  String get feedHiddenShape =>
      'آپ کو صرف مربع ویڈیوز دکھائی جاتی ہیں۔ ان ویڈیوز کی شکل مختلف ہے۔';

  @override
  String get feedHiddenLabels =>
      'مواد اور حفاظت کے فلٹرز نے یہاں ویڈیوز چھپا دی ہیں۔';

  @override
  String get feedHiddenBlocked =>
      'بلاک یا میوٹ کی ترتیبات کی وجہ سے یہاں ویڈیوز چھپی ہوئی ہیں۔';

  @override
  String get feedHiddenUnavailable =>
      'یہ ویڈیوز اب دستیاب نہیں ہیں یا اس ڈیوائس پر نہیں چل سکتیں۔ کوئی اور فیڈ آزمائیں۔';

  @override
  String get feedReviewSettings => 'ترتیبات دیکھیں';

  @override
  String get feedForYouEmpty =>
      'آپ کا \'آپ کے لیے\' فیڈ خالی ہے۔\nاسے سنوارنے کے لیے ویڈیوز دریافت کریں اور کریئیٹرز کو فالو کریں۔';

  @override
  String get feedFollowingNothingNew =>
      'آپ کے فالو کردہ لوگوں کی طرف سے کچھ نیا نہیں۔\nمزید پسندیدہ کریئیٹرز تلاش کریں اور انہیں فالو کریں۔';

  @override
  String get feedFollowingAllSeen =>
      'سب کچھ دیکھا جا چکا ہے۔\nآپ کے فالو کردہ لوگوں کی تمام ویڈیوز دیکھی جا چکی ہیں۔';

  @override
  String get feedFollowingShowSeen => 'دوبارہ دیکھیں';

  @override
  String get feedLatestEmpty => 'ابھی کوئی نئی ویڈیو نہیں۔\nجلد دوبارہ دیکھیں۔';

  @override
  String get feedClassicEmpty =>
      'ابھی کوئی کلاسک Vine نہیں۔\nجلد دوبارہ دیکھیں۔';

  @override
  String get feedExploreVideos => 'ویڈیوز دریافت کریں';

  @override
  String get feedLoadingMore => 'مزید ویڈیوز لوڈ ہو رہی ہیں…';

  @override
  String get feedRefreshed => 'فیڈ ریفریش ہو گئی';

  @override
  String get uploadUploadingVideo => 'ویڈیو اپلوڈ ہو رہی ہے';

  @override
  String get postPublishConfirmationTitle => 'آپ کے پروفائل پر شائع ہو گئی';

  @override
  String get postPublishConfirmationView => 'دیکھیں';

  @override
  String get postPublishConfirmationShare => 'شیئر';

  @override
  String get postPublishConfirmationThumbnailLabel =>
      'اس ویڈیو کا تھمب نیل جو آپ نے ابھی شائع کی';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return 'کیا یہ لوپ $platforms پر بھی بھیجیں؟';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return 'ایک بار پوسٹ کریں، $platform پر بھی نظر آئیں۔';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return 'خودکار طور پر $platforms پر جا رہا ہے۔';
  }

  @override
  String get userSearchNoResults => 'کوئی صارف نہیں ملا';

  @override
  String get userPickerFilterByNameHint => 'نام سے فلٹر کریں...';

  @override
  String get userPickerSearchByNameHint => 'نام سے تلاش کریں...';

  @override
  String get userPickerClearSearchSemantics => 'تلاش صاف کریں';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$name پہلے سے شامل ہے';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return '$name منتخب کریں';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return '$name ہٹائیں';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'آپ کا ٹولہ کہیں باہر ہے';

  @override
  String get userPickerEmptyFollowListBody =>
      'اپنے مزاج کے لوگوں کو فالو کریں۔ جب وہ فالو بیک کریں گے، آپ کولیب کر سکیں گے۔';

  @override
  String get userPickerGoBack => 'واپس جائیں';

  @override
  String get userPickerTypeNameToSearch => 'تلاش کے لیے نام لکھیں';

  @override
  String get userPickerUnavailable =>
      'صارف تلاش دستیاب نہیں ہے۔ براہ کرم بعد میں دوبارہ کوشش کریں۔';

  @override
  String get userPickerSearchFailedTryAgain =>
      'تلاش ناکام۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get forgotPasswordTitle => 'پاس ورڈ ری سیٹ کریں';

  @override
  String get forgotPasswordDescription =>
      'اپنا ای میل ایڈریس درج کریں اور ہم آپ کو پاس ورڈ ری سیٹ کرنے کا لنک بھیج دیں گے۔';

  @override
  String get forgotPasswordEmailLabel => 'ای میل ایڈریس';

  @override
  String get forgotPasswordCancel => 'منسوخ کریں';

  @override
  String get forgotPasswordSendLink => 'ری سیٹ لنک ای میل کریں';

  @override
  String get ageVerificationContentWarning => 'مواد انتباہ';

  @override
  String get ageVerificationTitle => 'عمر کی تصدیق';

  @override
  String get ageVerificationAdultDescription =>
      'اس مواد کو ممکنہ بالغ مواد کے طور پر فلیگ کیا گیا ہے۔ اسے دیکھنے کے لیے آپ کی عمر 18 سال یا زیادہ ہونی چاہیے۔';

  @override
  String get ageVerificationCreationDescription =>
      'کیمرہ استعمال کرنے اور مواد بنانے کے لیے آپ کی عمر کم از کم 16 سال ہونی چاہیے۔';

  @override
  String get ageVerificationAdultQuestion =>
      'کیا آپ کی عمر 18 سال یا زیادہ ہے؟';

  @override
  String get ageVerificationCreationQuestion =>
      'کیا آپ کی عمر 16 سال یا زیادہ ہے؟';

  @override
  String get ageVerificationNo => 'نہیں';

  @override
  String get ageVerificationYes => 'ہاں';

  @override
  String get navHome => 'ہوم';

  @override
  String get navExplore => 'دریافت';

  @override
  String get navInbox => 'ان باکس';

  @override
  String get navProfile => 'پروفائل';

  @override
  String get navProfileLongPressHint => 'بگ کی رپورٹ کرنے';

  @override
  String get navMyProfile => 'میرا پروفائل';

  @override
  String get navNotifications => 'اطلاعات';

  @override
  String get navOpenCamera => 'کیمرہ کھولیں';

  @override
  String get navExploreClassics => 'کلاسکس';

  @override
  String get navExploreTrending => 'مقبول';

  @override
  String get navExploreForYou => 'آپ کے لیے';

  @override
  String get navExploreLists => 'فہرستیں';

  @override
  String get routeErrorTitle => 'خرابی';

  @override
  String get routeInvalidHashtag => 'غلط ہیش ٹیگ';

  @override
  String get routeInvalidConversationId => 'غلط گفتگو ID';

  @override
  String get routeInvalidRequestId => 'غلط درخواست ID';

  @override
  String get routeInvalidListId => 'غلط فہرست ID';

  @override
  String get routeInvalidUserId => 'غلط صارف ID';

  @override
  String get routeInvalidVideoId => 'غلط ویڈیو ID';

  @override
  String get routeInvalidSoundId => 'غلط آواز ID';

  @override
  String get routeInvalidQuestion => 'سوال کا لنک غلط ہے';

  @override
  String get routeInvalidCategory => 'غلط زمرہ';

  @override
  String get routeNoVideosToDisplay => 'دکھانے کے لیے کوئی ویڈیو نہیں';

  @override
  String get routeGoHome => 'ہوم پر جائیں';

  @override
  String get routeInvalidProfileId => 'غلط پروفائل ID';

  @override
  String get routeUnknownPath => 'وہ صفحہ ایپ میں نہیں ہے۔';

  @override
  String get routeDefaultListName => 'فہرست';

  @override
  String get supportTitle => 'مدد کا مرکز';

  @override
  String get supportContactSupport => 'سپورٹ سے رابطہ کریں';

  @override
  String get supportAppealEmailSubject => 'اکاؤنٹ کے فیصلے کے خلاف اپیل';

  @override
  String get supportAppealEmailBody =>
      'براہ کرم میرے اکاؤنٹ کے بارے میں فیصلے پر دوبارہ غور کریں۔\n\nمیرا صارف نام (اختیاری)\n\nکیا ہوا';

  @override
  String get supportContactSupportSubtitle =>
      'گفتگو شروع کریں یا پرانے پیغامات دیکھیں';

  @override
  String get supportReportBug => 'بگ کی رپورٹ کریں';

  @override
  String get supportReportBugSubtitle => 'ایپ کے تکنیکی مسائل';

  @override
  String get supportRequestFeature => 'فیچر کی درخواست کریں';

  @override
  String get supportRequestFeatureSubtitle =>
      'کوئی بہتری یا نیا فیچر تجویز کریں';

  @override
  String get supportSaveLogs => 'لاگز محفوظ کریں';

  @override
  String get supportSaveLogsSubtitle =>
      'دستی بھیجنے کے لیے لاگز فائل میں ایکسپورٹ کریں';

  @override
  String get supportClearLogs => 'لاگز صاف کریں';

  @override
  String get supportClearLogsSubtitle =>
      'ریکارڈ کیے گئے لاگز مٹائیں اور نئے سرے سے شروع کریں';

  @override
  String get supportClearLogsConfirmTitle => 'ریکارڈ کیے گئے لاگز صاف کریں؟';

  @override
  String get supportClearLogsConfirmButton => 'صاف کریں';

  @override
  String get supportLogsCleared => 'لاگز صاف ہو گئے';

  @override
  String get supportFaq => 'عمومی سوالات';

  @override
  String get supportFaqSubtitle => 'عام سوالات اور جوابات';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle =>
      'والدین اور نوجوانوں کو آن لائن صحت مند عادات بنانے میں مدد';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle =>
      'ہم عمر کے مطابق اکاؤنٹس کو کیسے سنبھالتے ہیں';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle => 'تصدیق اور اصالت کے بارے میں جانیں';

  @override
  String get supportLoginRequired => 'سپورٹ سے رابطہ کے لیے لاگ ان کریں';

  @override
  String get supportExportingLogs => 'لاگز ایکسپورٹ ہو رہے ہیں...';

  @override
  String get supportExportLogsFailed => 'لاگز ایکسپورٹ نہیں ہو سکے';

  @override
  String get supportNoLogsToExport =>
      'ابھی کوئی لاگز نہیں — ایپ ہر بار کھلنے پر لاگز نئے سرے سے شروع ہوتے ہیں۔ مسئلہ دوبارہ پیدا کریں، پھر ایپ دوبارہ شروع کیے بغیر یہاں واپس آئیں۔';

  @override
  String get supportExportLogsUnconfirmed =>
      'لاگز ایپ کو دے دیے گئے۔ جس ایپ میں آپ نے انہیں شیئر کیا ہے اسے چیک کریں۔';

  @override
  String supportLogsSavedTo(String path) {
    return 'لاگز $path میں محفوظ ہوئے';
  }

  @override
  String get supportRevealLogsAction => 'فولڈر میں دکھائیں';

  @override
  String get supportCouldNotOpenMessages => 'سپورٹ پیغامات نہیں کھل سکے';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return '$pageName نہیں کھل سکا';
  }

  @override
  String get reportWhyReporting => 'آپ یہ مواد کیوں رپورٹ کر رہے ہیں؟';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Divine مواد کی رپورٹس پر 24 گھنٹوں کے اندر کارروائی کرے گا: مواد ہٹا کر اور قاعدہ توڑنے والا مواد دینے والے صارف کو نکال کر۔';

  @override
  String get reportPrivateNotice =>
      'یہ رپورٹ نجی طور پر Divine کی موڈریشن ٹیم کو جاتی ہے۔ اسے عوامی طور پر پوسٹ نہیں کیا جاتا۔';

  @override
  String get reportIncludeMessageTitle => 'یہ پیغام شامل کریں';

  @override
  String get reportIncludeMessageDescription =>
      'Divine کی موڈریشن ٹیم اسے دیکھے گی۔ یہ نجی رہے گا اور عوامی طور پر پوسٹ نہیں کیا جائے گا۔';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'یہ پیغام شامل کرنے کے لیے بہت لمبا ہے۔ «$optionTitle» کا نشان ہٹائیں اور دوبارہ کوشش کریں۔';
  }

  @override
  String get reportDetailsTooLong =>
      'آپ کی تفصیلات بھیجنے کے لیے بہت لمبی ہیں۔ انہیں مختصر کریں اور دوبارہ کوشش کریں۔';

  @override
  String get reportBlockUser => 'اس صارف کو بلاک کریں';

  @override
  String get reportCancel => 'منسوخ کریں';

  @override
  String get reportSubmit => 'رپورٹ کریں';

  @override
  String get reportSelectReason =>
      'براہ کرم اس مواد کی رپورٹ کرنے کی وجہ منتخب کریں';

  @override
  String get reportOtherRequiresDetails =>
      'دیگر منتخب کرنے پر براہ کرم مسئلہ بیان کریں';

  @override
  String get reportDetailsRequired => 'براہ کرم مسئلہ بیان کریں';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      'صرف متن — یہاں تصاویر یا GIF منسلک نہیں کیے جا سکتے۔';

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
  String get reportReasonSpam => 'اسپیم یا ناپسندیدہ مواد';

  @override
  String get reportReasonSpamSubtitle => 'ناپسندیدہ یا بار بار کا مواد';

  @override
  String get reportReasonImpersonation => 'کسی اور کی نقالی';

  @override
  String get reportReasonImpersonationSubtitle => 'خود کو کوئی اور ظاہر کرنا';

  @override
  String get reportReasonHarassment => 'ہراسانی، دھتکار، یا دھمکیاں';

  @override
  String get reportReasonHarassmentSubtitle =>
      'نقصان دہ اور ناپسندیدہ جوابات یا ذکر';

  @override
  String get reportReasonViolence => 'پرتشدد یا انتہا پسند مواد';

  @override
  String get reportReasonViolenceSubtitle =>
      'پرتشدد، انتہا پسند، یا نقصان دہ مواد';

  @override
  String get reportReasonSexualContent => 'جنسی یا بالغ مواد';

  @override
  String get reportReasonSexualContentSubtitle => 'عریانیت، فحش، یا صریح مواد';

  @override
  String get reportReasonCopyright => 'کاپی رائٹ خلاف ورزی';

  @override
  String get reportReasonCopyrightSubtitle => 'ملکیتی حقوق کا غیر مجاز استعمال';

  @override
  String get reportReasonFalseInfo => 'جھوٹی معلومات';

  @override
  String get reportReasonFalseInfoSubtitle => 'گمراہ کن یا جھوٹے دعوے';

  @override
  String get reportReasonChildSafety => 'بچوں کی حفاظت کی خلاف ورزی';

  @override
  String get reportReasonChildSafetySubtitle =>
      'نابالغوں کی حفاظت کے عمومی خدشات';

  @override
  String get reportReasonCsam => 'بچوں کی جنسی زیادتی';

  @override
  String get reportReasonCsamSubtitle =>
      'نابالغوں کی جنسی زیادتی دکھانے والا مواد';

  @override
  String get reportReasonUnderageUser => 'صارف 16 سال سے کم لگتا ہے';

  @override
  String get reportReasonUnderageUserSubtitle => 'اکاؤنٹ ہولڈر نابالغ لگتا ہے';

  @override
  String get reportReasonAiGenerated => 'AI تیار کردہ مواد';

  @override
  String get reportReasonAiGeneratedSubtitle => 'مشتبہ AI تیار کردہ مواد';

  @override
  String get reportReasonOther => 'پالیسی کی دیگر خلاف ورزی';

  @override
  String get reportReasonOtherSubtitle => 'اوپر درج نہیں کی گئی خلاف ورزیاں';

  @override
  String get reportFailed => 'مواد کی رپورٹ ناکام۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get reportReceivedTitle => 'رپورٹ محفوظ ہو گئی';

  @override
  String get reportReceivedThankYou =>
      'Divine کو محفوظ رکھنے میں مدد کے لیے شکریہ۔';

  @override
  String get reportReceivedReviewNotice =>
      'جب تم انٹرنیٹ سے جڑو گے تو ہم اسے خود بخود بھیج دیں گے۔ ہماری ٹیم آپ کی رپورٹ کا جائزہ لے گی اور مناسب کارروائی کرے گی۔ آپ کو براہ راست پیغام کے ذریعے اپڈیٹس مل سکتی ہیں۔';

  @override
  String get reportContactModeration => 'موڈریشن ٹیم کو پیغام بھیجیں';

  @override
  String get reportLearnMoreAt => 'مزید جانیں';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => 'بند کریں';

  @override
  String listVideoCount(int count) {
    return '$count ویڈیوز';
  }

  @override
  String listByAuthor(String name) {
    return 'از $name';
  }

  @override
  String get listDone => 'ہو گیا';

  @override
  String get listErrorLoading => 'فہرستیں لوڈ کرنے میں خرابی';

  @override
  String get listCreateNewList => 'نئی فہرست بنائیں';

  @override
  String get listTypeSheetTitle => 'نئی فہرست';

  @override
  String get listTypeVideoList => 'ویڈیو فہرست';

  @override
  String get listTypePeopleList => 'لوگوں کی فہرست';

  @override
  String get listNewPeopleList => 'لوگوں کی نئی فہرست';

  @override
  String get listNameLabel => 'فہرست کا نام';

  @override
  String get listDescriptionLabel => 'تفصیل (اختیاری)';

  @override
  String get listPrivateListSubtitle =>
      'ویڈیوز نجی رہتی ہیں۔ نام، تفصیل، ٹیگز اور کور نظر آتے رہتے ہیں۔';

  @override
  String get listVisibilityPublic => 'عوامی';

  @override
  String get listVisibilityPrivate => 'نجی';

  @override
  String get profileListsEmpty =>
      'ابھی کوئی فہرست نہیں۔ جو لوپ ساتھ رکھنے ہیں، ان کے لیے ایک بنائیں۔';

  @override
  String get seriesCoverLabel => 'کور';

  @override
  String get seriesCoverPickerTitle => 'کور منتخب کریں';

  @override
  String get seriesEditInfoAction => 'سیریز کی معلومات میں ترمیم کریں';

  @override
  String get seriesNameLabel => 'سیریز کا نام';

  @override
  String get seriesMakePublicSubtitle => 'دوسروں کو یہ سیریز دیکھنے دیں';

  @override
  String get seriesSaveVideoAction => 'ایک ویڈیو کے طور پر محفوظ کریں';

  @override
  String get seriesSaveVideoBody =>
      'آپ کی تمام اقساط یکے بعد دیگرے، ایک ہی ویڈیو میں۔';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return 'اس وقت $total میں سے صرف $available اقساط دستیاب ہیں۔ باقی ویڈیو میں شامل نہیں ہوں گی۔';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'اقساط ڈاؤن لوڈ ہو رہی ہیں: $done از $total';
  }

  @override
  String get seriesSaveVideoJoining => 'آپ کی اقساط جوڑی جا رہی ہیں';

  @override
  String get seriesSaveVideoKeepOpen => 'مکمل ہونے تک Divine کھلا رکھیں۔';

  @override
  String get seriesSaveVideoDownloadFailed =>
      'تمام اقساط ڈاؤن لوڈ نہیں ہو سکیں۔ اپنا کنکشن چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get seriesSaveVideoFailed =>
      'آپ کی سیریز ایک ویڈیو کے طور پر محفوظ نہیں ہو سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get seriesEditVideoAction => 'محفوظ کرنے سے پہلے ترمیم کریں';

  @override
  String get seriesEditVideoPreparing => 'آپ کی اقساط تیار کی جا رہی ہیں';

  @override
  String get seriesEditVideoFailed =>
      'آپ کی سیریز ایڈیٹر میں نہیں کھل سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get seriesDeleteAction => 'سیریز حذف کریں';

  @override
  String get seriesDeleteConfirmTitle => 'سیریز حذف کریں؟';

  @override
  String get seriesDeleteConfirmBody =>
      'اس سے سیریز ریلے سے ہٹ جائے گی۔ سیریز کی ویڈیوز حذف نہیں ہوں گی۔';

  @override
  String get seriesDeleteFailed => 'سیریز حذف نہیں ہو سکی';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      'محفوظ کرنے پر آپ کا منتخب کردہ کور ہٹا دیا جائے گا۔ اقساط کی فہرست صرف آپ دیکھ سکتے ہیں۔ نام، تفصیل اور ٹیگز نظر آتے رہتے ہیں۔';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      'محفوظ کرنے پر آپ کا منتخب کردہ کور ہٹا دیا جائے گا۔ اقساط کی فہرست کو خفیہ کر دیا جائے گا تاکہ اسے صرف آپ دیکھ سکیں۔ نام، تفصیل اور ٹیگز نظر آتے رہیں گے، اور پہلے شیئر کی گئی کاپیاں باقی رہ سکتی ہیں۔';

  @override
  String get seriesEditTitle => 'سیریز میں ترمیم کریں';

  @override
  String get listEditTitle => 'فہرست میں ترمیم کریں';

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
  String get listShareButton => 'شیئر';

  @override
  String get listManageButton => 'نظم کریں';

  @override
  String get peopleListsManagePeopleButton => 'لوگوں کا نظم کریں';

  @override
  String get listShareFailed => 'یہ فہرست شیئر نہیں ہو سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get listSave => 'محفوظ کریں';

  @override
  String get listContinue => 'جاری رکھیں';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed =>
      'یہ فہرست اپ ڈیٹ نہیں ہو سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get listMakePrivateTitle => 'اس فہرست کو نجی بنائیں؟';

  @override
  String get listMakePrivateWarning =>
      'ویڈیوز خفیہ کر دی جائیں گی تاکہ انہیں صرف آپ دیکھ سکیں۔ نام، تفصیل، ٹیگز اور کور نظر آتے رہیں گے، اور پہلے شیئر کی گئی کاپیاں باقی رہ سکتی ہیں۔';

  @override
  String get listMakePublicTitle => 'اس فہرست کو عوامی بنائیں؟';

  @override
  String get listMakePublicWarning =>
      'جس کے پاس بھی لنک ہو، وہ یہ فہرست اور اس کی ویڈیوز دیکھ سکتا ہے۔';

  @override
  String listShareSubject(String name) {
    return 'Divine پر $name';
  }

  @override
  String get listCreate => 'بنائیں';

  @override
  String get listCreateFailed => 'فہرست نہیں بن سکی';

  @override
  String get keyManagementTitle => 'Nostr کلیدیں';

  @override
  String get keyManagementWhatAreKeys => 'Nostr کلیدیں کیا ہیں؟';

  @override
  String get keyManagementExplanation =>
      'آپ کی Nostr شناخت ایک خفیاتیکی کلیدی جوڑا ہے:\n\n• آپ کی عوامی کلید (npub) آپ کے صارف نام جیسی ہے — اسے کھل کر شیئر کریں\n• آپ کی نجی کلید (nsec) آپ کے پاس ورڈ جیسی ہے — اسے خفیہ رکھیں!\n\nآپ کا nsec آپ کو کسی بھی Nostr ایپ پر اپنے اکاؤنٹ تک رسائی دیتا ہے۔';

  @override
  String get keyManagementImportTitle => 'موجودہ کلید درآمد کریں';

  @override
  String get keyManagementImportSubtitle =>
      'پہلے سے Nostr اکاؤنٹ ہے؟ یہاں رسائی کے لیے اپنی نجی کلید (nsec) پیسٹ کریں۔';

  @override
  String get keyManagementImportButton => 'کلید درآمد کریں';

  @override
  String get keyManagementImportWarning =>
      'یہ آپ کی موجودہ کلید کی جگہ لے لے گا!';

  @override
  String get keyManagementBackupTitle => 'اپنی کلید کا بیک اپ لیں';

  @override
  String get keyManagementBackupSubtitle =>
      'دیگر Nostr ایپس میں اپنا اکاؤنٹ استعمال کرنے کے لیے اپنی نجی کلید (nsec) محفوظ کریں۔';

  @override
  String get keyManagementCopyNsec => 'میری نجی کلید (nsec) کاپی کریں';

  @override
  String get keyManagementNeverShare =>
      'اپنا nsec کبھی کسی کے ساتھ شیئر نہ کریں!';

  @override
  String get keyManagementKeycastRemoteSigning =>
      'آپ کی کلید اس ڈیوائس پر نہیں بلکہ Divine کی لاگ اِن سروس پر رہتی ہے۔ اپنے پاس ورڈ کی تصدیق کریں اور ہم اسے آپ کے لیے لے آئیں گے۔';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      'آپ کی کلید Divine کی لاگ اِن سروس کے پاس محفوظ ہے۔ اپنے اکاؤنٹ کا پاس ورڈ درج کریں اور ہم اسے لے آئیں گے۔';

  @override
  String get keyManagementKeycastCopyKey => 'کلید کاپی کریں';

  @override
  String get keyManagementKeycastCopyBlocked =>
      'آپ کی ڈیوائس نے کاپی روک دی، اس لیے آپ کی کلید کلپ بورڈ تک نہیں پہنچی۔';

  @override
  String get keyManagementKeycastWrongPassword =>
      'یہ پاس ورڈ میل نہیں کھاتا۔ دوبارہ کوشش کریں۔';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      'بہت زیادہ کوششیں۔ اسے بند کر کے دوبارہ شروع کریں۔';

  @override
  String get keyManagementKeycastRateLimited =>
      'کلید کی بہت زیادہ درخواستیں۔ چند منٹ انتظار کر کے دوبارہ کوشش کریں۔';

  @override
  String get keyManagementKeycastSignInAgain =>
      'آپ کا سیشن ختم ہو گیا ہے۔ اپنی کلید کاپی کرنے کے لیے دوبارہ سائن ان کریں۔';

  @override
  String get keyManagementKeycastEmailUnverified =>
      'اپنی کلید کاپی کرنے سے پہلے اپنے ای میل ایڈریس کی تصدیق کریں۔';

  @override
  String get keyManagementKeycastDenied =>
      'Divine اس اکاؤنٹ کی کلیدیں سنبھالتا ہے، اس لیے انہیں یہاں کاپی نہیں کیا جا سکتا۔';

  @override
  String get keyManagementKeycastNoKey =>
      'اس اکاؤنٹ کے لیے ریکارڈ میں کوئی کلید نہیں ہے۔';

  @override
  String get keyManagementKeycastGenericFailure =>
      'لاگ اِن سروس سے رابطہ نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get keyManagementRestrictedTitle => 'آپ کی کلیدیں Divine سنبھالتی ہے';

  @override
  String get keyManagementRestrictedBody =>
      'آپ کے اکاؤنٹ کو محفوظ رکھنے کے لیے، کلید کا بیک اپ اور دوسری کلید درآمد کرنا یہاں دستیاب نہیں ہے۔';

  @override
  String get keyManagementPasteKey => 'براہ کرم اپنی نجی کلید پیسٹ کریں';

  @override
  String get keyManagementInvalidFormat =>
      'کلید کا فارمیٹ غلط ہے۔ آغاز \"nsec1\" سے ہونا چاہیے';

  @override
  String get keyManagementConfirmImportTitle => 'یہ کلید درآمد کریں؟';

  @override
  String get keyManagementConfirmImportBody =>
      'یہ آپ کی موجودہ شناخت کی جگہ درآمد شدہ شناخت لے آئے گا۔\n\nاگر آپ نے پہلے بیک اپ نہیں لیا تو آپ کی موجودہ کلید کھو جائے گی۔';

  @override
  String get keyManagementImportConfirm => 'درآمد کریں';

  @override
  String get keyManagementImportSuccess => 'کلید کامیابی سے درآمد ہو گئی!';

  @override
  String get keyManagementImportFailed =>
      'کلید درآمد نہیں ہو سکی۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get keyManagementExportSuccess =>
      'نجی کلید کلپ بورڈ پر کاپی ہو گئی!\n\nاسے کسی محفوظ جگہ رکھیں۔';

  @override
  String get keyManagementExportFailed =>
      'کلید ایکسپورٹ نہیں ہو سکی۔ براہ کرم دوبارہ کوشش کریں۔';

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
  String get keyManagementYourPublicKeyLabel => 'آپ کی عوامی کلید (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => 'عوامی کلید کاپی کریں';

  @override
  String get keyManagementPublicKeyCopied => 'عوامی کلید کاپی ہو گئی';

  @override
  String get saveOriginalSavedToCameraRoll => 'کیمرہ رول میں محفوظ ہو گئی';

  @override
  String get saveOriginalShare => 'شیئر';

  @override
  String get saveOriginalDone => 'ہو گیا';

  @override
  String get saveOriginalPhotosAccessNeeded => 'تصاویر تک رسائی درکار ہے';

  @override
  String get saveOriginalPhotosAccessMessage =>
      'ویڈیوز محفوظ کرنے کے لیے ترتیبات میں تصاویر تک رسائی کی اجازت دیں۔';

  @override
  String get saveOriginalOpenSettings => 'ترتیبات کھولیں';

  @override
  String get saveOriginalNotNow => 'ابھی نہیں';

  @override
  String get saveOriginalDownloadFailed => 'ڈاؤن لوڈ ناکام';

  @override
  String get saveOriginalDismiss => 'ہٹائیں';

  @override
  String get saveOriginalDownloadingVideo => 'ویڈیو ڈاؤن لوڈ ہو رہی ہے';

  @override
  String get saveOriginalSavingToCameraRoll => 'کیمرہ رول میں محفوظ ہو رہی ہے';

  @override
  String get saveOriginalFetchingVideo =>
      'نیٹ ورک سے ویڈیو حاصل کی جا رہی ہے...';

  @override
  String get saveOriginalSavingVideo =>
      'اصل ویڈیو آپ کے کیمرہ رول میں محفوظ ہو رہی ہے...';

  @override
  String get soundTitle => 'آواز';

  @override
  String get soundOriginalSound => 'اصل آواز';

  @override
  String get soundSourceVideo => 'ماخذ ویڈیو';

  @override
  String get soundNoVideosYet => 'ابھی کوئی ویڈیو نہیں';

  @override
  String get soundBeFirstToUse => 'یہ آواز استعمال کرنے والے پہلے شخص بنیں!';

  @override
  String get soundFailedToLoadVideos => 'ویڈیوز لوڈ نہیں ہو سکیں';

  @override
  String get soundRetry => 'دوبارہ کوشش کریں';

  @override
  String get soundVideosUnavailable => 'ویڈیوز دستیاب نہیں';

  @override
  String get soundCouldNotLoadDetails => 'ویڈیو تفصیلات لوڈ نہیں ہو سکیں';

  @override
  String get soundPreview => 'پیش منظر';

  @override
  String get soundStop => 'روکیں';

  @override
  String get soundUseSound => 'آواز استعمال کریں';

  @override
  String get soundNoVideoCount => 'ابھی کوئی ویڈیو نہیں';

  @override
  String get soundOneVideo => '1 ویڈیو';

  @override
  String soundVideoCount(int count) {
    return '$count ویڈیوز';
  }

  @override
  String get soundUnableToPreview =>
      'آواز کا پیش منظر نہیں دکھایا جا سکتا — کوئی آڈیو دستیاب نہیں';

  @override
  String get soundPreviewFailed =>
      'پیش منظر نہیں چلایا جا سکا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get soundViewSource => 'ماخذ دیکھیں';

  @override
  String get soundCreditEdited => 'ترمیم شدہ';

  @override
  String get soundCloseTooltip => 'بند کریں';

  @override
  String get legalTitle => 'قانونی';

  @override
  String get legalTermsOfService => 'شرائطِ خدمت';

  @override
  String get legalTermsOfServiceSubtitle => 'استعمال کی شرائط و ضوابط';

  @override
  String get legalPrivacyPolicy => 'رازداری کی پالیسی';

  @override
  String get legalPrivacyPolicySubtitle => 'ہم آپ کے ڈیٹا کو کیسے سنبھالتے ہیں';

  @override
  String get legalSafetyStandards => 'حفاظتی معیارات';

  @override
  String get legalSafetyStandardsSubtitle => 'کمیونٹی رہنما اصول اور حفاظت';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => 'کاپی رائٹ اور ہٹانے کی پالیسی';

  @override
  String get legalOpenSourceLicenses => 'اوپن سورس لائسنسز';

  @override
  String get legalOpenSourceLicensesSubtitle => 'تھرڈ پارٹی پیکج انتسابات';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return '$pageName نہیں کھل سکا';
  }

  @override
  String get categoryAction => 'ایکشن';

  @override
  String get categoryAdventure => 'مہم جوئی';

  @override
  String get categoryAnimals => 'جانور';

  @override
  String get categoryAnimation => 'اینیمیشن';

  @override
  String get categoryArchitecture => 'معماری';

  @override
  String get categoryArt => 'فن';

  @override
  String get categoryAutomotive => 'گاڑیاں';

  @override
  String get categoryAwardShow => 'ایوارڈ شو';

  @override
  String get categoryAwards => 'ایوارڈز';

  @override
  String get categoryBaseball => 'بیس بال';

  @override
  String get categoryBasketball => 'باسکٹ بال';

  @override
  String get categoryBeauty => 'خوبصورتی';

  @override
  String get categoryBeverage => 'مشروبات';

  @override
  String get categoryCars => 'گاڑیاں';

  @override
  String get categoryCelebration => 'جشن';

  @override
  String get categoryCelebrities => 'مشاہیر';

  @override
  String get categoryCelebrity => 'مشہور شخصیت';

  @override
  String get categoryCityscape => 'شہری منظر';

  @override
  String get categoryComedy => 'کامیڈی';

  @override
  String get categoryConcert => 'کنسرٹ';

  @override
  String get categoryCooking => 'کھانا پکانا';

  @override
  String get categoryCostume => 'لباس';

  @override
  String get categoryCrafts => 'دستکاری';

  @override
  String get categoryCrime => 'جرائم';

  @override
  String get categoryCulture => 'ثقافت';

  @override
  String get categoryDance => 'رقص';

  @override
  String get categoryDiy => 'خود کریں (DIY)';

  @override
  String get categoryDrama => 'ڈرامہ';

  @override
  String get categoryEducation => 'تعلیم';

  @override
  String get categoryEmotional => 'جذباتی';

  @override
  String get categoryEmotions => 'جذبات';

  @override
  String get categoryEntertainment => 'تفریح';

  @override
  String get categoryEvent => 'تقریب';

  @override
  String get categoryFamily => 'خاندان';

  @override
  String get categoryFans => 'مداح';

  @override
  String get categoryFantasy => 'فینٹسی';

  @override
  String get categoryFashion => 'اسٹائل';

  @override
  String get categoryFestival => 'تہوار';

  @override
  String get categoryFilm => 'فلم';

  @override
  String get categoryFitness => 'فٹنس';

  @override
  String get categoryFood => 'کھانا';

  @override
  String get categoryFootball => 'امریکی فٹ بال';

  @override
  String get categoryFurniture => 'فرنیچر';

  @override
  String get categoryGaming => 'گیمنگ';

  @override
  String get categoryGolf => 'گولف';

  @override
  String get categoryGrooming => 'آراستگی';

  @override
  String get categoryGuitar => 'گٹار';

  @override
  String get categoryHalloween => 'ہالووین';

  @override
  String get categoryHealth => 'صحت';

  @override
  String get categoryHockey => 'ہاکی';

  @override
  String get categoryHoliday => 'چھٹی';

  @override
  String get categoryHome => 'گھر';

  @override
  String get categoryHomeImprovement => 'گھر کی بہتری';

  @override
  String get categoryHorror => 'ڈراؤنی';

  @override
  String get categoryHospital => 'ہسپتال';

  @override
  String get categoryHumor => 'مزاح';

  @override
  String get categoryInteriorDesign => 'انٹیریئر ڈیزائن';

  @override
  String get categoryInterview => 'انٹرویو';

  @override
  String get categoryKids => 'بچے';

  @override
  String get categoryLifestyle => 'طرزِ زندگی';

  @override
  String get categoryMagic => 'جادو';

  @override
  String get categoryMakeup => 'میک اپ';

  @override
  String get categoryMedical => 'طبی';

  @override
  String get categoryMusic => 'موسیقی';

  @override
  String get categoryMystery => 'معمہ';

  @override
  String get categoryNature => 'قدرت';

  @override
  String get categoryNews => 'خبریں';

  @override
  String get categoryOutdoor => 'بیرونِ گھر';

  @override
  String get categoryParty => 'پارٹی';

  @override
  String get categoryPeople => 'لوگ';

  @override
  String get categoryPerformance => 'پرفارمنس';

  @override
  String get categoryPets => 'پالتو جانور';

  @override
  String get categoryPolitics => 'سیاست';

  @override
  String get categoryPrank => 'شرارت';

  @override
  String get categoryPranks => 'شرارتیں';

  @override
  String get categoryRealityShow => 'ریئلٹی شو';

  @override
  String get categoryRelationship => 'رشتہ';

  @override
  String get categoryRelationships => 'رشتے';

  @override
  String get categoryRomance => 'رومانس';

  @override
  String get categorySchool => 'اسکول';

  @override
  String get categoryScienceFiction => 'سائنس فکشن';

  @override
  String get categorySelfie => 'سیلفی';

  @override
  String get categoryShopping => 'خریداری';

  @override
  String get categorySkateboarding => 'اسکیٹ بورڈنگ';

  @override
  String get categorySkincare => 'جلد کی دیکھ بھال';

  @override
  String get categorySoccer => 'فٹ بال';

  @override
  String get categorySocialGathering => 'سماجی محفل';

  @override
  String get categorySocialMedia => 'سوشل میڈیا';

  @override
  String get categorySports => 'کھیل';

  @override
  String get categoryTalkShow => 'ٹاک شو';

  @override
  String get categoryTech => 'ٹیک';

  @override
  String get categoryTechnology => 'ٹیکنالوجی';

  @override
  String get categoryTelevision => 'ٹیلی ویژن';

  @override
  String get categoryToys => 'کھلونے';

  @override
  String get categoryTransportation => 'نقل و حمل';

  @override
  String get categoryTravel => 'سفر';

  @override
  String get categoryUrban => 'شہری';

  @override
  String get categoryViolence => 'تشدد';

  @override
  String get categoryVlog => 'ولاگ';

  @override
  String get categoryVlogging => 'ولاگنگ';

  @override
  String get categoryWrestling => 'کشتی';

  @override
  String get profileSetupUploadStaged =>
      'اپلوڈ ہو گئی — لاگو کرنے کے لیے محفوظ کریں پر ٹیپ کریں';

  @override
  String inboxBlockedUser(String displayName) {
    return '$displayName کو بلاک کیا';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return '$displayName کو ان بلاک کیا';
  }

  @override
  String get inboxRemovedConversation => 'گفتگو ہٹا دی گئی';

  @override
  String get inboxRestorePausedTitle => 'کچھ چیٹس کی بحالی ابھی مکمل نہیں ہوئی';

  @override
  String get conversationRestorePausedTitle =>
      'اس چیٹ کی بحالی ابھی مکمل نہیں ہوئی';

  @override
  String get inboxRestoreRetryAction => 'دوبارہ کوشش کریں';

  @override
  String get inboxRestoringMessages => 'آپ کے پیغامات بحال ہو رہے ہیں…';

  @override
  String get inboxEmptyTitle => 'ابھی کوئی پیغام نہیں';

  @override
  String get inboxEmptySubtitle => 'وہ + بٹن کاٹ نہیں کھائے گا۔';

  @override
  String get inboxLoadErrorTitle => 'پیغامات لوڈ نہیں ہوئے';

  @override
  String get inboxLoadErrorSubtitle =>
      'اپنا کنکشن چیک کریں اور ایک بار پھر کوشش کریں۔';

  @override
  String get inboxFilterAll => 'سب';

  @override
  String get inboxFilterUnread => 'غیر پڑھی ہوئی';

  @override
  String get dmBlockedThreadTitle => 'آپ نے یہ اکاؤنٹ مسدود کیا ہے';

  @override
  String get dmBlockedThreadBody =>
      'پیغامات یہیں رہتے ہیں تاکہ آپ انہیں پڑھ سکیں یا اسکرین شاٹ لے سکیں۔ جواب دینے کے لیے بلاک ہٹائیں۔';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return 'آپ نے $name کو مسدود کیا ہے';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'آپ نے یہاں $count لوگوں کو مسدود کیا ہے',
      one: 'آپ نے یہاں $count شخص کو مسدود کیا ہے',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'پیغامات یہیں رہتے ہیں تاکہ آپ انہیں پڑھ سکیں یا اسکرین شاٹ لے سکیں۔ جواب دینے کے لیے ان کی پروفائل سے بلاک ہٹائیں۔';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ان کے پیغامات یہاں چھپے ہوئے ہیں۔ آپ کے بھیجے گئے پیغامات انہیں اب بھی نظر آتے ہیں۔',
      one: 'ان کے پیغامات یہاں چھپے ہوئے ہیں۔ آپ کے بھیجے گئے پیغامات انہیں اب بھی نظر آتے ہیں۔',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ان کے بغیر نئی چیٹ شروع کریں',
      one: 'ان کے بغیر نئی چیٹ شروع کریں',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => 'چھپا ہوا پیغام';

  @override
  String get dmHiddenMessageShowAction => 'دکھائیں';

  @override
  String get dmUnresolvedThreadTitle => 'یہ گفتگو لوڈ نہیں ہو سکی';

  @override
  String get dmUnresolvedThreadBody =>
      'واپس جائیں اور اسے دوبارہ کھولیں۔ لوڈ ہونے کے بعد آپ جواب دے سکیں گے۔';

  @override
  String get inboxFilterBlocked => 'مسدود';

  @override
  String get inboxBlockedEmptyTitle => 'کوئی مسدود چیٹ نہیں';

  @override
  String get inboxBlockedEmptySubtitle =>
      'آپ جن اکاؤنٹس کو مسدود کرتے ہیں وہ یہاں دکھائی دیتے ہیں۔';

  @override
  String get inboxBlockedNoMessages => 'کوئی پیغام نہیں';

  @override
  String get inboxUnreadEmptyTitle => 'آپ سب پڑھ چکے ہیں';

  @override
  String get inboxUnreadEmptySubtitle => 'ابھی کوئی غیر پڑھا پیغام نہیں۔';

  @override
  String get inboxSearchHint => 'پیغامات تلاش کریں';

  @override
  String get inboxSupportRowTitle => 'Divine ماڈریشن';

  @override
  String get inboxSupportRowSubtitle =>
      'بگز، موڈریشن، اکاؤنٹ کی باتیں — ہم سن رہے ہیں۔';

  @override
  String get inboxSearchEmptyTitle => 'کوئی میل نہیں';

  @override
  String get inboxSearchEmptySubtitle => 'کوئی اور نام یا لفظ آزمائیں۔';

  @override
  String inboxActionReport(String displayName) {
    return '$displayName کی رپورٹ کریں';
  }

  @override
  String inboxActionBlock(String displayName) {
    return '$displayName کو بلاک کریں';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return '$displayName کو ان بلاک کریں';
  }

  @override
  String get inboxActionRemove => 'گفتگو ہٹائیں';

  @override
  String get inboxRemoveConfirmTitle => 'گفتگو ہٹائیں؟';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return 'اس سے $displayName کے ساتھ آپ کی گفتگو آپ کے ان باکس سے ہٹ جائے گی۔ اگر وہ آپ کو دوبارہ پیغام بھیجیں تو نئی گفتگو شروع ہو جائے گی۔';
  }

  @override
  String get inboxRemoveConfirmConfirm => 'ہٹائیں';

  @override
  String get inboxCollabInviteCardTitle => 'شریک کار دعوت';

  @override
  String get inboxCollabInviteCardUntitledVideo => 'بلا عنوان ویڈیو';

  @override
  String get clickableTextViewVideoLink => 'ویڈیو دیکھیں';

  @override
  String get messageExternalLinkDialogTitle => 'بیرونی لنک کھولیں؟';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'یہ لنک کسی بیرونی سائٹ پر جاتا ہے اور شاید محفوظ نہ ہو:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => 'کھولیں';

  @override
  String get inboxCollabInviteCoPostButton => 'مشترکہ پوسٹ';

  @override
  String get inboxCollabInviteNotMineButton => 'میری نہیں';

  @override
  String get inboxCollabInvitePreviewTitle => 'مشترکہ پوسٹ دعوت';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return '$displayName کی طرف سے مشترکہ پوسٹ دعوت';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      'مشترکہ پوسٹ کرنے سے یہ ویڈیو تعاون کے طور پر آپ کی ٹائم لائن میں شامل ہو جائے گی۔';

  @override
  String get inboxCollabInviteAcceptedStatus => 'قبول کی گئی';

  @override
  String get inboxCollabInviteIgnoredStatus => 'نظرانداز کی گئی';

  @override
  String get inboxCollabInviteAcceptError =>
      'قبول نہیں ہو سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get inboxCollabInviteSentStatus => 'دعوت بھیج دی گئی';

  @override
  String get inboxSharedVideoPreview => 'ایک ویڈیو شیئر کی';

  @override
  String get inboxFileMessageFile => 'فائل';

  @override
  String get inboxFileMessagePhoto => 'تصویر';

  @override
  String get inboxFileMessageUnopenable => 'Divine اسے ابھی نہیں کھول سکتا۔';

  @override
  String get inboxFilePreviewFile => 'ایک فائل بھیجی';

  @override
  String get inboxFilePreviewPhoto => 'ایک تصویر بھیجی';

  @override
  String get inboxFilePreviewVideo => 'ایک ویڈیو بھیجی';

  @override
  String get inboxFilePreviewAudio => 'ایک آڈیو پیغام بھیجا';

  @override
  String get inboxVoiceMessageLabel => 'صوتی پیغام';

  @override
  String get inboxVoiceMessagePlay => 'صوتی پیغام چلائیں';

  @override
  String get inboxVoiceMessagePause => 'صوتی پیغام روکیں';

  @override
  String get inboxVoiceMessageLoading => 'صوتی پیغام لوڈ ہو رہا ہے';

  @override
  String get inboxVoiceMessagePosition => 'صوتی پیغام میں مقام';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$duration میں سے $position';
  }

  @override
  String get inboxVoiceMessageFailed =>
      'یہ صوتی پیغام لوڈ نہیں ہو سکا۔ دوبارہ کوشش کے لیے چلائیں پر ٹیپ کریں۔';

  @override
  String get inboxVoiceMessageGone => 'یہ صوتی پیغام اب دستیاب نہیں ہے۔';

  @override
  String get inboxVoiceMessageUnplayable => 'یہ صوتی پیغام یہاں نہیں چل سکتا۔';

  @override
  String get inboxConversationCollabInvitePreview => 'شریک کار دعوت';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return 'آپ کو $title پر تعاون کی دعوت دی گئی: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return 'آپ کو ایک ویڈیو پر تعاون کی دعوت دی گئی: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count شریک کار دعوتیں نہیں بھیجی جا سکیں۔',
      one: '1 شریک کار دعوت نہیں بھیجی جا سکی۔',
    );
    return 'ویڈیو پوسٹ ہو گئی، لیکن $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      'ہم نہیں جان سکے کہ یہ گفتگو کس کے ساتھ ہے۔ اسے اپنے ان باکس سے دوبارہ کھولیں۔';

  @override
  String get dmSendBlockedMessage =>
      'آپ صرف سرکاری Divine اکاؤنٹس کو پیغام بھیج سکتے ہیں';

  @override
  String get dmSendBlockedRetiredMessage =>
      'یہ گفتگو کوئی نہیں پڑھ رہا۔ اس کے بجائے Divine Moderation کو پیغام بھیجیں۔';

  @override
  String get dmDeleteRefusedMessage => 'سب کے لیے حذف نہیں ہو سکا۔';

  @override
  String get dmDeleteRefusedDetails => 'کچھ لوگ اب بھی یہ پیغام دیکھ سکتے ہیں۔';

  @override
  String get dmRetiredThreadClosedTitle => 'یہ گفتگو بند ہو چکی ہے۔';

  @override
  String get dmFormerModerationAccountName => 'سابقہ ماڈریشن اکاؤنٹ';

  @override
  String get dmNoteToSelfName => 'میں';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'Divine Moderation کا یہ نوٹس ہٹایا نہیں جا سکتا۔';

  @override
  String get dmRetiredThreadClosedBody =>
      'ہم نے Divine Moderation کو نئے اکاؤنٹ پر منتقل کر دیا ہے۔ اسے اب کوئی نہیں پڑھتا۔';

  @override
  String get dmRetiredThreadOpenSupport => 'Divine Moderation کو پیغام بھیجیں';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'پیغام نہیں بھیجا جا سکا';

  @override
  String get dmResendFailedMessage => 'اب بھی نہیں بھیجا جا سکا';

  @override
  String get dmSendFailedSubtitle => 'ابھی دوبارہ بھیجیں، یا کوشش بند کر دیں۔';

  @override
  String get dmSendFailedRetry => 'دوبارہ کوشش کریں';

  @override
  String get dmSendPartialMessage =>
      'بھیج دیا گیا، لیکن آپ کی دوسری ڈیوائسز پر سنک نہیں ہوا';

  @override
  String get dmConversationLoadError => 'پیغامات لوڈ نہیں ہو سکے';

  @override
  String get dmConversationTyping => 'ٹائپنگ جاری ہے…';

  @override
  String get dmMessageInputHint => 'کچھ کہیں…';

  @override
  String get dmMessageBubbleSentHint => 'بھیجا گیا پیغام';

  @override
  String get dmMessageBubbleReceivedHint => 'موصول شدہ پیغام';

  @override
  String get dmMessageBubbleLongPressHint => 'پیغام کارروائیاں';

  @override
  String get dmMessageBubbleFailedTapHint =>
      'یہ پیغام دوبارہ بھیجیں یا حذف کریں';

  @override
  String get dmMessageActionCopyText => 'متن کاپی کریں';

  @override
  String get dmMessageActionCopyVideoUrl => 'ویڈیو URL کاپی کریں';

  @override
  String get dmMessageActionDeleteForEveryone => 'سب کے لیے حذف کریں';

  @override
  String get dmMessageActionReport => 'رپورٹ کریں';

  @override
  String get dmMessageActionRetrySend => 'دوبارہ بھیجیں';

  @override
  String get dmMessageActionCancelSend => 'کوشش بند کریں';

  @override
  String get dmReactionAddCustomA11yLabel => 'کسٹم ایموجی ردعمل شامل کریں';

  @override
  String dmReelReplyComposerHint(String name) {
    return '$name کو پیغام…';
  }

  @override
  String get dmReelReplyComposerHintSelf => 'خود کو جواب دیں…';

  @override
  String get dmReelReplyComposerSemanticLabel => 'اس ریل کو جواب دیں';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'آپ کے سوال کا جواب دیا: $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return 'آپ نے جواب دیا: $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => 'ویڈیو سے جواب دیں';

  @override
  String get dmReelReplyViewChat => 'چیٹ دیکھیں';

  @override
  String get dmReelReplySentAnnouncement => 'جواب بھیج دیا گیا';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return '$emoji ردعمل دیا';
  }

  @override
  String get dmReelReplyFailed => 'نہیں بھیجا جا سکا';

  @override
  String get dmReelReplyUnverified => 'بھیجنے کی تصدیق نہیں ہو سکی';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'آپ کا ردعمل: $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$name نے $emoji سے ردعمل دیا';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'ردعمل بھیجا جا رہا ہے: $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return 'آپ کا $emoji ردعمل نہیں بھیجا جا سکا۔ دوبارہ کوشش کے لیے ڈبل ٹیپ کریں';
  }

  @override
  String get dmReactionChipRetryAnnouncement => 'ردعمل دوبارہ کوشش ہو رہی ہے';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      'کوئی دوسرا ردعمل شامل کرنے سے پہلے پچھلا ردعمل ہٹانے کا عمل مکمل کریں۔';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'ردعملات';

  @override
  String get dmReactionsViewA11yLabel => 'دیکھیں کس نے ردعمل دیا';

  @override
  String get dmReactionRemoveAction => 'ہٹائیں';

  @override
  String get dmReactionRetryAction => 'دوبارہ کوشش کریں';

  @override
  String get dmFormatBold => 'گہرا';

  @override
  String get dmFormatItalic => 'ترچھا';

  @override
  String get dmFormatStrikethrough => 'کٹی ہوئی لکیر';

  @override
  String get dmFormatCode => 'کوڈ';

  @override
  String get dmStatusFailed => 'نہیں بھیجا جا سکا';

  @override
  String get dmStatusNotSentToEveryone => 'سب کو نہیں بھیجا گیا';

  @override
  String get dmStatusNotSent => 'نہیں بھیجا گیا';

  @override
  String get inboxConversationActionsSheetLabel => 'گفتگو کارروائیاں';

  @override
  String inboxConversationTileLabel(String displayName) {
    return '$displayName کی گفتگو';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return 'غیر پڑھی ہوئی، $displayName کی گفتگو';
  }

  @override
  String get inboxConversationTileLongPressHint => 'گفتگو کارروائیاں دکھائیں';

  @override
  String get exploreSearchHint => 'تلاش کریں...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '$count ویڈیوز';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'سبسکرپشن اپڈیٹ نہیں ہو سکی۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get curatedListEmptyTitle => 'اس فہرست میں کوئی ویڈیو نہیں';

  @override
  String get curatedListEmptySubtitle =>
      'شروع کرنے کے لیے کچھ ویڈیوز شامل کریں';

  @override
  String get curatedListLoadingVideos => 'ویڈیوز لوڈ ہو رہی ہیں...';

  @override
  String get curatedListFailedToLoad => 'فہرست لوڈ نہیں ہو سکی';

  @override
  String get curatedListVideoNotAvailable => 'ویڈیو دستیاب نہیں';

  @override
  String get curatedListActionsTooltip => 'فہرست کارروائیاں';

  @override
  String get curatedListDeleteConfirmTitle => 'فہرست حذف کریں؟';

  @override
  String get curatedListDeleteConfirmBody =>
      'اس سے فہرست ریلے سے ہٹ جائے گی۔ فہرست کی ویڈیوز حذف نہیں ہوں گی۔';

  @override
  String get curatedListDeletedSnack => 'فہرست حذف ہو گئی';

  @override
  String get curatedListDeleteFailed => 'فہرست حذف نہیں ہو سکی';

  @override
  String get peopleListsActionsTooltip => 'فہرست کارروائیاں';

  @override
  String get listDeleteAction => 'فہرست حذف کریں';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => 'فہرست حذف کریں؟';

  @override
  String get peopleListsDeleteConfirmBody =>
      'یہ فہرست سب کے لیے ہٹا دے گا۔ اس کے لوگ ان فالو نہیں ہوں گے۔';

  @override
  String get peopleListsDeleteFailed => 'فہرست حذف نہیں ہو سکی';

  @override
  String get commonRetry => 'دوبارہ کوشش کریں';

  @override
  String get commonSomethingWentWrong => 'کچھ غلط ہو گیا';

  @override
  String get commonDelete => 'حذف کریں';

  @override
  String get commonCancel => 'منسوخ کریں';

  @override
  String get commonBack => 'واپس';

  @override
  String get commonReload => 'دوبارہ لوڈ کریں';

  @override
  String get commonClose => 'بند کریں';

  @override
  String get commonNotNow => 'ابھی نہیں';

  @override
  String get commonLoading => 'لوڈ ہو رہا ہے';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'کور اپڈیٹ نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement => 'کور اپڈیٹ ہو گیا';

  @override
  String get videoMetadataC2paMissingTitle => 'مواد اسناد کے بغیر پوسٹ کریں؟';

  @override
  String get videoMetadataC2paMissingBody =>
      'ہم اس ویڈیو میں مواد اسناد شامل نہیں کر سکے۔ دوبارہ کوشش کرنے کے لیے ری جنریٹ کریں، یا جوں کی توں پوسٹ کریں۔';

  @override
  String get videoMetadataC2paMissingNote =>
      'مواد اسناد کے لیے انٹرنیٹ کنکشن درکار ہے۔';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'کنٹینٹ کریڈنشل سروس نے جواب نہیں دیا۔ یہ آپ کے کنکشن کا مسئلہ نہیں ہے۔';

  @override
  String get videoMetadataC2paMissingRegenerate => 'دوبارہ بنائیں';

  @override
  String get videoMetadataC2paMissingSkip => 'چھوڑیں';

  @override
  String get videoMetadataC2paUnavailableTitle =>
      'اس ورژن میں مواد اسناد دستیاب نہیں';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'Divine کا یہ ورژن آپ کی ویڈیوز میں مواد اسناد شامل نہیں کر سکتا۔ آپ پھر بھی انہیں معمول کے مطابق پوسٹ کر سکتے ہیں۔';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'مواد اسناد شامل کرنے کے لیے Divine کو Zapstore یا Google Play سے انسٹال کریں۔';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'مواد اسناد شامل کرنے کے لیے Divine کو App Store سے انسٹال کریں۔';

  @override
  String get videoMetadataAnimatedStickersMissingTitle =>
      'اینیمیشن ڈاؤن لوڈ نہیں ہوئی';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return 'ہم $names کی اینیمیشن ڈاؤن لوڈ نہیں کر سکے۔ دوبارہ کوشش کریں، یا ساکن ورژن کے ساتھ جاری رکھیں۔';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill =>
      'ساکن ورژن استعمال کریں';

  @override
  String get videoMetadataLooksMissingTitle => 'ایفیکٹ ڈاؤن لوڈ نہیں ہوا';

  @override
  String get videoMetadataLooksMissingBody =>
      'ہم اس ویڈیو کا ایک ایفیکٹ ڈاؤن لوڈ نہیں کر سکے۔ دوبارہ کوشش کریں، یا اس کے بغیر جاری رکھیں۔';

  @override
  String get videoMetadataLooksMissingLeaveOut => 'اس کے بغیر جاری رکھیں';

  @override
  String get videoMetadataGenerationFailed => 'بنانا ناکام';

  @override
  String get videoMetadataTags => 'ٹیگز';

  @override
  String get videoMetadataExpiration => 'میعاد';

  @override
  String get videoMetadataExpirationNotExpire => 'میعاد ختم نہیں ہوتی';

  @override
  String get videoMetadataExpirationOneDay => '1 دن';

  @override
  String get videoMetadataExpirationOneWeek => '1 ہفتہ';

  @override
  String get videoMetadataExpirationOneMonth => '1 مہینہ';

  @override
  String get videoMetadataExpirationOneYear => '1 سال';

  @override
  String get videoMetadataExpirationOneDecade => '1 دہائی';

  @override
  String get videoMetadataContentWarnings => 'مواد انتباہات';

  @override
  String get videoEditorStickers => 'اسٹیکرز';

  @override
  String get trendingTitle => 'مقبول';

  @override
  String get libraryDeleteConfirm => 'حذف کریں';

  @override
  String get libraryWebUnavailableHeadline =>
      'لائبریری موبائل ایپ میں دستیاب ہے';

  @override
  String get libraryWebUnavailableDescription =>
      'مسودے اور کلپس آپ کی ڈیوائس پر محفوظ ہوتے ہیں، اس لیے انہیں سنبھالنے کے لیے اپنے فون پر Divine کھولیں۔';

  @override
  String get librarySeriesGuideTitle => 'سیریز کیسے کام کرتی ہے؟';

  @override
  String get librarySeriesIntro =>
      'سیریز آپ کی ویڈیوز کا ایک مجموعہ ہے جسے لوگ ترتیب سے دیکھ سکتے ہیں۔';

  @override
  String get librarySeriesVisibility =>
      'پہلی قسط شامل کرنے سے پہلے بھی آپ کی سیریز کا نام اور تفصیل سب کو نظر آتے ہیں۔';

  @override
  String get librarySeriesAddHelp =>
      'اپنی پوسٹ کی ہوئی ویڈیوز اسی ترتیب سے منتخب کریں جس میں آپ انہیں چلانا چاہیں۔ ویڈیو کو دوسری سیریز میں منتقل کرنے سے وہ پہلی سیریز سے نکل جاتی ہے۔';

  @override
  String get librarySeriesPostHelp =>
      '«پوسٹ تفصیلات» میں سیریز منتخب کریں۔ مسودہ تبھی قسط بنتا ہے جب آپ اسے پوسٹ کریں۔';

  @override
  String get librarySeriesManageHelp =>
      'سیریز کی تفصیلات میں تبدیلی کے لیے اس پر ٹیپ کریں۔ سیریز سے قسط ہٹانے کے بعد بھی ویڈیو آپ کی پروفائل پر رہتی ہے۔';

  @override
  String get librarySeriesOrderHelp =>
      'قسط کو منتقل کرنے کے لیے اس کے ساتھ والے چھ نقطوں کو گھسیٹیں، پھر تبدیلیاں محفوظ کرنے کے لیے ٹک کے نشان پر ٹیپ کریں۔ پہلی ویڈیو قسط 1 ہے۔';

  @override
  String get librarySeriesSignIn =>
      'سیریز بنانے اور ان کا انتظام کرنے کے لیے سائن ان کریں۔';

  @override
  String get librarySeriesEdit => 'سیریز میں ترمیم کریں';

  @override
  String get libraryNoDraftsForSeries =>
      'شامل کرنے کے لیے کوئی مسودہ دستیاب نہیں';

  @override
  String get librarySeriesAddDrafts => 'مسودے شامل کریں';

  @override
  String get libraryTabDrafts => 'مسودے';

  @override
  String get libraryTabClips => 'کلپس';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => 'دوسروں سے';

  @override
  String get libraryScheduledSectionTitle => 'شیڈول شدہ';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return '$time کو شائع ہوگی';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'سرور کا انتظار';

  @override
  String get libraryScheduledBadgeFailed => 'شائع نہیں ہوئی';

  @override
  String get libraryScheduledBadgeUploading => 'اپلوڈ ہو رہی ہے';

  @override
  String get libraryScheduledRemoteTitle => 'کسی اور ڈیوائس پر شیڈول کی گئی';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return '$title کے لیے مزید اختیارات';
  }

  @override
  String get libraryScheduledActionReschedule => 'وقت تبدیل کریں';

  @override
  String get libraryScheduledActionPublishNow => 'ابھی پوسٹ کریں';

  @override
  String get libraryScheduledActionRetry => 'دوبارہ کوشش کریں';

  @override
  String get libraryScheduledActionCancel => 'پوسٹ منسوخ کریں';

  @override
  String get libraryScheduledCancelTitle => 'یہ پوسٹ منسوخ کریں؟';

  @override
  String get libraryScheduledCancelMessage =>
      'یہ آپ کے مسودوں میں واپس چلی جائے گی۔ کچھ شائع نہیں ہوگا۔';

  @override
  String get libraryScheduledCancelConfirm => 'ہاں، منسوخ کریں';

  @override
  String get libraryScheduledCancelKeep => 'رہنے دیں';

  @override
  String get libraryScheduledCancelledSnackbar =>
      'منسوخ ہو گئی۔ آپ کے مسودوں میں واپس آ گئی ہے۔';

  @override
  String get libraryScheduledRescheduledSnackbar => 'نئے وقت پر منتقل ہو گئی۔';

  @override
  String get libraryScheduledPublishedNowSnackbar => 'پوسٹ ہو گئی۔';

  @override
  String get libraryScheduledRetryQueuedSnackbar => 'دوبارہ کوشش ہو رہی ہے۔';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar =>
      'دیر ہو گئی — وہ پہلے ہی شائع ہو چکی ہے۔';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'ریلے تک رسائی نہیں ہو سکی۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get libraryScheduledActionFailedSnackbar =>
      'یہ کام نہیں ہوا۔ دوبارہ کوشش کریں۔';

  @override
  String get libraryDeleteSelectedClipsTooltip => 'منتخب کلپس حذف کریں';

  @override
  String get libraryCloseSemanticLabel => 'لائبریری بند کریں';

  @override
  String get libraryStopSelectingClipsSemanticLabel =>
      'کلپس منتخب کرنا بند کریں';

  @override
  String get librarySelectClipsSemanticLabel => 'کلپس منتخب کریں';

  @override
  String get libraryGridSizeLabel => 'گرڈ کا سائز';

  @override
  String get libraryDisplayOptionsLabel => 'ترتیب اور گرڈ سائز';

  @override
  String get libraryMoreActionsSemanticLabel => 'لائبریری کی مزید کارروائیاں';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کالم',
      one: '1 کالم',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'منتخب کریں';

  @override
  String get librarySortNewestCreation => 'تازہ ترین تخلیق';

  @override
  String get librarySortOldestCreation => 'قدیم ترین تخلیق';

  @override
  String get librarySortLongestClip => 'سب سے لمبی کلپ';

  @override
  String get librarySortShortestClip => 'سب سے چھوٹی کلپ';

  @override
  String get librarySortSquareFirst => 'پہلے چوکور';

  @override
  String get librarySortVerticalFirst => 'پہلے عمودی';

  @override
  String get libraryDeleteClipsWarning => 'یہ کارروائی واپس نہیں ہو سکتی۔';

  @override
  String get libraryPreparingVideo => 'ویڈیو تیار ہو رہی ہے...';

  @override
  String libraryCreateVideo(int count) {
    return 'ویڈیو بنائیں ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کلپس',
      one: '1 کلپ',
    );
    return '$_temp0 $destination میں محفوظ ہو گئیں';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return '$successCount محفوظ، $failureCount ناکام';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return '$destination میں محفوظ نہیں ہو سکا';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return '$destination کی اجازت نہیں ملی';
  }

  @override
  String get libraryGalleryImportLabel => 'اپنی گیلری سے کلپس شامل کریں';

  @override
  String get libraryGalleryImportExplainerTitle => 'اپنی کلپس واپس لائیں';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'آپ صرف وہی کلپس واپس لا سکتے ہیں جو آپ نے Divine کیمرے سے بنائی ہیں۔ ہم پہلے ہر کلپ کی C2PA سے تصدیق کرتے ہیں تاکہ آپ کی کلپس میں کچھ اور شامل نہ ہو۔';

  @override
  String get libraryGalleryImportExplainerButton => 'کلپس منتخب کریں';

  @override
  String get libraryGalleryImportTitle => 'گیلری سے شامل کریں';

  @override
  String get libraryGalleryImportItemWaiting => 'انتظار میں…';

  @override
  String get libraryGalleryImportItemChecking => 'جانچ ہو رہی ہے…';

  @override
  String get libraryGalleryImportItemAdded => 'آپ کی کلپس میں شامل ہو گئی';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary =>
      'پہلے سے آپ کی کلپس میں ہے';

  @override
  String get libraryGalleryImportItemNotVerified =>
      'تصدیق نہیں ہو سکی کہ یہ Divine سے بنی ہے';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      'ابھی جانچ نہیں ہو سکی۔ بعد میں دوبارہ کوشش کریں۔';

  @override
  String get libraryGalleryImportDone => 'ہو گیا';

  @override
  String get librarySaveSelectedClipsTooltip =>
      'منتخب کلپس اپنی گیلری میں محفوظ کریں';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count کلپس اپنے ثبوت کے بغیر محفوظ ہوئیں، اس لیے یہ آپ کی کلپس میں واپس نہیں آ سکتیں۔',
      one: '1 کلپ اپنے ثبوت کے بغیر محفوظ ہوئی، اس لیے یہ آپ کی کلپس میں واپس نہیں آ سکتی۔',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => 'تفصیلات';

  @override
  String get libraryGallerySaveWarningTitle => 'ثبوت کے بغیر محفوظ';

  @override
  String get libraryGallerySaveWarningIntro =>
      'آپ کی گیلری سے صرف وہی کلپس واپس آ سکتی ہیں جن کے پاس ثبوت ہو کہ وہ Divine سے بنائی گئی ہیں۔ ان کلپس کی کاپیاں اس ثبوت کے بغیر محفوظ ہوئیں۔';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'ابھی اس کا ثبوت شامل نہیں ہو سکا، شاید اس لیے کہ آپ آف لائن تھے۔ ثبوت والی کاپی محفوظ کرنے کے لیے دوبارہ کوشش کریں۔';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'اسٹاپ موشن کلپس تصاویر سے بنتی ہیں، اور تصاویر ثبوت نہیں رکھ سکتیں۔';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'Divine کا یہ ورژن کلپس میں ثبوت شامل نہیں کر سکتا۔';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'اس کلپ کا کوئی ثبوت نہیں، اور Divine بعد میں اسے شامل نہیں کر سکتا۔';

  @override
  String get libraryGallerySaveWarningSavedWithProof =>
      'ثبوت کے ساتھ محفوظ ہو گئی';

  @override
  String get libraryGallerySaveSigning => 'آپ کی کلپس میں ثبوت شامل ہو رہا ہے…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'کلپ $current از $total محفوظ ہو رہی ہے…',
      one: 'آپ کی کلپ محفوظ ہو رہی ہے…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کلپس حذف ہو گئیں',
      one: '1 کلپ حذف ہو گئی',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => 'واپس کریں';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: '$daysLeft دنوں میں خودکار حذف ہو گا',
      one: 'کل خودکار حذف ہو گا',
      zero: 'آج خودکار حذف ہو گا',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts => 'مسودے لوڈ نہیں ہو سکے';

  @override
  String get libraryCouldNotLoadClips => 'کلپس لوڈ نہیں ہو سکے';

  @override
  String get libraryOpenErrorDescription =>
      'آپ کی لائبریری کھولتے وقت کچھ غلط ہو گیا۔ آپ دوبارہ کوشش کر سکتے ہیں۔';

  @override
  String get libraryNoDraftsYetTitle => 'ابھی کوئی مسودہ نہیں';

  @override
  String get libraryNoDraftsYetSubtitle =>
      'جو ویڈیوز آپ مسودے میں محفوظ کریں گے وہ یہاں نظر آئیں گی';

  @override
  String get libraryNoSavedClipsTitle => 'ابھی تک کوئی کلپ محفوظ نہیں ہے';

  @override
  String get libraryNoSavedClipsSubtitle =>
      'دوسروں کے جو کلپس آپ محفوظ کریں گے وہ یہاں نظر آئیں گے۔';

  @override
  String get libraryNoClipsYetTitle => 'ابھی کوئی کلپ نہیں';

  @override
  String get libraryNoClipsYetSubtitle =>
      'آپ کی ریکارڈ شدہ ویڈیو کلپس یہاں نظر آئیں گی';

  @override
  String get libraryDraftDeletedSnackbar => 'مسودہ حذف ہو گیا';

  @override
  String get libraryDraftDeleteFailedSnackbar => 'مسودہ حذف نہیں ہو سکا';

  @override
  String get libraryDraftDuplicatedSnackbar => 'مسودہ نقل ہو گیا';

  @override
  String get libraryDraftDuplicateFailedSnackbar => 'مسودہ نقل نہیں ہو سکا';

  @override
  String get libraryDraftInProgressBadge => 'جاری ہے';

  @override
  String get libraryDraftActionPost => 'پوسٹ کریں';

  @override
  String get libraryDraftActionEdit => 'ترمیم';

  @override
  String get libraryDraftActionDuplicate => 'نقل کریں';

  @override
  String get libraryDraftActionConvertToClip => 'کلپ میں تبدیل کریں';

  @override
  String get libraryDraftConvertingToClip => 'کلپ میں تبدیل ہو رہا ہے...';

  @override
  String get libraryDraftConvertedToClipSnackbar =>
      'مسودہ کلپ میں تبدیل ہو گیا';

  @override
  String get libraryDraftConvertToClipFailedSnackbar =>
      'مسودہ تبدیل نہیں ہو سکا';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'اس مسودے کا ٹیکسٹ اور اسٹیکرز تیار نہیں ہو سکے۔ اسے ایڈیٹر میں کھولیں، پھر دوبارہ کوشش کریں۔';

  @override
  String get libraryDraftActionShare => 'مسودہ شیئر کریں';

  @override
  String libraryDraftShareConfirm(String name) {
    return 'کیا $name کو قابلِ تدوین مسودہ بھیجنا ہے؟';
  }

  @override
  String get libraryDraftShareNotice =>
      'اصل کلپس اور ترمیم کی سرگزشت بھی شیئر ہوتی ہے۔ وصول کنندہ کٹے ہوئے حصے دیکھ سکتا ہے اور اپنی کاپی میں ترمیم کر کے اسے پوسٹ کر سکتا ہے یا واپس بھیج سکتا ہے۔';

  @override
  String get libraryDraftShareFailed => 'مسودہ بھیجا نہیں جا سکا۔';

  @override
  String get libraryDraftShareTooLarge => 'مسودہ بھیجنے کے لیے بہت بڑا ہے۔';

  @override
  String get dmSharedDraft => 'شیئر کیا گیا مسودہ';

  @override
  String get dmOpenDraft => 'درآمد کریں اور ترمیم کریں';

  @override
  String get dmDraftImportFailed => 'مسودہ درآمد نہیں ہو سکا۔';

  @override
  String get libraryDraftSent => 'مسودہ بھیج دیا گیا';

  @override
  String get libraryDraftActionDelete => 'مسودہ حذف کریں';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title (نقل $number)';
  }

  @override
  String get libraryDeleteDraftTitle => 'مسودہ حذف کریں';

  @override
  String libraryDeleteDraftMessage(String title) {
    return 'کیا آپ واقعی \"$title\" حذف کرنا چاہتے ہیں؟';
  }

  @override
  String get libraryDeleteClipTitle => 'کلپ حذف کریں';

  @override
  String get libraryDeleteClipMessage =>
      'کیا آپ واقعی یہ کلپ حذف کرنا چاہتے ہیں؟';

  @override
  String get libraryDeleteClipTrashNote =>
      'کلپ پہلے ٹریش میں جاتی ہے، اس لیے آپ اسے ابھی بھی بحال کر سکتے ہیں۔';

  @override
  String libraryClipDuration(String seconds) {
    return '${seconds}s';
  }

  @override
  String get libraryRecordVideo => 'ویڈیو ریکارڈ کریں';

  @override
  String videoClipSemanticLabel(String duration) {
    return 'ویڈیو کلپ، $duration سیکنڈ';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'آرکائیو شدہ۔ $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'ابھی آپ کی گیلری میں نہیں۔ $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'آپ کی گیلری میں مواد اسناد کے بغیر۔ $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'اسٹاپ موشن کلپ، $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return 'منتخب، نمبر $position';
  }

  @override
  String get videoClipSemanticValueNotSelected => 'منتخب نہیں';

  @override
  String get videoClipSemanticHintDisabled => 'غیر فعال';

  @override
  String get videoClipSemanticHintSelect => 'منتخب کرنے کے لیے ٹیپ کریں';

  @override
  String get videoClipSemanticHintDeselect => 'انتخاب ختم کرنے کے لیے ٹیپ کریں';

  @override
  String get videoClipSemanticHintPreview => 'پیش منظر کے لیے ٹیپ کریں';

  @override
  String get routerInvalidCreator => 'غلط کریئیٹر';

  @override
  String get routerInvalidHashtagRoute => 'غلط ہیش ٹیگ روٹ';

  @override
  String get categoryGalleryCouldNotLoadVideos => 'ویڈیوز لوڈ نہیں ہو سکیں';

  @override
  String get categoryGalleryNoVideosInCategory => 'اس زمرے میں کوئی ویڈیو نہیں';

  @override
  String get categoryGallerySortOptionsLabel => 'زمرہ ترتیب اختیارات';

  @override
  String get categoryGallerySortHot => 'مقبول';

  @override
  String get categoryGallerySortNew => 'نئی';

  @override
  String get categoryGallerySortClassic => 'کلاسک';

  @override
  String get categoryGallerySortForYou => 'آپ کے لیے';

  @override
  String get categoriesCouldNotLoadCategories => 'زمرے لوڈ نہیں ہو سکے';

  @override
  String get categoriesNoCategoriesAvailable => 'کوئی زمرہ دستیاب نہیں';

  @override
  String get notificationsEmptyTitle => 'ابھی کوئی سرگرمی نہیں';

  @override
  String get notificationsEmptySubtitle =>
      'جب لوگ آپ کے مواد سے تفاعل کریں گے، آپ یہاں دیکھیں گے';

  @override
  String get appsPermissionsTitle => 'انضمام کی اجازتیں';

  @override
  String get appsPermissionsRevoke => 'منسوخ کریں';

  @override
  String get appsPermissionsEmptyTitle => 'کوئی محفوظ انضمام اجازتیں نہیں';

  @override
  String get appsPermissionsEmptySubtitle =>
      'جب آپ رسائی کی منظوری یاد رکھیں گے تو منظور شدہ انضمام یہاں نظر آئیں گے۔';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appName آپ کی منظوری چاہتا ہے';
  }

  @override
  String get nostrAppPermissionDescription =>
      'یہ ایپ Divine کے جانچے ہوئے سینڈ باکس کے ذریعے رسائی مانگ رہی ہے۔';

  @override
  String get nostrAppPermissionOrigin => 'ماخذ';

  @override
  String get nostrAppPermissionMethod => 'طریقہ';

  @override
  String get nostrAppPermissionCapability => 'صلاحیت';

  @override
  String get nostrAppPermissionEventKind => 'ایونٹ قسم';

  @override
  String get nostrAppPermissionAllow => 'اجازت دیں';

  @override
  String get appsDetailDefaultTitle => 'مربوط ایپ';

  @override
  String get appsDetailNotFoundTitle => 'انضمام نہیں ملا';

  @override
  String get appsDetailNotFoundSubtitle =>
      'یہ منظور شدہ انضمام اب Divine میں دستیاب نہیں ہے۔';

  @override
  String get appsDetailHowItWorksTitle => 'یہ کیسے کام کرتا ہے';

  @override
  String get appsDetailHowItWorksBody =>
      'یہ ایک منظور شدہ تھرڈ پارٹی ایپ ہے جو Divine کے اندر چلتی ہے۔ Divine اس انضمام کے لیے صرف جائزہ شدہ صلاحیتیں دیتا ہے، اور اس کے منظور شدہ ماخذات سے باہر نیویگیشن بلاک کرتا ہے۔';

  @override
  String get appsDetailAboutTitle => 'تفصیلات';

  @override
  String get appsDetailPrimaryOriginTitle => 'بنیادی ماخذ';

  @override
  String get appsDetailApprovedOriginsTitle => 'منظور شدہ ماخذات';

  @override
  String get appsDetailCapabilitiesTitle => 'دستیاب صلاحیتیں';

  @override
  String get appsDetailAskBeforeTitle => 'پہلے پوچھیں';

  @override
  String get appsDetailOpenButton => 'انضمام کھولیں';

  @override
  String get appsDetailNoneDeclared => 'ابھی کچھ اعلان نہیں';

  @override
  String get appsDirectoryTitle => 'مربوط ایپس';

  @override
  String get appsDirectoryIntroTitle => 'منظور شدہ تھرڈ پارٹی ایپس';

  @override
  String get appsDirectoryIntroBody =>
      'منظور شدہ تھرڈ پارٹی ایپس جو Divine کے اندر چلتی ہیں';

  @override
  String get appsDirectoryErrorTitle => 'مربوط ایپس لوڈ نہیں ہو سکیں';

  @override
  String get appsDirectoryErrorSubtitle =>
      'منظور شدہ انضمام دوبارہ آزمانے کے لیے کھینچیں۔';

  @override
  String get appsDirectoryEmptyTitle => 'ابھی کوئی منظور شدہ انضمام نہیں';

  @override
  String get appsDirectoryEmptySubtitle =>
      'جیسے جیسے Divine شامل کرے گا، منظور شدہ تھرڈ پارٹی ایپس یہاں نظر آئیں گی۔';

  @override
  String get appsDirectoryRefresh => 'ریفریش';

  @override
  String get appsDirectoryUnsupportedTitle =>
      'مربوط ایپس Divine موبائل میں چلتی ہیں';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      'منظور شدہ انضمام فی الحال صرف موبائل پر دستیاب ہیں۔';

  @override
  String get appsSandboxUnavailableTitle => 'انضمام دستیاب نہیں';

  @override
  String get appsSandboxUnavailableBody =>
      'منظور شدہ انضمام مربوط ایپس ٹیب سے کھولیں تاکہ Divine صحیح رسائی پالیسی لاگو کر سکے۔';

  @override
  String get appsSandboxLoadingTitle => 'انضمام لوڈ ہو رہا ہے';

  @override
  String get appsSandboxLoadingSubtitle =>
      'لانچ سے پہلے منظور شدہ انضمام چیک ہو رہا ہے۔';

  @override
  String get appsSandboxBlockedTitle => 'حفاظت کے لیے بلاک کیا گیا';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'اس انضمام نے اپنے منظور شدہ ماخذ سے باہر جانے کی کوشش کی۔\n\n$uri';
  }

  @override
  String get shareCopiedPostLink => 'پوسٹ کا لنک کلپ بورڈ پر کاپی ہو گیا';

  @override
  String get shareCopiedEventJson => 'Nostr ایونٹ JSON کلپ بورڈ پر کاپی ہو گیا';

  @override
  String get shareCopiedEventId => 'Nostr ایونٹ ID کلپ بورڈ پر کاپی ہو گیا';

  @override
  String get authHeroTaglineAuthentic => 'سچے لمحے۔';

  @override
  String get authHeroTaglineHuman => 'انسانی تخلیقیت۔';

  @override
  String get keyImportFailedToImport =>
      'کلید درآمد یا bunker سے منسلک نہیں ہو سکا';

  @override
  String get keyImportInvalidBunkerUrl => 'bunker URL غلط ہے';

  @override
  String get keyImportInvalidFormat =>
      'فارمیٹ غلط ہے۔ nsec...، hex، ncryptsec1... یا bunker://... استعمال کریں';

  @override
  String get keyImportInvalidNsecFormat =>
      'nsec فارمیٹ غلط ہے۔ 63 حروف کا ہونا چاہیے';

  @override
  String get keyImportKeyFieldLabel => 'نجی کلید یا bunker URL';

  @override
  String get keyImportKeyRequired =>
      'براہ کرم اپنی نجی کلید یا bunker URL درج کریں';

  @override
  String get keyImportPasswordRequired =>
      'براہ کرم اس خفیہ شدہ کلید کا پاس ورڈ درج کریں';

  @override
  String get keyImportSecurityWarningBody =>
      'اپنی نجی کلید کبھی کسی کے ساتھ شیئر نہ کریں۔ یہ کلید آپ کی Nostr شناخت تک مکمل رسائی دیتی ہے۔';

  @override
  String get keyImportSecurityWarningTitle => 'اپنی نجی کلید محفوظ رکھیں!';

  @override
  String get keyImportSubtitle =>
      'اپنی نجی کلید یا bunker URL سے اپنی موجودہ Nostr شناخت درآمد کریں۔';

  @override
  String get keyImportTitle => 'اپنی Nostr شناخت\nدرآمد کریں';

  @override
  String get commentAuthorYouIndicator => 'آپ';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return '$name کا پروفائل دیکھیں';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'تبصرہ حذف کریں';

  @override
  String get commentOptionsEditSemanticLabel => 'تبصرہ میں ترمیم کریں';

  @override
  String get commentOptionsFlagContentLabel => 'مواد فلیگ کریں';

  @override
  String get commentOptionsFlagContentSemanticLabel => 'یہ مواد فلیگ کریں';

  @override
  String get commentOptionsTitle => 'اختیارات';

  @override
  String get commentsEmptyClassicVineMessage =>
      'ہم آرکائیو سے پرانے تبصرے درآمد کرنے پر ابھی کام کر رہے ہیں۔ وہ ابھی تیار نہیں ہیں۔';

  @override
  String get commentsEmptyClassicVineTitle => 'کلاسک Vine';

  @override
  String get commentsInputEditingLabel => 'ترمیم ہو رہی ہے';

  @override
  String get commentsInputSemanticHint => 'تبصرہ شامل کریں';

  @override
  String get commentsInputSemanticHintEdit => 'تبصرہ میں ترمیم کریں';

  @override
  String get commentsInputSemanticHintReply => 'جواب شامل کریں';

  @override
  String get commentsInputSemanticLabel => 'تبصرہ ان پٹ';

  @override
  String get commentsInputSemanticLabelEdit => 'ترمیم ان پٹ';

  @override
  String get commentsInputSemanticLabelReply => 'جواب ان پٹ';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return '$displayName کا پروفائل دیکھیں';
  }

  @override
  String get classicsEmptyDescription => 'کلاسکس آرکائیو لوڈ ہو رہا ہے';

  @override
  String get classicsEmptyTitle => 'کوئی کلاسکس نہیں ملے';

  @override
  String get classicsErrorTitle => 'کلاسکس لوڈ نہیں ہو سکے';

  @override
  String get classicsUnavailableDescription =>
      'کلاسکس صرف Funnelcake ریلے سے منسلک ہونے پر دستیاب ہیں۔';

  @override
  String get classicsUnavailableSettingsHint =>
      'کلاسکس آرکائیو تک رسائی کے لیے ترتیبات میں Funnelcake فعال ریلے پر جائیں۔';

  @override
  String get classicsUnavailableTitle => 'کلاسکس دستیاب نہیں';

  @override
  String get hashtagFeedEmptySubtitle =>
      'اس ہیش ٹیگ کے ساتھ ویڈیو پوسٹ کرنے والے پہلے شخص بنیں!';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return '#$hashtag کے لیے کوئی ویڈیو نہیں ملی';
  }

  @override
  String get hashtagFeedLoadingSubtitle => 'اس میں چند لمحے لگ سکتے ہیں';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return '#$hashtag کے بارے میں ویڈیوز لوڈ ہو رہی ہیں...';
  }

  @override
  String get hashtagInputHint => 'ہیش ٹیگز شامل کریں... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle => 'نئے مواد کے لیے بعد میں دیکھیں';

  @override
  String get newDivinersTabEmptyTitle => 'نئے Diviners میں کوئی ویڈیو نہیں';

  @override
  String get latestVideosTabEmptyTitle => 'تازہ ترین میں کوئی ویڈیو نہیں';

  @override
  String get popularVideosContextTitle => 'مقبول ویڈیوز';

  @override
  String get popularVideosEmptySubtitle => 'نئے مواد کے لیے بعد میں دیکھیں';

  @override
  String get popularVideosEmptyTitle => 'مقبول ویڈیوز میں کوئی ویڈیو نہیں';

  @override
  String get popularVideosErrorTitle => 'مقبول ویڈیوز لوڈ نہیں ہو سکیں';

  @override
  String get popularVideosFeedSourceLabel => 'مقبول فیڈ کا ماخذ';

  @override
  String get trendingHashtagsLoading => 'ہیش ٹیگز لوڈ ہو رہے ہیں...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return '$hashtag ٹیگ شدہ ویڈیوز دیکھیں';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return 'ویڈیو تخلیق کار: $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return 'ویڈیو تفصیل: $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'Divine کا وژن ہے کہ آپ کو حقیقی الگورتھم چوائس ملے۔ ایک بلیک باکس الگورتھم میں قید رہنے کے بجائے، آپ متعدد سفارشی طریقوں میں سے منتخب کر سکیں گے:';

  @override
  String get forYouAlgorithmChoiceChronological =>
      'آپ کے فالو کردہ کریئیٹرز کی زمانی ترتیب والی ٹائم لائن';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'اس سے آپ کی توجہ کا کنٹرول آپ کے پاس ہوتا ہے، پلیٹ فارم کے پاس نہیں۔ آپ کو پتہ ہونا چاہیے کہ آپ کا فیڈ کیسے منتخب ہوتا ہے اور جب چاہیں اسے بدلنے کی طاقت ہونی چاہیے۔';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      'موسیقی، کامیڈی یا فن جیسے موضوعات کے لیے کمیونٹی کے بنائے کسٹم فیڈز';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed =>
      'ذاتی نوعیت کا \"آپ کے لیے\" فیڈ';

  @override
  String get forYouAlgorithmChoiceTitle => 'آپ کا الگورتھم، آپ کی پسند';

  @override
  String get forYouAlgorithmChoiceTrending => 'مقبول اور رجحان والا مواد';

  @override
  String get forYouAlgorithmCommentsDescription =>
      'مضبوط اشارہ — آپ اتنے مصروف تھے کہ جواب دیا';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Divine آپ کے مواد سے تفاعل پر توجہ دیتا ہے تاکہ سمجھ سکے کہ آپ کو کیا پسند ہے۔ جب بھی آپ کوئی ویڈیو دیکھتے ہیں، ردعمل دیتے ہیں، تبصرہ کرتے ہیں یا ریپوسٹ کرتے ہیں، سسٹم نوٹ لے لیتا ہے۔';

  @override
  String get forYouAlgorithmHowItWorksTitle => 'یہ کیسے کام کرتا ہے';

  @override
  String get forYouAlgorithmInteractionsIntro =>
      'مختلف کارروائیاں دلچسپی کی مختلف سطحوں کا اشارہ دیتی ہیں:';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'اگر آپ نے ابھی تک دیکھنے کی تاریخ نہیں بنائی تو ہم فی الحال مقبول اور رجحان والا مواد حالیہ اپلوڈز کے ساتھ مل کر دکھاتے ہیں۔ یہ آپ کو دریافت کے لیے ایک اچھا نقطہ آغاز دیتا ہے۔';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      'جیسے جیسے آپ دیکھتے، پسند کرتے اور مواد سے تفاعل کرتے ہیں، سفارشات بتدریج زیادہ ذاتی ہو جاتی ہیں۔ وقت کے ساتھ، آپ کا \'آپ کے لیے\' فیڈ ایسے کریئیٹرز کی ویڈیوز سامنے لاتا ہے جنہیں آپ شاید کبھی خود نہ ڈھونڈ پاتے۔';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'Divine پر نئے ہیں؟';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      'ہم ایک کھلا سسٹم بنا رہے ہیں جہاں ڈویلپرز اپنے الگورتھم بنا سکتے ہیں، اور آپ منتخب کر سکتے ہیں کہ کون سے استعمال کرنے ہیں — یا مکمل طور پر باہر نکل جائیں۔';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'اوپن سورس اور شفاف';

  @override
  String get forYouAlgorithmReactionsDescription =>
      'درمیانا اشارہ — تعریف دکھانے کا فوری طریقہ';

  @override
  String get forYouAlgorithmReactionsTitle => 'ردعملات';

  @override
  String get forYouAlgorithmRepostsDescription =>
      'سب سے مضبوط اشارہ — اپنے فالوورز کے ساتھ شیئر کرنا ایک طاقتور سفارش ہے';

  @override
  String get forYouAlgorithmSubtitle =>
      'Gorse پر چلتا ہے، ایک اوپن سورس سفارشی انجن';

  @override
  String get forYouAlgorithmTitle => 'Divine الگورتھم';

  @override
  String get forYouAlgorithmViewsDescription =>
      'ہلکا اشارہ — بنیادی دلچسپی دکھاتا ہے';

  @override
  String get forYouEmptyDescription =>
      'ذاتی سفارشات پانے کے لیے کچھ ویڈیوز دیکھیں اور پسند کریں۔';

  @override
  String get forYouEmptyTitle => 'ابھی کوئی سفارش نہیں';

  @override
  String get forYouErrorTitle => 'سفارشات لوڈ نہیں ہو سکیں';

  @override
  String get forYouUnavailableDescription =>
      'ذاتی سفارشات کے لیے Funnelcake سے کنکشن درکار ہے۔';

  @override
  String get forYouUnavailableTitle => '\'آپ کے لیے\' دستیاب نہیں';

  @override
  String get inboxConversationOptionsLabel => 'اختیارات';

  @override
  String get inboxConversationViewProfileButton => 'پروفائل دیکھیں';

  @override
  String get inboxMessageRequestsEmpty => 'کوئی پیغام درخواست نہیں';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'پیغام درخواستیں، $count غیر پڑھی ہوئی',
      one: 'پیغام درخواستیں، $count غیر پڑھی ہوئی',
      zero: 'پیغام درخواستیں',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'پیغام درخواستیں';

  @override
  String get inboxMessagesTab => 'پیغامات';

  @override
  String inboxRequestTileLabel(String displayName) {
    return '$displayName کی پیغام درخواست';
  }

  @override
  String get inboxRequestTileSubtitle => 'پیغام درخواست بھیجی';

  @override
  String get inboxRequestsMarkAllRead => 'تمام درخواستیں پڑھی ہوئی قرار دیں';

  @override
  String get inboxRequestsRemoveAll => 'تمام درخواستیں ہٹائیں';

  @override
  String get messageRequestDeclineAndRemoveButton => 'انکار کر کے ہٹائیں';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return '$displayName کی درخواست مسترد کر دی';
  }

  @override
  String get messageRequestLoadFailed => 'یہ درخواست لوڈ نہیں ہو سکی۔';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    return '$count فالوورز';
  }

  @override
  String messageRequestVideosCount(int countValue, String count) {
    return '$count ویڈیوز';
  }

  @override
  String messageRequestMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count پیغامات',
      one: '1 پیغام',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'پیغامات دیکھیں';

  @override
  String get messageRequestViewProfileButton => 'پروفائل دیکھیں';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayName آپ کو پیغام بھیجنا چاہتا ہے، انہوں نے $messageText بھیجا ہے۔';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'یہ گروپ آپ کو پیغام بھیجنا چاہتا ہے، انہوں نے $messageText بھیجا ہے۔';
  }

  @override
  String get messageRequestGroupMembersHeading => 'اس گروپ میں';

  @override
  String get deleteAccountAccountChanged =>
      'آپ نے اکاؤنٹ تبدیل کر لیا، اس لیے کچھ حذف نہیں ہوا۔ جس اکاؤنٹ کو ہٹانا چاہتے ہیں اس کے لیے حذف کا آپشن دوبارہ کھولیں۔';

  @override
  String get deleteAccountConfirmDeletePrompt => 'تصدیق کے لیے لکھیں:';

  @override
  String get deleteAccountConfirmUsernamePrompt =>
      'تصدیق کے لیے اپنا صارف نام لکھیں:';

  @override
  String get deleteAccountConfirmationHint => 'DELETE لکھیں';

  @override
  String get deleteAccountConfirmationHintUsername => 'اپنا صارف نام لکھیں';

  @override
  String get deleteAccountDeleteAllContentButton => 'تمام مواد حذف کریں';

  @override
  String get accountDeletionRecoveryTitle => 'آپ کا اکاؤنٹ حذف کیا جا رہا ہے';

  @override
  String get accountDeletionRecoveryBody =>
      'ہم آپ کا اکاؤنٹ مکمل حذف نہیں کر سکے۔ آپ کا صارف نام آپ کے لیے محفوظ ہے اور اب بھی بحال کیا جا سکتا ہے۔';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername => 'میرا صارف نام بحال کریں';

  @override
  String get accountDeletionProcessingBody =>
      'آپ کا اکاؤنٹ حذف ہونے میں ایک دن تک لگ سکتا ہے۔ ہمارے مکمل کرنے تک آپ ایپ بند کر سکتے ہیں یا کوئی دوسرا اکاؤنٹ استعمال کر سکتے ہیں۔';

  @override
  String get accountDeletionOverdueBody =>
      'آپ کا اکاؤنٹ حذف ہونے میں توقع سے زیادہ وقت لگ رہا ہے۔ سپورٹ سے رابطہ کریں اور ہم اسے مکمل کر دیں گے۔';

  @override
  String get accountDeletionOtherAccountPending =>
      'اس ڈیوائس پر کسی دوسرے اکاؤنٹ کو حذف کرنے کی کارروائی ابھی جاری ہے۔ اس اکاؤنٹ کو حذف کرنے سے پہلے اس کے مکمل ہونے کا انتظار کریں۔';

  @override
  String get accountDeletionCancellingBody =>
      'ہم آپ کی حذف کی درخواست منسوخ کر رہے ہیں۔ یہ اسکرین چھوڑنے سے پہلے دوبارہ دیکھ لیں۔';

  @override
  String get accountDeletionRecoveryFailed =>
      'ہم ابھی آپ کا صارف نام بحال نہیں کر سکے۔ اپنا کنکشن چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get accountDeletionUsernameRestored =>
      'آپ کا صارف نام بحال ہو گیا۔ آپ کا اکاؤنٹ حذف نہیں ہوا۔';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      'ہم آپ کے حذف کی صورتحال چیک نہیں کر سکے۔ اپنا کنکشن چیک کریں اور دوبارہ کوشش کریں۔';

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
      'اکاؤنٹ حذف کرنے کی سہولت ابھی دستیاب نہیں ہے۔ کچھ بھی حذف نہیں ہوا۔';

  @override
  String get deleteAccountDeletionIncomplete =>
      'ہم آپ کا اکاؤنٹ مکمل حذف نہیں کر سکے۔ دوبارہ کوشش کریں۔';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ آخری تصدیق';

  @override
  String get deleteAccountKeyDeletionWarning =>
      'حذف کی درخواستیں بھیج دی گئیں، لیکن ممکن ہے آپ کی کلیدیں اس ڈیوائس سے مکمل نہ ہٹائی گئی ہوں۔ دوبارہ کوشش کے لیے ترتیبات → Nostr کلیدیں → کلیدیں ہٹائیں پر جائیں۔';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      'حذف کی درخواستیں بھیج دی گئیں اور آپ سائن آؤٹ ہو گئے، لیکن کچھ مقامی ڈیٹا اس ڈیوائس سے نہیں ہٹایا جا سکا۔';

  @override
  String get deleteAccountPreparingDeletion => 'حذف کی تیاری ہو رہی ہے...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total ایونٹس';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'یہ اس ڈیوائس سے اس اکاؤنٹ کا مقامی لاگ اِن ہٹا دیتا ہے۔ یہ آپ کا Divine اکاؤنٹ یا Nostr شناخت حذف نہیں کرے گا۔\n\nآپ کے مسودے اور کلپس اس ڈیوائس پر اس اکاؤنٹ کے لیے محفوظ رہیں گے۔ اگر یہ آپ کا آخری مقامی اکاؤنٹ ہے تو آپ لاگ ان اسکرین پر واپس جائیں گے۔';

  @override
  String get deleteAccountRemoveKeysConfirm => 'ڈیوائس سے ہٹائیں';

  @override
  String get deleteAccountRemoveKeysTitle =>
      'اس اکاؤنٹ کو اس ڈیوائس سے ہٹائیں؟';

  @override
  String get deleteAccountReauthRequired =>
      'اپنا اکاؤنٹ حذف کرنے کے لیے دوبارہ سائن ان کریں۔ ابھی کچھ حذف نہیں ہوا۔';

  @override
  String get deleteAccountServerDeletionFailed =>
      'آپ کی پوسٹس کے لیے حذف کی درخواستیں بھیج دی گئیں، لیکن ہم آپ کا اکاؤنٹ مکمل حذف نہیں کر سکے۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get deleteAccountSuccess =>
      'آپ کا Divine اکاؤنٹ حذف کر دیا گیا ہے۔ آپ کی Nostr پوسٹس کے لیے حذف کرنے کی درخواستیں بھیج دی گئی ہیں، لیکن کچھ ریلے، کلائنٹس یا کیشز ان کی نقول محفوظ رکھ سکتے ہیں۔';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'اکاؤنٹ حذف کی درخواست بھیج دی گئی۔ کچھ موجودہ پوسٹس کی انفرادی حذف کی تصدیق نہیں ہو سکی۔';

  @override
  String get deleteAccountWarningBody =>
      'یہ آپ کے اکاؤنٹ اور مواد کے لیے حذف کی درخواستیں بھیجتا ہے، ممکن ہونے پر آپ کا Divine اکاؤنٹ حذف کرتا ہے، اور اس ڈیوائس پر آپ کو سائن آؤٹ کرتا ہے۔ کچھ ریلے، کلائنٹس اور سرچ انڈیکسز کے پاس کاپیاں رہ سکتی ہیں۔ دیگر سائن اِن ڈیوائسز اس وقت تک فعال رہتی ہیں جب تک آپ وہاں کلیدیں نہ ہٹا دیں۔ اس ڈیوائس پر اس اکاؤنٹ کے لیے محفوظ مسودے اور کلپس حذف ہو جائیں گے۔';

  @override
  String get findPeopleNoContacts =>
      'کوئی رابطہ نہیں ملا۔\nلوگوں کو یہاں دیکھنے کے لیے انہیں فالو کرنا شروع کریں۔';

  @override
  String get geoBlockedCityLabel => 'شہر';

  @override
  String get geoBlockedCountryLabel => 'ملک';

  @override
  String get geoBlockedDefaultReason =>
      'مقامی ضوابط کی وجہ سے یہ سروس آپ کے علاقے میں دستیاب نہیں ہے۔';

  @override
  String get geoBlockedLegalNotice =>
      'ہم آپ کے مقامی قوانین اور ضوابط کا احترام کرتے ہیں۔ یہ پابندی آپ کے IP ایڈریس کے مقام پر مبنی ہے۔';

  @override
  String get geoBlockedRegionLabel => 'علاقہ';

  @override
  String get geoBlockedTitle => 'سروس دستیاب نہیں';

  @override
  String get uploadFailureSheetRetryingSnackbar =>
      'اپلوڈ دوبارہ کوشش ہو رہی ہے…';

  @override
  String get uploadFailureSheetSaveToDraftsButton => 'مسودوں میں محفوظ کریں';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar =>
      'مسودوں میں محفوظ ہو گیا';

  @override
  String get uploadFailureSheetTitle => 'اپلوڈ ناکام';

  @override
  String get uploadFailureSheetTryAgainButton => 'دوبارہ کوشش کریں';

  @override
  String get videoEditorAudioImportAudio => 'آڈیو درآمد کریں';

  @override
  String get videoEditorAudioImportFailed => 'آڈیو درآمد ناکام۔';

  @override
  String get publishErrorNotSignedIn =>
      'ویڈیوز شائع کرنے کے لیے براہ کرم سائن ان کریں۔';

  @override
  String get publishErrorNoRetry => 'دوبارہ کوشش کے لیے کوئی اپلوڈ نہیں۔';

  @override
  String get publishErrorNoInternet =>
      'کوئی انٹرنیٹ کنکشن نہیں۔ اپنا Wi-Fi یا موبائل ڈیٹا چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get publishErrorServerUnreachable =>
      'سرور تک رسائی نہیں ہو سکی۔ براہ کرم تھوڑی دیر میں دوبارہ کوشش کریں۔';

  @override
  String get publishErrorTimeout =>
      'اپلوڈ کا وقت ختم ہو گیا۔ مضبوط کنکشن یا چھوٹی ویڈیو آزمائیں۔';

  @override
  String get publishErrorTls =>
      'محفوظ کنکشن ناکام۔ اپنا نیٹ ورک چیک کریں — عوامی Wi-Fi اپلوڈز بلاک کر سکتا ہے۔';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'میڈیا سرور ($serverName) دستیاب نہیں ہے۔ آپ اپنی ترتیبات میں کوئی اور منتخب کر سکتے ہیں۔';
  }

  @override
  String get publishErrorFileTooLarge =>
      'ویڈیو فائل سرور کے لیے بہت بڑی ہے۔ اسے چھوٹا کریں یا کوالٹی کم کر کے دیکھیں۔';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'میڈیا سرور ($serverName) میں اندرونی خرابی آئی۔ آپ اپنی ترتیبات میں کوئی اور منتخب کر سکتے ہیں۔';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'میڈیا سرور ($serverName) عارضی طور پر بند ہے۔ تھوڑی دیر میں دوبارہ کوشش کریں یا اپنی ترتیبات میں کوئی اور منتخب کریں۔';
  }

  @override
  String get publishErrorForbidden =>
      'آپ کو اس سرور پر اپلوڈ کرنے کی اجازت نہیں ہے۔';

  @override
  String get publishErrorFileNotFound =>
      'ویڈیو فائل نہیں مل سکی۔ ممکن ہے حذف ہو گئی ہو۔ دوبارہ ریکارڈ کر کے کوشش کریں۔';

  @override
  String get publishErrorLowStorage =>
      'آپ کی ڈیوائس میں جگہ کافی نہیں۔ کچھ جگہ خالی کر کے دوبارہ کوشش کریں۔';

  @override
  String get publishErrorThumbnailFailed =>
      'ویڈیو اپلوڈ ہو گئی، لیکن تھمب نیل تیار نہیں ہو سکا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get publishErrorNostrPublishFailed =>
      'ویڈیو اپلوڈ ہو گئی لیکن پوسٹ شائع نہیں ہو سکی۔ اپنی ریلے ترتیبات چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      'ویڈیو اپلوڈ ہو گئی لیکن اس کی آڈیو دوبارہ استعمال کے لیے دستیاب نہیں۔ پوسٹ کرنے کے لیے کوئی دوسری آڈیو منتخب کریں۔';

  @override
  String get publishErrorInterrupted =>
      'یہ اپلوڈ رک گیا۔ کیا آپ دوبارہ کوشش کرنا چاہیں گے؟';

  @override
  String get publishErrorAccountChanged =>
      'یہ ویڈیو کسی اور اکاؤنٹ کی ہے۔ اسے پوسٹ کرنے کے لیے اُسی اکاؤنٹ پر واپس جائیں۔';

  @override
  String get publishErrorScheduleRejected =>
      'ریلے اس پوسٹ کو بعد کے لیے محفوظ نہیں رکھ سکا۔ کوئی اور وقت منتخب کریں یا ابھی پوسٹ کریں۔';

  @override
  String get publishErrorGeneric =>
      'کچھ غلط ہو گیا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'یہ قسط پوسٹ ہو گئی ہے لیکن ابھی آپ کی سیریز میں نہیں ہے۔ اسے شامل کرنے کے لیے دوبارہ کوشش کریں۔';

  @override
  String get publishErrorRateLimited =>
      'ابھی بہت زیادہ اپلوڈز ہیں۔ تھوڑا انتظار کر کے دوبارہ کوشش کریں۔';

  @override
  String get publishErrorUploadSessionExpired =>
      'آپ کا اپلوڈ سیشن ختم ہو گیا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get publishErrorPermissionDenied =>
      'Divine کو اپلوڈ کرنے کی اجازت نہیں ہے۔ اپنی ترتیبات میں ایپ اجازتیں چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get publishErrorOutOfMemory =>
      'آپ کی ڈیوائس کی میموری کم ہے۔ کچھ ایپس بند کر کے دوبارہ کوشش کریں۔';

  @override
  String get publishErrorOverlaysUnavailable =>
      'اس مسودے کا ٹیکسٹ اور اسٹیکرز تیار نہیں ہو سکے۔ اسے ایڈیٹر میں کھولیں، پھر دوبارہ پوسٹ کریں۔';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'آپ کا اکاؤنٹ سوال والا اسٹیکر پوسٹ نہیں کر سکتا، کیونکہ اس کے جواب نجی پیغامات کے طور پر آتے ہیں۔ اسے ہٹائیں، پھر دوبارہ پوسٹ کریں۔';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'آپ کا اکاؤنٹ ایونٹ والا اسٹیکر پوسٹ نہیں کر سکتا۔ اسے ہٹائیں، پھر دوبارہ پوسٹ کریں۔';

  @override
  String get publishErrorTooManyDetachedClips =>
      'آپ کی ڈیوائس ایک ساتھ اتنے زیادہ الگ کیے گئے کلپس ایکسپورٹ نہیں کر سکتی۔ کچھ کلپس واپس ٹائم لائن پر رکھیں اور دوبارہ کوشش کریں۔';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'آپ کی ڈیوائس ایک ساتھ اتنے زیادہ الگ کیے گئے کلپس ایکسپورٹ نہیں کر سکتی۔ مسودے کو ایڈیٹر میں کھولیں، کچھ کلپس واپس ٹائم لائن پر رکھیں، پھر دوبارہ پوسٹ کریں۔';

  @override
  String get publishErrorUnknownServer => 'نامعلوم سرور';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'فلٹر: $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return '\"$query\" کے لیے کوئی نتیجہ نہیں ملا';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return '$tag ٹیگ شدہ ویڈیوز دیکھیں';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'آواز: $creatorName کی $soundName۔ آواز کی تفصیلات دیکھنے کے لیے ٹیپ کریں۔';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return '$creatorName کی اصل آواز۔ یہ آواز استعمال کرنے کے لیے ٹیپ کریں۔';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'آواز: $creatorName کی $soundName۔ تفصیلات دیکھنے کے لیے ٹیپ کریں۔';
  }

  @override
  String get soundDetailLoadError =>
      'آواز لوڈ نہیں ہو سکی۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get soundDetailNotFoundMessage => 'یہ آواز نہیں مل سکی';

  @override
  String get soundDetailNotFoundTitle => 'آواز نہیں ملی';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 $count لوپ';
  }

  @override
  String get originalSoundUnavailableBody =>
      'اس ویڈیو کی آڈیو الگ سے دستیاب نہیں ہے۔';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'اصل آواز - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      'اس شخص نے ایک اصل Vine پوسٹ کیا تھا جو Divine کو آرکائیو میں ملا۔ یہ اکاؤنٹ کی تصدیق کا بیج نہیں ہے۔';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => 'پروفائل چیک مارک';

  @override
  String get profileBadgeCheckmarkBody =>
      'Divine یہ چیک مارک ٹیم کے اکاؤنٹس کو دیتا ہے۔ یہ NIP-05، تصدیق شدہ اکاؤنٹ لنکس اور OG Viner اسٹیٹس سے الگ ہے۔';

  @override
  String get unfollowConfirmButton => 'ان فالو کریں';

  @override
  String get videoClipSaveFailed => 'کلپ محفوظ نہیں ہو سکی';

  @override
  String videoClipSaveTo(String destination) {
    return '$destination میں محفوظ کریں';
  }

  @override
  String get videoClipDelete => 'کلپ حذف کریں';

  @override
  String get bugReportSendReport => 'رپورٹ بھیجیں';

  @override
  String get supportSubjectRequiredLabel => 'موضوع *';

  @override
  String get supportPublicSubmissionTitle => 'عوامی GitHub پوسٹ';

  @override
  String get supportPublicSubmissionMessage =>
      'آپ یہاں جو کچھ لکھیں، وہ آپ کے فون کے ماڈل اور ایپ کے ورژن جیسی ڈیوائس کی بنیادی معلومات کے ساتھ GitHub پر پوسٹ کیا جائے گا تاکہ ٹیم ہماری عوامی ریپوزٹریز میں مسائل پر کام کر سکے۔ آپ کا اکاؤنٹ اور ایپ کے تشخیصی لاگز ہماری سپورٹ ٹیم کے پاس نجی رہتے ہیں۔ کوئی بھی ایسی چیز شامل نہ کریں جسے آپ عوامی نہ کرنا چاہیں۔';

  @override
  String get supportRequiredHelper => 'درکار';

  @override
  String get supportFieldLimitReached =>
      'یہ زیادہ سے زیادہ لمبائی ہے۔ اس کے بعد کچھ بھی شامل نہیں کیا گیا۔';

  @override
  String get bugReportSubjectHint => 'مسئلے کا مختصر خلاصہ';

  @override
  String get bugReportDescriptionRequiredLabel => 'کیا ہوا؟ *';

  @override
  String get bugReportDescriptionHint => 'جو مسئلہ آیا اسے بیان کریں';

  @override
  String get bugReportStepsLabel => 'دوبارہ پیدا کرنے کے مراحل';

  @override
  String get bugReportStepsHint =>
      '1. جائیں...\n2. ٹیپ کریں...\n3. خرابی دیکھیں';

  @override
  String get bugReportExpectedBehaviorLabel => 'متوقع برتاؤ';

  @override
  String get bugReportExpectedBehaviorHint => 'اس کے بجائے کیا ہونا چاہیے تھا؟';

  @override
  String get bugReportDiagnosticsNotice =>
      'ڈیوائس کی معلومات اور لاگز خودکار طور پر شامل ہوں گے۔';

  @override
  String get bugReportProfileHoldTip =>
      'شارٹ کٹ: جب نیچے موجود بار دکھائی دے تو کسی بھی اسکرین سے بگ کی رپورٹ کرنے کے لیے اپنی پروفائل تصویر کو دبا کر رکھیں۔';

  @override
  String get bugReportSuccessMessage =>
      'شکریہ! ہمیں آپ کی رپورٹ مل گئی ہے اور ہم اسے Divine کو بہتر بنانے کے لیے استعمال کریں گے۔';

  @override
  String get bugReportAttachImages => 'تصاویر منسلک کریں';

  @override
  String bugReportImagesCount(int count, int max) {
    return '$max میں سے $count تصاویر منتخب';
  }

  @override
  String get bugReportRemoveImage => 'تصویر ہٹائیں';

  @override
  String get bugReportUploadFailed =>
      'ہم منتخب تصویر اپلوڈ نہیں کر سکے۔ دوبارہ کوشش کریں یا اس کے بغیر رپورٹ بھیجیں۔';

  @override
  String get bugReportSendFailed =>
      'بگ رپورٹ نہیں بھیجی جا سکی۔ براہ کرم بعد میں دوبارہ کوشش کریں۔';

  @override
  String get featureRequestSendRequest => 'درخواست بھیجیں';

  @override
  String get featureRequestSubjectHint => 'آپ کے آئیڈیے کا مختصر خلاصہ';

  @override
  String get featureRequestDescriptionRequiredLabel => 'آپ کیا چاہیں گے؟ *';

  @override
  String get featureRequestDescriptionHint =>
      'جو فیچر آپ چاہتے ہیں اسے بیان کریں';

  @override
  String get featureRequestUsefulnessLabel => 'یہ کیسے مفید ہوگا؟';

  @override
  String get featureRequestUsefulnessHint =>
      'بتائیں کہ یہ فیچر کیا فائدہ دے گا';

  @override
  String get featureRequestWhenLabel => 'آپ یہ کب استعمال کریں گے؟';

  @override
  String get featureRequestWhenHint => 'ان حالات بیان کریں جہاں یہ مدد دے گا';

  @override
  String get featureRequestSuccessMessage =>
      'شکریہ! ہمیں آپ کی فیچر درخواست مل گئی ہے اور ہم اس کا جائزہ لیں گے۔';

  @override
  String get featureRequestSendFailed =>
      'فیچر درخواست نہیں بھیجی جا سکی۔ براہ کرم بعد میں دوبارہ کوشش کریں۔';

  @override
  String get notificationFollowBack => 'فالو بیک کریں';

  @override
  String get followingTitle => 'فالوئنگ';

  @override
  String followingTitleForName(String displayName) {
    return '$displayName کی فالوئنگ';
  }

  @override
  String get followingFailedToLoadList => 'فالوئنگ فہرست لوڈ نہیں ہو سکی';

  @override
  String get followingEmptyTitle => 'ابھی کسی کو فالو نہیں کیا';

  @override
  String get followersTitle => 'فالوورز';

  @override
  String followersTitleForName(String displayName) {
    return '$displayName کے فالوورز';
  }

  @override
  String get followersFailedToLoadList => 'فالوورز فہرست لوڈ نہیں ہو سکی';

  @override
  String get followersEmptyTitle => 'ابھی کوئی فالوور نہیں';

  @override
  String get followersUpdateFollowFailed =>
      'فالو اسٹیٹس اپڈیٹ نہیں ہو سکا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get followersSortSemanticLabel => 'فالوورز ترتیب دیں';

  @override
  String get followingSortSemanticLabel => 'فالوئنگ ترتیب دیں';

  @override
  String get followSortTitle => 'ترتیب بلحاظ';

  @override
  String get followSortSmart => 'ذہین';

  @override
  String get followSortNewest => 'پہلے نئے';

  @override
  String get followSortOldest => 'پہلے پرانے';

  @override
  String get newMessageTitle => 'نیا پیغام';

  @override
  String get newMessageFindPeople => 'لوگ تلاش کریں';

  @override
  String get newMessageNoContacts =>
      'کوئی رابطہ نہیں ملا۔\nلوگوں کو یہاں دیکھنے کے لیے انہیں فالو کریں۔';

  @override
  String get newMessageNoUsersFound => 'کوئی صارف نہیں ملا';

  @override
  String get newMessageNewGroup => 'نیا گروپ';

  @override
  String get newMessageStartChat => 'چیٹ شروع کریں';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'یہی حد ہے: آپ سمیت $count لوگ۔',
      one: 'یہی حد ہے: آپ سمیت $count شخص۔',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'اکاؤنٹ دستیاب نہیں';

  @override
  String get userNotAvailableBody => 'یہ اکاؤنٹ ابھی دستیاب نہیں ہے۔';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings =>
      'ترتیبات محفوظ نہیں ہو سکیں۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get blossomValidServerUrl =>
      'براہ کرم درست سرور URL درج کریں (مثلاً https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'Blossom ترتیبات محفوظ ہو گئیں';

  @override
  String get blossomSaveTooltip => 'محفوظ کریں';

  @override
  String get blossomAboutTitle => 'Blossom کے بارے میں';

  @override
  String get blossomAboutDescription =>
      'Blossom ایک غیر مرکزی میڈیا سٹوریج پروٹوکول ہے جو آپ کو کسی بھی ہم آہنگ سرور پر ویڈیوز اپلوڈ کرنے دیتا ہے۔ ڈیفالٹ طور پر، ویڈیوز Divine کے Blossom سرور پر اپلوڈ ہوتی ہیں۔ اس کے بجائے کسٹم سرور استعمال کرنے کے لیے نیچے والا آپشن فعال کریں۔';

  @override
  String get blossomUseCustomServer => 'کسٹم Blossom سرور استعمال کریں';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      'ویڈیوز آپ کے کسٹم Blossom سرور پر اپلوڈ ہوں گی';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      'آپ کی ویڈیوز فی الحال Divine کے Blossom سرور پر اپلوڈ ہو رہی ہیں';

  @override
  String get blossomCustomServerUrl => 'کسٹم Blossom سرور URL';

  @override
  String get blossomCustomServerHelper =>
      'اپنے کسٹم Blossom سرور کا URL درج کریں';

  @override
  String get blossomPopularServers => 'مقبول Blossom سرورز';

  @override
  String get blossomServerUrlMustUseHttps =>
      'Blossom سرور URL میں https:// ہونا چاہیے';

  @override
  String get blueskyFailedToUpdateCrosspost =>
      'کراس پوسٹ ترتیب اپڈیٹ نہیں ہو سکی';

  @override
  String get blueskySignInRequired =>
      'Bluesky ترتیبات سنبھالنے کے لیے سائن ان کریں';

  @override
  String get blueskyPublishVideos => 'Bluesky پر ویڈیوز شائع کریں';

  @override
  String get blueskyEnabledSubtitle => 'آپ کی ویڈیوز Bluesky پر شائع ہوں گی';

  @override
  String get blueskyDisabledSubtitle =>
      'آپ کی ویڈیوز Bluesky پر شائع نہیں ہوں گی';

  @override
  String get blueskyBackfillDisclosureTitle =>
      'آپ کی پچھلی ویڈیوز بھی پوسٹ ہوں گی';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'جب آپ اسے آن کریں گے تو Divine آپ کی پرانی ویڈیوز Bluesky پر بھیجنا شروع کرے گا، سب سے پرانی پہلے، روزانہ حد میں جلدی کیے بغیر۔';

  @override
  String get blueskyHandle => 'Bluesky ہینڈل';

  @override
  String get blueskyDid => 'Bluesky DID';

  @override
  String get blueskyStatus => 'اسٹیٹس';

  @override
  String get blueskyStatusReady => 'اکاؤنٹ تیار اور دستیاب ہے';

  @override
  String get blueskyStatusPending => 'اکاؤنٹ تیار ہو رہا ہے...';

  @override
  String get blueskyStatusFailed => 'اکاؤنٹ تیار کرنا ناکام';

  @override
  String get blueskyStatusDisabled => 'اکاؤنٹ غیر فعال';

  @override
  String get blueskyStatusNotLinked => 'کوئی Bluesky اکاؤنٹ منسلک نہیں';

  @override
  String get blueskyUsernameRequired =>
      'Bluesky پر شائع کرنے سے پہلے divine.video ہینڈل سیٹ اپ کریں';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'Bluesky اشاعت کے لیے حاصل شدہ username.divine.video ہینڈل درکار ہے۔';

  @override
  String get blueskyUsernameSyncPending =>
      'آپ کا Divine ہینڈل حاصل ہو گیا ہے۔ ہم اسے Bluesky سے جوڑ رہے ہیں — تھوڑی دیر میں دوبارہ کوشش کریں۔';

  @override
  String get blueskyStatusUnavailableRetry =>
      'ہم آپ کا Divine ہینڈل چیک نہیں کر سکے۔ دوبارہ کوشش کریں۔';

  @override
  String get blueskySetUpHandle => 'سیٹ اپ کریں';

  @override
  String get blueskyTemporarilyUnavailable =>
      'Bluesky اشاعت عارضی طور پر دستیاب نہیں ہے۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get searchSomethingWentWrong => 'کچھ غلط ہو گیا';

  @override
  String get searchTryAgain => 'دوبارہ کوشش کریں';

  @override
  String get searchForLists => 'فہرستیں تلاش کریں';

  @override
  String get searchFindCuratedVideoLists => 'منتخب ویڈیو فہرستیں تلاش کریں';

  @override
  String get searchEnterQuery => 'تلاش کی اصطلاح درج کریں';

  @override
  String get searchDiscoverSomethingInteresting => 'کچھ دلچسپ دریافت کریں';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'لوگ';

  @override
  String get searchPeopleLoadingLabel => 'لوگوں کے نتائج لوڈ ہو رہے ہیں';

  @override
  String get searchTagsSectionHeader => 'ٹیگز';

  @override
  String get searchTagsLoadingLabel => 'ٹیگ نتائج لوڈ ہو رہے ہیں';

  @override
  String get searchVideosSectionHeader => 'ویڈیوز';

  @override
  String get searchVideosLoadingLabel => 'ویڈیو نتائج لوڈ ہو رہے ہیں';

  @override
  String get searchVideosSortOptionsLabel => 'ویڈیو نتائج ترتیب دیں';

  @override
  String get searchVideosSortTrending => 'مقبول';

  @override
  String get searchVideosSortLoops => 'سب سے زیادہ لوپ';

  @override
  String get searchVideosSortEngagement => 'سب سے زیادہ مصروفیت';

  @override
  String get searchVideosSortRecent => 'تازہ ترین';

  @override
  String get searchListsSectionHeader => 'فہرستیں';

  @override
  String get searchListsLoadingLabel => 'فہرست نتائج لوڈ ہو رہے ہیں';

  @override
  String get cameraAgeRestriction =>
      'مواد بنانے کے لیے آپ کی عمر 16 سال یا زیادہ ہونی چاہیے';

  @override
  String get keyImportInsecureBunkerRelay =>
      'Bunker ریلے میں wss:// ہونا چاہیے (ws:// صرف localhost کے لیے جائز ہے)';

  @override
  String get timeNow => 'ابھی';

  @override
  String timeShortMinutes(int count) {
    return '$count منٹ';
  }

  @override
  String timeShortHours(int count) {
    return '$count گھنٹہ';
  }

  @override
  String timeShortDays(int count) {
    return '$count دن';
  }

  @override
  String timeShortWeeks(int count) {
    return '$count ہفتہ';
  }

  @override
  String timeShortMonths(int count) {
    return '$count مہینہ';
  }

  @override
  String timeShortYears(int count) {
    return '$count سال';
  }

  @override
  String get timeVerboseNow => 'ابھی';

  @override
  String timeAgo(String time) {
    return '$time پہلے';
  }

  @override
  String get timeToday => 'آج';

  @override
  String get timeYesterday => 'کل';

  @override
  String get timeJustNow => 'ابھی ابھی';

  @override
  String timeMinutesAgo(int count) {
    return '$count منٹ پہلے';
  }

  @override
  String timeHoursAgo(int count) {
    return '$count گھنٹے پہلے';
  }

  @override
  String timeDaysAgo(int count) {
    return '$count دن پہلے';
  }

  @override
  String get draftTimeJustNow => 'ابھی ابھی';

  @override
  String get contentLabelNudity => 'عریانیت';

  @override
  String get contentLabelSexualContent => 'جنسی مواد';

  @override
  String get contentLabelPornography => 'فحش مواد';

  @override
  String get contentLabelGraphicMedia => 'گرافک میڈیا';

  @override
  String get contentLabelViolence => 'تشدد';

  @override
  String get contentLabelSelfHarm => 'خود کو نقصان/خودکشی';

  @override
  String get contentLabelDrugUse => 'منشیات کا استعمال';

  @override
  String get contentLabelAlcohol => 'شراب';

  @override
  String get contentLabelTobacco => 'تمباکو/سگریٹ';

  @override
  String get contentLabelGambling => 'جوا';

  @override
  String get contentLabelProfanity => 'گالم گلوچ';

  @override
  String get contentLabelHateSpeech => 'نفرت انگیز تقریر';

  @override
  String get contentLabelHarassment => 'ہراسانی';

  @override
  String get contentLabelFlashingLights => 'چمکتی روشنیاں';

  @override
  String get contentLabelAiGenerated => 'AI تیار کردہ';

  @override
  String get contentLabelDeepfake => 'ڈیپ فیک';

  @override
  String get contentLabelSpam => 'اسپیم';

  @override
  String get contentLabelScam => 'فراڈ/دھوکہ';

  @override
  String get contentLabelSpoiler => 'اسپوائلر';

  @override
  String get contentLabelMisleading => 'گمراہ کن';

  @override
  String get contentLabelSensitiveContent => 'حساس مواد';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorName نے آپ کی ویڈیو پسند کی';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName نے ایک ایسی ویڈیو پسند کی جس میں آپ ٹیگ ہیں';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorName نے آپ کا تبصرہ پسند کیا';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorName نے آپ کا تبصرہ پسند کیا';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorName نے آپ کی ویڈیو پر تبصرہ کیا';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorName نے آپ کو فالو کرنا شروع کیا';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorName نے آپ کا ذکر کیا';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorName نے آپ کی ویڈیو ریپوسٹ کی';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorName نے نئی ویڈیو پوسٹ کی';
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
      other: 'آپ کی $count وائنز',
      one: 'آپ کی وائن',
    );
    return '$actorName نے $_temp0 کو $listName میں شامل کیا';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorName نے آپ کے تبصرے کا جواب دیا';
  }

  @override
  String get notificationAndConnector => 'اور';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دیگر',
      one: '1 دیگر',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => 'آپ کے لیے ایک نئی اپڈیٹ ہے';

  @override
  String get commentReplyToPrefix => 'جواب:';

  @override
  String get commentsErrorLoadFailed => 'تبصرے لوڈ نہیں ہو سکے';

  @override
  String get commentsErrorNotAuthenticatedComment =>
      'تبصرہ کرنے کے لیے براہ کرم سائن ان کریں';

  @override
  String get commentsErrorPostCommentFailed => 'تبصرہ پوسٹ نہیں ہو سکا';

  @override
  String get commentsErrorPostReplyFailed => 'جواب پوسٹ نہیں ہو سکا';

  @override
  String get commentsErrorEditFailed => 'تبصرہ میں ترمیم نہیں ہو سکی';

  @override
  String get commentsErrorNotAuthenticatedInteract =>
      'تفاعل کے لیے براہ کرم سائن ان کریں';

  @override
  String get commentsErrorVoteFailed => 'تبصرے پر ووٹ نہیں ہو سکا';

  @override
  String get commentsErrorBlockFailed => 'صارف بلاک نہیں ہو سکا';

  @override
  String get commentsErrorDeleteFailed => 'تبصرہ حذف نہیں ہو سکا';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تبصرے',
      one: '$count تبصرہ',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نئے',
      one: '$count نیا',
    );
    return '$_temp0';
  }

  @override
  String get commentsVideoReplyPending => 'پوسٹ ہو رہا ہے…';

  @override
  String get commentsVideoReplyPendingSemanticLabel =>
      'آپ کا ویڈیو جواب پوسٹ ہو رہا ہے';

  @override
  String get commentsSortRecent => 'تازہ ترین';

  @override
  String get commentsSortTop => 'بہترین';

  @override
  String get commentsSortSemanticLabel => 'تبصروں کی ترتیب';

  @override
  String get commentsHiddenToggleSemanticLabel => 'چھپے ہوئے تبصرے دکھائیں';

  @override
  String get commentsHiddenNotice =>
      'کریئیٹر نے یہ تبصرے جان بوجھ کر چھپائے ہیں۔';

  @override
  String get commentsHiddenNoticeOwner =>
      'آپ نے یہ تبصرے Divine میں چھپائے ہیں۔ دوسری ایپس اور سائٹس انہیں اب بھی دکھا سکتی ہیں، اس لیے کوئی بھی نقصان دہ چیز رپورٹ کریں۔';

  @override
  String get commentHiddenReportPrompt =>
      'کیا آپ اس تبصرے کو رپورٹ بھی کرنا چاہتے ہیں؟';

  @override
  String get commentHiddenReportAction => 'رپورٹ کریں';

  @override
  String get commentHiddenByCreator => 'کریئیٹر نے چھپایا';

  @override
  String get commentHiddenByYou => 'آپ نے چھپایا';

  @override
  String get commentOptionsHideLabel => 'تبصرہ چھپائیں';

  @override
  String get commentOptionsHideSemanticLabel =>
      'اپنی ویڈیو پر یہ تبصرہ چھپائیں';

  @override
  String get commentOptionsShowLabel => 'تبصرہ دکھائیں';

  @override
  String get commentOptionsShowSemanticLabel =>
      'اپنی ویڈیو پر یہ تبصرہ دوبارہ دکھائیں';

  @override
  String get commentsErrorModerationFailed =>
      'چھپے ہوئے تبصرے اپ ڈیٹ نہیں ہو سکے۔ دوبارہ کوشش کریں۔';

  @override
  String get commentReply => 'جواب';

  @override
  String get commentReplySemanticLabel => 'تبصرے کا جواب دیں';

  @override
  String get commentUpvoteLabel => 'تبصرے کو اپ ووٹ کریں';

  @override
  String get commentRemoveUpvoteLabel => 'اپ ووٹ ہٹائیں';

  @override
  String get commentDownvoteLabel => 'تبصرے کو ڈاؤن ووٹ کریں';

  @override
  String get commentRemoveDownvoteLabel => 'ڈاؤن ووٹ ہٹائیں';

  @override
  String get commentsInputHint => 'تبصرہ شامل کریں...';

  @override
  String get commentsInputHintEdit => 'تبصرہ میں ترمیم کریں...';

  @override
  String get commentsEmptyTitle => 'ابھی کوئی تبصرہ نہیں';

  @override
  String get commentsEmptySubtitle => 'پارٹی شروع کریں!';

  @override
  String get draftUntitled => 'بلا عنوان';

  @override
  String get contentWarningNone => 'کوئی نہیں';

  @override
  String get textBackgroundNone => 'کوئی نہیں';

  @override
  String get textBackgroundSolid => 'ٹھوس';

  @override
  String get textBackgroundHighlight => 'نمایاں';

  @override
  String get textBackgroundTransparent => 'شفاف';

  @override
  String get textAlignLeft => 'بائیں';

  @override
  String get textAlignRight => 'دائیں';

  @override
  String get textAlignCenter => 'درمیان';

  @override
  String get cameraPermissionWebUnsupportedTitle =>
      'کیمرہ ابھی ویب پر تعاون یافتہ نہیں';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'کیمرہ کیپچر اور ریکارڈنگ ابھی ویب ورژن میں دستیاب نہیں ہیں۔';

  @override
  String get cameraPermissionBackToFeed => 'فیڈ پر واپس';

  @override
  String get cameraCouldNotStart => 'کیمرہ شروع نہیں ہو سکا';

  @override
  String get cameraNotAllowedOnMac =>
      'Divine صرف آپ کے Mac کے کیمرے یا آپ کے iPhone سے ریکارڈ کرتا ہے۔\nاگر آپ کے پاس MacBook ہے تو اس کا ڈھکن کھولیں۔ ورنہ اپنا iPhone قریب لائیں اور دوبارہ کوشش کریں۔';

  @override
  String get cameraUnsupportedPlatform =>
      'اس پلیٹ فارم پر کیمرہ ابھی دستیاب نہیں ہے۔\nآپ پھر بھی ویڈیوز دیکھ سکتے ہیں۔';

  @override
  String get cameraPermissionErrorTitle => 'اجازت کی خرابی';

  @override
  String get cameraPermissionErrorDescription =>
      'اجازتیں چیک کرتے وقت کچھ غلط ہو گیا۔';

  @override
  String get cameraPermissionRetry => 'دوبارہ کوشش کریں';

  @override
  String get cameraPermissionAllowAccessTitle =>
      'کیمرہ اور مائکروفون تک رسائی کی اجازت دیں';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'اس سے آپ ایپ کے اندر ہی ویڈیوز کیپچر اور ایڈٹ کر سکتے ہیں، بس اتنا ہی۔';

  @override
  String get cameraPermissionGoToSettings => 'ترتیبات پر جائیں';

  @override
  String get videoRecorderWhySixSecondsTitle => 'چھ سیکنڈ کیوں؟';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      'چھوٹی کلپس بے ساختگی کی جگہ بناتی ہیں۔ 6 سیکنڈ کا فارمیٹ آپ کو سچے لمحے جوں کے توں قید کرنے میں مدد دیتا ہے۔';

  @override
  String get videoRecorderWhySixSecondsButton => 'سمجھ گیا!';

  @override
  String get videoRecorderUploadTitle => 'اپلوڈ کیوں نہیں؟';

  @override
  String get videoRecorderUploadBody =>
      'Divine پر جو کچھ آپ دیکھتے ہیں وہ انسانوں کا بنایا ہوا ہے: کچا اور اسی لمحے میں پکڑا گیا۔ جن پلیٹ فارمز پر تیار کردہ یا AI بنائی ہوئی اپلوڈز ہوتی ہیں ان کے برعکس، ہم کیمرہ براہ راست تجربے کی اصالت کو ترجیح دیتے ہیں۔';

  @override
  String get videoRecorderUploadBodyDetail =>
      'تخلیق کو ایپ کے اندر رکھ کر، ہم بہتر طور پر ضمانت دے سکتے ہیں کہ مواد اصلی اور غیر ترمیم شدہ ہے۔ ہم اس وقت بیرونی گیلری اپلوڈز نہیں کھول رہے تاکہ اس اصلیت کی حفاظت ہو سکے اور اپنی کمیونٹی کو مصنوعی مواد سے جتنا ممکن ہو پاک رکھ سکیں۔';

  @override
  String get videoRecorderUploadBodyCta =>
      'کچھ اصلی بنانے کے لیے Capture یا Classic پر جائیں۔';

  @override
  String get videoRecorderUploadLearnMore => 'جانیں کہ تصدیق کیسے کام کرتی ہے';

  @override
  String get videoRecorderAutosaveFoundTitle => 'ہمیں جاری کام ملا';

  @override
  String get videoRecorderAutosaveFoundSubtitle =>
      'کیا آپ جہاں چھوڑا تھا وہیں سے جاری رکھنا چاہیں گے؟';

  @override
  String get videoRecorderAutosaveContinueButton => 'ہاں، جاری رکھیں';

  @override
  String get videoRecorderAutosaveDiscardButton => 'نہیں، نئی ویڈیو شروع کریں';

  @override
  String get videoRecorderAutosaveRestoreFailure =>
      'آپ کا مسودہ بحال نہیں ہو سکا';

  @override
  String get videoRecorderStopRecordingTooltip => 'ریکارڈنگ روکیں';

  @override
  String get videoRecorderStartRecordingTooltip => 'ریکارڈنگ شروع کریں';

  @override
  String get videoRecorderRecordingTapToStopLabel =>
      'ریکارڈنگ ہو رہی ہے۔ روکنے کے لیے کہیں بھی ٹیپ کریں';

  @override
  String get videoRecorderTapToStartLabel =>
      'ریکارڈنگ شروع کرنے کے لیے کہیں بھی ٹیپ کریں';

  @override
  String get videoRecorderDeleteLastClipLabel => 'آخری کلپ حذف کریں';

  @override
  String get videoRecorderSwitchCameraLabel => 'کیمرہ بدلیں';

  @override
  String get videoRecorderToggleDualCameraLabel =>
      'دونوں کیمروں سے ریکارڈ کریں';

  @override
  String get videoRecorderDualCameraSwapLabel => 'کیمرے آپس میں بدلیں';

  @override
  String get videoRecorderDualCameraShapeHint =>
      'عمودی اور مربع کے درمیان تبدیل کریں';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return '$zoom× تک زوم کریں';
  }

  @override
  String get videoRecorderToggleGridLabel => 'گرڈ ٹوگل کریں';

  @override
  String get videoRecorderSoundLockedHint =>
      'آپ کے کلپس اس آواز کے ساتھ ہم آہنگ ہیں۔ دوسری آواز چننے کے لیے انہیں حذف کریں۔';

  @override
  String get videoRecorderClipDeletedMessage => 'کلپ ٹریش میں منتقل ہو گئی';

  @override
  String get videoRecorderClipUndoLabel => 'واپس کریں';

  @override
  String get libraryTrashEmptyTitle => 'ٹریش خالی ہے';

  @override
  String get libraryTrashEmptySubtitle =>
      'حذف شدہ کلپس ہمیشہ کے لیے ہٹانے سے پہلے 30 دن یہاں رہتی ہیں۔';

  @override
  String get libraryTrashRestoreLabel => 'بحال کریں';

  @override
  String get libraryTrashDeleteNowLabel => 'ابھی حذف کریں';

  @override
  String get libraryTrashEmptyAllLabel => 'ٹریش خالی کریں';

  @override
  String get libraryTrashDeleteConfirmTitle => 'کلپ ابھی حذف کریں؟';

  @override
  String get libraryTrashDeleteConfirmMessage =>
      'یہ کلپ فوراً ٹریش سے ہٹا دے گا۔';

  @override
  String get libraryTrashEmptyConfirmTitle => 'ٹریش خالی کریں؟';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کلپس',
      one: '1 کلپ',
    );
    return 'یہ $_temp0 فوراً ٹریش سے مستقل طور پر حذف کر دے گا۔';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کلپس بحال ہو گئیں',
      one: 'کلپ بحال ہو گئی',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کلپس مستقل طور پر حذف ہو گئیں',
      one: 'کلپ مستقل طور پر حذف ہو گئی',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => 'ویڈیو ریکارڈر بند کریں';

  @override
  String get videoRecorderContinueToEditorLabel => 'ویڈیو ایڈیٹر پر جائیں';

  @override
  String get videoRecorderCameraPreviewLabel => 'کیمرہ پیش منظر';

  @override
  String get videoRecorderCameraPreviewFocusHint => 'کیمرے کو فوکس کریں';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return '$mode موڈ پر سوئچ کریں';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      'ویڈیو نہیں بن سکی۔ دوبارہ کوشش کریں۔';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count شاٹس باقی',
      one: '1 شاٹ باقی',
      zero: 'کوئی شاٹ باقی نہیں',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'فلیش ٹوگل کریں';

  @override
  String get videoRecorderCycleTimerLabel => 'ٹائمر تبدیل کریں';

  @override
  String get videoRecorderToggleAspectRatioLabel => 'ایسپیکٹ ریشو ٹوگل کریں';

  @override
  String get videoRecorderRailFlashLabel => 'فلیش';

  @override
  String get videoRecorderRailFlipLabel => 'پلٹیں';

  @override
  String get videoRecorderRailAspectRatioLabel => 'ایسپیکٹ ریشو';

  @override
  String get videoRecorderRailTimerLabel => 'ٹائمر';

  @override
  String get videoRecorderRailGhostFrameLabel => 'گھوسٹ فریم';

  @override
  String get videoRecorderGhostFrameOff => 'بند';

  @override
  String get videoRecorderGhostFrameLastTake => 'آخری شاٹ';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      'دیکھیں کہ آپ کا آخری شاٹ کہاں ختم ہوا، اور وہیں سے جاری رکھیں۔';

  @override
  String get videoRecorderGhostFrameLoopStart => 'لوپ کا آغاز';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      'اپنی ویڈیو کا پہلا فریم دیکھیں اور اسی پر ختم کریں تاکہ لوپ بغیر رکاوٹ چلے۔';

  @override
  String get videoRecorderRailDualCameraLabel => 'ڈوئل کیمرہ';

  @override
  String get videoRecorderRailShowOptionsLabel => 'کیمرہ کے اختیارات دکھائیں';

  @override
  String get videoRecorderRailHideOptionsLabel => 'کیمرہ کے اختیارات چھپائیں';

  @override
  String get videoRecorderOpenCameraSettingsLabel => 'کیمرہ کی ترتیبات کھولیں';

  @override
  String get videoRecorderRailCameraSettingsLabel => 'ترتیبات';

  @override
  String get videoRecorderCameraSettingsTitle => 'کیمرہ کی ترتیبات';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => 'ویو فائنڈر';

  @override
  String get videoRecorderCameraSettingsGridLabel => 'گرڈ';

  @override
  String get videoRecorderCameraSettingsGridHint =>
      'تصویر کو تین حصوں میں بانٹنے والی لکیریں دکھاتا ہے';

  @override
  String get videoRecorderCameraSettingsGridThirds => 'تین حصے';

  @override
  String get videoRecorderCameraSettingsGridHalves => 'دو حصے';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      'اسپلٹ اسکرین کے لیے درمیان میں لکیریں دکھاتا ہے';

  @override
  String get videoRecorderCameraSettingsGridQuarters => 'چار حصے';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint =>
      'تصویر کو چار حصوں میں بانٹنے والی لکیریں دکھاتا ہے';

  @override
  String get videoRecorderCameraSettingsGridSquares => 'مربعے';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint =>
      'چھوٹے مربعوں کا باریک گرڈ دکھاتا ہے';

  @override
  String get videoRecorderCameraSettingsLevelLabel => 'لیول';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'ایک لکیر دکھاتا ہے جو کیمرہ سیدھا ہونے پر سبز ہو جاتی ہے';

  @override
  String get videoRecorderCameraSettingsExposureSection => 'ایکسپوژر';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => 'چمک';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel =>
      'ایکسپوژر لاک کریں';

  @override
  String get videoRecorderCameraSettingsExposureLockHint =>
      'ہر کلپ میں چمک ایک جیسی رکھتا ہے';

  @override
  String get videoRecorderCameraSettingsLowLightLabel => 'کم روشنی بوسٹ';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      'اندھیرے مناظر کو روشن کرتا ہے، لیکن وہاں ویڈیو رک رک کر چل سکتی ہے';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => 'سلو موشن';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => 'عام رفتار';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => 'آدھی رفتار';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter => 'چوتھائی رفتار';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth => 'آٹھواں حصہ رفتار';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed، $fps fps پر، آواز کے بغیر';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      'آڈیو شامل ہونے تک دستیاب نہیں';

  @override
  String get videoRecorderCameraSettingsModeAuto => 'خودکار';

  @override
  String get videoRecorderCameraSettingsModeManual => 'دستی';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel => 'دستی ایکسپوژر';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'ISO اور شٹر اسپیڈ خود سیٹ کریں۔ چمک، کم روشنی بوسٹ اور آٹو فلیش بند ہو جاتے ہیں۔';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => 'شٹر اسپیڈ';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return 'ایک سیکنڈ کا 1/$denominator';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'فوکس';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel => 'فوکس لاک کریں';

  @override
  String get videoRecorderCameraSettingsFocusLockHint =>
      'فوکس کو موجودہ فاصلے پر رکھتا ہے';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel => 'دستی فوکس';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'فوکس خود سیٹ کریں۔ گھسیٹتے وقت تیز کنارے سرخ چمکتے ہیں۔';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => 'فاصلہ';

  @override
  String get videoRecorderCameraSettingsFocusNear => 'قریب';

  @override
  String get videoRecorderCameraSettingsFocusFar => 'دور';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection => 'وائٹ بیلنس';

  @override
  String get videoRecorderCameraSettingsLightLabel => 'روشنی';

  @override
  String get videoRecorderWhiteBalanceAuto => 'خودکار';

  @override
  String get videoRecorderWhiteBalanceIncandescent => 'بلب';

  @override
  String get videoRecorderWhiteBalanceFluorescent => 'فلورسنٹ';

  @override
  String get videoRecorderWhiteBalanceDaylight => 'دن کی روشنی';

  @override
  String get videoRecorderWhiteBalanceCloudy => 'ابر آلود';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel =>
      'وائٹ بیلنس لاک کریں';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'ہر کلپ میں رنگ ایک جیسے رکھتا ہے';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      'صرف خودکار کے ساتھ';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'دستی وائٹ بیلنس';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      'رنگ کا درجہ حرارت اور ٹنٹ خود سیٹ کریں۔';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'انداز';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'ویو فائنڈر میں نہیں، ایڈیٹر میں نظر آتا ہے';

  @override
  String get videoRecorderFilterOriginal => 'اصل';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => 'فلٹرز دکھائیں';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      'ریکارڈ بٹن کے پاس سے فلٹر چنیں، یا ویو فائنڈر پر سوائپ کریں';

  @override
  String get videoRecorderNextFilterAction => 'اگلا فلٹر';

  @override
  String get videoRecorderPreviousFilterAction => 'پچھلا فلٹر';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'فلٹر: $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'مائیکروفون';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => 'خودکار';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'کیمرہ مائیک خود چنتا ہے';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'فون کا مائیکروفون';

  @override
  String get videoRecorderMicrophoneWired => 'تار والا';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'بلوٹوتھ';

  @override
  String get videoRecorderMicrophoneBluetoothHint =>
      'بلوٹوتھ، کم معیار میں ریکارڈ کرتا ہے';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'سب ری سیٹ کریں';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'جب آپ کیمرہ پلٹیں یا بند کریں تو ایکسپوژر، فوکس اور وائٹ بیلنس خودکار پر واپس آ جاتے ہیں۔';

  @override
  String get videoRecorderStabilizationLabel => 'استحکام';

  @override
  String get videoRecorderStabilizationModeOff => 'بند';

  @override
  String get videoRecorderStabilizationModeStandard => 'معیاری';

  @override
  String get videoRecorderStabilizationModeCinematic => 'سنیمیٹک';

  @override
  String get videoRecorderStabilizationModeCinematicExtended =>
      'سنیمیٹک توسیعی';

  @override
  String get videoRecorderStabilizationModePreviewOptimized => 'پیش منظر بہتر';

  @override
  String get videoRecorderStabilizationModeLowLatency => 'کم تاخیر';

  @override
  String get videoRecorderStabilizationModeAuto => 'خودکار';

  @override
  String get videoRecorderFlashValueOff => 'بند';

  @override
  String get videoRecorderFlashValueOn => 'چالو';

  @override
  String get videoRecorderFlashValueAuto => 'خودکار';

  @override
  String get videoRecorderTimerValueOff => 'بند';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3 سیکنڈ';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5 سیکنڈ';

  @override
  String get videoRecorderTimerValueTenSeconds => '10 سیکنڈ';

  @override
  String get videoRecorderAspectRatioValueSquare => 'مربع';

  @override
  String get videoRecorderAspectRatioValueVertical => 'عمودی';

  @override
  String get videoRecorderCameraValueFront => 'سامنے والا کیمرہ';

  @override
  String get videoRecorderCameraValueBack => 'پچھلا کیمرہ';

  @override
  String get videoRecorderLibraryEmptyLabel => 'کلپ لائبریری، کوئی کلپ نہیں';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'کلپ لائبریری کھولیں، $clipCount کلپس',
      one: 'کلپ لائبریری کھولیں، 1 کلپ',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'اسٹاپ موشن لائبریری کھولیں، $frameCount فریم',
      one: 'اسٹاپ موشن لائبریری کھولیں، 1 فریم',
      zero: 'اسٹاپ موشن لائبریری کھولیں',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'کیمرہ';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'کیمرہ کھولیں';

  @override
  String get videoEditorLibraryLabel => 'لائبریری';

  @override
  String get videoEditorTextLabel => 'ٹیکسٹ';

  @override
  String get videoEditorDrawLabel => 'ڈرائنگ';

  @override
  String get videoEditorCensorLabel => 'سنسر';

  @override
  String get videoEditorBlurLabel => 'دھندلا';

  @override
  String get videoEditorFilterLabel => 'فلٹر';

  @override
  String get videoEditorTuneLabel => 'ایڈجسٹ';

  @override
  String get videoEditorEffectsLabel => 'ایفیکٹس';

  @override
  String get videoEditorOpenEffectsSemanticLabel => 'ایفیکٹس ایڈیٹر کھولیں';

  @override
  String get videoEditorEffectNone => 'کوئی نہیں';

  @override
  String get videoEditorEffectGlitch => 'گلچ';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => 'پکسلیٹ';

  @override
  String get videoEditorEffectRgbSplit => 'RGB تقسیم';

  @override
  String get videoEditorEffectTvStatic => 'شور';

  @override
  String get videoEditorEffectPixelPulse => 'پکسل پلس';

  @override
  String get videoEditorEffectOldFilm => 'پرانی فلم';

  @override
  String get videoEditorEffectStrobe => 'اسٹروب';

  @override
  String get videoEditorEffectNegativeFlash => 'نیگیٹو فلیش';

  @override
  String get videoEditorEffectVignette => 'وِگنیٹ';

  @override
  String get videoEditorEffectBlockGlitch => 'بلاک گلچ';

  @override
  String get videoEditorEffectFilmGrain => 'فلم گرین';

  @override
  String get videoEditorEffectSignalInterference => 'سگنل میں خلل';

  @override
  String get videoEditorEffectCrt => 'CRT';

  @override
  String get videoEditorEffectShake => 'جھٹکا';

  @override
  String get videoEditorEffectZoomPulse => 'زوم پلس';

  @override
  String get videoEditorEffectMirror => 'آئینہ';

  @override
  String get videoEditorEffectKaleidoscope => 'کیلیڈوسکوپ';

  @override
  String get videoEditorEffectSplitScreen => 'اسپلٹ اسکرین';

  @override
  String get videoEditorEffectWave => 'لہر';

  @override
  String get videoEditorEffectGlow => 'دمک';

  @override
  String get videoEditorEffectEcho => 'گونج';

  @override
  String get videoEditorEffectTimeSplit => 'وقت کی تقسیم';

  @override
  String get videoEditorEffectTimeMirror => 'وقت کا آئینہ';

  @override
  String get videoEditorEffectLenticular => 'بدلتی تصویر والا کارڈ';

  @override
  String get videoEditorEffectLongExposure => 'لانگ ایکسپوژر';

  @override
  String get videoEditorEffectMotionOnly => 'صرف حرکت';

  @override
  String get videoEditorEffectStutter => 'اٹکاؤ';

  @override
  String get videoEditorEffectTimeWarp => 'وقت کا خم';

  @override
  String get videoEditorEffectCloneTrail => 'کلون کا نشان';

  @override
  String get videoEditorEffectTapeRewind => 'ٹیپ ریوائنڈ';

  @override
  String get videoEditorEffectDatamosh => 'ڈیٹاموش';

  @override
  String get videoEditorEffectPixelSort => 'پکسل ترتیب';

  @override
  String get videoEditorEffectDeepFried => 'ڈیپ فرائیڈ';

  @override
  String get videoEditorEffectPixelStretch => 'پکسل کھنچاؤ';

  @override
  String get videoEditorEffectFisheye => 'فش آئی';

  @override
  String get videoEditorEffectPinch => 'سکیڑ';

  @override
  String get videoEditorEffectDrops => 'قطرے';

  @override
  String get videoEditorEffectLightLeak => 'روشنی کا رساؤ';

  @override
  String get videoEditorEffectLightRays => 'روشنی کی کرنیں';

  @override
  String get videoEditorEffectAnamorphic => 'اینامورفک';

  @override
  String get videoEditorEffectPrism => 'منشور';

  @override
  String get videoEditorEffectWindowLight => 'کھڑکی کی روشنی';

  @override
  String get videoEditorEffectSpotlight => 'اسپاٹ لائٹ';

  @override
  String get videoEditorEffectDisco => 'ڈسکو';

  @override
  String get videoEditorEffectLaser => 'لیزر';

  @override
  String get videoEditorEffectLightning => 'بجلی';

  @override
  String get videoEditorEffectLensFlare => 'لینز فلیئر';

  @override
  String get videoEditorEffectPoliceLights => 'پولیس لائٹس';

  @override
  String get videoEditorEffectAurora => 'قطبی روشنی';

  @override
  String get videoEditorEffectFirelight => 'آگ کی روشنی';

  @override
  String get videoEditorEffectBlackLight => 'بلیک لائٹ';

  @override
  String get videoEditorEffectInstantPhoto => 'فوری تصویر';

  @override
  String get videoEditorEffectWebcam => 'ویب کیم 2005';

  @override
  String get videoEditorEffectBrokenScreen => 'ٹوٹی اسکرین';

  @override
  String get videoEditorEffectDigitalRain => 'ڈیجیٹل بارش';

  @override
  String get videoEditorEffectChalkboard => 'تختہ سیاہ';

  @override
  String get videoEditorEffectUnderwater => 'پانی کے اندر';

  @override
  String get videoEditorEffectBlackHole => 'بلیک ہول';

  @override
  String get videoEditorEffectInsectEye => 'کیڑے کی آنکھ';

  @override
  String get videoEditorEffectStarGlint => 'ستارے کی چمک';

  @override
  String get videoEditorEffectTilt3d => '3D جھکاؤ';

  @override
  String get videoEditorEffectFrozenWindow => 'اٹکی ہوئی ونڈو';

  @override
  String get videoEditorEffectPixelDust => 'پکسل کی دھول';

  @override
  String get videoEditorEffectRobotVision => 'روبوٹ کی نظر';

  @override
  String get videoEditorEffectKnitted => 'بُنائی';

  @override
  String get videoEditorEffectLineRelief => 'لکیروں کا ابھار';

  @override
  String get videoEditorEffectFunhouseMirror => 'ٹیڑھا آئینہ';

  @override
  String get videoEditorEffectMirrorLake => 'آئینہ جھیل';

  @override
  String get videoEditorEffectFrost => 'برف کے پھول';

  @override
  String get videoEditorEffectNeonFrame => 'نیون فریم';

  @override
  String get videoEditorEffectPassingCar => 'گزرتی گاڑی';

  @override
  String get videoEditorEffectPhotoRain => 'تصویروں کی بارش';

  @override
  String get videoEditorEffectScratchArt => 'کھرچی ہوئی تصویر';

  @override
  String get videoEditorEffectVinyl => 'گراموفون ریکارڈ';

  @override
  String get videoEditorEffectSandstorm => 'ریت کا طوفان';

  @override
  String get videoEditorEffectSnow => 'برف';

  @override
  String get videoEditorEffectConfetti => 'کنفیٹی';

  @override
  String get videoEditorEffectHearts => 'دل';

  @override
  String get videoEditorEffectSparkles => 'چمک';

  @override
  String get videoEditorEffectRain => 'بارش';

  @override
  String get videoEditorEffectLeaves => 'پتے';

  @override
  String get videoEditorEffectBlossoms => 'پنکھڑیاں';

  @override
  String get videoEditorEffectBubbles => 'بلبلے';

  @override
  String get videoEditorEffectBokeh => 'بوکے';

  @override
  String get videoEditorEffectMusicNotes => 'سُر';

  @override
  String get videoEditorEffectStars => 'ستارے';

  @override
  String get videoEditorEffectFireflies => 'جگنو';

  @override
  String get videoEditorEffectEmbers => 'انگارے';

  @override
  String get videoEditorEffectMoney => 'پیسے';

  @override
  String get videoEditorEffectBalloons => 'غبارے';

  @override
  String get videoEditorEffectEmojiRain => 'ایموجی کی بارش';

  @override
  String get videoEditorEffectFireworks => 'آتش بازی';

  @override
  String get videoEditorEffectFog => 'دھند';

  @override
  String get videoEditorEffectButterflies => 'تتلیاں';

  @override
  String get videoEditorEffectFlames => 'شعلے';

  @override
  String get videoEditorEffectShootingStars => 'ٹوٹتے تارے';

  @override
  String get videoEditorEffectPaperPlanes => 'کاغذی جہاز';

  @override
  String get videoEditorEffectStreamers => 'کاغذی ربن';

  @override
  String get videoEditorEffectDandelions => 'ککروندے کے بیج';

  @override
  String get videoEditorEffectBats => 'چمگادڑیں';

  @override
  String get videoEditorEffectStarFlight => 'ستاروں کی اڑان';

  @override
  String get videoEditorEffectColorPowder => 'رنگین پاؤڈر';

  @override
  String get videoEditorEffectTiltShift => 'ٹلٹ شفٹ';

  @override
  String get videoEditorEffectZoomBlur => 'زوم بلر';

  @override
  String get videoEditorEffectSpinBlur => 'اسپن بلر';

  @override
  String get videoEditorEffectHandheldSway => 'ہینڈہیلڈ کیمرا';

  @override
  String get videoEditorEffectSpeedLines => 'رفتار کی لکیریں';

  @override
  String get videoEditorEffectShockwave => 'جھٹکے کی لہر';

  @override
  String get videoEditorEffectSubwoofer => 'سب ووفر';

  @override
  String get videoEditorEffectHeartbeat => 'دل کی دھڑکن';

  @override
  String get videoEditorEffectSlowZoom => 'آہستہ زوم';

  @override
  String get videoEditorEffectPlasma => 'پلازما';

  @override
  String get videoEditorEffectEnergyWave => 'توانائی کی لہر';

  @override
  String get videoEditorEffectSmokeBurst => 'دھوئیں کا دھماکا';

  @override
  String get videoEditorEffectComic => 'کامک';

  @override
  String get videoEditorEffectSwirl => 'بھنور';

  @override
  String get videoEditorEffectRipple => 'دائروی لہریں';

  @override
  String get videoEditorEffectFlutedGlass => 'دھاری دار شیشہ';

  @override
  String get videoEditorEffectFrostedGlass => 'دھندلا شیشہ';

  @override
  String get videoEditorEffectTunnel => 'سرنگ';

  @override
  String get videoEditorEffectSpiralTunnel => 'چکردار سرنگ';

  @override
  String get videoEditorEffectHeatHaze => 'گرمی کی لہریں';

  @override
  String get videoEditorEffectShatteredGlass => 'ٹوٹا ہوا شیشہ';

  @override
  String get videoEditorEffectTinyPlanet => 'ننھا سیارہ';

  @override
  String get videoEditorEffectEightBit => '8 بٹ';

  @override
  String get videoEditorEffectAnaglyph => 'تھری ڈی عینک';

  @override
  String get videoEditorEffectCamcorder => 'ویڈیو کیمرا';

  @override
  String get videoEditorEffectHandheld => 'ہینڈہیلڈ گیم اسکرین';

  @override
  String get videoEditorEffectFilmBurn => 'جلی ہوئی فلم';

  @override
  String get videoEditorEffectLedWall => 'LED وال';

  @override
  String get videoEditorEffectCctv => 'سی سی ٹی وی کیمرا';

  @override
  String get videoEditorEffectRiso => 'ریسو پرنٹ';

  @override
  String get videoEditorEffectPopArt => 'پاپ آرٹ';

  @override
  String get videoEditorEffectPaperCut => 'کاغذ کی کٹنگ';

  @override
  String get videoEditorEffectCrossStitch => 'کراس اسٹچ';

  @override
  String get videoEditorEffectBricks => 'بلاکس';

  @override
  String get videoEditorEffectWatercolor => 'آبی رنگ';

  @override
  String get videoEditorEffectOilPaint => 'آئل پینٹ';

  @override
  String get videoEditorEffectPencilSketch => 'پنسل اسکیچ';

  @override
  String get videoEditorEffectNeonEdges => 'نیون کنارے';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => 'رنگین شیشہ';

  @override
  String get videoEditorEffectThermal => 'تھرمل';

  @override
  String get videoEditorEffectNightVision => 'نائٹ وژن';

  @override
  String get videoEditorEffectXRay => 'ایکس رے';

  @override
  String get videoEditorEffectHologram => 'ہولوگرام';

  @override
  String get videoEditorEffectEmboss => 'ابھرا نقش';

  @override
  String get videoEditorEffectBlueprint => 'بلیو پرنٹ';

  @override
  String get videoEditorEffectTealOrange => 'ٹیل اور نارنجی';

  @override
  String get videoEditorEffectWarmFilm => 'گرم فلم';

  @override
  String get videoEditorEffectSlideFilm => 'سلائیڈ فلم';

  @override
  String get videoEditorEffectCoolFilm => 'ٹھنڈی فلم';

  @override
  String get videoEditorEffectMatte => 'میٹ';

  @override
  String get videoEditorEffectBleachBypass => 'بلیچ بائی پاس';

  @override
  String get videoEditorEffectCrossProcess => 'کراس پروسیس';

  @override
  String get videoEditorEffectGoldenHour => 'سنہری وقت';

  @override
  String get videoEditorEffectMoonlight => 'چاندنی';

  @override
  String get videoEditorEffectSilver => 'چاندی';

  @override
  String get videoEditorEffectInfrared => 'انفراریڈ';

  @override
  String get videoEditorEffectHorror => 'ہارر';

  @override
  String get videoEditorEffectColorSplash => 'رنگ کی جھلک';

  @override
  String get videoEditorEffectCyberpunk => 'سائبر پنک';

  @override
  String get videoEditorEffectVaporwave => 'ویپر ویو';

  @override
  String get videoEditorEffectRainbowCycle => 'قوس قزح کا چکر';

  @override
  String get videoEditorEffectCategoryRetro => 'ریٹرو';

  @override
  String get videoEditorEffectCategoryArt => 'آرٹ';

  @override
  String get videoEditorEffectCategoryGlitch => 'گلچ';

  @override
  String get videoEditorEffectCategoryDistort => 'بگاڑ';

  @override
  String get videoEditorEffectCategoryLight => 'روشنی';

  @override
  String get videoEditorEffectCategoryMotion => 'حرکت';

  @override
  String get videoEditorEffectCategoryTime => 'وقت';

  @override
  String get videoEditorEffectCategoryParticles => 'ذرات';

  @override
  String get videoEditorEffectCategoryLooks => 'انداز';

  @override
  String get videoEditorEffectCategoryIntro => 'آغاز';

  @override
  String get videoEditorEffectCategoryOutro => 'اختتام';

  @override
  String get videoEditorEffectCategoryFavorites => 'پسندیدہ';

  @override
  String get videoEditorEffectCategoryOnVideo => 'اس ویڈیو میں';

  @override
  String get videoEditorEffectCategoryRecent => 'حالیہ';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return '$effect کو پسندیدہ میں شامل کریں';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return '$effect کو پسندیدہ سے ہٹائیں';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return '$effect پسندیدہ میں شامل ہو گیا';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return '$effect پسندیدہ سے ہٹا دیا گیا';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      'آپ کی پسندیدہ فہرست اپ ڈیٹ نہیں ہو سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get videoEditorEffectShapeFadeColor =>
      'مدھم ہونے کا رنگ، سیاہ سے سفید';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'کنارے کی نرمی';

  @override
  String get videoEditorEffectShapeCinemaBars => 'پٹیوں کی تعداد';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'تہوں کی تعداد';

  @override
  String get videoEditorEffectShapeFocusBlur => 'دھندلاہٹ کی شدت';

  @override
  String get videoEditorEffectShapeTvGlow => 'چمک کا سائز';

  @override
  String get videoEditorEffectShapeCountdownWear => 'فلم کی گھسائی';

  @override
  String get videoEditorEffectShapeGlitchBlocks =>
      'بلاک کی شکل، چوکور سے پٹیوں تک';

  @override
  String get videoEditorEffectShapePixelateSize => 'پکسل کا سائز';

  @override
  String get videoEditorEffectShapeShutterBlades => 'بلیڈوں کی تعداد';

  @override
  String get videoEditorEffectShapeBlindsSlats => 'تختیوں کی تعداد';

  @override
  String get videoEditorEffectShapeInkDrops => 'سیاہی کے قطروں کی تعداد';

  @override
  String get videoEditorEffectShapeZipperTeeth => 'دانتوں کا سائز';

  @override
  String get videoEditorEffectShapeFogDensity => 'دھند کی کثافت';

  @override
  String get videoEditorEffectShapeWipes => 'صفائی کی تعداد';

  @override
  String get videoEditorEffectShapeFlakeSize => 'برف کے گالوں کا سائز';

  @override
  String get videoEditorEffectShapeCoinSize => 'سکے کا سائز';

  @override
  String get videoEditorEffectShapeBalloonSize => 'غباروں کا سائز';

  @override
  String get videoEditorEffectShapeCloudSize => 'بادلوں کا سائز';

  @override
  String get videoEditorEffectShapePetalSize => 'پنکھڑیوں کا سائز';

  @override
  String get videoEditorEffectFadeIn => 'آہستہ ظاہر ہونا';

  @override
  String get videoEditorEffectFadeOut => 'آہستہ غائب ہونا';

  @override
  String get videoEditorEffectCircleOpen => 'دائرہ کھلنا';

  @override
  String get videoEditorEffectCircleClose => 'دائرہ بند ہونا';

  @override
  String get videoEditorEffectCinemaOpen => 'سنیما کھلنا';

  @override
  String get videoEditorEffectCinemaClose => 'سنیما بند ہونا';

  @override
  String get videoEditorEffectCurtainOpen => 'پردہ کھلنا';

  @override
  String get videoEditorEffectCurtainClose => 'پردہ بند ہونا';

  @override
  String get videoEditorEffectFocusIn => 'فوکس میں آنا';

  @override
  String get videoEditorEffectFocusOut => 'فوکس سے باہر';

  @override
  String get videoEditorEffectTvOn => 'ٹی وی آن';

  @override
  String get videoEditorEffectTvOff => 'ٹی وی آف';

  @override
  String get videoEditorEffectCountdown => 'الٹی گنتی';

  @override
  String get videoEditorEffectGlitchIn => 'گلچ اِن';

  @override
  String get videoEditorEffectGlitchOut => 'گلچ آؤٹ';

  @override
  String get videoEditorEffectPixelateIn => 'پکسلیٹ اِن';

  @override
  String get videoEditorEffectPixelateOut => 'پکسلیٹ آؤٹ';

  @override
  String get videoEditorEffectShutterOpen => 'شٹر کھلنا';

  @override
  String get videoEditorEffectShutterClose => 'شٹر بند ہونا';

  @override
  String get videoEditorEffectBlindsOpen => 'بلائنڈز کھلنا';

  @override
  String get videoEditorEffectBlindsClose => 'بلائنڈز بند ہونا';

  @override
  String get videoEditorEffectEyesOpen => 'آنکھیں کھلنا';

  @override
  String get videoEditorEffectEyesClose => 'آنکھیں بند ہونا';

  @override
  String get videoEditorEffectInkIn => 'سیاہی اِن';

  @override
  String get videoEditorEffectInkOut => 'سیاہی آؤٹ';

  @override
  String get videoEditorEffectZipperOpen => 'زِپ کھلنا';

  @override
  String get videoEditorEffectZipperClose => 'زِپ بند ہونا';

  @override
  String get videoEditorEffectBurnIn => 'جل کر آغاز';

  @override
  String get videoEditorEffectBurnOut => 'جل کر اختتام';

  @override
  String get videoEditorEffectFoggyGlass => 'دھندلا شیشہ';

  @override
  String get videoEditorEffectFoggedUp => 'شیشے پر دھند';

  @override
  String get videoEditorEffectSnowWiper => 'برف کا وائپر';

  @override
  String get videoEditorEffectSnowedIn => 'برف سے ڈھکا';

  @override
  String get videoEditorEffectDayNight => 'دن اور رات';

  @override
  String get videoEditorEffectFourSeasons => 'چار موسم';

  @override
  String get videoEditorEffectCube => 'مکعب';

  @override
  String get videoEditorEffectBurningMotion => 'جلتی حرکت';

  @override
  String get videoEditorEffectEmojiMosaic => 'ایموجی موزائیک';

  @override
  String get videoEditorEffectSandDrawing => 'ریت پر تصویر';

  @override
  String get videoEditorEffectSnowCover => 'برف کی چادر';

  @override
  String get videoEditorEffectSparkler => 'پھلجھڑی';

  @override
  String get videoEditorEffectGhosts => 'بھوت';

  @override
  String get videoEditorEffectEndlessZoom => 'لامتناہی زوم';

  @override
  String get videoEditorEffectZoetrope => 'زوئٹروپ';

  @override
  String get videoEditorEffectDoodleNotebook => 'خاکوں کی کاپی';

  @override
  String get videoEditorEffectHeartBokeh => 'دلوں کا بوکے';

  @override
  String get videoEditorEffectConfettiCannon => 'کنفیٹی توپ';

  @override
  String get videoEditorEffectScratchOff => 'کھرچ کر کھولیں';

  @override
  String get videoEditorEffectScratchCard => 'اسکریچ کارڈ';

  @override
  String get videoEditorEffectBalloonsAway => 'اڑتے غبارے';

  @override
  String get videoEditorEffectBalloonWall => 'غباروں کی دیوار';

  @override
  String get videoEditorEffectCloudsPart => 'بادل چھٹنا';

  @override
  String get videoEditorEffectCloudsClose => 'بادل چھانا';

  @override
  String get videoEditorEffectPetalsAway => 'اڑتی پنکھڑیاں';

  @override
  String get videoEditorEffectRosePetals => 'گلاب کی پنکھڑیاں';

  @override
  String get videoEditorFilterCategoryNatural => 'قدرتی';

  @override
  String get videoEditorFilterCategoryVibrant => 'شوخ';

  @override
  String get videoEditorFilterCategoryWarm => 'گرم';

  @override
  String get videoEditorFilterCategoryCool => 'ٹھنڈا';

  @override
  String get videoEditorFilterCategoryVintage => 'ونٹیج';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'سیاہ و سفید';

  @override
  String get videoEditorFilterCategoryTints => 'رنگ';

  @override
  String get videoEditorEffectSearchHint => 'ایفیکٹس تلاش کریں';

  @override
  String get videoEditorEffectSearchNoResults =>
      'کوئی ایفیکٹ نہیں ملا۔ کوئی اور لفظ آزمائیں۔';

  @override
  String get videoEditorFilterSearchHint => 'فلٹرز تلاش کریں';

  @override
  String get videoEditorFilterSearchNoResults =>
      'کوئی فلٹر نہیں ملا۔ کوئی اور لفظ آزمائیں۔';

  @override
  String get videoEditorPickerSearchClose => 'تلاش بند کریں';

  @override
  String get videoEditorFilterSettingsOpen => 'فلٹر کی ترتیبات';

  @override
  String get videoEditorFilterLightTitle => 'روشنی';

  @override
  String get videoEditorFilterLightReset => 'روشنی ری سیٹ کریں';

  @override
  String get videoEditorFilterColorReset => 'رنگ ری سیٹ کریں';

  @override
  String get videoEditorFilterOverlayTitle => 'اوورلے';

  @override
  String get videoEditorFilterOverlayReset => 'اوورلے ری سیٹ کریں';

  @override
  String get videoEditorFilterCastTitle => 'رنگ کی جھلک';

  @override
  String get videoEditorFilterCastReset => 'رنگ کی جھلک ری سیٹ کریں';

  @override
  String get videoEditorFilterBalanceTitle => 'رنگوں کا توازن';

  @override
  String get videoEditorFilterBalanceReset => 'رنگوں کا توازن ری سیٹ کریں';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => 'تعداد';

  @override
  String get videoEditorDropsSizeLabel => 'سائز';

  @override
  String get videoEditorDropsSpeedLabel => 'رفتار';

  @override
  String get videoEditorDropsFrostLabel => 'دھندلا شیشہ';

  @override
  String get videoEditorDropsFringesLabel => 'رنگین کنارے';

  @override
  String get videoEditorDropsShuffle => 'ملائیں';

  @override
  String get videoEditorEffectsTimeReplaced =>
      'ایک وقت میں صرف ایک وقت والا ایفیکٹ یا ڈیٹاموش۔ دو ایک ساتھ ایکسپورٹ کے بعد مختلف دکھائی دیں گے، اس لیے ہم نے یہاں دوسرے کو بدل دیا۔';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      'ایک وقت میں صرف ایک وقت والا ایفیکٹ یا ڈیٹاموش۔ دو ایک ساتھ ایکسپورٹ کے بعد مختلف دکھائی دیں گے۔';

  @override
  String get videoEditorEffectsOnBeat => 'بیٹ کے ساتھ';

  @override
  String get videoEditorEffectsOnBeatFinding => 'بیٹ تلاش ہو رہی ہے…';

  @override
  String get videoEditorEffectsOnBeatNoBeat =>
      'اس آواز میں کوئی باقاعدہ بیٹ نہیں';

  @override
  String get videoEditorEffectsOnBeatNoSound =>
      'موسیقی شامل کریں یا کسی کلپ کی آواز آن کریں';

  @override
  String get videoEditorEffectsFollowSound => 'آواز کے ساتھ چلیں';

  @override
  String get videoEditorEffectsFollowSoundOff => 'بند';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'سب';

  @override
  String get videoEditorEffectsFollowSoundBass => 'بیس';

  @override
  String get videoEditorEffectsFollowSoundMids => 'درمیانی';

  @override
  String get videoEditorEffectsFollowSoundHighs => 'اونچی';

  @override
  String get videoEditorEffectsFollowSoundListening => 'آواز سنی جا رہی ہے…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'آواز پڑھی نہیں جا سکی، اس لیے ایفیکٹ یکساں رہے گا';

  @override
  String get videoEditorEffectSettingsOpen => 'ایفیکٹ کی ترتیبات';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return 'ترتیبات: $effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds سیکنڈ';
  }

  @override
  String get videoEditorEffectHitDuration => 'دورانیہ';

  @override
  String get videoEditorEffectHitRepeat => 'دہرائیں';

  @override
  String get videoEditorEffectHitOnce =>
      'ایک بار، جہاں ٹائم لائن پر ایفیکٹ شروع ہوتا ہے';

  @override
  String get videoEditorEffectHitInterval => 'وقفہ';

  @override
  String get videoEditorEffectLookTitle => 'ظاہری شکل';

  @override
  String get videoEditorEffectHitHorizontal => 'افقی جگہ';

  @override
  String get videoEditorEffectHitVertical => 'عمودی جگہ';

  @override
  String get videoEditorEffectHitReach => 'پہنچ';

  @override
  String get videoEditorEffectHitShake => 'جھٹکا';

  @override
  String get videoEditorEffectHitPunch => 'زوم کا دھکا';

  @override
  String get videoEditorEffectLookReset => 'ظاہری شکل ری سیٹ کریں';

  @override
  String get videoEditorEffectTimingTitle => 'وقت بندی';

  @override
  String get videoEditorEffectTimingReset => 'وقت بندی ری سیٹ کریں';

  @override
  String get videoEditorEffectMotionTitle => 'حرکت';

  @override
  String get videoEditorEffectMotionReset => 'حرکت ری سیٹ کریں';

  @override
  String get videoEditorEffectSettingFocus => 'فوکس';

  @override
  String get videoEditorEffectSettingWidth => 'چوڑائی';

  @override
  String get videoEditorEffectSettingDirection => 'سمت';

  @override
  String get videoEditorEffectSettingHorizontal => 'افقی';

  @override
  String get videoEditorEffectSettingVertical => 'عمودی';

  @override
  String get videoEditorEffectSettingClockwise => 'گھڑی کی سمت';

  @override
  String get videoEditorEffectSettingAnticlockwise => 'گھڑی کی الٹی سمت';

  @override
  String get videoEditorEffectSettingZoomIn => 'زوم اِن';

  @override
  String get videoEditorEffectSettingZoomOut => 'زوم آؤٹ';

  @override
  String get videoEditorEffectSettingSpacing => 'فاصلہ';

  @override
  String get videoEditorEffectSettingAngle => 'زاویہ';

  @override
  String get videoEditorEffectSettingHue => 'رنگت';

  @override
  String get videoEditorEffectSettingLength => 'لمبائی';

  @override
  String get videoEditorEffectSettingSensitivity => 'حساسیت';

  @override
  String get videoEditorEffectSettingPosition => 'مقام';

  @override
  String get videoEditorEffectSettingWind => 'ہوا';

  @override
  String get videoEditorEffectSettingDotSize => 'نقطوں کا سائز';

  @override
  String get videoEditorEffectSettingOutline => 'خاکہ';

  @override
  String get videoEditorEffectSettingDepth => 'گہرائی';

  @override
  String get videoEditorEffectSettingLevels => 'درجے';

  @override
  String get videoEditorEffectSettingPixelSize => 'پکسل کا سائز';

  @override
  String get videoEditorEffectSettingOffset => 'کھسکاؤ';

  @override
  String get videoEditorEffectSettingBrushSize => 'برش کا سائز';

  @override
  String get videoEditorEffectSettingDensity => 'کثافت';

  @override
  String get videoEditorEffectSettingGrain => 'دانے';

  @override
  String get videoEditorEffectSettingGrid => 'گرڈ';

  @override
  String get videoEditorEffectSettingLayers => 'تہیں';

  @override
  String get videoEditorEffectSettingShadow => 'سایہ';

  @override
  String get videoEditorEffectSettingFirstInk => 'پہلی سیاہی';

  @override
  String get videoEditorEffectSettingSecondInk => 'دوسری سیاہی';

  @override
  String get videoEditorEffectSettingLeftLight => 'بائیں روشنی';

  @override
  String get videoEditorEffectSettingRightLight => 'دائیں روشنی';

  @override
  String get videoEditorEffectSettingColors => 'رنگ';

  @override
  String get videoEditorEffectSettingOriginalColors => 'اصل';

  @override
  String get videoEditorEffectSettingSingleColor => 'ایک رنگ';

  @override
  String get videoEditorEffectSettingDelay => 'تاخیر';

  @override
  String get videoEditorEffectSettingDown => 'نیچے';

  @override
  String get videoEditorEffectSettingUp => 'اوپر';

  @override
  String get videoEditorEffectSettingRight => 'دائیں';

  @override
  String get videoEditorEffectSettingLeft => 'بائیں';

  @override
  String get videoEditorEffectSettingFrequency => 'تعدد';

  @override
  String get videoEditorEffectSettingDistance => 'فاصلہ';

  @override
  String get videoEditorEffectSettingScanlines => 'اسکین لائنز';

  @override
  String get videoEditorEffectSettingGrainSize => 'دانوں کا سائز';

  @override
  String get videoEditorEffectSettingSepia => 'سیپیا';

  @override
  String get videoEditorEffectSettingFlicker => 'جھلملاہٹ';

  @override
  String get videoEditorEffectSettingGlow => 'دمک';

  @override
  String get videoEditorEffectSettingVignette => 'وگنیٹ';

  @override
  String get videoEditorEffectSettingTempo => 'رفتار';

  @override
  String get videoEditorEffectSettingWavelength => 'لہر کی لمبائی';

  @override
  String get videoEditorEffectSettingRecLight => 'جھپکتا REC';

  @override
  String get videoEditorEffectSettingDateStamp => 'تاریخ کی مہر';

  @override
  String get videoEditorEffectSettingDate => 'تاریخ';

  @override
  String get videoEditorEffectSettingDateFormat => 'فارمیٹ';

  @override
  String get videoEditorEffectSettingTime => 'وقت';

  @override
  String get videoEditorEffectSettingLightShade => 'ہلکا رنگ';

  @override
  String get videoEditorEffectSettingDarkShade => 'گہرا رنگ';

  @override
  String get videoEditorEffectSettingRange => 'حد';

  @override
  String get videoEditorEffectSettingSoftness => 'نرمی';

  @override
  String get videoEditorEffectSettingShape => 'شکل';

  @override
  String get videoEditorEffectSettingLoop => 'لامحدود';

  @override
  String get videoEditorEffectSettingEmoji => 'ایموجی';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'مزید ایموجی';

  @override
  String get videoEditorEffectSettingRoll => 'جھکاؤ';

  @override
  String get videoEditorEffectSettingStrength => 'شدت';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect بیٹ کے ساتھ';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel => 'ایڈجسٹمنٹ ایڈیٹر کھولیں';

  @override
  String get videoEditorTuneBrightness => 'چمک';

  @override
  String get videoEditorTuneContrast => 'کنٹراسٹ';

  @override
  String get videoEditorTuneSaturation => 'سیچوریشن';

  @override
  String get videoEditorTuneExposure => 'ایکسپوژر';

  @override
  String get videoEditorTuneHue => 'رنگت';

  @override
  String get videoEditorTuneTemperature => 'درجہ حرارت';

  @override
  String get videoEditorTuneTint => 'ٹنٹ';

  @override
  String get videoEditorTuneFade => 'فیڈ';

  @override
  String get videoEditorTuneHighlights => 'ہائی لائٹس';

  @override
  String get videoEditorTuneShadows => 'سائے';

  @override
  String get videoEditorTuneVibrance => 'وائبرنس';

  @override
  String get videoEditorTuneSharpen => 'شارپنس';

  @override
  String get videoEditorTuneColor => 'رنگ';

  @override
  String get videoEditorTuneCurve => 'منحنی';

  @override
  String get videoEditorTuneLightness => 'ہلکا پن';

  @override
  String get videoEditorTuneColorRed => 'سرخ';

  @override
  String get videoEditorTuneColorOrange => 'نارنجی';

  @override
  String get videoEditorTuneColorYellow => 'پیلا';

  @override
  String get videoEditorTuneColorGreen => 'سبز';

  @override
  String get videoEditorTuneColorAqua => 'فیروزی';

  @override
  String get videoEditorTuneColorBlue => 'نیلا';

  @override
  String get videoEditorTuneColorPurple => 'جامنی';

  @override
  String get videoEditorTuneColorMagenta => 'میجنٹا';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => 'سیاہ حصے';

  @override
  String get videoEditorTuneCurveMidtones => 'درمیانی ٹونز';

  @override
  String get videoEditorTuneCurveWhites => 'سفید حصے';

  @override
  String get videoEditorTuneChanged => 'تبدیل شدہ';

  @override
  String get videoEditorAudioLabel => 'آڈیو';

  @override
  String get videoEditorAddTitle => 'شامل کریں';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'لائبریری کھولیں';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'آڈیو ایڈیٹر کھولیں';

  @override
  String get videoEditorCaptionsLabel => 'کیپشن';

  @override
  String get videoEditorOpenCaptionsSemanticLabel => 'کیپشن ایڈیٹر کھولیں';

  @override
  String get videoEditorCaptionsStyleTab => 'اسٹائل';

  @override
  String get videoEditorCaptionsCcOnly => 'صرف CC';

  @override
  String get videoEditorCaptionsCcOnlyHint =>
      'ناظرین کیپشن آن اور آف کر سکتے ہیں۔';

  @override
  String get videoEditorCaptionsBurnedInHint =>
      'کیپشن ویڈیو کا حصہ ہیں اور ہمیشہ نظر آتے ہیں۔';

  @override
  String get videoEditorCaptionsCueStart => 'آغاز';

  @override
  String get videoEditorCaptionsCueEnd => 'اختتام';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel => 'ویڈیو میں مقام';

  @override
  String get videoEditorCaptionsPresetCustom => 'کسٹم';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'کسٹم اسٹائل';

  @override
  String get videoEditorCaptionsCustomApply => 'لاگو کریں';

  @override
  String get videoEditorCaptionsCustomFont => 'فانٹ';

  @override
  String get videoEditorCaptionsCustomTextColor => 'ٹیکسٹ کا رنگ';

  @override
  String get videoEditorCaptionsCustomBackground => 'پس منظر';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => 'پس منظر کا رنگ';

  @override
  String get videoEditorCaptionsCustomHighlightColor => 'نمایاں رنگ';

  @override
  String get videoEditorCaptionsCustomAnimation => 'اینیمیشن';

  @override
  String get videoEditorCaptionsAnimationNone => 'کوئی نہیں';

  @override
  String get videoEditorCaptionsAnimationFade => 'فیڈ';

  @override
  String get videoEditorCaptionsAnimationPop => 'پاپ';

  @override
  String get videoEditorCaptionsAnimationSpring => 'اسپرنگ';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'کراؤکی';

  @override
  String get videoEditorCaptionsEditTitle => 'کیپشن';

  @override
  String get videoEditorCaptionsGeneratingTitle => 'آواز سن رہے ہیں…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle =>
      'آپ کی آڈیو کو کیپشن تجاویز میں بدل رہے ہیں۔';

  @override
  String get videoEditorCaptionsReadyAnnouncement => 'کیپشن تیار ہیں';

  @override
  String get videoEditorCaptionsNoSpeechTitle => 'ہمیں کوئی آواز نہیں سنائی دی';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle =>
      'آپ پھر بھی خود کیپشن لکھ سکتے ہیں۔';

  @override
  String get videoEditorCaptionsUnavailableTitle =>
      'اس ڈیوائس پر آواز شناخت دستیاب نہیں ہے';

  @override
  String get videoEditorCaptionsUnavailableSubtitle =>
      'آپ خود کیپشن لکھ سکتے ہیں۔';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle =>
      'آواز شناخت کی اجازت نہیں ہے';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      'اسے ترتیبات میں فعال کریں یا خود کیپشن لکھیں۔';

  @override
  String get videoEditorCaptionsFailedTitle => 'اس بار ٹرانسکرپشن نہیں ہو سکی';

  @override
  String get videoEditorCaptionsFailedSubtitle => 'آپ خود کیپشن لکھ سکتے ہیں۔';

  @override
  String get videoEditorCaptionsStartEmptyButton => 'خود کیپشن لکھوں';

  @override
  String get videoEditorCaptionsAddCue => 'کیپشن شامل کریں';

  @override
  String get videoEditorCaptionsCueTextHint => 'کیپشن متن';

  @override
  String get videoEditorCaptionsDeleteTrack => 'تمام کیپشن ہٹائیں';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle => 'کیپشن ہٹائیں؟';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'تمام کیپشن متن اور ٹائمنگ ختم ہو جائے گی۔';

  @override
  String get videoEditorCaptionsCloseSemanticLabel => 'کیپشن ایڈیٹر بند کریں';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => 'کیپشن کی تصدیق کریں';

  @override
  String get videoEditorCaptionsPresetTitle => 'کیپشن اسٹائل';

  @override
  String get videoEditorCaptionsPresetSaved => 'محفوظ شدہ';

  @override
  String get videoEditorCaptionsSavedStylesTitle => 'محفوظ شدہ اسٹائلز';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent =>
      'موجودہ اسٹائل محفوظ کریں';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'ابھی تک کچھ محفوظ نہیں۔ اپنی پسند کا کسٹم اسٹائل بنائیں، یہاں محفوظ کریں اور اگلی ویڈیو میں وہی لُک دوبارہ استعمال کریں۔';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed =>
      'آپ کے محفوظ شدہ اسٹائلز لوڈ نہیں ہو سکے۔';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'اسٹائل کا نام';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'اسٹائل محفوظ کریں';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => 'محفوظ کریں';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle => 'اسٹائل کا نام بدلیں';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => 'نام بدلیں';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return '\"$name\" حذف کریں؟';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'جو کیپشنز پہلے سے یہ اسٹائل استعمال کر رہے ہیں ان کا لُک برقرار رہے گا۔';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return '$name لاگو کریں';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return '$name کے لیے مزید اختیارات';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return '$name کی ترتیب بدلنے کے لیے گھسیٹیں';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return '\"$name\" کے نام سے محفوظ ہو گیا';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed =>
      'اسٹائل محفوظ نہیں ہو سکا۔';

  @override
  String get videoEditorTitleStylesLabel => 'اسٹائلز';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel =>
      'اس ٹیکسٹ کے لیے محفوظ اسٹائلز';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'ابھی تک کچھ محفوظ نہیں۔ اپنے ٹیکسٹ کو اپنی پسند کا لُک دیں، یہاں محفوظ کریں اور اگلی ویڈیو میں وہی لُک دوبارہ استعمال کریں۔';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'جو ٹیکسٹ پہلے سے یہ اسٹائل استعمال کر رہا ہے اس کا لُک برقرار رہے گا۔';

  @override
  String get videoEditorEffectStylesTitle => 'ایفیکٹ اسٹائلز';

  @override
  String get videoEditorEffectStylesReadyMade => 'تیار';

  @override
  String get videoEditorEffectStyleHomeVideo => 'گھریلو ویڈیو';

  @override
  String get videoEditorEffectStyleSilentMovie => 'خاموش فلم';

  @override
  String get videoEditorEffectStyleDaydream => 'دن کا خواب';

  @override
  String get videoEditorEffectStyleSummerEvening => 'گرمیوں کی شام';

  @override
  String get videoEditorEffectStyleClubNight => 'کلب نائٹ';

  @override
  String get videoEditorEffectStyleNeonRain => 'نیون بارش';

  @override
  String get videoEditorEffectStyleHauntedNight => 'آسیب زدہ رات';

  @override
  String get videoEditorEffectStyleComicAction => 'کامک ایکشن';

  @override
  String get videoEditorEffectStylesSaveCurrent =>
      'اس ویڈیو کے ایفیکٹس محفوظ کریں';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'اسٹائل لگانے سے اس ویڈیو کے ایفیکٹس بدل جاتے ہیں۔ واپس کریں سے آپ انہیں دوبارہ لا سکتے ہیں۔';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'پہلے اس ویڈیو میں کوئی ایفیکٹ شامل کریں، پھر یہاں اس کا لُک محفوظ کریں۔';

  @override
  String get videoEditorEffectStylesEmpty =>
      'ابھی تک کچھ محفوظ نہیں۔ اپنے ایفیکٹس کا مکس یہاں محفوظ کریں اور اگلی ویڈیو کو ایک ٹیپ میں وہی لُک دیں۔';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'جو ویڈیوز پہلے سے یہ اسٹائل استعمال کر رہی ہیں ان کے ایفیکٹس برقرار رہیں گے۔';

  @override
  String get videoEditorCaptionsPresetClassic => 'کلاسک';

  @override
  String get videoEditorCaptionsPresetKaraoke => 'کراؤکی';

  @override
  String get videoEditorCaptionsPresetPop => 'پاپ';

  @override
  String get videoEditorCaptionsPresetZoom => 'زوم';

  @override
  String get videoEditorCaptionsPresetSpring => 'اسپرنگ';

  @override
  String get videoEditorCaptionsPresetMono => 'مونو';

  @override
  String get videoEditorCaptionsPresetHeadline => 'ہیڈلائن';

  @override
  String get videoEditorCaptionsPresetTypewriter => 'ٹائپ رائٹر';

  @override
  String get videoEditorCaptionsPresetMarker => 'مارکر';

  @override
  String get videoEditorCaptionsPresetScript => 'سکرپٹ';

  @override
  String get videoEditorCaptionsPresetRetro => 'ریٹرو';

  @override
  String get videoEditorCaptionsPresetElegant => 'نفیس';

  @override
  String get videoEditorCaptionsPresetBubble => 'بلبلہ';

  @override
  String get videoEditorCaptionsPresetNeon => 'نیون';

  @override
  String get videoEditorCaptionsPresetBold => 'گہرا';

  @override
  String get videoEditorCaptionsPresetDreamy => 'خوابناک';

  @override
  String get videoEditorCaptionsPresetOcean => 'سمندری';

  @override
  String get videoEditorCaptionsPresetSunny => 'دھوپ دار';

  @override
  String get videoEditorCaptionsPresetHandwritten => 'ہاتھ کی لکھائی';

  @override
  String get videoEditorCaptionsPresetSerif => 'سیرف';

  @override
  String get videoEditorCaptionsPresetStamp => 'مہر';

  @override
  String get videoEditorCaptionsPresetOutline => 'آؤٹ لائن';

  @override
  String get videoEditorCaptionsPresetSpotlight => 'اسپاٹ لائٹ';

  @override
  String get videoEditorCaptionsPresetHype => 'ہائپ';

  @override
  String get videoEditorCaptionsPresetMinimal => 'سادہ';

  @override
  String get videoEditorCaptionsPresetHighlighter => 'ہائی لائٹر';

  @override
  String get videoEditorCaptionsPresetGlow => 'چمک';

  @override
  String get videoEditorCaptionsPresetComic => 'کامک';

  @override
  String get videoEditorCaptionsPresetCandy => 'ٹافی';

  @override
  String get videoEditorCaptionsPresetArcade => 'آرکیڈ';

  @override
  String get videoEditorCaptionsPresetCinema => 'سنیما';

  @override
  String get videoEditorCaptionsPresetWordBox => 'لفظ کا ڈبہ';

  @override
  String get videoEditorCaptionsPresetWordPop => 'لفظ پاپ';

  @override
  String get videoEditorCaptionsPresetSingAlong => 'ساتھ گائیں';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'ٹیلی پرامپٹر';

  @override
  String get videoEditorCaptionsPresetOneWord => 'ایک لفظ';

  @override
  String get videoEditorCaptionsPresetTyping => 'ٹائپنگ';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'سنیما پیلا';

  @override
  String get videoEditorCaptionsPresetTerminal => 'ٹرمینل';

  @override
  String get videoEditorOpenTextSemanticLabel => 'ٹیکسٹ ایڈیٹر کھولیں';

  @override
  String get videoEditorOpenDrawSemanticLabel => 'ڈرائنگ ایڈیٹر کھولیں';

  @override
  String get videoEditorOpenBlurSemanticLabel =>
      'ویڈیو کے کسی حصے کو دھندلا یا پکسلیٹ کریں';

  @override
  String get videoEditorOpenFilterSemanticLabel => 'فلٹر ایڈیٹر کھولیں';

  @override
  String get videoEditorOpenStickerSemanticLabel => 'اسٹیکر ایڈیٹر کھولیں';

  @override
  String get videoEditorAudioVisualizerLabel => 'آڈیو ویژولائزر';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      'آواز کے ساتھ حرکت کرنے والا ویژولائزر شامل کریں';

  @override
  String get videoEditorAudioVisualizerColorLabel => 'ویژولائزر کا رنگ';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'پٹیاں';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'آئینہ';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'لہر';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'دائرہ';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'آواز';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'بلاکس';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'بلبلہ';

  @override
  String get videoEditorAudioVisualizerAdd => 'ویژولائزر شامل کریں';

  @override
  String get videoEditorAudioVisualizerDensityLabel => 'کثافت';

  @override
  String get videoEditorAudioVisualizerDensityFewer => 'کم';

  @override
  String get videoEditorAudioVisualizerDensityMore => 'زیادہ';

  @override
  String get videoEditorAudioVisualizerReactionLabel => 'ردِعمل';

  @override
  String get videoEditorAudioVisualizerReactionCalm => 'پُرسکون';

  @override
  String get videoEditorAudioVisualizerReactionLively => 'پُرجوش';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'پٹی کی چوڑائی';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => 'پتلی';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => 'چوڑی';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'نمونہ بیٹ';

  @override
  String get videoEditorSaveDraftTitle => 'اپنا مسودہ محفوظ کریں؟';

  @override
  String get videoEditorSaveDraftSubtitle =>
      'اپنی ترامیم بعد کے لیے رکھیں، یا انہیں چھوڑ کر ایڈیٹر سے نکل جائیں۔';

  @override
  String get videoEditorSaveDraftButton => 'مسودہ محفوظ کریں';

  @override
  String get videoEditorDiscardChangesButton => 'تبدیلیاں چھوڑ دیں';

  @override
  String get videoEditorKeepEditingButton => 'ترمیم جاری رکھیں';

  @override
  String get videoEditorDeleteLayerDropZone => 'لیئر حذف ڈراپ زون';

  @override
  String get videoEditorReleaseToDeleteLayer => 'لیئر حذف کرنے کے لیے چھوڑیں';

  @override
  String get videoEditorDoneLabel => 'ہو گیا';

  @override
  String get videoEditorPlayPauseSemanticLabel => 'ویڈیو چلائیں یا روکیں';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return 'تقسیم کی پوزیشن غلط ہے۔ دونوں کلپس کم از کم ${minDurationMs}ms لمبی ہونی چاہئیں۔';
  }

  @override
  String get videoEditorSaveSelectedClip => 'منتخب کلپ محفوظ کریں';

  @override
  String get videoEditorSaveClip => 'کلپ محفوظ کریں';

  @override
  String get videoEditorClipSavedSuccess => 'کلپ لائبریری میں محفوظ ہو گئی';

  @override
  String get videoEditorClipSaveFailed => 'کلپ محفوظ نہیں ہو سکی';

  @override
  String get videoEditorColorPickerSemanticLabel => 'رنگ چننے والا';

  @override
  String get videoEditorUndoSemanticLabel => 'واپس کریں';

  @override
  String get videoEditorRedoSemanticLabel => 'دوبارہ کریں';

  @override
  String get videoEditorTextColorSemanticLabel => 'ٹیکسٹ کا رنگ';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'ٹیکسٹ سیدھ';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'ٹیکسٹ پس منظر';

  @override
  String get videoEditorTextDontWrap => 'ٹیکسٹ نہ لپیٹیں';

  @override
  String get videoEditorTextWrapAtEdges => 'کناروں پر لپیٹیں';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'متن کا انداز';

  @override
  String get videoEditorTextOutline => 'آؤٹ لائن';

  @override
  String get videoEditorTextOutlineThickness => 'آؤٹ لائن کی موٹائی';

  @override
  String get videoEditorTextOutlineColor => 'آؤٹ لائن کا رنگ';

  @override
  String get videoEditorTextShadow => 'سایہ';

  @override
  String get videoEditorTextShadowStrength => 'سائے کی شدت';

  @override
  String get videoEditorTextShadowColor => 'سائے کا رنگ';

  @override
  String get videoEditorTextLook => 'ایفیکٹ';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'چمک';

  @override
  String get videoEditorTextLookHollow => 'کھوکھلا';

  @override
  String get videoEditorTextLookChrome => 'کروم';

  @override
  String get videoEditorTextLookBreathe => 'سانس';

  @override
  String get videoEditorTextLookEclipse => 'گرہن';

  @override
  String get videoEditorTextLookOnFire => 'شعلوں میں';

  @override
  String get videoEditorTextLookGold => 'سونا';

  @override
  String get videoEditorTextLookFillUp => 'بھراؤ';

  @override
  String get videoEditorTextLookDrip => 'ٹپکتا';

  @override
  String get videoEditorTextLookPixel => 'پکسل';

  @override
  String get videoEditorTextLookJelly => 'جیلی';

  @override
  String get videoEditorTextLookZoomTrail => 'زوم ٹریل';

  @override
  String get videoEditorTextLookSnowedIn => 'برف پوش';

  @override
  String get videoEditorTextLookDancing => 'رقص';

  @override
  String get videoEditorTextLookScramble => 'بے ترتیب';

  @override
  String get videoEditorTextLookLava => 'لاوا';

  @override
  String get videoEditorTextLookCodeRain => 'کوڈ کی بارش';

  @override
  String get videoEditorTextLookSplitFlap => 'پلٹتا بورڈ';

  @override
  String get videoEditorTextLookEarthquake => 'زلزلہ';

  @override
  String get videoEditorTextLookShatter => 'کرچیاں';

  @override
  String get videoEditorTextLookCoinFlip => 'سکہ اچھال';

  @override
  String get videoEditorTextLookDomino => 'ڈومینو';

  @override
  String get videoEditorTextLookOnStrings => 'دھاگوں پر';

  @override
  String get videoEditorTextLookRansomNote => 'اخباری تراشے';

  @override
  String get videoEditorTextLookMagnifier => 'محدب عدسہ';

  @override
  String get videoEditorTextLookLeopard => 'تیندوا';

  @override
  String get videoEditorTextLookDiscoBall => 'ڈسکو بال';

  @override
  String get videoEditorTextLookSprayPaint => 'اسپرے پینٹ';

  @override
  String get videoEditorTextLookSynthwave => 'سنتھ ویو';

  @override
  String get videoEditorTextLookTumble => 'گرتا';

  @override
  String get videoEditorTextLookBlownAway => 'ہوا میں';

  @override
  String get videoEditorTextLookGooglyEyes => 'گھومتی آنکھیں';

  @override
  String get videoEditorTextLookLittleLegs => 'ننھی ٹانگیں';

  @override
  String get videoEditorTextLookRedacted => 'سنسر شدہ';

  @override
  String get videoEditorTextLookClouds => 'بادل';

  @override
  String get videoEditorTextLookWordTiles => 'حروف کی ٹائلیں';

  @override
  String get videoEditorTextLookSparkler => 'پھلجھڑی';

  @override
  String get videoEditorTextLookContourLines => 'کنٹور لائنیں';

  @override
  String get videoEditorTextLookSlotMachine => 'سلاٹ مشین';

  @override
  String get videoEditorTextLookPopcorn => 'پاپ کارن';

  @override
  String get videoEditorTextLookWhirlwind => 'بگولا';

  @override
  String get videoEditorTextLookParachutes => 'پیراشوٹ';

  @override
  String get videoEditorTextLookStrength => 'ایفیکٹ کی شدت';

  @override
  String get videoEditorTextLineHeight => 'لائن کی اونچائی';

  @override
  String get videoEditorTextLetterSpacing => 'حروف کا فاصلہ';

  @override
  String get videoEditorTextBold => 'بولڈ';

  @override
  String get videoEditorTextItalic => 'ترچھا';

  @override
  String get videoEditorTextUnderline => 'زیر خط';

  @override
  String get videoEditorTextStrikethrough => 'درمیان سے لکیر';

  @override
  String get videoEditorTextUppercase => 'تمام بڑے حروف';

  @override
  String get videoEditorTextCurve => 'خم';

  @override
  String get videoEditorTextStyleFormat => 'فارمیٹ';

  @override
  String get videoEditorTextThickness => 'موٹائی';

  @override
  String get videoEditorTextStrength => 'شدت';

  @override
  String get videoEditorTextStyleInUse => 'زیرِ استعمال';

  @override
  String get videoEditorTextFillSolid => 'ایک رنگ';

  @override
  String get videoEditorTextFillGradient => 'گریڈینٹ';

  @override
  String get videoEditorTextGradientPresets => 'تیار شدہ';

  @override
  String get videoEditorTextGradientColors => 'رنگ';

  @override
  String get videoEditorTextGradientAddColor => 'رنگ شامل کریں';

  @override
  String get videoEditorTextGradientRemoveColor => 'آخری رنگ ہٹائیں';

  @override
  String get videoEditorTextGradientSunset => 'غروبِ آفتاب';

  @override
  String get videoEditorTextGradientOcean => 'سمندر';

  @override
  String get videoEditorTextGradientRainbow => 'قوسِ قزح';

  @override
  String get videoEditorTextGradientMint => 'پودینہ';

  @override
  String get videoEditorTextGradientCandy => 'کینڈی';

  @override
  String get videoEditorTextGradientAurora => 'شفقِ قطبی';

  @override
  String get videoEditorTextGradientLeftToRight => 'بائیں سے دائیں';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight =>
      'اوپر بائیں سے نیچے دائیں';

  @override
  String get videoEditorTextGradientTopToBottom => 'اوپر سے نیچے';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft =>
      'اوپر دائیں سے نیچے بائیں';

  @override
  String get videoEditorTextGradientRightToLeft => 'دائیں سے بائیں';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft =>
      'نیچے دائیں سے اوپر بائیں';

  @override
  String get videoEditorTextGradientBottomToTop => 'نیچے سے اوپر';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight =>
      'نیچے بائیں سے اوپر دائیں';

  @override
  String get videoEditorFontSemanticLabel => 'فانٹ';

  @override
  String get videoEditorFontCategorySans => 'سینز سیرف';

  @override
  String get videoEditorFontCategoryHeadline => 'سرخیاں';

  @override
  String get videoEditorFontCategoryScript => 'خطاطی اور ہاتھ کی لکھائی';

  @override
  String get videoEditorFontCategorySerif => 'سیرف';

  @override
  String get videoEditorFontCategoryEffect => 'آؤٹ لائن اور ایفیکٹ';

  @override
  String get videoEditorFontCategoryMono => 'مونو اور ٹیک';

  @override
  String get videoEditorFontCategoryThemed => 'تھیم والے';

  @override
  String get videoEditorFontCategoryOtherScripts => 'دیگر رسم الخط';

  @override
  String get videoEditorStickerCategoryParty => 'پارٹی اور موسیقی';

  @override
  String get videoEditorStickerCategoryHands => 'ہاتھ اور چہرے';

  @override
  String get videoEditorStickerCategoryRetro => 'ریٹرو اور ٹیک';

  @override
  String get videoEditorStickerCategoryTravel => 'کھیل اور سفر';

  @override
  String get videoEditorStickerCategorySigns => 'سائن بورڈز';

  @override
  String get videoEditorStickerCategoryEveryday => 'روزمرہ اور خوبصورتی';

  @override
  String get videoEditorNoStickersFound => 'کوئی اسٹیکر نہیں ملا';

  @override
  String get videoEditorNoStickersAvailable => 'کوئی اسٹیکر دستیاب نہیں';

  @override
  String get videoEditorFailedLoadStickers => 'اسٹیکرز لوڈ نہیں ہو سکے';

  @override
  String get videoEditorVoiceOverLabel => 'وائس اوور';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return 'ریکارڈنگ $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel => 'وائس اوور ریکارڈ کریں';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel => 'ریکارڈنگ شروع کریں';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => 'ریکارڈنگ روکیں';

  @override
  String get videoEditorVoiceOverHint =>
      'ریکارڈ کرنے کے لیے ٹیپ کریں۔ جتنے چاہیں ٹیک شامل کریں۔';

  @override
  String get videoEditorCensorHint => 'جو چھپانا چاہتے ہیں اس پر ڈریگ کریں۔';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ریکارڈنگز',
      one: '1 ریکارڈنگ',
      zero: 'ابھی کوئی ریکارڈنگ نہیں',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => 'آخری ریکارڈنگ حذف کریں';

  @override
  String get videoEditorVoiceOverPermissionTitle =>
      'مائکروفون تک رسائی درکار ہے';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'وائس اوور ریکارڈ کرنے کے لیے مائکروفون تک رسائی کی اجازت دیں۔';

  @override
  String get videoEditorVoiceOverOpenSettings => 'ترتیبات کھولیں';

  @override
  String get videoEditorVoiceOverRecordingStarted => 'ریکارڈنگ شروع ہو گئی';

  @override
  String get videoEditorVoiceOverRecordingSaved => 'ریکارڈنگ محفوظ ہو گئی';

  @override
  String get videoEditorVoiceOverTooLong => 'ریکارڈنگ آپ کی ویڈیو سے لمبی ہے';

  @override
  String get videoEditorPlaySemanticLabel => 'چلائیں';

  @override
  String get videoEditorPauseSemanticLabel => 'روکیں';

  @override
  String get videoEditorVolumeSemanticLabel => 'آواز ایڈجسٹ کریں';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return 'آواز $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust =>
      'ایڈجسٹ کرنے کے لیے سلائیڈ کریں';

  @override
  String get videoEditorDetachLabel => 'الگ کریں';

  @override
  String get videoEditorDetachSemanticLabel =>
      'منتخب کلپ کو ٹائم لائن سے الگ کریں';

  @override
  String get videoEditorDetachTitle => 'کلپ الگ کریں';

  @override
  String get videoEditorDetachDescription =>
      'کلپ کینوس پر چلا جاتا ہے، جہاں آپ اسے کہیں بھی رکھ سکتے ہیں۔ ٹائم لائن پر اس کی جگہ کیا لے گا؟';

  @override
  String get videoEditorDetachReplaceRemove => 'کچھ نہیں';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'خلا بند کریں – اس کے بعد کی ہر چیز پہلے شروع ہو گی۔';

  @override
  String get videoEditorDetachReplaceColor => 'رنگ';

  @override
  String get videoEditorDetachReplaceColorDetail =>
      'کلپ جتنی دیر چلا، اتنی دیر ایک ٹھوس رنگ دکھاتا ہے۔';

  @override
  String get videoEditorDetachReplaceImage => 'تصویر';

  @override
  String get videoEditorDetachReplaceImageDetail =>
      'اس کی جگہ رکھنے کے لیے ایک تصویر لیں۔';

  @override
  String get videoEditorDetachedClipLabel => 'الگ کیا گیا کلپ';

  @override
  String get videoEditorDetachProgressLabel => 'آپ کی کلپ الگ کی جا رہی ہے…';

  @override
  String get videoEditorDetachFailed =>
      'وہ کلپ الگ نہیں ہو سکا۔ آپ کی ٹائم لائن ویسی ہی ہے۔';

  @override
  String get videoEditorFreezeFrameLabel => 'فریز کریں';

  @override
  String get videoEditorFreezeFrameSemanticLabel =>
      'پلے ہیڈ کے نیچے والا فریم فریز کریں';

  @override
  String get videoEditorFreezeFrameProgressLabel => 'فریم فریز کیا جا رہا ہے…';

  @override
  String get videoEditorFreezeFrameFailed =>
      'وہ فریم فریز نہیں ہو سکا۔ آپ کی ٹائم لائن ویسی ہی ہے۔';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'فریم فریز کرنے کے لیے پلے ہیڈ کو منتخب کلپ پر لے جائیں۔';

  @override
  String get videoEditorDetachImagePickFailed => 'وہ تصویر لوڈ نہیں ہو سکی۔';

  @override
  String get videoEditorReattachLabel => 'ٹائم لائن پر';

  @override
  String get videoEditorReattachSemanticLabel =>
      'منتخب کلپ کو واپس ٹائم لائن پر رکھیں';

  @override
  String get videoEditorBackdropLabel => 'پس منظر';

  @override
  String get videoEditorBackdropSemanticLabel => 'اس جگہ کا پس منظر بدلیں';

  @override
  String get videoEditorBackdropTitle => 'پس منظر بدلیں';

  @override
  String get videoEditorBackdropDescription =>
      'یہ جگہ اُس کلپ کی پوری مدت تک ایک ساکن تصویر رکھتی ہے جو آپ نے الگ کی تھی۔ اس میں کیا دکھایا جائے؟';

  @override
  String get videoEditorBackdropColorDetail =>
      'ایک ٹھوس رنگ چنیں، یا جو رنگ ابھی ہے اسے بدلیں۔';

  @override
  String get videoEditorBackdropImageDetail =>
      'جگہ رکھنے کے لیے نئی تصویر لیں۔';

  @override
  String get videoEditorBackdropProgressLabel => 'پس منظر بدلا جا رہا ہے…';

  @override
  String get videoEditorBackdropFailed =>
      'وہ پس منظر نہیں بدلا جا سکا۔ جگہ پر پہلے والا ہی ہے۔';

  @override
  String get videoEditorChromaKeyLabel => 'کلر ماسک';

  @override
  String get videoEditorChromaKeyTitle => 'کلر ماسک';

  @override
  String get videoEditorChromaKeySemanticLabel =>
      'اس کلپ کے لیے کلر ماسک سیٹ کریں';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel =>
      'کلر ماسک کی تبدیلیاں رد کریں';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel => 'کلر ماسک لاگو کریں';

  @override
  String get videoEditorOpacityLabel => 'غیر شفافیت';

  @override
  String get videoEditorOpacitySemanticLabel =>
      'منتخب لیئر کتنی شفاف ہو، یہ طے کریں';

  @override
  String get videoEditorBlendLabel => 'آمیزش';

  @override
  String get videoEditorBlendSemanticLabel =>
      'منتخب لیئر کو نیچے والی ویڈیو کے ساتھ ملائیں';

  @override
  String get videoEditorBlendModeNormal => 'معمول';

  @override
  String get videoEditorBlendModeMultiply => 'ضرب';

  @override
  String get videoEditorBlendModeScreen => 'اسکرین';

  @override
  String get videoEditorBlendModeOverlay => 'اوورلے';

  @override
  String get videoEditorBlendModeSoftLight => 'نرم روشنی';

  @override
  String get videoEditorBlendModeDarken => 'گہرا کریں';

  @override
  String get videoEditorBlendModeLighten => 'ہلکا کریں';

  @override
  String get videoEditorBlendModeAdd => 'جمع';

  @override
  String get videoEditorBlendModeDifference => 'فرق';

  @override
  String get videoEditorShapeMaskLabel => 'شیپ ماسک';

  @override
  String get videoEditorShapeMaskSemanticLabel =>
      'منتخب آئٹم کو ایک شکل کے اندر دکھائیں';

  @override
  String get videoEditorShapeMaskHint =>
      'شکل کو منتقل کرنے کے لیے گھسیٹیں۔ سائز بدلنے یا گھمانے کے لیے چٹکی لیں، یا کھینچنے کے لیے ہینڈل گھسیٹیں۔';

  @override
  String get videoEditorShapeMaskNone => 'کوئی نہیں';

  @override
  String get videoEditorShapeMaskCustom => 'کسٹم';

  @override
  String get videoEditorShapeMaskDrawHint =>
      'حصے کے گرد پوائنٹس لگانے کے لیے ٹیپ کریں۔';

  @override
  String get videoEditorShapeMaskCloseHint =>
      'شکل بند کرنے کے لیے پہلے پوائنٹ پر ٹیپ کریں۔';

  @override
  String get videoEditorShapeMaskPointsHint =>
      'پوائنٹ کو منتقل کرنے کے لیے گھسیٹیں۔ نیا پوائنٹ شامل کرنے کے لیے چھوٹا دائرہ گھسیٹیں۔';

  @override
  String get videoEditorShapeMaskDeletePoint => 'پوائنٹ حذف کریں';

  @override
  String get videoEditorShapeMaskCircle => 'دائرہ';

  @override
  String get videoEditorShapeMaskRectangle => 'مستطیل';

  @override
  String get videoEditorShapeMaskHeart => 'دل';

  @override
  String get videoEditorShapeMaskStar => 'ستارہ';

  @override
  String get videoEditorShapeMaskTriangle => 'مثلث';

  @override
  String get videoEditorShapeMaskDiamond => 'معین';

  @override
  String get videoEditorShapeMaskHexagon => 'مسدس';

  @override
  String get videoEditorShapeMaskSpeechBubble => 'بلبلہ';

  @override
  String get videoEditorShapeMaskLinear => 'لکیری';

  @override
  String get videoEditorShapeMaskInvert => 'الٹ دیں';

  @override
  String get videoEditorShapeMaskSoftnessLabel => 'نرمی';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'تیز';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'نرم';

  @override
  String get videoEditorShapeMaskCornersLabel => 'کونے';

  @override
  String get videoEditorShapeMaskCornersSquare => 'چوکور';

  @override
  String get videoEditorShapeMaskCornersRound => 'گول';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'کی فریم شامل کریں، پلے ہیڈ کو آگے پیچھے کریں، پھر شکل کو ہلانے، اس کا سائز بدلنے، گھمانے یا نرم کرنے کے لیے ماسک دوبارہ کھولیں۔ شکل ایک کی فریم سے اگلے تک سرکتی ہے۔';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel =>
      'شیپ ماسک کے کی فریمز میں ترمیم کریں';

  @override
  String get videoEditorShapeMaskBackgroundLabel => 'پس منظر';

  @override
  String get videoEditorChromaKeyAutoDetect => 'خودکار شناخت';

  @override
  String get videoEditorChromaKeyPresetGreen => 'سبز';

  @override
  String get videoEditorChromaKeyPresetBlue => 'نیلا';

  @override
  String get videoEditorChromaKeyScreenColorLabel => 'ماسک کیا جانے والا رنگ';

  @override
  String get videoEditorChromaKeyAmountLabel => 'مقدار';

  @override
  String get videoEditorChromaKeyAmountHint =>
      'ماسک کیا گیا رنگ کتنا غائب ہوگا';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'نرم کنارہ';

  @override
  String get videoEditorChromaKeyEdgeHint =>
      'کٹاؤ کو نرم کرتا ہے تاکہ بال کھردرے نہ لگیں';

  @override
  String get videoEditorChromaKeySpillLabel => 'رنگ کی جھلک ہٹائیں';

  @override
  String get videoEditorChromaKeySpillHint =>
      'ماسک کیے گئے رنگ کی جھلک آپ کے سبجیکٹ سے ہٹاتا ہے';

  @override
  String get videoEditorChromaKeyFineTune => 'باریک ترتیب';

  @override
  String get videoEditorChromaKeyBackgroundLabel => 'اس سے بدلیں';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'کچھ نہیں';

  @override
  String get videoEditorChromaKeyBackgroundBlack => 'سیاہ';

  @override
  String get videoEditorChromaKeyBackgroundColor => 'رنگ';

  @override
  String get videoEditorChromaKeyBackgroundImage => 'تصویر';

  @override
  String get videoEditorChromaKeyBackgroundVideo => 'کلپ';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      'کلپ کے پیچھے جو کچھ ہے، وہ اس کے آر پار نظر آئے گا۔';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      'پس منظر بدلنا ہے؟ شوخ رنگ یا یکساں روشنی والی سفید دیوار چل جائے گی، بس وہ پورا فریم بھر دے اور آپ نے وہ رنگ نہ پہنا ہو۔';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      'فریم کے کناروں پر ایک یکساں رنگ نہیں ملا۔ اس کی بجائے رنگ خود منتخب کریں۔';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'کلپ پڑھنے میں بہت وقت لگ گیا۔ «خودکار شناخت» دوبارہ آزمائیں، یا رنگ خود منتخب کریں۔';

  @override
  String get videoEditorChromaKeyTapToPick =>
      'جس رنگ کو ہٹانا ہے اس پر ٹیپ کریں';

  @override
  String get videoEditorChromaKeyDetecting => 'ہٹانے والا رنگ تلاش ہو رہا ہے…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'کلپ چنیں';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'آپ کی لائبریری خالی ہے۔ پہلے کوئی کلپ محفوظ کریں، پھر اسے پس منظر کے طور پر استعمال کریں۔';

  @override
  String get videoEditorChromaKeyImagePickFailed => 'وہ تصویر لوڈ نہیں ہو سکی۔';

  @override
  String get videoEditorChromaKeyRemove => 'کلر ماسک ہٹائیں';

  @override
  String get videoEditorChromaKeyFailed =>
      'کلر ماسک لاگو نہیں ہو سکا۔ آپ کا کلپ ویسا ہی ہے۔';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'کلر ماسک ہٹایا نہیں جا سکا۔ آپ کا کلپ ویسا ہی ہے۔';

  @override
  String get videoEditorChromaKeyApplying => 'کلر ماسک لاگو ہو رہا ہے…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'یہ ڈیوائس لائیو پیش منظر نہیں دکھا سکتی۔ ایکسپورٹ کے وقت آپ کی ترتیبات پھر بھی لاگو ہوں گی۔';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'کلپ $index';
  }

  @override
  String get videoEditorDeleteLabel => 'حذف کریں';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel =>
      'منتخب آئٹم حذف کریں';

  @override
  String get videoEditorStopMotionFramesPerImageLabel => 'فی تصویر فریم';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فریم',
      one: '1 فریم',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => 'فریم';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    return 'فی تصویر $count فریم';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'اسٹاپ موشن فریم $total میں سے $position';
  }

  @override
  String get videoEditorEditLabel => 'ترمیم';

  @override
  String get videoEditorEditSelectedItemSemanticLabel =>
      'منتخب آئٹم میں ترمیم کریں';

  @override
  String get videoEditorDuplicateLabel => 'نقل کریں';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel =>
      'منتخب آئٹم کی نقل کریں';

  @override
  String get videoEditorCombineLabel => 'ملائیں';

  @override
  String get videoEditorSeparateLabel => 'جدا کریں';

  @override
  String get videoEditorSeparateDrawingSemanticLabel =>
      'ڈرائنگ کو اس کی لکیروں میں جدا کریں';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      'منتخب ڈرائنگز کو ایک لیئر میں ملائیں';

  @override
  String get videoEditorSplitLabel => 'تقسیم کریں';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel =>
      'منتخب کلپ تقسیم کریں';

  @override
  String get videoEditorExtractAudioLabel => 'آڈیو نکالیں';

  @override
  String get videoEditorClipAudioTitle => 'کلپ آڈیو';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'کلپ سے آڈیو نکالیں اور اصل کو میوٹ کریں';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      'آڈیو نہیں نکالی جا سکتی: کلپ مقامی طور پر دستیاب نہیں ہے۔';

  @override
  String get videoEditorExtractAudioFailed =>
      'آڈیو نہیں نکالی جا سکی۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get videoEditorSpeedLabel => 'رفتار';

  @override
  String get videoEditorSetClipSpeedSemanticLabel =>
      'منتخب کلپ کی پلے بیک رفتار مقرر کریں';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel =>
      'منتخب آواز کی پلے بیک رفتار مقرر کریں';

  @override
  String get videoEditorReverseLabel => 'الٹائیں';

  @override
  String get videoEditorReverseClipSemanticLabel =>
      'منتخب کلپ کی الٹی پلے بیک ٹوگل کریں';

  @override
  String get videoEditorReverseProgressLabel =>
      'ایک لمحہ، ہم آپ کی کلپ الٹا رہے ہیں';

  @override
  String get videoEditorTransformLabel => 'ٹرانسفارم';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      'منتخب کلپ کراپ، گھمائیں یا پلٹیں';

  @override
  String get videoEditorTransformProgressLabel =>
      'ایک لمحہ، ہم آپ کی کلپ ٹرانسفارم کر رہے ہیں';

  @override
  String get videoEditorTransformFailed =>
      'کلپ ٹرانسفارم نہیں ہو سکی۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get videoEditorTransformNoLocalFile =>
      'ٹرانسفارم نہیں ہو سکتا: کلپ مقامی طور پر دستیاب نہیں ہے۔';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      'منتخب فریم کو کراپ، گھمائیں یا پلٹیں';

  @override
  String get videoEditorTransformFrameProgressLabel =>
      'ایک لمحہ، ہم آپ کا فریم تبدیل کر رہے ہیں';

  @override
  String get videoEditorTransformFrameFailed =>
      'فریم تبدیل نہیں ہو سکا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get videoEditorTransformRotateLabel => 'گھمائیں';

  @override
  String get videoEditorTransformFlipLabel => 'پلٹیں';

  @override
  String get videoEditorTransformResetLabel => 'ری سیٹ';

  @override
  String get videoEditorTransformApplySemanticLabel => 'ٹرانسفارم لاگو کریں';

  @override
  String get videoEditorTransformCancelSemanticLabel => 'ٹرانسفارم منسوخ کریں';

  @override
  String get videoEditorTransformPlayLabel => 'چلائیں';

  @override
  String get videoEditorTransformPauseLabel => 'روکیں';

  @override
  String get videoEditorReverseNoLocalFile =>
      'الٹا نہیں ہو سکتا: کلپ مقامی طور پر دستیاب نہیں ہے۔';

  @override
  String get videoEditorReverseFailed =>
      'کلپ الٹی نہیں ہو سکی۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get videoEditorBoomerangLabel => 'بومرینگ';

  @override
  String get videoEditorBoomerangClipSemanticLabel =>
      'منتخب کلپ کا بومرینگ ٹوگل کریں';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      'منتخب کلپس کو ایک بومرینگ بنائیں';

  @override
  String get videoEditorBoomerangProgressLabel =>
      'ایک لمحہ، ہم آپ کا بومرینگ بنا رہے ہیں';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'بومرینگ آپ کی فوٹیج دو بار چلاتا ہے۔ پہلے اسے $seconds سیکنڈ یا اس سے کم کر لیں۔';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'بومرینگ نہیں بن سکتا: کلپ مقامی طور پر دستیاب نہیں ہے۔';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      'اصل فوٹیج اب موجود نہیں، اس لیے یہ کلپ بومرینگ ہی رہے گی۔';

  @override
  String get videoEditorBoomerangFailed =>
      'بومرینگ نہیں بن سکا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get videoEditorStabilizeLabel => 'مستحکم کریں';

  @override
  String get videoEditorStabilizeSemanticLabel =>
      'منتخب کلپ کا استحکام ٹوگل کریں';

  @override
  String get videoEditorStabilizeProgressLabel =>
      'ایک لمحہ، ہم آپ کی کلپ کو مستحکم کر رہے ہیں';

  @override
  String get videoEditorStabilizeZoomHint =>
      'شاٹ کو مستحکم رکھنے کے لیے تصویر کو تھوڑا قریب کرتا ہے۔';

  @override
  String get videoEditorUnstabilizeProgressLabel =>
      'ایک لمحہ، ہم اصل واپس لا رہے ہیں';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      'مستحکم نہیں ہو سکتا: کلپ مقامی طور پر دستیاب نہیں ہے۔';

  @override
  String get videoEditorStabilizeFailed =>
      'کلپ مستحکم نہیں ہو سکی۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      'اصل فوٹیج اب موجود نہیں، اس لیے یہ کلپ مستحکم ہی رہے گی۔';

  @override
  String get videoEditorUnstabilizeFailed =>
      'استحکام بند نہیں ہو سکا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get videoEditorSpeedSheetTitle => 'کلپ رفتار';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'آواز کی رفتار';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return 'رفتار $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => 'مستقل';

  @override
  String get videoEditorSpeedModeCurve => 'خم';

  @override
  String get videoEditorSpeedSmoothTitle => 'ہموار سلو موشن';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'فریمز کو ملاتا ہے تاکہ سلو موشن رواں رہے۔ تیز حرکت سائے چھوڑ سکتی ہے۔';

  @override
  String get videoEditorSpeedSmoothUnavailable =>
      'کلپ کو 1× سے آہستہ کرنے پر یہ کام کرتا ہے۔';

  @override
  String get videoEditorSpeedCurveCustom => 'حسبِ منشا';

  @override
  String get videoEditorSpeedCurveMontage => 'مونتاج';

  @override
  String get videoEditorSpeedCurveHero => 'ہیرو';

  @override
  String get videoEditorSpeedCurveBullet => 'بلٹ ٹائم';

  @override
  String get videoEditorSpeedCurveFlashIn => 'تیز آغاز';

  @override
  String get videoEditorSpeedCurveFlashOut => 'تیز اختتام';

  @override
  String get videoEditorSpeedCurveHint =>
      'رفتار بڑھانے کے لیے نقطے کو اوپر اور کم کرنے کے لیے نیچے گھسیٹیں';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return 'رفتار کا نقطہ $index از $total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return 'دورانیہ $seconds سیکنڈ';
  }

  @override
  String get videoEditorFadeLabel => 'فیڈ';

  @override
  String get videoEditorFadeSoundSemanticLabel =>
      'منتخب آواز کے لیے فیڈ اِن اور فیڈ آؤٹ مقرر کریں';

  @override
  String get videoEditorFadeEffectSemanticLabel =>
      'منتخب ایفیکٹ کے لیے فیڈ اِن اور فیڈ آؤٹ مقرر کریں';

  @override
  String get videoEditorFadeSheetTitle => 'فیڈ اِن اور آؤٹ';

  @override
  String get videoEditorFadeInLabel => 'فیڈ اِن';

  @override
  String get videoEditorFadeOutLabel => 'فیڈ آؤٹ';

  @override
  String get videoEditorDuckingLabel => 'ڈکنگ';

  @override
  String get videoEditorDuckingSemanticLabel =>
      'جب کوئی بولے تو منتخب آواز کم کریں';

  @override
  String get videoEditorFitClipsLabel => 'کلپس فٹ کریں';

  @override
  String get videoEditorFitClipsSemanticLabel =>
      'کلپس کو اس آواز کے مطابق کریں';

  @override
  String get videoEditorUnlockClipsSemanticLabel =>
      'کلپس کو اس آواز سے الگ کریں';

  @override
  String get videoEditorClipsFitToSound =>
      'کلپس آواز کے مطابق ہو گئے۔ ایک کو ٹرم کریں تو باقی خود ایڈجسٹ ہو جائیں گے۔';

  @override
  String get videoEditorClipsUnlockedFromSound => 'کلپس آواز سے الگ ہو گئے۔';

  @override
  String get videoEditorClipsCannotFitSound =>
      'اس آواز کے لیے بہت زیادہ کلپس ہیں۔';

  @override
  String get videoEditorSoundLockedSemanticLabel =>
      'کلپس اس آواز سے جڑے ہوئے ہیں';

  @override
  String get videoEditorDuckingSheetTitle => 'آوازوں کے لیے جگہ';

  @override
  String get videoEditorDuckingSwitchLabel => 'جب کوئی بولے تو کم کریں';

  @override
  String get videoEditorDuckingDescription =>
      'جب بھی وائس اوور بولتا ہے یہ دھیما ہو جاتا ہے، پھر واپس آ جاتا ہے۔';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'وائس اوور ریکارڈ کریں، پھر جب بھی آپ بولیں گے یہ آواز دھیمی ہو جائے گی۔';

  @override
  String get videoEditorDuckingStrengthLabel => 'کتنا دھیما';

  @override
  String get videoEditorVoiceEffectLabel => 'آواز';

  @override
  String get videoEditorVoiceEffectSemanticLabel =>
      'منتخب آواز میں آواز کا اثر شامل کریں';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'آواز کے اثرات';

  @override
  String get videoEditorVoiceEffectOriginal => 'اصل';

  @override
  String get videoEditorVoiceEffectHighPitch => 'گلہری';

  @override
  String get videoEditorVoiceEffectLowPitch => 'بھاری';

  @override
  String get videoEditorVoiceEffectRobot => 'روبوٹ';

  @override
  String get videoEditorVoiceEffectEcho => 'گونج';

  @override
  String get videoEditorVoiceEffectReverb => 'ریورب';

  @override
  String get videoEditorVoiceEffectTelephone => 'فون';

  @override
  String get videoEditorVoiceEffectMegaphone => 'میگافون';

  @override
  String get videoEditorVoiceEffectUnderwater => 'زیرِ آب';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'سلوڈ + ریورب';

  @override
  String get videoEditorVoiceEffectPitch => 'پچ';

  @override
  String get videoEditorVoiceEffectOriginalDescription =>
      'بالکل ویسی جیسی ریکارڈ ہوئی';

  @override
  String get videoEditorVoiceEffectHighPitchDescription => 'اونچی اور باریک';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => 'بھاری اور زوردار';

  @override
  String get videoEditorVoiceEffectRobotDescription => 'سپاٹ اور دھاتی';

  @override
  String get videoEditorVoiceEffectEchoDescription => 'بار بار لوٹ کر آتی ہے';

  @override
  String get videoEditorVoiceEffectReverbDescription =>
      'جیسے بڑے ہال میں گونجے';

  @override
  String get videoEditorVoiceEffectTelephoneDescription =>
      'پتلی، جیسے پرانے فون پر';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription => 'تیز اور کھرکھراتی';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription =>
      'دبی ہوئی اور لہراتی';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription =>
      'آہستہ، بھاری اور خوابناک';

  @override
  String get videoEditorVoiceEffectLessNoise => 'کم شور';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'سنسناہٹ، پنکھوں اور کمرے کا شور ہٹاتا ہے';

  @override
  String get videoEditorVoiceEffectApplying => 'آواز کا اثر لاگو ہو رہا ہے';

  @override
  String get videoEditorVoiceEffectFailed =>
      'آواز تبدیل نہیں ہو سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel =>
      'منتخب کلپ کا باس، مڈ اور ٹریبل بدلیں';

  @override
  String get videoEditorEqualizerSoundSemanticLabel =>
      'منتخب آواز کا باس، مڈ اور ٹریبل بدلیں';

  @override
  String get videoEditorEqualizerSheetTitle => 'ایکولائزر';

  @override
  String get videoEditorEqualizerVoice => 'صاف آواز';

  @override
  String get videoEditorEqualizerBassy => 'زیادہ باس';

  @override
  String get videoEditorEqualizerBright => 'زیادہ روشن';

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
      'کسی نقطے کو اوپر یا نیچے گھسیٹیں';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return '$frequency کم کریں';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return '$frequency بڑھائیں';
  }

  @override
  String get videoEditorTransitionSheetTitle => 'ٹرانزیشن';

  @override
  String get videoEditorTransitionNone => 'کوئی نہیں';

  @override
  String get videoEditorTransitionDissolve => 'ڈیزالو';

  @override
  String get videoEditorTransitionFadeToBlack => 'سیاہ میں فیڈ';

  @override
  String get videoEditorTransitionFadeToWhite => 'سفید میں فیڈ';

  @override
  String get videoEditorTransitionSlide => 'سلائیڈ';

  @override
  String get videoEditorTransitionPush => 'پش';

  @override
  String get videoEditorTransitionWipe => 'وائپ';

  @override
  String get videoEditorTransitionZoomIn => 'زوم اِن';

  @override
  String get videoEditorTransitionZoomOut => 'زوم آؤٹ';

  @override
  String get videoEditorTransitionSpin => 'گھماؤ';

  @override
  String get videoEditorTransitionWhipPan => 'تیز پین';

  @override
  String get videoEditorTransitionBlur => 'دھندلا';

  @override
  String get videoEditorTransitionGlitch => 'گلچ';

  @override
  String get videoEditorTransitionFlash => 'فلیش';

  @override
  String get videoEditorTransitionIris => 'آئرس';

  @override
  String get videoEditorTransitionStretch => 'کھنچاؤ';

  @override
  String get videoEditorTransitionLightLeak => 'روشنی کا رساؤ';

  @override
  String get videoEditorTransitionClockWipe => 'گھڑی وائپ';

  @override
  String get videoEditorTransitionDiagonalWipe => 'ترچھا وائپ';

  @override
  String get videoEditorTransitionFlip => 'پلٹنا';

  @override
  String get videoEditorTransitionCube => 'مکعب';

  @override
  String get videoEditorTransitionInk => 'سیاہی';

  @override
  String get videoEditorTransitionGlass => 'ٹوٹا شیشہ';

  @override
  String get videoEditorTransitionWave => 'پانی کی لہر';

  @override
  String get videoEditorTransitionSmoke => 'دھواں';

  @override
  String get videoEditorTransitionButtonSemanticLabel =>
      'ٹرانزیشن میں ترمیم کریں';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'لوپ ٹرانزیشن';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel =>
      'لوپ ٹرانزیشن میں ترمیم کریں';

  @override
  String get videoEditorTransitionDuration => 'دورانیہ';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      'پڑوسی ٹرانزیشن سے ٹکرانے سے بچنے کے لیے چھوٹا کیا گیا۔';

  @override
  String get videoEditorTransitionCurve => 'منحنی';

  @override
  String get videoEditorTransitionDirection => 'سمت';

  @override
  String get videoEditorTransitionDirectionLeft => 'بائیں';

  @override
  String get videoEditorTransitionDirectionRight => 'دائیں';

  @override
  String get videoEditorTransitionDirectionUp => 'اوپر';

  @override
  String get videoEditorTransitionDirectionDown => 'نیچے';

  @override
  String get videoEditorTransitionDirectionUpLeft => 'اوپر بائیں';

  @override
  String get videoEditorTransitionDirectionUpRight => 'اوپر دائیں';

  @override
  String get videoEditorTransitionDirectionDownLeft => 'نیچے بائیں';

  @override
  String get videoEditorTransitionDirectionDownRight => 'نیچے دائیں';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return 'ایزنگ منحنی $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'اینیمیشن';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel =>
      'لیئر اینیمیشن میں ترمیم کریں';

  @override
  String get videoEditorKeyframeAdd => 'کی فریم شامل کریں';

  @override
  String get videoEditorKeyframeRemove => 'کی فریم ہٹائیں';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return '$time پر موجود کی فریم پر جائیں';
  }

  @override
  String get videoEditorKeyframesLabel => 'کی فریمز';

  @override
  String get videoEditorKeyframesButtonSemanticLabel =>
      'لیئر کے کی فریمز میں ترمیم کریں';

  @override
  String get videoEditorKeyframesHint =>
      'کی فریم شامل کریں، پلے ہیڈ کو آگے پیچھے کریں، پھر لیئر کو ہلائیں، اس کا سائز بدلیں یا گھمائیں۔ لیئر ایک کی فریم سے اگلے تک سرکتی ہے۔';

  @override
  String get videoEditorClipKeyframesHint =>
      'کی فریم شامل کریں، پلے ہیڈ کو آگے پیچھے کریں، پھر ویڈیو کو گھسیٹیں، زوم کریں یا گھمائیں۔ ویڈیو ایک کی فریم سے اگلے تک سرکتی ہے۔';

  @override
  String get videoEditorClipKeyframesSemanticLabel =>
      'کلپ کو ہلائیں، زوم کریں اور گھمائیں';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel => 'کلپ میں پلے ہیڈ';

  @override
  String get videoEditorTrackLabel => 'ٹریک';

  @override
  String get videoEditorTrackButtonSemanticLabel =>
      'لیئر کو کسی حرکت کرتی چیز کے پیچھے چلائیں';

  @override
  String get videoEditorTrackRegionHint =>
      'اس چیز کو فریم میں لیں جس کے پیچھے یہ چلے';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel => 'فریم کا سائز بدلیں';

  @override
  String get videoEditorTrackStartSemanticLabel => 'ٹریکنگ شروع کریں';

  @override
  String get videoEditorTrackProgressLabel =>
      'پورے کلپ میں اس کے پیچھے چل رہے ہیں…';

  @override
  String get videoEditorTrackUnavailable => 'اس کلپ پر ٹریکنگ کام نہیں کرتی۔';

  @override
  String get videoEditorTrackNotFollowed =>
      'اس کے پیچھے نہیں چلا جا سکا۔ زیادہ تفصیل والی چیز کو فریم میں لیں۔';

  @override
  String get videoEditorTrackFailed =>
      'ٹریکنگ کام نہیں کر سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get videoEditorTrackLostPartway =>
      'راستے میں نظر سے اوجھل ہو گئی۔ وہاں سے لیئر ٹھہری رہتی ہے۔';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      'ایفیکٹ کو کسی حرکت کرتی چیز کے پیچھے چلائیں';

  @override
  String get videoEditorTrackEffectLostPartway =>
      'راستے میں نظر سے اوجھل ہو گئی۔ وہاں سے ایفیکٹ ٹھہرا رہتا ہے۔';

  @override
  String get videoEditorEffectFollowsFramed =>
      'جسے آپ نے فریم کیا اس کے پیچھے چلتا ہے';

  @override
  String get videoEditorEffectStopFollowing => 'پیچھے چلنا بند کریں';

  @override
  String get videoEditorLoopLabel => 'لوپ سیدھا کریں';

  @override
  String get videoEditorLoopSemanticLabel => 'لوپ سیدھا کریں';

  @override
  String get videoEditorLoopAlreadySmooth =>
      'یہ پہلے ہی ہموار طریقے سے لوپ ہوتا ہے۔';

  @override
  String get videoEditorLoopFailed => 'لوپ چیک نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get videoEditorLoopUnavailableTitle => 'یہ لوپ سیدھا نہیں ہو سکتا';

  @override
  String get videoEditorLoopUnavailableBody =>
      'لوپ سیدھا کریں آپ کی ویڈیو کے اختتام کو اس کے آغاز سے ملاتا ہے، تاکہ وہ کسی نمایاں جھٹکے کے بغیر دہرائی جائے۔';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'یہاں آخری تصویر پہلی سے بہت مختلف ہے۔ یہ تب بہترین کام کرتا ہے جب ویڈیو ویسے ہی ختم ہو جیسے شروع ہوئی تھی۔';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'اس کے لیے سادہ ویڈیو کلپس چاہییں، جن میں ٹرانزیشن، رفتار کا خم، ماسک، کی فریمز، تصاویر یا اسٹاپ موشن نہ ہو۔';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return 'یہ صرف $seconds سیکنڈ تک کی ویڈیوز کے لیے کام کرتا ہے۔';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      'آپ کی آخری ترمیم پر ابھی کام جاری ہے۔ تھوڑی دیر میں دوبارہ کوشش کریں۔';

  @override
  String get videoEditorKeyframeEffect => 'ایفیکٹ';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return 'کی فریم $from سے $to تک حرکت';
  }

  @override
  String get videoEditorLayerAnimationEnter => 'آنا';

  @override
  String get videoEditorLayerAnimationLeave => 'جانا';

  @override
  String get videoEditorLayerAnimationFade => 'فیڈ';

  @override
  String get videoEditorLayerAnimationScale => 'اسکیل';

  @override
  String get videoEditorLayerAnimationScaleFrom => 'اسکیل آغاز';

  @override
  String get videoEditorLayerAnimationZoom => 'زوم';

  @override
  String get videoEditorLayerAnimationLoop => 'لوپ';

  @override
  String get videoEditorLayerAnimationWiggle => 'ہلنا';

  @override
  String get videoEditorLayerAnimationBounce => 'اچھلنا';

  @override
  String get videoEditorLayerAnimationTypewriter => 'ٹائپ رائٹر';

  @override
  String get videoEditorLayerAnimationWordByWord => 'لفظ بہ لفظ';

  @override
  String get videoEditorLayerAnimationDrawOn => 'لکیر بہ لکیر';

  @override
  String get videoEditorLayerAnimationPulse => 'دھڑکن';

  @override
  String get videoEditorLayerAnimationPulseTo => 'یہاں تک چھوٹا کریں';

  @override
  String get videoEditorLayerAnimationWiggleAngle => 'جھکاؤ';

  @override
  String get videoEditorLayerAnimationBounceHeight => 'اونچائی';

  @override
  String get videoEditorLayerAnimationFlipSideways => 'پہلو کی طرف';

  @override
  String get videoEditorLayerAnimationFlipOver => 'اوپر سے نیچے';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'اپنی مرضی کا';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'ویڈیو پر وہاں ٹیپ کریں جہاں سے یہ سلائیڈ ہو کر آئے';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'ویڈیو پر وہاں ٹیپ کریں جہاں یہ سلائیڈ ہو کر جائے';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel =>
      'ٹائم لائن ترمیم مکمل کریں';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel => 'پیش منظر چلائیں';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel => 'پیش منظر روکیں';

  @override
  String get videoEditorAudioUntitledSound => 'بلا عنوان آواز';

  @override
  String get videoEditorAudioUseSound => 'استعمال کریں';

  @override
  String get videoEditorAudioOpenSoundDetails => 'آواز کی تفصیلات کھولیں';

  @override
  String get videoEditorAudioFileMissing => 'آڈیو فائل اب اس ڈیوائس پر نہیں ہے';

  @override
  String get videoEditorAudioUntitled => 'بلا عنوان';

  @override
  String get videoEditorAudioAddAudio => 'آڈیو شامل کریں';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle => 'کوئی آواز دستیاب نہیں';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'جب کریئیٹرز آڈیو شیئر کریں گے تو آوازیں یہاں نظر آئیں گی';

  @override
  String get videoEditorAudioFailedToLoadTitle => 'آوازیں لوڈ نہیں ہو سکیں';

  @override
  String get videoEditorAudioSegmentInstruction =>
      'اپنی ویڈیو کے لیے آڈیو حصہ منتخب کریں';

  @override
  String get videoEditorAudioSnapToBeat => 'بیٹ کے ساتھ جوڑیں';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count بیٹس',
      one: '1 بیٹ',
    );
    return '$seconds سیکنڈ · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'لوپ کی لمبائی';

  @override
  String get videoEditorAudioCategoryCommunity => 'کمیونٹی';

  @override
  String get videoEditorAudioCategoryMySounds => 'میری آوازیں';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => 'صوتی اثرات';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => 'ایریزر ٹول';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => 'مارکر ٹول';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => 'پنسل ٹول';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'نیون ٹول';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'قوس قزح ٹول';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel => 'خطاطی ٹول';

  @override
  String get videoEditorTimelineLabel => 'ٹائم لائن';

  @override
  String get videoEditorVideoLabel => 'ویڈیو';

  @override
  String get videoEditorFeedPreviewContent =>
      'ان علاقوں کے پیچھے مواد رکھنے سے گریز کریں۔';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine اوریجنلز';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return 'ہم $names کی اینیمیشن ڈاؤن لوڈ نہیں کر سکے۔';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'ہم اس ویڈیو کا ایک ایفیکٹ ڈاؤن لوڈ نہیں کر سکے۔ پیش منظر اس کے بغیر چلتا ہے۔';

  @override
  String get videoEditorLookBlocked =>
      'اس ویڈیو کا ایک ایفیکٹ اب دستیاب نہیں، اس لیے وہ نظر نہیں آئے گا۔';

  @override
  String get videoEditorEffectUnsupported =>
      'اس ویڈیو کا ایک ایفیکٹ اس ڈیوائس پر کام نہیں کرتا، اس لیے وہ نظر نہیں آئے گا۔';

  @override
  String get videoEditorStickersStill => 'ساکن';

  @override
  String get videoEditorStickersAnimated => 'متحرک';

  @override
  String get videoEditorStickersModeSemanticLabel => 'ساکن یا متحرک اسٹیکرز';

  @override
  String get videoEditorStickerSearchHint => 'اسٹیکرز تلاش کریں...';

  @override
  String get videoEditorInfoStickersTitle => 'معلومات';

  @override
  String get videoEditorSocialStickersTitle => 'سماجی';

  @override
  String get videoEditorSocialStickerMention => 'ذکر';

  @override
  String get videoEditorSocialStickerHashtag => 'ہیش ٹیگ';

  @override
  String get videoEditorSocialStickerSoundCredit => 'آواز';

  @override
  String get videoEditorSocialStickerMentionSample => 'آپکانام';

  @override
  String get videoEditorSocialStickerHashtagSample => 'ہیش_ٹیگ';

  @override
  String get videoEditorSocialStickerChoosePerson => 'کسی کو منتخب کریں';

  @override
  String get videoEditorSocialStickerMentionNote =>
      'آپ کی پوسٹ میں ان کا ذکر ہوگا اور انہیں اطلاع ملے گی۔';

  @override
  String get videoEditorSocialStickerCrew => 'ٹولہ';

  @override
  String videoEditorSocialStickerCrewNames(String first, String second) {
    return '$first اور $second';
  }

  @override
  String videoEditorSocialStickerCrewOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count اور',
      one: '+$count اور',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'سارہ';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'علی';

  @override
  String get videoEditorSocialStickerCrewAdd => 'کسی کو شامل کریں';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return '$name کو ہٹائیں';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return '$name کی ترتیب بدلنے کے لیے گھسیٹیں';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum =>
      'کم از کم دو لوگ شامل کریں۔';

  @override
  String get videoEditorSocialStickerCrewFull =>
      'ایک اسٹیکر میں اس سے زیادہ لوگ نہیں آ سکتے۔';

  @override
  String get videoEditorSocialStickerCrewNote =>
      'آپ کی پوسٹ میں ان سب کا ذکر ہوگا اور سب کو اطلاع ملے گی۔';

  @override
  String get videoEditorSocialStickerHashtagHint => 'ہیش ٹیگ لکھیں';

  @override
  String get videoEditorSocialStickerHashtagNote =>
      'آپ کی پوسٹ کے ہیش ٹیگز میں بھی شامل ہو جاتا ہے۔';

  @override
  String get videoEditorSocialStickerLyricHint =>
      'گانے کے بولوں کی ایک سطر (اختیاری)';

  @override
  String get videoEditorSocialStickerLink => 'لنک';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'ویب ایڈریس';

  @override
  String get videoEditorSocialStickerLinkTitleHint => 'عنوان (اختیاری)';

  @override
  String get videoEditorSocialStickerLinkNote =>
      'ایڈریس آپ کی پوسٹ میں شامل ہو جاتا ہے۔';

  @override
  String get videoEditorSocialStickerLinkInvalid =>
      'یہ ابھی ویب ایڈریس نہیں ہے۔';

  @override
  String get videoEditorSocialStickerPlaylist => 'پلے لسٹ';

  @override
  String get videoEditorSocialStickerPlaylistSample => 'میری ساری ترکیبیں';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'عنوان';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      'اپنی عوامی فہرستوں میں سے ایک منتخب کریں۔ دیکھنے والے اسٹیکر کو ٹیپ کر کے اسے کھولتے ہیں۔';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      'ابھی کوئی عوامی فہرست نہیں۔ آپ کے پروفائل کی عوامی فہرستیں یہاں نظر آتی ہیں۔';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      'دیکھنے والے نجی فہرستیں نہیں دیکھ سکتے۔ یہاں منتخب کرنے کے لیے اپنے پروفائل میں کسی فہرست کو عوامی کریں۔';

  @override
  String get videoEditorSocialStickerChallenge => 'چیلنج';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      'دیکھنے والے اسے ٹیپ کر کے چیلنج کھولتے ہیں اور اس میں حصہ لے سکتے ہیں۔';

  @override
  String get videoEditorInteractiveStickersTitle => 'انٹرایکٹو';

  @override
  String get videoEditorSocialStickerCountdown => 'الٹی گنتی';

  @override
  String get videoEditorSocialStickerCountdownSample => 'گرمیاں';

  @override
  String get videoEditorSocialStickerCountdownTitleHint =>
      'آپ کس چیز کی الٹی گنتی کر رہے ہیں؟';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      'دیکھنے والے باقی وقت دیکھ سکتے ہیں اور یاد دہانی لگا سکتے ہیں۔';

  @override
  String get videoEditorSocialStickerCountdownOver =>
      'وہ وقت گزر چکا ہے۔ نیا وقت منتخب کریں۔';

  @override
  String get videoEditorSocialStickerRsvp => 'شرکت';

  @override
  String get videoEditorSocialStickerRsvpSample => 'اسکیٹ سیشن';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => 'کیا ہو رہا ہے؟';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      'دیکھنے والے اپنی شرکت بتا سکتے ہیں اور شروع ہونے پر یاد دہانی پا سکتے ہیں۔';

  @override
  String get videoEditorSocialStickerReply => 'جواب';

  @override
  String get videoEditorSocialStickerReplyNote =>
      'دیکھنے والے اسے ٹیپ کر کے دیکھتے ہیں کہ آپ کس کا جواب دے رہے ہیں۔';

  @override
  String get videoEditorSocialStickerPoll => 'پول';

  @override
  String get videoEditorSocialStickerQuiz => 'کوئز';

  @override
  String get videoEditorSocialStickerSlider => 'سلائیڈر';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => 'کون سا؟';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'ہاں';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'نہیں';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion => 'Vine کب شروع ہوا؟';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion =>
      'آپ کو کتنی بھوک لگی ہے؟';

  @override
  String get videoEditorSocialStickerPollQuestionHint => 'سوال پوچھیں';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return 'جواب $number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return 'جواب $number ہٹائیں';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return 'جواب $number کو درست قرار دیں';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => 'جواب شامل کریں';

  @override
  String get videoEditorSocialStickerPollNote =>
      'ناظرین ووٹ دینے کے بعد نتائج دیکھتے ہیں۔ ووٹ عوامی ہوتے ہیں۔';

  @override
  String get videoEditorSocialStickerQuizNote =>
      'درست جواب پر نشان لگائیں۔ ناظرین جواب چننے کے بعد اسے دیکھتے ہیں۔';

  @override
  String get videoEditorSocialStickerSliderNote =>
      'ناظرین جواب دینے کے لیے ایموجی کو گھسیٹتے ہیں اور اوسط دیکھتے ہیں۔';

  @override
  String get videoEditorSocialStickerQuestion => 'سوال';

  @override
  String get videoEditorSocialStickerAddYours => 'آپ کی باری';

  @override
  String get videoEditorSocialStickerReplies => 'جوابات';

  @override
  String get videoEditorSocialStickerQuestionSample => 'مجھ سے کچھ بھی پوچھیں';

  @override
  String get videoEditorSocialStickerAddYoursSample =>
      'اپنا ڈیسک سیٹ اپ دکھائیں';

  @override
  String get videoEditorSocialStickerRepliesSample => 'ویڈیو سے جواب دیں';

  @override
  String get videoEditorSocialStickerQuestionHint => 'آپ کا سوال';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint => 'لوگ کیا دکھائیں؟';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'ہیش ٹیگ';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'عنوان';

  @override
  String get videoEditorSocialStickerQuestionNote =>
      'جوابات آپ کو نجی پیغامات کے طور پر ملتے ہیں۔';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      'ناظرین اپنی ویڈیو کے ساتھ جواب دیتے ہیں۔ ہر جواب کو یہ ہیش ٹیگ ملتا ہے اور وہ آپ کی ویڈیو سے لنک ہوتا ہے۔';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'دکھاتا ہے کہ کس نے اس ویڈیو کا جواب ویڈیو سے دیا۔ ناظرین جوابات دیکھنے کے لیے اسے ٹیپ کرتے ہیں۔';

  @override
  String get videoEditorSocialStickerAudienceTitle => 'جواب دینے کی اجازت';

  @override
  String get videoEditorSocialStickerAudienceEveryone => 'سب';

  @override
  String get videoEditorSocialStickerAudienceFollowing => 'دوست';

  @override
  String get videoEditorSocialStickerAudienceCreator => 'صرف میں';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'صرف آپ کے فالو کردہ اکاؤنٹس حصہ لے سکتے ہیں۔ باقی سب کو اسٹیکر تب نظر آتا ہے جب کوئی حصہ لے لے۔';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'اسٹیکر صرف آپ کے فالو کردہ اکاؤنٹس کے ویڈیو جوابات دکھاتا ہے۔ باقی سب کو یہ تب نظر آتا ہے جب ان میں سے کوئی جواب دے دے۔';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      'حصہ لینا صرف آپ کے لیے ہے۔ آپ کے حصہ لینے تک کسی اور کو اسٹیکر نظر نہیں آتا۔';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'اسٹیکر صرف آپ کے اپنے ویڈیو جوابات دکھاتا ہے۔ آپ کے جواب دینے تک کسی اور کو یہ نظر نہیں آتا۔';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      'یہ اسٹیکر اسی خانے میں رہتا ہے تاکہ ناظرین اسے ٹیپ کر سکیں';

  @override
  String get videoEditorSocialStickerSoundNote => 'سُر';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'ریکارڈ';

  @override
  String get videoEditorSocialStickerSoundCassette => 'کیسٹ';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'ایکولائزر';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'پلیئر';

  @override
  String get videoEditorInfoStickerTime => 'وقت';

  @override
  String get videoEditorInfoStickerDate => 'تاریخ';

  @override
  String get videoEditorInfoStickerLocation => 'مقام';

  @override
  String get videoEditorInfoStickerWeather => 'موسم';

  @override
  String get videoEditorInfoStickerAltitude => 'بلندی';

  @override
  String get videoEditorInfoStickerBattery => 'بیٹری';

  @override
  String get videoEditorInfoStickerStyleLight => 'ہلکا';

  @override
  String get videoEditorInfoStickerStyleDark => 'گہرا';

  @override
  String get videoEditorInfoStickerStyleBrand => 'سبز';

  @override
  String get videoEditorInfoStickerStyleOutline => 'خاکہ';

  @override
  String get videoEditorInfoStickerStyleDigital => 'ڈیجیٹل';

  @override
  String get videoEditorInfoStickerStyleAnalog => 'اینالاگ';

  @override
  String get videoEditorInfoStickerStyleGlass => 'شیشہ';

  @override
  String get videoEditorInfoStickerStyleHighlight => 'پیلا';

  @override
  String get videoEditorInfoStickerStyleNeon => 'نیون';

  @override
  String get videoEditorInfoStickerStylePlain => 'سادہ';

  @override
  String get videoEditorInfoStickerChangePlace => 'جگہ تبدیل کریں';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'اس ڈیوائس پر جگہ کی تلاش دستیاب نہیں ہے۔';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return 'ریکارڈنگ · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return 'ابھی · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return 'آج · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => 'دنوں کا شمار';

  @override
  String get videoEditorInfoStickerSun => 'سورج';

  @override
  String get videoEditorInfoStickerMoon => 'چاند';

  @override
  String get videoEditorInfoStickerRecTimer => 'REC ٹائمر';

  @override
  String get videoEditorInfoStickerStyleFilm => 'فلم';

  @override
  String get videoEditorInfoStickerStyleCamcorder => 'کیم کورڈر';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return 'دن $day';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return 'دن $day از $total';
  }

  @override
  String get videoEditorInfoStickerDayLabel => 'دن';

  @override
  String get videoEditorInfoStickerDayTotalLabel => 'کل دن (اختیاری)';

  @override
  String get videoEditorInfoStickerSymbolPin => 'پن';

  @override
  String get videoEditorInfoStickerSymbolFlag => 'جھنڈا';

  @override
  String get videoEditorInfoStickerSymbolGlobe => 'گلوب';

  @override
  String get videoEditorInfoStickerSymbolMap => 'نقشہ';

  @override
  String get videoEditorInfoStickerMoonNew => 'نیا چاند';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => 'بڑھتا ہلال';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => 'پہلی چوتھائی';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => 'بڑھتا چاند';

  @override
  String get videoEditorInfoStickerMoonFull => 'پورا چاند';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => 'گھٹتا چاند';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => 'آخری چوتھائی';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => 'گھٹتا ہلال';

  @override
  String get videoEditorInfoStickerPlaceSearchHint => 'شہر یا جگہ تلاش کریں';

  @override
  String get videoEditorInfoStickerPlaceNoResults => 'کوئی جگہ نہیں ملی';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      'جگہیں تلاش نہیں ہو سکیں۔ دوبارہ کوشش کریں۔';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      'آپ کی ویڈیو میں صرف جگہ کا نام جاتا ہے، آپ کا درست مقام کبھی نہیں۔';

  @override
  String get videoEditorInfoStickerLoading => 'لوڈ ہو رہا ہے…';

  @override
  String get videoEditorInfoStickerLoadFailed =>
      'لوڈ نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get videoEditorInfoStickerMetAttribution => 'ڈیٹا: MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      'پرانی ویڈیوز کے لیے موسم دستیاب نہیں، اس لیے یہ ابھی کا موسم ہے۔';

  @override
  String get videoEditorInfoStickerWeatherSunny => 'دھوپ';

  @override
  String get videoEditorInfoStickerWeatherClearNight => 'صاف رات';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy => 'جزوی ابر آلود';

  @override
  String get videoEditorInfoStickerWeatherCloudy => 'ابر آلود';

  @override
  String get videoEditorInfoStickerWeatherFog => 'دھند';

  @override
  String get videoEditorInfoStickerWeatherRain => 'بارش';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'بوچھاڑ';

  @override
  String get videoEditorInfoStickerWeatherSnow => 'برف';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm =>
      'گرج چمک کے ساتھ طوفان';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote =>
      'اوقات آپ کے فون کے ٹائم زون میں ہیں۔';

  @override
  String get videoEditorInfoStickerTemperatureLabel => 'درجہ حرارت';

  @override
  String get videoEditorInfoStickerUnitLabel => 'اکائی';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'بیٹری لیول';

  @override
  String get videoEditorInfoStickerAdd => 'اسٹیکر شامل کریں';

  @override
  String get videoEditorSelectFontSemanticLabel => 'فانٹ منتخب کریں';

  @override
  String get videoEditorFontUnknown => 'نامعلوم';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      'تقسیم کے لیے پلے ہیڈ منتخب کلپ کے اندر ہونا چاہیے۔';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => 'آغاز ترم کریں';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => 'اختتام ترم کریں';

  @override
  String get videoEditorTimelineTrimClipHint =>
      'کلپ کا دورانیہ ایڈجسٹ کرنے کے لیے ہینڈلز کھینچیں';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return 'کلپ $index کھینچی جا رہی ہے';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return 'کلپ $total میں سے $index، $duration سیکنڈ';
  }

  @override
  String get videoEditorTimelineClipReorderHint =>
      'ترتیب بدلنے کے لیے دیر تک دبائیں';

  @override
  String get videoEditorTimelineClipMoveLeft => 'بائیں منتقل کریں';

  @override
  String get videoEditorTimelineClipMoveRight => 'دائیں منتقل کریں';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'کلپ $total میں سے $index، منتخب';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'کلپ $total میں سے $index، منتخب نہیں';
  }

  @override
  String get videoEditorMultiSelectLabel => 'منتخب کریں';

  @override
  String get videoEditorMultiSelectSemanticLabel => 'کئی کلپس منتخب کریں';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => 'کلپس کا انتخاب مکمل';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کلپس منتخب',
      one: '1 کلپ منتخب',
      zero: 'کوئی کلپ منتخب نہیں',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel =>
      'ڈرائنگز کا انتخاب مکمل';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel =>
      'منتخب ڈرائنگز حذف کریں';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ڈرائنگز منتخب',
      one: '1 ڈرائنگ منتخب',
      zero: 'کوئی ڈرائنگ منتخب نہیں',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel =>
      'اسٹیکرز کا انتخاب مکمل';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel =>
      'منتخب اسٹیکرز حذف کریں';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count اسٹیکرز منتخب',
      one: '1 اسٹیکر منتخب',
      zero: 'کوئی اسٹیکر منتخب نہیں',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      'منتخب اسٹیکرز کو ایک لیئر میں ملائیں';

  @override
  String get videoEditorCopyStyleLabel => 'اسٹائل کاپی کریں';

  @override
  String get videoEditorPasteStyleLabel => 'اسٹائل پیسٹ کریں';

  @override
  String get videoEditorCopyClipStyleSemanticLabel =>
      'اس کلپ کا اسٹائل کاپی کریں';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel =>
      'اس لیئر کا اسٹائل کاپی کریں';

  @override
  String get videoEditorPasteClipStyleSemanticLabel =>
      'کاپی کیا گیا اسٹائل اس کلپ پر پیسٹ کریں';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel =>
      'کاپی کیا گیا اسٹائل اس لیئر پر پیسٹ کریں';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'کاپی کیا گیا اسٹائل منتخب کلپس پر پیسٹ کریں';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'کاپی کیا گیا اسٹائل منتخب لیئرز پر پیسٹ کریں';

  @override
  String get videoEditorStyleCopied => 'اسٹائل کاپی ہو گیا';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کلپس پر کلر ماسک پیسٹ نہیں ہو سکا۔ باقی اسٹائل لگ گیا ہے۔',
      one: '1 کلپ پر کلر ماسک پیسٹ نہیں ہو سکا۔ باقی اسٹائل لگ گیا ہے۔',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count لیئرز منتخب',
      one: '1 لیئر منتخب',
      zero: 'کوئی لیئر منتخب نہیں',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel =>
      'منتخب لیئرز حذف کریں';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel =>
      'لیئرز کا انتخاب مکمل';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel =>
      'کئی لیئرز منتخب کریں';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count اسٹیکرز',
      one: '1 اسٹیکر',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => 'ملائیں';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel => 'منتخب کلپس ملائیں';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel =>
      'منتخب کلپس حذف کریں';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel =>
      'منتخب فریم حذف کریں';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel =>
      'منتخب فریم الٹائیں';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel =>
      'منتخب فریم کی نقل کریں';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return 'آپ کی ویڈیو کو کم از کم ${seconds}s چاہیے — کچھ اور فریم پکڑیں۔';
  }

  @override
  String get videoEditorMergeProgressLabel =>
      'ایک لمحہ، ہم آپ کی کلپس ملا رہے ہیں';

  @override
  String get videoEditorMergeFailed =>
      'کلپس نہیں ملائی جا سکیں۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      'ایک لمحہ، ہم آپ کی تصاویر کو کلپ بنا رہے ہیں';

  @override
  String get videoEditorLibraryImportFailed =>
      'ان تصاویر سے کلپ نہیں بن سکی۔ آپ کی ٹائم لائن ویسی ہی ہے۔';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      'ایک لمحہ، ہم آپ کی کلپ کو تصاویر بنا رہے ہیں';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'اس کلپ سے تصاویر نہیں بن سکیں۔ آپ کی ٹائم لائن ویسی ہی ہے۔';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      'وہ تصاویر نہیں مل سکیں۔ آپ کی ٹائم لائن ویسی ہی ہے۔';

  @override
  String get videoEditorTimelineLongPressToDragHint =>
      'کھینچنے کے لیے دیر تک دبائیں';

  @override
  String get videoEditorVideoTimelineSemanticLabel => 'ویڈیو ٹائم لائن';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '${minutes}m ${seconds}s';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName، منتخب';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel =>
      'رنگ چننے والا بند کریں';

  @override
  String get videoEditorPickColorTitle => 'رنگ منتخب کریں';

  @override
  String get videoEditorConfirmColorSemanticLabel => 'رنگ کی تصدیق کریں';

  @override
  String get videoEditorEyedropperSemanticLabel => 'ویڈیو سے رنگ چنیں';

  @override
  String get videoEditorEyedropperHint => 'رنگ چننے کے لیے چھوئیں اور گھسیٹیں';

  @override
  String get videoEditorEyedropperCancelSemanticLabel => 'رنگ چننا بند کریں';

  @override
  String get videoEditorHueSemanticLabel => 'رنگت';

  @override
  String get videoEditorLevelSemanticLabel => 'سطح';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'برش کا سائز';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel => 'اینیمیشن کی ترتیبات';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'اینیمیشن';

  @override
  String get videoEditorDrawFrameModeLabel => 'فریم بہ فریم ڈرائنگ کریں';

  @override
  String get videoEditorDrawFrameModeDescription =>
      'ہر ڈرائنگ ایک لمحے کے لیے دکھتی ہے، پھر اگلی اس کی جگہ لے لیتی ہے، فلپ بک کی طرح۔';

  @override
  String get videoEditorDrawFrameLengthLabel => 'فریم کی لمبائی';

  @override
  String get videoEditorDrawFrameLengthToEnd => 'آخر تک';

  @override
  String get videoEditorDrawOnionSkinLabel => 'پچھلے فریم دکھائیں';

  @override
  String get videoEditorDrawOnionSkinOff => 'بند';

  @override
  String videoEditorDrawOptionSemanticLabel(String setting, String value) {
    return '$setting: $value';
  }

  @override
  String videoEditorDrawFrameIndicator(String current, String total) {
    return 'فریم $current/$total';
  }

  @override
  String videoEditorDrawFrameIndicatorSemanticLabel(
    String current,
    String total,
  ) {
    return '$total میں سے فریم $current';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => 'پچھلا فریم';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => 'اگلا فریم';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel =>
      'پوسٹ کی تفصیلات بند کریں';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel =>
      'مدد کا ڈائیلاگ ہٹائیں';

  @override
  String get videoMetadataGotItButton => 'سمجھ گیا!';

  @override
  String get videoMetadataLimitReachedWarning =>
      '64KB کی حد پوری ہو گئی۔ جاری رکھنے کے لیے کچھ مواد ہٹائیں۔';

  @override
  String get videoMetadataExpirationLabel => 'میعاد';

  @override
  String get videoMetadataSelectExpirationSemanticLabel =>
      'میعاد کا وقت منتخب کریں';

  @override
  String get videoMetadataScheduleLabel => 'پوسٹ کا وقت';

  @override
  String get videoMetadataSelectScheduleSemanticLabel =>
      'پوسٹ کا وقت منتخب کریں';

  @override
  String get videoMetadataScheduleNow => 'ابھی';

  @override
  String videoMetadataScheduleTonight(String time) {
    return 'آج رات $time بجے';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return 'کل $time بجے';
  }

  @override
  String get videoMetadataSchedulePickDateTime => 'تاریخ اور وقت منتخب کریں';

  @override
  String get videoMetadataSchedulePickerTitle => 'یہ کب شائع ہو؟';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'کم از کم $minutes منٹ کا وقفہ رکھیں۔',
      one: 'کم از کم $minutes منٹ کا وقفہ رکھیں۔',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'یہ $days دن سے زیادہ دور ہے۔ کوئی قریبی وقت منتخب کریں۔',
      one: 'یہ $days دن سے زیادہ دور ہے۔ کوئی قریبی وقت منتخب کریں۔',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => 'شیڈول کریں';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'یہ ویڈیو $time کے لیے شیڈول کرتا ہے';
  }

  @override
  String get videoAudienceLabel => 'ناظرین';

  @override
  String get videoAudienceEveryone => 'سب';

  @override
  String get videoAudienceOnlyMe => 'صرف میں';

  @override
  String get videoAudienceLocalHelp =>
      'صرف اس آلے پر مسودوں میں محفوظ ہوتا ہے۔ پوسٹ کرنے کے لیے سب منتخب کریں۔';

  @override
  String get videoAudiencePrivateHelp =>
      'ویڈیو اپ لوڈ ہوتی ہے، مگر Divine پر اسے صرف آپ دیکھ سکتے ہیں۔ آپ بعد میں اسے عوامی بنا سکتے ہیں۔';

  @override
  String get privateVideoUploaded =>
      'آپ کی ویڈیو اپ لوڈ ہو گئی ہے اور اسے صرف آپ دیکھ سکتے ہیں۔ آپ کی پروفائل پر اس پر تالا ہے۔';

  @override
  String get privateVideoHideTitle => 'کیا یہ ویڈیو نجی بنائیں؟';

  @override
  String get privateVideoHideMessage =>
      'یہ Divine پر فیڈز، تلاش اور آپ کی عوامی پروفائل سے غائب ہو جائے گی۔ پسندیں، تبصرے اور لوپس محفوظ رہتے ہیں اور ویڈیو دوبارہ عوامی کرنے پر واپس آ جاتے ہیں۔ Divine سے باہر کی یا لوگوں کی محفوظ کی ہوئی کاپیاں آن لائن رہ سکتی ہیں۔';

  @override
  String get privateVideoHideConfirm => 'نجی بنائیں';

  @override
  String get privateVideoHidden =>
      'اب Divine پر یہ ویڈیو صرف آپ دیکھ سکتے ہیں۔ آپ کی پروفائل پر اس پر تالے کا نشان ہے۔';

  @override
  String get privateVideoHiddenLinkWorks =>
      'ویڈیو اب Divine پر چھپی ہوئی ہے، لیکن براہ راست لنک سے اس کی فائل اب بھی کھلتی ہے۔';

  @override
  String get privateVideoFileOpenTitle => 'ویڈیو فائل اب بھی کھلی ہے';

  @override
  String get privateVideoFileOpenMessage =>
      'پوسٹ چھپ گئی ہے، لیکن براہ راست لنک سے فائل اب بھی چل سکتی ہے۔';

  @override
  String get privateVideoNotFullyHiddenTitle =>
      'ہو سکتا ہے یہ ویڈیو پوری طرح چھپی ہوئی نہ ہو';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'ہو سکتا ہے دوسرے اسے اب بھی دیکھ سکیں یا براہ راست لنک سے اس کی فائل کھول سکیں۔ اگر دوبارہ کوشش سے بھی کام نہ بنے تو چند منٹ انتظار کریں۔';

  @override
  String get privateVideoChangeFailed =>
      'یہ تبدیل نہیں ہو سکا کہ یہ ویڈیو کون دیکھ سکتا ہے۔ دوبارہ کوشش کریں۔';

  @override
  String get privateVideoLimitReached =>
      'آپ نجی ویڈیوز کی حد تک پہنچ گئے ہیں۔ پہلے کسی ایک کو عوامی بنائیں۔';

  @override
  String get privateVideoNotOnDivine =>
      'یہ ویڈیو Divine پر نہیں ہے، اس لیے چھپائی نہیں جا سکتی۔ اگر آپ نے اسے ابھی پوسٹ کیا ہے تو چند منٹ بعد دوبارہ کوشش کریں۔';

  @override
  String get privateVideoShowTitle => 'کیا یہ ویڈیو عوامی بنائیں؟';

  @override
  String get privateVideoShowMessage =>
      'سب اسے پسندوں، تبصروں اور لوپس کے ساتھ دوبارہ دیکھ سکیں گے۔ ہر جگہ نظر آنے میں 10 منٹ تک لگ سکتے ہیں۔';

  @override
  String get privateVideoPostMessage =>
      'یہ ابھی پوسٹ ہوگی اور سب اسے دیکھ سکیں گے۔';

  @override
  String get privateVideoShowConfirm => 'عوامی بنائیں';

  @override
  String get privateVideoPublicAgain =>
      'آپ کی ویڈیو دوبارہ عوامی ہے۔ ہر جگہ نظر آنے میں 10 منٹ تک لگ سکتے ہیں۔';

  @override
  String get privateVideoNotice => 'Divine پر یہ ویڈیو صرف آپ دیکھ سکتے ہیں۔';

  @override
  String get privateVideoNotFound => 'یہ آپ کی نجی ویڈیوز میں سے نہیں ہے۔';

  @override
  String get profilePrivateLabel => 'نجی';

  @override
  String get profilePrivateLoadFailed => 'آپ کی نجی ویڈیوز لوڈ نہیں ہو سکیں';

  @override
  String get videoMetadataTitleLabel => 'عنوان';

  @override
  String get videoMetadataDescriptionLabel => 'تفصیل';

  @override
  String get videoMetadataTagsLabel => 'ٹیگز';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return 'ٹیگ $tag حذف کریں';
  }

  @override
  String get videoMetadataContentWarningLabel => 'مواد انتباہ شامل کریں';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel =>
      'مواد انتباہات منتخب کریں';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'جو لاگو ہو سب منتخب کریں';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'آن رہے گا: آپ کی ویڈیو میں ٹمٹماتا ایفیکٹ ہے';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'آن رہے گا: آپ کی ویڈیو تیزی سے ٹمٹماتی ہے';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      'آپ کی ویڈیو میں تیز روشنیوں کی جانچ ہو رہی ہے…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'آن رہے گا: آپ کی ویڈیو میں تیز روشنیوں کی جانچ نہیں ہو سکی';

  @override
  String get videoMetadataFlashingNoticeTitle =>
      'ہم نے چمکتی روشنیوں کی وارننگ شامل کر دی ہے';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'آپ کی ویڈیو اتنی تیزی سے ٹمٹماتی ہے کہ یہ چمکتی روشنی کے لیے حساس لوگوں کو متاثر کر سکتی ہے۔';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      'دوسروں کو اس ویڈیو کی آڈیو محفوظ اور دوبارہ استعمال کرنے دیں۔';

  @override
  String get videoMetadataVideoReuseTitle =>
      'دوسروں کو یہ ویڈیو استعمال کرنے دیں';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      'وہ اسے اپنی کلپس میں شامل کر کے پوسٹ کر سکتے ہیں، اور آپ کا نام دیا جائے گا۔';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'اس ساؤنڈ کا لائسنس دوبارہ استعمال کی اجازت نہیں دیتا۔';

  @override
  String get publishAudioReuseDegradedWarning =>
      'آپ کی ویڈیو لگ گئی ہے، لیکن ساؤنڈ شائع نہیں ہوا۔ اسے شیئر کرنے کے لیے ویڈیو میں ترمیم کریں۔';

  @override
  String get videoMetadataCollaboratorsLabel => 'شریک کار شامل کریں';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel =>
      'شریک کار کو دعوت دیں';

  @override
  String get videoMetadataMutualFollowersSearchText => 'باہمی فالوورز';

  @override
  String get videoMetadataInspiredByLabel => 'متاثر از شامل کریں';

  @override
  String get videoMetadataSetInspiredBySemanticLabel => 'متاثر از مقرر کریں';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'اس کریئیٹر کا حوالہ نہیں دیا جا سکتا۔';

  @override
  String get videoMetadataPostDetailsTitle => 'پوسٹ تفصیلات';

  @override
  String get videoMetadataSavedToLibrarySnackbar => 'لائبریری میں محفوظ ہو گئی';

  @override
  String get videoMetadataFailedToSaveSnackbar => 'محفوظ نہیں ہو سکی';

  @override
  String get videoMetadataGoToLibraryButton => 'لائبریری پر جائیں';

  @override
  String get videoMetadataSaveForLaterSemanticLabel =>
      'بعد کے لیے محفوظ کریں بٹن';

  @override
  String get videoMetadataSavingVideoHint => 'ویڈیو محفوظ ہو رہی ہے...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return 'ویڈیو مسودوں اور $destination میں محفوظ کریں';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return 'ویڈیو کو مسودوں میں محفوظ کریں۔ ابھی کوئی رینڈر شدہ ویڈیو نہیں ہے، اس لیے $destination میں کاپی شامل نہیں ہوگی۔';
  }

  @override
  String get videoMetadataSaveForLaterButton => 'بعد کے لیے محفوظ کریں';

  @override
  String get videoMetadataPostSemanticLabel => 'پوسٹ بٹن';

  @override
  String get videoMetadataPublishVideoHint => 'ویڈیو فیڈ پر شائع کریں';

  @override
  String get videoMetadataPostingVideoHint => 'آپ کی ویڈیو تیار کی جا رہی ہے';

  @override
  String get videoMetadataShareReplyToFeedTitle => 'اپنے فیڈ پر بھی شیئر کریں';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'بند رکھنے سے یہ ویڈیو صرف تبصرہ تھریڈ میں رہے گی۔';

  @override
  String get videoMetadataFormNotReadyHint => 'فعال کرنے کے لیے فارم پورا کریں';

  @override
  String get videoMetadataPostButton => 'پوسٹ کریں';

  @override
  String get videoMetadataOpenPreviewSemanticLabel =>
      'پوسٹ پیش منظر اسکرین کھولیں';

  @override
  String get videoMetadataShareTitle => 'شیئر';

  @override
  String get videoMetadataVideoDetailsSubtitle => 'ویڈیو تفصیلات';

  @override
  String get videoMetadataClassicDoneButton => 'ہو گیا';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => 'پیش منظر چلائیں';

  @override
  String get videoMetadataPausePreviewSemanticLabel => 'پیش منظر روکیں';

  @override
  String get videoMetadataClosePreviewSemanticLabel =>
      'ویڈیو پیش منظر بند کریں';

  @override
  String get videoMetadataRemoveSemanticLabel => 'ہٹائیں';

  @override
  String get fullscreenFeedRemovedMessage => 'ویڈیو ہٹا دی گئی';

  @override
  String get fullscreenFeedEmptyMessage => 'یہاں چلانے کے لیے اب کچھ نہیں بچا';

  @override
  String get settingsBadgesTitle => 'بیجز';

  @override
  String get settingsBadgesSubtitle =>
      'ایوارڈز قبول کریں اور جاری شدہ بیج اسٹیٹس چیک کریں۔';

  @override
  String get badgesTitle => 'بیجز';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'کمیونٹی کو فالو کریں';

  @override
  String get badgeSubscribedAction => 'کمیونٹی کو فالو کر رہے ہیں';

  @override
  String get badgeAcceptedHoldersTitle => 'اس کمیونٹی کے لوگ';

  @override
  String get badgeSubscriptionLoadError =>
      'آپ کی بیج سبسکرپشنز لوڈ نہیں ہو سکیں۔ دوبارہ کوشش کریں۔';

  @override
  String get badgesLoadError => 'بیجز لوڈ نہیں ہو سکے';

  @override
  String get badgesUpdateError => 'بیج اپڈیٹ نہیں ہو سکا';

  @override
  String get badgesAwardedEmptyTitle => 'ابھی کوئی بیج ایوارڈ نہیں';

  @override
  String get badgesAwardedEmptySubtitle =>
      'جب کوئی آپ کو Nostr بیج دے گا، وہ یہاں آئے گا۔';

  @override
  String get badgesStatusAccepted => 'قبول شدہ';

  @override
  String get badgesStatusNotAccepted => 'قبول نہیں شدہ';

  @override
  String get badgesActionRemove => 'ہٹائیں';

  @override
  String get badgesActionAccept => 'قبول کریں';

  @override
  String get badgesActionReject => 'انکار کریں';

  @override
  String get badgesIssuedEmptyTitle => 'ابھی کوئی جاری شدہ بیج نہیں';

  @override
  String get badgesIssuedEmptySubtitle =>
      'آپ کے جاری کردہ بیجز کی قبولیت کی صورتحال یہاں نظر آئے گی۔';

  @override
  String get badgesIssuedNoRecipients =>
      'اس ایوارڈ کے لیے کوئی وصول کنندہ نہیں ملا۔';

  @override
  String get badgesRecipientAcceptedStatus => 'وصول کنندہ نے قبول کیا';

  @override
  String get badgesRecipientWaitingStatus => 'وصول کنندہ کا انتظار ہے';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'پوشیدہ ($count)',
      one: 'پوشیدہ (1)',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => 'بحال کریں';

  @override
  String get badgesHiddenSnackbar => 'بیج چھپا دیا گیا';

  @override
  String get badgesHiddenSnackbarUndo => 'واپس کریں';

  @override
  String get badgesTabAwarded => 'موصول';

  @override
  String get badgesTabCreated => 'بنائے گئے';

  @override
  String get badgesTabIssued => 'دیے گئے';

  @override
  String get badgesCreateAction => 'نیا بیج';

  @override
  String get badgesCreatedEmptyTitle => 'ابھی کوئی بیج نہیں بنایا';

  @override
  String get badgesCreatedEmptySubtitle => 'ایک بنائیں اور کسی حق دار کو دیں۔';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count افراد کو دیا',
      one: '1 شخص کو دیا',
      zero: 'ابھی کسی کو نہیں دیا',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'نیا بیج';

  @override
  String get badgeEditorEditTitle => 'بیج میں ترمیم';

  @override
  String get badgeEditorNameLabel => 'نام';

  @override
  String get badgeEditorNameHint => 'منظر چرانے والا';

  @override
  String get badgeEditorIdentifierLabel => 'شناخت کنندہ';

  @override
  String get badgeEditorIdentifierHelp =>
      'یہ بیج کے پتے کا حصہ ہے، اس لیے بیج بننے کے بعد یہ تبدیل نہیں ہوتا۔';

  @override
  String get badgeEditorIdentifierTaken =>
      'اس شناخت کنندہ کے ساتھ آپ کے پاس پہلے ہی ایک بیج ہے۔ اسی میں ترمیم کریں — یہاں شائع کرنے سے وہ بدل جائے گا۔';

  @override
  String get badgeEditorIdentifierRequired =>
      'ہر بیج کو ایک شناخت کنندہ چاہیے — اگر نام سے نہ بھرا ہو تو خود لکھیں۔';

  @override
  String get badgeEditorDescriptionLabel => 'تفصیل';

  @override
  String get badgeEditorDescriptionHint =>
      'اُس کے لیے جو ایک ہی لوپ سے سب کی توجہ چرا لے۔';

  @override
  String get badgeEditorArtworkLabel => 'تصویر';

  @override
  String get badgeEditorArtworkAdd => 'تصویر شامل کریں';

  @override
  String get badgeEditorArtworkReplace => 'بدلیں';

  @override
  String get badgeEditorArtworkError => 'یہ تصویر اپ لوڈ نہیں ہو سکی';

  @override
  String get badgeEditorArtworkRequired => 'ہر بیج کے لیے تصویر ضروری ہے۔';

  @override
  String get badgeEditorArtworkRemove => 'تصویر ہٹائیں';

  @override
  String get badgeEditorArtworkSheetTitle => 'بیج کی تصویر';

  @override
  String get badgeDetailDeleteAction => 'بیج حذف کریں';

  @override
  String get badgeDetailDeleteTitle => 'کیا یہ بیج حذف کر دیں؟';

  @override
  String get badgeDetailDeleteBody =>
      'یہ ریلے سے کہتا ہے کہ بیج اور آپ کے دیے گئے تمام ایوارڈ ہٹا دیں۔ ریلے انکار کر سکتے ہیں، اور جس نے اسے پروفائل پر لگایا ہے وہ خود ہٹانے تک رکھے گا۔';

  @override
  String get badgeDetailDeleteConfirm => 'حذف کریں';

  @override
  String get badgeEditorSaveAction => 'بیج شائع کریں';

  @override
  String get badgeEditorSaveError => 'بیج شائع نہیں ہو سکا';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays نے جواب نہیں دیا، اس لیے شائع کرنے پر یہ بیج کسی ایسے بیج کی جگہ لے سکتا ہے جو ہمیں نظر نہیں آ رہا۔ کچھ شائع نہیں ہوا۔ دوبارہ کوشش کریں یا ان ریلے کو ہٹا دیں۔',
      one:
          '$relays نے جواب نہیں دیا، اس لیے شائع کرنے پر یہ بیج کسی ایسے بیج کی جگہ لے سکتا ہے جو ہمیں نظر نہیں آ رہا۔ کچھ شائع نہیں ہوا۔ دوبارہ کوشش کریں یا اس ریلے کو ہٹا دیں۔',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'Divine کے ریلے نے جواب نہیں دیا، اس لیے شائع کرنے پر یہ بیج کسی ایسے بیج کی جگہ لے سکتا ہے جو ہمیں نظر نہیں آ رہا۔ کچھ شائع نہیں ہوا۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get badgeEditorRelaysUnreachable =>
      'آپ کے کسی بھی ریلے تک رسائی نہیں ہو سکی، اس لیے کچھ شائع نہیں ہوا۔ اپنا کنکشن چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get badgeEditorDefinitionMissing =>
      'یہ بیج اب آپ کے ریلے پر موجود نہیں، اس لیے اپ ڈیٹ کرنے کو کچھ نہیں ہے۔ ممکن ہے اسے کسی دوسری ایپ میں حذف کر دیا گیا ہو۔';

  @override
  String get relaysManageAction => 'ریلے کا نظم کریں';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays نے جواب نہیں دیا، اس لیے کچھ تبدیل نہیں ہوا۔ دوبارہ کوشش کریں یا ان ریلے کو ہٹا دیں۔',
      one:
          '$relays نے جواب نہیں دیا، اس لیے کچھ تبدیل نہیں ہوا۔ دوبارہ کوشش کریں یا اس ریلے کو ہٹا دیں۔',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'Divine کے ریلے نے جواب نہیں دیا، اس لیے کچھ تبدیل نہیں ہوا۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get relaysUnreachableNothingChanged =>
      'آپ کے کسی بھی ریلے تک رسائی نہیں ہو سکی، اس لیے کچھ تبدیل نہیں ہوا۔ اپنا کنکشن چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get badgeEditorLoadError => 'یہ بیج لوڈ نہیں ہو سکا';

  @override
  String get badgeDetailTitle => 'بیج';

  @override
  String get badgeDetailMadeBy => 'بنانے والا';

  @override
  String get badgeDetailWatchSeriesAction => 'نمایاں لمحات کی سیریز دیکھیں';

  @override
  String get badgeDetailRecipientsTitle => 'دیا گیا';

  @override
  String get badgeDetailNoRecipients => 'ابھی کسی کے پاس نہیں ہے۔';

  @override
  String get badgeDetailAwardAction => 'یہ بیج دیں';

  @override
  String get badgeDetailEditAction => 'بیج میں ترمیم';

  @override
  String get badgeDetailShareAction => 'شیئر کریں';

  @override
  String badgeDetailShareMessage(String link) {
    return 'Divine پر یہ بیج دیکھیں: $link';
  }

  @override
  String get badgeDetailRevokeAction => 'بیج واپس لیں';

  @override
  String get badgeDetailRevokeTitle => 'یہ بیج واپس لیں؟';

  @override
  String get badgeDetailRevokeBody =>
      'یہ ریلے سے کہتا ہے کہ اس شخص کو دیا گیا ایوارڈ ہٹا دیں۔ ریلے انکار کر سکتے ہیں، اور اگر بیج پہلے ہی پروفائل پر لگا ہے تو وہ خود ہٹانے تک وہیں رہے گا۔ دونوں صورتوں میں انہیں اطلاع نہیں دی جاتی۔';

  @override
  String get badgeDetailRevokeSelfBody =>
      'یہ ریلے سے کہتا ہے کہ آپ نے خود کو دیا گیا ایوارڈ ہٹا دیں، اور بیج کو آپ کے پروفائل سے اتار دیتا ہے۔ اگر ریلے حذف کرنے سے انکار کر دیں تو کچھ نہیں بدلتا۔';

  @override
  String get badgeDetailRevokeConfirm => 'واپس لیں';

  @override
  String get badgeDetailRevokeSuccess => 'بیج واپس لے لیا گیا';

  @override
  String get badgeDetailBlockClaimantsAction => 'بیج رکھنے والوں کو بلاک کریں';

  @override
  String get badgeDetailBlockClaimantsTitle => 'بیج رکھنے والوں کو بلاک کریں';

  @override
  String get badgeDetailBlockClaimantsLoadError =>
      'اس بیج کو رکھنے والوں کو لوڈ نہیں کیا جا سکا';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle =>
      'ابھی کوئی یہ بیج نہیں رکھتا';

  @override
  String get badgeDetailBlockClaimantsEmptyBody =>
      'ہمیں فی الحال بلاک کرنے کے لیے کوئی نہیں ملا۔';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count اکاؤنٹس بلاک کریں؟',
      one: '1 اکاؤنٹ بلاک کریں؟',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'اس سے وہ $count اکاؤنٹس بلاک ہو جائیں گے جو ابھی یہ بیج رکھتے ہیں۔ ان کی پوسٹیں آپ کے فیڈز میں نظر نہیں آئیں گی اور انہیں اطلاع نہیں دی جائے گی۔',
      one: 'اس سے وہ اکاؤنٹ بلاک ہو جائے گا جو ابھی یہ بیج رکھتا ہے۔ ان کی پوسٹیں آپ کے فیڈز میں نظر نہیں آئیں گی اور انہیں اطلاع نہیں دی جائے گی۔',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count اکاؤنٹس بلاک کریں',
      one: '1 اکاؤنٹ بلاک کریں',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => 'آئندہ بیج قبول کرنے والوں کو بلاک کریں';

  @override
  String get badgeAutoBlockHelp =>
      'آپ کی واپسی پر یہ آلہ نئے بیج قبول کرنے والوں کو دیکھتا ہے۔ بلاک تمام آلات پر ہم آہنگ ہوتے ہیں۔ حفاظت میں یہ اختیار بند کرنے سے موجودہ بلاک برقرار رہتے ہیں۔';

  @override
  String get badgeAutoBlockEnabled => 'اس بیج کے لیے خودکار بلاک فعال ہے۔';

  @override
  String get badgeDetailBlockClaimantsSuccess =>
      'بیج رکھنے والے بلاک کر دیے گئے';

  @override
  String get badgeDetailBlockClaimantsFailure =>
      'بیج رکھنے والوں کو بلاک نہیں کیا جا سکا';

  @override
  String get badgeDetailLoadError => 'یہ بیج لوڈ نہیں ہو سکا';

  @override
  String get badgeDetailMissing => 'ہمیں یہ بیج کسی ریلے پر نہیں ملا۔';

  @override
  String get badgeDetailActionError => 'یہ کام نہیں ہو سکا';

  @override
  String get badgeAwardTitle => 'بیج دیں';

  @override
  String get badgeAwardPickAction => 'لوگ منتخب کریں';

  @override
  String get badgeAwardManualLabel => 'یا کلیدیں پیسٹ کریں';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => 'کم از کم ایک شخص منتخب کریں۔';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count افراد کو دیں',
      one: '1 شخص کو دیں',
      zero: 'بیج دیں',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => 'دیں';

  @override
  String get badgeAwardToProfileAwarded => 'دے دیا';

  @override
  String get badgeAwardToProfileSuccess => 'بیج دے دیا گیا';

  @override
  String get profileBadgeAwardedBy => 'دینے والا';

  @override
  String get profileBadgeRecipients => 'وصول کنندگان';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '+$count مزید';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return '$name بیج';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => 'بیج';

  @override
  String get profileBadgeFooterBody =>
      'بیجز چھوٹے انعامات ہیں جو کوئی بھی Nostr پر بنا سکتا ہے۔ کسی دوست، تخلیق کار، یا اس شخص کو دیں جس نے آپ کا دن بنا دیا۔';

  @override
  String get profileBadgeFooterLink => 'اپنا بیج بنائیں';

  @override
  String get minorAccountReviewWelcomePageTitle => 'خاندانی رہنما';

  @override
  String get minorAccountReviewWelcomeTitle =>
      'ابھی 16 کے نہیں؟ کوئی بات نہیں۔';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle => 'ہمیں ایک اور قدم درکار ہے';

  @override
  String get minorAccountReviewModerationBody =>
      'ہمیں اس اکاؤنٹ کا قریب سے جائزہ لینے کو کہا گیا کیونکہ ممکن ہے یہ کسی 16 سال سے کم شخص کا ہو۔ یہ عمل اگلے قدموں کو نجی رکھتا ہے اور آپ کو آپ کی عمر کے مطابق صحیح راستہ دکھاتا ہے۔';

  @override
  String get minorAccountReviewRulesTitle => 'قواعد ہر جگہ ایک جیسے نہیں ہیں';

  @override
  String get minorAccountReviewRulesBody =>
      'مختلف ممالک اور علاقے نوجوانوں کے سوشل میڈیا استعمال سے مختلف طریقے سے نمٹتے ہیں۔ اسی لیے ہم خاندانوں سے کہتے ہیں کہ آہستہ چلیں، حقائق چیک کریں، اور اگلا قدم مل کر منتخب کریں۔';

  @override
  String get minorAccountReviewApproachTitle =>
      'Divine اس بارے میں کیا سوچتا ہے';

  @override
  String get minorAccountReviewApproachBody =>
      'ہمارے خیال میں صحت مند ٹیک عادات رک کر سوچنے اور توجہ کو بہتر چیزوں کی طرف موڑنے سے آتی ہیں، بچوں پر جاسوسی کرنے یا والدین کو نگران بنا دینے سے نہیں۔ تحقیق بھی اسی کی تائید کرتی ہے۔';

  @override
  String get minorAccountReviewLearnMoreTitle => 'خاندانوں کے لیے مزید';

  @override
  String get minorAccountReviewKidsPolicyCta =>
      'Divine کی بچوں کی پالیسی پڑھیں';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      'عملی مشوروں، بات چیت کے ٹولز اور نوجوانوں کے محفوظ سوشل میڈیا استعمال میں مدد کے وسائل کے لیے Divine خاندانی رہنما دیکھیں۔';

  @override
  String get minorAccountReviewFamilyResourcesCta =>
      'خاندانی رہنما اور مشورے حاصل کریں';

  @override
  String get minorAccountReviewFooter =>
      'اگر آپ 16 سال یا زیادہ کے ہیں اور غلطی سے یہاں بھیج دیے گئے ہیں، تو Divine سپورٹ سے رابطہ کریں تاکہ کوئی حقیقی شخص جائزہ لے سکے۔';

  @override
  String get minorAccountReviewTitle => 'اکاؤنٹ جائزہ';

  @override
  String get minorAccountReviewCheckingStatusTitle =>
      'اکاؤنٹ اسٹیٹس چیک ہو رہا ہے...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'براہ کرم انتظار کریں، ہم اس اکاؤنٹ کی موجودہ جائزہ صورتحال کی تصدیق کر رہے ہیں۔';

  @override
  String get minorAccountReviewDefaultTitle => 'اکاؤنٹ جائزہ درکار ہے';

  @override
  String get minorAccountReviewDefaultBody =>
      'اس اکاؤنٹ کے عام طور پر Divine استعمال کرنے سے پہلے ہمیں اس کا جائزہ لینا ہوگا۔';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'کیس ID: $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'کیس ID';

  @override
  String get minorAccountReviewRestrictionsTitle => 'ابھی کیا محدود ہے';

  @override
  String get minorAccountReviewRestrictionPosting =>
      'پوسٹنگ اور اشاعت روکی گئی ہے';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'تبصرے، پسند، ریپوسٹ اور فالو روکے گئے ہیں';

  @override
  String get minorAccountReviewRestrictionMessaging =>
      'عام پیغامات شروع کرنے یا ان کا جواب دینے پر روک ہے';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'سپورٹ اور آپ کا موڈریشن پیغام دستیاب رہتے ہیں';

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
  String get minorAccountReviewOpenModerationMessage => 'موڈریشن پیغام کھولیں';

  @override
  String get minorAccountReviewOpenReviewPage => 'جائزہ صفحہ کھولیں';

  @override
  String get minorAccountReviewCheckAgain => 'دوبارہ چیک کریں';

  @override
  String get minorAccountReviewLogOut => 'لاگ آؤٹ';

  @override
  String get minorAccountReviewNextStepTitle => 'اگلا قدم';

  @override
  String get minorAccountReviewNextStepBody =>
      'اگر اس جائزے میں مدد چاہیے تو مدد کا مرکز یا اپنا موڈریشن پیغام کھولیں۔';

  @override
  String get minorAccountReviewInProgressTitle => 'جائزہ جاری ہے';

  @override
  String get minorAccountReviewInProgressBody =>
      'فی الحال ہمارے پاس درکار سب کچھ ہے۔ عام اکاؤنٹ رسائی بحال کرنے سے پہلے ہماری ٹیم اس کیس کا جائزہ لے رہی ہے۔';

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
  String get minorAccountReviewUnder13Title => '13 سال سے کم کے اکاؤنٹس';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'اگر یہ اکاؤنٹ کسی 13 سال سے کم شخص کا ہے، تو والدین یا سرپرست کو $supportEmail پر ای میل کرنی ہوگی اور کیس ID شامل کرنی ہوگی۔';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle =>
      'ہم ابھی آپ کو اکاؤنٹ نہیں دے سکتے';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine 13 سال سے کم بچوں کے لیے نہیں بنا، اور دنیا بھر کے سوشل میڈیا قواعد ہمارے ہاتھ باندھ دیتے ہیں۔\n\nانٹرنیٹ پر بہت سی چیزیں آپ کو اپنی مرضی کی چیز پانے کے لیے جھوٹ بولنے پر ابھارتی ہیں، اور ہمیں یہ ناپسند ہے۔ یہ زندگی کے لیے غلط سبق ہے، اور ہم یہاں آپ کو یہ سبق نہیں سکھائیں گے۔';

  @override
  String get minorAccountReviewUnder13FamilyTitle =>
      'آپ کا خاندان اس کے بجائے کیا کر سکتا ہے';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      'والدین یا سرپرست اکاؤنٹ سنبھال سکتے ہیں اور پوسٹنگ کر سکتے ہیں، اور آپ بالکل ان کے ساتھ ویڈیوز میں ہو سکتے ہیں۔ ہم چاہتے ہیں کہ خاندان Divine سے جس طرح ان کے لیے ٹھیک ہو لطف انداز ہوں۔';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => 'جب آپ 13 کے ہوں';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'آپ کے رہنے کی جگہ کے قواعد کے مطابق، ممکن ہے آپ واپس آ کر اپنے اکاؤنٹ کے لیے درخواست دے سکیں۔ اس صورت میں، اگر آپ کی عمر 13 سے 15 کے درمیان ہے، تو آپ کو والدین یا سرپرست کی اجازت درکار ہوگی۔';

  @override
  String get minorAccountReviewUnder13HonestyTitle =>
      'ہم آپ سے صرف \'واپس جائیں\' کیوں نہیں کہتے';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'انٹرنیٹ کا ایک بڑا حصہ ایسے بنا ہے جو لوگوں کو دروازہ پار کرنے کے لیے کچھ بھی کہہ دینے پر انعام دیتا ہے۔ ہم نہیں سمجھتے کہ یہ ٹھیک ہے۔ ہاں، آپ واپس جا کر کہہ سکتے ہیں کہ آپ اپنی عمر سے بڑے ہیں، لیکن یہ ایمانداری نہیں ہوگی، اور ہم آپ کو اپنی مرضی کی چیز پانے کے لیے جھوٹ بولنا نہیں سکھائیں گے۔';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      'ہم نوجوانوں کی مدد کرنا چاہتے ہیں کہ وہ Divine ایسے طریقوں سے استعمال کریں جو ان کے لیے اور ان کے اردگرد کے لوگوں کے لیے صحت مند اور مثبت ہوں۔ ہمیں ان قوانین کی بھی پابندی کرنی ہے جو مختلف جگہوں پر مختلف ہیں۔ تو اگر آپ 13 سال سے کم ہیں، تو جواب یہ ہے کہ آج آپ اپنا اکاؤنٹ نہیں بنا سکتے۔';

  @override
  String get minorAccountReviewParentSupportInstructions =>
      'والدین کی سپورٹ ہدایات';

  @override
  String get minorAccountReviewErrorTitle =>
      'ہم آپ کے اکاؤنٹ جائزہ کی صورتحال لوڈ نہیں کر سکے۔';

  @override
  String get minorAccountReviewErrorBody =>
      'براہ کرم تھوڑی دیر میں دوبارہ کوشش کریں۔';

  @override
  String get minorAccountReviewTryAgain => 'دوبارہ کوشش کریں';

  @override
  String get minorAccountReviewBackToReview => 'اکاؤنٹ جائزہ پر واپس';

  @override
  String get minorAccountReviewUnder13SupportTitle => 'والدین کی سپورٹ';

  @override
  String get minorAccountReviewUnder13Heading =>
      'کسی والد یا سرپرست کو Divine سے رابطہ کرنا ہوگا';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      '13 سال سے کم ہونے کے امکان والے اکاؤنٹس کے لیے، اگلا قدم والدین یا سرپرست کا ای میل سے رابطہ ہے۔';

  @override
  String get minorAccountReviewSupportEmailLabel => 'سپورٹ ای میل';

  @override
  String get minorAccountReviewCopySupportEmail => 'سپورٹ ای میل کاپی کریں';

  @override
  String get minorAccountReviewSupportEmailCopied => 'سپورٹ ای میل کاپی ہو گئی';

  @override
  String get minorAccountReviewCopyCaseId => 'کیس ID کاپی کریں';

  @override
  String get minorAccountReviewCaseIdCopied => 'کیس ID کاپی ہو گئی';

  @override
  String get minorAccountReviewUnavailable => 'دستیاب نہیں';

  @override
  String get minorAccountReviewUnder13Instructions =>
      'والدین یا سرپرست سے کہیں کہ وہ کیس ID شامل کریں اور بتائیں کہ وہ اس اکاؤنٹ جائزے کے بارے میں Divine سے رابطہ کر رہے ہیں۔';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return 'کیس $caseId کے لیے 13 سال سے کم اکاؤنٹ جائزہ';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'Divine سپورٹ، السلام علیکم،\n\nمیں 13 سال سے کم بچے کا والد یا سرپرست ہوں اور میں اکاؤنٹ جائزہ کیس $caseId کے بارے میں Divine سے رابطہ کر رہا/رہی ہوں۔\n\nشکریہ۔';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle =>
      'نابالغ اکاؤنٹ جائزہ سیمولیشن';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => 'موجودہ حالت';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return 'محدود ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'فعال';

  @override
  String get devOptionsMinorReviewStateLoading => 'لوڈ ہو رہا ہے...';

  @override
  String get devOptionsMinorReviewStateError => 'حالت لوڈ کرنے میں خرابی';

  @override
  String get devOptionsMinorReviewClearTitle => 'سیمولیشن اووررائیڈ صاف کریں';

  @override
  String get devOptionsMinorReviewClearSubtitle =>
      'دوبارہ بیک اینڈ یا ڈیفالٹ فعال حالت استعمال کریں';

  @override
  String get devOptionsMinorReviewTeenTitle => '13-15 جائزہ کیس سیمولیٹ کریں';

  @override
  String get devOptionsMinorReviewTeenSubtitle =>
      'والدین رابطہ راستے والا محدود اکاؤنٹ';

  @override
  String get devOptionsMinorReviewUnder13Title =>
      '13 سال سے کم سپورٹ کیس سیمولیٹ کریں';

  @override
  String get devOptionsMinorReviewUnder13Subtitle =>
      'صرف والدین ای میل ہدایات والا محدود اکاؤنٹ';

  @override
  String get devOptionsMinorReviewClearedToast =>
      'نابالغ اکاؤنٹ جائزہ سیمولیشن صاف ہو گئی';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      'سیمولیٹ شدہ 13 سال سے کم سپورٹ کیس فعال';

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
  String get devOptionsProtectedMinorSimulationTitle => 'محفوظ نابالغ سیمولیشن';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => 'موجودہ حالت';

  @override
  String get devOptionsProtectedMinorStateProtected => 'محفوظ نابالغ (13-15)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => 'محفوظ نہیں';

  @override
  String get devOptionsProtectedMinorStateLoading => 'لوڈ ہو رہا ہے…';

  @override
  String get devOptionsProtectedMinorStateError => 'حالت پڑھنے میں خرابی';

  @override
  String get devOptionsProtectedMinorOverrideNone =>
      'کوئی اووررائیڈ نہیں (اصل اکاؤنٹ حالت)';

  @override
  String get devOptionsProtectedMinorOverrideProtected =>
      'اووررائیڈ: زبردستی محفوظ';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected =>
      'اووررائیڈ: زبردستی غیر محفوظ';

  @override
  String get devOptionsProtectedMinorSimulateTitle =>
      'محفوظ نابالغ سیمولیٹ کریں (13-15)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      '#175/#176 تحفظات کی QA کے لیے محفوظ نابالغ حالت پر مجبور کریں';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle =>
      'غیر نابالغ سیمولیٹ کریں';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      'غیر محفوظ پر مجبور کریں (واضح منفی، بلا اووررائیڈ سے مختلف)';

  @override
  String get devOptionsProtectedMinorClearTitle => 'اووررائیڈ صاف کریں';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'اصل Keycast چلنے والی اکاؤنٹ حالت پر واپس جائیں';

  @override
  String get devOptionsProtectedMinorEnabledToast =>
      'محفوظ نابالغ حالت زبردستی فعال';

  @override
  String get devOptionsProtectedMinorNonMinorToast =>
      'محفوظ نابالغ حالت زبردستی بند';

  @override
  String get devOptionsProtectedMinorClearedToast =>
      'محفوظ نابالغ اووررائیڈ صاف ہو گیا';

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
  String get commentsRecordVideoButtonLabel => 'ویڈیو تبصرہ ریکارڈ کریں';

  @override
  String get commentsOpenVideoLabel => 'ویڈیو تبصرہ کھولیں';

  @override
  String get commentsMuteVideoReplyLabel => 'ویڈیو جواب میوٹ کریں';

  @override
  String get commentsUnmuteVideoReplyLabel => 'ویڈیو جواب ان میوٹ کریں';

  @override
  String get commentsOpenReplyParentLabel => 'وہ ویڈیو کھولیں جس کا یہ جواب ہے';

  @override
  String get commentsReplyParentSectionTitle => 'کے جواب میں';

  @override
  String commentsReplyParentLabel(String target) {
    return '$target کا جواب';
  }

  @override
  String get commentsReplyParentFallbackLabel => 'ویڈیو کا جواب';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return 'تصدیق شدہ $platform اکاؤنٹ: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => 'تصدیق شدہ اکاؤنٹس';

  @override
  String get profileEditGetVerifiedCta => 'تصدیق حاصل کریں';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'اپنے سوشل میڈیا اکاؤنٹس جوڑیں تاکہ لوگ جانیں کہ یہ واقعی آپ ہیں۔';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'ویب سائٹ دیکھیں: $url';
  }

  @override
  String get profileCouldNotOpenWebsite => 'ویب سائٹ نہیں کھل سکی';

  @override
  String get videoMetadataEditCoverTitle => 'کور میں ترمیم کریں';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel =>
      'کور کی تبدیلیاں مسترد کریں';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      'منتخب فریم کو ویڈیو کور کے طور پر استعمال کریں';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'کور فریم منتخب کرنے کے لیے ویڈیو میں آگے پیچھے جائیں';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return 'قسط $number از $count';
  }

  @override
  String get videoEditorSeriesAddCut => 'یہاں کاٹیں';

  @override
  String get videoEditorSeriesRemoveCut => 'کٹ ہٹائیں';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return 'قسط $first اور قسط $second کے درمیان کٹ';
  }

  @override
  String get videoRecorderSixtySecondsMode => '60s سیریز';

  @override
  String get videoRecorderSixtySecondsTitle => 'ایک منٹ، اقساط میں';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'Divine ویڈیوز زیادہ سے زیادہ 6.3 سیکنڈ کی ہوتی ہیں، اس لیے آپ کا منٹ اقساط میں کاٹا جاتا ہے جو ترتیب سے ایک سیریز کے طور پر پوسٹ ہوتی ہیں۔ مختلف کٹ چاہییں؟ ایڈیٹر میں کٹ کھسکائیں یا مزید شامل کریں۔';

  @override
  String get videoMetadataTagsPickerSearchHint => 'ٹیگز تلاش یا شامل کریں';

  @override
  String get videoMetadataTagsPickerEmptyHint =>
      'لوگوں کی آپ کی ویڈیو دریافت کرنے میں مدد کے لیے ٹیگز شامل کریں';

  @override
  String get videoMetadataTagsPickerNoResults => 'کوئی میلتا ٹیگ نہیں';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'ہیش ٹیگ زیادہ سے زیادہ $max حروف کے ہو سکتے ہیں۔',
      one: 'ہیش ٹیگ زیادہ سے زیادہ $max حرف کے ہو سکتے ہیں۔',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'آپ زیادہ سے زیادہ $max ہیش ٹیگ شامل کر سکتے ہیں۔',
      one: 'آپ زیادہ سے زیادہ $max ہیش ٹیگ شامل کر سکتے ہیں۔',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'آپ زیادہ سے زیادہ $max ہیش ٹیگ شامل کر سکتے ہیں۔',
      one: 'آپ زیادہ سے زیادہ $max ہیش ٹیگ شامل کر سکتے ہیں۔',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'جگہ بنانے کے لیے $count ہٹا دیں۔',
      one: 'جگہ بنانے کے لیے ایک ہٹا دیں۔',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$max میں سے $count حروف',
      one: '$max میں سے $count حرف',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return '\"#$tag\" شامل کریں';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag، آپ کی ویڈیو کے ایک اسٹیکر سے';
  }

  @override
  String get authUnder16Prefix => 'ابھی 16 کے نہیں؟ کوئی بات نہیں۔ ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'یہ ہے وجہ';

  @override
  String get generalSettingsHoldToRecord => 'دبا کر ریکارڈ کریں';

  @override
  String get generalSettingsHoldToRecordSubtitle =>
      'دبا کر رکھنے پر ریکارڈنگ شروع ہو، چھوڑنے پر رک جائے';

  @override
  String get settingsBackUpRecordings => 'ریکارڈنگز کا گیلری میں بیک اپ';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      'ہر نئی ریکارڈنگ کی ایک کاپی آپ کی گیلری میں محفوظ کرتا ہے۔ دوسری ایپس اور کلاؤڈ فوٹو بیک اپس اسے وہاں دیکھ سکتے ہیں۔';

  @override
  String get settingsMirrorFrontCamera => 'سامنے والے کیمرے کو مرر کریں';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      'سامنے والے کیمرے کے کلپس کو ویسے ہی محفوظ کرتا ہے جیسے پیش نظارہ میں نظر آتے ہیں۔ شاٹ میں موجود تحریر الٹی نظر آئے گی۔';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ویڈیوز آپ کے پروفائل پر شائع ہو گئیں',
      one: 'ویڈیو آپ کے پروفائل پر شائع ہو گئی',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'پیغام بھیجیں';

  @override
  String get emojiPickerSearchHint => 'تلاش';

  @override
  String get emojiCategoryRecent => 'حالیہ';

  @override
  String get emojiCategorySmileys => 'اسمائیلی اور لوگ';

  @override
  String get emojiCategoryAnimals => 'جانور اور قدرت';

  @override
  String get emojiCategoryFood => 'کھانا اور مشروبات';

  @override
  String get emojiCategoryActivities => 'سرگرمیاں';

  @override
  String get emojiCategoryTravel => 'سفر اور مقامات';

  @override
  String get emojiCategoryObjects => 'اشیاء';

  @override
  String get emojiCategorySymbols => 'علامتیں';

  @override
  String get emojiCategoryFlags => 'جھنڈے';

  @override
  String get videoEditorMarkerLabel => 'مارکر';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel =>
      'ٹائم لائن مارکر شامل کریں';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel =>
      'ٹائم لائن مارکر ہٹائیں';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      'پلے ہیڈ پر مارکر ہٹائیں';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => 'مارکر حذف کریں؟';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'یہ مارکر ٹائم لائن سے ہٹا دے گا۔ آپ کی ترمیم محفوظ رہے گی۔';

  @override
  String get videoEditorVolumeLongPressHint =>
      'تمام ٹریکس میوٹ یا ان میوٹ کریں';

  @override
  String get videoEditorSplitFailed =>
      'تقسیم ناکام۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get videoEditEditSubtitles => 'سب ٹائٹلز میں ترمیم کریں';

  @override
  String get subtitleEditorTitle => 'سب ٹائٹلز میں ترمیم کریں';

  @override
  String get subtitleEditorSave => 'محفوظ کریں';

  @override
  String get subtitleEditorProcessing =>
      'سب ٹائٹلز ابھی بن رہے ہیں۔ تھوڑی دیر میں دیکھیں۔';

  @override
  String get subtitleEditorNoSpeech =>
      'اس ویڈیو میں کوئی گفتگو نہیں ملی، اس لیے سب ٹائٹل بنانے کے لیے کچھ نہیں ہے۔';

  @override
  String get subtitleEditorWriteOwn => 'خود لکھیں';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'اس ویڈیو میں پہلے سے سب ٹائٹلز موجود ہیں۔ اگر آپ نئے لکھیں گے تو محفوظ کرنے پر وہ پرانے سب ٹائٹلز کی جگہ لے لیں گے۔';

  @override
  String get subtitleEditorAddCue => 'ایک لائن شامل کریں';

  @override
  String get subtitleEditorRemoveCue => 'یہ لائن ہٹائیں';

  @override
  String get subtitleEditorPreviewUnavailable =>
      'ویڈیو ابھی نہیں چل سکتی، لیکن آپ پھر بھی کیپشنز درست کر سکتے ہیں۔';

  @override
  String get subtitleEditorPlayPreview => 'ویڈیو چلائیں';

  @override
  String get subtitleEditorPausePreview => 'ویڈیو روکیں';

  @override
  String get subtitleEditorInvalidHint =>
      'ہر لائن میں متن اور شروع کے بعد اختتام ہونا چاہیے۔';

  @override
  String get subtitleEditorLoadError =>
      'سب ٹائٹلز لوڈ نہیں ہو سکے۔ دوبارہ کوشش کریں۔';

  @override
  String get subtitleEditorSaveSuccess => 'سب ٹائٹلز اپڈیٹ ہو گئے';

  @override
  String get subtitleEditorSaveError =>
      'سب ٹائٹلز محفوظ نہیں ہو سکے۔ دوبارہ کوشش کریں۔';

  @override
  String get subtitleEditorRetry => 'دوبارہ کوشش کریں';

  @override
  String get subtitleEditorCueHint => 'کیپشن متن';

  @override
  String get imageCropEditorRotateLabel => 'گھمائیں';

  @override
  String get imageCropEditorFlipLabel => 'پلٹیں';

  @override
  String get imageCropEditorResetLabel => 'ری سیٹ';

  @override
  String get imageCropEditorCloseSemanticLabel => 'کراپنگ منسوخ کریں';

  @override
  String get imageCropEditorDoneSemanticLabel => 'کراپ لاگو کریں';

  @override
  String get imageCropEditorProcessing => 'کراپ لاگو ہو رہا ہے…';

  @override
  String get backgroundUploadNotificationTitle => 'ویڈیو اپلوڈ ہو رہی ہے';

  @override
  String get monetizationSettingsTitle => 'کریئیٹر سپورٹ';

  @override
  String get monetizationSettingsSubtitle => 'ٹپ اور سبسکرپشن لنکس شامل کریں';

  @override
  String get monetizationSettingsIntroTitle => 'صرف بیرونی لنکس';

  @override
  String get monetizationSettingsIntroBody =>
      'کریئیٹر کنٹرولڈ منزلیں شامل کریں۔ Divine کبھی بھی ان لنکس سے پیمنٹ نہیں سنبھالتا یا ان ایپ مواد نہیں کھولتا۔';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    return 'آپ کے پروفائل پر $count فعال لنکس';
  }

  @override
  String get monetizationSettingsTipSection => 'ٹپ بھیجیں';

  @override
  String get monetizationSettingsSubscriptionSection => 'سبسکرائب / سپورٹ';

  @override
  String get monetizationSettingsSave => 'سپورٹ لنکس محفوظ کریں';

  @override
  String get monetizationSettingsSaving => 'محفوظ ہو رہے ہیں...';

  @override
  String get monetizationSettingsSaved => 'سپورٹ لنکس اپڈیٹ ہو گئے';

  @override
  String get monetizationSettingsSaveFailed =>
      'سپورٹ لنکس محفوظ نہیں ہو سکے۔ اپنا کنکشن چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get monetizationSettingsErrorEmpty => 'ہینڈل یا URL شامل کریں۔';

  @override
  String get monetizationSettingsErrorInvalid => 'یہ لنک ٹھیک نہیں لگتا۔';

  @override
  String get monetizationSettingsErrorWrongProvider =>
      'اسی فراہم کنندہ کا لنک استعمال کریں۔';

  @override
  String get monetizationSettingsHintCashApp => '\$cashtag یا cash.app لنک';

  @override
  String get monetizationSettingsHintPayPal => 'PayPal.me ہینڈل یا لنک';

  @override
  String get monetizationSettingsHintVenmo => 'Venmo ہینڈل یا لنک';

  @override
  String get monetizationSettingsHintPatreon => 'Patreon ہینڈل یا لنک';

  @override
  String get monetizationSettingsHintSubstack => 'Substack ڈومین یا لنک';

  @override
  String get monetizationSettingsHintMedium => 'Medium ہینڈل یا لنک';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'Open Collective سلگ یا لنک';

  @override
  String get profileSupportSheetTitle => 'اس کریئیٹر کی سپورٹ کریں';

  @override
  String get profileSupportSheetBody =>
      'یہ لنکس Divine سے باہر کھلتے ہیں۔ یہاں کچھ بھی ایپ میں مواد نہیں کھولتا۔';

  @override
  String get profileSupportTipSection => 'ٹپ بھیجیں';

  @override
  String get profileSupportSubscriptionSection => 'سبسکرائب / سپورٹ';

  @override
  String get profileSupportButtonLabel => 'سپورٹ';

  @override
  String get monetizationTipsSettingsTitle => 'ٹپس';

  @override
  String get monetizationTipsSettingsSubtitle => 'اختیاری ٹپ لنکس شامل کریں';

  @override
  String get monetizationTipsSettingsIntroTitle => 'صرف اختیاری ٹپس';

  @override
  String get monetizationTipsSettingsIntroBody =>
      'ٹپس صارف سے صارف کے اختیاری تحفے ہیں۔ یہ Divine میں مواد، سبسکرپشنز، فیچرز، رینکنگ، نمائش یا رسائی نہیں کھولتی ہیں۔';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    return 'آپ کے پروفائل پر $count فعال ٹپ لنکس';
  }

  @override
  String get monetizationTipsSettingsSave => 'ٹپ لنکس محفوظ کریں';

  @override
  String get monetizationTipsSettingsSaved => 'ٹپ لنکس اپڈیٹ ہو گئے';

  @override
  String get profileTipButtonLabel => 'ٹپ';

  @override
  String get profileTipSheetTitle => 'اس کریئیٹر کو ٹپ دیں';

  @override
  String get profileTipSheetBody =>
      'ٹپس Divine سے باہر کھلتی ہیں۔ یہ اختیاری ہیں اور Divine میں مواد، سبسکرپشنز، فیچرز یا رسائی نہیں کھولتی ہیں۔';

  @override
  String get settingsStorageTitle => 'اسٹوریج';

  @override
  String get settingsStorageUsedByDivine => 'Divine کا استعمال';

  @override
  String get settingsStorageCacheLegend => 'کیش';

  @override
  String get settingsStorageOtherLegend => 'دیگر ایپس اور سسٹم';

  @override
  String get settingsStorageFreeLegend => 'خالی جگہ';

  @override
  String get settingsStorageFreeUpSpace => 'جگہ خالی کریں';

  @override
  String settingsStorageFreeUpButton(String size) {
    return '$size خالی کریں';
  }

  @override
  String get settingsStorageFreeUpHint =>
      'آپ کی کلپس اور ڈرافٹس محفوظ رہیں گے۔';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return '$size خالی کریں؟';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'یہ کیش شدہ ویڈیوز، تھمب نیلز اور وہ فائلیں حذف کر دے گا جو اب کوئی کلپ یا ڈرافٹ استعمال نہیں کرتا۔ آپ کی کلپس اور ڈرافٹس محفوظ رہیں گے۔';

  @override
  String get settingsStorageFreeUpConfirmAction => 'خالی کریں';

  @override
  String settingsStorageFreedUp(String size) {
    return '$size خالی ہو گئی';
  }

  @override
  String get settingsStorageVideoCacheTitle => 'ویڈیو کیش';

  @override
  String get settingsStorageVideoCacheDescription =>
      'آپ جو ویڈیوز دیکھتے ہیں وہ کچھ دیر کے لیے محفوظ رہتی ہیں تاکہ اگلی بار فوراً چلیں۔';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return 'خودکار، زیادہ سے زیادہ $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return 'زیادہ سے زیادہ $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => 'مسائل حل کریں';

  @override
  String get settingsStorageFixProblemsSubtitle =>
      'اپنی کلپس چیک کریں یا ایپ ڈیٹا ری سیٹ کریں';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کلپس چل نہیں سکتیں',
      one: '$count کلپ چل نہیں سکتی',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle =>
      'ویڈیو فائل موجود نہیں۔ ہٹانے کے لیے ٹیپ کریں۔';

  @override
  String settingsStorageTrashTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حذف شدہ کلپس',
      one: '$count حذف شدہ کلپ',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'ابھی بھی $size استعمال میں۔ ٹریش خالی کرنے کے لیے ٹیپ کریں۔';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'اس میں اس ڈیوائس پر آپ کے دوسرے اکاؤنٹس کی کلپس بھی شامل ہیں۔';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ریکارڈنگز آپ کی لائبریری میں نہیں ہیں',
      one: '$count ریکارڈنگ آپ کی لائبریری میں نہیں ہے',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '$size استعمال میں۔ حذف کرنے کے لیے ٹیپ کریں۔';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ریکارڈنگز حذف کریں؟',
      one: '$count ریکارڈنگ حذف کریں؟',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'کوئی کلپ یا ڈرافٹ یہ ریکارڈنگز استعمال نہیں کرتا، لیکن یہ اب بھی آپ کی ویڈیوز ہیں۔ حذف کرنے سے $size خالی ہو جائے گی۔ اسے واپس نہیں لیا جا سکتا۔',
      one:
          'کوئی کلپ یا ڈرافٹ یہ ریکارڈنگ استعمال نہیں کرتا، لیکن یہ اب بھی آپ کی ویڈیو ہے۔ حذف کرنے سے $size خالی ہو جائے گی۔ اسے واپس نہیں لیا جا سکتا۔',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => 'ریکارڈنگز حذف ہو گئیں';

  @override
  String get settingsStorageChecking => 'چیک ہو رہا ہے…';

  @override
  String get settingsStorageMeasuring => 'ناپا جا رہا ہے…';

  @override
  String get settingsStorageContentSectionTitle => 'آپ کی کلپس اور ڈرافٹس';

  @override
  String get settingsStorageLibraryDescription =>
      'ٹوٹی ہوئی کلپس چیک کریں جن کی ویڈیو فائل غائب ہے۔';

  @override
  String get settingsStorageScanButton => 'لائبریری چیک کریں';

  @override
  String get settingsStorageLibraryHealthy => 'کوئی ٹوٹی ہوئی کلپ نہیں ملی';

  @override
  String get settingsStorageBrokenClipsRemoved => 'ٹوٹی ہوئی کلپس ہٹا دی گئیں';

  @override
  String get settingsStorageError => 'کچھ غلط ہو گیا';

  @override
  String get settingsStorageMaxVideoCacheLabel => 'زیادہ سے زیادہ ویڈیو کیش';

  @override
  String get settingsStorageAutoCacheTitle => 'سائز خودکار طور پر طے کریں';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'آپ کا فون بھرنے کے ساتھ یہ چھوٹا ہوتا جاتا ہے تاکہ اسٹوریج میں جگہ خالی رکھنے میں مدد ملے۔';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return 'ویڈیوز کے لیے $size تک استعمال ہو رہا ہے';
  }

  @override
  String get settingsStorageAutoCacheLowSpace =>
      'معمول سے چھوٹا کیونکہ آپ کے فون میں جگہ کم ہے';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ $count ویڈیوز';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle =>
      'ٹوٹی ہوئی کلپس ہٹائیں؟';

  @override
  String get settingsStorageRepairDescription =>
      'اگر ایپ بار بار بند ہو رہی ہے یا عجیب چل رہی ہے تو مقامی ڈیٹا ری سیٹ کرنے سے عموماً مسئلہ حل ہو جاتا ہے۔ آپ کی کلپس اور ڈرافٹس محفوظ رہیں گے۔';

  @override
  String get settingsStorageRepairButton => 'ایپ ڈیٹا ری سیٹ کریں';

  @override
  String get settingsStorageRepairConfirmTitle => 'ایپ ڈیٹا ری سیٹ کریں؟';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'اس سے کیش شدہ فیڈ ڈیٹا اور عارضی فائلیں مٹ جائیں گی۔ آپ کی کلپس، ڈرافٹس، ترتیبات اور لاگ اِن رہیں گے، لیکن بعد میں ایپ دوبارہ شروع کرنی ہوگی۔';

  @override
  String settingsStorageRepairFootprint(String size) {
    return '$size حذف ہو جائے گا';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'ری سیٹ';

  @override
  String get settingsStorageRepairInProgress => 'ری سیٹ ہو رہا ہے…';

  @override
  String get settingsStorageRepairSuccess =>
      'ہو گیا — مکمل کرنے کے لیے ایپ دوبارہ شروع کریں۔';

  @override
  String get settingsStorageRepairFailure =>
      'سب کچھ ری سیٹ نہیں ہو سکا۔ دوبارہ شروع کرنے کے بعد کوشش کریں۔';

  @override
  String get nostrSettingsSignatureVerification => 'دستخط کی تصدیق';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'منتخب کریں کہ Divine ریلے ایونٹ دستخط کب چیک کرے۔ ایونٹ IDs ہمیشہ پہلے جانچے جاتے ہیں۔';

  @override
  String get nostrSettingsSignatureVerificationAll => 'تمام ریلے';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      'سب سے محفوظ۔ ہر ریلے ایونٹ دستخط کی تصدیق کریں۔';

  @override
  String get nostrSettingsSignatureVerificationUntrusted =>
      'غیر قابلِ اعتبار ریلے';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      'آپ کے کنفیگرڈ پول میں موجود ریلے کی جانچ چھوڑ دیں۔';

  @override
  String get nostrSettingsSignatureVerificationNonDivine => 'غیر Divine ریلے';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'Divine ریلے پر بھروسہ کریں، باقی کی تصدیق کریں۔';

  @override
  String get settingsCrosspostingTitle => 'کراس پوسٹنگ';

  @override
  String get settingsCrosspostingSubtitle =>
      'اپنی ویڈیوز دوسرے پلیٹ فارمز پر شیئر کریں';

  @override
  String get crosspostingSignInRequired =>
      'کراس پوسٹنگ کا انتظام کرنے کے لیے Divine سے سائن ان کریں';

  @override
  String get crosspostingLoadFailed =>
      'آپ کی کراس پوسٹنگ ترتیبات لوڈ نہیں ہو سکیں';

  @override
  String get crosspostingNoPlatforms =>
      'اس وقت کوئی کراس پوسٹنگ پلیٹ فارم دستیاب نہیں';

  @override
  String get crosspostingRetry => 'دوبارہ کوشش کریں';

  @override
  String get crosspostingNotConnected => 'منسلک نہیں';

  @override
  String get crosspostingConnected => 'منسلک';

  @override
  String get crosspostingNeedsReconnect => 'دوبارہ منسلک کرنا ہوگا';

  @override
  String get crosspostingConnect => 'منسلک کریں';

  @override
  String get crosspostingReconnect => 'دوبارہ منسلک کریں';

  @override
  String get crosspostingDisconnect => 'منقطع کریں';

  @override
  String get crosspostingModeOff => 'بند';

  @override
  String get crosspostingModeManual => 'دستی';

  @override
  String get crosspostingModeManualSubtitle =>
      'آپ ہر ویڈیو کے لیے خود منتخب کریں';

  @override
  String get crosspostingModeAutomatic => 'خودکار';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'آئندہ ویڈیوز خودکار طور پر پوسٹ ہوں گی — صرف وہ جو آپ اسے آن کرنے کے بعد شائع کریں';

  @override
  String get crosspostingNotConnectedError =>
      'یہ کیسے پوسٹ کرتا ہے، بدلنے کے لیے پہلے اس پلیٹ فارم کو منسلک کریں۔';

  @override
  String get crosspostingGenericError => 'کچھ غلط ہو گیا۔ دوبارہ کوشش کریں۔';

  @override
  String get crosspostingCallbackTimeoutError =>
      'سائن ان صفحے سے کوئی جواب نہیں آیا۔ اگر آپ نے وہاں منسلک کر لیا ہے تو ریفریش کریں — ہو سکتا ہے آپ کا اکاؤنٹ پہلے ہی منسلک ہو۔';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return '$platform منسلک ہو گیا';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return '$platform منسلک نہیں ہو سکا';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return '$platform پر کنکشن منسوخ کر دیا گیا';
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
      'سپورٹرز کو ویڈیوز اور چیٹ کے لیے اضافی اسٹیکر پیک ملتے ہیں۔';

  @override
  String get supporterJoinLabel => 'سپورٹر بنیں';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name ایک $badge ہیں';
  }

  @override
  String get supporterLightboxBadge => 'Divine سپورٹر';

  @override
  String get supporterLightboxBody =>
      'زیادہ کھلے اور تخلیقی انٹرنیٹ کے لیے آزاد ایپ کی سپورٹ۔';

  @override
  String get supporterLightboxBenefitIndependent =>
      'Divine کو آزاد رکھنے میں مدد';

  @override
  String get supporterLightboxBenefitFeatures => 'نئے دلچسپ فیچرز کی سپورٹ';

  @override
  String get supporterLightboxBenefitCommunity =>
      'زیادہ تخلیقی کمیونٹی کو تقویت';

  @override
  String get supporterLightboxMaybeLater => 'شاید بعد میں';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Divine سپورٹرز';

  @override
  String get supporterTileSubtitle =>
      'اختیاری سبسکرپشن سے Divine کی سپورٹ کریں۔';

  @override
  String get supporterHeroTitle => 'Divine کو چلتے رکھیں';

  @override
  String get supporterActiveBadge =>
      'آپ Divine سپورٹر ہیں۔ اسے چلتے رکھنے کے لیے شکریہ۔';

  @override
  String get supporterPreparingCheckout => 'ادائیگی کی تیاری ہو رہی ہے…';

  @override
  String get supporterPurchasePending => 'آپ کی خریداری منظوری کے منتظر ہے۔';

  @override
  String get supporterPurchaseConfirming => 'آپ کی سپورٹ کی تصدیق ہو رہی ہے…';

  @override
  String get supporterStoreChecking => 'اسٹور چیک ہو رہا ہے…';

  @override
  String get supporterUnavailable =>
      'سپورٹر سبسکرپشنز ابھی یہاں دستیاب نہیں ہیں۔';

  @override
  String get supporterStoreNotInThisBuild =>
      'Divine کے اس ورژن میں ممبرشپ Google Play یا App Store کے ذریعے ہوتی ہے۔ Divine کو سپورٹ کرنے کے دوسرے طریقے جلد آ رہے ہیں۔';

  @override
  String get supporterPricePerMonth => 'ماہانہ';

  @override
  String get supporterPricePerYear => 'سالانہ';

  @override
  String supporterSavePercent(String percent) {
    return '$percent بچائیں';
  }

  @override
  String get supporterRestorePurchases => 'خریداریاں بحال کریں';

  @override
  String get supporterTermsOfUse => 'استعمال کی شرائط';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'پلان منسوخ کیے جانے تک دکھائی گئی قیمت پر خودکار طور پر تجدید ہوتے رہتے ہیں۔ آپ اگلی تجدید سے کم از کم 24 گھنٹے پہلے کسی بھی وقت App Store کی سبسکرپشن سیٹنگز میں منسوخ کر سکتے ہیں۔';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'پلان منسوخ کیے جانے تک دکھائی گئی قیمت پر خودکار طور پر تجدید ہوتے رہتے ہیں۔ آپ اگلی تجدید سے کم از کم 24 گھنٹے پہلے کسی بھی وقت Google Play کی سبسکرپشن سیٹنگز میں منسوخ کر سکتے ہیں۔';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'Divine سپورٹر کی رکنیت میں Divine Confirmation شامل ہے۔ سپورٹر بننے کے بعد App Store کی ترتیبات میں اپنی الگ Divine Confirmation سبسکرپشن منسوخ کریں تاکہ آپ کو دونوں کی ادائیگی نہ کرنی پڑے۔';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'Divine سپورٹر کی رکنیت میں Divine Confirmation شامل ہے۔ سپورٹر بننے کے بعد Google Play کی ترتیبات میں اپنی الگ Divine Confirmation سبسکرپشن منسوخ کریں تاکہ آپ کو دونوں کی ادائیگی نہ کرنی پڑے۔';

  @override
  String get supporterDismissError => 'خرابی ہٹائیں';

  @override
  String get supporterErrorStoreUnavailable =>
      'اس ڈیوائس پر اسٹور دستیاب نہیں ہے۔';

  @override
  String get supporterErrorPurchaseFailed =>
      'خریداری مکمل نہیں ہوئی۔ آپ سے کوئی رقم نہیں لی گئی۔';

  @override
  String get supporterErrorOfferChanged =>
      'ادائیگی سے پہلے قیمت یا پیشکش بدل گئی۔ آپ سے کوئی رقم نہیں لی گئی۔ پلان دیکھیں اور دوبارہ کوشش کریں۔';

  @override
  String get supporterErrorPurchasePending =>
      'آپ کی خریداری منظوری کے منتظر ہے۔';

  @override
  String get supporterErrorRestoreFailed =>
      'بحال کرنے کے لیے کوئی سپورٹر سبسکرپشن نہیں ملی۔';

  @override
  String get supporterErrorOwnershipConflict =>
      'یہ خریداری کسی دوسرے Divine اکاؤنٹ کی ہے۔';

  @override
  String get supporterErrorVerificationUnavailable =>
      'Divine ابھی سپورٹر اسٹیٹس کی تصدیق نہیں کر سکا۔';

  @override
  String get supporterErrorUnknown =>
      'کچھ غلط ہو گیا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get profileNotifyBellOff => 'نئی ویڈیوز کی اطلاع دیں';

  @override
  String get profileNotifyBellOn => 'نئی ویڈیوز کی اطلاعات بند کریں';

  @override
  String get profileNotifyUpdateFailed =>
      'محفوظ نہیں ہو سکا۔ دوبارہ کوشش کریں؟';

  @override
  String get savedSoundYourLabel => 'آپ کا لیبل';

  @override
  String get savedSoundAddHashtags => 'ہیش ٹیگز شامل کریں';

  @override
  String get savedSoundDeviceOnly => 'اس ڈیوائس پر محفوظ';

  @override
  String get savedSoundDetailsRetry =>
      'وہ تفصیلات محفوظ نہیں ہو سکیں۔ دوبارہ کوشش کے لیے تھپتھپائیں۔';

  @override
  String get savedSoundFallbackTitle => 'محفوظ شدہ ساؤنڈ';

  @override
  String get savedSoundPreviewAction => 'ساؤنڈ سنیں';

  @override
  String get savedSoundEditAction => 'ساؤنڈ کی تفصیلات میں ترمیم کریں';

  @override
  String get savedSoundRemoveAction => 'محفوظ شدہ ساؤنڈ ہٹائیں';

  @override
  String get savedSoundOpenAction => 'ساؤنڈ کھولیں';

  @override
  String get savedSoundReuseUnavailable =>
      'اب نئی ویڈیوز میں استعمال نہیں ہو سکتا';

  @override
  String get savedSoundClearHashtagFilter => 'ہیش ٹیگ فلٹر صاف کریں';

  @override
  String get soundAllowRemix => 'دوسروں کو اس ساؤنڈ کو ری مکس کرنے دیں';

  @override
  String get soundReuseUnavailable =>
      'اس ساؤنڈ کو ابھی ری مکس نہیں کیا جا سکتا۔';

  @override
  String get soundPublicCredit => 'عوامی ساؤنڈ کریڈٹ';

  @override
  String get soundCreditRequired =>
      'پوسٹ کرنے سے پہلے عوامی ساؤنڈ کریڈٹ شامل کریں۔';

  @override
  String get soundSharedAs => 'بطور شیئر کیا گیا';

  @override
  String get soundOwnWork => 'یہ ساؤنڈ میں نے بنایا ہے';

  @override
  String soundCreatorBy(String creator) {
    return 'بذریعہ $creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return '$publisher کی جانب سے شیئر کیا گیا';
  }

  @override
  String get soundRemixingAllowed => 'ری مکسنگ کی اجازت ہے';

  @override
  String get soundCreditOnly => 'صرف کریڈٹ';

  @override
  String get soundCreditTitleLabel => 'ساؤنڈ کا عنوان';

  @override
  String get soundCreditCreatorLabel => 'تخلیق کار';

  @override
  String get soundCreditSourceUrlLabel => 'ماخذ URL';

  @override
  String get soundCreditPublicHashtagsLabel => 'عوامی ہیش ٹیگز';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel =>
      'ٹیگ کا انتخاب منسوخ کریں';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel =>
      'منتخب ٹیگز لاگو کریں';

  @override
  String get userPickerCancelSemanticLabel => 'صارف کا انتخاب منسوخ کریں';

  @override
  String get userPickerConfirmSemanticLabel => 'منتخب صارفین کی تصدیق کریں';

  @override
  String get userPickerClearSelectionSemanticLabel => 'صارف کا انتخاب صاف کریں';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'مواد کی وارننگز کا انتخاب منسوخ کریں';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      'منتخب مواد کی وارننگز لاگو کریں';

  @override
  String get videoEditorCloseEditorSemanticLabel => 'ویڈیو ایڈیٹر بند کریں';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel =>
      'پوسٹ کی تفصیلات پر جائیں';

  @override
  String get videoEditorWatermarkLabel => 'واٹر مارک';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return '$tool میں تبدیلیاں مسترد کریں';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return '$tool میں تبدیلیاں لاگو کریں';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => 'آڈیو ہٹائیں';

  @override
  String rgbColorSemanticLabel(int red, int green, int blue) {
    return 'RGB $red، $green، $blue';
  }

  @override
  String videoEditorColorPickerSwatchSemanticLabel(
    String picker,
    String color,
  ) {
    return '$picker، $color';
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
  String get verifyTitle => 'تصدیق شدہ اکاؤنٹس';

  @override
  String get verifySignedOutMessage =>
      'اپنے اکاؤنٹس جوڑنے کے لیے سائن اِن کریں۔';

  @override
  String get verifyIntro =>
      'جو اکاؤنٹس آپ کے پاس پہلے سے ہیں انہیں جوڑیں، تاکہ لوگ جان سکیں کہ یہ واقعی آپ ہیں۔';

  @override
  String get verifyLoadFailed => 'آپ کے جوڑ لوڈ نہیں ہو سکے۔';

  @override
  String get verifyRetry => 'دوبارہ کوشش کریں';

  @override
  String get verifyLinkedSectionTitle => 'جُڑے ہوئے';

  @override
  String get verifyVerifierUnreachable =>
      'تصدیقی سروس تک رسائی نہیں ہو سکی، اس لیے سب غیر جانچا ہوا دکھ رہا ہے۔';

  @override
  String get verifyAddSectionTitle => 'اکاؤنٹ شامل کریں';

  @override
  String get verifyAllPlatformsLinked =>
      'جو کچھ ہم سپورٹ کرتے ہیں، آپ سب جوڑ چکے ہیں۔';

  @override
  String get verifyStatusVerified => 'تصدیق شدہ';

  @override
  String get verifyStatusUnverified => 'غیر تصدیق شدہ';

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
      'اپنے پروفائل پر تصدیق کا نشان حاصل کریں جو آپ کے منسلک اکاؤنٹس دکھاتا ہے۔ اپنے اکاؤنٹس میں سائن ان کرکے انہیں منسلک کریں۔';

  @override
  String get verifyConfirmationIncludedTitle => 'کیا شامل ہے؟';

  @override
  String get verifyConfirmationIncludedCheckmark =>
      'آپ کے پروفائل پر تصدیق کا نشان';

  @override
  String get verifyConfirmationIncludedSignIn =>
      'سائن ان کرکے اکاؤنٹس منسلک کرنا';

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
  String get verifyGetConfirmation => 'Divine Confirmation حاصل کریں';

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
    return '$platform اکاؤنٹ $identity کا جوڑ ختم کریں';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return '$platform کا جوڑ ختم کریں؟';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identity اب آپ کے پروفائل پر نظر نہیں آئے گا۔ آپ بعد میں اسے دوبارہ جوڑ سکتے ہیں، لیکن پھر آپ کو دوبارہ سائن ان کرنا ہوگا یا نیا ثبوت پوسٹ کرنا ہوگا۔';
  }

  @override
  String get verifyUnlinkConfirmCta => 'جوڑ ختم کریں';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return 'اپنا $platform اکاؤنٹ جوڑیں';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => 'ایک ٹیپ';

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
    return '$platform میں سائن اِن کریں، باقی ہم سنبھال لیں گے۔ کچھ پوسٹ نہیں ہوگا۔';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return '$platform کے ساتھ جاری رکھیں';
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
  String get verifyConnectProofTitle => 'یا ثبوت پوسٹ کریں';

  @override
  String get verifyConnectProofExplainer =>
      'اپنا npub اپنے اکاؤنٹ پر پوسٹ کریں، پھر اس پوسٹ کا لنک یہاں چسپاں کریں۔';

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
  String get verifyNpubLabel => 'آپ کا npub';

  @override
  String get verifyCopyNpubSemanticLabel => 'اپنا npub کاپی کریں';

  @override
  String get verifyNpubCopied => 'npub کاپی ہو گیا';

  @override
  String get verifyIdentityLabel => 'اکاؤنٹ کا نام';

  @override
  String get verifyProofLabel => 'آپ کی پوسٹ کا لنک';

  @override
  String get verifyConnectProofCta => 'جانچیں اور جوڑیں';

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
      'تصدیقی سروس تک رسائی نہیں ہوئی۔ تھوڑی دیر بعد کوشش کریں۔';

  @override
  String get verifyErrorOauthFailed => 'بات نہیں بنی۔ ایک بار پھر کوشش کریں۔';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => 'پہلے اپنا ہینڈل درج کریں۔';

  @override
  String get verifyErrorPublishFailed =>
      'تصدیق ہو گئی، مگر کسی ریلے نے اپ ڈیٹ قبول نہیں کی۔ دوبارہ کوشش کریں۔';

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
      'ایک ٹیپ والا سائن اِن ابھی اس کے لیے تیار نہیں۔ نیچے والا ثبوت استعمال کریں۔';

  @override
  String get verifyConnectProofExplainerGithub =>
      'ایک عوامی gist بنائیں جس کی پہلی فائل میں آپ کا npub ہو، پھر gist کا لنک چسپاں کریں۔';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'اپنا npub ایسے Discord چینل میں پوسٹ کریں جسے ہمارا بوٹ پڑھ سکے، پھر پیغام کا لنک چسپاں کریں۔ سرور کی دعوت کچھ ثابت نہیں کرتی۔';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'اُس اکاؤنٹ سے اپنا npub ٹویٹ کریں، پھر ٹویٹ کا لنک چسپاں کریں۔';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'اُس اکاؤنٹ سے اپنا npub پوسٹ کریں، پھر لنک چسپاں کریں۔ اکاؤنٹ کے نام میں انسٹنس بھی چاہیے — صرف example نہیں بلکہ mastodon.social/@example۔';

  @override
  String get verifyConnectProofExplainerTelegram =>
      'جُڑتا چینل ہے، آپ کا ٹیلیگرام اکاؤنٹ نہیں۔ چینل کو پہلے عوامی لنک چاہیے (ٹیلیگرام نئے چینل نجی بناتا ہے)۔ وہاں اپنا npub پوسٹ کریں اور پیغام کا لنک چسپاں کریں۔';

  @override
  String get verifyConnectProofExplainerBluesky =>
      'اوپر سائن اِن کر لیا؟ تو اور کچھ درکار نہیں۔ ورنہ اپنا npub پوسٹ کریں اور اُس پوسٹ کا لنک چسپاں کریں۔';

  @override
  String get verifyConnectProofExplainerTiktok =>
      'اپنا npub ویڈیو کے کیپشن میں لکھیں، پھر اُس ویڈیو کا لنک چسپاں کریں۔';

  @override
  String get verifyConnectProofExplainerYoutube =>
      'اپنا npub ویڈیو کی تفصیل میں لکھیں، پھر اُس ویڈیو کا لنک چسپاں کریں۔';

  @override
  String verifyLinkedConfirmation(String platform) {
    return '$platform جُڑ گیا۔';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'یہ نجی چینل یا دعوت کا لنک ہے۔ چینل کو عوامی لنک دیں، پھر پیغام کا لنک چسپاں کریں۔';

  @override
  String get verifyErrorRemoveFailed =>
      'جوڑ ختم نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get verifyErrorLinksUnreadable =>
      'آپ کے موجودہ جوڑ پڑھے نہیں جا سکے، اس لیے کچھ تبدیل نہیں ہوا۔ اپنا کنکشن دیکھ کر دوبارہ کوشش کریں۔';

  @override
  String get verifyChannelLabel => 'چینل کا نام';

  @override
  String get verifyHowItWorksTitle => 'یہ کام کیسے کرتا ہے؟';

  @override
  String get verifyHowItWorksIntro =>
      'اسے دو اکاؤنٹس کے درمیان ہاتھ ملانے کی طرح سمجھیں:';

  @override
  String get verifyHowItWorksYourSide =>
      'آپ کا Divine پروفائل کہتا ہے: ”میں ٹوئٹر پر @example ہوں۔“';

  @override
  String get verifyHowItWorksOtherSide =>
      'آپ کا ٹوئٹر اکاؤنٹ تصدیق کرتا ہے: ”ہاں، وہ Divine پروفائل میرا ہے۔“';

  @override
  String get verifyHowItWorksBothSides =>
      'ہم دونوں طرف جانچتے ہیں۔ مطابقت ہو تو آپ تصدیق شدہ ہیں۔ اسے جعلی نہیں بنایا جا سکتا — نام اور تصویر نقل ہو سکتی ہے، آپ کے اصلی اکاؤنٹ سے پوسٹ کرنا نہیں۔';

  @override
  String get verifyHowItWorksOwnership =>
      'یہ جوڑ آپ کی اپنی Nostr شناخت پر رہتے ہیں، اس لیے آپ انہیں یہاں سے جب چاہیں ہٹا سکتے ہیں۔';

  @override
  String get generalSettingsSectionIdentity => 'شناخت';

  @override
  String get libraryFilterAll => 'سب';

  @override
  String get libraryFilterArchive => 'آرکائیو';

  @override
  String get libraryFilterDeleted => 'حذف شدہ';

  @override
  String get libraryCategoryNewChipLabel => 'نئی';

  @override
  String get libraryCategoryCreateSemanticLabel => 'زمرہ بنائیں';

  @override
  String get libraryCategoryCreateTitle => 'نیا زمرہ';

  @override
  String get libraryCategoryCreateAction => 'بنائیں';

  @override
  String get libraryCategoryRenameTitle => 'زمرے کا نام بدلیں';

  @override
  String get libraryCategoryRenameAction => 'نام بدلیں';

  @override
  String get libraryCategoryDeleteAction => 'زمرہ حذف کریں';

  @override
  String get libraryCategoryNameLabel => 'زمرے کا نام';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return '\"$name\" حذف کریں؟';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'آپ کی کلپس رہیں گی، وہ صرف \"سب\" میں واپس چلی جائیں گی۔';

  @override
  String get libraryCategoryManageSemanticLabel =>
      'اس زمرے کا نام بدلیں یا اسے حذف کریں';

  @override
  String get libraryCategoryMoveTitle => 'منتقل کریں بطرف';

  @override
  String get libraryCategoryMoveNone => 'کوئی زمرہ نہیں';

  @override
  String get libraryCategoryMoveNewCategory => 'نیا زمرہ';

  @override
  String get libraryArchiveAction => 'آرکائیو کریں';

  @override
  String get libraryUnarchiveAction => 'آرکائیو سے نکالیں';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ان زمروں میں رکھیں؟',
      one: 'اس زمرے میں رکھیں؟',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return '$name میں رکھیں';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed => 'اپنے زمروں میں رکھیں';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return '$name سے ہٹائیں';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed => 'اپنے زمروں سے ہٹائیں';

  @override
  String get libraryMoveSelectedClipsTooltip => 'منتخب کلپس منتقل کریں';

  @override
  String get libraryCategoryEmptyTitle => 'یہاں ابھی کچھ نہیں';

  @override
  String get libraryCategoryEmptySubtitle =>
      'کچھ کلپس منتخب کریں اور انہیں اس زمرے میں منتقل کریں۔';

  @override
  String get libraryArchiveEmptyTitle => 'آرکائیو میں کچھ نہیں';

  @override
  String get libraryArchiveEmptySubtitle =>
      'آرکائیو کی گئی کلپس یہاں رہتی ہیں، آپ کی مرکزی لائبریری سے الگ۔';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کلپس $name میں منتقل ہو گئیں',
      one: '1 کلپ $name میں منتقل ہو گئی',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کلپس اپنے زمرے سے نکال دی گئیں',
      one: '1 کلپ اپنے زمرے سے نکال دی گئی',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کلپس آرکائیو ہو گئیں',
      one: '1 کلپ آرکائیو ہو گئی',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کلپس لائبریری میں واپس آ گئیں',
      one: '1 کلپ لائبریری میں واپس آ گئی',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'ای میل تبدیل کریں';

  @override
  String get accountSettingsChangeEmailSubtitle =>
      'اپنا اکاؤنٹ کسی دوسرے پتے پر منتقل کریں';

  @override
  String get accountSettingsChangePassword => 'پاس ورڈ تبدیل کریں';

  @override
  String get accountSettingsChangePasswordSubtitle =>
      'سائن اِن کے لیے نیا پاس ورڈ چنیں';

  @override
  String get accountCredentialsNeedsSignIn =>
      'آپ کا سیشن ختم ہو گیا۔ یہ تبدیلی کرنے کے لیے دوبارہ سائن اِن کریں۔';

  @override
  String get accountCredentialsPasswordNotSet =>
      'آپ نے Google یا Apple سے سائن ان کیا ہے، اس لیے ابھی کوئی پاس ورڈ نہیں ہے۔ ہم آپ کو پاس ورڈ سیٹ کرنے کا لنک ای میل کر سکتے ہیں۔';

  @override
  String get accountCredentialsPasswordSetupSend => 'مجھے لنک ای میل کریں';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'پاس ورڈ سیٹ کرنے کے لنک کے لیے اپنی ای میل دیکھیں۔';

  @override
  String get accountCredentialsRateLimited =>
      'بہت زیادہ کوششیں۔ چند منٹ انتظار کریں۔';

  @override
  String get accountCredentialsNetwork =>
      'Divine تک نہیں پہنچ سکے۔ اپنا کنکشن دیکھ کر دوبارہ کوشش کریں۔';

  @override
  String get accountCredentialsUnknown => 'یہ نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get changePasswordSubtitle =>
      'اپنا موجودہ پاس ورڈ لکھیں، پھر نیا چنیں۔';

  @override
  String get changePasswordCurrentLabel => 'موجودہ پاس ورڈ';

  @override
  String get changePasswordWrongCurrent => 'یہ آپ کا موجودہ پاس ورڈ نہیں ہے۔';

  @override
  String get changePasswordSuccess => 'پاس ورڈ تبدیل ہو گیا۔';

  @override
  String get changeEmailSubtitle =>
      'ہم آپ کے نئے ای میل پتے پر ایک لنک بھیجیں گے۔ اگر آپ کے اکاؤنٹ میں پہلے سے کوئی ای میل پتہ ہے تو ہم وہاں بھی ایک لنک بھیجیں گے۔';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'آپ کے اکاؤنٹ پر: $email';
  }

  @override
  String get changeEmailNewLabel => 'نئی ای میل';

  @override
  String get changeEmailPasswordLabel => 'آپ کا پاس ورڈ';

  @override
  String get changeEmailSameAsCurrent => 'یہ پہلے ہی آپ کا ای میل پتہ ہے۔';

  @override
  String get changeEmailWrongPassword => 'یہ آپ کا پاس ورڈ نہیں ہے۔';

  @override
  String get changeEmailSubmit => 'تصدیق کی درخواست کریں';

  @override
  String get changeEmailSentTitle => 'اپنی ای میل دیکھیں';

  @override
  String changeEmailSentMessage(String email) {
    return '$email پر موصول ہونے والا لنک کھولیں۔ اگر آپ کے اکاؤنٹ میں پہلے سے کوئی ای میل پتہ ہے تو وہاں موصول ہونے والا لنک بھی کھولیں۔';
  }

  @override
  String get changeEmailSentExpiry =>
      'ہر لنک کی میعاد 24 گھنٹے بعد ختم ہو جاتی ہے۔';

  @override
  String get changeEmailSentDone => 'سمجھ گیا';

  @override
  String searchUserVideoCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount ویڈیوز',
      one: '$formattedCount ویڈیو',
    );
    return '$_temp0';
  }

  @override
  String get socialProofMutual => 'باہمی';

  @override
  String get socialProofFollowsYou => 'آپ کو فالو کرتا ہے';

  @override
  String get socialProofYouFollow => 'آپ فالو کرتے ہیں';

  @override
  String socialProofFollowerCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount فالوورز',
      one: '$formattedCount فالوور',
    );
    return '$_temp0';
  }

  @override
  String get feedOutageMessage =>
      'ابھی ویڈیوز لوڈ نہیں ہو رہیں۔\nمسئلہ ہماری طرف سے ہے، ہم اسے ٹھیک کر رہے ہیں۔';

  @override
  String get feedOfflineMessage =>
      'آپ آف لائن ہیں۔\nاپنا کنکشن چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get dbFailureTitle => 'آپ کا مقامی ڈیٹابیس کھولا نہیں جا سکا';

  @override
  String get dbFailureAdviceResettable =>
      'دوبارہ شروع کرنے سے یہ ٹھیک نہیں ہوگا۔ نیچے مقامی ڈیٹابیس ری سیٹ کرنے سے Divine کو صاف آغاز ملتا ہے — آپ کا اکاؤنٹ برقرار رہتا ہے۔';

  @override
  String get dbFailureAdviceRestart =>
      'اپنا ڈیوائس اَن لاک کرنے کے بعد Divine دوبارہ شروع کریں۔ اگر یہ ہوتا رہے تو ایپ اپ ڈیٹ کریں یا سپورٹ سے رابطہ کریں۔';

  @override
  String get dbFailureAdviceHotJournal =>
      'Divine کو ایک بار دوبارہ شروع کر کے دیکھیں۔ اگر یہ مسئلہ برقرار رہے تو ایپ اپ ڈیٹ کریں یا سپورٹ سے رابطہ کریں۔ آپ کا مقامی ڈیٹا اب بھی محفوظ ہے۔';

  @override
  String dbFailureDiagnostic(String code) {
    return 'تشخیص: $code';
  }

  @override
  String get dbFailureCloseApp => 'Divine بند کریں';

  @override
  String get dbFailureResetAction => 'مقامی ڈیٹابیس ری سیٹ کریں';

  @override
  String get dbFailureConfirmTitle => 'اپنا مقامی ڈیٹابیس ری سیٹ کریں؟';

  @override
  String get dbFailureConfirmBody =>
      'آپ کا اکاؤنٹ برقرار رہتا ہے۔ اس ڈیوائس پر محفوظ ڈرافٹس اور کلپس حذف ہو جائیں گے — پیغامات اور فیڈز نیٹ ورک سے واپس آ جاتے ہیں۔';

  @override
  String get dbFailureResetConfirm => 'مقامی ڈیٹابیس ابھی ری سیٹ کریں';

  @override
  String get dbFailureCancel => 'منسوخ کریں';

  @override
  String get dbFailureResetFailed =>
      'یہ کام نہیں کیا۔ Divine بند کریں اور دوبارہ کوشش کریں۔';

  @override
  String get dbFailureResetDoneTitle => 'مقامی ڈیٹابیس ری سیٹ ہو گیا';

  @override
  String get dbFailureResetDoneBody =>
      'Divine بند کریں اور دوبارہ کھولیں — اگلی بار شروع ہونے پر نیا مقامی ڈیٹابیس بنے گا۔';

  @override
  String get authSignInOptionsInfo => 'سائن ان کے اختیارات کے بارے میں';

  @override
  String get authShowPassword => 'پاس ورڈ دکھائیں';

  @override
  String get authHidePassword => 'پاس ورڈ چھپائیں';

  @override
  String get followUserSemanticLabel => 'صارف کو فالو کریں';

  @override
  String get unfollowUserSemanticLabel => 'صارف کو ان فالو کریں';

  @override
  String get commentsLoadingSemanticLabel => 'تبصرے لوڈ ہو رہے ہیں';

  @override
  String get analyticsWindowAll => 'سب';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'صارف کو فالو کریں $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'صارف کو ان فالو کریں $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price / ماہ';
  }

  @override
  String supporterTierAnnualLabel(String title, String price) {
    return '$title — $price / سال';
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
  String get updateGentleTitle => 'نئی اپ ڈیٹ';

  @override
  String updateGentleBody(String version) {
    return 'ورژن $version آ گیا ہے';
  }

  @override
  String get updateModerateTitle =>
      'آپ کے آخری بار چیک کرنے کے بعد ایک اپ ڈیٹ آئی ہے';

  @override
  String get updateUrgentTitle => 'آپ اہم اصلاحات سے محروم ہیں';

  @override
  String get requiredUpdateTitle => 'Divine کو اپ ڈیٹ کرنے کا وقت';

  @override
  String get requiredUpdateBody =>
      'اس ورژن میں ایک مسئلہ ہے جس کی وجہ سے ہم اسے چلنے نہیں دے سکتے۔ جاری رکھنے کے لیے اپ ڈیٹ کریں۔ آپ کے مسودے اور کلپس اسی ڈیوائس پر رہیں گے۔';

  @override
  String get requiredUpdateUnavailableTitle =>
      'یہ ورژن اب استعمال نہیں ہو سکتا';

  @override
  String get requiredUpdateUnavailableBody =>
      'اس میں ایک مسئلہ ہے جس کی وجہ سے ہم اسے چلنے نہیں دے سکتے، اور اس ڈیوائس کے لیے ہمیں ابھی کوئی اپ ڈیٹ نہیں ملا۔ بعد میں دوبارہ کوشش کریں یا سپورٹ سے رابطہ کریں۔ ایپ ڈیلیٹ نہ کریں، ورنہ آپ کے مسودے اور کلپس ضائع ہو جائیں گے۔';

  @override
  String get updateNotNow => 'ابھی نہیں';

  @override
  String get updateAction => 'اپ ڈیٹ کریں';

  @override
  String get announcementViewContest => 'مقابلہ دیکھیں';

  @override
  String get featuredFeedUnavailable => 'یہ نمایاں فیڈ اب دستیاب نہیں ہے۔';

  @override
  String updateNewIn(String version) {
    return '$version میں نیا:';
  }

  @override
  String get settingsUpdateAvailable => 'اپ ڈیٹ دستیاب ہے';

  @override
  String get soundUploadChooseFile => 'آڈیو فائل منتخب کریں';

  @override
  String get soundUploadSupportedFormats => 'AAC، M4A، MP3، WAV یا FLAC';

  @override
  String get soundUploadChangeFile => 'تبدیل کریں';

  @override
  String get soundUploadReuseNotice =>
      'Divine پر کوئی بھی یہ ساؤنڈ اپنی ویڈیوز میں استعمال کر سکتا ہے۔ ہر بار آپ کا نام دیا جائے گا۔';

  @override
  String get soundUploadShareAction => 'ساؤنڈ شیئر کریں';

  @override
  String get soundUploadShared =>
      'آپ کا ساؤنڈ شائع ہو گیا اور آوازوں میں محفوظ ہو گیا۔';

  @override
  String get soundUploadFailed =>
      'وہ ساؤنڈ شیئر نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get soundUploadSignInFirst => 'ساؤنڈ شیئر کرنے کے لیے سائن اِن کریں۔';

  @override
  String get soundUploadAccountRestricted =>
      'آپ کا اکاؤنٹ محدود ہے، اس لیے یہ ساؤنڈ شیئر نہیں ہو سکا۔';

  @override
  String get savedSoundDeleteConfirmTitle => 'کیا یہ ساؤنڈ حذف کر دیں؟';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'یہ آپ کا ہے، اس لیے یہ سب کے لیے Divine کی ساؤنڈ فہرستوں اور کریڈٹس سے ہٹ جائے گا۔ آڈیو فائل خود فی الحال اپنے لنک پر رہے گی، اور جو ویڈیوز پہلے سے اسے استعمال کر رہی ہیں ان کی آواز برقرار رہے گی۔';

  @override
  String get savedSoundDeleteForEveryone => 'سب کے لیے حذف کریں';

  @override
  String get savedSoundRemoveLocallyOnly => 'صرف آوازوں سے ہٹائیں';

  @override
  String get savedSoundDeleted => 'ساؤنڈ حذف ہو گیا';

  @override
  String get savedSoundDeleteFailed =>
      'وہ ساؤنڈ حذف نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get savedSoundDeleteFailedNotOwner =>
      'آپ صرف وہی ساؤنڈز حذف کر سکتے ہیں جو آپ نے خود شیئر کیے ہوں۔';

  @override
  String get audioPickerTypeGroup => 'آڈیو';

  @override
  String get soundUploadRetrySaveAction => 'آوازوں میں دوبارہ محفوظ کریں';

  @override
  String get crosspostingBenefitTitle => 'اپنے لوپس کو ہر جگہ لے جائیں';

  @override
  String get crosspostingBenefitBody =>
      'Divine پر ایک بار پوسٹ کریں، سیدھا Instagram پر شیئر کریں۔ آپ کے لوگ وہاں پہلے سے موجود ہیں — جا کر ان سے ملیں۔ آپ کا بھیجا ہوا ہر لوپ ساتھ ایک چھوٹا لنک گھر لے کر جاتا ہے، تاکہ اگلا تخلیق کار بھی ہمیں ڈھونڈ سکے۔';

  @override
  String crosspostingBenefitConnect(String platform) {
    return '$platform منسلک کریں';
  }

  @override
  String get crosspostingAutoTitle => 'ایک بار سیٹ کریں';

  @override
  String crosspostingAutoBody(String platform) {
    return 'آپ کا ہر نیا لوپ آپ کی طرف سے $platform پر چلا جاتا ہے — بغیر کسی اضافی ٹیپ کے۔ صرف اُن لوپس پر لاگو ہوتا ہے جو آپ اسے آن کرنے کے بعد شائع کریں۔';
  }

  @override
  String get crosspostingAutoEnable => 'خودکار آن کریں';

  @override
  String get settingsAccountTitle => 'اکاؤنٹ';

  @override
  String get settingsWhatYouSeeTitle => 'آپ کیا دیکھتے ہیں';

  @override
  String get settingsCreateShareTitle => 'بنائیں اور شیئر کریں';

  @override
  String get settingsPrivacySafetyTitle => 'رازداری اور حفاظت';

  @override
  String get settingsAppPreferencesTitle => 'ایپ کی ترجیحات';

  @override
  String get settingsConnectionsTitle => 'کنکشنز';

  @override
  String get settingsHelpAboutTitle => 'مدد اور Divine کے بارے میں';

  @override
  String get settingsCreatorToolsSection => 'تخلیق کار کے ٹولز';

  @override
  String get settingsNostrNetworkSection => 'Nostr نیٹ ورک';

  @override
  String get settingsAboutDivineSection => 'Divine کے بارے میں';

  @override
  String get settingsAdvancedSection => 'اعلیٰ';

  @override
  String get settingsAccountSubtitle =>
      'سائن ان، شناخت، کلیدیں اور اکاؤنٹ کا ڈیٹا';

  @override
  String get settingsWhatYouSeeSubtitle =>
      'زبان، کیپشنز، ویڈیو لے آؤٹ اور فلٹرز';

  @override
  String get settingsCreateShareSubtitle =>
      'ریکارڈنگ، اشاعت اور تخلیق کار کے ٹولز';

  @override
  String get settingsPrivacySafetySubtitle =>
      'استعمال کا ڈیٹا، نگرانی اور بلاک شدہ اکاؤنٹس';

  @override
  String get settingsAppPreferencesSubtitle =>
      'ظاہری شکل، زبان، اسٹوریج اور اعلیٰ اختیارات';

  @override
  String get settingsConnectionsSubtitle =>
      'ایپس، ریلے، میڈیا سرورز اور اجازتیں';

  @override
  String get settingsHelpAboutSubtitle =>
      'مدد، قانونی معلومات اور ایپ کی تفصیلات';

  @override
  String get settingsDiscordTitle => 'ہمارے Discord سرور میں شامل ہوں';

  @override
  String get settingsDiscordSubtitle => 'Divine کی ٹیم اور کمیونٹی سے بات کریں';

  @override
  String get settingsDiscordOpenError => 'Discord نہیں کھل سکا';

  @override
  String listLoopsCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted لوپ',
      one: '$formatted لوپ',
    );
    return '$_temp0';
  }

  @override
  String peopleListsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count لوگ',
      one: '$count شخص',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ممبران',
      one: '$count ممبر',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'سب دیکھیں';

  @override
  String get peopleListsLoadFailed => 'یہ فہرست لوڈ نہیں ہو سکی۔';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'لوگوں کو فہرست میں شامل کریں اور ان کی تازہ ترین ویڈیوز ایک ہی فیڈ میں آ جاتی ہیں جسے کوئی بھی دیکھ سکتا ہے۔';

  @override
  String get peopleListsPublicNotice =>
      'یہ فہرست عوامی ہے۔ کوئی بھی اس کا نام، تفصیل اور اس میں شامل لوگوں کو دیکھ سکتا ہے۔';

  @override
  String get peopleListsPeopleLabel => 'لوگ';

  @override
  String get peopleListsPeopleNone => 'ابھی کوئی شخص شامل نہیں کیا گیا';

  @override
  String get peopleListsSessionChanged =>
      'آپ کا اکاؤنٹ یا فہرست تک رسائی بدل گئی ہے۔ جاری رکھنے کے لیے یہ صفحہ دوبارہ کھولیں۔';

  @override
  String get listMemberNamesSeparator => '، ';

  @override
  String listCardSemanticLabel(String name, String visibility, String count) {
    String _temp0 = intl.Intl.selectLogic(
      visibility,
      {
        'private': '$name، نجی، $count',
        'other': '$name، $count',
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
          'پوسٹنگ جاری رکھنے کے لیے کراس پوسٹنگ ترتیبات میں ان اکاؤنٹس کو دوبارہ منسلک کریں: $platforms۔',
      one:
          'پوسٹنگ جاری رکھنے کے لیے کراس پوسٹنگ ترتیبات میں $platforms دوبارہ منسلک کریں۔',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => 'مشینی ترجمہ';

  @override
  String get ideasNeedIdeas => 'خیالات چاہییں؟';

  @override
  String get ideasHide => 'خیالات چھپائیں';

  @override
  String get ideasFromVideo => 'میری ویڈیو سے';

  @override
  String get ideasSurprise => 'مجھے حیران کریں';

  @override
  String get ideasPrepare => 'آلے پر تجاویز تیار کریں';

  @override
  String get ideasUnavailable =>
      'ویڈیو کے خیالات ابھی دستیاب نہیں۔ مجھے حیران کریں آزمائیں۔';

  @override
  String get ideasSourceVideo => 'آپ کی ویڈیو کی بنیاد پر';

  @override
  String get ideasSourceTranscript => 'آپ کی نقل کی بنیاد پر';

  @override
  String get ideasSourcePremade => 'تھوڑی سی تحریک';

  @override
  String get ideasUseBoth => 'دونوں استعمال کریں';

  @override
  String get ideasMore => 'مزید خیالات';

  @override
  String get ideasGenerateTranscript => 'نقل تیار کریں';

  @override
  String get ideasEditTranscript => 'نقل میں ترمیم کریں';

  @override
  String get ideasTranscript => 'خیالات کے لیے نقل';

  @override
  String get ideasTranscriptionNotice =>
      'نقل کے لیے Divine کی سروس استعمال ہوتی ہے، آلے پر پروسیسنگ متبادل ہے۔ الفاظ کی تجاویز آپ کے فون پر رہتی ہیں۔ اس سے پوسٹ میں سب ٹائٹلز شامل نہیں ہوں گے۔';

  @override
  String get ideasApplied => 'خیال شامل ہوگیا۔ اپنا رنگ دیں۔';

  @override
  String get ideasUndo => 'واپس کریں';

  @override
  String get ideasTitleOne => 'ایک چھوٹا سا لمحہ';

  @override
  String get ideasDescriptionOne => 'یہ شیئر کرنے کا دل کیا۔';

  @override
  String get ideasTitleTwo => 'یہ لیجیے';

  @override
  String get ideasDescriptionTwo => 'میرے دن کا ایک چھوٹا حصہ۔';

  @override
  String get ideasTitleThree => 'بار بار دیکھنے کے لیے';

  @override
  String get ideasDescriptionThree => 'محفوظ رکھنے والا لمحہ۔';

  @override
  String get ideasTitleFour => 'یہ میں نے بنایا';

  @override
  String get ideasDescriptionFour => 'میری طرف سے کچھ چھوٹا سا۔';

  @override
  String get ideasTitleFive => 'لمبی وضاحت کے بغیر';

  @override
  String get ideasDescriptionFive => 'بس شیئر کرنا تھا۔';

  @override
  String get ideasTitleSix => 'آج کا ایک حصہ';

  @override
  String get ideasDescriptionSix => 'یہ یہاں چھوڑ رہا ہوں۔';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'کمرے، $displayCount غیر پڑھے پیغامات',
      one: 'کمرے، $displayCount غیر پڑھا پیغام',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نئے: $displayCount',
      one: 'نیا: $displayCount',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount غیر پڑھے پیغامات',
      one: '$displayCount غیر پڑھا پیغام',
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
      other: '$displayCount لوگ',
      one: '$displayCount شخص',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount پیغامات',
      one: '$displayCount پیغام',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => 'پچھلے 24 گھنٹے';

  @override
  String get messagesRoomLoading => 'سرگرمی دیکھی جا رہی ہے…';

  @override
  String get messagesRoomLoadFailed => 'سرگرمی لوڈ نہیں ہو سکی۔';

  @override
  String get messagesRoomEmpty => 'حال ہی میں کوئی پیغام نہیں آیا۔ سلام کہیں۔';

  @override
  String get messagesDirect => 'براہ راست';

  @override
  String get messagesRooms => 'کمرے';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'کمرے ($badge)';
  }

  @override
  String get messagesPublicTestRooms => 'عوامی آزمائشی کمرے';

  @override
  String get messagesPublicTestDisclosure =>
      'یہ آزمائشی کمرے عوامی ہیں۔ رسائی رکھنے والا کوئی بھی شخص آپ کے پیغامات پڑھ سکتا ہے۔';

  @override
  String get messagesNoRooms => 'ابھی کوئی کمرہ نہیں';

  @override
  String get messagesRoomConnectionError =>
      'اس کمرے تک رسائی نہیں ہو سکی۔ اپنا کنکشن چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get followedHashtagsTitle => 'فالو کیے گئے ہیش ٹیگز';

  @override
  String get manageHashtags => 'ہیش ٹیگز کا نظم کریں';

  @override
  String get followedHashtagsEmpty =>
      'کسی ہیش ٹیگ کو یہاں دیکھنے کے لیے اس کے صفحے سے فالو کریں۔';

  @override
  String get soundRequestAction => 'یہ آواز مانگیں';

  @override
  String get soundRequestTitle => 'کوئی آپ کی آواز استعمال کرنا چاہتا ہے';

  @override
  String get soundRequestDescription =>
      'اس ویڈیو کی آواز دوبارہ استعمال کرنے کی اجازت دیں تاکہ کوئی بھی اس سے ریمکس بنا سکے۔';

  @override
  String get soundRequestEnable => 'آواز دوبارہ استعمال کرنے کی اجازت دیں';

  @override
  String get soundRequestSent => 'آواز کی درخواست بھیج دی گئی';

  @override
  String get soundReadyTitle => 'آپ کی مانگی ہوئی آواز تیار ہے';

  @override
  String get soundReadyDescription =>
      'اسے اپنی اگلی ویڈیو میں استعمال کریں یا اپنی آوازوں کی لائبریری میں محفوظ کریں۔';

  @override
  String get soundReadyUse => 'یہ آواز استعمال کریں';

  @override
  String get soundReadySave => 'میری آوازوں میں محفوظ کریں';

  @override
  String get soundRequestSaved => 'محفوظ ہو گیا';

  @override
  String get inboxRequestsMarkAllReadShort => 'سب کو پڑھا ہوا نشان زد کریں';

  @override
  String get inboxRequestsDismissed => 'ایک طرف رکھی گئیں';

  @override
  String get inboxRequestsDismissedEmpty => 'ابھی کچھ ایک طرف نہیں رکھا گیا';

  @override
  String get inboxRequestDismiss => 'ایک طرف رکھیں';

  @override
  String get inboxRequestRestore => 'واپس لائیں';

  @override
  String get inboxThreadMarkRead => 'پڑھا ہوا نشان زد کریں';

  @override
  String get inboxThreadMarkedRead => 'پڑھا ہوا نشان زد کر دیا گیا';

  @override
  String get videoEditorLayoutLabel => 'لے آؤٹ';

  @override
  String get videoEditorOpenLayoutSemanticLabel =>
      'کلپس کو اسپلٹ اسکرین میں ترتیب دیں';

  @override
  String get videoEditorMakeSquareLabel => 'مربع';

  @override
  String get videoEditorMakeVerticalLabel => 'عمودی';

  @override
  String get videoEditorMakeSquareSemanticLabel => 'ویڈیو کو مربع بنائیں';

  @override
  String get videoEditorMakeVerticalSemanticLabel => 'ویڈیو کو عمودی بنائیں';

  @override
  String get videoEditorMadeSquareAnnouncement => 'ویڈیو اب مربع ہے';

  @override
  String get videoEditorMadeVerticalAnnouncement => 'ویڈیو اب عمودی ہے';

  @override
  String get videoEditorLayoutTitle => 'لے آؤٹ';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'لے آؤٹ بند کریں';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'لے آؤٹ لگائیں';

  @override
  String get videoEditorLayoutPresetSideBySide => 'ساتھ ساتھ';

  @override
  String get videoEditorLayoutPresetStacked => 'اوپر نیچے';

  @override
  String get videoEditorLayoutPresetThreeStacked => 'تین قطاریں';

  @override
  String get videoEditorLayoutPresetOneOverTwo => 'اوپر ایک، نیچے دو';

  @override
  String get videoEditorLayoutPresetGrid => 'چار خانوں کا گرڈ';

  @override
  String get videoEditorLayoutPresetThreeColumns => 'تین ساتھ ساتھ';

  @override
  String get videoEditorLayoutPresetTwoOverOne => 'اوپر دو، نیچے ایک';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => 'بائیں ایک، دائیں دو';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => 'بائیں دو، دائیں ایک';

  @override
  String get videoEditorLayoutPresetOneOverThree => 'اوپر ایک، نیچے تین';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft =>
      'تصویر میں تصویر، اوپر بائیں';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      'تصویر میں تصویر، اوپر دائیں';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      'تصویر میں تصویر، نیچے بائیں';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      'تصویر میں تصویر، نیچے دائیں';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide => 'ترچھے ساتھ ساتھ';

  @override
  String get videoEditorLayoutPresetSlantedStacked => 'ترچھے اوپر نیچے';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked => 'تین ترچھی قطاریں';

  @override
  String get videoEditorLayoutPresetFourColumns => 'چار ساتھ ساتھ';

  @override
  String get videoEditorLayoutPresetFourStacked => 'چار قطاریں';

  @override
  String get videoEditorLayoutPresetThreeOverOne => 'اوپر تین، نیچے ایک';

  @override
  String get videoEditorLayoutPresetOneBesideThree => 'بائیں ایک، دائیں تین';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => 'بائیں تین، دائیں ایک';

  @override
  String get videoEditorLayoutPresetCircleTopLeft => 'گول کھڑکی، اوپر بائیں';

  @override
  String get videoEditorLayoutPresetCircleTopRight => 'گول کھڑکی، اوپر دائیں';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft => 'گول کھڑکی، نیچے بائیں';

  @override
  String get videoEditorLayoutPresetCircleBottomRight =>
      'گول کھڑکی، نیچے دائیں';

  @override
  String get videoEditorLayoutPresetTwoCircles => 'دو گول کھڑکیاں';

  @override
  String get videoEditorLayoutPresetThreeCircles => 'تین گول کھڑکیاں';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'خانہ $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'خانہ $number، خالی';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel => 'خانے کا کلپ بدلیں';

  @override
  String get videoEditorLayoutRemoveClipLabel => 'خانے سے کلپ ہٹائیں';

  @override
  String get videoEditorLayoutGapLabel => 'فاصلہ';

  @override
  String get videoEditorLayoutBorderColorLabel => 'بارڈر کا رنگ';

  @override
  String get videoEditorLayoutApplying => 'آپ کا لے آؤٹ ترتیب دیا جا رہا ہے…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'مرحلہ $step از $count';
  }

  @override
  String get videoEditorLayoutFailed => 'لے آؤٹ نہیں لگ سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      'کچھ کلپس نہیں سما سکے — تمام خانے بھر چکے ہیں۔';

  @override
  String userRowPosted(String time) {
    return '$time پوسٹ کی گئی';
  }

  @override
  String get inboxActionLeaveGroup => 'گروپ چھوڑیں';

  @override
  String get inboxGroupMemberNamesSeparator => '، ';

  @override
  String get inboxGroupMembers => 'گروپ کے ارکان';

  @override
  String get inboxRenameGroup => 'گروپ کا نام بدلیں';

  @override
  String get inboxGroupNameLabel => 'گروپ کا نام';

  @override
  String get inboxRenameGroupSave => 'محفوظ کریں';

  @override
  String get inboxRenameGroupFailed =>
      'گروپ کا نام نہیں بدلا جا سکا۔ دوبارہ کوشش کریں۔';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'آپ نے گروپ کا نام “$name” رکھ دیا';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender نے گروپ کا نام “$name” رکھ دیا';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'گروپ کا نام اب “$name” ہے';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => 'گروپ چھوڑیں؟';

  @override
  String get inboxLeaveGroupConfirmBody =>
      'یہ آپ کے ان باکس سے ہٹ جائے گا، اور نئے پیغامات اسے واپس نہیں لائیں گے۔ دوبارہ شامل ہونے کے لیے اس میں پھر سے لکھیں۔ دوسروں کو اطلاع نہیں دی جاتی۔';

  @override
  String get inboxLeaveGroupConfirmConfirm => 'چھوڑیں';

  @override
  String get inboxLeftGroup => 'آپ نے گروپ چھوڑ دیا';

  @override
  String get listPrivateConversionTooLarge =>
      'یہ فہرست نجی بنانے کے لیے بہت بڑی ہے۔ پہلے کچھ ویڈیوز ہٹائیں۔ آپ کی تبدیلیاں یہیں موجود ہیں اور ابھی محفوظ نہیں ہوئی ہیں۔';

  @override
  String get listsDiscoveryLoadingLabel => 'فہرستیں لوڈ ہو رہی ہیں';

  @override
  String get listsDiscoveryEmpty =>
      'اس بار کوئی فہرست ہاتھ نہیں آئی۔ ریفریش کے لیے کھینچیں۔';

  @override
  String get listSearchPeopleUnavailable =>
      'لوگوں کی فہرستیں فی الحال دستیاب نہیں ہیں۔';

  @override
  String get listSearchVideosUnavailable =>
      'ویڈیو کی فہرستیں فی الحال دستیاب نہیں ہیں۔';

  @override
  String get authAccountCleanupFailed =>
      'پچھلے اکاؤنٹ کا ڈیٹا صاف نہیں کیا جا سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get peopleListsAddPeopleSearchHint => 'لوگ تلاش کریں';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return '$name کو فہرست سے ہٹائیں';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      'فہرست اپڈیٹ نہیں ہو سکی۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return '$name کو فہرست میں شامل کریں';
  }

  @override
  String get listMakePublicLabel => 'عوامی بنائیں';

  @override
  String get listMakePublicSubtitle => 'دوسروں کو یہ فہرست دیکھنے دیں';

  @override
  String get listVideoNotAdded =>
      'آپ کی فہرست بن گئی، لیکن یہ ویڈیو شامل نہیں ہوئی۔';

  @override
  String get listPrivateCollaboratorsWarning =>
      'اس فہرست کو نجی بنانے سے اس کے معاونین بھی ہٹ جائیں گے۔';

  @override
  String get listVideoPendingSync =>
      'آپ کی فہرست اور ویڈیو یہاں محفوظ ہیں۔ ویڈیو ہم آہنگ ہونے کا انتظار کر رہی ہے۔';

  @override
  String get listRetrySync => 'اب ہم آہنگ کریں';

  @override
  String get listRelayBlocked =>
      'ریلے نے یہ تبدیلی مسترد کر دی۔ آپ کی ترامیم اس ڈیوائس پر محفوظ ہیں۔';

  @override
  String get listConflictNotice =>
      'یہ فہرست کسی اور جگہ تبدیل ہوئی ہے۔ آپ کی مقامی تبدیلیاں اب بھی یہاں محفوظ ہیں۔';

  @override
  String get listUseLatestVersion => 'تازہ ترین ہم وقت کردہ فہرست استعمال کریں';

  @override
  String get listDiscardDraftConfirmation =>
      'اس سے آپ کی مقامی تبدیلیاں حذف ہو جائیں گی اور ان کی جگہ تازہ ترین ہم وقت کردہ فہرست آ جائے گی۔';

  @override
  String get listDiscardLocalEdits => 'مقامی تبدیلیاں حذف کریں';

  @override
  String get listPermissionsUnconfirmed =>
      'اس تبدیلی کی تصدیق نہیں ہو سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get listRecoveryPending =>
      'اس فہرست میں ایسی تبدیلیاں ہیں جو ہم آہنگی کی منتظر ہیں۔';

  @override
  String get listPermissionsRecoveryPending =>
      'آپ کی تبدیلی قبول کر لی گئی ہے۔ اسے محفوظ کرنے کے لیے اب ہم آہنگ کریں پر ٹیپ کریں۔ تب تک ترمیم موقوف ہے۔';

  @override
  String get listRecoveryReadOnly =>
      'ویڈیو فہرستوں میں محفوظ کی گئی کچھ تبدیلیوں کو بحال کرنے کی ضرورت ہے۔ آپ ویڈیو فہرستیں دیکھ سکتے ہیں، لیکن ترمیم عارضی طور پر روک دی گئی ہے۔';

  @override
  String get listAddToLists => 'فہرستوں میں شامل کریں';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'آپ کا اکاؤنٹ حذف کرنے کی کارروائی جاری ہے، لیکن ہم آپ کو سائن آؤٹ نہیں کر سکے۔ دوبارہ کوشش کریں۔';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'آپ کا Divine اکاؤنٹ حذف کر دیا گیا ہے، لیکن آپ اس ڈیوائس پر اب بھی سائن ان ہیں۔ دوبارہ کوشش کریں۔';

  @override
  String get videoEditorLoopRepairSmoothed => 'لوپ ہموار ہو گیا';

  @override
  String get videoEditorLoopRepairProgress => 'آپ کا لوپ سیدھا کیا جا رہا ہے…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'لوپ ہموار ہو گیا۔ $seconds سیکنڈ ہٹا دیے گئے۔';
  }

  @override
  String get notificationFromDivine => 'Divine کی طرف سے';

  @override
  String get announcementUnavailable => 'یہ اعلان اب دستیاب نہیں ہے۔';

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
  String get creatorHighlightLabel => 'آج کی آپ کی خاص جھلک';

  @override
  String creatorHighlightCreatedToday(int count) {
    return 'آج آپ کی بنائی ہوئی ویڈیوز: $count۔';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return 'اس ہفتے تخلیق کے دن: $count۔ بناتے رہیے۔';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'اس ہفتے آپ کی پوسٹ کی ہوئی ویڈیوز پر اب تک کے کل ویوز: $countString۔';
  }

  @override
  String get creatorHighlightTopVideo =>
      'اس ہفتے آپ کی پوسٹ کی ہوئی ویڈیوز میں سب سے زیادہ دیکھی جانے والی ویڈیو';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'اب تک کے ویوز: $countString، اور سلسلہ جاری ہے۔';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'اس ہفتے آپ کی پوسٹ کی ہوئی ویڈیوز پر اب تک کی کل پسندیں: $countString۔';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'اس ہفتے آپ کی پوسٹ کی ہوئی ویڈیوز پر اب تک کے کل تبصرے: $countString۔';
  }

  @override
  String get creatorHighlightAnalytics => 'اپنے اعداد و شمار دیکھیں';

  @override
  String get creatorHighlightInvite => 'اپنے دوستوں کو لائیں';

  @override
  String get inviteFriendsTitle => 'اپنے دوستوں کو لائیں';

  @override
  String get inviteFriendsMessageLabel => 'آپ کا پیغام';

  @override
  String get inviteFriendsDefaultMessage =>
      'آپ کو Vine یاد ہے؟ یہ واپس آ گیا ہے اور انہوں نے AI پر پابندی لگا دی ہے!';

  @override
  String inviteFriendsLinkNote(String url) {
    return 'آپ کا لنک آخر میں شامل کر دیا جاتا ہے: $url';
  }

  @override
  String get inviteFriendsShare => 'شیئر';

  @override
  String get inviteFriendsShareFailed =>
      'شیئرنگ نہیں کھل سکی۔ دوبارہ کوشش کریں۔';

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
      'آئیں مل کر ویڈیو بنائیں! Divine کھولیں، میرے روم میں شامل ہوں اور اپنا حصہ فلمائیں۔';

  @override
  String get collabRoomJoinDmBody =>
      'میں شامل ہوں! اپنا حصہ فلمانے کا انتظار ہے۔';

  @override
  String get collabRoomDeclineDmBody => 'اس بار نہیں آ سکتا۔ مزے کریں!';

  @override
  String get collabRoomLeaveDmBody => 'میں نے ہمارا ویڈیو روم چھوڑ دیا۔';

  @override
  String get collabRoomStartedDmBody =>
      'فلم بندی شروع! Divine کھولیں اور اپنا حصہ فلمائیں۔';

  @override
  String get collabRoomPostedDmBody =>
      'ہماری ویڈیو لائیو ہے! شامل ہونے کا شکریہ۔';

  @override
  String get collabRoomCancelledDmBody =>
      'میں نے ہمارا ویڈیو روم منسوخ کر دیا۔';

  @override
  String get collabRoomUpdatedDmBody =>
      'ہمارے ویڈیو روم میں تبدیلی ہوئی ہے۔ دیکھنے کے لیے Divine کھولیں۔';

  @override
  String get collabRoomCameraMode => 'ساتھ مل کر';

  @override
  String get collabRoomTitle => 'مل کر بنائیں';

  @override
  String get collabRoomMissing => 'یہ روم اب موجود نہیں۔';

  @override
  String get collabRoomYou => 'آپ';

  @override
  String get collabRoomHost => 'میزبان';

  @override
  String get collabRoomStatusInvited => 'مدعو';

  @override
  String get collabRoomStatusJoined => 'شامل';

  @override
  String get collabRoomStatusPartIn => 'حصہ آ گیا';

  @override
  String get collabRoomStatusDeclined => 'شامل نہیں ہو سکتے';

  @override
  String get collabRoomStatusLeft => 'چھوڑ دیا';

  @override
  String get collabRoomStatusRemoved => 'اس بار شامل نہیں';

  @override
  String get collabRoomPickLayout => 'لے آؤٹ چنیں';

  @override
  String get collabRoomStartButton => 'فلم بندی شروع کریں';

  @override
  String get collabRoomStartHint =>
      'کسی کے شامل ہوتے ہی شروع کریں۔ جو تب تک شامل نہ ہو، وہ اس بار حصہ نہیں لے گا۔';

  @override
  String get collabRoomWaitingForHost =>
      'میزبان کے فلم بندی شروع کرنے کا انتظار ہے۔';

  @override
  String get collabRoomJoinButton => 'شامل ہوں';

  @override
  String get collabRoomLeaveButton => 'روم چھوڑیں';

  @override
  String get collabRoomFilmPartButton => 'اپنا حصہ فلمائیں';

  @override
  String get collabRoomRefilmPartButton => 'دوبارہ فلمائیں';

  @override
  String get collabRoomFilmHint =>
      'ہر کوئی اپنا حصہ خود فلماتا ہے۔ اسے آپ کے خانے کی شکل میں کاٹا جاتا ہے۔';

  @override
  String get collabRoomComposeButton => 'جوڑیں';

  @override
  String get collabRoomComposeWaiting => 'سب کے حصوں کا انتظار ہے۔';

  @override
  String get collabRoomSoundHint =>
      'کسی حصے کی آواز استعمال کرنے کے لیے اسے تھپتھپائیں۔';

  @override
  String get collabRoomSoundSemanticLabel => 'اس حصے کی آواز استعمال کریں';

  @override
  String get collabRoomRemoveMember => 'ہٹائیں';

  @override
  String get collabRoomCancelButton => 'منسوخ کریں';

  @override
  String get collabRoomCancelConfirmTitle => 'یہ ویڈیو منسوخ کریں؟';

  @override
  String get collabRoomCancelConfirmBody => 'روم سب کے لیے بند ہو جائے گا۔';

  @override
  String get collabRoomPickNewLayout =>
      'کوئی نکل گیا ہے۔ باقی لوگوں کے لیے لے آؤٹ چنیں۔';

  @override
  String get collabRoomPickLayoutForAll =>
      'کوئی شامل ہو گیا ہے۔ سب کے لیے لے آؤٹ چنیں۔';

  @override
  String get collabRoomComposing => 'جوڑا جا رہا ہے…';

  @override
  String get collabRoomComposeFailed =>
      'ویڈیو جوڑی نہیں جا سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get collabRoomPosted => 'یہ ویڈیو لائیو ہے۔ سب نے کمال کیا!';

  @override
  String get collabRoomCancelled => 'یہ روم منسوخ کر دیا گیا۔';

  @override
  String get collabRoomActionFailed =>
      'یہ نہیں ہو سکا۔ اپنا کنکشن چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get collabRoomRemovedYou => 'اس بار آپ شامل نہیں۔';

  @override
  String get collabRoomDeclinedYou => 'آپ نے اس بار انکار کیا۔';

  @override
  String get collabRoomPartSent =>
      'آپ کا حصہ پہنچ گیا۔ میزبان سب کچھ جوڑیں گے۔';

  @override
  String get collabRoomPartTitle => 'آپ کا حصہ';

  @override
  String get collabRoomPartRendering => 'آپ کا حصہ تیار ہو رہا ہے…';

  @override
  String get collabRoomPartRenderFailed => 'آپ کا حصہ تیار نہیں ہو سکا۔';

  @override
  String get collabRoomPartSendButton => 'اپنا حصہ بھیجیں';

  @override
  String collabRoomPartUploading(String progress) {
    return 'آپ کا حصہ اپ لوڈ ہو رہا ہے… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'اپ لوڈ ہو گیا۔ بھیجنے کے لیے تیار۔';

  @override
  String get collabRoomInviteAgain => 'دوبارہ مدعو کریں';

  @override
  String get collabRoomLeaveConfirmTitle => 'یہ روم چھوڑیں؟';

  @override
  String get collabRoomLeaveConfirmBody =>
      'صرف میزبان آپ کو دوبارہ مدعو کر سکتا ہے۔';

  @override
  String get collabRoomPartSendFailed =>
      'آپ کا حصہ نہیں بھیجا جا سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get collabRoomLobbyTitle => 'مل کر ویڈیو بنائیں';

  @override
  String get collabRoomLobbyBody =>
      'زیادہ سے زیادہ 3 دوستوں کو مدعو کریں۔ ہر کوئی اپنا حصہ فلماتا ہے، اور سب ایک اسپلٹ اسکرین ویڈیو میں جڑ جاتا ہے۔';

  @override
  String get collabRoomLobbyBodyShort =>
      'زیادہ سے زیادہ 3 دوست۔ ایک اسپلٹ اسکرین ویڈیو۔';

  @override
  String get collabRoomLobbyInvite => 'دوستوں کو مدعو کریں';

  @override
  String get collabRoomInvitePickerTitle => 'کون شامل ہے؟';

  @override
  String get collabRoomTileHosting => 'آپ کا روم';

  @override
  String get collabRoomTileGuest => 'کسی دوست کا روم';

  @override
  String collabRoomTileOwner(String name) {
    return '$name کا روم';
  }

  @override
  String get collabRoomTileInvited => 'آپ کو دعوت ملی ہے';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'حصے فلمائے جا رہے ہیں · $total میں سے $done';
  }

  @override
  String get collabRoomPhaseLobby => 'لوگوں کے شامل ہونے کا انتظار';

  @override
  String get collabRoomPhaseReady => 'فلم بندی کے لیے تیار';

  @override
  String get collabRoomPhaseWaitingForHost =>
      'میزبان کے فلم بندی شروع کرنے کا انتظار';

  @override
  String get collabRoomCreateFailed =>
      'دعوت نامے نہیں بھیجے جا سکے۔ دوبارہ کوشش کریں۔';

  @override
  String get collabRoomInviteCardTitle => 'آئیں مل کر ویڈیو بنائیں';

  @override
  String get collabRoomInviteCardBody =>
      'روم میں شامل ہوں، اور ہر کوئی اپنا حصہ فلمائے۔';

  @override
  String get collabRoomOpenButton => 'روم کھولیں';

  @override
  String get collabRoomCallMute => 'آواز بند کریں';

  @override
  String get collabRoomCallUnmute => 'آواز کھولیں';

  @override
  String get collabRoomCallCameraOn => 'کیمرہ آن کریں';

  @override
  String get collabRoomCallCameraOff => 'کیمرہ بند کریں';

  @override
  String get collabRoomCallConnecting => 'آپ کی کال جوڑی جا رہی ہے…';

  @override
  String get collabRoomCallFailed =>
      'کال شروع نہیں ہو سکی۔ دیکھیں کہ Divine کو آپ کا مائیکروفون استعمال کرنے کی اجازت ہے۔';

  @override
  String get collabRoomCallUnreachable =>
      'دوسروں سے رابطہ نہیں ہو سکا۔ اپنا کنکشن چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get collabRoomCallJoin => 'کال میں شامل ہوں';

  @override
  String get collabRoomCallCameraFailed => 'آپ کا کیمرہ آن نہیں ہو سکا۔';

  @override
  String get collabRoomCallMuted => 'خاموش';

  @override
  String get collabRoomSwapSeatHint =>
      'لے آؤٹ میں دو جگہوں کو تھپتھپائیں تاکہ وہ آپس میں بدل جائیں۔';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'یہ جگہ بدلیں';

  @override
  String get collabRoomArrangementSideBySide => 'ساتھ ساتھ';

  @override
  String get collabRoomArrangementSeries => 'ایک کے بعد ایک';

  @override
  String get collabRoomPartLengthLabel => 'ہر حصہ';

  @override
  String get collabRoomSwapOrderHint =>
      'ترتیب بدلنے کے لیے دو حصوں کو تھپتھپائیں۔';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'ہر کوئی اپنا حصہ خود فلماتا ہے، زیادہ سے زیادہ $seconds سیکنڈ۔ حصے ایک کے بعد ایک چلتے ہیں۔';
  }

  @override
  String get collabRoomSeriesReadyHint => 'سب حصے آ گئے۔ انہیں جوڑیں!';

  @override
  String get badgeDiscoveryTitle => 'بیجز لوگوں کو اکٹھا کرتے ہیں';

  @override
  String get badgeDiscoveryBody =>
      'کوئی بھی بیجز بنا سکتا ہے اور دے سکتا ہے۔ آپ منتخب کرتے ہیں کہ آپ کے پروفائل پر کون سے بیجز نظر آئیں۔ کسی بیج کو دیکھ کر اس کی کمیونٹی سے واقف ہوں اور اس کے لوگوں کو فالو کریں۔';

  @override
  String get badgeDiscoveryMyBadges => 'میرے بیجز';

  @override
  String get badgeDiscoveryEmpty =>
      'ابھی کوئی کمیونٹی نہیں ملی۔ دوبارہ کوشش کے لیے نیچے کھینچیں۔';

  @override
  String get badgeCommunityFollowHint =>
      'کمیونٹی کی ویڈیوز آپ کی فالوونگ فیڈ میں شامل کرتا ہے۔ لوگوں کو الگ الگ فالو کریں۔';

  @override
  String get badgeOfficialLabel => 'آفیشل';

  @override
  String badgeDiscoveryCardLabel(String badgeName, String issuerName) {
    return '$badgeName، $issuerName';
  }

  @override
  String badgeDiscoveryOfficialCardLabel(
    String badgeName,
    String issuerName,
    String officialLabel,
  ) {
    return '$badgeName، $issuerName، $officialLabel';
  }

  @override
  String badgeDiscoveryWebsiteLabel(String website) {
    return '$website پر مزید جانیں';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return '$badgeName کی ویڈیوز';
  }

  @override
  String get menuBarEdit => 'ترمیم';

  @override
  String get menuBarUndo => 'واپس کریں';

  @override
  String get menuBarRedo => 'دوبارہ کریں';

  @override
  String get menuBarCut => 'کاٹیں';

  @override
  String get menuBarCopy => 'کاپی کریں';

  @override
  String get menuBarPaste => 'چسپاں کریں';

  @override
  String get menuBarSelectAll => 'سب منتخب کریں';

  @override
  String get menuBarView => 'منظر';

  @override
  String get menuBarVideo => 'ویڈیو';

  @override
  String get menuBarPreviousVideo => 'پچھلی ویڈیو';

  @override
  String get menuBarNextVideo => 'اگلی ویڈیو';

  @override
  String get menuBarPlayPause => 'چلائیں/روکیں';

  @override
  String get menuBarMute => 'میوٹ کریں';

  @override
  String get menuBarUnmute => 'ان میوٹ کریں';

  @override
  String get menuBarWindow => 'ونڈو';

  @override
  String get menuBarHelp => 'مدد';

  @override
  String get emailConfirmationTitle => 'اپنی ای میل کی تصدیق کریں';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return 'ہم نے $email پر ایک لنک بھیجا ہے۔ پیغامات کھولنے اور ہمیشہ اپنے اکاؤنٹ میں واپس آ سکنے کے لیے یہ لنک کھولیں۔';
  }

  @override
  String get emailConfirmationResendButton => 'ای میل دوبارہ بھیجیں';

  @override
  String emailConfirmationNotice(String email) {
    return 'خوش آمدید! اپنے اکاؤنٹ کی تصدیق کے لیے $email چیک کریں۔';
  }

  @override
  String get emailConfirmationResendSent =>
      'تصدیق کی درخواست موصول ہوئی۔ اپنا ان باکس دیکھیں۔';

  @override
  String get emailConfirmationResendFailed =>
      'یہ نہیں بھیجی جا سکی۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get emailConfirmationMessagesTitle =>
      'پیغامات شروع کرنے کے لیے اپنی ای میل کی تصدیق کریں';

  @override
  String emailConfirmationMessagesBody(String email) {
    return 'ہم نے $email پر جو لنک بھیجا ہے اسے کھولیں۔ پھر پیغامات پوری طرح آپ کے ہیں۔';
  }

  @override
  String get emailConfirmationCheckInbox =>
      'تصدیقی لنک کے لیے اپنا ان باکس دیکھیں۔';

  @override
  String get emailConfirmationDone =>
      'ای میل کی تصدیق ہو گئی۔ پیغامات کھل گئے ہیں۔';

  @override
  String get emailConfirmationLinkConfirmed => 'ای میل کی تصدیق ہو گئی۔';

  @override
  String get emailConfirmationAddEmailTitle => 'ای میل شامل کریں';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      'آپ کے اکاؤنٹ میں ابھی کوئی ای میل نہیں ہے۔ ایک ای میل شامل کریں تاکہ آپ ہمیشہ واپس آ سکیں۔';

  @override
  String get emailConfirmationAddEmailButton => 'ای میل شامل کریں';

  @override
  String get emailConfirmationSendBlocked =>
      'پیغامات بھیجنے کے لیے اپنی ای میل کی تصدیق کریں۔';

  @override
  String get emailConfirmationCapReached =>
      'نئے اکاؤنٹس کے لیے فی گھنٹہ کی حد یہی ہے۔ یہ حد ختم کرنے کے لیے اپنی ای میل کی تصدیق کریں۔';

  @override
  String get findPeopleTitle => 'لوگوں کو تلاش کریں';

  @override
  String get findPeopleDescription =>
      'فعال تخلیق کاروں اور بحال شدہ Vine آرکائیوز کو فالو کریں۔';

  @override
  String get findPeopleSuggested => 'آپ کے لیے تجویز کردہ';

  @override
  String get findPeopleArchive => 'بحال شدہ Vine آرکائیو';

  @override
  String get findPeopleEmpty =>
      'فی الحال مزید تجاویز نہیں ہیں۔ کسی کو تلاش کر کے دیکھیں۔';

  @override
  String get findPeopleDismiss => 'تجویز ہٹائیں';

  @override
  String get findPeopleLoadMore => 'مزید لوڈ کریں';

  @override
  String get findPeopleContinueWatching => 'دیکھنا جاری رکھیں';

  @override
  String get settingsSearchHint => 'ترتیبات میں تلاش کریں';

  @override
  String get settingsSearchNoResults =>
      'کوئی ترتیب نہیں ملی۔ کوئی اور لفظ آزمائیں۔';

  @override
  String get settingsSearchTextSizeKeywords =>
      'فونٹ سائز زوم بڑے حروف چھوٹے حروف بڑا کریں چھوٹا کریں رسائی';

  @override
  String get settingsSearchAppearanceKeywords => 'تھیم تاریک موڈ روشن موڈ رنگ';

  @override
  String get libraryBackupTitle => 'لائبریری کا بیک اپ';

  @override
  String get settingsStorageBackupDescription =>
      'اپنے کلپس اور مسودے کسی دوسرے آلے پر منتقل کریں۔ ان کی مواد اسناد بھی ساتھ جائیں گی۔';

  @override
  String get settingsStorageBackupButton => 'بیک اپ یا بحال کریں';

  @override
  String get libraryBackupIntro =>
      'اپنی کلپس اور مسودے ایک فائل میں محفوظ کریں، پھر اسے کسی دوسرے آلے پر بحال کریں۔ مواد اسناد آپ کی کلپس کے ساتھ رہتی ہیں۔';

  @override
  String get libraryBackupEncryptionNote =>
      'فائل خفیہ کاری شدہ ہے۔ اسے صرف آپ کا اکاؤنٹ کھول سکتا ہے۔';

  @override
  String get libraryBackupBackUpButton => 'لائبریری کا بیک اپ لیں';

  @override
  String get libraryBackupRestoreButton => 'بیک اپ سے بحال کریں';

  @override
  String get libraryBackupPreparing => 'آپ کی لائبریری تیار کی جا رہی ہے…';

  @override
  String get libraryBackupWriting => 'بیک اپ محفوظ ہو رہا ہے…';

  @override
  String get libraryBackupReading => 'بیک اپ کھل رہا ہے…';

  @override
  String get libraryBackupRestoring => 'لائبریری بحال ہو رہی ہے…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$total میں سے $done';
  }

  @override
  String get libraryBackupKeepOpen => 'مکمل ہونے تک Divine کو کھلا رکھیں۔';

  @override
  String get libraryBackupSavedTitle => 'بیک اپ محفوظ ہو گیا';

  @override
  String get libraryBackupRestoredTitle => 'لائبریری بحال ہو گئی';

  @override
  String get libraryBackupSizeLabel => 'سائز';

  @override
  String get libraryBackupLeftOutTitle =>
      'کچھ کلپس بیک اپ میں شامل نہیں ہوں گی';

  @override
  String get libraryBackupLeftOutIntro =>
      'بیک اپ میں صرف وہ کلپس شامل ہوتی ہیں جن کے پاس مواد اسناد ہوں، اور وہ مسودے جن کی سب کلپس کے پاس یہ اسناد ہوں، تاکہ ہر بحال شدہ چیز یہ ثابت کرتی رہے کہ وہ Divine سے بنائی گئی۔ یہ شامل نہیں ہو سکتیں:';

  @override
  String get libraryBackupLeftOutLabel => 'چھوڑی گئی کلپس';

  @override
  String get libraryBackupBackUpRestButton => 'باقی کا بیک اپ لیں';

  @override
  String get libraryBackupNothingLeft =>
      'ابھی کچھ بھی بیک اپ میں شامل نہیں ہو سکتا۔';

  @override
  String get libraryBackupLeftOutMissingFootage =>
      'اس کی ویڈیو فائل اب اس آلے پر موجود نہیں۔';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      'اس کی مواد اسناد ابھی شامل نہیں ہو سکیں، شاید آپ آف لائن ہیں۔ اسے شامل کرنے کے لیے بعد میں دوبارہ بیک اپ لیں۔';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'Divine کا یہ ورژن مواد اسناد شامل نہیں کر سکتا۔';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'اسٹاپ موشن کلپس تصاویر سے بنتی ہیں، اور تصاویر مواد اسناد نہیں رکھ سکتیں۔';

  @override
  String get libraryBackupLeftOutNoProof =>
      'اس کے پاس مواد اسناد نہیں ہیں، اور Divine انہیں بعد میں شامل نہیں کر سکتا۔';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'اس کی مواد اسناد اس بات کی تصدیق نہیں کرتیں کہ یہ Divine سے بنائی گئی۔';

  @override
  String get libraryBackupLeftOutDraftsLabel => 'چھوڑے گئے مسودے';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'اس کی ایک کلپ اب اس آلے پر موجود نہیں۔';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'اس کی ایک کلپ میں مواد اسناد ابھی شامل نہیں ہو سکیں، شاید آپ آف لائن ہیں۔ اسے شامل کرنے کے لیے بعد میں دوبارہ بیک اپ لیں۔';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'اس کی ایک کلپ کے پاس مواد اسناد نہیں ہیں، اور Divine انہیں بعد میں شامل نہیں کر سکتا۔';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'اس کی ایک کلپ کی مواد اسناد اس بات کی تصدیق نہیں کرتیں کہ وہ Divine سے بنائی گئی۔';

  @override
  String get libraryBackupAlreadyHereLabel => 'اس آلے پر پہلے سے موجود';

  @override
  String get libraryBackupUnreadableLabel => 'چھوڑ دیا گیا، پڑھا نہیں جا سکا';

  @override
  String get libraryBackupUnprovenLabel =>
      'چھوڑ دیا گیا، درست مواد اسناد نہیں ہیں';

  @override
  String get libraryBackupDoneButton => 'ہو گیا';

  @override
  String get libraryBackupUnavailable =>
      'آپ کا اکاؤنٹ ابھی تیار نہیں ہے۔ تھوڑی دیر میں دوبارہ کوشش کریں۔';

  @override
  String get libraryBackupNothingToBackUp => 'ابھی بیک اپ کے لیے کچھ نہیں ہے۔';

  @override
  String get libraryBackupSignerFailed =>
      'آپ کے اکاؤنٹ کی کلید تک رسائی نہیں ہو سکی۔ اپنا کنکشن چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get libraryBackupCheckUnavailable =>
      'مواد کی اسناد کی جانچ نہیں ہو سکی۔ انٹرنیٹ سے جڑیں اور دوبارہ کوشش کریں۔';

  @override
  String get libraryBackupWrongAccount =>
      'یہ بیک اپ کسی دوسرے اکاؤنٹ کا ہے۔ اسے بحال کرنے کے لیے اسی اکاؤنٹ سے سائن ان کریں۔';

  @override
  String get libraryBackupNotABackup => 'یہ فائل Divine کا بیک اپ نہیں ہے۔';

  @override
  String get libraryBackupNewerVersion =>
      'یہ بیک اپ Divine کے نئے ورژن کا ہے۔ ایپ اپ ڈیٹ کریں اور دوبارہ کوشش کریں۔';

  @override
  String get libraryBackupDamaged =>
      'یہ بیک اپ خراب ہے۔ کچھ بھی بحال نہیں ہوا۔';

  @override
  String get libraryBackupStorageFailed =>
      'فائل پڑھی یا لکھی نہیں جا سکی۔ چیک کریں کہ کافی جگہ موجود ہے اور دوبارہ کوشش کریں۔';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'NSFW مواد کی ترتیبات divine.video پر منظم کی جاتی ہیں۔';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'یہ ویڈیو عمر کی حد کے تحت ہے۔ بالغوں کے مواد کی ترتیبات divine.video پر منظم کریں۔';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' Divine قابل اعتراض مواد یا بدسلوکی کرنے والے صارفین کے لیے کوئی رواداری نہیں رکھتا۔';

  @override
  String get cameraTipsOpenLabel => '6 سیکنڈ کے مشورے';

  @override
  String get cameraTipsSheetTitle => '6 سیکنڈ کے مشورے';

  @override
  String get cameraTipsAttribution => '@howtodivine کے ٹیوٹوریلز';

  @override
  String get cameraTipsRecommendedSection => 'اس ٹول کے لیے';

  @override
  String get cameraTipsMoreSection => 'مزید 6 سیکنڈ کے مشورے';

  @override
  String get cameraTipsAllSection => '6 سیکنڈ کے ٹیوٹوریلز دیکھیں';

  @override
  String get cameraTipsLoadErrorTitle => 'ویڈیو ٹیوٹوریلز لوڈ نہیں ہو سکے';

  @override
  String get cameraTipsLoadErrorRetry => 'دوبارہ کوشش کریں';

  @override
  String get cameraTipsEmptyMessage =>
      '@howtodivine کے نئے 6 سیکنڈ ٹیوٹوریلز کے لیے جلد دوبارہ دیکھیں۔';

  @override
  String get cameraTipsPlayVideoLabel => 'ٹیوٹوریل چلائیں';

  @override
  String get cameraTipsPauseVideoLabel => 'ٹیوٹوریل روکیں';

  @override
  String get cameraTipsClosePlayerLabel => 'ٹیوٹوریل پلیئر بند کریں';

  @override
  String get cameraTipsFullscreenLabel => 'ٹیوٹوریل فل اسکرین میں دیکھیں';

  @override
  String get cameraTipsExitFullscreenLabel => 'فل اسکرین سے باہر نکلیں';

  @override
  String get cameraTipsLoadingLabel => 'ٹیوٹوریلز لوڈ ہو رہے ہیں';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return 'موسیقی: $work از $author';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'تخلیق کار';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$source پر $author';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'لائسنس';

  @override
  String get cameraTipsCreditEdited => 'اس ٹیوٹوریل کے لیے ترمیم کی گئی';

  @override
  String get cameraTipsVideoUnavailable => 'پیش نظارہ فی الحال دستیاب نہیں';

  @override
  String get cameraTipsQuickTipCapture =>
      '6 سیکنڈ تک کے کلپس ریکارڈ کرنے کے لیے شٹر کو ٹیپ کریں یا دبا کر رکھیں، پھر ایڈیٹر میں بہتر بنائیں۔';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'ایک وقت میں ایک فریم لینے اور لوپنگ اینیمیشن بنانے کے لیے شٹر کو ٹیپ کریں۔';

  @override
  String get cameraTipsQuickTipTogether =>
      'دوستوں کو ساتھ مل کر اسپلٹ اسکرین 6 سیکنڈ لوپ فلمانے کی دعوت دیں۔';

  @override
  String get cameraTipsQuickTipClassic =>
      'فوری 6 سیکنڈ لوپس کے لیے مربع پیش نظارے پر کہیں بھی ٹیپ کر کے دبا کر رکھیں۔';

  @override
  String get cameraTipsQuickTipUpload =>
      'فیڈ کو انسانی تخلیق رکھنے کے لیے ہر Divine ویڈیو ایپ کے اندر ہی فلمائی جاتی ہے۔';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'کلپس کاٹیں، آوازیں شامل کریں، ڈرائنگ کریں یا اسٹیکرز لگائیں — آپ کا ڈرافٹ محفوظ رہتا ہے۔';

  @override
  String get cameraTipsQuickTipEditorText =>
      'ٹیکسٹ اوورلیز کو اسٹائل کریں اور اپنے فریم پر کہیں بھی گھسیٹیں۔';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      'اپنی ویڈیو پر براہِ راست ڈرا کریں، لمحات نمایاں کریں، یا چھپانے والے حصے ڈھانپ دیں۔';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'مینشن، پرامپٹ یا جواب کے اسٹیکرز شامل کریں تاکہ دوسرے آپ کے لوپ میں شامل ہو سکیں۔';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      'موسیقی، کسٹم آوازیں یا وائس اوور شامل کریں اور اپنے کلپس کے ساتھ ہم آہنگ کریں۔';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'کلپس کو اسپلٹ اسکرین لے آؤٹ میں ترتیب دیں یا فلوٹنگ اوورلے کے طور پر الگ کریں۔';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'اپنے لوپ کو منفرد انداز دینے کے لیے بصری ایفیکٹس، فلٹرز یا رنگ کی ترتیبات یکجا کریں۔';

  @override
  String get videoRecorderShutterHintCapture =>
      'فلمانے کے لیے ٹیپ کریں یا دبا کر رکھیں';

  @override
  String get videoRecorderShutterHintStopMotion => 'فریم لینے کے لیے ٹیپ کریں';

  @override
  String get videoRecorderShutterHintClassic =>
      'فلمانے کے لیے کہیں بھی ٹیپ کر کے دبا کر رکھیں';

  @override
  String get walletTitle => 'والٹ';

  @override
  String get walletSettingsSubtitle => 'Cashu ecash اور Zaps';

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
      'یہ والٹ اس اکاؤنٹ کے لیے دستیاب نہیں ہے۔';

  @override
  String get walletApprovalNeededTitle => 'والٹ سیٹ اپ کی منظوری دیں';

  @override
  String get walletApprovalNeededBody =>
      'آپ کے سائنر کو Cashu والٹ سیٹ اپ کرنے کے لیے اجازت درکار ہے۔';

  @override
  String get walletApprovalNeededAction => 'دوبارہ کوشش کریں';

  @override
  String get walletPendingRecoveryNotice =>
      'پس منظر میں پچھلی ادائیگی چیک ہو رہی ہے۔ اگر بیلنس نامکمل لگے تو ریفریش کریں۔';

  @override
  String get walletRefreshTooltip => 'والٹ ریفریش کریں';

  @override
  String get walletDepositAction => 'جمع کریں';

  @override
  String get walletWithdrawAction => 'نکالیں';

  @override
  String get walletReceiveTokenAction => 'ٹوکن وصول کریں';

  @override
  String get walletSendTokenAction => 'ٹوکن بھیجیں';

  @override
  String get walletDepositTitle => 'Lightning کے ذریعے جمع کریں';

  @override
  String get walletAmountSatsLabel => 'رقم (sats)';

  @override
  String get walletCreateInvoiceAction => 'انوائس بنائیں';

  @override
  String get walletInvoiceReadyTitle => 'Lightning انوائس';

  @override
  String get walletCopyInvoiceAction => 'انوائس کاپی کریں';

  @override
  String get walletInvoiceCopied => 'انوائس کلپ بورڈ پر کاپی ہو گئی';

  @override
  String get walletCheckPaymentAction => 'ادائیگی چیک کریں';

  @override
  String get walletDismissAction => 'بند کریں';

  @override
  String get walletWithdrawTitle => 'Lightning انوائس ادا کریں';

  @override
  String get walletInvoiceInputLabel => 'BOLT11 انوائس';

  @override
  String get walletPayInvoiceAction => 'انوائس ادا کریں';

  @override
  String get walletReceiveTokenTitle => 'Cashu ٹوکن کیش کریں';

  @override
  String get walletTokenInputLabel => 'Cashu ٹوکن (cashuB...)';

  @override
  String get walletRedeemAction => 'کیش کریں';

  @override
  String get walletSendTokenTitle => 'Cashu ٹوکن بنائیں';

  @override
  String get walletExportTokenAction => 'ٹوکن بنائیں';

  @override
  String get walletExportedTokenTitle => 'Cashu ٹوکن تیار ہے';

  @override
  String get walletCopyTokenAction => 'ٹوکن کاپی کریں';

  @override
  String get walletTokenCopied => 'ٹوکن کلپ بورڈ پر کاپی ہو گیا';

  @override
  String get walletLightningAddressCopied => 'Lightning ایڈریس کاپی ہو گیا';

  @override
  String get walletMintsSectionTitle => 'منٹس';

  @override
  String get walletNoMintsConfigured => 'ابھی کوئی منٹ ترتیب نہیں دیا گیا۔';

  @override
  String get walletAddMintAction => 'منٹ شامل کریں';

  @override
  String get walletAddMintTitle => 'Cashu منٹ شامل کریں';

  @override
  String get walletMintUrlLabel => 'منٹ URL';

  @override
  String get walletHistorySectionTitle => 'حالیہ سرگرمی';

  @override
  String get walletHistoryEmpty => 'ابھی تک والٹ کی کوئی سرگرمی نہیں۔';

  @override
  String get walletHistoryReceived => 'موصول شدہ';

  @override
  String get walletHistorySent => 'بھیجا گیا';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'آپ کے والٹ میں $count sats شامل کیے گئے',
      one: 'آپ کے والٹ میں $count sat شامل کیا گیا',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'انوائس ابھی ادا نہیں ہوئی۔ ادائیگی کر کے دوبارہ چیک کریں۔';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats کیش ہو گئے',
      one: '$count sat کیش ہو گیا',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats کا ٹوکن بن گیا',
      one: '$count sat کا ٹوکن بن گیا',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats ادا ہو گئے',
      one: '$count sat ادا ہو گیا',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending => 'ادائیگی کی تصدیق زیر التوا ہے۔';

  @override
  String get walletFeedbackWithdrawUncertain =>
      'ادائیگی کی کیفیت غیر یقینی ہے — رقم ابھی عمل میں ہو سکتی ہے۔ دوبارہ کوشش سے پہلے والٹ ریفریش کریں۔';

  @override
  String get walletFeedbackMintAdded => 'منٹ شامل ہو گیا';

  @override
  String get walletPaymentInsufficientBalance =>
      'رقم اور فیس ادا کرنے کے لیے کافی sats نہیں ہیں۔';

  @override
  String get zapRecipientWalletUnavailable => 'یہ شخص Zaps وصول نہیں کر سکتا۔';

  @override
  String get walletGenericError => 'والٹ آپریشن ناکام ہو گیا';

  @override
  String get walletNotReadyError =>
      'والٹ ابھی تیار نہیں ہے۔ سیٹ اپ مکمل کرنے کے لیے سیٹنگز میں والٹ کھولیں۔';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return '$recipient کو Zap بھیجیں';
  }

  @override
  String get zapSheetTitleFallback => 'Zap بھیجیں';

  @override
  String get zapCustomAmountLabel => 'مخصوص رقم (sats)';

  @override
  String get zapCommentLabel => 'نوٹ (عوامی ہو سکتا ہے)';

  @override
  String zapSendButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats کا Zap بھیجیں',
      one: '$count sat کا Zap بھیجیں',
    );
    return '$_temp0';
  }

  @override
  String get zapInsufficientBalance =>
      'ناکافی بیلنس۔ جاری رکھنے کے لیے Lightning کے ذریعے sats جمع کریں۔';

  @override
  String get zapAddSatsAction => 'Lightning کے ذریعے sats شامل کریں';

  @override
  String get zapSendingLabel => 'Zap بھیجا جا رہا ہے...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats کا Zap بھیجا گیا',
      one: '$count sat کا Zap بھیجا گیا',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap تصدیق کا منتظر ہے';

  @override
  String get zapUncertainTitle => 'Zap کی کیفیت غیر یقینی';

  @override
  String get zapUncertainBody =>
      'یہ ادائیگی ابھی عمل میں ہو سکتی ہے۔ اندھا دھند دوبارہ کوشش نہ کریں — پہلے اپنا والٹ ریفریش کریں۔';

  @override
  String get zapFailedTitle => 'Zap ناکام ہو گیا';

  @override
  String get zapDoneAction => 'مکمل';

  @override
  String get zapRetryAction => 'دوبارہ کوشش کریں';

  @override
  String get zapCancelAction => 'منسوخ کریں';

  @override
  String get walletPaymentSendingDisabled =>
      'اس اکاؤنٹ کے لیے Zaps بھیجنا غیر فعال ہے۔';

  @override
  String get walletPaymentInvalidInput =>
      'براہ کرم انوائس یا ٹوکن چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get walletDeleteAccountBlockedTitle =>
      'پہلے اپنے والیٹ کی رقم منتقل کریں';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'آپ کے والیٹ میں ابھی ecash سیٹس موجود ہیں۔ اس اکاؤنٹ کو حذف کرنے سے پہلے اپنا بیلنس نکالیں یا ایکسپورٹ کریں — حذف شدہ دستخطی کلیدیں واپس نہیں مل سکتیں۔';

  @override
  String get walletDeleteAccountBlockedPending =>
      'والیٹ کی ایک ادائیگی ابھی پس منظر میں مکمل ہو رہی ہے۔ اس اکاؤنٹ کو حذف کرنے سے پہلے والیٹ کھولیں اور مکمل ہونے تک ریفریش کریں۔';

  @override
  String get walletDeleteAccountBlockedExport =>
      'آپ کا ایک ایکسپورٹ کیا گیا Cashu ٹوکن ابھی تک وصول نہیں ہوا ہے۔ اس اکاؤنٹ کو حذف کرنے سے پہلے اس کی حیثیت چیک کریں یا اسے واپس لے لیں۔';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'اس ڈیوائس پر مقامی والیٹ فائل موجود ہے، لیکن اس کی انکرپشن کلید پڑھی نہیں جا سکی۔ اس اکاؤنٹ کو حذف کرنے سے پہلے اپنا والیٹ چیک کریں۔';

  @override
  String get walletOpenWalletAction => 'والیٹ کھولیں';

  @override
  String get walletCustodyDisclosure =>
      'ecash بیلنس Divine کے بجائے آپ کے Cashu منٹ کے پاس محفوظ ہوتا ہے۔ اگر کوئی منٹ بند ہو جائے یا ٹوکن قبول کرنا چھوڑ دے تو Divine رقم واپس نہیں لا سکتا۔';

  @override
  String get walletWithdrawOnlyNotice =>
      'اس اکاؤنٹ کے لیے Zaps بھیجنا اور نئے ڈپازٹ غیر فعال ہیں۔ آپ اب بھی اپنا باقی بیلنس نکال یا ایکسپورٹ کر سکتے ہیں۔';

  @override
  String get walletTakeBackTokenAction => 'واپس لیں';

  @override
  String get walletReviewPaymentAction => 'ادائیگی کا جائزہ لیں';

  @override
  String get walletReviewTokenAction => 'ٹوکن کا جائزہ لیں';

  @override
  String get walletPreviewAmountLabel => 'رقم';

  @override
  String get walletWithdrawFeeReserveLabel => 'زیادہ سے زیادہ فیس ریزرو';

  @override
  String get walletPreviewMintLabel => 'منٹ';

  @override
  String get walletEditInputAction => 'ترمیم کریں';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'یہ ٹوکن ایک غیر مانوس منٹ ($mintHost) سے ہے۔ صرف ان منٹس کے ٹوکن قبول کریں جن پر آپ اعتماد کرتے ہیں۔';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'آپ کے پاس ایک فعال Lightning ڈپازٹ انوائس ہے جس کی میعاد ابھی ختم نہیں ہوئی۔ اس اکاؤنٹ کو حذف کرنے سے پہلے اپنا والیٹ کھولیں اور ادائیگی چیک کریں۔';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'آپ کے والیٹ میں ابھی $count sats موجود ہیں۔ اس اکاؤنٹ کو حذف کرنے سے پہلے اپنا بیلنس نکالیں یا ایکسپورٹ کریں — حذف شدہ دستخطی کلیدیں واپس نہیں مل سکتیں۔',
      one:
          'آپ کے والیٹ میں ابھی $count sat موجود ہے۔ اس اکاؤنٹ کو حذف کرنے سے پہلے اپنا بیلنس نکالیں یا ایکسپورٹ کریں — حذف شدہ دستخطی کلیدیں واپس نہیں مل سکتیں۔',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'پھر بھی حذف کریں';

  @override
  String get walletDeleteAccountForfeitTitle =>
      'والیٹ کی رقم مستقل طور پر کھو دیں؟';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'اس اکاؤنٹ کو حذف کرنے سے اس کی دستخطی کلیدیں مستقل طور پر مٹ جائیں گی۔ کوئی بھی باقی ecash بیلنس یا زیر التواء ادائیگی ہمیشہ کے لیے ضائع ہو جائے گی اور Divine اسے واپس نہیں لا سکے گا۔';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'اس اکاؤنٹ کو حذف کرنے سے اس کی دستخطی کلیدیں مستقل طور پر مٹ جائیں گی۔ آپ کے باقی $count sats ہمیشہ کے لیے ضائع ہو جائیں گے اور Divine انہیں واپس نہیں لا سکے گا۔',
      one:
          'اس اکاؤنٹ کو حذف کرنے سے اس کی دستخطی کلیدیں مستقل طور پر مٹ جائیں گی۔ آپ کا باقی $count sat ہمیشہ کے لیے ضائع ہو جائے گا اور Divine اسے واپس نہیں لا سکے گا۔',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction =>
      'حذف کریں اور رقم کھو دیں';

  @override
  String get yearInReviewTitle => 'لوپس میں 2026';

  @override
  String get yearInReviewUnavailable => 'آپ کا سالانہ خلاصہ دستیاب نہیں۔';

  @override
  String yearInReviewThrough(String date) {
    return '$date تک';
  }

  @override
  String get yearInReviewIncludeStats => 'میرے اعداد و شمار دکھائیں';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'میری سب سے زیادہ پسند کی گئی $countString ویڈیوز',
      one: 'میری سب سے زیادہ پسند کی گئی ویڈیو',
    );
    return '$_temp0';
  }

  @override
  String get yearInReviewTagline => 'اگلے لوپ میں ملتے ہیں۔';

  @override
  String get yearInReviewPreview => 'میرا خلاصہ بنائیں';

  @override
  String get yearInReviewSharePost => 'پوسٹ شیئر کریں';

  @override
  String get yearInReviewPublicPost =>
      'کوئی بھی یہ پوسٹ دیکھ اور شیئر کر سکتا ہے۔';

  @override
  String get yearInReviewPost => 'Divine پر پوسٹ کریں';

  @override
  String get yearInReviewCommunity => 'لوپس میں Divine کا سال';

  @override
  String get yearInReviewPosts => 'میری پوسٹ کی ہوئی ویڈیوز';

  @override
  String yearInReviewApproximateValue(String count) {
    return '$count≈';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return '$date سے دیکھنے والے لوگ';
  }

  @override
  String get yearInReviewClipsUnavailable =>
      'کچھ ویڈیوز دستیاب نہیں تھیں، اس لیے انہیں خلاصے میں شامل نہیں کیا گیا۔';

  @override
  String get watchHistoryTitle => 'دیکھنے کی سرگزشت';

  @override
  String get watchHistorySettingsSubtitle =>
      'اس ڈیوائس پر آپ کی دیکھی ہوئی ویڈیوز';

  @override
  String get watchHistoryEmptyTitle => 'ابھی کچھ نہیں دیکھا گیا';

  @override
  String get watchHistoryEmptyMessage =>
      'آپ جو ویڈیوز دیکھتے ہیں وہ یہاں نظر آتی ہیں تاکہ آپ انہیں دوبارہ تلاش کر سکیں۔';

  @override
  String get watchHistoryClearLabel => 'دیکھنے کی سرگزشت صاف کریں';

  @override
  String get watchHistoryClearConfirmTitle => 'دیکھنے کی سرگزشت صاف کریں؟';

  @override
  String get watchHistoryClearConfirmMessage =>
      'یہ اس ڈیوائس سے حذف ہو جائے گی اور اسے واپس نہیں لایا جا سکتا۔ پہلے سے دیکھی ہوئی ویڈیوز آپ کے فیڈز میں دوبارہ نظر آ سکتی ہیں۔';

  @override
  String get watchHistoryClearConfirmButton => 'صاف کریں';

  @override
  String get watchHistoryClearFailed =>
      'دیکھنے کی سرگزشت صاف نہیں کی جا سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get desktopRailActivity => 'سرگرمی';

  @override
  String get desktopRailLibrary => 'لائبریری';

  @override
  String get desktopRailCreate => 'بنائیں';

  @override
  String get desktopToggleAutoAdvance => 'خودکار آگے بڑھنا';

  @override
  String get desktopToggleReactions => 'ردعمل';

  @override
  String get desktopAboutMadeWith => 'ساتھ مل کر بنایا';

  @override
  String get desktopProvenanceVerified => 'تصدیق شدہ';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'Divine کیمرے سے ریکارڈ کیا گیا اور ڈیوائس پر دستخط کیے گئے۔';

  @override
  String get desktopProvenanceHowWeVerify => 'ہم تصدیق کیسے کرتے ہیں';

  @override
  String get desktopMenuComment => 'تبصرہ کریں';

  @override
  String get desktopCopyLink => 'لنک کاپی کریں';

  @override
  String get desktopShareTitle => 'لوپ شیئر کریں';

  @override
  String get desktopShareSendTo => 'انہیں بھیجیں';

  @override
  String get desktopShareSaveToLibrary => 'لائبریری میں محفوظ کریں';

  @override
  String get desktopShareEscToClose => 'بند کرنے کے لیے Esc';

  @override
  String get desktopCreatorLatestLoops => 'تازہ ترین لوپس';

  @override
  String get desktopCreatorOpenProfile => 'پروفائل کھولیں';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return '$name فالو کرتے ہیں';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return '$first اور $second فالو کرتے ہیں';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return '$first، $second اور $count مزید فالو کرتے ہیں';
  }

  @override
  String get profileConfirmedBadgeTitle => 'تصدیق شدہ پروفائل';

  @override
  String get profileConfirmedBadgeSemanticHint =>
      'دیکھیں کہ اس پروفائل کی تصدیق کیسے ہوئی';

  @override
  String get profileConfirmedSheetSubtitle =>
      'اس پروفائل نے نیچے دیے گئے اکاؤنٹس کے کنٹرول کی تصدیق کی ہے۔';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'Divine Confirmation منسلک اکاؤنٹس کے کنٹرول کی تصدیق کرتا ہے، قانونی شناخت کی نہیں۔';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return '$identity کے لیے $platform پروفائل کھولیں';
  }

  @override
  String get profileLinkedAccountsHeading => 'منسلک اکاؤنٹس';
}
