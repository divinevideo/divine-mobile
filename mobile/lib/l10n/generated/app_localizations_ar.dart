// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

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
  String get homeNewCreator => 'مبدع جديد';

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
    return 'هل تريد التبديل إلى $account لفتح هذه الرسالة؟';
  }

  @override
  String get notificationSettingsDirectMessages => 'الرسائل الخاصة';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      'عرض تنبيه خاص دون اسم المرسِل أو نص الرسالة.';

  @override
  String get dmNotificationMessageUnavailable => 'هذه الرسالة غير متاحة.';

  @override
  String get devOptionsClipRecovery => 'استرداد المقاطع';

  @override
  String get devOptionsClipRecoveryDescription =>
      'يعثر على التسجيلات المحفوظة ضمن حساب آخر وعلى ملفات الفيديو التي لم يعد أي سجل يشير إليها.';

  @override
  String get devOptionsClipRecoveryScan => 'فحص';

  @override
  String get devOptionsClipRecoveryFailure => 'فشل استرداد المقاطع';

  @override
  String devOptionsClipRecoveryVisible(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips مقاطع',
      one: 'مقطع واحد',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts مسودات',
      one: 'مسودة واحدة',
    );
    return 'ظاهر الآن: $_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts => 'مخفية ضمن حسابات أخرى';

  @override
  String devOptionsClipRecoveryCounts(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips مقاطع',
      one: 'مقطع واحد',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts مسودات',
      one: 'مسودة واحدة',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'نقل إلى هذا الحساب';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return 'ملفات غير مُشار إليها: $count ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => 'إعادة البناء في المكتبة';

  @override
  String get devOptionsClipRecoveryEmpty => 'لا يوجد ما يمكن استرداده';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم استرداد $count مقاطع',
      one: 'تم استرداد مقطع واحد',
    );
    return '$_temp0';
  }

  @override
  String get devOptionsClipRecoveryCopied => 'تم نسخ تقرير الاسترداد';

  @override
  String get devOptionsStorageFootprint => 'مساحة التخزين المستخدمة';

  @override
  String get devOptionsStorageFootprintDescription =>
      'كل مجلد يكتب فيه التطبيق. مسح ذاكرة التخزين المؤقت يحرر جزءًا منها فقط.';

  @override
  String get devOptionsStorageFootprintMeasure => 'قياس';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return 'الإجمالي: $size';
  }

  @override
  String get devOptionsStorageFootprintCopied => 'تم نسخ تقرير التخزين';

  @override
  String get devOptionsStorageFootprintFailure => 'تعذر قياس مساحة التخزين';

  @override
  String get feedTuningMoreLabel => 'المزيد مثل هذا';

  @override
  String get feedTuningLessLabel => 'أقل مثل هذا';

  @override
  String get feedTuningUndo => 'تراجع';

  @override
  String get dmMessageBubbleVideoReplyHint => 'افتح الفيديو المُشار إليه';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get settingsSecureAccount => 'أمّن حسابك';

  @override
  String get settingsSessionExpired => 'انتهت الجلسة';

  @override
  String get settingsSessionExpiredSubtitle =>
      'سجّل الدخول مرّة أخرى لاستعادة الوصول الكامل';

  @override
  String get settingsAccountRestoreFailed => 'تعذّرت استعادة الحساب';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'تعذّر علينا إلغاء قفل ذلك الحساب على هذا الجهاز. تسجيل الدخول إليه مرة أخرى يعني تسجيل الخروج من الحساب المستخدم حاليًا.';

  @override
  String get settingsCreatorAnalytics => 'تحليلات الصانع';

  @override
  String get settingsSupportCenter => 'مركز الدعم';

  @override
  String get settingsNotifications => 'الإشعارات';

  @override
  String get settingsBlueskyPublishing => 'النشر على Bluesky';

  @override
  String get settingsBlueskyPublishingSubtitle =>
      'أدر النشر المتزامن إلى Bluesky';

  @override
  String get settingsNostrSettings => 'إعدادات Nostr';

  @override
  String get settingsIntegratedApps => 'التطبيقات المدمجة';

  @override
  String get settingsIntegratedAppsSubtitle =>
      'تطبيقات خارجية موثوقة تعمل داخل Divine';

  @override
  String get settingsExperimentalFeatures => 'ميزات تجريبية';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      'تعديلات قد تتعثّر—جرّبها إن كنت فضوليًا.';

  @override
  String get settingsLegal => 'الأمور القانونية';

  @override
  String get settingsIntegrationPermissions => 'صلاحيات التطبيقات المدمجة';

  @override
  String get settingsIntegrationPermissionsSubtitle =>
      'راجع وألغِ موافقات التطبيقات المخزّنة';

  @override
  String settingsVersion(String version) {
    return 'الإصدار $version';
  }

  @override
  String get settingsVersionEmpty => 'الإصدار';

  @override
  String get settingsDeveloperModeAlreadyEnabled => 'وضع المطوّر مُفعّل مسبقًا';

  @override
  String get settingsDeveloperModeEnabled => 'تم تفعيل وضع المطوّر!';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    return '$count نقرة إضافية لتفعيل وضع المطوّر';
  }

  @override
  String get settingsShareDivine => 'مشاركة Divine مع الأصدقاء';

  @override
  String get settingsSwitchAccount => 'تبديل الحساب';

  @override
  String get settingsAddAnotherAccount => 'إضافة حساب آخر';

  @override
  String get settingsAccountSwitchFailed =>
      'تعذر تبديل الحسابات. يُرجى المحاولة مرة أخرى.';

  @override
  String get settingsUnsavedDraftsTitle => 'مسودات غير محفوظة';

  @override
  String get settingsUploadInProgressTitle => 'جارٍ الرفع';

  @override
  String settingsUploadInProgressMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع قيد الرفع',
      many: '$count مقطعًا قيد الرفع',
      few: '$count مقاطع قيد الرفع',
      two: 'مقطعان قيد الرفع',
      one: 'مقطع واحد قيد الرفع',
      zero: 'مقاطع قيد الرفع',
    );
    return 'لا يزال لديك $_temp0. تبديل الحساب يوقف الرفع — تبقى المقاطع كمسودات في هذا الحساب.';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مسودة غير محفوظة',
      many: '$count مسودة غير محفوظة',
      few: '$count مسودات غير محفوظة',
      two: 'مسودتان غير محفوظتين',
      one: 'مسودة واحدة غير محفوظة',
      zero: 'مسودات غير محفوظة',
    );
    return 'لديك $_temp0. تبديل الحسابات سيحتفظ بها، لكن قد ترغب في نشرها أو مراجعتها أولاً.';
  }

  @override
  String get settingsCancel => 'إلغاء';

  @override
  String get settingsSwitchAnyway => 'تبديل على أي حال';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'انتهت جلسة ذلك الحساب. تسجيل الدخول إليه مرة أخرى يعني تسجيل الخروج من الحساب الذي تستخدمه الآن.';

  @override
  String get settingsAppVersionLabel => 'إصدار التطبيق';

  @override
  String get settingsAppLanguage => 'لغة التطبيق';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (افتراضي الجهاز)';
  }

  @override
  String get settingsAppLanguageTitle => 'لغة التطبيق';

  @override
  String get settingsAppLanguageDescription => 'اختر لغة واجهة التطبيق';

  @override
  String get settingsAppLanguageUseDeviceLanguage => 'استخدام لغة الجهاز';

  @override
  String get settingsGeneralTitle => 'الإعدادات العامة';

  @override
  String get settingsContentSafetyTitle => 'المحتوى والأمان';

  @override
  String get settingsPrivacySubtitle =>
      'التحكم في بيانات الاستخدام التي تتم مشاركتها';

  @override
  String get privacySettingsAnalyticsSection => 'التحليلات';

  @override
  String get privacySettingsShareUsage => 'مشاركة بيانات الاستخدام';

  @override
  String get privacySettingsShareUsageSubtitle =>
      'تساعدنا على معرفة ما يستخدمه الناس فعلاً. عند الإيقاف، تُحذف البيانات المنتظرة على هذا الجهاز. لا تزال تقارير الأعطال تُرسَل حتى نتمكن من إصلاح الأخطاء.';

  @override
  String get privacySettingsSaveFailed =>
      'تعذّر حفظ هذا التغيير. تبقى بيانات الاستخدام معطّلة في الوقت الحالي.';

  @override
  String get privacySettingsMessagesSection => 'الرسائل';

  @override
  String get privacySettingsTypingIndicators => 'مؤشرات الكتابة';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      'معرفة وقت كتابة أحدهم إليك. وبعد أن يتيح تحديث قادم مشاركة ذلك في Divine، سيتمكن الآخرون أيضًا من معرفة وقت كتابتك.';

  @override
  String get privacySettingsTypingSaveFailed =>
      'تعذّر حفظ هذا التغيير. تبقى مؤشرات الكتابة على حالها.';

  @override
  String get generalSettingsSectionIntegrations => 'التكاملات';

  @override
  String get generalSettingsSectionViewing => 'المشاهدة';

  @override
  String get generalSettingsSectionCreating => 'الإنشاء';

  @override
  String get generalSettingsSectionApp => 'التطبيق';

  @override
  String get appearanceSettingsTitle => 'المظهر';

  @override
  String get appearanceSettingsSubtitle => 'اختر شكل Divine على هذا الجهاز';

  @override
  String get appearanceSettingsSystem => 'إعداد النظام';

  @override
  String get appearanceSettingsLight => 'فاتح';

  @override
  String get appearanceSettingsDark => 'داكن';

  @override
  String get appearanceSettingsTextSize => 'حجم النص';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle =>
      'يتبع حجم النص المضبوط على الجهاز';

  @override
  String get appearanceSettingsTextSizeSmall => 'صغير';

  @override
  String get appearanceSettingsTextSizeMedium => 'متوسط';

  @override
  String get appearanceSettingsTextSizeLarge => 'كبير';

  @override
  String get appearanceSettingsTextSizeExtraLarge => 'كبير جدًا';

  @override
  String get generalSettingsClosedCaptions => 'الترجمة المصاحبة';

  @override
  String get generalSettingsClosedCaptionsSubtitle =>
      'اعرض الترجمة عندما تتضمّنها الفيديوهات';

  @override
  String get generalSettingsVideoShapeSquareOnly => 'فيديوهات مربّعة فقط';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'أبقِ التغذيات بالشكل المربّع الكلاسيكي';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تكرار',
      many: 'تكرارًا',
      few: 'تكرارات',
      two: 'تكرار',
      one: 'تكرار',
      zero: 'تكرار',
    );
    return '$compactCount $_temp0 الإجمالي';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '$compactCount الإجمالي';
  }

  @override
  String get generalSettingsShowTotalLoops => 'إظهار إجمالي التكرارات';

  @override
  String get generalSettingsShowTotalLoopsSubtitle =>
      'عدد التكرارات عبر جميع فيديوهات الحساب الذي نشرها';

  @override
  String get generalSettingsShowVideoLoops => 'إظهار تكرارات الفيديو';

  @override
  String get generalSettingsShowVideoLoopsSubtitle =>
      'عدد مرات تكرار الفيديو المعروض';

  @override
  String get generalSettingsShowPublishedDate => 'إظهار تاريخ النشر';

  @override
  String get generalSettingsShowPublishedDateSubtitle =>
      'وقت نشر الفيديو المعروض';

  @override
  String get contentPreferencesTitle => 'تفضيلات المحتوى';

  @override
  String get contentPreferencesContentFilters => 'مرشّحات المحتوى';

  @override
  String get contentPreferencesContentFiltersSubtitle =>
      'أدر مرشّحات تحذيرات المحتوى';

  @override
  String get contentPreferencesContentLanguage => 'لغة المحتوى';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (افتراضي الجهاز)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      'وسِم فيديوهاتك بلغة حتى يتمكّن المشاهدون من تصفية المحتوى.';

  @override
  String get contentPreferencesUseDeviceLanguage =>
      'استخدام لغة الجهاز (افتراضي)';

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
  String get contentPreferencesAudioSharing => 'إتاحة صوتي للاستخدام';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'عند التفعيل، يمكن للآخرين استخدام الصوت من فيديوهاتك';

  @override
  String get contentPreferencesMusicMode => 'وضع الموسيقى';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      'يوقف تنقية الضوضاء التي تُخفّت صوت الآلات الموسيقية. أفضل للموسيقى، وأقسى على الأصوات.';

  @override
  String get contentPreferencesAccountLabels => 'وسوم الحساب';

  @override
  String get contentPreferencesAccountLabelsEmpty => 'ضع وسومًا لمحتواك';

  @override
  String get contentPreferencesAccountContentLabels => 'وسوم محتوى الحساب';

  @override
  String get contentPreferencesClearAll => 'مسح الكل';

  @override
  String get contentPreferencesSelectAllThatApply =>
      'اختر كل ما ينطبق على حسابك';

  @override
  String get contentPreferencesDoneNoLabels => 'تم (بدون وسوم)';

  @override
  String contentPreferencesDoneCount(int count) {
    return 'تم ($count محدد)';
  }

  @override
  String get contentFiltersAdultContent => 'محتوى للبالغين';

  @override
  String get contentFiltersViolenceGore => 'العنف والدماء';

  @override
  String get contentFiltersSubstances => 'المواد';

  @override
  String get contentFiltersOther => 'أخرى';

  @override
  String get contentFiltersShow => 'عرض';

  @override
  String get contentFiltersWarn => 'تحذير';

  @override
  String get contentFiltersFilterOut => 'إخفاء';

  @override
  String get contentFiltersShowDescription => 'تشغيل كالمعتاد';

  @override
  String get contentFiltersWarnDescription => 'سؤال قبل العرض';

  @override
  String get contentFiltersFilterOutDescription => 'لا يظهر أبدًا';

  @override
  String get contentFiltersAgeGateTitle => 'تأكيد بلوغ 18 عامًا أو أكثر';

  @override
  String get contentFiltersAgeGateBody =>
      'يفتح ذلك المرشّحات التي تحمل علامة القفل.';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return 'فتح «$settingsPage»';
  }

  @override
  String get profileBlockedAccountNotAvailable => 'هذا الحساب غير متاح';

  @override
  String get profileInvalidId => 'معرّف الملف الشخصي غير صالح';

  @override
  String profileShareSubject(String displayName) {
    return '$displayName على Divine';
  }

  @override
  String get profileShareFailed =>
      'تعذّرت مشاركة الملف الشخصي. يرجى المحاولة مرّة أخرى.';

  @override
  String get profileShowLessForYou => 'عرض مقاطع أقل من هذا الحساب في «لك»';

  @override
  String get profileRestoreForYou => 'إعادة عرض هذا الحساب كالمعتاد في «لك»';

  @override
  String get profileCopyPublicKey => 'نسخ المفتاح العام (npub)';

  @override
  String get profileGetEmbedCode => 'الحصول على كود التضمين';

  @override
  String get profilePublicKeyCopied => 'تم نسخ المفتاح العام إلى الحافظة';

  @override
  String get profileEmbedCodeCopied => 'تم نسخ كود التضمين إلى الحافظة';

  @override
  String get profileMoreTooltip => 'المزيد';

  @override
  String get profileMoreSemanticLabel => 'خيارات إضافية';

  @override
  String get profileAvatarLightboxBarrierLabel => 'إغلاق الصورة الرمزية';

  @override
  String get profileAvatarLightboxCloseSemanticLabel =>
      'إغلاق معاينة الصورة الرمزية';

  @override
  String get profileFollowingLabel => 'متابع';

  @override
  String get profileFollowLabel => 'متابعة';

  @override
  String get profileBlockedLabel => 'محظور';

  @override
  String get profileFollowersLabel => 'المتابِعون';

  @override
  String get profileFollowingStatLabel => 'يتابِع';

  @override
  String get profileVideosLabel => 'الفيديوهات';

  @override
  String get profileCollabsLabel => 'التعاونات';

  @override
  String get profileLikedLabel => 'أعجبني';

  @override
  String get profileRepostsLabel => 'إعادات النشر';

  @override
  String get profileListsLabel => 'القوائم';

  @override
  String get profileCommentsLabel => 'التعليقات';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دعوة تعاون ما زالت بحاجة للإرسال',
      many: '$count دعوة تعاون ما زالت بحاجة للإرسال',
      few: '$count دعوات تعاون ما زالت بحاجة للإرسال',
      two: 'دعوتا تعاون ما زالتا بحاجة للإرسال',
      one: 'دعوة تعاون واحدة ما زالت بحاجة للإرسال',
      zero: 'لا دعوات تعاون بحاجة للإرسال',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      'أبقينا الدعوة في قائمة الانتظار. أعد المحاولة من هنا.';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return 'لأجل \"$title\". أعد المحاولة من هنا.';
  }

  @override
  String get profileCollaboratorInviteRetryAction => 'إعادة المحاولة';

  @override
  String get profileCollaboratorInviteRetryingAction => 'جارٍ إعادة المحاولة';

  @override
  String get profileSaveFailedTitle => 'لم تُرسَل تغييرات الملف الشخصي';

  @override
  String get profileSaveFailedDetail =>
      'احتفظنا بها. يمكن إعادة المحاولة لإرسالها الآن.';

  @override
  String get profileSaveRetryAction => 'إعادة المحاولة';

  @override
  String get profileSaveRetryingAction => 'جارٍ إعادة المحاولة';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'لم يستجب $relays، لذا لا يمكننا التحقق من وجود تغييرات أحدث في ملفك الشخصي. يمكن إعادة المحاولة أو إزالة تلك المحولات.',
      many:
          'لم يستجب $relays، لذا لا يمكننا التحقق من وجود تغييرات أحدث في ملفك الشخصي. يمكن إعادة المحاولة أو إزالة تلك المحولات.',
      few:
          'لم يستجب $relays، لذا لا يمكننا التحقق من وجود تغييرات أحدث في ملفك الشخصي. يمكن إعادة المحاولة أو إزالة تلك المحولات.',
      two:
          'لم يستجب $relays، لذا لا يمكننا التحقق من وجود تغييرات أحدث في ملفك الشخصي. يمكن إعادة المحاولة أو إزالة هذين المحولين.',
      one:
          'لم يستجب $relays، لذا لا يمكننا التحقق من وجود تغييرات أحدث في ملفك الشخصي. يمكن إعادة المحاولة أو إزالة ذلك المحول.',
      zero:
          'لم يستجب $relays، لذا لا يمكننا التحقق من وجود تغييرات أحدث في ملفك الشخصي. يمكن إعادة المحاولة أو إزالة تلك المحولات.',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'لم يستجب محول Divine، لذا لا يمكننا التحقق من وجود تغييرات أحدث في ملفك الشخصي. يمكن إعادة المحاولة بعد قليل.';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      'إعادة محاولة دعوة التعاون غير متاحة الآن.';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دعوة تعاون ما زالت بحاجة للإرسال.',
      many: '$count دعوة تعاون ما زالت بحاجة للإرسال.',
      few: '$count دعوات تعاون ما زالت بحاجة للإرسال.',
      two: 'دعوتا تعاون ما زالتا بحاجة للإرسال.',
      one: 'دعوة تعاون واحدة ما زالت بحاجة للإرسال.',
      zero: 'تم إرسال دعوات التعاون.',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count متعاون لا يمكنه استقبال الدعوات.',
      many: '$count متعاونًا لا يمكنه استقبال الدعوات.',
      few: '$count متعاونين لا يمكنهم استقبال الدعوات.',
      two: 'متعاونان لا يمكنهما استقبال الدعوات.',
      one: 'متعاون واحد لا يمكنه استقبال الدعوات.',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    return '$count مستخدم';
  }

  @override
  String profileBlockTitle(String displayName) {
    return 'حظر $displayName؟';
  }

  @override
  String get profileBlockExplanation => 'عند حظر مستخدم:';

  @override
  String get profileBlockBulletHidePosts => 'لن تظهر منشوراته في تغذياتك.';

  @override
  String get profileBlockBulletCantView =>
      'لن يتمكن من رؤية ملفك الشخصي أو متابعتك أو مشاهدة منشوراتك.';

  @override
  String get profileBlockBulletNoNotify => 'لن يتم إبلاغه بهذا التغيير.';

  @override
  String get profileBlockBulletYouCanView =>
      'لا يزال بإمكانك رؤية ملفه الشخصي.';

  @override
  String profileBlockConfirmButton(String displayName) {
    return 'حظر $displayName';
  }

  @override
  String get profileCancelButton => 'إلغاء';

  @override
  String get profileLearnMore => 'اعرف المزيد';

  @override
  String profileUnblockTitle(String displayName) {
    return 'إلغاء حظر $displayName؟';
  }

  @override
  String get profileUnblockExplanation => 'عند إلغاء حظر هذا المستخدم:';

  @override
  String get profileUnblockBulletShowPosts => 'ستظهر منشوراته في تغذياتك.';

  @override
  String get profileUnblockBulletCanView =>
      'سيتمكّن من رؤية ملفك الشخصي ومتابعتك ومشاهدة منشوراتك.';

  @override
  String get profileUnblockBulletNoNotify => 'لن يتم إبلاغه بهذا التغيير.';

  @override
  String get profileLearnMoreAt => 'اعرف المزيد على ';

  @override
  String get profileUnblockButton => 'إلغاء الحظر';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return 'إلغاء متابعة $displayName';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return 'حظر $displayName';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return 'إلغاء حظر $displayName';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return 'أبلغ عن $displayName';
  }

  @override
  String get profileCardAwardBadge => 'منح شارة';

  @override
  String get profileCardUnwatched => 'فيديوهات لم تشاهدها بعد';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return 'امنح $displayName شارة';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return 'أضف $displayName إلى قائمة';
  }

  @override
  String get profileNoCollabsTitle => 'لا توجد تعاونات بعد';

  @override
  String get profileCollabsOwnEmpty => 'ستظهر هنا الفيديوهات التي تتعاون عليها';

  @override
  String get profileCollabsOtherEmpty =>
      'ستظهر هنا الفيديوهات التي يتعاون عليها';

  @override
  String get profileErrorLoadingCollabs => 'خطأ في تحميل فيديوهات التعاون';

  @override
  String get profileNoSavedVideosTitle => 'لا شيء محفوظ بعد';

  @override
  String get profileSavedOwnEmpty =>
      'احفظ الفيديوهات من قائمة المشاركة وستظهر هنا.';

  @override
  String get profileErrorLoadingSaved => 'خطأ في تحميل الفيديوهات المحفوظة';

  @override
  String get profileSavedPrivateItemsLocked =>
      'تعذّر فتح إشاراتك المرجعية الخاصة، لذا قد يكون بعضها مفقودًا. يمكن السحب للأسفل لإعادة المحاولة.';

  @override
  String get profileNoCommentsOwnTitle => 'لا توجد تعليقات بعد';

  @override
  String get profileNoCommentsOtherTitle => 'لا توجد تعليقات';

  @override
  String get profileCommentsOwnEmpty => 'ستظهر هنا تعليقاتك وردودك';

  @override
  String get profileCommentsOtherEmpty => 'ستظهر هنا تعليقاته وردوده';

  @override
  String get profileErrorLoadingComments => 'خطأ في تحميل التعليقات';

  @override
  String get profileVideoRepliesSection => 'ردود الفيديو';

  @override
  String get profileCommentsSection => 'التعليقات';

  @override
  String get profileEditLabel => 'تعديل';

  @override
  String get profileLibraryLabel => 'المكتبة';

  @override
  String get profileNoLikedVideosTitle => 'لا توجد فيديوهات معجب بها بعد';

  @override
  String get profileLikedOwnEmpty => 'ستظهر هنا الفيديوهات التي تعجبك';

  @override
  String get profileLikedOtherEmpty => 'ستظهر هنا الفيديوهات التي تعجبه';

  @override
  String get profileErrorLoadingLiked => 'خطأ في تحميل الفيديوهات المعجب بها';

  @override
  String get profileNoRepostsTitle => 'لا توجد إعادات نشر بعد';

  @override
  String get profileRepostsOwnEmpty => 'ستظهر هنا الفيديوهات التي تعيد نشرها';

  @override
  String get profileRepostsOtherEmpty => 'ستظهر هنا الفيديوهات التي يعيد نشرها';

  @override
  String get profileErrorLoadingReposts =>
      'خطأ في تحميل الفيديوهات المعاد نشرها';

  @override
  String get profileNoVideosTitle => 'لا توجد فيديوهات بعد';

  @override
  String get profileVideoSearchLabel => 'البحث في الفيديوهات';

  @override
  String get profileVideoSearchOwnTitle => 'البحث في فيديوهاتك';

  @override
  String profileVideoSearchTitle(String name) {
    return 'البحث في فيديوهات $name';
  }

  @override
  String get profileVideoSearchSubtitle =>
      'البحث عن أي فيديو بالعنوان أو الوصف أو الوسوم.';

  @override
  String get profileNoVideosOwnSubtitle => 'شارك أول فيديو لك ليظهر هنا';

  @override
  String get profileNoVideosOtherSubtitle =>
      'لم يشارك هذا المستخدم أي فيديو بعد';

  @override
  String profileVideoThumbnailLabel(int number) {
    return 'صورة مصغّرة للفيديو $number';
  }

  @override
  String get profileVideoPinnedValue => 'مثبّت';

  @override
  String get profilePinSuccess => 'تم التثبيت في أعلى ملفك الشخصي.';

  @override
  String get profileUnpinSuccess => 'تم إلغاء التثبيت. عاد إلى مكانه المعتاد.';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'يمكن تثبيت $count فيديو كحدّ أقصى. ألغِ تثبيت أحدها لإفساح المجال.',
      many:
          'يمكن تثبيت $count فيديو كحدّ أقصى. ألغِ تثبيت أحدها لإفساح المجال.',
      few:
          'يمكن تثبيت $count فيديوهات كحدّ أقصى. ألغِ تثبيت أحدها لإفساح المجال.',
      two:
          'يمكن تثبيت فيديوهين ($count) كحدّ أقصى. ألغِ تثبيت أحدهما لإفساح المجال.',
      one: 'يمكن تثبيت فيديو واحد ($count). ألغِ تثبيته لإفساح المجال.',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      'لا يمكن الوصول إلى الشبكة. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get profilePinFailed => 'تعذّر تثبيت هذا الفيديو. حاول مرة أخرى.';

  @override
  String get profileUnpinFailed =>
      'تعذّر إلغاء تثبيت هذا الفيديو. حاول مرة أخرى.';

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
  String get profileShowMore => 'عرض المزيد';

  @override
  String get profileShowLess => 'عرض أقل';

  @override
  String get dmMessageDisplayLimitReached => 'لن يتم عرض بقية هذه الرسالة.';

  @override
  String get profileCompleteYourProfile => 'أكمل ملفك الشخصي';

  @override
  String get profileCompleteSubtitle => 'أضف اسمك ونبذة عنك وصورة للبدء';

  @override
  String get profilePleaseTryAgain => 'يرجى المحاولة مرّة أخرى';

  @override
  String get profileSecureYourAccount => 'أمّن حسابك';

  @override
  String get profileSecureSubtitle =>
      'أضف بريدًا وكلمة مرور لاستعادة حسابك من أي جهاز';

  @override
  String get profileRetryButton => 'إعادة المحاولة';

  @override
  String get profileSessionExpired => 'انتهت الجلسة';

  @override
  String get profileSignInToRestore =>
      'سجّل الدخول مرّة أخرى لاستعادة الوصول الكامل';

  @override
  String get profileSignInButton => 'تسجيل الدخول';

  @override
  String get profileMaybeLaterLabel => 'ربما لاحقًا';

  @override
  String get profileSecurePrimaryButton => 'أضف بريدًا وكلمة مرور';

  @override
  String get profileCompletePrimaryButton => 'حدّث ملفك الشخصي';

  @override
  String get profileLoopsLabel => 'التكرارات';

  @override
  String get profileLikesLabel => 'الإعجابات';

  @override
  String get profileMyLibraryLabel => 'مكتبتي';

  @override
  String get profileMessageLabel => 'رسالة';

  @override
  String get profileShareLabel => 'مشاركة الملف الشخصي';

  @override
  String get profileDeletedAccountName => 'حساب محذوف';

  @override
  String get inboxActionReportVanishedAccount => 'الإبلاغ عن هذا الحساب';

  @override
  String get inboxActionBlockVanishedAccount => 'حظر هذا الحساب';

  @override
  String get inboxActionUnblockVanishedAccount => 'إلغاء حظر هذا الحساب';

  @override
  String get inboxBlockedVanishedAccount => 'تم حظر هذا الحساب';

  @override
  String get inboxUnblockedVanishedAccount => 'تم إلغاء حظر هذا الحساب';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'يؤدي هذا إلى إزالة المحادثة من صندوق الوارد. إذا راسلك مرة أخرى، تبدأ محادثة جديدة.';

  @override
  String get inboxConversationDeletedAccountSubtitle => 'تم حذف هذا الحساب';

  @override
  String get profileUserFallback => 'مستخدم';

  @override
  String get profileLinkCopied => 'تم نسخ رابط الملف الشخصي';

  @override
  String get profileSetupEditProfileTitle => 'تعديل الملف الشخصي';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'أعِدّ ملفك الشخصي قبل إضافة عنوان NIP-05.';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'إنشاء ملف شخصي';

  @override
  String get profileSetupBackLabel => 'رجوع';

  @override
  String get profileSetupAboutNostr => 'عن Nostr';

  @override
  String get profileSetupProfilePublished => 'تم نشر الملف الشخصي بنجاح!';

  @override
  String get profileSetupUnsavedChangesTitle => 'حفظ التغييرات؟';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      'احفظ تعديلاتك قبل المغادرة، أو تجاهلها وواصل.';

  @override
  String get profileSetupUnsavedChangesSaveButton => 'حفظ التغييرات';

  @override
  String get profileSetupUnsavedChangesDiscardButton => 'تجاهل التغييرات';

  @override
  String get profileSetupUnsavedChangesKeepButton => 'متابعة التعديل';

  @override
  String get profileSetupCreateNewProfile => 'إنشاء ملف شخصي جديد؟';

  @override
  String get profileSetupNoExistingProfile =>
      'لم نجد ملفًا موجودًا على المحولات الخاصة بك. النشر سينشئ ملفًا جديدًا. هل تريد المتابعة؟';

  @override
  String get profileSetupPublishButton => 'نشر';

  @override
  String get profileSetupUsernameTaken =>
      'تم أخذ اسم المستخدم للتو. يرجى اختيار اسم آخر.';

  @override
  String get profileSetupClaimFailed =>
      'تعذّرت المطالبة باسم المستخدم. حاول مرّة أخرى.';

  @override
  String get profileSetupPublishFailed =>
      'تعذّر نشر الملف الشخصي. حاول مرّة أخرى.';

  @override
  String get profileSetupNoRelaysConnected =>
      'لا يمكن الوصول إلى الشبكة. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get profileSetupDisplayNameLabel => 'الاسم المعروض';

  @override
  String get profileSetupDisplayNameRequired => 'يرجى إدخال اسم معروض';

  @override
  String get profileSetupBioLabel => 'نبذة (اختيارية)';

  @override
  String get profileSetupWebsiteLabel => 'الموقع الإلكتروني (اختياري)';

  @override
  String get profileSetupPublicKeyLabel => 'المفتاح العام (npub)';

  @override
  String get profileSetupUsernameLabel => 'اسم المستخدم (اختياري)';

  @override
  String get profileSetupUsernameHelper =>
      'يُسمح بالأحرف الإنجليزية (a-z) والأرقام والشرطات فقط، فهذا الاسم يصبح عنوانك على الويب: yourname.divine.video. ويمكن استخدام المسافات والرموز في «الاسم المعروض».';

  @override
  String get profileSetupSaveButton => 'حفظ';

  @override
  String get profileSetupSavingButton => 'جاري الحفظ...';

  @override
  String get profileSetupImageUrlTitle => 'إضافة رابط صورة';

  @override
  String get profileSetupImageSelectionFailed =>
      'فشل اختيار الصورة. يرجى لصق رابط الصورة أدناه بدلاً من ذلك.';

  @override
  String get profileSetupImagesTypeGroup => 'صور';

  @override
  String get cameraPickErrorPermissionDenied =>
      'الوصول إلى الكاميرا مغلق. فعّله من الإعدادات لالتقاط صورة.';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'الوصول إلى الكاميرا غير مسموح على هذا الجهاز.';

  @override
  String get cameraPickErrorBusy =>
      'المُنتقي مفتوح بالفعل. أغلقه وحاول مرّة أخرى.';

  @override
  String get cameraPickErrorGeneric => 'تعذّر فتح الكاميرا. حاول مرّة أخرى.';

  @override
  String get profileSetupGotItButton => 'فهمت';

  @override
  String get profileSetupUploadFailedGeneric =>
      'فشل رفع الصورة. يُرجى المحاولة مرة أخرى لاحقًا.';

  @override
  String get profileSetupUploadNetworkError =>
      'خطأ في الشبكة: يرجى التحقق من اتصالك والمحاولة مرّة أخرى.';

  @override
  String get profileSetupUploadAuthError =>
      'خطأ في المصادقة: حاول تسجيل الخروج ثم الدخول مجددًا.';

  @override
  String get profileSetupUploadFileTooLarge =>
      'الملف كبير جدًا: يرجى اختيار صورة أصغر (10 ميغابايت كحد أقصى).';

  @override
  String get profileSetupUploadServerError =>
      'فشل رفع الصورة. خوادمنا غير متاحة مؤقتًا. يُرجى المحاولة مرة أخرى بعد قليل.';

  @override
  String get profileSetupBannerClearButton => 'مسح الغلاف';

  @override
  String get profileSetupBannerChangeColor => 'لون اللافتة';

  @override
  String get profileSetupChangeBannerTitle => 'تغيير اللافتة';

  @override
  String get profileSetupBannerColorPickerTitle => 'تغيير لون اللافتة';

  @override
  String get profileSetupBannerColorCustom => 'مخصص';

  @override
  String get profileSetupBannerColorNone => 'بدون لون';

  @override
  String get profileSetupBannerColorLime => 'ليموني';

  @override
  String get profileSetupBannerColorYellow => 'أصفر';

  @override
  String get profileSetupBannerColorViolet => 'بنفسجي فاتح';

  @override
  String get profileSetupBannerColorPink => 'وردي';

  @override
  String get profileSetupBannerColorOrange => 'برتقالي';

  @override
  String get profileSetupBannerColorPurple => 'أرجواني';

  @override
  String get profileSetupAvatarClearButton => 'إزالة الصورة';

  @override
  String get profileSetupImageTakePhoto => 'التقاط صورة';

  @override
  String get profileSetupImageUploadFromCameraRoll => 'الرفع من معرض الصور';

  @override
  String get profileSetupImagePasteLink => 'لصق رابط صورة';

  @override
  String get profileSetupEditAvatarLabel => 'تعديل صورة الملف الشخصي';

  @override
  String get profileSetupEditBannerLabel => 'تعديل اللافتة';

  @override
  String get profileSetupUsernameChecking => 'جاري التحقق من التوفر...';

  @override
  String get profileSetupUsernameAvailable => 'اسم المستخدم متاح!';

  @override
  String get profileSetupUsernameTakenIndicator => 'اسم المستخدم مأخوذ مسبقًا';

  @override
  String get profileSetupUsernameReserved => 'اسم المستخدم محجوز';

  @override
  String get profileSetupContactSupport => 'اتصل بالدعم';

  @override
  String get profileSetupCheckAgain => 'تحقّق مجددًا';

  @override
  String get profileSetupUsernameBurned => 'اسم المستخدم هذا لم يعد متاحًا';

  @override
  String get profileSetupUsernameInvalidFormat =>
      'يُسمح بالأحرف الإنجليزية (a-z) والأرقام والشرطات فقط';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'لا يمكن أن يبدأ اسم المستخدم أو ينتهي بشرطة';

  @override
  String get profileSetupUsernameInvalidLength =>
      'يجب أن يتراوح طول اسم المستخدم بين 3 و 63 حرفًا';

  @override
  String get profileSetupUsernameNetworkError =>
      'تعذّر التحقق من التوفر. حاول مرّة أخرى.';

  @override
  String get profileSetupUsernameInvalidFormatGeneric =>
      'تنسيق اسم المستخدم غير صالح';

  @override
  String get profileSetupUsernameCheckFailed => 'تعذّر التحقق من التوفر';

  @override
  String get profileSetupUsernameReservedTitle => 'اسم المستخدم محجوز';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return 'الاسم $username محجوز. أخبرنا لماذا يجب أن يكون لك.';
  }

  @override
  String get profileSetupUsernameReservedHint =>
      'مثل: هو اسم علامتي التجارية، اسم الشهرة، إلخ.';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      'هل تواصلت مع الدعم بالفعل؟ انقر على \"تحقّق مجددًا\" لترى إن كان قد أُفرج عنه لك.';

  @override
  String get profileSetupSupportRequestSent =>
      'تم إرسال طلب الدعم! سنرد عليك قريبًا.';

  @override
  String get profileSetupCouldntOpenEmail =>
      'تعذّر فتح البريد. أرسل إلى: names@divine.video';

  @override
  String get profileSetupSendRequest => 'إرسال الطلب';

  @override
  String get profileSetupUseOwnNip05 => 'استخدم عنوان NIP-05 الخاص بك';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'اسم مثل you@yourdomain.com يشير إلى حسابك على Nostr. ليس لديك نطاق خاص؟ يمكن تخطّي هذا الخيار: فاسم المستخدم على divine.video يؤدي الغرض بالفعل.';

  @override
  String get profileSetupNip05AddressLabel => 'عنوان NIP-05';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'صيغة NIP-05 غير صالحة (مثال: name@domain.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'استخدم حقل اسم المستخدم أعلاه لـ divine.video';

  @override
  String get nostrSettingsNip05Address => 'عنوان NIP-05';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'استخدم اسم المستخدم الخاص بك على divine.video، أو وجّه معرّفك إلى عنوان NIP-05 على نطاق تتحكم به.';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'حفظ NIP-05';

  @override
  String get nostrSettingsNip05Saved => 'تم حفظ NIP-05';

  @override
  String get nostrSettingsNip05SaveFailed => 'تعذّر حفظ NIP-05. حاول مرة أخرى.';

  @override
  String get profileSetupNip05ConfirmTitle => 'استخدام NIP-05 خاص بك؟';

  @override
  String get profileSetupNip05ConfirmBody =>
      'يربط NIP-05 اسمًا مثل you@yourdomain.com بهويتك على Nostr. عليك التحكم في النطاق واستضافة ملف تحقق في المسار الصحيح. إذا كان الإعداد خاطئًا، فلن يجدك الناس وسيختفي معرّفك الموثّق. تابع فقط إذا كنت قد أعددت ذلك.';

  @override
  String get profileSetupNip05ConfirmContinue => 'متابعة';

  @override
  String get profileSetupNip05ConfirmCancel => 'إلغاء';

  @override
  String get profileSetupProfilePicturePreview => 'معاينة صورة الملف الشخصي';

  @override
  String get nostrInfoIntroBuiltOn => 'Divine مبني على Nostr،';

  @override
  String get nostrInfoIntroDescription =>
      ' بروتوكول مفتوح مقاوم للرقابة يسمح للناس بالتواصل عبر الإنترنت دون الاعتماد على شركة أو منصّة واحدة. ';

  @override
  String get nostrInfoIntroIdentity =>
      'عند التسجيل في Divine، تحصل على هوية Nostr جديدة.';

  @override
  String get nostrInfoOwnership =>
      'Nostr يسمح لك بامتلاك محتواك وهويتك وشبكتك الاجتماعية، والتي يمكنك استخدامها في تطبيقات عديدة. النتيجة خيارات أكثر، واحتكار أقل، وإنترنت اجتماعي أكثر صحة ومرونة.';

  @override
  String get nostrInfoLingo => 'مصطلحات Nostr:';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      ' عنوان Nostr العام الخاص بك. يمكن مشاركته بأمان ويسمح للآخرين بالعثور عليك أو متابعتك أو مراسلتك عبر تطبيقات Nostr.';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      ' مفتاحك الخاص ودليل ملكيتك. يمنحك التحكم الكامل بهويتك في Nostr، لذلك ';

  @override
  String get nostrInfoNsecWarning => 'احتفظ به سريًا دومًا!';

  @override
  String get nostrInfoUsernameLabel => 'اسم مستخدم Nostr (عنوان NIP-05):';

  @override
  String get nostrInfoUsernameDescription =>
      ' اسم قابل للقراءة (مثل @name.divine.video) يرتبط بـ npub الخاص بك. يجعل هويتك في Nostr أسهل للتعرّف والتحقق، مثل عنوان البريد الإلكتروني.';

  @override
  String get nostrInfoLearnMoreAt => 'اعرف المزيد على ';

  @override
  String get nostrInfoGotIt => 'فهمت!';

  @override
  String get videoGridRefreshLabel => 'البحث عن المزيد من الفيديوهات';

  @override
  String get videoGridOptionsTitle => 'خيارات الفيديو';

  @override
  String get videoGridEditVideo => 'تعديل الفيديو';

  @override
  String get videoGridPinVideo => 'تثبيت الفيديو';

  @override
  String get videoGridUnpinVideo => 'إلغاء تثبيت الفيديو';

  @override
  String get videoGridDeleteVideo => 'حذف الفيديو';

  @override
  String get videoGridDeletingContent => 'جاري حذف المحتوى...';

  @override
  String get exploreTabFeatured => 'مميز';

  @override
  String get exploreTabClassics => 'الكلاسيكيات';

  @override
  String get exploreTabLatest => 'الأحدث';

  @override
  String get exploreTabNew => 'جديد';

  @override
  String get exploreTabNewDiviners => 'Diviners الجدد';

  @override
  String get exploreTabPopular => 'الرائج';

  @override
  String get exploreTabCategories => 'الفئات';

  @override
  String get exploreTabForYou => 'لأجلك';

  @override
  String get exploreTabLists => 'القوائم';

  @override
  String get exploreTabIntegratedApps => 'التطبيقات المدمجة';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return 'برعاية $sponsor';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name، برعاية تجارية';
  }

  @override
  String get featuredTabEmpty => 'لا شيء هنا بعد. عد قريبًا.';

  @override
  String get featuredTabLoadFailed => 'تعذّر تحميل هذه المجموعة.';

  @override
  String get featuredTabRetry => 'حاول مرة أخرى';

  @override
  String get exploreNoVideosAvailable => 'لا توجد فيديوهات متاحة';

  @override
  String get exploreErrorLoadingLists =>
      'خطأ في تحميل القوائم. يرجى المحاولة مرّة أخرى.';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فيديو جديد',
      many: '$count فيديو جديد',
      few: '$count فيديوهات جديدة',
      two: 'فيديوان جديدان',
      one: 'فيديو جديد واحد',
      zero: 'لا توجد فيديوهات جديدة',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => 'تشغيل الفيديو';

  @override
  String get videoPlayerMute => 'كتم الفيديو';

  @override
  String get videoPlayerUnmute => 'إلغاء كتم الفيديو';

  @override
  String get videoPlayerTapHint =>
      'اضغط للتشغيل أو الإيقاف المؤقت. اضغط مرتين للإعجاب.';

  @override
  String get videoSettingsMenuOpen => 'افتح إعدادات التشغيل';

  @override
  String get videoSettingsMenuClose => 'أغلق إعدادات التشغيل';

  @override
  String get videoSettingsCaptionsEnable => 'تفعيل الترجمة';

  @override
  String get videoSettingsCaptionsDisable => 'إيقاف الترجمة';

  @override
  String get videoSettingsAutoAdvanceOn => 'التشغيل التلقائي مفعّل';

  @override
  String get videoSettingsAutoAdvanceOff => 'التشغيل التلقائي متوقف';

  @override
  String get videoSettingsCaptionsOn => 'الترجمة مفعّلة';

  @override
  String get videoSettingsCaptionsOff => 'الترجمة متوقفة';

  @override
  String get videoSettingsReactionsOn => 'التفاعلات مفعّلة';

  @override
  String get videoSettingsReactionsOff => 'التفاعلات متوقفة';

  @override
  String get videoSettingsReactionsEnable => 'إظهار التفاعلات';

  @override
  String get videoSettingsReactionsDisable => 'إخفاء التفاعلات';

  @override
  String get feedReactionDismiss => 'إخفاء التفاعل';

  @override
  String get feedReactionOpenComment => 'فتح في التعليقات';

  @override
  String get contentWarningLabel => 'تحذير محتوى';

  @override
  String get contentWarningNudity => 'عري';

  @override
  String get contentWarningSexualContent => 'محتوى جنسي';

  @override
  String get contentWarningPornography => 'إباحية';

  @override
  String get contentWarningGraphicMedia => 'محتوى مصور صادم';

  @override
  String get contentWarningViolence => 'عنف';

  @override
  String get contentWarningSelfHarm => 'إيذاء النفس';

  @override
  String get contentWarningDrugUse => 'تعاطي المخدرات';

  @override
  String get contentWarningAlcohol => 'كحول';

  @override
  String get contentWarningTobacco => 'تبغ';

  @override
  String get contentWarningGambling => 'قمار';

  @override
  String get contentWarningProfanity => 'ألفاظ نابية';

  @override
  String get contentWarningFlashingLights => 'أضواء وامضة';

  @override
  String get contentWarningAiGenerated => 'مُنشأ بالذكاء الاصطناعي';

  @override
  String get contentWarningSpoiler => 'حرق أحداث';

  @override
  String get contentWarningSensitiveContent => 'محتوى حساس';

  @override
  String get contentWarningDescNudity => 'يحتوي على عري كلي أو جزئي';

  @override
  String get contentWarningDescSexual => 'يحتوي على محتوى جنسي';

  @override
  String get contentWarningDescPorn => 'يحتوي على محتوى إباحي صريح';

  @override
  String get contentWarningDescGraphicMedia => 'يحتوي على صور صادمة أو مزعجة';

  @override
  String get contentWarningDescViolence => 'يحتوي على محتوى عنيف';

  @override
  String get contentWarningDescSelfHarm => 'يحتوي على إشارات لإيذاء النفس';

  @override
  String get contentWarningDescDrugs => 'يحتوي على محتوى متعلق بالمخدرات';

  @override
  String get contentWarningDescAlcohol => 'يحتوي على محتوى متعلق بالكحول';

  @override
  String get contentWarningDescTobacco => 'يحتوي على محتوى متعلق بالتبغ';

  @override
  String get contentWarningDescGambling => 'يحتوي على محتوى متعلق بالقمار';

  @override
  String get contentWarningDescProfanity => 'يحتوي على لغة قوية';

  @override
  String get contentWarningDescFlashingLights =>
      'يحتوي على أضواء وامضة (تحذير للحساسية الضوئية)';

  @override
  String get contentWarningDescAiGenerated =>
      'تم إنشاء هذا المحتوى بواسطة الذكاء الاصطناعي';

  @override
  String get contentWarningDescSpoiler => 'يحتوي على حرق أحداث';

  @override
  String get contentWarningDescContentWarning =>
      'صنّف الصانع هذا المحتوى بوصفه حساسًا';

  @override
  String get contentWarningDescDefault => 'وضع الصانع علامة على هذا المحتوى';

  @override
  String get contentWarningDetailsTitle => 'تحذيرات المحتوى';

  @override
  String get contentWarningDetailsSubtitle => 'طبّق الصانع هذه الوسوم:';

  @override
  String get contentWarningManageFilters => 'إدارة مرشّحات المحتوى';

  @override
  String get contentWarningViewAnyway => 'العرض على أي حال';

  @override
  String get contentWarningReportContentTooltip => 'الإبلاغ عن المحتوى';

  @override
  String get contentWarningBlockUserTooltip => 'حظر المستخدم';

  @override
  String get contentWarningBlockedTitle => 'تم حظر المحتوى';

  @override
  String get contentWarningBlockedPolicy =>
      'تم حظر هذا المحتوى بسبب مخالفات السياسة.';

  @override
  String get contentWarningNoticeTitle => 'تنبيه بشأن المحتوى';

  @override
  String get contentWarningPotentiallyHarmfulTitle => 'محتوى قد يكون ضارًّا';

  @override
  String get contentWarningView => 'عرض';

  @override
  String get contentWarningReportAction => 'إبلاغ';

  @override
  String get contentWarningHideAllLikeThis => 'إخفاء كل المحتوى المشابه';

  @override
  String get contentWarningNoFilterYet =>
      'لا يوجد مرشّح محفوظ لهذا التحذير بعد.';

  @override
  String get contentWarningHiddenConfirmation =>
      'سنخفي المنشورات المشابهة من الآن فصاعدًا.';

  @override
  String get communitySuggestTitle => 'ساعد في تصنيف هذا';

  @override
  String get communitySuggestSubtitle =>
      'تحذير محتوى مفقود؟ اقتراحك علني وموقَّع ولا يمكن التراجع عنه.';

  @override
  String get communitySuggestSubmit => 'اقترح';

  @override
  String get communitySuggestSuccess => 'شكرًا. تم إرسال اقتراحك.';

  @override
  String get communitySuggestFailure => 'تعذّر إرسال اقتراحك. حاول مرّة أخرى.';

  @override
  String get communitySuggestAlready => 'لقد اقترحت هذا';

  @override
  String get videoErrorNotFound => 'لم يُعثر على الفيديو';

  @override
  String get videoErrorPlayback => 'خطأ في تشغيل الفيديو';

  @override
  String get videoErrorAgeRestricted => 'محتوى مقيّد بالعمر';

  @override
  String get videoErrorUnavailable => 'الفيديو غير متاح';

  @override
  String get videoErrorUnavailableBody => 'هذا الفيديو غير متاح الآن.';

  @override
  String get videoErrorRetry => 'إعادة المحاولة';

  @override
  String get videoErrorContentRestricted => 'المحتوى مقيّد';

  @override
  String get videoErrorContentRestrictedBody =>
      'تمت إزالة هذا الفيديو لمخالفته قواعد المحتوى لدينا.';

  @override
  String get videoErrorVerifyAgeBody => 'تحقّق من عمرك لعرض هذا الفيديو.';

  @override
  String get videoErrorSkip => 'تخطّي';

  @override
  String get videoErrorVerifyAgeButton => 'تحقّق من العمر';

  @override
  String get videoErrorVerifyAgeFailed =>
      'تعذّر التحقق من عمرك. يرجى المحاولة مرّة أخرى.';

  @override
  String get videoErrorPlaybackStartFailed =>
      'تعذّر بدء هذا الفيديو. يرجى المحاولة مرّة أخرى.';

  @override
  String get videoErrorAdultContentLocked => 'هذا الفيديو متاح للبالغين فقط.';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      'انتهت مهلة التحقق. تحقّق من اتصالك أو حاول مرّة أخرى بعد قليل.';

  @override
  String get videoErrorAdultContentHiddenTitle => 'المحتوى للبالغين مُعطَّل';

  @override
  String get videoErrorAdultContentHiddenBody =>
      'فعّله من مرشّحات المحتوى لمشاهدة هذا الفيديو.';

  @override
  String get videoErrorAdultContentHiddenAction => 'فتح مرشّحات المحتوى';

  @override
  String get videoDetailLoadError => 'فشل تحميل الفيديو';

  @override
  String get videoDetailLoadErrorBody => 'حدث خطأ ما في الطريق. جرّب مرة أخرى.';

  @override
  String get videoDetailNotFoundBody =>
      'قد يكون محذوفًا، أو بعيدًا عن متناولنا، أو مخفيًا بواسطة إعداداتك.';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'بياناتك المحلية تعرضت للتلف';

  @override
  String get databaseCorruptionBody =>
      'أغلق Divine وافتحه من جديد — سنصلح ذلك تلقائيًا. سنحفظ ما نستطيع من مسوداتك ومقاطعك، وسيُعاد تحميل الباقي.';

  @override
  String get databaseCorruptionCloseButton => 'إغلاق Divine';

  @override
  String get videoDetailContextTitle => 'فيديو تمت مشاركته';

  @override
  String get videoDetailCloseSemanticLabel => 'إغلاق مشغل الفيديو';

  @override
  String get videoFollowButtonFollow => 'متابعة';

  @override
  String get audioAttributionOriginalSound => 'صوت أصلي';

  @override
  String get audioAttributionUnavailableSound => 'الصوت غير متاح';

  @override
  String videoCollaboratorWithOne(String name) {
    return 'مع @$name';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return 'مع @$name +$count';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count متعاون',
      many: '$count متعاونًا',
      few: '$count متعاونين',
      two: 'متعاونان',
      one: 'متعاون واحد',
      zero: 'لا يوجد متعاونون',
    );
    return '$_temp0. انقر لعرض الملف الشخصي.';
  }

  @override
  String get videoCollaboratorPendingDecoration => 'قيد الانتظار';

  @override
  String get videoCollaboratorPendingSemanticLabel => 'متعاون قيد الانتظار';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pending قيد الانتظار)';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name. انقر لعرض الملف الشخصي.';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag. اضغط لعرض الفيديوهات بهذا الوسم.';
  }

  @override
  String get listAttributionFallback => 'قائمة';

  @override
  String get shareVideoLabel => 'مشاركة الفيديو';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return 'تعذّر الإرسال إلى $recipientName';
  }

  @override
  String get shareFailedToSend => 'فشل إرسال الفيديو';

  @override
  String get shareAddedToBookmarks => 'تمت الإضافة إلى الإشارات المرجعية';

  @override
  String get shareRemovedFromBookmarks => 'تمت الإزالة من الإشارات المرجعية';

  @override
  String get shareFailedToAddBookmark => 'فشل إضافة الإشارة المرجعية';

  @override
  String get shareFailedToRemoveBookmark => 'فشل إزالة الإشارة المرجعية';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      'تعذّر فتح إشاراتك المرجعية الخاصة، لذا لم يتغيّر شيء. يُرجى المحاولة مرة أخرى بعد قليل.';

  @override
  String get shareActionFailed => 'فشل الإجراء';

  @override
  String get shareWithTitle => 'المشاركة مع';

  @override
  String get shareFindPeople => 'ابحث عن أشخاص';

  @override
  String get shareFindPeopleMultiline => 'ابحثعن أشخاص';

  @override
  String get shareDeliveryFailed => 'تعذّر الإرسال حتى الآن';

  @override
  String shareDeliveryHeld(String name) {
    return 'سيتم الإرسال عندما يمكن الوصول إلى $name';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => 'تم الإرسال';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return 'تم تحديد $name';
  }

  @override
  String shareRecipientSendTo(String name) {
    return 'إرسال إلى $name';
  }

  @override
  String get shareRecipientGestureHint =>
      'النقر للإرسال. الضغط المطوّل لإضافة رسالة.';

  @override
  String get shareMessageHint => 'أضف رسالة اختيارية...';

  @override
  String get videoActionUnlike => 'إلغاء الإعجاب بالفيديو';

  @override
  String get videoActionLike => 'الإعجاب بالفيديو';

  @override
  String get videoActionAutoLabel => 'تلقائي';

  @override
  String get videoActionLikeLabel => 'إعجاب';

  @override
  String get videoActionRepostLabel => 'إعادة نشر';

  @override
  String get videoActionShareLabel => 'مشاركة';

  @override
  String get videoActionReportLabel => 'إبلاغ';

  @override
  String get videoActionReport => 'أبلِغ عن الفيديو';

  @override
  String get videoActionSave => 'احفظ الفيديو';

  @override
  String get videoActionEdit => 'عدّل الفيديو';

  @override
  String get videoActionAboutLabel => 'حول';

  @override
  String get videoActionEnableAutoAdvance => 'تفعيل التشغيل التلقائي';

  @override
  String get videoActionDisableAutoAdvance => 'تعطيل التشغيل التلقائي';

  @override
  String get videoActionRemoveRepost => 'إزالة إعادة النشر';

  @override
  String get videoActionRepost => 'إعادة نشر الفيديو';

  @override
  String get videoActionViewComments => 'عرض التعليقات';

  @override
  String get videoActionMoreOptions => 'خيارات إضافية';

  @override
  String get videoEngagementLikersTitle => 'أعجب به';

  @override
  String get videoEngagementRepostersTitle => 'أعاد نشره';

  @override
  String get videoEngagementLikersEmpty => 'لا توجد إعجابات بعد';

  @override
  String get videoEngagementRepostersEmpty => 'لا توجد إعادات نشر بعد';

  @override
  String get videoEngagementLoadFailed => 'تعذّر تحميل القائمة';

  @override
  String get videoEngagementListIncomplete => 'تعذّر تحميل الجميع';

  @override
  String get videoOverlayOpenMetadataFromTitle => 'فتح تفاصيل الفيديو';

  @override
  String get videoOverlayOpenMetadataFromDescription => 'فتح تفاصيل الفيديو';

  @override
  String get videoOverlayCommentBarHint => 'أضف تعليقًا...';

  @override
  String get videoOverlayCommentBarSemanticLabel => 'أضف تعليقًا';

  @override
  String get videoOverlayCommentBarSendLabel => 'إرسال التعليق';

  @override
  String get videoOverlayCommentPostedSnackbar => 'تم نشر التعليق';

  @override
  String get videoOverlayCommentPostFailedSnackbar => 'تعذّر نشر التعليق';

  @override
  String videoFeedLoopCountLine(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تكرارات',
      one: 'تكرار',
    );
    return '$compactCount $_temp0';
  }

  @override
  String get metadataBadgeNotDivine => 'ليس Divine';

  @override
  String get metadataBadgeHumanMade => 'من صنع البشر';

  @override
  String get metadataSoundsLabel => 'أصوات';

  @override
  String get metadataLinksLabel => 'الروابط';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'ملصق رابط، يفتح $url';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'ملصق قائمة تشغيل، يفتح $title';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'ملصق تحدٍّ، يفتح $title';
  }

  @override
  String get videoStickerMentionSemanticLabel =>
      'ملصق إشارة، يفتح الملف الشخصي';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'ملصق وسم، يفتح #$hashtag';
  }

  @override
  String get videoStickerSoundSemanticLabel => 'ملصق صوت، يفتح الصوت';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return 'ملصق موقع، يفتح $place في خريطة';
  }

  @override
  String get videoStickerCountdownSemanticLabel =>
      'ملصق عدّ تنازلي، يضبط تذكيرًا';

  @override
  String get videoStickerReplySemanticLabel =>
      'ملصق رد، يفتح ما يرد عليه هذا الفيديو';

  @override
  String get videoStickerCrewSemanticLabel =>
      'ملصق فريق، يعرض من في هذا الفيديو';

  @override
  String get videoStickerCrewSheetTitle => 'في هذا الفيديو';

  @override
  String get videoStickerCrewSheetEmpty => 'لا يوجد أحد لعرضه هنا.';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: '$count يوم',
      one: '$count يوم',
      zero: '$count يوم',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet =>
      'تم ضبط التذكير. سيصل تنبيه عند حلول الوقت.';

  @override
  String get videoStickerCountdownReminderRemoved => 'تمت إزالة التذكير.';

  @override
  String get videoStickerCountdownOver => 'انتهى هذا العدّ التنازلي.';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'يلزم تفعيل إشعارات Divine لتلقي التذكير.';

  @override
  String get videoStickerCountdownReminderBody =>
      'حان الوقت! انتهى العدّ التنازلي المحفوظ للتو.';

  @override
  String get videoStickerRsvpButton => 'سأحضر';

  @override
  String get videoStickerRsvpGoingButton => 'حضورك مؤكد';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تأكيد',
      many: '$count تأكيدًا',
      few: '$count تأكيدات',
      two: 'تأكيدان',
      one: 'تأكيد واحد',
      zero: 'بانتظار أول تأكيد',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count تأكيد';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return 'سأحضر: $title';
  }

  @override
  String get videoStickerRsvpSignIn => 'يلزم تسجيل الدخول لتأكيد الحضور.';

  @override
  String get videoStickerRsvpUnavailable =>
      'الانضمام إلى الفعاليات غير متاح لحسابك.';

  @override
  String get videoStickerRsvpFailed =>
      'تعذّر الإرسال. يُرجى المحاولة مرة أخرى.';

  @override
  String get videoStickerRsvpJoined => 'تم تأكيد حضورك! سنذكّرك عند البدء.';

  @override
  String get videoStickerRsvpReminderBody => 'يبدأ الآن. لقد أكّدت حضورك.';

  @override
  String get videoStickerQuizRightAnswer => 'إجابة صحيحة';

  @override
  String get videoStickerQuizWrongAnswer => 'إجابة خاطئة';

  @override
  String get videoStickerPollSignInToVote => 'يلزم تسجيل الدخول للتصويت.';

  @override
  String get videoStickerPollNotReady =>
      'لا يزال الاتصال جاريًا. يُرجى المحاولة بعد لحظات.';

  @override
  String get videoStickerPollVoteFailed =>
      'تعذّر إرسال التصويت. يُرجى المحاولة مرة أخرى.';

  @override
  String get videoStickerPollVotesArePublic =>
      'الأصوات علنية، ويمكن لأي شخص رؤية الاختيار.';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صوت',
      many: '$count صوتًا',
      few: '$count أصوات',
      two: 'صوتان',
      one: 'صوت واحد',
      zero: 'لا أصوات',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => 'اللمس للإجابة';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return 'الإجابة: $question';
  }

  @override
  String get videoStickerAddYoursButton => 'دورك';

  @override
  String get videoStickerAddYoursWatchSeries => 'مشاهدة السلسلة';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'مشاهدة السلسلة: $prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return 'الحلقة $episode من $total';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return 'سلسلة $seriesName، الحلقة $episode من $total';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return 'الحلقة $episode';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return 'الحلقة $episode';
  }

  @override
  String get seriesStripLabel => 'الحلقات';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return 'الحلقة $episode، تمت مشاهدتها';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return 'الحلقة $episode، قيد التشغيل';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return 'الحلقة $episode، لم تتم مشاهدتها بعد';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return 'الحلقة $episode، جديدة';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return 'الحلقة $episode، غير متاحة';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted حلقة',
      many: '$formatted حلقة',
      few: '$formatted حلقات',
      two: 'حلقتان',
      one: 'حلقة واحدة',
      zero: 'لا توجد حلقات',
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
  String get seriesSheetSeriesPage => 'صفحة السلسلة';

  @override
  String get seriesSheetPlaying => 'قيد التشغيل';

  @override
  String get seriesSheetNew => 'جديدة';

  @override
  String get seriesStripShowAllEpisodes => 'عرض كل الحلقات';

  @override
  String seriesStartNudgeMessage(String episode) {
    return 'البدء من الحلقة $episode؟';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return 'البدء من الحلقة $first';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return 'تلقي إشعار عند صدور الحلقة $episode';
  }

  @override
  String get seriesNotifyBellSubscribed => 'سنخبرك عند صدور حلقات جديدة.';

  @override
  String get seriesShelfTitle => 'السلاسل';

  @override
  String get seriesShelfSeeAll => 'عرض الكل';

  @override
  String seriesShelfProgress(String episode, String total) {
    return 'حتى الحلقة $episode من $total';
  }

  @override
  String get seriesShelfEmpty => 'لا توجد سلاسل بعد';

  @override
  String get exploreTabSeries => 'السلاسل';

  @override
  String get seriesDiscoveryEmptyTitle => 'لا توجد سلاسل بعد';

  @override
  String get seriesDiscoveryEmptyBody =>
      'عندما يبدأ صنّاع المحتوى بنشر الحلقات، ستظهر سلاسلهم هنا.';

  @override
  String get seriesDiscoveryErrorTitle => 'تعذّر تحميل السلاسل';

  @override
  String get seriesDiscoveryErrorBody =>
      'يُرجى التحقق من الاتصال ثم إعادة المحاولة.';

  @override
  String get seriesDiscoveryRetry => 'حاول مجددًا';

  @override
  String get seriesDiscoveryLoadingLabel => 'جارٍ تحميل السلاسل';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return 'الحلقة $episode، التالية';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status: $title';
  }

  @override
  String get videoSeriesNotCreated =>
      'تعذّر إنشاء السلسلة. يُرجى التحقق من الاتصال ثم إعادة المحاولة.';

  @override
  String get videoSeriesPartTooShort =>
      'اجعل مدة كل حلقة نصف ثانية على الأقل قبل النشر.';

  @override
  String get videoSeriesScheduled =>
      'تُنشر سلسلة 60 ث فورًا، لذا لا يمكن تحديد وقت نشر لها. يجب ضبط وقت النشر على «الآن».';

  @override
  String get videoMetadataSeriesLabel => 'السلسلة';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'اختيار سلسلة';

  @override
  String get videoMetadataSeriesNone => 'بلا';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · يُنشر بوصفه الحلقة $episode';
  }

  @override
  String get videoMetadataSeriesUnnamed => 'سلسلة بلا عنوان';

  @override
  String get videoSeriesPickerTitle => 'الإضافة إلى سلسلة';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حلقة',
      many: '$count حلقة',
      few: '$count حلقات',
      two: 'حلقتان',
      one: 'حلقة واحدة',
      zero: 'لا حلقات',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'يصبح هذا الفيديو الحلقة $episode';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return 'ستكون الحلقة $episode';
  }

  @override
  String get videoSeriesPickerNoSeries => 'بلا سلسلة';

  @override
  String get seriesAddEpisodesAction => 'إضافة حلقات';

  @override
  String get seriesAddEpisodesHint =>
      'اضغط على مقاطع الفيديو بالترتيب الذي تريد تشغيلها به.';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'إضافة $count حلقة',
      many: 'إضافة $count حلقة',
      few: 'إضافة $count حلقات',
      two: 'إضافة حلقتين',
      one: 'إضافة حلقة واحدة',
      zero: 'إضافة حلقات',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تمت إضافة $count حلقة',
      many: 'تمت إضافة $count حلقة',
      few: 'تمت إضافة $count حلقات',
      two: 'تمت إضافة حلقتين',
      one: 'تمت إضافة حلقة واحدة',
      zero: 'لم تُضف أي حلقة',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تعذّرت إضافة $count مقطع فيديو. أعد المحاولة.',
      many: 'تعذّرت إضافة $count مقطع فيديو. أعد المحاولة.',
      few: 'تعذّرت إضافة $count مقاطع فيديو. أعد المحاولة.',
      two: 'تعذّرت إضافة مقطعي فيديو. أعد المحاولة.',
      one: 'تعذّرت إضافة مقطع فيديو واحد. أعد المحاولة.',
      zero: 'تعذّرت الإضافة. أعد المحاولة.',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => 'لا توجد مقاطع فيديو أخرى لإضافتها';

  @override
  String get seriesCreateNext => 'التالي';

  @override
  String get seriesCreateSkip => 'تخطّي';

  @override
  String get seriesCreateEmptyTitle => 'إضافة الحلقات لاحقًا؟';

  @override
  String get seriesCreateEmptyBody =>
      'لا تظهر السلاسل الفارغة في «استكشاف» أو في الملف الشخصي العام. ويمكن لأي شخص لديه الرابط فتحها.';

  @override
  String get seriesManageEpisodesTitle => 'إدارة الحلقات';

  @override
  String get seriesManageEpisodesEmpty => 'لم تتبقَّ أي حلقات';

  @override
  String get seriesManageEpisodesSuccess => 'تم تحديث الحلقات';

  @override
  String get seriesManageEpisodesFailure =>
      'تعذّر حفظ التغييرات. أعد المحاولة.';

  @override
  String seriesEpisodePosted(String date) {
    return 'نُشر في $date';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return 'إزالة الحلقة $episode';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return 'هل تريد إزالة الحلقة $episode؟';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody =>
      'ستخرج من السلسلة عند حفظ التغييرات. لن يُحذف الفيديو نفسه.';

  @override
  String get seriesRemoveEpisodeConfirmButton => 'إزالة';

  @override
  String get seriesMoveEpisodesTitle => 'هل تريد النقل إلى هذه السلسلة؟';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع فيديو هي حلقات في سلسلة أخرى وستتم إزالتها منها.',
      many: '$count مقطع فيديو هي حلقات في سلسلة أخرى وستتم إزالتها منها.',
      few: '$count مقاطع فيديو هي حلقات في سلسلة أخرى وستتم إزالتها منها.',
      two: 'مقطعا فيديو هما حلقتان في سلسلة أخرى وستتم إزالتهما منها.',
      one: 'مقطع فيديو واحد هو حلقة في سلسلة أخرى وستتم إزالته منها.',
      zero: 'لا توجد مقاطع فيديو في سلسلة أخرى.',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => 'نقل';

  @override
  String get videoSeriesNewSeries => 'سلسلة جديدة';

  @override
  String get videoSeriesNameLabel => 'اسم السلسلة';

  @override
  String get videoSeriesEpisodeTagsLabel => 'وسوم الحلقات';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      'تبدأ الحلقات الجديدة بهذه الوسوم، مع إمكانية تغييرها في كل منشور.';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مشاركة',
      many: '$count مشاركة',
      few: '$count مشاركات',
      two: 'مشاركتان',
      one: 'مشاركة واحدة',
      zero: 'بانتظار أول مشاركة',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count مشاركة';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel => 'عرض المشاركات';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'دورك: $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count رد',
      many: '$count ردًا',
      few: '$count ردود',
      two: 'ردّان',
      one: 'رد واحد',
      zero: 'لا ردود بعد',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '$count رد';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'مشاهدة $count رد بالفيديو',
      many: 'مشاهدة $count ردًا بالفيديو',
      few: 'مشاهدة $count ردود بالفيديو',
      two: 'مشاهدة ردّين بالفيديو',
      one: 'مشاهدة رد واحد بالفيديو',
      zero: 'ردود الفيديو، لا شيء بعد',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return 'مشاهدة $count رد بالفيديو';
  }

  @override
  String get videoStickerQuestionSignIn => 'يلزم تسجيل الدخول للإجابة.';

  @override
  String get videoStickerQuestionUnavailable =>
      'الإجابة عن الأسئلة غير متاحة لحسابك.';

  @override
  String get videoStickerQuestionAnswerTitle => 'الإجابة';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'إجابتك';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return 'لا يرى إجابتك إلا $name. قد تُشارَك في فيديو، دون ذكر اسمك.';
  }

  @override
  String get videoStickerQuestionAnswerSend => 'إرسال';

  @override
  String get videoStickerQuestionAnswerSent => 'تم إرسال الإجابة.';

  @override
  String get videoStickerQuestionAnswerTooLong =>
      'الإجابة طويلة جدًا ولا يمكن إرسالها.';

  @override
  String get videoStickerQuestionAnswerFailed =>
      'تعذّر إرسال الإجابة. يُرجى المحاولة مرة أخرى.';

  @override
  String get videoStickerAddYoursSignIn => 'يلزم تسجيل الدخول للمشاركة.';

  @override
  String get videoStickerRepliesManageTitle => 'ردود الفيديو';

  @override
  String get videoStickerRepliesEmpty => 'لا توجد ردود فيديو بعد.';

  @override
  String get videoStickerRepliesLoadFailed => 'تعذّر تحميل الردود.';

  @override
  String get videoStickerRepliesRetry => 'إعادة المحاولة';

  @override
  String get videoStickerRepliesPin => 'تثبيت';

  @override
  String get videoStickerRepliesUnpin => 'إلغاء التثبيت';

  @override
  String get videoStickerRepliesHide => 'إخفاء';

  @override
  String get videoStickerRepliesShow => 'إظهار';

  @override
  String get videoStickerRepliesPinned => 'مثبّت';

  @override
  String get videoStickerRepliesHidden => 'مخفي';

  @override
  String get videoStickerRepliesSaveFailed =>
      'تعذّر الحفظ. يُرجى المحاولة مرة أخرى.';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return 'مشاهدة رد $name';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'يُفتح هذا الرابط خارج Divine. تحقّق من العنوان قبل أن تنتقل.';

  @override
  String get metadataOriginalSound => 'صوت أصلي';

  @override
  String get metadataVerificationLabel => 'التحقق';

  @override
  String get metadataDeviceAttestation => 'تصديق الجهاز';

  @override
  String get metadataPgpSignature => 'توقيع PGP';

  @override
  String get metadataC2paCredentials => 'بيانات اعتماد المحتوى C2PA';

  @override
  String get metadataProofManifest => 'بيان الإثبات';

  @override
  String get metadataVerificationInfoTooltip => 'ماذا تعني هذه الفحوصات؟';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle => 'ماذا تعني هذه الفحوصات';

  @override
  String get metadataVerificationInfoIntro =>
      'تعني علامة الصح أن هذا الجزء من الدليل اجتاز الفحص.';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'يمكن لتصديق الجهاز الصالح أن يُظهر أن تطبيق Divine الأصلي عالج هذا الملف. ولا يبيّن كيف صُوّرت اللقطات.';

  @override
  String get metadataVerificationInfoPgpSignature =>
      'يساعد توقيع PGP الصالح في إثبات أن الفيديو النهائي لم يتغير منذ توقيعه.';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      'سجل مصدر وفق معيار الصناعة يُحمل داخل الملف، فتستطيع تطبيقات غير Divine التحقق منه أيضًا.';

  @override
  String get metadataVerificationInfoProofManifest =>
      'سجل ProofMode المنشور مع الفيديو: بصمة الملف والإثباتات المرافقة لها.';

  @override
  String get metadataVerificationInfoFootnote =>
      'غياب العلامة يعني أننا لم نتمكن من تأكيد هذا الجزء. ولا يعني أن الفيديو مزيف.';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return 'اعرف المزيد على $url';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check: نجح التحقق';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check: لم يتم التأكيد';
  }

  @override
  String get metadataCreatorLabel => 'الصانع';

  @override
  String get metadataCollaboratorsLabel => 'المتعاونون';

  @override
  String get metadataInspiredByLabel => 'مستوحى من';

  @override
  String get metadataRepostedByLabel => 'أعاد نشره';

  @override
  String get metadataInListsLabel => 'في القوائم';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count أخرى',
      many: '+$count أخرى',
      few: '+$count أخرى',
      two: '+$count أخرى',
      one: '+$count أخرى',
      zero: '+$count أخرى',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'عرض الكل';

  @override
  String get videoListsTitle => 'القوائم التي تضم هذا الفيديو';

  @override
  String get videoListsEmpty => 'لم يتم العثور على قوائم عامة';

  @override
  String get videoListsIncomplete => 'يتم عرض القوائم التي تم تحديثها مؤخرًا.';

  @override
  String metadataMoreReposters(int count) {
    return '+$count آخرين';
  }

  @override
  String metadataLoopsLabel(int count) {
    return 'التكرارات';
  }

  @override
  String get metadataLikesLabel => 'الإعجابات';

  @override
  String get metadataCommentsLabel => 'التعليقات';

  @override
  String get metadataRepostsLabel => 'إعادات النشر';

  @override
  String get metadataVineStatsLabel => 'على Vine';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops تكرارات · $likes إعجابات · $comments تعليقات · $reposts إعادات نشر';
  }

  @override
  String get metadataDivineStatsLabel => 'على Divine';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views مشاهدات · $likes إعجابات · $comments تعليقات · $reposts إعادات نشر';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes إعجابات · $comments تعليقات · $reposts إعادات نشر';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return 'نُشر في $date';
  }

  @override
  String get devOptionsTitle => 'خيارات المطور';

  @override
  String get devOptionsDisableDeveloperMode => 'تعطيل وضع المطوّر';

  @override
  String get devOptionsDisableDeveloperModeSubtitle =>
      'إخفاء خيارات المطوّر من الإعدادات';

  @override
  String get devOptionsDisableDeveloperModeToast => 'تم تعطيل وضع المطوّر';

  @override
  String get devOptionsShorebirdTitle => 'تصحيحات Shorebird';

  @override
  String get devOptionsShorebirdPatchLabel => 'التصحيح قيد التشغيل';

  @override
  String get devOptionsShorebirdNoPatch => 'لا يوجد تصحيح مثبّت';

  @override
  String get devOptionsShorebirdUnavailable => 'غير متاح في هذا الإصدار';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'تعمل التصحيحات فقط في إصدار تم إنشاؤه باستخدام shorebird release.';

  @override
  String get devOptionsShorebirdLoading => 'جارٍ قراءة حالة التصحيح…';

  @override
  String get devOptionsShorebirdNotChecked =>
      'لم يتم التحقق من مسار الاختبار بعد.';

  @override
  String get devOptionsShorebirdCheck => 'التحقق من مسار الاختبار';

  @override
  String get devOptionsShorebirdApply => 'تطبيق تصحيح الاختبار';

  @override
  String get devOptionsShorebirdUseStable => 'العودة إلى التحديثات المستقرة';

  @override
  String get devOptionsShorebirdChecking => 'جارٍ التحقق من مسار الاختبار…';

  @override
  String get devOptionsShorebirdUpdateAvailable =>
      'يوجد تصحيح اختبار جاهز للتطبيق.';

  @override
  String get devOptionsShorebirdUpToDate =>
      'لا يوجد تصحيح اختبار لهذا الإصدار.';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'تم التنزيل. أعد تشغيل التطبيق لتحميله.';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'التراجع جاهز. أعد التشغيل للعودة إلى الإصدار الأساسي.';

  @override
  String get devOptionsShorebirdApplying => 'جارٍ التنزيل والتثبيت…';

  @override
  String get devOptionsShorebirdApplied =>
      'تم التثبيت. أعد تشغيل التطبيق لتحميله.';

  @override
  String get devOptionsShorebirdUnchanged =>
      'لم يتم تثبيت أي شيء. تحقق من مسار الاختبار وحاول مرة أخرى.';

  @override
  String get devOptionsShorebirdSelectingStableTrack =>
      'جارٍ اختيار المسار المستقر…';

  @override
  String get devOptionsShorebirdStableRestored =>
      'تم اختيار المسار المستقر. أعد تشغيل التطبيق للتحقق من وجود تصحيح مستقر.';

  @override
  String get devOptionsShorebirdFailure =>
      'لم تنجح العملية. تحقق من السجلات للحصول على التفاصيل.';

  @override
  String get devOptionsPageLoadTimes => 'أوقات تحميل الصفحات';

  @override
  String get devOptionsNoPageLoads =>
      'لم يتم تسجيل أي تحميل صفحة بعد.\nتنقّل في التطبيق لرؤية بيانات التوقيت.';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return 'مرئي: $visibleMs ملليثانية  |  البيانات: $dataMs ملليثانية';
  }

  @override
  String get devOptionsSlowestScreens => 'أبطأ الشاشات';

  @override
  String get devOptionsVideoPlaybackFormat => 'تنسيق تشغيل الفيديو';

  @override
  String get devOptionsSwitchEnvironmentTitle => 'تبديل البيئة؟';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return 'التبديل إلى $envName؟\n\nسيؤدي هذا إلى مسح بيانات الفيديو المخزّنة وإعادة الاتصال بالمحول الجديد.';
  }

  @override
  String get devOptionsCancel => 'إلغاء';

  @override
  String get devOptionsSwitch => 'تبديل';

  @override
  String devOptionsSwitchedTo(String envName) {
    return 'تم التبديل إلى $envName';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return 'تم التبديل إلى $formatName — تم مسح الذاكرة المؤقتة';
  }

  @override
  String get featureFlagTitle => 'أعلام الميزات';

  @override
  String get featureFlagResetAllTooltip => 'إعادة جميع الأعلام إلى الافتراضي';

  @override
  String get featureFlagError => 'خطأ';

  @override
  String get relaySettingsTitle => 'المحولات';

  @override
  String get relaySettingsInfoTitle =>
      'Divine نظام مفتوح - أنت تتحكم في اتصالاتك';

  @override
  String get relaySettingsInfoDescription =>
      'هذه المحولات توزّع محتواك عبر شبكة Nostr اللامركزية. يمكنك إضافة أو إزالة المحولات كما ترغب.';

  @override
  String get relaySettingsLearnMoreNostr => 'اعرف المزيد عن Nostr →';

  @override
  String get relaySettingsFindPublicRelays =>
      'اعثر على محولات عامة في nostr.co.uk →';

  @override
  String get relaySettingsAppNotFunctional => 'التطبيق غير فعّال';

  @override
  String get relaySettingsRequiresRelay =>
      'يتطلب Divine محولًا واحدًا على الأقل لتحميل الفيديوهات ونشر المحتوى ومزامنة البيانات.';

  @override
  String get relaySettingsRestoreDefaultRelay => 'استعادة المحول الافتراضي';

  @override
  String get relaySettingsAddCustomRelay => 'إضافة محول مخصّص';

  @override
  String get relaySettingsAddRelay => 'إضافة محول';

  @override
  String get relaySettingsRetry => 'إعادة المحاولة';

  @override
  String get relaySettingsNoStats => 'لا توجد إحصائيات متاحة بعد';

  @override
  String get relaySettingsConnection => 'الاتصال';

  @override
  String get relaySettingsConnected => 'متصل';

  @override
  String get relaySettingsDisconnected => 'غير متصل';

  @override
  String get relaySettingsSessionDuration => 'مدة الجلسة';

  @override
  String get relaySettingsLastConnected => 'آخر اتصال';

  @override
  String get relaySettingsDisconnectedLabel => 'غير متصل';

  @override
  String get relaySettingsReason => 'السبب';

  @override
  String get relaySettingsActiveSubscriptions => 'الاشتراكات النشطة';

  @override
  String get relaySettingsTotalSubscriptions => 'إجمالي الاشتراكات';

  @override
  String get relaySettingsEventsReceived => 'الأحداث الواردة';

  @override
  String get relaySettingsEventsSent => 'الأحداث المرسلة';

  @override
  String get relaySettingsRequestsThisSession => 'الطلبات في هذه الجلسة';

  @override
  String get relaySettingsFailedRequests => 'الطلبات الفاشلة';

  @override
  String get relaySettingsLoadingRelayInfo => 'جاري تحميل معلومات المحول...';

  @override
  String get relaySettingsAboutRelay => 'عن المحول';

  @override
  String get relaySettingsSupportedNips => 'NIPs المدعومة';

  @override
  String get relaySettingsSoftware => 'البرنامج';

  @override
  String get relaySettingsViewWebsite => 'عرض الموقع';

  @override
  String get relaySettingsRemoveRelayTitle => 'إزالة المحول؟';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return 'هل أنت متأكد من رغبتك في إزالة هذا المحول؟\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle => 'إزالة محوّل Divine؟';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'إزالة محوّل Divine ستضعف تجربتك في التطبيق. قد تصبح الفيديوهات والنشر والمزامنة أقل موثوقية. يُفضّل ألا يفعل ذلك إلا مستخدمو Nostr ذوو الخبرة.\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'إزالة المحوّل';

  @override
  String get relaySettingsCancel => 'إلغاء';

  @override
  String get relaySettingsRemove => 'إزالة';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'تم إزالة المحول: $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay => 'فشل إزالة المحول';

  @override
  String get relaySettingsForcingReconnection =>
      'جاري فرض إعادة اتصال المحول...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    return 'تم الاتصال بـ $count محول!';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      'فشل الاتصال بالمحولات. يرجى التحقق من اتصال الشبكة.';

  @override
  String get relaySettingsStillConnecting =>
      'لا يزال الاتصال بالمحولات جارياً. يرجى الانتظار لحظة.';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'تم الحفظ على هذا الجهاز. سنزامنه مع حسابك عندما يعمل النشر مرة أخرى.';

  @override
  String get relaySettingsAddRelayTitle => 'إضافة محول';

  @override
  String get relaySettingsAddRelayPrompt =>
      'أدخل رابط WebSocket للمحول الذي تريد إضافته:';

  @override
  String get relaySettingsBrowsePublicRelays =>
      'تصفّح المحولات العامة في nostr.co.uk';

  @override
  String get relaySettingsAdd => 'إضافة';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'تمت إضافة المحول: $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'فشلت إضافة المحول. تحقّق من الرابط وحاول مرّة أخرى.';

  @override
  String get relaySettingsInvalidUrl =>
      'يجب أن يبدأ رابط المحول بـ wss:// أو ws://';

  @override
  String get relaySettingsInsecureUrl =>
      'يجب أن يستخدم رابط المحول wss:// (يُسمح بـ ws:// لـ localhost فقط)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return 'تمت استعادة المحول الافتراضي: $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      'فشلت استعادة المحول الافتراضي. تحقّق من اتصال الشبكة.';

  @override
  String get relaySettingsCouldNotOpenBrowser => 'تعذّر فتح المتصفح';

  @override
  String get relaySettingsFailedToOpenLink => 'تعذّر فتح الرابط';

  @override
  String get relaySettingsExternalRelay => 'محول خارجي';

  @override
  String get relaySettingsNotConnected => 'غير متصل';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return 'انقطع منذ $duration';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    return '$count اشتراك';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '$count حدث';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return 'منذ $duration';
  }

  @override
  String get nostrSettingsIntro =>
      'يستخدم Divine بروتوكول Nostr للنشر اللامركزي. يعيش محتواك على المحولات التي تختارها، ومفاتيحك هي هويتك.';

  @override
  String get nostrSettingsSectionNetwork => 'الشبكة';

  @override
  String get nostrSettingsSectionAccount => 'الحساب';

  @override
  String get nostrSettingsSectionDangerZone => 'منطقة الخطر';

  @override
  String get nostrSettingsRelays => 'المحولات';

  @override
  String get nostrSettingsRelaysSubtitle => 'أدر اتصالات محولات Nostr';

  @override
  String get nostrSettingsRelayDiagnostics => 'تشخيص المحولات';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle =>
      'تصحيح اتصال المحولات ومشكلات الشبكة';

  @override
  String get nostrSettingsMediaServers => 'خوادم الوسائط';

  @override
  String get nostrSettingsMediaServersSubtitle => 'إعداد خوادم الرفع Blossom';

  @override
  String get settingsDeveloperOptions => 'خيارات المطوّر';

  @override
  String get settingsDeveloperOptionsSubtitle =>
      'مبدّل البيئة وإعدادات التصحيح';

  @override
  String get nostrSettingsKeyManagement => 'إدارة المفاتيح';

  @override
  String get nostrSettingsKeyManagementSubtitle =>
      'تصدير مفاتيح Nostr ونسخها واستعادتها';

  @override
  String get nostrSettingsClientAttribution => 'إسناد العميل';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      'أضِف وسم عميل Divine إلى الأحداث التي تنشرها حتى تتمكن تطبيقات Nostr الأخرى من إسنادها بشكل صحيح. بدونه، تحمل البلاغات التي ترسلها وزنًا أقل عند مراجعتها من مشرفينا. القوائم التي تحفظها بدونه لا تظهر في قسم استكشاف.';

  @override
  String get nostrSettingsMoveAccount => 'نقل حسابك';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'نزّل أرشيفك وانقل منشوراتك ومقاطع الفيديو الخاصة بك إلى مرحّل أو خادم وسائط آخر.';

  @override
  String get nostrSettingsRemoveKeys => 'إزالة المفاتيح من الجهاز';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'احذف مفتاحك الخاص من هذا الجهاز فقط. سيبقى محتواك على المحولات، لكنّك ستحتاج إلى نسخة nsec الاحتياطية للوصول إلى حسابك مرّة أخرى.';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'تعذّرت إزالة هذا الحساب من هذا الجهاز. حاول مرّة أخرى.';

  @override
  String get nostrSettingsDeleteAccount => 'حذف الحساب والبيانات';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'يرسل طلبات حذف لمحتواك ويسجّل خروجك من هذا الجهاز. قد تحتفظ المحوّلات والعملاء وفهارس البحث والأجهزة الأخرى المسجّلة الدخول بنسخ.';

  @override
  String get relayDiagnosticTitle => 'تشخيص المحول';

  @override
  String get relayDiagnosticRefreshTooltip => 'تحديث التشخيص';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return 'آخر تحديث: $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'حالة المحول';

  @override
  String get relayDiagnosticInitialized => 'تمت التهيئة';

  @override
  String get relayDiagnosticReady => 'جاهز';

  @override
  String get relayDiagnosticNotInitialized => 'غير مهيأ';

  @override
  String get relayDiagnosticDatabaseEvents => 'أحداث قاعدة البيانات';

  @override
  String get relayDiagnosticActiveSubscriptions => 'الاشتراكات النشطة';

  @override
  String get relayDiagnosticExternalRelays => 'المحولات الخارجية';

  @override
  String get relayDiagnosticConfigured => 'مُعدّات';

  @override
  String relayDiagnosticRelayCount(int count) {
    return '$count محول';
  }

  @override
  String get relayDiagnosticConnectedLabel => 'متصل';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => 'أحداث الفيديو';

  @override
  String get relayDiagnosticHomeFeed => 'التغذية الرئيسية';

  @override
  String relayDiagnosticVideosCount(int count) {
    return '$count فيديو';
  }

  @override
  String get relayDiagnosticDiscovery => 'اكتشاف';

  @override
  String get relayDiagnosticLoading => 'جاري التحميل';

  @override
  String get relayDiagnosticYes => 'نعم';

  @override
  String get relayDiagnosticNo => 'لا';

  @override
  String get relayDiagnosticTestDirectQuery => 'اختبار استعلام مباشر';

  @override
  String get relayDiagnosticNetworkConnectivity => 'اتصال الشبكة';

  @override
  String get relayDiagnosticRunNetworkTest => 'تشغيل اختبار الشبكة';

  @override
  String get relayDiagnosticBlossomServer => 'خادم Blossom';

  @override
  String get relayDiagnosticTestAllEndpoints => 'اختبار جميع نقاط النهاية';

  @override
  String get relayDiagnosticStatus => 'الحالة';

  @override
  String get relayDiagnosticUrl => 'الرابط';

  @override
  String get relayDiagnosticError => 'خطأ';

  @override
  String get relayDiagnosticFunnelCakeApi => 'FunnelCake API';

  @override
  String get relayDiagnosticBaseUrl => 'الرابط الأساسي';

  @override
  String get relayDiagnosticSummary => 'الملخص';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount على ما يرام (المتوسط $avgMs ملليثانية)';
  }

  @override
  String get relayDiagnosticRetestAll => 'إعادة اختبار الكل';

  @override
  String get relayDiagnosticRetrying => 'جاري إعادة المحاولة...';

  @override
  String get relayDiagnosticRetryConnection => 'إعادة محاولة الاتصال';

  @override
  String get relayDiagnosticTroubleshooting => 'استكشاف الأخطاء';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• حالة خضراء = متصل ويعمل\n• حالة حمراء = فشل الاتصال\n• إذا فشل اختبار الشبكة، تحقّق من اتصال الإنترنت\n• إذا كانت المحولات مُعدّة وليست متصلة، انقر على \"إعادة محاولة الاتصال\"\n• التقط صورة لهذه الشاشة للتصحيح';

  @override
  String get relayDiagnosticAllEndpointsHealthy =>
      'جميع نقاط نهاية REST سليمة!';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      'فشلت بعض نقاط نهاية REST - انظر التفاصيل أعلاه';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    return 'تم العثور على $count حدث فيديو في قاعدة البيانات';
  }

  @override
  String get relayDiagnosticQueryFailed =>
      'فشل الاستعلام. يرجى المحاولة مرّة أخرى.';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    return 'تم الاتصال بـ $count محول!';
  }

  @override
  String get relayDiagnosticFailedToConnect => 'فشل الاتصال بأي محول';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      'فشلت إعادة محاولة الاتصال. يرجى المحاولة مرّة أخرى.';

  @override
  String get relayDiagnosticConnectedAuthenticated => 'متصل ومُصادَق عليه';

  @override
  String get relayDiagnosticConnectedOnly => 'متصل';

  @override
  String get relayDiagnosticNotConnected => 'غير متصل';

  @override
  String get relayDiagnosticNoRelaysConfigured => 'لا توجد محولات مُعدّة';

  @override
  String get relayDiagnosticFailed => 'فشل';

  @override
  String get notificationSettingsTitle => 'الإشعارات';

  @override
  String get notificationSettingsResetTooltip => 'إعادة الضبط الافتراضي';

  @override
  String get notificationSettingsDelivery => 'طريقة التوصيل';

  @override
  String get notificationSettingsDeliveryInstant => 'فوري';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      'كل إشعار لحظة حدوثه';

  @override
  String get notificationSettingsDeliverySummarized => 'مُلخَّص';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      'تنبيهات أقل: نجمع الإعجابات وإعادات النشر ونبقى هادئين ليلًا';

  @override
  String get notificationSettingsTypes => 'أنواع الإشعارات';

  @override
  String get notificationSettingsLikes => 'الإعجابات';

  @override
  String get notificationSettingsLikesSubtitle => 'عندما يعجب أحدهم بفيديوهاتك';

  @override
  String get notificationSettingsComments => 'التعليقات';

  @override
  String get notificationSettingsCommentsSubtitle =>
      'عندما يعلّق أحدهم على فيديوهاتك';

  @override
  String get notificationSettingsFollows => 'المتابعون';

  @override
  String get notificationSettingsFollowsSubtitle => 'عندما يتابعك أحدهم';

  @override
  String get notificationSettingsMentions => 'الإشارات';

  @override
  String get notificationSettingsMentionsSubtitle => 'عندما تتم الإشارة إليك';

  @override
  String get notificationSettingsReposts => 'إعادات النشر';

  @override
  String get notificationSettingsRepostsSubtitle =>
      'عندما يعيد أحدهم نشر فيديوهاتك';

  @override
  String get notificationSettingsNewPosts => 'مقاطع جديدة';

  @override
  String get notificationSettingsNewPostsSubtitle => 'عندما ينشر شخص تتابعه';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle =>
      'إظهار نشاط المنشور الجديد على شاشة القفل';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      'المشاهدات والإعجابات والتعليقات خلال الساعة الأولى من منشورك';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'الأنشطة المباشرة متوقفة لتطبيق Divine في إعدادات iPhone';

  @override
  String get notificationSettingsActions => 'الإجراءات';

  @override
  String get notificationSettingsMarkAllAsRead => 'وسم الكل كمقروء';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle =>
      'وسم جميع الإشعارات كمقروءة';

  @override
  String get notificationSettingsAllMarkedAsRead =>
      'تم وسم جميع الإشعارات كمقروءة';

  @override
  String get notificationSettingsMarkAllAsReadFailed => 'تعذّر وسم الكل كمقروء';

  @override
  String get notificationSettingsResetToDefaults =>
      'تمت إعادة الإعدادات إلى الافتراضي';

  @override
  String get notificationSettingsAbout => 'عن الإشعارات';

  @override
  String get notificationSettingsAboutDescription =>
      'الإشعارات مدعومة ببروتوكول Nostr. التحديثات الفورية تعتمد على اتصالك بمحولات Nostr. قد تواجه بعض الإشعارات تأخيرًا.';

  @override
  String get safetySettingsShowDivineHostedOnly =>
      'عرض الفيديوهات المستضافة على Divine فقط';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      'إخفاء الفيديوهات المقدّمة من مصادر أخرى';

  @override
  String get safetySettingsModeration => 'الإشراف';

  @override
  String get safetySettingsBlockedUsers => 'المستخدمون المحظورون';

  @override
  String get safetySettingsAgeVerification => 'التحقق من العمر';

  @override
  String get safetySettingsAgeConfirmation =>
      'أؤكّد أنّي في الثامنة عشرة من عمري أو أكبر';

  @override
  String get safetySettingsAgeRequired => 'مطلوب لعرض المحتوى للبالغين';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'يفتح مرشّحات الكحول والتبغ والمخدّرات والألفاظ البذيئة والقمار. تُدار إعدادات محتوى NSFW على divine.video.';

  @override
  String get safetySettingsAgeLockedForMinor => 'مقفل لحسابك';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'لم يُؤكَّد حسابك بعد، لذا هذا الإعداد معلّق.';

  @override
  String get safetySettingsAgeCheckTryAgain => 'إعادة المحاولة';

  @override
  String get safetySettingsAgeCheckInProgress => 'جارٍ التحقق...';

  @override
  String get safetySettingsAgeCheckFailed =>
      'تعذّر التحقق من حسابك الآن. يُرجى المحاولة بعد قليل.';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle =>
      'خدمة الإشراف الرسمية (مُفعّلة افتراضيًا)';

  @override
  String get safetySettingsPeopleIFollow => 'الأشخاص الذين أتابعهم';

  @override
  String get safetySettingsPeopleIFollowSubtitle =>
      'اشترك في الوسوم من الأشخاص الذين تتابعهم';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler => 'إضافة واسم مخصّص';

  @override
  String get safetySettingsAddCustomLabelerHint => 'أدخل npub...';

  @override
  String get safetySettingsAddCustomLabelerListTitle => 'إضافة واسم مخصّص';

  @override
  String get safetySettingsRemoveLabeler => 'إزالة الواسم';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle => 'أدخل عنوان npub';

  @override
  String get safetySettingsNoBlockedUsers => 'لا يوجد مستخدمون محظورون';

  @override
  String get safetySettingsUnblock => 'إلغاء الحظر';

  @override
  String get safetySettingsUserUnblocked => 'تم إلغاء حظر المستخدم';

  @override
  String get safetySettingsCancel => 'إلغاء';

  @override
  String get safetySettingsAdd => 'إضافة';

  @override
  String get analyticsTitle => 'تحليلات الصانع';

  @override
  String get analyticsDiagnosticsTooltip => 'التشخيص';

  @override
  String get analyticsDiagnosticsSemanticLabel => 'تبديل التشخيص';

  @override
  String get analyticsRetry => 'إعادة المحاولة';

  @override
  String get analyticsUnableToLoad => 'تعذّر تحميل التحليلات.';

  @override
  String get analyticsServerUnavailable =>
      'تواجه تحليلات الصانع مشكلة في الخادم. يُرجى المحاولة مجددًا بعد قليل.';

  @override
  String get analyticsConnectionIssue =>
      'تعذّر الاتصال بتحليلات الصانع. يُرجى التحقق من الاتصال والمحاولة مجددًا.';

  @override
  String get analyticsSignInRequired => 'سجل الدخول لعرض تحليلات الصانع.';

  @override
  String get analyticsViewDataUnavailable =>
      'المشاهدات غير متاحة حاليًا من المحول لهذه المنشورات. مقاييس الإعجاب والتعليق وإعادة النشر لا تزال دقيقة.';

  @override
  String get analyticsViewDataTitle => 'بيانات المشاهدة';

  @override
  String get analyticsOlderVideosMissing =>
      'تُحتسب هنا أحدث فيديوهاتك فقط. لم يتم تحميل الفيديوهات الأقدم.';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return 'آخر تحديث $time • تستخدم الدرجات الإعجابات والتعليقات وإعادات النشر والمشاهدات/التكرارات من Funnelcake عند التوفر.';
  }

  @override
  String get analyticsVideos => 'الفيديوهات';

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
  String get analyticsViews => 'المشاهدات';

  @override
  String get analyticsUniqueViewers => 'المشاهدون الفريدون';

  @override
  String get analyticsInteractions => 'التفاعلات';

  @override
  String get analyticsEngagement => 'التفاعل';

  @override
  String get analyticsFollowers => 'المتابِعون';

  @override
  String get analyticsAvgPerPost => 'المتوسط/منشور';

  @override
  String get analyticsInteractionMix => 'مزيج التفاعلات';

  @override
  String get analyticsLikes => 'الإعجابات';

  @override
  String get analyticsComments => 'التعليقات';

  @override
  String get analyticsReposts => 'إعادات النشر';

  @override
  String get analyticsPerformanceHighlights => 'أبرز لحظات الأداء';

  @override
  String get analyticsMostViewed => 'الأكثر مشاهدة';

  @override
  String get analyticsMostDiscussed => 'الأكثر نقاشًا';

  @override
  String get analyticsMostReposted => 'الأكثر إعادة نشر';

  @override
  String get analyticsNoVideosYet => 'لا توجد فيديوهات بعد';

  @override
  String get analyticsViewDataUnavailableShort => 'بيانات المشاهدة غير متاحة';

  @override
  String analyticsViewsCount(int countValue, String count) {
    return '$count مشاهدة';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    return '$count تعليق';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '$count إعادة نشر';
  }

  @override
  String get analyticsTopContent => 'أفضل المحتوى';

  @override
  String get analyticsPublishPrompt => 'انشر بعض الفيديوهات لرؤية الترتيبات.';

  @override
  String get analyticsYourSounds => 'أصواتك';

  @override
  String get analyticsYourSoundsExplainer =>
      'عدد مقاطع الفيديو التي تستخدم كل صوت من أصواتك، منذ البداية. الأكثر استخدامًا أولًا.';

  @override
  String get analyticsYourSoundsEmpty =>
      'لا توجد أصوات بعد. يمكن رفع صوت أو إتاحة الصوت لإعادة الاستخدام، ثم متابعة مدى انتشاره.';

  @override
  String get analyticsEngagementRateExplainer =>
      'النسبة المئوية على الجانب الأيمن = معدل التفاعل (التفاعلات مقسومة على المشاهدات).';

  @override
  String get analyticsEngagementRateNoViews =>
      'معدل التفاعل يتطلب بيانات المشاهدة؛ ستظهر القيم باسم غير متوفر حتى تتوفر المشاهدات.';

  @override
  String get analyticsEngagementLabel => 'التفاعل';

  @override
  String get analyticsViewsUnavailable => 'المشاهدات غير متاحة';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '$count تفاعل';
  }

  @override
  String get analyticsPostAnalytics => 'تحليلات المنشور';

  @override
  String get analyticsOpenPost => 'فتح المنشور';

  @override
  String get analyticsStatsOnTheirWay => 'الإحصاءات في الطريق';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'لا مشاهدات بعد · منشور منذ $minutes دقيقة',
      many: 'لا مشاهدات بعد · منشور منذ $minutes دقيقة',
      few: 'لا مشاهدات بعد · منشور منذ $minutes دقائق',
      two: 'لا مشاهدات بعد · منشور منذ دقيقتين',
      one: 'لا مشاهدات بعد · منشور منذ دقيقة واحدة',
      zero: 'لا مشاهدات بعد · منشور منذ $minutes دقيقة',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats => 'تعذّر العثور على إحصاءات لهذا المنشور';

  @override
  String get analyticsViewPost => 'عرض المنشور';

  @override
  String get analyticsStopLiveActivity => 'إيقاف النشاط على شاشة القفل';

  @override
  String get analyticsRecentDailyInteractions => 'التفاعلات اليومية الأخيرة';

  @override
  String get analyticsNoActivityYet => 'لا يوجد نشاط في هذه الفترة بعد.';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'التفاعلات = الإعجابات + التعليقات + إعادات النشر حسب تاريخ المنشور.';

  @override
  String get analyticsDailyBarExplainer =>
      'طول الشريط نسبي لأعلى يوم في هذه النافذة.';

  @override
  String get analyticsAudienceSnapshot => 'لمحة عن الجمهور';

  @override
  String analyticsFollowersCount(String count) {
    return 'المتابِعون: $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return 'يتابِع: $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'ستظهر تفاصيل مصدر الجمهور والموقع الجغرافي والوقت عندما يضيف Funnelcake نقاط نهاية تحليلات الجمهور.';

  @override
  String get analyticsSocialCountsInfoLabel => 'حول عدد المتابعين';

  @override
  String get analyticsSocialCountsInfoTitle => 'حول عدد المتابعين';

  @override
  String get analyticsFollowerCountsBody =>
      'عدد المتابعين هو عدد الأشخاص الذين يتابعون حسابك على Divine.';

  @override
  String get analyticsSocialCountsLearnMore => 'معرفة المزيد';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return 'اعرف المزيد على $url';
  }

  @override
  String get analyticsRetention => 'الاحتفاظ';

  @override
  String get analyticsRetentionWithViews =>
      'ستظهر منحنى الاحتفاظ وتفاصيل وقت المشاهدة عندما تصل بيانات الاحتفاظ التفصيلية من Funnelcake.';

  @override
  String get analyticsRetentionWithoutViews =>
      'بيانات الاحتفاظ غير متاحة حتى تعود تحليلات المشاهدات ووقت المشاهدة من Funnelcake.';

  @override
  String get analyticsDiagnostics => 'التشخيص';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return 'إجمالي الفيديوهات: $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return 'بمشاهدات: $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return 'بدون مشاهدات: $count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return 'مجلوب (دفعة): $count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return 'مجلوب (/مشاهدات): $count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return 'المصادر: $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return 'المصادر التي تعذّر جلبها: $sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => 'استخدام بيانات وهمية';

  @override
  String get analyticsNa => 'غير متوفر';

  @override
  String get authCreateNewAccount => 'إنشاء حساب Divine جديد';

  @override
  String get authCreateNewAccountShort => 'إنشاء حساب جديد';

  @override
  String get authSignInDifferentAccount => 'تسجيل الدخول بحساب آخر';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'هذا المفتاح مرتبط بالفعل بحساب على Divine. يمكن استعادة الحساب بتسجيل الدخول باستخدام البريد الإلكتروني.';

  @override
  String get authUseAnotherAccount => 'استخدام حساب آخر';

  @override
  String authContinueAs(String displayName) {
    return 'المتابعة باسم $displayName';
  }

  @override
  String get authRecoveryDraftsOwner => 'مسوداتك ومقاطعك محفوظة لهذا الحساب';

  @override
  String get authRecoveryOtherAccountWarning =>
      'تسجيل الدخول هنا سيُخفي تلك المسودات والمقاطع';

  @override
  String get authWatchClassicsAsGuest => 'شاهد الكلاسيكيات كضيف';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => 'شروط الخدمة';

  @override
  String get authPrivacyPolicy => 'سياسة الخصوصية';

  @override
  String get authTermsAnd => '، و';

  @override
  String get authSafetyStandards => 'معايير الأمان';

  @override
  String get authAmberNotInstalled => 'تطبيق Amber غير مثبّت';

  @override
  String get authAmberConnectionFailed => 'فشل الاتصال بـ Amber';

  @override
  String get authPasswordResetSent =>
      'إذا كان هناك حساب بهذا البريد، فسيتم إرسال رابط إعادة تعيين كلمة المرور.';

  @override
  String get authSignInTitle => 'تسجيل الدخول';

  @override
  String get authEmailLabel => 'البريد الإلكتروني';

  @override
  String get authPasswordLabel => 'كلمة المرور';

  @override
  String get authConfirmPasswordLabel => 'تأكيد كلمة المرور';

  @override
  String get authEmailRequired => 'البريد الإلكتروني مطلوب';

  @override
  String get authEmailInvalid => 'أدخل بريدًا إلكترونيًا صالحًا';

  @override
  String get authPasswordRequired => 'كلمة المرور مطلوبة';

  @override
  String get authConfirmPasswordRequired => 'أكّد كلمة المرور';

  @override
  String get authPasswordsDoNotMatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get authForgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get authImportNostrKey => 'استيراد مفتاح Nostr';

  @override
  String get authConnectSignerApp => 'الاتصال بتطبيق توقيع';

  @override
  String get authSignInWithAmber => 'تسجيل الدخول بـ Amber';

  @override
  String get authSignInWithBrowserExtension => 'تسجيل الدخول بإضافة المتصفح';

  @override
  String get authNip07ConnectionFailed => 'تعذّر الاتصال بإضافة المتصفح.';

  @override
  String get authNip07ExtensionNotFound =>
      'لم يتم العثور على إضافة متصفح. ثبّت Alby أو nos2x أو أي إضافة متوافقة مع NIP-07.';

  @override
  String get authSignInOptionsTitle => 'خيارات تسجيل الدخول';

  @override
  String get authInfoEmailPasswordTitle => 'بريد إلكتروني وكلمة مرور';

  @override
  String get authInfoEmailPasswordDescription =>
      'سجّل الدخول بحساب Divine الخاص بك. إذا سجّلت ببريد وكلمة مرور، استخدمهما هنا.';

  @override
  String get authInfoImportNostrKeyDescription =>
      'لديك هوية Nostr بالفعل؟ استورد مفتاح nsec الخاص بك من تطبيق آخر.';

  @override
  String get authInfoSignerAppTitle => 'تطبيق توقيع';

  @override
  String get authInfoSignerAppDescription =>
      'اتصل باستخدام موقّع خارجي متوافق مع NIP-46 مثل nsecBunker لأمان مفاتيح أفضل.';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      'استخدم تطبيق توقيع Amber على أندرويد لإدارة مفاتيح Nostr الخاصة بك بأمان.';

  @override
  String get authInfoBrowserExtensionTitle => 'إضافة المتصفح';

  @override
  String get authInfoBrowserExtensionDescription =>
      'سجّل الدخول باستخدام إضافة متصفح NIP-07 مثل Alby أو nos2x. تبقى مفاتيحك داخل الإضافة — Divine لا يراها أبدًا.';

  @override
  String get authSignInErrorInvalidCredentials =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة. حاول مرة أخرى.';

  @override
  String get authSignInErrorEmailNotVerified =>
      'تحقق من بريدك الإلكتروني قبل تسجيل الدخول — راجع صندوق الوارد للحصول على الرابط.';

  @override
  String get authSignInErrorInvalidEmail =>
      'لا يبدو هذا عنوان بريد إلكتروني صالحًا.';

  @override
  String get authSignInErrorNetwork =>
      'تعذّر الوصول إلى الخادم. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get authSignInErrorGeneric => 'حدث خطأ ما. حاول مرة أخرى.';

  @override
  String get authContinueWithApple => 'المتابعة باستخدام Apple';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple =>
      'المتابعة باستخدام Google أو Apple';

  @override
  String get authContinueWithGoogle => 'المتابعة باستخدام Google';

  @override
  String get authContinueWithNostr => 'المتابعة باستخدام Nostr';

  @override
  String get authSocialSignInUnavailable =>
      'خيار تسجيل الدخول هذا غير متاح على هذا الجهاز.';

  @override
  String get authSocialMailboxCodeTitle => 'التحقق من البريد الإلكتروني';

  @override
  String get authSocialMailboxCodeBody =>
      'أرسلنا للتو رمزًا إلى بريدك الإلكتروني لتأكيد أن هذا العنوان يخصّك. يلزم إدخال الرمز لإكمال تسجيل الدخول. الرمز صالح لمدة 5 دقائق.';

  @override
  String get authSocialMailboxCodeLabel => 'الرمز';

  @override
  String get authSocialMailboxCodeSubmit => 'متابعة';

  @override
  String get authSocialMailboxCodeInvalid =>
      'هذا الرمز غير صحيح أو منتهي الصلاحية. يُرجى التحقق منه، أو الرجوع والبدء من جديد.';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'يوجد حساب Divine بهذا البريد الإلكتروني بالفعل. يُرجى تسجيل الدخول بالبريد الإلكتروني وكلمة المرور.';

  @override
  String get authSocialSignInEmailMissing =>
      'يلزم البريد الإلكتروني لإعداد الحساب. يُرجى مشاركته عند تسجيل الدخول، أو استخدام البريد الإلكتروني وكلمة المرور.';

  @override
  String get authSocialSignInEmailNotVerified =>
      'هذا البريد الإلكتروني غير مُتحقَّق منه بعد. يُرجى التحقق منه لدى Google أو Apple أولًا، ثم المحاولة مرة أخرى.';

  @override
  String get authSignInOptionsHintPrefix =>
      'لست متأكدًا كيف سجّلت الدخول آخر مرة؟ ';

  @override
  String get authSignInOptionsHintCta => 'عرض جميع خيارات تسجيل الدخول';

  @override
  String get authCreateAccountTitle => 'إنشاء حساب';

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
  String get authContinueWithEmail => 'المتابعة بالبريد الإلكتروني';

  @override
  String get authSkipConfirmTitle => 'حساب بلا نسخة احتياطية';

  @override
  String get authSkipConfirmRecommendEmail =>
      'قد يؤدي فقدان هذا الجهاز أو مسح بيانات التطبيق أو المتصفح إلى فقدان الوصول إلى الحساب نهائيًا.';

  @override
  String get authRecoveryReminder =>
      'يمكن إضافة بريد إلكتروني وكلمة مرور من الإعدادات ما دام الوصول إلى هذا الجهاز ممكنًا.';

  @override
  String get authAddEmailPassword => 'إضافة بريد وكلمة مرور';

  @override
  String get authUseThisDeviceOnly => 'استخدم هذا الجهاز فقط';

  @override
  String get authCompleteRegistration => 'أكمل تسجيلك';

  @override
  String get authVerifying => 'جاري التحقق...';

  @override
  String get authVerificationLinkSent => 'أرسلنا رابط تحقق إلى:';

  @override
  String get authClickVerificationLink =>
      'يرجى النقر على الرابط في بريدك الإلكتروني\nلإكمال التسجيل.';

  @override
  String get authPleaseWaitVerifying =>
      'يرجى الانتظار بينما نتحقّق من بريدك...';

  @override
  String get authWaitingForVerification => 'في انتظار التحقق';

  @override
  String get authOpenEmailApp => 'فتح تطبيق البريد';

  @override
  String get authVerificationPinPrompt =>
      'أو أدخل الرمز المكوّن من 6 أرقام من بريدك الإلكتروني';

  @override
  String get authVerificationPinFieldLabel => 'الرمز المكوّن من 6 أرقام';

  @override
  String get authVerificationPinSubmit => 'تحقّق من الرمز';

  @override
  String get authVerificationResendPrompt => 'لم يصلك؟';

  @override
  String get authVerificationResend => 'إعادة الإرسال';

  @override
  String authVerificationResendCooldown(String time) {
    return 'إعادة الإرسال بعد $time';
  }

  @override
  String get authVerificationResendFailed =>
      'تعذّر علينا إعادة إرسال البريد الإلكتروني. حاول مرّة أخرى.';

  @override
  String get authVerificationResendExpired =>
      'انتهت صلاحية هذا التسجيل. ابدأ من جديد للحصول على رمز جديد.';

  @override
  String get authVerificationResendUnavailable =>
      'إعادة الإرسال غير متاحة الآن. استخدم الرمز المكوّن من 6 أرقام من البريد الذي أرسلناه لك بالفعل.';

  @override
  String get authVerificationPollingStopped =>
      'توقفنا عن التحقق نيابةً عنك. أدخل الرمز المكوّن من 6 أرقام من بريدك لإكمال تسجيل الدخول.';

  @override
  String get authWelcomeToDivine => 'أهلاً بك في Divine!';

  @override
  String get authEmailVerified => 'تم التحقق من بريدك الإلكتروني.';

  @override
  String get authSigningYouIn => 'جاري تسجيل دخولك';

  @override
  String get authErrorTitle => 'عفوًا.';

  @override
  String get authVerificationFailed =>
      'فشلنا في التحقق من بريدك.\nحاول مرّة أخرى.';

  @override
  String get authStartOver => 'البدء من جديد';

  @override
  String get authEmailVerifiedLogin =>
      'تم التحقق من البريد! يرجى تسجيل الدخول للمتابعة.';

  @override
  String get authVerificationLinkExpired => 'رابط التحقق هذا لم يعد صالحًا.';

  @override
  String get authVerificationConnectionError =>
      'تعذّر التحقق من البريد. تحقّق من اتصالك وحاول مرّة أخرى.';

  @override
  String get authTryAgain => 'حاول مرّة أخرى';

  @override
  String get authContactSupport => 'اتصل بالدعم';

  @override
  String authCouldNotOpenEmail(String email) {
    return 'تعذّر فتح $email';
  }

  @override
  String get authGeneratingConnection => 'جاري إنشاء الاتصال...';

  @override
  String get authConnectedAuthenticating => 'تم الاتصال! جاري المصادقة...';

  @override
  String get authConnectionTimedOut => 'انتهت مهلة الاتصال';

  @override
  String get authApproveConnection =>
      'تأكد أنّك وافقت على الاتصال في تطبيق التوقيع الخاص بك.';

  @override
  String get authConnectionCancelled => 'تم إلغاء الاتصال';

  @override
  String get authConnectionCancelledMessage => 'تم إلغاء الاتصال.';

  @override
  String get authConnectionFailed => 'فشل الاتصال';

  @override
  String get authUnknownError => 'حدث خطأ غير معروف.';

  @override
  String get authNostrConnectStartFailed =>
      'تعذّر الوصول إلى تطبيق التوقيع. تحقّق من اتصالك وحاول مرّة أخرى.';

  @override
  String get authNostrConnectInvalidSession =>
      'لم يعد رابط الاتصال هذا صالحًا. أنشئ رابطًا جديدًا.';

  @override
  String get authNostrConnectSetupFailed =>
      'اقتربنا — لكن لم نتمكّن من إتمام تسجيل دخولك. حاول مرّة أخرى.';

  @override
  String get authUrlCopied => 'تم نسخ الرابط إلى الحافظة';

  @override
  String get authConnectToDivine => 'الاتصال بـ Divine';

  @override
  String get authPasteBunkerUrl => 'الصق رابط bunker://';

  @override
  String get authBunkerUrlHint => 'رابط bunker://';

  @override
  String get authInvalidBunkerUrl =>
      'رابط bunker غير صالح. يجب أن يبدأ بـ bunker://';

  @override
  String get authScanSignerApp => 'امسح بتطبيق التوقيع الخاص بك\nللاتصال.';

  @override
  String authWaitingForConnection(int seconds) {
    return 'في انتظار الاتصال... $seconds ث';
  }

  @override
  String get authCopyUrl => 'نسخ الرابط';

  @override
  String get authShare => 'مشاركة';

  @override
  String get authAddBunker => 'إضافة bunker';

  @override
  String get authCompatibleSignerApps => 'تطبيقات توقيع متوافقة';

  @override
  String get authFailedToConnect => 'فشل الاتصال';

  @override
  String get authResetPasswordTitle => 'إعادة تعيين كلمة المرور';

  @override
  String get authResetPasswordSubtitle =>
      'يرجى إدخال كلمة المرور الجديدة. يجب ألّا تقل عن 8 أحرف.';

  @override
  String get authNewPasswordLabel => 'كلمة المرور الجديدة';

  @override
  String get authConfirmNewPasswordLabel => 'تأكيد كلمة المرور الجديدة';

  @override
  String get authPasswordTooShort => 'يجب ألّا تقل كلمة المرور عن 8 أحرف';

  @override
  String get authPasswordTooWeak =>
      'من السهل جدًا تخمين كلمة المرور هذه. يجب ألّا تقل عن 8 أحرف وألّا تكون شائعة.';

  @override
  String get authPasswordResetSuccess =>
      'تمت إعادة تعيين كلمة المرور بنجاح. يرجى تسجيل الدخول.';

  @override
  String get authPasswordResetFailed => 'فشل إعادة تعيين كلمة المرور';

  @override
  String get authUnexpectedError => 'حدث خطأ غير متوقّع. حاول مرّة أخرى.';

  @override
  String get authUpdatePassword => 'تحديث كلمة المرور';

  @override
  String get authSecureAccountTitle => 'حساب آمن';

  @override
  String get authUnableToAccessKeys =>
      'تعذّر الوصول إلى مفاتيحك. حاول مرّة أخرى.';

  @override
  String get authRegistrationFailed => 'فشل التسجيل';

  @override
  String get authRegistrationComplete =>
      'تم التسجيل. يرجى تفقّد بريدك الإلكتروني.';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail => 'فشل إرسال بريد إعادة التعيين.';

  @override
  String get authSending => 'جاري الإرسال...';

  @override
  String get authSignInButton => 'تسجيل الدخول';

  @override
  String get authVerificationErrorTimeout =>
      'انتهت مهلة التحقق. حاول التسجيل مرّة أخرى.';

  @override
  String get authVerificationErrorMissingCode =>
      'فشل التحقق — رمز التفويض مفقود.';

  @override
  String get authVerificationErrorPollFailed => 'فشل التحقق. حاول مرّة أخرى.';

  @override
  String get authVerificationErrorNetworkExchange =>
      'خطأ في الشبكة أثناء تسجيل الدخول. حاول مرّة أخرى.';

  @override
  String get authVerificationErrorOAuthExchange =>
      'فشل التحقق. حاول التسجيل مرّة أخرى.';

  @override
  String get authVerificationErrorSignInFailed =>
      'فشل تسجيل الدخول. حاول تسجيل الدخول يدويًا.';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'هذا البريد الإلكتروني مسجل بالفعل. سجّل الدخول بدلًا من ذلك.';

  @override
  String get authVerificationErrorPinInvalid =>
      'هذا الرمز غير مطابق. تحقّق منه مجددًا وحاول مرّة أخرى.';

  @override
  String get authVerificationErrorPinExpired =>
      'انتهت صلاحية هذا الرمز. اضغط «إعادة الإرسال» للحصول على رمز جديد.';

  @override
  String get authVerificationErrorPinLocked =>
      'محاولات كثيرة جدًا. اضغط «إعادة الإرسال» للحصول على رمز جديد.';

  @override
  String get authVerificationErrorPinFailed =>
      'تعذّر علينا التحقق من هذا الرمز. يرجى المحاولة مرّة أخرى.';

  @override
  String get authVerificationErrorPinUnavailable =>
      'إدخال الرمز غير متاح حاليًا. اضغط على الرابط في بريدك الإلكتروني، أو أعد الإرسال للحصول على رمز جديد.';

  @override
  String get shareSheetSave => 'حفظ';

  @override
  String get shareSheetRemoveFromSaved => 'إزالة المحفوظ';

  @override
  String get shareSheetSaveToGallery => 'حفظ في المعرض';

  @override
  String get shareSheetSaveWithWatermark => 'حفظ مع العلامة المائية';

  @override
  String get dmVideoUnavailable => 'تعذّر فتح هذا الفيديو';

  @override
  String get dmVideoSent => 'تم إرسال الفيديو';

  @override
  String get dmVideoSendFailed => 'تعذّر إرسال الفيديو';

  @override
  String get dmVideoSendConnectionLost =>
      'انقطع الاتصال أثناء الإرسال. يُرجى المحاولة مرة أخرى.';

  @override
  String get dmDraftSendConnectionLost =>
      'انقطع الاتصال أثناء إرسال المسودة. يُرجى المحاولة مرة أخرى.';

  @override
  String get dmVideoSendServerError =>
      'واجه خادمنا مشكلة. يُرجى المحاولة بعد قليل.';

  @override
  String get dmDraftSendServerError =>
      'واجه خادمنا مشكلة أثناء إرسال المسودة. يُرجى المحاولة بعد قليل.';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'هذا الفيديو كبير جدًا للإرسال. اختر فيديو أصغر من $maxMegabytes ميغابايت';
  }

  @override
  String get dmAttachClipFromLibrary => 'مقطع من مكتبتك';

  @override
  String get dmAttachVideoFromGallery => 'فيديو من معرض الصور';

  @override
  String get dmAttachDraftFromLibrary => 'مسودة من مكتبتك';

  @override
  String get dmDraftPickerTitle => 'أضف مسودة';

  @override
  String get dmComposerShowEmoji => 'عرض الرموز التعبيرية';

  @override
  String get dmComposerShowKeyboard => 'عرض لوحة المفاتيح';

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
  String get dmAttachRecordVideo => 'سجّل فيديو';

  @override
  String get dmComposerAttachmentVideo => 'فيديو';

  @override
  String get dmComposerAttachmentDraft => 'مسودة';

  @override
  String get dmAttachSticker => 'أضف ملصقًا';

  @override
  String get dmSticker => 'ملصق';

  @override
  String dmStickerLabel(String name) {
    return 'ملصق: $name';
  }

  @override
  String get dmShareNoticeTitle => 'يمكنهم استخدام ما ترسله';

  @override
  String get dmClipBadge => 'مقطع';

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
  String get dmClipChecking => 'جارٍ التحقق من أن هذا المقطع صُوّر على Divine…';

  @override
  String get dmClipNotVerified =>
      'تعذّر التأكد من أن هذا المقطع صُوّر بكاميرا Divine، لذا لم تتم إضافته إلى مقاطعك.';

  @override
  String get dmClipCheckUnavailable =>
      'تعذّر التحقق من هذا المقطع الآن. يُرجى المحاولة بعد قليل.';

  @override
  String get dmPendingVideoWaiting => 'في الانتظار…';

  @override
  String get dmPendingVideoPreparing => 'جارٍ التجهيز…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'جارٍ الرفع $percent';
  }

  @override
  String get dmPendingVideoSending => 'جارٍ الإرسال…';

  @override
  String get dmPendingVideoRemove => 'إزالة';

  @override
  String dmPendingVideoSemantics(String percent) {
    return 'جارٍ إرسال الفيديو، $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics => 'تعذّر إرسال الفيديو';

  @override
  String get dmClipNotVerifiedWarning =>
      'تعذّر التأكد من أن هذا المقطع صُوّر بكاميرا Divine، لذا لن يتمكنوا من إضافته إلى مقاطعهم.';

  @override
  String get dmClipSendAnyway => 'أرسِل على أي حال';

  @override
  String get dmClipNotVerifiedOutcome =>
      'تعذّر التحقق من أحد المقاطع. افتح المحادثة لإرساله على أي حال.';

  @override
  String get dmPendingClipNotVerifiedSemantics => 'لم يُرسَل المقطع بعد';

  @override
  String get dmAttachReuseNotice =>
      'يمكنهم إضافة ما ترسله إلى مقاطعهم ونشره، مع الإشارة إليك.';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'تم إرسال $sent من $total مقطع. لم يُرسل الباقي.',
      many: 'تم إرسال $sent من $total مقطعًا. لم يُرسل الباقي.',
      few: 'تم إرسال $sent من $total مقاطع. لم يُرسل الباقي.',
      two: 'تم إرسال $sent من $total مقطعين. لم يُرسل الباقي.',
      one: 'تم إرسال $sent من $total مقطع. لم يُرسل الباقي.',
      zero: 'تم إرسال $sent من $total مقطع. لم يُرسل الباقي.',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => 'حفظ الفيديو';

  @override
  String get shareSheetAddToClips => 'إضافة إلى المقاطع';

  @override
  String get shareSheetNameClipTitle => 'سمِّ هذا المقطع';

  @override
  String get shareSheetNameClipSubtitle =>
      'اختر اسمًا يسهل عليك تمييزه في مكتبتك.';

  @override
  String get shareSheetClipTitleLabel => 'عنوان المقطع';

  @override
  String get shareSheetSaveClip => 'حفظ المقطع';

  @override
  String shareSheetSavedClipToClips(String title) {
    return 'تم حفظ \"$title\" في المقاطع';
  }

  @override
  String get shareSheetUntitledClip => 'مقطع بدون عنوان';

  @override
  String get shareSheetAddToClipsFailed => 'تعذّرت الإضافة إلى المقاطع';

  @override
  String get remixBlockedByCreator => 'لا يسمح صانع المحتوى هذا بإعادة المزج.';

  @override
  String get remixConsentCheckFailed =>
      'تعذّر التحقق مما إذا كان يمكن إعادة مزج هذا الفيديو. يُرجى إعادة المحاولة.';

  @override
  String get remixStartFailed => 'تعذّر بدء إعادة المزج. يُرجى إعادة المحاولة.';

  @override
  String get remixNoCameraProofTitle => 'إثبات الكاميرا مفقود';

  @override
  String get remixNoCameraProofBody =>
      'لم نعثر على إثبات C2PA بأن هذا الفيديو صُوّر بكاميرا Divine. بدون هذا الإثبات لا يمكن إعادة مزجه أو إضافته إلى مقاطعك.';

  @override
  String get libraryClipNoCameraProof =>
      'لم نعثر على إثبات C2PA بأن هذا المقطع صُوّر بكاميرا Divine. بدون هذا الإثبات لا يمكن استخدامه. سيبقى المقطع في مكتبتك.';

  @override
  String get libraryClipsNoCameraProof =>
      'لم نعثر على إثبات C2PA بأن بعض هذه المقاطع صُوّرت بكاميرا Divine، لذا أزلناها من التحديد. ستبقى المقاطع في مكتبتك.';

  @override
  String get remixSettingSaveFailed =>
      'تعذّر تحديث إعداد إعادة المزج. يُرجى المحاولة مجددًا.';

  @override
  String get remixSettingAllowTitle => 'السماح للآخرين بإعادة مزج فيديوهاتي';

  @override
  String get remixSettingAllowSubtitle =>
      'يمكن للآخرين استخدام فيديوهاتك كمقاطع في منشوراتهم.';

  @override
  String videoMetadataClipCreditRow(String name) {
    return 'يستخدم مقطعًا من $name';
  }

  @override
  String get metadataRemixAction => 'إعادة مزج';

  @override
  String get remixWebAppNudge => 'تتم إعادة المزج في تطبيق Divine.';

  @override
  String get remixWebGetTheApp => 'تنزيل التطبيق';

  @override
  String get metadataRemixesLabel => 'إعادات المزج';

  @override
  String get metadataReportRemix => 'الإبلاغ عن إعادة المزج هذه';

  @override
  String get shareSheetAddToList => 'إضافة إلى قائمة';

  @override
  String get shareSheetCopy => 'نسخ';

  @override
  String get shareSheetShareVia => 'مشاركة عبر';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'JSON الحدث';

  @override
  String get shareSheetEventId => 'معرّف الحدث';

  @override
  String get shareSheetMoreActions => 'إجراءات إضافية';

  @override
  String get shareSheetCrosspost => 'نشر متقاطع';

  @override
  String get crosspostSheetTitle => 'النشر المتقاطع لهذا الفيديو';

  @override
  String get crosspostSheetSubtitle =>
      'أرسله إلى منصّاتك المرتبطة. قد يستغرق النشر بضع دقائق.';

  @override
  String get crosspostStarted => 'جارٍ النشر على المنصات الأخرى في الخلفية.';

  @override
  String get crosspostSubmit => 'نشر متقاطع';

  @override
  String get crosspostStatusQueued => 'في الانتظار';

  @override
  String get crosspostStatusUploading => 'جارٍ الرفع';

  @override
  String get crosspostStatusProcessing => 'جارٍ المعالجة';

  @override
  String get crosspostStatusPosted => 'تم النشر';

  @override
  String get crosspostStatusFailed => 'فشل';

  @override
  String get crosspostStatusSkipped => 'تم التخطّي';

  @override
  String get crosspostStatusNeedsReauth => 'يتطلّب إعادة الربط';

  @override
  String get crosspostViewPost => 'عرض المنشور';

  @override
  String crosspostReconnectPrompt(String platform) {
    return 'أعد ربط $platform في إعدادات النشر المتقاطع لمواصلة النشر.';
  }

  @override
  String get crosspostReconnect => 'إعادة الربط';

  @override
  String get crosspostErrorNotOwner =>
      'النشر المتقاطع متاح فقط لفيديوهاتك الخاصة.';

  @override
  String get crosspostErrorNotEligible =>
      'هذا الفيديو غير مؤهّل للنشر المتقاطع.';

  @override
  String get crosspostErrorNotConnected => 'تلك المنصّة غير مرتبطة.';

  @override
  String get crosspostErrorUnauthorized => 'أعد ربط حسابك، ثم حاول مرّة أخرى.';

  @override
  String get crosspostErrorNetwork =>
      'تعذّر الوصول إلى خدمة النشر المتقاطع. حاول مرّة أخرى بعد قليل.';

  @override
  String get crosspostFailedGeneric => 'فشل النشر المتقاطع.';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform: $reason';
  }

  @override
  String get crosspostStillWorking =>
      'ما زال العمل جاريًا. يمكنك إغلاق هذا — سيستمر النشر في الخلفية.';

  @override
  String get crosspostDone => 'تم';

  @override
  String get watermarkDownloadSavedToCameraRoll => 'تم الحفظ في ألبوم الكاميرا';

  @override
  String get watermarkDownloadShare => 'مشاركة';

  @override
  String get watermarkDownloadDone => 'تم';

  @override
  String get watermarkDownloadPhotosAccessNeeded => 'مطلوب الوصول إلى الصور';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      'لحفظ الفيديوهات، اسمح بالوصول إلى الصور في الإعدادات.';

  @override
  String get watermarkDownloadOpenSettings => 'فتح الإعدادات';

  @override
  String get watermarkDownloadNotNow => 'ليس الآن';

  @override
  String get watermarkDownloadFailed => 'فشل التنزيل';

  @override
  String get watermarkDownloadDismiss => 'تجاهل';

  @override
  String get watermarkDownloadStageDownloading => 'جاري تنزيل الفيديو';

  @override
  String get watermarkDownloadStageWatermarking => 'إضافة العلامة المائية';

  @override
  String get watermarkDownloadStageSaving => 'جاري الحفظ في ألبوم الكاميرا';

  @override
  String get watermarkDownloadStageDownloadingDesc =>
      'جاري جلب الفيديو من الشبكة...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'جاري تطبيق علامة Divine المائية...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'جاري حفظ الفيديو في ألبوم الكاميرا...';

  @override
  String get instagramStoryShareOpening => 'جاري فتح Instagram';

  @override
  String get instagramStoryShareFailed => 'تعذّرت المشاركة على Instagram';

  @override
  String get shareMenuBookmarks => 'الإشارات المرجعية';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    return '$count مجموعة متابعة متاحة';
  }

  @override
  String get peopleListsAddToList => 'أضف إلى القائمة';

  @override
  String get peopleListsEmptyTitle => 'لا توجد قوائم بعد';

  @override
  String get peopleListsEmptySubtitle => 'أنشئ قائمة لبدء تجميع الأشخاص.';

  @override
  String get peopleListsNewListTitle => 'قائمة جديدة';

  @override
  String get peopleListsRouteTitle => 'قائمة الأشخاص';

  @override
  String get peopleListsListNameLabel => 'اسم القائمة';

  @override
  String get peopleListsListNameHint => 'أصدقاء مقربون';

  @override
  String get peopleListsCreateButton => 'إنشاء';

  @override
  String get peopleListsAddPeopleTitle => 'إضافة أشخاص';

  @override
  String get peopleListsAddPeopleTooltip => 'إضافة أشخاص';

  @override
  String get peopleListsAddPeopleSemanticLabel => 'أضف أشخاصًا إلى القائمة';

  @override
  String get peopleListsListNotFoundTitle => 'القائمة غير موجودة';

  @override
  String get peopleListsListNotFoundSubtitle =>
      'القائمة غير موجودة. ربما تم حذفها.';

  @override
  String get peopleListsListDeletedSubtitle => 'ربما تم حذف هذه القائمة.';

  @override
  String get peopleListsNoPeopleTitle => 'لا يوجد أشخاص في هذه القائمة';

  @override
  String get peopleListsNoPeopleSubtitle => 'أضف بعض الأشخاص للبدء';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'لا توجد مقاطع فيديو بعد';

  @override
  String get peopleListsNoVideosSubtitle =>
      'ستظهر هنا مقاطع الفيديو من أعضاء القائمة';

  @override
  String get peopleListsFailedToLoadVideos => 'فشل تحميل مقاطع الفيديو';

  @override
  String get peopleListsVideoNotAvailable => 'الفيديو غير متاح';

  @override
  String get peopleListsErrorLoadingVideos => 'خطأ في تحميل مقاطع الفيديو';

  @override
  String get peopleListsNoPeopleToAdd => 'لا يوجد أشخاص متاحون للإضافة.';

  @override
  String peopleListsAddToListName(String name) {
    return 'أضف إلى $name';
  }

  @override
  String get peopleListsAddPeopleError =>
      'تعذر تحميل الأشخاص. يرجى المحاولة مجددًا.';

  @override
  String get peopleListsAddPeopleRetry => 'حاول مجددًا';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'في $count قوائم',
      many: 'في $count قائمة',
      few: 'في $count قوائم',
      two: 'في قائمتين',
      one: 'في قائمة واحدة',
      zero: 'في صفر قوائم',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return 'هل تريد إزالة $name؟';
  }

  @override
  String get peopleListsRemoveConfirmBody =>
      'سيتم إزالته/إزالتها من هذه القائمة.';

  @override
  String get peopleListsRemove => 'إزالة';

  @override
  String peopleListsRemovedFromList(String name) {
    return 'تمت إزالة $name من القائمة';
  }

  @override
  String get peopleListsUndo => 'تراجع';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return 'ملف $name الشخصي. اضغط مطولًا للإزالة.';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return 'عرض ملف $name الشخصي';
  }

  @override
  String get shareMenuEditVideo => 'تعديل الفيديو';

  @override
  String get shareMenuDeleteVideo => 'حذف الفيديو';

  @override
  String shareMenuVideoCount(int count) {
    return '$count فيديو';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'سيؤدي هذا إلى حذف هذا الفيديو نهائيًا من Divine. قد يظل يظهر في عملاء Nostr تابعين لجهات خارجية يستخدمون مرحّلات أخرى.';

  @override
  String get shareMenuCancel => 'إلغاء';

  @override
  String get shareMenuDelete => 'حذف';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      'الحذف غير جاهز بعد. حاول مرة أخرى بعد لحظة.';

  @override
  String get shareMenuDeleteFailedNotOwner =>
      'يمكنك حذف مقاطع الفيديو الخاصة بك فقط.';

  @override
  String get shareMenuDeleteFailedNotAuthenticated =>
      'سجّل الدخول مرة أخرى، ثم حاول الحذف.';

  @override
  String get shareMenuDeleteFailedCouldNotSign =>
      'لم نتمكن من توقيع طلب الحذف. حاول مرة أخرى.';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'لم يقبل الريلاي طلب الحذف هذا. حاول مرة أخرى بعد قليل.';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'تعذّر الوصول إلى الريلاي. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      'تم الحذف. لم تؤكّد كل المرحّلات، لذا قد يظل ظاهرًا في تطبيقات أخرى.';

  @override
  String get shareMenuDeleteFailedGeneric =>
      'تعذّر حذف هذا الفيديو. حاول مرة أخرى.';

  @override
  String get shareMenuUpdate => 'تحديث';

  @override
  String get shareMenuChangeCover => 'تغيير الغلاف';

  @override
  String get shareMenuVideoUpdated => 'تم تحديث الفيديو بنجاح';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لم يتم إرسال $count دعوات متعاونين.',
      one: 'لم يتم إرسال دعوة متعاون واحدة.',
    );
    return 'تم تحديث الفيديو، لكن $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated =>
      'سجّل الدخول من جديد ثم حاول مرّة أخرى.';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      'هذا الفيديو ليس له مصدر قابل للتشغيل، لذا لا يمكن تعديله.';

  @override
  String get videoUpdateErrorCouldNotSign =>
      'تعذّر توقيع التحديث. حاول مرّة أخرى.';

  @override
  String get videoUpdateErrorPublishRejected =>
      'لم يقبل الريلاي التحديث. حاول مرّة أخرى بعد قليل.';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'تغيّر هذا الفيديو على جهاز آخر وأصبح فيه عدد كبير جدًا من الوسوم أو المتعاونين. يُرجى فتحه مجددًا وحذف بعضها.';

  @override
  String get videoUpdateErrorGeneric =>
      'تعذّر تحديث هذا الفيديو. حاول مرّة أخرى.';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => 'حذف الفيديو؟';

  @override
  String get shareMenuDeleteCleanupInProgress => 'جارٍ إزالة الفيديو…';

  @override
  String get shareMenuDeleteCleanupConfirmed => 'تم حذف الفيديو.';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      'تم حذف الفيديو. قد يستغرق اختفاؤه من كل مكان بعض الوقت.';

  @override
  String get shareMenuDeleteCleanupFailed =>
      'تم حذف الفيديو. قد تظل بعض النسخ متاحة.';

  @override
  String get authSessionExpired => 'انتهت جلستك. يرجى تسجيل الدخول مرّة أخرى.';

  @override
  String get authAccountRestoreFailed =>
      'تعذّر علينا إلغاء قفل ذلك الحساب على هذا الجهاز. يرجى تسجيل الدخول مرّة أخرى.';

  @override
  String get authSignInFailed => 'فشل تسجيل الدخول. حاول مرّة أخرى.';

  @override
  String get webAuthNotSupportedSecureMode =>
      'مصادقة الويب غير مدعومة في الوضع الآمن. يرجى استخدام تطبيق الجوال لإدارة المفاتيح بأمان.';

  @override
  String get webAuthEnterBunkerUri => 'يرجى إدخال رابط bunker';

  @override
  String get webAuthConnectTitle => 'الاتصال بـ Divine';

  @override
  String get webAuthChooseMethod => 'اختر طريقة مصادقة Nostr المفضّلة لديك';

  @override
  String get webAuthBrowserExtension => 'إضافة المتصفح';

  @override
  String get webAuthRecommended => 'موصى به';

  @override
  String get webAuthNsecBunker => 'nsec bunker';

  @override
  String get webAuthConnectRemoteSigner => 'الاتصال بموقّع خارجي';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'لصق من الحافظة';

  @override
  String get webAuthConnectToBunker => 'الاتصال بـ Bunker';

  @override
  String get webAuthNewToNostr => 'جديد على Nostr؟';

  @override
  String get webAuthNostrHelp =>
      'ثبّت إضافة متصفح مثل Alby أو nos2x لتجربة أسهل، أو استخدم nsec bunker للتوقيع الخارجي الآمن.';

  @override
  String get soundsTitle => 'الأصوات';

  @override
  String get soundsSearchHint => 'البحث عن أصوات...';

  @override
  String get soundsSearchResults => 'نتائج البحث';

  @override
  String get soundsNoSoundsFound => 'لم يُعثر على أصوات';

  @override
  String get soundsNoSoundsFoundDescription => 'جرِّب كلمة بحث مختلفة';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عُثر على $count صوت',
      many: 'عُثر على $count صوتًا',
      few: 'عُثر على $count أصوات',
      two: 'عُثر على صوتين',
      one: 'عُثر على صوت واحد',
      zero: 'لم يُعثر على أصوات',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'حُفظ في الأصوات';

  @override
  String get soundsAlreadySavedToLibrary => 'موجود بالفعل في الأصوات';

  @override
  String get soundsSavedEmptyTitle => 'لا توجد أصوات محفوظة بعد';

  @override
  String get soundsSavedEmptyDescription =>
      'لإبقاء صوت هنا، افتح صوت الفيديو ثم اضغط على حفظ.';

  @override
  String get soundsAddSound => 'إضافة صوت';

  @override
  String get soundsAddSoundHint => 'استيراد ملف أو تسجيل صوت';

  @override
  String get soundsAddSharePublicly => 'مشاركة علنية';

  @override
  String get soundsAddPromptDescription =>
      'يمكن اختيار ملف صوتي أو تسجيل صوت، ثم إبقاؤه خاصًا في «أصواتي» أو مشاركته ليستخدمه أي شخص على Divine.';

  @override
  String get soundsRecordAction => 'تسجيل صوت';

  @override
  String get soundsRecordAgainAction => 'إعادة التسجيل';

  @override
  String soundsRecordingTitle(String dateTime) {
    return 'تسجيل $dateTime';
  }

  @override
  String get soundsRecordPermissionBody =>
      'يلزم السماح بالوصول إلى الميكروفون لتسجيل صوت.';

  @override
  String get soundsRecordFailed => 'تعذّر التسجيل. يُرجى المحاولة مرة أخرى.';

  @override
  String get soundsShareTitleRequiredHint =>
      'يلزم إعطاء الصوت عنوانًا لمشاركته.';

  @override
  String get soundsShareCoverLabel => 'الغلاف';

  @override
  String get soundsShareCoverDescription =>
      'اختياري. يراه الناس بجانب صوتك عندما يختارون صوتًا.';

  @override
  String get soundsShareCoverAdd => 'إضافة غلاف';

  @override
  String get soundsShareCoverReplace => 'استبدال';

  @override
  String get soundsShareCoverRemove => 'إزالة الغلاف';

  @override
  String get soundsShareCoverSheetTitle => 'غلاف الصوت';

  @override
  String get soundsImportUnsupportedFormat =>
      'نوع الملف هذا غير مدعوم. جرّب MP3 أو M4A أو AAC أو WAV أو FLAC.';

  @override
  String get soundsImportUnreadable => 'تعذّرت قراءة هذا الملف الصوتي.';

  @override
  String get soundsAddSilent =>
      'لا يُسمع أي شيء في هذا الصوت، لذا لا يمكن إضافته.';

  @override
  String get soundsImportAccountChanged =>
      'تم تبديل الحساب، لذا لم تتم إضافة هذا الصوت.';

  @override
  String get soundsRemoveSavedSound => 'إزالة الصوت';

  @override
  String get savedSoundSaveAction => 'حفظ';

  @override
  String get savedSoundPausePreviewAction => 'إيقاف المعاينة مؤقتًا';

  @override
  String get savedSoundResumePreviewAction => 'استئناف المعاينة';

  @override
  String get savedSoundDetailsSheetTitle => 'تفاصيل الصوت';

  @override
  String get savedSoundRemoveConfirmTitle => 'هل تريد إزالة هذا الصوت؟';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'سيختفي من مكتبتك، لكن يمكنك حفظه مرة أخرى من أي فيديو يستخدمه.';

  @override
  String get soundsRemovedFromLibrary => 'أُزيل من الأصوات';

  @override
  String get soundsSaveFailed => 'تعذّر حفظ هذا الصوت. حاول مرة أخرى.';

  @override
  String get soundsRemoveFailed => 'تعذّرت إزالة هذا الصوت. حاول مرة أخرى.';

  @override
  String get soundSyncStatusFailed => 'تعذّرت مزامنة أصواتك. سنحاول مرة أخرى.';

  @override
  String get soundSyncStatusLocked =>
      'تعذّر فتح مكتبتك المتزامنة على هذا الجهاز.';

  @override
  String get profileTitle => 'الملف الشخصي';

  @override
  String get profileMoreOptions => 'خيارات أخرى';

  @override
  String profileBlockedUser(String name) {
    return 'تم حظر $name';
  }

  @override
  String profileUnblockedUser(String name) {
    return 'تم إلغاء حظر $name';
  }

  @override
  String profileUnfollowedUser(String name) {
    return 'تم إلغاء متابعة $name';
  }

  @override
  String get profileVideosLoadFailedTitle => 'تعذّر تحميل فيديوهاتك';

  @override
  String get profileVideosLoadFailedOtherTitle => 'تعذّر تحميل الفيديوهات';

  @override
  String get profileVideosLoadFailedSubtitle =>
      'يرجى التحقق من اتصالك والمحاولة مرّة أخرى.';

  @override
  String get profileVideosLoadFailedRetry => 'إعادة المحاولة';

  @override
  String get profileFeedLoadMoreError =>
      'تعذّر تحميل المزيد من الفيديوهات. اسحب للتحديث.';

  @override
  String get notificationsTabAll => 'الكل';

  @override
  String get notificationsTabLikes => 'الإعجابات';

  @override
  String get notificationsTabComments => 'التعليقات';

  @override
  String get notificationsTabFollows => 'المتابعات';

  @override
  String get notificationsTabReposts => 'إعادة النشر';

  @override
  String get notificationsFailedToLoad => 'تعذر تحميل الإشعارات';

  @override
  String get notificationsRetry => 'إعادة المحاولة';

  @override
  String get notificationsRefreshError => 'تعذّر التحديث — يتم عرض ما هو متاح';

  @override
  String get notificationsUnreadPrefix => 'إشعار غير مقروء';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count إشعار غير مقروء',
      many: '$count إشعارًا غير مقروء',
      few: '$count إشعارات غير مقروءة',
      two: 'إشعاران غير مقروءين',
      one: 'إشعار واحد غير مقروء',
      zero: 'لا إشعارات غير مقروءة',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return 'عرض ملف $displayName';
  }

  @override
  String get notificationsViewProfilesSemanticLabel => 'عرض الملفات الشخصية';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return 'صورة مصغرة لفيديو $title';
  }

  @override
  String get notificationsVideoThumbnail => 'صورة مصغرة للفيديو';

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
  String get notificationsVideoUnavailable => 'الفيديو غير متاح';

  @override
  String get feedFailedToLoadVideos => 'تعذر تحميل مقاطع الفيديو';

  @override
  String get feedRetry => 'إعادة المحاولة';

  @override
  String get feedNoFollowedUsers =>
      'لا يوجد مستخدمون متابَعون.\nتابِع شخصًا ما لترى مقاطع الفيديو هنا.';

  @override
  String get feedModeForYou => 'لك';

  @override
  String get feedModeNew => 'جديد';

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
  String get feedModeFollowing => 'المتابَعون';

  @override
  String get feedModeClassics => 'الكلاسيكيات';

  @override
  String feedModeSemanticLabel(String label) {
    return 'وضع الموجز: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return 'صانع الفيديو: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => 'صورة رمز صانع المحتوى';

  @override
  String get userAvatarLabel => 'الصورة الرمزية';

  @override
  String userAvatarNamedLabel(String name) {
    return 'صورة $name الرمزية';
  }

  @override
  String get feedFilteredTitle => 'لم يتبقَّ أي فيديو لعرضه';

  @override
  String get feedHiddenCamera =>
      'تسمح إعداداتك بعرض الفيديوهات التي تأكّدنا من تصويرها بكاميرا فقط. لم نتمكّن من تأكيد ذلك لهذه الفيديوهات.';

  @override
  String get feedHiddenHost =>
      'تسمح إعداداتك بعرض الفيديوهات المستضافة على Divine فقط. هذه الفيديوهات مستضافة في مكان آخر.';

  @override
  String get feedHiddenShape =>
      'تسمح إعداداتك بعرض الفيديوهات المربّعة فقط. هذه الفيديوهات لها شكل مختلف.';

  @override
  String get feedHiddenLabels => 'أخفت فلاتر المحتوى والأمان فيديوهات هنا.';

  @override
  String get feedHiddenBlocked => 'أخفت إعدادات الحظر أو الكتم فيديوهات هنا.';

  @override
  String get feedHiddenUnavailable =>
      'لم تعد هذه الفيديوهات متاحة أو يتعذّر تشغيلها على هذا الجهاز. يمكن تجربة خلاصة أخرى.';

  @override
  String get feedReviewSettings => 'مراجعة الإعدادات';

  @override
  String get feedForYouEmpty =>
      'خلاصة لك فارغة.\nاستكشف المقاطع واتبع صناع المحتوى لتخصيصها.';

  @override
  String get feedFollowingNothingNew =>
      'لا جديد من المتابَعين.\nيمكن اكتشاف المزيد من صناع المحتوى المفضّلين ومتابعتهم.';

  @override
  String get feedFollowingAllSeen =>
      'لا جديد لمشاهدته.\nتمت مشاهدة كل الفيديوهات من المتابَعين.';

  @override
  String get feedFollowingShowSeen => 'إعادة المشاهدة';

  @override
  String get feedLatestEmpty => 'لا توجد مقاطع جديدة بعد.\nعد لاحقًا.';

  @override
  String get feedClassicEmpty => 'لا توجد كلاسيكيات بعد.\nعد لاحقًا.';

  @override
  String get feedExploreVideos => 'استكشاف مقاطع الفيديو';

  @override
  String get feedLoadingMore => 'جارٍ تحميل المزيد من الفيديوهات…';

  @override
  String get feedRefreshed => 'تم تحديث الخلاصة';

  @override
  String get uploadUploadingVideo => 'جارٍ رفع الفيديو';

  @override
  String get postPublishConfirmationTitle => 'تم النشر في ملفك الشخصي';

  @override
  String get postPublishConfirmationView => 'عرض';

  @override
  String get postPublishConfirmationShare => 'مشاركة';

  @override
  String get postPublishConfirmationThumbnailLabel =>
      'صورة مصغرة للفيديو الذي نشرته للتو';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return 'إرسال هذا التكرار إلى $platforms أيضًا؟';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return 'النشر مرة واحدة يعني الظهور على $platform أيضًا.';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return 'في الطريق إلى $platforms تلقائيًا.';
  }

  @override
  String get userSearchNoResults => 'لم يُعثر على مستخدمين';

  @override
  String get userPickerFilterByNameHint => 'التصفية بالاسم...';

  @override
  String get userPickerSearchByNameHint => 'البحث بالاسم...';

  @override
  String get userPickerClearSearchSemantics => 'مسح البحث';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return 'تمت إضافة $name بالفعل';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return 'اختيار $name';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return 'إزالة $name';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'فريقك موجود في مكان ما';

  @override
  String get userPickerEmptyFollowListBody =>
      'تابع الأشخاص الذين تنسجم معهم. وعندما يتابعونك بدورهم، يمكنكم التعاون معًا.';

  @override
  String get userPickerGoBack => 'العودة';

  @override
  String get userPickerTypeNameToSearch => 'اكتب اسمًا للبحث';

  @override
  String get userPickerUnavailable =>
      'البحث عن المستخدمين غير متاح حاليًا. حاول مرة أخرى لاحقًا.';

  @override
  String get userPickerSearchFailedTryAgain => 'فشل البحث. حاول مرة أخرى.';

  @override
  String get forgotPasswordTitle => 'إعادة تعيين كلمة المرور';

  @override
  String get forgotPasswordDescription =>
      'أدخل بريدك الإلكتروني وسنُرسل إليك رابطًا لإعادة تعيين كلمة المرور.';

  @override
  String get forgotPasswordEmailLabel => 'البريد الإلكتروني';

  @override
  String get forgotPasswordCancel => 'إلغاء';

  @override
  String get forgotPasswordSendLink => 'إرسال رابط إعادة التعيين';

  @override
  String get ageVerificationContentWarning => 'تحذير محتوى';

  @override
  String get ageVerificationTitle => 'التحقق من العمر';

  @override
  String get ageVerificationAdultDescription =>
      'تم وسم هذا المحتوى باعتباره قد يحتوي على مواد للبالغين. يجب أن يكون عمرك 18 عامًا أو أكثر لمشاهدته.';

  @override
  String get ageVerificationCreationDescription =>
      'لاستخدام الكاميرا وإنشاء محتوى، يجب أن يكون عمرك 16 عامًا على الأقل.';

  @override
  String get ageVerificationAdultQuestion => 'هل عمرك 18 عامًا أو أكثر؟';

  @override
  String get ageVerificationCreationQuestion => 'هل عمرك 16 عامًا أو أكثر؟';

  @override
  String get ageVerificationNo => 'لا';

  @override
  String get ageVerificationYes => 'نعم';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navExplore => 'استكشاف';

  @override
  String get navInbox => 'الوارد';

  @override
  String get navProfile => 'الملف الشخصي';

  @override
  String get navProfileLongPressHint => 'الإبلاغ عن خطأ';

  @override
  String get navMyProfile => 'ملفي الشخصي';

  @override
  String get navNotifications => 'الإشعارات';

  @override
  String get navOpenCamera => 'فتح الكاميرا';

  @override
  String get navExploreClassics => 'الكلاسيكيات';

  @override
  String get navExploreTrending => 'الرائجة';

  @override
  String get navExploreForYou => 'مُقترَح لك';

  @override
  String get navExploreLists => 'القوائم';

  @override
  String get routeErrorTitle => 'خطأ';

  @override
  String get routeInvalidHashtag => 'وسم غير صالح';

  @override
  String get routeInvalidConversationId => 'مُعرِّف محادثة غير صالح';

  @override
  String get routeInvalidRequestId => 'مُعرِّف طلب غير صالح';

  @override
  String get routeInvalidListId => 'مُعرِّف قائمة غير صالح';

  @override
  String get routeInvalidUserId => 'مُعرِّف مستخدم غير صالح';

  @override
  String get routeInvalidVideoId => 'مُعرِّف فيديو غير صالح';

  @override
  String get routeInvalidSoundId => 'مُعرِّف صوت غير صالح';

  @override
  String get routeInvalidQuestion => 'رابط سؤال غير صالح';

  @override
  String get routeInvalidCategory => 'فئة غير صالحة';

  @override
  String get routeNoVideosToDisplay => 'لا توجد مقاطع فيديو لعرضها';

  @override
  String get routeGoHome => 'الذهاب إلى الرئيسية';

  @override
  String get routeInvalidProfileId => 'مُعرِّف ملف شخصي غير صالح';

  @override
  String get routeUnknownPath => 'هذه الصفحة غير متوفرة في التطبيق.';

  @override
  String get routeDefaultListName => 'قائمة';

  @override
  String get supportTitle => 'مركز الدعم';

  @override
  String get supportContactSupport => 'التواصل مع الدعم';

  @override
  String get supportAppealEmailSubject => 'اعتراض على قرار بشأن الحساب';

  @override
  String get supportAppealEmailBody =>
      'أرجو مراجعة القرار المتعلق بحسابي.\n\nاسم المستخدم (اختياري)\n\nما حدث';

  @override
  String get supportContactSupportSubtitle =>
      'ابدأ محادثة أو اطّلع على الرسائل السابقة';

  @override
  String get supportReportBug => 'الإبلاغ عن خطأ';

  @override
  String get supportReportBugSubtitle => 'مشاكل تقنية في التطبيق';

  @override
  String get supportRequestFeature => 'طلب ميزة';

  @override
  String get supportRequestFeatureSubtitle => 'اقتراح تحسين أو ميزة جديدة';

  @override
  String get supportSaveLogs => 'حفظ السجلات';

  @override
  String get supportSaveLogsSubtitle => 'تصدير السجلات إلى ملف للإرسال يدويًا';

  @override
  String get supportClearLogs => 'مسح السجلات';

  @override
  String get supportClearLogsSubtitle => 'مسح السجلات الملتقطة والبدء من جديد';

  @override
  String get supportClearLogsConfirmTitle => 'مسح السجلات الملتقطة؟';

  @override
  String get supportClearLogsConfirmButton => 'مسح';

  @override
  String get supportLogsCleared => 'تم مسح السجلات';

  @override
  String get supportFaq => 'الأسئلة الشائعة';

  @override
  String get supportFaqSubtitle => 'الأسئلة والأجوبة الشائعة';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle =>
      'مساعدة الآباء والمراهقين على بناء عادات صحية على الإنترنت';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle => 'كيف نتعامل مع الحسابات حسب العمر';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle => 'تعرَّف على التحقق والأصالة';

  @override
  String get supportLoginRequired => 'سجِّل الدخول للتواصل مع الدعم';

  @override
  String get supportExportingLogs => 'جارٍ تصدير السجلات...';

  @override
  String get supportExportLogsFailed => 'تعذر تصدير السجلات';

  @override
  String get supportNoLogsToExport =>
      'لا توجد سجلات بعد — يبدأ تسجيلها من جديد عند كل تشغيل للتطبيق. يُرجى تكرار الخطوات التي أدّت إلى المشكلة، ثم العودة دون إعادة تشغيل التطبيق.';

  @override
  String get supportExportLogsUnconfirmed =>
      'تم تسليم السجلات للتطبيق. يُرجى التحقق من التطبيق الذي تمت مشاركتها معه.';

  @override
  String supportLogsSavedTo(String path) {
    return 'حُفظت السجلات في $path';
  }

  @override
  String get supportRevealLogsAction => 'إظهار في المجلد';

  @override
  String get supportCouldNotOpenMessages => 'تعذر فتح رسائل الدعم';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return 'تعذر فتح $pageName';
  }

  @override
  String get reportWhyReporting => 'لماذا تُبلِّغ عن هذا المحتوى؟';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'ستتصرف Divine بشأن بلاغات المحتوى خلال 24 ساعة بإزالة المحتوى وإخراج المستخدم الذي قدَّم المحتوى المخالف.';

  @override
  String get reportPrivateNotice =>
      'يُرسَل هذا البلاغ بشكل خاص إلى فريق الإشراف في Divine، ولا يُنشر علنًا.';

  @override
  String get reportIncludeMessageTitle => 'تضمين هذه الرسالة';

  @override
  String get reportIncludeMessageDescription =>
      'سيطّلع عليها فريق الإشراف في Divine. تبقى خاصة ولا تُنشر علنًا.';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'هذه الرسالة طويلة جدًا ولا يمكن تضمينها. يرجى إلغاء تحديد «$optionTitle» ثم المحاولة مرة أخرى.';
  }

  @override
  String get reportDetailsTooLong =>
      'التفاصيل طويلة جدًا ولا يمكن إرسالها. يرجى اختصارها ثم المحاولة مرة أخرى.';

  @override
  String get reportBlockUser => 'حظر هذا المستخدم';

  @override
  String get reportCancel => 'إلغاء';

  @override
  String get reportSubmit => 'إبلاغ';

  @override
  String get reportSelectReason => 'يُرجى اختيار سبب للإبلاغ عن هذا المحتوى';

  @override
  String get reportOtherRequiresDetails => 'يرجى وصف المشكلة عند اختيار «أخرى»';

  @override
  String get reportDetailsRequired => 'يرجى وصف المشكلة';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      'نص فقط — لا يمكن إرفاق الصور أو ملفات GIF هنا.';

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
  String get reportReasonSpam => 'محتوى غير مرغوب فيه أو مزعج';

  @override
  String get reportReasonSpamSubtitle => 'محتوى غير مرغوب فيه أو متكرر';

  @override
  String get reportReasonImpersonation => 'انتحال الهوية';

  @override
  String get reportReasonImpersonationSubtitle => 'التظاهر بأنه شخص آخر';

  @override
  String get reportReasonHarassment => 'تحرُّش أو تنمُّر أو تهديدات';

  @override
  String get reportReasonHarassmentSubtitle =>
      'ردود أو إشارات ضارة وغير مرغوب فيها';

  @override
  String get reportReasonViolence => 'محتوى عنيف أو متطرف';

  @override
  String get reportReasonViolenceSubtitle => 'محتوى عنيف أو متطرف أو ضار';

  @override
  String get reportReasonSexualContent => 'محتوى جنسي أو للبالغين';

  @override
  String get reportReasonSexualContentSubtitle => 'عُري أو محتوى إباحي أو صريح';

  @override
  String get reportReasonCopyright => 'انتهاك حقوق الملكية';

  @override
  String get reportReasonCopyrightSubtitle =>
      'استخدام غير مصرح به للملكية الفكرية';

  @override
  String get reportReasonFalseInfo => 'معلومات كاذبة';

  @override
  String get reportReasonFalseInfoSubtitle => 'ادعاءات مضللة أو كاذبة';

  @override
  String get reportReasonChildSafety => 'انتهاك سلامة الأطفال';

  @override
  String get reportReasonChildSafetySubtitle =>
      'مخاوف عامة بشأن سلامة القُصَّر';

  @override
  String get reportReasonCsam => 'الاعتداء الجنسي على الأطفال';

  @override
  String get reportReasonCsamSubtitle =>
      'محتوى يصوّر الاعتداء الجنسي على القاصرين';

  @override
  String get reportReasonUnderageUser => 'يبدو أن المستخدم دون 16 عامًا';

  @override
  String get reportReasonUnderageUserSubtitle =>
      'يبدو أن صاحب الحساب دون السن القانونية';

  @override
  String get reportReasonAiGenerated => 'محتوى مُولَّد بالذكاء الاصطناعي';

  @override
  String get reportReasonAiGeneratedSubtitle =>
      'محتوى يُشتبه أنه من إنشاء الذكاء الاصطناعي';

  @override
  String get reportReasonOther => 'انتهاك آخر للسياسة';

  @override
  String get reportReasonOtherSubtitle => 'انتهاكات غير مدرجة أعلاه';

  @override
  String get reportFailed =>
      'تعذر الإبلاغ عن المحتوى. يرجى المحاولة مرّة أخرى.';

  @override
  String get reportReceivedTitle => 'تم حفظ البلاغ';

  @override
  String get reportReceivedThankYou =>
      'شكرًا لمساعدتك في الحفاظ على سلامة Divine.';

  @override
  String get reportReceivedReviewNotice =>
      'سنرسله تلقائيًا عندما تتصل بالإنترنت. سيُراجع فريقنا بلاغك ويتخذ الإجراء المناسب. قد تتلقى تحديثات عبر رسالة مباشرة.';

  @override
  String get reportContactModeration => 'راسل فريق الإشراف';

  @override
  String get reportLearnMoreAt => 'اعرف المزيد على';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => 'إغلاق';

  @override
  String listVideoCount(int count) {
    return '$count مقاطع فيديو';
  }

  @override
  String listByAuthor(String name) {
    return 'بقلم $name';
  }

  @override
  String get listDone => 'تم';

  @override
  String get listErrorLoading => 'تعذر تحميل القوائم';

  @override
  String get listCreateNewList => 'إنشاء قائمة جديدة';

  @override
  String get listTypeSheetTitle => 'قائمة جديدة';

  @override
  String get listTypeVideoList => 'قائمة فيديوهات';

  @override
  String get listTypePeopleList => 'قائمة أشخاص';

  @override
  String get listNewPeopleList => 'قائمة أشخاص جديدة';

  @override
  String get listNameLabel => 'اسم القائمة';

  @override
  String get listDescriptionLabel => 'الوصف (اختياري)';

  @override
  String get listPrivateListSubtitle =>
      'تبقى مقاطع الفيديو خاصة. يبقى الاسم والوصف والوسوم والغلاف ظاهرين.';

  @override
  String get listVisibilityPublic => 'عامة';

  @override
  String get listVisibilityPrivate => 'خاصة';

  @override
  String get profileListsEmpty =>
      'لا توجد قوائم بعد. أنشئ واحدة للمقاطع التي تريد جمعها معًا.';

  @override
  String get seriesCoverLabel => 'الغلاف';

  @override
  String get seriesCoverPickerTitle => 'اختيار غلاف';

  @override
  String get seriesEditInfoAction => 'تعديل معلومات السلسلة';

  @override
  String get seriesNameLabel => 'اسم السلسلة';

  @override
  String get seriesMakePublicSubtitle => 'السماح للآخرين برؤية هذه السلسلة';

  @override
  String get seriesSaveVideoAction => 'حفظ كفيديو واحد';

  @override
  String get seriesSaveVideoBody => 'كل الحلقات متتالية في فيديو واحد.';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return 'الحلقات المتاحة الآن: $available من $total. لن تظهر البقية في الفيديو.';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'جارٍ تنزيل الحلقات: $done من $total';
  }

  @override
  String get seriesSaveVideoJoining => 'جارٍ دمج الحلقات';

  @override
  String get seriesSaveVideoKeepOpen =>
      'يُرجى إبقاء Divine مفتوحًا حتى الانتهاء.';

  @override
  String get seriesSaveVideoDownloadFailed =>
      'تعذّر تنزيل كل الحلقات. يُرجى التحقق من الاتصال ثم إعادة المحاولة.';

  @override
  String get seriesSaveVideoFailed =>
      'تعذّر حفظ السلسلة كفيديو واحد. يُرجى إعادة المحاولة.';

  @override
  String get seriesEditVideoAction => 'التعديل قبل الحفظ';

  @override
  String get seriesEditVideoPreparing => 'جارٍ تجهيز الحلقات';

  @override
  String get seriesEditVideoFailed =>
      'تعذّر فتح السلسلة في المحرّر. يُرجى إعادة المحاولة.';

  @override
  String get seriesDeleteAction => 'حذف السلسلة';

  @override
  String get seriesDeleteConfirmTitle => 'حذف السلسلة؟';

  @override
  String get seriesDeleteConfirmBody =>
      'هذا يزيل السلسلة من المحوّلات. لن تُحذف الفيديوهات الموجودة فيها.';

  @override
  String get seriesDeleteFailed => 'تعذّر حذف السلسلة';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      'عند الحفظ، ستتم إزالة الغلاف الذي اخترته. لا يرى قائمة الحلقات سواك. يبقى الاسم والوصف والوسوم ظاهرة.';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      'عند الحفظ، ستتم إزالة الغلاف الذي اخترته. سيتم تشفير قائمة الحلقات بحيث لا يراها سواك. يبقى الاسم والوصف والوسوم ظاهرة، وقد تبقى النسخ التي شاركتها سابقًا.';

  @override
  String get seriesEditTitle => 'تعديل السلسلة';

  @override
  String get listEditTitle => 'تعديل القائمة';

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
  String get listShareButton => 'مشاركة';

  @override
  String get listManageButton => 'إدارة';

  @override
  String get peopleListsManagePeopleButton => 'إدارة الأشخاص';

  @override
  String get listShareFailed => 'تعذّرت مشاركة هذه القائمة. حاول مرة أخرى.';

  @override
  String get listSave => 'حفظ';

  @override
  String get listContinue => 'متابعة';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed => 'تعذّر تحديث هذه القائمة. حاول مرة أخرى.';

  @override
  String get listMakePrivateTitle => 'هل تريد جعل هذه القائمة خاصة؟';

  @override
  String get listMakePrivateWarning =>
      'سيتم تشفير مقاطع الفيديو بحيث لا يراها سواك. يبقى الاسم والوصف والوسوم والغلاف ظاهرين، وقد تبقى النسخ التي شاركتها سابقًا.';

  @override
  String get listMakePublicTitle => 'هل تريد جعل هذه القائمة عامة؟';

  @override
  String get listMakePublicWarning =>
      'يمكن لأي شخص لديه الرابط رؤية هذه القائمة ومقاطعها.';

  @override
  String listShareSubject(String name) {
    return '$name على Divine';
  }

  @override
  String get listCreate => 'إنشاء';

  @override
  String get listCreateFailed => 'تعذر إنشاء القائمة';

  @override
  String get keyManagementTitle => 'مفاتيح Nostr';

  @override
  String get keyManagementWhatAreKeys => 'ما هي مفاتيح Nostr؟';

  @override
  String get keyManagementExplanation =>
      'هويتك في Nostr عبارة عن زوج مفاتيح مُشفَّرة:\n\n• مفتاحك العام (npub) بمثابة اسم المستخدم - شاركه بحرية\n• مفتاحك الخاص (nsec) بمثابة كلمة المرور - احتفظ به سريًا!\n\nيُتيح لك nsec الوصول إلى حسابك على أي تطبيق Nostr.';

  @override
  String get keyManagementImportTitle => 'استيراد مفتاح موجود';

  @override
  String get keyManagementImportSubtitle =>
      'هل لديك حساب Nostr بالفعل؟ الصق مفتاحك الخاص (nsec) للوصول إليه هنا.';

  @override
  String get keyManagementImportButton => 'استيراد المفتاح';

  @override
  String get keyManagementImportWarning => 'سيحل هذا محل مفتاحك الحالي!';

  @override
  String get keyManagementBackupTitle => 'النسخ الاحتياطي لمفتاحك';

  @override
  String get keyManagementBackupSubtitle =>
      'احفظ مفتاحك الخاص (nsec) لاستخدام حسابك في تطبيقات Nostr أخرى.';

  @override
  String get keyManagementCopyNsec => 'نسخ مفتاحي الخاص (nsec)';

  @override
  String get keyManagementNeverShare => 'لا تُشارك nsec مع أي شخص أبدًا!';

  @override
  String get keyManagementKeycastRemoteSigning =>
      'مفتاحك محفوظ في خدمة تسجيل الدخول الخاصة بـ Divine، وليس على هذا الجهاز. أكِّد كلمة المرور وسنجلبه لك.';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      'مفتاحك محفوظ في خدمة تسجيل الدخول الخاصة بـ Divine. أدخل كلمة مرور حسابك وسنجلبه لك.';

  @override
  String get keyManagementKeycastCopyKey => 'نسخ المفتاح';

  @override
  String get keyManagementKeycastCopyBlocked =>
      'جهازك منع النسخ، لذلك لم يصل مفتاحك إلى الحافظة.';

  @override
  String get keyManagementKeycastWrongPassword =>
      'كلمة المرور غير مطابقة. حاول مرة أخرى.';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      'محاولات كثيرة جدًا. أغلق هذا وابدأ من جديد.';

  @override
  String get keyManagementKeycastRateLimited =>
      'طلبات كثيرة جدًا للمفتاح. انتظر بضع دقائق ثم حاول مرة أخرى.';

  @override
  String get keyManagementKeycastSignInAgain =>
      'انتهت صلاحية جلستك. سجّل الدخول مرة أخرى لنسخ مفتاحك.';

  @override
  String get keyManagementKeycastEmailUnverified =>
      'أكِّد عنوان بريدك الإلكتروني قبل نسخ المفتاح.';

  @override
  String get keyManagementKeycastDenied =>
      'تدير Divine مفاتيح هذا الحساب، لذا لا يمكن نسخها هنا.';

  @override
  String get keyManagementKeycastNoKey => 'لا يوجد مفتاح مسجّل لهذا الحساب.';

  @override
  String get keyManagementKeycastGenericFailure =>
      'تعذّر الوصول إلى خدمة تسجيل الدخول. حاول مرّة أخرى.';

  @override
  String get keyManagementRestrictedTitle => 'مفاتيحك يديرها Divine';

  @override
  String get keyManagementRestrictedBody =>
      'للحفاظ على أمان حسابك، النسخ الاحتياطي للمفتاح واستيراد مفتاح آخر غير متاحين هنا.';

  @override
  String get keyManagementPasteKey => 'يُرجى لصق مفتاحك الخاص';

  @override
  String get keyManagementInvalidFormat =>
      'تنسيق مفتاح غير صالح. يجب أن يبدأ بـ \"nsec1\"';

  @override
  String get keyManagementConfirmImportTitle => 'استيراد هذا المفتاح؟';

  @override
  String get keyManagementConfirmImportBody =>
      'سيحل هذا محل هويتك الحالية بالهوية المستوردة.\n\nسيُفقد مفتاحك الحالي ما لم تقم بعمل نسخة احتياطية منه أولًا.';

  @override
  String get keyManagementImportConfirm => 'استيراد';

  @override
  String get keyManagementImportSuccess => 'تم استيراد المفتاح بنجاح!';

  @override
  String get keyManagementImportFailed =>
      'تعذر استيراد المفتاح. يرجى المحاولة مرّة أخرى.';

  @override
  String get keyManagementExportSuccess =>
      'تم نسخ المفتاح الخاص إلى الحافظة!\n\nاحفظه في مكان آمن.';

  @override
  String get keyManagementExportFailed =>
      'تعذر تصدير المفتاح. يرجى المحاولة مرّة أخرى.';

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
  String get keyManagementYourPublicKeyLabel => 'مفتاحك العام (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => 'نسخ المفتاح العام';

  @override
  String get keyManagementPublicKeyCopied => 'تم نسخ المفتاح العام';

  @override
  String get saveOriginalSavedToCameraRoll => 'تم الحفظ في ألبوم الكاميرا';

  @override
  String get saveOriginalShare => 'مشاركة';

  @override
  String get saveOriginalDone => 'تم';

  @override
  String get saveOriginalPhotosAccessNeeded => 'مطلوب الوصول إلى الصور';

  @override
  String get saveOriginalPhotosAccessMessage =>
      'لحفظ مقاطع الفيديو، اسمح بالوصول إلى الصور في الإعدادات.';

  @override
  String get saveOriginalOpenSettings => 'فتح الإعدادات';

  @override
  String get saveOriginalNotNow => 'ليس الآن';

  @override
  String get saveOriginalDownloadFailed => 'فشل التنزيل';

  @override
  String get saveOriginalDismiss => 'إخفاء';

  @override
  String get saveOriginalDownloadingVideo => 'جارٍ تنزيل الفيديو';

  @override
  String get saveOriginalSavingToCameraRoll => 'جارٍ الحفظ في ألبوم الكاميرا';

  @override
  String get saveOriginalFetchingVideo => 'جارٍ جلب الفيديو من الشبكة...';

  @override
  String get saveOriginalSavingVideo =>
      'جارٍ حفظ الفيديو الأصلي في ألبوم الكاميرا...';

  @override
  String get soundTitle => 'الصوت';

  @override
  String get soundOriginalSound => 'الصوت الأصلي';

  @override
  String get soundSourceVideo => 'فيديو المصدر';

  @override
  String get soundNoVideosYet => 'لا توجد مقاطع فيديو بعد';

  @override
  String get soundBeFirstToUse => 'كُن أول من يستخدم هذا الصوت!';

  @override
  String get soundFailedToLoadVideos => 'تعذر تحميل مقاطع الفيديو';

  @override
  String get soundRetry => 'إعادة المحاولة';

  @override
  String get soundVideosUnavailable => 'مقاطع الفيديو غير متاحة';

  @override
  String get soundCouldNotLoadDetails => 'تعذر تحميل تفاصيل الفيديو';

  @override
  String get soundPreview => 'معاينة';

  @override
  String get soundStop => 'إيقاف';

  @override
  String get soundUseSound => 'استخدام الصوت';

  @override
  String get soundNoVideoCount => 'لا توجد مقاطع فيديو بعد';

  @override
  String get soundOneVideo => 'فيديو واحد';

  @override
  String soundVideoCount(int count) {
    return '$count مقاطع فيديو';
  }

  @override
  String get soundUnableToPreview => 'تعذر معاينة الصوت - لا يوجد صوت متاح';

  @override
  String get soundPreviewFailed =>
      'تعذر تشغيل المعاينة. يرجى المحاولة مرّة أخرى.';

  @override
  String get soundViewSource => 'عرض المصدر';

  @override
  String get soundCreditEdited => 'مُعدَّل';

  @override
  String get soundCloseTooltip => 'إغلاق';

  @override
  String get legalTitle => 'قانوني';

  @override
  String get legalTermsOfService => 'شروط الخدمة';

  @override
  String get legalTermsOfServiceSubtitle => 'شروط وأحكام الاستخدام';

  @override
  String get legalPrivacyPolicy => 'سياسة الخصوصية';

  @override
  String get legalPrivacyPolicySubtitle => 'كيف نتعامل مع بياناتك';

  @override
  String get legalSafetyStandards => 'معايير السلامة';

  @override
  String get legalSafetyStandardsSubtitle => 'إرشادات المجتمع والسلامة';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => 'سياسة حقوق النشر والإزالة';

  @override
  String get legalOpenSourceLicenses => 'تراخيص المصدر المفتوح';

  @override
  String get legalOpenSourceLicensesSubtitle => 'نسب حقوق حزم الطرف الثالث';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return 'تعذر فتح $pageName';
  }

  @override
  String get categoryAction => 'أكشن';

  @override
  String get categoryAdventure => 'مغامرة';

  @override
  String get categoryAnimals => 'حيوانات';

  @override
  String get categoryAnimation => 'رسوم متحركة';

  @override
  String get categoryArchitecture => 'هندسة معمارية';

  @override
  String get categoryArt => 'فن';

  @override
  String get categoryAutomotive => 'سيارات';

  @override
  String get categoryAwardShow => 'حفل جوائز';

  @override
  String get categoryAwards => 'جوائز';

  @override
  String get categoryBaseball => 'بيسبول';

  @override
  String get categoryBasketball => 'كرة السلة';

  @override
  String get categoryBeauty => 'جمال';

  @override
  String get categoryBeverage => 'مشروبات';

  @override
  String get categoryCars => 'سيارات';

  @override
  String get categoryCelebration => 'احتفال';

  @override
  String get categoryCelebrities => 'مشاهير';

  @override
  String get categoryCelebrity => 'مشهور';

  @override
  String get categoryCityscape => 'مناظر المدينة';

  @override
  String get categoryComedy => 'كوميديا';

  @override
  String get categoryConcert => 'حفلة موسيقية';

  @override
  String get categoryCooking => 'طبخ';

  @override
  String get categoryCostume => 'أزياء';

  @override
  String get categoryCrafts => 'حرف يدوية';

  @override
  String get categoryCrime => 'جريمة';

  @override
  String get categoryCulture => 'ثقافة';

  @override
  String get categoryDance => 'رقص';

  @override
  String get categoryDiy => 'اصنعها بنفسك';

  @override
  String get categoryDrama => 'دراما';

  @override
  String get categoryEducation => 'تعليم';

  @override
  String get categoryEmotional => 'عاطفي';

  @override
  String get categoryEmotions => 'مشاعر';

  @override
  String get categoryEntertainment => 'ترفيه';

  @override
  String get categoryEvent => 'حدث';

  @override
  String get categoryFamily => 'عائلة';

  @override
  String get categoryFans => 'معجبون';

  @override
  String get categoryFantasy => 'خيال';

  @override
  String get categoryFashion => 'أزياء';

  @override
  String get categoryFestival => 'مهرجان';

  @override
  String get categoryFilm => 'فيلم';

  @override
  String get categoryFitness => 'لياقة';

  @override
  String get categoryFood => 'طعام';

  @override
  String get categoryFootball => 'كرة قدم';

  @override
  String get categoryFurniture => 'أثاث';

  @override
  String get categoryGaming => 'ألعاب';

  @override
  String get categoryGolf => 'غولف';

  @override
  String get categoryGrooming => 'العناية الشخصية';

  @override
  String get categoryGuitar => 'غيتار';

  @override
  String get categoryHalloween => 'هالوين';

  @override
  String get categoryHealth => 'صحة';

  @override
  String get categoryHockey => 'هوكي';

  @override
  String get categoryHoliday => 'عطلة';

  @override
  String get categoryHome => 'منزل';

  @override
  String get categoryHomeImprovement => 'تحسين المنزل';

  @override
  String get categoryHorror => 'رعب';

  @override
  String get categoryHospital => 'مستشفى';

  @override
  String get categoryHumor => 'فكاهة';

  @override
  String get categoryInteriorDesign => 'تصميم داخلي';

  @override
  String get categoryInterview => 'مقابلة';

  @override
  String get categoryKids => 'أطفال';

  @override
  String get categoryLifestyle => 'أسلوب حياة';

  @override
  String get categoryMagic => 'سحر';

  @override
  String get categoryMakeup => 'مكياج';

  @override
  String get categoryMedical => 'طبي';

  @override
  String get categoryMusic => 'موسيقى';

  @override
  String get categoryMystery => 'غموض';

  @override
  String get categoryNature => 'طبيعة';

  @override
  String get categoryNews => 'أخبار';

  @override
  String get categoryOutdoor => 'أنشطة خارجية';

  @override
  String get categoryParty => 'حفلة';

  @override
  String get categoryPeople => 'أشخاص';

  @override
  String get categoryPerformance => 'أداء';

  @override
  String get categoryPets => 'حيوانات أليفة';

  @override
  String get categoryPolitics => 'سياسة';

  @override
  String get categoryPrank => 'مقلب';

  @override
  String get categoryPranks => 'مقالب';

  @override
  String get categoryRealityShow => 'برنامج واقعي';

  @override
  String get categoryRelationship => 'علاقة';

  @override
  String get categoryRelationships => 'علاقات';

  @override
  String get categoryRomance => 'رومانسية';

  @override
  String get categorySchool => 'مدرسة';

  @override
  String get categoryScienceFiction => 'خيال علمي';

  @override
  String get categorySelfie => 'سيلفي';

  @override
  String get categoryShopping => 'تسوق';

  @override
  String get categorySkateboarding => 'تزلج على اللوح';

  @override
  String get categorySkincare => 'العناية بالبشرة';

  @override
  String get categorySoccer => 'كرة قدم';

  @override
  String get categorySocialGathering => 'تجمع اجتماعي';

  @override
  String get categorySocialMedia => 'وسائل التواصل';

  @override
  String get categorySports => 'رياضة';

  @override
  String get categoryTalkShow => 'برنامج حواري';

  @override
  String get categoryTech => 'تقنية';

  @override
  String get categoryTechnology => 'تكنولوجيا';

  @override
  String get categoryTelevision => 'تلفزيون';

  @override
  String get categoryToys => 'ألعاب';

  @override
  String get categoryTransportation => 'نقل';

  @override
  String get categoryTravel => 'سفر';

  @override
  String get categoryUrban => 'حضري';

  @override
  String get categoryViolence => 'عنف';

  @override
  String get categoryVlog => 'مدونة فيديو';

  @override
  String get categoryVlogging => 'تدوين فيديو';

  @override
  String get categoryWrestling => 'مصارعة';

  @override
  String get profileSetupUploadStaged => 'تم الرفع — اضغط على حفظ للتطبيق';

  @override
  String inboxBlockedUser(String displayName) {
    return 'تم حظر $displayName';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return 'تم إلغاء حظر $displayName';
  }

  @override
  String get inboxRemovedConversation => 'تمت إزالة المحادثة';

  @override
  String get inboxRestorePausedTitle => 'لم تكتمل استعادة بعض المحادثات';

  @override
  String get conversationRestorePausedTitle => 'لم تكتمل استعادة هذه المحادثة';

  @override
  String get inboxRestoreRetryAction => 'إعادة المحاولة';

  @override
  String get inboxRestoringMessages => 'جارٍ استعادة رسائلك…';

  @override
  String get inboxEmptyTitle => 'لا توجد رسائل بعد';

  @override
  String get inboxEmptySubtitle => 'زر + لن يعضّك.';

  @override
  String get inboxLoadErrorTitle => 'تعذّر تحميل الرسائل';

  @override
  String get inboxLoadErrorSubtitle => 'تحقّق من اتصالك وحاول مرة أخرى.';

  @override
  String get inboxFilterAll => 'الكل';

  @override
  String get inboxFilterUnread => 'غير المقروءة';

  @override
  String get dmBlockedThreadTitle => 'لقد حظرت هذا الحساب';

  @override
  String get dmBlockedThreadBody =>
      'تبقى الرسائل هنا لتتمكن من قراءتها أو التقاط صورة لها. ألغِ الحظر للرد.';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return 'تم حظر $name';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم حظر $count شخص هنا',
      many: 'تم حظر $count شخصًا هنا',
      few: 'تم حظر $count أشخاص هنا',
      two: 'تم حظر شخصين هنا',
      one: 'تم حظر شخص واحد هنا',
      zero: 'لم يُحظر أحد هنا',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'تبقى الرسائل هنا لقراءتها أو التقاط صورة للشاشة. للرد، يلزم إلغاء الحظر من الملف الشخصي.';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'رسائلهم مخفية هنا، لكن ما زال بإمكانهم رؤية رسائلك.',
      many: 'رسائلهم مخفية هنا، لكن ما زال بإمكانهم رؤية رسائلك.',
      few: 'رسائلهم مخفية هنا، لكن ما زال بإمكانهم رؤية رسائلك.',
      two: 'رسائلهما مخفية هنا، لكن ما زال بإمكانهما رؤية رسائلك.',
      one:
          'رسائل هذا الشخص مخفية هنا، لكن ما زال بإمكان هذا الشخص رؤية رسائلك.',
      zero: 'رسائلهم مخفية هنا، لكن ما زال بإمكانهم رؤية رسائلك.',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بدء محادثة جديدة بدونهم',
      many: 'بدء محادثة جديدة بدونهم',
      few: 'بدء محادثة جديدة بدونهم',
      two: 'بدء محادثة جديدة بدونهما',
      one: 'بدء محادثة جديدة بدون هذا الشخص',
      zero: 'بدء محادثة جديدة بدونهم',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => 'رسالة مخفية';

  @override
  String get dmHiddenMessageShowAction => 'عرض';

  @override
  String get dmUnresolvedThreadTitle => 'تعذّر تحميل هذه المحادثة';

  @override
  String get dmUnresolvedThreadBody =>
      'بالعودة وإعادة فتح المحادثة، يمكن الرد بعد اكتمال التحميل.';

  @override
  String get inboxFilterBlocked => 'محظور';

  @override
  String get inboxBlockedEmptyTitle => 'لا توجد محادثات محظورة';

  @override
  String get inboxBlockedEmptySubtitle => 'تظهر هنا الحسابات التي تحظرها.';

  @override
  String get inboxBlockedNoMessages => 'لا توجد رسائل';

  @override
  String get inboxUnreadEmptyTitle => 'أنت على اطلاع بكل شيء';

  @override
  String get inboxUnreadEmptySubtitle => 'لا توجد رسائل غير مقروءة حاليًا.';

  @override
  String get inboxSearchHint => 'البحث في الرسائل';

  @override
  String get inboxSupportRowTitle => 'إشراف Divine';

  @override
  String get inboxSupportRowSubtitle =>
      'الأخطاء والإشراف ومشكلات الحساب — نحن نستمع.';

  @override
  String get inboxSearchEmptyTitle => 'لا توجد نتائج';

  @override
  String get inboxSearchEmptySubtitle => 'جرّب اسمًا أو كلمة أخرى.';

  @override
  String inboxActionReport(String displayName) {
    return 'الإبلاغ عن $displayName';
  }

  @override
  String inboxActionBlock(String displayName) {
    return 'حظر $displayName';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return 'إلغاء حظر $displayName';
  }

  @override
  String get inboxActionRemove => 'إزالة المحادثة';

  @override
  String get inboxRemoveConfirmTitle => 'إزالة المحادثة؟';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return 'يؤدي هذا إلى إزالة محادثتك مع $displayName من صندوق الوارد. إذا راسلك مرة أخرى، تبدأ محادثة جديدة.';
  }

  @override
  String get inboxRemoveConfirmConfirm => 'إزالة';

  @override
  String get inboxCollabInviteCardTitle => 'دعوة للتعاون';

  @override
  String get inboxCollabInviteCardUntitledVideo => 'فيديو بلا عنوان';

  @override
  String get clickableTextViewVideoLink => 'عرض الفيديو';

  @override
  String get messageExternalLinkDialogTitle => 'فتح رابط خارجي؟';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'هذا الرابط يذهب إلى موقع خارجي وقد لا يكون آمنًا:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => 'فتح';

  @override
  String get inboxCollabInviteCoPostButton => 'نشر مشترك';

  @override
  String get inboxCollabInviteNotMineButton => 'ليس لي';

  @override
  String get inboxCollabInvitePreviewTitle => 'دعوة نشر مشترك';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return 'دعوة نشر مشترك من $displayName';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      'سيضيف النشر المشترك هذا الفيديو إلى يومياتك كتعاون.';

  @override
  String get inboxCollabInviteAcceptedStatus => 'تم القبول';

  @override
  String get inboxCollabInviteIgnoredStatus => 'تم التجاهل';

  @override
  String get inboxCollabInviteAcceptError => 'تعذر القبول. حاول مرة أخرى.';

  @override
  String get inboxCollabInviteSentStatus => 'تم إرسال الدعوة';

  @override
  String get inboxSharedVideoPreview => 'تمت مشاركة فيديو';

  @override
  String get inboxFileMessageFile => 'ملف';

  @override
  String get inboxFileMessagePhoto => 'صورة';

  @override
  String get inboxFileMessageUnopenable => 'لا يمكن لـ Divine فتح هذا بعد.';

  @override
  String get inboxFilePreviewFile => 'تم إرسال ملف';

  @override
  String get inboxFilePreviewPhoto => 'تم إرسال صورة';

  @override
  String get inboxFilePreviewVideo => 'تم إرسال فيديو';

  @override
  String get inboxFilePreviewAudio => 'تم إرسال رسالة صوتية';

  @override
  String get inboxVoiceMessageLabel => 'رسالة صوتية';

  @override
  String get inboxVoiceMessagePlay => 'تشغيل الرسالة الصوتية';

  @override
  String get inboxVoiceMessagePause => 'إيقاف الرسالة الصوتية مؤقتًا';

  @override
  String get inboxVoiceMessageLoading => 'جارٍ تحميل الرسالة الصوتية';

  @override
  String get inboxVoiceMessagePosition => 'الموضع في الرسالة الصوتية';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$position من $duration';
  }

  @override
  String get inboxVoiceMessageFailed =>
      'تعذّر تحميل هذه الرسالة الصوتية. اضغط على تشغيل للمحاولة مجددًا.';

  @override
  String get inboxVoiceMessageGone => 'هذه الرسالة الصوتية لم تعد متاحة.';

  @override
  String get inboxVoiceMessageUnplayable =>
      'لا يمكن تشغيل هذه الرسالة الصوتية هنا.';

  @override
  String get inboxConversationCollabInvitePreview => 'دعوة للتعاون';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return 'تمت دعوتك للتعاون على $title: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return 'تمت دعوتك للتعاون على فيديو: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لم تُرسَل $count دعوة تعاون.',
      many: 'لم تُرسَل $count دعوة تعاون.',
      few: 'لم تُرسَل $count دعوات تعاون.',
      two: 'لم تُرسَل دعوتا تعاون.',
      one: 'لم تُرسَل دعوة تعاون واحدة.',
      zero: 'لم تُرسَل أي دعوة تعاون.',
    );
    return 'تم نشر الفيديو، لكن $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      'تعذّر علينا معرفة صاحب هذه المحادثة. افتحها من صندوق الوارد مرة أخرى.';

  @override
  String get dmSendBlockedMessage => 'يمكنك مراسلة حسابات Divine الرسمية فقط';

  @override
  String get dmSendBlockedRetiredMessage =>
      'لا أحد يقرأ هذه المحادثة. راسل Divine Moderation بدلاً من ذلك.';

  @override
  String get dmDeleteRefusedMessage => 'تعذّر الحذف لدى الجميع.';

  @override
  String get dmDeleteRefusedDetails =>
      'قد يظل بعض الأشخاص قادرين على رؤية هذه الرسالة.';

  @override
  String get dmRetiredThreadClosedTitle => 'هذه المحادثة مغلقة.';

  @override
  String get dmFormerModerationAccountName => 'حساب إشراف سابق';

  @override
  String get dmNoteToSelfName => 'أنا';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'لا يمكن إزالة إشعار Divine Moderation هذا.';

  @override
  String get dmRetiredThreadClosedBody =>
      'نقلنا Divine Moderation إلى حساب جديد. لم يعد أحد يقرأ هذا الحساب.';

  @override
  String get dmRetiredThreadOpenSupport => 'راسل Divine Moderation';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'تعذّر إرسال الرسالة';

  @override
  String get dmResendFailedMessage => 'ما زال الإرسال متعذّرًا';

  @override
  String get dmSendFailedSubtitle => 'أعد إرسالها الآن، أو أوقف المحاولة.';

  @override
  String get dmSendFailedRetry => 'إعادة المحاولة';

  @override
  String get dmSendPartialMessage =>
      'أُرسلت، لكنّها لم تُزامَن مع أجهزتك الأخرى';

  @override
  String get dmConversationLoadError => 'تعذّر تحميل الرسائل';

  @override
  String get dmConversationTyping => 'جارٍ الكتابة…';

  @override
  String get dmMessageInputHint => 'قل شيئًا…';

  @override
  String get dmMessageBubbleSentHint => 'رسالة مُرسَلة';

  @override
  String get dmMessageBubbleReceivedHint => 'رسالة مُستلَمة';

  @override
  String get dmMessageBubbleLongPressHint => 'إجراءات الرسالة';

  @override
  String get dmMessageBubbleFailedTapHint => 'أعد إرسال هذه الرسالة أو احذفها';

  @override
  String get dmMessageActionCopyText => 'نسخ النص';

  @override
  String get dmMessageActionCopyVideoUrl => 'نسخ رابط الفيديو';

  @override
  String get dmMessageActionDeleteForEveryone => 'حذف للجميع';

  @override
  String get dmMessageActionReport => 'إبلاغ';

  @override
  String get dmMessageActionRetrySend => 'إعادة الإرسال';

  @override
  String get dmMessageActionCancelSend => 'إيقاف المحاولة';

  @override
  String get dmReactionAddCustomA11yLabel => 'إضافة تفاعل إيموجي مخصص';

  @override
  String dmReelReplyComposerHint(String name) {
    return 'مراسلة $name…';
  }

  @override
  String get dmReelReplyComposerHintSelf => 'الرد على نفسك…';

  @override
  String get dmReelReplyComposerSemanticLabel => 'الرد على هذا الريل';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'إجابة عن سؤالك: $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return 'إجابتك عن: $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => 'الرد بفيديو';

  @override
  String get dmReelReplyViewChat => 'عرض المحادثة';

  @override
  String get dmReelReplySentAnnouncement => 'تم إرسال الرد';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return 'تفاعلت بـ $emoji';
  }

  @override
  String get dmReelReplyFailed => 'تعذّر الإرسال';

  @override
  String get dmReelReplyUnverified => 'تعذّر تأكيد الإرسال';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'تفاعلك: $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return 'تفاعل $name بـ $emoji';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'جارٍ إرسال التفاعل: $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return 'تعذّر إرسال تفاعلك $emoji. النقر مرتين يعيد المحاولة';
  }

  @override
  String get dmReactionChipRetryAnnouncement => 'جارٍ إعادة محاولة التفاعل';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      'أكمل إزالة تفاعلك السابق قبل إضافة تفاعل آخر.';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'التفاعلات';

  @override
  String get dmReactionsViewA11yLabel => 'اعرف من تفاعل';

  @override
  String get dmReactionRemoveAction => 'إزالة';

  @override
  String get dmReactionRetryAction => 'إعادة المحاولة';

  @override
  String get dmFormatBold => 'عريض';

  @override
  String get dmFormatItalic => 'مائل';

  @override
  String get dmFormatStrikethrough => 'يتوسطه خط';

  @override
  String get dmFormatCode => 'رمز';

  @override
  String get dmStatusFailed => 'فشل الإرسال';

  @override
  String get dmStatusNotSentToEveryone => 'لم يتم الإرسال إلى الجميع';

  @override
  String get dmStatusNotSent => 'لم يتم الإرسال';

  @override
  String get inboxConversationActionsSheetLabel => 'إجراءات المحادثة';

  @override
  String inboxConversationTileLabel(String displayName) {
    return 'محادثة $displayName';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return 'غير مقروءة، محادثة $displayName';
  }

  @override
  String get inboxConversationTileLongPressHint => 'عرض إجراءات المحادثة';

  @override
  String get exploreSearchHint => 'بحث...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '$count فيديو';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'فشل تحديث الاشتراك. يرجى المحاولة مرّة أخرى.';

  @override
  String get curatedListEmptyTitle => 'لا فيديوهات في هذه القائمة';

  @override
  String get curatedListEmptySubtitle => 'أضف بعض الفيديوهات للبدء';

  @override
  String get curatedListLoadingVideos => 'جاري تحميل الفيديوهات...';

  @override
  String get curatedListFailedToLoad => 'فشل تحميل القائمة';

  @override
  String get curatedListVideoNotAvailable => 'الفيديو غير متاح';

  @override
  String get curatedListActionsTooltip => 'إجراءات القائمة';

  @override
  String get curatedListDeleteConfirmTitle => 'حذف القائمة؟';

  @override
  String get curatedListDeleteConfirmBody =>
      'هذا يزيل القائمة من المحوّلات. لن تُحذف الفيديوهات الموجودة في القائمة.';

  @override
  String get curatedListDeletedSnack => 'تم حذف القائمة';

  @override
  String get curatedListDeleteFailed => 'تعذّر حذف القائمة';

  @override
  String get peopleListsActionsTooltip => 'إجراءات القائمة';

  @override
  String get listDeleteAction => 'حذف القائمة';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => 'حذف القائمة؟';

  @override
  String get peopleListsDeleteConfirmBody =>
      'هذا يزيل القائمة للجميع. لن تُلغى متابعة الأشخاص الموجودين فيها.';

  @override
  String get peopleListsDeleteFailed => 'تعذّر حذف القائمة';

  @override
  String get commonRetry => 'إعادة المحاولة';

  @override
  String get commonSomethingWentWrong => 'حدث خطأ ما';

  @override
  String get commonDelete => 'حذف';

  @override
  String get commonCancel => 'إلغاء';

  @override
  String get commonBack => 'رجوع';

  @override
  String get commonReload => 'إعادة التحميل';

  @override
  String get commonClose => 'إغلاق';

  @override
  String get commonNotNow => 'ليس الآن';

  @override
  String get commonLoading => 'جارٍ التحميل';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'تعذر تحديث الغلاف. حاول مرة أخرى.';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement => 'تم تحديث الغلاف';

  @override
  String get videoMetadataC2paMissingTitle =>
      'هل تريد النشر دون بيانات اعتماد المحتوى؟';

  @override
  String get videoMetadataC2paMissingBody =>
      'تعذّر علينا إضافة بيانات اعتماد المحتوى إلى هذا الفيديو. أعد الإنشاء للمحاولة مرة أخرى، أو انشره كما هو.';

  @override
  String get videoMetadataC2paMissingNote =>
      'تتطلب بيانات اعتماد المحتوى اتصالاً بالإنترنت.';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'لم تستجب خدمة بيانات اعتماد المحتوى. المشكلة ليست في اتصالك.';

  @override
  String get videoMetadataC2paMissingRegenerate => 'إعادة الإنشاء';

  @override
  String get videoMetadataC2paMissingSkip => 'تخطّي';

  @override
  String get videoMetadataC2paUnavailableTitle =>
      'لا تتوفر بيانات اعتماد المحتوى في هذا الإصدار';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'لا يمكن لهذا الإصدار من Divine تضمين بيانات اعتماد المحتوى في مقاطع الفيديو. لا يزال النشر ممكنًا كالمعتاد.';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'لإضافة بيانات اعتماد المحتوى، يلزم تثبيت Divine من Zapstore أو Google Play.';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'لإضافة بيانات اعتماد المحتوى، يلزم تثبيت Divine من App Store.';

  @override
  String get videoMetadataAnimatedStickersMissingTitle =>
      'لم يتم تنزيل الرسوم المتحركة';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return 'تعذّر تنزيل الرسوم المتحركة للملصق: $names. حاول مرّة أخرى، أو تابع بالنسخة الثابتة.';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill =>
      'استخدام النسخة الثابتة';

  @override
  String get videoMetadataLooksMissingTitle => 'لم يتم تنزيل التأثير';

  @override
  String get videoMetadataLooksMissingBody =>
      'تعذّر تنزيل تأثير في هذا الفيديو. حاول مرّة أخرى، أو تابع بدونه.';

  @override
  String get videoMetadataLooksMissingLeaveOut => 'المتابعة بدونه';

  @override
  String get videoMetadataGenerationFailed => 'فشل الإنشاء';

  @override
  String get videoMetadataTags => 'الوسوم';

  @override
  String get videoMetadataExpiration => 'انتهاء الصلاحية';

  @override
  String get videoMetadataExpirationNotExpire => 'لا تنتهي الصلاحية';

  @override
  String get videoMetadataExpirationOneDay => 'يوم واحد';

  @override
  String get videoMetadataExpirationOneWeek => 'أسبوع واحد';

  @override
  String get videoMetadataExpirationOneMonth => 'شهر واحد';

  @override
  String get videoMetadataExpirationOneYear => 'سنة واحدة';

  @override
  String get videoMetadataExpirationOneDecade => 'عشر سنوات';

  @override
  String get videoMetadataContentWarnings => 'تحذيرات المحتوى';

  @override
  String get videoEditorStickers => 'الملصقات';

  @override
  String get trendingTitle => 'الرائج';

  @override
  String get libraryDeleteConfirm => 'حذف';

  @override
  String get libraryWebUnavailableHeadline =>
      'المكتبة متوفّرة في التطبيق على الجوال';

  @override
  String get libraryWebUnavailableDescription =>
      'تُحفظ المسودات والمقاطع على جهازك. افتح Divine على هاتفك لإدارتها.';

  @override
  String get librarySeriesGuideTitle => 'كيف تعمل السلاسل؟';

  @override
  String get librarySeriesIntro =>
      'السلسلة مجموعة من مقاطع الفيديو الخاصة بك يمكن للناس مشاهدتها بالترتيب.';

  @override
  String get librarySeriesVisibility =>
      'اسم السلسلة ووصفها متاحان للجميع حتى قبل إضافة أول حلقة.';

  @override
  String get librarySeriesAddHelp =>
      'يمكنك اختيار مقاطع الفيديو التي نشرتها بترتيب تشغيلها المطلوب. نقل مقطع إلى سلسلة أخرى يزيله من السلسلة الأولى.';

  @override
  String get librarySeriesPostHelp =>
      'يمكنك اختيار سلسلة في «تفاصيل المنشور». لا تصبح المسودة حلقة إلا عند نشرها.';

  @override
  String get librarySeriesManageHelp =>
      'يمكنك تعديل تفاصيل السلسلة بالضغط عليها. عند إزالة حلقة من السلسلة، يبقى الفيديو على ملفك الشخصي.';

  @override
  String get librarySeriesOrderHelp =>
      'يمكنك نقل الحلقة بسحب النقاط الست بجانبها، ثم الضغط على علامة الصح لحفظ التغييرات. الفيديو الأول هو الحلقة ١.';

  @override
  String get librarySeriesSignIn =>
      'يلزم تسجيل الدخول لإنشاء السلاسل وإدارتها.';

  @override
  String get librarySeriesEdit => 'تعديل السلسلة';

  @override
  String get libraryNoDraftsForSeries => 'لا توجد مسودات متاحة لإضافتها';

  @override
  String get librarySeriesAddDrafts => 'إضافة مسودات';

  @override
  String get libraryTabDrafts => 'مسودات';

  @override
  String get libraryTabClips => 'مقاطع';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => 'من الآخرين';

  @override
  String get libraryScheduledSectionTitle => 'المجدولة';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return 'النشر $time';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'في انتظار الخادم';

  @override
  String get libraryScheduledBadgeFailed => 'لم يُنشر';

  @override
  String get libraryScheduledBadgeUploading => 'جارٍ الرفع';

  @override
  String get libraryScheduledRemoteTitle => 'مجدول على جهاز آخر';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return 'إجراءات أخرى لـ $title';
  }

  @override
  String get libraryScheduledActionReschedule => 'تغيير الوقت';

  @override
  String get libraryScheduledActionPublishNow => 'النشر الآن';

  @override
  String get libraryScheduledActionRetry => 'إعادة المحاولة';

  @override
  String get libraryScheduledActionCancel => 'إلغاء المنشور';

  @override
  String get libraryScheduledCancelTitle => 'إلغاء هذا المنشور؟';

  @override
  String get libraryScheduledCancelMessage =>
      'سيعود إلى المسودات ولن يُنشر شيء.';

  @override
  String get libraryScheduledCancelConfirm => 'نعم، إلغاؤه';

  @override
  String get libraryScheduledCancelKeep => 'الإبقاء عليه';

  @override
  String get libraryScheduledCancelledSnackbar =>
      'تم الإلغاء. عاد إلى المسودات.';

  @override
  String get libraryScheduledRescheduledSnackbar =>
      'تم النقل إلى الوقت الجديد.';

  @override
  String get libraryScheduledPublishedNowSnackbar => 'تم النشر.';

  @override
  String get libraryScheduledRetryQueuedSnackbar => 'جارٍ إعادة المحاولة.';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar =>
      'فات الأوان — هذا المنشور نُشر بالفعل.';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'تعذّر الوصول إلى المُرحِّل. إعادة المحاولة بعد قليل.';

  @override
  String get libraryScheduledActionFailedSnackbar =>
      'لم ينجح ذلك. إعادة المحاولة.';

  @override
  String get libraryDeleteSelectedClipsTooltip => 'حذف المقاطع المحددة';

  @override
  String get libraryCloseSemanticLabel => 'إغلاق المكتبة';

  @override
  String get libraryStopSelectingClipsSemanticLabel => 'إيقاف تحديد المقاطع';

  @override
  String get librarySelectClipsSemanticLabel => 'تحديد المقاطع';

  @override
  String get libraryGridSizeLabel => 'حجم الشبكة';

  @override
  String get libraryDisplayOptionsLabel => 'الفرز وحجم الشبكة';

  @override
  String get libraryMoreActionsSemanticLabel => 'المزيد من إجراءات المكتبة';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عمود',
      many: '$count عمودًا',
      few: '$count أعمدة',
      two: 'عمودان',
      one: 'عمود واحد',
      zero: 'بلا أعمدة',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'تحديد';

  @override
  String get librarySortNewestCreation => 'الأحدث إنشاءً';

  @override
  String get librarySortOldestCreation => 'الأقدم إنشاءً';

  @override
  String get librarySortLongestClip => 'أطول مقطع';

  @override
  String get librarySortShortestClip => 'أقصر مقطع';

  @override
  String get librarySortSquareFirst => 'المربّع أولاً';

  @override
  String get librarySortVerticalFirst => 'العمودي أولاً';

  @override
  String get libraryDeleteClipsWarning => 'لا يمكن التراجع.';

  @override
  String get libraryPreparingVideo => 'جاري تجهيز الفيديو...';

  @override
  String libraryCreateVideo(int count) {
    return 'إنشاء فيديو ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقاطع',
      one: 'مقطع واحد',
    );
    return '$_temp0 تم حفظه في $destination';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return 'تم حفظ $successCount، فشل $failureCount';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return 'تعذّر الحفظ في $destination';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return 'تم رفض إذن $destination';
  }

  @override
  String get libraryGalleryImportLabel => 'إضافة مقاطع من معرض الصور';

  @override
  String get libraryGalleryImportExplainerTitle => 'استعد مقاطعك';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'يمكنك استعادة المقاطع التي صوّرتها بكاميرا Divine فقط. نتحقق من كل مقطع أولًا عبر C2PA، حتى لا يدخل مقاطعك شيء آخر.';

  @override
  String get libraryGalleryImportExplainerButton => 'اختيار مقاطع';

  @override
  String get libraryGalleryImportTitle => 'إضافة من معرض الصور';

  @override
  String get libraryGalleryImportItemWaiting => 'في الانتظار…';

  @override
  String get libraryGalleryImportItemChecking => 'جارٍ التحقق…';

  @override
  String get libraryGalleryImportItemAdded => 'تمت إضافته إلى مقاطعك';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary =>
      'موجود بالفعل في مقاطعك';

  @override
  String get libraryGalleryImportItemNotVerified =>
      'تعذّر التأكد من أنه صُوّر بـ Divine';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      'تعذّر التحقق الآن. حاول مرة أخرى لاحقًا.';

  @override
  String get libraryGalleryImportDone => 'تم';

  @override
  String get librarySaveSelectedClipsTooltip =>
      'حفظ المقاطع المحددة في معرض الصور';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'تم حفظ $count مقطع بدون إثباتها، لذلك لا يمكنها العودة إلى مقاطعك.',
      many:
          'تم حفظ $count مقطعًا بدون إثباتها، لذلك لا يمكنها العودة إلى مقاطعك.',
      few:
          'تم حفظ $count مقاطع بدون إثباتها، لذلك لا يمكنها العودة إلى مقاطعك.',
      two: 'تم حفظ مقطعين بدون إثباتهما، لذلك لا يمكنهما العودة إلى مقاطعك.',
      one: 'تم حفظ مقطع واحد بدون إثباته، لذلك لا يمكنه العودة إلى مقاطعك.',
      zero: 'لم يُحفظ أي مقطع بدون إثباته.',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => 'التفاصيل';

  @override
  String get libraryGallerySaveWarningTitle => 'تم الحفظ بدون إثبات';

  @override
  String get libraryGallerySaveWarningIntro =>
      'لا يمكن أن تعود من معرض الصور إلا المقاطع التي تحمل إثباتًا بأنها صُوّرت باستخدام Divine. تم حفظ نسخ هذه المقاطع بدون هذا الإثبات.';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'تعذّرت إضافة الإثبات الآن، ربما لأنك كنت غير متصل. حاول مرة أخرى لحفظ نسخة تحمل الإثبات.';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'مقاطع الإيقاف الحركي مصنوعة من صور، والصور لا يمكنها أن تحمل إثباتًا.';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'لا يمكن لهذا الإصدار من Divine إضافة إثبات إلى المقاطع.';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'هذا المقطع ليس له إثبات، ولا يمكن لـ Divine إضافته لاحقًا.';

  @override
  String get libraryGallerySaveWarningSavedWithProof => 'تم الحفظ مع الإثبات';

  @override
  String get libraryGallerySaveSigning => 'جارٍ إضافة الإثبات إلى مقاطعك…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'جارٍ حفظ المقطع $current من $total…',
      many: 'جارٍ حفظ المقطع $current من $total…',
      few: 'جارٍ حفظ المقطع $current من $total…',
      two: 'جارٍ حفظ المقطع $current من $total…',
      one: 'جارٍ حفظ مقطعك…',
      zero: 'جارٍ حفظ المقطع $current من $total…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم حذف $count مقاطع',
      one: 'تم حذف مقطع واحد',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => 'تراجع';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: 'سيُحذف تلقائيًا خلال $daysLeft أيام',
      one: 'سيُحذف تلقائيًا غدًا',
      zero: 'سيُحذف تلقائيًا اليوم',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts => 'تعذّر تحميل المسودات';

  @override
  String get libraryCouldNotLoadClips => 'تعذّر تحميل المقاطع';

  @override
  String get libraryOpenErrorDescription =>
      'حدث خطأ أثناء فتح المكتبة. يمكنك المحاولة مرة أخرى.';

  @override
  String get libraryNoDraftsYetTitle => 'لا توجد مسودات بعد';

  @override
  String get libraryNoDraftsYetSubtitle =>
      'ستُظهر الفيديو الذي تحفظه كمسودة هنا';

  @override
  String get libraryNoSavedClipsTitle => 'لا توجد مقاطع محفوظة بعد';

  @override
  String get libraryNoSavedClipsSubtitle =>
      'ستظهر هنا مقاطع الآخرين بعد حفظها في مكتبتك.';

  @override
  String get libraryNoClipsYetTitle => 'لا توجد مقاطع بعد';

  @override
  String get libraryNoClipsYetSubtitle => 'ستُظهر مقاطع الفيديو المسجّلة هنا';

  @override
  String get libraryDraftDeletedSnackbar => 'تم حذف المسودة';

  @override
  String get libraryDraftDeleteFailedSnackbar => 'تعذّر حذف المسودة';

  @override
  String get libraryDraftDuplicatedSnackbar => 'تم تكرار المسودة';

  @override
  String get libraryDraftDuplicateFailedSnackbar => 'تعذّر تكرار المسودة';

  @override
  String get libraryDraftInProgressBadge => 'قيد التنفيذ';

  @override
  String get libraryDraftActionPost => 'نشر';

  @override
  String get libraryDraftActionEdit => 'تعديل';

  @override
  String get libraryDraftActionDuplicate => 'تكرار';

  @override
  String get libraryDraftActionConvertToClip => 'تحويل إلى مقطع';

  @override
  String get libraryDraftConvertingToClip => 'جاري التحويل إلى مقطع...';

  @override
  String get libraryDraftConvertedToClipSnackbar => 'تم تحويل المسودة إلى مقطع';

  @override
  String get libraryDraftConvertToClipFailedSnackbar => 'تعذّر تحويل المسودة';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'تعذّر تجهيز النص والملصقات في هذه المسودة. افتحها في المحرّر ثم حاول مرّة أخرى.';

  @override
  String get libraryDraftActionShare => 'مشاركة المسودة';

  @override
  String libraryDraftShareConfirm(String name) {
    return 'هل تريد إرسال مسودة قابلة للتعديل إلى $name؟';
  }

  @override
  String get libraryDraftShareNotice =>
      'يشمل الإرسال المقاطع الأصلية وسجل التعديلات. يمكن لمن يتلقى المسودة مشاهدة الأجزاء المحذوفة وتعديل النسخة أو نشرها أو إرسالها مجددًا.';

  @override
  String get libraryDraftShareFailed => 'تعذّر إرسال المسودة.';

  @override
  String get libraryDraftShareTooLarge =>
      'حجم المسودة أكبر من الحد المسموح للإرسال.';

  @override
  String get dmSharedDraft => 'مسودة مشتركة';

  @override
  String get dmOpenDraft => 'استيراد وتعديل';

  @override
  String get dmDraftImportFailed => 'تعذّر استيراد المسودة.';

  @override
  String get libraryDraftSent => 'تم إرسال المسودة';

  @override
  String get libraryDraftActionDelete => 'حذف المسودة';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title (نسخة $number)';
  }

  @override
  String get libraryDeleteDraftTitle => 'حذف المسودة';

  @override
  String libraryDeleteDraftMessage(String title) {
    return 'هل تريد حذُ “$title”؟';
  }

  @override
  String get libraryDeleteClipTitle => 'حذف المقطع';

  @override
  String get libraryDeleteClipMessage => 'هل تريد حذف هذا المقطع؟';

  @override
  String get libraryDeleteClipTrashNote =>
      'يُنقل المقطع إلى سلة المهملات أولًا، لذا يمكن استعادته.';

  @override
  String libraryClipDuration(String seconds) {
    return '$seconds ث';
  }

  @override
  String get libraryRecordVideo => 'تسجيل فيديو';

  @override
  String videoClipSemanticLabel(String duration) {
    return 'مقطع فيديو، $duration ثانية';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'مؤرشف. $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'ليس في معرض الصور بعد. $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'في معرض الصور دون بيانات اعتماد المحتوى. $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'مقطع حركة إيقافية، $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return 'محدد، رقم $position';
  }

  @override
  String get videoClipSemanticValueNotSelected => 'غير محدد';

  @override
  String get videoClipSemanticHintDisabled => 'معطل';

  @override
  String get videoClipSemanticHintSelect => 'انقر للتحديد';

  @override
  String get videoClipSemanticHintDeselect => 'انقر لإلغاء التحديد';

  @override
  String get videoClipSemanticHintPreview => 'انقر للمعاينة';

  @override
  String get routerInvalidCreator => 'منشئ غير صالح';

  @override
  String get routerInvalidHashtagRoute => 'مسار هاشتاغ غير صالح';

  @override
  String get categoryGalleryCouldNotLoadVideos => 'تعذّر تحميل الفيديوهات';

  @override
  String get categoryGalleryNoVideosInCategory => 'لا فيديوهات في هذه الفئة';

  @override
  String get categoryGallerySortOptionsLabel => 'خيارات ترتيب الفئة';

  @override
  String get categoryGallerySortHot => 'الرائج';

  @override
  String get categoryGallerySortNew => 'الجديد';

  @override
  String get categoryGallerySortClassic => 'الكلاسيكي';

  @override
  String get categoryGallerySortForYou => 'لك';

  @override
  String get categoriesCouldNotLoadCategories => 'تعذّر تحميل الفئات';

  @override
  String get categoriesNoCategoriesAvailable => 'لا توجد فئات متاحة';

  @override
  String get notificationsEmptyTitle => 'لا نشاط بعد';

  @override
  String get notificationsEmptySubtitle =>
      'عندما يتفاعل الناس مع محتواك، سترى ذلك هنا';

  @override
  String get appsPermissionsTitle => 'صلاحيات التكاملات';

  @override
  String get appsPermissionsRevoke => 'إلغاء';

  @override
  String get appsPermissionsEmptyTitle => 'لا توجد صلاحيات تكاملات محفوظة';

  @override
  String get appsPermissionsEmptySubtitle =>
      'ستظهر التكاملات الموافَق عليها هنا بعد أن تحفظ موافقة الوصول.';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appName يطلب موافقتك';
  }

  @override
  String get nostrAppPermissionDescription =>
      'يطلب هذا التطبيق الوصول عبر بيئة Divine الموثوقة.';

  @override
  String get nostrAppPermissionOrigin => 'الأصل';

  @override
  String get nostrAppPermissionMethod => 'الطريقة';

  @override
  String get nostrAppPermissionCapability => 'الإمكانية';

  @override
  String get nostrAppPermissionEventKind => 'نوع الحدث';

  @override
  String get nostrAppPermissionAllow => 'السماح';

  @override
  String get appsDetailDefaultTitle => 'تطبيق مدمج';

  @override
  String get appsDetailNotFoundTitle => 'التكامل غير موجود';

  @override
  String get appsDetailNotFoundSubtitle =>
      'لم يعد هذا التكامل الموثوق متاحًا في Divine.';

  @override
  String get appsDetailHowItWorksTitle => 'كيف يعمل';

  @override
  String get appsDetailHowItWorksBody =>
      'هذا تطبيق خارجي موثوق يعمل داخل Divine. يمنح Divine هذا التكامل صلاحيات مُراجَعة فقط، ويحجب التنقّل خارج مصادره الموثوقة.';

  @override
  String get appsDetailAboutTitle => 'حول';

  @override
  String get appsDetailPrimaryOriginTitle => 'المصدر الأساسي';

  @override
  String get appsDetailApprovedOriginsTitle => 'المصادر الموثوقة';

  @override
  String get appsDetailCapabilitiesTitle => 'الصلاحيات المتاحة';

  @override
  String get appsDetailAskBeforeTitle => 'الاستئذان قبل';

  @override
  String get appsDetailOpenButton => 'فتح التكامل';

  @override
  String get appsDetailNoneDeclared => 'لم يُعلَن عن أي شيء بعد';

  @override
  String get appsDirectoryTitle => 'التطبيقات المدمجة';

  @override
  String get appsDirectoryIntroTitle => 'تطبيقات خارجية موثوقة';

  @override
  String get appsDirectoryIntroBody => 'تطبيقات خارجية موثوقة تعمل داخل Divine';

  @override
  String get appsDirectoryErrorTitle => 'تعذّر تحميل التطبيقات المدمجة';

  @override
  String get appsDirectoryErrorSubtitle =>
      'اسحب لإعادة محاولة تحميل التكاملات الموثوقة.';

  @override
  String get appsDirectoryEmptyTitle => 'لا توجد تكاملات موثوقة بعد';

  @override
  String get appsDirectoryEmptySubtitle =>
      'ستظهر هنا التطبيقات الخارجية الموثوقة كلما أضافها Divine.';

  @override
  String get appsDirectoryRefresh => 'تحديث';

  @override
  String get appsDirectoryUnsupportedTitle =>
      'تعمل التطبيقات المدمجة في تطبيق Divine للجوال';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      'التكاملات الموثوقة متاحة على الجوال فقط في الوقت الحالي.';

  @override
  String get appsSandboxUnavailableTitle => 'التكامل غير متاح';

  @override
  String get appsSandboxUnavailableBody =>
      'افتح التكاملات الموثوقة من تبويب التطبيقات المدمجة كي يتمكّن Divine من تطبيق سياسة الوصول الصحيحة.';

  @override
  String get appsSandboxLoadingTitle => 'جارٍ تحميل التكامل';

  @override
  String get appsSandboxLoadingSubtitle =>
      'يتم التحقق من التكامل الموثوق قبل التشغيل.';

  @override
  String get appsSandboxBlockedTitle => 'محجوب من أجل الأمان';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'حاول هذا التكامل مغادرة مصدره الموثوق.\n\n$uri';
  }

  @override
  String get shareCopiedPostLink => 'تم نسخ رابط المنشور إلى الحافظة';

  @override
  String get shareCopiedEventJson => 'تم نسخ JSON حدث Nostr إلى الحافظة';

  @override
  String get shareCopiedEventId => 'تم نسخ معرّف حدث Nostr إلى الحافظة';

  @override
  String get authHeroTaglineAuthentic => 'لحظات أصيلة.';

  @override
  String get authHeroTaglineHuman => 'إبداع إنساني.';

  @override
  String get keyImportFailedToImport =>
      'فشل استيراد المفتاح أو الاتصال بـ bunker';

  @override
  String get keyImportInvalidBunkerUrl => 'رابط bunker غير صالح';

  @override
  String get keyImportInvalidFormat =>
      'تنسيق غير صالح. استخدم nsec... أو hex أو ncryptsec1... أو bunker://...';

  @override
  String get keyImportInvalidNsecFormat =>
      'تنسيق nsec غير صالح. يجب أن يتكوّن من 63 حرفًا';

  @override
  String get keyImportKeyFieldLabel => 'المفتاح الخاص أو رابط bunker';

  @override
  String get keyImportKeyRequired => 'يرجى إدخال مفتاحك الخاص أو رابط bunker';

  @override
  String get keyImportPasswordRequired =>
      'يرجى إدخال كلمة المرور لهذا المفتاح المشفّر';

  @override
  String get keyImportSecurityWarningBody =>
      'لا تشارك مفتاحك الخاص مع أي أحد أبدًا. يمنح هذا المفتاح وصولاً كاملاً إلى هويتك في Nostr.';

  @override
  String get keyImportSecurityWarningTitle => 'حافظ على أمان مفتاحك الخاص!';

  @override
  String get keyImportSubtitle =>
      'استورد هويتك الحالية في Nostr باستخدام مفتاحك الخاص أو رابط bunker.';

  @override
  String get keyImportTitle => 'استورد\nهويتك في Nostr';

  @override
  String get commentAuthorYouIndicator => 'أنت';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return 'عرض ملف $name الشخصي';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'حذف التعليق';

  @override
  String get commentOptionsEditSemanticLabel => 'تعديل التعليق';

  @override
  String get commentOptionsFlagContentLabel => 'الإبلاغ عن المحتوى';

  @override
  String get commentOptionsFlagContentSemanticLabel => 'الإبلاغ عن هذا المحتوى';

  @override
  String get commentOptionsTitle => 'خيارات';

  @override
  String get commentsEmptyClassicVineMessage =>
      'ما زلنا نعمل على استيراد التعليقات القديمة من الأرشيف. إنها ليست جاهزة بعد.';

  @override
  String get commentsEmptyClassicVineTitle => 'Vine الكلاسيكي';

  @override
  String get commentsInputEditingLabel => 'جارٍ التعديل';

  @override
  String get commentsInputSemanticHint => 'أضف تعليقًا';

  @override
  String get commentsInputSemanticHintEdit => 'تعديل التعليق';

  @override
  String get commentsInputSemanticHintReply => 'أضف ردًّا';

  @override
  String get commentsInputSemanticLabel => 'حقل إدخال التعليق';

  @override
  String get commentsInputSemanticLabelEdit => 'حقل إدخال التعديل';

  @override
  String get commentsInputSemanticLabelReply => 'حقل إدخال الرد';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return 'عرض ملف $displayName الشخصي';
  }

  @override
  String get classicsEmptyDescription => 'جارٍ تحميل أرشيف الكلاسيكيات';

  @override
  String get classicsEmptyTitle => 'لم يتم العثور على كلاسيكيات';

  @override
  String get classicsErrorTitle => 'فشل تحميل الكلاسيكيات';

  @override
  String get classicsUnavailableDescription =>
      'الكلاسيكيات متاحة فقط عند الاتصال بمحوّلات Funnelcake.';

  @override
  String get classicsUnavailableSettingsHint =>
      'بدّل إلى محوّل يدعم Funnelcake من الإعدادات للوصول إلى أرشيف الكلاسيكيات.';

  @override
  String get classicsUnavailableTitle => 'الكلاسيكيات غير متاحة';

  @override
  String get hashtagFeedEmptySubtitle => 'كن أول من ينشر فيديو بهذا الوسم!';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return 'لم يتم العثور على فيديوهات لـ #$hashtag';
  }

  @override
  String get hashtagFeedLoadingSubtitle => 'قد يستغرق هذا بضع لحظات';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return 'جارٍ تحميل الفيديوهات عن #$hashtag...';
  }

  @override
  String get hashtagInputHint => 'أضف وسومًا... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle => 'عُد لاحقًا لمشاهدة محتوى جديد';

  @override
  String get newDivinersTabEmptyTitle => 'لا توجد فيديوهات في Diviners الجدد';

  @override
  String get latestVideosTabEmptyTitle => 'لا توجد فيديوهات في الأحدث';

  @override
  String get popularVideosContextTitle => 'الفيديوهات الرائجة';

  @override
  String get popularVideosEmptySubtitle => 'عُد لاحقًا لمشاهدة محتوى جديد';

  @override
  String get popularVideosEmptyTitle =>
      'لا توجد فيديوهات في الفيديوهات الرائجة';

  @override
  String get popularVideosErrorTitle => 'فشل تحميل الفيديوهات الرائجة';

  @override
  String get popularVideosFeedSourceLabel => 'مصدر التغذية الرائجة';

  @override
  String get trendingHashtagsLoading => 'جارٍ تحميل الوسوم...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return 'عرض الفيديوهات الموسومة بـ $hashtag';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return 'صانع الفيديو: $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return 'وصف الفيديو: $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'رؤية Divine هي منحك خيارًا حقيقيًا في الخوارزميات. بدلاً من أن تكون محصورًا في خوارزمية واحدة غامضة، ستتمكّن من الاختيار بين طرق توصية متعددة:';

  @override
  String get forYouAlgorithmChoiceChronological =>
      'خط زمني بالترتيب الزمني من الصنّاع الذين تتابعهم';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'هذا يضعك في موضع التحكّم في انتباهك بدلاً من تركه للمنصّة. يجب أن تعرف كيف تُنسَّق تغذيتك وأن تملك القدرة على تغييرها متى شئت.';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      'تغذيات مخصّصة ينشئها المجتمع لمواضيع مثل الموسيقى أو الكوميديا أو الفن';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed => 'تغذية \"لك\" مخصّصة';

  @override
  String get forYouAlgorithmChoiceTitle => 'خوارزميتك، اختيارك';

  @override
  String get forYouAlgorithmChoiceTrending => 'المحتوى الرائج والشائع';

  @override
  String get forYouAlgorithmCommentsDescription =>
      'إشارة قوية — كنت متفاعلاً بما يكفي للردّ';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'ينتبه Divine إلى كيفية تفاعلك مع المحتوى ليفهم ما يعجبك. في كل مرة تشاهد فيها فيديو أو تضيف تفاعلاً أو تترك تعليقًا أو تعيد نشره، يسجّل النظام ذلك.';

  @override
  String get forYouAlgorithmHowItWorksTitle => 'كيف يعمل';

  @override
  String get forYouAlgorithmInteractionsIntro =>
      'تشير الإجراءات المختلفة إلى مستويات اهتمام مختلفة:';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'إذا لم تكوّن سجلّ مشاهدة بعد، نعرض لك مزيجًا مما هو شائع ورائج حاليًا إلى جانب الفيديوهات المرفوعة حديثًا. يمنحك هذا نقطة انطلاق رائعة للاستكشاف.';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      'كلما شاهدت وأعجبت وتفاعلت مع المحتوى، تصبح التوصيات أكثر تخصيصًا تدريجيًا. مع مرور الوقت، تُظهر لك تغذية \"لك\" فيديوهات من صنّاع ربما لم تكن لتكتشفهم بنفسك أبدًا.';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'جديد في Divine؟';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      'نحن نبني نظامًا مفتوحًا يمكن فيه للمطوّرين تنفيذ خوارزمياتهم الخاصة، ويمكنك اختيار أيّها تستخدم — أو الانسحاب تمامًا.';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'مفتوح المصدر وشفّاف';

  @override
  String get forYouAlgorithmReactionsDescription =>
      'إشارة متوسطة — طريقة سريعة لإظهار التقدير';

  @override
  String get forYouAlgorithmReactionsTitle => 'التفاعلات';

  @override
  String get forYouAlgorithmRepostsDescription =>
      'أقوى إشارة — المشاركة مع متابعيك تأييد قوي';

  @override
  String get forYouAlgorithmSubtitle =>
      'مدعوم بـ Gorse، محرّك توصية مفتوح المصدر';

  @override
  String get forYouAlgorithmTitle => 'خوارزمية Divine';

  @override
  String get forYouAlgorithmViewsDescription =>
      'إشارة خفيفة — تدل على اهتمام أساسي';

  @override
  String get forYouEmptyDescription =>
      'شاهد بعض الفيديوهات وأعجب بها للحصول على توصيات مخصّصة.';

  @override
  String get forYouEmptyTitle => 'لا توجد توصيات بعد';

  @override
  String get forYouErrorTitle => 'فشل تحميل التوصيات';

  @override
  String get forYouUnavailableDescription =>
      'تتطلّب التوصيات المخصّصة الاتصال بـ Funnelcake.';

  @override
  String get forYouUnavailableTitle => '\"لك\" غير متاحة';

  @override
  String get inboxConversationOptionsLabel => 'خيارات';

  @override
  String get inboxConversationViewProfileButton => 'عرض الملف الشخصي';

  @override
  String get inboxMessageRequestsEmpty => 'لا توجد طلبات رسائل';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'طلبات الرسائل، $count طلب غير مقروء',
      many: 'طلبات الرسائل، $count طلبًا غير مقروء',
      few: 'طلبات الرسائل، $count طلبات غير مقروءة',
      two: 'طلبات الرسائل، طلبان غير مقروءين',
      one: 'طلبات الرسائل، طلب واحد غير مقروء',
      zero: 'طلبات الرسائل',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'طلبات الرسائل';

  @override
  String get inboxMessagesTab => 'الرسائل';

  @override
  String inboxRequestTileLabel(String displayName) {
    return 'طلب رسالة من $displayName';
  }

  @override
  String get inboxRequestTileSubtitle => 'أرسل طلب رسالة';

  @override
  String get inboxRequestsMarkAllRead => 'وسم جميع الطلبات كمقروءة';

  @override
  String get inboxRequestsRemoveAll => 'إزالة جميع الطلبات';

  @override
  String get messageRequestDeclineAndRemoveButton => 'رفض وإزالة';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return 'تم رفض طلب $displayName';
  }

  @override
  String get messageRequestLoadFailed => 'تعذّر تحميل هذا الطلب.';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    return '$count متابِع';
  }

  @override
  String messageRequestVideosCount(int countValue, String count) {
    return '$count فيديو';
  }

  @override
  String messageRequestMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count رسالة',
      many: '$count رسالة',
      few: '$count رسائل',
      two: 'رسالتان',
      one: 'رسالة واحدة',
      zero: 'لا رسائل',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'عرض الرسائل';

  @override
  String get messageRequestViewProfileButton => 'عرض الملف الشخصي';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayName يريد مراسلتك، وقد أرسل $messageText.';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'هذه المجموعة تريد مراسلتك، وقد أرسلوا $messageText.';
  }

  @override
  String get messageRequestGroupMembersHeading => 'في هذه المجموعة';

  @override
  String get deleteAccountAccountChanged =>
      'لقد بدّلت الحسابات، لذا لم يُحذف أي شيء. أعد فتح الحذف للحساب الذي تريد إزالته.';

  @override
  String get deleteAccountConfirmDeletePrompt => 'للتأكيد، اكتب:';

  @override
  String get deleteAccountConfirmUsernamePrompt =>
      'للتأكيد، اكتب اسم المستخدم الخاص بك:';

  @override
  String get deleteAccountConfirmationHint => 'اكتب DELETE';

  @override
  String get deleteAccountConfirmationHintUsername =>
      'اكتب اسم المستخدم الخاص بك';

  @override
  String get deleteAccountDeleteAllContentButton => 'حذف كل المحتوى';

  @override
  String get accountDeletionRecoveryTitle => 'جارٍ حذف حسابك';

  @override
  String get accountDeletionRecoveryBody =>
      'تعذّر علينا إكمال حذف حسابك. اسم المستخدم الخاص بك محجوز لك ولا يزال من الممكن استعادته.';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername => 'استعادة اسم المستخدم';

  @override
  String get accountDeletionProcessingBody =>
      'قد يستغرق حذف حسابك مدة تصل إلى يوم. يمكنك إغلاق التطبيق أو استخدام حساب آخر إلى أن ننتهي.';

  @override
  String get accountDeletionOverdueBody =>
      'يستغرق حذف حسابك وقتًا أطول من المتوقع. يُرجى التواصل مع الدعم لنُكمله.';

  @override
  String get accountDeletionOtherAccountPending =>
      'لا تزال عملية حذف حساب آخر قيد المعالجة على هذا الجهاز. انتظر حتى تنتهي قبل حذف هذا الحساب.';

  @override
  String get accountDeletionCancellingBody =>
      'نُلغي طلب الحذف الآن. يُرجى التحقق مرّة أخرى قبل مغادرة هذه الشاشة.';

  @override
  String get accountDeletionRecoveryFailed =>
      'تعذّرت استعادة اسم المستخدم حتى الآن. يُرجى التحقق من الاتصال والمحاولة مرّة أخرى.';

  @override
  String get accountDeletionUsernameRestored =>
      'تمّت استعادة اسم المستخدم. لم يُحذف حسابك.';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      'تعذّر التحقق من حالة الحذف. يُرجى التحقق من الاتصال والمحاولة مرّة أخرى.';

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
      'حذف الحساب غير متاح الآن. لم يتم حذف أي شيء.';

  @override
  String get deleteAccountDeletionIncomplete =>
      'تعذّر علينا إكمال حذف حسابك. حاول مرّة أخرى.';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ التأكيد النهائي';

  @override
  String get deleteAccountKeyDeletionWarning =>
      'تم إرسال طلبات الحذف، لكن قد لا تكون مفاتيحك أُزيلت بالكامل من هذا الجهاز. اذهب إلى الإعدادات ← مفاتيح Nostr ← إزالة المفاتيح لإعادة المحاولة.';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      'تم إرسال طلبات الحذف وتم تسجيل خروجك، لكن تعذّر إزالة بعض البيانات المحلية من هذا الجهاز.';

  @override
  String get deleteAccountPreparingDeletion => 'جارٍ التحضير للحذف...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total حدث';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'هذا يزيل تسجيل الدخول المحلي لهذا الحساب من هذا الجهاز. لن يحذف حسابك في Divine أو هويتك في Nostr.\n\nستبقى مسوداتك ومقاطعك محفوظة على هذا الجهاز لهذا الحساب. إذا كان هذا آخر حساب محلي لديك، فستعود إلى شاشة تسجيل الدخول.';

  @override
  String get deleteAccountRemoveKeysConfirm => 'إزالة من الجهاز';

  @override
  String get deleteAccountRemoveKeysTitle => 'إزالة هذا الحساب من هذا الجهاز؟';

  @override
  String get deleteAccountReauthRequired =>
      'سجّل الدخول مرة أخرى لحذف حسابك. لم يُحذف أي شيء بعد.';

  @override
  String get deleteAccountServerDeletionFailed =>
      'تم إرسال طلبات حذف منشوراتك، لكن لم نتمكّن من إكمال حذف حسابك. حاول مرّة أخرى بعد قليل.';

  @override
  String get deleteAccountSuccess =>
      'تم حذف حسابك على Divine. أُرسلت طلبات لحذف منشوراتك على Nostr، لكن قد تحتفظ بعض المرحّلات أو التطبيقات أو ذاكرات التخزين المؤقت بنسخ منها.';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'تم طلب حذف الحساب. تعذّر تأكيد حذف بعض المنشورات الحالية بشكل فردي.';

  @override
  String get deleteAccountWarningBody =>
      'هذا يرسل طلبات حذف لحسابك ومحتواك، ويحذف حساب Divine الخاص بك عند الإمكان، ويسجّل خروجك من هذا الجهاز. قد تحتفظ بعض المحوّلات والعملاء وفهارس البحث بنسخ. تبقى الأجهزة الأخرى المسجّلة الدخول نشطة حتى تزيل المفاتيح منها. تُحذف المسودات والمقاطع المحفوظة على هذا الجهاز لهذا الحساب.';

  @override
  String get findPeopleNoContacts =>
      'لم يتم العثور على جهات اتصال.\nابدأ بمتابعة الأشخاص لتراهم هنا.';

  @override
  String get geoBlockedCityLabel => 'المدينة';

  @override
  String get geoBlockedCountryLabel => 'الدولة';

  @override
  String get geoBlockedDefaultReason =>
      'هذه الخدمة غير متاحة في منطقتك بسبب اللوائح المحلية.';

  @override
  String get geoBlockedLegalNotice =>
      'نحترم قوانينك ولوائحك المحلية. يستند هذا التقييد إلى موقع عنوان IP الخاص بك.';

  @override
  String get geoBlockedRegionLabel => 'المنطقة';

  @override
  String get geoBlockedTitle => 'الخدمة غير متاحة';

  @override
  String get uploadFailureSheetRetryingSnackbar => 'جارٍ إعادة محاولة الرفع…';

  @override
  String get uploadFailureSheetSaveToDraftsButton => 'حفظ في المسودات';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar => 'تم الحفظ في المسودات';

  @override
  String get uploadFailureSheetTitle => 'فشل الرفع';

  @override
  String get uploadFailureSheetTryAgainButton => 'حاول مرّة أخرى';

  @override
  String get videoEditorAudioImportAudio => 'استيراد صوت';

  @override
  String get videoEditorAudioImportFailed => 'فشل استيراد الصوت.';

  @override
  String get publishErrorNotSignedIn => 'يرجى تسجيل الدخول لنشر الفيديوهات.';

  @override
  String get publishErrorNoRetry => 'لا يوجد رفع لإعادة محاولته.';

  @override
  String get publishErrorNoInternet =>
      'لا يوجد اتصال بالإنترنت. تحقّق من Wi-Fi أو بيانات الجوال وحاول مرّة أخرى.';

  @override
  String get publishErrorServerUnreachable =>
      'تعذّر الوصول إلى الخادم. يرجى المحاولة مرّة أخرى بعد قليل.';

  @override
  String get publishErrorTimeout =>
      'انتهت مهلة الرفع. جرّب اتصالاً أقوى أو فيديو أصغر.';

  @override
  String get publishErrorTls =>
      'فشل الاتصال الآمن. تحقّق من شبكتك — قد تحجب شبكات Wi-Fi العامة عمليات الرفع.';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'خادم الوسائط ($serverName) غير متاح. يمكنك اختيار خادم آخر من الإعدادات.';
  }

  @override
  String get publishErrorFileTooLarge =>
      'ملف الفيديو أكبر من أن يقبله الخادم. جرّب قصّه أو خفض الجودة.';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'واجه خادم الوسائط ($serverName) خطأً داخليًا. يمكنك اختيار خادم آخر من الإعدادات.';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'خادم الوسائط ($serverName) متوقّف مؤقتًا. حاول مرّة أخرى بعد قليل أو اختر خادمًا آخر من الإعدادات.';
  }

  @override
  String get publishErrorForbidden => 'ليست لديك صلاحية الرفع إلى هذا الخادم.';

  @override
  String get publishErrorFileNotFound =>
      'تعذّر العثور على ملف الفيديو. ربّما تم حذفه. أعد التسجيل وحاول مرّة أخرى.';

  @override
  String get publishErrorLowStorage =>
      'لا توجد مساحة تخزين كافية على جهازك. فرّغ بعض المساحة وحاول مرّة أخرى.';

  @override
  String get publishErrorThumbnailFailed =>
      'تم رفع الفيديو، لكن تعذّر تجهيز الصورة المصغّرة. يرجى المحاولة مرّة أخرى.';

  @override
  String get publishErrorNostrPublishFailed =>
      'تم رفع الفيديو لكن تعذّر نشر المنشور. تحقّق من إعدادات المحوّلات وحاول مرّة أخرى.';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      'تم رفع الفيديو، لكن الصوت غير مسموح بإعادة استخدامه. اختر صوتًا آخر لنشره.';

  @override
  String get publishErrorInterrupted =>
      'تم قطع هذا الرفع. هل ترغب في المحاولة مرّة أخرى؟';

  @override
  String get publishErrorAccountChanged =>
      'هذا الفيديو يخصّ حسابًا آخر. ارجع إلى ذلك الحساب لنشره.';

  @override
  String get publishErrorScheduleRejected =>
      'تعذّر على المُرحِّل الاحتفاظ بهذا المنشور لوقت لاحق. اختيار وقت آخر أو النشر الآن.';

  @override
  String get publishErrorGeneric => 'حدث خطأ ما. يرجى المحاولة مرّة أخرى.';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'نُشرت هذه الحلقة، لكنها ليست في سلسلتك بعد. أعد المحاولة لإضافتها.';

  @override
  String get publishErrorRateLimited =>
      'عمليات رفع كثيرة جدًا الآن. انتظر قليلًا وحاول مرّة أخرى.';

  @override
  String get publishErrorUploadSessionExpired =>
      'انتهت صلاحية جلسة الرفع. يرجى المحاولة مرّة أخرى.';

  @override
  String get publishErrorPermissionDenied =>
      'ليست لدى Divine صلاحية الرفع. تحقّق من أذونات التطبيق في إعدادات جهازك وحاول مرّة أخرى.';

  @override
  String get publishErrorOutOfMemory =>
      'ذاكرة جهازك منخفضة. أغلق بعض التطبيقات وحاول مرّة أخرى.';

  @override
  String get publishErrorOverlaysUnavailable =>
      'تعذّر تجهيز النص والملصقات في هذه المسودة. افتحها في المحرّر ثم انشر مرّة أخرى.';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'لا يمكن لحسابك نشر ملصق سؤال، لأن إجاباته تصل كرسائل خاصة. أزله، ثم انشر مجددًا.';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'لا يمكن لحسابك نشر ملصق فعالية. أزله، ثم انشر مجددًا.';

  @override
  String get publishErrorTooManyDetachedClips =>
      'لا يستطيع جهازك تصدير هذا العدد من المقاطع المفصولة دفعة واحدة. يُرجى إرجاع بعضها إلى الجدول الزمني ثم المحاولة مرّة أخرى.';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'لا يستطيع جهازك تصدير هذا العدد من المقاطع المفصولة دفعة واحدة. يُرجى فتح المسودة في المحرّر وإرجاع بعض المقاطع إلى الجدول الزمني ثم النشر مرّة أخرى.';

  @override
  String get publishErrorUnknownServer => 'خادم غير معروف';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'التصفية: $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return 'لم يتم العثور على نتائج لـ \"$query\"';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return 'عرض الفيديوهات الموسومة بـ $tag';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'الصوت: $soundName بواسطة $creatorName. اضغط لعرض تفاصيل الصوت.';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return 'صوت أصلي بواسطة $creatorName. اضغط لاستخدام هذا الصوت.';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'الصوت: $soundName بواسطة $creatorName. اضغط لعرض التفاصيل.';
  }

  @override
  String get soundDetailLoadError =>
      'فشل تحميل الصوت. يرجى المحاولة مرّة أخرى.';

  @override
  String get soundDetailNotFoundMessage => 'تعذّر العثور على هذا الصوت';

  @override
  String get soundDetailNotFoundTitle => 'الصوت غير موجود';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 $count تكرار';
  }

  @override
  String get originalSoundUnavailableBody =>
      'الصوت من هذا الفيديو غير متاح بشكل منفصل.';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'صوت أصلي - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      'نشر هذا الشخص مقطع Vine أصليًا عثرت عليه Divine في الأرشيف. هذه ليست شارة توثيق حساب.';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => 'علامة الملف الشخصي';

  @override
  String get profileBadgeCheckmarkBody =>
      'تمنح Divine هذه العلامة لحسابات الفريق. وهي منفصلة عن NIP-05 وروابط الحسابات الموثّقة وحالة OG Viner.';

  @override
  String get unfollowConfirmButton => 'إلغاء المتابعة';

  @override
  String get videoClipSaveFailed => 'فشل حفظ المقطع';

  @override
  String videoClipSaveTo(String destination) {
    return 'حفظ في $destination';
  }

  @override
  String get videoClipDelete => 'حذف المقطع';

  @override
  String get bugReportSendReport => 'إرسال التقرير';

  @override
  String get supportSubjectRequiredLabel => 'الموضوع *';

  @override
  String get supportPublicSubmissionTitle => 'منشور عام على GitHub';

  @override
  String get supportPublicSubmissionMessage =>
      'يُنشر كل ما يُكتب هنا على GitHub، مع معلومات أساسية عن الجهاز مثل طراز الهاتف وإصدار التطبيق، ليتمكن الفريق من العمل على المشكلات في مستودعاتنا العامة. أما الحساب وسجلات التشخيص الخاصة بالتطبيق فتبقى خاصة لدى فريق الدعم لدينا. يُرجى عدم تضمين أي شيء لا يُراد نشره علنًا.';

  @override
  String get supportRequiredHelper => 'مطلوب';

  @override
  String get supportFieldLimitReached =>
      'هذا هو الحد الأقصى للطول. لم تُضَف أي أحرف بعده.';

  @override
  String get bugReportSubjectHint => 'ملخّص قصير للمشكلة';

  @override
  String get bugReportDescriptionRequiredLabel => 'ماذا حدث؟ *';

  @override
  String get bugReportDescriptionHint => 'صِف المشكلة التي واجهتها';

  @override
  String get bugReportStepsLabel => 'خطوات إعادة الإنتاج';

  @override
  String get bugReportStepsHint =>
      '1. اذهب إلى...\n2. اضغط على...\n3. شاهد الخطأ';

  @override
  String get bugReportExpectedBehaviorLabel => 'السلوك المتوقّع';

  @override
  String get bugReportExpectedBehaviorHint =>
      'ماذا كان يجب أن يحدث بدلًا من ذلك؟';

  @override
  String get bugReportDiagnosticsNotice =>
      'ستُرفَق معلومات الجهاز والسجلات تلقائيًا.';

  @override
  String get bugReportProfileHoldTip =>
      'اختصار: عندما يكون الشريط السفلي ظاهرًا، يمكن الإبلاغ عن خطأ من أي شاشة بالضغط مطولًا على صورة ملفك الشخصي.';

  @override
  String get bugReportSuccessMessage =>
      'شكرًا لك! استلمنا تقريرك وسنستخدمه لجعل Divine أفضل.';

  @override
  String get bugReportAttachImages => 'إرفاق صور';

  @override
  String bugReportImagesCount(int count, int max) {
    return 'تم اختيار $count من $max صور';
  }

  @override
  String get bugReportRemoveImage => 'إزالة الصورة';

  @override
  String get bugReportUploadFailed =>
      'تعذّر علينا رفع الصورة المختارة. حاول مرة أخرى أو أرسل التقرير بدونها.';

  @override
  String get bugReportSendFailed =>
      'فشل إرسال تقرير الخطأ. حاول مرّة أخرى لاحقًا.';

  @override
  String get featureRequestSendRequest => 'إرسال الطلب';

  @override
  String get featureRequestSubjectHint => 'ملخّص قصير لفكرتك';

  @override
  String get featureRequestDescriptionRequiredLabel => 'ماذا تودّ؟ *';

  @override
  String get featureRequestDescriptionHint => 'صِف الميزة التي تريدها';

  @override
  String get featureRequestUsefulnessLabel => 'كيف ستكون مفيدة؟';

  @override
  String get featureRequestUsefulnessHint =>
      'وضّح الفائدة التي ستقدّمها هذه الميزة';

  @override
  String get featureRequestWhenLabel => 'متى ستستخدمها؟';

  @override
  String get featureRequestWhenHint => 'صِف المواقف التي ستساعد فيها';

  @override
  String get featureRequestSuccessMessage =>
      'شكرًا لك! استلمنا طلب الميزة وسنراجعه.';

  @override
  String get featureRequestSendFailed =>
      'فشل إرسال طلب الميزة. حاول مرّة أخرى لاحقًا.';

  @override
  String get notificationFollowBack => 'متابعة بالمقابل';

  @override
  String get followingTitle => 'المتابَعون';

  @override
  String followingTitleForName(String displayName) {
    return 'متابَعو $displayName';
  }

  @override
  String get followingFailedToLoadList => 'فشل تحميل قائمة المتابَعين';

  @override
  String get followingEmptyTitle => 'لا تتابع أحدًا بعد';

  @override
  String get followersTitle => 'المتابِعون';

  @override
  String followersTitleForName(String displayName) {
    return 'متابِعو $displayName';
  }

  @override
  String get followersFailedToLoadList => 'فشل تحميل قائمة المتابعين';

  @override
  String get followersEmptyTitle => 'لا متابِعون بعد';

  @override
  String get followersUpdateFollowFailed =>
      'فشل تحديث حالة المتابعة. حاول مرّة أخرى.';

  @override
  String get followersSortSemanticLabel => 'ترتيب المتابِعين';

  @override
  String get followingSortSemanticLabel => 'ترتيب المتابَعين';

  @override
  String get followSortTitle => 'الترتيب حسب';

  @override
  String get followSortSmart => 'ذكي';

  @override
  String get followSortNewest => 'الأحدث أولاً';

  @override
  String get followSortOldest => 'الأقدم أولاً';

  @override
  String get newMessageTitle => 'رسالة جديدة';

  @override
  String get newMessageFindPeople => 'ابحث عن أشخاص';

  @override
  String get newMessageNoContacts => 'لا جهات اتصال.\nتابع الناس لتراهم هنا.';

  @override
  String get newMessageNoUsersFound => 'لم يُعثر على مستخدمين';

  @override
  String get newMessageNewGroup => 'مجموعة جديدة';

  @override
  String get newMessageStartChat => 'بدء المحادثة';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'هذا هو الحد الأقصى: $count شخص، بمن فيهم أنت.',
      many: 'هذا هو الحد الأقصى: $count شخصًا، بمن فيهم أنت.',
      few: 'هذا هو الحد الأقصى: $count أشخاص، بمن فيهم أنت.',
      two: 'هذا هو الحد الأقصى: شخصان، أحدهما أنت.',
      one: 'هذا هو الحد الأقصى: شخص واحد، وهو أنت.',
      zero: 'هذا هو الحد الأقصى: $count شخص، بمن فيهم أنت.',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'الحساب غير متاح';

  @override
  String get userNotAvailableBody => 'هذا الحساب غير متاح في الوقت الحالي.';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings =>
      'فشل حفظ الإعدادات. يرجى المحاولة مرّة أخرى.';

  @override
  String get blossomValidServerUrl =>
      'أدخل رابط خادم صالحًا (مثال: https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'تم حفظ إعدادات Blossom';

  @override
  String get blossomSaveTooltip => 'حفظ';

  @override
  String get blossomAboutTitle => 'عن Blossom';

  @override
  String get blossomAboutDescription =>
      'Blossom بروتوكول لتخزين الوسائط لامركزي يتيح لك رفع الفيديوهات إلى أي خادم متوافق. تُرفع الفيديوهات افتراضيًا إلى خادم Blossom الخاص بـ Divine. فعّل الخيار أدناه لاستخدام خادم مخصّص بدلًا من ذلك.';

  @override
  String get blossomUseCustomServer => 'استخدم خادم Blossom مخصّصًا';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      'ستُرفع الفيديوهات إلى خادم Blossom المخصّص';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      'تُرفع فيديوهاتك حاليًا إلى خادم Blossom الخاص بـ Divine';

  @override
  String get blossomCustomServerUrl => 'رابط خادم Blossom المخصّص';

  @override
  String get blossomCustomServerHelper => 'أدخل رابط خادم Blossom المخصّص';

  @override
  String get blossomPopularServers => 'خوادم Blossom الشائعة';

  @override
  String get blossomServerUrlMustUseHttps =>
      'يجب أن يستخدم رابط خادم Blossom https://';

  @override
  String get blueskyFailedToUpdateCrosspost => 'فشل تحديث إعداد النشر المتقاطع';

  @override
  String get blueskySignInRequired => 'سجّل الدخول لإدارة إعدادات Bluesky';

  @override
  String get blueskyPublishVideos => 'نشر الفيديوهات على Bluesky';

  @override
  String get blueskyEnabledSubtitle => 'ستُنشر فيديوهاتك على Bluesky';

  @override
  String get blueskyDisabledSubtitle => 'لن تُنشر فيديوهاتك على Bluesky';

  @override
  String get blueskyBackfillDisclosureTitle =>
      'سيتم نشر فيديوهاتك السابقة أيضًا';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'عند تفعيل هذا، سيبدأ Divine بإرسال فيديوهاتك الأقدم إلى Bluesky، من الأقدم أولًا، من دون استعجال حد اليوم.';

  @override
  String get blueskyHandle => 'معرّف Bluesky';

  @override
  String get blueskyDid => 'معرّف Bluesky DID';

  @override
  String get blueskyStatus => 'الحالة';

  @override
  String get blueskyStatusReady => 'تم تجهيز الحساب وهو جاهز';

  @override
  String get blueskyStatusPending => 'جاري تجهيز الحساب...';

  @override
  String get blueskyStatusFailed => 'فشل تجهيز الحساب';

  @override
  String get blueskyStatusDisabled => 'الحساب معطّل';

  @override
  String get blueskyStatusNotLinked => 'لا يوجد حساب Bluesky مرتبط';

  @override
  String get blueskyUsernameRequired =>
      'أعدّ معرّف divine.video قبل النشر على Bluesky';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'يتطلب النشر على Bluesky معرّفًا محجوزًا بصيغة username.divine.video.';

  @override
  String get blueskyUsernameSyncPending =>
      'تم حجز معرّف Divine الخاص بك. نحن نربطه بـ Bluesky — حاول مرة أخرى بعد قليل.';

  @override
  String get blueskyStatusUnavailableRetry =>
      'تعذّر علينا التحقق من معرّف Divine الخاص بك. حاول مرة أخرى.';

  @override
  String get blueskySetUpHandle => 'إعداد';

  @override
  String get blueskyTemporarilyUnavailable =>
      'النشر على Bluesky غير متاح مؤقتًا. حاول مرة أخرى.';

  @override
  String get searchSomethingWentWrong => 'حدث خطأ ما';

  @override
  String get searchTryAgain => 'حاول مجددًا';

  @override
  String get searchForLists => 'البحث عن قوائم';

  @override
  String get searchFindCuratedVideoLists => 'ابحث عن قوائم فيديو مختارة';

  @override
  String get searchEnterQuery => 'أدخل استعلام البحث';

  @override
  String get searchDiscoverSomethingInteresting =>
      'اكتشف شيئًا مثيرًا للاهتمام';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'الأشخاص';

  @override
  String get searchPeopleLoadingLabel => 'جارٍ تحميل نتائج الأشخاص';

  @override
  String get searchTagsSectionHeader => 'الوسوم';

  @override
  String get searchTagsLoadingLabel => 'جارٍ تحميل نتائج الوسوم';

  @override
  String get searchVideosSectionHeader => 'الفيديوهات';

  @override
  String get searchVideosLoadingLabel => 'جارٍ تحميل نتائج الفيديو';

  @override
  String get searchVideosSortOptionsLabel => 'ترتيب نتائج الفيديو';

  @override
  String get searchVideosSortTrending => 'الأكثر رواجًا';

  @override
  String get searchVideosSortLoops => 'الأكثر تكرارًا';

  @override
  String get searchVideosSortEngagement => 'الأكثر تفاعلاً';

  @override
  String get searchVideosSortRecent => 'الأحدث';

  @override
  String get searchListsSectionHeader => 'القوائم';

  @override
  String get searchListsLoadingLabel => 'جارٍ تحميل نتائج القوائم';

  @override
  String get cameraAgeRestriction =>
      'يجب أن يكون عمرك 16 عامًا أو أكثر لإنشاء محتوى';

  @override
  String get keyImportInsecureBunkerRelay =>
      'يجب أن يستخدم محول bunker بروتوكول wss:// (يُسمح بـ ws:// لـ localhost فقط)';

  @override
  String get timeNow => 'الآن';

  @override
  String timeShortMinutes(int count) {
    return '$count د';
  }

  @override
  String timeShortHours(int count) {
    return '$count س';
  }

  @override
  String timeShortDays(int count) {
    return '$count ي';
  }

  @override
  String timeShortWeeks(int count) {
    return '$count أ';
  }

  @override
  String timeShortMonths(int count) {
    return '$count ش';
  }

  @override
  String timeShortYears(int count) {
    return '$count سن';
  }

  @override
  String get timeVerboseNow => 'الآن';

  @override
  String timeAgo(String time) {
    return 'منذ $time';
  }

  @override
  String get timeToday => 'اليوم';

  @override
  String get timeYesterday => 'أمس';

  @override
  String get timeJustNow => 'الآن';

  @override
  String timeMinutesAgo(int count) {
    return 'منذ $count د';
  }

  @override
  String timeHoursAgo(int count) {
    return 'منذ $count س';
  }

  @override
  String timeDaysAgo(int count) {
    return 'منذ $count ي';
  }

  @override
  String get draftTimeJustNow => 'الآن';

  @override
  String get contentLabelNudity => 'عُري';

  @override
  String get contentLabelSexualContent => 'محتوى جنسي';

  @override
  String get contentLabelPornography => 'إباحية';

  @override
  String get contentLabelGraphicMedia => 'محتوى صادم';

  @override
  String get contentLabelViolence => 'عنف';

  @override
  String get contentLabelSelfHarm => 'إيذاء النفس/انتحار';

  @override
  String get contentLabelDrugUse => 'تعاطي المخدرات';

  @override
  String get contentLabelAlcohol => 'كحول';

  @override
  String get contentLabelTobacco => 'تبغ/تدخين';

  @override
  String get contentLabelGambling => 'قمار';

  @override
  String get contentLabelProfanity => 'ألفاظ بذيئة';

  @override
  String get contentLabelHateSpeech => 'خطاب كراهية';

  @override
  String get contentLabelHarassment => 'تحرّش';

  @override
  String get contentLabelFlashingLights => 'أضواء وامضة';

  @override
  String get contentLabelAiGenerated => 'محتوى مُولّد بالذكاء الاصطناعي';

  @override
  String get contentLabelDeepfake => 'Deepfake';

  @override
  String get contentLabelSpam => 'بريد مزعج';

  @override
  String get contentLabelScam => 'احتيال';

  @override
  String get contentLabelSpoiler => 'حرق أحداث';

  @override
  String get contentLabelMisleading => 'مُضلِّل';

  @override
  String get contentLabelSensitiveContent => 'محتوى حسّاس';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorName أعجب بفيديوك';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName أعجب بفيديو تمت الإشارة إليك فيه';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorName أعجبوا بتعليقك';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorName أعجب بتعليقك';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorName علّق على فيديوك';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorName بدأ بمتابعتك';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorName أشار إليك';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorName أعاد نشر فيديوك';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorName نشر مقطعًا جديدًا';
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
      other: '$count من مقاطعك',
      many: '$count من مقاطعك',
      few: '$count من مقاطعك',
      two: 'مقطعيك',
      one: 'مقطعك',
      zero: 'مقاطعك',
    );
    return 'أضاف $actorName $_temp0 إلى $listName';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorName ردّ على تعليقك';
  }

  @override
  String get notificationAndConnector => 'و';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count أشخاص آخرين',
      one: 'شخص آخر',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => 'لديك تحديث جديد';

  @override
  String get commentReplyToPrefix => 'رد:';

  @override
  String get commentsErrorLoadFailed => 'تعذّر تحميل التعليقات';

  @override
  String get commentsErrorNotAuthenticatedComment => 'سجّل الدخول للتعليق';

  @override
  String get commentsErrorPostCommentFailed => 'تعذّر نشر التعليق';

  @override
  String get commentsErrorPostReplyFailed => 'تعذّر نشر الرد';

  @override
  String get commentsErrorEditFailed => 'تعذّر تعديل التعليق';

  @override
  String get commentsErrorNotAuthenticatedInteract => 'سجّل الدخول للتفاعل';

  @override
  String get commentsErrorVoteFailed => 'تعذّر التصويت على التعليق';

  @override
  String get commentsErrorBlockFailed => 'تعذّر حظر المستخدم';

  @override
  String get commentsErrorDeleteFailed => 'تعذّر حذف التعليق';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تعليق',
      many: '$count تعليقًا',
      few: '$count تعليقات',
      two: 'تعليقان',
      one: 'تعليق واحد',
      zero: 'لا توجد تعليقات',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count جديد',
      many: '$count جديدًا',
      few: '$count جديدة',
      two: '$count جديدان',
      one: '$count جديد',
      zero: '$count جديد',
    );
    return '$_temp0';
  }

  @override
  String get commentsVideoReplyPending => 'جارٍ النشر…';

  @override
  String get commentsVideoReplyPendingSemanticLabel => 'يتم نشر ردك بالفيديو';

  @override
  String get commentsSortRecent => 'الأحدث';

  @override
  String get commentsSortTop => 'الأفضل';

  @override
  String get commentsSortSemanticLabel => 'ترتيب التعليقات';

  @override
  String get commentsHiddenToggleSemanticLabel => 'عرض التعليقات المخفية';

  @override
  String get commentsHiddenNotice =>
      'أُخفيت هذه التعليقات عمدًا من قِبل الصانع.';

  @override
  String get commentsHiddenNoticeOwner =>
      'أخفيت هذه التعليقات في Divine. قد تظل التطبيقات والمواقع الأخرى تعرضها، لذا أبلغ عن أي محتوى ضار.';

  @override
  String get commentHiddenReportPrompt =>
      'هل تريد الإبلاغ عن هذا التعليق أيضًا؟';

  @override
  String get commentHiddenReportAction => 'إبلاغ';

  @override
  String get commentHiddenByCreator => 'مخفي من قِبل الصانع';

  @override
  String get commentHiddenByYou => 'مخفي من قِبلك';

  @override
  String get commentOptionsHideLabel => 'إخفاء التعليق';

  @override
  String get commentOptionsHideSemanticLabel => 'إخفاء هذا التعليق على الفيديو';

  @override
  String get commentOptionsShowLabel => 'إظهار التعليق';

  @override
  String get commentOptionsShowSemanticLabel =>
      'إظهار هذا التعليق على الفيديو مجددًا';

  @override
  String get commentsErrorModerationFailed =>
      'تعذّر تحديث التعليقات المخفية. يُرجى المحاولة مرة أخرى.';

  @override
  String get commentReply => 'رد';

  @override
  String get commentReplySemanticLabel => 'الرد على التعليق';

  @override
  String get commentUpvoteLabel => 'تصويت مؤيد للتعليق';

  @override
  String get commentRemoveUpvoteLabel => 'إزالة التصويت المؤيد';

  @override
  String get commentDownvoteLabel => 'تصويت معارض للتعليق';

  @override
  String get commentRemoveDownvoteLabel => 'إزالة التصويت المعارض';

  @override
  String get commentsInputHint => 'أضف تعليقًا...';

  @override
  String get commentsInputHintEdit => 'عدّل التعليق...';

  @override
  String get commentsEmptyTitle => 'لا توجد تعليقات بعد';

  @override
  String get commentsEmptySubtitle => 'ابدأ الحفلة!';

  @override
  String get draftUntitled => 'بدون عنوان';

  @override
  String get contentWarningNone => 'بلا';

  @override
  String get textBackgroundNone => 'بلا';

  @override
  String get textBackgroundSolid => 'مُصمَت';

  @override
  String get textBackgroundHighlight => 'تمييز';

  @override
  String get textBackgroundTransparent => 'شفاف';

  @override
  String get textAlignLeft => 'يسار';

  @override
  String get textAlignRight => 'يمين';

  @override
  String get textAlignCenter => 'وسط';

  @override
  String get cameraPermissionWebUnsupportedTitle =>
      'الكاميرا غير مدعومة على الويب بعد';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'التقاط الكاميرا وتسجيلها غير متاحين في إصدار الويب بعد.';

  @override
  String get cameraPermissionBackToFeed => 'العودة إلى الخلاصة';

  @override
  String get cameraCouldNotStart => 'تعذّر تشغيل الكاميرا';

  @override
  String get cameraNotAllowedOnMac =>
      'يسجّل Divine بكاميرا Mac أو iPhone فقط.\nمع MacBook، يمكن فتح الغطاء. وإلا، يمكن تقريب iPhone ثم المحاولة مرة أخرى.';

  @override
  String get cameraUnsupportedPlatform =>
      'الكاميرا غير متاحة على هذه المنصة بعد.\nلا يزال بالإمكان تصفّح الفيديوهات ومشاهدتها.';

  @override
  String get cameraPermissionErrorTitle => 'خطأ في الأذونات';

  @override
  String get cameraPermissionErrorDescription =>
      'حدث خطأ أثناء التحقق من الأذونات.';

  @override
  String get cameraPermissionRetry => 'إعادة المحاولة';

  @override
  String get cameraPermissionAllowAccessTitle =>
      'السماح بالوصول إلى الكاميرا والميكروفون';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'يتيح لك هذا التقاط الفيديوهات وتعديلها مباشرة داخل التطبيق، ولا شيء أكثر.';

  @override
  String get cameraPermissionGoToSettings => 'الذهاب إلى الإعدادات';

  @override
  String get videoRecorderWhySixSecondsTitle => 'لماذا ست ثوانٍ؟';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      'المقاطع القصيرة تفسح المجال للتلقائية. يساعدك التنسيق المدته 6 ثوانٍ على التقاط اللحظات الأصيلة فور حدوثها.';

  @override
  String get videoRecorderWhySixSecondsButton => 'فهمت!';

  @override
  String get videoRecorderUploadTitle => 'لماذا لا يوجد رفع؟';

  @override
  String get videoRecorderUploadBody =>
      'ما تراه على Divine من صنع البشر: خام وملتقط في اللحظة. بعكس المنصات التي تسمح بمقاطع منتجة بشكل مكثف أو مولّدة بالذكاء الاصطناعي، نُعطي الأولوية لأصالة تجربة الكاميرا المباشرة.';

  @override
  String get videoRecorderUploadBodyDetail =>
      'بإبقاء عملية الإنشاء داخل التطبيق، يمكننا ضمان أن المحتوى حقيقي وغير معدّل بشكل أفضل. لا نفتح حاليًا عمليات الرفع من المعرض الخارجي لحماية تلك الأصالة والحفاظ على مجتمعنا خاليًا من المحتوى الاصطناعي قدر الإمكان.';

  @override
  String get videoRecorderUploadBodyCta =>
      'انتقل إلى Capture أو Classic لتصوير شيء حقيقي.';

  @override
  String get videoRecorderUploadLearnMore => 'تعرّف على آلية التحقق';

  @override
  String get videoRecorderAutosaveFoundTitle => 'وجدنا عملاً قيد التنفيذ';

  @override
  String get videoRecorderAutosaveFoundSubtitle =>
      'هل تريد المتابعة من حيث توقفت؟';

  @override
  String get videoRecorderAutosaveContinueButton => 'نعم، متابعة';

  @override
  String get videoRecorderAutosaveDiscardButton => 'لا، ابدأ فيديو جديد';

  @override
  String get videoRecorderAutosaveRestoreFailure => 'تعذر استعادة مسودتك';

  @override
  String get videoRecorderStopRecordingTooltip => 'إيقاف التسجيل';

  @override
  String get videoRecorderStartRecordingTooltip => 'بدء التسجيل';

  @override
  String get videoRecorderRecordingTapToStopLabel =>
      'جاري التسجيل. اضغط في أي مكان للإيقاف';

  @override
  String get videoRecorderTapToStartLabel => 'اضغط في أي مكان لبدء التسجيل';

  @override
  String get videoRecorderDeleteLastClipLabel => 'حذف آخر مقطع';

  @override
  String get videoRecorderSwitchCameraLabel => 'تبديل الكاميرا';

  @override
  String get videoRecorderToggleDualCameraLabel => 'التسجيل بالكاميرتين معًا';

  @override
  String get videoRecorderDualCameraSwapLabel => 'تبديل الكاميرتين';

  @override
  String get videoRecorderDualCameraShapeHint =>
      'التبديل بين الوضع الطولي والمربع';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return 'تكبير إلى $zoom×';
  }

  @override
  String get videoRecorderToggleGridLabel => 'تبديل الشبكة';

  @override
  String get videoRecorderSoundLockedHint =>
      'المقاطع متزامنة مع هذا الصوت. لاختيار صوت آخر، يجب حذفها أولًا.';

  @override
  String get videoRecorderClipDeletedMessage => 'تم نقل المقطع إلى المهملات';

  @override
  String get videoRecorderClipUndoLabel => 'تراجع';

  @override
  String get libraryTrashEmptyTitle => 'المهملات فارغة';

  @override
  String get libraryTrashEmptySubtitle =>
      'تبقى المقاطع المحذوفة هنا لمدة 30 يومًا قبل إزالتها نهائيًا.';

  @override
  String get libraryTrashRestoreLabel => 'استعادة';

  @override
  String get libraryTrashDeleteNowLabel => 'حذف الآن';

  @override
  String get libraryTrashEmptyAllLabel => 'إفراغ المهملات';

  @override
  String get libraryTrashDeleteConfirmTitle => 'هل تريد حذف المقطع الآن؟';

  @override
  String get libraryTrashDeleteConfirmMessage =>
      'سيؤدي هذا إلى إزالة المقطع من سلة المهملات فورًا.';

  @override
  String get libraryTrashEmptyConfirmTitle => 'إفراغ سلة المهملات؟';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقاطع',
      one: 'مقطع واحد',
    );
    return 'سيؤدي هذا إلى حذف $_temp0 نهائيًا من سلة المهملات فورًا.';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تمت استعادة $count مقطع',
      many: 'تمت استعادة $count مقطعًا',
      few: 'تمت استعادة $count مقاطع',
      two: 'تمت استعادة مقطعين',
      one: 'تمت استعادة المقطع',
      zero: 'لم تتم استعادة أي مقطع',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم حذف $count مقطع نهائيًا',
      many: 'تم حذف $count مقطعًا نهائيًا',
      few: 'تم حذف $count مقاطع نهائيًا',
      two: 'تم حذف مقطعين نهائيًا',
      one: 'تم حذف المقطع نهائيًا',
      zero: 'لم يُحذف أي مقطع نهائيًا',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => 'إغلاق مسجل الفيديو';

  @override
  String get videoRecorderContinueToEditorLabel => 'المتابعة إلى محرر الفيديو';

  @override
  String get videoRecorderCameraPreviewLabel => 'معاينة الكاميرا';

  @override
  String get videoRecorderCameraPreviewFocusHint => 'تركيز الكاميرا';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return 'التبديل إلى وضع $mode';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      'تعذّر إنشاء الفيديو. حاول مرة أخرى.';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تبقّت $count لقطة',
      many: 'تبقّت $count لقطة',
      few: 'تبقّت $count لقطات',
      two: 'تبقّت لقطتان',
      one: 'تبقّت لقطة واحدة',
      zero: 'لم تتبقَّ لقطات',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'تبديل الفلاش';

  @override
  String get videoRecorderCycleTimerLabel => 'تدوير المؤقت';

  @override
  String get videoRecorderToggleAspectRatioLabel =>
      'تبديل نسبة العرض إلى الارتفاع';

  @override
  String get videoRecorderRailFlashLabel => 'الفلاش';

  @override
  String get videoRecorderRailFlipLabel => 'قلب';

  @override
  String get videoRecorderRailAspectRatioLabel => 'نسبة الأبعاد';

  @override
  String get videoRecorderRailTimerLabel => 'المؤقت';

  @override
  String get videoRecorderRailGhostFrameLabel => 'الإطار الشبحي';

  @override
  String get videoRecorderGhostFrameOff => 'إيقاف';

  @override
  String get videoRecorderGhostFrameLastTake => 'اللقطة الأخيرة';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      'عرض نهاية اللقطة الأخيرة لمتابعة التصوير من النقطة نفسها.';

  @override
  String get videoRecorderGhostFrameLoopStart => 'بداية التكرار';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      'عرض الإطار الأول من الفيديو لإنهاء التصوير عليه وإغلاق التكرار بسلاسة.';

  @override
  String get videoRecorderRailDualCameraLabel => 'كاميرا مزدوجة';

  @override
  String get videoRecorderRailShowOptionsLabel => 'إظهار خيارات الكاميرا';

  @override
  String get videoRecorderRailHideOptionsLabel => 'إخفاء خيارات الكاميرا';

  @override
  String get videoRecorderOpenCameraSettingsLabel => 'فتح إعدادات الكاميرا';

  @override
  String get videoRecorderRailCameraSettingsLabel => 'الإعدادات';

  @override
  String get videoRecorderCameraSettingsTitle => 'إعدادات الكاميرا';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => 'المعاينة';

  @override
  String get videoRecorderCameraSettingsGridLabel => 'الشبكة';

  @override
  String get videoRecorderCameraSettingsGridHint =>
      'يعرض خطوطًا تقسم الصورة إلى أثلاث';

  @override
  String get videoRecorderCameraSettingsGridThirds => 'أثلاث';

  @override
  String get videoRecorderCameraSettingsGridHalves => 'أنصاف';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      'يعرض خطوطًا في المنتصف للشاشة المقسّمة';

  @override
  String get videoRecorderCameraSettingsGridQuarters => 'أرباع';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint =>
      'يعرض خطوطًا تقسم الصورة إلى أرباع';

  @override
  String get videoRecorderCameraSettingsGridSquares => 'مربعات';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint =>
      'يعرض شبكة دقيقة من المربعات الصغيرة';

  @override
  String get videoRecorderCameraSettingsLevelLabel => 'ميزان الاستواء';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'يعرض خطًا يتحول إلى الأخضر عندما تكون الكاميرا مستقيمة';

  @override
  String get videoRecorderCameraSettingsExposureSection => 'التعريض';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => 'السطوع';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel => 'قفل التعريض';

  @override
  String get videoRecorderCameraSettingsExposureLockHint =>
      'يُبقي السطوع ثابتًا من مقطع إلى آخر';

  @override
  String get videoRecorderCameraSettingsLowLightLabel =>
      'تعزيز الإضاءة المنخفضة';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      'يُضيء المشاهد المظلمة، لكن الفيديو قد يبدو متقطعًا فيها';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => 'حركة بطيئة';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => 'السرعة العادية';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => 'نصف السرعة';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter => 'ربع السرعة';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth => 'ثُمن السرعة';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed بمعدل $fps إطارًا في الثانية، بدون صوت';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      'غير متاح أثناء إضافة صوت';

  @override
  String get videoRecorderCameraSettingsModeAuto => 'تلقائي';

  @override
  String get videoRecorderCameraSettingsModeManual => 'يدوي';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel => 'التعريض اليدوي';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'ضبط ISO وسرعة الغالق يدويًا. يتوقف السطوع وتعزيز الإضاءة المنخفضة والفلاش التلقائي.';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => 'سرعة الغالق';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '1/$denominator من الثانية';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'التركيز';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel => 'قفل التركيز';

  @override
  String get videoRecorderCameraSettingsFocusLockHint =>
      'يُبقي التركيز على المسافة الحالية';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel => 'التركيز اليدوي';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'ضبط التركيز يدويًا. تظهر الحواف الحادة باللون الأحمر أثناء السحب.';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => 'المسافة';

  @override
  String get videoRecorderCameraSettingsFocusNear => 'قريب';

  @override
  String get videoRecorderCameraSettingsFocusFar => 'بعيد';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection =>
      'توازن اللون الأبيض';

  @override
  String get videoRecorderCameraSettingsLightLabel => 'الإضاءة';

  @override
  String get videoRecorderWhiteBalanceAuto => 'تلقائي';

  @override
  String get videoRecorderWhiteBalanceIncandescent => 'مصباح متوهج';

  @override
  String get videoRecorderWhiteBalanceFluorescent => 'فلورسنت';

  @override
  String get videoRecorderWhiteBalanceDaylight => 'ضوء النهار';

  @override
  String get videoRecorderWhiteBalanceCloudy => 'غائم';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel =>
      'قفل توازن اللون الأبيض';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'يُبقي الألوان ثابتة من مقطع إلى آخر';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      'يعمل مع الوضع التلقائي فقط';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'توازن اللون الأبيض اليدوي';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      'ضبط درجة حرارة اللون والصبغة يدويًا.';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'المظهر';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'يظهر في المحرّر، لا في المعاينة';

  @override
  String get videoRecorderFilterOriginal => 'الأصلي';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => 'إظهار الفلاتر';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      'اختر فلترًا بجانب زر التسجيل، أو اسحب على المعاينة';

  @override
  String get videoRecorderNextFilterAction => 'الفلتر التالي';

  @override
  String get videoRecorderPreviousFilterAction => 'الفلتر السابق';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'الفلتر: $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'الميكروفون';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => 'تلقائي';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'تختار الكاميرا الميكروفون';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'ميكروفون الهاتف';

  @override
  String get videoRecorderMicrophoneWired => 'سلكي';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'بلوتوث';

  @override
  String get videoRecorderMicrophoneBluetoothHint => 'بلوتوث، يسجّل بجودة أقل';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'إعادة تعيين الكل';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'يعود التعريض والتركيز وتوازن اللون الأبيض إلى الوضع التلقائي عند قلب الكاميرا أو إغلاقها.';

  @override
  String get videoRecorderStabilizationLabel => 'تثبيت الفيديو';

  @override
  String get videoRecorderStabilizationModeOff => 'إيقاف';

  @override
  String get videoRecorderStabilizationModeStandard => 'قياسي';

  @override
  String get videoRecorderStabilizationModeCinematic => 'سينمائي';

  @override
  String get videoRecorderStabilizationModeCinematicExtended => 'سينمائي موسّع';

  @override
  String get videoRecorderStabilizationModePreviewOptimized => 'محسّن للمعاينة';

  @override
  String get videoRecorderStabilizationModeLowLatency => 'زمن استجابة منخفض';

  @override
  String get videoRecorderStabilizationModeAuto => 'تلقائي';

  @override
  String get videoRecorderFlashValueOff => 'إيقاف';

  @override
  String get videoRecorderFlashValueOn => 'تشغيل';

  @override
  String get videoRecorderFlashValueAuto => 'تلقائي';

  @override
  String get videoRecorderTimerValueOff => 'إيقاف';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3 ثوانٍ';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5 ثوانٍ';

  @override
  String get videoRecorderTimerValueTenSeconds => '10 ثوانٍ';

  @override
  String get videoRecorderAspectRatioValueSquare => 'مربع';

  @override
  String get videoRecorderAspectRatioValueVertical => 'عمودي';

  @override
  String get videoRecorderCameraValueFront => 'الكاميرا الأمامية';

  @override
  String get videoRecorderCameraValueBack => 'الكاميرا الخلفية';

  @override
  String get videoRecorderLibraryEmptyLabel => 'مكتبة المقاطع، لا توجد مقاطع';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'فتح مكتبة المقاطع، $clipCount مقاطع',
      one: 'فتح مكتبة المقاطع، مقطع واحد',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'فتح مكتبة الحركة الإيقافية، $frameCount إطار',
      many: 'فتح مكتبة الحركة الإيقافية، $frameCount إطارًا',
      few: 'فتح مكتبة الحركة الإيقافية، $frameCount إطارات',
      two: 'فتح مكتبة الحركة الإيقافية، إطاران',
      one: 'فتح مكتبة الحركة الإيقافية، إطار واحد',
      zero: 'فتح مكتبة الحركة الإيقافية',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'الكاميرا';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'فتح الكاميرا';

  @override
  String get videoEditorLibraryLabel => 'المكتبة';

  @override
  String get videoEditorTextLabel => 'النص';

  @override
  String get videoEditorDrawLabel => 'رسم';

  @override
  String get videoEditorCensorLabel => 'حجب';

  @override
  String get videoEditorBlurLabel => 'تمويه';

  @override
  String get videoEditorFilterLabel => 'فلتر';

  @override
  String get videoEditorTuneLabel => 'ضبط';

  @override
  String get videoEditorEffectsLabel => 'تأثيرات';

  @override
  String get videoEditorOpenEffectsSemanticLabel => 'فتح محرر التأثيرات';

  @override
  String get videoEditorEffectNone => 'بلا';

  @override
  String get videoEditorEffectGlitch => 'تشويش';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => 'بكسلة';

  @override
  String get videoEditorEffectRgbSplit => 'فصل RGB';

  @override
  String get videoEditorEffectTvStatic => 'ضوضاء';

  @override
  String get videoEditorEffectPixelPulse => 'نبض البكسل';

  @override
  String get videoEditorEffectOldFilm => 'فيلم قديم';

  @override
  String get videoEditorEffectStrobe => 'ستروب';

  @override
  String get videoEditorEffectNegativeFlash => 'وميض نيجاتيف';

  @override
  String get videoEditorEffectVignette => 'تعتيم الحواف';

  @override
  String get videoEditorEffectBlockGlitch => 'تشويش مربعات';

  @override
  String get videoEditorEffectFilmGrain => 'حبيبات الفيلم';

  @override
  String get videoEditorEffectSignalInterference => 'تداخل الإشارة';

  @override
  String get videoEditorEffectCrt => 'شاشة CRT';

  @override
  String get videoEditorEffectShake => 'اهتزاز';

  @override
  String get videoEditorEffectZoomPulse => 'نبض التكبير';

  @override
  String get videoEditorEffectMirror => 'مرآة';

  @override
  String get videoEditorEffectKaleidoscope => 'مشكال';

  @override
  String get videoEditorEffectSplitScreen => 'شاشة مقسّمة';

  @override
  String get videoEditorEffectWave => 'موجة';

  @override
  String get videoEditorEffectGlow => 'توهج';

  @override
  String get videoEditorEffectEcho => 'صدى';

  @override
  String get videoEditorEffectTimeSplit => 'انقسام الزمن';

  @override
  String get videoEditorEffectTimeMirror => 'مرآة الزمن';

  @override
  String get videoEditorEffectLenticular => 'بطاقة متغيرة الصورة';

  @override
  String get videoEditorEffectLongExposure => 'تعريض طويل';

  @override
  String get videoEditorEffectMotionOnly => 'الحركة فقط';

  @override
  String get videoEditorEffectStutter => 'تقطّع';

  @override
  String get videoEditorEffectTimeWarp => 'التواء الزمن';

  @override
  String get videoEditorEffectCloneTrail => 'أثر النسخ';

  @override
  String get videoEditorEffectTapeRewind => 'ترجيع الشريط';

  @override
  String get videoEditorEffectDatamosh => 'داتاموش';

  @override
  String get videoEditorEffectPixelSort => 'فرز البكسلات';

  @override
  String get videoEditorEffectDeepFried => 'ميم مقلي';

  @override
  String get videoEditorEffectPixelStretch => 'تمطيط البكسلات';

  @override
  String get videoEditorEffectFisheye => 'عين السمكة';

  @override
  String get videoEditorEffectPinch => 'ضغط للداخل';

  @override
  String get videoEditorEffectDrops => 'قطرات';

  @override
  String get videoEditorEffectLightLeak => 'تسرّب الضوء';

  @override
  String get videoEditorEffectLightRays => 'أشعة الضوء';

  @override
  String get videoEditorEffectAnamorphic => 'أنامورفيك';

  @override
  String get videoEditorEffectPrism => 'منشور';

  @override
  String get videoEditorEffectWindowLight => 'ضوء النافذة';

  @override
  String get videoEditorEffectSpotlight => 'بقعة ضوء';

  @override
  String get videoEditorEffectDisco => 'ديسكو';

  @override
  String get videoEditorEffectLaser => 'ليزر';

  @override
  String get videoEditorEffectLightning => 'برق';

  @override
  String get videoEditorEffectLensFlare => 'وهج العدسة';

  @override
  String get videoEditorEffectPoliceLights => 'أضواء الشرطة';

  @override
  String get videoEditorEffectAurora => 'الشفق القطبي';

  @override
  String get videoEditorEffectFirelight => 'ضوء النار';

  @override
  String get videoEditorEffectBlackLight => 'ضوء أسود';

  @override
  String get videoEditorEffectInstantPhoto => 'صورة فورية';

  @override
  String get videoEditorEffectWebcam => 'كاميرا ويب 2005';

  @override
  String get videoEditorEffectBrokenScreen => 'شاشة مكسورة';

  @override
  String get videoEditorEffectDigitalRain => 'مطر رقمي';

  @override
  String get videoEditorEffectChalkboard => 'سبّورة';

  @override
  String get videoEditorEffectUnderwater => 'تحت الماء';

  @override
  String get videoEditorEffectBlackHole => 'ثقب أسود';

  @override
  String get videoEditorEffectInsectEye => 'عين حشرة';

  @override
  String get videoEditorEffectStarGlint => 'بريق نجمي';

  @override
  String get videoEditorEffectTilt3d => 'ميلان ثلاثي الأبعاد';

  @override
  String get videoEditorEffectFrozenWindow => 'نافذة متجمدة';

  @override
  String get videoEditorEffectPixelDust => 'غبار البكسل';

  @override
  String get videoEditorEffectRobotVision => 'رؤية الروبوت';

  @override
  String get videoEditorEffectKnitted => 'حياكة صوفية';

  @override
  String get videoEditorEffectLineRelief => 'نقش الخطوط';

  @override
  String get videoEditorEffectFunhouseMirror => 'مرآة مضحكة';

  @override
  String get videoEditorEffectMirrorLake => 'بحيرة المرآة';

  @override
  String get videoEditorEffectFrost => 'أزهار الصقيع';

  @override
  String get videoEditorEffectNeonFrame => 'إطار نيون';

  @override
  String get videoEditorEffectPassingCar => 'سيارة عابرة';

  @override
  String get videoEditorEffectPhotoRain => 'مطر الصور';

  @override
  String get videoEditorEffectScratchArt => 'فن الخدش';

  @override
  String get videoEditorEffectVinyl => 'أسطوانة فينيل';

  @override
  String get videoEditorEffectSandstorm => 'عاصفة رملية';

  @override
  String get videoEditorEffectSnow => 'ثلج';

  @override
  String get videoEditorEffectConfetti => 'قصاصات ملوّنة';

  @override
  String get videoEditorEffectHearts => 'قلوب';

  @override
  String get videoEditorEffectSparkles => 'بريق';

  @override
  String get videoEditorEffectRain => 'مطر';

  @override
  String get videoEditorEffectLeaves => 'أوراق الخريف';

  @override
  String get videoEditorEffectBlossoms => 'بتلات';

  @override
  String get videoEditorEffectBubbles => 'فقاعات';

  @override
  String get videoEditorEffectBokeh => 'بوكيه';

  @override
  String get videoEditorEffectMusicNotes => 'نوتات';

  @override
  String get videoEditorEffectStars => 'نجوم';

  @override
  String get videoEditorEffectFireflies => 'يراعات';

  @override
  String get videoEditorEffectEmbers => 'جمر';

  @override
  String get videoEditorEffectMoney => 'نقود';

  @override
  String get videoEditorEffectBalloons => 'بالونات';

  @override
  String get videoEditorEffectEmojiRain => 'مطر الإيموجي';

  @override
  String get videoEditorEffectFireworks => 'ألعاب نارية';

  @override
  String get videoEditorEffectFog => 'ضباب';

  @override
  String get videoEditorEffectButterflies => 'فراشات';

  @override
  String get videoEditorEffectFlames => 'لهب';

  @override
  String get videoEditorEffectShootingStars => 'شهب';

  @override
  String get videoEditorEffectPaperPlanes => 'طائرات ورقية';

  @override
  String get videoEditorEffectStreamers => 'أشرطة ورقية';

  @override
  String get videoEditorEffectDandelions => 'بذور الهندباء';

  @override
  String get videoEditorEffectBats => 'خفافيش';

  @override
  String get videoEditorEffectStarFlight => 'رحلة بين النجوم';

  @override
  String get videoEditorEffectColorPowder => 'بودرة ملونة';

  @override
  String get videoEditorEffectTiltShift => 'منظر مصغّر';

  @override
  String get videoEditorEffectZoomBlur => 'تمويه التكبير';

  @override
  String get videoEditorEffectSpinBlur => 'تمويه الدوران';

  @override
  String get videoEditorEffectHandheldSway => 'تمايل الكاميرا اليدوية';

  @override
  String get videoEditorEffectSpeedLines => 'خطوط السرعة';

  @override
  String get videoEditorEffectShockwave => 'موجة صدمية';

  @override
  String get videoEditorEffectSubwoofer => 'مضخم الجهير';

  @override
  String get videoEditorEffectHeartbeat => 'نبض القلب';

  @override
  String get videoEditorEffectSlowZoom => 'تكبير بطيء';

  @override
  String get videoEditorEffectPlasma => 'بلازما';

  @override
  String get videoEditorEffectEnergyWave => 'موجة طاقة';

  @override
  String get videoEditorEffectSmokeBurst => 'انفجار دخان';

  @override
  String get videoEditorEffectComic => 'رسوم مصوّرة';

  @override
  String get videoEditorEffectSwirl => 'دوّامة';

  @override
  String get videoEditorEffectRipple => 'تموّج';

  @override
  String get videoEditorEffectFlutedGlass => 'زجاج مضلّع';

  @override
  String get videoEditorEffectFrostedGlass => 'زجاج مصنفر';

  @override
  String get videoEditorEffectTunnel => 'نفق';

  @override
  String get videoEditorEffectSpiralTunnel => 'نفق حلزوني';

  @override
  String get videoEditorEffectHeatHaze => 'سراب حراري';

  @override
  String get videoEditorEffectShatteredGlass => 'زجاج محطّم';

  @override
  String get videoEditorEffectTinyPlanet => 'كوكب صغير';

  @override
  String get videoEditorEffectEightBit => '8 بت';

  @override
  String get videoEditorEffectAnaglyph => 'نظارات ثلاثية الأبعاد';

  @override
  String get videoEditorEffectCamcorder => 'كاميرا فيديو';

  @override
  String get videoEditorEffectHandheld => 'شاشة جهاز ألعاب محمول';

  @override
  String get videoEditorEffectFilmBurn => 'احتراق الفيلم';

  @override
  String get videoEditorEffectLedWall => 'شاشة LED عملاقة';

  @override
  String get videoEditorEffectCctv => 'كاميرا مراقبة';

  @override
  String get videoEditorEffectRiso => 'طباعة ريسو';

  @override
  String get videoEditorEffectPopArt => 'فن البوب';

  @override
  String get videoEditorEffectPaperCut => 'ورق مقصوص';

  @override
  String get videoEditorEffectCrossStitch => 'تطريز متصالب';

  @override
  String get videoEditorEffectBricks => 'مكعبات البناء';

  @override
  String get videoEditorEffectWatercolor => 'ألوان مائية';

  @override
  String get videoEditorEffectOilPaint => 'ألوان زيتية';

  @override
  String get videoEditorEffectPencilSketch => 'رسم بالرصاص';

  @override
  String get videoEditorEffectNeonEdges => 'حواف نيون';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => 'زجاج معشّق';

  @override
  String get videoEditorEffectThermal => 'تصوير حراري';

  @override
  String get videoEditorEffectNightVision => 'رؤية ليلية';

  @override
  String get videoEditorEffectXRay => 'أشعة سينية';

  @override
  String get videoEditorEffectHologram => 'هولوغرام';

  @override
  String get videoEditorEffectEmboss => 'نقش بارز';

  @override
  String get videoEditorEffectBlueprint => 'مخطط أزرق';

  @override
  String get videoEditorEffectTealOrange => 'تيل وبرتقالي';

  @override
  String get videoEditorEffectWarmFilm => 'فيلم دافئ';

  @override
  String get videoEditorEffectSlideFilm => 'فيلم شرائح';

  @override
  String get videoEditorEffectCoolFilm => 'فيلم بارد';

  @override
  String get videoEditorEffectMatte => 'مطفأ';

  @override
  String get videoEditorEffectBleachBypass => 'تجاوز التبييض';

  @override
  String get videoEditorEffectCrossProcess => 'معالجة متقاطعة';

  @override
  String get videoEditorEffectGoldenHour => 'الساعة الذهبية';

  @override
  String get videoEditorEffectMoonlight => 'ضوء القمر';

  @override
  String get videoEditorEffectSilver => 'فضي';

  @override
  String get videoEditorEffectInfrared => 'أشعة تحت الحمراء';

  @override
  String get videoEditorEffectHorror => 'رعب';

  @override
  String get videoEditorEffectColorSplash => 'رشّة لون';

  @override
  String get videoEditorEffectCyberpunk => 'سايبربانك';

  @override
  String get videoEditorEffectVaporwave => 'فيبورويف';

  @override
  String get videoEditorEffectRainbowCycle => 'دورة قوس قزح';

  @override
  String get videoEditorEffectCategoryRetro => 'ريترو';

  @override
  String get videoEditorEffectCategoryArt => 'فن';

  @override
  String get videoEditorEffectCategoryGlitch => 'تشويش';

  @override
  String get videoEditorEffectCategoryDistort => 'تشويه';

  @override
  String get videoEditorEffectCategoryLight => 'إضاءة';

  @override
  String get videoEditorEffectCategoryMotion => 'حركة';

  @override
  String get videoEditorEffectCategoryTime => 'الزمن';

  @override
  String get videoEditorEffectCategoryParticles => 'جزيئات';

  @override
  String get videoEditorEffectCategoryLooks => 'إطلالات';

  @override
  String get videoEditorEffectCategoryIntro => 'مقدمة';

  @override
  String get videoEditorEffectCategoryOutro => 'خاتمة';

  @override
  String get videoEditorEffectCategoryFavorites => 'المفضلة';

  @override
  String get videoEditorEffectCategoryOnVideo => 'في هذا الفيديو';

  @override
  String get videoEditorEffectCategoryRecent => 'المستخدمة مؤخرًا';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return 'إضافة $effect إلى المفضلة';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return 'إزالة $effect من المفضلة';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return 'تمت إضافة $effect إلى المفضلة';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return 'تمت إزالة $effect من المفضلة';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      'تعذّر تحديث مفضلتك. حاول مرة أخرى.';

  @override
  String get videoEditorEffectShapeFadeColor =>
      'لون التلاشي، من الأسود إلى الأبيض';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'نعومة الحافة';

  @override
  String get videoEditorEffectShapeCinemaBars => 'عدد الأشرطة';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'عدد الطيات';

  @override
  String get videoEditorEffectShapeFocusBlur => 'قوة التمويه';

  @override
  String get videoEditorEffectShapeTvGlow => 'حجم التوهج';

  @override
  String get videoEditorEffectShapeCountdownWear => 'تآكل الفيلم';

  @override
  String get videoEditorEffectShapeGlitchBlocks =>
      'شكل المربعات، من مربعات إلى شرائط';

  @override
  String get videoEditorEffectShapePixelateSize => 'حجم البكسل';

  @override
  String get videoEditorEffectShapeShutterBlades => 'عدد الشفرات';

  @override
  String get videoEditorEffectShapeBlindsSlats => 'عدد الشرائح';

  @override
  String get videoEditorEffectShapeInkDrops => 'عدد قطرات الحبر';

  @override
  String get videoEditorEffectShapeZipperTeeth => 'حجم الأسنان';

  @override
  String get videoEditorEffectShapeFogDensity => 'كثافة الضباب';

  @override
  String get videoEditorEffectShapeWipes => 'عدد المسحات';

  @override
  String get videoEditorEffectShapeFlakeSize => 'حجم رقائق الثلج';

  @override
  String get videoEditorEffectShapeCoinSize => 'حجم العملة';

  @override
  String get videoEditorEffectShapeBalloonSize => 'حجم البالونات';

  @override
  String get videoEditorEffectShapeCloudSize => 'حجم الغيوم';

  @override
  String get videoEditorEffectShapePetalSize => 'حجم البتلات';

  @override
  String get videoEditorEffectFadeIn => 'ظهور تدريجي';

  @override
  String get videoEditorEffectFadeOut => 'اختفاء تدريجي';

  @override
  String get videoEditorEffectCircleOpen => 'فتح دائري';

  @override
  String get videoEditorEffectCircleClose => 'إغلاق دائري';

  @override
  String get videoEditorEffectCinemaOpen => 'فتح سينمائي';

  @override
  String get videoEditorEffectCinemaClose => 'إغلاق سينمائي';

  @override
  String get videoEditorEffectCurtainOpen => 'فتح الستارة';

  @override
  String get videoEditorEffectCurtainClose => 'إغلاق الستارة';

  @override
  String get videoEditorEffectFocusIn => 'وضوح تدريجي';

  @override
  String get videoEditorEffectFocusOut => 'تمويه تدريجي';

  @override
  String get videoEditorEffectTvOn => 'تشغيل التلفاز';

  @override
  String get videoEditorEffectTvOff => 'إطفاء التلفاز';

  @override
  String get videoEditorEffectCountdown => 'العدّ التنازلي';

  @override
  String get videoEditorEffectGlitchIn => 'دخول بالتشويش';

  @override
  String get videoEditorEffectGlitchOut => 'خروج بالتشويش';

  @override
  String get videoEditorEffectPixelateIn => 'دخول بالبكسلة';

  @override
  String get videoEditorEffectPixelateOut => 'خروج بالبكسلة';

  @override
  String get videoEditorEffectShutterOpen => 'فتح الغالق';

  @override
  String get videoEditorEffectShutterClose => 'إغلاق الغالق';

  @override
  String get videoEditorEffectBlindsOpen => 'فتح الستارة الفينيسية';

  @override
  String get videoEditorEffectBlindsClose => 'إغلاق الستارة الفينيسية';

  @override
  String get videoEditorEffectEyesOpen => 'فتح العينين';

  @override
  String get videoEditorEffectEyesClose => 'إغماض العينين';

  @override
  String get videoEditorEffectInkIn => 'دخول بالحبر';

  @override
  String get videoEditorEffectInkOut => 'خروج بالحبر';

  @override
  String get videoEditorEffectZipperOpen => 'فتح السحّاب';

  @override
  String get videoEditorEffectZipperClose => 'إغلاق السحّاب';

  @override
  String get videoEditorEffectBurnIn => 'دخول بالاحتراق';

  @override
  String get videoEditorEffectBurnOut => 'خروج بالاحتراق';

  @override
  String get videoEditorEffectFoggyGlass => 'زجاج مغبّش';

  @override
  String get videoEditorEffectFoggedUp => 'تغبّش الزجاج';

  @override
  String get videoEditorEffectSnowWiper => 'ماسحة الثلج';

  @override
  String get videoEditorEffectSnowedIn => 'مغطى بالثلج';

  @override
  String get videoEditorEffectDayNight => 'ليل ونهار';

  @override
  String get videoEditorEffectFourSeasons => 'الفصول الأربعة';

  @override
  String get videoEditorEffectCube => 'مكعب';

  @override
  String get videoEditorEffectBurningMotion => 'حركة مشتعلة';

  @override
  String get videoEditorEffectEmojiMosaic => 'فسيفساء الإيموجي';

  @override
  String get videoEditorEffectSandDrawing => 'رسم على الرمل';

  @override
  String get videoEditorEffectSnowCover => 'غطاء ثلجي';

  @override
  String get videoEditorEffectSparkler => 'شمعة شرر';

  @override
  String get videoEditorEffectGhosts => 'أشباح';

  @override
  String get videoEditorEffectEndlessZoom => 'تكبير لا نهائي';

  @override
  String get videoEditorEffectZoetrope => 'زوتروب';

  @override
  String get videoEditorEffectDoodleNotebook => 'دفتر خربشات';

  @override
  String get videoEditorEffectHeartBokeh => 'بوكيه القلوب';

  @override
  String get videoEditorEffectConfettiCannon => 'مدفع قصاصات ملوّنة';

  @override
  String get videoEditorEffectScratchOff => 'كشط';

  @override
  String get videoEditorEffectScratchCard => 'بطاقة كشط';

  @override
  String get videoEditorEffectBalloonsAway => 'بالونات تطير';

  @override
  String get videoEditorEffectBalloonWall => 'جدار بالونات';

  @override
  String get videoEditorEffectCloudsPart => 'انقشاع الغيوم';

  @override
  String get videoEditorEffectCloudsClose => 'تلبّد الغيوم';

  @override
  String get videoEditorEffectPetalsAway => 'بتلات متطايرة';

  @override
  String get videoEditorEffectRosePetals => 'بتلات ورد';

  @override
  String get videoEditorFilterCategoryNatural => 'طبيعي';

  @override
  String get videoEditorFilterCategoryVibrant => 'حيوي';

  @override
  String get videoEditorFilterCategoryWarm => 'دافئ';

  @override
  String get videoEditorFilterCategoryCool => 'بارد';

  @override
  String get videoEditorFilterCategoryVintage => 'عتيق';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'أبيض وأسود';

  @override
  String get videoEditorFilterCategoryTints => 'ألوان';

  @override
  String get videoEditorEffectSearchHint => 'البحث في التأثيرات';

  @override
  String get videoEditorEffectSearchNoResults =>
      'لم نعثر على تأثيرات. جرّب كلمة أخرى.';

  @override
  String get videoEditorFilterSearchHint => 'البحث في الفلاتر';

  @override
  String get videoEditorFilterSearchNoResults =>
      'لم نعثر على فلاتر. جرّب كلمة أخرى.';

  @override
  String get videoEditorPickerSearchClose => 'إغلاق البحث';

  @override
  String get videoEditorFilterSettingsOpen => 'إعدادات الفلتر';

  @override
  String get videoEditorFilterLightTitle => 'الإضاءة';

  @override
  String get videoEditorFilterLightReset => 'إعادة ضبط الإضاءة';

  @override
  String get videoEditorFilterColorReset => 'إعادة ضبط اللون';

  @override
  String get videoEditorFilterOverlayTitle => 'التراكب';

  @override
  String get videoEditorFilterOverlayReset => 'إعادة ضبط التراكب';

  @override
  String get videoEditorFilterCastTitle => 'مسحة لونية';

  @override
  String get videoEditorFilterCastReset => 'إعادة ضبط المسحة اللونية';

  @override
  String get videoEditorFilterBalanceTitle => 'توازن الألوان';

  @override
  String get videoEditorFilterBalanceReset => 'إعادة ضبط توازن الألوان';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => 'العدد';

  @override
  String get videoEditorDropsSizeLabel => 'الحجم';

  @override
  String get videoEditorDropsSpeedLabel => 'السرعة';

  @override
  String get videoEditorDropsFrostLabel => 'زجاج مصنفر';

  @override
  String get videoEditorDropsFringesLabel => 'حواف ملونة';

  @override
  String get videoEditorDropsShuffle => 'خلط';

  @override
  String get videoEditorEffectsTimeReplaced =>
      'تأثير زمني واحد أو داتاموش في كل مرة. تأثيران معًا سيبدوان مختلفين بعد التصدير، لذلك استبدلنا التأثير الآخر هنا.';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      'تأثير زمني واحد أو داتاموش في كل مرة. تأثيران معًا سيبدوان مختلفين بعد التصدير.';

  @override
  String get videoEditorEffectsOnBeat => 'على الإيقاع';

  @override
  String get videoEditorEffectsOnBeatFinding => 'جارٍ البحث عن الإيقاع…';

  @override
  String get videoEditorEffectsOnBeatNoBeat =>
      'لا يوجد إيقاع ثابت في هذا الصوت';

  @override
  String get videoEditorEffectsOnBeatNoSound =>
      'إضافة موسيقى أو تشغيل صوت أحد المقاطع';

  @override
  String get videoEditorEffectsFollowSound => 'اتبع الصوت';

  @override
  String get videoEditorEffectsFollowSoundOff => 'إيقاف';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'الكل';

  @override
  String get videoEditorEffectsFollowSoundBass => 'الجهير';

  @override
  String get videoEditorEffectsFollowSoundMids => 'المتوسطات';

  @override
  String get videoEditorEffectsFollowSoundHighs => 'الحادّة';

  @override
  String get videoEditorEffectsFollowSoundListening =>
      'جارٍ الاستماع إلى الصوت…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'تعذّرت قراءة الصوت، لذا سيبقى التأثير ثابتًا';

  @override
  String get videoEditorEffectSettingsOpen => 'إعدادات التأثير';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return 'الإعدادات: $effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds ث';
  }

  @override
  String get videoEditorEffectHitDuration => 'المدة';

  @override
  String get videoEditorEffectHitRepeat => 'تكرار';

  @override
  String get videoEditorEffectHitOnce =>
      'مرة واحدة، حيث يبدأ التأثير على الخط الزمني';

  @override
  String get videoEditorEffectHitInterval => 'الفاصل';

  @override
  String get videoEditorEffectLookTitle => 'المظهر';

  @override
  String get videoEditorEffectHitHorizontal => 'الموضع الأفقي';

  @override
  String get videoEditorEffectHitVertical => 'الموضع العمودي';

  @override
  String get videoEditorEffectHitReach => 'المدى';

  @override
  String get videoEditorEffectHitShake => 'الاهتزاز';

  @override
  String get videoEditorEffectHitPunch => 'دفعة التكبير';

  @override
  String get videoEditorEffectLookReset => 'إعادة ضبط المظهر';

  @override
  String get videoEditorEffectTimingTitle => 'التوقيت';

  @override
  String get videoEditorEffectTimingReset => 'إعادة ضبط التوقيت';

  @override
  String get videoEditorEffectMotionTitle => 'الحركة';

  @override
  String get videoEditorEffectMotionReset => 'إعادة ضبط الحركة';

  @override
  String get videoEditorEffectSettingFocus => 'التركيز';

  @override
  String get videoEditorEffectSettingWidth => 'العرض';

  @override
  String get videoEditorEffectSettingDirection => 'الاتجاه';

  @override
  String get videoEditorEffectSettingHorizontal => 'أفقي';

  @override
  String get videoEditorEffectSettingVertical => 'عمودي';

  @override
  String get videoEditorEffectSettingClockwise => 'مع عقارب الساعة';

  @override
  String get videoEditorEffectSettingAnticlockwise => 'عكس عقارب الساعة';

  @override
  String get videoEditorEffectSettingZoomIn => 'تكبير';

  @override
  String get videoEditorEffectSettingZoomOut => 'تصغير';

  @override
  String get videoEditorEffectSettingSpacing => 'التباعد';

  @override
  String get videoEditorEffectSettingAngle => 'الزاوية';

  @override
  String get videoEditorEffectSettingHue => 'درجة اللون';

  @override
  String get videoEditorEffectSettingLength => 'الطول';

  @override
  String get videoEditorEffectSettingSensitivity => 'الحساسية';

  @override
  String get videoEditorEffectSettingPosition => 'الموضع';

  @override
  String get videoEditorEffectSettingWind => 'الرياح';

  @override
  String get videoEditorEffectSettingDotSize => 'حجم النقاط';

  @override
  String get videoEditorEffectSettingOutline => 'الحدود';

  @override
  String get videoEditorEffectSettingDepth => 'العمق';

  @override
  String get videoEditorEffectSettingLevels => 'المستويات';

  @override
  String get videoEditorEffectSettingPixelSize => 'حجم البكسل';

  @override
  String get videoEditorEffectSettingOffset => 'الإزاحة';

  @override
  String get videoEditorEffectSettingBrushSize => 'حجم الفرشاة';

  @override
  String get videoEditorEffectSettingDensity => 'الكثافة';

  @override
  String get videoEditorEffectSettingGrain => 'الحبيبات';

  @override
  String get videoEditorEffectSettingGrid => 'الشبكة';

  @override
  String get videoEditorEffectSettingLayers => 'الطبقات';

  @override
  String get videoEditorEffectSettingShadow => 'الظل';

  @override
  String get videoEditorEffectSettingFirstInk => 'الحبر الأول';

  @override
  String get videoEditorEffectSettingSecondInk => 'الحبر الثاني';

  @override
  String get videoEditorEffectSettingLeftLight => 'الضوء الأيسر';

  @override
  String get videoEditorEffectSettingRightLight => 'الضوء الأيمن';

  @override
  String get videoEditorEffectSettingColors => 'الألوان';

  @override
  String get videoEditorEffectSettingOriginalColors => 'الأصلية';

  @override
  String get videoEditorEffectSettingSingleColor => 'لون واحد';

  @override
  String get videoEditorEffectSettingDelay => 'التأخير';

  @override
  String get videoEditorEffectSettingDown => 'للأسفل';

  @override
  String get videoEditorEffectSettingUp => 'للأعلى';

  @override
  String get videoEditorEffectSettingRight => 'لليمين';

  @override
  String get videoEditorEffectSettingLeft => 'لليسار';

  @override
  String get videoEditorEffectSettingFrequency => 'التكرار';

  @override
  String get videoEditorEffectSettingDistance => 'المسافة';

  @override
  String get videoEditorEffectSettingScanlines => 'خطوط المسح';

  @override
  String get videoEditorEffectSettingGrainSize => 'حجم الحبيبات';

  @override
  String get videoEditorEffectSettingSepia => 'البني الداكن';

  @override
  String get videoEditorEffectSettingFlicker => 'الوميض';

  @override
  String get videoEditorEffectSettingGlow => 'التوهج';

  @override
  String get videoEditorEffectSettingVignette => 'تعتيم الحواف';

  @override
  String get videoEditorEffectSettingTempo => 'الإيقاع';

  @override
  String get videoEditorEffectSettingWavelength => 'طول الموجة';

  @override
  String get videoEditorEffectSettingRecLight => 'REC الوامض';

  @override
  String get videoEditorEffectSettingDateStamp => 'ختم التاريخ';

  @override
  String get videoEditorEffectSettingDate => 'التاريخ';

  @override
  String get videoEditorEffectSettingDateFormat => 'التنسيق';

  @override
  String get videoEditorEffectSettingTime => 'الوقت';

  @override
  String get videoEditorEffectSettingLightShade => 'الدرجة الفاتحة';

  @override
  String get videoEditorEffectSettingDarkShade => 'الدرجة الداكنة';

  @override
  String get videoEditorEffectSettingRange => 'النطاق';

  @override
  String get videoEditorEffectSettingSoftness => 'النعومة';

  @override
  String get videoEditorEffectSettingShape => 'الشكل';

  @override
  String get videoEditorEffectSettingLoop => 'رمز اللانهاية';

  @override
  String get videoEditorEffectSettingEmoji => 'إيموجي';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'المزيد من الإيموجي';

  @override
  String get videoEditorEffectSettingRoll => 'الميلان';

  @override
  String get videoEditorEffectSettingStrength => 'القوة';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect على الإيقاع';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel => 'فتح محرر التعديلات';

  @override
  String get videoEditorTuneBrightness => 'السطوع';

  @override
  String get videoEditorTuneContrast => 'التباين';

  @override
  String get videoEditorTuneSaturation => 'التشبع';

  @override
  String get videoEditorTuneExposure => 'التعريض';

  @override
  String get videoEditorTuneHue => 'تدرج اللون';

  @override
  String get videoEditorTuneTemperature => 'درجة الحرارة';

  @override
  String get videoEditorTuneTint => 'الصبغة';

  @override
  String get videoEditorTuneFade => 'التلاشي';

  @override
  String get videoEditorTuneHighlights => 'الإبرازات';

  @override
  String get videoEditorTuneShadows => 'الظلال';

  @override
  String get videoEditorTuneVibrance => 'الحيوية';

  @override
  String get videoEditorTuneSharpen => 'الحدة';

  @override
  String get videoEditorTuneColor => 'الألوان';

  @override
  String get videoEditorTuneCurve => 'المنحنى';

  @override
  String get videoEditorTuneLightness => 'الإضاءة';

  @override
  String get videoEditorTuneColorRed => 'أحمر';

  @override
  String get videoEditorTuneColorOrange => 'برتقالي';

  @override
  String get videoEditorTuneColorYellow => 'أصفر';

  @override
  String get videoEditorTuneColorGreen => 'أخضر';

  @override
  String get videoEditorTuneColorAqua => 'أزرق مخضر';

  @override
  String get videoEditorTuneColorBlue => 'أزرق';

  @override
  String get videoEditorTuneColorPurple => 'بنفسجي';

  @override
  String get videoEditorTuneColorMagenta => 'أرجواني';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => 'الأسود';

  @override
  String get videoEditorTuneCurveMidtones => 'الدرجات المتوسطة';

  @override
  String get videoEditorTuneCurveWhites => 'الأبيض';

  @override
  String get videoEditorTuneChanged => 'تم التغيير';

  @override
  String get videoEditorAudioLabel => 'الصوت';

  @override
  String get videoEditorAddTitle => 'إضافة';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'فتح المكتبة';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'فتح محرر الصوت';

  @override
  String get videoEditorCaptionsLabel => 'الترجمات';

  @override
  String get videoEditorOpenCaptionsSemanticLabel => 'فتح محرر الترجمات';

  @override
  String get videoEditorCaptionsStyleTab => 'النمط';

  @override
  String get videoEditorCaptionsCcOnly => 'CC فقط';

  @override
  String get videoEditorCaptionsCcOnlyHint =>
      'يمكن للمشاهدين تشغيل الترجمات وإيقافها.';

  @override
  String get videoEditorCaptionsBurnedInHint =>
      'الترجمات جزء من الفيديو وتظهر دائمًا.';

  @override
  String get videoEditorCaptionsCueStart => 'البداية';

  @override
  String get videoEditorCaptionsCueEnd => 'النهاية';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel => 'الموضع في الفيديو';

  @override
  String get videoEditorCaptionsPresetCustom => 'مخصص';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'نمط مخصص';

  @override
  String get videoEditorCaptionsCustomApply => 'تطبيق';

  @override
  String get videoEditorCaptionsCustomFont => 'الخط';

  @override
  String get videoEditorCaptionsCustomTextColor => 'لون النص';

  @override
  String get videoEditorCaptionsCustomBackground => 'الخلفية';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => 'لون الخلفية';

  @override
  String get videoEditorCaptionsCustomHighlightColor => 'لون التمييز';

  @override
  String get videoEditorCaptionsCustomAnimation => 'الحركة';

  @override
  String get videoEditorCaptionsAnimationNone => 'بلا';

  @override
  String get videoEditorCaptionsAnimationFade => 'تلاشٍ';

  @override
  String get videoEditorCaptionsAnimationPop => 'ظهور';

  @override
  String get videoEditorCaptionsAnimationSpring => 'نابض';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'كاريوكي';

  @override
  String get videoEditorCaptionsEditTitle => 'الترجمات';

  @override
  String get videoEditorCaptionsGeneratingTitle => 'نستمع الآن…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle =>
      'نحوّل صوتك إلى اقتراحات ترجمة.';

  @override
  String get videoEditorCaptionsReadyAnnouncement => 'الترجمات جاهزة';

  @override
  String get videoEditorCaptionsNoSpeechTitle => 'لم نسمع أي كلام';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle =>
      'لا يزال بإمكانك كتابة الترجمات بنفسك.';

  @override
  String get videoEditorCaptionsUnavailableTitle =>
      'التعرف على الكلام غير متاح على هذا الجهاز';

  @override
  String get videoEditorCaptionsUnavailableSubtitle =>
      'يمكنك كتابة الترجمات بنفسك.';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle =>
      'التعرف على الكلام غير مسموح به';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      'فعّله من الإعدادات أو اكتب الترجمات بنفسك.';

  @override
  String get videoEditorCaptionsFailedTitle => 'لم ينجح التفريغ هذه المرة';

  @override
  String get videoEditorCaptionsFailedSubtitle => 'يمكنك كتابة الترجمات بنفسك.';

  @override
  String get videoEditorCaptionsStartEmptyButton => 'سأكتب الترجمات بنفسي';

  @override
  String get videoEditorCaptionsAddCue => 'إضافة ترجمة';

  @override
  String get videoEditorCaptionsCueTextHint => 'نص الترجمة';

  @override
  String get videoEditorCaptionsDeleteTrack => 'إزالة كل الترجمات';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle => 'إزالة الترجمات؟';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'سيُفقد كل النص والتوقيتات.';

  @override
  String get videoEditorCaptionsCloseSemanticLabel => 'إغلاق محرر الترجمات';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => 'تأكيد الترجمات';

  @override
  String get videoEditorCaptionsPresetTitle => 'أسلوب الترجمات';

  @override
  String get videoEditorCaptionsPresetSaved => 'المحفوظة';

  @override
  String get videoEditorCaptionsSavedStylesTitle => 'الأنماط المحفوظة';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent => 'حفظ النمط الحالي';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'لم يُحفظ أي نمط بعد. بعد إعداد نمط مخصص، يمكن حفظه هنا لإعادة استخدام المظهر في الفيديو التالي.';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed =>
      'تعذّر تحميل أنماطك المحفوظة.';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'اسم النمط';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'حفظ النمط';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => 'حفظ';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle => 'إعادة تسمية النمط';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => 'إعادة التسمية';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return 'حذف \"$name\"؟';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'الترجمات التي تستخدم هذا النمط بالفعل تحتفظ بمظهرها.';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return 'تطبيق $name';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return 'خيارات إضافية لـ $name';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return 'السحب لإعادة ترتيب $name';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return 'تم الحفظ باسم \"$name\"';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed => 'تعذّر حفظ النمط.';

  @override
  String get videoEditorTitleStylesLabel => 'الأنماط';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel =>
      'الأنماط المحفوظة لهذا النص';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'لم يُحفظ أي نمط بعد. بعد تنسيق النص كما تريد، يمكن حفظ المظهر هنا لإعادة استخدامه في الفيديو التالي.';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'النصوص التي تستخدم هذا النمط بالفعل تحتفظ بمظهرها.';

  @override
  String get videoEditorEffectStylesTitle => 'أنماط التأثيرات';

  @override
  String get videoEditorEffectStylesReadyMade => 'جاهزة';

  @override
  String get videoEditorEffectStyleHomeVideo => 'فيديو منزلي';

  @override
  String get videoEditorEffectStyleSilentMovie => 'فيلم صامت';

  @override
  String get videoEditorEffectStyleDaydream => 'حلم يقظة';

  @override
  String get videoEditorEffectStyleSummerEvening => 'أمسية صيفية';

  @override
  String get videoEditorEffectStyleClubNight => 'ليلة في النادي';

  @override
  String get videoEditorEffectStyleNeonRain => 'مطر نيون';

  @override
  String get videoEditorEffectStyleHauntedNight => 'ليلة مسكونة';

  @override
  String get videoEditorEffectStyleComicAction => 'أكشن كوميكس';

  @override
  String get videoEditorEffectStylesSaveCurrent => 'حفظ تأثيرات هذا الفيديو';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'تطبيق نمط يستبدل تأثيرات هذا الفيديو، ويمكن استعادتها بالتراجع.';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'يجب إضافة تأثير إلى هذا الفيديو أولًا، ثم حفظ المظهر هنا.';

  @override
  String get videoEditorEffectStylesEmpty =>
      'لم يُحفظ أي نمط بعد. يمكن حفظ مزيج التأثيرات هنا لمنح الفيديو التالي المظهر نفسه بلمسة واحدة.';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'الفيديوهات التي تستخدم هذا النمط بالفعل تحتفظ بتأثيراتها.';

  @override
  String get videoEditorCaptionsPresetClassic => 'كلاسيكي';

  @override
  String get videoEditorCaptionsPresetKaraoke => 'كاريوكي';

  @override
  String get videoEditorCaptionsPresetPop => 'بوب';

  @override
  String get videoEditorCaptionsPresetZoom => 'Zoom';

  @override
  String get videoEditorCaptionsPresetSpring => 'نابض';

  @override
  String get videoEditorCaptionsPresetMono => 'أحادي';

  @override
  String get videoEditorCaptionsPresetHeadline => 'عنوان';

  @override
  String get videoEditorCaptionsPresetTypewriter => 'آلة كاتبة';

  @override
  String get videoEditorCaptionsPresetMarker => 'قلم تحديد';

  @override
  String get videoEditorCaptionsPresetScript => 'خط مزخرف';

  @override
  String get videoEditorCaptionsPresetRetro => 'ريترو';

  @override
  String get videoEditorCaptionsPresetElegant => 'أنيق';

  @override
  String get videoEditorCaptionsPresetBubble => 'فقاعة';

  @override
  String get videoEditorCaptionsPresetNeon => 'نيون';

  @override
  String get videoEditorCaptionsPresetBold => 'عريض';

  @override
  String get videoEditorCaptionsPresetDreamy => 'حالم';

  @override
  String get videoEditorCaptionsPresetOcean => 'محيط';

  @override
  String get videoEditorCaptionsPresetSunny => 'مشمس';

  @override
  String get videoEditorCaptionsPresetHandwritten => 'خط اليد';

  @override
  String get videoEditorCaptionsPresetSerif => 'سيريف';

  @override
  String get videoEditorCaptionsPresetStamp => 'ختم';

  @override
  String get videoEditorCaptionsPresetOutline => 'محدد';

  @override
  String get videoEditorCaptionsPresetSpotlight => 'بقعة ضوء';

  @override
  String get videoEditorCaptionsPresetHype => 'حماس';

  @override
  String get videoEditorCaptionsPresetMinimal => 'بسيط';

  @override
  String get videoEditorCaptionsPresetHighlighter => 'قلم فسفوري';

  @override
  String get videoEditorCaptionsPresetGlow => 'توهج';

  @override
  String get videoEditorCaptionsPresetComic => 'كوميك';

  @override
  String get videoEditorCaptionsPresetCandy => 'حلوى';

  @override
  String get videoEditorCaptionsPresetArcade => 'أركيد';

  @override
  String get videoEditorCaptionsPresetCinema => 'سينما';

  @override
  String get videoEditorCaptionsPresetWordBox => 'مربع الكلمة';

  @override
  String get videoEditorCaptionsPresetWordPop => 'كلمة بارزة';

  @override
  String get videoEditorCaptionsPresetSingAlong => 'غناء جماعي';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'ملقّن';

  @override
  String get videoEditorCaptionsPresetOneWord => 'كلمة واحدة';

  @override
  String get videoEditorCaptionsPresetTyping => 'أثناء الكتابة';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'أصفر سينمائي';

  @override
  String get videoEditorCaptionsPresetTerminal => 'طرفية';

  @override
  String get videoEditorOpenTextSemanticLabel => 'فتح محرر النص';

  @override
  String get videoEditorOpenDrawSemanticLabel => 'فتح محرر الرسم';

  @override
  String get videoEditorOpenBlurSemanticLabel =>
      'موّه جزءًا من الفيديو أو حوّله إلى بكسلات';

  @override
  String get videoEditorOpenFilterSemanticLabel => 'فتح محرر الفلاتر';

  @override
  String get videoEditorOpenStickerSemanticLabel => 'فتح محرر الملصقات';

  @override
  String get videoEditorAudioVisualizerLabel => 'مرئيات الصوت';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      'إضافة مرئيات تتحرك مع الصوت';

  @override
  String get videoEditorAudioVisualizerColorLabel => 'لون مرئيات الصوت';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'أشرطة';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'مرآة';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'موجة';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'دائرة';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'صوت';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'كتل';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'فقاعة';

  @override
  String get videoEditorAudioVisualizerAdd => 'إضافة مرئيات الصوت';

  @override
  String get videoEditorAudioVisualizerDensityLabel => 'الكثافة';

  @override
  String get videoEditorAudioVisualizerDensityFewer => 'أقل';

  @override
  String get videoEditorAudioVisualizerDensityMore => 'أكثر';

  @override
  String get videoEditorAudioVisualizerReactionLabel => 'الاستجابة';

  @override
  String get videoEditorAudioVisualizerReactionCalm => 'هادئة';

  @override
  String get videoEditorAudioVisualizerReactionLively => 'حيوية';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'عرض الأشرطة';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => 'رفيعة';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => 'عريضة';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'إيقاع تجريبي';

  @override
  String get videoEditorSaveDraftTitle => 'حفظ المسودة؟';

  @override
  String get videoEditorSaveDraftSubtitle =>
      'احفظ تعديلاتك لاحقًا، أو تجاهلها واخرج من المحرر.';

  @override
  String get videoEditorSaveDraftButton => 'حفظ المسودة';

  @override
  String get videoEditorDiscardChangesButton => 'تجاهل التغييرات';

  @override
  String get videoEditorKeepEditingButton => 'مواصلة التحرير';

  @override
  String get videoEditorDeleteLayerDropZone => 'منطقة إسقاط لحذف الطبقة';

  @override
  String get videoEditorReleaseToDeleteLayer => 'أفلت لحذف الطبقة';

  @override
  String get videoEditorDoneLabel => 'تم';

  @override
  String get videoEditorPlayPauseSemanticLabel =>
      'تشغيل الفيديو أو إيقافه مؤقتًا';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return 'موضع التقسيم غير صالح. يجب أن يكون كل مقطع $minDurationMs مللي ثانية على الأقل.';
  }

  @override
  String get videoEditorSaveSelectedClip => 'حفظ المقطع المحدد';

  @override
  String get videoEditorSaveClip => 'حفظ المقطع';

  @override
  String get videoEditorClipSavedSuccess => 'تم حفظ المقطع في المكتبة';

  @override
  String get videoEditorClipSaveFailed => 'فشل حفظ المقطع';

  @override
  String get videoEditorColorPickerSemanticLabel => 'منتقي الألوان';

  @override
  String get videoEditorUndoSemanticLabel => 'تراجع';

  @override
  String get videoEditorRedoSemanticLabel => 'إعادة';

  @override
  String get videoEditorTextColorSemanticLabel => 'لون النص';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'محاذاة النص';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'خلفية النص';

  @override
  String get videoEditorTextDontWrap => 'بدون التفاف';

  @override
  String get videoEditorTextWrapAtEdges => 'التفاف عند الحواف';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'نمط النص';

  @override
  String get videoEditorTextOutline => 'الحد الخارجي';

  @override
  String get videoEditorTextOutlineThickness => 'سُمك الحد الخارجي';

  @override
  String get videoEditorTextOutlineColor => 'لون الحد الخارجي';

  @override
  String get videoEditorTextShadow => 'الظل';

  @override
  String get videoEditorTextShadowStrength => 'قوة الظل';

  @override
  String get videoEditorTextShadowColor => 'لون الظل';

  @override
  String get videoEditorTextLook => 'التأثير';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'لمعان';

  @override
  String get videoEditorTextLookHollow => 'مفرّغ';

  @override
  String get videoEditorTextLookChrome => 'كروم';

  @override
  String get videoEditorTextLookBreathe => 'تنفّس';

  @override
  String get videoEditorTextLookEclipse => 'كسوف';

  @override
  String get videoEditorTextLookOnFire => 'مشتعل';

  @override
  String get videoEditorTextLookGold => 'ذهبي';

  @override
  String get videoEditorTextLookFillUp => 'امتلاء';

  @override
  String get videoEditorTextLookDrip => 'تقطّر';

  @override
  String get videoEditorTextLookPixel => 'بكسل';

  @override
  String get videoEditorTextLookJelly => 'هلام';

  @override
  String get videoEditorTextLookZoomTrail => 'أثر التكبير';

  @override
  String get videoEditorTextLookSnowedIn => 'ثلجي';

  @override
  String get videoEditorTextLookDancing => 'راقص';

  @override
  String get videoEditorTextLookScramble => 'مبعثر';

  @override
  String get videoEditorTextLookLava => 'حمم';

  @override
  String get videoEditorTextLookCodeRain => 'مطر الأكواد';

  @override
  String get videoEditorTextLookSplitFlap => 'لوحة قلّابة';

  @override
  String get videoEditorTextLookEarthquake => 'زلزال';

  @override
  String get videoEditorTextLookShatter => 'شظايا';

  @override
  String get videoEditorTextLookCoinFlip => 'رمي العملة';

  @override
  String get videoEditorTextLookDomino => 'دومينو';

  @override
  String get videoEditorTextLookOnStrings => 'على خيوط';

  @override
  String get videoEditorTextLookRansomNote => 'قصاصات';

  @override
  String get videoEditorTextLookMagnifier => 'عدسة مكبّرة';

  @override
  String get videoEditorTextLookLeopard => 'نمر';

  @override
  String get videoEditorTextLookDiscoBall => 'كرة ديسكو';

  @override
  String get videoEditorTextLookSprayPaint => 'بخّاخ ألوان';

  @override
  String get videoEditorTextLookSynthwave => 'سينث ويف';

  @override
  String get videoEditorTextLookTumble => 'تساقط';

  @override
  String get videoEditorTextLookBlownAway => 'مع الريح';

  @override
  String get videoEditorTextLookGooglyEyes => 'عيون متحركة';

  @override
  String get videoEditorTextLookLittleLegs => 'أرجل صغيرة';

  @override
  String get videoEditorTextLookRedacted => 'محجوب';

  @override
  String get videoEditorTextLookClouds => 'غيوم';

  @override
  String get videoEditorTextLookWordTiles => 'قطع الحروف';

  @override
  String get videoEditorTextLookSparkler => 'شمعة شرر';

  @override
  String get videoEditorTextLookContourLines => 'خطوط الارتفاع';

  @override
  String get videoEditorTextLookSlotMachine => 'آلة الحظ';

  @override
  String get videoEditorTextLookPopcorn => 'فشار';

  @override
  String get videoEditorTextLookWhirlwind => 'زوبعة';

  @override
  String get videoEditorTextLookParachutes => 'مظلات';

  @override
  String get videoEditorTextLookStrength => 'قوة التأثير';

  @override
  String get videoEditorTextLineHeight => 'ارتفاع السطر';

  @override
  String get videoEditorTextLetterSpacing => 'تباعد الأحرف';

  @override
  String get videoEditorTextBold => 'غامق';

  @override
  String get videoEditorTextItalic => 'مائل';

  @override
  String get videoEditorTextUnderline => 'تسطير';

  @override
  String get videoEditorTextStrikethrough => 'يتوسطه خط';

  @override
  String get videoEditorTextUppercase => 'أحرف كبيرة';

  @override
  String get videoEditorTextCurve => 'انحناء';

  @override
  String get videoEditorTextStyleFormat => 'التنسيق';

  @override
  String get videoEditorTextThickness => 'السُمك';

  @override
  String get videoEditorTextStrength => 'القوة';

  @override
  String get videoEditorTextStyleInUse => 'قيد الاستخدام';

  @override
  String get videoEditorTextFillSolid => 'لون واحد';

  @override
  String get videoEditorTextFillGradient => 'تدرّج';

  @override
  String get videoEditorTextGradientPresets => 'إعدادات جاهزة';

  @override
  String get videoEditorTextGradientColors => 'الألوان';

  @override
  String get videoEditorTextGradientAddColor => 'إضافة لون';

  @override
  String get videoEditorTextGradientRemoveColor => 'إزالة آخر لون';

  @override
  String get videoEditorTextGradientSunset => 'غروب الشمس';

  @override
  String get videoEditorTextGradientOcean => 'محيط';

  @override
  String get videoEditorTextGradientRainbow => 'قوس قزح';

  @override
  String get videoEditorTextGradientMint => 'نعناع';

  @override
  String get videoEditorTextGradientCandy => 'حلوى';

  @override
  String get videoEditorTextGradientAurora => 'شفق قطبي';

  @override
  String get videoEditorTextGradientLeftToRight => 'من اليسار إلى اليمين';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight =>
      'من أعلى اليسار إلى أسفل اليمين';

  @override
  String get videoEditorTextGradientTopToBottom => 'من الأعلى إلى الأسفل';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft =>
      'من أعلى اليمين إلى أسفل اليسار';

  @override
  String get videoEditorTextGradientRightToLeft => 'من اليمين إلى اليسار';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft =>
      'من أسفل اليمين إلى أعلى اليسار';

  @override
  String get videoEditorTextGradientBottomToTop => 'من الأسفل إلى الأعلى';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight =>
      'من أسفل اليسار إلى أعلى اليمين';

  @override
  String get videoEditorFontSemanticLabel => 'الخط';

  @override
  String get videoEditorFontCategorySans => 'بلا زوائد';

  @override
  String get videoEditorFontCategoryHeadline => 'عناوين';

  @override
  String get videoEditorFontCategoryScript => 'خطوط يدوية ومزخرفة';

  @override
  String get videoEditorFontCategorySerif => 'بزوائد';

  @override
  String get videoEditorFontCategoryEffect => 'إطار وتأثيرات';

  @override
  String get videoEditorFontCategoryMono => 'مونو وتقنية';

  @override
  String get videoEditorFontCategoryThemed => 'حسب المناسبة';

  @override
  String get videoEditorFontCategoryOtherScripts => 'أنظمة كتابة أخرى';

  @override
  String get videoEditorStickerCategoryParty => 'الحفلات والموسيقى';

  @override
  String get videoEditorStickerCategoryHands => 'الأيدي والوجوه';

  @override
  String get videoEditorStickerCategoryRetro => 'ريترو وتقنية';

  @override
  String get videoEditorStickerCategoryTravel => 'الرياضة والسفر';

  @override
  String get videoEditorStickerCategorySigns => 'اللافتات';

  @override
  String get videoEditorStickerCategoryEveryday => 'الحياة اليومية والجمال';

  @override
  String get videoEditorNoStickersFound => 'لم يتم العثور على ملصقات';

  @override
  String get videoEditorNoStickersAvailable => 'لا توجد ملصقات متاحة';

  @override
  String get videoEditorFailedLoadStickers => 'فشل تحميل الملصقات';

  @override
  String get videoEditorVoiceOverLabel => 'تعليق صوتي';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return 'تسجيل $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel => 'تسجيل تعليق صوتي';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel => 'بدء التسجيل';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => 'إيقاف التسجيل';

  @override
  String get videoEditorVoiceOverHint =>
      'انقر للتسجيل. أضِف أي عدد من اللقطات تريده.';

  @override
  String get videoEditorCensorHint => 'اسحب فوق ما تريد إخفاءه.';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تسجيلات',
      one: 'تسجيل واحد',
      zero: 'لا توجد تسجيلات بعد',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => 'حذف آخر تسجيل';

  @override
  String get videoEditorVoiceOverPermissionTitle =>
      'يلزم الوصول إلى الميكروفون';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'اسمح بالوصول إلى الميكروفون لتسجيل تعليق صوتي.';

  @override
  String get videoEditorVoiceOverOpenSettings => 'فتح الإعدادات';

  @override
  String get videoEditorVoiceOverRecordingStarted => 'بدأ التسجيل';

  @override
  String get videoEditorVoiceOverRecordingSaved => 'تم حفظ التسجيل';

  @override
  String get videoEditorVoiceOverTooLong => 'التسجيل أطول من الفيديو الخاص بك';

  @override
  String get videoEditorPlaySemanticLabel => 'تشغيل';

  @override
  String get videoEditorPauseSemanticLabel => 'إيقاف مؤقت';

  @override
  String get videoEditorVolumeSemanticLabel => 'ضبط مستوى الصوت';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return 'مستوى الصوت $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => 'اسحب للضبط';

  @override
  String get videoEditorDetachLabel => 'فصل';

  @override
  String get videoEditorDetachSemanticLabel =>
      'فصل المقطع المحدد عن الجدول الزمني';

  @override
  String get videoEditorDetachTitle => 'فصل المقطع';

  @override
  String get videoEditorDetachDescription =>
      'ينتقل المقطع إلى اللوحة ويمكن وضعه في أي مكان. ما الذي يشغل مكانه على الجدول الزمني؟';

  @override
  String get videoEditorDetachReplaceRemove => 'لا شيء';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'سد الفجوة: كل ما بعده يبدأ أبكر.';

  @override
  String get videoEditorDetachReplaceColor => 'لون';

  @override
  String get videoEditorDetachReplaceColorDetail =>
      'إظهار لون ثابت طوال مدة المقطع.';

  @override
  String get videoEditorDetachReplaceImage => 'صورة';

  @override
  String get videoEditorDetachReplaceImageDetail =>
      'التقاط صورة ثابتة تشغل مكانه.';

  @override
  String get videoEditorDetachedClipLabel => 'مقطع مفصول';

  @override
  String get videoEditorDetachProgressLabel => 'جارٍ فصل مقطعك…';

  @override
  String get videoEditorDetachFailed =>
      'تعذّر فصل هذا المقطع. الجدول الزمني كما هو دون تغيير.';

  @override
  String get videoEditorFreezeFrameLabel => 'تجميد';

  @override
  String get videoEditorFreezeFrameSemanticLabel =>
      'تجميد الإطار عند رأس التشغيل';

  @override
  String get videoEditorFreezeFrameProgressLabel => 'جارٍ تجميد الإطار…';

  @override
  String get videoEditorFreezeFrameFailed =>
      'تعذّر تجميد هذا الإطار. الجدول الزمني كما هو دون تغيير.';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'انقل رأس التشغيل إلى المقطع المحدد لتجميد إطار.';

  @override
  String get videoEditorDetachImagePickFailed => 'تعذّر تحميل هذه الصورة.';

  @override
  String get videoEditorReattachLabel => 'إرجاع';

  @override
  String get videoEditorReattachSemanticLabel =>
      'إرجاع المقطع المحدد إلى الجدول الزمني';

  @override
  String get videoEditorBackdropLabel => 'الخلفية';

  @override
  String get videoEditorBackdropSemanticLabel =>
      'تغيير الخلفية التي تشغل هذا المكان';

  @override
  String get videoEditorBackdropTitle => 'تغيير الخلفية';

  @override
  String get videoEditorBackdropDescription =>
      'يحتفظ هذا المكان بصورة ثابتة طوال مدة المقطع الذي فصلته. ماذا تريد أن يعرض؟';

  @override
  String get videoEditorBackdropColorDetail =>
      'اختر لونًا ثابتًا، أو عدّل اللون الحالي.';

  @override
  String get videoEditorBackdropImageDetail => 'التقط صورة جديدة تشغل المكان.';

  @override
  String get videoEditorBackdropProgressLabel => 'جارٍ تغيير الخلفية…';

  @override
  String get videoEditorBackdropFailed =>
      'تعذّر تغيير هذه الخلفية. المكان ما زال يحتفظ بالخلفية السابقة.';

  @override
  String get videoEditorChromaKeyLabel => 'قناع اللون';

  @override
  String get videoEditorChromaKeyTitle => 'قناع اللون';

  @override
  String get videoEditorChromaKeySemanticLabel => 'ضبط قناع اللون لهذا المقطع';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel =>
      'تجاهل تغييرات قناع اللون';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel => 'تطبيق قناع اللون';

  @override
  String get videoEditorOpacityLabel => 'العتامة';

  @override
  String get videoEditorOpacitySemanticLabel => 'ضبط مدى شفافية الطبقة المحددة';

  @override
  String get videoEditorBlendLabel => 'مزج';

  @override
  String get videoEditorBlendSemanticLabel =>
      'امزج الطبقة المحددة مع الفيديو الموجود أسفلها';

  @override
  String get videoEditorBlendModeNormal => 'عادي';

  @override
  String get videoEditorBlendModeMultiply => 'ضرب';

  @override
  String get videoEditorBlendModeScreen => 'شاشة';

  @override
  String get videoEditorBlendModeOverlay => 'تراكب';

  @override
  String get videoEditorBlendModeSoftLight => 'ضوء ناعم';

  @override
  String get videoEditorBlendModeDarken => 'تعتيم';

  @override
  String get videoEditorBlendModeLighten => 'تفتيح';

  @override
  String get videoEditorBlendModeAdd => 'إضافة';

  @override
  String get videoEditorBlendModeDifference => 'الفرق';

  @override
  String get videoEditorShapeMaskLabel => 'قناع الشكل';

  @override
  String get videoEditorShapeMaskSemanticLabel => 'عرض العنصر المحدد داخل شكل';

  @override
  String get videoEditorShapeMaskHint =>
      'السحب لتحريك الشكل، والقرص بإصبعين لتغيير حجمه أو تدويره، أو سحب مقبض لمدّه.';

  @override
  String get videoEditorShapeMaskNone => 'بلا';

  @override
  String get videoEditorShapeMaskCustom => 'مخصص';

  @override
  String get videoEditorShapeMaskDrawHint => 'النقر لوضع نقاط حول المنطقة.';

  @override
  String get videoEditorShapeMaskCloseHint =>
      'النقر على النقطة الأولى لإغلاق الشكل.';

  @override
  String get videoEditorShapeMaskPointsHint =>
      'سحب نقطة لتحريكها، أو سحب دائرة صغيرة لإضافة نقطة.';

  @override
  String get videoEditorShapeMaskDeletePoint => 'حذف النقطة';

  @override
  String get videoEditorShapeMaskCircle => 'دائرة';

  @override
  String get videoEditorShapeMaskRectangle => 'مستطيل';

  @override
  String get videoEditorShapeMaskHeart => 'قلب';

  @override
  String get videoEditorShapeMaskStar => 'نجمة';

  @override
  String get videoEditorShapeMaskTriangle => 'مثلث';

  @override
  String get videoEditorShapeMaskDiamond => 'معيّن';

  @override
  String get videoEditorShapeMaskHexagon => 'سداسي';

  @override
  String get videoEditorShapeMaskSpeechBubble => 'فقاعة';

  @override
  String get videoEditorShapeMaskLinear => 'خطي';

  @override
  String get videoEditorShapeMaskInvert => 'عكس';

  @override
  String get videoEditorShapeMaskSoftnessLabel => 'النعومة';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'حادة';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'ناعمة';

  @override
  String get videoEditorShapeMaskCornersLabel => 'الزوايا';

  @override
  String get videoEditorShapeMaskCornersSquare => 'مربعة';

  @override
  String get videoEditorShapeMaskCornersRound => 'مستديرة';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'إضافة إطار رئيسي، ثم تحريك رأس التشغيل، ثم فتح القناع مرة أخرى لتحريك الشكل أو تغيير حجمه أو تدويره أو تنعيم حافته. ينتقل الشكل بسلاسة من إطار رئيسي إلى آخر.';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel =>
      'تعديل الإطارات الرئيسية لقناع الشكل';

  @override
  String get videoEditorShapeMaskBackgroundLabel => 'الخلفية';

  @override
  String get videoEditorChromaKeyAutoDetect => 'كشف تلقائي';

  @override
  String get videoEditorChromaKeyPresetGreen => 'أخضر';

  @override
  String get videoEditorChromaKeyPresetBlue => 'أزرق';

  @override
  String get videoEditorChromaKeyScreenColorLabel => 'اللون المراد إخفاؤه';

  @override
  String get videoEditorChromaKeyAmountLabel => 'القوة';

  @override
  String get videoEditorChromaKeyAmountHint => 'مقدار ما يختفي من هذا اللون';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'حافة ناعمة';

  @override
  String get videoEditorChromaKeyEdgeHint =>
      'ينعّم القص حتى لا يبدو الشعر مسنّنًا';

  @override
  String get videoEditorChromaKeySpillLabel => 'إزالة الأثر اللوني';

  @override
  String get videoEditorChromaKeySpillHint => 'يزيل أثر هذا اللون عن الشخص';

  @override
  String get videoEditorChromaKeyFineTune => 'ضبط دقيق';

  @override
  String get videoEditorChromaKeyBackgroundLabel => 'استبدلها بـ';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'لا شيء';

  @override
  String get videoEditorChromaKeyBackgroundBlack => 'أسود';

  @override
  String get videoEditorChromaKeyBackgroundColor => 'لون';

  @override
  String get videoEditorChromaKeyBackgroundImage => 'صورة';

  @override
  String get videoEditorChromaKeyBackgroundVideo => 'مقطع';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      'ما خلف المقطع يظهر من خلاله.';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      'لتغيير الخلفية، يصلح لون زاهٍ أو جدار أبيض بإضاءة متساوية، ما دام يملأ الإطار بالكامل ولا يظهر في الملابس.';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      'لم يُعثر على لون واحد متجانس حول أطراف الإطار. يمكن اختيار اللون يدويًا بدلًا من ذلك.';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'استغرقت قراءة المقطع وقتًا طويلًا. يمكن تجربة «كشف تلقائي» مرة أخرى، أو اختيار اللون يدويًا.';

  @override
  String get videoEditorChromaKeyTapToPick => 'المس اللون المراد إزالته';

  @override
  String get videoEditorChromaKeyDetecting =>
      'جارٍ البحث عن اللون المراد إزالته…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'اختر مقطعًا';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'مكتبتك فارغة. احفظ مقطعًا أولًا ثم استخدمه كخلفية.';

  @override
  String get videoEditorChromaKeyImagePickFailed => 'تعذّر تحميل هذه الصورة.';

  @override
  String get videoEditorChromaKeyRemove => 'إزالة قناع اللون';

  @override
  String get videoEditorChromaKeyFailed =>
      'تعذّر تطبيق قناع اللون. مقطعك كما هو دون تغيير.';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'تعذّرت إزالة قناع اللون. مقطعك كما هو دون تغيير.';

  @override
  String get videoEditorChromaKeyApplying => 'جارٍ تطبيق قناع اللون…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'لا يستطيع هذا الجهاز عرض المعاينة المباشرة. لكن إعداداتك ستُطبَّق عند التصدير.';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'مقطع $index';
  }

  @override
  String get videoEditorDeleteLabel => 'حذف';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel => 'حذف العنصر المحدد';

  @override
  String get videoEditorStopMotionFramesPerImageLabel => 'الإطارات لكل صورة';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count إطار',
      few: '$count إطارات',
      two: 'إطاران',
      one: 'إطار واحد',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => 'إطارات';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    return '$count إطارات لكل صورة';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'إطار الحركة الإيقافية $position من $total';
  }

  @override
  String get videoEditorEditLabel => 'تحرير';

  @override
  String get videoEditorEditSelectedItemSemanticLabel => 'تحرير العنصر المحدد';

  @override
  String get videoEditorDuplicateLabel => 'تكرار';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel =>
      'تكرار العنصر المحدد';

  @override
  String get videoEditorCombineLabel => 'دمج';

  @override
  String get videoEditorSeparateLabel => 'تفكيك';

  @override
  String get videoEditorSeparateDrawingSemanticLabel => 'تفكيك الرسم إلى خطوطه';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      'دمج الرسومات المحددة في طبقة واحدة';

  @override
  String get videoEditorSplitLabel => 'تقسيم';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel => 'تقسيم المقطع المحدد';

  @override
  String get videoEditorExtractAudioLabel => 'استخراج الصوت';

  @override
  String get videoEditorClipAudioTitle => 'صوت المقطع';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'استخراج الصوت من المقطع وكتم الصوت الأصلي';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      'لا يمكن استخراج الصوت: المقطع غير متاح محليًا.';

  @override
  String get videoEditorExtractAudioFailed =>
      'تعذّر استخراج الصوت. يرجى المحاولة مجددًا.';

  @override
  String get videoEditorSpeedLabel => 'السرعة';

  @override
  String get videoEditorSetClipSpeedSemanticLabel =>
      'تعيين سرعة التشغيل للمقطع المحدد';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel =>
      'تعيين سرعة التشغيل للصوت المحدد';

  @override
  String get videoEditorReverseLabel => 'عكس';

  @override
  String get videoEditorReverseClipSemanticLabel =>
      'تبديل تشغيل المقطع المحدد بشكل معكوس';

  @override
  String get videoEditorReverseProgressLabel =>
      'لحظة من فضلك، نحن نعكس المقطع الخاص بك';

  @override
  String get videoEditorTransformLabel => 'تحويل';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      'قص أو تدوير أو قلب المقطع المحدد';

  @override
  String get videoEditorTransformProgressLabel => 'لحظة، نقوم بتحويل مقطعك';

  @override
  String get videoEditorTransformFailed =>
      'تعذّر تحويل المقطع. يرجى المحاولة مرة أخرى.';

  @override
  String get videoEditorTransformNoLocalFile =>
      'لا يمكن التحويل: المقطع غير متوفر محليًا.';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      'قص الإطار المحدد أو تدويره أو قلبه';

  @override
  String get videoEditorTransformFrameProgressLabel =>
      'لحظة واحدة، نحن نحوّل إطارك';

  @override
  String get videoEditorTransformFrameFailed =>
      'تعذّر تحويل الإطار. يرجى المحاولة مرة أخرى.';

  @override
  String get videoEditorTransformRotateLabel => 'تدوير';

  @override
  String get videoEditorTransformFlipLabel => 'قلب';

  @override
  String get videoEditorTransformResetLabel => 'إعادة تعيين';

  @override
  String get videoEditorTransformApplySemanticLabel => 'تطبيق التحويل';

  @override
  String get videoEditorTransformCancelSemanticLabel => 'إلغاء التحويل';

  @override
  String get videoEditorTransformPlayLabel => 'تشغيل';

  @override
  String get videoEditorTransformPauseLabel => 'إيقاف مؤقت';

  @override
  String get videoEditorReverseNoLocalFile =>
      'لا يمكن العكس: المقطع غير متاح محليًا.';

  @override
  String get videoEditorReverseFailed =>
      'تعذّر عكس المقطع. يرجى المحاولة مجددًا.';

  @override
  String get videoEditorBoomerangLabel => 'بوميرانغ';

  @override
  String get videoEditorBoomerangClipSemanticLabel =>
      'تبديل تأثير البوميرانغ للمقطع المحدد';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      'تحويل المقاطع المحددة إلى بوميرانغ واحد';

  @override
  String get videoEditorBoomerangProgressLabel =>
      'لحظة من فضلك، نحن نصنع البوميرانغ الخاص بك';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'يعرض البوميرانغ اللقطات مرتين. يجب قصّها أولًا إلى $seconds ث أو أقل.';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'لا يمكن إنشاء بوميرانغ: المقطع غير متاح محليًا.';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      'لم تعد اللقطات الأصلية موجودة، لذا سيبقى هذا المقطع بوميرانغ.';

  @override
  String get videoEditorBoomerangFailed =>
      'تعذّر إنشاء البوميرانغ. يرجى المحاولة مجددًا.';

  @override
  String get videoEditorStabilizeLabel => 'تثبيت';

  @override
  String get videoEditorStabilizeSemanticLabel => 'تبديل تثبيت المقطع المحدد';

  @override
  String get videoEditorStabilizeProgressLabel =>
      'لحظة من فضلك، جارٍ تثبيت المقطع';

  @override
  String get videoEditorStabilizeZoomHint => 'تكبير بسيط للصورة لتثبيت اللقطة.';

  @override
  String get videoEditorUnstabilizeProgressLabel =>
      'لحظة من فضلك، جارٍ استعادة الأصل';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      'لا يمكن التثبيت: المقطع غير متاح محليًا.';

  @override
  String get videoEditorStabilizeFailed =>
      'تعذّر تثبيت المقطع. يرجى المحاولة مجددًا.';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      'لم تعد اللقطات الأصلية موجودة، لذا سيبقى هذا المقطع مُثبّتًا.';

  @override
  String get videoEditorUnstabilizeFailed =>
      'تعذّر إيقاف التثبيت. يرجى المحاولة مجددًا.';

  @override
  String get videoEditorSpeedSheetTitle => 'سرعة المقطع';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'سرعة الصوت';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return 'السرعة $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => 'ثابتة';

  @override
  String get videoEditorSpeedModeCurve => 'منحنى';

  @override
  String get videoEditorSpeedSmoothTitle => 'حركة بطيئة سلسة';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'مزج الإطارات لتنساب الحركة البطيئة. قد تترك الحركات السريعة أطيافًا.';

  @override
  String get videoEditorSpeedSmoothUnavailable =>
      'يعمل عند إبطاء المقطع إلى أقل من 1×.';

  @override
  String get videoEditorSpeedCurveCustom => 'مخصص';

  @override
  String get videoEditorSpeedCurveMontage => 'مونتاج';

  @override
  String get videoEditorSpeedCurveHero => 'بطل';

  @override
  String get videoEditorSpeedCurveBullet => 'زمن الرصاصة';

  @override
  String get videoEditorSpeedCurveFlashIn => 'دخول سريع';

  @override
  String get videoEditorSpeedCurveFlashOut => 'خروج سريع';

  @override
  String get videoEditorSpeedCurveHint =>
      'سحب نقطة للأعلى يسرّع الفيديو، وللأسفل يبطّئه';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return 'نقطة السرعة $index من $total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return 'المدة $seconds ث';
  }

  @override
  String get videoEditorFadeLabel => 'تلاشٍ';

  @override
  String get videoEditorFadeSoundSemanticLabel =>
      'تعيين الرفع والخفض التدريجي للصوت المحدد';

  @override
  String get videoEditorFadeEffectSemanticLabel =>
      'تعيين الظهور والاختفاء التدريجي للتأثير المحدد';

  @override
  String get videoEditorFadeSheetTitle => 'رفع وخفض تدريجي';

  @override
  String get videoEditorFadeInLabel => 'رفع تدريجي';

  @override
  String get videoEditorFadeOutLabel => 'خفض تدريجي';

  @override
  String get videoEditorDuckingLabel => 'خفض تلقائي';

  @override
  String get videoEditorDuckingSemanticLabel => 'خفض الصوت المحدد أثناء الكلام';

  @override
  String get videoEditorFitClipsLabel => 'ملاءمة المقاطع';

  @override
  String get videoEditorFitClipsSemanticLabel => 'ملاءمة المقاطع مع هذا الصوت';

  @override
  String get videoEditorUnlockClipsSemanticLabel =>
      'فك ربط المقاطع عن هذا الصوت';

  @override
  String get videoEditorClipsFitToSound =>
      'تتوافق المقاطع مع الصوت الآن. عند قص أحدها تتكيف البقية.';

  @override
  String get videoEditorClipsUnlockedFromSound => 'تم فك ربط المقاطع عن الصوت.';

  @override
  String get videoEditorClipsCannotFitSound =>
      'المقاطع كثيرة جدًا على هذا الصوت.';

  @override
  String get videoEditorSoundLockedSemanticLabel => 'المقاطع مرتبطة بهذا الصوت';

  @override
  String get videoEditorDuckingSheetTitle => 'إفساح المجال للأصوات';

  @override
  String get videoEditorDuckingSwitchLabel => 'خفض الصوت أثناء الكلام';

  @override
  String get videoEditorDuckingDescription =>
      'ينخفض كلما تحدّث التعليق الصوتي، ثم يعود.';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'عند تسجيل تعليق صوتي، ينخفض هذا الصوت أثناء الكلام.';

  @override
  String get videoEditorDuckingStrengthLabel => 'مقدار الخفض';

  @override
  String get videoEditorVoiceEffectLabel => 'الصوت';

  @override
  String get videoEditorVoiceEffectSemanticLabel =>
      'إضافة مؤثر صوتي إلى الصوت المحدد';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'مؤثرات صوتية';

  @override
  String get videoEditorVoiceEffectOriginal => 'الأصلي';

  @override
  String get videoEditorVoiceEffectHighPitch => 'سنجاب';

  @override
  String get videoEditorVoiceEffectLowPitch => 'عميق';

  @override
  String get videoEditorVoiceEffectRobot => 'روبوت';

  @override
  String get videoEditorVoiceEffectEcho => 'صدى';

  @override
  String get videoEditorVoiceEffectReverb => 'ريفيرب';

  @override
  String get videoEditorVoiceEffectTelephone => 'هاتف';

  @override
  String get videoEditorVoiceEffectMegaphone => 'مكبر صوت';

  @override
  String get videoEditorVoiceEffectUnderwater => 'تحت الماء';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'بطيء + ريفيرب';

  @override
  String get videoEditorVoiceEffectPitch => 'طبقة الصوت';

  @override
  String get videoEditorVoiceEffectOriginalDescription => 'تمامًا كما سُجِّل';

  @override
  String get videoEditorVoiceEffectHighPitchDescription => 'حاد ورفيع';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => 'منخفض وقوي';

  @override
  String get videoEditorVoiceEffectRobotDescription => 'رتيب ومعدني';

  @override
  String get videoEditorVoiceEffectEchoDescription => 'يرتد مرة بعد مرة';

  @override
  String get videoEditorVoiceEffectReverbDescription =>
      'يتردد كما في قاعة كبيرة';

  @override
  String get videoEditorVoiceEffectTelephoneDescription =>
      'رفيع، كما في هاتف قديم';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription => 'عالٍ وخشن';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription => 'مكتوم ومتموّج';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription =>
      'بطيء ومنخفض وحالم';

  @override
  String get videoEditorVoiceEffectLessNoise => 'ضوضاء أقل';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'يزيل الطنين وصوت المراوح وضوضاء الغرفة';

  @override
  String get videoEditorVoiceEffectApplying => 'جارٍ تطبيق المؤثر الصوتي';

  @override
  String get videoEditorVoiceEffectFailed =>
      'تعذّر تغيير الصوت. يُرجى المحاولة مرة أخرى.';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel =>
      'غيّر الجهير والترددات المتوسطة والحدة للمقطع المحدد';

  @override
  String get videoEditorEqualizerSoundSemanticLabel =>
      'غيّر الجهير والترددات المتوسطة والحدة للصوت المحدد';

  @override
  String get videoEditorEqualizerSheetTitle => 'معادل الصوت';

  @override
  String get videoEditorEqualizerVoice => 'صوت أوضح';

  @override
  String get videoEditorEqualizerBassy => 'جهير أكثر';

  @override
  String get videoEditorEqualizerBright => 'أكثر إشراقًا';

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
  String get videoEditorEqualizerCurveHint => 'اسحب نقطة لأعلى أو لأسفل';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return 'خفّض $frequency';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return 'ارفع $frequency';
  }

  @override
  String get videoEditorTransitionSheetTitle => 'انتقال';

  @override
  String get videoEditorTransitionNone => 'بلا';

  @override
  String get videoEditorTransitionDissolve => 'إذابة';

  @override
  String get videoEditorTransitionFadeToBlack => 'تلاشٍ إلى الأسود';

  @override
  String get videoEditorTransitionFadeToWhite => 'تلاشٍ إلى الأبيض';

  @override
  String get videoEditorTransitionSlide => 'انزلاق';

  @override
  String get videoEditorTransitionPush => 'دفع';

  @override
  String get videoEditorTransitionWipe => 'مسح';

  @override
  String get videoEditorTransitionZoomIn => 'تكبير';

  @override
  String get videoEditorTransitionZoomOut => 'تصغير';

  @override
  String get videoEditorTransitionSpin => 'دوران';

  @override
  String get videoEditorTransitionWhipPan => 'تحريك سريع';

  @override
  String get videoEditorTransitionBlur => 'تمويه';

  @override
  String get videoEditorTransitionGlitch => 'تشويش';

  @override
  String get videoEditorTransitionFlash => 'وميض';

  @override
  String get videoEditorTransitionIris => 'كشف دائري';

  @override
  String get videoEditorTransitionStretch => 'تمدد';

  @override
  String get videoEditorTransitionLightLeak => 'تسرّب الضوء';

  @override
  String get videoEditorTransitionClockWipe => 'مسح كعقارب الساعة';

  @override
  String get videoEditorTransitionDiagonalWipe => 'مسح قطري';

  @override
  String get videoEditorTransitionFlip => 'قلب';

  @override
  String get videoEditorTransitionCube => 'مكعب';

  @override
  String get videoEditorTransitionInk => 'حبر';

  @override
  String get videoEditorTransitionGlass => 'زجاج مكسور';

  @override
  String get videoEditorTransitionWave => 'موجة ماء';

  @override
  String get videoEditorTransitionSmoke => 'دخان';

  @override
  String get videoEditorTransitionButtonSemanticLabel => 'تعديل الانتقال';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'انتقال التكرار';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel =>
      'تعديل انتقال التكرار';

  @override
  String get videoEditorTransitionDuration => 'المدة';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      'تم تقصيرها لتجنّب التداخل مع الانتقال المجاور.';

  @override
  String get videoEditorTransitionCurve => 'المنحنى';

  @override
  String get videoEditorTransitionDirection => 'الاتجاه';

  @override
  String get videoEditorTransitionDirectionLeft => 'يسار';

  @override
  String get videoEditorTransitionDirectionRight => 'يمين';

  @override
  String get videoEditorTransitionDirectionUp => 'أعلى';

  @override
  String get videoEditorTransitionDirectionDown => 'أسفل';

  @override
  String get videoEditorTransitionDirectionUpLeft => 'أعلى اليسار';

  @override
  String get videoEditorTransitionDirectionUpRight => 'أعلى اليمين';

  @override
  String get videoEditorTransitionDirectionDownLeft => 'أسفل اليسار';

  @override
  String get videoEditorTransitionDirectionDownRight => 'أسفل اليمين';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return 'منحنى الرسوم المتحركة $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'الرسوم المتحركة';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel =>
      'تحرير حركة الطبقة';

  @override
  String get videoEditorKeyframeAdd => 'إضافة إطار رئيسي';

  @override
  String get videoEditorKeyframeRemove => 'إزالة الإطار الرئيسي';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return 'الانتقال إلى الإطار الرئيسي عند $time';
  }

  @override
  String get videoEditorKeyframesLabel => 'الإطارات الرئيسية';

  @override
  String get videoEditorKeyframesButtonSemanticLabel =>
      'تعديل الإطارات الرئيسية للطبقة';

  @override
  String get videoEditorKeyframesHint =>
      'إضافة إطار رئيسي، ثم تحريك رأس التشغيل، ثم تحريك الطبقة أو تغيير حجمها أو تدويرها. تنتقل الطبقة بسلاسة من إطار رئيسي إلى آخر.';

  @override
  String get videoEditorClipKeyframesHint =>
      'أضف إطارًا رئيسيًا، ثم حرّك رأس التشغيل، ثم اسحب الفيديو أو قرّبه أو دوّره. ينتقل بسلاسة من إطار رئيسي إلى آخر.';

  @override
  String get videoEditorClipKeyframesSemanticLabel =>
      'تحريك المقطع وتكبيره وتدويره';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel =>
      'رأس التشغيل داخل المقطع';

  @override
  String get videoEditorTrackLabel => 'التتبع';

  @override
  String get videoEditorTrackButtonSemanticLabel =>
      'جعل الطبقة تتبع شيئًا متحركًا';

  @override
  String get videoEditorTrackRegionHint => 'تأطير ما يجب أن تتبعه الطبقة';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel => 'تغيير حجم الإطار';

  @override
  String get videoEditorTrackStartSemanticLabel => 'بدء التتبع';

  @override
  String get videoEditorTrackProgressLabel => 'جارٍ التتبع عبر المقطع…';

  @override
  String get videoEditorTrackUnavailable => 'التتبع غير متاح في هذا المقطع.';

  @override
  String get videoEditorTrackNotFollowed =>
      'تعذّر التتبع. يُفضَّل تأطير شيء بتفاصيل أكثر.';

  @override
  String get videoEditorTrackFailed => 'تعذّر التتبع. يُرجى المحاولة مجددًا.';

  @override
  String get videoEditorTrackLostPartway =>
      'فُقد الأثر في منتصف الطريق، وتبقى الطبقة ثابتة من هناك.';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      'جعل التأثير يتبع شيئًا متحركًا';

  @override
  String get videoEditorTrackEffectLostPartway =>
      'فُقد الأثر في منتصف الطريق، ويبقى التأثير ثابتًا من هناك.';

  @override
  String get videoEditorEffectFollowsFramed => 'يتبع ما حدّدته بالإطار';

  @override
  String get videoEditorEffectStopFollowing => 'إيقاف التتبّع';

  @override
  String get videoEditorLoopLabel => 'محاذاة الحلقة';

  @override
  String get videoEditorLoopSemanticLabel => 'محاذاة الحلقة';

  @override
  String get videoEditorLoopAlreadySmooth => 'هذا يتكرر بسلاسة بالفعل.';

  @override
  String get videoEditorLoopFailed =>
      'تعذّر فحص التكرار. يُرجى المحاولة مجددًا.';

  @override
  String get videoEditorLoopUnavailableTitle => 'تتعذّر محاذاة هذه الحلقة';

  @override
  String get videoEditorLoopUnavailableBody =>
      'تطابق محاذاة الحلقة نهاية الفيديو مع بدايته، فيتكرر بلا قفزة ظاهرة.';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'الصورة الأخيرة هنا مختلفة كثيرًا عن الأولى. تكون النتيجة أفضل عندما ينتهي الفيديو كما بدأ.';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'تحتاج إلى مقاطع فيديو عادية، بلا انتقالات أو منحنيات سرعة أو أقنعة أو إطارات رئيسية أو صور أو حركة إيقافية.';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return 'تعمل فقط مع الفيديوهات التي لا تتجاوز مدتها $seconds ثانية.';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      'ما زالت معالجة التعديل الأخير جارية. يمكن إعادة المحاولة بعد لحظات.';

  @override
  String get videoEditorKeyframeEffect => 'التأثير';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return 'الحركة من الإطار الرئيسي $from إلى $to';
  }

  @override
  String get videoEditorLayerAnimationEnter => 'دخول';

  @override
  String get videoEditorLayerAnimationLeave => 'خروج';

  @override
  String get videoEditorLayerAnimationFade => 'تلاشٍ';

  @override
  String get videoEditorLayerAnimationScale => 'تحجيم';

  @override
  String get videoEditorLayerAnimationScaleFrom => 'التحجيم من';

  @override
  String get videoEditorLayerAnimationZoom => 'تكبير';

  @override
  String get videoEditorLayerAnimationLoop => 'تكرار';

  @override
  String get videoEditorLayerAnimationWiggle => 'اهتزاز';

  @override
  String get videoEditorLayerAnimationBounce => 'ارتداد';

  @override
  String get videoEditorLayerAnimationTypewriter => 'آلة كاتبة';

  @override
  String get videoEditorLayerAnimationWordByWord => 'كلمة بكلمة';

  @override
  String get videoEditorLayerAnimationDrawOn => 'خطًا بخط';

  @override
  String get videoEditorLayerAnimationPulse => 'نبض';

  @override
  String get videoEditorLayerAnimationPulseTo => 'التصغير إلى';

  @override
  String get videoEditorLayerAnimationWiggleAngle => 'الميل';

  @override
  String get videoEditorLayerAnimationBounceHeight => 'الارتفاع';

  @override
  String get videoEditorLayerAnimationFlipSideways => 'جانبيًا';

  @override
  String get videoEditorLayerAnimationFlipOver => 'من الأعلى إلى الأسفل';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'مخصص';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'النقر على الفيديو لتحديد نقطة بدء الانزلاق';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'النقر على الفيديو لتحديد نقطة نهاية الانزلاق';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel =>
      'إنهاء تحرير الجدول الزمني';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel => 'تشغيل المعاينة';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel =>
      'إيقاف المعاينة مؤقتًا';

  @override
  String get videoEditorAudioUntitledSound => 'صوت بدون عنوان';

  @override
  String get videoEditorAudioUseSound => 'استخدام';

  @override
  String get videoEditorAudioOpenSoundDetails => 'فتح تفاصيل الصوت';

  @override
  String get videoEditorAudioFileMissing => 'ملف الصوت لم يعد على هذا الجهاز';

  @override
  String get videoEditorAudioUntitled => 'بدون عنوان';

  @override
  String get videoEditorAudioAddAudio => 'إضافة صوت';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle => 'لا توجد أصوات متاحة';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'ستظهر الأصوات هنا عندما يشاركها المبدعون';

  @override
  String get videoEditorAudioFailedToLoadTitle => 'فشل تحميل الأصوات';

  @override
  String get videoEditorAudioSegmentInstruction => 'حدّد مقطع الصوت لفيديوك';

  @override
  String get videoEditorAudioSnapToBeat => 'المحاذاة مع الإيقاع';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نبضة',
      many: '$count نبضة',
      few: '$count نبضات',
      two: 'نبضتان',
      one: 'نبضة واحدة',
      zero: 'بلا نبضات',
    );
    return '$seconds ث · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'طول الحلقة';

  @override
  String get videoEditorAudioCategoryCommunity => 'المجتمع';

  @override
  String get videoEditorAudioCategoryMySounds => 'أصواتي';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => 'مؤثرات صوتية';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => 'أداة الممحاة';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => 'أداة الماركر';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => 'أداة القلم';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'أداة النيون';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'أداة قوس قزح';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel => 'أداة فن الخط';

  @override
  String get videoEditorTimelineLabel => 'الجدول الزمني';

  @override
  String get videoEditorVideoLabel => 'فيديو';

  @override
  String get videoEditorFeedPreviewContent =>
      'تجنب وضع المحتوى خلف هذه المناطق.';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine الأصلية';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return 'تعذّر تنزيل الرسوم المتحركة للملصق: $names.';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'تعذّر تنزيل تأثير في هذا الفيديو. تُعرض المعاينة بدونه.';

  @override
  String get videoEditorLookBlocked =>
      'لم يعد أحد تأثيرات هذا الفيديو متاحًا، لذلك لن يظهر.';

  @override
  String get videoEditorEffectUnsupported =>
      'أحد تأثيرات هذا الفيديو لا يعمل على هذا الجهاز، لذلك لن يظهر.';

  @override
  String get videoEditorStickersStill => 'ثابتة';

  @override
  String get videoEditorStickersAnimated => 'متحركة';

  @override
  String get videoEditorStickersModeSemanticLabel => 'ملصقات ثابتة أو متحركة';

  @override
  String get videoEditorStickerSearchHint => 'البحث في الملصقات...';

  @override
  String get videoEditorInfoStickersTitle => 'معلومات';

  @override
  String get videoEditorSocialStickersTitle => 'اجتماعي';

  @override
  String get videoEditorSocialStickerMention => 'إشارة';

  @override
  String get videoEditorSocialStickerHashtag => 'وسم';

  @override
  String get videoEditorSocialStickerSoundCredit => 'الصوت';

  @override
  String get videoEditorSocialStickerMentionSample => 'اسمك';

  @override
  String get videoEditorSocialStickerHashtagSample => 'وسم';

  @override
  String get videoEditorSocialStickerChoosePerson => 'اختيار شخص';

  @override
  String get videoEditorSocialStickerMentionNote =>
      'تتم الإشارة إلى هذا الشخص في منشورك ويصله إشعار.';

  @override
  String get videoEditorSocialStickerCrew => 'فريق';

  @override
  String videoEditorSocialStickerCrewNames(String first, String second) {
    return '$first و$second';
  }

  @override
  String videoEditorSocialStickerCrewOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count شخص آخر',
      many: '+$count شخصًا آخر',
      few: '+$count أشخاص آخرين',
      two: '+شخصان آخران',
      one: '+شخص آخر',
      zero: '+$count',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'سارة';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'عمر';

  @override
  String get videoEditorSocialStickerCrewAdd => 'إضافة شخص';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return 'إزالة $name';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return 'السحب لإعادة ترتيب $name';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum => 'يلزم شخصان على الأقل.';

  @override
  String get videoEditorSocialStickerCrewFull =>
      'لا يتسع الملصق الواحد لأكثر من هذا العدد.';

  @override
  String get videoEditorSocialStickerCrewNote =>
      'تتم الإشارة إلى كل من فيه في منشورك ويصل إليهم إشعار.';

  @override
  String get videoEditorSocialStickerHashtagHint => 'كتابة وسم';

  @override
  String get videoEditorSocialStickerHashtagNote =>
      'يُضاف أيضًا إلى وسوم منشورك.';

  @override
  String get videoEditorSocialStickerLyricHint =>
      'سطر من كلمات الأغنية (اختياري)';

  @override
  String get videoEditorSocialStickerLink => 'رابط';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'عنوان الويب';

  @override
  String get videoEditorSocialStickerLinkTitleHint => 'العنوان (اختياري)';

  @override
  String get videoEditorSocialStickerLinkNote => 'يُضاف العنوان إلى منشورك.';

  @override
  String get videoEditorSocialStickerLinkInvalid => 'هذا ليس عنوان ويب بعد.';

  @override
  String get videoEditorSocialStickerPlaylist => 'قائمة تشغيل';

  @override
  String get videoEditorSocialStickerPlaylistSample => 'كل وصفاتي';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'العنوان';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      'يمكن اختيار إحدى قوائمك العامة. عند لمس الملصق يفتح المشاهدون القائمة.';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      'لا توجد قوائم عامة بعد. تظهر هنا القوائم العامة في ملفك الشخصي.';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      'لا تظهر القوائم الخاصة للمشاهدين. يمكن جعل إحداها عامة في الملف الشخصي لاختيارها هنا.';

  @override
  String get videoEditorSocialStickerChallenge => 'تحدٍّ';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      'عند لمسه يفتح المشاهدون التحدي ويمكنهم المشاركة فيه.';

  @override
  String get videoEditorInteractiveStickersTitle => 'تفاعلية';

  @override
  String get videoEditorSocialStickerCountdown => 'العدّ التنازلي';

  @override
  String get videoEditorSocialStickerCountdownSample => 'الصيف';

  @override
  String get videoEditorSocialStickerCountdownTitleHint =>
      'العدّ التنازلي لأي مناسبة؟';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      'يرى المشاهدون الوقت المتبقي ويمكنهم ضبط تذكير.';

  @override
  String get videoEditorSocialStickerCountdownOver =>
      'مضى هذا الوقت. اختيار وقت جديد.';

  @override
  String get videoEditorSocialStickerRsvp => 'سأحضر';

  @override
  String get videoEditorSocialStickerRsvpSample => 'جلسة سكيت';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => 'ما المناسبة؟';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      'يمكن للمشاهدين تأكيد حضورهم وتلقي تذكير عند البدء.';

  @override
  String get videoEditorSocialStickerReply => 'رد';

  @override
  String get videoEditorSocialStickerReplyNote =>
      'عند لمسه يرى المشاهدون ما يرد عليه الفيديو.';

  @override
  String get videoEditorSocialStickerPoll => 'استطلاع';

  @override
  String get videoEditorSocialStickerQuiz => 'اختبار';

  @override
  String get videoEditorSocialStickerSlider => 'شريط تمرير';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => 'أيّهما؟';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'نعم';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'لا';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion => 'انطلق Vine في عام…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion => 'ما مدى الجوع؟';

  @override
  String get videoEditorSocialStickerPollQuestionHint => 'السؤال';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return 'الإجابة $number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return 'إزالة الإجابة $number';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return 'تحديد الإجابة $number كإجابة صحيحة';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => 'إضافة إجابة';

  @override
  String get videoEditorSocialStickerPollNote =>
      'يرى المشاهدون النتائج بعد التصويت. الأصوات علنية.';

  @override
  String get videoEditorSocialStickerQuizNote =>
      'تُحدَّد الإجابة الصحيحة بعلامة الصح. يراها المشاهدون بعد اختيار إجابة.';

  @override
  String get videoEditorSocialStickerSliderNote =>
      'يسحب المشاهدون الرمز التعبيري للإجابة ويرون أين يستقر في المتوسط.';

  @override
  String get videoEditorSocialStickerQuestion => 'سؤال';

  @override
  String get videoEditorSocialStickerAddYours => 'دورك';

  @override
  String get videoEditorSocialStickerReplies => 'الردود';

  @override
  String get videoEditorSocialStickerQuestionSample => 'ما سؤالك لي؟';

  @override
  String get videoEditorSocialStickerAddYoursSample => 'كيف يبدو مكتبك؟';

  @override
  String get videoEditorSocialStickerRepliesSample => 'الرد بفيديو';

  @override
  String get videoEditorSocialStickerQuestionHint => 'سؤالك';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint =>
      'ما الذي يعرضه الناس؟';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'وسم';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'العنوان';

  @override
  String get videoEditorSocialStickerQuestionNote =>
      'تصلك الإجابات في رسائل خاصة.';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      'يجيب المشاهدون بفيديو خاص بهم. تحمل كل إجابة هذا الوسم وتُحيل إلى فيديوك.';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'يعرض ردود الفيديو على هذا الفيديو. عند لمسه يمكن مشاهدة الردود.';

  @override
  String get videoEditorSocialStickerAudienceTitle => 'صلاحية الرد';

  @override
  String get videoEditorSocialStickerAudienceEveryone => 'الجميع';

  @override
  String get videoEditorSocialStickerAudienceFollowing => 'دائرة الأصدقاء';

  @override
  String get videoEditorSocialStickerAudienceCreator => 'أنا فقط';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'المشاركة متاحة فقط للحسابات التي يتابعها حسابك. يظهر الملصق للآخرين بعد أول مشاركة.';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'لا يعرض الملصق إلا ردود الفيديو من الحسابات التي يتابعها حسابك. يظهر للآخرين بعد أول رد من أحدها.';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      'المشاركة متاحة لك وحدك. لن يظهر الملصق لأحد قبل مشاركتك.';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'لا يعرض الملصق إلا ردودك بالفيديو. لن يظهر لأحد قبل ردك.';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      'يبقى الملصق داخل هذا الإطار ليتمكن المشاهدون من لمسه';

  @override
  String get videoEditorSocialStickerSoundNote => 'نوتة';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'أسطوانة';

  @override
  String get videoEditorSocialStickerSoundCassette => 'كاسيت';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'معادل الصوت';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'مشغّل';

  @override
  String get videoEditorInfoStickerTime => 'الوقت';

  @override
  String get videoEditorInfoStickerDate => 'التاريخ';

  @override
  String get videoEditorInfoStickerLocation => 'الموقع';

  @override
  String get videoEditorInfoStickerWeather => 'الطقس';

  @override
  String get videoEditorInfoStickerAltitude => 'الارتفاع';

  @override
  String get videoEditorInfoStickerBattery => 'البطارية';

  @override
  String get videoEditorInfoStickerStyleLight => 'فاتح';

  @override
  String get videoEditorInfoStickerStyleDark => 'داكن';

  @override
  String get videoEditorInfoStickerStyleBrand => 'أخضر';

  @override
  String get videoEditorInfoStickerStyleOutline => 'إطار';

  @override
  String get videoEditorInfoStickerStyleDigital => 'رقمي';

  @override
  String get videoEditorInfoStickerStyleAnalog => 'تناظري';

  @override
  String get videoEditorInfoStickerStyleGlass => 'زجاجي';

  @override
  String get videoEditorInfoStickerStyleHighlight => 'أصفر';

  @override
  String get videoEditorInfoStickerStyleNeon => 'نيون';

  @override
  String get videoEditorInfoStickerStylePlain => 'بسيط';

  @override
  String get videoEditorInfoStickerChangePlace => 'تغيير المكان';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'البحث عن الأماكن غير متاح على هذا الجهاز.';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return 'وقت التسجيل · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return 'الآن · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return 'اليوم · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => 'عدّاد الأيام';

  @override
  String get videoEditorInfoStickerSun => 'الشمس';

  @override
  String get videoEditorInfoStickerMoon => 'القمر';

  @override
  String get videoEditorInfoStickerRecTimer => 'مؤقّت REC';

  @override
  String get videoEditorInfoStickerStyleFilm => 'فيلم';

  @override
  String get videoEditorInfoStickerStyleCamcorder => 'كاميرا فيديو';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return 'اليوم $day';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return 'اليوم $day من $total';
  }

  @override
  String get videoEditorInfoStickerDayLabel => 'اليوم';

  @override
  String get videoEditorInfoStickerDayTotalLabel => 'إجمالي الأيام (اختياري)';

  @override
  String get videoEditorInfoStickerSymbolPin => 'دبوس';

  @override
  String get videoEditorInfoStickerSymbolFlag => 'علم';

  @override
  String get videoEditorInfoStickerSymbolGlobe => 'كرة أرضية';

  @override
  String get videoEditorInfoStickerSymbolMap => 'خريطة';

  @override
  String get videoEditorInfoStickerMoonNew => 'محاق';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => 'هلال متزايد';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => 'تربيع أول';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => 'أحدب متزايد';

  @override
  String get videoEditorInfoStickerMoonFull => 'بدر';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => 'أحدب متناقص';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => 'تربيع ثانٍ';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => 'هلال متناقص';

  @override
  String get videoEditorInfoStickerPlaceSearchHint => 'البحث عن مدينة أو مكان';

  @override
  String get videoEditorInfoStickerPlaceNoResults => 'لم يتم العثور على أماكن';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      'تعذّر البحث عن الأماكن. حاول مرة أخرى.';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      'يظهر في الفيديو اسم المكان فقط، ولا يظهر موقعك الدقيق أبدًا.';

  @override
  String get videoEditorInfoStickerLoading => 'جارٍ التحميل…';

  @override
  String get videoEditorInfoStickerLoadFailed =>
      'تعذّر التحميل. حاول مرة أخرى.';

  @override
  String get videoEditorInfoStickerMetAttribution => 'البيانات من MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      'لا تتوفر بيانات الطقس للفيديوهات الأقدم، لذا هذا هو الطقس الآن.';

  @override
  String get videoEditorInfoStickerWeatherSunny => 'مشمس';

  @override
  String get videoEditorInfoStickerWeatherClearNight => 'ليلة صافية';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy => 'غائم جزئيًا';

  @override
  String get videoEditorInfoStickerWeatherCloudy => 'غائم';

  @override
  String get videoEditorInfoStickerWeatherFog => 'ضباب';

  @override
  String get videoEditorInfoStickerWeatherRain => 'مطر';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'زخات مطر';

  @override
  String get videoEditorInfoStickerWeatherSnow => 'ثلج';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => 'عاصفة رعدية';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote =>
      'الأوقات حسب المنطقة الزمنية للهاتف.';

  @override
  String get videoEditorInfoStickerTemperatureLabel => 'درجة الحرارة';

  @override
  String get videoEditorInfoStickerUnitLabel => 'الوحدة';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'مستوى البطارية';

  @override
  String get videoEditorInfoStickerAdd => 'إضافة الملصق';

  @override
  String get videoEditorSelectFontSemanticLabel => 'اختيار خط';

  @override
  String get videoEditorFontUnknown => 'غير معروف';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      'يجب أن يكون رأس التشغيل داخل المقطع المحدد للتقسيم.';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => 'قص البداية';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => 'قص النهاية';

  @override
  String get videoEditorTimelineTrimClipHint => 'اسحب المقابض لضبط مدة المقطع';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return 'سحب المقطع $index';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return 'المقطع $index من $total، مدة $duration ثانية';
  }

  @override
  String get videoEditorTimelineClipReorderHint => 'اضغط مطولاً لإعادة الترتيب';

  @override
  String get videoEditorTimelineClipMoveLeft => 'تحريك لليسار';

  @override
  String get videoEditorTimelineClipMoveRight => 'تحريك لليمين';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'المقطع $index من $total، محدد';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'المقطع $index من $total، غير محدد';
  }

  @override
  String get videoEditorMultiSelectLabel => 'تحديد';

  @override
  String get videoEditorMultiSelectSemanticLabel => 'تحديد عدة مقاطع';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => 'إنهاء التحديد';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تحديد $count مقاطع',
      one: 'تم تحديد مقطع واحد',
      zero: 'لم يتم تحديد مقاطع',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel =>
      'إنهاء تحديد الرسومات';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel =>
      'حذف الرسومات المحددة';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تحديد $count رسمة',
      one: 'تم تحديد رسم واحد',
      zero: 'لم يتم تحديد أي رسم',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel =>
      'إنهاء تحديد الملصقات';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel =>
      'حذف الملصقات المحددة';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تحديد $count ملصق',
      many: 'تم تحديد $count ملصقًا',
      few: 'تم تحديد $count ملصقات',
      two: 'تم تحديد ملصقين',
      one: 'تم تحديد ملصق واحد',
      zero: 'لم يتم تحديد أي ملصق',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      'دمج الملصقات المحددة في طبقة واحدة';

  @override
  String get videoEditorCopyStyleLabel => 'نسخ النمط';

  @override
  String get videoEditorPasteStyleLabel => 'لصق النمط';

  @override
  String get videoEditorCopyClipStyleSemanticLabel => 'نسخ نمط هذا المقطع';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel => 'نسخ نمط هذه الطبقة';

  @override
  String get videoEditorPasteClipStyleSemanticLabel =>
      'لصق النمط المنسوخ على هذا المقطع';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel =>
      'لصق النمط المنسوخ على هذه الطبقة';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'لصق النمط المنسوخ على المقاطع المحددة';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'لصق النمط المنسوخ على الطبقات المحددة';

  @override
  String get videoEditorStyleCopied => 'تم نسخ النمط';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تعذّر لصق قناع اللون على $count مقطع. باقي النمط مطبّق.',
      many: 'تعذّر لصق قناع اللون على $count مقطعًا. باقي النمط مطبّق.',
      few: 'تعذّر لصق قناع اللون على $count مقاطع. باقي النمط مطبّق.',
      two: 'تعذّر لصق قناع اللون على مقطعين. باقي النمط مطبّق.',
      one: 'تعذّر لصق قناع اللون على مقطع واحد. باقي النمط مطبّق.',
      zero: 'تعذّر لصق قناع اللون على أي مقطع. باقي النمط مطبّق.',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تحديد $count طبقة',
      many: 'تم تحديد $count طبقة',
      few: 'تم تحديد $count طبقات',
      two: 'تم تحديد طبقتين',
      one: 'تم تحديد طبقة واحدة',
      zero: 'لم يتم تحديد أي طبقة',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel =>
      'حذف الطبقات المحددة';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel =>
      'إنهاء تحديد الطبقات';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel => 'تحديد عدة طبقات';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملصق',
      many: '$count ملصقًا',
      few: '$count ملصقات',
      two: 'ملصقان',
      one: 'ملصق واحد',
      zero: 'لا ملصقات',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => 'دمج';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel =>
      'دمج المقاطع المحددة';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel =>
      'حذف المقاطع المحددة';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel =>
      'حذف الإطارات المحددة';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel =>
      'عكس الإطارات المحددة';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel =>
      'تكرار الإطارات المحددة';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return 'يجب أن يكون الفيديو $seconds ثانية على الأقل — التقط بضعة إطارات إضافية.';
  }

  @override
  String get videoEditorMergeProgressLabel => 'لحظة من فضلك، نقوم بدمج مقاطعك';

  @override
  String get videoEditorMergeFailed =>
      'تعذّر دمج المقاطع. يُرجى المحاولة مرة أخرى.';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      'لحظة من فضلك، نحوّل صورك إلى مقطع';

  @override
  String get videoEditorLibraryImportFailed =>
      'تعذّر تحويل هذه الصور إلى مقطع. الجدول الزمني كما هو دون تغيير.';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      'لحظة من فضلك، نحوّل مقطعك إلى صور';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'تعذّر تحويل هذا المقطع إلى صور. الجدول الزمني كما هو دون تغيير.';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      'تعذّر العثور على هذه الصور. الجدول الزمني كما هو دون تغيير.';

  @override
  String get videoEditorTimelineLongPressToDragHint => 'اضغط مطولاً للسحب';

  @override
  String get videoEditorVideoTimelineSemanticLabel => 'الجدول الزمني للفيديو';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '$minutesد $secondsث';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName، محدد';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel => 'إغلاق منتقي الألوان';

  @override
  String get videoEditorPickColorTitle => 'اختيار لون';

  @override
  String get videoEditorConfirmColorSemanticLabel => 'تأكيد اللون';

  @override
  String get videoEditorEyedropperSemanticLabel => 'اختيار لون من الفيديو';

  @override
  String get videoEditorEyedropperHint => 'اختيار لون باللمس والسحب';

  @override
  String get videoEditorEyedropperCancelSemanticLabel => 'إيقاف اختيار اللون';

  @override
  String get videoEditorHueSemanticLabel => 'الصبغة';

  @override
  String get videoEditorLevelSemanticLabel => 'المستوى';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'حجم الفرشاة';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel =>
      'إعدادات الرسوم المتحركة';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'الرسوم المتحركة';

  @override
  String get videoEditorDrawFrameModeLabel => 'الرسم إطارًا بإطار';

  @override
  String get videoEditorDrawFrameModeDescription =>
      'يظهر كل رسم لحظةً ثم يحل محله الرسم التالي، كما في كتاب الصور المتحركة.';

  @override
  String get videoEditorDrawFrameLengthLabel => 'مدة الإطار';

  @override
  String get videoEditorDrawFrameLengthToEnd => 'حتى النهاية';

  @override
  String get videoEditorDrawOnionSkinLabel => 'إظهار الإطارات السابقة';

  @override
  String get videoEditorDrawOnionSkinOff => 'إيقاف';

  @override
  String videoEditorDrawOptionSemanticLabel(String setting, String value) {
    return '$setting: $value';
  }

  @override
  String videoEditorDrawFrameIndicator(String current, String total) {
    return 'الإطار $current/$total';
  }

  @override
  String videoEditorDrawFrameIndicatorSemanticLabel(
    String current,
    String total,
  ) {
    return 'الإطار $current من $total';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => 'الإطار السابق';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => 'الإطار التالي';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel =>
      'إغلاق تفاصيل المنشور';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel =>
      'إغلاق مربع حوار المساعدة';

  @override
  String get videoMetadataGotItButton => 'فهمت!';

  @override
  String get videoMetadataLimitReachedWarning =>
      'تم الوصول إلى حد 64 كيلوبايت. أزل بعض المحتوى للمتابعة.';

  @override
  String get videoMetadataExpirationLabel => 'انتهاء الصلاحية';

  @override
  String get videoMetadataSelectExpirationSemanticLabel =>
      'اختيار وقت انتهاء الصلاحية';

  @override
  String get videoMetadataScheduleLabel => 'وقت النشر';

  @override
  String get videoMetadataSelectScheduleSemanticLabel => 'اختيار وقت النشر';

  @override
  String get videoMetadataScheduleNow => 'الآن';

  @override
  String videoMetadataScheduleTonight(String time) {
    return 'الليلة عند $time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return 'غدًا عند $time';
  }

  @override
  String get videoMetadataSchedulePickDateTime => 'اختيار التاريخ والوقت';

  @override
  String get videoMetadataSchedulePickerTitle => 'متى يُنشر؟';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'ترك $minutes دقيقة على الأقل.',
      few: 'ترك $minutes دقائق على الأقل.',
      two: 'ترك دقيقتين على الأقل.',
      one: 'ترك دقيقة واحدة على الأقل.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'هذا بعد أكثر من $days يومًا. اختيار وقت أقرب.',
      few: 'هذا بعد أكثر من $days أيام. اختيار وقت أقرب.',
      two: 'هذا بعد أكثر من يومين. اختيار وقت أقرب.',
      one: 'هذا بعد أكثر من يوم واحد. اختيار وقت أقرب.',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => 'جدولة';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'جدولة هذا الفيديو في $time';
  }

  @override
  String get videoAudienceLabel => 'الجمهور';

  @override
  String get videoAudienceEveryone => 'الجميع';

  @override
  String get videoAudienceOnlyMe => 'أنا فقط';

  @override
  String get videoAudienceLocalHelp =>
      'يُحفظ في المسودات على هذا الجهاز فقط. اختر «الجميع» للنشر.';

  @override
  String get videoAudiencePrivateHelp =>
      'يرفع الفيديو، لكنك وحدك من يراه على Divine. يمكنك جعله عامًا لاحقًا.';

  @override
  String get privateVideoUploaded =>
      'تم رفع الفيديو، وأنت وحدك من يراه. يظهر عليه قفل في ملفك الشخصي.';

  @override
  String get privateVideoHideTitle => 'هل تريد جعل هذا الفيديو خاصًا؟';

  @override
  String get privateVideoHideMessage =>
      'سيختفي من الخلاصات والبحث وملفك العام على Divine. تبقى الإعجابات والتعليقات والتكرارات محفوظة وتعود عند جعله عامًا من جديد. وقد تبقى على الإنترنت نسخ خارج Divine أو نسخ حفظها آخرون.';

  @override
  String get privateVideoHideConfirm => 'جعله خاصًا';

  @override
  String get privateVideoHidden =>
      'لم يعد هذا الفيديو ظاهرًا على Divine لغيرك. ستجده في ملفك مع علامة قفل.';

  @override
  String get privateVideoHiddenLinkWorks =>
      'الفيديو مخفي الآن على Divine، لكن فتح ملفه ما زال ممكنًا بالرابط المباشر.';

  @override
  String get privateVideoFileOpenTitle => 'ملف الفيديو ما زال متاحًا';

  @override
  String get privateVideoFileOpenMessage =>
      'المنشور مخفي، لكن تشغيل الملف ما زال ممكنًا بالرابط المباشر.';

  @override
  String get privateVideoNotFullyHiddenTitle =>
      'قد لا يكون هذا الفيديو مخفيًا بالكامل';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'قد يظل بإمكان الآخرين مشاهدته أو فتح ملفه بالرابط المباشر. إذا لم تنجح إعادة المحاولة، فانتظر بضع دقائق.';

  @override
  String get privateVideoChangeFailed =>
      'تعذّر تغيير من يمكنه رؤية هذا الفيديو. تُرجى إعادة المحاولة.';

  @override
  String get privateVideoLimitReached =>
      'تم بلوغ الحد الأقصى للفيديوهات الخاصة. يلزم أولًا جعل أحدها عامًا.';

  @override
  String get privateVideoNotOnDivine =>
      'هذا الفيديو غير موجود على Divine، لذا لا يمكن إخفاؤه. إذا نشرته للتو، فحاول مرة أخرى بعد بضع دقائق.';

  @override
  String get privateVideoShowTitle => 'هل تريد جعل هذا الفيديو عامًا؟';

  @override
  String get privateVideoShowMessage =>
      'سيتمكن الجميع من رؤيته مجددًا مع الإعجابات والتعليقات والتكرارات. قد يستغرق ظهوره في كل مكان حتى 10 دقائق.';

  @override
  String get privateVideoPostMessage => 'سيُنشر الآن، ويمكن للجميع مشاهدته.';

  @override
  String get privateVideoShowConfirm => 'جعله عامًا';

  @override
  String get privateVideoPublicAgain =>
      'عاد الفيديو عامًا. قد يستغرق ظهوره في كل مكان حتى 10 دقائق.';

  @override
  String get privateVideoNotice => 'هذا الفيديو ظاهر لك وحدك على Divine.';

  @override
  String get privateVideoNotFound => 'هذا الفيديو ليس من فيديوهاتك الخاصة.';

  @override
  String get profilePrivateLabel => 'خاص';

  @override
  String get profilePrivateLoadFailed => 'تعذّر تحميل فيديوهاتك الخاصة';

  @override
  String get videoMetadataTitleLabel => 'العنوان';

  @override
  String get videoMetadataDescriptionLabel => 'الوصف';

  @override
  String get videoMetadataTagsLabel => 'الوسوم';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return 'حذف الوسم $tag';
  }

  @override
  String get videoMetadataContentWarningLabel => 'تحذير المحتوى';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel =>
      'اختيار تحذيرات المحتوى';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'اختر كل ما ينطبق على محتواك';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'يبقى مفعّلًا: يحتوي الفيديو على تأثير وامض';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'يبقى مفعّلًا: الفيديو يومض بسرعة';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      'جارٍ فحص الفيديو بحثًا عن وميض…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'يبقى مفعّلًا: تعذّر فحص الفيديو بحثًا عن وميض';

  @override
  String get videoMetadataFlashingNoticeTitle =>
      'تمت إضافة تحذير الأضواء الوامضة';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'يومض الفيديو بسرعة قد تؤثر على الأشخاص الحساسين للضوء الوامض.';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      'اسمح للآخرين بحفظ صوت هذا الفيديو وإعادة استخدامه.';

  @override
  String get videoMetadataVideoReuseTitle =>
      'اسمح للآخرين باستخدام هذا الفيديو';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      'يمكنهم إضافته إلى مقاطعهم ونشره، مع الإشارة إليك.';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'ترخيص هذا الصوت لا يسمح بإعادة الاستخدام.';

  @override
  String get publishAudioReuseDegradedWarning =>
      'تم نشر فيديوك، لكن الصوت لم يُنشر. عدّل الفيديو لمشاركته.';

  @override
  String get videoMetadataCollaboratorsLabel => 'المتعاونون';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel => 'إضافة متعاون';

  @override
  String get videoMetadataMutualFollowersSearchText => 'المتابعون المتبادلون';

  @override
  String get videoMetadataInspiredByLabel => 'مستلهم من';

  @override
  String get videoMetadataSetInspiredBySemanticLabel => 'تحديد مصدر الإلهام';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'لا يمكن الإشارة إلى هذا المبدع.';

  @override
  String get videoMetadataPostDetailsTitle => 'تفاصيل المنشور';

  @override
  String get videoMetadataSavedToLibrarySnackbar => 'تم الحفظ في المكتبة';

  @override
  String get videoMetadataFailedToSaveSnackbar => 'فشل الحفظ';

  @override
  String get videoMetadataGoToLibraryButton => 'الذهاب إلى المكتبة';

  @override
  String get videoMetadataSaveForLaterSemanticLabel => 'زر الحفظ لاحقًا';

  @override
  String get videoMetadataSavingVideoHint => 'جاري حفظ الفيديو...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return 'حفظ الفيديو في المسودات و$destination';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return 'حفظ الفيديو في المسودات. لا يوجد فيديو مُعالَج بعد، لذا لن تُضاف نسخة إلى $destination.';
  }

  @override
  String get videoMetadataSaveForLaterButton => 'حفظ لاحقًا';

  @override
  String get videoMetadataPostSemanticLabel => 'زر النشر';

  @override
  String get videoMetadataPublishVideoHint => 'نشر الفيديو في الخلاصة';

  @override
  String get videoMetadataPostingVideoHint => 'جارٍ تجهيز الفيديو الخاص بك';

  @override
  String get videoMetadataShareReplyToFeedTitle => 'شارك أيضًا في موجزي';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'إيقافه يبقي هذا الفيديو داخل سلسلة التعليقات فقط.';

  @override
  String get videoMetadataFormNotReadyHint => 'أكمل النموذج للتفعيل';

  @override
  String get videoMetadataPostButton => 'نشر';

  @override
  String get videoMetadataOpenPreviewSemanticLabel => 'فتح شاشة معاينة المنشور';

  @override
  String get videoMetadataShareTitle => 'مشاركة';

  @override
  String get videoMetadataVideoDetailsSubtitle => 'تفاصيل الفيديو';

  @override
  String get videoMetadataClassicDoneButton => 'تم';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => 'تشغيل المعاينة';

  @override
  String get videoMetadataPausePreviewSemanticLabel => 'إيقاف المعاينة مؤقتًا';

  @override
  String get videoMetadataClosePreviewSemanticLabel => 'إغلاق معاينة الفيديو';

  @override
  String get videoMetadataRemoveSemanticLabel => 'إزالة';

  @override
  String get fullscreenFeedRemovedMessage => 'تمت إزالة الفيديو';

  @override
  String get fullscreenFeedEmptyMessage => 'لم يتبقَّ شيء لتشغيله هنا';

  @override
  String get settingsBadgesTitle => 'الشارات';

  @override
  String get settingsBadgesSubtitle =>
      'اقبل الجوائز وتحقّق من حالة الشارات الممنوحة.';

  @override
  String get badgesTitle => 'الشارات';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'متابعة المجتمع';

  @override
  String get badgeSubscribedAction => 'تتم متابعة المجتمع';

  @override
  String get badgeAcceptedHoldersTitle => 'أشخاص في هذا المجتمع';

  @override
  String get badgeSubscriptionLoadError =>
      'تعذر تحميل اشتراكات الشارات الخاصة بك. حاول مرة أخرى.';

  @override
  String get badgesLoadError => 'تعذّر تحميل الشارات';

  @override
  String get badgesUpdateError => 'تعذّر تحديث الشارة';

  @override
  String get badgesAwardedEmptyTitle => 'لا جوائز شارات بعد';

  @override
  String get badgesAwardedEmptySubtitle =>
      'عندما يمنحك أحدهم شارة Nostr، ستصلك هنا.';

  @override
  String get badgesStatusAccepted => 'مقبولة';

  @override
  String get badgesStatusNotAccepted => 'غير مقبولة';

  @override
  String get badgesActionRemove => 'إزالة';

  @override
  String get badgesActionAccept => 'قبول';

  @override
  String get badgesActionReject => 'رفض';

  @override
  String get badgesIssuedEmptyTitle => 'لا شارات ممنوحة بعد';

  @override
  String get badgesIssuedEmptySubtitle =>
      'ستظهر هنا حالة قبول الشارات التي تمنحها.';

  @override
  String get badgesIssuedNoRecipients => 'لم يُعثر على مستلمين لهذه الجائزة.';

  @override
  String get badgesRecipientAcceptedStatus => 'قبِلها المستلم';

  @override
  String get badgesRecipientWaitingStatus => 'بانتظار المستلم';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'مخفية ($count)',
      one: 'مخفية (1)',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => 'استعادة';

  @override
  String get badgesHiddenSnackbar => 'تم إخفاء الشارة';

  @override
  String get badgesHiddenSnackbarUndo => 'تراجع';

  @override
  String get badgesTabAwarded => 'المستلمة';

  @override
  String get badgesTabCreated => 'التي أنشأتها';

  @override
  String get badgesTabIssued => 'التي منحتها';

  @override
  String get badgesCreateAction => 'شارة جديدة';

  @override
  String get badgesCreatedEmptyTitle => 'لم تصنع أي شارة بعد';

  @override
  String get badgesCreatedEmptySubtitle => 'اصنع واحدة وامنحها لمن يستحقها.';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'مُنحت لـ $count أشخاص',
      one: 'مُنحت لشخص واحد',
      zero: 'لم تُمنح بعد',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'شارة جديدة';

  @override
  String get badgeEditorEditTitle => 'تعديل الشارة';

  @override
  String get badgeEditorNameLabel => 'الاسم';

  @override
  String get badgeEditorNameHint => 'خاطف الأضواء';

  @override
  String get badgeEditorIdentifierLabel => 'المعرّف';

  @override
  String get badgeEditorIdentifierHelp =>
      'هو جزء من عنوان الشارة، لذلك لا يتغير بعد إنشائها.';

  @override
  String get badgeEditorIdentifierTaken =>
      'لديك بالفعل شارة بهذا المعرّف. عدّل تلك الشارة — فالنشر هنا سيحل محلها.';

  @override
  String get badgeEditorIdentifierRequired =>
      'كل شارة تحتاج معرّفًا — اكتب واحدًا إن لم يملأه الاسم.';

  @override
  String get badgeEditorDescriptionLabel => 'الوصف';

  @override
  String get badgeEditorDescriptionHint => 'لمن يخطف الأنظار بمقطع واحد فقط.';

  @override
  String get badgeEditorArtworkLabel => 'الصورة';

  @override
  String get badgeEditorArtworkAdd => 'إضافة صورة';

  @override
  String get badgeEditorArtworkReplace => 'استبدال';

  @override
  String get badgeEditorArtworkError => 'تعذّر رفع هذه الصورة';

  @override
  String get badgeEditorArtworkRequired => 'كل شارة تحتاج إلى صورة.';

  @override
  String get badgeEditorArtworkRemove => 'إزالة الصورة';

  @override
  String get badgeEditorArtworkSheetTitle => 'صورة الشارة';

  @override
  String get badgeDetailDeleteAction => 'حذف الشارة';

  @override
  String get badgeDetailDeleteTitle => 'هل تحذف هذه الشارة؟';

  @override
  String get badgeDetailDeleteBody =>
      'يطلب هذا من المُرحِّلات إسقاط الشارة وكل ما منحته منها. يمكن للمُرحِّلات أن ترفض، ومن ثبّتها على ملفه يحتفظ بها حتى يزيلها بنفسه.';

  @override
  String get badgeDetailDeleteConfirm => 'حذف';

  @override
  String get badgeEditorSaveAction => 'نشر الشارة';

  @override
  String get badgeEditorSaveError => 'تعذّر نشر الشارة';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'لم يستجب $relays، لذا قد يؤدي النشر إلى استبدال شارة لا يمكننا رؤيتها. لم يُنشر شيء. يمكن إعادة المحاولة أو إزالة تلك المحولات.',
      many:
          'لم يستجب $relays، لذا قد يؤدي النشر إلى استبدال شارة لا يمكننا رؤيتها. لم يُنشر شيء. يمكن إعادة المحاولة أو إزالة تلك المحولات.',
      few:
          'لم يستجب $relays، لذا قد يؤدي النشر إلى استبدال شارة لا يمكننا رؤيتها. لم يُنشر شيء. يمكن إعادة المحاولة أو إزالة تلك المحولات.',
      two:
          'لم يستجب $relays، لذا قد يؤدي النشر إلى استبدال شارة لا يمكننا رؤيتها. لم يُنشر شيء. يمكن إعادة المحاولة أو إزالة هذين المحولين.',
      one:
          'لم يستجب $relays، لذا قد يؤدي النشر إلى استبدال شارة لا يمكننا رؤيتها. لم يُنشر شيء. يمكن إعادة المحاولة أو إزالة ذلك المحول.',
      zero:
          'لم يستجب $relays، لذا قد يؤدي النشر إلى استبدال شارة لا يمكننا رؤيتها. لم يُنشر شيء. يمكن إعادة المحاولة أو إزالة تلك المحولات.',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'لم يستجب محول Divine، لذا قد يؤدي النشر إلى استبدال شارة لا يمكننا رؤيتها. لم يُنشر شيء. يمكن إعادة المحاولة بعد قليل.';

  @override
  String get badgeEditorRelaysUnreachable =>
      'تعذّر الوصول إلى أي من محولاتك، لذا لم يُنشر شيء. يُرجى التحقق من الاتصال وإعادة المحاولة.';

  @override
  String get badgeEditorDefinitionMissing =>
      'لم تعد هذه الشارة موجودة على محولاتك، لذا لا يوجد ما يمكن تحديثه. ربما حُذفت في تطبيق آخر.';

  @override
  String get relaysManageAction => 'إدارة المحولات';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'لم يستجب $relays، لذلك لم يتغيّر شيء. يمكن إعادة المحاولة أو إزالة تلك المحولات.',
      many:
          'لم يستجب $relays، لذلك لم يتغيّر شيء. يمكن إعادة المحاولة أو إزالة تلك المحولات.',
      few:
          'لم يستجب $relays، لذلك لم يتغيّر شيء. يمكن إعادة المحاولة أو إزالة تلك المحولات.',
      two:
          'لم يستجب $relays، لذلك لم يتغيّر شيء. يمكن إعادة المحاولة أو إزالة هذين المحولين.',
      one:
          'لم يستجب $relays، لذلك لم يتغيّر شيء. يمكن إعادة المحاولة أو إزالة ذلك المحول.',
      zero:
          'لم يستجب $relays، لذلك لم يتغيّر شيء. يمكن إعادة المحاولة أو إزالة تلك المحولات.',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'لم يستجب محول Divine، لذلك لم يتغيّر شيء. يمكن إعادة المحاولة بعد قليل.';

  @override
  String get relaysUnreachableNothingChanged =>
      'تعذّر الوصول إلى أي من محولاتك، لذلك لم يتغيّر شيء. يُرجى التحقق من الاتصال وإعادة المحاولة.';

  @override
  String get badgeEditorLoadError => 'تعذّر تحميل هذه الشارة';

  @override
  String get badgeDetailTitle => 'شارة';

  @override
  String get badgeDetailMadeBy => 'من صنعها';

  @override
  String get badgeDetailWatchSeriesAction => 'شاهد سلسلة أبرز اللحظات';

  @override
  String get badgeDetailRecipientsTitle => 'مُنحت لـ';

  @override
  String get badgeDetailNoRecipients => 'لا أحد يملكها بعد.';

  @override
  String get badgeDetailAwardAction => 'امنح هذه الشارة';

  @override
  String get badgeDetailEditAction => 'تعديل الشارة';

  @override
  String get badgeDetailShareAction => 'مشاركة';

  @override
  String badgeDetailShareMessage(String link) {
    return 'شاهد هذه الشارة على Divine: $link';
  }

  @override
  String get badgeDetailRevokeAction => 'استرجاع الشارة';

  @override
  String get badgeDetailRevokeTitle => 'تسترجع هذه الشارة؟';

  @override
  String get badgeDetailRevokeBody =>
      'يطلب هذا من المُرحِّلات إسقاط ما منحته لهذا الشخص. يمكن للمُرحِّلات أن ترفض، وإن كان قد ثبّت الشارة على ملفه فستبقى هناك حتى يزيلها بنفسه. وفي كل الأحوال لن يُخطر بذلك.';

  @override
  String get badgeDetailRevokeSelfBody =>
      'يطلب هذا من المُرحِّلات إسقاط ما منحته لنفسك، ويزيل الشارة من ملفك. وإن رفضت المُرحِّلات الحذف، فلن يتغيّر شيء.';

  @override
  String get badgeDetailRevokeConfirm => 'استرجاع';

  @override
  String get badgeDetailRevokeSuccess => 'تم استرجاع الشارة';

  @override
  String get badgeDetailBlockClaimantsAction => 'حظر من يضعون الشارة';

  @override
  String get badgeDetailBlockClaimantsTitle => 'حظر من يضعون الشارة';

  @override
  String get badgeDetailBlockClaimantsLoadError =>
      'تعذّر تحميل من يضعون هذه الشارة';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle =>
      'لا أحد يضع هذه الشارة الآن';

  @override
  String get badgeDetailBlockClaimantsEmptyBody => 'لم نجد أحدًا لحظره الآن.';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حظر $count حسابات؟',
      one: 'حظر حساب واحد؟',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'ستُحظر $count حسابات تضع هذه الشارة الآن. لن تظهر منشوراتها في تغذياتك ولن يتم إبلاغها.',
      one: 'سيُحظر الحساب الذي يضع هذه الشارة الآن. لن تظهر منشوراته في تغذياتك ولن يتم إبلاغه.',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حظر $count حسابات',
      one: 'حظر حساب واحد',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => 'حظر من يقبل الشارة لاحقًا';

  @override
  String get badgeAutoBlockHelp =>
      'يتحقق هذا الجهاز عند عودتك ممن قبل الشارة مؤخرًا. تتم مزامنة الحظر بين الأجهزة. عند إيقاف الخيار في الأمان، يبقى الحظر الحالي.';

  @override
  String get badgeAutoBlockEnabled => 'الحظر التلقائي مفعّل لهذه الشارة.';

  @override
  String get badgeDetailBlockClaimantsSuccess => 'تم حظر من يضعون الشارة';

  @override
  String get badgeDetailBlockClaimantsFailure => 'تعذّر حظر من يضعون الشارة';

  @override
  String get badgeDetailLoadError => 'تعذّر تحميل هذه الشارة';

  @override
  String get badgeDetailMissing => 'لم نجد هذه الشارة على أي مُرحِّل.';

  @override
  String get badgeDetailActionError => 'لم تنجح العملية';

  @override
  String get badgeAwardTitle => 'منح شارة';

  @override
  String get badgeAwardPickAction => 'اختر أشخاصًا';

  @override
  String get badgeAwardManualLabel => 'أو الصق المفاتيح';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => 'اختر شخصًا واحدًا على الأقل.';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'امنحها لـ $count أشخاص',
      one: 'امنحها لشخص واحد',
      zero: 'امنح الشارة',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => 'امنح';

  @override
  String get badgeAwardToProfileAwarded => 'تم منحها';

  @override
  String get badgeAwardToProfileSuccess => 'تم منح الشارة';

  @override
  String get profileBadgeAwardedBy => 'من منحها';

  @override
  String get profileBadgeRecipients => 'المستلمون';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '+$count آخرين';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return 'شارة $name';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => 'شارة';

  @override
  String get profileBadgeFooterBody =>
      'الشارات جوائز صغيرة يمكن لأي شخص إنشاؤها على Nostr. امنح واحدة لصديق أو لصانع محتوى أو لشخص أسعد يومك.';

  @override
  String get profileBadgeFooterLink => 'أنشئ شارتك الخاصة';

  @override
  String get minorAccountReviewWelcomePageTitle => 'دليل العائلة';

  @override
  String get minorAccountReviewWelcomeTitle => 'لم تبلغ 16 بعد؟ لا بأس.';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle => 'نحتاج خطوة أخرى';

  @override
  String get minorAccountReviewModerationBody =>
      'طُلب منا إلقاء نظرة أدق على هذا الحساب لأنه قد يعود لشخص دون 16 عامًا. هذا المسار يبقي الخطوات التالية خاصة ويوجّهك إلى الطريق المناسب لعمرك.';

  @override
  String get minorAccountReviewRulesTitle => 'القواعد ليست واحدة في كل مكان';

  @override
  String get minorAccountReviewRulesBody =>
      'تتعامل الدول والمناطق المختلفة مع استخدام المراهقين لوسائل التواصل بطرق مختلفة. لذلك نطلب من العائلات التمهّل والتحقق من الحقائق واختيار الخطوة التالية معًا.';

  @override
  String get minorAccountReviewApproachTitle => 'كيف ينظر Divine إلى الأمر';

  @override
  String get minorAccountReviewApproachBody =>
      'نعتقد أن العادات الصحية مع التقنية تأتي من التوقف والتأمل وتوجيه الانتباه نحو أشياء أفضل، لا من التجسس على الأبناء أو تحويل الآباء إلى مراقبين. والأبحاث تدعم ذلك أيضًا.';

  @override
  String get minorAccountReviewLearnMoreTitle => 'المزيد للعائلات';

  @override
  String get minorAccountReviewKidsPolicyCta =>
      'اقرأ سياسة Divine الخاصة بالأطفال';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      'زر دليل Divine للعائلات للحصول على نصائح عملية وأدوات للحوار وموارد تساعد المراهقين على استخدام وسائل التواصل بأمان أكبر.';

  @override
  String get minorAccountReviewFamilyResourcesCta =>
      'احصل على أدلة ونصائح للعائلات';

  @override
  String get minorAccountReviewFooter =>
      'إذا كنت في 16 أو أكبر ووصلت إلى هنا بالخطأ، تواصل مع دعم Divine ليراجع الأمر شخص حقيقي.';

  @override
  String get minorAccountReviewTitle => 'مراجعة الحساب';

  @override
  String get minorAccountReviewCheckingStatusTitle =>
      'جارٍ التحقق من حالة الحساب...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'يرجى الانتظار بينما نؤكد حالة المراجعة الحالية لهذا الحساب.';

  @override
  String get minorAccountReviewDefaultTitle => 'مطلوب مراجعة الحساب';

  @override
  String get minorAccountReviewDefaultBody =>
      'علينا مراجعة هذا الحساب قبل أن يتمكن من استخدام Divine بشكل طبيعي.';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'رقم الحالة: $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'رقم الحالة';

  @override
  String get minorAccountReviewRestrictionsTitle => 'ما هو مقيّد الآن';

  @override
  String get minorAccountReviewRestrictionPosting => 'النشر متوقف مؤقتًا';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'التعليقات والإعجابات وإعادة النشر والمتابعات متوقفة مؤقتًا';

  @override
  String get minorAccountReviewRestrictionMessaging =>
      'بدء الرسائل العادية أو الرد عليها متوقف مؤقتًا';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'الدعم ورسالة الإشراف الخاصة بك تبقى متاحة';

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
  String get minorAccountReviewOpenModerationMessage => 'فتح رسالة الإشراف';

  @override
  String get minorAccountReviewOpenReviewPage => 'فتح صفحة المراجعة';

  @override
  String get minorAccountReviewCheckAgain => 'تحقق مرة أخرى';

  @override
  String get minorAccountReviewLogOut => 'تسجيل الخروج';

  @override
  String get minorAccountReviewNextStepTitle => 'الخطوة التالية';

  @override
  String get minorAccountReviewNextStepBody =>
      'افتح مركز الدعم أو رسالة الإشراف إذا احتجت مساعدة بشأن هذه المراجعة.';

  @override
  String get minorAccountReviewInProgressTitle => 'المراجعة جارية';

  @override
  String get minorAccountReviewInProgressBody =>
      'لدينا ما نحتاجه في الوقت الحالي. يراجع فريقنا هذه الحالة قبل إعادة الوصول الطبيعي إلى الحساب.';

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
  String get minorAccountReviewUnder13Title => 'حسابات أقل من 13';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'إذا كان هذا الحساب يعود لشخص دون 13 عامًا، فيجب على أحد الوالدين أو الوصي مراسلة $supportEmail مع ذكر رقم الحالة.';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle =>
      'لا يمكننا منحك حسابًا بعد';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine ليس مصممًا للأطفال دون 13 عامًا، وقواعد وسائل التواصل حول العالم تقيّد أيدينا.\n\nأشياء كثيرة على الإنترنت تدفعك للكذب كي تحصل على ما تريد، ونحن نكره ذلك. إنه الدرس الخاطئ في الحياة، ولن نعلّمك إياه هنا.';

  @override
  String get minorAccountReviewUnder13FamilyTitle =>
      'ما يمكن لعائلتك فعله بدلاً من ذلك';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      'يمكن لأحد الوالدين أو الوصي أن يملك الحساب ويتولى النشر، ويمكنك بالتأكيد أن تظهر في الفيديوهات معهم. نريد للعائلات أن تستمتع بـ Divine بالطريقة التي تناسبها.';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => 'عندما تبلغ 13';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'حسب القواعد في المكان الذي تعيش فيه، قد تتمكن من العودة وطلب حساب خاص بك. وفي تلك الحالة، إذا كان عمرك بين 13 و15، ستحتاج موافقة أحد الوالدين أو الوصي.';

  @override
  String get minorAccountReviewUnder13HonestyTitle =>
      'لماذا لن نطلب منك ببساطة الرجوع';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'الكثير من الإنترنت مُصمَّم لمكافأة الناس على قول أي شيء يعبرهم البوابة. لا نظن أن هذا أمر جيد. نعم، يمكنك الرجوع والقول إنك أكبر سنًا مما أنت عليه، لكن ذلك لن يكون صادقًا، ولن ندرّبك على الكذب لتحصل على ما تريد.';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      'نحاول مساعدة الشباب على استخدام Divine بطرق صحية وإيجابية لهم وللأشخاص من حولهم. علينا أيضًا اتباع قوانين تختلف من مكان لآخر. لذا، إذا كنت دون 13 عامًا، فالجواب هو أنه لا يمكنك امتلاك حسابك الخاص اليوم.';

  @override
  String get minorAccountReviewParentSupportInstructions =>
      'تعليمات دعم الوالدين';

  @override
  String get minorAccountReviewErrorTitle =>
      'تعذّر علينا تحميل حالة مراجعة حسابك.';

  @override
  String get minorAccountReviewErrorBody => 'يرجى المحاولة مرة أخرى بعد قليل.';

  @override
  String get minorAccountReviewTryAgain => 'حاول مرة أخرى';

  @override
  String get minorAccountReviewBackToReview => 'العودة إلى مراجعة الحساب';

  @override
  String get minorAccountReviewUnder13SupportTitle => 'دعم الوالدين';

  @override
  String get minorAccountReviewUnder13Heading =>
      'يجب على أحد الوالدين أو الوصي التواصل مع Divine';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      'بالنسبة للحسابات التي يُرجَّح أن أصحابها دون 13 عامًا، الخطوة التالية هي تواصل أحد الوالدين أو الوصي عبر البريد.';

  @override
  String get minorAccountReviewSupportEmailLabel => 'بريد الدعم';

  @override
  String get minorAccountReviewCopySupportEmail => 'نسخ بريد الدعم';

  @override
  String get minorAccountReviewSupportEmailCopied => 'تم نسخ بريد الدعم';

  @override
  String get minorAccountReviewCopyCaseId => 'نسخ رقم الحالة';

  @override
  String get minorAccountReviewCaseIdCopied => 'تم نسخ رقم الحالة';

  @override
  String get minorAccountReviewUnavailable => 'غير متاح';

  @override
  String get minorAccountReviewUnder13Instructions =>
      'اطلب من أحد الوالدين أو الوصي ذكر رقم الحالة وتوضيح أنه يتواصل مع Divine بشأن مراجعة هذا الحساب.';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return 'مراجعة حساب لمن هم دون 13 للحالة $caseId';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'مرحبًا فريق دعم Divine،\n\nأنا أحد والدي طفل دون 13 عامًا أو الوصي عليه، وأتواصل معكم بشأن حالة مراجعة الحساب $caseId.\n\nشكرًا لكم.';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle => 'محاكاة مراجعة حساب قاصر';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => 'الحالة الحالية';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return 'مقيّد ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'نشط';

  @override
  String get devOptionsMinorReviewStateLoading => 'جارٍ التحميل...';

  @override
  String get devOptionsMinorReviewStateError => 'خطأ في تحميل الحالة';

  @override
  String get devOptionsMinorReviewClearTitle => 'مسح تجاوز المحاكاة';

  @override
  String get devOptionsMinorReviewClearSubtitle =>
      'استخدم الخادم أو الحالة النشطة الافتراضية مجددًا';

  @override
  String get devOptionsMinorReviewTeenTitle => 'محاكاة حالة مراجعة 13–15';

  @override
  String get devOptionsMinorReviewTeenSubtitle =>
      'حساب مقيّد مع مسار التواصل مع الوالدين';

  @override
  String get devOptionsMinorReviewUnder13Title =>
      'محاكاة حالة دعم لمن هم دون 13';

  @override
  String get devOptionsMinorReviewUnder13Subtitle =>
      'حساب مقيّد مع تعليمات بريد الوالدين فقط';

  @override
  String get devOptionsMinorReviewClearedToast =>
      'تم مسح محاكاة مراجعة حساب القاصر';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      'تم تفعيل حالة الدعم المحاكاة لمن هم دون 13';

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
  String get devOptionsProtectedMinorSimulationTitle => 'محاكاة القاصر المحمي';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => 'الحالة الحالية';

  @override
  String get devOptionsProtectedMinorStateProtected => 'قاصر محمي (13–15)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => 'غير محمي';

  @override
  String get devOptionsProtectedMinorStateLoading => 'جارٍ التحميل…';

  @override
  String get devOptionsProtectedMinorStateError => 'خطأ في قراءة الحالة';

  @override
  String get devOptionsProtectedMinorOverrideNone =>
      'بدون تجاوز (حالة الحساب الحقيقية)';

  @override
  String get devOptionsProtectedMinorOverrideProtected => 'تجاوز: فرض الحماية';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected =>
      'تجاوز: فرض عدم الحماية';

  @override
  String get devOptionsProtectedMinorSimulateTitle =>
      'محاكاة قاصر محمي (13–15)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      'افرض حالة القاصر المحمي لاختبار حمايات ‎#175/#176';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle => 'محاكاة شخص بالغ';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      'افرض عدم الحماية (نفي صريح، يختلف عن عدم وجود تجاوز)';

  @override
  String get devOptionsProtectedMinorClearTitle => 'مسح التجاوز';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'العودة إلى حالة الحساب الحقيقية من Keycast';

  @override
  String get devOptionsProtectedMinorEnabledToast =>
      'تم فرض حالة القاصر المحمي';

  @override
  String get devOptionsProtectedMinorNonMinorToast =>
      'تم إيقاف حالة القاصر المحمي';

  @override
  String get devOptionsProtectedMinorClearedToast =>
      'تم مسح تجاوز القاصر المحمي';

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
  String get commentsRecordVideoButtonLabel => 'سجّل تعليق فيديو';

  @override
  String get commentsOpenVideoLabel => 'افتح تعليق الفيديو';

  @override
  String get commentsMuteVideoReplyLabel => 'اكتم رد الفيديو';

  @override
  String get commentsUnmuteVideoReplyLabel => 'ألغِ كتم رد الفيديو';

  @override
  String get commentsOpenReplyParentLabel => 'افتح الفيديو الذي يرد عليه هذا';

  @override
  String get commentsReplyParentSectionTitle => 'ردًا على';

  @override
  String commentsReplyParentLabel(String target) {
    return 'رد على $target';
  }

  @override
  String get commentsReplyParentFallbackLabel => 'رد على فيديو';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return 'حساب $platform موثّق: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => 'الحسابات الموثّقة';

  @override
  String get profileEditGetVerifiedCta => 'وثّق حسابك';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'اربط حساباتك على وسائل التواصل ليعرف الناس أنّك أنت فعلًا.';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'زيارة الموقع: $url';
  }

  @override
  String get profileCouldNotOpenWebsite => 'تعذّر فتح الموقع';

  @override
  String get videoMetadataEditCoverTitle => 'تعديل الغلاف';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel => 'تجاهل تغييرات الغلاف';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      'استخدام الإطار المحدد كغلاف للفيديو';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'التنقل عبر الفيديو لاختيار إطار الغلاف';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return 'الحلقة $number من $count';
  }

  @override
  String get videoEditorSeriesAddCut => 'قص هنا';

  @override
  String get videoEditorSeriesRemoveCut => 'إزالة القص';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return 'القص بين الحلقة $first والحلقة $second';
  }

  @override
  String get videoRecorderSixtySecondsMode => 'سلسلة 60 ث';

  @override
  String get videoRecorderSixtySecondsTitle => 'دقيقة واحدة على حلقات';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'مدة فيديوهات Divine لا تتجاوز 6.3 ثانية، لذا تُقص دقيقتك إلى حلقات تُنشر بالترتيب كسلسلة. تريد قصًا مختلفًا؟ حرّك نقاط القص أو أضف المزيد في المحرّر.';

  @override
  String get videoMetadataTagsPickerSearchHint => 'ابحث أو أضف وسوماً';

  @override
  String get videoMetadataTagsPickerEmptyHint =>
      'أضف وسوماً ليكتشف الآخرون فيديوك';

  @override
  String get videoMetadataTagsPickerNoResults => 'لا توجد وسوم مطابقة';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'يمكن أن يصل طول الوسم إلى $max حرف.',
      many: 'يمكن أن يصل طول الوسم إلى $max حرفًا.',
      few: 'يمكن أن يصل طول الوسم إلى $max أحرف.',
      two: 'يمكن أن يصل طول الوسم إلى $max حرفين.',
      one: 'يمكن أن يصل طول الوسم إلى $max حرف.',
      zero: 'يمكن أن يصل طول الوسم إلى $max حرف.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'يمكنك إضافة ما يصل إلى $max وسم.',
      many: 'يمكنك إضافة ما يصل إلى $max وسمًا.',
      few: 'يمكنك إضافة ما يصل إلى $max وسوم.',
      two: 'يمكنك إضافة ما يصل إلى $max وسمين.',
      one: 'يمكنك إضافة ما يصل إلى $max وسم.',
      zero: 'يمكنك إضافة ما يصل إلى $max وسم.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'يمكنك إضافة ما يصل إلى $max وسم.',
      many: 'يمكنك إضافة ما يصل إلى $max وسمًا.',
      few: 'يمكنك إضافة ما يصل إلى $max وسوم.',
      two: 'يمكنك إضافة ما يصل إلى $max وسمين.',
      one: 'يمكنك إضافة ما يصل إلى $max وسم.',
      zero: 'يمكنك إضافة ما يصل إلى $max وسم.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حذف $count وسم يُفسح المجال لآخر.',
      many: 'حذف $count وسمًا يُفسح المجال لآخر.',
      few: 'حذف $count وسوم يُفسح المجال لآخر.',
      two: 'حذف وسمين يُفسح المجال لآخر.',
      one: 'حذف وسم واحد يُفسح المجال لآخر.',
      zero: 'حذف $count وسم يُفسح المجال لآخر.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$count من $max حرف',
      many: '$count من $max حرفًا',
      few: '$count من $max أحرف',
      two: '$count من $max حرفين',
      one: '$count من $max حرف',
      zero: '$count من $max حرف',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return 'إضافة \"#$tag\"';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag، من ملصق في الفيديو';
  }

  @override
  String get authUnder16Prefix => 'لست في السادسة عشرة بعد؟ لا بأس. ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'وإليك السبب';

  @override
  String get generalSettingsHoldToRecord => 'اضغط مطولاً للتسجيل';

  @override
  String get generalSettingsHoldToRecordSubtitle =>
      'يبدأ التسجيل عند الضغط المطوّل ويتوقف عند الإفراج';

  @override
  String get settingsBackUpRecordings =>
      'النسخ الاحتياطي للتسجيلات في معرض الصور';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      'يحفظ نسخة من كل تسجيل جديد في معرض الصور. يمكن للتطبيقات الأخرى وخدمات النسخ الاحتياطي للصور على السحابة رؤيتها هناك.';

  @override
  String get settingsMirrorFrontCamera => 'عكس الكاميرا الأمامية';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      'يحفظ مقاطع الكاميرا الأمامية كما تظهر في المعاينة. تظهر النصوص في اللقطة معكوسة.';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم نشر $count مقاطع فيديو في ملفك الشخصي',
      one: 'تم نشر الفيديو في ملفك الشخصي',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'إرسال رسالة';

  @override
  String get emojiPickerSearchHint => 'بحث';

  @override
  String get emojiCategoryRecent => 'الأخيرة';

  @override
  String get emojiCategorySmileys => 'الوجوه والأشخاص';

  @override
  String get emojiCategoryAnimals => 'الحيوانات والطبيعة';

  @override
  String get emojiCategoryFood => 'الطعام والشراب';

  @override
  String get emojiCategoryActivities => 'الأنشطة';

  @override
  String get emojiCategoryTravel => 'السفر والأماكن';

  @override
  String get emojiCategoryObjects => 'الأشياء';

  @override
  String get emojiCategorySymbols => 'الرموز';

  @override
  String get emojiCategoryFlags => 'الأعلام';

  @override
  String get videoEditorMarkerLabel => 'علامة';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel =>
      'إضافة علامة إلى المخطط الزمني';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel =>
      'إزالة علامة من المخطط الزمني';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      'إزالة العلامة عند رأس التشغيل';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => 'حذف العلامة؟';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'سيؤدي هذا إلى إزالة العلامة من المخطط الزمني. سيبقى تعديلك كما هو.';

  @override
  String get videoEditorVolumeLongPressHint =>
      'كتم صوت جميع المسارات أو إلغاء الكتم';

  @override
  String get videoEditorSplitFailed => 'فشل التقسيم. يرجى المحاولة مرة أخرى.';

  @override
  String get videoEditEditSubtitles => 'تعديل الترجمات';

  @override
  String get subtitleEditorTitle => 'تعديل الترجمات';

  @override
  String get subtitleEditorSave => 'حفظ';

  @override
  String get subtitleEditorProcessing =>
      'ما زالت الترجمات قيد الإنشاء. عُد بعد لحظة.';

  @override
  String get subtitleEditorNoSpeech =>
      'لم يتم رصد أي كلام في هذا الفيديو، لذا لا يوجد ما يمكن كتابته كترجمة.';

  @override
  String get subtitleEditorWriteOwn => 'اكتبها بنفسك';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'يحتوي هذا الفيديو على ترجمات بالفعل. عند كتابة ترجمات جديدة، سيؤدي الحفظ إلى استبدال الترجمات القديمة.';

  @override
  String get subtitleEditorAddCue => 'أضف سطرًا';

  @override
  String get subtitleEditorRemoveCue => 'احذف هذا السطر';

  @override
  String get subtitleEditorPreviewUnavailable =>
      'لا يمكن تشغيل الفيديو الآن، لكن ما زال بإمكانك تصحيح التسميات التوضيحية.';

  @override
  String get subtitleEditorPlayPreview => 'شغّل الفيديو';

  @override
  String get subtitleEditorPausePreview => 'أوقف الفيديو مؤقتًا';

  @override
  String get subtitleEditorInvalidHint =>
      'كل سطر يحتاج نصًا ونهاية بعد بدايته.';

  @override
  String get subtitleEditorLoadError => 'تعذّر تحميل الترجمات. حاول مرّة أخرى.';

  @override
  String get subtitleEditorSaveSuccess => 'تم تحديث الترجمات';

  @override
  String get subtitleEditorSaveError => 'تعذّر حفظ الترجمات. حاول مرّة أخرى.';

  @override
  String get subtitleEditorRetry => 'إعادة المحاولة';

  @override
  String get subtitleEditorCueHint => 'نص الترجمة';

  @override
  String get imageCropEditorRotateLabel => 'تدوير';

  @override
  String get imageCropEditorFlipLabel => 'قلب';

  @override
  String get imageCropEditorResetLabel => 'إعادة تعيين';

  @override
  String get imageCropEditorCloseSemanticLabel => 'إلغاء الاقتصاص';

  @override
  String get imageCropEditorDoneSemanticLabel => 'تطبيق الاقتصاص';

  @override
  String get imageCropEditorProcessing => 'جارٍ تطبيق الاقتصاص…';

  @override
  String get backgroundUploadNotificationTitle => 'جارٍ رفع الفيديو';

  @override
  String get monetizationSettingsTitle => 'دعم المبدعين';

  @override
  String get monetizationSettingsSubtitle => 'أضف روابط الإكرامية والاشتراك';

  @override
  String get monetizationSettingsIntroTitle => 'روابط خارجية فقط';

  @override
  String get monetizationSettingsIntroBody =>
      'أضف وجهات تتحكم بها بنفسك. لا يتولى Divine الدفع أبدًا ولا يفتح محتوى داخل التطبيق عبر هذه الروابط.';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count رابط نشط في ملفك',
      many: '$count رابطًا نشطًا في ملفك',
      few: '$count روابط نشطة في ملفك',
      two: 'رابطان نشطان في ملفك',
      one: 'رابط نشط واحد في ملفك',
      zero: 'لا توجد روابط نشطة في ملفك',
    );
    return '$_temp0';
  }

  @override
  String get monetizationSettingsTipSection => 'أرسل إكرامية';

  @override
  String get monetizationSettingsSubscriptionSection => 'اشترك / ادعم';

  @override
  String get monetizationSettingsSave => 'حفظ روابط الدعم';

  @override
  String get monetizationSettingsSaving => 'جارٍ الحفظ...';

  @override
  String get monetizationSettingsSaved => 'تم تحديث روابط الدعم';

  @override
  String get monetizationSettingsSaveFailed =>
      'تعذّر حفظ روابط الدعم. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get monetizationSettingsErrorEmpty => 'أضف معرّفًا أو رابطًا.';

  @override
  String get monetizationSettingsErrorInvalid => 'هذا الرابط لا يبدو صحيحًا.';

  @override
  String get monetizationSettingsErrorWrongProvider =>
      'استخدم رابطًا خاصًا بهذا المزوّد.';

  @override
  String get monetizationSettingsHintCashApp => '‏\$cashtag أو رابط cash.app';

  @override
  String get monetizationSettingsHintPayPal => 'معرّف PayPal.me أو رابط';

  @override
  String get monetizationSettingsHintVenmo => 'معرّف Venmo أو رابط';

  @override
  String get monetizationSettingsHintPatreon => 'معرّف Patreon أو رابط';

  @override
  String get monetizationSettingsHintSubstack => 'نطاق Substack أو رابط';

  @override
  String get monetizationSettingsHintMedium => 'معرّف Medium أو رابط';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'معرّف Open Collective أو رابط';

  @override
  String get profileSupportSheetTitle => 'ادعم هذا المبدع';

  @override
  String get profileSupportSheetBody =>
      'تُفتح هذه الروابط خارج Divine. لا شيء هنا يفتح محتوى داخل التطبيق.';

  @override
  String get profileSupportTipSection => 'أرسل إكرامية';

  @override
  String get profileSupportSubscriptionSection => 'اشترك / ادعم';

  @override
  String get profileSupportButtonLabel => 'ادعم';

  @override
  String get monetizationTipsSettingsTitle => 'الإكراميات';

  @override
  String get monetizationTipsSettingsSubtitle => 'أضف روابط إكرامية اختيارية';

  @override
  String get monetizationTipsSettingsIntroTitle => 'إكراميات اختيارية فقط';

  @override
  String get monetizationTipsSettingsIntroBody =>
      'الإكراميات هدايا اختيارية بين المستخدمين. لا تفتح محتوى أو اشتراكات أو ميزات أو ترتيبًا أو ظهورًا أو وصولًا في Divine.';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count رابط إكرامية نشط في ملفك',
      many: '$count رابط إكرامية نشطًا في ملفك',
      few: '$count روابط إكرامية نشطة في ملفك',
      two: 'رابطا إكرامية نشطان في ملفك',
      one: 'رابط إكرامية نشط واحد في ملفك',
      zero: 'لا توجد روابط إكرامية نشطة في ملفك',
    );
    return '$_temp0';
  }

  @override
  String get monetizationTipsSettingsSave => 'حفظ روابط الإكرامية';

  @override
  String get monetizationTipsSettingsSaved => 'تم تحديث روابط الإكرامية';

  @override
  String get profileTipButtonLabel => 'إكرامية';

  @override
  String get profileTipSheetTitle => 'أعطِ هذا المبدع إكرامية';

  @override
  String get profileTipSheetBody =>
      'تُفتح روابط الإكرامية خارج Divine. وهي اختيارية ولا تفتح محتوى أو اشتراكات أو ميزات أو وصولًا في Divine.';

  @override
  String get settingsStorageTitle => 'التخزين';

  @override
  String get settingsStorageUsedByDivine => 'مستخدم بواسطة Divine';

  @override
  String get settingsStorageCacheLegend => 'ذاكرة التخزين المؤقت';

  @override
  String get settingsStorageOtherLegend => 'التطبيقات الأخرى والنظام';

  @override
  String get settingsStorageFreeLegend => 'المساحة الفارغة';

  @override
  String get settingsStorageFreeUpSpace => 'إخلاء مساحة';

  @override
  String settingsStorageFreeUpButton(String size) {
    return 'إخلاء $size';
  }

  @override
  String get settingsStorageFreeUpHint => 'تبقى مقاطعك ومسوداتك كما هي.';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return 'إخلاء $size؟';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'سيؤدي هذا إلى إزالة مقاطع الفيديو المخزّنة مؤقتًا والصور المصغّرة والملفات التي لم يعد يستخدمها أي مقطع أو مسودة. تبقى مقاطعك ومسوداتك كما هي.';

  @override
  String get settingsStorageFreeUpConfirmAction => 'إخلاء';

  @override
  String settingsStorageFreedUp(String size) {
    return 'تم إخلاء $size';
  }

  @override
  String get settingsStorageVideoCacheTitle => 'ذاكرة الفيديو المؤقتة';

  @override
  String get settingsStorageVideoCacheDescription =>
      'تُحفظ مقاطع الفيديو التي تشاهدها لفترة حتى تبدأ فورًا في المرة القادمة.';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return 'تلقائي، حتى $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return 'حتى $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => 'حل المشكلات';

  @override
  String get settingsStorageFixProblemsSubtitle =>
      'افحص مقاطعك أو أعد ضبط بيانات التطبيق';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يتعذر تشغيل $count مقطع',
      many: 'يتعذر تشغيل $count مقطعًا',
      few: 'يتعذر تشغيل $count مقاطع',
      two: 'يتعذر تشغيل مقطعين',
      one: 'يتعذر تشغيل مقطع واحد',
      zero: 'لا توجد مقاطع يتعذر تشغيلها',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle =>
      'ملف الفيديو مفقود. انقر لإزالته.';

  @override
  String settingsStorageTrashTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع محذوف',
      many: '$count مقطعًا محذوفًا',
      few: '$count مقاطع محذوفة',
      two: 'مقطعان محذوفان',
      one: 'مقطع واحد محذوف',
      zero: 'لا توجد مقاطع محذوفة',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'ما زالت تشغل $size. انقر لإفراغ المهملات.';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'يشمل ذلك مقاطع من حساباتك الأخرى على هذا الجهاز.';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تسجيل ليست في مكتبتك',
      many: '$count تسجيلًا ليست في مكتبتك',
      few: '$count تسجيلات ليست في مكتبتك',
      two: 'تسجيلان ليسا في مكتبتك',
      one: 'تسجيل واحد ليس في مكتبتك',
      zero: 'لا توجد تسجيلات خارج مكتبتك',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '$size قيد الاستخدام. انقر للحذف.';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حذف $count تسجيل؟',
      many: 'حذف $count تسجيلًا؟',
      few: 'حذف $count تسجيلات؟',
      two: 'حذف تسجيلين؟',
      one: 'حذف تسجيل واحد؟',
      zero: 'حذف التسجيلات؟',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'لا يستخدم أي مقطع أو مسودة هذه التسجيلات، لكنها لا تزال من فيديوهاتك. حذفها يحرر $size، ولا يمكن التراجع عنه.',
      many:
          'لا يستخدم أي مقطع أو مسودة هذه التسجيلات، لكنها لا تزال من فيديوهاتك. حذفها يحرر $size، ولا يمكن التراجع عنه.',
      few:
          'لا يستخدم أي مقطع أو مسودة هذه التسجيلات، لكنها لا تزال من فيديوهاتك. حذفها يحرر $size، ولا يمكن التراجع عنه.',
      two:
          'لا يستخدم أي مقطع أو مسودة هذين التسجيلين، لكنهما لا يزالان من فيديوهاتك. حذفهما يحرر $size، ولا يمكن التراجع عنه.',
      one:
          'لا يستخدم أي مقطع أو مسودة هذا التسجيل، لكنه لا يزال فيديو خاصًا بك. حذفه يحرر $size، ولا يمكن التراجع عنه.',
      zero:
          'لا يستخدم أي مقطع أو مسودة هذه التسجيلات. حذفها يحرر $size، ولا يمكن التراجع عنه.',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => 'تم حذف التسجيلات';

  @override
  String get settingsStorageChecking => 'جارٍ الفحص…';

  @override
  String get settingsStorageMeasuring => 'جارٍ الحساب…';

  @override
  String get settingsStorageContentSectionTitle => 'مقاطعك ومسوداتك';

  @override
  String get settingsStorageLibraryDescription =>
      'ابحث عن المقاطع التالفة التي يفتقد ملف الفيديو الخاص بها.';

  @override
  String get settingsStorageScanButton => 'فحص المكتبة';

  @override
  String get settingsStorageLibraryHealthy => 'لم يتم العثور على مقاطع تالفة';

  @override
  String get settingsStorageBrokenClipsRemoved => 'تمت إزالة المقاطع التالفة';

  @override
  String get settingsStorageError => 'حدث خطأ ما';

  @override
  String get settingsStorageMaxVideoCacheLabel =>
      'الحد الأقصى لذاكرة تخزين الفيديو المؤقتة';

  @override
  String get settingsStorageAutoCacheTitle => 'تحديد الحجم تلقائيًا';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'يتقلّص مع امتلاء هاتفك للمساعدة في إبقاء مساحة تخزين فارغة.';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return 'استخدام ما يصل إلى $size للفيديوهات';
  }

  @override
  String get settingsStorageAutoCacheLowSpace =>
      'أصغر من المعتاد لأن مساحة الهاتف توشك على النفاد';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ $count مقطع فيديو';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle =>
      'إزالة المقاطع التالفة؟';

  @override
  String get settingsStorageRepairDescription =>
      'إذا كان التطبيق يتعطل أو يتصرف بغرابة، فإعادة ضبط بياناته المحلية تحل المشكلة غالبًا. مقاطعك ومسوداتك تبقى كما هي.';

  @override
  String get settingsStorageRepairButton => 'إعادة ضبط بيانات التطبيق';

  @override
  String get settingsStorageRepairConfirmTitle => 'إعادة ضبط بيانات التطبيق؟';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'سيؤدي هذا إلى مسح بيانات الموجز المخزنة مؤقتًا والملفات المؤقتة. تبقى مقاطعك ومسوداتك وإعداداتك وتسجيل دخولك، لكن عليك إعادة تشغيل التطبيق بعد ذلك.';

  @override
  String settingsStorageRepairFootprint(String size) {
    return 'سيتم حذف $size';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'إعادة ضبط';

  @override
  String get settingsStorageRepairInProgress => 'جارٍ إعادة الضبط…';

  @override
  String get settingsStorageRepairSuccess =>
      'تم — أعد تشغيل التطبيق لإنهاء العملية.';

  @override
  String get settingsStorageRepairFailure =>
      'تعذّرت إعادة ضبط كل شيء. حاول مرة أخرى بعد إعادة التشغيل.';

  @override
  String get nostrSettingsSignatureVerification => 'التحقق من التوقيع';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'اختر متى يتحقق Divine من توقيعات أحداث المرحلات. يتم التحقق من معرّفات الأحداث أولاً دائماً.';

  @override
  String get nostrSettingsSignatureVerificationAll => 'كل المرحلات';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      'الأكثر أماناً. تحقق من توقيع كل حدث من كل مرحل.';

  @override
  String get nostrSettingsSignatureVerificationUntrusted =>
      'المرحلات غير الموثوقة';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      'تجاوز الفحوصات للمرحلات الموجودة بالفعل في مجموعتك المضبوطة.';

  @override
  String get nostrSettingsSignatureVerificationNonDivine => 'مرحلات غير Divine';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'ثق بمرحلات Divine، وتحقق من الباقي.';

  @override
  String get settingsCrosspostingTitle => 'النشر المتقاطع';

  @override
  String get settingsCrosspostingSubtitle => 'شارك فيديوهاتك على منصّات أخرى';

  @override
  String get crosspostingSignInRequired =>
      'سجّل الدخول بـ Divine لإدارة النشر المتقاطع';

  @override
  String get crosspostingLoadFailed => 'تعذّر تحميل إعدادات النشر المتقاطع';

  @override
  String get crosspostingNoPlatforms => 'لا توجد منصّات نشر متقاطع متاحة الآن';

  @override
  String get crosspostingRetry => 'إعادة المحاولة';

  @override
  String get crosspostingNotConnected => 'غير متصل';

  @override
  String get crosspostingConnected => 'متصل';

  @override
  String get crosspostingNeedsReconnect => 'يحتاج إعادة ربط';

  @override
  String get crosspostingConnect => 'ربط';

  @override
  String get crosspostingReconnect => 'إعادة الربط';

  @override
  String get crosspostingDisconnect => 'إلغاء الربط';

  @override
  String get crosspostingModeOff => 'إيقاف';

  @override
  String get crosspostingModeManual => 'يدوي';

  @override
  String get crosspostingModeManualSubtitle => 'تختار لكل فيديو';

  @override
  String get crosspostingModeAutomatic => 'تلقائي';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'الفيديوهات القادمة تُنشر تلقائيًا — فقط الفيديوهات التي تنشرها بعد تفعيل هذا';

  @override
  String get crosspostingNotConnectedError =>
      'اربط هذه المنصّة أولًا لتغيير طريقة النشر عليها.';

  @override
  String get crosspostingGenericError => 'حدث خطأ ما. حاول مرة أخرى.';

  @override
  String get crosspostingCallbackTimeoutError =>
      'لم يصلنا أي رد من صفحة تسجيل الدخول. إذا أكملت الربط هناك، فحدّث الصفحة — قد يكون حسابك مرتبطًا بالفعل.';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return 'تم ربط $platform';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return 'تعذّر ربط $platform';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return 'تم إلغاء الاتصال على $platform';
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
      'يحصل الداعمون على حزم ملصقات إضافية للفيديوهات والدردشة.';

  @override
  String get supporterJoinLabel => 'الانضمام إلى داعمي Divine';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name من $badge';
  }

  @override
  String get supporterLightboxBadge => 'داعمي Divine';

  @override
  String get supporterLightboxBody =>
      'دعمٌ للتطبيق المستقل من أجل إنترنت أكثر انفتاحًا وإبداعًا.';

  @override
  String get supporterLightboxBenefitIndependent =>
      'يساعد على بقاء Divine مستقلًا';

  @override
  String get supporterLightboxBenefitFeatures => 'يدعم ميزات جديدة ومثيرة';

  @override
  String get supporterLightboxBenefitCommunity => 'يغذّي مجتمعًا أكثر إبداعًا';

  @override
  String get supporterLightboxMaybeLater => 'ربما لاحقًا';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'داعمو Divine';

  @override
  String get supporterTileSubtitle => 'ادعم Divine باشتراك اختياري.';

  @override
  String get supporterHeroTitle => 'ساعد Divine على الاستمرار';

  @override
  String get supporterActiveBadge =>
      'أنت داعم لـ Divine. شكرًا لإبقائك هذا مستمرًا.';

  @override
  String get supporterPreparingCheckout => 'جارٍ تجهيز الدفع…';

  @override
  String get supporterPurchasePending => 'عملية شرائك في انتظار الموافقة.';

  @override
  String get supporterPurchaseConfirming => 'جارٍ تأكيد دعمك…';

  @override
  String get supporterStoreChecking => 'جارٍ التحقق من المتجر…';

  @override
  String get supporterUnavailable => 'اشتراكات الدعم غير متاحة هنا حاليًا.';

  @override
  String get supporterStoreNotInThisBuild =>
      'العضويات في هذا الإصدار من Divine تتم عبر Google Play أو App Store. طرق أخرى لدعم Divine في الطريق.';

  @override
  String get supporterPricePerMonth => 'شهريًا';

  @override
  String get supporterPricePerYear => 'سنويًا';

  @override
  String supporterSavePercent(String percent) {
    return 'توفير $percent';
  }

  @override
  String get supporterRestorePurchases => 'استعادة المشتريات';

  @override
  String get supporterTermsOfUse => 'شروط الاستخدام';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'تتجدد الخطط تلقائيًا بالسعر المعروض إلى حين الإلغاء. يمكن الإلغاء في أي وقت من إعدادات الاشتراكات في App Store، قبل 24 ساعة على الأقل من التجديد التالي.';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'تتجدد الخطط تلقائيًا بالسعر المعروض إلى حين الإلغاء. يمكن الإلغاء في أي وقت من إعدادات الاشتراكات في Google Play، قبل 24 ساعة على الأقل من التجديد التالي.';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'تشمل عضوية داعمي Divine ميزة Divine Confirmation. بعد الانضمام إلى الداعمين، يُرجى إلغاء الاشتراك المنفصل في Divine Confirmation من إعدادات App Store لتجنّب دفع رسوم الاشتراكين.';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'تشمل عضوية داعمي Divine ميزة Divine Confirmation. بعد الانضمام إلى الداعمين، يُرجى إلغاء الاشتراك المنفصل في Divine Confirmation من إعدادات Google Play لتجنّب دفع رسوم الاشتراكين.';

  @override
  String get supporterDismissError => 'تجاهل الخطأ';

  @override
  String get supporterErrorStoreUnavailable =>
      'المتجر غير متاح على هذا الجهاز.';

  @override
  String get supporterErrorPurchaseFailed =>
      'لم تكتمل عملية الشراء. لم يُخصم منك أي مبلغ.';

  @override
  String get supporterErrorOfferChanged =>
      'تغيّر السعر أو العرض قبل الدفع. لم يُخصم منك أي مبلغ. يرجى مراجعة الخطط والمحاولة مرّة أخرى.';

  @override
  String get supporterErrorPurchasePending => 'عملية شرائك في انتظار الموافقة.';

  @override
  String get supporterErrorRestoreFailed =>
      'لم يتم العثور على اشتراك دعم لاستعادته.';

  @override
  String get supporterErrorOwnershipConflict =>
      'عملية الشراء هذه تخص حساب Divine آخر.';

  @override
  String get supporterErrorVerificationUnavailable =>
      'تعذّر على Divine تأكيد حالة الداعم حاليًا.';

  @override
  String get supporterErrorUnknown => 'حدث خطأ ما. يرجى المحاولة مرّة أخرى.';

  @override
  String get profileNotifyBellOff => 'أبلغني عن المقاطع الجديدة';

  @override
  String get profileNotifyBellOn => 'أوقف إشعارات المقاطع الجديدة';

  @override
  String get profileNotifyUpdateFailed => 'لم نتمكن من الحفظ. أعد المحاولة؟';

  @override
  String get savedSoundYourLabel => 'تسميتك';

  @override
  String get savedSoundAddHashtags => 'أضف وسومًا';

  @override
  String get savedSoundDeviceOnly => 'محفوظ على هذا الجهاز';

  @override
  String get savedSoundDetailsRetry =>
      'تعذّر حفظ هذه التفاصيل. انقر لإعادة المحاولة.';

  @override
  String get savedSoundFallbackTitle => 'صوت محفوظ';

  @override
  String get savedSoundPreviewAction => 'استمع إلى الصوت';

  @override
  String get savedSoundEditAction => 'تعديل تفاصيل الصوت';

  @override
  String get savedSoundRemoveAction => 'إزالة الصوت المحفوظ';

  @override
  String get savedSoundOpenAction => 'فتح الصوت';

  @override
  String get savedSoundReuseUnavailable =>
      'لم يعد استخدامه ممكنًا في فيديوهات جديدة';

  @override
  String get savedSoundClearHashtagFilter => 'مسح تصفية الوسوم';

  @override
  String get soundAllowRemix => 'اسمح للآخرين بإعادة مزج هذا الصوت';

  @override
  String get soundReuseUnavailable => 'لا يمكن إعادة مزج هذا الصوت الآن.';

  @override
  String get soundPublicCredit => 'إسناد علني للصوت';

  @override
  String get soundCreditRequired => 'أضف إسنادًا علنيًا للصوت قبل النشر.';

  @override
  String get soundSharedAs => 'تمت المشاركة باسم';

  @override
  String get soundOwnWork => 'أنا من صنع هذا الصوت';

  @override
  String soundCreatorBy(String creator) {
    return 'بواسطة $creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return 'شاركه $publisher';
  }

  @override
  String get soundRemixingAllowed => 'إعادة المزج مسموحة';

  @override
  String get soundCreditOnly => 'الإسناد فقط';

  @override
  String get soundCreditTitleLabel => 'عنوان الصوت';

  @override
  String get soundCreditCreatorLabel => 'المبدع';

  @override
  String get soundCreditSourceUrlLabel => 'رابط المصدر';

  @override
  String get soundCreditPublicHashtagsLabel => 'وسوم علنية';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel =>
      'إلغاء اختيار الوسوم';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel =>
      'تطبيق الوسوم المحددة';

  @override
  String get userPickerCancelSemanticLabel => 'إلغاء اختيار المستخدمين';

  @override
  String get userPickerConfirmSemanticLabel => 'تأكيد المستخدمين المحددين';

  @override
  String get userPickerClearSelectionSemanticLabel => 'مسح اختيار المستخدمين';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'إلغاء اختيار تحذيرات المحتوى';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      'تطبيق تحذيرات المحتوى المحددة';

  @override
  String get videoEditorCloseEditorSemanticLabel => 'إغلاق محرر الفيديو';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel =>
      'المتابعة إلى تفاصيل المنشور';

  @override
  String get videoEditorWatermarkLabel => 'العلامة المائية';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return 'تجاهل التغييرات في $tool';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return 'تطبيق التغييرات في $tool';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => 'إزالة الصوت';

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
  String get verifyTitle => 'الحسابات الموثّقة';

  @override
  String get verifySignedOutMessage => 'سجّل الدخول لربط حساباتك.';

  @override
  String get verifyIntro =>
      'اربط الحسابات التي تملكها أصلاً، ليعرف الناس أنك أنت فعلاً.';

  @override
  String get verifyLoadFailed => 'تعذّر تحميل روابطك.';

  @override
  String get verifyRetry => 'حاول مجدداً';

  @override
  String get verifyLinkedSectionTitle => 'مرتبطة';

  @override
  String get verifyVerifierUnreachable =>
      'تعذّر الوصول إلى خدمة التوثيق، لذلك تظهر كلها غير مفحوصة.';

  @override
  String get verifyAddSectionTitle => 'إضافة حساب';

  @override
  String get verifyAllPlatformsLinked => 'ربطت كل ما ندعمه.';

  @override
  String get verifyStatusVerified => 'موثّق';

  @override
  String get verifyStatusUnverified => 'غير موثّق';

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
      'احصل على علامة تأكيد في ملفك الشخصي تعرض حساباتك المرتبطة، واربط حساباتك بتسجيل الدخول إليها.';

  @override
  String get verifyConfirmationIncludedTitle => 'ما الذي يشمله الاشتراك؟';

  @override
  String get verifyConfirmationIncludedCheckmark =>
      'علامة تأكيد في ملفك الشخصي';

  @override
  String get verifyConfirmationIncludedSignIn => 'ربط الحسابات بتسجيل الدخول';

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
  String get verifyGetConfirmation => 'الحصول على Divine Confirmation';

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
    return 'فك ارتباط حساب $platform ‏$identity';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return 'فك ارتباط $platform؟';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return 'لن يظهر $identity في ملفك الشخصي بعد الآن. يمكنك ربطه مرة أخرى لاحقًا، لكن سيتعين عليك تسجيل الدخول أو نشر إثبات جديد.';
  }

  @override
  String get verifyUnlinkConfirmCta => 'فك الارتباط';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return 'اربط حسابك على $platform';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => 'نقرة واحدة';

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
    return 'سجّل الدخول إلى $platform وسنتولى الباقي. لن يُنشر أي شيء.';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return 'المتابعة باستخدام $platform';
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
  String get verifyConnectProofTitle => 'أو انشر إثباتاً';

  @override
  String get verifyConnectProofExplainer =>
      'انشر npub الخاص بك على حسابك، ثم الصق رابط ذلك المنشور.';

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
  String get verifyNpubLabel => 'npub الخاص بك';

  @override
  String get verifyCopyNpubSemanticLabel => 'نسخ npub الخاص بك';

  @override
  String get verifyNpubCopied => 'تم نسخ npub';

  @override
  String get verifyIdentityLabel => 'اسم الحساب';

  @override
  String get verifyProofLabel => 'رابط منشورك';

  @override
  String get verifyConnectProofCta => 'افحص واربط';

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
      'تعذّر الوصول إلى خدمة التوثيق. حاول بعد قليل.';

  @override
  String get verifyErrorOauthFailed => 'لم تنجح العملية. جرّب مرة أخرى.';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => 'أدخل المُعرّف أولاً.';

  @override
  String get verifyErrorPublishFailed =>
      'تم التوثيق، لكن لم يقبل أي مُرحِّل التحديث. حاول مجدداً.';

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
      'تسجيل الدخول بنقرة واحدة غير مُعدّ لهذه المنصة بعد. استخدم إثبات المنشور بالأسفل.';

  @override
  String get verifyConnectProofExplainerGithub =>
      'أنشئ gist عاماً يحتوي npub الخاص بك في الملف الأول، ثم الصق رابط الـ gist.';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'انشر npub الخاص بك في قناة Discord يستطيع بوتنا قراءتها، ثم الصق رابط الرسالة. دعوة الخادم لا تثبت شيئاً.';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'انشر npub الخاص بك من ذلك الحساب، ثم الصق رابط التغريدة.';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'انشر npub الخاص بك من ذلك الحساب، ثم الصق الرابط. اسم الحساب يحتاج إلى الخادم — mastodon.social/@example وليس example فقط.';

  @override
  String get verifyConnectProofExplainerTelegram =>
      'ما يُربط هو القناة، لا حساب تلغرام الخاص بك. تحتاج القناة أولاً رابطاً عاماً (تلغرام ينشئ الجديدة خاصة). انشر npub الخاص بك هناك والصق رابط الرسالة.';

  @override
  String get verifyConnectProofExplainerBluesky =>
      'سجّلت الدخول بالأعلى؟ لا حاجة لشيء آخر. وإلا فانشر npub الخاص بك والصق رابط المنشور.';

  @override
  String get verifyConnectProofExplainerTiktok =>
      'ضع npub الخاص بك في وصف فيديو، ثم الصق رابط ذلك الفيديو.';

  @override
  String get verifyConnectProofExplainerYoutube =>
      'ضع npub الخاص بك في وصف فيديو، ثم الصق رابط ذلك الفيديو.';

  @override
  String verifyLinkedConfirmation(String platform) {
    return 'تم ربط $platform.';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'هذه قناة خاصة أو رابط دعوة. اجعل للقناة رابطاً عاماً، ثم الصق رابط الرسالة.';

  @override
  String get verifyErrorRemoveFailed => 'تعذّر فك الارتباط. حاول مجدداً.';

  @override
  String get verifyErrorLinksUnreadable =>
      'تعذّرت قراءة روابطك الحالية، لذلك لم يتغيّر شيء. تحقق من اتصالك وحاول مجدداً.';

  @override
  String get verifyChannelLabel => 'اسم القناة';

  @override
  String get verifyHowItWorksTitle => 'كيف يعمل هذا؟';

  @override
  String get verifyHowItWorksIntro => 'تخيّله مصافحة بين حسابين:';

  @override
  String get verifyHowItWorksYourSide =>
      'ملفك في Divine يقول: «أنا @example على تويتر».';

  @override
  String get verifyHowItWorksOtherSide =>
      'وحسابك على تويتر يؤكد: «نعم، ذلك الملف في Divine يخصني».';

  @override
  String get verifyHowItWorksBothSides =>
      'نتحقق من الطرفين. إذا تطابقا فأنت موثّق. لا يمكن تزييف ذلك — يمكن نسخ اسمك وصورتك، لكن لا يمكن النشر من حسابك الحقيقي.';

  @override
  String get verifyHowItWorksOwnership =>
      'الروابط موجودة على هويتك في Nostr، فيمكنك إزالتها من هنا متى شئت.';

  @override
  String get generalSettingsSectionIdentity => 'الهوية';

  @override
  String get libraryFilterAll => 'الكل';

  @override
  String get libraryFilterArchive => 'الأرشيف';

  @override
  String get libraryFilterDeleted => 'المحذوفة';

  @override
  String get libraryCategoryNewChipLabel => 'جديدة';

  @override
  String get libraryCategoryCreateSemanticLabel => 'إنشاء فئة';

  @override
  String get libraryCategoryCreateTitle => 'فئة جديدة';

  @override
  String get libraryCategoryCreateAction => 'إنشاء';

  @override
  String get libraryCategoryRenameTitle => 'إعادة تسمية الفئة';

  @override
  String get libraryCategoryRenameAction => 'إعادة التسمية';

  @override
  String get libraryCategoryDeleteAction => 'حذف الفئة';

  @override
  String get libraryCategoryNameLabel => 'اسم الفئة';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return 'حذف \"$name\"؟';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'مقاطعك تبقى كما هي، وتعود فقط إلى \"الكل\".';

  @override
  String get libraryCategoryManageSemanticLabel =>
      'إعادة تسمية هذه الفئة أو حذفها';

  @override
  String get libraryCategoryMoveTitle => 'النقل إلى';

  @override
  String get libraryCategoryMoveNone => 'بدون فئة';

  @override
  String get libraryCategoryMoveNewCategory => 'فئة جديدة';

  @override
  String get libraryArchiveAction => 'أرشفة';

  @override
  String get libraryUnarchiveAction => 'إلغاء الأرشفة';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الإبقاء في هذه الفئات؟',
      two: 'الإبقاء في هاتين الفئتين؟',
      one: 'الإبقاء في هذه الفئة؟',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return 'الإبقاء في $name';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed => 'الإبقاء في فئاتها';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return 'الإزالة من $name';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed => 'الإزالة من فئاتها';

  @override
  String get libraryMoveSelectedClipsTooltip => 'نقل المقاطع المحددة';

  @override
  String get libraryCategoryEmptyTitle => 'لا شيء هنا بعد';

  @override
  String get libraryCategoryEmptySubtitle =>
      'اختر بعض المقاطع وانقلها إلى هذه الفئة.';

  @override
  String get libraryArchiveEmptyTitle => 'لا يوجد شيء في الأرشيف';

  @override
  String get libraryArchiveEmptySubtitle =>
      'المقاطع المؤرشفة تنتظر هنا، بعيدًا عن مكتبتك الأساسية.';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم نقل $count مقاطع إلى $name',
      one: 'تم نقل مقطع واحد إلى $name',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تمت إزالة $count مقاطع من فئتها',
      one: 'تمت إزالة مقطع واحد من فئته',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تمت أرشفة $count مقاطع',
      one: 'تمت أرشفة مقطع واحد',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عادت $count مقاطع إلى مكتبتك',
      one: 'عاد مقطع واحد إلى مكتبتك',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'تغيير البريد';

  @override
  String get accountSettingsChangeEmailSubtitle => 'انقل حسابك إلى عنوان آخر';

  @override
  String get accountSettingsChangePassword => 'تغيير كلمة السر';

  @override
  String get accountSettingsChangePasswordSubtitle =>
      'اختر كلمة سر جديدة لتسجيل الدخول';

  @override
  String get accountCredentialsNeedsSignIn =>
      'انتهت جلستك. سجّل الدخول من جديد لإجراء هذا التغيير.';

  @override
  String get accountCredentialsPasswordNotSet =>
      'تم تسجيل الدخول باستخدام Google أو Apple، لذلك لا توجد كلمة مرور بعد. يمكننا إرسال رابط إلى بريدك الإلكتروني لتعيينها.';

  @override
  String get accountCredentialsPasswordSetupSend =>
      'أرسل لي رابطًا بالبريد الإلكتروني';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'تحقّق من بريدك الإلكتروني للعثور على رابط تعيين كلمة المرور.';

  @override
  String get accountCredentialsRateLimited => 'محاولات كثيرة. انتظر بضع دقائق.';

  @override
  String get accountCredentialsNetwork =>
      'تعذّر الوصول إلى Divine. تحقق من اتصالك وحاول مجددًا.';

  @override
  String get accountCredentialsUnknown => 'لم ينجح ذلك. حاول مرة أخرى.';

  @override
  String get changePasswordSubtitle =>
      'اكتب كلمة السر الحالية، ثم اختر واحدة جديدة.';

  @override
  String get changePasswordCurrentLabel => 'كلمة السر الحالية';

  @override
  String get changePasswordWrongCurrent => 'هذه ليست كلمة السر الحالية.';

  @override
  String get changePasswordSuccess => 'تم تغيير كلمة السر.';

  @override
  String get changeEmailSubtitle =>
      'سنرسل رابطًا إلى عنوان البريد الإلكتروني الجديد. إذا كان هناك عنوان بريد مرتبط بالحساب، فسنرسل رابطًا إليه أيضًا.';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'في حسابك: $email';
  }

  @override
  String get changeEmailNewLabel => 'بريد جديد';

  @override
  String get changeEmailPasswordLabel => 'كلمة السر';

  @override
  String get changeEmailSameAsCurrent => 'هذا هو بريدك الحالي بالفعل.';

  @override
  String get changeEmailWrongPassword => 'هذه ليست كلمة السر.';

  @override
  String get changeEmailSubmit => 'طلب التأكيد';

  @override
  String get changeEmailSentTitle => 'التحقق من البريد الإلكتروني';

  @override
  String changeEmailSentMessage(String email) {
    return 'يُرجى فتح الرابط في $email. إذا كان هناك عنوان بريد مرتبط بالحساب، فيُرجى فتح الرابط فيه أيضًا.';
  }

  @override
  String get changeEmailSentExpiry => 'تنتهي صلاحية كل رابط بعد 24 ساعة.';

  @override
  String get changeEmailSentDone => 'فهمت';

  @override
  String searchUserVideoCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount فيديو',
      one: '$formattedCount فيديو',
    );
    return '$_temp0';
  }

  @override
  String get socialProofMutual => 'متابعة متبادلة';

  @override
  String get socialProofFollowsYou => 'يتابعك';

  @override
  String get socialProofYouFollow => 'تتابعه';

  @override
  String socialProofFollowerCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount متابِع',
      one: '$formattedCount متابِع',
    );
    return '$_temp0';
  }

  @override
  String get feedOutageMessage =>
      'الفيديوهات لا تُحمَّل الآن.\nالمشكلة من عندنا، ونحن نصلحها.';

  @override
  String get feedOfflineMessage =>
      'أنت غير متصل.\nتحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get dbFailureTitle => 'تعذّر فتح قاعدة البيانات المحلية';

  @override
  String get dbFailureAdviceResettable =>
      'إعادة التشغيل لن تحل هذه المشكلة. إعادة تعيين قاعدة البيانات المحلية أدناه تمنح Divine بداية نظيفة — يبقى حسابك كما هو.';

  @override
  String get dbFailureAdviceRestart =>
      'أعد تشغيل Divine بعد فتح قفل جهازك. إذا استمر هذا، فحدّث التطبيق أو تواصل مع الدعم.';

  @override
  String get dbFailureAdviceHotJournal =>
      'جرّب إعادة تشغيل Divine مرة واحدة. إذا استمر ذلك، فحدّث التطبيق أو تواصل مع الدعم. لا تزال بياناتك المحلية محفوظة.';

  @override
  String dbFailureDiagnostic(String code) {
    return 'التشخيص: $code';
  }

  @override
  String get dbFailureCloseApp => 'إغلاق Divine';

  @override
  String get dbFailureResetAction => 'إعادة تعيين قاعدة البيانات المحلية';

  @override
  String get dbFailureConfirmTitle => 'إعادة تعيين قاعدة البيانات المحلية؟';

  @override
  String get dbFailureConfirmBody =>
      'يبقى حسابك. تُحذف المسودات والمقاطع المحفوظة على هذا الجهاز — أما الرسائل والخلاصات فتعود من الشبكة.';

  @override
  String get dbFailureResetConfirm => 'إعادة تعيين قاعدة البيانات المحلية الآن';

  @override
  String get dbFailureCancel => 'إلغاء';

  @override
  String get dbFailureResetFailed => 'لم ينجح ذلك. أغلق Divine وحاول مرة أخرى.';

  @override
  String get dbFailureResetDoneTitle =>
      'تمت إعادة تعيين قاعدة البيانات المحلية';

  @override
  String get dbFailureResetDoneBody =>
      'أغلق Divine ثم افتحه مجددًا — سيبني التشغيل التالي قاعدة بيانات محلية جديدة.';

  @override
  String get authSignInOptionsInfo => 'حول خيارات تسجيل الدخول';

  @override
  String get authShowPassword => 'إظهار كلمة المرور';

  @override
  String get authHidePassword => 'إخفاء كلمة المرور';

  @override
  String get followUserSemanticLabel => 'متابعة المستخدم';

  @override
  String get unfollowUserSemanticLabel => 'إلغاء متابعة المستخدم';

  @override
  String get commentsLoadingSemanticLabel => 'جارٍ تحميل التعليقات';

  @override
  String get analyticsWindowAll => 'الكل';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'متابعة المستخدم $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'إلغاء متابعة المستخدم $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price / شهريًا';
  }

  @override
  String supporterTierAnnualLabel(String title, String price) {
    return '$title — $price / سنويًا';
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
  String get updateGentleTitle => 'تحديث جديد';

  @override
  String updateGentleBody(String version) {
    return 'الإصدار $version متاح الآن';
  }

  @override
  String get updateModerateTitle => 'صدر تحديث منذ آخر مرة تحققت فيها';

  @override
  String get updateUrgentTitle => 'تفوتك إصلاحات مهمة';

  @override
  String get requiredUpdateTitle => 'حان وقت تحديث Divine';

  @override
  String get requiredUpdateBody =>
      'في هذا الإصدار مشكلة لا يمكننا تركه يعمل بسببها. يلزم التحديث للمتابعة. تبقى مسوداتك ومقاطعك على هذا الجهاز.';

  @override
  String get requiredUpdateUnavailableTitle =>
      'لم يعد استخدام هذا الإصدار ممكنًا';

  @override
  String get requiredUpdateUnavailableBody =>
      'فيه مشكلة لا يمكننا تركه يعمل بسببها، ولم نعثر بعد على تحديث لهذا الجهاز. يمكن المحاولة لاحقًا أو التواصل مع الدعم. حذف التطبيق يؤدي إلى فقدان مسوداتك ومقاطعك، لذا يجب عدم حذفه.';

  @override
  String get updateNotNow => 'ليس الآن';

  @override
  String get updateAction => 'تحديث';

  @override
  String get announcementViewContest => 'عرض المسابقة';

  @override
  String get featuredFeedUnavailable => 'هذه الخلاصة المميزة لم تعد متاحة.';

  @override
  String updateNewIn(String version) {
    return 'الجديد في $version:';
  }

  @override
  String get settingsUpdateAvailable => 'يتوفر تحديث';

  @override
  String get soundUploadChooseFile => 'اختيار ملف صوتي';

  @override
  String get soundUploadSupportedFormats => 'AAC أو M4A أو MP3 أو WAV أو FLAC';

  @override
  String get soundUploadChangeFile => 'تغيير';

  @override
  String get soundUploadReuseNotice =>
      'يمكن لأي شخص على Divine استخدام هذا الصوت في فيديوهاته. يُنسب إليك في كل مرة.';

  @override
  String get soundUploadShareAction => 'مشاركة الصوت';

  @override
  String get soundUploadShared => 'صوتك منشور الآن ومحفوظ في الأصوات.';

  @override
  String get soundUploadFailed => 'تعذّرت مشاركة هذا الصوت. حاول مرة أخرى.';

  @override
  String get soundUploadSignInFirst => 'يلزم تسجيل الدخول لمشاركة صوت.';

  @override
  String get soundUploadAccountRestricted =>
      'حسابك مقيّد، لذا تعذّرت مشاركة هذا الصوت.';

  @override
  String get savedSoundDeleteConfirmTitle => 'هل تريد حذف هذا الصوت؟';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'هذا الصوت لك، لذا يختفي من قوائم الأصوات ومن الإسناد على Divine للجميع. يبقى الملف الصوتي نفسه على رابطه في الوقت الحالي، والفيديوهات التي تستخدمه بالفعل تحتفظ بصوتها.';

  @override
  String get savedSoundDeleteForEveryone => 'حذف للجميع';

  @override
  String get savedSoundRemoveLocallyOnly => 'إزالته من الأصوات فقط';

  @override
  String get savedSoundDeleted => 'تم حذف الصوت';

  @override
  String get savedSoundDeleteFailed => 'تعذّر حذف هذا الصوت. حاول مرة أخرى.';

  @override
  String get savedSoundDeleteFailedNotOwner =>
      'لا يمكن حذف سوى الأصوات التي شاركتها بنفسك.';

  @override
  String get audioPickerTypeGroup => 'صوت';

  @override
  String get soundUploadRetrySaveAction => 'إعادة محاولة الحفظ في الأصوات';

  @override
  String get crosspostingBenefitTitle => 'خُذ تكراراتك إلى كل مكان';

  @override
  String get crosspostingBenefitBody =>
      'انشر مرة واحدة على Divine، وشارك مباشرة إلى Instagram. جمهورك موجود هناك بالفعل — اذهب وقابلهم. كل تكرار ترسله يحمل معه رابطًا صغيرًا يعود إلى Divine، حتى يجدنا المبدع التالي أيضًا.';

  @override
  String crosspostingBenefitConnect(String platform) {
    return 'ربط $platform';
  }

  @override
  String get crosspostingAutoTitle => 'اضبطها مرة واحدة';

  @override
  String crosspostingAutoBody(String platform) {
    return 'كل تكرار جديد تنشره يُرسَل إلى $platform نيابة عنك — دون نقرات إضافية. ينطبق فقط على التكرارات التي تنشرها بعد تفعيله.';
  }

  @override
  String get crosspostingAutoEnable => 'تفعيل التلقائي';

  @override
  String get settingsAccountTitle => 'الحساب';

  @override
  String get settingsWhatYouSeeTitle => 'ما تراه';

  @override
  String get settingsCreateShareTitle => 'أنشئ وشارك';

  @override
  String get settingsPrivacySafetyTitle => 'الخصوصية والأمان';

  @override
  String get settingsAppPreferencesTitle => 'تفضيلات التطبيق';

  @override
  String get settingsConnectionsTitle => 'الاتصالات';

  @override
  String get settingsHelpAboutTitle => 'المساعدة وحول Divine';

  @override
  String get settingsCreatorToolsSection => 'أدوات المبدعين';

  @override
  String get settingsNostrNetworkSection => 'شبكة Nostr';

  @override
  String get settingsAboutDivineSection => 'حول Divine';

  @override
  String get settingsAdvancedSection => 'متقدم';

  @override
  String get settingsAccountSubtitle =>
      'تسجيل الدخول والهوية والمفاتيح وبيانات الحساب';

  @override
  String get settingsWhatYouSeeSubtitle =>
      'اللغة والترجمة وتخطيط الفيديو والفلاتر';

  @override
  String get settingsCreateShareSubtitle => 'التسجيل والنشر وأدوات المبدعين';

  @override
  String get settingsPrivacySafetySubtitle =>
      'بيانات الاستخدام والإشراف والحسابات المحظورة';

  @override
  String get settingsAppPreferencesSubtitle =>
      'المظهر واللغة والتخزين والخيارات المتقدمة';

  @override
  String get settingsConnectionsSubtitle =>
      'التطبيقات والمرحّلات وخوادم الوسائط والأذونات';

  @override
  String get settingsHelpAboutSubtitle =>
      'الدعم والمعلومات القانونية وتفاصيل التطبيق';

  @override
  String get settingsDiscordTitle => 'الانضمام إلى خادمنا على Discord';

  @override
  String get settingsDiscordSubtitle => 'التحدث مع فريق Divine ومجتمعه';

  @override
  String get settingsDiscordOpenError => 'تعذّر فتح Discord';

  @override
  String listLoopsCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted تكرار',
      many: '$formatted تكرارًا',
      few: '$formatted تكرارات',
      two: 'تكراران',
      one: 'تكرار واحد',
      zero: 'لا توجد تكرارات',
    );
    return '$_temp0';
  }

  @override
  String peopleListsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count شخص',
      many: '$count شخصًا',
      few: '$count أشخاص',
      two: 'شخصان',
      one: 'شخص واحد',
      zero: 'لا يوجد أشخاص',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عضو',
      many: '$count عضوًا',
      few: '$count أعضاء',
      two: 'عضوان',
      one: 'عضو واحد',
      zero: 'لا يوجد أعضاء',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'عرض الكل';

  @override
  String get peopleListsLoadFailed => 'تعذّر تحميل هذه القائمة.';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'عند إضافة أشخاص إلى قائمة، تجتمع أحدث مقاطع الفيديو الخاصة بهم في خلاصة واحدة يمكن لأي شخص مشاهدتها.';

  @override
  String get peopleListsPublicNotice =>
      'هذه القائمة عامة. يمكن لأي شخص رؤية اسمها ووصفها والأشخاص فيها.';

  @override
  String get peopleListsPeopleLabel => 'الأشخاص';

  @override
  String get peopleListsPeopleNone => 'لم تتم إضافة أي أشخاص';

  @override
  String get peopleListsSessionChanged =>
      'تغيّر حسابك أو وصولك إلى القائمة. افتح هذه الصفحة مجددًا للمتابعة.';

  @override
  String get listMemberNamesSeparator => '، ';

  @override
  String listCardSemanticLabel(String name, String visibility, String count) {
    String _temp0 = intl.Intl.selectLogic(
      visibility,
      {
        'private': '$name، خاصة، $count',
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
          'إعادة ربط هذه الحسابات في إعدادات النشر المتقاطع لمواصلة النشر: $platforms.',
      many:
          'إعادة ربط هذه الحسابات في إعدادات النشر المتقاطع لمواصلة النشر: $platforms.',
      few:
          'إعادة ربط هذه الحسابات في إعدادات النشر المتقاطع لمواصلة النشر: $platforms.',
      two:
          'إعادة ربط هذين الحسابين في إعدادات النشر المتقاطع لمواصلة النشر: $platforms.',
      zero:
          'إعادة ربط هذه الحسابات في إعدادات النشر المتقاطع لمواصلة النشر: $platforms.',
      one: 'إعادة ربط $platforms في إعدادات النشر المتقاطع لمواصلة النشر.',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => 'ترجمة آلية';

  @override
  String get ideasNeedIdeas => 'تحتاج أفكارًا؟';

  @override
  String get ideasHide => 'إخفاء الأفكار';

  @override
  String get ideasFromVideo => 'من الفيديو الخاص بي';

  @override
  String get ideasSurprise => 'فاجئني';

  @override
  String get ideasPrepare => 'تجهيز الاقتراحات على الجهاز';

  @override
  String get ideasUnavailable => 'أفكار الفيديو غير متاحة الآن. جرّب فاجئني.';

  @override
  String get ideasSourceVideo => 'بناءً على الفيديو الخاص بك';

  @override
  String get ideasSourceTranscript => 'بناءً على النص المفرّغ';

  @override
  String get ideasSourcePremade => 'القليل من الإلهام';

  @override
  String get ideasUseBoth => 'استخدام الاثنين';

  @override
  String get ideasMore => 'المزيد من الأفكار';

  @override
  String get ideasGenerateTranscript => 'إنشاء نص مفرّغ';

  @override
  String get ideasEditTranscript => 'تعديل النص المفرّغ';

  @override
  String get ideasTranscript => 'نص مفرّغ للأفكار';

  @override
  String get ideasTranscriptionNotice =>
      'يستخدم التفريغ خدمة Divine، مع المعالجة على الجهاز كبديل. تبقى اقتراحات الصياغة على هاتفك. لن يضيف هذا ترجمات إلى منشورك.';

  @override
  String get ideasApplied => 'أُضيفت الفكرة. أضف لمستك.';

  @override
  String get ideasUndo => 'تراجع';

  @override
  String get ideasTitleOne => 'لحظة صغيرة';

  @override
  String get ideasDescriptionOne => 'أحببت مشاركة هذا.';

  @override
  String get ideasTitleTwo => 'ها نحن';

  @override
  String get ideasDescriptionTwo => 'جزء صغير من يومي.';

  @override
  String get ideasTitleThree => 'للمشاهدة المتكررة';

  @override
  String get ideasDescriptionThree => 'لحظة تستحق الاحتفاظ بها.';

  @override
  String get ideasTitleFour => 'صنعت هذا';

  @override
  String get ideasDescriptionFour => 'شيء بسيط مني.';

  @override
  String get ideasTitleFive => 'بلا شرح طويل';

  @override
  String get ideasDescriptionFive => 'أردت المشاركة فقط.';

  @override
  String get ideasTitleSix => 'القليل من اليوم';

  @override
  String get ideasDescriptionSix => 'أترك هذا هنا.';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الغرف، $displayCount رسالة غير مقروءة',
      many: 'الغرف، $displayCount رسالة غير مقروءة',
      few: 'الغرف، $displayCount رسائل غير مقروءة',
      two: 'الغرف، الرسائل غير المقروءة: $displayCount',
      one: 'الغرف، $displayCount رسالة غير مقروءة',
      zero: 'الغرف، رسائل غير مقروءة: $displayCount',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الجديد: $displayCount',
      many: 'الجديد: $displayCount',
      few: 'الجديد: $displayCount',
      two: 'الجديد: $displayCount',
      one: 'الجديد: $displayCount',
      zero: 'الجديد: $displayCount',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount رسالة غير مقروءة',
      many: '$displayCount رسالة غير مقروءة',
      few: '$displayCount رسائل غير مقروءة',
      two: 'الرسائل غير المقروءة: $displayCount',
      one: '$displayCount رسالة غير مقروءة',
      zero: 'رسائل غير مقروءة: $displayCount',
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
      other: '$displayCount شخص',
      many: '$displayCount شخصًا',
      few: '$displayCount أشخاص',
      two: 'الأشخاص: $displayCount',
      one: '$displayCount شخص',
      zero: 'أشخاص: $displayCount',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount رسالة',
      many: '$displayCount رسالة',
      few: '$displayCount رسائل',
      two: 'الرسائل: $displayCount',
      one: '$displayCount رسالة',
      zero: 'رسائل: $displayCount',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => 'آخر 24 ساعة';

  @override
  String get messagesRoomLoading => 'جارٍ التحقق من النشاط…';

  @override
  String get messagesRoomLoadFailed => 'تعذّر تحميل النشاط.';

  @override
  String get messagesRoomEmpty => 'لا توجد رسائل حديثة. ما رأيك بإلقاء التحية؟';

  @override
  String get messagesDirect => 'مباشرة';

  @override
  String get messagesRooms => 'الغرف';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'الغرف ($badge)';
  }

  @override
  String get messagesPublicTestRooms => 'غرف اختبار عامة';

  @override
  String get messagesPublicTestDisclosure =>
      'غرف الاختبار هذه عامة. يمكن لأي شخص لديه صلاحية الوصول قراءة رسائلك.';

  @override
  String get messagesNoRooms => 'لا توجد غرف بعد';

  @override
  String get messagesRoomConnectionError =>
      'تعذّر الوصول إلى هذه الغرفة. يُرجى التحقق من الاتصال والمحاولة مرة أخرى.';

  @override
  String get followedHashtagsTitle => 'الوسوم التي تتابعها';

  @override
  String get manageHashtags => 'إدارة الوسوم';

  @override
  String get followedHashtagsEmpty => 'تابع وسمًا من صفحته لتجده هنا.';

  @override
  String get soundRequestAction => 'اطلب هذا الصوت';

  @override
  String get soundRequestTitle => 'يريد شخص ما استخدام صوتك';

  @override
  String get soundRequestDescription =>
      'اسمح بإعادة استخدام صوت هذا الفيديو ليتمكن الجميع من إنشاء ريمكس به.';

  @override
  String get soundRequestEnable => 'السماح بإعادة استخدام الصوت';

  @override
  String get soundRequestSent => 'تم طلب الصوت';

  @override
  String get soundReadyTitle => 'الصوت الذي طلبته جاهز';

  @override
  String get soundReadyDescription =>
      'استخدمه في الفيديو القادم أو احفظه في مكتبة الأصوات.';

  @override
  String get soundReadyUse => 'استخدم هذا الصوت';

  @override
  String get soundReadySave => 'حفظ في أصواتي';

  @override
  String get soundRequestSaved => 'تم الحفظ';

  @override
  String get inboxRequestsMarkAllReadShort => 'تحديد الكل كمقروء';

  @override
  String get inboxRequestsDismissed => 'المؤجلة';

  @override
  String get inboxRequestsDismissedEmpty => 'لا توجد محادثات مؤجلة';

  @override
  String get inboxRequestDismiss => 'تأجيل';

  @override
  String get inboxRequestRestore => 'استعادة';

  @override
  String get inboxThreadMarkRead => 'تحديد كمقروء';

  @override
  String get inboxThreadMarkedRead => 'تم التحديد كمقروء';

  @override
  String get videoEditorLayoutLabel => 'التخطيط';

  @override
  String get videoEditorOpenLayoutSemanticLabel =>
      'ترتيب المقاطع في شاشة مقسّمة';

  @override
  String get videoEditorMakeSquareLabel => 'مربع';

  @override
  String get videoEditorMakeVerticalLabel => 'عمودي';

  @override
  String get videoEditorMakeSquareSemanticLabel => 'اجعل الفيديو مربعًا';

  @override
  String get videoEditorMakeVerticalSemanticLabel => 'اجعل الفيديو عموديًا';

  @override
  String get videoEditorMadeSquareAnnouncement => 'الفيديو مربع الآن';

  @override
  String get videoEditorMadeVerticalAnnouncement => 'الفيديو عمودي الآن';

  @override
  String get videoEditorLayoutTitle => 'التخطيط';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'إغلاق التخطيط';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'وضع التخطيط';

  @override
  String get videoEditorLayoutPresetSideBySide => 'جنبًا إلى جنب';

  @override
  String get videoEditorLayoutPresetStacked => 'فوق بعضها';

  @override
  String get videoEditorLayoutPresetThreeStacked => 'ثلاثة صفوف';

  @override
  String get videoEditorLayoutPresetOneOverTwo => 'واحد فوق اثنين';

  @override
  String get videoEditorLayoutPresetGrid => 'شبكة من أربعة';

  @override
  String get videoEditorLayoutPresetThreeColumns => 'ثلاثة جنبًا إلى جنب';

  @override
  String get videoEditorLayoutPresetTwoOverOne => 'اثنان فوق واحد';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => 'واحد بجانب اثنين';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => 'اثنان بجانب واحد';

  @override
  String get videoEditorLayoutPresetOneOverThree => 'واحد فوق ثلاثة';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft =>
      'صورة داخل صورة، أعلى اليسار';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      'صورة داخل صورة، أعلى اليمين';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      'صورة داخل صورة، أسفل اليسار';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      'صورة داخل صورة، أسفل اليمين';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide => 'جنبًا إلى جنب مائل';

  @override
  String get videoEditorLayoutPresetSlantedStacked => 'فوق بعضها مائل';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked => 'ثلاثة صفوف مائلة';

  @override
  String get videoEditorLayoutPresetFourColumns => 'أربعة جنبًا إلى جنب';

  @override
  String get videoEditorLayoutPresetFourStacked => 'أربعة صفوف';

  @override
  String get videoEditorLayoutPresetThreeOverOne => 'ثلاثة فوق واحد';

  @override
  String get videoEditorLayoutPresetOneBesideThree => 'واحد بجانب ثلاثة';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => 'ثلاثة بجانب واحد';

  @override
  String get videoEditorLayoutPresetCircleTopLeft =>
      'نافذة دائرية، أعلى اليسار';

  @override
  String get videoEditorLayoutPresetCircleTopRight =>
      'نافذة دائرية، أعلى اليمين';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft =>
      'نافذة دائرية، أسفل اليسار';

  @override
  String get videoEditorLayoutPresetCircleBottomRight =>
      'نافذة دائرية، أسفل اليمين';

  @override
  String get videoEditorLayoutPresetTwoCircles => 'نافذتان دائريتان';

  @override
  String get videoEditorLayoutPresetThreeCircles => 'ثلاث نوافذ دائرية';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'الخلية $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'الخلية $number، فارغة';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel => 'استبدال المقطع في الخلية';

  @override
  String get videoEditorLayoutRemoveClipLabel => 'إزالة المقطع من الخلية';

  @override
  String get videoEditorLayoutGapLabel => 'المسافة';

  @override
  String get videoEditorLayoutBorderColorLabel => 'لون الإطار';

  @override
  String get videoEditorLayoutApplying => 'جارٍ ترتيب التخطيط…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'الخطوة $step من $count';
  }

  @override
  String get videoEditorLayoutFailed =>
      'تعذّر وضع التخطيط. يمكن إعادة المحاولة.';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      'بعض المقاطع لم تتّسع: كل الخلايا ممتلئة.';

  @override
  String userRowPosted(String time) {
    return 'نُشر $time';
  }

  @override
  String get inboxActionLeaveGroup => 'مغادرة المجموعة';

  @override
  String get inboxGroupMemberNamesSeparator => '، ';

  @override
  String get inboxGroupMembers => 'أعضاء المجموعة';

  @override
  String get inboxRenameGroup => 'إعادة تسمية المجموعة';

  @override
  String get inboxGroupNameLabel => 'اسم المجموعة';

  @override
  String get inboxRenameGroupSave => 'حفظ';

  @override
  String get inboxRenameGroupFailed =>
      'تعذّرت إعادة تسمية المجموعة. يُرجى المحاولة مرة أخرى.';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'غيّرت اسم المجموعة إلى «$name»';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender: تغيير اسم المجموعة إلى «$name»';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'تغيّر اسم المجموعة إلى «$name»';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => 'مغادرة المجموعة؟';

  @override
  String get inboxLeaveGroupConfirmBody =>
      'ستختفي من صندوق الوارد، ولن تعيدها الرسائل الجديدة. للانضمام مجددًا تكفي الكتابة فيها. لا يُرسَل أي إشعار.';

  @override
  String get inboxLeaveGroupConfirmConfirm => 'مغادرة';

  @override
  String get inboxLeftGroup => 'تمت مغادرة المجموعة';

  @override
  String get listPrivateConversionTooLarge =>
      'هذه القائمة أكبر من أن تصبح خاصة. أزل بعض الفيديوهات أولاً. تعديلاتك محفوظة هنا ولم يتم حفظها في القائمة.';

  @override
  String get listsDiscoveryLoadingLabel => 'جارٍ تحميل القوائم';

  @override
  String get listsDiscoveryEmpty =>
      'لم تظهر أي قوائم هذه المرة. يمكن السحب للتحديث.';

  @override
  String get listSearchPeopleUnavailable => 'قوائم الأشخاص غير متاحة الآن.';

  @override
  String get listSearchVideosUnavailable => 'قوائم الفيديو غير متاحة الآن.';

  @override
  String get authAccountCleanupFailed =>
      'تعذّر مسح بيانات الحساب السابق. يرجى المحاولة مرّة أخرى.';

  @override
  String get peopleListsAddPeopleSearchHint => 'البحث عن أشخاص';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return 'إزالة $name من القائمة';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      'تعذّر تحديث القائمة. يرجى المحاولة مجددًا.';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return 'إضافة $name إلى القائمة';
  }

  @override
  String get listMakePublicLabel => 'جعل القائمة عامة';

  @override
  String get listMakePublicSubtitle => 'السماح للآخرين برؤية هذه القائمة';

  @override
  String get listVideoNotAdded =>
      'تم إنشاء قائمتك، لكن لم تتم إضافة هذا الفيديو.';

  @override
  String get listPrivateCollaboratorsWarning =>
      'جعل هذه القائمة خاصة يزيل المتعاونين معها أيضًا.';

  @override
  String get listVideoPendingSync =>
      'تم حفظ قائمتك وفيديوك هنا. الفيديو بانتظار المزامنة.';

  @override
  String get listRetrySync => 'زامن الآن';

  @override
  String get listRelayBlocked =>
      'رفض خادم الترحيل هذا التغيير. حُفظت تعديلاتك على هذا الجهاز.';

  @override
  String get listConflictNotice =>
      'تغيّرت هذه القائمة في مكان آخر. تعديلاتك المحلية ما زالت محفوظة هنا.';

  @override
  String get listUseLatestVersion => 'استخدام أحدث قائمة متزامنة';

  @override
  String get listDiscardDraftConfirmation =>
      'سيؤدي هذا إلى حذف تعديلاتك المحلية واستبدالها بأحدث قائمة متزامنة.';

  @override
  String get listDiscardLocalEdits => 'حذف التعديلات المحلية';

  @override
  String get listPermissionsUnconfirmed =>
      'تعذّر تأكيد هذا التغيير. حاول مرة أخرى.';

  @override
  String get listRecoveryPending =>
      'تحتوي هذه القائمة على تغييرات بانتظار المزامنة.';

  @override
  String get listPermissionsRecoveryPending =>
      'تم قبول تغييرك. اضغط على زامن الآن لإكمال حفظه. التعديل متوقف حتى ذلك الحين.';

  @override
  String get listRecoveryReadOnly =>
      'تحتاج بعض التغييرات المحفوظة في قوائم الفيديو إلى استعادة. يمكن عرض قوائم الفيديو، لكن التعديل متوقف مؤقتًا.';

  @override
  String get listAddToLists => 'إضافة إلى القوائم';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'حذف الحساب قيد المعالجة، لكن تعذّر إكمال تسجيل الخروج. يرجى المحاولة مجددًا.';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'تم حذف حسابك على Divine، لكن جلستك على هذا الجهاز لا تزال مفتوحة. يرجى المحاولة مجددًا.';

  @override
  String get videoEditorLoopRepairSmoothed => 'تم تنعيم التكرار';

  @override
  String get videoEditorLoopRepairProgress => 'جارٍ محاذاة الحلقة…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'تم تنعيم التكرار. أُزيلت $seconds ث.';
  }

  @override
  String get notificationFromDivine => 'من Divine';

  @override
  String get announcementUnavailable => 'لم يعد هذا الإعلان متاحًا.';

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
  String get creatorHighlightLabel => 'أبرز لحظات يومك';

  @override
  String creatorHighlightCreatedToday(int count) {
    return 'عدد فيديوهاتك اليوم: $count.';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return 'أيام الإبداع هذا الأسبوع: $count. لنواصل الإبداع.';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'إجمالي مشاهدات فيديوهاتك المنشورة هذا الأسبوع حتى الآن: $countString.';
  }

  @override
  String get creatorHighlightTopVideo =>
      'الأكثر مشاهدة بين فيديوهاتك المنشورة هذا الأسبوع';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'المشاهدات حتى الآن: $countString، والعدد مستمر.';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'إجمالي الإعجابات على فيديوهاتك المنشورة هذا الأسبوع حتى الآن: $countString.';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'إجمالي التعليقات على فيديوهاتك المنشورة هذا الأسبوع حتى الآن: $countString.';
  }

  @override
  String get creatorHighlightAnalytics => 'عرض إحصاءاتك';

  @override
  String get creatorHighlightInvite => 'دعوة الأحبة';

  @override
  String get inviteFriendsTitle => 'دعوة الأحبة';

  @override
  String get inviteFriendsMessageLabel => 'رسالتك';

  @override
  String get inviteFriendsDefaultMessage =>
      'ما زال Vine في بالك؟ عاد، وحظروا الذكاء الاصطناعي!';

  @override
  String inviteFriendsLinkNote(String url) {
    return 'ستتم إضافة رابطك في النهاية: $url';
  }

  @override
  String get inviteFriendsShare => 'مشاركة';

  @override
  String get inviteFriendsShareFailed =>
      'تعذّر فتح المشاركة. يُرجى المحاولة مرة أخرى.';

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
      'لنصنع فيديو معًا! افتح Divine وانضم إلى غرفتي لتصوير جزئك.';

  @override
  String get collabRoomJoinDmBody => 'أنا معكم! متحمّس لتصوير جزئي.';

  @override
  String get collabRoomDeclineDmBody =>
      'لن أتمكن من المشاركة هذه المرة. استمتعوا!';

  @override
  String get collabRoomLeaveDmBody => 'غادرتُ غرفة الفيديو الخاصة بنا.';

  @override
  String get collabRoomStartedDmBody => 'بدأ التصوير! افتح Divine لتصوير جزئك.';

  @override
  String get collabRoomPostedDmBody => 'نُشر الفيديو! شكرًا على المشاركة.';

  @override
  String get collabRoomCancelledDmBody => 'ألغيتُ غرفة الفيديو الخاصة بنا.';

  @override
  String get collabRoomUpdatedDmBody =>
      'حدث تغيير في غرفة الفيديو. افتح Divine لمعرفة الجديد.';

  @override
  String get collabRoomCameraMode => 'معًا';

  @override
  String get collabRoomTitle => 'صناعة مشتركة';

  @override
  String get collabRoomMissing => 'هذه الغرفة لم تعد موجودة.';

  @override
  String get collabRoomYou => 'أنت';

  @override
  String get collabRoomHost => 'المضيف';

  @override
  String get collabRoomStatusInvited => 'تمت الدعوة';

  @override
  String get collabRoomStatusJoined => 'منضم';

  @override
  String get collabRoomStatusPartIn => 'تم تسليم الجزء';

  @override
  String get collabRoomStatusDeclined => 'تعذّرت المشاركة';

  @override
  String get collabRoomStatusLeft => 'غادر';

  @override
  String get collabRoomStatusRemoved => 'خارج هذه المرة';

  @override
  String get collabRoomPickLayout => 'اختيار التخطيط';

  @override
  String get collabRoomStartButton => 'بدء التصوير';

  @override
  String get collabRoomStartHint =>
      'يمكن البدء بعد انضمام أحدهم. من لم ينضم حتى ذلك الحين لن يشارك هذه المرة.';

  @override
  String get collabRoomWaitingForHost => 'بانتظار بدء التصوير من المضيف.';

  @override
  String get collabRoomJoinButton => 'انضمام';

  @override
  String get collabRoomLeaveButton => 'مغادرة الغرفة';

  @override
  String get collabRoomFilmPartButton => 'تصوير جزئي';

  @override
  String get collabRoomRefilmPartButton => 'إعادة التصوير';

  @override
  String get collabRoomFilmHint =>
      'يصوّر كل شخص جزءه الخاص، ويُقصّ الجزء بحسب شكل خانتك.';

  @override
  String get collabRoomComposeButton => 'الدمج';

  @override
  String get collabRoomComposeWaiting => 'بانتظار أجزاء الجميع.';

  @override
  String get collabRoomSoundHint => 'يُستخدم صوت الجزء عند النقر عليه.';

  @override
  String get collabRoomSoundSemanticLabel => 'استخدام صوت هذا الجزء';

  @override
  String get collabRoomRemoveMember => 'إزالة';

  @override
  String get collabRoomCancelButton => 'إلغاء';

  @override
  String get collabRoomCancelConfirmTitle => 'إلغاء هذا الفيديو؟';

  @override
  String get collabRoomCancelConfirmBody => 'ستُغلق الغرفة للجميع.';

  @override
  String get collabRoomPickNewLayout => 'خرج أحدهم. اختيار تخطيط لمن تبقّى.';

  @override
  String get collabRoomPickLayoutForAll =>
      'انضم أحدهم. اختيار تخطيط يناسب الجميع.';

  @override
  String get collabRoomComposing => 'جارٍ الدمج…';

  @override
  String get collabRoomComposeFailed =>
      'تعذّر دمج الفيديو. يُرجى المحاولة مجددًا.';

  @override
  String get collabRoomPosted => 'نُشر هذا الفيديو. عمل رائع من الجميع!';

  @override
  String get collabRoomCancelled => 'أُلغيت هذه الغرفة.';

  @override
  String get collabRoomActionFailed =>
      'تعذّر الإرسال. يُرجى التحقق من الاتصال والمحاولة مجددًا.';

  @override
  String get collabRoomRemovedYou => 'لستَ ضمن هذه المرة.';

  @override
  String get collabRoomDeclinedYou => 'تم رفض هذه الدعوة.';

  @override
  String get collabRoomPartSent => 'وصل جزؤك. دمج كل الأجزاء الآن لدى المضيف.';

  @override
  String get collabRoomPartTitle => 'جزؤك';

  @override
  String get collabRoomPartRendering => 'جارٍ تجهيز جزئك…';

  @override
  String get collabRoomPartRenderFailed => 'تعذّر تجهيز جزئك.';

  @override
  String get collabRoomPartSendButton => 'إرسال جزئي';

  @override
  String collabRoomPartUploading(String progress) {
    return 'جارٍ رفع جزئك… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'تم الرفع. جاهز للإرسال.';

  @override
  String get collabRoomInviteAgain => 'ادعُ مرة أخرى';

  @override
  String get collabRoomLeaveConfirmTitle => 'مغادرة هذه الغرفة؟';

  @override
  String get collabRoomLeaveConfirmBody => 'المضيف وحده يستطيع دعوتك للعودة.';

  @override
  String get collabRoomPartSendFailed =>
      'تعذّر إرسال جزئك. يُرجى المحاولة مجددًا.';

  @override
  String get collabRoomLobbyTitle => 'صناعة فيديو مشترك';

  @override
  String get collabRoomLobbyBody =>
      'دعوة ما يصل إلى 3 أصدقاء. يصوّر كل شخص جزءه، ثم تجتمع الأجزاء في فيديو واحد بشاشة مقسّمة.';

  @override
  String get collabRoomLobbyBodyShort =>
      'حتى 3 أصدقاء. فيديو واحد بشاشة مقسّمة.';

  @override
  String get collabRoomLobbyInvite => 'دعوة الأصدقاء';

  @override
  String get collabRoomInvitePickerTitle => 'من سيشارك؟';

  @override
  String get collabRoomTileHosting => 'غرفتك';

  @override
  String get collabRoomTileGuest => 'غرفة صديق';

  @override
  String collabRoomTileOwner(String name) {
    return 'غرفة $name';
  }

  @override
  String get collabRoomTileInvited => 'لديك دعوة';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'جارٍ تصوير الأجزاء · $done من $total';
  }

  @override
  String get collabRoomPhaseLobby => 'بانتظار انضمام المشاركين';

  @override
  String get collabRoomPhaseReady => 'كل شيء جاهز للتصوير';

  @override
  String get collabRoomPhaseWaitingForHost => 'بانتظار بدء التصوير من المضيف';

  @override
  String get collabRoomCreateFailed =>
      'تعذّر إرسال الدعوات. يُرجى المحاولة مجددًا.';

  @override
  String get collabRoomInviteCardTitle => 'لنصنع فيديو معًا';

  @override
  String get collabRoomInviteCardBody =>
      'الانضمام إلى الغرفة، ثم يصوّر كل شخص جزءه.';

  @override
  String get collabRoomOpenButton => 'فتح الغرفة';

  @override
  String get collabRoomCallMute => 'كتم الصوت';

  @override
  String get collabRoomCallUnmute => 'إلغاء الكتم';

  @override
  String get collabRoomCallCameraOn => 'تشغيل الكاميرا';

  @override
  String get collabRoomCallCameraOff => 'إيقاف الكاميرا';

  @override
  String get collabRoomCallConnecting => 'جارٍ توصيل المكالمة…';

  @override
  String get collabRoomCallFailed =>
      'تعذّر بدء المكالمة. يُرجى التحقق من السماح لـ Divine باستخدام الميكروفون.';

  @override
  String get collabRoomCallUnreachable =>
      'تعذّر الوصول إلى الآخرين. يُرجى التحقق من الاتصال والمحاولة مجددًا.';

  @override
  String get collabRoomCallJoin => 'انضم إلى المكالمة';

  @override
  String get collabRoomCallCameraFailed => 'تعذّر تشغيل الكاميرا.';

  @override
  String get collabRoomCallMuted => 'مكتوم';

  @override
  String get collabRoomSwapSeatHint => 'النقر على مكانين في التخطيط لتبديلهما.';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'تبديل هذا المكان';

  @override
  String get collabRoomArrangementSideBySide => 'جنبًا إلى جنب';

  @override
  String get collabRoomArrangementSeries => 'واحدًا تلو الآخر';

  @override
  String get collabRoomPartLengthLabel => 'مدة كل جزء';

  @override
  String get collabRoomSwapOrderHint => 'النقر على جزأين لتبديل ترتيبهما.';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'يصوّر كل شخص جزءه الخاص، حتى $seconds ث. وتُعرض الأجزاء واحدًا تلو الآخر.';
  }

  @override
  String get collabRoomSeriesReadyHint => 'وصلت كل الأجزاء. حان وقت الدمج!';

  @override
  String get badgeDiscoveryTitle => 'الشارات تجمع الناس';

  @override
  String get badgeDiscoveryBody =>
      'يمكن لأي شخص إنشاء شارات ومنحها. اختيار الشارات التي تظهر في الملف الشخصي متروك لك. استكشاف شارة يتيح التعرّف على مجتمعها ومتابعة أفراده.';

  @override
  String get badgeDiscoveryMyBadges => 'شاراتي';

  @override
  String get badgeDiscoveryEmpty =>
      'لم يتم العثور على مجتمعات بعد. السحب للأسفل للمحاولة مجددًا.';

  @override
  String get badgeCommunityFollowHint =>
      'تُضاف فيديوهات المجتمع إلى موجز المتابَعين. متابعة الأشخاص تتم بشكل منفصل.';

  @override
  String get badgeOfficialLabel => 'رسمي';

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
    return 'تعرّف على المزيد على $website';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return 'فيديوهات $badgeName';
  }

  @override
  String get menuBarEdit => 'تحرير';

  @override
  String get menuBarUndo => 'تراجع';

  @override
  String get menuBarRedo => 'إعادة';

  @override
  String get menuBarCut => 'قص';

  @override
  String get menuBarCopy => 'نسخ';

  @override
  String get menuBarPaste => 'لصق';

  @override
  String get menuBarSelectAll => 'تحديد الكل';

  @override
  String get menuBarView => 'عرض';

  @override
  String get menuBarVideo => 'فيديو';

  @override
  String get menuBarPreviousVideo => 'الفيديو السابق';

  @override
  String get menuBarNextVideo => 'الفيديو التالي';

  @override
  String get menuBarPlayPause => 'تشغيل/إيقاف مؤقت';

  @override
  String get menuBarMute => 'كتم الصوت';

  @override
  String get menuBarUnmute => 'إلغاء كتم الصوت';

  @override
  String get menuBarWindow => 'نافذة';

  @override
  String get menuBarHelp => 'مساعدة';

  @override
  String get emailConfirmationTitle => 'تأكيد البريد الإلكتروني';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return 'أرسلنا رابطًا إلى $email. بالنقر عليه تُفتح الرسائل، وتبقى العودة إلى الحساب ممكنة دائمًا.';
  }

  @override
  String get emailConfirmationResendButton => 'إعادة إرسال البريد';

  @override
  String emailConfirmationNotice(String email) {
    return 'تم التسجيل! الخطوة التالية: تأكيد الحساب عبر الرابط المرسل إلى $email.';
  }

  @override
  String get emailConfirmationResendSent =>
      'تم استلام طلب التأكيد. يُرجى التحقق من البريد الوارد.';

  @override
  String get emailConfirmationResendFailed =>
      'تعذّر الإرسال. يمكن المحاولة مجددًا بعد قليل.';

  @override
  String get emailConfirmationMessagesTitle =>
      'تأكيد البريد الإلكتروني لبدء المراسلة';

  @override
  String emailConfirmationMessagesBody(String email) {
    return 'بالنقر على الرابط المرسل إلى $email تصبح الرسائل متاحة بالكامل.';
  }

  @override
  String get emailConfirmationCheckInbox => 'رابط التأكيد في صندوق الوارد.';

  @override
  String get emailConfirmationDone =>
      'تم تأكيد البريد الإلكتروني. الرسائل مفتوحة الآن.';

  @override
  String get emailConfirmationLinkConfirmed => 'تم تأكيد البريد الإلكتروني.';

  @override
  String get emailConfirmationAddEmailTitle => 'إضافة بريد إلكتروني';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      'لا يوجد بريد إلكتروني في هذا الحساب حاليًا. بإضافة بريد تبقى العودة إلى الحساب ممكنة دائمًا.';

  @override
  String get emailConfirmationAddEmailButton => 'إضافة بريد إلكتروني';

  @override
  String get emailConfirmationSendBlocked =>
      'تأكيد البريد الإلكتروني مطلوب لإرسال الرسائل.';

  @override
  String get emailConfirmationCapReached =>
      'هذا هو الحد المسموح به في الساعة للحسابات الجديدة. تأكيد البريد الإلكتروني يرفع هذا الحد.';

  @override
  String get findPeopleTitle => 'العثور على أشخاص';

  @override
  String get findPeopleDescription =>
      'تابع المبدعين النشطين وأرشيفات Vine المستعادة.';

  @override
  String get findPeopleSuggested => 'مقترح لك';

  @override
  String get findPeopleArchive => 'أرشيف Vine مستعاد';

  @override
  String get findPeopleEmpty =>
      'لا توجد اقتراحات أخرى الآن. جرّب البحث عن شخص.';

  @override
  String get findPeopleDismiss => 'إخفاء الاقتراح';

  @override
  String get findPeopleLoadMore => 'تحميل المزيد';

  @override
  String get findPeopleContinueWatching => 'متابعة المشاهدة';

  @override
  String get settingsSearchHint => 'ابحث في الإعدادات';

  @override
  String get settingsSearchNoResults => 'لم نعثر على إعدادات. جرّب كلمة أخرى.';

  @override
  String get settingsSearchTextSizeKeywords =>
      'حجم الخط تكبير تصغير أحرف أكبر أصغر إمكانية الوصول';

  @override
  String get settingsSearchAppearanceKeywords =>
      'سمة مظهر وضع داكن وضع فاتح ألوان';

  @override
  String get libraryBackupTitle => 'النسخ الاحتياطي للمكتبة';

  @override
  String get settingsStorageBackupDescription =>
      'نقل المقاطع والمسودات إلى جهاز آخر، مع الاحتفاظ ببيانات اعتماد المحتوى الخاصة بها.';

  @override
  String get settingsStorageBackupButton => 'النسخ الاحتياطي أو الاستعادة';

  @override
  String get libraryBackupIntro =>
      'حفظ المقاطع والمسودات في ملف واحد، ثم استعادته على جهاز آخر. تبقى بيانات اعتماد المحتوى مع المقاطع.';

  @override
  String get libraryBackupEncryptionNote =>
      'الملف مشفّر، ولا يمكن فتحه إلا من حسابك.';

  @override
  String get libraryBackupBackUpButton => 'نسخ المكتبة احتياطيًا';

  @override
  String get libraryBackupRestoreButton => 'الاستعادة من نسخة احتياطية';

  @override
  String get libraryBackupPreparing => 'جارٍ تجهيز المكتبة…';

  @override
  String get libraryBackupWriting => 'جارٍ حفظ النسخة الاحتياطية…';

  @override
  String get libraryBackupReading => 'جارٍ فتح النسخة الاحتياطية…';

  @override
  String get libraryBackupRestoring => 'جارٍ استعادة المكتبة…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done من $total';
  }

  @override
  String get libraryBackupKeepOpen =>
      'يُرجى إبقاء Divine مفتوحًا حتى الانتهاء.';

  @override
  String get libraryBackupSavedTitle => 'تم حفظ النسخة الاحتياطية';

  @override
  String get libraryBackupRestoredTitle => 'تمت استعادة المكتبة';

  @override
  String get libraryBackupSizeLabel => 'الحجم';

  @override
  String get libraryBackupLeftOutTitle => 'بعض المقاطع لن تُضمَّن';

  @override
  String get libraryBackupLeftOutIntro =>
      'لا تضم النسخة الاحتياطية إلا المقاطع التي تحمل بيانات اعتماد المحتوى والمسودات التي تحملها كل مقاطعها، كي يظل كل ما يُستعاد دليلًا على تصويره باستخدام Divine. لا يمكن تضمين ما يلي:';

  @override
  String get libraryBackupLeftOutLabel => 'مقاطع مستبعدة';

  @override
  String get libraryBackupBackUpRestButton => 'نسخ الباقي احتياطيًا';

  @override
  String get libraryBackupNothingLeft =>
      'لا يوجد بعد ما يمكن تضمينه في نسخة احتياطية.';

  @override
  String get libraryBackupLeftOutMissingFootage =>
      'ملف الفيديو الخاص به لم يعد موجودًا على هذا الجهاز.';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      'تعذّرت إضافة بيانات اعتماد المحتوى الآن، ربما بسبب عدم الاتصال بالإنترنت. يمكن تضمينه عند النسخ الاحتياطي مرة أخرى لاحقًا.';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'لا يمكن لهذا الإصدار من Divine إضافة بيانات اعتماد المحتوى.';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'مقاطع الإيقاف الحركي مصنوعة من صور، والصور لا يمكنها أن تحمل بيانات اعتماد المحتوى.';

  @override
  String get libraryBackupLeftOutNoProof =>
      'لا يحمل بيانات اعتماد المحتوى، ولا يمكن لـ Divine إضافتها لاحقًا.';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'بيانات اعتماد المحتوى الخاصة به لا تؤكد تصويره باستخدام Divine.';

  @override
  String get libraryBackupLeftOutDraftsLabel => 'مسودات مستبعدة';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'أحد مقاطعها لم يعد موجودًا على هذا الجهاز.';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'تعذّرت إضافة بيانات اعتماد المحتوى إلى أحد مقاطعها الآن، ربما بسبب عدم الاتصال بالإنترنت. يمكن تضمينها عند النسخ الاحتياطي مرة أخرى لاحقًا.';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'أحد مقاطعها لا يحمل بيانات اعتماد المحتوى، ولا يمكن لـ Divine إضافتها لاحقًا.';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'بيانات اعتماد المحتوى لأحد مقاطعها لا تؤكد تصويره باستخدام Divine.';

  @override
  String get libraryBackupAlreadyHereLabel => 'موجودة بالفعل على هذا الجهاز';

  @override
  String get libraryBackupUnreadableLabel => 'تم التخطي لتعذّر القراءة';

  @override
  String get libraryBackupUnprovenLabel =>
      'تم التخطي لعدم وجود بيانات اعتماد محتوى صالحة';

  @override
  String get libraryBackupDoneButton => 'تم';

  @override
  String get libraryBackupUnavailable =>
      'الحساب غير جاهز بعد. يُرجى المحاولة مرة أخرى بعد قليل.';

  @override
  String get libraryBackupNothingToBackUp =>
      'لا يوجد ما يمكن نسخه احتياطيًا بعد.';

  @override
  String get libraryBackupSignerFailed =>
      'تعذّر الوصول إلى مفتاح الحساب. يُرجى التحقق من الاتصال والمحاولة مرة أخرى.';

  @override
  String get libraryBackupCheckUnavailable =>
      'تعذّر التحقق من بيانات اعتماد المحتوى. يُرجى الاتصال بالإنترنت والمحاولة مرة أخرى.';

  @override
  String get libraryBackupWrongAccount =>
      'هذه النسخة الاحتياطية تخص حسابًا آخر. لاستعادتها، يلزم تسجيل الدخول بذلك الحساب.';

  @override
  String get libraryBackupNotABackup =>
      'هذا الملف ليس نسخة احتياطية من Divine.';

  @override
  String get libraryBackupNewerVersion =>
      'هذه النسخة الاحتياطية من إصدار أحدث من Divine. يُرجى تحديث التطبيق والمحاولة مرة أخرى.';

  @override
  String get libraryBackupDamaged =>
      'هذه النسخة الاحتياطية تالفة، ولم تتم استعادة أي شيء.';

  @override
  String get libraryBackupStorageFailed =>
      'تعذّرت قراءة الملف أو كتابته. يُرجى التحقق من وجود مساحة كافية والمحاولة مرة أخرى.';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'تُدار إعدادات محتوى NSFW على divine.video.';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'هذا الفيديو مقيّد بالعمر. يمكنك إدارة إعدادات محتوى البالغين على divine.video.';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' لا تتسامح Divine مطلقاً مع المحتوى المرفوض أو المستخدمين المسيئين.';

  @override
  String get cameraTipsOpenLabel => 'نصائح 6 ثوانٍ';

  @override
  String get cameraTipsSheetTitle => 'نصائح 6 ثوانٍ';

  @override
  String get cameraTipsAttribution => 'شروحات من @howtodivine';

  @override
  String get cameraTipsRecommendedSection => 'لهذه الأداة';

  @override
  String get cameraTipsMoreSection => 'المزيد من نصائح 6 ثوانٍ';

  @override
  String get cameraTipsAllSection => 'شاهد شروحات 6 ثوانٍ';

  @override
  String get cameraTipsLoadErrorTitle => 'تعذّر تحميل شروحات الفيديو';

  @override
  String get cameraTipsLoadErrorRetry => 'حاول مجدداً';

  @override
  String get cameraTipsEmptyMessage =>
      'عد قريباً لمشاهدة شروحات جديدة من 6 ثوانٍ من @howtodivine.';

  @override
  String get cameraTipsPlayVideoLabel => 'تشغيل الشرح';

  @override
  String get cameraTipsPauseVideoLabel => 'إيقاف الشرح مؤقتاً';

  @override
  String get cameraTipsClosePlayerLabel => 'إغلاق مشغّل الشرح';

  @override
  String get cameraTipsFullscreenLabel => 'مشاهدة الشرح بملء الشاشة';

  @override
  String get cameraTipsExitFullscreenLabel => 'الخروج من ملء الشاشة';

  @override
  String get cameraTipsLoadingLabel => 'جارٍ تحميل الشروحات';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return 'الموسيقى: $work من $author';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'المبدع';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$author على $source';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'الترخيص';

  @override
  String get cameraTipsCreditEdited => 'عُدّلت لهذا الشرح';

  @override
  String get cameraTipsVideoUnavailable => 'المعاينة غير متاحة حالياً';

  @override
  String get cameraTipsQuickTipCapture =>
      'اضغط أو استمر بالضغط على زر التصوير لتسجيل مقاطع حتى 6 ثوانٍ، ثم عدّلها في المحرر.';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'اضغط على زر التصوير لالتقاط لقطة واحدة في كل مرة وبناء حركة متكررة.';

  @override
  String get cameraTipsQuickTipTogether =>
      'ادعُ أصدقاءك لتصوير فيديو متكرر بشاشة مقسمة من 6 ثوانٍ معاً.';

  @override
  String get cameraTipsQuickTipClassic =>
      'اضغط مع الاستمرار في أي مكان على المعاينة المربعة لالتقاط مقاطع متكررة فورية من 6 ثوانٍ.';

  @override
  String get cameraTipsQuickTipUpload =>
      'يُصوَّر كل فيديو على Divine داخل التطبيق ليبقى المحتوى من صنع البشر.';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'قصّ المقاطع، أضف الأصوات، ارسم، أو أضف الملصقات — مسودتك محفوظة أثناء الاستكشاف.';

  @override
  String get cameraTipsQuickTipEditorText =>
      'نسّق النصوص واسحبها إلى أي مكان على الإطار.';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      'ارسم مباشرة فوق الفيديو، أبرز اللحظات، أو غطِّ الأجزاء التي تريد إخفاءها.';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'أضف الإشارات أو التحديات أو ملصقات الرد ليشارك الآخرون في مقطعك.';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      'أضف الموسيقى أو الأصوات المخصصة أو التعليق الصوتي واضبط توقيتها مع مقاطعك.';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'رتّب المقاطع في تخطيطات الشاشة المقسمة أو افصلها كطبقات عائمة.';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'ادمج المؤثرات البصرية والفلاتر وتعديلات الألوان لمنح مقطعك طابعاً خاصاً.';

  @override
  String get videoRecorderShutterHintCapture => 'اضغط أو استمر بالضغط للتصوير';

  @override
  String get videoRecorderShutterHintStopMotion => 'اضغط لالتقاط إطار';

  @override
  String get videoRecorderShutterHintClassic =>
      'اضغط مطولاً في أي مكان للتصوير';

  @override
  String get walletTitle => 'المحفظة';

  @override
  String get walletSettingsSubtitle => 'نقد Cashu الإلكتروني وZaps';

  @override
  String walletBalanceSats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats',
      many: '$count sats',
      few: '$count sats',
      two: '$count sats',
      one: '$count sat',
      zero: '$count sats',
    );
    return '$_temp0';
  }

  @override
  String get walletDisabledMessage => 'المحفظة غير متوفرة لهذا الحساب.';

  @override
  String get walletApprovalNeededTitle => 'الموافقة على إعداد المحفظة';

  @override
  String get walletApprovalNeededBody =>
      'يحتاج الموقّع الخاص بك إلى إذن لإعداد محفظة Cashu.';

  @override
  String get walletApprovalNeededAction => 'حاول مجدداً';

  @override
  String get walletPendingRecoveryNotice =>
      'جارٍ التحقق من دفعة سابقة في الخلفية. حدّث المحفظة إذا بدا الرصيد غير مكتمل.';

  @override
  String get walletRefreshTooltip => 'تحديث المحفظة';

  @override
  String get walletDepositAction => 'إيداع';

  @override
  String get walletWithdrawAction => 'سحب';

  @override
  String get walletReceiveTokenAction => 'استلام رمز';

  @override
  String get walletSendTokenAction => 'إرسال رمز';

  @override
  String get walletDepositTitle => 'الإيداع عبر Lightning';

  @override
  String get walletAmountSatsLabel => 'المبلغ (sats)';

  @override
  String get walletCreateInvoiceAction => 'إنشاء فاتورة';

  @override
  String get walletInvoiceReadyTitle => 'فاتورة Lightning';

  @override
  String get walletCopyInvoiceAction => 'نسخ الفاتورة';

  @override
  String get walletInvoiceCopied => 'تم نسخ الفاتورة إلى الحافظة';

  @override
  String get walletCheckPaymentAction => 'التحقق من الدفع';

  @override
  String get walletDismissAction => 'إغلاق';

  @override
  String get walletWithdrawTitle => 'دفع فاتورة Lightning';

  @override
  String get walletInvoiceInputLabel => 'فاتورة BOLT11';

  @override
  String get walletPayInvoiceAction => 'دفع الفاتورة';

  @override
  String get walletReceiveTokenTitle => 'استرداد رمز Cashu';

  @override
  String get walletTokenInputLabel => 'رمز Cashu (cashuB...)';

  @override
  String get walletRedeemAction => 'استرداد';

  @override
  String get walletSendTokenTitle => 'إنشاء رمز Cashu';

  @override
  String get walletExportTokenAction => 'إنشاء رمز';

  @override
  String get walletExportedTokenTitle => 'رمز Cashu جاهز';

  @override
  String get walletCopyTokenAction => 'نسخ الرمز';

  @override
  String get walletTokenCopied => 'تم نسخ الرمز إلى الحافظة';

  @override
  String get walletLightningAddressCopied => 'تم نسخ عنوان Lightning';

  @override
  String get walletMintsSectionTitle => 'الجهات المصدرة';

  @override
  String get walletNoMintsConfigured => 'لم يتم إعداد أي جهة مصدرة بعد.';

  @override
  String get walletAddMintAction => 'إضافة جهة مصدرة';

  @override
  String get walletAddMintTitle => 'إضافة جهة Cashu مصدرة';

  @override
  String get walletMintUrlLabel => 'رابط الجهة المصدرة';

  @override
  String get walletHistorySectionTitle => 'النشاط الأخير';

  @override
  String get walletHistoryEmpty => 'لا يوجد نشاط في المحفظة بعد.';

  @override
  String get walletHistoryReceived => 'مستلم';

  @override
  String get walletHistorySent => 'مرسل';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تمت إضافة $count sats إلى محفظتك',
      many: 'تمت إضافة $count sats إلى محفظتك',
      few: 'تمت إضافة $count sats إلى محفظتك',
      two: 'تمت إضافة $count sats إلى محفظتك',
      one: 'تمت إضافة $count sat إلى محفظتك',
      zero: 'تمت إضافة $count sats إلى محفظتك',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'لم يتم دفع الفاتورة بعد. ادفع الفاتورة وتحقق مرة أخرى.';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم استرداد $count sats',
      many: 'تم استرداد $count sats',
      few: 'تم استرداد $count sats',
      two: 'تم استرداد $count sats',
      one: 'تم استرداد $count sat',
      zero: 'تم استرداد $count sats',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم إنشاء رمز بقيمة $count sats',
      many: 'تم إنشاء رمز بقيمة $count sats',
      few: 'تم إنشاء رمز بقيمة $count sats',
      two: 'تم إنشاء رمز بقيمة $count sats',
      one: 'تم إنشاء رمز بقيمة $count sat',
      zero: 'تم إنشاء رمز بقيمة $count sats',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم دفع $count sats',
      many: 'تم دفع $count sats',
      few: 'تم دفع $count sats',
      two: 'تم دفع $count sats',
      one: 'تم دفع $count sat',
      zero: 'تم دفع $count sats',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending => 'الدفع بانتظار التأكيد.';

  @override
  String get walletFeedbackWithdrawUncertain =>
      'حالة الدفع غير مؤكدة — قد تكون الأموال لا تزال قيد التحويل. حدّث محفظتك قبل إعادة المحاولة.';

  @override
  String get walletFeedbackMintAdded => 'تمت إضافة الجهة المصدرة';

  @override
  String get walletPaymentInsufficientBalance =>
      'لا توجد ساتوشيات كافية لتغطية المبلغ والرسوم.';

  @override
  String get zapRecipientWalletUnavailable => 'لا يمكن للمستلم تلقي Zaps.';

  @override
  String get walletGenericError => 'فشلت عملية المحفظة';

  @override
  String get walletNotReadyError =>
      'المحفظة ليست جاهزة بعد. افتح المحفظة في الإعدادات لإكمال الإعداد.';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return 'أرسل Zap إلى $recipient';
  }

  @override
  String get zapSheetTitleFallback => 'أرسل Zap';

  @override
  String get zapCustomAmountLabel => 'مبلغ مخصص (sats)';

  @override
  String get zapCommentLabel => 'ملاحظة (قد تكون علنية)';

  @override
  String zapSendButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أرسل $count sats',
      many: 'أرسل $count sats',
      few: 'أرسل $count sats',
      two: 'أرسل $count sats',
      one: 'أرسل $count sat',
      zero: 'أرسل $count sats',
    );
    return '$_temp0';
  }

  @override
  String get zapInsufficientBalance =>
      'الرصيد غير كافٍ. أودِع sats عبر Lightning للمتابعة.';

  @override
  String get zapAddSatsAction => 'إضافة sats عبر Lightning';

  @override
  String get zapSendingLabel => 'جارٍ إرسال Zap...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم إرسال $count sats',
      many: 'تم إرسال $count sats',
      few: 'تم إرسال $count sats',
      two: 'تم إرسال $count sats',
      one: 'تم إرسال $count sat',
      zero: 'تم إرسال $count sats',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap بانتظار التأكيد';

  @override
  String get zapUncertainTitle => 'حالة Zap غير مؤكدة';

  @override
  String get zapUncertainBody =>
      'قد تكون هذه الدفعة لا تزال قيد التحويل. لا تعِد المحاولة دون التحقق — حدّث محفظتك أولاً.';

  @override
  String get zapFailedTitle => 'فشل Zap';

  @override
  String get zapDoneAction => 'تم';

  @override
  String get zapRetryAction => 'حاول مجدداً';

  @override
  String get zapCancelAction => 'إلغاء';

  @override
  String get walletPaymentSendingDisabled => 'تم تعطيل إرسال Zaps لهذا الحساب.';

  @override
  String get walletPaymentInvalidInput =>
      'يرجى التحقق من الفاتورة أو الرمز والمحاولة مرة أخرى.';

  @override
  String get walletDeleteAccountBlockedTitle => 'انقل أموال محفظتك أولاً';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'لا تزال محفظتك تحتوي على رصيد ecash. اسحب رصيدك أو صدّره قبل حذف هذا الحساب — لا يمكن استعادة مفاتيح التوقيع المحذوفة.';

  @override
  String get walletDeleteAccountBlockedPending =>
      'لا تزال هناك دفعة محفظة قيد التسوية في الخلفية. افتح محفظتك وحدّثها حتى تكتمل قبل حذف هذا الحساب.';

  @override
  String get walletDeleteAccountBlockedExport =>
      'لديك رمز Cashu مُصدَّر لم يُسترد بعد. تحقق من حالته أو استعده قبل حذف هذا الحساب.';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'يوجد ملف محفظة محلي على هذا الجهاز، لكن تعذرت قراءة مفتاح التشفير الخاص به. تحقق من محفظتك قبل حذف هذا الحساب.';

  @override
  String get walletOpenWalletAction => 'افتح المحفظة';

  @override
  String get walletCustodyDisclosure =>
      'تُحفظ أرصدة ecash لدى مزوّد Cashu الخاص بك وليس لدى Divine. لا يمكن لـ Divine استرداد الأموال إذا أغلق المزوّد أو توقف عن صرف الرموز.';

  @override
  String get walletWithdrawOnlyNotice =>
      'تم تعطيل إرسال Zaps والإيداعات الجديدة لهذا الحساب. لا يزال بإمكانك سحب رصيدك المتبقي أو تصديره.';

  @override
  String get walletTakeBackTokenAction => 'استعادة الرمز';

  @override
  String get walletReviewPaymentAction => 'مراجعة الدفع';

  @override
  String get walletReviewTokenAction => 'مراجعة الرمز';

  @override
  String get walletPreviewAmountLabel => 'المبلغ';

  @override
  String get walletWithdrawFeeReserveLabel => 'الحد الأقصى لاحتياطي الرسوم';

  @override
  String get walletPreviewMintLabel => 'المزوّد';

  @override
  String get walletEditInputAction => 'تعديل';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'هذا الرمز صادر من مزوّد غير معروف ($mintHost). استرد الرموز فقط من المزوّدين الذين تثق بهم.';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'لديك فاتورة إيداع Lightning نشطة لم تنتهِ صلاحيتها بعد. افتح محفظتك وتحقق من الدفع قبل حذف هذا الحساب.';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'لا تزال محفظتك تحتوي على $count sats. اسحب رصيدك أو صدّره قبل حذف هذا الحساب — لا يمكن استعادة مفاتيح التوقيع المحذوفة.',
      many:
          'لا تزال محفظتك تحتوي على $count sats. اسحب رصيدك أو صدّره قبل حذف هذا الحساب — لا يمكن استعادة مفاتيح التوقيع المحذوفة.',
      few:
          'لا تزال محفظتك تحتوي على $count sats. اسحب رصيدك أو صدّره قبل حذف هذا الحساب — لا يمكن استعادة مفاتيح التوقيع المحذوفة.',
      two:
          'لا تزال محفظتك تحتوي على $count sats. اسحب رصيدك أو صدّره قبل حذف هذا الحساب — لا يمكن استعادة مفاتيح التوقيع المحذوفة.',
      one:
          'لا تزال محفظتك تحتوي على $count sat. اسحب رصيدك أو صدّره قبل حذف هذا الحساب — لا يمكن استعادة مفاتيح التوقيع المحذوفة.',
      zero:
          'لا تزال محفظتك تحتوي على $count sats. اسحب رصيدك أو صدّره قبل حذف هذا الحساب — لا يمكن استعادة مفاتيح التوقيع المحذوفة.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'الحذف على أي حال';

  @override
  String get walletDeleteAccountForfeitTitle =>
      'هل تريد فقدان أموال المحفظة نهائياً؟';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'يؤدي حذف هذا الحساب إلى حذف مفاتيح التوقيع الخاصة به نهائياً. سيُفقد أي رصيد ecash متبقٍ أو دفعة معلقة إلى الأبد ولن تتمكن Divine من استعادتها.';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'يؤدي حذف هذا الحساب إلى حذف مفاتيح التوقيع نهائياً. سيُفقد رصيدك المتبقي البالغ $count sats إلى الأبد ولن تتمكن Divine من استعادته.',
      many:
          'يؤدي حذف هذا الحساب إلى حذف مفاتيح التوقيع نهائياً. سيُفقد رصيدك المتبقي البالغ $count sats إلى الأبد ولن تتمكن Divine من استعادته.',
      few:
          'يؤدي حذف هذا الحساب إلى حذف مفاتيح التوقيع نهائياً. سيُفقد رصيدك المتبقي البالغ $count sats إلى الأبد ولن تتمكن Divine من استعادته.',
      two:
          'يؤدي حذف هذا الحساب إلى حذف مفاتيح التوقيع نهائياً. سيُفقد رصيدك المتبقي البالغ $count sats إلى الأبد ولن تتمكن Divine من استعادته.',
      one:
          'يؤدي حذف هذا الحساب إلى حذف مفاتيح التوقيع نهائياً. سيُفقد رصيدك المتبقي البالغ $count sat إلى الأبد ولن تتمكن Divine من استعادته.',
      zero:
          'يؤدي حذف هذا الحساب إلى حذف مفاتيح التوقيع نهائياً. سيُفقد رصيدك المتبقي البالغ $count sats إلى الأبد ولن تتمكن Divine من استعادته.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction =>
      'احذف وتنازل عن الأموال';

  @override
  String get yearInReviewTitle => '2026 في مقاطع متكررة';

  @override
  String get yearInReviewUnavailable => 'ملخّصك غير متاح.';

  @override
  String yearInReviewThrough(String date) {
    return 'حتى $date';
  }

  @override
  String get yearInReviewIncludeStats => 'عرض إحصاءاتي';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الأكثر إعجابًا من فيديوهاتي · أفضل $countString',
      many: 'الأكثر إعجابًا من فيديوهاتي · أفضل $countString',
      few: 'الأكثر إعجابًا من فيديوهاتي · أفضل $countString',
      two: 'الأكثر إعجابًا من فيديوهاتي · أفضل $countString',
      zero: 'الأكثر إعجابًا من فيديوهاتي · أفضل $countString',
      one: 'الفيديو الأكثر إعجابًا من فيديوهاتي',
    );
    return '$_temp0';
  }

  @override
  String get yearInReviewTagline => 'إلى اللقاء في المقطع القادم.';

  @override
  String get yearInReviewPreview => 'أنشئ ملخّصي';

  @override
  String get yearInReviewSharePost => 'مشاركة المنشور';

  @override
  String get yearInReviewPublicPost =>
      'يمكن لأي شخص مشاهدة هذا المنشور ومشاركته.';

  @override
  String get yearInReviewPost => 'انشر على Divine';

  @override
  String get yearInReviewCommunity => 'عام Divine في مقاطع متكررة';

  @override
  String get yearInReviewPosts => 'فيديوهات نشرتها';

  @override
  String yearInReviewApproximateValue(String count) {
    return '$count≈';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return 'أشخاص شاهدوا مقاطعي منذ $date';
  }

  @override
  String get yearInReviewClipsUnavailable =>
      'تعذّر الوصول إلى بعض الفيديوهات، فلم تُدرج في الملخّص.';

  @override
  String get watchHistoryTitle => 'سجل المشاهدة';

  @override
  String get watchHistorySettingsSubtitle =>
      'مقاطع الفيديو التي شوهدت على هذا الجهاز';

  @override
  String get watchHistoryEmptyTitle => 'لم يُشاهَد شيء بعد';

  @override
  String get watchHistoryEmptyMessage =>
      'تظهر هنا مقاطع الفيديو التي تمت مشاهدتها ليسهل العثور عليها من جديد.';

  @override
  String get watchHistoryClearLabel => 'مسح سجل المشاهدة';

  @override
  String get watchHistoryClearConfirmTitle => 'مسح سجل المشاهدة؟';

  @override
  String get watchHistoryClearConfirmMessage =>
      'سيُحذف السجل من هذا الجهاز ولا يمكن التراجع عن ذلك. قد تظهر مقاطع الفيديو التي سبقت مشاهدتها في التغذيات من جديد.';

  @override
  String get watchHistoryClearConfirmButton => 'مسح';

  @override
  String get watchHistoryClearFailed =>
      'تعذّر مسح سجل المشاهدة. يرجى المحاولة مرّة أخرى.';

  @override
  String get desktopRailActivity => 'النشاط';

  @override
  String get desktopRailLibrary => 'المكتبة';

  @override
  String get desktopRailCreate => 'إنشاء';

  @override
  String get desktopToggleAutoAdvance => 'التشغيل التلقائي';

  @override
  String get desktopToggleReactions => 'التفاعلات';

  @override
  String get desktopAboutMadeWith => 'صُنع مع';

  @override
  String get desktopProvenanceVerified => 'تم التحقق';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'صُوّر بكاميرا Divine ووُقّع على الجهاز نفسه.';

  @override
  String get desktopProvenanceHowWeVerify => 'كيف نتحقق';

  @override
  String get desktopMenuComment => 'تعليق';

  @override
  String get desktopCopyLink => 'نسخ الرابط';

  @override
  String get desktopShareTitle => 'مشاركة اللوب';

  @override
  String get desktopShareSendTo => 'الإرسال إلى';

  @override
  String get desktopShareSaveToLibrary => 'الحفظ في المكتبة';

  @override
  String get desktopShareEscToClose => 'Esc للإغلاق';

  @override
  String get desktopCreatorLatestLoops => 'أحدث اللوبات';

  @override
  String get desktopCreatorOpenProfile => 'فتح الملف الشخصي';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return 'يتابعه $name';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return 'يتابعه $first و$second';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return 'يتابعه $first و$second و+$count';
  }

  @override
  String get profileConfirmedBadgeTitle => 'ملف شخصي مؤكّد';

  @override
  String get profileConfirmedBadgeSemanticHint =>
      'عرض كيفية تأكيد هذا الملف الشخصي';

  @override
  String get profileConfirmedSheetSubtitle =>
      'أكّد هذا الملف الشخصي التحكّم في الحسابات أدناه.';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'تؤكّد ميزة Divine Confirmation التحكّم في الحسابات المرتبطة، وليس الهوية القانونية.';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return 'فتح ملف $platform الشخصي لـ $identity';
  }

  @override
  String get profileLinkedAccountsHeading => 'الحسابات المرتبطة';
}
