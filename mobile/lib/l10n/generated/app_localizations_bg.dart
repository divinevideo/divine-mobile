// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bulgarian (`bg`).
class AppLocalizationsBg extends AppLocalizations {
  AppLocalizationsBg([String locale = 'bg']) : super(locale);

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
  String get homeNewCreator => 'Нов творец';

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
    return 'Да се превключи ли към $account, за да се отвори това съобщение?';
  }

  @override
  String get notificationSettingsDirectMessages => 'Лични съобщения';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      'Показвай известие без името на подателя или текста на съобщението.';

  @override
  String get dmNotificationMessageUnavailable =>
      'Това съобщение не е достъпно.';

  @override
  String get devOptionsClipRecovery => 'Възстановяване на клипове';

  @override
  String get devOptionsClipRecoveryDescription =>
      'Намира записи, съхранени под друг акаунт, и видеофайлове, към които вече не сочи никакъв запис.';

  @override
  String get devOptionsClipRecoveryScan => 'Сканиране';

  @override
  String get devOptionsClipRecoveryFailure =>
      'Възстановяването на клипове се провали';

  @override
  String devOptionsClipRecoveryVisible(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips клипа',
      one: '$clips клип',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts чернови',
      one: '$drafts чернова',
    );
    return 'Видими сега: $_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts => 'Скрити под други акаунти';

  @override
  String devOptionsClipRecoveryCounts(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips клипа',
      one: '$clips клип',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts чернови',
      one: '$drafts чернова',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'Преместване в този акаунт';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return 'Файлове без връзка: $count ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => 'Възстановяване в библиотеката';

  @override
  String get devOptionsClipRecoveryEmpty => 'Няма какво да се възстанови';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Възстановени $count клипа',
      one: 'Възстановен $count клип',
    );
    return '$_temp0';
  }

  @override
  String get devOptionsClipRecoveryCopied =>
      'Отчетът за възстановяване е копиран';

  @override
  String get devOptionsStorageFootprint => 'Заето пространство';

  @override
  String get devOptionsStorageFootprintDescription =>
      'Всяка папка, в която приложението пише. Изчистването на кеша освобождава само част от него.';

  @override
  String get devOptionsStorageFootprintMeasure => 'Измерване';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return 'Общо: $size';
  }

  @override
  String get devOptionsStorageFootprintCopied => 'Отчетът за паметта е копиран';

  @override
  String get devOptionsStorageFootprintFailure =>
      'Паметта не можа да бъде измерена';

  @override
  String get feedTuningMoreLabel => 'Повече такива';

  @override
  String get feedTuningLessLabel => 'По-малко такива';

  @override
  String get feedTuningUndo => 'Отмени';

  @override
  String get dmMessageBubbleVideoReplyHint => 'Отваряне на посочения видеоклип';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get settingsSecureAccount => 'Защити акаунта си';

  @override
  String get settingsSessionExpired => 'Сесията изтече';

  @override
  String get settingsSessionExpiredSubtitle =>
      'Влез отново, за да си върнеш пълния достъп';

  @override
  String get settingsAccountRestoreFailed =>
      'Възстановяването на акаунта не успя';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'Не успяхме да отключим този акаунт на това устройство. Ново влизане в него означава да излезеш от този, който използваш сега.';

  @override
  String get settingsCreatorAnalytics => 'Аналитика за творци';

  @override
  String get settingsSupportCenter => 'Помощен център';

  @override
  String get settingsNotifications => 'Известия';

  @override
  String get settingsBlueskyPublishing => 'Публикуване в Bluesky';

  @override
  String get settingsBlueskyPublishingSubtitle =>
      'Управлявай публикуването в Bluesky';

  @override
  String get settingsNostrSettings => 'Настройки за Nostr';

  @override
  String get settingsIntegratedApps => 'Свързани приложения';

  @override
  String get settingsIntegratedAppsSubtitle =>
      'Одобрени външни приложения, които работят в Divine';

  @override
  String get settingsExperimentalFeatures => 'Експериментални функции';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      'Малки експерименти, които може да се държат странно. Пробвай, ако ти е любопитно.';

  @override
  String get settingsLegal => 'Правни неща';

  @override
  String get settingsIntegrationPermissions => 'Разрешения за интеграции';

  @override
  String get settingsIntegrationPermissionsSubtitle =>
      'Прегледай и махни запомнените одобрения за интеграции';

  @override
  String settingsVersion(String version) {
    return 'Версия $version';
  }

  @override
  String get settingsVersionEmpty => 'Версия';

  @override
  String get settingsDeveloperModeAlreadyEnabled =>
      'Режимът за разработчици вече е включен';

  @override
  String get settingsDeveloperModeEnabled =>
      'Режимът за разработчици е включен!';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    return 'Още $count докосвания, за да включиш режима за разработчици';
  }

  @override
  String get settingsShareDivine => 'Сподели Divine с приятелите си';

  @override
  String get settingsSwitchAccount => 'Смени акаунта';

  @override
  String get settingsAddAnotherAccount => 'Добави друг акаунт';

  @override
  String get settingsAccountSwitchFailed =>
      'Не можахме да превключим акаунтите. Опитайте отново.';

  @override
  String get settingsUnsavedDraftsTitle => 'Незапазени чернови';

  @override
  String get settingsUploadInProgressTitle => 'Тече качване';

  @override
  String settingsUploadInProgressMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'се качват $count видеа',
      one: 'се качва $count видео',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'видеата остават като чернови',
      one: 'видеото остава като чернова',
    );
    return 'Все още $_temp0. Смяната на профила спира качването — $_temp1 в този профил.';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'и чернови',
      one: 'а чернова',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'те ще се запазят',
      one: 'тя ще се запази',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ги публикуваш или прегледаш',
      one: 'я публикуваш или прегледаш',
    );
    return 'Имаш $count незапазен$_temp0. При смяна на акаунта $_temp1, но може първо да $_temp2.';
  }

  @override
  String get settingsCancel => 'Отказ';

  @override
  String get settingsSwitchAnyway => 'Смени въпреки това';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'Сесията на този акаунт изтече. Ново влизане в него означава да излезеш от този, който използваш сега.';

  @override
  String get settingsAppVersionLabel => 'Версия на приложението';

  @override
  String get settingsAppLanguage => 'Език на приложението';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (език на устройството)';
  }

  @override
  String get settingsAppLanguageTitle => 'Език на приложението';

  @override
  String get settingsAppLanguageDescription =>
      'Избери езика за интерфейса на приложението';

  @override
  String get settingsAppLanguageUseDeviceLanguage =>
      'Използвай езика на устройството';

  @override
  String get settingsGeneralTitle => 'Общи настройки';

  @override
  String get settingsContentSafetyTitle => 'Съдържание и безопасност';

  @override
  String get settingsPrivacySubtitle =>
      'Избери какви данни за ползване споделяш';

  @override
  String get privacySettingsAnalyticsSection => 'Аналитика';

  @override
  String get privacySettingsShareUsage => 'Споделяй данни за ползване';

  @override
  String get privacySettingsShareUsageSubtitle =>
      'Помага ни да видим какво хората наистина ползват. Изключиш ли го, чакащите данни на това устройство се изтриват. Докладите за сривове пак се изпращат, за да можем да поправяме грешки.';

  @override
  String get privacySettingsSaveFailed =>
      'Не успяхме да запазим това. Данните за употреба засега остават изключени.';

  @override
  String get privacySettingsMessagesSection => 'Съобщения';

  @override
  String get privacySettingsTypingIndicators => 'Индикатори за писане';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      'Виждай кога някой ти пише. Когато бъдеща актуализация позволи на Divine да го споделя, и другите ще виждат кога пишеш ти.';

  @override
  String get privacySettingsTypingSaveFailed =>
      'Не успяхме да запазим това. Индикаторите за писане остават както бяха.';

  @override
  String get generalSettingsSectionIntegrations => 'Интеграции';

  @override
  String get generalSettingsSectionViewing => 'Гледане';

  @override
  String get generalSettingsSectionCreating => 'Създаване';

  @override
  String get generalSettingsSectionApp => 'Приложение';

  @override
  String get appearanceSettingsTitle => 'Външен вид';

  @override
  String get appearanceSettingsSubtitle =>
      'Избери как да изглежда Divine на това устройство';

  @override
  String get appearanceSettingsSystem => 'Системна настройка';

  @override
  String get appearanceSettingsLight => 'Светла';

  @override
  String get appearanceSettingsDark => 'Тъмна';

  @override
  String get appearanceSettingsTextSize => 'Размер на текста';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle =>
      'Следва размера на текста, зададен на устройството';

  @override
  String get appearanceSettingsTextSizeSmall => 'Малък';

  @override
  String get appearanceSettingsTextSizeMedium => 'Среден';

  @override
  String get appearanceSettingsTextSizeLarge => 'Голям';

  @override
  String get appearanceSettingsTextSizeExtraLarge => 'Много голям';

  @override
  String get generalSettingsClosedCaptions => 'Субтитри';

  @override
  String get generalSettingsClosedCaptionsSubtitle =>
      'Показвай субтитри, когато видеата ги имат';

  @override
  String get generalSettingsVideoShapeSquareOnly => 'Само квадратни видеа';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'Запази емисиите в класическия квадратен формат';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'лупа',
      one: 'луп',
    );
    return '$compactCount $_temp0 за всички времена';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '$compactCount за всички времена';
  }

  @override
  String get generalSettingsShowTotalLoops => 'Показвай общия брой лупове';

  @override
  String get generalSettingsShowTotalLoopsSubtitle =>
      'Броят лупове във всички видеа на човека, който ги е създал';

  @override
  String get generalSettingsShowVideoLoops => 'Показвай луповете на видеото';

  @override
  String get generalSettingsShowVideoLoopsSubtitle =>
      'Колко пъти се е повторило видеото, което гледаш';

  @override
  String get generalSettingsShowPublishedDate =>
      'Показвай датата на публикуване';

  @override
  String get generalSettingsShowPublishedDateSubtitle =>
      'Кога е публикувано видеото, което гледаш';

  @override
  String get contentPreferencesTitle => 'Предпочитания за съдържание';

  @override
  String get contentPreferencesContentFilters => 'Филтри за съдържание';

  @override
  String get contentPreferencesContentFiltersSubtitle =>
      'Управлявай филтрите за предупреждения';

  @override
  String get contentPreferencesContentLanguage => 'Език на съдържанието';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (език на устройството)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      'Слагай език на видеата си, за да могат хората да филтрират какво гледат.';

  @override
  String get contentPreferencesUseDeviceLanguage =>
      'Използвай езика на устройството (по подразбиране)';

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
      'Позволи моето аудио да се използва отново';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'Когато е включено, други могат да използват аудио от твоите видеа';

  @override
  String get contentPreferencesMusicMode => 'Музикален режим';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      'Изключва шумопотискането, което задушава инструментите. По-добре за музика, по-грубо за глас.';

  @override
  String get contentPreferencesAccountLabels => 'Етикети на акаунта';

  @override
  String get contentPreferencesAccountLabelsEmpty =>
      'Сам избираш етикетите за съдържанието си';

  @override
  String get contentPreferencesAccountContentLabels =>
      'Етикети за съдържанието на акаунта';

  @override
  String get contentPreferencesClearAll => 'Изчисти всичко';

  @override
  String get contentPreferencesSelectAllThatApply =>
      'Избери всичко, което важи за акаунта ти';

  @override
  String get contentPreferencesDoneNoLabels => 'Готово (без етикети)';

  @override
  String contentPreferencesDoneCount(int count) {
    return 'Готово ($count избрани)';
  }

  @override
  String get contentFiltersAdultContent => 'Съдържание за възрастни';

  @override
  String get contentFiltersViolenceGore => 'НАСИЛИЕ И КРЪВ';

  @override
  String get contentFiltersSubstances => 'Вещества';

  @override
  String get contentFiltersOther => 'Друго';

  @override
  String get contentFiltersShow => 'Показвай';

  @override
  String get contentFiltersWarn => 'Предупреждавай';

  @override
  String get contentFiltersFilterOut => 'Филтрирай';

  @override
  String get contentFiltersShowDescription => 'Пуска се както обикновено';

  @override
  String get contentFiltersWarnDescription => 'Първо те пита';

  @override
  String get contentFiltersFilterOutDescription => 'Никога не се показва';

  @override
  String get contentFiltersAgeGateTitle =>
      'Потвърди, че си на 18 или повече години';

  @override
  String get contentFiltersAgeGateBody =>
      'Това отключва филтрите, отбелязани с катинар.';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return 'Отвори „$settingsPage“';
  }

  @override
  String get profileBlockedAccountNotAvailable => 'Този акаунт не е наличен';

  @override
  String get profileInvalidId => 'Невалиден ID на профил';

  @override
  String profileShareSubject(String displayName) {
    return '$displayName в Divine';
  }

  @override
  String get profileShareFailed =>
      'Не успяхме да споделим профила. Опитай пак.';

  @override
  String get profileShowLessForYou =>
      'По-малко клипове от този профил в „За теб“';

  @override
  String get profileRestoreForYou => 'Възстановяване на този профил в „За теб“';

  @override
  String get profileCopyPublicKey => 'Копирай публичния ключ (npub)';

  @override
  String get profileGetEmbedCode => 'Вземи код за вграждане';

  @override
  String get profilePublicKeyCopied => 'Публичният ключ е копиран';

  @override
  String get profileEmbedCodeCopied =>
      'Кодът за вграждане е копиран в клипборда';

  @override
  String get profileMoreTooltip => 'Още';

  @override
  String get profileMoreSemanticLabel => 'Още опции';

  @override
  String get profileAvatarLightboxBarrierLabel => 'Затваряне на аватара';

  @override
  String get profileAvatarLightboxCloseSemanticLabel => 'Затвори аватара';

  @override
  String get profileFollowingLabel => 'Следваш';

  @override
  String get profileFollowLabel => 'Следвай';

  @override
  String get profileBlockedLabel => 'Блокиран';

  @override
  String get profileFollowersLabel => 'Последователи';

  @override
  String get profileFollowingStatLabel => 'Следва';

  @override
  String get profileVideosLabel => 'Видеа';

  @override
  String get profileCollabsLabel => 'Съвместни';

  @override
  String get profileLikedLabel => 'Харесани';

  @override
  String get profileRepostsLabel => 'Репостове';

  @override
  String get profileListsLabel => 'Списъци';

  @override
  String get profileCommentsLabel => 'Коментари';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count покани за сътрудници още чакат да бъдат изпратени',
      one: '1 покана за сътрудник още чака да бъде изпратена',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      'Задържахме поканата на опашката. Опитай пак оттук.';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return 'За „$title“. Опитай пак оттук.';
  }

  @override
  String get profileCollaboratorInviteRetryAction => 'Опитай пак';

  @override
  String get profileCollaboratorInviteRetryingAction => 'Опитване';

  @override
  String get profileSaveFailedTitle =>
      'Промените в профила ти не бяха изпратени';

  @override
  String get profileSaveFailedDetail =>
      'Запазихме ги. Опитай пак, за да ги изпратиш сега.';

  @override
  String get profileSaveRetryAction => 'Опитай пак';

  @override
  String get profileSaveRetryingAction => 'Опитване';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays не отговориха, така че не можем да проверим за по-нови промени в профила ти. Опитай пак или премахни тези релета.',
      one:
          '$relays не отговори, така че не можем да проверим за по-нови промени в профила ти. Опитай пак или премахни това реле.',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'Релето на Divine не отговори, така че не можем да проверим за по-нови промени в профила ти. Опитай пак след малко.';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      'Повторното изпращане на покани за сътрудници не е налично в момента.';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count покани за сътрудници още чакат да бъдат изпратени.',
      one: '1 покана за сътрудник още чака да бъде изпратена.',
      zero: 'Поканите за сътрудници са изпратени.',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count сътрудници не могат да получават покани.',
      one: '1 сътрудник не може да получава покани.',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    return '$count потребители';
  }

  @override
  String profileBlockTitle(String displayName) {
    return 'Да блокираме $displayName?';
  }

  @override
  String get profileBlockExplanation => 'Когато блокираш потребител:';

  @override
  String get profileBlockBulletHidePosts =>
      'Публикациите им няма да се показват в емисиите ти.';

  @override
  String get profileBlockBulletCantView =>
      'Няма да могат да виждат профила ти, да те следват или да виждат публикациите ти.';

  @override
  String get profileBlockBulletNoNotify =>
      'Те няма да бъдат уведомени за тази промяна.';

  @override
  String get profileBlockBulletYouCanView =>
      'Все още ще можеш да видиш профила им.';

  @override
  String profileBlockConfirmButton(String displayName) {
    return 'Блокирай $displayName';
  }

  @override
  String get profileCancelButton => 'Отказ';

  @override
  String get profileLearnMore => 'Научи повече';

  @override
  String profileUnblockTitle(String displayName) {
    return 'Да отблокираме $displayName?';
  }

  @override
  String get profileUnblockExplanation => 'Когато отблокираш този потребител:';

  @override
  String get profileUnblockBulletShowPosts =>
      'Публикациите им пак ще се показват в емисиите ти.';

  @override
  String get profileUnblockBulletCanView =>
      'Ще могат да виждат профила ти, да те следват и да виждат публикациите ти.';

  @override
  String get profileUnblockBulletNoNotify =>
      'Те няма да бъдат уведомени за тази промяна.';

  @override
  String get profileLearnMoreAt => 'Научи повече на';

  @override
  String get profileUnblockButton => 'Разблокирай';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return 'Спри да следваш $displayName';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return 'Блокирай $displayName';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return 'Отблокирай $displayName';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return 'Докладвай $displayName';
  }

  @override
  String get profileCardAwardBadge => 'Раздай знак';

  @override
  String get profileCardUnwatched => 'Видеоклипове, които още не си гледал';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return 'Раздай знак на $displayName';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return 'Добави $displayName към списък';
  }

  @override
  String get profileNoCollabsTitle => 'Още няма колаборации';

  @override
  String get profileCollabsOwnEmpty =>
      'Видеата, в които участваш, ще се появят тук.';

  @override
  String get profileCollabsOtherEmpty =>
      'Видеата, в които участват, ще се появят тук.';

  @override
  String get profileErrorLoadingCollabs =>
      'Грешка при зареждане на видеата със сътрудничества';

  @override
  String get profileNoSavedVideosTitle => 'Още нищо не е запазено';

  @override
  String get profileSavedOwnEmpty =>
      'Запази видеа от менюто за споделяне и ще се появят тук.';

  @override
  String get profileErrorLoadingSaved =>
      'Грешка при зареждане на запазените видеа';

  @override
  String get profileSavedPrivateItemsLocked =>
      'Не успяхме да отключим личните ти отметки, затова някои може да липсват. Дръпни надолу, за да опиташ пак.';

  @override
  String get profileNoCommentsOwnTitle => 'Още няма коментари';

  @override
  String get profileNoCommentsOtherTitle => 'Още няма коментари';

  @override
  String get profileCommentsOwnEmpty =>
      'Твоите коментари и отговори ще се появят тук.';

  @override
  String get profileCommentsOtherEmpty =>
      'Техните коментари и отговори ще се показват тук.';

  @override
  String get profileErrorLoadingComments => 'Грешка при зареждане на коментари';

  @override
  String get profileVideoRepliesSection => 'Видео отговори';

  @override
  String get profileCommentsSection => 'Коментари';

  @override
  String get profileEditLabel => 'Редактиране';

  @override
  String get profileLibraryLabel => 'Библиотека';

  @override
  String get profileNoLikedVideosTitle => 'Още няма харесвания';

  @override
  String get profileLikedOwnEmpty =>
      'Когато нещо ти хване окото, натисни сърцето. Харесванията ти ще се появят тук.';

  @override
  String get profileLikedOtherEmpty =>
      'Още нищо не им е хванало окото. Дай му време.';

  @override
  String get profileErrorLoadingLiked =>
      'Грешка при зареждане на харесаните видеа';

  @override
  String get profileNoRepostsTitle => 'Още няма репостове';

  @override
  String get profileRepostsOwnEmpty =>
      'Видя нещо, което си струва да споделиш? Публикувай го пак и ще се появи тук.';

  @override
  String get profileRepostsOtherEmpty =>
      'Още не са препубликували нищо. Когато го направят, ще се появи тук.';

  @override
  String get profileErrorLoadingReposts =>
      'Грешка при зареждане на репостнатите видеа';

  @override
  String get profileNoVideosTitle => 'Още няма видеа';

  @override
  String get profileVideoSearchLabel => 'Търсене на видеа';

  @override
  String get profileVideoSearchOwnTitle => 'Търсене в твоите видеа';

  @override
  String profileVideoSearchTitle(String name) {
    return 'Търсене във видеата на $name';
  }

  @override
  String get profileVideoSearchSubtitle =>
      'Намери всяко видео по заглавие, описание или хаштагове.';

  @override
  String get profileNoVideosOwnSubtitle =>
      'Сцената е твоя. Започни да публикуваш и видеата ти ще живеят тук.';

  @override
  String get profileNoVideosOtherSubtitle =>
      'Светът чака. Последвай ги, за да не изпуснеш нищо.';

  @override
  String profileVideoThumbnailLabel(int number) {
    return 'Миниатюра на видео $number';
  }

  @override
  String get profileVideoPinnedValue => 'Закачено';

  @override
  String get profilePinSuccess => 'Закачено най-отгоре в профила ти.';

  @override
  String get profileUnpinSuccess =>
      'Откачено. Върна се на обичайното си място.';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Можеш да закачиш до $count видеа. Откачи едно, за да освободиш място.',
      one: 'Можеш да закачиш $count видео. Откачи го, за да освободиш място.',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      'Не успяхме да се свържем с мрежата. Провери връзката си и опитай пак.';

  @override
  String get profilePinFailed => 'Видеото не можа да се закачи. Опитай пак.';

  @override
  String get profileUnpinFailed => 'Видеото не можа да се откачи. Опитай пак.';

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
  String get profileShowMore => 'Покажи повече';

  @override
  String get profileShowLess => 'Покажи по-малко';

  @override
  String get dmMessageDisplayLimitReached =>
      'Останалата част от съобщението не се показва.';

  @override
  String get profileCompleteYourProfile => 'Довърши профила си';

  @override
  String get profileCompleteSubtitle =>
      'Добави име, био и снимка, за да започнеш';

  @override
  String get profilePleaseTryAgain => 'Опитай пак';

  @override
  String get profileSecureYourAccount => 'Защити акаунта си';

  @override
  String get profileSecureSubtitle =>
      'Добави имейл и парола, за да възстановиш акаунта си на всяко устройство';

  @override
  String get profileRetryButton => 'Опитай пак';

  @override
  String get profileSessionExpired => 'Сесията изтече';

  @override
  String get profileSignInToRestore =>
      'Влез отново, за да си върнеш пълния достъп';

  @override
  String get profileSignInButton => 'Вход';

  @override
  String get profileMaybeLaterLabel => 'Може би по-късно';

  @override
  String get profileSecurePrimaryButton => 'Добави имейл и парола';

  @override
  String get profileCompletePrimaryButton => 'Обнови профила си';

  @override
  String get profileLoopsLabel => 'Лупове';

  @override
  String get profileLikesLabel => 'Харесвания';

  @override
  String get profileMyLibraryLabel => 'Моята библиотека';

  @override
  String get profileMessageLabel => 'Съобщение';

  @override
  String get profileShareLabel => 'Сподели профила';

  @override
  String get profileDeletedAccountName => 'Изтрит акаунт';

  @override
  String get inboxActionReportVanishedAccount => 'Докладвай този акаунт';

  @override
  String get inboxActionBlockVanishedAccount => 'Блокирай този акаунт';

  @override
  String get inboxActionUnblockVanishedAccount => 'Отблокирай този акаунт';

  @override
  String get inboxBlockedVanishedAccount => 'Този акаунт е блокиран';

  @override
  String get inboxUnblockedVanishedAccount => 'Този акаунт е отблокиран';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'Това премахва разговора от входящата ти кутия. Ако ти пише отново, започва нов разговор.';

  @override
  String get inboxConversationDeletedAccountSubtitle => 'Този акаунт е изтрит';

  @override
  String get profileUserFallback => 'Потребител';

  @override
  String get profileLinkCopied => 'Връзката към профила е копирана';

  @override
  String get profileSetupEditProfileTitle => 'Редактиране на профил';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'Настрой профила си, преди да добавиш NIP-05 адрес.';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'Създай профил';

  @override
  String get profileSetupBackLabel => 'Назад';

  @override
  String get profileSetupAboutNostr => 'Относно Nostr';

  @override
  String get profileSetupProfilePublished => 'Профилът е публикуван успешно!';

  @override
  String get profileSetupUnsavedChangesTitle => 'Да запазим ли промените?';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      'Запази промените си, преди да излезеш, или ги отхвърли и продължи.';

  @override
  String get profileSetupUnsavedChangesSaveButton => 'Запази промените';

  @override
  String get profileSetupUnsavedChangesDiscardButton => 'Отхвърли промените';

  @override
  String get profileSetupUnsavedChangesKeepButton => 'Продължи редакцията';

  @override
  String get profileSetupCreateNewProfile => 'Създаване на нов профил?';

  @override
  String get profileSetupNoExistingProfile =>
      'Не намерихме съществуващ профил на релетата ти. Ако продължиш, ще създадем нов профил.';

  @override
  String get profileSetupPublishButton => 'Публикувай';

  @override
  String get profileSetupUsernameTaken =>
      'Това потребителско име току-що беше заето. Избери друго.';

  @override
  String get profileSetupClaimFailed =>
      'Не успяхме да запазим потребителското име. Опитай пак.';

  @override
  String get profileSetupPublishFailed =>
      'Профилът не се публикува. Опитай пак.';

  @override
  String get profileSetupNoRelaysConnected =>
      'Не успяхме да се свържем с мрежата. Провери връзката си и опитай пак.';

  @override
  String get profileSetupDisplayNameLabel => 'Име за показване';

  @override
  String get profileSetupDisplayNameRequired => 'Въведи име за показване';

  @override
  String get profileSetupBioLabel => 'Био (по избор)';

  @override
  String get profileSetupWebsiteLabel => 'Уебсайт (по избор)';

  @override
  String get profileSetupPublicKeyLabel => 'Публичен ключ (npub)';

  @override
  String get profileSetupUsernameLabel => 'Потребителско име (по избор)';

  @override
  String get profileSetupUsernameHelper =>
      'Използвай само латински букви (a-z), цифри и тирета: това става твоят уеб адрес, tvoetoime.divine.video. Интервали и символи може да има в „Име за показване“.';

  @override
  String get profileSetupSaveButton => 'Запази';

  @override
  String get profileSetupSavingButton => 'Запазва се...';

  @override
  String get profileSetupImageUrlTitle => 'Добави URL адрес на изображението';

  @override
  String get profileSetupImageSelectionFailed =>
      'Не успяхме да изберем изображение. Постави URL на изображение по-долу.';

  @override
  String get profileSetupImagesTypeGroup => 'снимки';

  @override
  String get cameraPickErrorPermissionDenied =>
      'Достъпът до камерата е изключен. Включи го от Настройки, за да снимаш.';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'Достъпът до камерата не е разрешен на това устройство.';

  @override
  String get cameraPickErrorBusy =>
      'Селекторът вече е отворен. Затвори го и опитай пак.';

  @override
  String get cameraPickErrorGeneric =>
      'Камерата не можа да се отвори. Опитай пак.';

  @override
  String get profileSetupGotItButton => 'Разбрах';

  @override
  String get profileSetupUploadFailedGeneric =>
      'Качването на изображението се провали. Опитай отново след малко.';

  @override
  String get profileSetupUploadNetworkError =>
      'Мрежова грешка: провери интернет връзката си и опитай пак.';

  @override
  String get profileSetupUploadAuthError =>
      'Грешка при удостоверяване: излез и влез отново.';

  @override
  String get profileSetupUploadFileTooLarge =>
      'Файлът е твърде голям. Избери по-малко изображение (макс. 10 MB).';

  @override
  String get profileSetupUploadServerError =>
      'Качването на изображението се провали. Сървърите ни временно не са достъпни. Опитай пак след малко.';

  @override
  String get profileSetupBannerClearButton => 'Изчисти банера';

  @override
  String get profileSetupBannerChangeColor => 'Цвят на банера';

  @override
  String get profileSetupChangeBannerTitle => 'Смяна на банера';

  @override
  String get profileSetupBannerColorPickerTitle => 'Промяна на цвета на банера';

  @override
  String get profileSetupBannerColorCustom => 'Персонализиран';

  @override
  String get profileSetupBannerColorNone => 'Без цвят';

  @override
  String get profileSetupBannerColorLime => 'Лайм';

  @override
  String get profileSetupBannerColorYellow => 'Жълто';

  @override
  String get profileSetupBannerColorViolet => 'Виолетово';

  @override
  String get profileSetupBannerColorPink => 'Розово';

  @override
  String get profileSetupBannerColorOrange => 'Оранжево';

  @override
  String get profileSetupBannerColorPurple => 'Лилаво';

  @override
  String get profileSetupAvatarClearButton => 'Премахване на снимката';

  @override
  String get profileSetupImageTakePhoto => 'Направете снимка';

  @override
  String get profileSetupImageUploadFromCameraRoll => 'Качване от библиотеката';

  @override
  String get profileSetupImagePasteLink => 'Поставете връзка към изображение';

  @override
  String get profileSetupEditAvatarLabel => 'Редактиране на профилната снимка';

  @override
  String get profileSetupEditBannerLabel => 'Редактиране на банера';

  @override
  String get profileSetupUsernameChecking => 'Проверява се наличността...';

  @override
  String get profileSetupUsernameAvailable => 'Потребителското име е свободно!';

  @override
  String get profileSetupUsernameTakenIndicator =>
      'Потребителското име вече е заето';

  @override
  String get profileSetupUsernameReserved => 'Потребителското име е запазено';

  @override
  String get profileSetupContactSupport => 'Свържи се с поддръжката';

  @override
  String get profileSetupCheckAgain => 'Провери пак';

  @override
  String get profileSetupUsernameBurned =>
      'Това потребителско име вече не е достъпно';

  @override
  String get profileSetupUsernameInvalidFormat =>
      'Разрешени са само латински букви (a-z), цифри и тирета';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'Потребителското име не може да започва или завършва с тире';

  @override
  String get profileSetupUsernameInvalidLength =>
      'Потребителското име трябва да е 3-63 знака';

  @override
  String get profileSetupUsernameNetworkError =>
      'Не можем да проверим дали е свободно. Опитай пак.';

  @override
  String get profileSetupUsernameInvalidFormatGeneric =>
      'Невалиден формат на потребителското име';

  @override
  String get profileSetupUsernameCheckFailed =>
      'Неуспешна проверка за наличност';

  @override
  String get profileSetupUsernameReservedTitle =>
      'Потребителското име е запазено';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return 'Името $username е запазено. Кажи ни защо трябва да е твое.';
  }

  @override
  String get profileSetupUsernameReservedHint =>
      'Напр. Това е името на моята марка, сценично име и т.н.';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      'Вече си се свързал с поддръжката? Натисни „Провери пак“, за да видиш дали е освободено за теб.';

  @override
  String get profileSetupSupportRequestSent =>
      'Заявката за поддръжка е изпратена! Ще се свържем с вас скоро.';

  @override
  String get profileSetupCouldntOpenEmail =>
      'Не можем да отворим имейл. Изпрати до: names@divine.video';

  @override
  String get profileSetupSendRequest => 'Изпрати заявка';

  @override
  String get profileSetupUseOwnNip05 => 'Използвай свой NIP-05 адрес';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'Име като ti@tvoyatdomain.com, което сочи към твоя Nostr акаунт. Нямаш собствен домейн? Пропусни това: потребителското ти име в divine.video вече върши работа.';

  @override
  String get profileSetupNip05AddressLabel => 'NIP-05 Адрес';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'Невалиден NIP-05 формат (напр. name@domain.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'За divine.video използвай полето за потребителско име по-горе';

  @override
  String get nostrSettingsNip05Address => 'NIP-05 адрес';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'Използвай потребителското си име в divine.video или насочи хендъла си към NIP-05 адрес в домейн, който контролираш.';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'Запази NIP-05';

  @override
  String get nostrSettingsNip05Saved => 'NIP-05 е запазен';

  @override
  String get nostrSettingsNip05SaveFailed =>
      'NIP-05 не можа да се запази. Опитай пак.';

  @override
  String get profileSetupNip05ConfirmTitle => 'Да използваш собствен NIP-05?';

  @override
  String get profileSetupNip05ConfirmBody =>
      'NIP-05 свързва име като ти@твоятдомейн.com с твоята Nostr самоличност. Трябва да контролираш домейна и да качиш файл за проверка на правилния път. Ако нещо е сгрешено, хората няма да те намират и потвърденият ти хендъл изчезва. Продължи само ако вече си го настроил.';

  @override
  String get profileSetupNip05ConfirmContinue => 'Продължи';

  @override
  String get profileSetupNip05ConfirmCancel => 'Отказ';

  @override
  String get profileSetupProfilePicturePreview =>
      'Визуализация на профилна снимка';

  @override
  String get nostrInfoIntroBuiltOn => 'Divine е изграден върху Nostr,';

  @override
  String get nostrInfoIntroDescription =>
      ' отворен протокол, устойчив на цензура, който позволява на хората да общуват онлайн, без да зависят от една компания или платформа. ';

  @override
  String get nostrInfoIntroIdentity =>
      'Когато се регистрираш в Divine, получаваш нова Nostr самоличност.';

  @override
  String get nostrInfoOwnership =>
      'Nostr ти позволява да притежаваш съдържанието, самоличността и социалната си мрежа, които можеш да използваш в много приложения. Повече избор, по-малко заключване, по-здрав социален интернет.';

  @override
  String get nostrInfoLingo => 'Nostr речник:';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      ' Твоят публичен Nostr адрес. Безопасно е да го споделяш и помага на други да те намират, следват или да ти пишат в Nostr приложения.';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      ' Твоят частен ключ и доказателство за собственост. Дава пълен контрол върху Nostr самоличността ти, така че ';

  @override
  String get nostrInfoNsecWarning => 'Пази го в тайна!';

  @override
  String get nostrInfoUsernameLabel =>
      'Nostr потребителско име (NIP-05 адрес):';

  @override
  String get nostrInfoUsernameDescription =>
      'Човешко име (като @name.divine.video), което сочи към твоя npub. Така Nostr самоличността ти се разпознава и потвърждава по-лесно, почти като имейл адрес.';

  @override
  String get nostrInfoLearnMoreAt => 'Научи повече на';

  @override
  String get nostrInfoGotIt => 'Ясно!';

  @override
  String get videoGridRefreshLabel => 'Търсим още видеа';

  @override
  String get videoGridOptionsTitle => 'Опции за видеото';

  @override
  String get videoGridEditVideo => 'Редактирай видеото';

  @override
  String get videoGridPinVideo => 'Закачи видеото';

  @override
  String get videoGridUnpinVideo => 'Откачи видеото';

  @override
  String get videoGridDeleteVideo => 'Изтрий видеото';

  @override
  String get videoGridDeletingContent => 'Трием съдържанието...';

  @override
  String get exploreTabFeatured => 'Избрани';

  @override
  String get exploreTabClassics => 'Класики';

  @override
  String get exploreTabLatest => 'Последни';

  @override
  String get exploreTabNew => 'Нови';

  @override
  String get exploreTabNewDiviners => 'Нови Diviners';

  @override
  String get exploreTabPopular => 'Популярни';

  @override
  String get exploreTabCategories => 'Категории';

  @override
  String get exploreTabForYou => 'За теб';

  @override
  String get exploreTabLists => 'Списъци';

  @override
  String get exploreTabIntegratedApps => 'Интегрирани приложения';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return 'Спонсорирано от $sponsor';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name, спонсорирано';
  }

  @override
  String get featuredTabEmpty => 'Тук още няма нищо. Върни се скоро.';

  @override
  String get featuredTabLoadFailed => 'Тази колекция не можа да се зареди.';

  @override
  String get featuredTabRetry => 'Опитай пак';

  @override
  String get exploreNoVideosAvailable => 'Няма налични видеа';

  @override
  String get exploreErrorLoadingLists =>
      'Грешка при зареждане на списъците. Опитай пак.';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count нови видеа',
      one: '1 ново видео',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => 'Възпроизвеждане на видео';

  @override
  String get videoPlayerMute => 'Заглушаване на видеото';

  @override
  String get videoPlayerUnmute => 'Включване на звука на видеото';

  @override
  String get videoPlayerTapHint =>
      'Докоснете за пускане или пауза. Докоснете два пъти, за да харесате.';

  @override
  String get videoSettingsMenuOpen => 'Отвори настройките за възпроизвеждане';

  @override
  String get videoSettingsMenuClose => 'Затвори настройките за възпроизвеждане';

  @override
  String get videoSettingsCaptionsEnable => 'Включи субтитрите';

  @override
  String get videoSettingsCaptionsDisable => 'Изключи субтитрите';

  @override
  String get videoSettingsAutoAdvanceOn =>
      'Автоматичното продължаване е включено';

  @override
  String get videoSettingsAutoAdvanceOff =>
      'Автоматичното продължаване е изключено';

  @override
  String get videoSettingsCaptionsOn => 'Субтитрите са включени';

  @override
  String get videoSettingsCaptionsOff => 'Субтитрите са изключени';

  @override
  String get videoSettingsReactionsOn => 'Реакциите са включени';

  @override
  String get videoSettingsReactionsOff => 'Реакциите са изключени';

  @override
  String get videoSettingsReactionsEnable => 'Показване на реакциите';

  @override
  String get videoSettingsReactionsDisable => 'Скриване на реакциите';

  @override
  String get feedReactionDismiss => 'Скриване на реакцията';

  @override
  String get feedReactionOpenComment => 'Отвори в коментарите';

  @override
  String get contentWarningLabel => 'Предупреждение за съдържание';

  @override
  String get contentWarningNudity => 'Голота';

  @override
  String get contentWarningSexualContent => 'Сексуално съдържание';

  @override
  String get contentWarningPornography => 'Порнография';

  @override
  String get contentWarningGraphicMedia => 'Графични медии';

  @override
  String get contentWarningViolence => 'Насилие';

  @override
  String get contentWarningSelfHarm => 'Самонараняване';

  @override
  String get contentWarningDrugUse => 'Употреба на наркотици';

  @override
  String get contentWarningAlcohol => 'Алкохол';

  @override
  String get contentWarningTobacco => 'Тютюн';

  @override
  String get contentWarningGambling => 'Хазарт';

  @override
  String get contentWarningProfanity => 'Ругатни';

  @override
  String get contentWarningFlashingLights => 'Мигащи светлини';

  @override
  String get contentWarningAiGenerated => 'AI-генерирано';

  @override
  String get contentWarningSpoiler => 'Спойлер';

  @override
  String get contentWarningSensitiveContent => 'Чувствително съдържание';

  @override
  String get contentWarningDescNudity => 'Съдържа голота или частична голота';

  @override
  String get contentWarningDescSexual => 'Съдържа сексуално съдържание';

  @override
  String get contentWarningDescPorn =>
      'Съдържа изрично порнографско съдържание';

  @override
  String get contentWarningDescGraphicMedia =>
      'Съдържа графични или смущаващи изображения';

  @override
  String get contentWarningDescViolence => 'Съдържа съдържание с насилие';

  @override
  String get contentWarningDescSelfHarm =>
      'Съдържа препратки към самонараняване';

  @override
  String get contentWarningDescDrugs =>
      'Съдържа съдържание, свързано с наркотици';

  @override
  String get contentWarningDescAlcohol =>
      'Съдържа съдържание, свързано с алкохол';

  @override
  String get contentWarningDescTobacco =>
      'Съдържа съдържание, свързано с тютюна';

  @override
  String get contentWarningDescGambling =>
      'Съдържа съдържание, свързано с хазарта';

  @override
  String get contentWarningDescProfanity => 'Съдържа силен език';

  @override
  String get contentWarningDescFlashingLights =>
      'Съдържа мигащи светлини (предупреждение за фоточувствителност)';

  @override
  String get contentWarningDescAiGenerated => 'Това съдържание е AI-генерирано';

  @override
  String get contentWarningDescSpoiler => 'Съдържа спойлери';

  @override
  String get contentWarningDescContentWarning =>
      'Създателят означи това като чувствително';

  @override
  String get contentWarningDescDefault => 'Създателят маркира това съдържание';

  @override
  String get contentWarningDetailsTitle => 'Предупреждения за съдържание';

  @override
  String get contentWarningDetailsSubtitle =>
      'Създателят е приложил тези етикети:';

  @override
  String get contentWarningManageFilters =>
      'Управление на филтри за съдържание';

  @override
  String get contentWarningViewAnyway => 'Виж все пак';

  @override
  String get contentWarningReportContentTooltip => 'Докладвай съдържанието';

  @override
  String get contentWarningBlockUserTooltip => 'Блокирай потребителя';

  @override
  String get contentWarningBlockedTitle => 'Съдържанието е блокирано';

  @override
  String get contentWarningBlockedPolicy =>
      'Това съдържание е блокирано заради нарушение на правилата.';

  @override
  String get contentWarningNoticeTitle => 'Известие за съдържание';

  @override
  String get contentWarningPotentiallyHarmfulTitle =>
      'Потенциално вредно съдържание';

  @override
  String get contentWarningView => 'Виж';

  @override
  String get contentWarningReportAction => 'Докладвай';

  @override
  String get contentWarningHideAllLikeThis => 'Скрий всичко подобно';

  @override
  String get contentWarningNoFilterYet =>
      'Още няма запазен филтър за това предупреждение.';

  @override
  String get contentWarningHiddenConfirmation =>
      'Отсега нататък ще скриваме публикации като тази.';

  @override
  String get communitySuggestTitle => 'Помогни да класираме това';

  @override
  String get communitySuggestSubtitle =>
      'Липсва предупреждение за съдържание? Предложението ти е публично, подписано и не може да бъде отменено.';

  @override
  String get communitySuggestSubmit => 'Предложи';

  @override
  String get communitySuggestSuccess =>
      'Благодарим. Предложението ти е изпратено.';

  @override
  String get communitySuggestFailure =>
      'Предложението ти не можа да бъде изпратено. Опитай пак.';

  @override
  String get communitySuggestAlready => 'Вече предложи това';

  @override
  String get videoErrorNotFound => 'Видеото не е намерено';

  @override
  String get videoErrorPlayback => 'Грешка при възпроизвеждане';

  @override
  String get videoErrorAgeRestricted => 'Съдържание с възрастово ограничение';

  @override
  String get videoErrorUnavailable => 'Видеото е недостъпно';

  @override
  String get videoErrorUnavailableBody => 'Това видео не е налично в момента.';

  @override
  String get videoErrorRetry => 'Опитай пак';

  @override
  String get videoErrorContentRestricted => 'Ограничено съдържание';

  @override
  String get videoErrorContentRestrictedBody =>
      'Това видео беше премахнато заради нарушение на правилата ни за съдържание.';

  @override
  String get videoErrorVerifyAgeBody =>
      'Потвърди възрастта си, за да гледаш това видео.';

  @override
  String get videoErrorSkip => 'Пропусни';

  @override
  String get videoErrorVerifyAgeButton => 'Потвърди възрастта';

  @override
  String get videoErrorVerifyAgeFailed =>
      'Възрастта ти не можа да бъде потвърдена. Опитай пак.';

  @override
  String get videoErrorPlaybackStartFailed =>
      'Не успяхме да стартираме този видеоклип. Опитай пак.';

  @override
  String get videoErrorAdultContentLocked =>
      'Този видеоклип е достъпен само за възрастни.';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      'Потвърждаването изтече. Провери връзката си или опитай пак след малко.';

  @override
  String get videoErrorAdultContentHiddenTitle =>
      'Съдържанието за възрастни е изключено';

  @override
  String get videoErrorAdultContentHiddenBody =>
      'Включи го от филтрите за съдържание, за да гледаш това видео.';

  @override
  String get videoErrorAdultContentHiddenAction =>
      'Отвори филтрите за съдържание';

  @override
  String get videoDetailLoadError => 'Неуспешно зареждане на видеото';

  @override
  String get videoDetailLoadErrorBody => 'Нещо се обърка по пътя. Опитай пак.';

  @override
  String get videoDetailNotFoundBody =>
      'Може да е изтрито, да е извън обсега ни или да е скрито от твоите настройки.';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'Локалните ти данни се повредиха';

  @override
  String get databaseCorruptionBody =>
      'Затвори Divine и го отвори пак — ще го поправим автоматично. Ще запазим каквото можем от черновите и клиповете ти, останалото се презарежда.';

  @override
  String get databaseCorruptionCloseButton => 'Затвори Divine';

  @override
  String get videoDetailContextTitle => 'Споделено видео';

  @override
  String get videoDetailCloseSemanticLabel => 'Затворете видеоплейъра';

  @override
  String get videoFollowButtonFollow => 'Следвай';

  @override
  String get audioAttributionOriginalSound => 'Оригинален звук';

  @override
  String get audioAttributionUnavailableSound => 'Звукът е недостъпен';

  @override
  String videoCollaboratorWithOne(String name) {
    return 'С @$name';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return 'С @$name +$count';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count сътрудници',
      one: '1 сътрудник',
    );
    return '$_temp0. Докосни, за да видиш профила.';
  }

  @override
  String get videoCollaboratorPendingDecoration => 'Чакащо';

  @override
  String get videoCollaboratorPendingSemanticLabel => 'Чакащ съавтор';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pending чакащи)';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name. Докосни, за да видиш профила.';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag. Докосни, за да видиш видеа с този хаштаг.';
  }

  @override
  String get listAttributionFallback => 'Списък';

  @override
  String get shareVideoLabel => 'Сподели видео';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return 'Не успяхме да изпратим на $recipientName';
  }

  @override
  String get shareFailedToSend => 'Не успяхме да изпратим видеото';

  @override
  String get shareAddedToBookmarks => 'Добавен към отметките';

  @override
  String get shareRemovedFromBookmarks => 'Премахнато от отметките';

  @override
  String get shareFailedToAddBookmark => 'Не успяхме да добавим отметка';

  @override
  String get shareFailedToRemoveBookmark => 'Не успяхме да премахнем отметката';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      'Не успяхме да отключим личните ти отметки, затова нищо не се промени. Опитай пак след малко.';

  @override
  String get shareActionFailed => 'Действието не мина';

  @override
  String get shareWithTitle => 'Сподели с';

  @override
  String get shareFindPeople => 'Намери хора';

  @override
  String get shareFindPeopleMultiline => 'Намери\nхора';

  @override
  String get shareDeliveryFailed => 'Все още не е изпратено';

  @override
  String shareDeliveryHeld(String name) {
    return 'Ще се изпрати, когато $name е на линия';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => 'Изпратено';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return 'Избран е $name';
  }

  @override
  String shareRecipientSendTo(String name) {
    return 'Изпращане до $name';
  }

  @override
  String get shareRecipientGestureHint =>
      'Докосни, за да изпратиш. Задръж, за да добавиш съобщение.';

  @override
  String get shareMessageHint => 'Добави съобщение (по избор)...';

  @override
  String get videoActionUnlike => 'Премахни харесването';

  @override
  String get videoActionLike => 'Харесай видеото';

  @override
  String get videoActionAutoLabel => 'Компилация';

  @override
  String get videoActionLikeLabel => 'Харесай';

  @override
  String get videoActionRepostLabel => 'Сподели пак';

  @override
  String get videoActionShareLabel => 'Сподели';

  @override
  String get videoActionReportLabel => 'Сигнал';

  @override
  String get videoActionReport => 'Подай сигнал за видеото';

  @override
  String get videoActionSave => 'Запази видеото';

  @override
  String get videoActionEdit => 'Редактирай видеото';

  @override
  String get videoActionAboutLabel => 'Инфо';

  @override
  String get videoActionEnableAutoAdvance =>
      'Включи автоматичното продължаване';

  @override
  String get videoActionDisableAutoAdvance =>
      'Изключи автоматичното продължаване';

  @override
  String get videoActionRemoveRepost => 'Премахни репоста';

  @override
  String get videoActionRepost => 'Сподели видеото пак';

  @override
  String get videoActionViewComments => 'Виж коментарите';

  @override
  String get videoActionMoreOptions => 'Още опции';

  @override
  String get videoEngagementLikersTitle => 'Харесано от';

  @override
  String get videoEngagementRepostersTitle => 'Споделено от';

  @override
  String get videoEngagementLikersEmpty => 'Още няма харесвания';

  @override
  String get videoEngagementRepostersEmpty => 'Още няма споделяния';

  @override
  String get videoEngagementLoadFailed => 'Списъкът не можа да се зареди';

  @override
  String get videoEngagementListIncomplete => 'Не всички успяха да се заредят';

  @override
  String get videoOverlayOpenMetadataFromTitle =>
      'Отвори подробностите за видеото';

  @override
  String get videoOverlayOpenMetadataFromDescription =>
      'Отвори подробностите за видеото';

  @override
  String get videoOverlayCommentBarHint => 'Добави коментар...';

  @override
  String get videoOverlayCommentBarSemanticLabel => 'Добави коментар';

  @override
  String get videoOverlayCommentBarSendLabel => 'Изпрати коментар';

  @override
  String get videoOverlayCommentPostedSnackbar => 'Коментарът е публикуван';

  @override
  String get videoOverlayCommentPostFailedSnackbar =>
      'Коментарът не можа да се публикува';

  @override
  String videoFeedLoopCountLine(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'лупа',
      one: 'луп',
    );
    return '$compactCount $_temp0';
  }

  @override
  String get metadataBadgeNotDivine => 'Не е от Divine';

  @override
  String get metadataBadgeHumanMade => 'Направено от човек';

  @override
  String get metadataSoundsLabel => 'Звуци';

  @override
  String get metadataLinksLabel => 'Линкове';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'Стикер с линк, отваря $url';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'Стикер с плейлист, отваря $title';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'Стикер с предизвикателство, отваря $title';
  }

  @override
  String get videoStickerMentionSemanticLabel =>
      'Стикер със споменаване, отваря профила';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'Стикер с хаштаг, отваря #$hashtag';
  }

  @override
  String get videoStickerSoundSemanticLabel => 'Стикер със звук, отваря звука';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return 'Стикер с място, отваря $place в карта';
  }

  @override
  String get videoStickerCountdownSemanticLabel =>
      'Стикер с обратно броене, задава напомняне';

  @override
  String get videoStickerReplySemanticLabel =>
      'Стикер с отговор, отваря това, на което отговаря видеото';

  @override
  String get videoStickerCrewSemanticLabel =>
      'Стикер с компания, показва кой е във видеото';

  @override
  String get videoStickerCrewSheetTitle => 'Във видеото';

  @override
  String get videoStickerCrewSheetEmpty => 'Тук няма кого да покажем.';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дни',
      one: '$count ден',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet =>
      'Напомнянето е зададено. Ще ти пишем, когато стане време.';

  @override
  String get videoStickerCountdownReminderRemoved =>
      'Напомнянето е премахнато.';

  @override
  String get videoStickerCountdownOver => 'Това обратно броене приключи.';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'Включи известията за Divine, за да получиш напомнянето.';

  @override
  String get videoStickerCountdownReminderBody =>
      'Време е! Обратното броене, което запази, току-що приключи.';

  @override
  String get videoStickerRsvpButton => 'Идвам';

  @override
  String get videoStickerRsvpGoingButton => 'Идваш';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count идват',
      one: '$count идва',
      zero: 'Още никой',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count идват';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return 'Идвам: $title';
  }

  @override
  String get videoStickerRsvpSignIn =>
      'Влез в профила си, за да кажеш, че идваш.';

  @override
  String get videoStickerRsvpUnavailable =>
      'Включването в събития не е достъпно за профила ти.';

  @override
  String get videoStickerRsvpFailed => 'Не беше изпратено. Опитай отново.';

  @override
  String get videoStickerRsvpJoined => 'Идваш! Ще ти напомним, когато започне.';

  @override
  String get videoStickerRsvpReminderBody => 'Започва сега. Каза, че идваш.';

  @override
  String get videoStickerQuizRightAnswer => 'Верен отговор';

  @override
  String get videoStickerQuizWrongAnswer => 'Грешен отговор';

  @override
  String get videoStickerPollSignInToVote =>
      'Влез в профила си, за да гласуваш.';

  @override
  String get videoStickerPollNotReady =>
      'Все още се свързва. Опитай отново след малко.';

  @override
  String get videoStickerPollVoteFailed =>
      'Гласът ти не беше изпратен. Опитай отново.';

  @override
  String get videoStickerPollVotesArePublic =>
      'Гласовете са публични. Всеки може да види избора ти.';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count гласа',
      one: '1 глас',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => 'Докосни, за да отговориш';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return 'Отговор: $question';
  }

  @override
  String get videoStickerAddYoursButton => 'Твой ред';

  @override
  String get videoStickerAddYoursWatchSeries => 'Гледай поредицата';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'Гледай поредицата: $prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return 'Еп. $episode от $total';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return 'Поредица $seriesName, епизод $episode от $total';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return 'Еп. $episode';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return 'Епизод $episode';
  }

  @override
  String get seriesStripLabel => 'Епизоди';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return 'Епизод $episode, гледан';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return 'Епизод $episode, възпроизвежда се';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return 'Епизод $episode, още не е гледан';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return 'Епизод $episode, нов';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return 'Епизод $episode, не е наличен';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted епизода',
      one: '$formatted епизод',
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
  String get seriesSheetSeriesPage => 'Страница на поредицата';

  @override
  String get seriesSheetPlaying => 'Възпроизвежда се';

  @override
  String get seriesSheetNew => 'Нов';

  @override
  String get seriesStripShowAllEpisodes => 'Покажи всички епизоди';

  @override
  String seriesStartNudgeMessage(String episode) {
    return 'Започваш от епизод $episode?';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return 'Започни от епизод $first';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return 'Получи известие, когато излезе епизод $episode';
  }

  @override
  String get seriesNotifyBellSubscribed =>
      'Ще ти кажем, когато излязат нови епизоди.';

  @override
  String get seriesShelfTitle => 'Поредици';

  @override
  String get seriesShelfSeeAll => 'Виж всички';

  @override
  String seriesShelfProgress(String episode, String total) {
    return 'До епизод $episode от $total';
  }

  @override
  String get seriesShelfEmpty => 'Още няма поредици';

  @override
  String get exploreTabSeries => 'Поредици';

  @override
  String get seriesDiscoveryEmptyTitle => 'Още няма поредици';

  @override
  String get seriesDiscoveryEmptyBody =>
      'Когато авторите започнат да публикуват епизоди, поредиците им ще се появят тук.';

  @override
  String get seriesDiscoveryErrorTitle => 'Поредиците не можаха да се заредят';

  @override
  String get seriesDiscoveryErrorBody => 'Провери връзката си и опитай пак.';

  @override
  String get seriesDiscoveryRetry => 'Опитай пак';

  @override
  String get seriesDiscoveryLoadingLabel => 'Зареждане на поредици';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return 'Епизод $episode, следващ';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status: $title';
  }

  @override
  String get videoSeriesNotCreated =>
      'Поредицата не можа да се създаде. Провери връзката си и опитай пак.';

  @override
  String get videoSeriesPartTooShort =>
      'Преди публикуване направи всеки епизод дълъг поне половин секунда.';

  @override
  String get videoSeriesScheduled =>
      'Поредица от 60s излиза веднага, затова не може да има час на публикуване. Задай часа на „Сега“.';

  @override
  String get videoMetadataSeriesLabel => 'Поредица';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'Избери поредица';

  @override
  String get videoMetadataSeriesNone => 'Няма';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · публикува се като еп. $episode';
  }

  @override
  String get videoMetadataSeriesUnnamed => 'Поредица без име';

  @override
  String get videoSeriesPickerTitle => 'Добави към поредица';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count епизода',
      one: '$count епизод',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'това видео става еп. $episode';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return 'би станало еп. $episode';
  }

  @override
  String get videoSeriesPickerNoSeries => 'Без поредица';

  @override
  String get seriesAddEpisodesAction => 'Добави епизоди';

  @override
  String get seriesAddEpisodesHint =>
      'Докосвай видеата в реда, в който искаш да се пускат.';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Добави $count епизода',
      one: 'Добави $count епизод',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Добавени $count епизода',
      one: 'Добавен $count епизод',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count видеа не можаха да се добавят. Опитай пак.',
      one: '$count видео не можа да се добави. Опитай пак.',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => 'Няма други видеа за добавяне';

  @override
  String get seriesCreateNext => 'Напред';

  @override
  String get seriesCreateSkip => 'Пропусни';

  @override
  String get seriesCreateEmptyTitle => 'Да добавиш епизоди по-късно?';

  @override
  String get seriesCreateEmptyBody =>
      'Празните поредици не се показват в „Разгледай“ или в публичния ти профил. Всеки с връзката може да ги отвори.';

  @override
  String get seriesManageEpisodesTitle => 'Управление на епизодите';

  @override
  String get seriesManageEpisodesEmpty => 'Не останаха епизоди';

  @override
  String get seriesManageEpisodesSuccess => 'Епизодите са обновени';

  @override
  String get seriesManageEpisodesFailure =>
      'Промените не можаха да се запазят. Опитай пак.';

  @override
  String seriesEpisodePosted(String date) {
    return 'Публикувано на $date';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return 'Премахни епизод $episode';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return 'Премахване на епизод $episode?';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody =>
      'Ще излезе от поредицата, когато запазиш промените. Самото видео няма да бъде изтрито.';

  @override
  String get seriesRemoveEpisodeConfirmButton => 'Премахни';

  @override
  String get seriesMoveEpisodesTitle => 'Преместване в тази поредица?';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count видеа са епизоди от друга поредица. Ще бъдат махнати от нея.',
      one: '$count видео е епизод от друга поредица. Ще бъде махнато от нея.',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => 'Премести';

  @override
  String get videoSeriesNewSeries => 'Нова поредица';

  @override
  String get videoSeriesNameLabel => 'Име на поредицата';

  @override
  String get videoSeriesEpisodeTagsLabel => 'Етикети на епизодите';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      'Новите епизоди започват с тези етикети. Можеш да ги промениш при всяка публикация.';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count се включиха',
      one: '$count се включи',
      zero: 'Започни ти',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count се включиха';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel => 'Виж кой се включи';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'Твой ред: $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count отговора',
      one: '$count отговор',
      zero: 'Още няма отговори',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '$count отговора';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Гледай $count видео отговора',
      one: 'Гледай $count видео отговор',
      zero: 'Видео отговори, още няма',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return 'Гледай $count видео отговора';
  }

  @override
  String get videoStickerQuestionSignIn =>
      'Влез в профила си, за да отговориш.';

  @override
  String get videoStickerQuestionUnavailable =>
      'Отговарянето на въпроси не е достъпно за профила ти.';

  @override
  String get videoStickerQuestionAnswerTitle => 'Отговор';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'Твоят отговор';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return 'Само $name вижда отговора ти. Може да го сподели във видео, без името ти.';
  }

  @override
  String get videoStickerQuestionAnswerSend => 'Изпрати';

  @override
  String get videoStickerQuestionAnswerSent => 'Отговорът е изпратен.';

  @override
  String get videoStickerQuestionAnswerTooLong =>
      'Този отговор е твърде дълъг, за да се изпрати.';

  @override
  String get videoStickerQuestionAnswerFailed =>
      'Отговорът ти не беше изпратен. Опитай отново.';

  @override
  String get videoStickerAddYoursSignIn =>
      'Влез в профила си, за да се включиш.';

  @override
  String get videoStickerRepliesManageTitle => 'Видео отговори';

  @override
  String get videoStickerRepliesEmpty => 'Още няма видео отговори.';

  @override
  String get videoStickerRepliesLoadFailed =>
      'Отговорите не можаха да се заредят.';

  @override
  String get videoStickerRepliesRetry => 'Опитай пак';

  @override
  String get videoStickerRepliesPin => 'Закачи';

  @override
  String get videoStickerRepliesUnpin => 'Откачи';

  @override
  String get videoStickerRepliesHide => 'Скрий';

  @override
  String get videoStickerRepliesShow => 'Покажи';

  @override
  String get videoStickerRepliesPinned => 'Закачено';

  @override
  String get videoStickerRepliesHidden => 'Скрито';

  @override
  String get videoStickerRepliesSaveFailed => 'Не се запази. Опитай пак.';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return 'Гледай отговора от $name';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'Този линк се отваря извън Divine. Провери адреса, преди да продължиш.';

  @override
  String get metadataOriginalSound => 'Оригинален звук';

  @override
  String get metadataVerificationLabel => 'Проверка';

  @override
  String get metadataDeviceAttestation => 'Атестация на устройството';

  @override
  String get metadataPgpSignature => 'PGP подпис';

  @override
  String get metadataC2paCredentials =>
      'C2PA Идентификационни данни за съдържание';

  @override
  String get metadataProofManifest => 'Доказателствен манифест';

  @override
  String get metadataVerificationInfoTooltip =>
      'Какво означават тези проверки?';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle => 'Какво означават тези проверки';

  @override
  String get metadataVerificationInfoIntro =>
      'Отметката показва, че тази част от доказателството е преминала проверката.';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'Валидна атестация на устройството може да покаже, че истинското приложение Divine е обработило този файл. Това не показва как е заснет материалът.';

  @override
  String get metadataVerificationInfoPgpSignature =>
      'Валидният PGP подпис помага да се установи, че готовото видео не е променяно след подписването му.';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      'Запис за произход по индустриален стандарт, който пътува вътре във файла — така и приложения извън Divine могат да го проверят.';

  @override
  String get metadataVerificationInfoProofManifest =>
      'Записът на ProofMode, публикуван с видеото: отпечатъкът на файла и доказателствата към него.';

  @override
  String get metadataVerificationInfoFootnote =>
      'Липсата на отметка означава, че не успяхме да потвърдим тази част. Това не означава, че видеото е фалшиво.';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return 'Научете повече на $url';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check: проверката е успешна';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check: проверката не е потвърдена';
  }

  @override
  String get metadataCreatorLabel => 'Създател';

  @override
  String get metadataCollaboratorsLabel => 'Сътрудници';

  @override
  String get metadataInspiredByLabel => 'Вдъхновено от';

  @override
  String get metadataRepostedByLabel => 'Повторно публикувано от';

  @override
  String get metadataInListsLabel => 'В списъци';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'още $count',
      one: 'още $count',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'Виж всички';

  @override
  String get videoListsTitle => 'Списъци с това видео';

  @override
  String get videoListsEmpty => 'Няма намерени публични списъци';

  @override
  String get videoListsIncomplete => 'Показват се последно обновените списъци.';

  @override
  String metadataMoreReposters(int count) {
    return 'още $count';
  }

  @override
  String metadataLoopsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Лупове',
      one: 'Луп',
    );
    return '$_temp0';
  }

  @override
  String get metadataLikesLabel => 'Харесвания';

  @override
  String get metadataCommentsLabel => 'Коментари';

  @override
  String get metadataRepostsLabel => 'Репостове';

  @override
  String get metadataVineStatsLabel => 'Във Vine';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops лупа · $likes харесвания · $comments коментари · $reposts репоста';
  }

  @override
  String get metadataDivineStatsLabel => 'В Divine';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views гледания · $likes харесвания · $comments коментари · $reposts репоста';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes харесвания · $comments коментари · $reposts репоста';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return 'Публикувано на $date';
  }

  @override
  String get devOptionsTitle => 'Опции за разработчици';

  @override
  String get devOptionsDisableDeveloperMode =>
      'Изключване на режим за разработчици';

  @override
  String get devOptionsDisableDeveloperModeSubtitle =>
      'Скриване на опциите за разработчици от настройките';

  @override
  String get devOptionsDisableDeveloperModeToast =>
      'Режимът за разработчици е изключен';

  @override
  String get devOptionsShorebirdTitle => 'Корекции на Shorebird';

  @override
  String get devOptionsShorebirdPatchLabel => 'Активна корекция';

  @override
  String get devOptionsShorebirdNoPatch => 'Няма инсталирана корекция';

  @override
  String get devOptionsShorebirdUnavailable => 'Не е налично в тази компилация';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'Корекциите работят само в компилация, създадена с shorebird release.';

  @override
  String get devOptionsShorebirdLoading =>
      'Четене на състоянието на корекцията…';

  @override
  String get devOptionsShorebirdNotChecked =>
      'Тестовият канал още не е проверен.';

  @override
  String get devOptionsShorebirdCheck => 'Провери тестовия канал';

  @override
  String get devOptionsShorebirdApply => 'Приложи тестовата корекция';

  @override
  String get devOptionsShorebirdUseStable =>
      'Върни се към стабилни актуализации';

  @override
  String get devOptionsShorebirdChecking => 'Проверка на тестовия канал…';

  @override
  String get devOptionsShorebirdUpdateAvailable =>
      'Има готова тестова корекция.';

  @override
  String get devOptionsShorebirdUpToDate =>
      'Няма тестова корекция за тази версия.';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'Изтеглено. Рестартирайте приложението, за да го заредите.';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'Готово е връщане назад. Рестартирайте, за да се върнете към базовата версия.';

  @override
  String get devOptionsShorebirdApplying => 'Изтегляне и инсталиране…';

  @override
  String get devOptionsShorebirdApplied =>
      'Инсталирано. Рестартирайте приложението, за да го заредите.';

  @override
  String get devOptionsShorebirdUnchanged =>
      'Нищо не е инсталирано. Проверете тестовия канал и опитайте отново.';

  @override
  String get devOptionsShorebirdSelectingStableTrack =>
      'Избиране на стабилния канал…';

  @override
  String get devOptionsShorebirdStableRestored =>
      'Стабилният канал е избран. Рестартирайте, за да проверите за стабилна корекция.';

  @override
  String get devOptionsShorebirdFailure =>
      'Не се получи. Проверете журналите за подробности.';

  @override
  String get devOptionsPageLoadTimes => 'Време за зареждане на страницата';

  @override
  String get devOptionsNoPageLoads =>
      'Още няма регистрирани зареждания на страници.\nРазгледай приложението, за да видиш данните за времето.';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return 'Видим: ${visibleMs}ms |  Данни: ${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => 'Най-бавните екрани';

  @override
  String get devOptionsVideoPlaybackFormat =>
      'Формат за възпроизвеждане на видео';

  @override
  String get devOptionsSwitchEnvironmentTitle => 'Превключване на среда?';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return 'Превключване към $envName?\n\nТова ще изчисти кешираните видео данни и ще се свърже отново с новото реле.';
  }

  @override
  String get devOptionsCancel => 'Отказ';

  @override
  String get devOptionsSwitch => 'Превключване';

  @override
  String devOptionsSwitchedTo(String envName) {
    return 'Превключено към $envName';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return 'Превключено към $formatName — кешът е изчистен';
  }

  @override
  String get featureFlagTitle => 'Флагове за функции';

  @override
  String get featureFlagResetAllTooltip =>
      'Нулирай всички флагове до стойностите по подразбиране';

  @override
  String get featureFlagError => 'Грешка';

  @override
  String get relaySettingsTitle => 'Релета';

  @override
  String get relaySettingsInfoTitle =>
      'Divine е отворена система - ти контролираш връзките си';

  @override
  String get relaySettingsInfoDescription =>
      'Тези релета разпространяват съдържанието ти в децентрализираната Nostr мрежа. Можеш да добавяш или махаш релета когато поискаш.';

  @override
  String get relaySettingsLearnMoreNostr => 'Научи повече за Nostr →';

  @override
  String get relaySettingsFindPublicRelays =>
      'Намери публични релета на nostr.co.uk →';

  @override
  String get relaySettingsAppNotFunctional => 'Приложението не функционира';

  @override
  String get relaySettingsRequiresRelay =>
      'Divine изисква поне едно реле, за да зарежда видеа, да публикува съдържание и да синхронизира данни.';

  @override
  String get relaySettingsRestoreDefaultRelay =>
      'Възстановяване на релето по подразбиране';

  @override
  String get relaySettingsAddCustomRelay => 'Добави персонализирано реле';

  @override
  String get relaySettingsAddRelay => 'Добави реле';

  @override
  String get relaySettingsRetry => 'Опитай пак';

  @override
  String get relaySettingsNoStats => 'Все още няма налична статистика';

  @override
  String get relaySettingsConnection => 'Връзка';

  @override
  String get relaySettingsConnected => 'Свързано';

  @override
  String get relaySettingsDisconnected => 'Прекъснато';

  @override
  String get relaySettingsSessionDuration => 'Продължителност на сесията';

  @override
  String get relaySettingsLastConnected => 'Последно свързано';

  @override
  String get relaySettingsDisconnectedLabel => 'Прекъсната връзка';

  @override
  String get relaySettingsReason => 'Причина';

  @override
  String get relaySettingsActiveSubscriptions => 'Активни абонаменти';

  @override
  String get relaySettingsTotalSubscriptions => 'Общ брой абонаменти';

  @override
  String get relaySettingsEventsReceived => 'Получени събития';

  @override
  String get relaySettingsEventsSent => 'Изпратени събития';

  @override
  String get relaySettingsRequestsThisSession => 'Иска тази сесия';

  @override
  String get relaySettingsFailedRequests => 'Неуспешни заявки';

  @override
  String get relaySettingsLoadingRelayInfo =>
      'Информацията за релето се зарежда...';

  @override
  String get relaySettingsAboutRelay => 'Относно релето';

  @override
  String get relaySettingsSupportedNips => 'Поддържани NIP';

  @override
  String get relaySettingsSoftware => 'Софтуер';

  @override
  String get relaySettingsViewWebsite => 'Виж уебсайта';

  @override
  String get relaySettingsRemoveRelayTitle => 'Да махнем ли релето?';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return 'Сигурен ли си, че искаш да премахнеш това реле?\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle =>
      'Премахване на релето на Divine?';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'Премахването на релето на Divine ще влоши работата на приложението. Видеата, публикуването и синхронизацията може да станат по-малко надеждни. Прави го само ако си опитен потребител на Nostr.\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'Премахване на релето';

  @override
  String get relaySettingsCancel => 'Отказ';

  @override
  String get relaySettingsRemove => 'Махни';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'Премахнато реле: $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay =>
      'Премахването на релето не бе успешно';

  @override
  String get relaySettingsForcingReconnection =>
      'Принудително повторно свързване с релето...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    return 'Свързани сме с $count реле(та)!';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      'Не успяхме да се свържем с релетата. Провери мрежовата си връзка.';

  @override
  String get relaySettingsStillConnecting =>
      'Все още се свързваме с релетата. Изчакай малко.';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'Запазено е на това устройство. Ще го синхронизираме с акаунта ти, когато публикуването заработи отново.';

  @override
  String get relaySettingsAddRelayTitle => 'Добави реле';

  @override
  String get relaySettingsAddRelayPrompt =>
      'Въведи WebSocket URL на релето, което искаш да добавиш:';

  @override
  String get relaySettingsBrowsePublicRelays =>
      'Разгледай публичните релета на nostr.co.uk';

  @override
  String get relaySettingsAdd => 'Добави';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'Добавено реле: $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'Не успяхме да добавим релето. Провери URL адреса и опитай пак.';

  @override
  String get relaySettingsInvalidUrl =>
      'URL адресът за предаване трябва да започва с wss:// или ws://';

  @override
  String get relaySettingsInsecureUrl =>
      'URL на релето трябва да използва wss:// (ws:// е позволено само за localhost)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return 'Възстановено реле по подразбиране: $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      'Не успяхме да възстановим релето по подразбиране. Провери мрежовата си връзка.';

  @override
  String get relaySettingsCouldNotOpenBrowser =>
      'Браузърът не може да се отвори';

  @override
  String get relaySettingsFailedToOpenLink => 'Неуспешно отваряне на връзката';

  @override
  String get relaySettingsExternalRelay => 'Външно реле';

  @override
  String get relaySettingsNotConnected => 'Няма връзка';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return 'Прекъсната преди $duration';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    return '$count абон.';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '$count събития';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return 'преди $duration';
  }

  @override
  String get nostrSettingsIntro =>
      'Divine използва протокола Nostr за децентрализирано публикуване. Съдържанието ти живее на релета, които сам избираш, а ключовете ти са твоята самоличност.';

  @override
  String get nostrSettingsSectionNetwork => 'Мрежа';

  @override
  String get nostrSettingsSectionAccount => 'Акаунт';

  @override
  String get nostrSettingsSectionDangerZone => 'Опасна зона';

  @override
  String get nostrSettingsRelays => 'Релета';

  @override
  String get nostrSettingsRelaysSubtitle =>
      'Управлявай връзките с Nostr релета';

  @override
  String get nostrSettingsRelayDiagnostics => 'Диагностика на релета';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle =>
      'Дебъг на свързаността с релетата и мрежови проблеми';

  @override
  String get nostrSettingsMediaServers => 'Медийни сървъри';

  @override
  String get nostrSettingsMediaServersSubtitle =>
      'Настрой Blossom сървъри за качване';

  @override
  String get settingsDeveloperOptions => 'Опции за разработчици';

  @override
  String get settingsDeveloperOptionsSubtitle =>
      'Превключвател на средата и настройки за дебъг';

  @override
  String get nostrSettingsKeyManagement => 'Управление на ключове';

  @override
  String get nostrSettingsKeyManagementSubtitle =>
      'Експортирай, архивирай и възстановявай Nostr ключовете си';

  @override
  String get nostrSettingsClientAttribution => 'Атрибуция на клиента';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      'Добавяй клиентски таг на Divine към събитията, които публикуваш, за да могат другите Nostr приложения да ги приписват правилно. Без него сигналите, които подаваш, тежат по-малко, когато модераторите ни ги преглеждат. Списъците, които запазваш без него, не се показват в Разгледай.';

  @override
  String get nostrSettingsMoveAccount => 'Премести акаунта си';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'Изтегли архива си и премести публикациите и видеата си към друг relay или медиен сървър.';

  @override
  String get nostrSettingsRemoveKeys => 'Махни ключовете от устройството';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'Изтрий частния си ключ само от това устройство. Съдържанието ти остава на релетата, но ще ти трябва nsec резервно копие, за да влезеш отново в акаунта си.';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'Не успяхме да махнем този акаунт от това устройство. Опитай пак.';

  @override
  String get nostrSettingsDeleteAccount => 'Изтрий акаунта и данните';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'Изпраща заявки за изтриване на съдържанието ти и те отписва на това устройство. Релетата, клиентите, индексите за търсене и другите устройства с вход може да запазят копия.';

  @override
  String get relayDiagnosticTitle => 'Релейна диагностика';

  @override
  String get relayDiagnosticRefreshTooltip => 'Обновяване на диагностиката';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return 'Последно опресняване: $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'Състояние на релето';

  @override
  String get relayDiagnosticInitialized => 'Инициализирано';

  @override
  String get relayDiagnosticReady => 'Готови';

  @override
  String get relayDiagnosticNotInitialized => 'Не е инициализирано';

  @override
  String get relayDiagnosticDatabaseEvents => 'Събития в базата данни';

  @override
  String get relayDiagnosticActiveSubscriptions => 'Активни абонаменти';

  @override
  String get relayDiagnosticExternalRelays => 'Външни релета';

  @override
  String get relayDiagnosticConfigured => 'Конфигуриран';

  @override
  String relayDiagnosticRelayCount(int count) {
    return '$count реле(а)';
  }

  @override
  String get relayDiagnosticConnectedLabel => 'Свързан';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => 'Видео събития';

  @override
  String get relayDiagnosticHomeFeed => 'Домашна емисия';

  @override
  String relayDiagnosticVideosCount(int count) {
    return '$count видеа';
  }

  @override
  String get relayDiagnosticDiscovery => 'Откриване';

  @override
  String get relayDiagnosticLoading => 'Зарежда се';

  @override
  String get relayDiagnosticYes => 'Да';

  @override
  String get relayDiagnosticNo => 'Не';

  @override
  String get relayDiagnosticTestDirectQuery => 'Тествай директна заявка';

  @override
  String get relayDiagnosticNetworkConnectivity => 'Мрежова свързаност';

  @override
  String get relayDiagnosticRunNetworkTest => 'Изпълни мрежов тест';

  @override
  String get relayDiagnosticBlossomServer => 'Blossom сървър';

  @override
  String get relayDiagnosticTestAllEndpoints => 'Тествай всички ендпойнти';

  @override
  String get relayDiagnosticStatus => 'Статус';

  @override
  String get relayDiagnosticUrl => 'URL адрес';

  @override
  String get relayDiagnosticError => 'Грешка';

  @override
  String get relayDiagnosticFunnelCakeApi => 'API на FunnelCake';

  @override
  String get relayDiagnosticBaseUrl => 'Основен URL адрес';

  @override
  String get relayDiagnosticSummary => 'Резюме';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount OK (ср. ${avgMs}ms)';
  }

  @override
  String get relayDiagnosticRetestAll => 'Повторно тестване на всички';

  @override
  String get relayDiagnosticRetrying => 'Повторен опит...';

  @override
  String get relayDiagnosticRetryConnection => 'Повторен опит за свързване';

  @override
  String get relayDiagnosticTroubleshooting => 'Отстраняване на неизправности';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• Зелен статус = свързано и работи\n• Червен статус = връзката не мина\n• Ако мрежовият тест не минава, провери интернет връзката\n• Ако релетата са конфигурирани, но не са свързани, натисни „Повторен опит за свързване“\n• Направи екранна снимка на този екран за отстраняване на проблеми';

  @override
  String get relayDiagnosticAllEndpointsHealthy =>
      'Всички REST ендпойнти работят!';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      'Някои REST ендпойнти не минаха - виж подробностите по-горе';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    return 'Намерени $count видео събития в базата данни';
  }

  @override
  String get relayDiagnosticQueryFailed => 'Неуспешна заявка. Опитай пак.';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    return 'Свързани сме с $count реле(та)!';
  }

  @override
  String get relayDiagnosticFailedToConnect =>
      'Не успяхме да се свържем с нито едно реле';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      'Неуспешен повторен опит за свързване. Опитай пак.';

  @override
  String get relayDiagnosticConnectedAuthenticated => 'Свързан и удостоверен';

  @override
  String get relayDiagnosticConnectedOnly => 'Свързан';

  @override
  String get relayDiagnosticNotConnected => 'Не е свързан';

  @override
  String get relayDiagnosticNoRelaysConfigured => 'Няма конфигурирани релета';

  @override
  String get relayDiagnosticFailed => 'Неуспешно';

  @override
  String get notificationSettingsTitle => 'Известия';

  @override
  String get notificationSettingsResetTooltip =>
      'Възстановяване на настройките по подразбиране';

  @override
  String get notificationSettingsDelivery => 'Доставяне';

  @override
  String get notificationSettingsDeliveryInstant => 'Веднага';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      'Всяко известие в момента, в който се случи';

  @override
  String get notificationSettingsDeliverySummarized => 'Обобщено';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      'По-малко сигнали: групираме харесванията и репостовете и мълчим нощем';

  @override
  String get notificationSettingsTypes => 'Видове известия';

  @override
  String get notificationSettingsLikes => 'Харесвания';

  @override
  String get notificationSettingsLikesSubtitle =>
      'Когато някой хареса видеата ти';

  @override
  String get notificationSettingsComments => 'Коментари';

  @override
  String get notificationSettingsCommentsSubtitle =>
      'Когато някой коментира видеата ти';

  @override
  String get notificationSettingsFollows => 'Следва';

  @override
  String get notificationSettingsFollowsSubtitle => 'Когато някой те следва';

  @override
  String get notificationSettingsMentions => 'Споменавания';

  @override
  String get notificationSettingsMentionsSubtitle => 'Когато те споменат';

  @override
  String get notificationSettingsReposts => 'Репостове';

  @override
  String get notificationSettingsRepostsSubtitle =>
      'Когато някой препубликува видеата ти';

  @override
  String get notificationSettingsNewPosts => 'Нови видеа';

  @override
  String get notificationSettingsNewPostsSubtitle =>
      'Когато някой, когото следиш, публикува';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle =>
      'Показвай активност на новата публикация на заключения екран';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      'Прегледи, харесвания и коментари през първия час на публикацията ти';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'Live Activities са изключени за Divine в Настройки на iPhone';

  @override
  String get notificationSettingsActions => 'Действия';

  @override
  String get notificationSettingsMarkAllAsRead =>
      'Маркирай всички като прочетени';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle =>
      'Маркирай всички известия като прочетени';

  @override
  String get notificationSettingsAllMarkedAsRead =>
      'Всички известия са маркирани като прочетени';

  @override
  String get notificationSettingsMarkAllAsReadFailed =>
      'Неуспешно маркиране на всички като прочетени';

  @override
  String get notificationSettingsResetToDefaults =>
      'Настройките се нулират до стойностите по подразбиране';

  @override
  String get notificationSettingsAbout => 'Относно известията';

  @override
  String get notificationSettingsAboutDescription =>
      'Известията се захранват от Nostr. Обновяването в реално време зависи от връзката ти с Nostr релета. Някои известия може да закъсняват.';

  @override
  String get safetySettingsShowDivineHostedOnly =>
      'Показвай само видеа, хостнати от Divine';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      'Скривай видеа, обслужвани от други медийни хостове';

  @override
  String get safetySettingsModeration => 'Умереност';

  @override
  String get safetySettingsBlockedUsers => 'Блокирани потребители';

  @override
  String get safetySettingsAgeVerification => 'Проверка на възрастта';

  @override
  String get safetySettingsAgeConfirmation =>
      'Потвърждавам, че съм навършил 18 години';

  @override
  String get safetySettingsAgeRequired =>
      'Изисква се за гледане на съдържание за възрастни';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'Отключва филтрите за алкохол, тютюн, наркотици, ругатни и хазарт. Настройките за NSFW съдържание се управляват на divine.video.';

  @override
  String get safetySettingsAgeLockedForMinor => 'Заключено за твоя акаунт';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'Профилът ти още не е потвърден, затова тази настройка е на изчакване.';

  @override
  String get safetySettingsAgeCheckTryAgain => 'Опитай пак';

  @override
  String get safetySettingsAgeCheckInProgress => 'Проверяваме...';

  @override
  String get safetySettingsAgeCheckFailed =>
      'Не можем да проверим профила ти в момента. Опитай пак след малко.';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle =>
      'Официална услуга за модериране (включена по подразбиране)';

  @override
  String get safetySettingsPeopleIFollow => 'Хора, които следвам';

  @override
  String get safetySettingsPeopleIFollowSubtitle =>
      'Абонирай се за етикети от хората, които следваш';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler => 'Добави персонализиран етикет';

  @override
  String get safetySettingsAddCustomLabelerHint => 'Въведи npub...';

  @override
  String get safetySettingsAddCustomLabelerListTitle =>
      'Добави персонализиран етикет';

  @override
  String get safetySettingsRemoveLabeler => 'Премахни етикета';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle => 'Въведи npub адрес';

  @override
  String get safetySettingsNoBlockedUsers => 'Няма блокирани потребители';

  @override
  String get safetySettingsUnblock => 'Разблокирай';

  @override
  String get safetySettingsUserUnblocked => 'Потребителят е деблокиран';

  @override
  String get safetySettingsCancel => 'Отказ';

  @override
  String get safetySettingsAdd => 'Добави';

  @override
  String get analyticsTitle => 'Анализ на създателите';

  @override
  String get analyticsDiagnosticsTooltip => 'Диагностика';

  @override
  String get analyticsDiagnosticsSemanticLabel =>
      'Превключване на диагностиката';

  @override
  String get analyticsRetry => 'Опитай пак';

  @override
  String get analyticsUnableToLoad => 'Анализът не може да се зареди.';

  @override
  String get analyticsServerUnavailable =>
      'Анализът на създателите има проблем със сървъра. Опитай отново след малко.';

  @override
  String get analyticsConnectionIssue =>
      'Анализът на създателите не успя да се свърже. Провери връзката си и опитай отново.';

  @override
  String get analyticsSignInRequired =>
      'Влез, за да видиш анализите за създатели.';

  @override
  String get analyticsViewDataUnavailable =>
      'Данните за гледанията в момента не са достъпни от релето за тези публикации. Показателите за харесвания, коментари и репостове все още са точни.';

  @override
  String get analyticsViewDataTitle => 'Преглед на данни';

  @override
  String get analyticsOlderVideosMissing =>
      'Тук са включени само най-новите ти видеа. По-старите не се заредиха.';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return 'Обновено $time • Резултатите използват харесвания, коментари, репостове и гледания/лупове от Funnelcake, когато са налични.';
  }

  @override
  String get analyticsVideos => 'Видеа';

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
  String get analyticsViews => 'Гледания';

  @override
  String get analyticsUniqueViewers => 'Уникални зрители';

  @override
  String get analyticsInteractions => 'Взаимодействия';

  @override
  String get analyticsEngagement => 'Годеж';

  @override
  String get analyticsFollowers => 'Последователи';

  @override
  String get analyticsAvgPerPost => 'Ср./Публикация';

  @override
  String get analyticsInteractionMix => 'Смес за взаимодействие';

  @override
  String get analyticsLikes => 'Харесвания';

  @override
  String get analyticsComments => 'Коментари';

  @override
  String get analyticsReposts => 'Репостове';

  @override
  String get analyticsPerformanceHighlights => 'Акценти в изпълнението';

  @override
  String get analyticsMostViewed => 'Най-гледан';

  @override
  String get analyticsMostDiscussed => 'Най-обсъждани';

  @override
  String get analyticsMostReposted => 'Най-често публикувано';

  @override
  String get analyticsNoVideosYet => 'Още няма видеа';

  @override
  String get analyticsViewDataUnavailableShort =>
      'Данните за гледанията са недостъпни';

  @override
  String analyticsViewsCount(int countValue, String count) {
    return '$count показвания';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    return '$count коментара';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '$count репоста';
  }

  @override
  String get analyticsTopContent => 'Топ съдържание';

  @override
  String get analyticsPublishPrompt =>
      'Публикувай няколко видеа, за да видиш класациите.';

  @override
  String get analyticsYourSounds => 'Твоите звуци';

  @override
  String get analyticsYourSoundsExplainer =>
      'Видеа, които използват всеки от твоите звуци, за цялото време. Най-използваните са първи.';

  @override
  String get analyticsYourSoundsEmpty =>
      'Още няма звуци. Качи един или направи аудиото си достъпно за повторна употреба и виж докъде ще стигне.';

  @override
  String get analyticsEngagementRateExplainer =>
      '% от дясната страна = процент на ангажираност (взаимодействия, разделени на показвания).';

  @override
  String get analyticsEngagementRateNoViews =>
      'Процентът на ангажираност изисква данни за гледанията; стойностите се показват като N/A, докато липсват гледания.';

  @override
  String get analyticsEngagementLabel => 'Годеж';

  @override
  String get analyticsViewsUnavailable => 'Гледанията не са налични';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '$count взаимодействия';
  }

  @override
  String get analyticsPostAnalytics => 'Анализи на публикацията';

  @override
  String get analyticsOpenPost => 'Отвори публикацията';

  @override
  String get analyticsStatsOnTheirWay => 'Статистиката е на път';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Още няма гледания · онлайн от $minutes мин.',
      one: 'Още няма гледания · онлайн от $minutes мин.',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats =>
      'Не намираме статистика за тази публикация';

  @override
  String get analyticsViewPost => 'Виж публикацията';

  @override
  String get analyticsStopLiveActivity =>
      'Спри активността на заключения екран';

  @override
  String get analyticsRecentDailyInteractions =>
      'Скорошни ежедневни взаимодействия';

  @override
  String get analyticsNoActivityYet =>
      'Все още няма активност в този диапазон.';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'Взаимодействия = харесвания + коментари + репостове по дата на публикуване.';

  @override
  String get analyticsDailyBarExplainer =>
      'Дължината на лентата е спрямо най-силния ти ден в този прозорец.';

  @override
  String get analyticsAudienceSnapshot => 'Моментна снимка на аудиторията';

  @override
  String analyticsFollowersCount(String count) {
    return 'Последователи: $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return 'Следвам: $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'Разбивките по източник на аудитория, гео и време ще се попълнят, когато Funnelcake добави ендпойнти за анализ на аудиторията.';

  @override
  String get analyticsSocialCountsInfoLabel => 'За броя на последователите ти';

  @override
  String get analyticsSocialCountsInfoTitle => 'За броя на последователите ти';

  @override
  String get analyticsFollowerCountsBody =>
      'Броят на последователите ти показва хората, които те следват в Divine.';

  @override
  String get analyticsSocialCountsLearnMore => 'Научи повече';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return 'Научи повече на $url';
  }

  @override
  String get analyticsRetention => 'Задържане';

  @override
  String get analyticsRetentionWithViews =>
      'Кривата на задържане и разбивката на времето за гледане ще се появят, след като задържането на секунда/на кофа пристигне от Funnelcake.';

  @override
  String get analyticsRetentionWithoutViews =>
      'Данните за задържане не са налични, докато анализите за гледане+време за гледане не бъдат върнати от Funnelcake.';

  @override
  String get analyticsDiagnostics => 'Диагностика';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return 'Общо видеа: $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return 'С гледания: $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return 'Липсващи гледания: $count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return 'Попълнени (пакетно): $count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return 'Хидратирани (/гледания): $count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return 'Източници: $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return 'Източници с грешка: $sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => 'Използвай примерни данни';

  @override
  String get analyticsNa => 'Няма';

  @override
  String get authCreateNewAccount => 'Създай нов Divine акаунт';

  @override
  String get authCreateNewAccountShort => 'Създай нов профил';

  @override
  String get authSignInDifferentAccount => 'Влез с друг акаунт';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'Този ключ вече е свързан с акаунт в Divine. Влез с имейла си, за да го възстановиш.';

  @override
  String get authUseAnotherAccount => 'Използвай друг профил';

  @override
  String authContinueAs(String displayName) {
    return 'Продължи като $displayName';
  }

  @override
  String get authRecoveryDraftsOwner =>
      'Черновите и клиповете ти са запазени за този акаунт';

  @override
  String get authRecoveryOtherAccountWarning =>
      'Влизането тук ще скрие тези чернови и клипове';

  @override
  String get authWatchClassicsAsGuest => 'Гледай класики като гост';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => 'Условия за ползване';

  @override
  String get authPrivacyPolicy => 'Политика за поверителност';

  @override
  String get authTermsAnd => ', и';

  @override
  String get authSafetyStandards => 'Стандарти за безопасност';

  @override
  String get authAmberNotInstalled => 'Приложението Amber не е инсталирано';

  @override
  String get authAmberConnectionFailed => 'Неуспешно свързване с Амбър';

  @override
  String get authPasswordResetSent =>
      'Ако има акаунт с този имейл, изпратихме линк за нулиране на паролата.';

  @override
  String get authSignInTitle => 'Влез';

  @override
  String get authEmailLabel => 'Имейл';

  @override
  String get authPasswordLabel => 'Парола';

  @override
  String get authConfirmPasswordLabel => 'Потвърди паролата';

  @override
  String get authEmailRequired => 'Имейлът е задължителен';

  @override
  String get authEmailInvalid => 'Моля, въведи валиден имейл';

  @override
  String get authPasswordRequired => 'Паролата е задължителна';

  @override
  String get authConfirmPasswordRequired => 'Моля, потвърди паролата си';

  @override
  String get authPasswordsDoNotMatch => 'Паролите не съвпадат';

  @override
  String get authForgotPassword => 'Забравена парола?';

  @override
  String get authImportNostrKey => 'Импортиране на ключ Nostr';

  @override
  String get authConnectSignerApp => 'Свържи приложение за подписване';

  @override
  String get authSignInWithAmber => 'Влез с Amber';

  @override
  String get authSignInWithBrowserExtension => 'Вход с разширение за браузър';

  @override
  String get authNip07ConnectionFailed =>
      'Неуспешно свързване с разширението на браузъра.';

  @override
  String get authNip07ExtensionNotFound =>
      'Не е открито разширение за браузър. Инсталирайте Alby, nos2x или друго съвместимо с NIP-07 разширение.';

  @override
  String get authSignInOptionsTitle => 'Опции за влизане';

  @override
  String get authInfoEmailPasswordTitle => 'Имейл и парола';

  @override
  String get authInfoEmailPasswordDescription =>
      'Влез с Divine акаунта си. Ако си се регистрирал с имейл и парола, използвай ги тук.';

  @override
  String get authInfoImportNostrKeyDescription =>
      'Вече имаш Nostr самоличност? Импортирай частния си nsec ключ от друг клиент.';

  @override
  String get authInfoSignerAppTitle => 'Подписващо приложение';

  @override
  String get authInfoSignerAppDescription =>
      'Свържи NIP-46 съвместим отдалечен подписващ агент като nsecBunker за по-добра сигурност на ключовете.';

  @override
  String get authInfoAmberTitle => 'Амбър';

  @override
  String get authInfoAmberDescription =>
      'Използвай Amber Signer на Android, за да управляваш Nostr ключовете си сигурно.';

  @override
  String get authInfoBrowserExtensionTitle => 'Разширение за браузър';

  @override
  String get authInfoBrowserExtensionDescription =>
      'Влезте чрез NIP-07 разширение за браузър като Alby или nos2x. Ключовете ви остават в разширението — Divine никога не ги вижда.';

  @override
  String get authSignInErrorInvalidCredentials =>
      'Грешен имейл или парола. Опитай отново.';

  @override
  String get authSignInErrorEmailNotVerified =>
      'Потвърди имейла си, преди да влезеш — провери входящата си поща за връзката.';

  @override
  String get authSignInErrorInvalidEmail =>
      'Това не изглежда като валиден имейл адрес.';

  @override
  String get authSignInErrorNetwork =>
      'Сървърът е недостъпен. Провери връзката си и опитай отново.';

  @override
  String get authSignInErrorGeneric => 'Нещо се обърка. Опитай отново.';

  @override
  String get authContinueWithApple => 'Продължи с Apple';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple => 'Продължи с Google или Apple';

  @override
  String get authContinueWithGoogle => 'Продължи с Google';

  @override
  String get authContinueWithNostr => 'Продължи с Nostr';

  @override
  String get authSocialSignInUnavailable =>
      'Този начин за вход не е наличен на това устройство.';

  @override
  String get authSocialMailboxCodeTitle => 'Провери имейла си';

  @override
  String get authSocialMailboxCodeBody =>
      'Току-що ти изпратихме код по имейл, за да потвърдим, че адресът е твой. Въведи го, за да завършиш влизането. Валиден е 5 минути.';

  @override
  String get authSocialMailboxCodeLabel => 'Код';

  @override
  String get authSocialMailboxCodeSubmit => 'Продължи';

  @override
  String get authSocialMailboxCodeInvalid =>
      'Кодът не става или е изтекъл. Провери го или се върни и започни отначало.';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'Вече има акаунт в Divine с този имейл. Влез с имейла и паролата си.';

  @override
  String get authSocialSignInEmailMissing =>
      'Трябва ни имейлът ти, за да създадем акаунта. Сподели го при входа или използвай имейл и парола.';

  @override
  String get authSocialSignInEmailNotVerified =>
      'Този имейл още не е потвърден. Потвърди го първо в Google или Apple и опитай отново.';

  @override
  String get authSignInOptionsHintPrefix =>
      'Не си сигурен как влезе последния път? ';

  @override
  String get authSignInOptionsHintCta => 'Виж всички опции за вход';

  @override
  String get authCreateAccountTitle => 'Създаване на акаунт';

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
  String get authContinueWithEmail => 'Продължи с имейл';

  @override
  String get authSkipConfirmTitle => 'Профил без резервно копие';

  @override
  String get authSkipConfirmRecommendEmail =>
      'Ако загубиш това устройство или изтриеш данните на приложението или браузъра, може да загубиш достъпа до профила си завинаги.';

  @override
  String get authRecoveryReminder =>
      'Докато имаш достъп до това устройство, можеш да добавиш имейл и парола в настройките.';

  @override
  String get authAddEmailPassword => 'Добави имейл и парола';

  @override
  String get authUseThisDeviceOnly => 'Използвай само това устройство';

  @override
  String get authCompleteRegistration => 'Завърши регистрацията си';

  @override
  String get authVerifying => 'Проверка...';

  @override
  String get authVerificationLinkSent =>
      'Изпратихме връзка за потвърждение на:';

  @override
  String get authClickVerificationLink =>
      'Натисни линка в имейла си, за да завършиш регистрацията.';

  @override
  String get authPleaseWaitVerifying =>
      'Изчакай, докато потвърдим имейла ти...';

  @override
  String get authWaitingForVerification => 'Чака се проверка';

  @override
  String get authOpenEmailApp => 'Отвори имейл приложението';

  @override
  String get authVerificationPinPrompt =>
      'Или въведи 6-цифрения код от имейла си';

  @override
  String get authVerificationPinFieldLabel => '6-цифрен код';

  @override
  String get authVerificationPinSubmit => 'Потвърди кода';

  @override
  String get authVerificationResendPrompt => 'Не го получи?';

  @override
  String get authVerificationResend => 'Изпрати отново';

  @override
  String authVerificationResendCooldown(String time) {
    return 'Изпрати отново след $time';
  }

  @override
  String get authVerificationResendFailed =>
      'Не успяхме да изпратим имейла отново. Опитай пак.';

  @override
  String get authVerificationResendExpired =>
      'Тази регистрация изтече. Започни отново, за да получиш нов код.';

  @override
  String get authVerificationResendUnavailable =>
      'Повторното изпращане не е налично в момента. Използвай 6-цифрения код от имейла, който вече ти изпратихме.';

  @override
  String get authVerificationPollingStopped =>
      'Спряхме да проверяваме вместо теб. Въведи 6-цифрения код от имейла си, за да завършиш влизането.';

  @override
  String get authWelcomeToDivine => 'Радваме се, че си в Divine!';

  @override
  String get authEmailVerified => 'Имейлът ти е потвърден.';

  @override
  String get authSigningYouIn => 'Вписваме те';

  @override
  String get authErrorTitle => 'Опа.';

  @override
  String get authVerificationFailed =>
      'Не успяхме да потвърдим имейла ти.\nОпитай пак.';

  @override
  String get authStartOver => 'Започни отначало';

  @override
  String get authEmailVerifiedLogin =>
      'Имейлът е потвърден! Влез, за да продължиш.';

  @override
  String get authVerificationLinkExpired =>
      'Тази връзка за потвърждение вече не е валидна.';

  @override
  String get authVerificationConnectionError =>
      'Не можем да потвърдим имейла. Провери връзката си и опитай пак.';

  @override
  String get authTryAgain => 'Опитай пак';

  @override
  String get authContactSupport => 'Свържи се с поддръжката';

  @override
  String authCouldNotOpenEmail(String email) {
    return 'Не може да се отвори $email';
  }

  @override
  String get authGeneratingConnection => 'Генериране на връзка...';

  @override
  String get authConnectedAuthenticating => 'Свързан! Удостоверява се...';

  @override
  String get authConnectionTimedOut =>
      'Времето за изчакване на връзката изтече';

  @override
  String get authApproveConnection =>
      'Увери се, че връзката е одобрена в приложението ти за подписване.';

  @override
  String get authConnectionCancelled => 'Връзката е отменена';

  @override
  String get authConnectionCancelledMessage => 'Връзката беше прекратена.';

  @override
  String get authConnectionFailed => 'Връзката е неуспешна';

  @override
  String get authUnknownError => 'Възникна неизвестна грешка.';

  @override
  String get authNostrConnectStartFailed =>
      'Не успяхме да се свържем с приложението за подписване. Провери връзката си и опитай пак.';

  @override
  String get authNostrConnectInvalidSession =>
      'Тази връзка вече не е валидна. Започни нова.';

  @override
  String get authNostrConnectSetupFailed =>
      'Почти готово — не успяхме да завършим влизането ти. Опитай пак.';

  @override
  String get authUrlCopied => 'URL адресът е копиран в клипборда';

  @override
  String get authConnectToDivine => 'Свържи се с Divine';

  @override
  String get authPasteBunkerUrl => 'Постави bunker:// URL';

  @override
  String get authBunkerUrlHint => 'bunker:// URL';

  @override
  String get authInvalidBunkerUrl =>
      'Невалиден Bunker URL. Трябва да започва с bunker://';

  @override
  String get authScanSignerApp =>
      'Сканирай с приложението си за подписване, за да се свържеш.';

  @override
  String authWaitingForConnection(int seconds) {
    return 'Изчаква се връзка... ${seconds}s';
  }

  @override
  String get authCopyUrl => 'Копирай URL';

  @override
  String get authShare => 'Сподели';

  @override
  String get authAddBunker => 'Добави Bunker';

  @override
  String get authCompatibleSignerApps => 'Съвместими приложения за подписване';

  @override
  String get authFailedToConnect => 'Неуспешно свързване';

  @override
  String get authResetPasswordTitle => 'Нулиране на парола';

  @override
  String get authResetPasswordSubtitle =>
      'Въведи новата си парола. Трябва да е поне 8 знака.';

  @override
  String get authNewPasswordLabel => 'Нова парола';

  @override
  String get authConfirmNewPasswordLabel => 'Потвърди новата парола';

  @override
  String get authPasswordTooShort => 'Паролата трябва да е поне 8 знака';

  @override
  String get authPasswordTooWeak =>
      'Тази парола се отгатва твърде лесно. Използвай поне 8 знака и избягвай често срещани пароли.';

  @override
  String get authPasswordResetSuccess => 'Паролата е сменена. Влез отново.';

  @override
  String get authPasswordResetFailed => 'Неуспешно нулиране на паролата';

  @override
  String get authUnexpectedError => 'Стана неочаквана грешка. Опитай пак.';

  @override
  String get authUpdatePassword => 'Актуализиране на паролата';

  @override
  String get authSecureAccountTitle => 'Защитен акаунт';

  @override
  String get authUnableToAccessKeys =>
      'Няма достъп до ключовете ти. Опитай пак.';

  @override
  String get authRegistrationFailed => 'Регистрацията не мина';

  @override
  String get authRegistrationComplete =>
      'Регистрацията е готова. Провери имейла си.';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail =>
      'Не успяхме да изпратим имейл за нулиране.';

  @override
  String get authSending => 'Изпращаме...';

  @override
  String get authSignInButton => 'Вход';

  @override
  String get authVerificationErrorTimeout =>
      'Потвърждението изтече. Опитай да се регистрираш отново.';

  @override
  String get authVerificationErrorMissingCode =>
      'Потвърждението не мина - липсва код за оторизация.';

  @override
  String get authVerificationErrorPollFailed =>
      'Потвърждението не мина. Опитай пак.';

  @override
  String get authVerificationErrorNetworkExchange =>
      'Мрежова грешка при влизане. Опитай пак.';

  @override
  String get authVerificationErrorOAuthExchange =>
      'Потвърждението не мина. Опитай да се регистрираш отново.';

  @override
  String get authVerificationErrorSignInFailed =>
      'Входът не мина. Опитай да влезеш ръчно.';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'Този имейл вече е регистриран. Влез вместо това.';

  @override
  String get authVerificationErrorPinInvalid =>
      'Този код не съвпада. Провери го отново и опитай пак.';

  @override
  String get authVerificationErrorPinExpired =>
      'Този код е изтекъл. Натисни Изпрати отново, за да получиш нов.';

  @override
  String get authVerificationErrorPinLocked =>
      'Твърде много опити. Натисни Изпрати отново, за да получиш нов код.';

  @override
  String get authVerificationErrorPinFailed =>
      'Не успяхме да потвърдим този код. Опитай пак.';

  @override
  String get authVerificationErrorPinUnavailable =>
      'Въвеждането на код не е налично в момента. Натисни връзката в имейла си или изпрати отново, за да получиш нова.';

  @override
  String get shareSheetSave => 'Запази';

  @override
  String get shareSheetRemoveFromSaved => 'Премахни от запазени';

  @override
  String get shareSheetSaveToGallery => 'Запази в галерията';

  @override
  String get shareSheetSaveWithWatermark => 'Запази с воден знак';

  @override
  String get dmVideoUnavailable => 'Видеото не можа да се отвори';

  @override
  String get dmVideoSent => 'Видеото е изпратено';

  @override
  String get dmVideoSendFailed => 'Видеото не можа да се изпрати';

  @override
  String get dmVideoSendConnectionLost =>
      'Връзката ти прекъсна по време на изпращането. Опитай пак.';

  @override
  String get dmDraftSendConnectionLost =>
      'Връзката ти прекъсна по време на изпращането на черновата. Опитай пак.';

  @override
  String get dmVideoSendServerError =>
      'Сървърът ни се спъна. Опитай пак след малко.';

  @override
  String get dmDraftSendServerError =>
      'Сървърът ни се спъна при изпращането на черновата. Опитай пак след малко.';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'Това видео е твърде голямо за изпращане. Избери такова под $maxMegabytes MB';
  }

  @override
  String get dmAttachClipFromLibrary => 'Клип от библиотеката ти';

  @override
  String get dmAttachVideoFromGallery => 'Видео от галерията ти';

  @override
  String get dmAttachDraftFromLibrary => 'Чернова от библиотеката ти';

  @override
  String get dmDraftPickerTitle => 'Добави чернова';

  @override
  String get dmComposerShowEmoji => 'Покажи емоджита';

  @override
  String get dmComposerShowKeyboard => 'Покажи клавиатурата';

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
  String get dmAttachRecordVideo => 'Запиши видео';

  @override
  String get dmComposerAttachmentVideo => 'Видео';

  @override
  String get dmComposerAttachmentDraft => 'Чернова';

  @override
  String get dmAttachSticker => 'Добави стикер';

  @override
  String get dmSticker => 'Стикер';

  @override
  String dmStickerLabel(String name) {
    return 'Стикер: $name';
  }

  @override
  String get dmShareNoticeTitle => 'Могат да използват това, което изпращаш';

  @override
  String get dmClipBadge => 'Клип';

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
  String get dmClipChecking => 'Проверяваме дали клипът е заснет с Divine…';

  @override
  String get dmClipNotVerified =>
      'Не успяхме да потвърдим, че е заснет с камерата на Divine, затова не е добавен към клиповете ти.';

  @override
  String get dmClipCheckUnavailable =>
      'Не можем да проверим клипа в момента. Опитай пак след малко.';

  @override
  String get dmPendingVideoWaiting => 'Изчакване…';

  @override
  String get dmPendingVideoPreparing => 'Подготовка…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'Качване $percent';
  }

  @override
  String get dmPendingVideoSending => 'Изпращане…';

  @override
  String get dmPendingVideoRemove => 'Премахни';

  @override
  String dmPendingVideoSemantics(String percent) {
    return 'Изпращане на видео, $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics => 'Видеото не беше изпратено';

  @override
  String get dmClipNotVerifiedWarning =>
      'Не успяхме да потвърдим, че клипът е заснет с камерата на Divine, затова няма да могат да го добавят към клиповете си.';

  @override
  String get dmClipSendAnyway => 'Изпрати въпреки това';

  @override
  String get dmClipNotVerifiedOutcome =>
      'Един клип не можа да бъде потвърден. Отвори чата, за да го изпратиш въпреки това.';

  @override
  String get dmPendingClipNotVerifiedSemantics => 'Клипът още не е изпратен';

  @override
  String get dmAttachReuseNotice =>
      'Могат да добавят това, което изпращаш, към клиповете си и да го публикуват, като те посочат.';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Изпратени $sent от $total клипа. Останалите не минаха.',
      one: 'Изпратен $sent от $total клип. Останалите не минаха.',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => 'Запази видео';

  @override
  String get shareSheetAddToClips => 'Добави към клипове';

  @override
  String get shareSheetNameClipTitle => 'Дай име на този клип';

  @override
  String get shareSheetNameClipSubtitle =>
      'Избери име, което ще разпознаеш в библиотеката си.';

  @override
  String get shareSheetClipTitleLabel => 'Заглавие на клипа';

  @override
  String get shareSheetSaveClip => 'Запази клипа';

  @override
  String shareSheetSavedClipToClips(String title) {
    return '„$title“ е запазен в клиповете';
  }

  @override
  String get shareSheetUntitledClip => 'Клип без заглавие';

  @override
  String get shareSheetAddToClipsFailed => 'Не можа да се добави към клипове';

  @override
  String get remixBlockedByCreator => 'Този автор не позволява ремикси.';

  @override
  String get remixConsentCheckFailed =>
      'Не успяхме да проверим дали това видео може да се ремиксира. Опитай отново.';

  @override
  String get remixStartFailed =>
      'Не успяхме да започнем ремикса. Опитай отново.';

  @override
  String get remixNoCameraProofTitle => 'Липсва доказателство от камерата';

  @override
  String get remixNoCameraProofBody =>
      'Не намерихме C2PA доказателство, че това видео е заснето с камерата на Divine. Без него видеото не може да се ремиксира или да се добави към клиповете ти.';

  @override
  String get libraryClipNoCameraProof =>
      'Не намерихме C2PA доказателство, че този клип е заснет с камерата на Divine. Без него не можеш да го използваш. Клипът остава в библиотеката ти.';

  @override
  String get libraryClipsNoCameraProof =>
      'Не намерихме C2PA доказателство, че някои от тези клипове са заснети с камерата на Divine. Премахнахме ги от избора ти. Те остават в библиотеката ти.';

  @override
  String get remixSettingSaveFailed =>
      'Настройката ти за ремикси не можа да се обнови. Опитай пак.';

  @override
  String get remixSettingAllowTitle =>
      'Позволи на другите да ремиксират моите видеа';

  @override
  String get remixSettingAllowSubtitle =>
      'Другите могат да използват твоите видеа като клипове в своите публикации.';

  @override
  String videoMetadataClipCreditRow(String name) {
    return 'Използва клип от $name';
  }

  @override
  String get metadataRemixAction => 'Ремиксирай';

  @override
  String get remixWebAppNudge => 'Ремиксирането става в приложението Divine.';

  @override
  String get remixWebGetTheApp => 'Изтегли приложението';

  @override
  String get metadataRemixesLabel => 'Ремикси';

  @override
  String get metadataReportRemix => 'Докладвай този ремикс';

  @override
  String get shareSheetAddToList => 'Добави към списъка';

  @override
  String get shareSheetCopy => 'Копие';

  @override
  String get shareSheetShareVia => 'Сподели чрез';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'Събитие JSON';

  @override
  String get shareSheetEventId => 'ID на събитието';

  @override
  String get shareSheetMoreActions => 'Още действия';

  @override
  String get shareSheetCrosspost => 'Публикувай кръстосано';

  @override
  String get crosspostSheetTitle => 'Кръстосано публикуване на това видео';

  @override
  String get crosspostSheetSubtitle =>
      'Изпрати го до свързаните си платформи. Публикуването може да отнеме няколко минути.';

  @override
  String get crosspostStarted =>
      'Публикуване в другите платформи във фонов режим.';

  @override
  String get crosspostSubmit => 'Публикувай кръстосано';

  @override
  String get crosspostStatusQueued => 'В опашката';

  @override
  String get crosspostStatusUploading => 'Качва се';

  @override
  String get crosspostStatusProcessing => 'Обработва се';

  @override
  String get crosspostStatusPosted => 'Публикувано';

  @override
  String get crosspostStatusFailed => 'Неуспешно';

  @override
  String get crosspostStatusSkipped => 'Пропуснато';

  @override
  String get crosspostStatusNeedsReauth => 'Изисква повторно свързване';

  @override
  String get crosspostViewPost => 'Виж публикацията';

  @override
  String crosspostReconnectPrompt(String platform) {
    return 'Свържи отново $platform в настройките за кръстосано публикуване, за да продължиш да публикуваш.';
  }

  @override
  String get crosspostReconnect => 'Свържи отново';

  @override
  String get crosspostErrorNotOwner =>
      'Само твои видеа могат да се публикуват кръстосано.';

  @override
  String get crosspostErrorNotEligible =>
      'Това видео не може да се публикува кръстосано.';

  @override
  String get crosspostErrorNotConnected => 'Тази платформа не е свързана.';

  @override
  String get crosspostErrorUnauthorized =>
      'Свържи отново акаунта си и опитай пак.';

  @override
  String get crosspostErrorNetwork =>
      'Не успяхме да достигнем услугата за кръстосано публикуване. Опитай пак след малко.';

  @override
  String get crosspostFailedGeneric => 'Кръстосаното публикуване не успя.';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform: $reason';
  }

  @override
  String get crosspostStillWorking =>
      'Още се работи. Можеш да затвориш това — публикуването продължава във фонов режим.';

  @override
  String get crosspostDone => 'Готово';

  @override
  String get watermarkDownloadSavedToCameraRoll => 'Запазено в галерията';

  @override
  String get watermarkDownloadShare => 'Сподели';

  @override
  String get watermarkDownloadDone => 'Готово';

  @override
  String get watermarkDownloadPhotosAccessNeeded =>
      'Необходим е достъп до снимки';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      'За да запазваш видеа, дай достъп до снимките в настройките.';

  @override
  String get watermarkDownloadOpenSettings => 'Отвори Настройки';

  @override
  String get watermarkDownloadNotNow => 'Не сега';

  @override
  String get watermarkDownloadFailed => 'Неуспешно изтегляне';

  @override
  String get watermarkDownloadDismiss => 'Отхвърляне';

  @override
  String get watermarkDownloadStageDownloading => 'Изтегляне на видео';

  @override
  String get watermarkDownloadStageWatermarking => 'Добавяне на воден знак';

  @override
  String get watermarkDownloadStageSaving => 'Запазване в галерията';

  @override
  String get watermarkDownloadStageDownloadingDesc =>
      'Видеото се извлича от мрежата...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'Добавя се воден знак Divine...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'Видеото с воден знак се запазва в галерията...';

  @override
  String get instagramStoryShareOpening => 'Отваряне на Instagram';

  @override
  String get instagramStoryShareFailed => 'Споделянето в Instagram не мина';

  @override
  String get shareMenuBookmarks => 'Отметки';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    return '$count налични списъка за следване';
  }

  @override
  String get peopleListsAddToList => 'Добави към списъка';

  @override
  String get peopleListsEmptyTitle => 'Още няма списъци';

  @override
  String get peopleListsEmptySubtitle =>
      'Създай списък, за да започнеш да групираш хора.';

  @override
  String get peopleListsNewListTitle => 'Нов списък';

  @override
  String get peopleListsRouteTitle => 'Списък с хора';

  @override
  String get peopleListsListNameLabel => 'Име на списък';

  @override
  String get peopleListsListNameHint => 'Близки приятели';

  @override
  String get peopleListsCreateButton => 'Създай';

  @override
  String get peopleListsAddPeopleTitle => 'Добави хора';

  @override
  String get peopleListsAddPeopleTooltip => 'Добави хора';

  @override
  String get peopleListsAddPeopleSemanticLabel => 'Добави хора към списъка';

  @override
  String get peopleListsListNotFoundTitle => 'Списъкът не е намерен';

  @override
  String get peopleListsListNotFoundSubtitle =>
      'Списъкът не е намерен. Може да е изтрит.';

  @override
  String get peopleListsListDeletedSubtitle => 'Този списък може да е изтрит.';

  @override
  String get peopleListsNoPeopleTitle => 'Няма хора в този списък';

  @override
  String get peopleListsNoPeopleSubtitle => 'Добави някого, за да започнеш';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'Още няма видеа';

  @override
  String get peopleListsNoVideosSubtitle =>
      'Видеата от хората в списъка ще се появят тук';

  @override
  String get peopleListsFailedToLoadVideos => 'Не успяхме да заредим видеата';

  @override
  String get peopleListsVideoNotAvailable => 'Видеото не е налично';

  @override
  String get peopleListsErrorLoadingVideos => 'Грешка при зареждане на видеа';

  @override
  String get peopleListsNoPeopleToAdd => 'Няма налични хора за добавяне.';

  @override
  String peopleListsAddToListName(String name) {
    return 'Добави към $name';
  }

  @override
  String get peopleListsAddPeopleError =>
      'Не успяхме да заредим хората. Опитай пак.';

  @override
  String get peopleListsAddPeopleRetry => 'Опитай пак';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'В $count списъка',
      one: 'В 1 списък',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return 'Да премахнем $name?';
  }

  @override
  String get peopleListsRemoveConfirmBody =>
      'Те ще бъдат премахнати от този списък.';

  @override
  String get peopleListsRemove => 'Премахни';

  @override
  String peopleListsRemovedFromList(String name) {
    return 'Премахнато $name от списъка';
  }

  @override
  String get peopleListsUndo => 'Отмяна';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return 'Профил на $name. Натисни дълго, за да премахнеш.';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return 'Виж профила на $name';
  }

  @override
  String get shareMenuEditVideo => 'Редактиране на видео';

  @override
  String get shareMenuDeleteVideo => 'Изтрий видеото';

  @override
  String shareMenuVideoCount(int count) {
    return '$count видеа';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'Това ще изтрие за постоянно това видео от Divine. Може още да се вижда в Nostr клиенти на трети страни, които използват други релета.';

  @override
  String get shareMenuCancel => 'Отказ';

  @override
  String get shareMenuDelete => 'Изтрий';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      'Изтриването още не е готово. Опитай пак след малко.';

  @override
  String get shareMenuDeleteFailedNotOwner =>
      'Можеш да триеш само собствените си видеа.';

  @override
  String get shareMenuDeleteFailedNotAuthenticated =>
      'Влез отново, после пробвай да изтриеш.';

  @override
  String get shareMenuDeleteFailedCouldNotSign =>
      'Не успяхме да подпишем заявката за изтриване. Опитай пак.';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'Релето не прие тази заявка за изтриване. Опитай пак след малко.';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'Не можем да достигнем релето. Провери връзката си и опитай пак.';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      'Изтрито. Не всички релета потвърдиха, така че може още да се вижда в други приложения.';

  @override
  String get shareMenuDeleteFailedGeneric =>
      'Не успяхме да изтрием това видео. Опитай пак.';

  @override
  String get shareMenuUpdate => 'Актуализация';

  @override
  String get shareMenuChangeCover => 'Смяна на корицата';

  @override
  String get shareMenuVideoUpdated => 'Видеото е обновено';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count покани за сътрудници не бяха изпратени.',
      one: '1 покана за сътрудник не беше изпратена.',
    );
    return 'Видеото е актуализирано, но $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated => 'Влез отново и опитай пак.';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      'Това видео няма възпроизводим източник, затова не може да се редактира.';

  @override
  String get videoUpdateErrorCouldNotSign =>
      'Промяната не можа да бъде подписана. Опитай пак.';

  @override
  String get videoUpdateErrorPublishRejected =>
      'Релето не прие промяната. Опитай пак след малко.';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'Това видео е променено на друго устройство и вече има твърде много етикети или хора, които сътрудничат. Отвори го отново и махни някои.';

  @override
  String get videoUpdateErrorGeneric =>
      'Това видео не можа да бъде обновено. Опитай пак.';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => 'Да изтрием видеото?';

  @override
  String get shareMenuDeleteCleanupInProgress => 'Премахване на видеото…';

  @override
  String get shareMenuDeleteCleanupConfirmed => 'Видеото е изтрито.';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      'Видеото е изтрито. Може да отнеме малко време, докато изчезне отвсякъде.';

  @override
  String get shareMenuDeleteCleanupFailed =>
      'Видеото е изтрито. Някои копия може все още да са достъпни.';

  @override
  String get authSessionExpired => 'Сесията ти изтече. Влез отново.';

  @override
  String get authAccountRestoreFailed =>
      'Не успяхме да отключим този акаунт на това устройство. Влез отново.';

  @override
  String get authSignInFailed => 'Входът не мина. Опитай пак.';

  @override
  String get webAuthNotSupportedSecureMode =>
      'Уеб удостоверяването не се поддържа в защитен режим. Използвай мобилното приложение, за да управляваш ключовете си сигурно.';

  @override
  String get webAuthEnterBunkerUri => 'Въведи Bunker URI';

  @override
  String get webAuthConnectTitle => 'Свържи се с Divine';

  @override
  String get webAuthChooseMethod =>
      'Избери предпочитания Nostr метод за удостоверяване';

  @override
  String get webAuthBrowserExtension => 'Разширение за браузър';

  @override
  String get webAuthRecommended => 'ПРЕПОРЪЧВА СЕ';

  @override
  String get webAuthNsecBunker => 'Nsec бункер';

  @override
  String get webAuthConnectRemoteSigner => 'Свържи отдалечен подписващ';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'Поставяне от клипборда';

  @override
  String get webAuthConnectToBunker => 'Свържи се с Bunker';

  @override
  String get webAuthNewToNostr => 'Нов си в Nostr?';

  @override
  String get webAuthNostrHelp =>
      'Инсталирай браузър разширение като Alby или nos2x за най-лесното изживяване, или използвай nsec bunker за сигурно отдалечено подписване.';

  @override
  String get soundsTitle => 'Звуци';

  @override
  String get soundsSearchHint => 'Звуци за търсене...';

  @override
  String get soundsSearchResults => 'Резултати от търсенето';

  @override
  String get soundsNoSoundsFound => 'Няма намерени звуци';

  @override
  String get soundsNoSoundsFoundDescription => 'Пробвай с друго търсене';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Намерени са $count звука',
      one: 'Намерен е $count звук',
      zero: 'Няма намерени звуци',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'Запазен в Звуци';

  @override
  String get soundsAlreadySavedToLibrary => 'Вече е в Звуци';

  @override
  String get soundsSavedEmptyTitle => 'Все още няма запазени звуци';

  @override
  String get soundsSavedEmptyDescription =>
      'Отвори звука на някое видео и натисни Запази, за да го пазиш тук.';

  @override
  String get soundsAddSound => 'Добави звук';

  @override
  String get soundsAddSoundHint => 'Импортирай файл или запиши звук';

  @override
  String get soundsAddSharePublicly => 'Сподели публично';

  @override
  String get soundsAddPromptDescription =>
      'Избери аудиофайл или запиши звук. Запази го лично в Моите звуци или го сподели, за да може всеки в Divine да го използва.';

  @override
  String get soundsRecordAction => 'Запиши звук';

  @override
  String get soundsRecordAgainAction => 'Запиши отново';

  @override
  String soundsRecordingTitle(String dateTime) {
    return 'Запис $dateTime';
  }

  @override
  String get soundsRecordPermissionBody =>
      'Разреши достъп до микрофона, за да запишеш звук.';

  @override
  String get soundsRecordFailed => 'Записът не успя. Опитай пак.';

  @override
  String get soundsShareTitleRequiredHint =>
      'Дай заглавие на звука, за да го споделиш.';

  @override
  String get soundsShareCoverLabel => 'Корица';

  @override
  String get soundsShareCoverDescription =>
      'По избор. Хората я виждат до звука ти, когато избират звук.';

  @override
  String get soundsShareCoverAdd => 'Добави корица';

  @override
  String get soundsShareCoverReplace => 'Замени';

  @override
  String get soundsShareCoverRemove => 'Премахни корицата';

  @override
  String get soundsShareCoverSheetTitle => 'Корица на звука';

  @override
  String get soundsImportUnsupportedFormat =>
      'Този тип файл не се поддържа. Опитай с MP3, M4A, AAC, WAV или FLAC.';

  @override
  String get soundsImportUnreadable => 'Този аудиофайл не можа да се прочете.';

  @override
  String get soundsAddSilent =>
      'В този звук нищо не се чува, затова не може да се добави.';

  @override
  String get soundsImportAccountChanged =>
      'Акаунтът беше сменен, затова звукът не беше добавен.';

  @override
  String get soundsRemoveSavedSound => 'Премахни звука';

  @override
  String get savedSoundSaveAction => 'Запази';

  @override
  String get savedSoundPausePreviewAction => 'Пауза на визуализацията';

  @override
  String get savedSoundResumePreviewAction => 'Продължи визуализацията';

  @override
  String get savedSoundDetailsSheetTitle => 'Детайли за звука';

  @override
  String get savedSoundRemoveConfirmTitle => 'Да премахнем ли този звук?';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'Изчезва от библиотеката ти, но можеш да го запазиш отново от всяко видео, което го използва.';

  @override
  String get soundsRemovedFromLibrary => 'Премахнат от Звуци';

  @override
  String get soundsSaveFailed => 'Този звук не можа да се запази. Опитай пак.';

  @override
  String get soundsRemoveFailed =>
      'Този звук не можа да се премахне. Опитай пак.';

  @override
  String get soundSyncStatusFailed =>
      'Звуците ви не бяха синхронизирани. Ще опитаме пак.';

  @override
  String get soundSyncStatusLocked =>
      'Синхронизираната ви библиотека не може да се отключи на това устройство.';

  @override
  String get profileTitle => 'Профил';

  @override
  String get profileMoreOptions => 'Още опции';

  @override
  String profileBlockedUser(String name) {
    return 'Блокиран $name';
  }

  @override
  String profileUnblockedUser(String name) {
    return 'Отблокиран $name';
  }

  @override
  String profileUnfollowedUser(String name) {
    return 'Вече не следваш $name';
  }

  @override
  String get profileVideosLoadFailedTitle =>
      'Видеата ти не можаха да се заредят';

  @override
  String get profileVideosLoadFailedOtherTitle =>
      'Видеата не можаха да се заредят';

  @override
  String get profileVideosLoadFailedSubtitle =>
      'Провери връзката си и опитай отново.';

  @override
  String get profileVideosLoadFailedRetry => 'Опитай пак';

  @override
  String get profileFeedLoadMoreError =>
      'Още видеа не можаха да се заредят. Дръпни надолу за обновяване.';

  @override
  String get notificationsTabAll => 'Всички';

  @override
  String get notificationsTabLikes => 'Харесвания';

  @override
  String get notificationsTabComments => 'Коментари';

  @override
  String get notificationsTabFollows => 'Следва';

  @override
  String get notificationsTabReposts => 'Репостове';

  @override
  String get notificationsFailedToLoad => 'Не успяхме да заредим известията';

  @override
  String get notificationsRetry => 'Опитай пак';

  @override
  String get notificationsRefreshError =>
      'Неуспешно обновяване — показва се наличното';

  @override
  String get notificationsUnreadPrefix => 'Непрочетено известие';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count непрочетени известия',
      one: '1 непрочетено известие',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return 'Виж профила на $displayName';
  }

  @override
  String get notificationsViewProfilesSemanticLabel => 'Преглед на профили';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return 'Миниатюра на видео за $title';
  }

  @override
  String get notificationsVideoThumbnail => 'Миниатюра на видео';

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
  String get notificationsVideoUnavailable => 'Видеото е недостъпно';

  @override
  String get feedFailedToLoadVideos => 'Не успяхме да заредим видеата';

  @override
  String get feedRetry => 'Опитай пак';

  @override
  String get feedNoFollowedUsers =>
      'Още не следваш никого.\nПоследвай някого, за да виждаш видеата му тук.';

  @override
  String get feedModeForYou => 'За теб';

  @override
  String get feedModeNew => 'Ново';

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
  String get feedModeFollowing => 'Следвани';

  @override
  String get feedModeClassics => 'Класики';

  @override
  String feedModeSemanticLabel(String label) {
    return 'Режим на емисията: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return 'Автор на видеото: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => 'Аватар на автора';

  @override
  String get userAvatarLabel => 'Аватар на профила';

  @override
  String userAvatarNamedLabel(String name) {
    return 'Аватар на $name';
  }

  @override
  String get feedFilteredTitle => 'Не останаха видеа за показване';

  @override
  String get feedHiddenCamera =>
      'Настройките ти показват само видеа, за които сме потвърдили, че са заснети с камера. За тези видеа не успяхме да го потвърдим.';

  @override
  String get feedHiddenHost =>
      'Виждаш само видеа, хостнати от Divine. Тези се хостват другаде.';

  @override
  String get feedHiddenShape =>
      'Виждаш само квадратни видеа. Тези са с друга форма.';

  @override
  String get feedHiddenLabels =>
      'Филтрите за съдържание и безопасност скриха видеа тук.';

  @override
  String get feedHiddenBlocked =>
      'Настройките за блокиране или заглушаване скриха видеа тук.';

  @override
  String get feedHiddenUnavailable =>
      'Тези видеа вече не са налични или не могат да се възпроизведат на това устройство. Пробвай друг фийд.';

  @override
  String get feedReviewSettings => 'Прегледай настройките';

  @override
  String get feedForYouEmpty =>
      'Твоят фийд „За теб“ е празен.\nРазгледай видеа и последвай творци, за да го оформиш.';

  @override
  String get feedFollowingNothingNew =>
      'Няма нищо ново от хората, които следваш.\nНамери още творци, които ти допадат, и ги последвай.';

  @override
  String get feedFollowingAllSeen =>
      'Всичко е видяно.\nВече видя всички видеа от хората, които следваш.';

  @override
  String get feedFollowingShowSeen => 'Гледай ги отново';

  @override
  String get feedLatestEmpty => 'Още няма нови видеа.\nПровери пак скоро.';

  @override
  String get feedClassicEmpty => 'Още няма класики.\nПровери пак скоро.';

  @override
  String get feedExploreVideos => 'Разгледай видеа';

  @override
  String get feedLoadingMore => 'Зареждане на още видеа…';

  @override
  String get feedRefreshed => 'Емисията е опреснена';

  @override
  String get uploadUploadingVideo => 'Качва се видео';

  @override
  String get postPublishConfirmationTitle => 'Публикувано в профила ти';

  @override
  String get postPublishConfirmationView => 'Виж';

  @override
  String get postPublishConfirmationShare => 'Сподели';

  @override
  String get postPublishConfirmationThumbnailLabel =>
      'Миниатюра на видеото, което току-що публикува';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return 'Да пратим ли този луп и в $platforms?';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return 'Публикувай веднъж, появи се и в $platform.';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return 'Отива в $platforms автоматично.';
  }

  @override
  String get userSearchNoResults => 'Няма намерени потребители';

  @override
  String get userPickerFilterByNameHint => 'Филтриране по име...';

  @override
  String get userPickerSearchByNameHint => 'Търсене по име...';

  @override
  String get userPickerClearSearchSemantics => 'Изчистване на търсенето';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$name вече е добавен';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return 'Избери $name';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return 'Премахни $name';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'Твоите хора са някъде там';

  @override
  String get userPickerEmptyFollowListBody =>
      'Последвай хора, с които си на една вълна. Когато те последват обратно, ще сте готови за колаборации.';

  @override
  String get userPickerGoBack => 'Върни се назад';

  @override
  String get userPickerTypeNameToSearch => 'Въведи име за търсене';

  @override
  String get userPickerUnavailable =>
      'Търсенето на потребители не е налично. Опитай пак по-късно.';

  @override
  String get userPickerSearchFailedTryAgain => 'Търсенето не мина. Опитай пак.';

  @override
  String get forgotPasswordTitle => 'Нулиране на парола';

  @override
  String get forgotPasswordDescription =>
      'Въведи имейл адреса си и ще ти изпратим линк за възстановяване на паролата.';

  @override
  String get forgotPasswordEmailLabel => 'Имейл адрес';

  @override
  String get forgotPasswordCancel => 'Отказ';

  @override
  String get forgotPasswordSendLink => 'Връзка за нулиране на имейл';

  @override
  String get ageVerificationContentWarning => 'Предупреждение за съдържание';

  @override
  String get ageVerificationTitle => 'Проверка на възрастта';

  @override
  String get ageVerificationAdultDescription =>
      'Това съдържание е маркирано като потенциално съдържание за възрастни. Трябва да си на 18 или повече, за да го видиш.';

  @override
  String get ageVerificationCreationDescription =>
      'За да използваш камерата и да създаваш съдържание, трябва да си на 16 или повече.';

  @override
  String get ageVerificationAdultQuestion => 'На 18 или повече ли си?';

  @override
  String get ageVerificationCreationQuestion => 'На 16 или повече ли си?';

  @override
  String get ageVerificationNo => 'Не';

  @override
  String get ageVerificationYes => 'Да';

  @override
  String get navHome => 'Начало';

  @override
  String get navExplore => 'Разгледай';

  @override
  String get navInbox => 'Входяща кутия';

  @override
  String get navProfile => 'Профил';

  @override
  String get navProfileLongPressHint => 'докладване на грешка';

  @override
  String get navMyProfile => 'Моят профил';

  @override
  String get navNotifications => 'Известия';

  @override
  String get navOpenCamera => 'Отвори камерата';

  @override
  String get navExploreClassics => 'Класика';

  @override
  String get navExploreTrending => 'Тенденция';

  @override
  String get navExploreForYou => 'За теб';

  @override
  String get navExploreLists => 'Списъци';

  @override
  String get routeErrorTitle => 'Грешка';

  @override
  String get routeInvalidHashtag => 'Невалиден хаштаг';

  @override
  String get routeInvalidConversationId =>
      'Невалиден идентификатор на разговор';

  @override
  String get routeInvalidRequestId => 'Невалиден ID на заявката';

  @override
  String get routeInvalidListId => 'Невалиден идентификатор на списък';

  @override
  String get routeInvalidUserId => 'Невалиден потребителски идентификатор';

  @override
  String get routeInvalidVideoId => 'Невалиден идентификатор на видео';

  @override
  String get routeInvalidSoundId => 'Невалиден идентификатор на звука';

  @override
  String get routeInvalidQuestion => 'Невалиден линк към въпрос';

  @override
  String get routeInvalidCategory => 'Невалидна категория';

  @override
  String get routeNoVideosToDisplay => 'Няма видеа за показване';

  @override
  String get routeGoHome => 'Към началото';

  @override
  String get routeInvalidProfileId => 'Невалиден ID на потребителския профил';

  @override
  String get routeUnknownPath => 'Тази страница не е налична в приложението.';

  @override
  String get routeDefaultListName => 'Списък';

  @override
  String get supportTitle => 'Център за поддръжка';

  @override
  String get supportContactSupport => 'Свържи се с поддръжката';

  @override
  String get supportAppealEmailSubject => 'Обжалване на решение за акаунт';

  @override
  String get supportAppealEmailBody =>
      'Моля да преразгледате решението за моя акаунт.\n\nПотребителско име (по избор)\n\nКакво се случи';

  @override
  String get supportContactSupportSubtitle =>
      'Започни разговор или прегледай минали съобщения';

  @override
  String get supportReportBug => 'Докладване за грешка';

  @override
  String get supportReportBugSubtitle => 'Технически проблеми с приложението';

  @override
  String get supportRequestFeature => 'Заявка за функция';

  @override
  String get supportRequestFeatureSubtitle =>
      'Предложи подобрение или нова функция';

  @override
  String get supportSaveLogs => 'Запази логове';

  @override
  String get supportSaveLogsSubtitle =>
      'Експортирай логовете във файл за ръчно изпращане';

  @override
  String get supportClearLogs => 'Изчисти логовете';

  @override
  String get supportClearLogsSubtitle =>
      'Изчисти записаните логове и започни отначало';

  @override
  String get supportClearLogsConfirmTitle =>
      'Да се изчистят ли записаните логове?';

  @override
  String get supportClearLogsConfirmButton => 'Изчисти';

  @override
  String get supportLogsCleared => 'Логовете са изчистени';

  @override
  String get supportFaq => 'ЧЗВ';

  @override
  String get supportFaqSubtitle => 'Често задавани въпроси и отговори';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle =>
      'Помагаме на родители и тийнейджъри да изградят здравословни навици онлайн';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle =>
      'Как управляваме профилите според възрастта';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle => 'Научи за проверката и автентичността';

  @override
  String get supportLoginRequired => 'Влез, за да се свържеш с поддръжката';

  @override
  String get supportExportingLogs => 'Логовете се експортират...';

  @override
  String get supportExportLogsFailed => 'Не успяхме да експортираме логовете';

  @override
  String get supportNoLogsToExport =>
      'Все още няма логове — започват отначало при всяко стартиране на приложението. Възпроизведи проблема и се върни, без да рестартираш приложението.';

  @override
  String get supportExportLogsUnconfirmed =>
      'Логовете са предадени. Провери приложението, в което ги сподели.';

  @override
  String supportLogsSavedTo(String path) {
    return 'Логовете са запазени в $path';
  }

  @override
  String get supportRevealLogsAction => 'Покажи в папка';

  @override
  String get supportCouldNotOpenMessages =>
      'Не можах да отворя съобщения за поддръжка';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return 'Не може да се отвори $pageName';
  }

  @override
  String get reportWhyReporting => 'Защо подаваш сигнал за това съдържание?';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Divine ще преглежда сигналите за съдържание до 24 часа и при нужда ще премахва съдържание или ще блокира акаунта, който го е публикувал.';

  @override
  String get reportPrivateNotice =>
      'Този сигнал се изпраща поверително до екипа по модерация на Divine. Не се публикува.';

  @override
  String get reportIncludeMessageTitle => 'Включи това съобщение';

  @override
  String get reportIncludeMessageDescription =>
      'Екипът по модерация на Divine ще го види. Остава поверително и не се публикува.';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'Това съобщение е твърде дълго, за да се включи. Махни отметката от „$optionTitle“ и опитай пак.';
  }

  @override
  String get reportDetailsTooLong =>
      'Подробностите ти са твърде дълги, за да се изпратят. Съкрати ги и опитай пак.';

  @override
  String get reportBlockUser => 'Блокирай този потребител';

  @override
  String get reportCancel => 'Отказ';

  @override
  String get reportSubmit => 'Докладвай';

  @override
  String get reportSelectReason =>
      'Избери причина за докладване на това съдържание';

  @override
  String get reportOtherRequiresDetails =>
      'Моля, опиши проблема, когато избираш „Друго“';

  @override
  String get reportDetailsRequired => 'Моля, опиши проблема';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      'Само текст — тук не могат да се прикачват снимки или GIF файлове.';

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
  String get reportReasonSpam => 'Спам или нежелано съдържание';

  @override
  String get reportReasonSpamSubtitle => 'Нежелано или повтарящо се съдържание';

  @override
  String get reportReasonImpersonation => 'Представяне за друг човек';

  @override
  String get reportReasonImpersonationSubtitle => 'Преструва се на някой друг';

  @override
  String get reportReasonHarassment => 'Тормоз, малтретиране или заплахи';

  @override
  String get reportReasonHarassmentSubtitle =>
      'Вредни и нежелани отговори или споменавания';

  @override
  String get reportReasonViolence => 'Насилствено или екстремистко съдържание';

  @override
  String get reportReasonViolenceSubtitle =>
      'Насилствено, екстремистко или вредно съдържание';

  @override
  String get reportReasonSexualContent =>
      'Сексуално съдържание или съдържание за възрастни';

  @override
  String get reportReasonSexualContentSubtitle =>
      'Голота, порнография или откровено съдържание';

  @override
  String get reportReasonCopyright => 'Нарушаване на авторски права';

  @override
  String get reportReasonCopyrightSubtitle =>
      'Неоторизирано използване на интелектуална собственост';

  @override
  String get reportReasonFalseInfo => 'Невярна информация';

  @override
  String get reportReasonFalseInfoSubtitle =>
      'Подвеждащи или неверни твърдения';

  @override
  String get reportReasonChildSafety => 'Нарушение на безопасността на децата';

  @override
  String get reportReasonChildSafetySubtitle =>
      'Общи притеснения за безопасността на непълнолетни';

  @override
  String get reportReasonCsam => 'Сексуално насилие над деца';

  @override
  String get reportReasonCsamSubtitle =>
      'Съдържание, изобразяващо сексуално насилие над непълнолетни';

  @override
  String get reportReasonUnderageUser => 'Потребителят изглежда под 16 г.';

  @override
  String get reportReasonUnderageUserSubtitle =>
      'Собственикът на акаунта изглежда непълнолетен';

  @override
  String get reportReasonAiGenerated => 'AI-генерирано съдържание';

  @override
  String get reportReasonAiGeneratedSubtitle =>
      'Съдържание, за което се подозира, че е генерирано от ИИ';

  @override
  String get reportReasonOther => 'Друго нарушение на правилата';

  @override
  String get reportReasonOtherSubtitle =>
      'Нарушения, които не са изброени по-горе';

  @override
  String get reportFailed => 'Неуспешно докладване на съдържание. Опитай пак.';

  @override
  String get reportReceivedTitle => 'Сигналът е запазен';

  @override
  String get reportReceivedThankYou =>
      'Благодарим, че помагаш да запазим Divine безопасен.';

  @override
  String get reportReceivedReviewNotice =>
      'Ще го изпратим автоматично, когато се свържеш с интернет. Екипът ни ще прегледа сигнала ти и ще предприеме нужните действия. Може да получаваш новини чрез директно съобщение.';

  @override
  String get reportContactModeration => 'Пиши на екипа по модерация';

  @override
  String get reportLearnMoreAt => 'Научи повече на';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => 'Затвори';

  @override
  String listVideoCount(int count) {
    return '$count видеа';
  }

  @override
  String listByAuthor(String name) {
    return 'от $name';
  }

  @override
  String get listDone => 'Готово';

  @override
  String get listErrorLoading => 'Грешка при зареждане на списъците';

  @override
  String get listCreateNewList => 'Създаване на нов списък';

  @override
  String get listTypeSheetTitle => 'Нов списък';

  @override
  String get listTypeVideoList => 'Списък с видеа';

  @override
  String get listTypePeopleList => 'Списък с хора';

  @override
  String get listNewPeopleList => 'Нов списък с хора';

  @override
  String get listNameLabel => 'Име на списък';

  @override
  String get listDescriptionLabel => 'Описание (по избор)';

  @override
  String get listPrivateListSubtitle =>
      'Видеата остават частни. Името, описанието, таговете и корицата остават видими.';

  @override
  String get listVisibilityPublic => 'Публичен';

  @override
  String get listVisibilityPrivate => 'Частен';

  @override
  String get profileListsEmpty =>
      'Още няма списъци. Направи един за луповете, които искаш да държиш заедно.';

  @override
  String get seriesCoverLabel => 'Корица';

  @override
  String get seriesCoverPickerTitle => 'Избери корица';

  @override
  String get seriesEditInfoAction => 'Редактирай информацията за поредицата';

  @override
  String get seriesNameLabel => 'Име на поредицата';

  @override
  String get seriesMakePublicSubtitle =>
      'Позволи на другите да виждат тази поредица';

  @override
  String get seriesSaveVideoAction => 'Запази като едно видео';

  @override
  String get seriesSaveVideoBody =>
      'Всичките ти епизоди един след друг, в едно видео.';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return 'Налични епизоди в момента: $available от $total. Останалите няма да са във видеото.';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'Изтегляне на епизодите: $done от $total';
  }

  @override
  String get seriesSaveVideoJoining => 'Епизодите ти се обединяват';

  @override
  String get seriesSaveVideoKeepOpen => 'Дръж Divine отворен, докато приключи.';

  @override
  String get seriesSaveVideoDownloadFailed =>
      'Не всички епизоди можаха да се изтеглят. Провери връзката си и опитай пак.';

  @override
  String get seriesSaveVideoFailed =>
      'Поредицата не можа да се запази като едно видео. Опитай пак.';

  @override
  String get seriesEditVideoAction => 'Редактирай преди запазване';

  @override
  String get seriesEditVideoPreparing => 'Епизодите ти се подготвят';

  @override
  String get seriesEditVideoFailed =>
      'Поредицата не можа да се отвори в редактора. Опитай пак.';

  @override
  String get seriesDeleteAction => 'Изтрий поредицата';

  @override
  String get seriesDeleteConfirmTitle => 'Да изтрием поредицата?';

  @override
  String get seriesDeleteConfirmBody =>
      'Това премахва поредицата от релетата. Видеата в нея няма да бъдат изтрити.';

  @override
  String get seriesDeleteFailed => 'Поредицата не можа да бъде изтрита';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      'При запазване избраната корица ще бъде премахната. Само ти виждаш списъка с епизоди. Името, описанието и таговете остават видими.';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      'При запазване избраната корица ще бъде премахната. Списъкът с епизоди се криптира, така че само ти да го виждаш. Името, описанието и таговете остават видими, а вече споделени копия може да останат.';

  @override
  String get seriesEditTitle => 'Редактирай поредицата';

  @override
  String get listEditTitle => 'Редактирай списъка';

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
  String get listShareButton => 'Сподели';

  @override
  String get listManageButton => 'Управление';

  @override
  String get peopleListsManagePeopleButton => 'Управление на хората';

  @override
  String get listShareFailed =>
      'Списъкът не можа да бъде споделен. Опитай пак.';

  @override
  String get listSave => 'Запази';

  @override
  String get listContinue => 'Продължи';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed =>
      'Списъкът не можа да бъде обновен. Опитай пак.';

  @override
  String get listMakePrivateTitle => 'Да направим ли този списък частен?';

  @override
  String get listMakePrivateWarning =>
      'Видеата се криптират, така че само ти да ги виждаш. Името, описанието, таговете и корицата остават видими, а вече споделени копия може да останат.';

  @override
  String get listMakePublicTitle => 'Да направим ли този списък публичен?';

  @override
  String get listMakePublicWarning =>
      'Всеки с линка може да види този списък и видеата в него.';

  @override
  String listShareSubject(String name) {
    return '$name в Divine';
  }

  @override
  String get listCreate => 'Създай';

  @override
  String get listCreateFailed => 'Неуспешно създаване на списък';

  @override
  String get keyManagementTitle => 'Nostr Ключове';

  @override
  String get keyManagementWhatAreKeys => 'Какво представляват ключовете Nostr?';

  @override
  String get keyManagementExplanation =>
      'Nostr самоличността ти е двойка криптографски ключове:\n\n• Публичният ти ключ (npub) е като потребителско име - споделяй го спокойно\n• Частният ти ключ (nsec) е като парола - пази го в тайна!\n\nТвоят nsec ти дава достъп до акаунта във всяко Nostr приложение.';

  @override
  String get keyManagementImportTitle => 'Импортиране на съществуващ ключ';

  @override
  String get keyManagementImportSubtitle =>
      'Вече имаш Nostr акаунт? Постави частния си ключ (nsec), за да го използваш тук.';

  @override
  String get keyManagementImportButton => 'Ключ за импортиране';

  @override
  String get keyManagementImportWarning => 'Това ще замени текущия ти ключ!';

  @override
  String get keyManagementBackupTitle => 'Архивирай ключа си';

  @override
  String get keyManagementBackupSubtitle =>
      'Запази частния си ключ (nsec), за да използваш акаунта си в други Nostr приложения.';

  @override
  String get keyManagementCopyNsec => 'Копирай личния ми ключ (nsec)';

  @override
  String get keyManagementNeverShare =>
      'Никога не споделяй своя nsec с никого!';

  @override
  String get keyManagementKeycastRemoteSigning =>
      'Ключът ти се съхранява в услугата за вход на Divine, а не на това устройство. Потвърди паролата си и ще го изтеглим.';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      'Ключът ти се съхранява от услугата за вход на Divine. Въведи паролата на профила си и ще го изтеглим.';

  @override
  String get keyManagementKeycastCopyKey => 'Копирай ключа';

  @override
  String get keyManagementKeycastCopyBlocked =>
      'Устройството ти блокира копирането, така че ключът ти не стигна до клипборда.';

  @override
  String get keyManagementKeycastWrongPassword =>
      'Паролата не съвпада. Опитай отново.';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      'Твърде много опити. Затвори това и започни отначало.';

  @override
  String get keyManagementKeycastRateLimited =>
      'Твърде много заявки за ключа. Изчакай няколко минути и опитай пак.';

  @override
  String get keyManagementKeycastSignInAgain =>
      'Сесията ти изтече. Влез отново, за да копираш ключа си.';

  @override
  String get keyManagementKeycastEmailUnverified =>
      'Потвърди имейл адреса си, преди да копираш ключа.';

  @override
  String get keyManagementKeycastDenied =>
      'Divine управлява ключовете на този профил, така че те не могат да се копират тук.';

  @override
  String get keyManagementKeycastNoKey => 'За този профил няма записан ключ.';

  @override
  String get keyManagementKeycastGenericFailure =>
      'Услугата за вход е недостъпна. Опитай пак.';

  @override
  String get keyManagementRestrictedTitle =>
      'Ключовете ти се управляват от Divine';

  @override
  String get keyManagementRestrictedBody =>
      'За да е сигурен профилът ти, резервно копие на ключа и внасяне на друг ключ не са налични тук.';

  @override
  String get keyManagementPasteKey => 'Постави частния си ключ';

  @override
  String get keyManagementInvalidFormat =>
      'Невалиден формат на ключа. Трябва да започва с \"nsec1\"';

  @override
  String get keyManagementConfirmImportTitle => 'Импортиране на този ключ?';

  @override
  String get keyManagementConfirmImportBody =>
      'Това ще замени текущата ти самоличност с импортираната.\n\nТекущият ти ключ ще бъде загубен, освен ако първо не си го архивирал.';

  @override
  String get keyManagementImportConfirm => 'Импортиране';

  @override
  String get keyManagementImportSuccess => 'Ключът е импортиран успешно!';

  @override
  String get keyManagementImportFailed =>
      'Неуспешно импортиране на ключ. Опитай пак.';

  @override
  String get keyManagementExportSuccess =>
      'Частният ключ е копиран в клипборда!\n\nСъхранявайте го на сигурно място.';

  @override
  String get keyManagementExportFailed =>
      'Неуспешно експортиране на ключ. Опитай пак.';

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
  String get keyManagementYourPublicKeyLabel => 'Твоят публичен ключ (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => 'Копирай публичния ключ';

  @override
  String get keyManagementPublicKeyCopied => 'Публичният ключ е копиран';

  @override
  String get saveOriginalSavedToCameraRoll => 'Запазено в галерията';

  @override
  String get saveOriginalShare => 'Сподели';

  @override
  String get saveOriginalDone => 'Готово';

  @override
  String get saveOriginalPhotosAccessNeeded => 'Необходим е достъп до снимки';

  @override
  String get saveOriginalPhotosAccessMessage =>
      'За да запазваш видеа, дай достъп до снимките в настройките.';

  @override
  String get saveOriginalOpenSettings => 'Отвори Настройки';

  @override
  String get saveOriginalNotNow => 'Не сега';

  @override
  String get saveOriginalDownloadFailed => 'Неуспешно изтегляне';

  @override
  String get saveOriginalDismiss => 'Отхвърляне';

  @override
  String get saveOriginalDownloadingVideo => 'Изтегляне на видео';

  @override
  String get saveOriginalSavingToCameraRoll => 'Запазване в галерията';

  @override
  String get saveOriginalFetchingVideo => 'Видеото се извлича от мрежата...';

  @override
  String get saveOriginalSavingVideo =>
      'Оригиналното видео се запазва в галерията...';

  @override
  String get soundTitle => 'Звук';

  @override
  String get soundOriginalSound => 'Оригинален звук';

  @override
  String get soundSourceVideo => 'Източник на видео';

  @override
  String get soundNoVideosYet => 'Още няма видеа';

  @override
  String get soundBeFirstToUse => 'Бъдете първите, които използват този звук!';

  @override
  String get soundFailedToLoadVideos => 'Не успяхме да заредим видеата';

  @override
  String get soundRetry => 'Опитай пак';

  @override
  String get soundVideosUnavailable => 'Видеоклиповете са недостъпни';

  @override
  String get soundCouldNotLoadDetails =>
      'Подробностите за видеото не се заредиха';

  @override
  String get soundPreview => 'Преглед';

  @override
  String get soundStop => 'Спрете';

  @override
  String get soundUseSound => 'Използвай звук';

  @override
  String get soundNoVideoCount => 'Още няма видеа';

  @override
  String get soundOneVideo => '1 видео';

  @override
  String soundVideoCount(int count) {
    return '$count видеа';
  }

  @override
  String get soundUnableToPreview =>
      'Не може да се визуализира звук - няма наличен звук';

  @override
  String get soundPreviewFailed =>
      'Неуспешно пускане на визуализация. Опитай пак.';

  @override
  String get soundViewSource => 'Виж източника';

  @override
  String get soundCreditEdited => 'редактиран';

  @override
  String get soundCloseTooltip => 'Затвори';

  @override
  String get legalTitle => 'Законни';

  @override
  String get legalTermsOfService => 'Условия за ползване';

  @override
  String get legalTermsOfServiceSubtitle => 'Правила и условия за ползване';

  @override
  String get legalPrivacyPolicy => 'Политика за поверителност';

  @override
  String get legalPrivacyPolicySubtitle => 'Как работим с данните ти';

  @override
  String get legalSafetyStandards => 'Стандарти за безопасност';

  @override
  String get legalSafetyStandardsSubtitle =>
      'Правила на общността и безопасност';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => 'Правила за авторско право и сваляне';

  @override
  String get legalOpenSourceLicenses => 'Лицензи за отворен код';

  @override
  String get legalOpenSourceLicensesSubtitle =>
      'Приписвания на пакети на трети страни';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return 'Не може да се отвори $pageName';
  }

  @override
  String get categoryAction => 'Действие';

  @override
  String get categoryAdventure => 'Приключение';

  @override
  String get categoryAnimals => 'Животни';

  @override
  String get categoryAnimation => 'Анимация';

  @override
  String get categoryArchitecture => 'Архитектура';

  @override
  String get categoryArt => 'Чл';

  @override
  String get categoryAutomotive => 'Автомобилен';

  @override
  String get categoryAwardShow => 'Наградно шоу';

  @override
  String get categoryAwards => 'Награди';

  @override
  String get categoryBaseball => 'Бейзбол';

  @override
  String get categoryBasketball => 'Баскетбол';

  @override
  String get categoryBeauty => 'Красота';

  @override
  String get categoryBeverage => 'Напитка';

  @override
  String get categoryCars => 'Автомобили';

  @override
  String get categoryCelebration => 'Тържество';

  @override
  String get categoryCelebrities => 'Знаменитости';

  @override
  String get categoryCelebrity => 'Знаменитост';

  @override
  String get categoryCityscape => 'Градски пейзаж';

  @override
  String get categoryComedy => 'Комедия';

  @override
  String get categoryConcert => 'Концерт';

  @override
  String get categoryCooking => 'Готвене';

  @override
  String get categoryCostume => 'Костюм';

  @override
  String get categoryCrafts => 'Занаяти';

  @override
  String get categoryCrime => 'Престъпление';

  @override
  String get categoryCulture => 'Култура';

  @override
  String get categoryDance => 'Танцувай';

  @override
  String get categoryDiy => 'Направи си сам';

  @override
  String get categoryDrama => 'Драма';

  @override
  String get categoryEducation => 'Образование';

  @override
  String get categoryEmotional => 'Емоционален';

  @override
  String get categoryEmotions => 'Емоции';

  @override
  String get categoryEntertainment => 'Развлечение';

  @override
  String get categoryEvent => 'Събитие';

  @override
  String get categoryFamily => 'Семейство';

  @override
  String get categoryFans => 'Фенове';

  @override
  String get categoryFantasy => 'Фантазия';

  @override
  String get categoryFashion => 'Стил';

  @override
  String get categoryFestival => 'Фестивал';

  @override
  String get categoryFilm => 'Филм';

  @override
  String get categoryFitness => 'Фитнес';

  @override
  String get categoryFood => 'Храна';

  @override
  String get categoryFootball => 'Футбол';

  @override
  String get categoryFurniture => 'Мебели';

  @override
  String get categoryGaming => 'Игри';

  @override
  String get categoryGolf => 'Голф';

  @override
  String get categoryGrooming => 'Подстригване';

  @override
  String get categoryGuitar => 'Китара';

  @override
  String get categoryHalloween => 'Хелоуин';

  @override
  String get categoryHealth => 'Здраве';

  @override
  String get categoryHockey => 'Хокей';

  @override
  String get categoryHoliday => 'Празник';

  @override
  String get categoryHome => 'Начало';

  @override
  String get categoryHomeImprovement => 'Подобряване на дома';

  @override
  String get categoryHorror => 'Ужас';

  @override
  String get categoryHospital => 'Болница';

  @override
  String get categoryHumor => 'Хумор';

  @override
  String get categoryInteriorDesign => 'Интериорен дизайн';

  @override
  String get categoryInterview => 'Интервю';

  @override
  String get categoryKids => 'Деца';

  @override
  String get categoryLifestyle => 'Начин на живот';

  @override
  String get categoryMagic => 'Магия';

  @override
  String get categoryMakeup => 'Грим';

  @override
  String get categoryMedical => 'Медицински';

  @override
  String get categoryMusic => 'Музика';

  @override
  String get categoryMystery => 'Мистерия';

  @override
  String get categoryNature => 'Природата';

  @override
  String get categoryNews => 'Новини';

  @override
  String get categoryOutdoor => 'На открито';

  @override
  String get categoryParty => 'Парти';

  @override
  String get categoryPeople => 'Хора';

  @override
  String get categoryPerformance => 'Изпълнение';

  @override
  String get categoryPets => 'Домашни любимци';

  @override
  String get categoryPolitics => 'Политика';

  @override
  String get categoryPrank => 'Шега';

  @override
  String get categoryPranks => 'Шеги';

  @override
  String get categoryRealityShow => 'Риалити шоу';

  @override
  String get categoryRelationship => 'Връзка';

  @override
  String get categoryRelationships => 'Връзки';

  @override
  String get categoryRomance => 'Романтика';

  @override
  String get categorySchool => 'Училище';

  @override
  String get categoryScienceFiction => 'Научна фантастика';

  @override
  String get categorySelfie => 'Селфи';

  @override
  String get categoryShopping => 'Пазаруване';

  @override
  String get categorySkateboarding => 'Скейтборд';

  @override
  String get categorySkincare => 'Грижа за кожата';

  @override
  String get categorySoccer => 'Футбол';

  @override
  String get categorySocialGathering => 'Социално събиране';

  @override
  String get categorySocialMedia => 'Социални медии';

  @override
  String get categorySports => 'Спорт';

  @override
  String get categoryTalkShow => 'Ток шоу';

  @override
  String get categoryTech => 'Техн';

  @override
  String get categoryTechnology => 'Технология';

  @override
  String get categoryTelevision => 'Телевизия';

  @override
  String get categoryToys => 'Играчки';

  @override
  String get categoryTransportation => 'Транспорт';

  @override
  String get categoryTravel => 'Пътуване';

  @override
  String get categoryUrban => 'Градски';

  @override
  String get categoryViolence => 'Насилие';

  @override
  String get categoryVlog => 'Влог';

  @override
  String get categoryVlogging => 'Влогове';

  @override
  String get categoryWrestling => 'Борба';

  @override
  String get profileSetupUploadStaged =>
      'Качено — натисни Запази, за да приложиш';

  @override
  String inboxBlockedUser(String displayName) {
    return 'Блокиран $displayName';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return 'Отблокиран $displayName';
  }

  @override
  String get inboxRemovedConversation => 'Премахнат разговор';

  @override
  String get inboxRestorePausedTitle =>
      'Някои чатове не са възстановени докрай';

  @override
  String get conversationRestorePausedTitle =>
      'Този чат още не е възстановен докрай';

  @override
  String get inboxRestoreRetryAction => 'Опитай пак';

  @override
  String get inboxRestoringMessages => 'Възстановяваме съобщенията ти…';

  @override
  String get inboxEmptyTitle => 'Все още няма съобщения';

  @override
  String get inboxEmptySubtitle => 'Този бутон + няма да ухапе.';

  @override
  String get inboxLoadErrorTitle => 'Съобщенията не се заредиха';

  @override
  String get inboxLoadErrorSubtitle => 'Провери връзката си и опитай отново.';

  @override
  String get inboxFilterAll => 'Всички';

  @override
  String get inboxFilterUnread => 'Непрочетени';

  @override
  String get dmBlockedThreadTitle => 'Блокирахте този акаунт';

  @override
  String get dmBlockedThreadBody =>
      'Съобщенията остават тук, за да можете да ги прочетете или да направите екранна снимка. Отблокирайте, за да отговорите.';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return 'Ти блокира $name';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ти блокира $count души тук',
      one: 'Ти блокира $count човек тук',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'Съобщенията остават тук, за да можеш да ги прочетеш или да направиш екранна снимка. Отблокирай от профила им, за да отговориш.';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Съобщенията им са скрити тук. Те все още виждат какво изпращаш.',
      one: 'Съобщенията на този човек са скрити тук. Този човек все още вижда какво изпращаш.',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Започни нов чат без тях',
      one: 'Започни нов чат без този човек',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => 'Скрито съобщение';

  @override
  String get dmHiddenMessageShowAction => 'Покажи';

  @override
  String get dmUnresolvedThreadTitle => 'Този разговор не се зареди';

  @override
  String get dmUnresolvedThreadBody =>
      'Върни се назад и го отвори отново. Ще можеш да отговориш, щом се зареди.';

  @override
  String get inboxFilterBlocked => 'Блокирани';

  @override
  String get inboxBlockedEmptyTitle => 'Няма блокирани чатове';

  @override
  String get inboxBlockedEmptySubtitle =>
      'Акаунтите, които блокирате, се показват тук.';

  @override
  String get inboxBlockedNoMessages => 'Няма съобщения';

  @override
  String get inboxUnreadEmptyTitle => 'В крак си с всичко';

  @override
  String get inboxUnreadEmptySubtitle =>
      'Няма непрочетени съобщения в момента.';

  @override
  String get inboxSearchHint => 'Търсене в съобщенията';

  @override
  String get inboxSupportRowTitle => 'Модерация на Divine';

  @override
  String get inboxSupportRowSubtitle =>
      'Бъгове, модерация, проблеми с акаунта — слушаме.';

  @override
  String get inboxSearchEmptyTitle => 'Няма съвпадения';

  @override
  String get inboxSearchEmptySubtitle => 'Опитай с друго име или дума.';

  @override
  String inboxActionReport(String displayName) {
    return 'Докладвай $displayName';
  }

  @override
  String inboxActionBlock(String displayName) {
    return 'Блокирай $displayName';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return 'Отблокирай $displayName';
  }

  @override
  String get inboxActionRemove => 'Премахни разговора';

  @override
  String get inboxRemoveConfirmTitle => 'Да премахнем разговора?';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return 'Това премахва разговора ти с $displayName от входящата ти кутия. Ако ти пише отново, започва нов разговор.';
  }

  @override
  String get inboxRemoveConfirmConfirm => 'Премахни';

  @override
  String get inboxCollabInviteCardTitle => 'Покана за сътрудник';

  @override
  String get inboxCollabInviteCardUntitledVideo => 'Видео без заглавие';

  @override
  String get clickableTextViewVideoLink => 'Виж видеото';

  @override
  String get messageExternalLinkDialogTitle => 'Да се отвори ли външен линк?';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'Този линк води към външен сайт и може да не е безопасен:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => 'Отвори';

  @override
  String get inboxCollabInviteCoPostButton => 'Съвместна публикация';

  @override
  String get inboxCollabInviteNotMineButton => 'Не е мое';

  @override
  String get inboxCollabInvitePreviewTitle => 'Покана за съвместна публикация';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return 'Покана за съвместна публикация от $displayName';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      'Съвместното публикуване добавя това видео към хронологията ти като сътрудничество.';

  @override
  String get inboxCollabInviteAcceptedStatus => 'Прието';

  @override
  String get inboxCollabInviteIgnoredStatus => 'Игнорирани';

  @override
  String get inboxCollabInviteAcceptError =>
      'Не успяхме да приемем. Опитай пак.';

  @override
  String get inboxCollabInviteSentStatus => 'Поканата е изпратена';

  @override
  String get inboxSharedVideoPreview => 'Сподели видео';

  @override
  String get inboxFileMessageFile => 'Файл';

  @override
  String get inboxFileMessagePhoto => 'Снимка';

  @override
  String get inboxFileMessageUnopenable =>
      'Divine все още не може да отвори това.';

  @override
  String get inboxFilePreviewFile => 'Изпрати файл';

  @override
  String get inboxFilePreviewPhoto => 'Изпрати снимка';

  @override
  String get inboxFilePreviewVideo => 'Изпрати видео';

  @override
  String get inboxFilePreviewAudio => 'Изпрати аудиосъобщение';

  @override
  String get inboxVoiceMessageLabel => 'Гласово съобщение';

  @override
  String get inboxVoiceMessagePlay => 'Пусни гласовото съобщение';

  @override
  String get inboxVoiceMessagePause => 'Спри гласовото съобщение на пауза';

  @override
  String get inboxVoiceMessageLoading => 'Гласовото съобщение се зарежда';

  @override
  String get inboxVoiceMessagePosition => 'Позиция в гласовото съобщение';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$position от $duration';
  }

  @override
  String get inboxVoiceMessageFailed =>
      'Гласовото съобщение не се зареди. Докосни пускане, за да опиташ пак.';

  @override
  String get inboxVoiceMessageGone =>
      'Това гласово съобщение вече не е налично.';

  @override
  String get inboxVoiceMessageUnplayable =>
      'Това гласово съобщение не може да се пусне тук.';

  @override
  String get inboxConversationCollabInvitePreview => 'Покана за сътрудник';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return 'Поканени сте да си сътрудничите по $title: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return 'Поканени сте да си сътрудничите по видеоклип: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count покани за сътрудници не се изпратиха.',
      one: '1 покана за сътрудник не се изпрати.',
    );
    return 'Видеото е публикувано, но $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      'Не разбрахме с кого е този разговор. Отвори го пак от входящите.';

  @override
  String get dmSendBlockedMessage =>
      'Можеш да пишеш само на официални профили на Divine';

  @override
  String get dmSendBlockedRetiredMessage =>
      'Никой не чете този разговор. Вместо това пишете на Divine Moderation.';

  @override
  String get dmDeleteRefusedMessage => 'Изтриването за всички не се получи.';

  @override
  String get dmDeleteRefusedDetails =>
      'Някои хора все още може да виждат това съобщение.';

  @override
  String get dmRetiredThreadClosedTitle => 'Този разговор е затворен.';

  @override
  String get dmFormerModerationAccountName => 'Бивш акаунт за модерация';

  @override
  String get dmNoteToSelfName => 'Аз';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'Това известие от Divine Moderation не може да бъде премахнато.';

  @override
  String get dmRetiredThreadClosedBody =>
      'Преместихме Divine Moderation в нов профил. Този вече не се чете от никого.';

  @override
  String get dmRetiredThreadOpenSupport => 'Пишете на Divine Moderation';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'Съобщението не мина';

  @override
  String get dmResendFailedMessage => 'Още не мина';

  @override
  String get dmSendFailedSubtitle => 'Изпрати го отново сега или спри опитите.';

  @override
  String get dmSendFailedRetry => 'Опитай пак';

  @override
  String get dmSendPartialMessage =>
      'Изпратено, но не се синхронизира с другите ти устройства';

  @override
  String get dmConversationLoadError => 'Съобщенията не се заредиха';

  @override
  String get dmConversationTyping => 'Пише…';

  @override
  String get dmMessageInputHint => 'Кажи нещо…';

  @override
  String get dmMessageBubbleSentHint => 'Изпратено съобщение';

  @override
  String get dmMessageBubbleReceivedHint => 'Получено съобщение';

  @override
  String get dmMessageBubbleLongPressHint => 'Действия за съобщението';

  @override
  String get dmMessageBubbleFailedTapHint =>
      'Изпратете отново или изтрийте това съобщение';

  @override
  String get dmMessageActionCopyText => 'Копирай текста';

  @override
  String get dmMessageActionCopyVideoUrl => 'Копирай URL на видеото';

  @override
  String get dmMessageActionDeleteForEveryone => 'Изтрий за всички';

  @override
  String get dmMessageActionReport => 'Докладвай';

  @override
  String get dmMessageActionRetrySend => 'Изпрати отново';

  @override
  String get dmMessageActionCancelSend => 'Спри опитите';

  @override
  String get dmReactionAddCustomA11yLabel => 'Добави собствена емоджи реакция';

  @override
  String dmReelReplyComposerHint(String name) {
    return 'Съобщение до $name…';
  }

  @override
  String get dmReelReplyComposerHintSelf => 'Отговорете на себе си…';

  @override
  String get dmReelReplyComposerSemanticLabel => 'Отговор на този рийл';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'Отговори на въпроса ти: $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return 'Ти отговори: $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => 'Отговори с видео';

  @override
  String get dmReelReplyViewChat => 'Виж чата';

  @override
  String get dmReelReplySentAnnouncement => 'Отговорът е изпратен';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return 'Реагирахте с $emoji';
  }

  @override
  String get dmReelReplyFailed => 'Изпращането е неуспешно';

  @override
  String get dmReelReplyUnverified => 'Изпращането не е потвърдено';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'Твоята реакция: $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$name реагира с $emoji';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'Изпращане на реакция: $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return 'Реакцията ти $emoji не можа да се изпрати. Докосни два пъти за нов опит';
  }

  @override
  String get dmReactionChipRetryAnnouncement => 'Нов опит за реакцията';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      'Завършете премахването на предишната си реакция, преди да добавите друга.';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'Реакции';

  @override
  String get dmReactionsViewA11yLabel => 'Вижте кой реагира';

  @override
  String get dmReactionRemoveAction => 'Премахни';

  @override
  String get dmReactionRetryAction => 'Опитай отново';

  @override
  String get dmFormatBold => 'Получер';

  @override
  String get dmFormatItalic => 'Курсив';

  @override
  String get dmFormatStrikethrough => 'Зачеркнат';

  @override
  String get dmFormatCode => 'Код';

  @override
  String get dmStatusFailed => 'Изпращането не успя';

  @override
  String get dmStatusNotSentToEveryone => 'Не е изпратено до всички';

  @override
  String get dmStatusNotSent => 'Не е изпратено';

  @override
  String get inboxConversationActionsSheetLabel => 'Действия за разговора';

  @override
  String inboxConversationTileLabel(String displayName) {
    return 'Разговор с $displayName';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return 'Непрочетен, разговор с $displayName';
  }

  @override
  String get inboxConversationTileLongPressHint =>
      'Покажи действията за разговора';

  @override
  String get exploreSearchHint => 'Търсене...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '$count видеа';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'Неуспешно актуализиране на абонамента. Опитай пак.';

  @override
  String get curatedListEmptyTitle => 'Няма видеа в този списък';

  @override
  String get curatedListEmptySubtitle => 'Добави няколко видеа, за да започнеш';

  @override
  String get curatedListLoadingVideos => 'Видеата се зареждат...';

  @override
  String get curatedListFailedToLoad => 'Зареждането на списъка не успя';

  @override
  String get curatedListVideoNotAvailable => 'Видеото не е налично';

  @override
  String get curatedListActionsTooltip => 'Действия за списъка';

  @override
  String get curatedListDeleteConfirmTitle => 'Да изтрием списъка?';

  @override
  String get curatedListDeleteConfirmBody =>
      'Това премахва списъка от релетата. Видеата в списъка няма да бъдат изтрити.';

  @override
  String get curatedListDeletedSnack => 'Списъкът е изтрит';

  @override
  String get curatedListDeleteFailed => 'Списъкът не можа да бъде изтрит';

  @override
  String get peopleListsActionsTooltip => 'Действия за списъка';

  @override
  String get listDeleteAction => 'Изтрий списъка';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => 'Да изтрием списъка?';

  @override
  String get peopleListsDeleteConfirmBody =>
      'Това премахва списъка за всички. Хората в него няма да бъдат отписани.';

  @override
  String get peopleListsDeleteFailed => 'Списъкът не можа да бъде изтрит';

  @override
  String get commonRetry => 'Опитай пак';

  @override
  String get commonSomethingWentWrong => 'Нещо се обърка';

  @override
  String get commonDelete => 'Изтрий';

  @override
  String get commonCancel => 'Отказ';

  @override
  String get commonBack => 'Назад';

  @override
  String get commonReload => 'Презареди';

  @override
  String get commonClose => 'Затвори';

  @override
  String get commonNotNow => 'Не сега';

  @override
  String get commonLoading => 'Зарежда се';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'Корицата не можа да се обнови. Опитай пак.';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement => 'Корицата е обновена';

  @override
  String get videoMetadataC2paMissingTitle =>
      'Публикуване без удостоверения за съдържанието?';

  @override
  String get videoMetadataC2paMissingBody =>
      'Не успяхме да добавим удостоверения за съдържанието към това видео. Генерирай отново, за да опиташ пак, или го публикувай както е.';

  @override
  String get videoMetadataC2paMissingNote =>
      'Удостоверенията за съдържание изискват интернет връзка.';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'Услугата за удостоверяване на съдържание не отговори. Не е заради твоята връзка.';

  @override
  String get videoMetadataC2paMissingRegenerate => 'Генерирай отново';

  @override
  String get videoMetadataC2paMissingSkip => 'Пропусни';

  @override
  String get videoMetadataC2paUnavailableTitle =>
      'Няма удостоверения за съдържанието в тази версия';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'Тази версия на Divine не може да вгражда удостоверения за съдържанието във видеата ти. Все пак можеш да ги публикуваш както обикновено.';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'Инсталирай Divine от Zapstore или Google Play, за да добавяш удостоверения за съдържанието.';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'Инсталирай Divine от App Store, за да добавяш удостоверения за съдържанието.';

  @override
  String get videoMetadataAnimatedStickersMissingTitle =>
      'Анимацията не се изтегли';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return 'Не успяхме да изтеглим анимацията за $names. Опитай пак или продължи със статичната версия.';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill =>
      'Използвай статичната версия';

  @override
  String get videoMetadataLooksMissingTitle => 'Ефектът не се изтегли';

  @override
  String get videoMetadataLooksMissingBody =>
      'Не успяхме да изтеглим ефект от това видео. Опитай пак или продължи без него.';

  @override
  String get videoMetadataLooksMissingLeaveOut => 'Продължи без него';

  @override
  String get videoMetadataGenerationFailed => 'Генерирането е неуспешно';

  @override
  String get videoMetadataTags => 'Етикети';

  @override
  String get videoMetadataExpiration => 'Изтичане';

  @override
  String get videoMetadataExpirationNotExpire => 'Не изтича';

  @override
  String get videoMetadataExpirationOneDay => '1 ден';

  @override
  String get videoMetadataExpirationOneWeek => '1 седмица';

  @override
  String get videoMetadataExpirationOneMonth => '1 месец';

  @override
  String get videoMetadataExpirationOneYear => '1 година';

  @override
  String get videoMetadataExpirationOneDecade => '1 десетилетие';

  @override
  String get videoMetadataContentWarnings => 'Предупреждения за съдържанието';

  @override
  String get videoEditorStickers => 'Стикери';

  @override
  String get trendingTitle => 'Тенденция';

  @override
  String get libraryDeleteConfirm => 'Изтриване';

  @override
  String get libraryWebUnavailableHeadline =>
      'Библиотеката е налична в мобилното приложение';

  @override
  String get libraryWebUnavailableDescription =>
      'Черновите и клиповете се пазят на устройството ти, затова отвори Divine на телефона си, за да ги управляваш.';

  @override
  String get librarySeriesGuideTitle => 'Как работят поредиците';

  @override
  String get librarySeriesIntro =>
      'Поредицата събира твои видеа, които хората могат да гледат по ред.';

  @override
  String get librarySeriesVisibility =>
      'Името и описанието на поредицата ти са публични още преди да добавиш първия епизод.';

  @override
  String get librarySeriesAddHelp =>
      'Избери публикуваните си видеа в реда, в който искаш да се пускат. Ако преместиш видео в друга поредица, то отпада от първата.';

  @override
  String get librarySeriesPostHelp =>
      'Избери поредица в „Детайли за публикацията“. Черновата става епизод едва когато я публикуваш.';

  @override
  String get librarySeriesManageHelp =>
      'Докосни поредица, за да редактираш детайлите ѝ. Ако премахнеш епизод от поредица, видеото остава в профила ти.';

  @override
  String get librarySeriesOrderHelp =>
      'Плъзни шестте точки до епизода, за да го преместиш. После докосни отметката, за да запазиш промените. Първото видео е епизод 1.';

  @override
  String get librarySeriesSignIn =>
      'Влез, за да създаваш и управляваш поредици.';

  @override
  String get librarySeriesEdit => 'Редактиране на поредица';

  @override
  String get libraryNoDraftsForSeries => 'Няма чернови за добавяне';

  @override
  String get librarySeriesAddDrafts => 'Добави чернови';

  @override
  String get libraryTabDrafts => 'Чернови';

  @override
  String get libraryTabClips => 'Клипове';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => 'От други';

  @override
  String get libraryScheduledSectionTitle => 'Насрочени';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return 'Излиза $time';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'Чака сървъра';

  @override
  String get libraryScheduledBadgeFailed => 'Не излезе';

  @override
  String get libraryScheduledBadgeUploading => 'Качва се';

  @override
  String get libraryScheduledRemoteTitle => 'Насрочена на друго устройство';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return 'Още действия за $title';
  }

  @override
  String get libraryScheduledActionReschedule => 'Смени часа';

  @override
  String get libraryScheduledActionPublishNow => 'Публикувай сега';

  @override
  String get libraryScheduledActionRetry => 'Опитай пак';

  @override
  String get libraryScheduledActionCancel => 'Откажи публикацията';

  @override
  String get libraryScheduledCancelTitle => 'Да откажем ли тази публикация?';

  @override
  String get libraryScheduledCancelMessage =>
      'Връща се в черновите ти. Нищо не се публикува.';

  @override
  String get libraryScheduledCancelConfirm => 'Да, откажи я';

  @override
  String get libraryScheduledCancelKeep => 'Остави я';

  @override
  String get libraryScheduledCancelledSnackbar =>
      'Отказана. Пак е в черновите ти.';

  @override
  String get libraryScheduledRescheduledSnackbar => 'Преместена в новия час.';

  @override
  String get libraryScheduledPublishedNowSnackbar => 'Публикувана.';

  @override
  String get libraryScheduledRetryQueuedSnackbar => 'Опитваме пак.';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar =>
      'Късно е — тази вече излезе.';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'Няма връзка с релето. Опитай пак след малко.';

  @override
  String get libraryScheduledActionFailedSnackbar =>
      'Не се получи. Опитай пак.';

  @override
  String get libraryDeleteSelectedClipsTooltip => 'Изтрийте избраните клипове';

  @override
  String get libraryCloseSemanticLabel => 'Затвори библиотеката';

  @override
  String get libraryStopSelectingClipsSemanticLabel => 'Спри избора на клипове';

  @override
  String get librarySelectClipsSemanticLabel => 'Избери клипове';

  @override
  String get libraryGridSizeLabel => 'Размер на мрежата';

  @override
  String get libraryDisplayOptionsLabel => 'Сортиране и размер на мрежата';

  @override
  String get libraryMoreActionsSemanticLabel => 'Още действия в библиотеката';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count колони',
      one: '1 колона',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'Избери';

  @override
  String get librarySortNewestCreation => 'Най-ново създадени';

  @override
  String get librarySortOldestCreation => 'Най-старо създадени';

  @override
  String get librarySortLongestClip => 'Най-дълъг клип';

  @override
  String get librarySortShortestClip => 'Най-кратък клип';

  @override
  String get librarySortSquareFirst => 'Първо квадратни';

  @override
  String get librarySortVerticalFirst => 'Първо вертикални';

  @override
  String get libraryDeleteClipsWarning => 'Това не може да бъде отменено.';

  @override
  String get libraryPreparingVideo => 'Видеоклипът се подготвя...';

  @override
  String libraryCreateVideo(int count) {
    return 'Създаване на видео ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count клипа',
      one: '1 клип',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'и',
      one: '',
    );
    return '$_temp0 запазен$_temp1 в $destination';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return '$successCount запазено, $failureCount неуспешно';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return 'Не успяхме да запазим в $destination';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return 'Разрешението за $destination е отказано';
  }

  @override
  String get libraryGalleryImportLabel => 'Добави клипове от галерията си';

  @override
  String get libraryGalleryImportExplainerTitle => 'Върни клиповете си';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'Можеш да върнеш само клипове, заснети с камерата на Divine. Първо проверяваме всеки от тях с C2PA, за да не попадне нищо друго сред клиповете ти.';

  @override
  String get libraryGalleryImportExplainerButton => 'Избери клипове';

  @override
  String get libraryGalleryImportTitle => 'Добави от галерията';

  @override
  String get libraryGalleryImportItemWaiting => 'Изчаква…';

  @override
  String get libraryGalleryImportItemChecking => 'Проверява се…';

  @override
  String get libraryGalleryImportItemAdded => 'Добавен към клиповете ти';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary =>
      'Вече е в клиповете ти';

  @override
  String get libraryGalleryImportItemNotVerified =>
      'Не успяхме да потвърдим, че е заснет с Divine';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      'Не може да се провери сега. Опитай пак по-късно.';

  @override
  String get libraryGalleryImportDone => 'Готово';

  @override
  String get librarySaveSelectedClipsTooltip =>
      'Запази избраните клипове в галерията си';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count клипа са запазени без доказателствата си, затова не могат да се върнат сред клиповете ти.',
      one: '1 клип е запазен без доказателството си, затова не може да се върне сред клиповете ти.',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => 'Подробности';

  @override
  String get libraryGallerySaveWarningTitle => 'Запазени без доказателство';

  @override
  String get libraryGallerySaveWarningIntro =>
      'От галерията ти могат да се върнат само клипове с доказателство, че са заснети с Divine. Копията на тези клипове са запазени без него.';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'Доказателството не можа да се добави сега, може би защото беше офлайн. Опитай пак, за да запазиш копие с доказателство.';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'Стоп моушън клиповете са направени от снимки, които не могат да носят доказателство.';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'Тази версия на Divine не може да добавя доказателство към клипове.';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'Този клип няма доказателство и Divine не може да го добави впоследствие.';

  @override
  String get libraryGallerySaveWarningSavedWithProof =>
      'Запазен с доказателството си';

  @override
  String get libraryGallerySaveSigning =>
      'Добавяне на доказателство към клиповете ти…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Запазване на клип $current от $total…',
      one: 'Клипът ти се запазва…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count клипа са изтрити',
      one: '1 клип е изтрит',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => 'Отмени';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: 'Ще се изтрие автоматично след $daysLeft дни',
      one: 'Ще се изтрие автоматично утре',
      zero: 'Ще се изтрие автоматично днес',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts => 'Не успяхме да заредим черновите';

  @override
  String get libraryCouldNotLoadClips => 'Не успяхме да заредим клиповете';

  @override
  String get libraryOpenErrorDescription =>
      'Нещо се обърка при отварянето на библиотеката ти. Пробвай пак.';

  @override
  String get libraryNoDraftsYetTitle => 'Още няма чернови';

  @override
  String get libraryNoDraftsYetSubtitle =>
      'Видеата, които запазиш като чернова, ще се появят тук';

  @override
  String get libraryNoSavedClipsTitle => 'Все още няма запазени клипове';

  @override
  String get libraryNoSavedClipsSubtitle =>
      'Тук ще се показват клиповете на други хора, които запазваш.';

  @override
  String get libraryNoClipsYetTitle => 'Още няма клипове';

  @override
  String get libraryNoClipsYetSubtitle =>
      'Записаните ти видео клипове ще се появят тук';

  @override
  String get libraryDraftDeletedSnackbar => 'Черновата е изтрита';

  @override
  String get libraryDraftDeleteFailedSnackbar =>
      'Не успяхме да изтрием черновата';

  @override
  String get libraryDraftDuplicatedSnackbar => 'Черновата е дублирана';

  @override
  String get libraryDraftDuplicateFailedSnackbar =>
      'Не успяхме да дублираме черновата';

  @override
  String get libraryDraftInProgressBadge => 'В процес';

  @override
  String get libraryDraftActionPost => 'Публикувай';

  @override
  String get libraryDraftActionEdit => 'Редактиране';

  @override
  String get libraryDraftActionDuplicate => 'Дублирай';

  @override
  String get libraryDraftActionConvertToClip => 'Превърни в клип';

  @override
  String get libraryDraftConvertingToClip => 'Превръща се в клип...';

  @override
  String get libraryDraftConvertedToClipSnackbar =>
      'Черновата е превърната в клип';

  @override
  String get libraryDraftConvertToClipFailedSnackbar =>
      'Не успяхме да превърнем черновата';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'Текстът и стикерите в тази чернова не можаха да се подготвят. Отвори я в редактора и опитай пак.';

  @override
  String get libraryDraftActionShare => 'Сподели чернова';

  @override
  String libraryDraftShareConfirm(String name) {
    return 'Да изпратим ли чернова за редактиране на $name?';
  }

  @override
  String get libraryDraftShareNotice =>
      'Изпращаш оригиналните клипове и историята на редакциите. Получателят може да види изрязаните части, да редактира копието си, да го публикува или да ти го върне.';

  @override
  String get libraryDraftShareFailed => 'Черновата не можа да се изпрати.';

  @override
  String get libraryDraftShareTooLarge =>
      'Черновата е твърде голяма за изпращане.';

  @override
  String get dmSharedDraft => 'Споделена чернова';

  @override
  String get dmOpenDraft => 'Импортирай и редактирай';

  @override
  String get dmDraftImportFailed => 'Черновата не можа да се импортира.';

  @override
  String get libraryDraftSent => 'Черновата е изпратена';

  @override
  String get libraryDraftActionDelete => 'Изтрий черновата';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title (копие $number)';
  }

  @override
  String get libraryDeleteDraftTitle => 'Изтрий чернова';

  @override
  String libraryDeleteDraftMessage(String title) {
    return 'Сигурен ли си, че искаш да изтриеш „$title“?';
  }

  @override
  String get libraryDeleteClipTitle => 'Изтрий клип';

  @override
  String get libraryDeleteClipMessage =>
      'Сигурен ли си, че искаш да изтриеш този клип?';

  @override
  String get libraryDeleteClipTrashNote =>
      'Клипът първо отива в кошчето, така че още можеш да го възстановиш.';

  @override
  String libraryClipDuration(String seconds) {
    return '$seconds сек';
  }

  @override
  String get libraryRecordVideo => 'Запишете видео';

  @override
  String videoClipSemanticLabel(String duration) {
    return 'Видео клип, $duration секунди';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'Архивирано. $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'Още не е в галерията ти. $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'В галерията ти без удостоверения за съдържание. $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'Стоп-моушън клип, $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return 'Избран, номер $position';
  }

  @override
  String get videoClipSemanticValueNotSelected => 'Не е избран';

  @override
  String get videoClipSemanticHintDisabled => 'Деактивиран';

  @override
  String get videoClipSemanticHintSelect => 'Докоснете за избор';

  @override
  String get videoClipSemanticHintDeselect =>
      'Докоснете за премахване на избора';

  @override
  String get videoClipSemanticHintPreview => 'Докоснете за преглед';

  @override
  String get routerInvalidCreator => 'Невалиден създател';

  @override
  String get routerInvalidHashtagRoute => 'Невалиден маршрут на хаштаг';

  @override
  String get categoryGalleryCouldNotLoadVideos =>
      'Не успяхме да заредим видеата';

  @override
  String get categoryGalleryNoVideosInCategory => 'Няма видеа в тази категория';

  @override
  String get categoryGallerySortOptionsLabel =>
      'Опции за сортиране на категорията';

  @override
  String get categoryGallerySortHot => 'Горещо';

  @override
  String get categoryGallerySortNew => 'Ново';

  @override
  String get categoryGallerySortClassic => 'Класика';

  @override
  String get categoryGallerySortForYou => 'За теб';

  @override
  String get categoriesCouldNotLoadCategories =>
      'Не успяхме да заредим категориите';

  @override
  String get categoriesNoCategoriesAvailable => 'Няма налични категории';

  @override
  String get notificationsEmptyTitle => 'Все още няма активност';

  @override
  String get notificationsEmptySubtitle =>
      'Когато хората взаимодействат със съдържанието ти, ще го видиш тук';

  @override
  String get appsPermissionsTitle => 'Разрешения за интеграции';

  @override
  String get appsPermissionsRevoke => 'Отнеми';

  @override
  String get appsPermissionsEmptyTitle =>
      'Няма запазени разрешения за интеграции';

  @override
  String get appsPermissionsEmptySubtitle =>
      'Одобрените интеграции ще се появят тук, след като запомниш дадено разрешение.';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appName иска одобрение от теб';
  }

  @override
  String get nostrAppPermissionDescription =>
      'Това приложение иска достъп през проверения sandbox на Divine.';

  @override
  String get nostrAppPermissionOrigin => 'Произход';

  @override
  String get nostrAppPermissionMethod => 'Метод';

  @override
  String get nostrAppPermissionCapability => 'Възможност';

  @override
  String get nostrAppPermissionEventKind => 'Вид събитие';

  @override
  String get nostrAppPermissionAllow => 'Позволи';

  @override
  String get appsDetailDefaultTitle => 'Свързано приложение';

  @override
  String get appsDetailNotFoundTitle => 'Интеграцията не е намерена';

  @override
  String get appsDetailNotFoundSubtitle =>
      'Тази одобрена интеграция вече не е налична в Divine.';

  @override
  String get appsDetailHowItWorksTitle => 'Как работи';

  @override
  String get appsDetailHowItWorksBody =>
      'Това е одобрено външно приложение, което работи в Divine. Divine предоставя само прегледани възможности за тази интеграция и блокира навигацията извън одобрените ѝ адреси.';

  @override
  String get appsDetailAboutTitle => 'Относно';

  @override
  String get appsDetailPrimaryOriginTitle => 'Основен адрес';

  @override
  String get appsDetailApprovedOriginsTitle => 'Одобрени адреси';

  @override
  String get appsDetailCapabilitiesTitle => 'Налични възможности';

  @override
  String get appsDetailAskBeforeTitle => 'Питай преди';

  @override
  String get appsDetailOpenButton => 'Отвори интеграцията';

  @override
  String get appsDetailNoneDeclared => 'Още няма декларирани';

  @override
  String get appsDirectoryTitle => 'Свързани приложения';

  @override
  String get appsDirectoryIntroTitle => 'Одобрени външни приложения';

  @override
  String get appsDirectoryIntroBody =>
      'Одобрени външни приложения, които работят в Divine';

  @override
  String get appsDirectoryErrorTitle =>
      'Свързаните приложения не можаха да се заредят';

  @override
  String get appsDirectoryErrorSubtitle =>
      'Дръпни, за да опиташ пак с одобрените интеграции.';

  @override
  String get appsDirectoryEmptyTitle => 'Още няма одобрени интеграции';

  @override
  String get appsDirectoryEmptySubtitle =>
      'Одобрените външни приложения ще се появят тук, щом Divine ги добави.';

  @override
  String get appsDirectoryRefresh => 'Опресни';

  @override
  String get appsDirectoryUnsupportedTitle =>
      'Свързаните приложения работят в Divine mobile';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      'Одобрените интеграции засега са налични само на мобилно устройство.';

  @override
  String get appsSandboxUnavailableTitle => 'Интеграцията не е налична';

  @override
  String get appsSandboxUnavailableBody =>
      'Отваряй одобрените интеграции от раздела Свързани приложения, за да може Divine да приложи правилната политика за достъп.';

  @override
  String get appsSandboxLoadingTitle => 'Зареждане на интеграцията';

  @override
  String get appsSandboxLoadingSubtitle =>
      'Проверяваме одобрената интеграция преди стартиране.';

  @override
  String get appsSandboxBlockedTitle => 'Блокирано за безопасност';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'Тази интеграция се опита да напусне одобрения си адрес.\n\n$uri';
  }

  @override
  String get shareCopiedPostLink =>
      'Връзката към публикацията е копирана в клипборда';

  @override
  String get shareCopiedEventJson =>
      'JSON на Nostr събитието е копиран в клипборда';

  @override
  String get shareCopiedEventId =>
      'ID на Nostr събитието е копирано в клипборда';

  @override
  String get authHeroTaglineAuthentic => 'Автентични моменти.';

  @override
  String get authHeroTaglineHuman => 'Човешко творчество.';

  @override
  String get keyImportFailedToImport =>
      'Неуспешно импортиране на ключ или свързване с бункер';

  @override
  String get keyImportInvalidBunkerUrl => 'Невалиден бункер URL';

  @override
  String get keyImportInvalidFormat =>
      'Невалиден формат. Използвай nsec..., hex, ncryptsec1... или bunker://...';

  @override
  String get keyImportInvalidNsecFormat =>
      'Невалиден nsec формат. Трябва да е 63 символа';

  @override
  String get keyImportKeyFieldLabel => 'Частен ключ или бункер URL';

  @override
  String get keyImportKeyRequired => 'Въведи частния си ключ или бункер URL';

  @override
  String get keyImportPasswordRequired =>
      'Въведи паролата за този шифрован ключ';

  @override
  String get keyImportSecurityWarningBody =>
      'Никога не споделяй частния си ключ с никого. Този ключ дава пълен достъп до твоята Nostr идентичност.';

  @override
  String get keyImportSecurityWarningTitle => 'Пази частния си ключ в тайна!';

  @override
  String get keyImportSubtitle =>
      'Импортирай съществуващата си Nostr идентичност с частния си ключ или бункер URL.';

  @override
  String get keyImportTitle => 'Импортирай своята\nNostr идентичност';

  @override
  String get commentAuthorYouIndicator => 'Ти';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return 'Преглед на профила на $name';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'Изтрий коментара';

  @override
  String get commentOptionsEditSemanticLabel => 'Редактирай коментара';

  @override
  String get commentOptionsFlagContentLabel => 'Сигнализирай съдържание';

  @override
  String get commentOptionsFlagContentSemanticLabel =>
      'Сигнализирай това съдържание';

  @override
  String get commentOptionsTitle => 'Опции';

  @override
  String get commentsEmptyClassicVineMessage =>
      'Все още работим по импортирането на стари коментари от архива. Още не са готови.';

  @override
  String get commentsEmptyClassicVineTitle => 'Класически Vine';

  @override
  String get commentsInputEditingLabel => 'Редактиране';

  @override
  String get commentsInputSemanticHint => 'Добави коментар';

  @override
  String get commentsInputSemanticHintEdit => 'Редактирай коментара';

  @override
  String get commentsInputSemanticHintReply => 'Добави отговор';

  @override
  String get commentsInputSemanticLabel => 'Поле за коментар';

  @override
  String get commentsInputSemanticLabelEdit => 'Поле за редактиране';

  @override
  String get commentsInputSemanticLabelReply => 'Поле за отговор';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return 'Виж профила на $displayName';
  }

  @override
  String get classicsEmptyDescription => 'Архивът с класики се зарежда';

  @override
  String get classicsEmptyTitle => 'Няма намерени класики';

  @override
  String get classicsErrorTitle => 'Неуспешно зареждане на класиките';

  @override
  String get classicsUnavailableDescription =>
      'Класиките са налични само когато си свързан с релета на Funnelcake.';

  @override
  String get classicsUnavailableSettingsHint =>
      'Превключи към реле с поддръжка на Funnelcake от Настройки, за да получиш достъп до архива с класики.';

  @override
  String get classicsUnavailableTitle => 'Класиките не са налични';

  @override
  String get hashtagFeedEmptySubtitle =>
      'Бъди първият, който публикува видео с този хаштаг!';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return 'Няма намерени видеа за #$hashtag';
  }

  @override
  String get hashtagFeedLoadingSubtitle =>
      'Това може да отнеме няколко секунди';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return 'Зареждане на видеа за #$hashtag...';
  }

  @override
  String get hashtagInputHint => 'Добави хаштагове... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle =>
      'Върни се по-късно за ново съдържание';

  @override
  String get newDivinersTabEmptyTitle => 'Няма видеа в Нови Diviners';

  @override
  String get latestVideosTabEmptyTitle => 'Няма видеа в Последни';

  @override
  String get popularVideosContextTitle => 'Популярни видеа';

  @override
  String get popularVideosEmptySubtitle =>
      'Върни се по-късно за ново съдържание';

  @override
  String get popularVideosEmptyTitle => 'Няма видеа в Популярни видеа';

  @override
  String get popularVideosErrorTitle =>
      'Неуспешно зареждане на популярните видеа';

  @override
  String get popularVideosFeedSourceLabel => 'Източник на популярната емисия';

  @override
  String get trendingHashtagsLoading => 'Зареждане на хаштагове...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return 'Виж видеа, отбелязани с $hashtag';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return 'Автор на видеото: $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return 'Описание на видеото: $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'Визията на Divine е да ти даде истински избор на алгоритъм. Вместо да си заключен в един-единствен алгоритъм тип черна кутия, ще можеш да избираш измежду няколко подхода за препоръки:';

  @override
  String get forYouAlgorithmChoiceChronological =>
      'Хронологична времева линия от твоите последвани творци';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'Това те поставя в контрол над вниманието ти, вместо да го оставя на платформата. Трябва да знаеш как се подрежда емисията ти и да имаш властта да я променяш, когато поискаш.';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      'Създадени от общността персонализирани емисии за теми като музика, комедия или изкуство';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed =>
      'Персонализирана емисия „За теб“';

  @override
  String get forYouAlgorithmChoiceTitle => 'Твоят алгоритъм, твоят избор';

  @override
  String get forYouAlgorithmChoiceTrending => 'Актуално и популярно съдържание';

  @override
  String get forYouAlgorithmCommentsDescription =>
      'Силен сигнал — беше достатъчно ангажиран, за да отговориш';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Divine следи как взаимодействаш със съдържанието, за да разбере какво харесваш. Всеки път, когато гледаш видео, дадеш му реакция, оставиш коментар или го споделиш, системата взима това предвид.';

  @override
  String get forYouAlgorithmHowItWorksTitle => 'Как работи';

  @override
  String get forYouAlgorithmInteractionsIntro =>
      'Различните действия сигнализират различни нива на интерес:';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'Ако още не си натрупал история на гледане, ти показваме смесица от това, което е популярно и актуално в момента, заедно с най-новите качвания. Това ти дава чудесна отправна точка за разглеждане.';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      'Докато гледаш, харесваш и се ангажираш със съдържание, препоръките постепенно стават по-персонализирани. С времето емисията ти „За теб“ показва видеа от творци, които може никога да не си открил сам.';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'Нов в Divine?';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      'Изграждаме отворена система, в която разработчиците могат да създават свои собствени алгоритми, а ти можеш да избираш кои да използваш — или да се откажеш напълно.';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'Отворен код и прозрачност';

  @override
  String get forYouAlgorithmReactionsDescription =>
      'Среден сигнал — бърз начин да покажеш одобрение';

  @override
  String get forYouAlgorithmReactionsTitle => 'Реакции';

  @override
  String get forYouAlgorithmRepostsDescription =>
      'Най-силен сигнал — споделянето с твоите последователи е мощно одобрение';

  @override
  String get forYouAlgorithmSubtitle =>
      'Задвижвано от Gorse, машина за препоръки с отворен код';

  @override
  String get forYouAlgorithmTitle => 'Алгоритъмът на Divine';

  @override
  String get forYouAlgorithmViewsDescription =>
      'Слаб сигнал — показва базов интерес';

  @override
  String get forYouEmptyDescription =>
      'Изгледай и хареса няколко видеа, за да получиш персонализирани препоръки.';

  @override
  String get forYouEmptyTitle => 'Още няма препоръки';

  @override
  String get forYouErrorTitle => 'Неуспешно зареждане на препоръките';

  @override
  String get forYouUnavailableDescription =>
      'Персонализираните препоръки изискват връзка с Funnelcake.';

  @override
  String get forYouUnavailableTitle => '„За теб“ не е налично';

  @override
  String get inboxConversationOptionsLabel => 'Опции';

  @override
  String get inboxConversationViewProfileButton => 'Виж профила';

  @override
  String get inboxMessageRequestsEmpty => 'Няма заявки за съобщения';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Заявки за съобщения, $count непрочетени',
      one: 'Заявки за съобщения, $count непрочетена',
      zero: 'Заявки за съобщения',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'Заявки за съобщения';

  @override
  String get inboxMessagesTab => 'Съобщения';

  @override
  String inboxRequestTileLabel(String displayName) {
    return 'Заявка за съобщение от $displayName';
  }

  @override
  String get inboxRequestTileSubtitle => 'Изпрати заявка за съобщение';

  @override
  String get inboxRequestsMarkAllRead =>
      'Отбележи всички заявки като прочетени';

  @override
  String get inboxRequestsRemoveAll => 'Премахни всички заявки';

  @override
  String get messageRequestDeclineAndRemoveButton => 'Откажи и премахни';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return 'Заявката на $displayName е отхвърлена';
  }

  @override
  String get messageRequestLoadFailed => 'Заявката не можа да се зареди.';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    return '$count последователи';
  }

  @override
  String messageRequestVideosCount(int countValue, String count) {
    return '$count видеа';
  }

  @override
  String messageRequestMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count съобщения',
      one: '1 съобщение',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'Виж съобщенията';

  @override
  String get messageRequestViewProfileButton => 'Виж профила';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayName иска да ти пише, изпрати ти $messageText.';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'Тази група иска да ти пише, изпратиха ти $messageText.';
  }

  @override
  String get messageRequestGroupMembersHeading => 'В тази група';

  @override
  String get deleteAccountAccountChanged =>
      'Смени акаунта, затова нищо не беше изтрито. Отвори отново изтриването за акаунта, който искаш да премахнеш.';

  @override
  String get deleteAccountConfirmDeletePrompt => 'За потвърждение напиши:';

  @override
  String get deleteAccountConfirmUsernamePrompt =>
      'За потвърждение напиши потребителското си име:';

  @override
  String get deleteAccountConfirmationHint => 'Напиши DELETE';

  @override
  String get deleteAccountConfirmationHintUsername =>
      'Напиши потребителското си име';

  @override
  String get deleteAccountDeleteAllContentButton => 'Изтрий цялото съдържание';

  @override
  String get accountDeletionRecoveryTitle => 'Изтриване на акаунта ти';

  @override
  String get accountDeletionRecoveryBody =>
      'Не успяхме да довършим изтриването на акаунта ти. Потребителското ти име е запазено за теб и още може да бъде върнато.';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername => 'Върни потребителското ми име';

  @override
  String get accountDeletionProcessingBody =>
      'Изтриването на акаунта ти може да отнеме до един ден. Можеш да затвориш приложението или да използваш друг акаунт, докато приключим.';

  @override
  String get accountDeletionOverdueBody =>
      'Изтриването на акаунта ти отнема повече време от очакваното. Свържи се с поддръжката и ние ще го довършим.';

  @override
  String get accountDeletionOtherAccountPending =>
      'Изтриването на друг акаунт все още се обработва на това устройство. Изчакай да приключи, преди да изтриеш този акаунт.';

  @override
  String get accountDeletionCancellingBody =>
      'Отменяме изтриването ти. Провери пак, преди да напуснеш този екран.';

  @override
  String get accountDeletionRecoveryFailed =>
      'Още не успяхме да върнем потребителското ти име. Провери връзката си и опитай пак.';

  @override
  String get accountDeletionUsernameRestored =>
      'Потребителското ти име е върнато. Акаунтът ти не беше изтрит.';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      'Не успяхме да проверим състоянието на изтриването. Провери връзката си и опитай пак.';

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
      'Изтриването на акаунт не е достъпно в момента. Нищо не беше изтрито.';

  @override
  String get deleteAccountDeletionIncomplete =>
      'Не успяхме да довършим изтриването на акаунта ти. Опитай пак.';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ Последно потвърждение';

  @override
  String get deleteAccountKeyDeletionWarning =>
      'Заявките за изтриване са изпратени, но ключовете ти може да не са премахнати напълно от това устройство. Отиди в Настройки → Nostr ключове → Премахни ключовете, за да опиташ пак.';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      'Заявките за изтриване са изпратени и си отписан, но някои локални данни не можаха да бъдат премахнати от това устройство.';

  @override
  String get deleteAccountPreparingDeletion => 'Подготовка за изтриване...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total събития';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'Това премахва локалния вход за този акаунт от това устройство. Няма да изтрие Divine акаунта ти или Nostr идентичността ти.\n\nЧерновите и клиповете ти остават запазени на това устройство за този акаунт. Ако това е последният ти локален акаунт, ще се върнеш към екрана за вход.';

  @override
  String get deleteAccountRemoveKeysConfirm => 'Премахни от устройството';

  @override
  String get deleteAccountRemoveKeysTitle =>
      'Да премахнем този акаунт от това устройство?';

  @override
  String get deleteAccountReauthRequired =>
      'Влез отново, за да изтриеш акаунта си. Още нищо не е изтрито.';

  @override
  String get deleteAccountServerDeletionFailed =>
      'Заявките за изтриване на публикациите ти са изпратени, но не успяхме да довършим изтриването на акаунта ти. Опитай пак след малко.';

  @override
  String get deleteAccountSuccess =>
      'Твоят Divine акаунт беше изтрит. Изпратени бяха заявки за изтриване на публикациите ти в Nostr, но някои релейни сървъри, клиенти или кешове може да запазят копия.';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'Заявено е изтриване на акаунта. Изтриването на някои съществуващи публикации не можа да бъде потвърдено поотделно.';

  @override
  String get deleteAccountWarningBody =>
      'Това изпраща заявки за изтриване на акаунта и съдържанието ти, изтрива акаунта ти в Divine, когато е възможно, и те отписва на това устройство. Някои релета, клиенти и индекси за търсене може да запазят копия. Другите устройства с вход остават активни, докато не премахнеш ключовете там. Черновите и клиповете, запазени на това устройство за този акаунт, се изтриват.';

  @override
  String get findPeopleNoContacts =>
      'Няма намерени контакти.\nЗапочни да следваш хора, за да ги виждаш тук.';

  @override
  String get geoBlockedCityLabel => 'Град';

  @override
  String get geoBlockedCountryLabel => 'Държава';

  @override
  String get geoBlockedDefaultReason =>
      'Тази услуга не е налична в твоя регион поради местни разпоредби.';

  @override
  String get geoBlockedLegalNotice =>
      'Уважаваме твоите местни закони и разпоредби. Това ограничение се основава на местоположението по IP адреса ти.';

  @override
  String get geoBlockedRegionLabel => 'Регион';

  @override
  String get geoBlockedTitle => 'Услугата не е налична';

  @override
  String get uploadFailureSheetRetryingSnackbar => 'Повторно качване…';

  @override
  String get uploadFailureSheetSaveToDraftsButton => 'Запази в чернови';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar => 'Запазено в чернови';

  @override
  String get uploadFailureSheetTitle => 'Качването се провали';

  @override
  String get uploadFailureSheetTryAgainButton => 'Опитай пак';

  @override
  String get videoEditorAudioImportAudio => 'Импортирай звук';

  @override
  String get videoEditorAudioImportFailed =>
      'Импортирането на звук се провали.';

  @override
  String get publishErrorNotSignedIn => 'Влез, за да публикуваш видеа.';

  @override
  String get publishErrorNoRetry => 'Няма качване, което да повториш.';

  @override
  String get publishErrorNoInternet =>
      'Няма връзка с интернет. Провери Wi-Fi или мобилните данни и опитай пак.';

  @override
  String get publishErrorServerUnreachable =>
      'Сървърът е недостъпен. Опитай пак след малко.';

  @override
  String get publishErrorTimeout =>
      'Качването отне твърде дълго. Опитай с по-стабилна връзка или по-малко видео.';

  @override
  String get publishErrorTls =>
      'Сигурната връзка се провали. Провери мрежата си — публичният Wi-Fi може да блокира качванията.';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'Медийният сървър ($serverName) не е наличен. Можеш да избереш друг в настройките.';
  }

  @override
  String get publishErrorFileTooLarge =>
      'Видеофайлът е твърде голям за сървъра. Опитай да го скъсиш или да намалиш качеството.';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'Медийният сървър ($serverName) получи вътрешна грешка. Можеш да избереш друг в настройките.';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'Медийният сървър ($serverName) временно не работи. Опитай пак скоро или избери друг в настройките.';
  }

  @override
  String get publishErrorForbidden =>
      'Нямаш разрешение да качваш на този сървър.';

  @override
  String get publishErrorFileNotFound =>
      'Видеофайлът не може да бъде намерен. Може да е изтрит. Запиши отново и опитай пак.';

  @override
  String get publishErrorLowStorage =>
      'Няма достатъчно място на устройството ти. Освободи малко място и опитай пак.';

  @override
  String get publishErrorThumbnailFailed =>
      'Видеото се качи, но миниатюрата не можа да се подготви. Опитай пак.';

  @override
  String get publishErrorNostrPublishFailed =>
      'Видеото се качи, но публикацията не можа да се пусне. Провери настройките за релета и опитай пак.';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      'Видеото се качи, но звукът не е разрешен за повторна употреба. Избери друг звук, за да публикуваш.';

  @override
  String get publishErrorInterrupted =>
      'Качването беше прекъснато. Искаш ли да опиташ пак?';

  @override
  String get publishErrorAccountChanged =>
      'Това видео е от друг профил. Върни се към него, за да го публикуваш.';

  @override
  String get publishErrorScheduleRejected =>
      'Релето не можа да задържи тази публикация за по-късно. Избери друг час или я публикувай сега.';

  @override
  String get publishErrorGeneric => 'Нещо се обърка. Опитай пак.';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'Този епизод е публикуван, но още не е в поредицата ти. Опитай пак, за да го добавиш.';

  @override
  String get publishErrorRateLimited =>
      'Твърде много качвания в момента. Изчакай малко и опитай пак.';

  @override
  String get publishErrorUploadSessionExpired =>
      'Сесията ти за качване изтече. Опитай пак.';

  @override
  String get publishErrorPermissionDenied =>
      'Divine няма разрешение да качва. Провери разрешенията на приложението в настройките и опитай пак.';

  @override
  String get publishErrorOutOfMemory =>
      'Устройството ти е с малко свободна памет. Затвори няколко приложения и опитай пак.';

  @override
  String get publishErrorOverlaysUnavailable =>
      'Текстът и стикерите в тази чернова не можаха да се подготвят. Отвори я в редактора и публикувай пак.';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'Профилът ти не може да публикува стикер с въпрос, защото отговорите идват като лични съобщения. Премахни го и публикувай отново.';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'Профилът ти не може да публикува стикер за събитие. Премахни го и публикувай отново.';

  @override
  String get publishErrorTooManyDetachedClips =>
      'Устройството ти не може да експортира толкова много откачени клипове наведнъж. Върни няколко на времевата линия и опитай пак.';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'Устройството ти не може да експортира толкова много откачени клипове наведнъж. Отвори черновата в редактора, върни няколко на времевата линия и публикувай пак.';

  @override
  String get publishErrorUnknownServer => 'Неизвестен сървър';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'Филтър: $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return 'Няма намерени резултати за „$query“';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return 'Виж видеа, отбелязани с $tag';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'Звук: $soundName от $creatorName. Докосни, за да видиш подробности за звука.';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return 'Оригинален звук от $creatorName. Докосни, за да използваш този звук.';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'Звук: $soundName от $creatorName. Докосни, за да видиш подробности.';
  }

  @override
  String get soundDetailLoadError =>
      'Неуспешно зареждане на звука. Опитай пак.';

  @override
  String get soundDetailNotFoundMessage => 'Този звук не можа да бъде намерен';

  @override
  String get soundDetailNotFoundTitle => 'Звукът не е намерен';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 $count лупа';
  }

  @override
  String get originalSoundUnavailableBody =>
      'Звукът от това видео не е наличен отделно.';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'Оригинален звук - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      'Този човек е публикувал оригинален Vine, който Divine намери в архива. Това не е значка за потвърден профил.';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => 'Отметка на профила';

  @override
  String get profileBadgeCheckmarkBody =>
      'Divine дава тази отметка на профилите на екипа. Това е различно от NIP-05, потвърдените връзки към профила и статуса OG Viner.';

  @override
  String get unfollowConfirmButton => 'Спри да следваш';

  @override
  String get videoClipSaveFailed => 'Неуспешно запазване на клипа';

  @override
  String videoClipSaveTo(String destination) {
    return 'Запази в $destination';
  }

  @override
  String get videoClipDelete => 'Изтрий клипа';

  @override
  String get bugReportSendReport => 'Изпрати доклад';

  @override
  String get supportSubjectRequiredLabel => 'Тема *';

  @override
  String get supportPublicSubmissionTitle => 'Публична публикация в GitHub';

  @override
  String get supportPublicSubmissionMessage =>
      'Това, което напишеш тук, заедно с основна информация за устройството, като модела на телефона и версията на приложението, ще бъде публикувано в GitHub, за да може екипът да работи по проблемите в нашите публични хранилища. Акаунтът ти и диагностичните логове на приложението остават поверителни при нашия екип за поддръжка. Не включвай нищо, което не искаш да е публично.';

  @override
  String get supportRequiredHelper => 'Задължително';

  @override
  String get supportFieldLimitReached =>
      'Това е максималната дължина. Всичко след нея не беше добавено.';

  @override
  String get bugReportSubjectHint => 'Кратко резюме на проблема';

  @override
  String get bugReportDescriptionRequiredLabel => 'Какво се случи? *';

  @override
  String get bugReportDescriptionHint => 'Опиши проблема, който срещна';

  @override
  String get bugReportStepsLabel => 'Стъпки за възпроизвеждане';

  @override
  String get bugReportStepsHint =>
      '1. Отиди в...\n2. Натисни...\n3. Виж грешката';

  @override
  String get bugReportExpectedBehaviorLabel => 'Очаквано поведение';

  @override
  String get bugReportExpectedBehaviorHint =>
      'Какво трябваше да стане вместо това?';

  @override
  String get bugReportDiagnosticsNotice =>
      'Информацията за устройството и логовете ще се прикачат автоматично.';

  @override
  String get bugReportProfileHoldTip =>
      'Пряк път: когато долната лента се вижда, натисни и задръж профилната си снимка, за да докладваш за грешка от всеки екран.';

  @override
  String get bugReportSuccessMessage =>
      'Благодарим ти! Получихме доклада ти и ще го използваме, за да направим Divine по-добро.';

  @override
  String get bugReportAttachImages => 'Прикачи снимки';

  @override
  String bugReportImagesCount(int count, int max) {
    return 'Избрани са $count от $max снимки';
  }

  @override
  String get bugReportRemoveImage => 'Премахни снимката';

  @override
  String get bugReportUploadFailed =>
      'Не успяхме да качим избраната снимка. Опитай пак или изпрати доклада без нея.';

  @override
  String get bugReportSendFailed =>
      'Изпращането на доклада не успя. Опитай пак по-късно.';

  @override
  String get featureRequestSendRequest => 'Изпрати заявка';

  @override
  String get featureRequestSubjectHint => 'Кратко резюме на идеята ти';

  @override
  String get featureRequestDescriptionRequiredLabel => 'Какво искаш? *';

  @override
  String get featureRequestDescriptionHint => 'Опиши функцията, която искаш';

  @override
  String get featureRequestUsefulnessLabel => 'С какво ще е полезна?';

  @override
  String get featureRequestUsefulnessHint =>
      'Обясни ползата, която тази функция ще донесе';

  @override
  String get featureRequestWhenLabel => 'Кога би я ползвал?';

  @override
  String get featureRequestWhenHint =>
      'Опиши ситуациите, в които това ще помогне';

  @override
  String get featureRequestSuccessMessage =>
      'Благодарим ти! Получихме заявката ти и ще я разгледаме.';

  @override
  String get featureRequestSendFailed =>
      'Изпращането на заявката не успя. Опитай пак по-късно.';

  @override
  String get notificationFollowBack => 'Последвай обратно';

  @override
  String get followingTitle => 'Следваш';

  @override
  String followingTitleForName(String displayName) {
    return '$displayName следва';
  }

  @override
  String get followingFailedToLoadList =>
      'Неуспешно зареждане на следния списък';

  @override
  String get followingEmptyTitle => 'Все още не следваш никого';

  @override
  String get followersTitle => 'Последователи';

  @override
  String followersTitleForName(String displayName) {
    return 'Последователи на $displayName';
  }

  @override
  String get followersFailedToLoadList =>
      'Неуспешно зареждане на списъка с последователи';

  @override
  String get followersEmptyTitle => 'Все още няма последователи';

  @override
  String get followersUpdateFollowFailed =>
      'Актуализирането на следването не успя. Опитай пак.';

  @override
  String get followersSortSemanticLabel => 'Сортиране на последователите';

  @override
  String get followingSortSemanticLabel => 'Сортиране на следваните';

  @override
  String get followSortTitle => 'Сортиране по';

  @override
  String get followSortSmart => 'Интелигентно';

  @override
  String get followSortNewest => 'Първо най-новите';

  @override
  String get followSortOldest => 'Първо най-старите';

  @override
  String get newMessageTitle => 'Ново съобщение';

  @override
  String get newMessageFindPeople => 'Намери хора';

  @override
  String get newMessageNoContacts =>
      'Не са намерени контакти.\nПоследвай хора, за да ги виждаш тук.';

  @override
  String get newMessageNoUsersFound => 'Не са намерени потребители';

  @override
  String get newMessageNewGroup => 'Нова група';

  @override
  String get newMessageStartChat => 'Започни чат';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Това е максимумът: $count души заедно с теб.',
      one: 'Това е максимумът: $count човек заедно с теб.',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'Акаунтът не е наличен';

  @override
  String get userNotAvailableBody => 'Този акаунт в момента не е наличен.';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings =>
      'Неуспешно запазване на настройките. Опитай пак.';

  @override
  String get blossomValidServerUrl =>
      'Въведи валиден URL на сървър (напр. https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'Настройките за Blossom са запазени';

  @override
  String get blossomSaveTooltip => 'Запази';

  @override
  String get blossomAboutTitle => 'Относно Blossom';

  @override
  String get blossomAboutDescription =>
      'Blossom е децентрализиран протокол за съхранение на медия, който ти позволява да качваш видеа на всеки съвместим сървър. По подразбиране видеата се качват на Blossom сървъра на Divine. Включи опцията по-долу, ако искаш да използваш персонализиран сървър.';

  @override
  String get blossomUseCustomServer =>
      'Използвай персонализиран Blossom сървър';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      'Видеата ще се качват на твоя персонализиран Blossom сървър';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      'В момента видеата ти се качват на Blossom сървъра на Divine';

  @override
  String get blossomCustomServerUrl => 'URL на персонализиран Blossom сървър';

  @override
  String get blossomCustomServerHelper =>
      'Въведи URL на персонализирания си Blossom сървър';

  @override
  String get blossomPopularServers => 'Популярни Blossom сървъри';

  @override
  String get blossomServerUrlMustUseHttps =>
      'URL на Blossom сървъра трябва да използва https://';

  @override
  String get blueskyFailedToUpdateCrosspost =>
      'Неуспешно актуализиране на настройката за кръстосана публикация';

  @override
  String get blueskySignInRequired =>
      'Влез, за да управляваш настройките за Bluesky';

  @override
  String get blueskyPublishVideos => 'Публикувай видеа в Bluesky';

  @override
  String get blueskyEnabledSubtitle => 'Видеата ти ще се публикуват в Bluesky';

  @override
  String get blueskyDisabledSubtitle =>
      'Видеата ти няма да се публикуват в Bluesky';

  @override
  String get blueskyBackfillDisclosureTitle =>
      'И старите ти видеа ще се публикуват';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'Когато включиш това, Divine ще започне да изпраща по-старите ти видеа към Bluesky, първо най-старите, без да бърза с дневния лимит.';

  @override
  String get blueskyHandle => 'Bluesky потребител';

  @override
  String get blueskyDid => 'Bluesky DID';

  @override
  String get blueskyStatus => 'Състояние';

  @override
  String get blueskyStatusReady => 'Акаунтът е създаден и готов';

  @override
  String get blueskyStatusPending => 'Създаването на акаунт е в ход...';

  @override
  String get blueskyStatusFailed => 'Създаването на акаунт не успя';

  @override
  String get blueskyStatusDisabled => 'Акаунтът е изключен';

  @override
  String get blueskyStatusNotLinked => 'Няма свързан Bluesky акаунт';

  @override
  String get blueskyUsernameRequired =>
      'Настрой divine.video хендъл, преди да публикуваш в Bluesky';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'За публикуване в Bluesky е нужен заявен хендъл потребител.divine.video.';

  @override
  String get blueskyUsernameSyncPending =>
      'Хендълът ти в Divine е заявен. Свързваме го с Bluesky – опитай пак след малко.';

  @override
  String get blueskyStatusUnavailableRetry =>
      'Не успяхме да проверим хендъла ти в Divine. Опитай пак.';

  @override
  String get blueskySetUpHandle => 'Настрой';

  @override
  String get blueskyTemporarilyUnavailable =>
      'Публикуването в Bluesky временно не е достъпно. Опитай пак.';

  @override
  String get searchSomethingWentWrong => 'Нещо се обърка';

  @override
  String get searchTryAgain => 'Опитай пак';

  @override
  String get searchForLists => 'Търсете списъци';

  @override
  String get searchFindCuratedVideoLists => 'Намери подбрани видео списъци';

  @override
  String get searchEnterQuery => 'Въведи заявка за търсене';

  @override
  String get searchDiscoverSomethingInteresting => 'Открийте нещо интересно';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'Хора';

  @override
  String get searchPeopleLoadingLabel => 'Зареждат се резултати за хора';

  @override
  String get searchTagsSectionHeader => 'Етикети';

  @override
  String get searchTagsLoadingLabel => 'Резултатите от етикета се зареждат';

  @override
  String get searchVideosSectionHeader => 'Видеоклипове';

  @override
  String get searchVideosLoadingLabel => 'Зареждат се видео резултати';

  @override
  String get searchVideosSortOptionsLabel => 'Подреди резултатите с видеа';

  @override
  String get searchVideosSortTrending => 'Актуални';

  @override
  String get searchVideosSortLoops => 'Най-много лупове';

  @override
  String get searchVideosSortEngagement => 'Най-ангажиращи';

  @override
  String get searchVideosSortRecent => 'Скорошни';

  @override
  String get searchListsSectionHeader => 'Списъци';

  @override
  String get searchListsLoadingLabel => 'Резултатите от списъка се зареждат';

  @override
  String get cameraAgeRestriction =>
      'Трябва да си на 16 или повече, за да създаваш съдържание';

  @override
  String get keyImportInsecureBunkerRelay =>
      'Bunker релето трябва да използва wss:// (ws:// е позволено само за localhost)';

  @override
  String get timeNow => 'Сега';

  @override
  String timeShortMinutes(int count) {
    return '$countм';
  }

  @override
  String timeShortHours(int count) {
    return '$countч';
  }

  @override
  String timeShortDays(int count) {
    return '$countд';
  }

  @override
  String timeShortWeeks(int count) {
    return '$countседм';
  }

  @override
  String timeShortMonths(int count) {
    return '$countмес';
  }

  @override
  String timeShortYears(int count) {
    return '$countг';
  }

  @override
  String get timeVerboseNow => 'Сега';

  @override
  String timeAgo(String time) {
    return 'Преди $time';
  }

  @override
  String get timeToday => 'Днес';

  @override
  String get timeYesterday => 'Вчера';

  @override
  String get timeJustNow => 'Току-що';

  @override
  String timeMinutesAgo(int count) {
    return 'Преди $count мин';
  }

  @override
  String timeHoursAgo(int count) {
    return 'Преди $countч';
  }

  @override
  String timeDaysAgo(int count) {
    return 'Преди $count дни';
  }

  @override
  String get draftTimeJustNow => 'Току-що';

  @override
  String get contentLabelNudity => 'Голота';

  @override
  String get contentLabelSexualContent => 'Сексуално съдържание';

  @override
  String get contentLabelPornography => 'Порнография';

  @override
  String get contentLabelGraphicMedia => 'Графични медии';

  @override
  String get contentLabelViolence => 'Насилие';

  @override
  String get contentLabelSelfHarm => 'Самонараняване/самоубийство';

  @override
  String get contentLabelDrugUse => 'Употреба на наркотици';

  @override
  String get contentLabelAlcohol => 'Алкохол';

  @override
  String get contentLabelTobacco => 'Тютюн/пушене';

  @override
  String get contentLabelGambling => 'Хазарт';

  @override
  String get contentLabelProfanity => 'Ругатни';

  @override
  String get contentLabelHateSpeech => 'Реч на омразата';

  @override
  String get contentLabelHarassment => 'Тормоз';

  @override
  String get contentLabelFlashingLights => 'Мигащи светлини';

  @override
  String get contentLabelAiGenerated => 'Генерирано от AI';

  @override
  String get contentLabelDeepfake => 'Дийпфейк';

  @override
  String get contentLabelSpam => 'Спам';

  @override
  String get contentLabelScam => 'Скам/измама';

  @override
  String get contentLabelSpoiler => 'Спойлер';

  @override
  String get contentLabelMisleading => 'Подвеждащи';

  @override
  String get contentLabelSensitiveContent => 'Чувствително съдържание';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorName хареса видеото ти';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName хареса видео, в което си отбелязан(а)';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorName харесаха коментара ти';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorName хареса коментара ти';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorName коментира видеото ти';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorName започна да те следва';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorName те спомена';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorName сподели видеото ти пак';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorName публикува ново видео';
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
      other: '$count твои vine-ове',
      one: 'твоята vine',
    );
    return '$actorName добави $_temp0 към $listName';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorName Отговори на коментара ти';
  }

  @override
  String get notificationAndConnector => 'И';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count други',
      one: '1 друг',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => 'Имаш ново известие';

  @override
  String get commentReplyToPrefix => 'Отг.:';

  @override
  String get commentsErrorLoadFailed => 'Коментарите не се заредиха';

  @override
  String get commentsErrorNotAuthenticatedComment => 'Влез, за да коментираш';

  @override
  String get commentsErrorPostCommentFailed => 'Коментарът не беше публикуван';

  @override
  String get commentsErrorPostReplyFailed => 'Отговорът не беше публикуван';

  @override
  String get commentsErrorEditFailed => 'Коментарът не беше редактиран';

  @override
  String get commentsErrorNotAuthenticatedInteract => 'Влез, за да участваш';

  @override
  String get commentsErrorVoteFailed => 'Гласуването за коментара не мина';

  @override
  String get commentsErrorBlockFailed => 'Потребителят не беше блокиран';

  @override
  String get commentsErrorDeleteFailed => 'Коментарът не беше изтрит';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count коментара',
      one: '$count коментар',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count нови',
      one: '$count нов',
    );
    return '$_temp0';
  }

  @override
  String get commentsVideoReplyPending => 'Публикуване…';

  @override
  String get commentsVideoReplyPendingSemanticLabel =>
      'Вашият видео отговор се публикува';

  @override
  String get commentsSortRecent => 'Скорошни';

  @override
  String get commentsSortTop => 'Топ';

  @override
  String get commentsSortSemanticLabel => 'Подреждане на коментарите';

  @override
  String get commentsHiddenToggleSemanticLabel => 'Покажи скритите коментари';

  @override
  String get commentsHiddenNotice =>
      'Тези коментари са скрити нарочно от създателя.';

  @override
  String get commentsHiddenNoticeOwner =>
      'Ти скри тези коментари в Divine. Други приложения и сайтове може още да ги показват, затова докладвай всичко вредно.';

  @override
  String get commentHiddenReportPrompt =>
      'Искаш ли да докладваш и този коментар?';

  @override
  String get commentHiddenReportAction => 'Докладвай';

  @override
  String get commentHiddenByCreator => 'Скрит от създателя';

  @override
  String get commentHiddenByYou => 'Скрит от теб';

  @override
  String get commentOptionsHideLabel => 'Скрий коментара';

  @override
  String get commentOptionsHideSemanticLabel =>
      'Скрий този коментар в своето видео';

  @override
  String get commentOptionsShowLabel => 'Покажи коментара';

  @override
  String get commentOptionsShowSemanticLabel =>
      'Покажи отново този коментар в своето видео';

  @override
  String get commentsErrorModerationFailed =>
      'Скритите коментари не бяха обновени. Опитай отново.';

  @override
  String get commentReply => 'Отговори';

  @override
  String get commentReplySemanticLabel => 'Отговори на коментара';

  @override
  String get commentUpvoteLabel => 'Гласувай „за“ коментара';

  @override
  String get commentRemoveUpvoteLabel => 'Махни гласа „за“';

  @override
  String get commentDownvoteLabel => 'Гласувай „против“ коментара';

  @override
  String get commentRemoveDownvoteLabel => 'Махни гласа „против“';

  @override
  String get commentsInputHint => 'Добави коментар...';

  @override
  String get commentsInputHintEdit => 'Редактирай коментара...';

  @override
  String get commentsEmptyTitle => 'Още няма коментари';

  @override
  String get commentsEmptySubtitle => 'Дай начало на купона!';

  @override
  String get draftUntitled => 'Без заглавие';

  @override
  String get contentWarningNone => 'Няма';

  @override
  String get textBackgroundNone => 'Няма';

  @override
  String get textBackgroundSolid => 'Твърди';

  @override
  String get textBackgroundHighlight => 'Маркирайте';

  @override
  String get textBackgroundTransparent => 'Прозрачен';

  @override
  String get textAlignLeft => 'Наляво';

  @override
  String get textAlignRight => 'Вярно';

  @override
  String get textAlignCenter => 'Център';

  @override
  String get cameraPermissionWebUnsupportedTitle =>
      'Камерата още не се поддържа в уеб';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'Снимането и записът с камера още не са налични в уеб версията.';

  @override
  String get cameraPermissionBackToFeed => 'Назад към фийда';

  @override
  String get cameraCouldNotStart => 'Не успяхме да стартираме камерата';

  @override
  String get cameraNotAllowedOnMac =>
      'Divine записва само с камерата на твоя Mac или с твоя iPhone.\nАко имаш MacBook, отвори капака му. Ако нямаш, приближи своя iPhone и опитай отново.';

  @override
  String get cameraUnsupportedPlatform =>
      'Камерата все още не е налична на тази платформа.\nВсе пак можеш да разглеждаш и гледаш видеа.';

  @override
  String get cameraPermissionErrorTitle => 'Грешка с разрешенията';

  @override
  String get cameraPermissionErrorDescription =>
      'Нещо се обърка, докато проверявахме разрешенията.';

  @override
  String get cameraPermissionRetry => 'Опитай пак';

  @override
  String get cameraPermissionAllowAccessTitle =>
      'Разреши достъп до камерата и микрофона';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'Това ти позволява да записваш и редактираш видеа директно в приложението. Нищо повече.';

  @override
  String get cameraPermissionGoToSettings => 'Към настройките';

  @override
  String get videoRecorderWhySixSecondsTitle => 'Защо шест секунди?';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      'Кратките клипове оставят място за спонтанност. 6-секундният формат ти помага да хванеш истинските моменти, докато се случват.';

  @override
  String get videoRecorderWhySixSecondsButton => 'Разбрах!';

  @override
  String get videoRecorderUploadTitle => 'Защо няма качване?';

  @override
  String get videoRecorderUploadBody =>
      'Това, което виждаш в Divine, е направено от хора: сурово и заснето в момента. За разлика от платформи, които позволяват силно продуцирани или генерирани от ИИ качвания, ние даваме приоритет на автентичността на преживяването директно от камерата.';

  @override
  String get videoRecorderUploadBodyDetail =>
      'Като пазим създаването вътре в приложението, можем по-добре да гарантираме, че съдържанието е истинско и нередактирано. В момента не отваряме качвания от външна галерия, за да защитим тази автентичност и да пазим общността си свободна от синтетично съдържание, доколкото е възможно.';

  @override
  String get videoRecorderUploadBodyCta =>
      'Превключи на Capture или Classic, за да заснемеш нещо истинско.';

  @override
  String get videoRecorderUploadLearnMore => 'Научи как работи проверката';

  @override
  String get videoRecorderAutosaveFoundTitle => 'Намерихме започнато видео';

  @override
  String get videoRecorderAutosaveFoundSubtitle =>
      'Искаш ли да продължиш оттам, докъдето стигна?';

  @override
  String get videoRecorderAutosaveContinueButton => 'Да, продължете';

  @override
  String get videoRecorderAutosaveDiscardButton => 'Не, започни ново видео';

  @override
  String get videoRecorderAutosaveRestoreFailure =>
      'Не успяхме да възстановим черновата ти';

  @override
  String get videoRecorderStopRecordingTooltip => 'Спрете записа';

  @override
  String get videoRecorderStartRecordingTooltip => 'Започни записа';

  @override
  String get videoRecorderRecordingTapToStopLabel =>
      'Записване. Докосни навсякъде, за да спрете';

  @override
  String get videoRecorderTapToStartLabel =>
      'Докосни произволно място, за да започнете да записвате';

  @override
  String get videoRecorderDeleteLastClipLabel => 'Изтрий последния клип';

  @override
  String get videoRecorderSwitchCameraLabel => 'Смени камерата';

  @override
  String get videoRecorderToggleDualCameraLabel => 'Запис с двете камери';

  @override
  String get videoRecorderDualCameraSwapLabel => 'Размени камерите';

  @override
  String get videoRecorderDualCameraShapeHint =>
      'Превключи между вертикален и квадратен формат';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return 'Мащабиране до $zoom×';
  }

  @override
  String get videoRecorderToggleGridLabel => 'Превключване на мрежата';

  @override
  String get videoRecorderSoundLockedHint =>
      'Клиповете ти са синхронизирани с този звук. Изтрий ги, за да избереш друг.';

  @override
  String get videoRecorderClipDeletedMessage => 'Клипът е преместен в кошчето';

  @override
  String get videoRecorderClipUndoLabel => 'Отмени';

  @override
  String get libraryTrashEmptyTitle => 'Кошчето е празно';

  @override
  String get libraryTrashEmptySubtitle =>
      'Изтритите клипове остават тук 30 дни, преди да бъдат премахнати окончателно.';

  @override
  String get libraryTrashRestoreLabel => 'Възстанови';

  @override
  String get libraryTrashDeleteNowLabel => 'Изтрий сега';

  @override
  String get libraryTrashEmptyAllLabel => 'Изпразни кошчето';

  @override
  String get libraryTrashDeleteConfirmTitle => 'Да изтрия ли клипа сега?';

  @override
  String get libraryTrashDeleteConfirmMessage =>
      'Това веднага премахва клипа от кошчето.';

  @override
  String get libraryTrashEmptyConfirmTitle => 'Да изпразня ли кошчето?';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count клипа',
      one: '1 клип',
    );
    return 'Това ще изтрие окончателно $_temp0 от кошчето веднага.';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count клипа са възстановени',
      one: 'Клипът е възстановен',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count клипа са изтрити окончателно',
      one: 'Клипът е изтрит окончателно',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => 'Затворете видеорекордер';

  @override
  String get videoRecorderContinueToEditorLabel =>
      'Продължете към видеоредактора';

  @override
  String get videoRecorderCameraPreviewLabel => 'Преглед от камерата';

  @override
  String get videoRecorderCameraPreviewFocusHint => 'Фокусиране на камерата';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return 'Превключване към режим $mode';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      'Видеото не можа да се създаде. Опитайте отново.';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Остават $count кадъра',
      one: 'Остава 1 кадър',
      zero: 'Няма останали кадри',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'Превключване на светкавицата';

  @override
  String get videoRecorderCycleTimerLabel => 'Цикъл таймер';

  @override
  String get videoRecorderToggleAspectRatioLabel =>
      'Превключване на пропорциите';

  @override
  String get videoRecorderRailFlashLabel => 'Светкавица';

  @override
  String get videoRecorderRailFlipLabel => 'Обръщане';

  @override
  String get videoRecorderRailAspectRatioLabel => 'Пропорции';

  @override
  String get videoRecorderRailTimerLabel => 'Таймер';

  @override
  String get videoRecorderRailGhostFrameLabel => 'Призрачна рамка';

  @override
  String get videoRecorderGhostFrameOff => 'Изкл.';

  @override
  String get videoRecorderGhostFrameLastTake => 'Последно заснемане';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      'Виж къде е свършило последното заснемане и продължи точно оттам.';

  @override
  String get videoRecorderGhostFrameLoopStart => 'Начало на лупа';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      'Виж първия кадър на видеото си и завърши на него за плавен луп.';

  @override
  String get videoRecorderRailDualCameraLabel => 'Две камери';

  @override
  String get videoRecorderRailShowOptionsLabel => 'Покажи опциите на камерата';

  @override
  String get videoRecorderRailHideOptionsLabel => 'Скрий опциите на камерата';

  @override
  String get videoRecorderOpenCameraSettingsLabel =>
      'Отвори настройките на камерата';

  @override
  String get videoRecorderRailCameraSettingsLabel => 'Настройки';

  @override
  String get videoRecorderCameraSettingsTitle => 'Настройки на камерата';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => 'Визьор';

  @override
  String get videoRecorderCameraSettingsGridLabel => 'Мрежа';

  @override
  String get videoRecorderCameraSettingsGridHint =>
      'Показва линии, които делят картината на три части';

  @override
  String get videoRecorderCameraSettingsGridThirds => 'Третини';

  @override
  String get videoRecorderCameraSettingsGridHalves => 'Половини';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      'Показва линии през средата за разделен екран';

  @override
  String get videoRecorderCameraSettingsGridQuarters => 'Четвърти';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint =>
      'Показва линии, които делят картината на четири части';

  @override
  String get videoRecorderCameraSettingsGridSquares => 'Квадрати';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint =>
      'Показва гъста мрежа от малки квадрати';

  @override
  String get videoRecorderCameraSettingsLevelLabel => 'Нивелир';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'Показва линия, която става зелена, когато камерата е изправена';

  @override
  String get videoRecorderCameraSettingsExposureSection => 'Експозиция';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => 'Яркост';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel =>
      'Заключи експозицията';

  @override
  String get videoRecorderCameraSettingsExposureLockHint =>
      'Запазва яркостта еднаква от клип на клип';

  @override
  String get videoRecorderCameraSettingsLowLightLabel =>
      'Усилване при слаба светлина';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      'Изсветлява тъмни сцени, но там видеото може да накъсва';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => 'Забавен каданс';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => 'Нормална скорост';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => 'Половин скорост';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter => 'Четвърт скорост';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth => 'Осмина скорост';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed при $fps кадъра/сек, без звук';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      'Не е налично, докато има добавено аудио';

  @override
  String get videoRecorderCameraSettingsModeAuto => 'Авто';

  @override
  String get videoRecorderCameraSettingsModeManual => 'Ръчно';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel =>
      'Ръчна експозиция';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'Задай ръчно ISO и скоростта на затвора. Яркостта, усилването при слаба светлина и автоматичната светкавица се изключват.';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => 'Скорост на затвора';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '1/$denominator от секундата';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'Фокус';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel => 'Заключи фокуса';

  @override
  String get videoRecorderCameraSettingsFocusLockHint =>
      'Задържа фокуса на текущото разстояние';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel => 'Ръчен фокус';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'Задай фокуса ръчно. Острите ръбове светват в червено, докато плъзгаш.';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => 'Разстояние';

  @override
  String get videoRecorderCameraSettingsFocusNear => 'Близо';

  @override
  String get videoRecorderCameraSettingsFocusFar => 'Далеч';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection =>
      'Баланс на бялото';

  @override
  String get videoRecorderCameraSettingsLightLabel => 'Светлина';

  @override
  String get videoRecorderWhiteBalanceAuto => 'Авто';

  @override
  String get videoRecorderWhiteBalanceIncandescent => 'Крушка';

  @override
  String get videoRecorderWhiteBalanceFluorescent => 'Флуоресцентна';

  @override
  String get videoRecorderWhiteBalanceDaylight => 'Дневна светлина';

  @override
  String get videoRecorderWhiteBalanceCloudy => 'Облачно';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel =>
      'Заключи баланса на бялото';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'Запазва цветовете еднакви от клип на клип';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      'Само с Авто';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'Ръчен баланс на бялото';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      'Задай ръчно цветната температура и отенъка.';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'Визия';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'Вижда се в редактора, не във визьора';

  @override
  String get videoRecorderFilterOriginal => 'Оригинал';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => 'Показване на филтри';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      'Избери филтър до бутона за запис или плъзни по визьора';

  @override
  String get videoRecorderNextFilterAction => 'Следващ филтър';

  @override
  String get videoRecorderPreviousFilterAction => 'Предишен филтър';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'Филтър: $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'Микрофон';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => 'Автоматично';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'Камерата избира микрофона';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'Микрофон на телефона';

  @override
  String get videoRecorderMicrophoneWired => 'Кабелен';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'Bluetooth';

  @override
  String get videoRecorderMicrophoneBluetoothHint =>
      'Bluetooth, записва с по-ниско качество';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'Нулирай всичко';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'Експозицията, фокусът и балансът на бялото се връщат на Авто, когато обърнеш камерата или я затвориш.';

  @override
  String get videoRecorderStabilizationLabel => 'Стабилизация';

  @override
  String get videoRecorderStabilizationModeOff => 'Изкл.';

  @override
  String get videoRecorderStabilizationModeStandard => 'Стандартна';

  @override
  String get videoRecorderStabilizationModeCinematic => 'Кинематографична';

  @override
  String get videoRecorderStabilizationModeCinematicExtended =>
      'Кинематографична разширена';

  @override
  String get videoRecorderStabilizationModePreviewOptimized =>
      'Оптимизирана за преглед';

  @override
  String get videoRecorderStabilizationModeLowLatency => 'Ниска латентност';

  @override
  String get videoRecorderStabilizationModeAuto => 'Авто';

  @override
  String get videoRecorderFlashValueOff => 'Изкл.';

  @override
  String get videoRecorderFlashValueOn => 'Вкл.';

  @override
  String get videoRecorderFlashValueAuto => 'Авто';

  @override
  String get videoRecorderTimerValueOff => 'Изкл.';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3 секунди';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5 секунди';

  @override
  String get videoRecorderTimerValueTenSeconds => '10 секунди';

  @override
  String get videoRecorderAspectRatioValueSquare => 'Квадратно';

  @override
  String get videoRecorderAspectRatioValueVertical => 'Вертикално';

  @override
  String get videoRecorderCameraValueFront => 'Предна камера';

  @override
  String get videoRecorderCameraValueBack => 'Задна камера';

  @override
  String get videoRecorderLibraryEmptyLabel =>
      'Библиотека с клипове, няма клипове';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'Отвори библиотеката с клипове, $clipCount клипа',
      one: 'Отвори библиотеката с клипове, 1 клип',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'Отвори стоп-моушън библиотеката, $frameCount кадъра',
      one: 'Отвори стоп-моушън библиотеката, 1 кадър',
      zero: 'Отвори стоп-моушън библиотеката',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'Камера';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'Отвори камерата';

  @override
  String get videoEditorLibraryLabel => 'Библиотека';

  @override
  String get videoEditorTextLabel => 'Текст';

  @override
  String get videoEditorDrawLabel => 'Начертайте';

  @override
  String get videoEditorCensorLabel => 'Цензура';

  @override
  String get videoEditorBlurLabel => 'Замъгляване';

  @override
  String get videoEditorFilterLabel => 'Филтър';

  @override
  String get videoEditorTuneLabel => 'Настройка';

  @override
  String get videoEditorEffectsLabel => 'Ефекти';

  @override
  String get videoEditorOpenEffectsSemanticLabel =>
      'Отвори редактора на ефекти';

  @override
  String get videoEditorEffectNone => 'Без';

  @override
  String get videoEditorEffectGlitch => 'Глич';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => 'Пикселизация';

  @override
  String get videoEditorEffectRgbSplit => 'RGB разделяне';

  @override
  String get videoEditorEffectTvStatic => 'Шум';

  @override
  String get videoEditorEffectPixelPulse => 'Пикселен пулс';

  @override
  String get videoEditorEffectOldFilm => 'Стар филм';

  @override
  String get videoEditorEffectStrobe => 'Стробоскоп';

  @override
  String get videoEditorEffectNegativeFlash => 'Негативна светкавица';

  @override
  String get videoEditorEffectVignette => 'Винетка';

  @override
  String get videoEditorEffectBlockGlitch => 'Блоков глич';

  @override
  String get videoEditorEffectFilmGrain => 'Филмово зърно';

  @override
  String get videoEditorEffectSignalInterference => 'Смущения';

  @override
  String get videoEditorEffectCrt => 'CRT';

  @override
  String get videoEditorEffectShake => 'Тресене';

  @override
  String get videoEditorEffectZoomPulse => 'Пулсиращ зум';

  @override
  String get videoEditorEffectMirror => 'Огледало';

  @override
  String get videoEditorEffectKaleidoscope => 'Калейдоскоп';

  @override
  String get videoEditorEffectSplitScreen => 'Разделен екран';

  @override
  String get videoEditorEffectWave => 'Вълна';

  @override
  String get videoEditorEffectGlow => 'Сияние';

  @override
  String get videoEditorEffectEcho => 'Ехо';

  @override
  String get videoEditorEffectTimeSplit => 'Разделено време';

  @override
  String get videoEditorEffectTimeMirror => 'Огледало на времето';

  @override
  String get videoEditorEffectLenticular => 'Стерео картичка';

  @override
  String get videoEditorEffectLongExposure => 'Дълга експозиция';

  @override
  String get videoEditorEffectMotionOnly => 'Само движение';

  @override
  String get videoEditorEffectStutter => 'Накъсване';

  @override
  String get videoEditorEffectTimeWarp => 'Изкривено време';

  @override
  String get videoEditorEffectCloneTrail => 'Следа от клонинги';

  @override
  String get videoEditorEffectTapeRewind => 'Превъртане на касета';

  @override
  String get videoEditorEffectDatamosh => 'Датамош';

  @override
  String get videoEditorEffectPixelSort => 'Сортиране на пиксели';

  @override
  String get videoEditorEffectDeepFried => 'Дийп фрайд';

  @override
  String get videoEditorEffectPixelStretch => 'Разтягане на пиксели';

  @override
  String get videoEditorEffectFisheye => 'Рибешко око';

  @override
  String get videoEditorEffectPinch => 'Свиване';

  @override
  String get videoEditorEffectDrops => 'Капки';

  @override
  String get videoEditorEffectLightLeak => 'Светлинен отблясък';

  @override
  String get videoEditorEffectLightRays => 'Светлинни лъчи';

  @override
  String get videoEditorEffectAnamorphic => 'Анаморфен';

  @override
  String get videoEditorEffectPrism => 'Призма';

  @override
  String get videoEditorEffectWindowLight => 'Светлина от прозорец';

  @override
  String get videoEditorEffectSpotlight => 'Прожектор';

  @override
  String get videoEditorEffectDisco => 'Диско';

  @override
  String get videoEditorEffectLaser => 'Лазер';

  @override
  String get videoEditorEffectLightning => 'Мълния';

  @override
  String get videoEditorEffectLensFlare => 'Отблясък от обектива';

  @override
  String get videoEditorEffectPoliceLights => 'Полицейски светлини';

  @override
  String get videoEditorEffectAurora => 'Северно сияние';

  @override
  String get videoEditorEffectFirelight => 'Светлина от огън';

  @override
  String get videoEditorEffectBlackLight => 'Черна светлина';

  @override
  String get videoEditorEffectInstantPhoto => 'Моментална снимка';

  @override
  String get videoEditorEffectWebcam => 'Уебкамера 2005';

  @override
  String get videoEditorEffectBrokenScreen => 'Счупен екран';

  @override
  String get videoEditorEffectDigitalRain => 'Дигитален дъжд';

  @override
  String get videoEditorEffectChalkboard => 'Черна дъска';

  @override
  String get videoEditorEffectUnderwater => 'Под вода';

  @override
  String get videoEditorEffectBlackHole => 'Черна дупка';

  @override
  String get videoEditorEffectInsectEye => 'Око на насекомо';

  @override
  String get videoEditorEffectStarGlint => 'Звезден блясък';

  @override
  String get videoEditorEffectTilt3d => '3D наклон';

  @override
  String get videoEditorEffectFrozenWindow => 'Блокирал прозорец';

  @override
  String get videoEditorEffectPixelDust => 'Пикселен прах';

  @override
  String get videoEditorEffectRobotVision => 'Поглед на робот';

  @override
  String get videoEditorEffectKnitted => 'Плетиво';

  @override
  String get videoEditorEffectLineRelief => 'Релеф от линии';

  @override
  String get videoEditorEffectFunhouseMirror => 'Криво огледало';

  @override
  String get videoEditorEffectMirrorLake => 'Огледално езеро';

  @override
  String get videoEditorEffectFrost => 'Ледени цветя';

  @override
  String get videoEditorEffectNeonFrame => 'Неонова рамка';

  @override
  String get videoEditorEffectPassingCar => 'Минаваща кола';

  @override
  String get videoEditorEffectPhotoRain => 'Дъжд от снимки';

  @override
  String get videoEditorEffectScratchArt => 'Драскана картина';

  @override
  String get videoEditorEffectVinyl => 'Грамофонна плоча';

  @override
  String get videoEditorEffectSandstorm => 'Пясъчна буря';

  @override
  String get videoEditorEffectSnow => 'Сняг';

  @override
  String get videoEditorEffectConfetti => 'Конфети';

  @override
  String get videoEditorEffectHearts => 'Сърца';

  @override
  String get videoEditorEffectSparkles => 'Искри';

  @override
  String get videoEditorEffectRain => 'Дъжд';

  @override
  String get videoEditorEffectLeaves => 'Листа';

  @override
  String get videoEditorEffectBlossoms => 'Листенца';

  @override
  String get videoEditorEffectBubbles => 'Мехурчета';

  @override
  String get videoEditorEffectBokeh => 'Боке';

  @override
  String get videoEditorEffectMusicNotes => 'Ноти';

  @override
  String get videoEditorEffectStars => 'Звезди';

  @override
  String get videoEditorEffectFireflies => 'Светулки';

  @override
  String get videoEditorEffectEmbers => 'Жар';

  @override
  String get videoEditorEffectMoney => 'Пари';

  @override
  String get videoEditorEffectBalloons => 'Балони';

  @override
  String get videoEditorEffectEmojiRain => 'Емоджи дъжд';

  @override
  String get videoEditorEffectFireworks => 'Фойерверки';

  @override
  String get videoEditorEffectFog => 'Мъгла';

  @override
  String get videoEditorEffectButterflies => 'Пеперуди';

  @override
  String get videoEditorEffectFlames => 'Пламъци';

  @override
  String get videoEditorEffectShootingStars => 'Падащи звезди';

  @override
  String get videoEditorEffectPaperPlanes => 'Хартиени самолетчета';

  @override
  String get videoEditorEffectStreamers => 'Серпентини';

  @override
  String get videoEditorEffectDandelions => 'Глухарчета';

  @override
  String get videoEditorEffectBats => 'Прилепи';

  @override
  String get videoEditorEffectStarFlight => 'Звезден полет';

  @override
  String get videoEditorEffectColorPowder => 'Цветен прах';

  @override
  String get videoEditorEffectTiltShift => 'Тилт-шифт';

  @override
  String get videoEditorEffectZoomBlur => 'Зум размазване';

  @override
  String get videoEditorEffectSpinBlur => 'Ротационно размазване';

  @override
  String get videoEditorEffectHandheldSway => 'Люлеене на ръчна камера';

  @override
  String get videoEditorEffectSpeedLines => 'Линии на скоростта';

  @override
  String get videoEditorEffectShockwave => 'Ударна вълна';

  @override
  String get videoEditorEffectSubwoofer => 'Субуфер';

  @override
  String get videoEditorEffectHeartbeat => 'Сърцебиене';

  @override
  String get videoEditorEffectSlowZoom => 'Бавен зум';

  @override
  String get videoEditorEffectPlasma => 'Плазма';

  @override
  String get videoEditorEffectEnergyWave => 'Енергийна вълна';

  @override
  String get videoEditorEffectSmokeBurst => 'Димен взрив';

  @override
  String get videoEditorEffectComic => 'Комикс';

  @override
  String get videoEditorEffectSwirl => 'Вихър';

  @override
  String get videoEditorEffectRipple => 'Вълнички';

  @override
  String get videoEditorEffectFlutedGlass => 'Оребрено стъкло';

  @override
  String get videoEditorEffectFrostedGlass => 'Матово стъкло';

  @override
  String get videoEditorEffectTunnel => 'Тунел';

  @override
  String get videoEditorEffectSpiralTunnel => 'Спирален тунел';

  @override
  String get videoEditorEffectHeatHaze => 'Мараня';

  @override
  String get videoEditorEffectShatteredGlass => 'Счупено стъкло';

  @override
  String get videoEditorEffectTinyPlanet => 'Малка планета';

  @override
  String get videoEditorEffectEightBit => '8-битов';

  @override
  String get videoEditorEffectAnaglyph => '3D очила';

  @override
  String get videoEditorEffectCamcorder => 'Видеокамера';

  @override
  String get videoEditorEffectHandheld => 'Екран на джобна конзола';

  @override
  String get videoEditorEffectFilmBurn => 'Изгоряла лента';

  @override
  String get videoEditorEffectLedWall => 'LED стена';

  @override
  String get videoEditorEffectCctv => 'Охранителна камера';

  @override
  String get videoEditorEffectRiso => 'Ризограф';

  @override
  String get videoEditorEffectPopArt => 'Поп арт';

  @override
  String get videoEditorEffectPaperCut => 'Изрязана хартия';

  @override
  String get videoEditorEffectCrossStitch => 'Кръстат бод';

  @override
  String get videoEditorEffectBricks => 'Тухлички';

  @override
  String get videoEditorEffectWatercolor => 'Акварел';

  @override
  String get videoEditorEffectOilPaint => 'Маслени бои';

  @override
  String get videoEditorEffectPencilSketch => 'Скица с молив';

  @override
  String get videoEditorEffectNeonEdges => 'Неонови контури';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => 'Витраж';

  @override
  String get videoEditorEffectThermal => 'Термокамера';

  @override
  String get videoEditorEffectNightVision => 'Нощно виждане';

  @override
  String get videoEditorEffectXRay => 'Рентген';

  @override
  String get videoEditorEffectHologram => 'Холограма';

  @override
  String get videoEditorEffectEmboss => 'Релеф';

  @override
  String get videoEditorEffectBlueprint => 'Чертеж';

  @override
  String get videoEditorEffectTealOrange => 'Тюркоаз и оранжево';

  @override
  String get videoEditorEffectWarmFilm => 'Топъл филм';

  @override
  String get videoEditorEffectSlideFilm => 'Диапозитив';

  @override
  String get videoEditorEffectCoolFilm => 'Студен филм';

  @override
  String get videoEditorEffectMatte => 'Матово';

  @override
  String get videoEditorEffectBleachBypass => 'Без избелване';

  @override
  String get videoEditorEffectCrossProcess => 'Кръстосана обработка';

  @override
  String get videoEditorEffectGoldenHour => 'Златен час';

  @override
  String get videoEditorEffectMoonlight => 'Лунна светлина';

  @override
  String get videoEditorEffectSilver => 'Сребро';

  @override
  String get videoEditorEffectInfrared => 'Инфрачервено';

  @override
  String get videoEditorEffectHorror => 'Ужас';

  @override
  String get videoEditorEffectColorSplash => 'Цветен акцент';

  @override
  String get videoEditorEffectCyberpunk => 'Киберпънк';

  @override
  String get videoEditorEffectVaporwave => 'Вейпъруейв';

  @override
  String get videoEditorEffectRainbowCycle => 'Цикъл на дъгата';

  @override
  String get videoEditorEffectCategoryRetro => 'Ретро';

  @override
  String get videoEditorEffectCategoryArt => 'Изкуство';

  @override
  String get videoEditorEffectCategoryGlitch => 'Глич';

  @override
  String get videoEditorEffectCategoryDistort => 'Изкривяване';

  @override
  String get videoEditorEffectCategoryLight => 'Светлина';

  @override
  String get videoEditorEffectCategoryMotion => 'Движение';

  @override
  String get videoEditorEffectCategoryTime => 'Време';

  @override
  String get videoEditorEffectCategoryParticles => 'Частици';

  @override
  String get videoEditorEffectCategoryLooks => 'Визии';

  @override
  String get videoEditorEffectCategoryIntro => 'Начало';

  @override
  String get videoEditorEffectCategoryOutro => 'Край';

  @override
  String get videoEditorEffectCategoryFavorites => 'Любими';

  @override
  String get videoEditorEffectCategoryOnVideo => 'В това видео';

  @override
  String get videoEditorEffectCategoryRecent => 'Скорошни';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return 'Добави $effect към любими';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return 'Премахни $effect от любими';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return '$effect е добавен към любими';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return '$effect е премахнат от любими';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      'Любимите не можаха да се обновят. Опитай пак.';

  @override
  String get videoEditorEffectShapeFadeColor =>
      'Цвят на преливането, от черно към бяло';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'Мекота на ръба';

  @override
  String get videoEditorEffectShapeCinemaBars => 'Брой ленти';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'Брой гънки';

  @override
  String get videoEditorEffectShapeFocusBlur => 'Сила на размазването';

  @override
  String get videoEditorEffectShapeTvGlow => 'Размер на сиянието';

  @override
  String get videoEditorEffectShapeCountdownWear => 'Износване на лентата';

  @override
  String get videoEditorEffectShapeGlitchBlocks =>
      'Форма на блоковете, от квадрати до ивици';

  @override
  String get videoEditorEffectShapePixelateSize => 'Размер на пикселите';

  @override
  String get videoEditorEffectShapeShutterBlades => 'Брой ламели';

  @override
  String get videoEditorEffectShapeBlindsSlats => 'Брой ламели';

  @override
  String get videoEditorEffectShapeInkDrops => 'Брой капки мастило';

  @override
  String get videoEditorEffectShapeZipperTeeth => 'Размер на зъбците';

  @override
  String get videoEditorEffectShapeFogDensity => 'Плътност на изпотяването';

  @override
  String get videoEditorEffectShapeWipes => 'Брой забърсвания';

  @override
  String get videoEditorEffectShapeFlakeSize => 'Размер на снежинките';

  @override
  String get videoEditorEffectShapeCoinSize => 'Размер на монетата';

  @override
  String get videoEditorEffectShapeBalloonSize => 'Размер на балоните';

  @override
  String get videoEditorEffectShapeCloudSize => 'Размер на облаците';

  @override
  String get videoEditorEffectShapePetalSize => 'Размер на листенцата';

  @override
  String get videoEditorEffectFadeIn => 'Плавно появяване';

  @override
  String get videoEditorEffectFadeOut => 'Плавно изчезване';

  @override
  String get videoEditorEffectCircleOpen => 'Отваряне в кръг';

  @override
  String get videoEditorEffectCircleClose => 'Затваряне в кръг';

  @override
  String get videoEditorEffectCinemaOpen => 'Кино отваряне';

  @override
  String get videoEditorEffectCinemaClose => 'Кино затваряне';

  @override
  String get videoEditorEffectCurtainOpen => 'Отваряне на завесата';

  @override
  String get videoEditorEffectCurtainClose => 'Затваряне на завесата';

  @override
  String get videoEditorEffectFocusIn => 'Фокусиране';

  @override
  String get videoEditorEffectFocusOut => 'Разфокусиране';

  @override
  String get videoEditorEffectTvOn => 'Включване на ТВ';

  @override
  String get videoEditorEffectTvOff => 'Изключване на ТВ';

  @override
  String get videoEditorEffectCountdown => 'Обратно броене';

  @override
  String get videoEditorEffectGlitchIn => 'Глич в началото';

  @override
  String get videoEditorEffectGlitchOut => 'Глич в края';

  @override
  String get videoEditorEffectPixelateIn => 'Пикселизация в началото';

  @override
  String get videoEditorEffectPixelateOut => 'Пикселизация в края';

  @override
  String get videoEditorEffectShutterOpen => 'Отваряне на блендата';

  @override
  String get videoEditorEffectShutterClose => 'Затваряне на блендата';

  @override
  String get videoEditorEffectBlindsOpen => 'Отваряне на щорите';

  @override
  String get videoEditorEffectBlindsClose => 'Затваряне на щорите';

  @override
  String get videoEditorEffectEyesOpen => 'Отваряне на очите';

  @override
  String get videoEditorEffectEyesClose => 'Затваряне на очите';

  @override
  String get videoEditorEffectInkIn => 'Мастило в началото';

  @override
  String get videoEditorEffectInkOut => 'Мастило в края';

  @override
  String get videoEditorEffectZipperOpen => 'Отваряне на ципа';

  @override
  String get videoEditorEffectZipperClose => 'Затваряне на ципа';

  @override
  String get videoEditorEffectBurnIn => 'Изгаряне в началото';

  @override
  String get videoEditorEffectBurnOut => 'Изгаряне в края';

  @override
  String get videoEditorEffectFoggyGlass => 'Запотено стъкло';

  @override
  String get videoEditorEffectFoggedUp => 'Стъклото се запотява';

  @override
  String get videoEditorEffectSnowWiper => 'Чистачка';

  @override
  String get videoEditorEffectSnowedIn => 'Затрупано от сняг';

  @override
  String get videoEditorEffectDayNight => 'Ден и нощ';

  @override
  String get videoEditorEffectFourSeasons => 'Четирите сезона';

  @override
  String get videoEditorEffectCube => 'Куб';

  @override
  String get videoEditorEffectBurningMotion => 'Горящо движение';

  @override
  String get videoEditorEffectEmojiMosaic => 'Емоджи мозайка';

  @override
  String get videoEditorEffectSandDrawing => 'Рисунка в пясъка';

  @override
  String get videoEditorEffectSnowCover => 'Снежна покривка';

  @override
  String get videoEditorEffectSparkler => 'Бенгалски огън';

  @override
  String get videoEditorEffectGhosts => 'Призраци';

  @override
  String get videoEditorEffectEndlessZoom => 'Безкраен зум';

  @override
  String get videoEditorEffectZoetrope => 'Зоотроп';

  @override
  String get videoEditorEffectDoodleNotebook => 'Тетрадка с драсканици';

  @override
  String get videoEditorEffectHeartBokeh => 'Боке със сърца';

  @override
  String get videoEditorEffectConfettiCannon => 'Оръдие за конфети';

  @override
  String get videoEditorEffectScratchOff => 'Изтриване';

  @override
  String get videoEditorEffectScratchCard => 'Скреч карта';

  @override
  String get videoEditorEffectBalloonsAway => 'Балоните отлитат';

  @override
  String get videoEditorEffectBalloonWall => 'Стена от балони';

  @override
  String get videoEditorEffectCloudsPart => 'Облаците се разтварят';

  @override
  String get videoEditorEffectCloudsClose => 'Облаците се затварят';

  @override
  String get videoEditorEffectPetalsAway => 'Листенцата отлитат';

  @override
  String get videoEditorEffectRosePetals => 'Листенца от рози';

  @override
  String get videoEditorFilterCategoryNatural => 'Естествени';

  @override
  String get videoEditorFilterCategoryVibrant => 'Наситени';

  @override
  String get videoEditorFilterCategoryWarm => 'Топли';

  @override
  String get videoEditorFilterCategoryCool => 'Студени';

  @override
  String get videoEditorFilterCategoryVintage => 'Винтидж';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'Черно-бели';

  @override
  String get videoEditorFilterCategoryTints => 'Оттенъци';

  @override
  String get videoEditorEffectSearchHint => 'Търсене на ефекти';

  @override
  String get videoEditorEffectSearchNoResults =>
      'Няма намерени ефекти. Пробвай друга дума.';

  @override
  String get videoEditorFilterSearchHint => 'Търсене на филтри';

  @override
  String get videoEditorFilterSearchNoResults =>
      'Няма намерени филтри. Пробвай друга дума.';

  @override
  String get videoEditorPickerSearchClose => 'Затваряне на търсенето';

  @override
  String get videoEditorFilterSettingsOpen => 'Настройки на филтъра';

  @override
  String get videoEditorFilterLightTitle => 'Светлина';

  @override
  String get videoEditorFilterLightReset => 'Нулирай светлината';

  @override
  String get videoEditorFilterColorReset => 'Нулирай цвета';

  @override
  String get videoEditorFilterOverlayTitle => 'Наслагване';

  @override
  String get videoEditorFilterOverlayReset => 'Нулирай наслагването';

  @override
  String get videoEditorFilterCastTitle => 'Цветен оттенък';

  @override
  String get videoEditorFilterCastReset => 'Нулирай цветния оттенък';

  @override
  String get videoEditorFilterBalanceTitle => 'Цветови баланс';

  @override
  String get videoEditorFilterBalanceReset => 'Нулирай цветовия баланс';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => 'Брой';

  @override
  String get videoEditorDropsSizeLabel => 'Размер';

  @override
  String get videoEditorDropsSpeedLabel => 'Скорост';

  @override
  String get videoEditorDropsFrostLabel => 'Матово стъкло';

  @override
  String get videoEditorDropsFringesLabel => 'Цветни ръбове';

  @override
  String get videoEditorDropsShuffle => 'Разбъркай';

  @override
  String get videoEditorEffectsTimeReplaced =>
      'Само един ефект от „Време“ или „Датамош“ наведнъж. Два заедно биха изглеждали различно след експортиране, затова тук заменихме другия.';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      'Само един ефект от „Време“ или „Датамош“ наведнъж. Два заедно биха изглеждали различно след експортиране.';

  @override
  String get videoEditorEffectsOnBeat => 'В ритъм';

  @override
  String get videoEditorEffectsOnBeatFinding => 'Търсене на ритъма…';

  @override
  String get videoEditorEffectsOnBeatNoBeat =>
      'Няма равномерен ритъм в този звук';

  @override
  String get videoEditorEffectsOnBeatNoSound =>
      'Добави музика или включи звука на клип';

  @override
  String get videoEditorEffectsFollowSound => 'Следвай звука';

  @override
  String get videoEditorEffectsFollowSoundOff => 'Изкл.';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'Всичко';

  @override
  String get videoEditorEffectsFollowSoundBass => 'Баси';

  @override
  String get videoEditorEffectsFollowSoundMids => 'Средни';

  @override
  String get videoEditorEffectsFollowSoundHighs => 'Високи';

  @override
  String get videoEditorEffectsFollowSoundListening => 'Слушане на звука…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'Звукът не можа да бъде прочетен, затова ефектът остава същият';

  @override
  String get videoEditorEffectSettingsOpen => 'Настройки на ефекта';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return 'Настройки: $effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds с';
  }

  @override
  String get videoEditorEffectHitDuration => 'Продължителност';

  @override
  String get videoEditorEffectHitRepeat => 'Повтаряй';

  @override
  String get videoEditorEffectHitOnce =>
      'Веднъж, където ефектът започва на времевата линия';

  @override
  String get videoEditorEffectHitInterval => 'Интервал';

  @override
  String get videoEditorEffectLookTitle => 'Външен вид';

  @override
  String get videoEditorEffectHitHorizontal => 'Хоризонтална позиция';

  @override
  String get videoEditorEffectHitVertical => 'Вертикална позиция';

  @override
  String get videoEditorEffectHitReach => 'Обхват';

  @override
  String get videoEditorEffectHitShake => 'Тръскане';

  @override
  String get videoEditorEffectHitPunch => 'Удар с мащабиране';

  @override
  String get videoEditorEffectLookReset => 'Нулирай външния вид';

  @override
  String get videoEditorEffectTimingTitle => 'Тайминг';

  @override
  String get videoEditorEffectTimingReset => 'Нулирай тайминга';

  @override
  String get videoEditorEffectMotionTitle => 'Движение';

  @override
  String get videoEditorEffectMotionReset => 'Нулирай движението';

  @override
  String get videoEditorEffectSettingFocus => 'Фокус';

  @override
  String get videoEditorEffectSettingWidth => 'Ширина';

  @override
  String get videoEditorEffectSettingDirection => 'Посока';

  @override
  String get videoEditorEffectSettingHorizontal => 'Хоризонтално';

  @override
  String get videoEditorEffectSettingVertical => 'Вертикално';

  @override
  String get videoEditorEffectSettingClockwise => 'По часовника';

  @override
  String get videoEditorEffectSettingAnticlockwise => 'Обратно на часовника';

  @override
  String get videoEditorEffectSettingZoomIn => 'Приближаване';

  @override
  String get videoEditorEffectSettingZoomOut => 'Отдалечаване';

  @override
  String get videoEditorEffectSettingSpacing => 'Разстояние';

  @override
  String get videoEditorEffectSettingAngle => 'Ъгъл';

  @override
  String get videoEditorEffectSettingHue => 'Нюанс';

  @override
  String get videoEditorEffectSettingLength => 'Дължина';

  @override
  String get videoEditorEffectSettingSensitivity => 'Чувствителност';

  @override
  String get videoEditorEffectSettingPosition => 'Позиция';

  @override
  String get videoEditorEffectSettingWind => 'Вятър';

  @override
  String get videoEditorEffectSettingDotSize => 'Размер на точките';

  @override
  String get videoEditorEffectSettingOutline => 'Контур';

  @override
  String get videoEditorEffectSettingDepth => 'Дълбочина';

  @override
  String get videoEditorEffectSettingLevels => 'Нива';

  @override
  String get videoEditorEffectSettingPixelSize => 'Размер на пикселите';

  @override
  String get videoEditorEffectSettingOffset => 'Отместване';

  @override
  String get videoEditorEffectSettingBrushSize => 'Размер на четката';

  @override
  String get videoEditorEffectSettingDensity => 'Плътност';

  @override
  String get videoEditorEffectSettingGrain => 'Зърно';

  @override
  String get videoEditorEffectSettingGrid => 'Решетка';

  @override
  String get videoEditorEffectSettingLayers => 'Слоеве';

  @override
  String get videoEditorEffectSettingShadow => 'Сянка';

  @override
  String get videoEditorEffectSettingFirstInk => 'Първо мастило';

  @override
  String get videoEditorEffectSettingSecondInk => 'Второ мастило';

  @override
  String get videoEditorEffectSettingLeftLight => 'Лява светлина';

  @override
  String get videoEditorEffectSettingRightLight => 'Дясна светлина';

  @override
  String get videoEditorEffectSettingColors => 'Цветове';

  @override
  String get videoEditorEffectSettingOriginalColors => 'Оригинални';

  @override
  String get videoEditorEffectSettingSingleColor => 'Един цвят';

  @override
  String get videoEditorEffectSettingDelay => 'Закъснение';

  @override
  String get videoEditorEffectSettingDown => 'Надолу';

  @override
  String get videoEditorEffectSettingUp => 'Нагоре';

  @override
  String get videoEditorEffectSettingRight => 'Надясно';

  @override
  String get videoEditorEffectSettingLeft => 'Наляво';

  @override
  String get videoEditorEffectSettingFrequency => 'Честота';

  @override
  String get videoEditorEffectSettingDistance => 'Разстояние';

  @override
  String get videoEditorEffectSettingScanlines => 'Сканиращи линии';

  @override
  String get videoEditorEffectSettingGrainSize => 'Размер на зърното';

  @override
  String get videoEditorEffectSettingSepia => 'Сепия';

  @override
  String get videoEditorEffectSettingFlicker => 'Трептене';

  @override
  String get videoEditorEffectSettingGlow => 'Сияние';

  @override
  String get videoEditorEffectSettingVignette => 'Винетка';

  @override
  String get videoEditorEffectSettingTempo => 'Темпо';

  @override
  String get videoEditorEffectSettingWavelength => 'Дължина на вълната';

  @override
  String get videoEditorEffectSettingRecLight => 'Мигащ REC';

  @override
  String get videoEditorEffectSettingDateStamp => 'Печат с дата';

  @override
  String get videoEditorEffectSettingDate => 'Дата';

  @override
  String get videoEditorEffectSettingDateFormat => 'Формат';

  @override
  String get videoEditorEffectSettingTime => 'Час';

  @override
  String get videoEditorEffectSettingLightShade => 'Светъл нюанс';

  @override
  String get videoEditorEffectSettingDarkShade => 'Тъмен нюанс';

  @override
  String get videoEditorEffectSettingRange => 'Обхват';

  @override
  String get videoEditorEffectSettingSoftness => 'Мекота';

  @override
  String get videoEditorEffectSettingShape => 'Форма';

  @override
  String get videoEditorEffectSettingLoop => 'Безкрайност';

  @override
  String get videoEditorEffectSettingEmoji => 'Емоджи';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'Още емоджи';

  @override
  String get videoEditorEffectSettingRoll => 'Наклон';

  @override
  String get videoEditorEffectSettingStrength => 'Сила';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect в ритъм';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel =>
      'Отваряне на редактора за настройки';

  @override
  String get videoEditorTuneBrightness => 'Яркост';

  @override
  String get videoEditorTuneContrast => 'Контраст';

  @override
  String get videoEditorTuneSaturation => 'Наситеност';

  @override
  String get videoEditorTuneExposure => 'Експозиция';

  @override
  String get videoEditorTuneHue => 'Нюанс';

  @override
  String get videoEditorTuneTemperature => 'Температура';

  @override
  String get videoEditorTuneTint => 'Отенък';

  @override
  String get videoEditorTuneFade => 'Избледняване';

  @override
  String get videoEditorTuneHighlights => 'Светлини';

  @override
  String get videoEditorTuneShadows => 'Сенки';

  @override
  String get videoEditorTuneVibrance => 'Живост';

  @override
  String get videoEditorTuneSharpen => 'Острота';

  @override
  String get videoEditorTuneColor => 'Цвят';

  @override
  String get videoEditorTuneCurve => 'Крива';

  @override
  String get videoEditorTuneLightness => 'Светлота';

  @override
  String get videoEditorTuneColorRed => 'Червено';

  @override
  String get videoEditorTuneColorOrange => 'Оранжево';

  @override
  String get videoEditorTuneColorYellow => 'Жълто';

  @override
  String get videoEditorTuneColorGreen => 'Зелено';

  @override
  String get videoEditorTuneColorAqua => 'Аквамарин';

  @override
  String get videoEditorTuneColorBlue => 'Синьо';

  @override
  String get videoEditorTuneColorPurple => 'Лилаво';

  @override
  String get videoEditorTuneColorMagenta => 'Магента';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => 'Черни';

  @override
  String get videoEditorTuneCurveMidtones => 'Средни тонове';

  @override
  String get videoEditorTuneCurveWhites => 'Бели';

  @override
  String get videoEditorTuneChanged => 'Променено';

  @override
  String get videoEditorAudioLabel => 'Аудио';

  @override
  String get videoEditorAddTitle => 'Добави';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'Отвори библиотеката';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'Отвори аудио редактора';

  @override
  String get videoEditorCaptionsLabel => 'Субтитри';

  @override
  String get videoEditorOpenCaptionsSemanticLabel =>
      'Отвори редактора на субтитри';

  @override
  String get videoEditorCaptionsStyleTab => 'Стил';

  @override
  String get videoEditorCaptionsCcOnly => 'Само CC';

  @override
  String get videoEditorCaptionsCcOnlyHint =>
      'Зрителите могат да включват и изключват субтитрите.';

  @override
  String get videoEditorCaptionsBurnedInHint =>
      'Субтитрите са част от видеото и винаги се виждат.';

  @override
  String get videoEditorCaptionsCueStart => 'Начало';

  @override
  String get videoEditorCaptionsCueEnd => 'Край';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel => 'Позиция във видеото';

  @override
  String get videoEditorCaptionsPresetCustom => 'Собствен';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'Собствен стил';

  @override
  String get videoEditorCaptionsCustomApply => 'Приложи';

  @override
  String get videoEditorCaptionsCustomFont => 'Шрифт';

  @override
  String get videoEditorCaptionsCustomTextColor => 'Цвят на текста';

  @override
  String get videoEditorCaptionsCustomBackground => 'Фон';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => 'Цвят на фона';

  @override
  String get videoEditorCaptionsCustomHighlightColor => 'Цвят на маркиране';

  @override
  String get videoEditorCaptionsCustomAnimation => 'Анимация';

  @override
  String get videoEditorCaptionsAnimationNone => 'Няма';

  @override
  String get videoEditorCaptionsAnimationFade => 'Избледняване';

  @override
  String get videoEditorCaptionsAnimationPop => 'Поп';

  @override
  String get videoEditorCaptionsAnimationSpring => 'Пружина';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'Караоке';

  @override
  String get videoEditorCaptionsEditTitle => 'Субтитри';

  @override
  String get videoEditorCaptionsGeneratingTitle => 'Слушаме…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle =>
      'Превръщаме аудиото ти в предложения за субтитри.';

  @override
  String get videoEditorCaptionsReadyAnnouncement => 'Субтитрите са готови';

  @override
  String get videoEditorCaptionsNoSpeechTitle => 'Не чухме реч';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle =>
      'Все пак можеш да напишеш субтитрите сам.';

  @override
  String get videoEditorCaptionsUnavailableTitle =>
      'Разпознаването на реч не е налично на това устройство';

  @override
  String get videoEditorCaptionsUnavailableSubtitle =>
      'Можеш да напишеш субтитрите сам.';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle =>
      'Разпознаването на реч не е разрешено';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      'Включи го в Настройки или напиши субтитрите сам.';

  @override
  String get videoEditorCaptionsFailedTitle =>
      'Транскрипцията не се получи този път';

  @override
  String get videoEditorCaptionsFailedSubtitle =>
      'Можеш да напишеш субтитрите сам.';

  @override
  String get videoEditorCaptionsStartEmptyButton => 'Ще напиша субтитрите сам';

  @override
  String get videoEditorCaptionsAddCue => 'Добави субтитър';

  @override
  String get videoEditorCaptionsCueTextHint => 'Текст на субтитъра';

  @override
  String get videoEditorCaptionsDeleteTrack => 'Премахни всички субтитри';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle =>
      'Да премахнем ли субтитрите?';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'Целият текст и времената ще бъдат загубени.';

  @override
  String get videoEditorCaptionsCloseSemanticLabel =>
      'Затвори редактора на субтитри';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => 'Потвърди субтитрите';

  @override
  String get videoEditorCaptionsPresetTitle => 'Стил на субтитрите';

  @override
  String get videoEditorCaptionsPresetSaved => 'Запазени';

  @override
  String get videoEditorCaptionsSavedStylesTitle => 'Запазени стилове';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent => 'Запази текущия стил';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'Още нищо не е запазено. Направи си собствен стил, запази го тук и използвай същия вид в следващото си видео.';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed =>
      'Запазените ти стилове не можаха да се заредят.';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'Име на стила';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'Запази стила';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => 'Запази';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle => 'Преименувай стила';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => 'Преименувай';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return 'Да изтрием ли „$name“?';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'Субтитрите, които вече използват този стил, запазват вида си.';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return 'Приложи $name';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return 'Още опции за $name';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return 'Плъзни, за да пренаредиш $name';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return 'Запазено като „$name“';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed =>
      'Стилът не можа да се запази.';

  @override
  String get videoEditorTitleStylesLabel => 'Стилове';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel =>
      'Запазени стилове за този текст';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'Още нищо не е запазено. Оформи текста си както ти харесва, запази стила тук и използвай същия вид в следващото си видео.';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'Текстът, който вече използва този стил, запазва вида си.';

  @override
  String get videoEditorEffectStylesTitle => 'Стилове с ефекти';

  @override
  String get videoEditorEffectStylesReadyMade => 'Готови';

  @override
  String get videoEditorEffectStyleHomeVideo => 'Домашно видео';

  @override
  String get videoEditorEffectStyleSilentMovie => 'Ням филм';

  @override
  String get videoEditorEffectStyleDaydream => 'Блян';

  @override
  String get videoEditorEffectStyleSummerEvening => 'Лятна вечер';

  @override
  String get videoEditorEffectStyleClubNight => 'Клубна нощ';

  @override
  String get videoEditorEffectStyleNeonRain => 'Неонов дъжд';

  @override
  String get videoEditorEffectStyleHauntedNight => 'Призрачна нощ';

  @override
  String get videoEditorEffectStyleComicAction => 'Комиксов екшън';

  @override
  String get videoEditorEffectStylesSaveCurrent =>
      'Запази ефектите на това видео';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'Прилагането на стил заменя ефектите на това видео. С Отмяна ги връщаш.';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'Първо добави ефект към това видео, после запази вида тук.';

  @override
  String get videoEditorEffectStylesEmpty =>
      'Още нищо не е запазено. Запази тук своя микс от ефекти и дай на следващото си видео същия вид с едно докосване.';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'Видеата, които вече използват този стил, запазват ефектите си.';

  @override
  String get videoEditorCaptionsPresetClassic => 'Класически';

  @override
  String get videoEditorCaptionsPresetKaraoke => 'Караоке';

  @override
  String get videoEditorCaptionsPresetPop => 'Поп';

  @override
  String get videoEditorCaptionsPresetZoom => 'Zoom';

  @override
  String get videoEditorCaptionsPresetSpring => 'Спринг';

  @override
  String get videoEditorCaptionsPresetMono => 'Моно';

  @override
  String get videoEditorCaptionsPresetHeadline => 'Заглавие';

  @override
  String get videoEditorCaptionsPresetTypewriter => 'Пишеща машина';

  @override
  String get videoEditorCaptionsPresetMarker => 'Маркер';

  @override
  String get videoEditorCaptionsPresetScript => 'Калиграфия';

  @override
  String get videoEditorCaptionsPresetRetro => 'Ретро';

  @override
  String get videoEditorCaptionsPresetElegant => 'Елегантен';

  @override
  String get videoEditorCaptionsPresetBubble => 'Балонче';

  @override
  String get videoEditorCaptionsPresetNeon => 'Неон';

  @override
  String get videoEditorCaptionsPresetBold => 'Удебелен';

  @override
  String get videoEditorCaptionsPresetDreamy => 'Мечтателен';

  @override
  String get videoEditorCaptionsPresetOcean => 'Океан';

  @override
  String get videoEditorCaptionsPresetSunny => 'Слънчев';

  @override
  String get videoEditorCaptionsPresetHandwritten => 'Ръкописен';

  @override
  String get videoEditorCaptionsPresetSerif => 'Серифен';

  @override
  String get videoEditorCaptionsPresetStamp => 'Печат';

  @override
  String get videoEditorCaptionsPresetOutline => 'Контур';

  @override
  String get videoEditorCaptionsPresetSpotlight => 'Прожектор';

  @override
  String get videoEditorCaptionsPresetHype => 'Хайп';

  @override
  String get videoEditorCaptionsPresetMinimal => 'Минимален';

  @override
  String get videoEditorCaptionsPresetHighlighter => 'Текстмаркер';

  @override
  String get videoEditorCaptionsPresetGlow => 'Сияние';

  @override
  String get videoEditorCaptionsPresetComic => 'Комикс';

  @override
  String get videoEditorCaptionsPresetCandy => 'Бонбон';

  @override
  String get videoEditorCaptionsPresetArcade => 'Аркада';

  @override
  String get videoEditorCaptionsPresetCinema => 'Кино';

  @override
  String get videoEditorCaptionsPresetWordBox => 'Дума в каре';

  @override
  String get videoEditorCaptionsPresetWordPop => 'Изскачаща дума';

  @override
  String get videoEditorCaptionsPresetSingAlong => 'Пеене заедно';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'Телепромптер';

  @override
  String get videoEditorCaptionsPresetOneWord => 'Една дума';

  @override
  String get videoEditorCaptionsPresetTyping => 'Писане';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'Кино жълто';

  @override
  String get videoEditorCaptionsPresetTerminal => 'Терминал';

  @override
  String get videoEditorOpenTextSemanticLabel => 'Отвори текстовия редактор';

  @override
  String get videoEditorOpenDrawSemanticLabel => 'Отвори редактора за рисуване';

  @override
  String get videoEditorOpenBlurSemanticLabel =>
      'Замъгли или пикселизирай част от видеото';

  @override
  String get videoEditorOpenFilterSemanticLabel =>
      'Отвори редактора на филтъра';

  @override
  String get videoEditorOpenStickerSemanticLabel =>
      'Отвори редактора на стикери';

  @override
  String get videoEditorAudioVisualizerLabel => 'Визуализатор';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      'Добави визуализатор, който се движи със звука';

  @override
  String get videoEditorAudioVisualizerColorLabel => 'Цвят на визуализатора';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'Ленти';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'Огледало';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'Вълна';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'Кръг';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'Глас';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'Блокчета';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'Балон';

  @override
  String get videoEditorAudioVisualizerAdd => 'Добави визуализатор';

  @override
  String get videoEditorAudioVisualizerDensityLabel => 'Плътност';

  @override
  String get videoEditorAudioVisualizerDensityFewer => 'По-малко';

  @override
  String get videoEditorAudioVisualizerDensityMore => 'Повече';

  @override
  String get videoEditorAudioVisualizerReactionLabel => 'Реакция';

  @override
  String get videoEditorAudioVisualizerReactionCalm => 'Спокойна';

  @override
  String get videoEditorAudioVisualizerReactionLively => 'Жива';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'Ширина на лентите';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => 'Тесни';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => 'Широки';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'Примерен ритъм';

  @override
  String get videoEditorSaveDraftTitle => 'Да запазим черновата?';

  @override
  String get videoEditorSaveDraftSubtitle =>
      'Запази редакциите си за по-късно или ги отхвърлете и напуснете редактора.';

  @override
  String get videoEditorSaveDraftButton => 'Запазване на черновата';

  @override
  String get videoEditorDiscardChangesButton => 'Отхвърляне на промените';

  @override
  String get videoEditorKeepEditingButton => 'Продължете да редактирате';

  @override
  String get videoEditorDeleteLayerDropZone =>
      'Изтриване на зоната за падане на слоя';

  @override
  String get videoEditorReleaseToDeleteLayer => 'Пуснете, за да изтриете слой';

  @override
  String get videoEditorDoneLabel => 'Готово';

  @override
  String get videoEditorPlayPauseSemanticLabel => 'Пускане или пауза на видео';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return 'Разделената позиция е невалидна. И двата клипа трябва да са дълги поне ${minDurationMs}ms.';
  }

  @override
  String get videoEditorSaveSelectedClip => 'Запази избрания клип';

  @override
  String get videoEditorSaveClip => 'Запазване на клипа';

  @override
  String get videoEditorClipSavedSuccess => 'Клипът е запазен в библиотеката';

  @override
  String get videoEditorClipSaveFailed => 'Не успяхме да запазим клипа';

  @override
  String get videoEditorColorPickerSemanticLabel => 'Избор на цвят';

  @override
  String get videoEditorUndoSemanticLabel => 'Отмяна';

  @override
  String get videoEditorRedoSemanticLabel => 'Повторете';

  @override
  String get videoEditorTextColorSemanticLabel => 'Цвят на текста';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'Подравняване на текст';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'Текстов фон';

  @override
  String get videoEditorTextDontWrap => 'Без пренасяне';

  @override
  String get videoEditorTextWrapAtEdges => 'Пренасяне до краищата';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'Стил на текста';

  @override
  String get videoEditorTextOutline => 'Контур';

  @override
  String get videoEditorTextOutlineThickness => 'Дебелина на контура';

  @override
  String get videoEditorTextOutlineColor => 'Цвят на контура';

  @override
  String get videoEditorTextShadow => 'Сянка';

  @override
  String get videoEditorTextShadowStrength => 'Интензивност на сянката';

  @override
  String get videoEditorTextShadowColor => 'Цвят на сянката';

  @override
  String get videoEditorTextLook => 'Ефект';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'Блясък';

  @override
  String get videoEditorTextLookHollow => 'Кухо';

  @override
  String get videoEditorTextLookChrome => 'Хром';

  @override
  String get videoEditorTextLookBreathe => 'Дишане';

  @override
  String get videoEditorTextLookEclipse => 'Затъмнение';

  @override
  String get videoEditorTextLookOnFire => 'В пламъци';

  @override
  String get videoEditorTextLookGold => 'Злато';

  @override
  String get videoEditorTextLookFillUp => 'Запълване';

  @override
  String get videoEditorTextLookDrip => 'Стичане';

  @override
  String get videoEditorTextLookPixel => 'Пиксели';

  @override
  String get videoEditorTextLookJelly => 'Желе';

  @override
  String get videoEditorTextLookZoomTrail => 'Следа';

  @override
  String get videoEditorTextLookSnowedIn => 'Заснежено';

  @override
  String get videoEditorTextLookDancing => 'Танц';

  @override
  String get videoEditorTextLookScramble => 'Разбъркано';

  @override
  String get videoEditorTextLookLava => 'Лава';

  @override
  String get videoEditorTextLookCodeRain => 'Код';

  @override
  String get videoEditorTextLookSplitFlap => 'Табло';

  @override
  String get videoEditorTextLookEarthquake => 'Трус';

  @override
  String get videoEditorTextLookShatter => 'Отломки';

  @override
  String get videoEditorTextLookCoinFlip => 'Ези-тура';

  @override
  String get videoEditorTextLookDomino => 'Домино';

  @override
  String get videoEditorTextLookOnStrings => 'На конци';

  @override
  String get videoEditorTextLookRansomNote => 'Изрезки';

  @override
  String get videoEditorTextLookMagnifier => 'Лупа';

  @override
  String get videoEditorTextLookLeopard => 'Леопард';

  @override
  String get videoEditorTextLookDiscoBall => 'Диско топка';

  @override
  String get videoEditorTextLookSprayPaint => 'Спрей';

  @override
  String get videoEditorTextLookSynthwave => 'Синтуейв';

  @override
  String get videoEditorTextLookTumble => 'Падане';

  @override
  String get videoEditorTextLookBlownAway => 'Отвяно';

  @override
  String get videoEditorTextLookGooglyEyes => 'Очички';

  @override
  String get videoEditorTextLookLittleLegs => 'Крачета';

  @override
  String get videoEditorTextLookRedacted => 'Цензура';

  @override
  String get videoEditorTextLookClouds => 'Облаци';

  @override
  String get videoEditorTextLookWordTiles => 'Плочки с букви';

  @override
  String get videoEditorTextLookSparkler => 'Бенгалски огън';

  @override
  String get videoEditorTextLookContourLines => 'Хоризонтали';

  @override
  String get videoEditorTextLookSlotMachine => 'Ротативка';

  @override
  String get videoEditorTextLookPopcorn => 'Пуканки';

  @override
  String get videoEditorTextLookWhirlwind => 'Вихрушка';

  @override
  String get videoEditorTextLookParachutes => 'Парашути';

  @override
  String get videoEditorTextLookStrength => 'Интензивност на ефекта';

  @override
  String get videoEditorTextLineHeight => 'Височина на реда';

  @override
  String get videoEditorTextLetterSpacing => 'Разстояние между буквите';

  @override
  String get videoEditorTextBold => 'Получер';

  @override
  String get videoEditorTextItalic => 'Курсив';

  @override
  String get videoEditorTextUnderline => 'Подчертаване';

  @override
  String get videoEditorTextStrikethrough => 'Зачеркване';

  @override
  String get videoEditorTextUppercase => 'Главни букви';

  @override
  String get videoEditorTextCurve => 'Извиване';

  @override
  String get videoEditorTextStyleFormat => 'Формат';

  @override
  String get videoEditorTextThickness => 'Дебелина';

  @override
  String get videoEditorTextStrength => 'Интензивност';

  @override
  String get videoEditorTextStyleInUse => 'Използва се';

  @override
  String get videoEditorTextFillSolid => 'Плътен';

  @override
  String get videoEditorTextFillGradient => 'Градиент';

  @override
  String get videoEditorTextGradientPresets => 'Шаблони';

  @override
  String get videoEditorTextGradientColors => 'Цветове';

  @override
  String get videoEditorTextGradientAddColor => 'Добави цвят';

  @override
  String get videoEditorTextGradientRemoveColor => 'Премахни последния цвят';

  @override
  String get videoEditorTextGradientSunset => 'Залез';

  @override
  String get videoEditorTextGradientOcean => 'Океан';

  @override
  String get videoEditorTextGradientRainbow => 'Дъга';

  @override
  String get videoEditorTextGradientMint => 'Мента';

  @override
  String get videoEditorTextGradientCandy => 'Бонбон';

  @override
  String get videoEditorTextGradientAurora => 'Полярно сияние';

  @override
  String get videoEditorTextGradientLeftToRight => 'Отляво надясно';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight =>
      'От горе вляво към долу вдясно';

  @override
  String get videoEditorTextGradientTopToBottom => 'Отгоре надолу';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft =>
      'От горе вдясно към долу вляво';

  @override
  String get videoEditorTextGradientRightToLeft => 'Отдясно наляво';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft =>
      'От долу вдясно към горе вляво';

  @override
  String get videoEditorTextGradientBottomToTop => 'Отдолу нагоре';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight =>
      'От долу вляво към горе вдясно';

  @override
  String get videoEditorFontSemanticLabel => 'Шрифт';

  @override
  String get videoEditorFontCategorySans => 'Безсерифни';

  @override
  String get videoEditorFontCategoryHeadline => 'Заглавия';

  @override
  String get videoEditorFontCategoryScript => 'Ръкописни и калиграфски';

  @override
  String get videoEditorFontCategorySerif => 'Серифни';

  @override
  String get videoEditorFontCategoryEffect => 'Контур и ефекти';

  @override
  String get videoEditorFontCategoryMono => 'Моно и тех';

  @override
  String get videoEditorFontCategoryThemed => 'Тематични';

  @override
  String get videoEditorFontCategoryOtherScripts => 'Други писмености';

  @override
  String get videoEditorStickerCategoryParty => 'Парти и музика';

  @override
  String get videoEditorStickerCategoryHands => 'Ръце и лица';

  @override
  String get videoEditorStickerCategoryRetro => 'Ретро и техника';

  @override
  String get videoEditorStickerCategoryTravel => 'Спорт и пътувания';

  @override
  String get videoEditorStickerCategorySigns => 'Знаци';

  @override
  String get videoEditorStickerCategoryEveryday => 'Ежедневие и красота';

  @override
  String get videoEditorNoStickersFound => 'Няма намерени стикери';

  @override
  String get videoEditorNoStickersAvailable => 'Няма налични стикери';

  @override
  String get videoEditorFailedLoadStickers => 'Не успяхме да заредим стикерите';

  @override
  String get videoEditorVoiceOverLabel => 'Глас зад кадър';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return 'Запис $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel => 'Запис на глас зад кадър';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel => 'Започни запис';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => 'Спри записа';

  @override
  String get videoEditorVoiceOverHint =>
      'Докосни, за да записваш. Добави колкото дубъла искаш.';

  @override
  String get videoEditorCensorHint =>
      'Плъзни върху това, което искаш да скриеш.';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count записа',
      one: '1 запис',
      zero: 'Все още няма записи',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => 'Изтрий последния запис';

  @override
  String get videoEditorVoiceOverPermissionTitle =>
      'Нужен е достъп до микрофона';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'Разреши достъп до микрофона, за да запишеш глас зад кадър.';

  @override
  String get videoEditorVoiceOverOpenSettings => 'Отвори настройките';

  @override
  String get videoEditorVoiceOverRecordingStarted => 'Записът започна';

  @override
  String get videoEditorVoiceOverRecordingSaved => 'Записът е запазен';

  @override
  String get videoEditorVoiceOverTooLong =>
      'Записът е по-дълъг от вашето видео';

  @override
  String get videoEditorPlaySemanticLabel => 'Играйте';

  @override
  String get videoEditorPauseSemanticLabel => 'Пауза';

  @override
  String get videoEditorVolumeSemanticLabel => 'Регулиране на силата на звука';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return 'Сила на звука $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => 'Плъзнете за регулиране';

  @override
  String get videoEditorDetachLabel => 'Откачи';

  @override
  String get videoEditorDetachSemanticLabel =>
      'Откачи избрания клип от времевата линия';

  @override
  String get videoEditorDetachTitle => 'Откачане на клип';

  @override
  String get videoEditorDetachDescription =>
      'Клипът отива върху платното, където можеш да го сложиш където искаш. Какво заема мястото му на времевата линия?';

  @override
  String get videoEditorDetachReplaceRemove => 'Нищо';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'Затвори празнината – всичко след него започва по-рано.';

  @override
  String get videoEditorDetachReplaceColor => 'Цвят';

  @override
  String get videoEditorDetachReplaceColorDetail =>
      'Задържа плътен цвят толкова, колкото е траел клипът.';

  @override
  String get videoEditorDetachReplaceImage => 'Снимка';

  @override
  String get videoEditorDetachReplaceImageDetail =>
      'Снимай кадър, който да задържи мястото му.';

  @override
  String get videoEditorDetachedClipLabel => 'Откачен клип';

  @override
  String get videoEditorDetachProgressLabel => 'Клипът се отделя…';

  @override
  String get videoEditorDetachFailed =>
      'Клипът не можа да се откачи. Времевата ти линия остава непроменена.';

  @override
  String get videoEditorFreezeFrameLabel => 'Замрази';

  @override
  String get videoEditorFreezeFrameSemanticLabel =>
      'Замрази кадъра под главата за възпроизвеждане';

  @override
  String get videoEditorFreezeFrameProgressLabel => 'Кадърът се замразява…';

  @override
  String get videoEditorFreezeFrameFailed =>
      'Кадърът не можа да се замрази. Времевата ти линия остава непроменена.';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'Премести главата за възпроизвеждане върху избрания клип, за да замразиш кадър.';

  @override
  String get videoEditorDetachImagePickFailed =>
      'Снимката не можа да се зареди.';

  @override
  String get videoEditorReattachLabel => 'Върни';

  @override
  String get videoEditorReattachSemanticLabel =>
      'Върни избрания клип на времевата линия';

  @override
  String get videoEditorBackdropLabel => 'Фон';

  @override
  String get videoEditorBackdropSemanticLabel =>
      'Смени фона, който задържа мястото';

  @override
  String get videoEditorBackdropTitle => 'Смяна на фона';

  @override
  String get videoEditorBackdropDescription =>
      'Мястото задържа стоп-кадър толкова, колкото е траел откаченият клип. Какво да показва?';

  @override
  String get videoEditorBackdropColorDetail =>
      'Избери плътен цвят или промени сегашния.';

  @override
  String get videoEditorBackdropImageDetail =>
      'Снимай нов кадър, който да задържи мястото.';

  @override
  String get videoEditorBackdropProgressLabel => 'Фонът се сменя…';

  @override
  String get videoEditorBackdropFailed =>
      'Фонът не можа да се смени. Мястото остава с предишния.';

  @override
  String get videoEditorChromaKeyLabel => 'Цветова маска';

  @override
  String get videoEditorChromaKeyTitle => 'Цветова маска';

  @override
  String get videoEditorChromaKeySemanticLabel =>
      'Настрой цветова маска за този клип';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel =>
      'Отхвърли промените по цветовата маска';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel => 'Приложи цветовата маска';

  @override
  String get videoEditorOpacityLabel => 'Непрозрачност';

  @override
  String get videoEditorOpacitySemanticLabel =>
      'Задай колко прозрачен да е избраният слой';

  @override
  String get videoEditorBlendLabel => 'Смесване';

  @override
  String get videoEditorBlendSemanticLabel =>
      'Смеси избрания слой с видеото под него';

  @override
  String get videoEditorBlendModeNormal => 'Нормален';

  @override
  String get videoEditorBlendModeMultiply => 'Умножение';

  @override
  String get videoEditorBlendModeScreen => 'Екран';

  @override
  String get videoEditorBlendModeOverlay => 'Наслагване';

  @override
  String get videoEditorBlendModeSoftLight => 'Мека светлина';

  @override
  String get videoEditorBlendModeDarken => 'Затъмняване';

  @override
  String get videoEditorBlendModeLighten => 'Изсветляване';

  @override
  String get videoEditorBlendModeAdd => 'Добавяне';

  @override
  String get videoEditorBlendModeDifference => 'Разлика';

  @override
  String get videoEditorShapeMaskLabel => 'Маска с форма';

  @override
  String get videoEditorShapeMaskSemanticLabel =>
      'Покажи избрания елемент във форма';

  @override
  String get videoEditorShapeMaskHint =>
      'Плъзни, за да преместиш формата. Събери или разтвори два пръста, за да я оразмериш или завъртиш, или плъзни дръжка, за да я разтегнеш.';

  @override
  String get videoEditorShapeMaskNone => 'Без';

  @override
  String get videoEditorShapeMaskCustom => 'Собствена';

  @override
  String get videoEditorShapeMaskDrawHint =>
      'Докосни, за да поставиш точки около областта.';

  @override
  String get videoEditorShapeMaskCloseHint =>
      'Докосни първата точка, за да затвориш формата.';

  @override
  String get videoEditorShapeMaskPointsHint =>
      'Плъзни точка, за да я преместиш. Плъзни малко кръгче, за да добавиш точка.';

  @override
  String get videoEditorShapeMaskDeletePoint => 'Изтрий точката';

  @override
  String get videoEditorShapeMaskCircle => 'Кръг';

  @override
  String get videoEditorShapeMaskRectangle => 'Правоъгълник';

  @override
  String get videoEditorShapeMaskHeart => 'Сърце';

  @override
  String get videoEditorShapeMaskStar => 'Звезда';

  @override
  String get videoEditorShapeMaskTriangle => 'Триъгълник';

  @override
  String get videoEditorShapeMaskDiamond => 'Ромб';

  @override
  String get videoEditorShapeMaskHexagon => 'Шестоъгълник';

  @override
  String get videoEditorShapeMaskSpeechBubble => 'Балонче';

  @override
  String get videoEditorShapeMaskLinear => 'Линейна';

  @override
  String get videoEditorShapeMaskInvert => 'Обърни';

  @override
  String get videoEditorShapeMaskSoftnessLabel => 'Мекота';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'Остра';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'Мека';

  @override
  String get videoEditorShapeMaskCornersLabel => 'Ъгли';

  @override
  String get videoEditorShapeMaskCornersSquare => 'Прави';

  @override
  String get videoEditorShapeMaskCornersRound => 'Заоблени';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'Добави ключов кадър, премести главата за възпроизвеждане, после отвори маската отново, за да преместиш, оразмериш, завъртиш или омекотиш формата. Тя се плъзга от ключов кадър към ключов кадър.';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel =>
      'Редактирай ключовите кадри на маската с форма';

  @override
  String get videoEditorShapeMaskBackgroundLabel => 'Фон';

  @override
  String get videoEditorChromaKeyAutoDetect => 'Автоматично разпознаване';

  @override
  String get videoEditorChromaKeyPresetGreen => 'Зелено';

  @override
  String get videoEditorChromaKeyPresetBlue => 'Синьо';

  @override
  String get videoEditorChromaKeyScreenColorLabel => 'Цвят за маскиране';

  @override
  String get videoEditorChromaKeyAmountLabel => 'Сила';

  @override
  String get videoEditorChromaKeyAmountHint =>
      'Колко от маскирания цвят изчезва';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'Мек ръб';

  @override
  String get videoEditorChromaKeyEdgeHint =>
      'Омекотява изрязването, за да не назъбва косата';

  @override
  String get videoEditorChromaKeySpillLabel => 'Махни оттенъка';

  @override
  String get videoEditorChromaKeySpillHint =>
      'Издърпва оттенъка на маскирания цвят от обекта ти';

  @override
  String get videoEditorChromaKeyFineTune => 'Фина настройка';

  @override
  String get videoEditorChromaKeyBackgroundLabel => 'Замени с';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'Нищо';

  @override
  String get videoEditorChromaKeyBackgroundBlack => 'Черно';

  @override
  String get videoEditorChromaKeyBackgroundColor => 'Цвят';

  @override
  String get videoEditorChromaKeyBackgroundImage => 'Снимка';

  @override
  String get videoEditorChromaKeyBackgroundVideo => 'Клип';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      'Каквото е зад клипа, прозира през него.';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      'Сменяш фона? Става наситен цвят или равномерно осветена бяла стена, стига да запълва кадъра и да не го носиш.';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      'Не открихме един равномерен цвят по краищата на кадъра. Избери цвета ръчно.';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'Прочитането на клипа отне твърде дълго. Опитай „Автоматично разпознаване“ отново или избери цвета ръчно.';

  @override
  String get videoEditorChromaKeyTapToPick =>
      'Докосни цвета, който искаш да махнеш';

  @override
  String get videoEditorChromaKeyDetecting => 'Търсим цвета за махане…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'Избери клип';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'Библиотеката ти е празна. Първо запази клип, после го използвай като фон.';

  @override
  String get videoEditorChromaKeyImagePickFailed =>
      'Изображението не можа да се зареди.';

  @override
  String get videoEditorChromaKeyRemove => 'Премахни цветовата маска';

  @override
  String get videoEditorChromaKeyFailed =>
      'Цветовата маска не можа да се приложи. Клипът ти остава непроменен.';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'Цветовата маска не можа да се премахне. Клипът ти остава непроменен.';

  @override
  String get videoEditorChromaKeyApplying => 'Прилагане на цветовата маска…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'Това устройство не може да показва прегледа на живо. Настройките ти важат при експорт.';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'Клип $index';
  }

  @override
  String get videoEditorDeleteLabel => 'Изтрий';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel =>
      'Изтриване на избрания елемент';

  @override
  String get videoEditorStopMotionFramesPerImageLabel => 'Кадри на изображение';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count кадъра',
      one: '1 кадър',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => 'Кадри';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    return '$count кадъра на изображение';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'Стоп-моушън кадър $position от $total';
  }

  @override
  String get videoEditorEditLabel => 'Редактиране';

  @override
  String get videoEditorEditSelectedItemSemanticLabel =>
      'Редактиране на избрания елемент';

  @override
  String get videoEditorDuplicateLabel => 'Дубликат';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel =>
      'Дублиране на избрания елемент';

  @override
  String get videoEditorCombineLabel => 'Обединяване';

  @override
  String get videoEditorSeparateLabel => 'Разделяне';

  @override
  String get videoEditorSeparateDrawingSemanticLabel =>
      'Раздели рисунката на отделни щрихи';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      'Обедини избраните рисунки в един слой';

  @override
  String get videoEditorSplitLabel => 'Сплит';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel =>
      'Разделете избрания клип';

  @override
  String get videoEditorExtractAudioLabel => 'Извличане на аудио';

  @override
  String get videoEditorClipAudioTitle => 'Аудио от клип';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'Извлечи аудио от клип и заглуши оригинала';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      'Не може да се извлече аудио: клипът не е наличен локално.';

  @override
  String get videoEditorExtractAudioFailed =>
      'Не можа да се извлече аудио. Моля, опитайте отново.';

  @override
  String get videoEditorSpeedLabel => 'Скорост';

  @override
  String get videoEditorSetClipSpeedSemanticLabel =>
      'Задаване на скорост на възпроизвеждане за избрания клип';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel =>
      'Задаване на скорост на възпроизвеждане за избрания звук';

  @override
  String get videoEditorReverseLabel => 'Обратно';

  @override
  String get videoEditorReverseClipSemanticLabel =>
      'Включване или изключване на обратно възпроизвеждане за избрания клип';

  @override
  String get videoEditorReverseProgressLabel => 'Момент, обръщаме клипа ви';

  @override
  String get videoEditorTransformLabel => 'Преобразуване';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      'Изрежете, завъртете или обърнете избрания клип';

  @override
  String get videoEditorTransformProgressLabel =>
      'Един момент, преобразуваме вашия клип';

  @override
  String get videoEditorTransformFailed =>
      'Клипът не може да бъде преобразуван. Опитайте отново.';

  @override
  String get videoEditorTransformNoLocalFile =>
      'Преобразуването е невъзможно: клипът не е наличен локално.';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      'Изрязване, завъртане или обръщане на избрания кадър';

  @override
  String get videoEditorTransformFrameProgressLabel =>
      'Само момент, преобразуваме кадъра ти';

  @override
  String get videoEditorTransformFrameFailed =>
      'Кадърът не можа да бъде преобразуван. Опитай отново.';

  @override
  String get videoEditorTransformRotateLabel => 'Завъртане';

  @override
  String get videoEditorTransformFlipLabel => 'Обръщане';

  @override
  String get videoEditorTransformResetLabel => 'Нулиране';

  @override
  String get videoEditorTransformApplySemanticLabel =>
      'Прилагане на преобразуването';

  @override
  String get videoEditorTransformCancelSemanticLabel =>
      'Отказ на преобразуването';

  @override
  String get videoEditorTransformPlayLabel => 'Възпроизвеждане';

  @override
  String get videoEditorTransformPauseLabel => 'Пауза';

  @override
  String get videoEditorReverseNoLocalFile =>
      'Не може да се обърне: клипът не е наличен локално.';

  @override
  String get videoEditorReverseFailed =>
      'Клипът не можа да се обърне. Моля, опитайте отново.';

  @override
  String get videoEditorBoomerangLabel => 'Бумеранг';

  @override
  String get videoEditorBoomerangClipSemanticLabel =>
      'Включване или изключване на бумеранг за избрания клип';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      'Превърни избраните клипове в един бумеранг';

  @override
  String get videoEditorBoomerangProgressLabel => 'Момент, правим бумеранга ти';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'Бумерангът пуска записа два пъти. Първо го съкрати до $seconds с или по-малко.';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'Не може да се направи бумеранг: клипът не е наличен локално.';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      'Оригиналният запис вече го няма, затова клипът остава бумеранг.';

  @override
  String get videoEditorBoomerangFailed =>
      'Бумерангът не можа да се направи. Опитай отново.';

  @override
  String get videoEditorStabilizeLabel => 'Стабилизиране';

  @override
  String get videoEditorStabilizeSemanticLabel =>
      'Включване или изключване на стабилизацията за избрания клип';

  @override
  String get videoEditorStabilizeProgressLabel =>
      'Момент, стабилизираме клипа ти';

  @override
  String get videoEditorStabilizeZoomHint =>
      'Леко приближава, за да стабилизира кадъра.';

  @override
  String get videoEditorUnstabilizeProgressLabel => 'Момент, връщаме оригинала';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      'Не може да се стабилизира: клипът не е наличен локално.';

  @override
  String get videoEditorStabilizeFailed =>
      'Клипът не можа да се стабилизира. Опитай отново.';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      'Оригиналният запис вече го няма, затова клипът остава стабилизиран.';

  @override
  String get videoEditorUnstabilizeFailed =>
      'Стабилизацията не можа да се изключи. Опитай отново.';

  @override
  String get videoEditorSpeedSheetTitle => 'Скорост на клипа';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'Скорост на звука';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return 'Скорост $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => 'Постоянна';

  @override
  String get videoEditorSpeedModeCurve => 'Крива';

  @override
  String get videoEditorSpeedSmoothTitle => 'Плавен забавен каданс';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'Смесва кадрите, за да тече забавеното движение. Бързите движения може да оставят призраци.';

  @override
  String get videoEditorSpeedSmoothUnavailable =>
      'Забави клипа под 1×, за да го изгладиш.';

  @override
  String get videoEditorSpeedCurveCustom => 'Персонализирана';

  @override
  String get videoEditorSpeedCurveMontage => 'Монтаж';

  @override
  String get videoEditorSpeedCurveHero => 'Герой';

  @override
  String get videoEditorSpeedCurveBullet => 'Бълет тайм';

  @override
  String get videoEditorSpeedCurveFlashIn => 'Бързо влизане';

  @override
  String get videoEditorSpeedCurveFlashOut => 'Бързо излизане';

  @override
  String get videoEditorSpeedCurveHint =>
      'Плъзни точка нагоре, за да ускориш, и надолу, за да забавиш';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return 'Точка на скоростта $index от $total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return 'Продължава $seconds сек';
  }

  @override
  String get videoEditorFadeLabel => 'Избледняване';

  @override
  String get videoEditorFadeSoundSemanticLabel =>
      'Задаване на плавно усилване и заглушаване за избрания звук';

  @override
  String get videoEditorFadeEffectSemanticLabel =>
      'Задаване на плавно появяване и изчезване за избрания ефект';

  @override
  String get videoEditorFadeSheetTitle => 'Плавно усилване и заглушаване';

  @override
  String get videoEditorFadeInLabel => 'Плавно усилване';

  @override
  String get videoEditorFadeOutLabel => 'Плавно заглушаване';

  @override
  String get videoEditorDuckingLabel => 'Приглушаване';

  @override
  String get videoEditorDuckingSemanticLabel =>
      'Приглуши избрания звук, докато някой говори';

  @override
  String get videoEditorFitClipsLabel => 'Напасни клиповете';

  @override
  String get videoEditorFitClipsSemanticLabel =>
      'Напасни клиповете към този звук';

  @override
  String get videoEditorUnlockClipsSemanticLabel =>
      'Откачи клиповете от този звук';

  @override
  String get videoEditorClipsFitToSound =>
      'Клиповете съвпадат със звука. Ако изрежеш един, останалите се нагласят.';

  @override
  String get videoEditorClipsUnlockedFromSound =>
      'Клиповете са откачени от звука.';

  @override
  String get videoEditorClipsCannotFitSound =>
      'Твърде много клипове за този звук.';

  @override
  String get videoEditorSoundLockedSemanticLabel =>
      'Клиповете са заключени към този звук';

  @override
  String get videoEditorDuckingSheetTitle => 'Място за гласовете';

  @override
  String get videoEditorDuckingSwitchLabel =>
      'Приглушавай, докато някой говори';

  @override
  String get videoEditorDuckingDescription =>
      'Става по-тих, когато гласът зад кадър говори, и после се връща.';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'Запиши глас зад кадър и този звук ще става по-тих, когато говориш.';

  @override
  String get videoEditorDuckingStrengthLabel => 'Колко по-тихо';

  @override
  String get videoEditorVoiceEffectLabel => 'Глас';

  @override
  String get videoEditorVoiceEffectSemanticLabel =>
      'Добавяне на гласов ефект към избрания звук';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'Гласови ефекти';

  @override
  String get videoEditorVoiceEffectOriginal => 'Оригинал';

  @override
  String get videoEditorVoiceEffectHighPitch => 'Бурундук';

  @override
  String get videoEditorVoiceEffectLowPitch => 'Дълбок';

  @override
  String get videoEditorVoiceEffectRobot => 'Робот';

  @override
  String get videoEditorVoiceEffectEcho => 'Ехо';

  @override
  String get videoEditorVoiceEffectReverb => 'Реверб';

  @override
  String get videoEditorVoiceEffectTelephone => 'Телефон';

  @override
  String get videoEditorVoiceEffectMegaphone => 'Мегафон';

  @override
  String get videoEditorVoiceEffectUnderwater => 'Под вода';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'Забавено + реверб';

  @override
  String get videoEditorVoiceEffectPitch => 'Височина';

  @override
  String get videoEditorVoiceEffectOriginalDescription =>
      'Точно както е записано';

  @override
  String get videoEditorVoiceEffectHighPitchDescription => 'Висок и писклив';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => 'Нисък и мощен';

  @override
  String get videoEditorVoiceEffectRobotDescription => 'Монотонен и метален';

  @override
  String get videoEditorVoiceEffectEchoDescription =>
      'Връща се отново и отново';

  @override
  String get videoEditorVoiceEffectReverbDescription =>
      'Кънти като в голяма зала';

  @override
  String get videoEditorVoiceEffectTelephoneDescription =>
      'Тънък, като по стар телефон';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription => 'Силен и дрезгав';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription =>
      'Приглушен и вълнообразен';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription =>
      'Бавен, нисък и мечтателен';

  @override
  String get videoEditorVoiceEffectLessNoise => 'По-малко шум';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'Премахва съскане, вентилатори и шум от стаята';

  @override
  String get videoEditorVoiceEffectApplying => 'Прилагане на гласовия ефект';

  @override
  String get videoEditorVoiceEffectFailed =>
      'Гласът не можа да се промени. Опитай отново.';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel =>
      'Промени басите, средните и високите на избрания клип';

  @override
  String get videoEditorEqualizerSoundSemanticLabel =>
      'Промени басите, средните и високите на избрания звук';

  @override
  String get videoEditorEqualizerSheetTitle => 'Еквалайзер';

  @override
  String get videoEditorEqualizerVoice => 'По-ясен глас';

  @override
  String get videoEditorEqualizerBassy => 'Повече бас';

  @override
  String get videoEditorEqualizerBright => 'По-ярко';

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
      'Плъзнете точка нагоре или надолу';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return 'Намали $frequency';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return 'Увеличи $frequency';
  }

  @override
  String get videoEditorTransitionSheetTitle => 'Преход';

  @override
  String get videoEditorTransitionNone => 'Без';

  @override
  String get videoEditorTransitionDissolve => 'Преливане';

  @override
  String get videoEditorTransitionFadeToBlack => 'Затъмняване';

  @override
  String get videoEditorTransitionFadeToWhite => 'Избеляване';

  @override
  String get videoEditorTransitionSlide => 'Плъзгане';

  @override
  String get videoEditorTransitionPush => 'Избутване';

  @override
  String get videoEditorTransitionWipe => 'Избърсване';

  @override
  String get videoEditorTransitionZoomIn => 'Приближаване';

  @override
  String get videoEditorTransitionZoomOut => 'Отдалечаване';

  @override
  String get videoEditorTransitionSpin => 'Завъртане';

  @override
  String get videoEditorTransitionWhipPan => 'Рязко панорамиране';

  @override
  String get videoEditorTransitionBlur => 'Замъгляване';

  @override
  String get videoEditorTransitionGlitch => 'Глич';

  @override
  String get videoEditorTransitionFlash => 'Светкавица';

  @override
  String get videoEditorTransitionIris => 'Кръгово разкриване';

  @override
  String get videoEditorTransitionStretch => 'Разтягане';

  @override
  String get videoEditorTransitionLightLeak => 'Светлинен отблясък';

  @override
  String get videoEditorTransitionClockWipe => 'Избърсване като часовник';

  @override
  String get videoEditorTransitionDiagonalWipe => 'Диагонално избърсване';

  @override
  String get videoEditorTransitionFlip => 'Обръщане';

  @override
  String get videoEditorTransitionCube => 'Куб';

  @override
  String get videoEditorTransitionInk => 'Мастило';

  @override
  String get videoEditorTransitionGlass => 'Счупено стъкло';

  @override
  String get videoEditorTransitionWave => 'Водна вълна';

  @override
  String get videoEditorTransitionSmoke => 'Дим';

  @override
  String get videoEditorTransitionButtonSemanticLabel =>
      'Редактиране на преход';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'Циклов преход';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel =>
      'Редактиране на циклов преход';

  @override
  String get videoEditorTransitionDuration => 'Продължителност';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      'Съкратено, за да не се припокрива със съседния преход.';

  @override
  String get videoEditorTransitionCurve => 'Крива';

  @override
  String get videoEditorTransitionDirection => 'Посока';

  @override
  String get videoEditorTransitionDirectionLeft => 'Ляво';

  @override
  String get videoEditorTransitionDirectionRight => 'Дясно';

  @override
  String get videoEditorTransitionDirectionUp => 'Нагоре';

  @override
  String get videoEditorTransitionDirectionDown => 'Надолу';

  @override
  String get videoEditorTransitionDirectionUpLeft => 'Нагоре и наляво';

  @override
  String get videoEditorTransitionDirectionUpRight => 'Нагоре и надясно';

  @override
  String get videoEditorTransitionDirectionDownLeft => 'Надолу и наляво';

  @override
  String get videoEditorTransitionDirectionDownRight => 'Надолу и надясно';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return 'Крива на анимация $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'Анимация';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel =>
      'Редактиране на анимация на слоя';

  @override
  String get videoEditorKeyframeAdd => 'Добави ключов кадър';

  @override
  String get videoEditorKeyframeRemove => 'Премахни ключовия кадър';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return 'Към ключовия кадър на $time';
  }

  @override
  String get videoEditorKeyframesLabel => 'Ключови кадри';

  @override
  String get videoEditorKeyframesButtonSemanticLabel =>
      'Редактирай ключовите кадри на слоя';

  @override
  String get videoEditorKeyframesHint =>
      'Добави ключов кадър, премести главата за възпроизвеждане, после премести, оразмери или завърти слоя. Той се плъзга от ключов кадър към ключов кадър.';

  @override
  String get videoEditorClipKeyframesHint =>
      'Добави ключов кадър, премести главата за възпроизвеждане, после плъзни, приближи или завърти видеото. То се плъзга от ключов кадър към ключов кадър.';

  @override
  String get videoEditorClipKeyframesSemanticLabel =>
      'Премести, приближи и завърти клипа';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel =>
      'Глава за възпроизвеждане в клипа';

  @override
  String get videoEditorTrackLabel => 'Проследи';

  @override
  String get videoEditorTrackButtonSemanticLabel =>
      'Слоят да следва нещо, което се движи';

  @override
  String get videoEditorTrackRegionHint =>
      'Огради това, което трябва да следва';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel =>
      'Промени размера на рамката';

  @override
  String get videoEditorTrackStartSemanticLabel => 'Започни проследяването';

  @override
  String get videoEditorTrackProgressLabel => 'Проследявам го през клипа…';

  @override
  String get videoEditorTrackUnavailable =>
      'Проследяването не работи за този клип.';

  @override
  String get videoEditorTrackNotFollowed =>
      'Не успях да го проследя. Огради нещо с повече детайли.';

  @override
  String get videoEditorTrackFailed =>
      'Проследяването не стана. Опитай отново.';

  @override
  String get videoEditorTrackLostPartway =>
      'Изгубено по пътя. Оттам слоят остава на място.';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      'Ефектът да следва нещо, което се движи';

  @override
  String get videoEditorTrackEffectLostPartway =>
      'Изгубено по пътя. Оттам ефектът остава на място.';

  @override
  String get videoEditorEffectFollowsFramed => 'Следва това, което огради';

  @override
  String get videoEditorEffectStopFollowing => 'Спри следването';

  @override
  String get videoEditorLoopLabel => 'Подравни цикъла';

  @override
  String get videoEditorLoopSemanticLabel => 'Подравни цикъла';

  @override
  String get videoEditorLoopAlreadySmooth =>
      'Това вече се върти гладко в цикъл.';

  @override
  String get videoEditorLoopFailed =>
      'Цикълът не можа да се провери. Опитай отново.';

  @override
  String get videoEditorLoopUnavailableTitle =>
      'Този цикъл не може да се подравни';

  @override
  String get videoEditorLoopUnavailableBody =>
      '„Подравни цикъла“ напасва края на видеото ти към началото, за да се повтаря без видим скок.';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'Тук последният кадър е твърде различен от първия. Става най-добре, когато видеото завършва така, както е започнало.';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'Нужни са обикновени видеоклипове, без преходи, криви на скоростта, маски, ключови кадри, снимки или стоп-моушън.';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return 'Работи само за видеа до $seconds секунди.';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      'Последната ти редакция още се обработва. Опитай пак след малко.';

  @override
  String get videoEditorKeyframeEffect => 'Ефект';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return 'Движение от ключов кадър $from до $to';
  }

  @override
  String get videoEditorLayerAnimationEnter => 'Вход';

  @override
  String get videoEditorLayerAnimationLeave => 'Изход';

  @override
  String get videoEditorLayerAnimationFade => 'Избледняване';

  @override
  String get videoEditorLayerAnimationScale => 'Мащаб';

  @override
  String get videoEditorLayerAnimationScaleFrom => 'Мащаб от';

  @override
  String get videoEditorLayerAnimationZoom => 'Зум';

  @override
  String get videoEditorLayerAnimationLoop => 'Цикъл';

  @override
  String get videoEditorLayerAnimationWiggle => 'Поклащане';

  @override
  String get videoEditorLayerAnimationBounce => 'Подскачане';

  @override
  String get videoEditorLayerAnimationTypewriter => 'Пишеща машина';

  @override
  String get videoEditorLayerAnimationWordByWord => 'Дума по дума';

  @override
  String get videoEditorLayerAnimationDrawOn => 'Линия по линия';

  @override
  String get videoEditorLayerAnimationPulse => 'Пулсиране';

  @override
  String get videoEditorLayerAnimationPulseTo => 'Свиване до';

  @override
  String get videoEditorLayerAnimationWiggleAngle => 'Наклон';

  @override
  String get videoEditorLayerAnimationBounceHeight => 'Височина';

  @override
  String get videoEditorLayerAnimationFlipSideways => 'Встрани';

  @override
  String get videoEditorLayerAnimationFlipOver => 'Отгоре надолу';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'По избор';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'Докосни видеото там, откъдето да се плъзне навътре';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'Докосни видеото там, накъдето да се плъзне навън';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel =>
      'Завършете редактирането на времевата линия';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel =>
      'Пусни предварителен преглед';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel => 'Пауза на прегледа';

  @override
  String get videoEditorAudioUntitledSound => 'Звук без заглавие';

  @override
  String get videoEditorAudioUseSound => 'Използвай';

  @override
  String get videoEditorAudioOpenSoundDetails =>
      'Отвори подробностите за звука';

  @override
  String get videoEditorAudioFileMissing =>
      'Аудиофайлът вече го няма на устройството';

  @override
  String get videoEditorAudioUntitled => 'Без заглавие';

  @override
  String get videoEditorAudioAddAudio => 'Добави аудио';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle => 'Няма налични звуци';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'Звуците ще се появят тук, когато творците споделят аудио';

  @override
  String get videoEditorAudioFailedToLoadTitle =>
      'Не успяхме да заредим звуците';

  @override
  String get videoEditorAudioSegmentInstruction =>
      'Избери аудио сегмента за видеото си';

  @override
  String get videoEditorAudioSnapToBeat => 'Подравняване по ритъма';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count удара',
      one: '1 удар',
    );
    return '$seconds с · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'Дължина на цикъла';

  @override
  String get videoEditorAudioCategoryCommunity => 'Общност';

  @override
  String get videoEditorAudioCategoryMySounds => 'Моите звуци';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => 'Ефекти';

  @override
  String get videoEditorDrawToolEraserSemanticLabel =>
      'Инструмент за изтриване';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => 'Инструмент за маркер';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => 'Инструмент молив';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'Инструмент неон';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'Инструмент дъга';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel =>
      'Инструмент калиграфия';

  @override
  String get videoEditorTimelineLabel => 'Времева линия';

  @override
  String get videoEditorVideoLabel => 'Видео';

  @override
  String get videoEditorFeedPreviewContent =>
      'Избягвайте да поставяте съдържание зад тези области.';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine Оригинали';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return 'Не успяхме да изтеглим анимацията за $names.';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'Не успяхме да изтеглим ефект от това видео. Прегледът се възпроизвежда без него.';

  @override
  String get videoEditorLookBlocked =>
      'Ефект от това видео вече не е наличен и няма да се показва.';

  @override
  String get videoEditorEffectUnsupported =>
      'Ефект от това видео не работи на това устройство и няма да се показва.';

  @override
  String get videoEditorStickersStill => 'Статични';

  @override
  String get videoEditorStickersAnimated => 'Анимирани';

  @override
  String get videoEditorStickersModeSemanticLabel =>
      'Статични или анимирани стикери';

  @override
  String get videoEditorStickerSearchHint => 'Търсене на стикери...';

  @override
  String get videoEditorInfoStickersTitle => 'Инфо';

  @override
  String get videoEditorSocialStickersTitle => 'Социални';

  @override
  String get videoEditorSocialStickerMention => 'Споменаване';

  @override
  String get videoEditorSocialStickerHashtag => 'Хаштаг';

  @override
  String get videoEditorSocialStickerSoundCredit => 'Звук';

  @override
  String get videoEditorSocialStickerMentionSample => 'твоетоиме';

  @override
  String get videoEditorSocialStickerHashtagSample => 'хаштаг';

  @override
  String get videoEditorSocialStickerChoosePerson => 'Избери човек';

  @override
  String get videoEditorSocialStickerMentionNote =>
      'Споменат е в публикацията ти и получава известие.';

  @override
  String get videoEditorSocialStickerCrew => 'Компания';

  @override
  String videoEditorSocialStickerCrewNames(String first, String second) {
    return '$first и $second';
  }

  @override
  String videoEditorSocialStickerCrewOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count души',
      one: '+$count човек',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'Мария';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'Иван';

  @override
  String get videoEditorSocialStickerCrewAdd => 'Добави човек';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return 'Премахни $name';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return 'Плъзни, за да пренаредиш $name';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum => 'Добави поне двама души.';

  @override
  String get videoEditorSocialStickerCrewFull =>
      'Повече хора не се събират в един стикер.';

  @override
  String get videoEditorSocialStickerCrewNote =>
      'Всички на него са споменати в публикацията ти и получават известие.';

  @override
  String get videoEditorSocialStickerHashtagHint => 'Въведи хаштаг';

  @override
  String get videoEditorSocialStickerHashtagNote =>
      'Добавя се и към хаштаговете на публикацията ти.';

  @override
  String get videoEditorSocialStickerLyricHint =>
      'Ред от текста на песента (по избор)';

  @override
  String get videoEditorSocialStickerLink => 'Линк';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'Уеб адрес';

  @override
  String get videoEditorSocialStickerLinkTitleHint => 'Заглавие (по избор)';

  @override
  String get videoEditorSocialStickerLinkNote =>
      'Адресът се добавя към публикацията ти.';

  @override
  String get videoEditorSocialStickerLinkInvalid => 'Това още не е уеб адрес.';

  @override
  String get videoEditorSocialStickerPlaylist => 'Плейлист';

  @override
  String get videoEditorSocialStickerPlaylistSample => 'Всичките ми рецепти';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'Заглавие';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      'Избери един от публичните си списъци. Зрителите докосват стикера, за да го отворят.';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      'Още няма публични списъци. Тук се появяват списъците, които направиш публични в профила си.';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      'Зрителите не виждат частните списъци. Направи един от тях публичен в профила си, за да го избереш тук.';

  @override
  String get videoEditorSocialStickerChallenge => 'Предизвикателство';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      'Зрителите го докосват, за да отворят предизвикателството и да се включат.';

  @override
  String get videoEditorInteractiveStickersTitle => 'Интерактивни';

  @override
  String get videoEditorSocialStickerCountdown => 'Обратно броене';

  @override
  String get videoEditorSocialStickerCountdownSample => 'Лято';

  @override
  String get videoEditorSocialStickerCountdownTitleHint => 'До какво броиш?';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      'Зрителите виждат оставащото време и могат да си сложат напомняне.';

  @override
  String get videoEditorSocialStickerCountdownOver =>
      'Този момент мина. Избери нов.';

  @override
  String get videoEditorSocialStickerRsvp => 'Ще дойда';

  @override
  String get videoEditorSocialStickerRsvpSample => 'Скейт сесия';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => 'Какво ще се случва?';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      'Зрителите могат да кажат, че ще дойдат, и да получат напомняне, когато започне.';

  @override
  String get videoEditorSocialStickerReply => 'Отговор';

  @override
  String get videoEditorSocialStickerReplyNote =>
      'Зрителите го докосват, за да видят на какво отговаряш.';

  @override
  String get videoEditorSocialStickerPoll => 'Анкета';

  @override
  String get videoEditorSocialStickerQuiz => 'Куиз';

  @override
  String get videoEditorSocialStickerSlider => 'Плъзгач';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => 'Кое?';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'Да';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'Не';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion =>
      'Vine стартира през…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion => 'Колко ти се яде?';

  @override
  String get videoEditorSocialStickerPollQuestionHint => 'Задай въпрос';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return 'Отговор $number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return 'Премахни отговор $number';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return 'Отбележи отговор $number като верен';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => 'Добави отговор';

  @override
  String get videoEditorSocialStickerPollNote =>
      'Зрителите виждат резултатите, след като гласуват. Гласовете са публични.';

  @override
  String get videoEditorSocialStickerQuizNote =>
      'Отбележи верния отговор. Зрителите го виждат, след като изберат.';

  @override
  String get videoEditorSocialStickerSliderNote =>
      'Зрителите плъзгат емоджито, за да отговорят, и виждат къде средно попада.';

  @override
  String get videoEditorSocialStickerQuestion => 'Въпрос';

  @override
  String get videoEditorSocialStickerAddYours => 'Твой ред';

  @override
  String get videoEditorSocialStickerReplies => 'Отговори';

  @override
  String get videoEditorSocialStickerQuestionSample => 'Питай ме каквото искаш';

  @override
  String get videoEditorSocialStickerAddYoursSample => 'Покажи бюрото си';

  @override
  String get videoEditorSocialStickerRepliesSample => 'Отговори с видео';

  @override
  String get videoEditorSocialStickerQuestionHint => 'Твоят въпрос';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint =>
      'Какво да покажат хората?';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'Хаштаг';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'Заглавие';

  @override
  String get videoEditorSocialStickerQuestionNote =>
      'Отговорите идват при теб като лични съобщения.';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      'Зрителите отговарят със свое видео. Всеки отговор получава този хаштаг и води обратно към твоето видео.';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'Показва видео отговорите на това видео. Зрителите го докосват, за да ги гледат.';

  @override
  String get videoEditorSocialStickerAudienceTitle => 'Кой може да отговаря';

  @override
  String get videoEditorSocialStickerAudienceEveryone => 'Всички';

  @override
  String get videoEditorSocialStickerAudienceFollowing => 'Близки';

  @override
  String get videoEditorSocialStickerAudienceCreator => 'Само аз';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'Само хората, които следваш, могат да се включат. Всички останали виждат стикера, щом някой се включи.';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'Стикерът показва само видео отговори от хората, които следваш. Всички останали го виждат, щом някой от тях отговори.';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      'Само ти можеш да се включиш. Никой друг не вижда стикера, докато не го направиш.';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'Стикерът показва само твоите видео отговори. Никой друг не го вижда, докато не отговориш.';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      'Стикерът стои в тази рамка, за да могат зрителите да го докосват';

  @override
  String get videoEditorSocialStickerSoundNote => 'Нота';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'Плоча';

  @override
  String get videoEditorSocialStickerSoundCassette => 'Касета';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'Еквалайзер';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'Плейър';

  @override
  String get videoEditorInfoStickerTime => 'Час';

  @override
  String get videoEditorInfoStickerDate => 'Дата';

  @override
  String get videoEditorInfoStickerLocation => 'Място';

  @override
  String get videoEditorInfoStickerWeather => 'Времето';

  @override
  String get videoEditorInfoStickerAltitude => 'Надморска височина';

  @override
  String get videoEditorInfoStickerBattery => 'Батерия';

  @override
  String get videoEditorInfoStickerStyleLight => 'Светъл';

  @override
  String get videoEditorInfoStickerStyleDark => 'Тъмен';

  @override
  String get videoEditorInfoStickerStyleBrand => 'Зелен';

  @override
  String get videoEditorInfoStickerStyleOutline => 'Контур';

  @override
  String get videoEditorInfoStickerStyleDigital => 'Цифров';

  @override
  String get videoEditorInfoStickerStyleAnalog => 'Аналогов';

  @override
  String get videoEditorInfoStickerStyleGlass => 'Стъкло';

  @override
  String get videoEditorInfoStickerStyleHighlight => 'Жълт';

  @override
  String get videoEditorInfoStickerStyleNeon => 'Неон';

  @override
  String get videoEditorInfoStickerStylePlain => 'Семпъл';

  @override
  String get videoEditorInfoStickerChangePlace => 'Смени мястото';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'Търсенето на места не е налично на това устройство.';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return 'Заснемане · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return 'Сега · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return 'Днес · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => 'Брояч на дни';

  @override
  String get videoEditorInfoStickerSun => 'Слънце';

  @override
  String get videoEditorInfoStickerMoon => 'Луна';

  @override
  String get videoEditorInfoStickerRecTimer => 'REC таймер';

  @override
  String get videoEditorInfoStickerStyleFilm => 'Филм';

  @override
  String get videoEditorInfoStickerStyleCamcorder => 'Видеокамера';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return 'Ден $day';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return 'Ден $day от $total';
  }

  @override
  String get videoEditorInfoStickerDayLabel => 'Ден';

  @override
  String get videoEditorInfoStickerDayTotalLabel => 'Общо дни (по желание)';

  @override
  String get videoEditorInfoStickerSymbolPin => 'Карфица';

  @override
  String get videoEditorInfoStickerSymbolFlag => 'Знаме';

  @override
  String get videoEditorInfoStickerSymbolGlobe => 'Глобус';

  @override
  String get videoEditorInfoStickerSymbolMap => 'Карта';

  @override
  String get videoEditorInfoStickerMoonNew => 'Новолуние';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => 'Растящ сърп';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => 'Първа четвърт';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => 'Растяща луна';

  @override
  String get videoEditorInfoStickerMoonFull => 'Пълнолуние';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => 'Намаляваща луна';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => 'Последна четвърт';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => 'Намаляващ сърп';

  @override
  String get videoEditorInfoStickerPlaceSearchHint => 'Потърси град или място';

  @override
  String get videoEditorInfoStickerPlaceNoResults => 'Няма намерени места';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      'Не успяхме да потърсим места. Опитай пак.';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      'Във видеото ти влиза само името на мястото, никога точното ти местоположение.';

  @override
  String get videoEditorInfoStickerLoading => 'Зарежда се…';

  @override
  String get videoEditorInfoStickerLoadFailed =>
      'Не успяхме да заредим. Опитай пак.';

  @override
  String get videoEditorInfoStickerMetAttribution => 'Данни от MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      'За по-стари видеа няма данни за времето, затова това е времето в момента.';

  @override
  String get videoEditorInfoStickerWeatherSunny => 'Слънчево';

  @override
  String get videoEditorInfoStickerWeatherClearNight => 'Ясна нощ';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy => 'Частична облачност';

  @override
  String get videoEditorInfoStickerWeatherCloudy => 'Облачно';

  @override
  String get videoEditorInfoStickerWeatherFog => 'Мъгла';

  @override
  String get videoEditorInfoStickerWeatherRain => 'Дъжд';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'Превалявания';

  @override
  String get videoEditorInfoStickerWeatherSnow => 'Сняг';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => 'Гръмотевична буря';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote =>
      'Часовете са в часовата зона на телефона ти.';

  @override
  String get videoEditorInfoStickerTemperatureLabel => 'Температура';

  @override
  String get videoEditorInfoStickerUnitLabel => 'Мерна единица';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'Ниво на батерията';

  @override
  String get videoEditorInfoStickerAdd => 'Добави стикер';

  @override
  String get videoEditorSelectFontSemanticLabel => 'Избери шрифт';

  @override
  String get videoEditorFontUnknown => 'Неизвестен';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      'Главата за възпроизвеждане трябва да е в рамките на избрания клип, за да се раздели.';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => 'Подстригване начало';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => 'Подстригване на края';

  @override
  String get videoEditorTimelineTrimClipHint =>
      'Плъзни дръжките, за да настроиш дължината на клипа';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return 'Плъзгане на клип $index';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return 'Клип $index от $total, $duration секунди';
  }

  @override
  String get videoEditorTimelineClipReorderHint =>
      'Натисни дълго, за да пренаредиш';

  @override
  String get videoEditorTimelineClipMoveLeft => 'Преместете се наляво';

  @override
  String get videoEditorTimelineClipMoveRight => 'Преместете се надясно';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'Клип $index от $total, избран';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'Клип $index от $total, неизбран';
  }

  @override
  String get videoEditorMultiSelectLabel => 'Избор';

  @override
  String get videoEditorMultiSelectSemanticLabel => 'Избор на няколко клипа';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => 'Завърши избора';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count избрани клипа',
      one: '1 избран клип',
      zero: 'Няма избрани клипове',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel =>
      'Приключване на избора на рисунки';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel =>
      'Изтриване на избраните рисунки';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count избрани рисунки',
      one: '1 избрана рисунка',
      zero: 'Няма избрани рисунки',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel =>
      'Приключване на избора на стикери';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel =>
      'Изтриване на избраните стикери';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count избрани стикера',
      one: '1 избран стикер',
      zero: 'Няма избрани стикери',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      'Обедини избраните стикери в един слой';

  @override
  String get videoEditorCopyStyleLabel => 'Копиране на стила';

  @override
  String get videoEditorPasteStyleLabel => 'Поставяне на стила';

  @override
  String get videoEditorCopyClipStyleSemanticLabel =>
      'Копиране на стила на този клип';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel =>
      'Копиране на стила на този слой';

  @override
  String get videoEditorPasteClipStyleSemanticLabel =>
      'Поставяне на копирания стил върху този клип';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel =>
      'Поставяне на копирания стил върху този слой';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'Поставяне на копирания стил върху избраните клипове';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'Поставяне на копирания стил върху избраните слоеве';

  @override
  String get videoEditorStyleCopied => 'Стилът е копиран';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Цветовата маска не можа да се постави върху $count клипа. Останалата част от стила е приложена.',
      one: 'Цветовата маска не можа да се постави върху 1 клип. Останалата част от стила е приложена.',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count избрани слоя',
      one: '1 избран слой',
      zero: 'Няма избрани слоеве',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel =>
      'Изтриване на избраните слоеве';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel =>
      'Приключване на избора на слоеве';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel =>
      'Избор на няколко слоя';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count стикера',
      one: '1 стикер',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => 'Обедини';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel =>
      'Обединяване на избраните клипове';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel =>
      'Изтриване на избраните клипове';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel =>
      'Изтриване на избраните кадри';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel =>
      'Обръщане на избраните кадри';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel =>
      'Дублиране на избраните кадри';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return 'Видеото трябва да е поне $secondsс — заснеми още няколко кадъра.';
  }

  @override
  String get videoEditorMergeProgressLabel =>
      'Един момент, обединяваме клиповете ти';

  @override
  String get videoEditorMergeFailed =>
      'Клиповете не могат да бъдат обединени. Опитай отново.';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      'Един момент, превръщаме кадрите ти в клип';

  @override
  String get videoEditorLibraryImportFailed =>
      'Кадрите не можаха да се превърнат в клип. Времевата ти линия остава непроменена.';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      'Един момент, превръщаме клипа ти в кадри';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'Клипът не можа да се превърне в кадри. Времевата ти линия остава непроменена.';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      'Кадрите не можаха да бъдат намерени. Времевата ти линия остава непроменена.';

  @override
  String get videoEditorTimelineLongPressToDragHint =>
      'Натисни дълго, за да плъзнеш';

  @override
  String get videoEditorVideoTimelineSemanticLabel => 'Времева линия на видео';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '${minutes}m ${seconds}s';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName, избрано';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel =>
      'Затворете инструмента за избор на цвят';

  @override
  String get videoEditorPickColorTitle => 'Избери цвят';

  @override
  String get videoEditorConfirmColorSemanticLabel => 'Потвърдете цвета';

  @override
  String get videoEditorEyedropperSemanticLabel => 'Избери цвят от видеото';

  @override
  String get videoEditorEyedropperHint =>
      'Докосни и плъзни, за да избереш цвят';

  @override
  String get videoEditorEyedropperCancelSemanticLabel => 'Спри избора на цвят';

  @override
  String get videoEditorHueSemanticLabel => 'Нюанс';

  @override
  String get videoEditorLevelSemanticLabel => 'Ниво';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'Размер на четката';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel =>
      'Настройки на анимацията';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'Анимация';

  @override
  String get videoEditorDrawFrameModeLabel => 'Рисувай кадър по кадър';

  @override
  String get videoEditorDrawFrameModeDescription =>
      'Всяка рисунка се вижда за миг, после я сменя следващата – като в книжка за прелистване.';

  @override
  String get videoEditorDrawFrameLengthLabel => 'Дължина на кадъра';

  @override
  String get videoEditorDrawFrameLengthToEnd => 'До края';

  @override
  String get videoEditorDrawOnionSkinLabel => 'Показвай предишните кадри';

  @override
  String get videoEditorDrawOnionSkinOff => 'Изключено';

  @override
  String videoEditorDrawOptionSemanticLabel(String setting, String value) {
    return '$setting: $value';
  }

  @override
  String videoEditorDrawFrameIndicator(String current, String total) {
    return 'Кадър $current/$total';
  }

  @override
  String videoEditorDrawFrameIndicatorSemanticLabel(
    String current,
    String total,
  ) {
    return 'Кадър $current от $total';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => 'Предишен кадър';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => 'Следващ кадър';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel =>
      'Затваряне на подробностите за публикацията';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel =>
      'Отхвърляне на диалоговия прозорец за помощ';

  @override
  String get videoMetadataGotItButton => 'Разбрах!';

  @override
  String get videoMetadataLimitReachedWarning =>
      'Лимитът от 64 KB е достигнат. Премахни малко съдържание, за да продължиш.';

  @override
  String get videoMetadataExpirationLabel => 'Изтичане';

  @override
  String get videoMetadataSelectExpirationSemanticLabel =>
      'Избери време на изтичане';

  @override
  String get videoMetadataScheduleLabel => 'Час на публикуване';

  @override
  String get videoMetadataSelectScheduleSemanticLabel =>
      'Избери час на публикуване';

  @override
  String get videoMetadataScheduleNow => 'Сега';

  @override
  String videoMetadataScheduleTonight(String time) {
    return 'Довечера в $time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return 'Утре в $time';
  }

  @override
  String get videoMetadataSchedulePickDateTime => 'Избери дата и час';

  @override
  String get videoMetadataSchedulePickerTitle => 'Кога да излезе?';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Остави поне $minutes минути.',
      one: 'Остави поне $minutes минута.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Това е след повече от $days дни. Избери по-близък момент.',
      one: 'Това е след повече от $days ден. Избери по-близък момент.',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => 'Насрочи';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'Насрочва това видео за $time';
  }

  @override
  String get videoAudienceLabel => 'Аудитория';

  @override
  String get videoAudienceEveryone => 'Всички';

  @override
  String get videoAudienceOnlyMe => 'Само аз';

  @override
  String get videoAudienceLocalHelp =>
      'Запазва се в „Чернови“ само на това устройство. За да публикуваш, избери „Всички“.';

  @override
  String get videoAudiencePrivateHelp =>
      'Качва видеото, но само ти го виждаш в Divine. По-късно можеш да го направиш публично.';

  @override
  String get privateVideoUploaded =>
      'Видеото ти е качено и само ти го виждаш. В профила ти е с катинарче.';

  @override
  String get privateVideoHideTitle => 'Да стане ли това видео лично?';

  @override
  String get privateVideoHideMessage =>
      'Изчезва от емисиите, търсенето и публичния ти профил в Divine. Харесванията, коментарите и луповете се пазят и се връщат, ако пак го направиш публично. Копия извън Divine или запазени от други хора може да останат онлайн.';

  @override
  String get privateVideoHideConfirm => 'Направи лично';

  @override
  String get privateVideoHidden =>
      'Вече само ти виждаш това видео в Divine. В профила ти е отбелязано с катинар.';

  @override
  String get privateVideoHiddenLinkWorks =>
      'Видеото вече е скрито в Divine, но файлът още се отваря с директната връзка.';

  @override
  String get privateVideoFileOpenTitle => 'Видеофайлът още е достъпен';

  @override
  String get privateVideoFileOpenMessage =>
      'Публикацията е скрита, но файлът още може да се пусне с директната връзка.';

  @override
  String get privateVideoNotFullyHiddenTitle =>
      'Това видео може да не е напълно скрито';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'Другите може още да го виждат или да отворят файла с директната връзка. Ако новият опит не помогне, изчакай няколко минути.';

  @override
  String get privateVideoChangeFailed =>
      'Не успяхме да променим кой вижда това видео. Опитай пак.';

  @override
  String get privateVideoLimitReached =>
      'Стигна лимита за лични видеа. Първо направи някое публично.';

  @override
  String get privateVideoNotOnDivine =>
      'Divine няма това видео, затова не може да бъде скрито. Ако е публикувано току-що, опитай пак след няколко минути.';

  @override
  String get privateVideoShowTitle => 'Да стане ли това видео публично?';

  @override
  String get privateVideoShowMessage =>
      'Всички ще го виждат отново, с харесванията, коментарите и луповете. Може да отнеме до 10 минути, докато се появи навсякъде.';

  @override
  String get privateVideoPostMessage =>
      'Ще бъде публикувано сега и всички ще могат да го видят.';

  @override
  String get privateVideoShowConfirm => 'Направи публично';

  @override
  String get privateVideoPublicAgain =>
      'Видеото ти отново е публично. Може да отнеме до 10 минути, докато се появи навсякъде.';

  @override
  String get privateVideoNotice => 'Само ти виждаш това видео в Divine.';

  @override
  String get privateVideoNotFound => 'Това не е едно от личните ти видеа.';

  @override
  String get profilePrivateLabel => 'Лично';

  @override
  String get profilePrivateLoadFailed => 'Личните ти видеа не се заредиха';

  @override
  String get videoMetadataTitleLabel => 'Заглавие';

  @override
  String get videoMetadataDescriptionLabel => 'Описание';

  @override
  String get videoMetadataTagsLabel => 'Етикети';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return 'Изтриване на маркер $tag';
  }

  @override
  String get videoMetadataContentWarningLabel => 'Предупреждение за съдържание';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel =>
      'Избери предупреждения за съдържание';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'Избери всичко, което важи за съдържанието ти';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'Остава включено: видеото ти има мигащ ефект';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'Остава включено: видеото ти мига бързо';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      'Проверяваме видеото ти за мигащи светлини…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'Остава включено: не успяхме да проверим видеото ти за мигащи светлини';

  @override
  String get videoMetadataFlashingNoticeTitle =>
      'Добавихме предупреждение за мигащи светлини';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'Видеото ти мига достатъчно бързо, за да засегне хора, които са чувствителни към мигаща светлина.';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      'Позволи на другите да запазват и използват повторно звука на това видео.';

  @override
  String get videoMetadataVideoReuseTitle =>
      'Позволи на другите да използват това видео';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      'Могат да го добавят към клиповете си и да го публикуват, като те посочат.';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'Лицензът на този звук не позволява повторна употреба.';

  @override
  String get publishAudioReuseDegradedWarning =>
      'Видеото ти е качено, но звукът не се публикува. Редактирай видеото, за да го споделиш.';

  @override
  String get videoMetadataCollaboratorsLabel => 'Сътрудници';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel => 'Поканете сътрудник';

  @override
  String get videoMetadataMutualFollowersSearchText => 'Взаимни последователи';

  @override
  String get videoMetadataInspiredByLabel => 'Вдъхновено от';

  @override
  String get videoMetadataSetInspiredBySemanticLabel =>
      'Комплект, вдъхновен от';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'Този творец не може да бъде посочен.';

  @override
  String get videoMetadataPostDetailsTitle => 'Детайли за публикацията';

  @override
  String get videoMetadataSavedToLibrarySnackbar => 'Запазено в библиотека';

  @override
  String get videoMetadataFailedToSaveSnackbar => 'Не успяхме да запазим';

  @override
  String get videoMetadataGoToLibraryButton => 'Отидете в библиотеката';

  @override
  String get videoMetadataSaveForLaterSemanticLabel =>
      'Бутон за запазване за по-късно';

  @override
  String get videoMetadataSavingVideoHint => 'Видеото се запазва...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return 'Запази видеото в чернови и $destination';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return 'Запази видеото в чернови. Още няма обработено видео, затова няма копие в $destination.';
  }

  @override
  String get videoMetadataSaveForLaterButton => 'Запазване за по-късно';

  @override
  String get videoMetadataPostSemanticLabel => 'Бутон за публикуване';

  @override
  String get videoMetadataPublishVideoHint => 'Публикувай видео във фийда';

  @override
  String get videoMetadataPostingVideoHint => 'Подготвяме видеото ти';

  @override
  String get videoMetadataShareReplyToFeedTitle => 'Сподели и в моя поток';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'Изключено означава, че това видео остава само в нишката с коментари.';

  @override
  String get videoMetadataFormNotReadyHint =>
      'Попълни формата, за да продължиш';

  @override
  String get videoMetadataPostButton => 'Публикувай';

  @override
  String get videoMetadataOpenPreviewSemanticLabel =>
      'Отвори прегледа на публикацията';

  @override
  String get videoMetadataShareTitle => 'Сподели';

  @override
  String get videoMetadataVideoDetailsSubtitle => 'Детайли за видеото';

  @override
  String get videoMetadataClassicDoneButton => 'Готово';

  @override
  String get videoMetadataPlayPreviewSemanticLabel =>
      'Пусни предварителен преглед';

  @override
  String get videoMetadataPausePreviewSemanticLabel => 'Пауза на прегледа';

  @override
  String get videoMetadataClosePreviewSemanticLabel =>
      'Затворете визуализацията на видеото';

  @override
  String get videoMetadataRemoveSemanticLabel => 'Премахни';

  @override
  String get fullscreenFeedRemovedMessage => 'Видеото е премахнато';

  @override
  String get fullscreenFeedEmptyMessage => 'Тук няма какво повече да се пусне';

  @override
  String get settingsBadgesTitle => 'Значки';

  @override
  String get settingsBadgesSubtitle =>
      'Приемай награди и проверявай състоянието на издадени значки.';

  @override
  String get badgesTitle => 'Значки';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'Следвай общността';

  @override
  String get badgeSubscribedAction => 'Следваш общността';

  @override
  String get badgeAcceptedHoldersTitle => 'Хора в тази общност';

  @override
  String get badgeSubscriptionLoadError =>
      'Абонаментите ви за значки не можаха да се заредят. Опитайте отново.';

  @override
  String get badgesLoadError => 'Значките не се заредиха';

  @override
  String get badgesUpdateError => 'Значката не се актуализира';

  @override
  String get badgesAwardedEmptyTitle => 'Все още няма наградени значки';

  @override
  String get badgesAwardedEmptySubtitle =>
      'Когато някой ти награди Nostr значка, тя ще се появи тук.';

  @override
  String get badgesStatusAccepted => 'Приета';

  @override
  String get badgesStatusNotAccepted => 'Неприета';

  @override
  String get badgesActionRemove => 'Махни';

  @override
  String get badgesActionAccept => 'Приеми';

  @override
  String get badgesActionReject => 'Отхвърли';

  @override
  String get badgesIssuedEmptyTitle => 'Все още няма издадени значки';

  @override
  String get badgesIssuedEmptySubtitle =>
      'Значките, които издаваш, ще показват състоянието на приемане тук.';

  @override
  String get badgesIssuedNoRecipients =>
      'Не са намерени получатели за тази награда.';

  @override
  String get badgesRecipientAcceptedStatus => 'Приета от получателя';

  @override
  String get badgesRecipientWaitingStatus => 'Очаква получателя';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Скрити ($count)',
      one: 'Скрит (1)',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => 'Възстанови';

  @override
  String get badgesHiddenSnackbar => 'Знакът е скрит';

  @override
  String get badgesHiddenSnackbarUndo => 'Отмени';

  @override
  String get badgesTabAwarded => 'Получени';

  @override
  String get badgesTabCreated => 'Създадени';

  @override
  String get badgesTabIssued => 'Раздадени';

  @override
  String get badgesCreateAction => 'Нов знак';

  @override
  String get badgesCreatedEmptyTitle => 'Още нямаш създадени знаци';

  @override
  String get badgesCreatedEmptySubtitle =>
      'Направи един и го дай на някого, който си го заслужава.';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Раздаден на $count души',
      one: 'Раздаден на 1 човек',
      zero: 'Още не е раздаден',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'Нов знак';

  @override
  String get badgeEditorEditTitle => 'Редактиране на знак';

  @override
  String get badgeEditorNameLabel => 'Име';

  @override
  String get badgeEditorNameHint => 'Крадец на сцената';

  @override
  String get badgeEditorIdentifierLabel => 'Идентификатор';

  @override
  String get badgeEditorIdentifierHelp =>
      'Част е от адреса на знака, затова остава непроменен, щом знакът вече съществува.';

  @override
  String get badgeEditorIdentifierTaken =>
      'Вече имаш знак с този идентификатор. Редактирай онзи — публикуването тук би го заместило.';

  @override
  String get badgeEditorIdentifierRequired =>
      'Всеки знак се нуждае от идентификатор — напиши го сам, ако името не го е попълнило.';

  @override
  String get badgeEditorDescriptionLabel => 'Описание';

  @override
  String get badgeEditorDescriptionHint =>
      'За този, който открадва сцената с един-единствен луп.';

  @override
  String get badgeEditorArtworkLabel => 'Изображение';

  @override
  String get badgeEditorArtworkAdd => 'Добави изображение';

  @override
  String get badgeEditorArtworkReplace => 'Замени';

  @override
  String get badgeEditorArtworkError => 'Изображението не можа да се качи';

  @override
  String get badgeEditorArtworkRequired =>
      'Всеки знак се нуждае от изображение.';

  @override
  String get badgeEditorArtworkRemove => 'Премахни изображението';

  @override
  String get badgeEditorArtworkSheetTitle => 'Изображение на знака';

  @override
  String get badgeDetailDeleteAction => 'Изтрий знака';

  @override
  String get badgeDetailDeleteTitle => 'Да изтрием ли този знак?';

  @override
  String get badgeDetailDeleteBody =>
      'Това моли релетата да премахнат знака и всички раздавания, които си направил. Релетата може да откажат, а който го е закачил, го запазва в профила си, докато сам не го махне.';

  @override
  String get badgeDetailDeleteConfirm => 'Изтрий';

  @override
  String get badgeEditorSaveAction => 'Публикувай знака';

  @override
  String get badgeEditorSaveError => 'Знакът не можа да се публикува';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays не отговориха, така че публикуването може да замести знак, който не виждаме. Нищо не е публикувано. Опитай пак или премахни тези релета.',
      one:
          '$relays не отговори, така че публикуването може да замести знак, който не виждаме. Нищо не е публикувано. Опитай пак или премахни това реле.',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'Релето на Divine не отговори, така че публикуването може да замести знак, който не виждаме. Нищо не е публикувано. Опитай пак след малко.';

  @override
  String get badgeEditorRelaysUnreachable =>
      'Не успяхме да се свържем с нито едно от релетата ти, затова нищо не е публикувано. Провери връзката си и опитай пак.';

  @override
  String get badgeEditorDefinitionMissing =>
      'Този знак вече го няма на релетата ти, така че няма какво да се обнови. Може да е изтрит в друго приложение.';

  @override
  String get relaysManageAction => 'Управление на релетата';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays не отговориха, затова нищо не е променено. Опитай пак или премахни тези релета.',
      one:
          '$relays не отговори, затова нищо не е променено. Опитай пак или премахни това реле.',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'Релето на Divine не отговори, затова нищо не е променено. Опитай пак след малко.';

  @override
  String get relaysUnreachableNothingChanged =>
      'Не успяхме да се свържем с нито едно от релетата ти, затова нищо не е променено. Провери връзката си и опитай пак.';

  @override
  String get badgeEditorLoadError => 'Този знак не можа да се зареди';

  @override
  String get badgeDetailTitle => 'Знак';

  @override
  String get badgeDetailMadeBy => 'Създаден от';

  @override
  String get badgeDetailWatchSeriesAction =>
      'Гледай поредицата с най-добрите моменти';

  @override
  String get badgeDetailRecipientsTitle => 'Раздаден на';

  @override
  String get badgeDetailNoRecipients => 'Още никой няма този знак.';

  @override
  String get badgeDetailAwardAction => 'Раздай този знак';

  @override
  String get badgeDetailEditAction => 'Редактиране на знак';

  @override
  String get badgeDetailShareAction => 'Сподели';

  @override
  String badgeDetailShareMessage(String link) {
    return 'Виж този знак в Divine: $link';
  }

  @override
  String get badgeDetailRevokeAction => 'Вземи знака обратно';

  @override
  String get badgeDetailRevokeTitle => 'Да вземем ли знака обратно?';

  @override
  String get badgeDetailRevokeBody =>
      'Това моли релетата да премахнат раздаването, което направи на този човек. Релетата може да откажат, а ако вече е закачил знака, той остава в профила му, докато сам не го махне. Така или иначе, никой не му казва.';

  @override
  String get badgeDetailRevokeSelfBody =>
      'Това моли релетата да премахнат раздаването, което направи на себе си, и сваля знака от профила ти. Ако релетата откажат изтриването, нищо не се променя.';

  @override
  String get badgeDetailRevokeConfirm => 'Вземи обратно';

  @override
  String get badgeDetailRevokeSuccess => 'Знакът е взет обратно';

  @override
  String get badgeDetailBlockClaimantsAction => 'Блокирай заявилите значката';

  @override
  String get badgeDetailBlockClaimantsTitle => 'Блокирай заявилите значката';

  @override
  String get badgeDetailBlockClaimantsLoadError =>
      'Не можахме да заредим заявилите тази значка';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle =>
      'В момента никой не заявява тази значка';

  @override
  String get badgeDetailBlockClaimantsEmptyBody =>
      'Не намерихме текущи заявили за блокиране.';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Да блокираме $count акаунта?',
      one: 'Да блокираме 1 акаунт?',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Това блокира $count акаунта, които в момента заявяват тази значка. Публикациите им ще излязат от твоите фийдове и няма да получат известие.',
      one: 'Това блокира акаунта, който в момента заявява тази значка. Публикациите му ще излязат от твоите фийдове и няма да получи известие.',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Блокирай $count акаунта',
      one: 'Блокирай 1 акаунт',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => 'Блокирай бъдещите притежатели';

  @override
  String get badgeAutoBlockHelp =>
      'При завръщане устройството проверява кой е приел значката наскоро. Блокиранията се синхронизират между устройствата. Изключването в Безопасност запазва текущите блокирания.';

  @override
  String get badgeAutoBlockEnabled =>
      'Автоматичното блокиране е включено за тази значка.';

  @override
  String get badgeDetailBlockClaimantsSuccess =>
      'Заявилите значката са блокирани';

  @override
  String get badgeDetailBlockClaimantsFailure =>
      'Не можахме да блокираме заявилите значката';

  @override
  String get badgeDetailLoadError => 'Този знак не можа да се зареди';

  @override
  String get badgeDetailMissing => 'Не намираме този знак в нито едно реле.';

  @override
  String get badgeDetailActionError => 'Не се получи';

  @override
  String get badgeAwardTitle => 'Раздаване на знак';

  @override
  String get badgeAwardPickAction => 'Избери хора';

  @override
  String get badgeAwardManualLabel => 'Или постави ключове';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => 'Избери поне един човек.';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Раздай на $count души',
      one: 'Раздай на 1 човек',
      zero: 'Раздай знак',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => 'Раздай';

  @override
  String get badgeAwardToProfileAwarded => 'Раздаден';

  @override
  String get badgeAwardToProfileSuccess => 'Знакът е раздаден';

  @override
  String get profileBadgeAwardedBy => 'Раздаден от';

  @override
  String get profileBadgeRecipients => 'Получатели';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '+още $count';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return 'Знак $name';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => 'Знак';

  @override
  String get profileBadgeFooterBody =>
      'Значките са малки награди, които всеки може да създаде в Nostr. Подари една на приятел, на творец или на някой, който ти е разведрил деня.';

  @override
  String get profileBadgeFooterLink => 'Направи си свой знак';

  @override
  String get minorAccountReviewWelcomePageTitle => 'Наръчник за семейства';

  @override
  String get minorAccountReviewWelcomeTitle => 'Още нямаш 16? Нищо страшно.';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle => 'Нужна е още една стъпка';

  @override
  String get minorAccountReviewModerationBody =>
      'Помолиха ни да разгледаме този профил по-внимателно, защото може да принадлежи на човек под 16. Този процес пази следващите стъпки лични и те насочва към правилния път за твоята възраст.';

  @override
  String get minorAccountReviewRulesTitle =>
      'Правилата не са еднакви навсякъде';

  @override
  String get minorAccountReviewRulesBody =>
      'Различните държави и региони гледат различно на ползването на социални мрежи от тийнейджъри. Затова молим семействата да не бързат, да проверят фактите и да изберат следващата стъпка заедно.';

  @override
  String get minorAccountReviewApproachTitle => 'Как Divine гледа на това';

  @override
  String get minorAccountReviewApproachBody =>
      'Смятаме, че здравословните навици с технологиите идват от спиране, размисъл и насочване на вниманието към по-добри неща, а не от следене на децата или превръщането на родителите в надзиратели. Изследванията го потвърждават.';

  @override
  String get minorAccountReviewLearnMoreTitle => 'Още за семейства';

  @override
  String get minorAccountReviewKidsPolicyCta =>
      'Прочети политиката на Divine за деца';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      'Виж наръчника на Divine за семейства с практични съвети, помощ за разговори и ресурси, които помагат на тийнейджърите да ползват социалните мрежи по-безопасно.';

  @override
  String get minorAccountReviewFamilyResourcesCta =>
      'Вземи наръчници и съвети за семейства';

  @override
  String get minorAccountReviewFooter =>
      'Ако си на 16 или повече и си попаднал(а) тук по грешка, пиши на поддръжката на Divine, за да го прегледа истински човек.';

  @override
  String get minorAccountReviewTitle => 'Преглед на профила';

  @override
  String get minorAccountReviewCheckingStatusTitle =>
      'Проверяваме състоянието на профила...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'Изчакай, докато потвърдим текущото състояние на прегледа на този профил.';

  @override
  String get minorAccountReviewDefaultTitle => 'Нужен е преглед на профила';

  @override
  String get minorAccountReviewDefaultBody =>
      'Трябва да прегледаме този профил, преди да може да ползва Divine нормално.';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'Номер на случая: $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'Номер на случая';

  @override
  String get minorAccountReviewRestrictionsTitle =>
      'Какво е ограничено в момента';

  @override
  String get minorAccountReviewRestrictionPosting => 'Публикуването е спряно';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'Коментарите, харесванията, споделянията и последванията са спрени';

  @override
  String get minorAccountReviewRestrictionMessaging =>
      'Започването и отговарянето на обикновени съобщения е спряно';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'Поддръжката и съобщението от модерацията остават достъпни';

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
      'Отвори съобщението от модерацията';

  @override
  String get minorAccountReviewOpenReviewPage => 'Отвори страницата за преглед';

  @override
  String get minorAccountReviewCheckAgain => 'Провери пак';

  @override
  String get minorAccountReviewLogOut => 'Излез';

  @override
  String get minorAccountReviewNextStepTitle => 'Следваща стъпка';

  @override
  String get minorAccountReviewNextStepBody =>
      'Отвори центъра за поддръжка или съобщението от модерацията, ако ти трябва помощ с този преглед.';

  @override
  String get minorAccountReviewInProgressTitle => 'Прегледът е в ход';

  @override
  String get minorAccountReviewInProgressBody =>
      'Засега имаме каквото ни трябва. Екипът ни преглежда случая, преди да върне нормалния достъп до профила.';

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
  String get minorAccountReviewUnder13Title => 'Профили под 13 години';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'Ако този профил е на човек под 13, родител или настойник трябва да пише на $supportEmail и да посочи номера на случая.';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle =>
      'Още не можем да ти дадем профил';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine не е направен за деца под 13, а правилата за социални мрежи по света ни връзват ръцете.\n\nМного неща в интернет те тласкат да излъжеш, за да получиш каквото искаш, и това никак не ни харесва. Това е грешният урок за живота и няма да те учим на него тук.';

  @override
  String get minorAccountReviewUnder13FamilyTitle =>
      'Какво може да направи семейството ти вместо това';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      'Родител или настойник може да държи профила и да публикува, а ти спокойно можеш да си във видеата с тях. Искаме семействата да се радват на Divine така, както им е добре.';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => 'Когато станеш на 13';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'В зависимост от правилата там, където живееш, може да се върнеш и да кандидатстваш за собствен профил. Ако тогава си между 13 и 15, ще ти трябва съгласие от родител или настойник.';

  @override
  String get minorAccountReviewUnder13HonestyTitle =>
      'Защо няма да ти кажем просто да натиснеш „назад“';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'Голяма част от интернет е устроен така, че да награждава хората за това, че казват каквото ги преведе през вратата. Не мислим, че това е супер. Да, можеш да се върнеш и да кажеш, че си по-голям, отколкото си, но това не би било честно, а ние няма да те учим да лъжеш, за да получиш каквото искаш.';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      'Опитваме се да помогнем на младите хора да използват Divine по начини, които са здравословни и позитивни за тях и за хората около тях. Освен това трябва да спазваме закони, които са различни на различни места. Така че, ако си под 13 години, отговорът е, че днес не можеш да имаш собствен акаунт.';

  @override
  String get minorAccountReviewParentSupportInstructions =>
      'Указания за родители';

  @override
  String get minorAccountReviewErrorTitle =>
      'Не успяхме да заредим състоянието на прегледа на профила ти.';

  @override
  String get minorAccountReviewErrorBody => 'Опитай пак след малко.';

  @override
  String get minorAccountReviewTryAgain => 'Опитай пак';

  @override
  String get minorAccountReviewBackToReview =>
      'Обратно към прегледа на профила';

  @override
  String get minorAccountReviewUnder13SupportTitle => 'Поддръжка за родители';

  @override
  String get minorAccountReviewUnder13Heading =>
      'Родител или настойник трябва да се свърже с Divine';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      'За профили, които вероятно са под 13, следващата стъпка е контакт от родител или настойник по имейл.';

  @override
  String get minorAccountReviewSupportEmailLabel => 'Имейл на поддръжката';

  @override
  String get minorAccountReviewCopySupportEmail =>
      'Копирай имейла на поддръжката';

  @override
  String get minorAccountReviewSupportEmailCopied =>
      'Имейлът на поддръжката е копиран';

  @override
  String get minorAccountReviewCopyCaseId => 'Копирай номера на случая';

  @override
  String get minorAccountReviewCaseIdCopied => 'Номерът на случая е копиран';

  @override
  String get minorAccountReviewUnavailable => 'Недостъпно';

  @override
  String get minorAccountReviewUnder13Instructions =>
      'Помоли родителя или настойника да посочи номера на случая и да обясни, че се свързва с Divine относно този преглед на профила.';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return 'Преглед на профил под 13 години по случай $caseId';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'Здравейте, поддръжка на Divine,\n\nаз съм родител или настойник на дете под 13 и се свързвам с Divine относно случай за преглед на профил $caseId.\n\nБлагодаря.';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle =>
      'Симулация на преглед на профил на непълнолетен';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => 'Текущо състояние';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return 'Ограничен ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'Активен';

  @override
  String get devOptionsMinorReviewStateLoading => 'Зареждане...';

  @override
  String get devOptionsMinorReviewStateError =>
      'Грешка при зареждане на състоянието';

  @override
  String get devOptionsMinorReviewClearTitle => 'Изчисти симулацията';

  @override
  String get devOptionsMinorReviewClearSubtitle =>
      'Използвай пак бекенда или активното състояние по подразбиране';

  @override
  String get devOptionsMinorReviewTeenTitle =>
      'Симулирай случай за преглед 13–15';

  @override
  String get devOptionsMinorReviewTeenSubtitle =>
      'Ограничен профил с път за контакт с родител';

  @override
  String get devOptionsMinorReviewUnder13Title =>
      'Симулирай случай за поддръжка под 13';

  @override
  String get devOptionsMinorReviewUnder13Subtitle =>
      'Ограничен профил с указания само за имейл до родител';

  @override
  String get devOptionsMinorReviewClearedToast =>
      'Симулацията на преглед на профил на непълнолетен е изчистена';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      'Симулираният случай за поддръжка под 13 е включен';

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
      'Симулация на защитен непълнолетен';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => 'Текущо състояние';

  @override
  String get devOptionsProtectedMinorStateProtected =>
      'Защитен непълнолетен (13–15)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => 'Незащитен';

  @override
  String get devOptionsProtectedMinorStateLoading => 'Зареждане…';

  @override
  String get devOptionsProtectedMinorStateError =>
      'Грешка при четене на състоянието';

  @override
  String get devOptionsProtectedMinorOverrideNone =>
      'Без замяна (реално състояние на профила)';

  @override
  String get devOptionsProtectedMinorOverrideProtected =>
      'Замяна: наложен защитен';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected =>
      'Замяна: наложен незащитен';

  @override
  String get devOptionsProtectedMinorSimulateTitle =>
      'Симулирай защитен непълнолетен (13–15)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      'Наложи състоянието „защитен непълнолетен“, за да тестваш защитите #175/#176';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle =>
      'Симулирай пълнолетен';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      'Наложи незащитен (изрично „не“, различно от липса на замяна)';

  @override
  String get devOptionsProtectedMinorClearTitle => 'Изчисти замяната';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'Върни се към реалното състояние на профила от Keycast';

  @override
  String get devOptionsProtectedMinorEnabledToast =>
      'Състоянието „защитен непълнолетен“ е наложено';

  @override
  String get devOptionsProtectedMinorNonMinorToast =>
      'Състоянието „защитен непълнолетен“ е изключено';

  @override
  String get devOptionsProtectedMinorClearedToast =>
      'Замяната „защитен непълнолетен“ е изчистена';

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
  String get commentsRecordVideoButtonLabel => 'Запис на видео коментар';

  @override
  String get commentsOpenVideoLabel => 'Отвори видео коментара';

  @override
  String get commentsMuteVideoReplyLabel => 'Заглуши видео отговора';

  @override
  String get commentsUnmuteVideoReplyLabel => 'Пусни звука на видео отговора';

  @override
  String get commentsOpenReplyParentLabel =>
      'Отвори видеото, към което е този отговор';

  @override
  String get commentsReplyParentSectionTitle => 'В отговор на';

  @override
  String commentsReplyParentLabel(String target) {
    return 'Отговор на $target';
  }

  @override
  String get commentsReplyParentFallbackLabel => 'Отговор на видео';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return 'Потвърден акаунт в $platform: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => 'Потвърдени акаунти';

  @override
  String get profileEditGetVerifiedCta => 'Потвърди се';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'Свържи социалните си мрежи, за да знаят хората, че това си наистина ти.';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'Отвори уебсайта: $url';
  }

  @override
  String get profileCouldNotOpenWebsite => 'Уебсайтът не можа да се отвори';

  @override
  String get videoMetadataEditCoverTitle => 'Редактирай корицата';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel =>
      'Отхвърляне на промените по корицата';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      'Използване на избрания кадър като корица на видеото';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'Превърти видеото, за да избереш кадър за корица';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return 'Епизод $number от $count';
  }

  @override
  String get videoEditorSeriesAddCut => 'Срежи тук';

  @override
  String get videoEditorSeriesRemoveCut => 'Премахни среза';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return 'Срез между епизод $first и епизод $second';
  }

  @override
  String get videoRecorderSixtySecondsMode => '60s поредица';

  @override
  String get videoRecorderSixtySecondsTitle => 'Една минута, на епизоди';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'Видеата в Divine са до 6,3 секунди, затова минутата ти се нарязва на епизоди, които се публикуват подред като поредица. Искаш други срезове? Премести или добави срезове в редактора.';

  @override
  String get videoMetadataTagsPickerSearchHint =>
      'Търсене или добавяне на тагове';

  @override
  String get videoMetadataTagsPickerEmptyHint =>
      'Добавете тагове, за да открият хората вашето видео';

  @override
  String get videoMetadataTagsPickerNoResults => 'Няма съвпадащи тагове';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Хаштаговете могат да са до $max знака.',
      one: 'Хаштаговете могат да са до $max знак.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Можеш да добавиш до $max хаштага.',
      one: 'Можеш да добавиш до $max хаштаг.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Можеш да добавиш до $max хаштага.',
      one: 'Можеш да добавиш до $max хаштаг.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Премахни $count, за да освободиш място.',
      one: 'Премахни един, за да освободиш място.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$count от $max знака',
      one: '$count от $max знак',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return 'Добавяне на „#$tag\"';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag, от стикер във видеото ти';
  }

  @override
  String get authUnder16Prefix => 'Още нямаш 16? Няма проблем. ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'Ето защо';

  @override
  String get generalSettingsHoldToRecord => 'Задръжте за запис';

  @override
  String get generalSettingsHoldToRecordSubtitle =>
      'Записът започва при задържане и спира при отпускане';

  @override
  String get settingsBackUpRecordings =>
      'Резервно копие на записите в галерията';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      'Запазва копие на всеки нов запис в галерията ти. Други приложения и облачните архиви на снимки могат да го виждат там.';

  @override
  String get settingsMirrorFrontCamera => 'Огледална предна камера';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      'Записва клиповете от предната камера така, както ги показва прегледът. Текстът в кадъра се чете наобратно.';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count видеа са публикувани в профила ти',
      one: 'Видеото е публикувано в профила ти',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'Изпрати съобщение';

  @override
  String get emojiPickerSearchHint => 'Търсене';

  @override
  String get emojiCategoryRecent => 'Скорошни';

  @override
  String get emojiCategorySmileys => 'Емотикони и хора';

  @override
  String get emojiCategoryAnimals => 'Животни и природа';

  @override
  String get emojiCategoryFood => 'Храна и напитки';

  @override
  String get emojiCategoryActivities => 'Дейности';

  @override
  String get emojiCategoryTravel => 'Пътувания и места';

  @override
  String get emojiCategoryObjects => 'Обекти';

  @override
  String get emojiCategorySymbols => 'Символи';

  @override
  String get emojiCategoryFlags => 'Знамена';

  @override
  String get videoEditorMarkerLabel => 'Маркер';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel =>
      'Добавяне на маркер в хронологията';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel =>
      'Премахване на маркер от хронологията';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      'Премахване на маркера при плейхеда';

  @override
  String get videoEditorDeleteTimelineMarkerTitle =>
      'Да се изтрие ли маркерът?';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'Това премахва маркера от хронологията. Редакцията ви остава непроменена.';

  @override
  String get videoEditorVolumeLongPressHint =>
      'Заглуши или включи всички писти';

  @override
  String get videoEditorSplitFailed =>
      'Разделянето не бе успешно. Моля, опитайте отново.';

  @override
  String get videoEditEditSubtitles => 'Редактирай субтитрите';

  @override
  String get subtitleEditorTitle => 'Редактирай субтитрите';

  @override
  String get subtitleEditorSave => 'Запази';

  @override
  String get subtitleEditorProcessing =>
      'Субтитрите все още се генерират. Върни се след малко.';

  @override
  String get subtitleEditorNoSpeech =>
      'В това видео не е открита реч, така че няма какво да се субтитрира.';

  @override
  String get subtitleEditorWriteOwn => 'Напиши ги сам';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'Това видео вече има субтитри. Ако напишеш нови, запазването ще замени старите.';

  @override
  String get subtitleEditorAddCue => 'Добави ред';

  @override
  String get subtitleEditorRemoveCue => 'Премахни този ред';

  @override
  String get subtitleEditorPreviewUnavailable =>
      'Видеото не може да се пусне в момента, но пак можеш да оправиш субтитрите.';

  @override
  String get subtitleEditorPlayPreview => 'Пусни видеото';

  @override
  String get subtitleEditorPausePreview => 'Спри видеото';

  @override
  String get subtitleEditorInvalidHint =>
      'Всеки ред се нуждае от текст и край след началото си.';

  @override
  String get subtitleEditorLoadError =>
      'Субтитрите не можаха да се заредят. Опитай пак.';

  @override
  String get subtitleEditorSaveSuccess => 'Субтитрите са обновени';

  @override
  String get subtitleEditorSaveError =>
      'Субтитрите не можаха да се запазят. Опитай пак.';

  @override
  String get subtitleEditorRetry => 'Опитай пак';

  @override
  String get subtitleEditorCueHint => 'Текст на надписа';

  @override
  String get imageCropEditorRotateLabel => 'Завъртане';

  @override
  String get imageCropEditorFlipLabel => 'Обръщане';

  @override
  String get imageCropEditorResetLabel => 'Нулиране';

  @override
  String get imageCropEditorCloseSemanticLabel => 'Отказ от изрязването';

  @override
  String get imageCropEditorDoneSemanticLabel => 'Прилагане на изрязването';

  @override
  String get imageCropEditorProcessing => 'Прилагане на изрязването…';

  @override
  String get backgroundUploadNotificationTitle => 'Качване на видео';

  @override
  String get monetizationSettingsTitle => 'Подкрепа за творци';

  @override
  String get monetizationSettingsSubtitle =>
      'Добави връзки за бакшиш и абонамент';

  @override
  String get monetizationSettingsIntroTitle => 'Само външни връзки';

  @override
  String get monetizationSettingsIntroBody =>
      'Добави места, които ти контролираш. Divine никога не обработва плащането и не отключва съдържание в приложението чрез тези връзки.';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count активни връзки в профила ти',
      one: '1 активна връзка в профила ти',
    );
    return '$_temp0';
  }

  @override
  String get monetizationSettingsTipSection => 'Изпрати бакшиш';

  @override
  String get monetizationSettingsSubscriptionSection =>
      'Абонирай се / подкрепи';

  @override
  String get monetizationSettingsSave => 'Запази връзките за подкрепа';

  @override
  String get monetizationSettingsSaving => 'Запазване...';

  @override
  String get monetizationSettingsSaved => 'Връзките за подкрепа са обновени';

  @override
  String get monetizationSettingsSaveFailed =>
      'Връзките за подкрепа не можаха да се запазят. Провери връзката си и опитай пак.';

  @override
  String get monetizationSettingsErrorEmpty => 'Добави хендъл или URL.';

  @override
  String get monetizationSettingsErrorInvalid =>
      'Тази връзка не изглежда правилна.';

  @override
  String get monetizationSettingsErrorWrongProvider =>
      'Използвай връзка за този доставчик.';

  @override
  String get monetizationSettingsHintCashApp =>
      '\$cashtag или връзка към cash.app';

  @override
  String get monetizationSettingsHintPayPal => 'PayPal.me хендъл или връзка';

  @override
  String get monetizationSettingsHintVenmo => 'Venmo хендъл или връзка';

  @override
  String get monetizationSettingsHintPatreon => 'Patreon хендъл или връзка';

  @override
  String get monetizationSettingsHintSubstack => 'Substack домейн или връзка';

  @override
  String get monetizationSettingsHintMedium => 'Medium хендъл или връзка';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'Open Collective слъг или връзка';

  @override
  String get profileSupportSheetTitle => 'Подкрепи този творец';

  @override
  String get profileSupportSheetBody =>
      'Тези връзки се отварят извън Divine. Нищо тук не отключва съдържание в приложението.';

  @override
  String get profileSupportTipSection => 'Изпрати бакшиш';

  @override
  String get profileSupportSubscriptionSection => 'Абонирай се / подкрепи';

  @override
  String get profileSupportButtonLabel => 'Подкрепи';

  @override
  String get monetizationTipsSettingsTitle => 'Бакшиши';

  @override
  String get monetizationTipsSettingsSubtitle =>
      'Добави незадължителни връзки за бакшиш';

  @override
  String get monetizationTipsSettingsIntroTitle =>
      'Само незадължителни бакшиши';

  @override
  String get monetizationTipsSettingsIntroBody =>
      'Бакшишите са незадължителни подаръци между хора. Те не отключват съдържание, абонаменти, функции, класиране, видимост или достъп в Divine.';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count активни връзки за бакшиш в профила ти',
      one: '1 активна връзка за бакшиш в профила ти',
    );
    return '$_temp0';
  }

  @override
  String get monetizationTipsSettingsSave => 'Запази връзките за бакшиш';

  @override
  String get monetizationTipsSettingsSaved => 'Връзките за бакшиш са обновени';

  @override
  String get profileTipButtonLabel => 'Бакшиш';

  @override
  String get profileTipSheetTitle => 'Дай бакшиш на този творец';

  @override
  String get profileTipSheetBody =>
      'Връзките за бакшиш се отварят извън Divine. Бакшишът е незадължителен и не отключва съдържание, абонаменти, функции или достъп в Divine.';

  @override
  String get settingsStorageTitle => 'Хранилище';

  @override
  String get settingsStorageUsedByDivine => 'Използвано от Divine';

  @override
  String get settingsStorageCacheLegend => 'Кеш';

  @override
  String get settingsStorageOtherLegend => 'Други приложения и система';

  @override
  String get settingsStorageFreeLegend => 'Свободно място';

  @override
  String get settingsStorageFreeUpSpace => 'Освободи място';

  @override
  String settingsStorageFreeUpButton(String size) {
    return 'Освободи $size';
  }

  @override
  String get settingsStorageFreeUpHint => 'Твоите клипове и чернови остават.';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return 'Да се освободят $size?';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'Това изтрива кеширани видеа, миниатюри и файлове, които вече не се използват от клип или чернова. Твоите клипове и чернови остават.';

  @override
  String get settingsStorageFreeUpConfirmAction => 'Освободи';

  @override
  String settingsStorageFreedUp(String size) {
    return 'Освободени $size';
  }

  @override
  String get settingsStorageVideoCacheTitle => 'Видео кеш';

  @override
  String get settingsStorageVideoCacheDescription =>
      'Видеата, които гледаш, се пазят известно време, за да тръгват веднага следващия път.';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return 'Автоматично, до $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return 'До $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => 'Отстраняване на проблеми';

  @override
  String get settingsStorageFixProblemsSubtitle =>
      'Провери клиповете си или нулирай данните';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count клипа не могат да се пуснат',
      one: '$count клип не може да се пусне',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle =>
      'Видеофайлът липсва. Докосни, за да го премахнеш.';

  @override
  String settingsStorageTrashTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count изтрити клипа',
      one: '$count изтрит клип',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'Все още заемат $size. Докосни, за да изпразниш кошчето.';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'Това включва клипове от другите ти акаунти на това устройство.';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count записа не са в библиотеката ти',
      one: '$count запис не е в библиотеката ти',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '$size се използват. Докосни, за да изтриеш.';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Да се изтрият ли $count записа?',
      one: 'Да се изтрие ли $count запис?',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Нито един клип или чернова не използва тези записи, но те все още са твои видеа. Изтриването им освобождава $size. Това не може да се отмени.',
      one:
          'Нито един клип или чернова не използва този запис, но той все още е твое видео. Изтриването му освобождава $size. Това не може да се отмени.',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => 'Записите са изтрити';

  @override
  String get settingsStorageChecking => 'Проверка…';

  @override
  String get settingsStorageMeasuring => 'Изчисляване…';

  @override
  String get settingsStorageContentSectionTitle => 'Твоите клипове и чернови';

  @override
  String get settingsStorageLibraryDescription =>
      'Проверете за повредени клипове, чийто видеофайл липсва.';

  @override
  String get settingsStorageScanButton => 'Провери библиотеката';

  @override
  String get settingsStorageLibraryHealthy =>
      'Не са намерени повредени клипове';

  @override
  String get settingsStorageBrokenClipsRemoved =>
      'Повредените клипове са премахнати';

  @override
  String get settingsStorageError => 'Нещо се обърка';

  @override
  String get settingsStorageMaxVideoCacheLabel => 'Максимален кеш за видео';

  @override
  String get settingsStorageAutoCacheTitle => 'Автоматичен размер';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'Намалява, докато телефонът ти се пълни, за да помогне да остане свободно място.';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return 'Използва до $size за видеа';
  }

  @override
  String get settingsStorageAutoCacheLowSpace =>
      'По-малко от обикновено, защото телефонът ти е почти пълен';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ $count видеа';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle =>
      'Премахване на повредените клипове?';

  @override
  String get settingsStorageRepairDescription =>
      'Ако приложението постоянно се срива или се държи странно, нулирането на локалните данни обикновено помага. Клиповете и черновите ти остават.';

  @override
  String get settingsStorageRepairButton => 'Нулиране на данните';

  @override
  String get settingsStorageRepairConfirmTitle => 'Да нулираме ли данните?';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'Това изчиства кешираните данни от емисията и временните файлове. Клиповете, черновите, настройките и профилът ти остават, но след това ще трябва да рестартираш приложението.';

  @override
  String settingsStorageRepairFootprint(String size) {
    return 'Ще бъдат изтрити $size';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'Нулирай';

  @override
  String get settingsStorageRepairInProgress => 'Нулиране…';

  @override
  String get settingsStorageRepairSuccess =>
      'Готово — рестартирай приложението, за да приключиш.';

  @override
  String get settingsStorageRepairFailure =>
      'Не всичко можа да се нулира. Опитай пак след рестарт.';

  @override
  String get nostrSettingsSignatureVerification => 'Проверка на подпис';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'Избери кога Divine проверява подписите на събитията от релеите. ID-тата на събитията винаги се валидират първо.';

  @override
  String get nostrSettingsSignatureVerificationAll => 'Всички релеи';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      'Най-сигурно. Проверявай подписа на всяко събитие от всеки релей.';

  @override
  String get nostrSettingsSignatureVerificationUntrusted => 'Недоверени релеи';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      'Пропускай проверките за релеи, които вече са в конфигурирания ти пул.';

  @override
  String get nostrSettingsSignatureVerificationNonDivine =>
      'Релеи извън Divine';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'Довери се на релеите на Divine, проверявай останалите.';

  @override
  String get settingsCrosspostingTitle => 'Кръстосано публикуване';

  @override
  String get settingsCrosspostingSubtitle =>
      'Споделяй видеата си в други платформи';

  @override
  String get crosspostingSignInRequired =>
      'Влез с Divine, за да управляваш кръстосаното публикуване';

  @override
  String get crosspostingLoadFailed =>
      'Настройките ти за кръстосано публикуване не се заредиха';

  @override
  String get crosspostingNoPlatforms =>
      'В момента няма налични платформи за кръстосано публикуване';

  @override
  String get crosspostingRetry => 'Опитай пак';

  @override
  String get crosspostingNotConnected => 'Няма връзка';

  @override
  String get crosspostingConnected => 'Свързано';

  @override
  String get crosspostingNeedsReconnect => 'Трябва да се свърже отново';

  @override
  String get crosspostingConnect => 'Свържи';

  @override
  String get crosspostingReconnect => 'Свържи отново';

  @override
  String get crosspostingDisconnect => 'Прекъсни';

  @override
  String get crosspostingModeOff => 'Изкл.';

  @override
  String get crosspostingModeManual => 'Ръчно';

  @override
  String get crosspostingModeManualSubtitle => 'Ти избираш за всяко видео';

  @override
  String get crosspostingModeAutomatic => 'Автоматично';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'Следващите видеа се публикуват сами — само тези, които публикуваш след като включиш това';

  @override
  String get crosspostingNotConnectedError =>
      'Първо свържи тази платформа, за да промениш как публикува.';

  @override
  String get crosspostingGenericError => 'Нещо се обърка. Опитай пак.';

  @override
  String get crosspostingCallbackTimeoutError =>
      'Страницата за вход така и не отговори. Ако си приключил там, презареди — акаунтът ти може вече да е свързан.';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return '$platform е свързана';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return '$platform не можа да се свърже';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return 'Свързването беше отменено в $platform';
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
      'Поддръжниците получават още пакети със стикери за видеа и чат.';

  @override
  String get supporterJoinLabel => 'Подкрепи Divine';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name е от $badge';
  }

  @override
  String get supporterLightboxBadge => 'поддръжниците на Divine';

  @override
  String get supporterLightboxBody =>
      'Подкрепя независимото приложение за по-отворен и креативен интернет.';

  @override
  String get supporterLightboxBenefitIndependent =>
      'Помага Divine да остане независим';

  @override
  String get supporterLightboxBenefitFeatures =>
      'Подкрепя нови вълнуващи функции';

  @override
  String get supporterLightboxBenefitCommunity =>
      'Захранва по-креативна общност';

  @override
  String get supporterLightboxMaybeLater => 'Може би по-късно';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Поддръжници на Divine';

  @override
  String get supporterTileSubtitle =>
      'Подкрепи Divine с незадължителен абонамент.';

  @override
  String get supporterHeroTitle => 'Помогни на Divine да продължава';

  @override
  String get supporterActiveBadge =>
      'Ти си поддръжник на Divine. Благодарим ти, че караш това да продължава.';

  @override
  String get supporterPreparingCheckout => 'Подготвяне на плащането…';

  @override
  String get supporterPurchasePending => 'Покупката ти чака одобрение.';

  @override
  String get supporterPurchaseConfirming => 'Потвърждаваме подкрепата ти…';

  @override
  String get supporterStoreChecking => 'Проверяваме магазина…';

  @override
  String get supporterUnavailable =>
      'Абонаментите за поддръжници не са налични тук в момента.';

  @override
  String get supporterStoreNotInThisBuild =>
      'Членствата в тази версия на Divine минават през Google Play или App Store. Идват и други начини да подкрепиш Divine.';

  @override
  String get supporterPricePerMonth => 'на месец';

  @override
  String get supporterPricePerYear => 'на година';

  @override
  String supporterSavePercent(String percent) {
    return 'Спести $percent';
  }

  @override
  String get supporterRestorePurchases => 'Възстанови покупките';

  @override
  String get supporterTermsOfUse => 'Условия за ползване';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'Плановете се подновяват автоматично на показаната цена, докато не ги откажеш. Можеш да откажеш по всяко време от настройките за абонаменти в App Store, поне 24 часа преди следващото подновяване.';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'Плановете се подновяват автоматично на показаната цена, докато не ги откажеш. Можеш да откажеш по всяко време от настройките за абонаменти в Google Play, поне 24 часа преди следващото подновяване.';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'Потвърждението на Divine е включено в абонамента за поддръжници. След като станеш поддръжник, отмени отделния абонамент за потвърждение на Divine в настройките на App Store, за да не плащаш и за двата.';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'Потвърждението на Divine е включено в абонамента за поддръжници. След като станеш поддръжник, отмени отделния абонамент за потвърждение на Divine в настройките на Google Play, за да не плащаш и за двата.';

  @override
  String get supporterDismissError => 'Отхвърли грешката';

  @override
  String get supporterErrorStoreUnavailable =>
      'Магазинът не е наличен на това устройство.';

  @override
  String get supporterErrorPurchaseFailed =>
      'Покупката не завърши. Не ти е начислено нищо.';

  @override
  String get supporterErrorOfferChanged =>
      'Цената или офертата се промени, преди да платиш. Не ти е начислено нищо. Прегледай плановете и опитай пак.';

  @override
  String get supporterErrorPurchasePending => 'Покупката ти чака одобрение.';

  @override
  String get supporterErrorRestoreFailed =>
      'Не е намерен абонамент на поддръжник за възстановяване.';

  @override
  String get supporterErrorOwnershipConflict =>
      'Тази покупка принадлежи на друг Divine акаунт.';

  @override
  String get supporterErrorVerificationUnavailable =>
      'Divine не можа да потвърди статуса на поддръжник в момента.';

  @override
  String get supporterErrorUnknown => 'Нещо се обърка. Опитай пак.';

  @override
  String get profileNotifyBellOff => 'Получавай известия за нови видеа';

  @override
  String get profileNotifyBellOn => 'Спри известията за нови видеа';

  @override
  String get profileNotifyUpdateFailed => 'Не се запази. Опитай пак?';

  @override
  String get savedSoundYourLabel => 'Твоят етикет';

  @override
  String get savedSoundAddHashtags => 'Добави хаштагове';

  @override
  String get savedSoundDeviceOnly => 'Запазено на това устройство';

  @override
  String get savedSoundDetailsRetry =>
      'Тези данни не можаха да се запазят. Докосни за нов опит.';

  @override
  String get savedSoundFallbackTitle => 'Запазен звук';

  @override
  String get savedSoundPreviewAction => 'Чуй звука';

  @override
  String get savedSoundEditAction => 'Редактирай данните за звука';

  @override
  String get savedSoundRemoveAction => 'Премахни запазения звук';

  @override
  String get savedSoundOpenAction => 'Отвори звука';

  @override
  String get savedSoundReuseUnavailable =>
      'Вече не може да се използва в нови видеоклипове';

  @override
  String get savedSoundClearHashtagFilter => 'Изчисти филтъра по хаштаг';

  @override
  String get soundAllowRemix => 'Позволи на другите да ремиксират този звук';

  @override
  String get soundReuseUnavailable =>
      'Този звук не може да се ремиксира в момента.';

  @override
  String get soundPublicCredit => 'Публичен кредит за звука';

  @override
  String get soundCreditRequired =>
      'Добави публичен кредит за звука, преди да публикуваш.';

  @override
  String get soundSharedAs => 'Споделено като';

  @override
  String get soundOwnWork => 'Аз създадох този звук';

  @override
  String soundCreatorBy(String creator) {
    return 'От $creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return 'Споделено от $publisher';
  }

  @override
  String get soundRemixingAllowed => 'Ремиксирането е позволено';

  @override
  String get soundCreditOnly => 'Само кредит';

  @override
  String get soundCreditTitleLabel => 'Заглавие на звука';

  @override
  String get soundCreditCreatorLabel => 'Създател';

  @override
  String get soundCreditSourceUrlLabel => 'URL на източника';

  @override
  String get soundCreditPublicHashtagsLabel => 'Публични хаштагове';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel =>
      'Отказ от избора на тагове';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel =>
      'Прилагане на избраните тагове';

  @override
  String get userPickerCancelSemanticLabel => 'Отказ от избора на потребители';

  @override
  String get userPickerConfirmSemanticLabel =>
      'Потвърждаване на избраните потребители';

  @override
  String get userPickerClearSelectionSemanticLabel =>
      'Изчистване на избора на потребители';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'Отказ от избора на предупреждения за съдържание';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      'Прилагане на избраните предупреждения за съдържание';

  @override
  String get videoEditorCloseEditorSemanticLabel =>
      'Затваряне на видео редактора';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel =>
      'Продължаване към подробностите за публикацията';

  @override
  String get videoEditorWatermarkLabel => 'Воден знак';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return 'Отхвърляне на промените в $tool';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return 'Прилагане на промените в $tool';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => 'Премахване на аудиото';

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
  String get verifyTitle => 'Потвърдени профили';

  @override
  String get verifySignedOutMessage => 'Влез, за да свържеш профилите си.';

  @override
  String get verifyIntro =>
      'Свържи профилите, които вече имаш, за да се вижда, че наистина си ти.';

  @override
  String get verifyLoadFailed => 'Връзките ти не можаха да се заредят.';

  @override
  String get verifyRetry => 'Опитай пак';

  @override
  String get verifyLinkedSectionTitle => 'Свързани';

  @override
  String get verifyVerifierUnreachable =>
      'Проверяващият не отговори, затова всичко излиза като непроверено.';

  @override
  String get verifyAddSectionTitle => 'Добави профил';

  @override
  String get verifyAllPlatformsLinked => 'Свърза всичко, което поддържаме.';

  @override
  String get verifyStatusVerified => 'Потвърден';

  @override
  String get verifyStatusUnverified => 'Непотвърден';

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
      'Получаваш отметка за потвърждение в профила си, която показва свързаните ти акаунти. Свържи акаунтите си, като влезеш в тях.';

  @override
  String get verifyConfirmationIncludedTitle => 'Какво е включено';

  @override
  String get verifyConfirmationIncludedCheckmark =>
      'Отметка за потвърждение в профила ти';

  @override
  String get verifyConfirmationIncludedSignIn =>
      'Свързване на акаунти чрез вход';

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
  String get verifyGetConfirmation => 'Вземи потвърждение от Divine';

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
    return 'Премахни връзката с профила $identity в $platform';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return 'Да премахнем ли връзката с $platform?';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identity вече няма да се показва в профила ти. Можеш да го свържеш пак по-късно, но ще трябва да влезеш отново или да публикуваш нов линк за потвърждение.';
  }

  @override
  String get verifyUnlinkConfirmCta => 'Премахни връзката';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return 'Свържи профила си в $platform';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => 'Едно докосване';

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
    return 'Влез в $platform и ние поемаме останалото. Нищо не се публикува.';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return 'Продължи с $platform';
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
  String get verifyConnectProofTitle => 'Или публикувай доказателство';

  @override
  String get verifyConnectProofExplainer =>
      'Публикувай своя npub в профила си и после постави линка към публикацията.';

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
  String get verifyNpubLabel => 'Твоят npub';

  @override
  String get verifyCopyNpubSemanticLabel => 'Копирай своя npub';

  @override
  String get verifyNpubCopied => 'npub копиран';

  @override
  String get verifyIdentityLabel => 'Име на профила';

  @override
  String get verifyProofLabel => 'Линк към публикацията ти';

  @override
  String get verifyConnectProofCta => 'Провери и свържи';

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
      'Проверяващият не отговаря. Опитай пак след малко.';

  @override
  String get verifyErrorOauthFailed => 'Не се получи. Пробвай отново.';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => 'Първо въведи своя handle.';

  @override
  String get verifyErrorPublishFailed =>
      'Потвърдено, но нито едно реле не прие промяната. Опитай пак.';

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
      'Влизането с едно докосване още не е настроено тук. Използвай доказателството по-долу.';

  @override
  String get verifyConnectProofExplainerGithub =>
      'Направи публичен gist с твоя npub в първия файл и постави линка към gist-а.';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'Публикувай своя npub в Discord канал, който нашият бот може да чете, и постави линка към съобщението. Покана за сървър не доказва нищо.';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'Публикувай своя npub от този профил и постави линка към туита.';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'Публикувай своя npub от този профил и постави линка. Името на профила трябва да включва инстанцията — mastodon.social/@example, не само example.';

  @override
  String get verifyConnectProofExplainerTelegram =>
      'Свързва се каналът, не твоят профил в Telegram. Първо му трябва публичен линк (Telegram създава новите като частни). Публикувай там своя npub и постави линка към съобщението.';

  @override
  String get verifyConnectProofExplainerBluesky =>
      'Влезе ли горе? Тогава нищо повече. Иначе публикувай своя npub и постави линка към публикацията.';

  @override
  String get verifyConnectProofExplainerTiktok =>
      'Сложи своя npub в описанието на видео и постави линка към това видео.';

  @override
  String get verifyConnectProofExplainerYoutube =>
      'Сложи своя npub в описанието на видео и постави линка към това видео.';

  @override
  String verifyLinkedConfirmation(String platform) {
    return '$platform е свързан.';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'Това е частен канал или покана. Дай на канала публичен линк и после постави линка към съобщението.';

  @override
  String get verifyErrorRemoveFailed =>
      'Връзката не можа да се премахне. Опитай пак.';

  @override
  String get verifyErrorLinksUnreadable =>
      'Не успяхме да прочетем текущите ти връзки, затова нищо не е променено. Провери връзката си и опитай пак.';

  @override
  String get verifyChannelLabel => 'Име на канала';

  @override
  String get verifyHowItWorksTitle => 'Как работи?';

  @override
  String get verifyHowItWorksIntro =>
      'Представи си го като ръкостискане между два профила:';

  @override
  String get verifyHowItWorksYourSide =>
      'Твоят Divine профил казва: „Аз съм @example в Twitter“.';

  @override
  String get verifyHowItWorksOtherSide =>
      'Твоят Twitter профил потвърждава: „Да, този Divine профил е мой“.';

  @override
  String get verifyHowItWorksBothSides =>
      'Проверяваме и двете страни. Съвпаднат ли, си потвърден. Не може да се подправи — име и снимка се копират, публикуване от истинския ти профил не.';

  @override
  String get verifyHowItWorksOwnership =>
      'Връзките стоят в твоята собствена Nostr идентичност, така че можеш да ги махнеш оттук когато поискаш.';

  @override
  String get generalSettingsSectionIdentity => 'Самоличност';

  @override
  String get libraryFilterAll => 'Всички';

  @override
  String get libraryFilterArchive => 'Архив';

  @override
  String get libraryFilterDeleted => 'Изтрити';

  @override
  String get libraryCategoryNewChipLabel => 'Нова';

  @override
  String get libraryCategoryCreateSemanticLabel => 'Създаване на категория';

  @override
  String get libraryCategoryCreateTitle => 'Нова категория';

  @override
  String get libraryCategoryCreateAction => 'Създай';

  @override
  String get libraryCategoryRenameTitle => 'Преименуване на категорията';

  @override
  String get libraryCategoryRenameAction => 'Преименувай';

  @override
  String get libraryCategoryDeleteAction => 'Изтриване на категорията';

  @override
  String get libraryCategoryNameLabel => 'Име на категорията';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return 'Да изтрием ли „$name“?';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'Клиповете ти остават. Просто се връщат във „Всички“.';

  @override
  String get libraryCategoryManageSemanticLabel =>
      'Преименуване или изтриване на тази категория';

  @override
  String get libraryCategoryMoveTitle => 'Преместване в';

  @override
  String get libraryCategoryMoveNone => 'Без категория';

  @override
  String get libraryCategoryMoveNewCategory => 'Нова категория';

  @override
  String get libraryArchiveAction => 'Архивирай';

  @override
  String get libraryUnarchiveAction => 'Извади от архива';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Оставяне в тези категории?',
      one: 'Оставяне в тази категория?',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return 'Остави в $name';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed => 'Остави в категориите им';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return 'Премахни от $name';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed =>
      'Премахни от категориите им';

  @override
  String get libraryMoveSelectedClipsTooltip =>
      'Преместване на избраните клипове';

  @override
  String get libraryCategoryEmptyTitle => 'Тук още няма нищо';

  @override
  String get libraryCategoryEmptySubtitle =>
      'Избери няколко клипа и ги премести в тази категория.';

  @override
  String get libraryArchiveEmptyTitle => 'Нищо в архива';

  @override
  String get libraryArchiveEmptySubtitle =>
      'Архивираните клипове чакат тук, извън основната ти библиотека.';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count клипа са преместени в $name',
      one: '1 клип е преместен в $name',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count клипа са извън категорията си',
      one: '1 клип е извън категорията си',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count клипа са архивирани',
      one: '1 клип е архивиран',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count клипа се върнаха в библиотеката',
      one: '1 клип се върна в библиотеката',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'Смяна на имейла';

  @override
  String get accountSettingsChangeEmailSubtitle =>
      'Премести акаунта си на друг адрес';

  @override
  String get accountSettingsChangePassword => 'Смяна на паролата';

  @override
  String get accountSettingsChangePasswordSubtitle =>
      'Избери нова парола за вход';

  @override
  String get accountCredentialsNeedsSignIn =>
      'Сесията ти изтече. Влез отново, за да направиш промяната.';

  @override
  String get accountCredentialsPasswordNotSet =>
      'Влезе с Google или Apple, затова още нямаш парола. Можем да ти изпратим линк по имейл, за да си зададеш такава.';

  @override
  String get accountCredentialsPasswordSetupSend => 'Изпрати ми линк по имейл';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'Провери имейла си за линк, с който да зададеш паролата си.';

  @override
  String get accountCredentialsRateLimited =>
      'Твърде много опити. Изчакай няколко минути.';

  @override
  String get accountCredentialsNetwork =>
      'Не успяхме да стигнем до Divine. Провери връзката и опитай пак.';

  @override
  String get accountCredentialsUnknown => 'Не се получи. Опитай пак.';

  @override
  String get changePasswordSubtitle =>
      'Въведи текущата си парола и избери нова.';

  @override
  String get changePasswordCurrentLabel => 'Текуща парола';

  @override
  String get changePasswordWrongCurrent => 'Това не е текущата ти парола.';

  @override
  String get changePasswordSuccess => 'Паролата е сменена.';

  @override
  String get changeEmailSubtitle =>
      'Ще изпратим връзка на новия ти имейл. Ако вече има имейл в профила ти, ще изпратим връзка и там.';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'В акаунта ти: $email';
  }

  @override
  String get changeEmailNewLabel => 'Нов имейл';

  @override
  String get changeEmailPasswordLabel => 'Твоята парола';

  @override
  String get changeEmailSameAsCurrent => 'Това вече е твоят имейл адрес.';

  @override
  String get changeEmailWrongPassword => 'Това не е твоята парола.';

  @override
  String get changeEmailSubmit => 'Поискай потвърждение';

  @override
  String get changeEmailSentTitle => 'Провери имейла си';

  @override
  String changeEmailSentMessage(String email) {
    return 'Отвори връзката в $email. Ако вече има имейл в профила ти, отвори и връзката там.';
  }

  @override
  String get changeEmailSentExpiry => 'Всяка връзка изтича след 24 часа.';

  @override
  String get changeEmailSentDone => 'Ясно';

  @override
  String searchUserVideoCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount видеа',
      one: '$formattedCount видео',
    );
    return '$_temp0';
  }

  @override
  String get socialProofMutual => 'Взаимно';

  @override
  String get socialProofFollowsYou => 'Следва те';

  @override
  String get socialProofYouFollow => 'Следваш';

  @override
  String socialProofFollowerCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount последователи',
      one: '$formattedCount последовател',
    );
    return '$_temp0';
  }

  @override
  String get feedOutageMessage =>
      'Видеата не се зареждат в момента.\nПроблемът е от нас и вече го оправяме.';

  @override
  String get feedOfflineMessage =>
      'Няма връзка с интернет.\nПровери връзката си и опитай пак.';

  @override
  String get dbFailureTitle => 'локалната база данни не може да се отключи';

  @override
  String get dbFailureAdviceResettable =>
      'Рестартирането няма да помогне. Нулирането на локалната база данни по-долу дава на Divine чист старт — акаунтът ти остава.';

  @override
  String get dbFailureAdviceRestart =>
      'Рестартирай Divine, след като отключиш устройството си. Ако това продължава, обнови приложението или се свържи с поддръжката.';

  @override
  String get dbFailureAdviceHotJournal =>
      'Опитайте да рестартирате Divine веднъж. Ако това продължи, актуализирайте приложението или се свържете с поддръжката. Локалните ви данни все още са тук.';

  @override
  String dbFailureDiagnostic(String code) {
    return 'Диагностика: $code';
  }

  @override
  String get dbFailureCloseApp => 'затвори Divine';

  @override
  String get dbFailureResetAction => 'нулирай локалната база данни';

  @override
  String get dbFailureConfirmTitle => 'да нулираме ли локалната база данни?';

  @override
  String get dbFailureConfirmBody =>
      'Акаунтът ти остава. Черновите и клиповете, запазени на това устройство, се изтриват — съобщенията и емисиите се връщат от мрежата.';

  @override
  String get dbFailureResetConfirm => 'нулирай локалната база данни сега';

  @override
  String get dbFailureCancel => 'отказ';

  @override
  String get dbFailureResetFailed =>
      'Това не сработи. Затвори Divine и опитай отново.';

  @override
  String get dbFailureResetDoneTitle => 'локалната база данни е нулирана';

  @override
  String get dbFailureResetDoneBody =>
      'Затвори Divine и го отвори отново — следващото стартиране изгражда нова локална база данни.';

  @override
  String get authSignInOptionsInfo => 'Относно опциите за вход';

  @override
  String get authShowPassword => 'Показване на паролата';

  @override
  String get authHidePassword => 'Скриване на паролата';

  @override
  String get followUserSemanticLabel => 'Последвай потребителя';

  @override
  String get unfollowUserSemanticLabel => 'Спри да следваш потребителя';

  @override
  String get commentsLoadingSemanticLabel => 'Зареждане на коментарите';

  @override
  String get analyticsWindowAll => 'Всички';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'Последвай потребителя $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'Спри да следваш потребителя $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price / месец';
  }

  @override
  String supporterTierAnnualLabel(String title, String price) {
    return '$title — $price / година';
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
  String get updateGentleTitle => 'Нова версия';

  @override
  String updateGentleBody(String version) {
    return 'Излезе $version';
  }

  @override
  String get updateModerateTitle =>
      'Има актуализация от последната ти проверка';

  @override
  String get updateUrgentTitle => 'Пропускаш важни поправки';

  @override
  String get requiredUpdateTitle => 'Време е да обновиш Divine';

  @override
  String get requiredUpdateBody =>
      'Тази версия има проблем и не можем да я оставим да работи. Обнови, за да продължиш. Черновите и клиповете ти остават на това устройство.';

  @override
  String get requiredUpdateUnavailableTitle =>
      'Тази версия вече не може да се използва';

  @override
  String get requiredUpdateUnavailableBody =>
      'Тя има проблем и не можем да я оставим да работи, а още не намираме актуализация за това устройство. Опитай отново по-късно или се свържи с поддръжката. Не изтривай приложението, иначе ще загубиш черновите и клиповете си.';

  @override
  String get updateNotNow => 'Не сега';

  @override
  String get updateAction => 'Актуализиране';

  @override
  String get announcementViewContest => 'Виж конкурса';

  @override
  String get featuredFeedUnavailable =>
      'Тази избрана емисия вече не е достъпна.';

  @override
  String updateNewIn(String version) {
    return 'Ново във версия $version:';
  }

  @override
  String get settingsUpdateAvailable => 'Налична е актуализация';

  @override
  String get soundUploadChooseFile => 'Избери аудиофайл';

  @override
  String get soundUploadSupportedFormats => 'AAC, M4A, MP3, WAV или FLAC';

  @override
  String get soundUploadChangeFile => 'Смени';

  @override
  String get soundUploadReuseNotice =>
      'Всеки в Divine може да използва този звук във видеата си. Всеки път те посочваме като автор.';

  @override
  String get soundUploadShareAction => 'Сподели звука';

  @override
  String get soundUploadShared => 'Звукът ти е публикуван и запазен в Звуци.';

  @override
  String get soundUploadFailed =>
      'Този звук не можа да се сподели. Опитай пак.';

  @override
  String get soundUploadSignInFirst =>
      'Влез в профила си, за да споделиш звук.';

  @override
  String get soundUploadAccountRestricted =>
      'Профилът ти е ограничен, затова този звук не можа да се сподели.';

  @override
  String get savedSoundDeleteConfirmTitle => 'Да изтрием ли този звук?';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'Твой е, така че изчезва от списъците със звуци и от авторските бележки в Divine за всички. Самият аудиофайл засега остава на линка си, а видеата, които вече го използват, запазват аудиото си.';

  @override
  String get savedSoundDeleteForEveryone => 'Изтрий за всички';

  @override
  String get savedSoundRemoveLocallyOnly => 'Само го премахни от Звуци';

  @override
  String get savedSoundDeleted => 'Звукът е изтрит';

  @override
  String get savedSoundDeleteFailed =>
      'Този звук не можа да се изтрие. Опитай пак.';

  @override
  String get savedSoundDeleteFailedNotOwner =>
      'Можеш да изтриваш само звуци, които си споделил.';

  @override
  String get audioPickerTypeGroup => 'Аудио';

  @override
  String get soundUploadRetrySaveAction => 'Опитай пак да запазиш в Звуци';

  @override
  String get crosspostingBenefitTitle => 'Отнеси лууповете си навсякъде';

  @override
  String get crosspostingBenefitBody =>
      'Публикувай веднъж в Divine и сподели директно в Instagram. Хората ти вече са там — отиди да се запознаете. Всеки луп, който изпратиш, носи малка връзка обратно, за да ни намери и следващият творец.';

  @override
  String crosspostingBenefitConnect(String platform) {
    return 'Свържи $platform';
  }

  @override
  String get crosspostingAutoTitle => 'Настрой веднъж';

  @override
  String crosspostingAutoBody(String platform) {
    return 'Всеки нов луп, който публикуваш, се изпраща към $platform вместо теб — без допълнителни докосвания. Важи само за луповете, които публикуваш, след като го включиш.';
  }

  @override
  String get crosspostingAutoEnable => 'Включи автоматичното';

  @override
  String get settingsAccountTitle => 'Акаунт';

  @override
  String get settingsWhatYouSeeTitle => 'Какво виждате';

  @override
  String get settingsCreateShareTitle => 'Създаване и споделяне';

  @override
  String get settingsPrivacySafetyTitle => 'Поверителност и безопасност';

  @override
  String get settingsAppPreferencesTitle => 'Настройки на приложението';

  @override
  String get settingsConnectionsTitle => 'Връзки';

  @override
  String get settingsHelpAboutTitle => 'Помощ и за Divine';

  @override
  String get settingsCreatorToolsSection => 'Инструменти за творци';

  @override
  String get settingsNostrNetworkSection => 'Мрежа Nostr';

  @override
  String get settingsAboutDivineSection => 'За Divine';

  @override
  String get settingsAdvancedSection => 'Разширени';

  @override
  String get settingsAccountSubtitle =>
      'Вход, самоличност, ключове и данни за акаунта';

  @override
  String get settingsWhatYouSeeSubtitle =>
      'Език, субтитри, оформление на видео и филтри';

  @override
  String get settingsCreateShareSubtitle =>
      'Записване, публикуване и инструменти за творци';

  @override
  String get settingsPrivacySafetySubtitle =>
      'Данни за употреба, модериране и блокирани акаунти';

  @override
  String get settingsAppPreferencesSubtitle =>
      'Външен вид, език, хранилище и разширени опции';

  @override
  String get settingsConnectionsSubtitle =>
      'Приложения, релета, медийни сървъри и разрешения';

  @override
  String get settingsHelpAboutSubtitle =>
      'Поддръжка, правна информация и данни за приложението';

  @override
  String get settingsDiscordTitle => 'Присъедини се към нашия Discord сървър';

  @override
  String get settingsDiscordSubtitle =>
      'Поговори с екипа и общността на Divine';

  @override
  String get settingsDiscordOpenError => 'Discord не можа да се отвори';

  @override
  String listLoopsCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted лупа',
      one: '$formatted луп',
    );
    return '$_temp0';
  }

  @override
  String peopleListsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count души',
      one: '$count човек',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count членове',
      one: '$count член',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'Виж всички';

  @override
  String get peopleListsLoadFailed => 'Не успяхме да заредим този списък.';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'Добави хора в списък и най-новите им видеа се събират в една емисия, която всеки може да гледа.';

  @override
  String get peopleListsPublicNotice =>
      'Този списък е публичен. Всеки може да види името, описанието и хората в него.';

  @override
  String get peopleListsPeopleLabel => 'Хора';

  @override
  String get peopleListsPeopleNone => 'Няма добавени хора';

  @override
  String get peopleListsSessionChanged =>
      'Акаунтът ти или достъпът до списъка се промени. Отвори отново страницата, за да продължиш.';

  @override
  String get listMemberNamesSeparator => ', ';

  @override
  String listCardSemanticLabel(String name, String visibility, String count) {
    String _temp0 = intl.Intl.selectLogic(
      visibility,
      {
        'private': '$name, Частен, $count',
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
          'Свържи отново тези акаунти в настройките за кръстосано публикуване, за да продължиш да публикуваш: $platforms.',
      one:
          'Свържи отново $platforms в настройките за кръстосано публикуване, за да продължиш да публикуваш.',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => 'Машинен превод';

  @override
  String get ideasNeedIdeas => 'Трябват ти идеи?';

  @override
  String get ideasHide => 'Скрий идеите';

  @override
  String get ideasFromVideo => 'От моето видео';

  @override
  String get ideasSurprise => 'Изненадай ме';

  @override
  String get ideasPrepare => 'Подготви предложения на устройството';

  @override
  String get ideasUnavailable =>
      'Идеите от видеото сега не са налични. Пробвай Изненадай ме.';

  @override
  String get ideasSourceVideo => 'Въз основа на видеото ти';

  @override
  String get ideasSourceTranscript => 'Въз основа на транскрипцията ти';

  @override
  String get ideasSourcePremade => 'Малко вдъхновение';

  @override
  String get ideasUseBoth => 'Използвай и двете';

  @override
  String get ideasMore => 'Още идеи';

  @override
  String get ideasGenerateTranscript => 'Създай транскрипция';

  @override
  String get ideasEditTranscript => 'Редактирай транскрипцията';

  @override
  String get ideasTranscript => 'Транскрипция за идеи';

  @override
  String get ideasTranscriptionNotice =>
      'Транскрипцията използва услугата на Divine, с обработка на устройството като резервен вариант. Предложенията за текст остават на телефона ти. Това не добавя субтитри към публикацията.';

  @override
  String get ideasApplied => 'Идеята е добавена. Направи я своя.';

  @override
  String get ideasUndo => 'Отмени';

  @override
  String get ideasTitleOne => 'Малък момент';

  @override
  String get ideasDescriptionOne => 'Искаше ми се да споделя това.';

  @override
  String get ideasTitleTwo => 'Ето го';

  @override
  String get ideasDescriptionTwo => 'Малка част от деня ми.';

  @override
  String get ideasTitleThree => 'За повторение';

  @override
  String get ideasDescriptionThree => 'Момент, който си струва да запазя.';

  @override
  String get ideasTitleFour => 'Мое дело';

  @override
  String get ideasDescriptionFour => 'Нещо малко от мен.';

  @override
  String get ideasTitleFive => 'Без много обяснения';

  @override
  String get ideasDescriptionFive => 'Просто исках да споделя.';

  @override
  String get ideasTitleSix => 'Малко от днес';

  @override
  String get ideasDescriptionSix => 'Оставям това тук.';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Стаи, $displayCount непрочетени съобщения',
      one: 'Стаи, $displayCount непрочетено съобщение',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Нови: $displayCount',
      one: 'Ново: $displayCount',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount непрочетени съобщения',
      one: '$displayCount непрочетено съобщение',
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
      other: '$displayCount души',
      one: '$displayCount човек',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount съобщения',
      one: '$displayCount съобщение',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => 'Последните 24 ч.';

  @override
  String get messagesRoomLoading => 'Проверка на активността…';

  @override
  String get messagesRoomLoadFailed => 'Активността не можа да се зареди.';

  @override
  String get messagesRoomEmpty => 'Няма скорошни съобщения. Кажи здрасти.';

  @override
  String get messagesDirect => 'Лични';

  @override
  String get messagesRooms => 'Стаи';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'Стаи ($badge)';
  }

  @override
  String get messagesPublicTestRooms => 'Публични тестови стаи';

  @override
  String get messagesPublicTestDisclosure =>
      'Тези тестови стаи са публични. Всеки с достъп може да чете съобщенията ти.';

  @override
  String get messagesNoRooms => 'Все още няма стаи';

  @override
  String get messagesRoomConnectionError =>
      'Не успяхме да се свържем с тази стая. Провери връзката си и опитай пак.';

  @override
  String get followedHashtagsTitle => 'Следвани хаштагове';

  @override
  String get manageHashtags => 'Управление на хаштагове';

  @override
  String get followedHashtagsEmpty =>
      'Последвайте хаштаг от страницата му, за да го намерите тук.';

  @override
  String get soundRequestAction => 'Поискай този звук';

  @override
  String get soundRequestTitle => 'Някой иска да използва звука ти';

  @override
  String get soundRequestDescription =>
      'Разреши повторното използване на звука от този видеоклип, за да може всеки да прави ремикси с него.';

  @override
  String get soundRequestEnable => 'Разреши използването на звука';

  @override
  String get soundRequestSent => 'Звукът е поискан';

  @override
  String get soundReadyTitle => 'Поисканият звук е готов';

  @override
  String get soundReadyDescription =>
      'Използвай го в следващия си видеоклип или го запази в библиотеката си със звуци.';

  @override
  String get soundReadyUse => 'Използвай този звук';

  @override
  String get soundReadySave => 'Запази в Моите звуци';

  @override
  String get soundRequestSaved => 'Запазено';

  @override
  String get inboxRequestsMarkAllReadShort => 'Отбележи всички като прочетени';

  @override
  String get inboxRequestsDismissed => 'Прибрани';

  @override
  String get inboxRequestsDismissedEmpty => 'Няма прибрани разговори';

  @override
  String get inboxRequestDismiss => 'Прибери';

  @override
  String get inboxRequestRestore => 'Възстанови';

  @override
  String get inboxThreadMarkRead => 'Отбележи като прочетено';

  @override
  String get inboxThreadMarkedRead => 'Отбелязано като прочетено';

  @override
  String get videoEditorLayoutLabel => 'Оформление';

  @override
  String get videoEditorOpenLayoutSemanticLabel =>
      'Подреди клипове на разделен екран';

  @override
  String get videoEditorMakeSquareLabel => 'Квадратно';

  @override
  String get videoEditorMakeVerticalLabel => 'Вертикално';

  @override
  String get videoEditorMakeSquareSemanticLabel => 'Направи видеото квадратно';

  @override
  String get videoEditorMakeVerticalSemanticLabel =>
      'Направи видеото вертикално';

  @override
  String get videoEditorMadeSquareAnnouncement => 'Видеото вече е квадратно';

  @override
  String get videoEditorMadeVerticalAnnouncement => 'Видеото вече е вертикално';

  @override
  String get videoEditorLayoutTitle => 'Оформление';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'Затвори оформлението';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'Постави оформлението';

  @override
  String get videoEditorLayoutPresetSideBySide => 'Един до друг';

  @override
  String get videoEditorLayoutPresetStacked => 'Един над друг';

  @override
  String get videoEditorLayoutPresetThreeStacked => 'Три реда';

  @override
  String get videoEditorLayoutPresetOneOverTwo => 'Един над два';

  @override
  String get videoEditorLayoutPresetGrid => 'Мрежа от четири';

  @override
  String get videoEditorLayoutPresetThreeColumns => 'Три един до друг';

  @override
  String get videoEditorLayoutPresetTwoOverOne => 'Два над един';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => 'Един до два';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => 'Два до един';

  @override
  String get videoEditorLayoutPresetOneOverThree => 'Един над три';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft =>
      'Картина в картината, горе вляво';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      'Картина в картината, горе вдясно';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      'Картина в картината, долу вляво';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      'Картина в картината, долу вдясно';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide =>
      'Един до друг, наклонено';

  @override
  String get videoEditorLayoutPresetSlantedStacked =>
      'Един над друг, наклонено';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked => 'Три наклонени реда';

  @override
  String get videoEditorLayoutPresetFourColumns => 'Четири един до друг';

  @override
  String get videoEditorLayoutPresetFourStacked => 'Четири реда';

  @override
  String get videoEditorLayoutPresetThreeOverOne => 'Три над един';

  @override
  String get videoEditorLayoutPresetOneBesideThree => 'Един до три';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => 'Три до един';

  @override
  String get videoEditorLayoutPresetCircleTopLeft =>
      'Кръгъл прозорец, горе вляво';

  @override
  String get videoEditorLayoutPresetCircleTopRight =>
      'Кръгъл прозорец, горе вдясно';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft =>
      'Кръгъл прозорец, долу вляво';

  @override
  String get videoEditorLayoutPresetCircleBottomRight =>
      'Кръгъл прозорец, долу вдясно';

  @override
  String get videoEditorLayoutPresetTwoCircles => 'Два кръгли прозореца';

  @override
  String get videoEditorLayoutPresetThreeCircles => 'Три кръгли прозореца';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'Клетка $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'Клетка $number, празна';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel => 'Замени клипа в клетката';

  @override
  String get videoEditorLayoutRemoveClipLabel => 'Махни клипа от клетката';

  @override
  String get videoEditorLayoutGapLabel => 'Разстояние';

  @override
  String get videoEditorLayoutBorderColorLabel => 'Цвят на рамката';

  @override
  String get videoEditorLayoutApplying => 'Подреждаме оформлението ти…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'Стъпка $step от $count';
  }

  @override
  String get videoEditorLayoutFailed =>
      'Оформлението не можа да се постави. Опитай пак.';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      'Някои клипове не се събраха — всички клетки са пълни.';

  @override
  String userRowPosted(String time) {
    return 'Публикувано $time';
  }

  @override
  String get inboxActionLeaveGroup => 'Напусни групата';

  @override
  String get inboxGroupMemberNamesSeparator => ', ';

  @override
  String get inboxGroupMembers => 'Членове на групата';

  @override
  String get inboxRenameGroup => 'Преименувай групата';

  @override
  String get inboxGroupNameLabel => 'Име на групата';

  @override
  String get inboxRenameGroupSave => 'Запази';

  @override
  String get inboxRenameGroupFailed =>
      'Групата не можа да се преименува. Опитай пак.';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'Ти преименува групата на „$name“';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender преименува групата на „$name“';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'Групата е преименувана на „$name“';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => 'Да напуснеш групата?';

  @override
  String get inboxLeaveGroupConfirmBody =>
      'Изчезва от входящата ти кутия и новите съобщения няма да я върнат. Пиши в нея отново, за да се присъединиш. Другите не получават известие.';

  @override
  String get inboxLeaveGroupConfirmConfirm => 'Напусни';

  @override
  String get inboxLeftGroup => 'Вече не си в групата';

  @override
  String get listPrivateConversionTooLarge =>
      'Този списък е твърде голям, за да стане частен. Първо премахнете няколко видеоклипа. Промените ви остават тук и още не са запазени.';

  @override
  String get listsDiscoveryLoadingLabel => 'Зареждане на списъци';

  @override
  String get listsDiscoveryEmpty =>
      'Този път не изскочи нито един списък. Дръпни надолу за обновяване.';

  @override
  String get listSearchPeopleUnavailable =>
      'Списъците с хора не са достъпни в момента.';

  @override
  String get listSearchVideosUnavailable =>
      'Списъците с видеа не са достъпни в момента.';

  @override
  String get authAccountCleanupFailed =>
      'Данните на предишния акаунт не могат да бъдат изчистени. Опитай отново.';

  @override
  String get peopleListsAddPeopleSearchHint => 'Търси хора';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return 'Премахни $name от списъка';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      'Не успяхме да обновим списъка. Опитай пак.';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return 'Добави $name към списъка';
  }

  @override
  String get listMakePublicLabel => 'Направи публичен';

  @override
  String get listMakePublicSubtitle =>
      'Позволи на другите да виждат този списък';

  @override
  String get listVideoNotAdded =>
      'Списъкът ти е създаден, но това видео не е добавено.';

  @override
  String get listPrivateCollaboratorsWarning =>
      'Ако направиш този списък частен, сътрудниците му също ще бъдат премахнати.';

  @override
  String get listVideoPendingSync =>
      'Списъкът и видеото ти са запазени тук. Видеото чака синхронизиране.';

  @override
  String get listRetrySync => 'Синхронизирай сега';

  @override
  String get listRelayBlocked =>
      'Релето отхвърли тази промяна. Редакциите ти са запазени на това устройство.';

  @override
  String get listConflictNotice =>
      'Този списък е променен другаде. Локалните ти промени все още са запазени тук.';

  @override
  String get listUseLatestVersion => 'Използвай последния синхронизиран списък';

  @override
  String get listDiscardDraftConfirmation =>
      'Това отхвърля локалните ти промени и ги заменя с последния синхронизиран списък.';

  @override
  String get listDiscardLocalEdits => 'Отхвърли локалните промени';

  @override
  String get listPermissionsUnconfirmed =>
      'Не можахме да потвърдим тази промяна. Опитай отново.';

  @override
  String get listRecoveryPending =>
      'Този списък има промени, които чакат синхронизиране.';

  @override
  String get listPermissionsRecoveryPending =>
      'Промяната е приета. Докосни Синхронизирай сега, за да завършиш запазването. Редактирането е спряно дотогава.';

  @override
  String get listRecoveryReadOnly =>
      'Някои запазени промени във видеосписъците трябва да бъдат възстановени. Можеш да разглеждаш видеосписъците, но редактирането е временно спряно.';

  @override
  String get listAddToLists => 'Добави към списъци';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'Изтриването на акаунта ти е в ход, но не успяхме да завършим излизането. Опитай отново.';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'Твоят Divine акаунт беше изтрит, но сесията ти на това устройство все още е активна. Опитай отново.';

  @override
  String get videoEditorLoopRepairSmoothed => 'Цикълът е изгладен';

  @override
  String get videoEditorLoopRepairProgress => 'Подравняване на цикъла…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'Цикълът е изгладен. Премахнати са $seconds сек.';
  }

  @override
  String get notificationFromDivine => 'От Divine';

  @override
  String get announcementUnavailable => 'Това съобщение вече не е налично.';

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
  String get creatorHighlightLabel => 'Твоят акцент за деня';

  @override
  String creatorHighlightCreatedToday(int count) {
    return 'Създадени видеа днес: $count.';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return 'Творчески дни тази седмица: $count. Продължавай.';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Общо гледания досега на видеата, които публикува тази седмица: $countString.';
  }

  @override
  String get creatorHighlightTopVideo =>
      'Най-гледаното от видеата ти, публикувани тази седмица';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Гледания досега: $countString и продължават.';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Харесвания досега на видеата, които публикува тази седмица: $countString.';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Коментари досега към видеата, които публикува тази седмица: $countString.';
  }

  @override
  String get creatorHighlightAnalytics => 'Виж статистиката си';

  @override
  String get creatorHighlightInvite => 'Доведи компанията си';

  @override
  String get inviteFriendsTitle => 'Доведи компанията си';

  @override
  String get inviteFriendsMessageLabel => 'Твоето съобщение';

  @override
  String get inviteFriendsDefaultMessage =>
      'Помниш ли Vine? Върна се и забраниха изкуствения интелект!';

  @override
  String inviteFriendsLinkNote(String url) {
    return 'Връзката ти се добавя накрая: $url';
  }

  @override
  String get inviteFriendsShare => 'Сподели';

  @override
  String get inviteFriendsShareFailed =>
      'Споделянето не се отвори. Опитай пак.';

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
      'Хайде да направим видео заедно! Отвори Divine, влез в стаята ми и заснеми твоята част.';

  @override
  String get collabRoomJoinDmBody =>
      'Вътре съм! Нямам търпение да заснема моята част.';

  @override
  String get collabRoomDeclineDmBody => 'Този път не мога. Забавлявайте се!';

  @override
  String get collabRoomLeaveDmBody => 'Излязох от нашата видео стая.';

  @override
  String get collabRoomStartedDmBody =>
      'Снимаме! Отвори Divine и заснеми твоята част.';

  @override
  String get collabRoomPostedDmBody =>
      'Видеото ни е публикувано! Благодаря, че беше част от него.';

  @override
  String get collabRoomCancelledDmBody => 'Отмених нашата видео стая.';

  @override
  String get collabRoomUpdatedDmBody =>
      'Нещо се промени в нашата видео стая. Отвори Divine и виж.';

  @override
  String get collabRoomCameraMode => 'Заедно';

  @override
  String get collabRoomTitle => 'Направете го заедно';

  @override
  String get collabRoomMissing => 'Тази стая вече я няма.';

  @override
  String get collabRoomYou => 'Ти';

  @override
  String get collabRoomHost => 'Домакин';

  @override
  String get collabRoomStatusInvited => 'Поканен';

  @override
  String get collabRoomStatusJoined => 'Вътре';

  @override
  String get collabRoomStatusPartIn => 'Частта е тук';

  @override
  String get collabRoomStatusDeclined => 'Не може';

  @override
  String get collabRoomStatusLeft => 'Излезе';

  @override
  String get collabRoomStatusRemoved => 'Не и този път';

  @override
  String get collabRoomPickLayout => 'Избери оформление';

  @override
  String get collabRoomStartButton => 'Започни снимките';

  @override
  String get collabRoomStartHint =>
      'Започни, щом някой влезе. Който не е влязъл дотогава, този път пропуска.';

  @override
  String get collabRoomWaitingForHost => 'Чакаме домакина да започне снимките.';

  @override
  String get collabRoomJoinButton => 'Влез';

  @override
  String get collabRoomLeaveButton => 'Излез от стаята';

  @override
  String get collabRoomFilmPartButton => 'Заснеми моята част';

  @override
  String get collabRoomRefilmPartButton => 'Заснеми отново';

  @override
  String get collabRoomFilmHint =>
      'Всеки заснема своята част. Тя се изрязва по формата на твоята клетка.';

  @override
  String get collabRoomComposeButton => 'Сглоби';

  @override
  String get collabRoomComposeWaiting => 'Чакаме частите на всички.';

  @override
  String get collabRoomSoundHint => 'Докосни част, за да ползваш нейния звук.';

  @override
  String get collabRoomSoundSemanticLabel => 'Използвай звука на тази част';

  @override
  String get collabRoomRemoveMember => 'Премахни';

  @override
  String get collabRoomCancelButton => 'Отмени';

  @override
  String get collabRoomCancelConfirmTitle => 'Да отменим ли това видео?';

  @override
  String get collabRoomCancelConfirmBody => 'Стаята се затваря за всички.';

  @override
  String get collabRoomPickNewLayout =>
      'Някой излезе. Избери оформление за останалите.';

  @override
  String get collabRoomPickLayoutForAll =>
      'Някой се присъедини. Избери оформление за всички.';

  @override
  String get collabRoomComposing => 'Сглобяване…';

  @override
  String get collabRoomComposeFailed =>
      'Видеото не можа да се сглоби. Опитай пак.';

  @override
  String get collabRoomPosted => 'Видеото е публикувано. Браво на всички!';

  @override
  String get collabRoomCancelled => 'Тази стая беше отменена.';

  @override
  String get collabRoomActionFailed =>
      'Не мина. Провери връзката си и опитай пак.';

  @override
  String get collabRoomRemovedYou => 'Този път не участваш.';

  @override
  String get collabRoomDeclinedYou => 'Отказа този път.';

  @override
  String get collabRoomPartSent =>
      'Частта ти е тук. Домакинът сглобява всичко.';

  @override
  String get collabRoomPartTitle => 'Твоята част';

  @override
  String get collabRoomPartRendering => 'Подготвяме частта ти…';

  @override
  String get collabRoomPartRenderFailed => 'Частта ти не можа да се подготви.';

  @override
  String get collabRoomPartSendButton => 'Изпрати моята част';

  @override
  String collabRoomPartUploading(String progress) {
    return 'Качваме частта ти… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'Качено. Готово за изпращане.';

  @override
  String get collabRoomInviteAgain => 'Покани отново';

  @override
  String get collabRoomLeaveConfirmTitle => 'Да напуснеш ли стаята?';

  @override
  String get collabRoomLeaveConfirmBody =>
      'Само домакинът може да те покани обратно.';

  @override
  String get collabRoomPartSendFailed =>
      'Частта ти не можа да се изпрати. Опитай пак.';

  @override
  String get collabRoomLobbyTitle => 'Направете видео заедно';

  @override
  String get collabRoomLobbyBody =>
      'Покани до 3 приятели. Всеки заснема своята част и всичко се събира в едно видео с разделен екран.';

  @override
  String get collabRoomLobbyBodyShort =>
      'До 3 приятели. Едно видео с разделен екран.';

  @override
  String get collabRoomLobbyInvite => 'Покани приятели';

  @override
  String get collabRoomInvitePickerTitle => 'Кой влиза?';

  @override
  String get collabRoomTileHosting => 'Твоята стая';

  @override
  String get collabRoomTileGuest => 'Стая на приятел';

  @override
  String collabRoomTileOwner(String name) {
    return 'Стаята на $name';
  }

  @override
  String get collabRoomTileInvited => 'Имаш покана';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'Снимат се частите · $done от $total';
  }

  @override
  String get collabRoomPhaseLobby => 'Чакаме хора да влязат';

  @override
  String get collabRoomPhaseReady => 'Готово за снимки';

  @override
  String get collabRoomPhaseWaitingForHost =>
      'Чакаме домакина да започне снимките';

  @override
  String get collabRoomCreateFailed =>
      'Поканите не можаха да се изпратят. Опитай пак.';

  @override
  String get collabRoomInviteCardTitle => 'Хайде да направим видео заедно';

  @override
  String get collabRoomInviteCardBody =>
      'Влез в стаята и всеки заснема своята част.';

  @override
  String get collabRoomOpenButton => 'Отвори стаята';

  @override
  String get collabRoomCallMute => 'Заглуши';

  @override
  String get collabRoomCallUnmute => 'Включи звука';

  @override
  String get collabRoomCallCameraOn => 'Включи камерата';

  @override
  String get collabRoomCallCameraOff => 'Изключи камерата';

  @override
  String get collabRoomCallConnecting => 'Свързване на разговора…';

  @override
  String get collabRoomCallFailed =>
      'Разговорът не можа да започне. Провери дали Divine може да ползва микрофона ти.';

  @override
  String get collabRoomCallUnreachable =>
      'Не успяхме да се свържем с останалите. Провери връзката си и опитай пак.';

  @override
  String get collabRoomCallJoin => 'Влез в разговора';

  @override
  String get collabRoomCallCameraFailed => 'Камерата не можа да се включи.';

  @override
  String get collabRoomCallMuted => 'Заглушен';

  @override
  String get collabRoomSwapSeatHint =>
      'Докосни две места в оформлението, за да ги размениш.';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'Размени това място';

  @override
  String get collabRoomArrangementSideBySide => 'Един до друг';

  @override
  String get collabRoomArrangementSeries => 'Един след друг';

  @override
  String get collabRoomPartLengthLabel => 'Всяка част';

  @override
  String get collabRoomSwapOrderHint =>
      'Докосни две части, за да размениш реда им.';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'Всеки заснема своята част, до $seconds сек. Частите вървят една след друга.';
  }

  @override
  String get collabRoomSeriesReadyHint => 'Всички части са тук. Сглоби ги!';

  @override
  String get badgeDiscoveryTitle => 'Значките събират хората';

  @override
  String get badgeDiscoveryBody =>
      'Всеки може да създава и връчва значки. Ти избираш кои да се показват в профила ти. Разгледай значка, за да опознаеш общността ѝ и да последваш хората в нея.';

  @override
  String get badgeDiscoveryMyBadges => 'Моите значки';

  @override
  String get badgeDiscoveryEmpty =>
      'Все още няма намерени общности. Дръпни надолу, за да опиташ отново.';

  @override
  String get badgeCommunityFollowHint =>
      'Добавя видеата на общността към потока „Следвани“. Следвай хората поотделно.';

  @override
  String get badgeOfficialLabel => 'Официално';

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
    return 'Научете повече на $website';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return 'Видеоклипове от $badgeName';
  }

  @override
  String get menuBarEdit => 'Редакция';

  @override
  String get menuBarUndo => 'Отмени';

  @override
  String get menuBarRedo => 'Повтори';

  @override
  String get menuBarCut => 'Изрежи';

  @override
  String get menuBarCopy => 'Копирай';

  @override
  String get menuBarPaste => 'Постави';

  @override
  String get menuBarSelectAll => 'Избери всичко';

  @override
  String get menuBarView => 'Изглед';

  @override
  String get menuBarVideo => 'Видео';

  @override
  String get menuBarPreviousVideo => 'Предишно видео';

  @override
  String get menuBarNextVideo => 'Следващо видео';

  @override
  String get menuBarPlayPause => 'Пусни/пауза';

  @override
  String get menuBarMute => 'Без звук';

  @override
  String get menuBarUnmute => 'Включи звука';

  @override
  String get menuBarWindow => 'Прозорец';

  @override
  String get menuBarHelp => 'Помощ';

  @override
  String get emailConfirmationTitle => 'Потвърди имейла си';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return 'Изпратихме връзка до $email. Натисни я, за да отключиш съобщенията и винаги да можеш да влезеш обратно в акаунта си.';
  }

  @override
  String get emailConfirmationResendButton => 'Изпрати имейла отново';

  @override
  String emailConfirmationNotice(String email) {
    return 'Вътре си! Провери $email, за да потвърдиш акаунта си.';
  }

  @override
  String get emailConfirmationResendSent =>
      'Поискано е потвърждение. Провери входящата си поща.';

  @override
  String get emailConfirmationResendFailed =>
      'Не успяхме да го изпратим. Опитай пак след малко.';

  @override
  String get emailConfirmationMessagesTitle =>
      'Потвърди имейла си, за да пишеш съобщения';

  @override
  String emailConfirmationMessagesBody(String email) {
    return 'Натисни връзката, която изпратихме до $email. После съобщенията са изцяло твои.';
  }

  @override
  String get emailConfirmationCheckInbox =>
      'Потърси връзката за потвърждение във входящата си поща.';

  @override
  String get emailConfirmationDone =>
      'Имейлът е потвърден. Съобщенията са отключени.';

  @override
  String get emailConfirmationLinkConfirmed => 'Имейлът е потвърден.';

  @override
  String get emailConfirmationAddEmailTitle => 'Добави имейл';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      'В момента акаунтът ти няма имейл. Добави такъв, за да можеш винаги да влезеш обратно.';

  @override
  String get emailConfirmationAddEmailButton => 'Добави имейл';

  @override
  String get emailConfirmationSendBlocked =>
      'Потвърди имейла си, за да изпращаш съобщения.';

  @override
  String get emailConfirmationCapReached =>
      'Това е лимитът на час за нови акаунти. Потвърди имейла си, за да го махнеш.';

  @override
  String get findPeopleTitle => 'Намери хора';

  @override
  String get findPeopleDescription =>
      'Следвай активни творци и възстановени архиви от Vine.';

  @override
  String get findPeopleSuggested => 'Предложено за теб';

  @override
  String get findPeopleArchive => 'Възстановен архив от Vine';

  @override
  String get findPeopleEmpty =>
      'Засега няма повече предложения. Потърси някого.';

  @override
  String get findPeopleDismiss => 'Скрий предложението';

  @override
  String get findPeopleLoadMore => 'Зареди още';

  @override
  String get findPeopleContinueWatching => 'Продължи да гледаш';

  @override
  String get settingsSearchHint => 'Търси в настройките';

  @override
  String get settingsSearchNoResults =>
      'Няма намерени настройки. Пробвай друга дума.';

  @override
  String get settingsSearchTextSizeKeywords =>
      'размер на шрифта мащаб увеличаване по-големи по-малки букви достъпност';

  @override
  String get settingsSearchAppearanceKeywords =>
      'тема тъмен режим светъл режим цветове';

  @override
  String get libraryBackupTitle => 'Резервно копие на библиотеката';

  @override
  String get settingsStorageBackupDescription =>
      'Премести клиповете и черновите си на друго устройство. Удостоверенията за съдържанието идват с тях.';

  @override
  String get settingsStorageBackupButton => 'Създай или възстанови копие';

  @override
  String get libraryBackupIntro =>
      'Запази клиповете и черновите си в един файл, а после го възстанови на друго устройство. Удостоверенията за съдържанието остават с клиповете ти.';

  @override
  String get libraryBackupEncryptionNote =>
      'Файлът е шифрован. Само твоят профил може да го отвори.';

  @override
  String get libraryBackupBackUpButton => 'Създай копие на библиотеката';

  @override
  String get libraryBackupRestoreButton => 'Възстанови от копие';

  @override
  String get libraryBackupPreparing => 'Подготвяме библиотеката ти…';

  @override
  String get libraryBackupWriting => 'Записване на копието…';

  @override
  String get libraryBackupReading => 'Отваряне на копието…';

  @override
  String get libraryBackupRestoring => 'Възстановяване на библиотеката…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done от $total';
  }

  @override
  String get libraryBackupKeepOpen =>
      'Остави Divine отворено, докато приключи.';

  @override
  String get libraryBackupSavedTitle => 'Копието е запазено';

  @override
  String get libraryBackupRestoredTitle => 'Библиотеката е възстановена';

  @override
  String get libraryBackupSizeLabel => 'Размер';

  @override
  String get libraryBackupLeftOutTitle => 'Някои клипове остават извън копието';

  @override
  String get libraryBackupLeftOutIntro =>
      'Копието съдържа само клипове с удостоверения за съдържанието и чернови, чиито клипове ги имат всички, за да доказва всичко възстановено, че е заснето с Divine. Тези не могат да влязат:';

  @override
  String get libraryBackupLeftOutLabel => 'Пропуснати клипове';

  @override
  String get libraryBackupBackUpRestButton => 'Създай копие на останалото';

  @override
  String get libraryBackupNothingLeft => 'Още нищо не може да влезе в копие.';

  @override
  String get libraryBackupLeftOutMissingFootage =>
      'Видеофайлът му вече не е на това устройство.';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      'Удостоверенията за съдържанието му не можаха да се добавят сега, може би защото си офлайн. Създай копие отново по-късно, за да го включиш.';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'Тази версия на Divine не може да добавя удостоверения за съдържанието.';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'Стоп моушън клиповете са направени от снимки, които не могат да носят удостоверения за съдържанието.';

  @override
  String get libraryBackupLeftOutNoProof =>
      'Няма удостоверения за съдържанието и Divine не може да ги добави по-късно.';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'Удостоверенията му за съдържанието не потвърждават, че е заснет с Divine.';

  @override
  String get libraryBackupLeftOutDraftsLabel => 'Пропуснати чернови';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'Един от клиповете ѝ вече не е на това устройство.';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'Удостоверенията за съдържанието на един от клиповете ѝ не можаха да се добавят сега, може би защото си офлайн. Създай копие отново по-късно, за да я включиш.';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'Един от клиповете ѝ няма удостоверения за съдържанието и Divine не може да ги добави по-късно.';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'Удостоверенията за съдържанието на един от клиповете ѝ не потвърждават, че е заснет с Divine.';

  @override
  String get libraryBackupAlreadyHereLabel => 'Вече са на това устройство';

  @override
  String get libraryBackupUnreadableLabel =>
      'Пропуснати, не могат да се прочетат';

  @override
  String get libraryBackupUnprovenLabel =>
      'Пропуснати, без валидни удостоверения за съдържанието';

  @override
  String get libraryBackupDoneButton => 'Готово';

  @override
  String get libraryBackupUnavailable =>
      'Профилът ти още не е готов. Опитай пак след малко.';

  @override
  String get libraryBackupNothingToBackUp => 'Още няма какво да се архивира.';

  @override
  String get libraryBackupSignerFailed =>
      'Ключът на профила ти е недостъпен. Провери връзката си и опитай пак.';

  @override
  String get libraryBackupCheckUnavailable =>
      'Удостоверенията за съдържанието не можаха да бъдат проверени. Свържи се с интернет и опитай пак.';

  @override
  String get libraryBackupWrongAccount =>
      'Това копие е на друг профил. Влез с този профил, за да го възстановиш.';

  @override
  String get libraryBackupNotABackup => 'Този файл не е копие от Divine.';

  @override
  String get libraryBackupNewerVersion =>
      'Това копие е от по-нова версия на Divine. Обнови приложението и опитай пак.';

  @override
  String get libraryBackupDamaged =>
      'Това копие е повредено. Нищо не е възстановено.';

  @override
  String get libraryBackupStorageFailed =>
      'Файлът не може да се прочете или запише. Провери дали има достатъчно място и опитай пак.';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'Настройките за NSFW съдържание се управляват на divine.video.';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'Това видео е с възрастово ограничение. Управлявайте настройките за съдържание за възрастни на divine.video.';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' Divine има нулева толерантност към неприемливо съдържание и злоупотребяващи потребители.';

  @override
  String get cameraTipsOpenLabel => '6-секундни съвети';

  @override
  String get cameraTipsSheetTitle => '6-секундни съвети';

  @override
  String get cameraTipsAttribution => 'Уроци от @howtodivine';

  @override
  String get cameraTipsRecommendedSection => 'За този инструмент';

  @override
  String get cameraTipsMoreSection => 'Още 6-секундни съвети';

  @override
  String get cameraTipsAllSection => 'Гледай 6-секундни уроци';

  @override
  String get cameraTipsLoadErrorTitle =>
      'Видео уроците не успяха да се заредят';

  @override
  String get cameraTipsLoadErrorRetry => 'Опитай отново';

  @override
  String get cameraTipsEmptyMessage =>
      'Провери отново скоро за нови 6-секундни уроци от @howtodivine.';

  @override
  String get cameraTipsPlayVideoLabel => 'Пусни урока';

  @override
  String get cameraTipsPauseVideoLabel => 'Паузирай урока';

  @override
  String get cameraTipsClosePlayerLabel => 'Затвори плейъра на урока';

  @override
  String get cameraTipsFullscreenLabel => 'Гледай урока на цял екран';

  @override
  String get cameraTipsExitFullscreenLabel => 'Изход от цял екран';

  @override
  String get cameraTipsLoadingLabel => 'Зареждане на уроците';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return 'Музика: $work от $author';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'Автор';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$author в $source';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'Лиценз';

  @override
  String get cameraTipsCreditEdited => 'Редактирана за този урок';

  @override
  String get cameraTipsVideoUnavailable => 'Прегледът не е наличен в момента';

  @override
  String get cameraTipsQuickTipCapture =>
      'Докосни или задръж бутона, за да заснемеш клипове до 6 секунди, после ги довърши в редактора.';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'Докосни бутона, за да снимаш кадър по кадър и да създадеш повтаряща се анимация.';

  @override
  String get cameraTipsQuickTipTogether =>
      'Покани приятели да заснемете заедно 6-секунден цикъл на разделен екран.';

  @override
  String get cameraTipsQuickTipClassic =>
      'Докосни и задръж някъде върху квадратния преглед за мигновени 6-секундни цикли.';

  @override
  String get cameraTipsQuickTipUpload =>
      'Всяко видео в Divine се заснема в приложението, за да остане емисията създадена от хора.';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'Режи клипове, добавяй звуци, рисувай или слагай стикери — черновата ти остава защитена.';

  @override
  String get cameraTipsQuickTipEditorText =>
      'Оформяй текстови слоеве и ги влачи навсякъде в кадъра.';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      'Рисувай директно върху видеото, подчертавай моменти или скривай избрани зони.';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'Добавяй споменавания, подкани или стикери за отговор, за да се включат и други.';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      'Наслагвай музика, свои звуци или глас зад кадър и ги синхронизирай с клиповете.';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'Подреждай клипове на разделен екран или ги отделяй като плаващи наслагвания.';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'Комбинирай визуални ефекти, филтри и цветови настройки за уникална визия.';

  @override
  String get videoRecorderShutterHintCapture => 'Докосни или задръж за запис';

  @override
  String get videoRecorderShutterHintStopMotion =>
      'Докосни за да заснемеш кадър';

  @override
  String get videoRecorderShutterHintClassic =>
      'Докосни и задръж някъде за запис';

  @override
  String get walletTitle => 'Портфейл';

  @override
  String get walletSettingsSubtitle => 'Cashu ecash и Zap-ове';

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
  String get walletDisabledMessage => 'Портфейлът не е наличен за този акаунт.';

  @override
  String get walletApprovalNeededTitle => 'Одобрете настройката на портфейла';

  @override
  String get walletApprovalNeededBody =>
      'Вашият подписващ клиент се нуждае от разрешение, за да настрои вашия Cashu портфейл.';

  @override
  String get walletApprovalNeededAction => 'Опитайте отново';

  @override
  String get walletPendingRecoveryNotice =>
      'Проверява се предишно плащане във фонов режим. Обновете, ако балансът изглежда непълен.';

  @override
  String get walletRefreshTooltip => 'Обновяване на портфейла';

  @override
  String get walletDepositAction => 'Депозит';

  @override
  String get walletWithdrawAction => 'Теглене';

  @override
  String get walletReceiveTokenAction => 'Получи токен';

  @override
  String get walletSendTokenAction => 'Изпрати токен';

  @override
  String get walletDepositTitle => 'Депозит чрез Lightning';

  @override
  String get walletAmountSatsLabel => 'Сума (sats)';

  @override
  String get walletCreateInvoiceAction => 'Създай фактура';

  @override
  String get walletInvoiceReadyTitle => 'Lightning фактура';

  @override
  String get walletCopyInvoiceAction => 'Копирай фактурата';

  @override
  String get walletInvoiceCopied => 'Фактурата е копирана в клипборда';

  @override
  String get walletCheckPaymentAction => 'Провери плащането';

  @override
  String get walletDismissAction => 'Затвори';

  @override
  String get walletWithdrawTitle => 'Плати Lightning фактура';

  @override
  String get walletInvoiceInputLabel => 'BOLT11 фактура';

  @override
  String get walletPayInvoiceAction => 'Плати фактурата';

  @override
  String get walletReceiveTokenTitle => 'Осребри Cashu токен';

  @override
  String get walletTokenInputLabel => 'Cashu токен (cashuB...)';

  @override
  String get walletRedeemAction => 'Осребри';

  @override
  String get walletSendTokenTitle => 'Създай Cashu токен';

  @override
  String get walletExportTokenAction => 'Създай токен';

  @override
  String get walletExportedTokenTitle => 'Cashu токенът е готов';

  @override
  String get walletCopyTokenAction => 'Копирай токена';

  @override
  String get walletTokenCopied => 'Токенът е копиран в клипборда';

  @override
  String get walletLightningAddressCopied => 'Lightning адресът е копиран';

  @override
  String get walletMintsSectionTitle => 'Минтове';

  @override
  String get walletNoMintsConfigured => 'Все още няма настроени минтове.';

  @override
  String get walletAddMintAction => 'Добави минт';

  @override
  String get walletAddMintTitle => 'Добави Cashu минт';

  @override
  String get walletMintUrlLabel => 'URL на минта';

  @override
  String get walletHistorySectionTitle => 'Скорошна активност';

  @override
  String get walletHistoryEmpty => 'Все още няма активност в портфейла.';

  @override
  String get walletHistoryReceived => 'Получено';

  @override
  String get walletHistorySent => 'Изпратено';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Добавени са $count sats към портфейла ви',
      one: 'Добавен е $count sat към портфейла ви',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'Фактурата все още не е платена. Платете я и проверете отново.';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Осребрени са $count sats',
      one: 'Осребрен е $count sat',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Създаден е токен за $count sats',
      one: 'Създаден е токен за $count sat',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Платени са $count sats',
      one: 'Платен е $count sat',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending => 'Плащането очаква потвърждение.';

  @override
  String get walletFeedbackWithdrawUncertain =>
      'Статусът на плащането е несигурен — средствата може все още да се обработват. Обновете портфейла преди нов опит.';

  @override
  String get walletFeedbackMintAdded => 'Минтът е добавен';

  @override
  String get walletPaymentInsufficientBalance =>
      'Няма достатъчно сатошита за сумата и таксите.';

  @override
  String get zapRecipientWalletUnavailable =>
      'Получателят не може да приема Zaps.';

  @override
  String get walletGenericError => 'Операцията с портфейла не бе успешна';

  @override
  String get walletNotReadyError =>
      'Портфейлът все още не е готов. Отворете Портфейл в Настройки, за да завършите настройката.';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return 'Изпрати Zap на $recipient';
  }

  @override
  String get zapSheetTitleFallback => 'Изпрати Zap';

  @override
  String get zapCustomAmountLabel => 'Персонализирана сума (sats)';

  @override
  String get zapCommentLabel => 'Бележка (може да е публична)';

  @override
  String zapSendButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Изпрати $count sats',
      one: 'Изпрати $count sat',
    );
    return '$_temp0';
  }

  @override
  String get zapInsufficientBalance =>
      'Недостатъчен баланс. Депозирайте sats чрез Lightning, за да продължите.';

  @override
  String get zapAddSatsAction => 'Добави sats чрез Lightning';

  @override
  String get zapSendingLabel => 'Изпращане на Zap...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Изпратени са $count sats',
      one: 'Изпратен е $count sat',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap очаква потвърждение';

  @override
  String get zapUncertainTitle => 'Несигурен статус на Zap';

  @override
  String get zapUncertainBody =>
      'Това плащане може все още да се обработва. Не опитвайте отново на сляпо — обновете портфейла си първо.';

  @override
  String get zapFailedTitle => 'Zap не бе успешен';

  @override
  String get zapDoneAction => 'Готово';

  @override
  String get zapRetryAction => 'Опитайте отново';

  @override
  String get zapCancelAction => 'Отказ';

  @override
  String get walletPaymentSendingDisabled =>
      'Изпращането на Zaps е деактивирано за този акаунт.';

  @override
  String get walletPaymentInvalidInput =>
      'Моля, проверете фактурата или токена и опитайте отново.';

  @override
  String get walletDeleteAccountBlockedTitle =>
      'Първо преместете средствата от портфейла';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'Портфейлът ви все още съдържа ecash сатоши. Изтеглете или експортирайте баланса си, преди да изтриете този акаунт — изтритите ключове за подписване не могат да бъдат възстановени.';

  @override
  String get walletDeleteAccountBlockedPending =>
      'Плащане от портфейла все още се обработва във фонов режим. Отворете портфейла си и опреснете, докато приключи, преди да изтриете този акаунт.';

  @override
  String get walletDeleteAccountBlockedExport =>
      'Имате експортиран Cashu токен, който все още не е осребрен. Проверете статуса му или го върнете обратно, преди да изтриете този акаунт.';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'На това устройство има локален файл на портфейла, но ключът му за шифроване не можа да бъде прочетен. Проверете портфейла си, преди да изтриете този акаунт.';

  @override
  String get walletOpenWalletAction => 'Отвори портфейла';

  @override
  String get walletCustodyDisclosure =>
      'Балансите в ecash се съхраняват от вашия Cashu mint, а не от Divine. Divine не може да възстанови средства, ако даден mint спре работа или престане да приема токени.';

  @override
  String get walletWithdrawOnlyNotice =>
      'Изпращането на Zaps и новите депозити са деактивирани за този акаунт. Все още можете да изтеглите или експортирате оставащия си баланс.';

  @override
  String get walletTakeBackTokenAction => 'Върни обратно';

  @override
  String get walletReviewPaymentAction => 'Преглед на плащането';

  @override
  String get walletReviewTokenAction => 'Преглед на токена';

  @override
  String get walletPreviewAmountLabel => 'Сума';

  @override
  String get walletWithdrawFeeReserveLabel => 'Макс. резерв за такса';

  @override
  String get walletPreviewMintLabel => 'Минт';

  @override
  String get walletEditInputAction => 'Редактирай';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'Този токен е от непознат mint ($mintHost). Осребрявайте токени само от mint-ове, на които имате доверие.';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'Имате активна фактура за депозит през Lightning, чийто срок още не е изтекъл. Отворете портфейла си и проверете плащането, преди да изтриете този акаунт.';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Портфейлът ви все още съдържа $count sats. Изтеглете или експортирайте баланса си, преди да изтриете този акаунт — изтритите ключове за подписване не могат да бъдат възстановени.',
      one:
          'Портфейлът ви все още съдържа $count sat. Изтеглете или експортирайте баланса си, преди да изтриете този акаунт — изтритите ключове за подписване не могат да бъдат възстановени.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'Изтрий въпреки това';

  @override
  String get walletDeleteAccountForfeitTitle =>
      'Да загубите ли средствата в портфейла завинаги?';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'Изтриването на този акаунт премахва завинаги ключовете му за подписване. Всеки останал ecash баланс или чакащо плащане ще бъде загубен завинаги и Divine не може да го възстанови.';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Изтриването на този акаунт премахва завинаги ключовете му за подписване. Оставащите ви $count sats ще бъдат загубени завинаги и Divine не може да ги възстанови.',
      one:
          'Изтриването на този акаунт премахва завинаги ключовете му за подписване. Оставащият ви $count sat ще бъде загубен завинаги и Divine не може да го възстанови.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction =>
      'Изтрий и загуби средствата';

  @override
  String get yearInReviewTitle => '2026 в цикъл';

  @override
  String get yearInReviewUnavailable => 'Обобщението ти не е налично.';

  @override
  String yearInReviewThrough(String date) {
    return 'До $date';
  }

  @override
  String get yearInReviewIncludeStats => 'Покажи статистиката ми';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Моите $countString най-харесвани видеа',
      one: 'Най-харесваното ми видео',
    );
    return '$_temp0';
  }

  @override
  String get yearInReviewTagline => 'До следващия клип!';

  @override
  String get yearInReviewPreview => 'Създай обобщението ми';

  @override
  String get yearInReviewSharePost => 'Сподели публикацията';

  @override
  String get yearInReviewPublicPost =>
      'Всеки може да гледа и споделя тази публикация.';

  @override
  String get yearInReviewPost => 'Публикувай в Divine';

  @override
  String get yearInReviewCommunity => 'Годината на Divine в клипове';

  @override
  String get yearInReviewPosts => 'Видеа, които публикувах';

  @override
  String yearInReviewApproximateValue(String count) {
    return '≈$count';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return 'Хора, които са гледали от $date насам';
  }

  @override
  String get yearInReviewClipsUnavailable =>
      'Някои видеа бяха недостъпни и не са включени в обобщението.';

  @override
  String get watchHistoryTitle => 'История на гледане';

  @override
  String get watchHistorySettingsSubtitle =>
      'Видеата, гледани на това устройство';

  @override
  String get watchHistoryEmptyTitle => 'Още нищо не е гледано';

  @override
  String get watchHistoryEmptyMessage =>
      'Видеата, които гледаш, се появяват тук, за да ги намериш отново.';

  @override
  String get watchHistoryClearLabel => 'Изчисти историята на гледане';

  @override
  String get watchHistoryClearConfirmTitle =>
      'Да се изчисти ли историята на гледане?';

  @override
  String get watchHistoryClearConfirmMessage =>
      'Тя ще бъде изтрита от това устройство и това не може да се отмени. Вече гледани видеа може отново да се появят в емисиите ти.';

  @override
  String get watchHistoryClearConfirmButton => 'Изчисти';

  @override
  String get watchHistoryClearFailed =>
      'Историята на гледане не можа да бъде изчистена. Опитай отново.';

  @override
  String get desktopRailActivity => 'Активност';

  @override
  String get desktopRailLibrary => 'Библиотека';

  @override
  String get desktopRailCreate => 'Създай';

  @override
  String get desktopToggleAutoAdvance => 'Автоматично продължаване';

  @override
  String get desktopToggleReactions => 'Реакции';

  @override
  String get desktopAboutMadeWith => 'Направено с';

  @override
  String get desktopProvenanceVerified => 'Потвърдено';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'Заснето с камерата на Divine и подписано на устройството.';

  @override
  String get desktopProvenanceHowWeVerify => 'Как проверяваме';

  @override
  String get desktopMenuComment => 'Коментирай';

  @override
  String get desktopCopyLink => 'Копирай връзката';

  @override
  String get desktopShareTitle => 'Сподели лупа';

  @override
  String get desktopShareSendTo => 'Изпрати до';

  @override
  String get desktopShareSaveToLibrary => 'Запази в библиотеката';

  @override
  String get desktopShareEscToClose => 'Esc за затваряне';

  @override
  String get desktopCreatorLatestLoops => 'Последни лупове';

  @override
  String get desktopCreatorOpenProfile => 'Отвори профила';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return 'Следван от $name';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return 'Следван от $first и $second';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return 'Следван от $first, $second и още $count';
  }

  @override
  String get profileConfirmedBadgeTitle => 'Потвърден профил';

  @override
  String get profileConfirmedBadgeSemanticHint =>
      'Виж как е потвърден този профил';

  @override
  String get profileConfirmedSheetSubtitle =>
      'Този профил потвърди контрол върху профилите по-долу.';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'Потвърждението на Divine потвърждава контрол върху свързаните профили, а не правна самоличност.';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return 'Отвори $platform профила на $identity';
  }

  @override
  String get profileLinkedAccountsHeading => 'Свързани профили';
}
