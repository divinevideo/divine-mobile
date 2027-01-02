// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Swedish (`sv`).
class AppLocalizationsSv extends AppLocalizations {
  AppLocalizationsSv([String locale = 'sv']) : super(locale);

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
  String get homeNewCreator => 'Ny kreatör';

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
    return 'Byt till $account för att öppna det här meddelandet?';
  }

  @override
  String get notificationSettingsDirectMessages => 'Direktmeddelanden';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      'Visa en avisering utan avsändarens namn eller meddelandets innehåll.';

  @override
  String get dmNotificationMessageUnavailable =>
      'Det här meddelandet är inte tillgängligt.';

  @override
  String get devOptionsClipRecovery => 'Klippåterställning';

  @override
  String get devOptionsClipRecoveryDescription =>
      'Hittar inspelningar som lagrats under ett annat konto och videofiler som ingen post längre refererar till.';

  @override
  String get devOptionsClipRecoveryScan => 'Sök igenom';

  @override
  String get devOptionsClipRecoveryFailure =>
      'Klippåterställningen misslyckades';

  @override
  String devOptionsClipRecoveryVisible(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips klipp',
      one: '$clips klipp',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts utkast',
      one: '$drafts utkast',
    );
    return 'Synliga nu: $_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts => 'Dolda under andra konton';

  @override
  String devOptionsClipRecoveryCounts(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips klipp',
      one: '$clips klipp',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts utkast',
      one: '$drafts utkast',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'Flytta till detta konto';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return 'Filer utan referens: $count ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => 'Återskapa i biblioteket';

  @override
  String get devOptionsClipRecoveryEmpty => 'Inget att återställa';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Återställde $count klipp',
      one: 'Återställde $count klipp',
    );
    return '$_temp0';
  }

  @override
  String get devOptionsClipRecoveryCopied => 'Återställningsrapport kopierad';

  @override
  String get devOptionsStorageFootprint => 'Lagringsanvändning';

  @override
  String get devOptionsStorageFootprintDescription =>
      'Varje mapp appen skriver till. Att rensa cachen frigör bara en del av det.';

  @override
  String get devOptionsStorageFootprintMeasure => 'Mät';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return 'Totalt: $size';
  }

  @override
  String get devOptionsStorageFootprintCopied => 'Lagringsrapport kopierad';

  @override
  String get devOptionsStorageFootprintFailure => 'Kunde inte mäta lagringen';

  @override
  String get feedTuningMoreLabel => 'Mer så här';

  @override
  String get feedTuningLessLabel => 'Mindre så här';

  @override
  String get feedTuningUndo => 'Ångra';

  @override
  String get dmMessageBubbleVideoReplyHint => 'Öppna den refererade videon';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => 'Inställningar';

  @override
  String get settingsSecureAccount => 'Säkra ditt konto';

  @override
  String get settingsSessionExpired => 'Sessionen har löpt ut';

  @override
  String get settingsSessionExpiredSubtitle =>
      'Logga in igen för att återfå full åtkomst';

  @override
  String get settingsAccountRestoreFailed =>
      'Det gick inte att återställa kontot';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'Vi kunde inte låsa upp det kontot på den här enheten. Att logga in där igen betyder att du loggas ut från det du använder nu.';

  @override
  String get settingsCreatorAnalytics => 'Kreatörsstatistik';

  @override
  String get settingsSupportCenter => 'Supportcenter';

  @override
  String get settingsNotifications => 'Aviseringar';

  @override
  String get settingsBlueskyPublishing => 'Bluesky-publicering';

  @override
  String get settingsBlueskyPublishingSubtitle =>
      'Hantera korspostning till Bluesky';

  @override
  String get settingsNostrSettings => 'Nostr-inställningar';

  @override
  String get settingsIntegratedApps => 'Integrerade appar';

  @override
  String get settingsIntegratedAppsSubtitle =>
      'Godkända tredjepartsappar som körs inuti Divine';

  @override
  String get settingsExperimentalFeatures => 'Experimentella funktioner';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      'Finjusteringar som kan hicka—testa om du är nyfiken.';

  @override
  String get settingsLegal => 'Juridik';

  @override
  String get settingsIntegrationPermissions => 'Integrationsbehörigheter';

  @override
  String get settingsIntegrationPermissionsSubtitle =>
      'Granska och återkalla sparade integrationsgodkännanden';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsVersionEmpty => 'Version';

  @override
  String get settingsDeveloperModeAlreadyEnabled =>
      'Utvecklarläge är redan aktiverat';

  @override
  String get settingsDeveloperModeEnabled => 'Utvecklarläge aktiverat!';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    return '$count tryck till för att aktivera utvecklarläge';
  }

  @override
  String get settingsShareDivine => 'Dela Divine med dina vänner';

  @override
  String get settingsSwitchAccount => 'Byt konto';

  @override
  String get settingsAddAnotherAccount => 'Lägg till ett till konto';

  @override
  String get settingsAccountSwitchFailed =>
      'Det gick inte att byta konto. Försök igen.';

  @override
  String get settingsUnsavedDraftsTitle => 'Osparade utkast';

  @override
  String get settingsUploadInProgressTitle => 'Uppladdning pågår';

  @override
  String settingsUploadInProgressMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'videor',
      one: 'video',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'dina videor sparas som utkast',
      one: 'din video sparas som utkast',
    );
    return 'Du har fortfarande $count $_temp0 som laddas upp. Att byta konto stoppar uppladdningen — $_temp1 i det här kontot.';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'utkast',
      one: 'utkast',
    );
    return 'Du har $count osparade $_temp0. Att byta konto behåller dina utkast, men du kanske vill publicera eller granska dem först.';
  }

  @override
  String get settingsCancel => 'Avbryt';

  @override
  String get settingsSwitchAnyway => 'Byt ändå';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'Sessionen för det kontot har gått ut. Att logga in där igen betyder att du loggas ut från det du använder nu.';

  @override
  String get settingsAppVersionLabel => 'Appversion';

  @override
  String get settingsAppLanguage => 'Appspråk';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (enhetens standard)';
  }

  @override
  String get settingsAppLanguageTitle => 'Appspråk';

  @override
  String get settingsAppLanguageDescription =>
      'Välj språk för appens gränssnitt';

  @override
  String get settingsAppLanguageUseDeviceLanguage => 'Använd enhetens språk';

  @override
  String get settingsGeneralTitle => 'Allmänna inställningar';

  @override
  String get settingsContentSafetyTitle => 'Innehåll och säkerhet';

  @override
  String get settingsPrivacySubtitle => 'Välj vilken användningsdata du delar';

  @override
  String get privacySettingsAnalyticsSection => 'Statistik';

  @override
  String get privacySettingsShareUsage => 'Dela användningsdata';

  @override
  String get privacySettingsShareUsageSubtitle =>
      'Hjälper oss att se vad folk faktiskt använder. Stänger du av raderas data som väntar på den här enheten. Kraschrapporter skickas fortfarande så att vi kan rätta buggar.';

  @override
  String get privacySettingsSaveFailed =>
      'Vi kunde inte spara det. Användningsdata är avstängt tills vidare.';

  @override
  String get privacySettingsMessagesSection => 'Meddelanden';

  @override
  String get privacySettingsTypingIndicators => 'Skrivindikatorer';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      'Se när någon skriver till dig. När en uppdatering låter Divine dela det ser de också när du skriver.';

  @override
  String get privacySettingsTypingSaveFailed =>
      'Vi kunde inte spara det. Skrivindikatorerna är kvar som de var.';

  @override
  String get generalSettingsSectionIntegrations => 'Integrationer';

  @override
  String get generalSettingsSectionViewing => 'Visning';

  @override
  String get generalSettingsSectionCreating => 'Skapande';

  @override
  String get generalSettingsSectionApp => 'Appen';

  @override
  String get appearanceSettingsTitle => 'Utseende';

  @override
  String get appearanceSettingsSubtitle =>
      'Välj hur Divine ska se ut på den här enheten';

  @override
  String get appearanceSettingsSystem => 'Systemstandard';

  @override
  String get appearanceSettingsLight => 'Ljust';

  @override
  String get appearanceSettingsDark => 'Mörkt';

  @override
  String get appearanceSettingsTextSize => 'Textstorlek';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle =>
      'Följer textstorleken på din enhet';

  @override
  String get appearanceSettingsTextSizeSmall => 'Liten';

  @override
  String get appearanceSettingsTextSizeMedium => 'Mellan';

  @override
  String get appearanceSettingsTextSizeLarge => 'Stor';

  @override
  String get appearanceSettingsTextSizeExtraLarge => 'Extra stor';

  @override
  String get generalSettingsClosedCaptions => 'Undertexter';

  @override
  String get generalSettingsClosedCaptionsSubtitle =>
      'Visa undertexter när videor har dem';

  @override
  String get generalSettingsVideoShapeSquareOnly => 'Endast kvadratiska videor';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'Behåll flöden i klassiskt kvadratiskt format';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'loopar',
      one: 'loop',
    );
    return '$compactCount $_temp0 genom tiderna';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '$compactCount genom tiderna';
  }

  @override
  String get generalSettingsShowTotalLoops => 'Visa totalt antal loopar';

  @override
  String get generalSettingsShowTotalLoopsSubtitle =>
      'Kreatörens antal loopar för alla sina videor';

  @override
  String get generalSettingsShowVideoLoops => 'Visa videoloopar';

  @override
  String get generalSettingsShowVideoLoopsSubtitle =>
      'Hur många gånger videon du tittar på har loopat';

  @override
  String get generalSettingsShowPublishedDate => 'Visa publiceringsdatum';

  @override
  String get generalSettingsShowPublishedDateSubtitle =>
      'När videon du tittar på publicerades';

  @override
  String get contentPreferencesTitle => 'Innehållsinställningar';

  @override
  String get contentPreferencesContentFilters => 'Innehållsfilter';

  @override
  String get contentPreferencesContentFiltersSubtitle =>
      'Hantera filter för innehållsvarningar';

  @override
  String get contentPreferencesContentLanguage => 'Innehållsspråk';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (enhetens standard)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      'Tagga dina videor med ett språk så tittarna kan filtrera innehåll.';

  @override
  String get contentPreferencesUseDeviceLanguage =>
      'Använd enhetens språk (standard)';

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
      'Gör mitt ljud tillgängligt för återanvändning';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'När aktiverat kan andra använda ljud från dina videor';

  @override
  String get contentPreferencesMusicMode => 'Musikläge';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      'Stänger av brusreduceringen som plattar till instrument. Bättre för musik, råare för röster.';

  @override
  String get contentPreferencesAccountLabels => 'Kontoetiketter';

  @override
  String get contentPreferencesAccountLabelsEmpty => 'Självmärk ditt innehåll';

  @override
  String get contentPreferencesAccountContentLabels =>
      'Etiketter för kontoinnehåll';

  @override
  String get contentPreferencesClearAll => 'Rensa alla';

  @override
  String get contentPreferencesSelectAllThatApply =>
      'Välj allt som gäller för ditt konto';

  @override
  String get contentPreferencesDoneNoLabels => 'Klar (Inga etiketter)';

  @override
  String contentPreferencesDoneCount(int count) {
    return 'Klar ($count valda)';
  }

  @override
  String get contentFiltersAdultContent => 'Vuxeninnehåll';

  @override
  String get contentFiltersViolenceGore => 'VÅLD OCH BLOD';

  @override
  String get contentFiltersSubstances => 'Substanser';

  @override
  String get contentFiltersOther => 'Övrigt';

  @override
  String get contentFiltersShow => 'Visa';

  @override
  String get contentFiltersWarn => 'Varna';

  @override
  String get contentFiltersFilterOut => 'Filtrera bort';

  @override
  String get contentFiltersShowDescription => 'Spelas som vanligt';

  @override
  String get contentFiltersWarnDescription => 'Frågar dig först';

  @override
  String get contentFiltersFilterOutDescription => 'Visas aldrig';

  @override
  String get contentFiltersAgeGateTitle => 'Bekräfta att du är minst 18 år';

  @override
  String get contentFiltersAgeGateBody =>
      'Det låser upp filtren som är märkta med ett lås.';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return 'Öppna $settingsPage';
  }

  @override
  String get profileBlockedAccountNotAvailable =>
      'Det här kontot är inte tillgängligt';

  @override
  String get profileInvalidId => 'Ogiltigt profil-ID';

  @override
  String profileShareSubject(String displayName) {
    return '$displayName på Divine';
  }

  @override
  String get profileShareFailed => 'Kunde inte dela profil. Försök igen.';

  @override
  String get profileShowLessForYou =>
      'Visa mindre från det här kontot i För dig';

  @override
  String get profileRestoreForYou =>
      'Visa det här kontot som vanligt i För dig';

  @override
  String get profileCopyPublicKey => 'Kopiera publik nyckel (npub)';

  @override
  String get profileGetEmbedCode => 'Hämta inbäddningskod';

  @override
  String get profilePublicKeyCopied => 'Publik nyckel kopierad till urklipp';

  @override
  String get profileEmbedCodeCopied => 'Inbäddningskod kopierad till urklipp';

  @override
  String get profileMoreTooltip => 'Mer';

  @override
  String get profileMoreSemanticLabel => 'Fler alternativ';

  @override
  String get profileAvatarLightboxBarrierLabel => 'Stäng avatar';

  @override
  String get profileAvatarLightboxCloseSemanticLabel =>
      'Stäng avatarförhandsvisning';

  @override
  String get profileFollowingLabel => 'Följer';

  @override
  String get profileFollowLabel => 'Följ';

  @override
  String get profileBlockedLabel => 'Blockerad';

  @override
  String get profileFollowersLabel => 'Följare';

  @override
  String get profileFollowingStatLabel => 'Följer';

  @override
  String get profileVideosLabel => 'Videor';

  @override
  String get profileCollabsLabel => 'Samarbeten';

  @override
  String get profileLikedLabel => 'Gillade';

  @override
  String get profileRepostsLabel => 'Återpubliceringar';

  @override
  String get profileListsLabel => 'Listor';

  @override
  String get profileCommentsLabel => 'Kommentarer';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count samarbetsinbjudningar behöver fortfarande skickas',
      one: '1 samarbetsinbjudan behöver fortfarande skickas',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      'Vi köade inbjudan. Försök igen här.';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return 'För \"$title\". Försök igen här.';
  }

  @override
  String get profileCollaboratorInviteRetryAction => 'Försök igen';

  @override
  String get profileCollaboratorInviteRetryingAction => 'Försöker igen';

  @override
  String get profileSaveFailedTitle => 'Dina profiländringar skickades inte';

  @override
  String get profileSaveFailedDetail =>
      'Vi har sparat dem. Försök igen för att skicka dem nu.';

  @override
  String get profileSaveRetryAction => 'Försök igen';

  @override
  String get profileSaveRetryingAction => 'Försöker igen';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays svarade inte, så vi kan inte se om det finns nyare ändringar i din profil. Försök igen eller ta bort de relerna.',
      one:
          '$relays svarade inte, så vi kan inte se om det finns nyare ändringar i din profil. Försök igen eller ta bort den relen.',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'Divines rel svarade inte, så vi kan inte se om det finns nyare ändringar i din profil. Försök igen om en stund.';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      'Det går inte att skicka samarbetsinbjudan igen just nu.';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count samarbetsinbjudningar behöver fortfarande skickas.',
      one: '1 samarbetsinbjudan behöver fortfarande skickas.',
      zero: 'Samarbetsinbjudningar skickade.',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count samarbetspartner kan inte ta emot inbjudningar.',
      one: '1 samarbetspartner kan inte ta emot inbjudningar.',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    return '$count användare';
  }

  @override
  String profileBlockTitle(String displayName) {
    return 'Blockera $displayName?';
  }

  @override
  String get profileBlockExplanation => 'När du blockerar en användare:';

  @override
  String get profileBlockBulletHidePosts =>
      'Deras inlägg visas inte i dina flöden.';

  @override
  String get profileBlockBulletCantView =>
      'De kommer inte kunna se din profil, följa dig eller se dina inlägg.';

  @override
  String get profileBlockBulletNoNotify => 'De meddelas inte om denna ändring.';

  @override
  String get profileBlockBulletYouCanView =>
      'Du kommer fortfarande kunna se deras profil.';

  @override
  String profileBlockConfirmButton(String displayName) {
    return 'Blockera $displayName';
  }

  @override
  String get profileCancelButton => 'Avbryt';

  @override
  String get profileLearnMore => 'Läs mer';

  @override
  String profileUnblockTitle(String displayName) {
    return 'Avblockera $displayName?';
  }

  @override
  String get profileUnblockExplanation =>
      'När du avblockerar den här användaren:';

  @override
  String get profileUnblockBulletShowPosts =>
      'Deras inlägg visas i dina flöden.';

  @override
  String get profileUnblockBulletCanView =>
      'De kommer kunna se din profil, följa dig och se dina inlägg.';

  @override
  String get profileUnblockBulletNoNotify =>
      'De meddelas inte om denna ändring.';

  @override
  String get profileLearnMoreAt => 'Läs mer på ';

  @override
  String get profileUnblockButton => 'Avblockera';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return 'Sluta följa $displayName';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return 'Blockera $displayName';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return 'Avblockera $displayName';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return 'Rapportera $displayName';
  }

  @override
  String get profileCardAwardBadge => 'Dela ut en badge';

  @override
  String get profileCardUnwatched => 'Videor som du inte har sett än';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return 'Dela ut en badge till $displayName';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return 'Lägg till $displayName i en lista';
  }

  @override
  String get profileNoCollabsTitle => 'Inga samarbeten än';

  @override
  String get profileCollabsOwnEmpty => 'Videor du samarbetar kring visas här';

  @override
  String get profileCollabsOtherEmpty => 'Videor de samarbetar kring visas här';

  @override
  String get profileErrorLoadingCollabs =>
      'Fel vid inläsning av samarbetsvideor';

  @override
  String get profileNoSavedVideosTitle => 'Inget sparat än';

  @override
  String get profileSavedOwnEmpty =>
      'Bokmärk videor från dela-menyn så dyker de upp här.';

  @override
  String get profileErrorLoadingSaved => 'Kunde inte ladda sparade videor';

  @override
  String get profileSavedPrivateItemsLocked =>
      'Det gick inte att låsa upp dina privata bokmärken, så några kan saknas. Dra nedåt för att försöka igen.';

  @override
  String get profileNoCommentsOwnTitle => 'Inga kommentarer än';

  @override
  String get profileNoCommentsOtherTitle => 'Inga kommentarer';

  @override
  String get profileCommentsOwnEmpty => 'Dina kommentarer och svar visas här';

  @override
  String get profileCommentsOtherEmpty =>
      'Deras kommentarer och svar visas här';

  @override
  String get profileErrorLoadingComments => 'Fel vid inläsning av kommentarer';

  @override
  String get profileVideoRepliesSection => 'Videosvar';

  @override
  String get profileCommentsSection => 'Kommentarer';

  @override
  String get profileEditLabel => 'Redigera';

  @override
  String get profileLibraryLabel => 'Bibliotek';

  @override
  String get profileNoLikedVideosTitle => 'Inga gillade videor än';

  @override
  String get profileLikedOwnEmpty => 'Videor du gillar visas här';

  @override
  String get profileLikedOtherEmpty => 'Videor de gillar visas här';

  @override
  String get profileErrorLoadingLiked => 'Fel vid inläsning av gillade videor';

  @override
  String get profileNoRepostsTitle => 'Inga återpubliceringar än';

  @override
  String get profileRepostsOwnEmpty => 'Videor du återpublicerar visas här';

  @override
  String get profileRepostsOtherEmpty => 'Videor de återpublicerar visas här';

  @override
  String get profileErrorLoadingReposts =>
      'Fel vid inläsning av återpublicerade videor';

  @override
  String get profileNoVideosTitle => 'Inga videor än';

  @override
  String get profileVideoSearchLabel => 'Sök videor';

  @override
  String get profileVideoSearchOwnTitle => 'Sök bland dina videor';

  @override
  String profileVideoSearchTitle(String name) {
    return 'Sök bland videor från $name';
  }

  @override
  String get profileVideoSearchSubtitle =>
      'Hitta vilken video som helst via titel, beskrivning eller hashtaggar.';

  @override
  String get profileNoVideosOwnSubtitle =>
      'Dela din första video för att se den här';

  @override
  String get profileNoVideosOtherSubtitle =>
      'Den här användaren har inte delat några videor än';

  @override
  String profileVideoThumbnailLabel(int number) {
    return 'Videominiatyr $number';
  }

  @override
  String get profileVideoPinnedValue => 'Fäst';

  @override
  String get profilePinSuccess => 'Fäst högst upp på din profil.';

  @override
  String get profileUnpinSuccess => 'Lossad. Tillbaka på sin vanliga plats.';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Du kan fästa upp till $count videor. Lossa en för att göra plats.',
      one: 'Du kan fästa $count video. Lossa den för att göra plats.',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      'Kunde inte nå nätverket. Kontrollera din anslutning och försök igen.';

  @override
  String get profilePinFailed => 'Videon kunde inte fästas. Försök igen.';

  @override
  String get profileUnpinFailed => 'Videon kunde inte lossas. Försök igen.';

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
  String get profileShowMore => 'Visa mer';

  @override
  String get profileShowLess => 'Visa mindre';

  @override
  String get dmMessageDisplayLimitReached =>
      'Resten av meddelandet visas inte.';

  @override
  String get profileCompleteYourProfile => 'Komplettera din profil';

  @override
  String get profileCompleteSubtitle =>
      'Lägg till namn, bio och bild för att komma igång';

  @override
  String get profilePleaseTryAgain => 'Försök igen';

  @override
  String get profileSecureYourAccount => 'Säkra ditt konto';

  @override
  String get profileSecureSubtitle =>
      'Lägg till e-post och lösenord för att återställa ditt konto på vilken enhet som helst';

  @override
  String get profileRetryButton => 'Försök igen';

  @override
  String get profileSessionExpired => 'Sessionen har löpt ut';

  @override
  String get profileSignInToRestore =>
      'Logga in igen för att återfå full åtkomst';

  @override
  String get profileSignInButton => 'Logga in';

  @override
  String get profileMaybeLaterLabel => 'Kanske senare';

  @override
  String get profileSecurePrimaryButton => 'Lägg till e-post och lösenord';

  @override
  String get profileCompletePrimaryButton => 'Uppdatera din profil';

  @override
  String get profileLoopsLabel => 'Loopar';

  @override
  String get profileLikesLabel => 'Gilla-markeringar';

  @override
  String get profileMyLibraryLabel => 'Mitt bibliotek';

  @override
  String get profileMessageLabel => 'Meddelande';

  @override
  String get profileShareLabel => 'Dela profil';

  @override
  String get profileDeletedAccountName => 'Raderat konto';

  @override
  String get inboxActionReportVanishedAccount => 'Rapportera det här kontot';

  @override
  String get inboxActionBlockVanishedAccount => 'Blockera det här kontot';

  @override
  String get inboxActionUnblockVanishedAccount => 'Avblockera det här kontot';

  @override
  String get inboxBlockedVanishedAccount => 'Det här kontot har blockerats';

  @override
  String get inboxUnblockedVanishedAccount => 'Det här kontot har avblockerats';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'Det här tar bort konversationen från din inkorg. Om personen skriver till dig igen startar en ny konversation.';

  @override
  String get inboxConversationDeletedAccountSubtitle =>
      'Det här kontot har raderats';

  @override
  String get profileUserFallback => 'användare';

  @override
  String get profileLinkCopied => 'Profillänk kopierad';

  @override
  String get profileSetupEditProfileTitle => 'Redigera profil';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'Konfigurera din profil innan du lägger till en NIP-05-adress.';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'Skapa profil';

  @override
  String get profileSetupBackLabel => 'Tillbaka';

  @override
  String get profileSetupAboutNostr => 'Om Nostr';

  @override
  String get profileSetupProfilePublished => 'Profilen publicerades!';

  @override
  String get profileSetupUnsavedChangesTitle => 'Spara ändringar?';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      'Spara dina ändringar innan du går, eller släng dem och fortsätt.';

  @override
  String get profileSetupUnsavedChangesSaveButton => 'Spara ändringar';

  @override
  String get profileSetupUnsavedChangesDiscardButton => 'Släng ändringar';

  @override
  String get profileSetupUnsavedChangesKeepButton => 'Fortsätt redigera';

  @override
  String get profileSetupCreateNewProfile => 'Skapa ny profil?';

  @override
  String get profileSetupNoExistingProfile =>
      'Vi hittade ingen befintlig profil på dina reler. Publicering skapar en ny profil. Fortsätta?';

  @override
  String get profileSetupPublishButton => 'Publicera';

  @override
  String get profileSetupUsernameTaken =>
      'Användarnamnet togs precis. Välj ett annat.';

  @override
  String get profileSetupClaimFailed =>
      'Kunde inte claima användarnamnet. Försök igen.';

  @override
  String get profileSetupPublishFailed =>
      'Kunde inte publicera profilen. Försök igen.';

  @override
  String get profileSetupNoRelaysConnected =>
      'Kunde inte nå nätverket. Kontrollera din anslutning och försök igen.';

  @override
  String get profileSetupDisplayNameLabel => 'Visningsnamn';

  @override
  String get profileSetupDisplayNameRequired => 'Ange ett visningsnamn';

  @override
  String get profileSetupBioLabel => 'Bio (valfritt)';

  @override
  String get profileSetupWebsiteLabel => 'Webbplats (valfritt)';

  @override
  String get profileSetupPublicKeyLabel => 'Publik nyckel (npub)';

  @override
  String get profileSetupUsernameLabel => 'Användarnamn (valfritt)';

  @override
  String get profileSetupUsernameHelper =>
      'Håll dig till a-z, siffror och bindestreck: det här blir din webbadress, dittnamn.divine.video. Mellanslag och symboler går bra i ”Visningsnamn”.';

  @override
  String get profileSetupSaveButton => 'Spara';

  @override
  String get profileSetupSavingButton => 'Sparar...';

  @override
  String get profileSetupImageUrlTitle => 'Lägg till bild-URL';

  @override
  String get profileSetupImageSelectionFailed =>
      'Bildval misslyckades. Klistra in en bild-URL nedan istället.';

  @override
  String get profileSetupImagesTypeGroup => 'bilder';

  @override
  String get cameraPickErrorPermissionDenied =>
      'Kameraåtkomst är av. Slå på den i Inställningar för att ta ett foto.';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'Kameraåtkomst är inte tillåten på den här enheten.';

  @override
  String get cameraPickErrorBusy =>
      'Väljaren är redan öppen. Stäng den och försök igen.';

  @override
  String get cameraPickErrorGeneric => 'Kunde inte öppna kameran. Försök igen.';

  @override
  String get profileSetupGotItButton => 'Jag fattar';

  @override
  String get profileSetupUploadFailedGeneric =>
      'Det gick inte att ladda upp bilden. Försök igen senare.';

  @override
  String get profileSetupUploadNetworkError =>
      'Nätverksfel: Kolla din internetanslutning och försök igen.';

  @override
  String get profileSetupUploadAuthError =>
      'Autentiseringsfel: Logga ut och in igen.';

  @override
  String get profileSetupUploadFileTooLarge =>
      'Filen är för stor: Välj en mindre bild (max 10 MB).';

  @override
  String get profileSetupUploadServerError =>
      'Det gick inte att ladda upp bilden. Våra servrar är tillfälligt otillgängliga. Försök igen om en liten stund.';

  @override
  String get profileSetupBannerClearButton => 'Rensa banner';

  @override
  String get profileSetupBannerChangeColor => 'Bannerfärg';

  @override
  String get profileSetupChangeBannerTitle => 'Byt banner';

  @override
  String get profileSetupBannerColorPickerTitle => 'Ändra bannerfärg';

  @override
  String get profileSetupBannerColorCustom => 'Anpassad';

  @override
  String get profileSetupBannerColorNone => 'Ingen färg';

  @override
  String get profileSetupBannerColorLime => 'Lime';

  @override
  String get profileSetupBannerColorYellow => 'Gul';

  @override
  String get profileSetupBannerColorViolet => 'Violett';

  @override
  String get profileSetupBannerColorPink => 'Rosa';

  @override
  String get profileSetupBannerColorOrange => 'Orange';

  @override
  String get profileSetupBannerColorPurple => 'Lila';

  @override
  String get profileSetupAvatarClearButton => 'Ta bort foto';

  @override
  String get profileSetupImageTakePhoto => 'Ta ett foto';

  @override
  String get profileSetupImageUploadFromCameraRoll =>
      'Ladda upp från kamerarullen';

  @override
  String get profileSetupImagePasteLink => 'Klistra in en bildlänk';

  @override
  String get profileSetupEditAvatarLabel => 'Redigera profilbild';

  @override
  String get profileSetupEditBannerLabel => 'Redigera banner';

  @override
  String get profileSetupUsernameChecking => 'Kollar tillgänglighet...';

  @override
  String get profileSetupUsernameAvailable => 'Användarnamnet är ledigt!';

  @override
  String get profileSetupUsernameTakenIndicator =>
      'Användarnamnet är redan taget';

  @override
  String get profileSetupUsernameReserved => 'Användarnamnet är reserverat';

  @override
  String get profileSetupContactSupport => 'Kontakta support';

  @override
  String get profileSetupCheckAgain => 'Kolla igen';

  @override
  String get profileSetupUsernameBurned =>
      'Det här användarnamnet är inte längre tillgängligt';

  @override
  String get profileSetupUsernameInvalidFormat =>
      'Endast a-z, siffror och bindestreck är tillåtna';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'Användarnamnet får inte börja eller sluta med ett bindestreck';

  @override
  String get profileSetupUsernameInvalidLength =>
      'Användarnamnet måste vara 3–63 tecken';

  @override
  String get profileSetupUsernameNetworkError =>
      'Kunde inte kolla tillgänglighet. Försök igen.';

  @override
  String get profileSetupUsernameInvalidFormatGeneric =>
      'Ogiltigt format på användarnamn';

  @override
  String get profileSetupUsernameCheckFailed =>
      'Kunde inte kolla tillgänglighet';

  @override
  String get profileSetupUsernameReservedTitle =>
      'Användarnamnet är reserverat';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return 'Namnet $username är reserverat. Berätta varför det borde vara ditt.';
  }

  @override
  String get profileSetupUsernameReservedHint =>
      't.ex. Det är mitt varumärkesnamn, artistnamn osv.';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      'Har du redan kontaktat supporten? Tryck på \"Kolla igen\" för att se om det har släppts till dig.';

  @override
  String get profileSetupSupportRequestSent =>
      'Supportförfrågan skickad! Vi hör av oss snart.';

  @override
  String get profileSetupCouldntOpenEmail =>
      'Kunde inte öppna e-post. Skicka till: names@divine.video';

  @override
  String get profileSetupSendRequest => 'Skicka förfrågan';

  @override
  String get profileSetupUseOwnNip05 => 'Använd din egen NIP-05-adress';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'Ett namn i stil med du@dindoman.se som pekar på ditt Nostr-konto. Ingen egen domän? Hoppa över det här: ditt användarnamn på divine.video gör redan jobbet.';

  @override
  String get profileSetupNip05AddressLabel => 'NIP-05-adress';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'Ogiltigt NIP-05-format (t.ex. namn@domän.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'Använd användarnamnsfältet ovan för divine.video';

  @override
  String get nostrSettingsNip05Address => 'NIP-05-adress';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'Använd ditt divine.video-användarnamn, eller peka ditt handtag mot en NIP-05-adress på en domän du kontrollerar.';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'Spara NIP-05';

  @override
  String get nostrSettingsNip05Saved => 'NIP-05 sparad';

  @override
  String get nostrSettingsNip05SaveFailed =>
      'Kunde inte spara NIP-05. Försök igen.';

  @override
  String get profileSetupNip05ConfirmTitle => 'Använda din egen NIP-05?';

  @override
  String get profileSetupNip05ConfirmBody =>
      'NIP-05 kopplar ett namn som du@dindomän.se till din Nostr-identitet. Du måste kontrollera domänen och lägga en verifieringsfil på rätt sökväg. Blir det fel hittar folk dig inte och ditt verifierade handtag försvinner. Fortsätt bara om du har satt upp det här.';

  @override
  String get profileSetupNip05ConfirmContinue => 'Fortsätt';

  @override
  String get profileSetupNip05ConfirmCancel => 'Avbryt';

  @override
  String get profileSetupProfilePicturePreview =>
      'Förhandsvisning av profilbild';

  @override
  String get nostrInfoIntroBuiltOn => 'Divine är byggt på Nostr,';

  @override
  String get nostrInfoIntroDescription =>
      ' ett censurresistent öppet protokoll som låter folk kommunicera online utan att förlita sig på ett enda företag eller en enda plattform. ';

  @override
  String get nostrInfoIntroIdentity =>
      'När du skapar ett Divine-konto får du en ny Nostr-identitet.';

  @override
  String get nostrInfoOwnership =>
      'Nostr låter dig äga ditt innehåll, din identitet och ditt sociala nätverk, vilket du kan använda i många appar. Resultatet är fler valmöjligheter, mindre inlåsning och ett sundare, mer motståndskraftigt socialt internet.';

  @override
  String get nostrInfoLingo => 'Nostr-jargong:';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      ' Din publika Nostr-adress. Den är säker att dela och låter andra hitta, följa eller meddela dig i Nostr-appar.';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      ' Din privata nyckel och ditt ägandebevis. Den ger full kontroll över din Nostr-identitet, så ';

  @override
  String get nostrInfoNsecWarning => 'håll den alltid hemlig!';

  @override
  String get nostrInfoUsernameLabel => 'Nostr-användarnamn (NIP-05-adress):';

  @override
  String get nostrInfoUsernameDescription =>
      ' Ett människoläsbart namn (som @namn.divine.video) som länkar till din npub. Det gör din Nostr-identitet lättare att känna igen och verifiera, ungefär som en e-postadress.';

  @override
  String get nostrInfoLearnMoreAt => 'Läs mer på ';

  @override
  String get nostrInfoGotIt => 'Uppfattat!';

  @override
  String get videoGridRefreshLabel => 'Söker efter fler videor';

  @override
  String get videoGridOptionsTitle => 'Videoalternativ';

  @override
  String get videoGridEditVideo => 'Redigera video';

  @override
  String get videoGridPinVideo => 'Fäst video';

  @override
  String get videoGridUnpinVideo => 'Lossa video';

  @override
  String get videoGridDeleteVideo => 'Ta bort video';

  @override
  String get videoGridDeletingContent => 'Tar bort innehåll...';

  @override
  String get exploreTabFeatured => 'Utvalda';

  @override
  String get exploreTabClassics => 'Klassiker';

  @override
  String get exploreTabLatest => 'Senaste';

  @override
  String get exploreTabNew => 'Nytt';

  @override
  String get exploreTabNewDiviners => 'Nya Diviners';

  @override
  String get exploreTabPopular => 'Populärt';

  @override
  String get exploreTabCategories => 'Kategorier';

  @override
  String get exploreTabForYou => 'För dig';

  @override
  String get exploreTabLists => 'Listor';

  @override
  String get exploreTabIntegratedApps => 'Integrerade appar';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return 'Sponsrat av $sponsor';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name, sponsrat';
  }

  @override
  String get featuredTabEmpty => 'Inget här än. Kika in igen snart.';

  @override
  String get featuredTabLoadFailed => 'Kunde inte läsa in den här samlingen.';

  @override
  String get featuredTabRetry => 'Försök igen';

  @override
  String get exploreNoVideosAvailable => 'Inga videor tillgängliga';

  @override
  String get exploreErrorLoadingLists =>
      'Fel vid inläsning av listor. Försök igen.';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nya videor',
      one: '1 ny video',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => 'Spela upp video';

  @override
  String get videoPlayerMute => 'Stäng av ljudet på videon';

  @override
  String get videoPlayerUnmute => 'Slå på ljudet för videon';

  @override
  String get videoPlayerTapHint =>
      'Tryck för att spela eller pausa. Dubbeltryck för att gilla.';

  @override
  String get videoSettingsMenuOpen => 'Öppna uppspelningsinställningar';

  @override
  String get videoSettingsMenuClose => 'Stäng uppspelningsinställningar';

  @override
  String get videoSettingsCaptionsEnable => 'Aktivera textning';

  @override
  String get videoSettingsCaptionsDisable => 'Avaktivera textning';

  @override
  String get videoSettingsAutoAdvanceOn => 'Automatisk fortsättning på';

  @override
  String get videoSettingsAutoAdvanceOff => 'Automatisk fortsättning av';

  @override
  String get videoSettingsCaptionsOn => 'Textning på';

  @override
  String get videoSettingsCaptionsOff => 'Textning av';

  @override
  String get videoSettingsReactionsOn => 'Reaktioner på';

  @override
  String get videoSettingsReactionsOff => 'Reaktioner av';

  @override
  String get videoSettingsReactionsEnable => 'Visa reaktioner';

  @override
  String get videoSettingsReactionsDisable => 'Dölj reaktioner';

  @override
  String get feedReactionDismiss => 'Dölj reaktion';

  @override
  String get feedReactionOpenComment => 'Öppna i kommentarer';

  @override
  String get contentWarningLabel => 'Innehållsvarning';

  @override
  String get contentWarningNudity => 'Nakenhet';

  @override
  String get contentWarningSexualContent => 'Sexuellt innehåll';

  @override
  String get contentWarningPornography => 'Pornografi';

  @override
  String get contentWarningGraphicMedia => 'Grafiskt material';

  @override
  String get contentWarningViolence => 'Våld';

  @override
  String get contentWarningSelfHarm => 'Självskada';

  @override
  String get contentWarningDrugUse => 'Drogbruk';

  @override
  String get contentWarningAlcohol => 'Alkohol';

  @override
  String get contentWarningTobacco => 'Tobak';

  @override
  String get contentWarningGambling => 'Spel om pengar';

  @override
  String get contentWarningProfanity => 'Grovt språk';

  @override
  String get contentWarningFlashingLights => 'Blinkande ljus';

  @override
  String get contentWarningAiGenerated => 'AI-genererat';

  @override
  String get contentWarningSpoiler => 'Spoiler';

  @override
  String get contentWarningSensitiveContent => 'Känsligt innehåll';

  @override
  String get contentWarningDescNudity =>
      'Innehåller nakenhet eller delvis nakenhet';

  @override
  String get contentWarningDescSexual => 'Innehåller sexuellt innehåll';

  @override
  String get contentWarningDescPorn =>
      'Innehåller explicit pornografiskt innehåll';

  @override
  String get contentWarningDescGraphicMedia =>
      'Innehåller grafiska eller störande bilder';

  @override
  String get contentWarningDescViolence => 'Innehåller våldsamt innehåll';

  @override
  String get contentWarningDescSelfHarm =>
      'Innehåller referenser till självskada';

  @override
  String get contentWarningDescDrugs => 'Innehåller drogrelaterat innehåll';

  @override
  String get contentWarningDescAlcohol =>
      'Innehåller alkoholrelaterat innehåll';

  @override
  String get contentWarningDescTobacco => 'Innehåller tobaksrelaterat innehåll';

  @override
  String get contentWarningDescGambling => 'Innehåller spelrelaterat innehåll';

  @override
  String get contentWarningDescProfanity => 'Innehåller grovt språk';

  @override
  String get contentWarningDescFlashingLights =>
      'Innehåller blinkande ljus (varning för ljuskänslighet)';

  @override
  String get contentWarningDescAiGenerated =>
      'Det här innehållet genererades av AI';

  @override
  String get contentWarningDescSpoiler => 'Innehåller spoilers';

  @override
  String get contentWarningDescContentWarning =>
      'Kreatören markerade detta som känsligt';

  @override
  String get contentWarningDescDefault =>
      'Kreatören flaggade det här innehållet';

  @override
  String get contentWarningDetailsTitle => 'Innehållsvarningar';

  @override
  String get contentWarningDetailsSubtitle =>
      'Kreatören applicerade dessa etiketter:';

  @override
  String get contentWarningManageFilters => 'Hantera innehållsfilter';

  @override
  String get contentWarningViewAnyway => 'Visa ändå';

  @override
  String get contentWarningReportContentTooltip => 'Rapportera innehåll';

  @override
  String get contentWarningBlockUserTooltip => 'Blockera användare';

  @override
  String get contentWarningBlockedTitle => 'Innehåll blockerat';

  @override
  String get contentWarningBlockedPolicy =>
      'Det här innehållet har blockerats på grund av riktlinjebrott.';

  @override
  String get contentWarningNoticeTitle => 'Innehållsvarning';

  @override
  String get contentWarningPotentiallyHarmfulTitle =>
      'Potentiellt skadligt innehåll';

  @override
  String get contentWarningView => 'Visa';

  @override
  String get contentWarningReportAction => 'Rapportera';

  @override
  String get contentWarningHideAllLikeThis => 'Dölj allt innehåll som det här';

  @override
  String get contentWarningNoFilterYet =>
      'Inget sparat filter för den här varningen än.';

  @override
  String get contentWarningHiddenConfirmation =>
      'Vi döljer inlägg som det här från och med nu.';

  @override
  String get communitySuggestTitle => 'Hjälp till att klassificera det här';

  @override
  String get communitySuggestSubtitle =>
      'Saknas en innehållsvarning? Ditt förslag är offentligt, signerat och kan inte återtas.';

  @override
  String get communitySuggestSubmit => 'Föreslå';

  @override
  String get communitySuggestSuccess => 'Tack. Ditt förslag har skickats.';

  @override
  String get communitySuggestFailure =>
      'Kunde inte skicka ditt förslag. Försök igen.';

  @override
  String get communitySuggestAlready => 'Du har föreslagit det här';

  @override
  String get videoErrorNotFound => 'Videon hittades inte';

  @override
  String get videoErrorPlayback => 'Fel vid videouppspelning';

  @override
  String get videoErrorAgeRestricted => 'Åldersbegränsat innehåll';

  @override
  String get videoErrorUnavailable => 'Videon är otillgänglig';

  @override
  String get videoErrorUnavailableBody =>
      'Den här videon är inte tillgänglig just nu.';

  @override
  String get videoErrorRetry => 'Försök igen';

  @override
  String get videoErrorContentRestricted => 'Innehåll begränsat';

  @override
  String get videoErrorContentRestrictedBody =>
      'Den här videon togs bort för att den bröt mot våra innehållsregler.';

  @override
  String get videoErrorVerifyAgeBody =>
      'Verifiera din ålder för att se den här videon.';

  @override
  String get videoErrorSkip => 'Hoppa över';

  @override
  String get videoErrorVerifyAgeButton => 'Verifiera ålder';

  @override
  String get videoErrorVerifyAgeFailed =>
      'Det gick inte att verifiera din ålder. Försök igen.';

  @override
  String get videoErrorPlaybackStartFailed =>
      'Det gick inte att starta den här videon. Försök igen.';

  @override
  String get videoErrorAdultContentLocked =>
      'Den här videon är endast tillgänglig för vuxna.';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      'Timeout vid verifiering. Kontrollera din anslutning eller försök igen om en stund.';

  @override
  String get videoErrorAdultContentHiddenTitle =>
      'Innehåll för vuxna är avstängt';

  @override
  String get videoErrorAdultContentHiddenBody =>
      'Slå på det i dina innehållsfilter för att se den här videon.';

  @override
  String get videoErrorAdultContentHiddenAction => 'Öppna innehållsfilter';

  @override
  String get videoDetailLoadError => 'Kunde inte läsa in videon';

  @override
  String get videoDetailLoadErrorBody =>
      'Något gick snett på vägen hit. Testa igen.';

  @override
  String get videoDetailNotFoundBody =>
      'Den kan vara borttagen, utom räckhåll eller dold av dina inställningar.';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'Dina lokala data har skadats';

  @override
  String get databaseCorruptionBody =>
      'Stäng Divine och öppna appen igen – vi fixar det automatiskt. Vi räddar så mycket vi kan av dina utkast och klipp, resten laddas om.';

  @override
  String get databaseCorruptionCloseButton => 'Stäng Divine';

  @override
  String get videoDetailContextTitle => 'Delad video';

  @override
  String get videoDetailCloseSemanticLabel => 'Stäng videospelaren';

  @override
  String get videoFollowButtonFollow => 'Följ';

  @override
  String get audioAttributionOriginalSound => 'Originalljud';

  @override
  String get audioAttributionUnavailableSound => 'Ljud otillgängligt';

  @override
  String videoCollaboratorWithOne(String name) {
    return 'med @$name';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return 'med @$name +$count';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count samarbetspartner',
      one: '1 samarbetspartner',
    );
    return '$_temp0. Tryck för att se profil.';
  }

  @override
  String get videoCollaboratorPendingDecoration => 'Väntar';

  @override
  String get videoCollaboratorPendingSemanticLabel => 'Väntande medskapare';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pending väntar)';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name. Tryck för att se profilen.';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag. Tryck för att se videor med den här hashtaggen.';
  }

  @override
  String get listAttributionFallback => 'Lista';

  @override
  String get shareVideoLabel => 'Dela video';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return 'Det gick inte att skicka till $recipientName';
  }

  @override
  String get shareFailedToSend => 'Kunde inte skicka video';

  @override
  String get shareAddedToBookmarks => 'Tillagd i bokmärken';

  @override
  String get shareRemovedFromBookmarks => 'Borttagen från bokmärken';

  @override
  String get shareFailedToAddBookmark => 'Kunde inte lägga till bokmärket';

  @override
  String get shareFailedToRemoveBookmark => 'Kunde inte ta bort från bokmärken';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      'Det gick inte att låsa upp dina privata bokmärken, så inget har ändrats. Försök igen om en stund.';

  @override
  String get shareActionFailed => 'Åtgärden misslyckades';

  @override
  String get shareWithTitle => 'Dela med';

  @override
  String get shareFindPeople => 'Hitta personer';

  @override
  String get shareFindPeopleMultiline => 'Hitta\npersoner';

  @override
  String get shareDeliveryFailed => 'Det gick inte att skicka ännu';

  @override
  String shareDeliveryHeld(String name) {
    return 'Skickas när $name går att nå';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => 'Skickat';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return '$name vald';
  }

  @override
  String shareRecipientSendTo(String name) {
    return 'Skicka till $name';
  }

  @override
  String get shareRecipientGestureHint =>
      'Tryck för att skicka. Håll ned för att lägga till ett meddelande.';

  @override
  String get shareMessageHint => 'Lägg till valfritt meddelande...';

  @override
  String get videoActionUnlike => 'Sluta gilla videon';

  @override
  String get videoActionLike => 'Gilla videon';

  @override
  String get videoActionAutoLabel => 'Auto';

  @override
  String get videoActionLikeLabel => 'Gilla';

  @override
  String get videoActionRepostLabel => 'Dela vidare';

  @override
  String get videoActionShareLabel => 'Dela';

  @override
  String get videoActionReportLabel => 'Anmäl';

  @override
  String get videoActionReport => 'Anmäl video';

  @override
  String get videoActionSave => 'Spara video';

  @override
  String get videoActionEdit => 'Redigera video';

  @override
  String get videoActionAboutLabel => 'Om';

  @override
  String get videoActionEnableAutoAdvance => 'Aktivera automatisk fortsättning';

  @override
  String get videoActionDisableAutoAdvance =>
      'Inaktivera automatisk fortsättning';

  @override
  String get videoActionRemoveRepost => 'Ta bort återpublicering';

  @override
  String get videoActionRepost => 'Återpublicera video';

  @override
  String get videoActionViewComments => 'Visa kommentarer';

  @override
  String get videoActionMoreOptions => 'Fler alternativ';

  @override
  String get videoEngagementLikersTitle => 'Gillat av';

  @override
  String get videoEngagementRepostersTitle => 'Repostat av';

  @override
  String get videoEngagementLikersEmpty => 'Inga gillningar än';

  @override
  String get videoEngagementRepostersEmpty => 'Inga reposts än';

  @override
  String get videoEngagementLoadFailed => 'Det gick inte att läsa in listan';

  @override
  String get videoEngagementListIncomplete => 'Det gick inte att läsa in alla';

  @override
  String get videoOverlayOpenMetadataFromTitle => 'Öppna videodetaljer';

  @override
  String get videoOverlayOpenMetadataFromDescription => 'Öppna videodetaljer';

  @override
  String get videoOverlayCommentBarHint => 'Lägg till kommentar...';

  @override
  String get videoOverlayCommentBarSemanticLabel => 'Lägg till en kommentar';

  @override
  String get videoOverlayCommentBarSendLabel => 'Skicka kommentar';

  @override
  String get videoOverlayCommentPostedSnackbar => 'Kommentar publicerad';

  @override
  String get videoOverlayCommentPostFailedSnackbar =>
      'Kunde inte publicera kommentaren';

  @override
  String videoFeedLoopCountLine(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'loopar',
      one: 'loop',
    );
    return '$compactCount $_temp0';
  }

  @override
  String get metadataBadgeNotDivine => 'Inte Divine';

  @override
  String get metadataBadgeHumanMade => 'Gjord av människa';

  @override
  String get metadataSoundsLabel => 'Ljud';

  @override
  String get metadataLinksLabel => 'Länkar';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'Länkklistermärke, öppnar $url';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'Spellisteklistermärke, öppnar $title';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'Utmaningsklistermärke, öppnar $title';
  }

  @override
  String get videoStickerMentionSemanticLabel =>
      'Omnämnandeklistermärke, öppnar profilen';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'Hashtagklistermärke, öppnar #$hashtag';
  }

  @override
  String get videoStickerSoundSemanticLabel =>
      'Ljudklistermärke, öppnar ljudet';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return 'Platsklistermärke, öppnar $place i en karta';
  }

  @override
  String get videoStickerCountdownSemanticLabel =>
      'Nedräkningsklistermärke, ställer in en påminnelse';

  @override
  String get videoStickerReplySemanticLabel =>
      'Svarsklistermärke, öppnar det som videon svarar på';

  @override
  String get videoStickerCrewSemanticLabel =>
      'Crewklistermärke, visar vilka som är med i videon';

  @override
  String get videoStickerCrewSheetTitle => 'Med i videon';

  @override
  String get videoStickerCrewSheetEmpty => 'Ingen att visa här.';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dagar',
      one: '$count dag',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet =>
      'Påminnelse inställd. Vi hör av oss när det är dags.';

  @override
  String get videoStickerCountdownReminderRemoved => 'Påminnelsen togs bort.';

  @override
  String get videoStickerCountdownOver => 'Den här nedräkningen är slut.';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'Slå på aviseringar för Divine för att få påminnelsen.';

  @override
  String get videoStickerCountdownReminderBody =>
      'Nu är det dags! Nedräkningen du sparade har precis tagit slut.';

  @override
  String get videoStickerRsvpButton => 'Jag är med';

  @override
  String get videoStickerRsvpGoingButton => 'Du är med';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count är med',
      one: '$count är med',
      zero: 'Ingen än',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count är med';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return 'Jag är med: $title';
  }

  @override
  String get videoStickerRsvpSignIn => 'Logga in för att säga att du är med.';

  @override
  String get videoStickerRsvpUnavailable =>
      'Att gå med i evenemang är inte tillgängligt för ditt konto.';

  @override
  String get videoStickerRsvpFailed => 'Det gick inte fram. Försök igen.';

  @override
  String get videoStickerRsvpJoined =>
      'Du är med! Vi påminner dig när det börjar.';

  @override
  String get videoStickerRsvpReminderBody =>
      'Nu börjar det. Du sa att du är med.';

  @override
  String get videoStickerQuizRightAnswer => 'Rätt svar';

  @override
  String get videoStickerQuizWrongAnswer => 'Fel svar';

  @override
  String get videoStickerPollSignInToVote => 'Logga in för att rösta.';

  @override
  String get videoStickerPollNotReady =>
      'Ansluter fortfarande. Försök igen om en stund.';

  @override
  String get videoStickerPollVoteFailed =>
      'Din röst gick inte fram. Försök igen.';

  @override
  String get videoStickerPollVotesArePublic =>
      'Röster är offentliga. Alla kan se vad du valde.';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count röster',
      one: '1 röst',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => 'Tryck för att svara';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return 'Svara: $question';
  }

  @override
  String get videoStickerAddYoursButton => 'Din tur';

  @override
  String get videoStickerAddYoursWatchSeries => 'Se serien';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'Se serien: $prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return 'Avsn. $episode av $total';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return 'Serie $seriesName, avsnitt $episode av $total';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return 'Avsn. $episode';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return 'Avsnitt $episode';
  }

  @override
  String get seriesStripLabel => 'Avsnitt';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return 'Avsnitt $episode, sett';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return 'Avsnitt $episode, spelas';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return 'Avsnitt $episode, inte sett än';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return 'Avsnitt $episode, nytt';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return 'Avsnitt $episode, inte tillgängligt';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted avsnitt',
      one: '$formatted avsnitt',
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
  String get seriesSheetSeriesPage => 'Seriesida';

  @override
  String get seriesSheetPlaying => 'Spelas';

  @override
  String get seriesSheetNew => 'Nytt';

  @override
  String get seriesStripShowAllEpisodes => 'Visa alla avsnitt';

  @override
  String seriesStartNudgeMessage(String episode) {
    return 'Hoppar du in i avsnitt $episode?';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return 'Börja från avsnitt $first';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return 'Få en avisering när avsnitt $episode kommer';
  }

  @override
  String get seriesNotifyBellSubscribed =>
      'Vi säger till när nya avsnitt kommer.';

  @override
  String get seriesShelfTitle => 'Serier';

  @override
  String get seriesShelfSeeAll => 'Visa alla';

  @override
  String seriesShelfProgress(String episode, String total) {
    return 'Till avsnitt $episode av $total';
  }

  @override
  String get seriesShelfEmpty => 'Inga serier än';

  @override
  String get exploreTabSeries => 'Serier';

  @override
  String get seriesDiscoveryEmptyTitle => 'Inga serier än';

  @override
  String get seriesDiscoveryEmptyBody =>
      'När kreatörer börjar lägga upp avsnitt dyker deras serier upp här.';

  @override
  String get seriesDiscoveryErrorTitle => 'Det gick inte att läsa in serier';

  @override
  String get seriesDiscoveryErrorBody => 'Kolla anslutningen och försök igen.';

  @override
  String get seriesDiscoveryRetry => 'Försök igen';

  @override
  String get seriesDiscoveryLoadingLabel => 'Läser in serier';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return 'Avsnitt $episode, näst på tur';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status: $title';
  }

  @override
  String get videoSeriesNotCreated =>
      'Det gick inte att skapa din serie. Kolla anslutningen och försök igen.';

  @override
  String get videoSeriesPartTooShort =>
      'Se till att varje avsnitt är minst en halv sekund långt innan du publicerar.';

  @override
  String get videoSeriesScheduled =>
      'En 60s-serie publiceras direkt, så den kan inte ha en publiceringstid. Ställ in publiceringstiden på ”Nu”.';

  @override
  String get videoMetadataSeriesLabel => 'Serie';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'Välj en serie';

  @override
  String get videoMetadataSeriesNone => 'Ingen';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · publiceras som avsn. $episode';
  }

  @override
  String get videoMetadataSeriesUnnamed => 'Namnlös serie';

  @override
  String get videoSeriesPickerTitle => 'Lägg till i serie';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count avsnitt',
      one: '$count avsnitt',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'den här videon blir avsn. $episode';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return 'skulle bli avsn. $episode';
  }

  @override
  String get videoSeriesPickerNoSeries => 'Ingen serie';

  @override
  String get seriesAddEpisodesAction => 'Lägg till avsnitt';

  @override
  String get seriesAddEpisodesHint =>
      'Tryck på videorna i den ordning du vill att de ska spelas.';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lägg till $count avsnitt',
      one: 'Lägg till $count avsnitt',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count avsnitt tillagda',
      one: '$count avsnitt tillagt',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Det gick inte att lägga till $count videor. Försök igen.',
      one: 'Det gick inte att lägga till $count video. Försök igen.',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => 'Inga andra videor att lägga till';

  @override
  String get seriesCreateNext => 'Nästa';

  @override
  String get seriesCreateSkip => 'Hoppa över';

  @override
  String get seriesCreateEmptyTitle => 'Lägga till avsnitt senare?';

  @override
  String get seriesCreateEmptyBody =>
      'Tomma serier visas inte under Upptäck eller på din offentliga profil. Alla som har länken kan öppna dem.';

  @override
  String get seriesManageEpisodesTitle => 'Hantera avsnitt';

  @override
  String get seriesManageEpisodesEmpty => 'Inga avsnitt kvar';

  @override
  String get seriesManageEpisodesSuccess => 'Avsnitten uppdaterade';

  @override
  String get seriesManageEpisodesFailure =>
      'Det gick inte att spara dina ändringar. Försök igen.';

  @override
  String seriesEpisodePosted(String date) {
    return 'Publicerat den $date';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return 'Ta bort avsnitt $episode';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return 'Ta bort avsnitt $episode?';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody =>
      'Det lämnar serien när du sparar. Själva videon raderas inte.';

  @override
  String get seriesRemoveEpisodeConfirmButton => 'Ta bort';

  @override
  String get seriesMoveEpisodesTitle => 'Flytta till den här serien?';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videor är avsnitt i en annan serie. De tas bort därifrån.',
      one:
          '$count video är ett avsnitt i en annan serie. Den tas bort därifrån.',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => 'Flytta';

  @override
  String get videoSeriesNewSeries => 'Ny serie';

  @override
  String get videoSeriesNameLabel => 'Seriens namn';

  @override
  String get videoSeriesEpisodeTagsLabel => 'Avsnittstaggar';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      'Nya avsnitt börjar med de här taggarna. Du kan fortfarande ändra dem i varje inlägg.';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count är med',
      one: '$count är med',
      zero: 'Bli först',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count är med';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel => 'Se vilka som är med';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'Din tur: $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count svar',
      one: '$count svar',
      zero: 'Inga svar än',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '$count svar';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Titta på $count videosvar',
      one: 'Titta på $count videosvar',
      zero: 'Videosvar, inga än',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return 'Titta på $count videosvar';
  }

  @override
  String get videoStickerQuestionSignIn => 'Logga in för att svara.';

  @override
  String get videoStickerQuestionUnavailable =>
      'Att svara på frågor är inte tillgängligt för ditt konto.';

  @override
  String get videoStickerQuestionAnswerTitle => 'Svara';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'Ditt svar';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return 'Bara $name ser ditt svar. Det kan delas i en video, utan ditt namn.';
  }

  @override
  String get videoStickerQuestionAnswerSend => 'Skicka';

  @override
  String get videoStickerQuestionAnswerSent => 'Svar skickat.';

  @override
  String get videoStickerQuestionAnswerTooLong =>
      'Svaret är för långt för att skickas.';

  @override
  String get videoStickerQuestionAnswerFailed =>
      'Ditt svar gick inte fram. Försök igen.';

  @override
  String get videoStickerAddYoursSignIn => 'Logga in för att vara med.';

  @override
  String get videoStickerRepliesManageTitle => 'Videosvar';

  @override
  String get videoStickerRepliesEmpty => 'Inga videosvar än.';

  @override
  String get videoStickerRepliesLoadFailed =>
      'Det gick inte att läsa in svaren.';

  @override
  String get videoStickerRepliesRetry => 'Försök igen';

  @override
  String get videoStickerRepliesPin => 'Fäst';

  @override
  String get videoStickerRepliesUnpin => 'Lossa';

  @override
  String get videoStickerRepliesHide => 'Dölj';

  @override
  String get videoStickerRepliesShow => 'Visa';

  @override
  String get videoStickerRepliesPinned => 'Fäst';

  @override
  String get videoStickerRepliesHidden => 'Dold';

  @override
  String get videoStickerRepliesSaveFailed =>
      'Det gick inte att spara. Försök igen.';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return 'Titta på svaret från $name';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'Länken öppnas utanför Divine. Kolla adressen innan du fortsätter.';

  @override
  String get metadataOriginalSound => 'Originalljud';

  @override
  String get metadataVerificationLabel => 'Verifiering';

  @override
  String get metadataDeviceAttestation => 'Enhetsattestering';

  @override
  String get metadataPgpSignature => 'PGP-signatur';

  @override
  String get metadataC2paCredentials => 'C2PA Content Credentials';

  @override
  String get metadataProofManifest => 'Bevismanifest';

  @override
  String get metadataVerificationInfoTooltip =>
      'Vad betyder de här kontrollerna?';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle => 'Vad kontrollerna betyder';

  @override
  String get metadataVerificationInfoIntro =>
      'En bock visar att den delen av beviset klarade kontrollen.';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'En giltig enhetsattestering kan visa att den riktiga Divine-appen hanterade filen. Det visar inte hur materialet filmades.';

  @override
  String get metadataVerificationInfoPgpSignature =>
      'En giltig PGP-signatur hjälper till att fastställa att den färdiga videon är oförändrad sedan den signerades.';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      'Ett ursprungsintyg enligt branschstandard som följer med i filen – så att även andra appar än Divine kan kontrollera det.';

  @override
  String get metadataVerificationInfoProofManifest =>
      'ProofMode-posten som publicerades med videon: filens fingeravtryck och bevisen som hör till.';

  @override
  String get metadataVerificationInfoFootnote =>
      'Om en bock saknas kunde vi inte bekräfta den delen. Det betyder inte att videon är falsk.';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return 'Läs mer på $url';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check: kontrollen godkänd';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check: kunde inte bekräftas';
  }

  @override
  String get metadataCreatorLabel => 'Kreatör';

  @override
  String get metadataCollaboratorsLabel => 'Samarbetspartner';

  @override
  String get metadataInspiredByLabel => 'Inspirerad av';

  @override
  String get metadataRepostedByLabel => 'Återpublicerad av';

  @override
  String get metadataInListsLabel => 'I listor';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count till',
      one: '+$count till',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'Visa alla';

  @override
  String get videoListsTitle => 'Listor med den här videon';

  @override
  String get videoListsEmpty => 'Inga offentliga listor hittades';

  @override
  String get videoListsIncomplete => 'Visar de senast uppdaterade listorna.';

  @override
  String metadataMoreReposters(int count) {
    return '+$count till';
  }

  @override
  String metadataLoopsLabel(int count) {
    return 'Loopar';
  }

  @override
  String get metadataLikesLabel => 'Gillamarkeringar';

  @override
  String get metadataCommentsLabel => 'Kommentarer';

  @override
  String get metadataRepostsLabel => 'Återpubliceringar';

  @override
  String get metadataVineStatsLabel => 'På Vine';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops loopar · $likes gillamarkeringar · $comments kommentarer · $reposts återpubliceringar';
  }

  @override
  String get metadataDivineStatsLabel => 'På Divine';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views visningar · $likes gillamarkeringar · $comments kommentarer · $reposts återpubliceringar';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes gillamarkeringar · $comments kommentarer · $reposts återpubliceringar';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return 'Publicerat den $date';
  }

  @override
  String get devOptionsTitle => 'Utvecklaralternativ';

  @override
  String get devOptionsDisableDeveloperMode => 'Inaktivera utvecklarläge';

  @override
  String get devOptionsDisableDeveloperModeSubtitle =>
      'Dölj utvecklaralternativ från inställningarna';

  @override
  String get devOptionsDisableDeveloperModeToast => 'Utvecklarläge inaktiverat';

  @override
  String get devOptionsShorebirdTitle => 'Shorebird-korrigeringar';

  @override
  String get devOptionsShorebirdPatchLabel => 'Aktiv korrigering';

  @override
  String get devOptionsShorebirdNoPatch => 'Ingen korrigering installerad';

  @override
  String get devOptionsShorebirdUnavailable =>
      'Inte tillgängligt i den här versionen';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'Korrigeringar fungerar bara i en version skapad med shorebird release.';

  @override
  String get devOptionsShorebirdLoading => 'Läser korrigeringsstatus…';

  @override
  String get devOptionsShorebirdNotChecked =>
      'Testspåret har inte kontrollerats än.';

  @override
  String get devOptionsShorebirdCheck => 'Kontrollera testspåret';

  @override
  String get devOptionsShorebirdApply => 'Tillämpa testkorrigering';

  @override
  String get devOptionsShorebirdUseStable =>
      'Återgå till stabila uppdateringar';

  @override
  String get devOptionsShorebirdChecking => 'Kontrollerar testspåret…';

  @override
  String get devOptionsShorebirdUpdateAvailable =>
      'En testkorrigering är redo att tillämpas.';

  @override
  String get devOptionsShorebirdUpToDate =>
      'Ingen testkorrigering för den här versionen.';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'Hämtad. Starta om appen för att läsa in den.';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'En återställning är redo. Starta om för att återgå till basversionen.';

  @override
  String get devOptionsShorebirdApplying => 'Hämtar och installerar…';

  @override
  String get devOptionsShorebirdApplied =>
      'Installerad. Starta om appen för att läsa in den.';

  @override
  String get devOptionsShorebirdUnchanged =>
      'Inget installerades. Kontrollera testspåret och försök igen.';

  @override
  String get devOptionsShorebirdSelectingStableTrack =>
      'Väljer den stabila kanalen…';

  @override
  String get devOptionsShorebirdStableRestored =>
      'Den stabila kanalen har valts. Starta om appen för att söka efter en stabil patch.';

  @override
  String get devOptionsShorebirdFailure =>
      'Det fungerade inte. Kontrollera loggarna för mer information.';

  @override
  String get devOptionsPageLoadTimes => 'Sidladdningstider';

  @override
  String get devOptionsNoPageLoads =>
      'Inga sidladdningar registrerade än.\nNavigera i appen för att se tidsdata.';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return 'Synlig: $visibleMs ms  |  Data: $dataMs ms';
  }

  @override
  String get devOptionsSlowestScreens => 'Långsammaste skärmarna';

  @override
  String get devOptionsVideoPlaybackFormat => 'Videouppspelningsformat';

  @override
  String get devOptionsSwitchEnvironmentTitle => 'Byta miljö?';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return 'Byta till $envName?\n\nDetta rensar cachad videodata och åternsluter till den nya relen.';
  }

  @override
  String get devOptionsCancel => 'Avbryt';

  @override
  String get devOptionsSwitch => 'Byt';

  @override
  String devOptionsSwitchedTo(String envName) {
    return 'Bytte till $envName';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return 'Bytte till $formatName — cache rensad';
  }

  @override
  String get featureFlagTitle => 'Funktionsflaggor';

  @override
  String get featureFlagResetAllTooltip =>
      'Återställ alla flaggor till standard';

  @override
  String get featureFlagError => 'Fel';

  @override
  String get relaySettingsTitle => 'Reler';

  @override
  String get relaySettingsInfoTitle =>
      'Divine är ett öppet system – du styr dina anslutningar';

  @override
  String get relaySettingsInfoDescription =>
      'De här relerna distribuerar ditt innehåll över det decentraliserade Nostr-nätverket. Du kan lägga till eller ta bort reler som du vill.';

  @override
  String get relaySettingsLearnMoreNostr => 'Läs mer om Nostr →';

  @override
  String get relaySettingsFindPublicRelays =>
      'Hitta publika reler på nostr.co.uk →';

  @override
  String get relaySettingsAppNotFunctional => 'Appen fungerar inte';

  @override
  String get relaySettingsRequiresRelay =>
      'Divine kräver minst en rel för att ladda videor, publicera innehåll och synka data.';

  @override
  String get relaySettingsRestoreDefaultRelay => 'Återställ standardrel';

  @override
  String get relaySettingsAddCustomRelay => 'Lägg till egen rel';

  @override
  String get relaySettingsAddRelay => 'Lägg till rel';

  @override
  String get relaySettingsRetry => 'Försök igen';

  @override
  String get relaySettingsNoStats => 'Ingen statistik tillgänglig än';

  @override
  String get relaySettingsConnection => 'Anslutning';

  @override
  String get relaySettingsConnected => 'Ansluten';

  @override
  String get relaySettingsDisconnected => 'Frånkopplad';

  @override
  String get relaySettingsSessionDuration => 'Sessionslängd';

  @override
  String get relaySettingsLastConnected => 'Senast ansluten';

  @override
  String get relaySettingsDisconnectedLabel => 'Frånkopplad';

  @override
  String get relaySettingsReason => 'Anledning';

  @override
  String get relaySettingsActiveSubscriptions => 'Aktiva prenumerationer';

  @override
  String get relaySettingsTotalSubscriptions => 'Totala prenumerationer';

  @override
  String get relaySettingsEventsReceived => 'Mottagna händelser';

  @override
  String get relaySettingsEventsSent => 'Skickade händelser';

  @override
  String get relaySettingsRequestsThisSession =>
      'Förfrågningar i den här sessionen';

  @override
  String get relaySettingsFailedRequests => 'Misslyckade förfrågningar';

  @override
  String get relaySettingsLoadingRelayInfo => 'Läser in relinfo...';

  @override
  String get relaySettingsAboutRelay => 'Om relen';

  @override
  String get relaySettingsSupportedNips => 'NIP:er som stöds';

  @override
  String get relaySettingsSoftware => 'Mjukvara';

  @override
  String get relaySettingsViewWebsite => 'Visa webbplats';

  @override
  String get relaySettingsRemoveRelayTitle => 'Ta bort rel?';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return 'Är du säker på att du vill ta bort den här relen?\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle => 'Ta bort Divines rel?';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'Att ta bort Divines rel försämrar upplevelsen i appen. Videor, publicering och synk kan bli mindre pålitliga. Gör bara det här om du är en van Nostr-användare.\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'Ta bort rel';

  @override
  String get relaySettingsCancel => 'Avbryt';

  @override
  String get relaySettingsRemove => 'Ta bort';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'Rel borttagen: $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay => 'Kunde inte ta bort relen';

  @override
  String get relaySettingsForcingReconnection => 'Tvingar återanslutning...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    return 'Ansluten till $count rel(er)!';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      'Kunde inte ansluta till reler. Kolla din nätverksanslutning.';

  @override
  String get relaySettingsStillConnecting =>
      'Ansluter fortfarande till reler. Vänta en liten stund.';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'Sparat på den här enheten. Vi synkar det till ditt konto när publicering fungerar igen.';

  @override
  String get relaySettingsAddRelayTitle => 'Lägg till rel';

  @override
  String get relaySettingsAddRelayPrompt =>
      'Ange WebSocket-URL:en för relen du vill lägga till:';

  @override
  String get relaySettingsBrowsePublicRelays =>
      'Bläddra bland publika reler på nostr.co.uk';

  @override
  String get relaySettingsAdd => 'Lägg till';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'Rel tillagd: $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'Kunde inte lägga till relen. Kolla URL:en och försök igen.';

  @override
  String get relaySettingsInvalidUrl =>
      'Rel-URL måste börja med wss:// eller ws://';

  @override
  String get relaySettingsInsecureUrl =>
      'Rel-URL måste använda wss:// (ws:// tillåts endast för localhost)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return 'Återställde standardrel: $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      'Kunde inte återställa standardrelen. Kolla din nätverksanslutning.';

  @override
  String get relaySettingsCouldNotOpenBrowser => 'Kunde inte öppna webbläsaren';

  @override
  String get relaySettingsFailedToOpenLink => 'Kunde inte öppna länken';

  @override
  String get relaySettingsExternalRelay => 'Extern rel';

  @override
  String get relaySettingsNotConnected => 'Inte ansluten';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return 'Frånkopplad för $duration sedan';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    return '$count prenumerationer';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '$count händelser';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return 'för $duration sedan';
  }

  @override
  String get nostrSettingsIntro =>
      'Divine använder Nostr-protokollet för decentraliserad publicering. Ditt innehåll lever på reler du väljer, och dina nycklar är din identitet.';

  @override
  String get nostrSettingsSectionNetwork => 'Nätverk';

  @override
  String get nostrSettingsSectionAccount => 'Konto';

  @override
  String get nostrSettingsSectionDangerZone => 'Riskzon';

  @override
  String get nostrSettingsRelays => 'Reler';

  @override
  String get nostrSettingsRelaysSubtitle => 'Hantera Nostr-relanslutningar';

  @override
  String get nostrSettingsRelayDiagnostics => 'Reldiagnostik';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle =>
      'Felsök relanslutningar och nätverksproblem';

  @override
  String get nostrSettingsMediaServers => 'Mediaservrar';

  @override
  String get nostrSettingsMediaServersSubtitle =>
      'Konfigurera Blossom-uppladdningsservrar';

  @override
  String get settingsDeveloperOptions => 'Utvecklaralternativ';

  @override
  String get settingsDeveloperOptionsSubtitle =>
      'Miljöväxlare och felsökningsinställningar';

  @override
  String get nostrSettingsKeyManagement => 'Nyckelhantering';

  @override
  String get nostrSettingsKeyManagementSubtitle =>
      'Exportera, säkerhetskopiera och återställ dina Nostr-nycklar';

  @override
  String get nostrSettingsClientAttribution => 'Klientattribuering';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      'Lägg till en Divine-klienttagg på events du publicerar så att andra Nostr-appar kan attribuera dem korrekt. Utan den väger dina rapporter mindre när våra moderatorer granskar dem. Listor du sparar utan den visas inte i Upptäck.';

  @override
  String get nostrSettingsMoveAccount => 'Flytta ditt konto';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'Ladda ner ditt arkiv och flytta dina inlägg och videor till en annan relay eller medieserver.';

  @override
  String get nostrSettingsRemoveKeys => 'Ta bort nycklar från enheten';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'Radera din privata nyckel från endast den här enheten. Ditt innehåll stannar på relerna, men du behöver din nsec-säkerhetskopia för att komma åt kontot igen.';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'Kunde inte ta bort det här kontot från enheten. Försök igen.';

  @override
  String get nostrSettingsDeleteAccount => 'Radera konto och data';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'Skickar raderingsförfrågningar för ditt innehåll och loggar ut dig på den här enheten. Reläer, klienter, sökindex och andra inloggade enheter kan behålla kopior.';

  @override
  String get relayDiagnosticTitle => 'Reldiagnostik';

  @override
  String get relayDiagnosticRefreshTooltip => 'Uppdatera diagnostik';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return 'Senaste uppdatering: $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'Relstatus';

  @override
  String get relayDiagnosticInitialized => 'Initierad';

  @override
  String get relayDiagnosticReady => 'Redo';

  @override
  String get relayDiagnosticNotInitialized => 'Inte initierad';

  @override
  String get relayDiagnosticDatabaseEvents => 'Databashändelser';

  @override
  String get relayDiagnosticActiveSubscriptions => 'Aktiva prenumerationer';

  @override
  String get relayDiagnosticExternalRelays => 'Externa reler';

  @override
  String get relayDiagnosticConfigured => 'Konfigurerad';

  @override
  String relayDiagnosticRelayCount(int count) {
    return '$count rel(er)';
  }

  @override
  String get relayDiagnosticConnectedLabel => 'Ansluten';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => 'Videohändelser';

  @override
  String get relayDiagnosticHomeFeed => 'Hemflöde';

  @override
  String relayDiagnosticVideosCount(int count) {
    return '$count videor';
  }

  @override
  String get relayDiagnosticDiscovery => 'Upptäck';

  @override
  String get relayDiagnosticLoading => 'Laddar';

  @override
  String get relayDiagnosticYes => 'Ja';

  @override
  String get relayDiagnosticNo => 'Nej';

  @override
  String get relayDiagnosticTestDirectQuery => 'Testa direktförfrågan';

  @override
  String get relayDiagnosticNetworkConnectivity => 'Nätverksanslutning';

  @override
  String get relayDiagnosticRunNetworkTest => 'Kör nätverkstest';

  @override
  String get relayDiagnosticBlossomServer => 'Blossom-server';

  @override
  String get relayDiagnosticTestAllEndpoints => 'Testa alla ändpunkter';

  @override
  String get relayDiagnosticStatus => 'Status';

  @override
  String get relayDiagnosticUrl => 'URL';

  @override
  String get relayDiagnosticError => 'Fel';

  @override
  String get relayDiagnosticFunnelCakeApi => 'FunnelCake-API';

  @override
  String get relayDiagnosticBaseUrl => 'Bas-URL';

  @override
  String get relayDiagnosticSummary => 'Sammanfattning';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount OK (snitt $avgMs ms)';
  }

  @override
  String get relayDiagnosticRetestAll => 'Testa allt igen';

  @override
  String get relayDiagnosticRetrying => 'Försöker igen...';

  @override
  String get relayDiagnosticRetryConnection => 'Försök ansluta igen';

  @override
  String get relayDiagnosticTroubleshooting => 'Felsökning';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• Grön status = Ansluten och fungerar\n• Röd status = Anslutningen misslyckades\n• Om nätverkstestet misslyckas, kolla internetanslutningen\n• Om reler är konfigurerade men inte anslutna, tryck på \"Försök ansluta igen\"\n• Ta en skärmdump av den här skärmen för felsökning';

  @override
  String get relayDiagnosticAllEndpointsHealthy =>
      'Alla REST-ändpunkter är friska!';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      'Vissa REST-ändpunkter misslyckades – se detaljer ovan';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    return 'Hittade $count videohändelser i databasen';
  }

  @override
  String get relayDiagnosticQueryFailed =>
      'Förfrågan misslyckades. Försök igen.';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    return 'Ansluten till $count rel(er)!';
  }

  @override
  String get relayDiagnosticFailedToConnect =>
      'Kunde inte ansluta till några reler';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      'Förnyat anslutningsförsök misslyckades. Försök igen.';

  @override
  String get relayDiagnosticConnectedAuthenticated =>
      'Ansluten och autentiserad';

  @override
  String get relayDiagnosticConnectedOnly => 'Ansluten';

  @override
  String get relayDiagnosticNotConnected => 'Inte ansluten';

  @override
  String get relayDiagnosticNoRelaysConfigured => 'Inga reler konfigurerade';

  @override
  String get relayDiagnosticFailed => 'Misslyckades';

  @override
  String get notificationSettingsTitle => 'Aviseringar';

  @override
  String get notificationSettingsResetTooltip => 'Återställ till standard';

  @override
  String get notificationSettingsDelivery => 'Leverans';

  @override
  String get notificationSettingsDeliveryInstant => 'Direkt';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      'Varje avisering, i samma stund som något händer';

  @override
  String get notificationSettingsDeliverySummarized => 'Sammanfattat';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      'Färre pling: vi samlar gillamarkeringar och återpubliceringar och håller tyst på natten';

  @override
  String get notificationSettingsTypes => 'Aviseringstyper';

  @override
  String get notificationSettingsLikes => 'Gillamarkeringar';

  @override
  String get notificationSettingsLikesSubtitle =>
      'När någon gillar dina videor';

  @override
  String get notificationSettingsComments => 'Kommentarer';

  @override
  String get notificationSettingsCommentsSubtitle =>
      'När någon kommenterar dina videor';

  @override
  String get notificationSettingsFollows => 'Följare';

  @override
  String get notificationSettingsFollowsSubtitle => 'När någon följer dig';

  @override
  String get notificationSettingsMentions => 'Omnämnanden';

  @override
  String get notificationSettingsMentionsSubtitle => 'När du omnämns';

  @override
  String get notificationSettingsReposts => 'Återpubliceringar';

  @override
  String get notificationSettingsRepostsSubtitle =>
      'När någon återpublicerar dina videor';

  @override
  String get notificationSettingsNewPosts => 'Nya vines';

  @override
  String get notificationSettingsNewPostsSubtitle =>
      'När någon du bevakar publicerar';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle =>
      'Visa aktivitet för nya inlägg på låsskärmen';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      'Visningar, gillamarkeringar och kommentarer under ditt inläggs första timme';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'Live Activities är avstängda för Divine i iPhone-inställningarna';

  @override
  String get notificationSettingsActions => 'Åtgärder';

  @override
  String get notificationSettingsMarkAllAsRead => 'Markera alla som lästa';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle =>
      'Markera alla aviseringar som lästa';

  @override
  String get notificationSettingsAllMarkedAsRead =>
      'Alla aviseringar markerade som lästa';

  @override
  String get notificationSettingsMarkAllAsReadFailed =>
      'Kunde inte markera alla som lästa';

  @override
  String get notificationSettingsResetToDefaults =>
      'Inställningar återställda till standard';

  @override
  String get notificationSettingsAbout => 'Om aviseringar';

  @override
  String get notificationSettingsAboutDescription =>
      'Aviseringar drivs av Nostr-protokollet. Realtidsuppdateringar beror på din anslutning till Nostr-reler. Vissa aviseringar kan vara fördröjda.';

  @override
  String get safetySettingsShowDivineHostedOnly =>
      'Visa endast Divine-hostade videor';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      'Dölj videor som serveras från andra mediavärdar';

  @override
  String get safetySettingsModeration => 'Moderering';

  @override
  String get safetySettingsBlockedUsers => 'Blockerade användare';

  @override
  String get safetySettingsAgeVerification => 'Åldersverifiering';

  @override
  String get safetySettingsAgeConfirmation =>
      'Jag bekräftar att jag är 18 år eller äldre';

  @override
  String get safetySettingsAgeRequired => 'Krävs för att se vuxeninnehåll';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'Låser upp filtren för alkohol, tobak, droger, svordomar och spel om pengar. Inställningar för NSFW-innehåll hanteras på divine.video.';

  @override
  String get safetySettingsAgeLockedForMinor => 'Låst för ditt konto';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'Ditt konto är inte bekräftat än, så den här inställningen är pausad.';

  @override
  String get safetySettingsAgeCheckTryAgain => 'Försök igen';

  @override
  String get safetySettingsAgeCheckInProgress => 'Kontrollerar...';

  @override
  String get safetySettingsAgeCheckFailed =>
      'Det går inte att kolla ditt konto just nu. Försök igen om en stund.';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle =>
      'Officiell modereringstjänst (på som standard)';

  @override
  String get safetySettingsPeopleIFollow => 'Personer jag följer';

  @override
  String get safetySettingsPeopleIFollowSubtitle =>
      'Prenumerera på etiketter från personer du följer';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler => 'Lägg till egen etiketterare';

  @override
  String get safetySettingsAddCustomLabelerHint => 'Ange npub...';

  @override
  String get safetySettingsAddCustomLabelerListTitle =>
      'Lägg till egen etiketterare';

  @override
  String get safetySettingsRemoveLabeler => 'Ta bort etiketterare';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle => 'Ange npub-adress';

  @override
  String get safetySettingsNoBlockedUsers => 'Inga blockerade användare';

  @override
  String get safetySettingsUnblock => 'Avblockera';

  @override
  String get safetySettingsUserUnblocked => 'Användare avblockerad';

  @override
  String get safetySettingsCancel => 'Avbryt';

  @override
  String get safetySettingsAdd => 'Lägg till';

  @override
  String get analyticsTitle => 'Kreatörsstatistik';

  @override
  String get analyticsDiagnosticsTooltip => 'Diagnostik';

  @override
  String get analyticsDiagnosticsSemanticLabel => 'Växla diagnostik';

  @override
  String get analyticsRetry => 'Försök igen';

  @override
  String get analyticsUnableToLoad => 'Kunde inte läsa in statistik.';

  @override
  String get analyticsServerUnavailable =>
      'Kreatörsstatistiken har serverproblem. Försök igen om en stund.';

  @override
  String get analyticsConnectionIssue =>
      'Kreatörsstatistiken kunde inte ansluta. Kontrollera din anslutning och försök igen.';

  @override
  String get analyticsSignInRequired =>
      'Logga in för att se kreatörsstatistik.';

  @override
  String get analyticsViewDataUnavailable =>
      'Visningar är för tillfället inte tillgängliga från relen för de här inläggen. Gillamarkeringar/kommentarer/återpubliceringar är fortfarande exakta.';

  @override
  String get analyticsViewDataTitle => 'Visningsdata';

  @override
  String get analyticsOlderVideosMissing =>
      'Bara dina nyaste videor räknas här. De äldre laddades inte.';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return 'Uppdaterad $time • Poäng använder gillamarkeringar, kommentarer, återpubliceringar och visningar/loopar från Funnelcake när tillgängliga.';
  }

  @override
  String get analyticsVideos => 'Videor';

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
  String get analyticsViews => 'Visningar';

  @override
  String get analyticsUniqueViewers => 'Unika tittare';

  @override
  String get analyticsInteractions => 'Interaktioner';

  @override
  String get analyticsEngagement => 'Engagemang';

  @override
  String get analyticsFollowers => 'Följare';

  @override
  String get analyticsAvgPerPost => 'Snitt/inlägg';

  @override
  String get analyticsInteractionMix => 'Interaktionsmix';

  @override
  String get analyticsLikes => 'Gillamarkeringar';

  @override
  String get analyticsComments => 'Kommentarer';

  @override
  String get analyticsReposts => 'Återpubliceringar';

  @override
  String get analyticsPerformanceHighlights => 'Prestandahöjdpunkter';

  @override
  String get analyticsMostViewed => 'Mest sedda';

  @override
  String get analyticsMostDiscussed => 'Mest diskuterade';

  @override
  String get analyticsMostReposted => 'Mest återpublicerade';

  @override
  String get analyticsNoVideosYet => 'Inga videor än';

  @override
  String get analyticsViewDataUnavailableShort => 'Visningsdata otillgänglig';

  @override
  String analyticsViewsCount(int countValue, String count) {
    return '$count visningar';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    return '$count kommentarer';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '$count återpubliceringar';
  }

  @override
  String get analyticsTopContent => 'Topp-innehåll';

  @override
  String get analyticsPublishPrompt =>
      'Publicera några videor för att se rankningar.';

  @override
  String get analyticsYourSounds => 'Dina ljud';

  @override
  String get analyticsYourSoundsExplainer =>
      'Videor som använder vart och ett av dina ljud, sedan start. Mest använda först.';

  @override
  String get analyticsYourSoundsEmpty =>
      'Inga ljud än. Ladda upp ett eller gör ditt ljud tillgängligt för återanvändning, och se hur långt det når.';

  @override
  String get analyticsEngagementRateExplainer =>
      'Högersidig % = engagemangsgrad (interaktioner delat med visningar).';

  @override
  String get analyticsEngagementRateNoViews =>
      'Engagemangsgrad kräver visningsdata; värden visas som N/A tills visningar finns tillgängliga.';

  @override
  String get analyticsEngagementLabel => 'Engagemang';

  @override
  String get analyticsViewsUnavailable => 'visningar otillgängliga';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '$count interaktioner';
  }

  @override
  String get analyticsPostAnalytics => 'Inläggsstatistik';

  @override
  String get analyticsOpenPost => 'Öppna inlägg';

  @override
  String get analyticsStatsOnTheirWay => 'Statistiken är på väg';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Inga visningar än · live i $minutes min',
      one: 'Inga visningar än · live i $minutes min',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats =>
      'Vi hittar ingen statistik för det här inlägget';

  @override
  String get analyticsViewPost => 'Visa inlägget';

  @override
  String get analyticsStopLiveActivity => 'Stoppa aktiviteten på låsskärmen';

  @override
  String get analyticsRecentDailyInteractions =>
      'Senaste dagliga interaktioner';

  @override
  String get analyticsNoActivityYet =>
      'Ingen aktivitet i det här intervallet än.';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'Interaktioner = gillamarkeringar + kommentarer + återpubliceringar per publiceringsdatum.';

  @override
  String get analyticsDailyBarExplainer =>
      'Stapellängden är relativ till din högsta dag i det här fönstret.';

  @override
  String get analyticsAudienceSnapshot => 'Publikmomentbild';

  @override
  String analyticsFollowersCount(String count) {
    return 'Följare: $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return 'Följer: $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'Publikkälla/geografi/tidsuppdelningar kommer att fyllas i när Funnelcake lägger till publikstatistikslutpunkter.';

  @override
  String get analyticsSocialCountsInfoLabel => 'Om ditt antal följare';

  @override
  String get analyticsSocialCountsInfoTitle => 'Om ditt antal följare';

  @override
  String get analyticsFollowerCountsBody =>
      'Ditt antal följare visar de personer som följer dig på Divine.';

  @override
  String get analyticsSocialCountsLearnMore => 'Läs mer';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return 'Läs mer på $url';
  }

  @override
  String get analyticsRetention => 'Retention';

  @override
  String get analyticsRetentionWithViews =>
      'Retentionskurva och visningstidsuppdelning visas när per-sekund/per-hink-retention kommer från Funnelcake.';

  @override
  String get analyticsRetentionWithoutViews =>
      'Retentionsdata otillgänglig tills visnings- och tittartidsstatistik returneras av Funnelcake.';

  @override
  String get analyticsDiagnostics => 'Diagnostik';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return 'Totalt antal videor: $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return 'Med visningar: $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return 'Saknar visningar: $count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return 'Hydrerade (bulk): $count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return 'Hydrerade (/visningar): $count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return 'Källor: $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return 'Källor som misslyckades: $sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => 'Använd fixturedata';

  @override
  String get analyticsNa => 'N/A';

  @override
  String get authCreateNewAccount => 'Skapa ett nytt Divine-konto';

  @override
  String get authCreateNewAccountShort => 'Skapa nytt konto';

  @override
  String get authSignInDifferentAccount => 'Logga in med ett annat konto';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'Den här nyckeln är redan kopplad till ett Divine-konto. Logga in med din e-postadress för att återställa det.';

  @override
  String get authUseAnotherAccount => 'Använd ett annat konto';

  @override
  String authContinueAs(String displayName) {
    return 'Fortsätt som $displayName';
  }

  @override
  String get authRecoveryDraftsOwner =>
      'Dina utkast och klipp är sparade för det här kontot';

  @override
  String get authRecoveryOtherAccountWarning =>
      'Loggar du in här döljs de utkasten och klippen';

  @override
  String get authWatchClassicsAsGuest => 'Titta på klassiker som gäst';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => 'Användarvillkor';

  @override
  String get authPrivacyPolicy => 'Integritetspolicy';

  @override
  String get authTermsAnd => ', och ';

  @override
  String get authSafetyStandards => 'Säkerhetsstandarder';

  @override
  String get authAmberNotInstalled => 'Amber-appen är inte installerad';

  @override
  String get authAmberConnectionFailed => 'Kunde inte ansluta med Amber';

  @override
  String get authPasswordResetSent =>
      'Om ett konto finns med den e-postadressen har en länk för lösenordsåterställning skickats.';

  @override
  String get authSignInTitle => 'Logga in';

  @override
  String get authEmailLabel => 'E-post';

  @override
  String get authPasswordLabel => 'Lösenord';

  @override
  String get authConfirmPasswordLabel => 'Bekräfta lösenord';

  @override
  String get authEmailRequired => 'E-post krävs';

  @override
  String get authEmailInvalid => 'Ange en giltig e-postadress';

  @override
  String get authPasswordRequired => 'Lösenord krävs';

  @override
  String get authConfirmPasswordRequired => 'Bekräfta ditt lösenord';

  @override
  String get authPasswordsDoNotMatch => 'Lösenorden matchar inte';

  @override
  String get authForgotPassword => 'Glömt lösenord?';

  @override
  String get authImportNostrKey => 'Importera Nostr-nyckel';

  @override
  String get authConnectSignerApp => 'Anslut med en sign-app';

  @override
  String get authSignInWithAmber => 'Logga in med Amber';

  @override
  String get authSignInWithBrowserExtension => 'Logga in med webbläsartillägg';

  @override
  String get authNip07ConnectionFailed =>
      'Det gick inte att ansluta till ditt webbläsartillägg.';

  @override
  String get authNip07ExtensionNotFound =>
      'Inget webbläsartillägg hittades. Installera Alby, nos2x eller ett annat NIP-07-kompatibelt tillägg.';

  @override
  String get authSignInOptionsTitle => 'Inloggningsalternativ';

  @override
  String get authInfoEmailPasswordTitle => 'E-post och lösenord';

  @override
  String get authInfoEmailPasswordDescription =>
      'Logga in med ditt Divine-konto. Om du registrerade dig med e-post och lösenord, använd dem här.';

  @override
  String get authInfoImportNostrKeyDescription =>
      'Har du redan en Nostr-identitet? Importera din nsec-privatnyckel från en annan klient.';

  @override
  String get authInfoSignerAppTitle => 'Sign-app';

  @override
  String get authInfoSignerAppDescription =>
      'Anslut med hjälp av en NIP-46-kompatibel fjärrsigner som nsecBunker för förbättrad nyckelsäkerhet.';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      'Använd Amber-signappen på Android för att hantera dina Nostr-nycklar säkert.';

  @override
  String get authInfoBrowserExtensionTitle => 'Webbläsartillägg';

  @override
  String get authInfoBrowserExtensionDescription =>
      'Logga in med ett NIP-07-webbläsartillägg som Alby eller nos2x. Dina nycklar stannar i tillägget — Divine ser dem aldrig.';

  @override
  String get authSignInErrorInvalidCredentials =>
      'Fel e-post eller lösenord. Försök igen.';

  @override
  String get authSignInErrorEmailNotVerified =>
      'Verifiera din e-post innan du loggar in – kolla din inkorg efter länken.';

  @override
  String get authSignInErrorInvalidEmail =>
      'Det där ser inte ut som en giltig e-postadress.';

  @override
  String get authSignInErrorNetwork =>
      'Kan inte nå servern. Kontrollera din anslutning och försök igen.';

  @override
  String get authSignInErrorGeneric => 'Något gick fel. Försök igen.';

  @override
  String get authContinueWithApple => 'Fortsätt med Apple';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple => 'Fortsätt med Google eller Apple';

  @override
  String get authContinueWithGoogle => 'Fortsätt med Google';

  @override
  String get authContinueWithNostr => 'Fortsätt med Nostr';

  @override
  String get authSocialSignInUnavailable =>
      'Det här inloggningsalternativet finns inte på den här enheten.';

  @override
  String get authSocialMailboxCodeTitle => 'Kolla din e-post';

  @override
  String get authSocialMailboxCodeBody =>
      'Vi har precis mejlat dig en kod för att bekräfta att adressen är din. Ange den för att slutföra inloggningen. Den gäller i 5 minuter.';

  @override
  String get authSocialMailboxCodeLabel => 'Kod';

  @override
  String get authSocialMailboxCodeSubmit => 'Fortsätt';

  @override
  String get authSocialMailboxCodeInvalid =>
      'Koden fungerade inte eller har gått ut. Kontrollera den, eller gå tillbaka och börja om.';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'Det finns redan ett Divine-konto med den här e-postadressen. Logga in med e-post och lösenord.';

  @override
  String get authSocialSignInEmailMissing =>
      'Vi behöver din e-post för att skapa ditt konto. Dela den när du loggar in, eller använd e-post och lösenord.';

  @override
  String get authSocialSignInEmailNotVerified =>
      'Den här e-postadressen är inte verifierad än. Verifiera den hos Google eller Apple först och försök sedan igen.';

  @override
  String get authSignInOptionsHintPrefix =>
      'Osäker på hur du loggade in förra gången? ';

  @override
  String get authSignInOptionsHintCta => 'Se alla inloggningsalternativ';

  @override
  String get authCreateAccountTitle => 'Skapa konto';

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
  String get authContinueWithEmail => 'Fortsätt med e-post';

  @override
  String get authSkipConfirmTitle => 'Konto utan säkerhetskopia';

  @override
  String get authSkipConfirmRecommendEmail =>
      'Om du tappar bort enheten eller rensar appens eller webbläsarens data kan du förlora åtkomsten till ditt konto för alltid.';

  @override
  String get authRecoveryReminder =>
      'Så länge du har tillgång till enheten kan du lägga till en e-postadress och ett lösenord i inställningarna.';

  @override
  String get authAddEmailPassword => 'Lägg till e-post och lösenord';

  @override
  String get authUseThisDeviceOnly => 'Använd bara den här enheten';

  @override
  String get authCompleteRegistration => 'Slutför din registrering';

  @override
  String get authVerifying => 'Verifierar...';

  @override
  String get authVerificationLinkSent =>
      'Vi skickade en verifieringslänk till:';

  @override
  String get authClickVerificationLink =>
      'Klicka på länken i din e-post för att\nslutföra din registrering.';

  @override
  String get authPleaseWaitVerifying =>
      'Vänta medan vi verifierar din e-post...';

  @override
  String get authWaitingForVerification => 'Väntar på verifiering';

  @override
  String get authOpenEmailApp => 'Öppna e-postappen';

  @override
  String get authVerificationPinPrompt =>
      'Eller ange den 6-siffriga koden från din e-post';

  @override
  String get authVerificationPinFieldLabel => '6-siffrig kod';

  @override
  String get authVerificationPinSubmit => 'Verifiera kod';

  @override
  String get authVerificationResendPrompt => 'Fick du den inte?';

  @override
  String get authVerificationResend => 'Skicka igen';

  @override
  String authVerificationResendCooldown(String time) {
    return 'Skicka igen om $time';
  }

  @override
  String get authVerificationResendFailed =>
      'Vi kunde inte skicka mejlet igen. Försök igen.';

  @override
  String get authVerificationResendExpired =>
      'Registreringen har gått ut. Börja om för att få en ny kod.';

  @override
  String get authVerificationResendUnavailable =>
      'Det går inte att skicka igen just nu. Använd den sexsiffriga koden i mejlet vi redan skickade.';

  @override
  String get authVerificationPollingStopped =>
      'Vi slutade kontrollera åt dig. Ange den sexsiffriga koden från mejlet för att logga in.';

  @override
  String get authWelcomeToDivine => 'Välkommen till Divine!';

  @override
  String get authEmailVerified => 'Din e-post har verifierats.';

  @override
  String get authSigningYouIn => 'Loggar in dig';

  @override
  String get authErrorTitle => 'Oj då.';

  @override
  String get authVerificationFailed =>
      'Vi misslyckades att verifiera din e-post.\nFörsök igen.';

  @override
  String get authStartOver => 'Börja om';

  @override
  String get authEmailVerifiedLogin =>
      'E-post verifierad! Logga in för att fortsätta.';

  @override
  String get authVerificationLinkExpired =>
      'Den här verifieringslänken är inte längre giltig.';

  @override
  String get authVerificationConnectionError =>
      'Kunde inte verifiera e-post. Kolla din anslutning och försök igen.';

  @override
  String get authTryAgain => 'Försök igen';

  @override
  String get authContactSupport => 'Kontakta support';

  @override
  String authCouldNotOpenEmail(String email) {
    return 'Kunde inte öppna $email';
  }

  @override
  String get authGeneratingConnection => 'Genererar anslutning...';

  @override
  String get authConnectedAuthenticating => 'Ansluten! Autentiserar...';

  @override
  String get authConnectionTimedOut => 'Anslutningen tog slut på tid';

  @override
  String get authApproveConnection =>
      'Se till att du godkände anslutningen i din sign-app.';

  @override
  String get authConnectionCancelled => 'Anslutning avbruten';

  @override
  String get authConnectionCancelledMessage => 'Anslutningen avbröts.';

  @override
  String get authConnectionFailed => 'Anslutning misslyckades';

  @override
  String get authUnknownError => 'Ett okänt fel uppstod.';

  @override
  String get authNostrConnectStartFailed =>
      'Kunde inte nå sign-appen. Kontrollera din anslutning och försök igen.';

  @override
  String get authNostrConnectInvalidSession =>
      'Den här anslutningslänken är inte längre giltig. Starta en ny.';

  @override
  String get authNostrConnectSetupFailed =>
      'Nästan klart — vi kunde inte slutföra inloggningen. Försök igen.';

  @override
  String get authUrlCopied => 'URL kopierad till urklipp';

  @override
  String get authConnectToDivine => 'Anslut till Divine';

  @override
  String get authPasteBunkerUrl => 'Klistra in bunker://-URL';

  @override
  String get authBunkerUrlHint => 'bunker://-URL';

  @override
  String get authInvalidBunkerUrl =>
      'Ogiltig bunker-URL. Den ska börja med bunker://';

  @override
  String get authScanSignerApp => 'Skanna med din\nsign-app för att ansluta.';

  @override
  String authWaitingForConnection(int seconds) {
    return 'Väntar på anslutning... $seconds s';
  }

  @override
  String get authCopyUrl => 'Kopiera URL';

  @override
  String get authShare => 'Dela';

  @override
  String get authAddBunker => 'Lägg till bunker';

  @override
  String get authCompatibleSignerApps => 'Kompatibla sign-appar';

  @override
  String get authFailedToConnect => 'Kunde inte ansluta';

  @override
  String get authResetPasswordTitle => 'Återställ lösenord';

  @override
  String get authResetPasswordSubtitle =>
      'Ange ditt nya lösenord. Det måste vara minst 8 tecken långt.';

  @override
  String get authNewPasswordLabel => 'Nytt lösenord';

  @override
  String get authConfirmNewPasswordLabel => 'Bekräfta nytt lösenord';

  @override
  String get authPasswordTooShort => 'Lösenordet måste vara minst 8 tecken';

  @override
  String get authPasswordTooWeak =>
      'Det lösenordet är för lätt att gissa. Använd minst 8 tecken och undvik vanliga lösenord.';

  @override
  String get authPasswordResetSuccess => 'Lösenordet återställdes. Logga in.';

  @override
  String get authPasswordResetFailed => 'Lösenordsåterställning misslyckades';

  @override
  String get authUnexpectedError => 'Ett oväntat fel uppstod. Försök igen.';

  @override
  String get authUpdatePassword => 'Uppdatera lösenord';

  @override
  String get authSecureAccountTitle => 'Säkra konto';

  @override
  String get authUnableToAccessKeys =>
      'Kunde inte komma åt dina nycklar. Försök igen.';

  @override
  String get authRegistrationFailed => 'Registrering misslyckades';

  @override
  String get authRegistrationComplete => 'Registrering klar. Kolla din e-post.';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail =>
      'Kunde inte skicka återställningsmejl.';

  @override
  String get authSending => 'Skickar...';

  @override
  String get authSignInButton => 'Logga in';

  @override
  String get authVerificationErrorTimeout =>
      'Verifieringen tog slut på tid. Försök registrera dig igen.';

  @override
  String get authVerificationErrorMissingCode =>
      'Verifiering misslyckades – auktoriseringskod saknas.';

  @override
  String get authVerificationErrorPollFailed =>
      'Verifiering misslyckades. Försök igen.';

  @override
  String get authVerificationErrorNetworkExchange =>
      'Nätverksfel vid inloggning. Försök igen.';

  @override
  String get authVerificationErrorOAuthExchange =>
      'Verifiering misslyckades. Försök registrera dig igen.';

  @override
  String get authVerificationErrorSignInFailed =>
      'Inloggning misslyckades. Försök logga in manuellt.';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'Den här mejladressen är redan registrerad. Logga in i stället.';

  @override
  String get authVerificationErrorPinInvalid =>
      'Koden stämde inte. Dubbelkolla den och försök igen.';

  @override
  String get authVerificationErrorPinExpired =>
      'Koden har gått ut. Tryck på Skicka igen för att få en ny.';

  @override
  String get authVerificationErrorPinLocked =>
      'För många försök. Tryck på Skicka igen för att få en ny kod.';

  @override
  String get authVerificationErrorPinFailed =>
      'Vi kunde inte verifiera koden. Försök igen.';

  @override
  String get authVerificationErrorPinUnavailable =>
      'Kodinmatning är inte tillgänglig just nu. Tryck på länken i din e-post eller skicka igen för att få en ny.';

  @override
  String get shareSheetSave => 'Spara';

  @override
  String get shareSheetRemoveFromSaved => 'Ta bort från sparade';

  @override
  String get shareSheetSaveToGallery => 'Spara i galleriet';

  @override
  String get shareSheetSaveWithWatermark => 'Spara med vattenmärke';

  @override
  String get dmVideoUnavailable => 'Det gick inte att öppna videon';

  @override
  String get dmVideoSent => 'Video skickad';

  @override
  String get dmVideoSendFailed => 'Det gick inte att skicka videon';

  @override
  String get dmVideoSendConnectionLost =>
      'Anslutningen bröts medan det skickades. Försök igen.';

  @override
  String get dmDraftSendConnectionLost =>
      'Anslutningen bröts medan utkastet skickades. Försök igen.';

  @override
  String get dmVideoSendServerError =>
      'Vår server krånglade. Försök igen om en stund.';

  @override
  String get dmDraftSendServerError =>
      'Vår server krånglade när utkastet skickades. Försök igen om en stund.';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'Den här videon är för stor för att skickas. Välj en under $maxMegabytes MB';
  }

  @override
  String get dmAttachClipFromLibrary => 'Klipp från ditt bibliotek';

  @override
  String get dmAttachVideoFromGallery => 'Video från ditt galleri';

  @override
  String get dmAttachDraftFromLibrary => 'Utkast från ditt bibliotek';

  @override
  String get dmDraftPickerTitle => 'Lägg till ett utkast';

  @override
  String get dmComposerShowEmoji => 'Visa emojier';

  @override
  String get dmComposerShowKeyboard => 'Visa tangentbordet';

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
  String get dmAttachRecordVideo => 'Spela in en video';

  @override
  String get dmComposerAttachmentVideo => 'Video';

  @override
  String get dmComposerAttachmentDraft => 'Utkast';

  @override
  String get dmAttachSticker => 'Lägg till klistermärke';

  @override
  String get dmSticker => 'Klistermärke';

  @override
  String dmStickerLabel(String name) {
    return 'Klistermärke: $name';
  }

  @override
  String get dmShareNoticeTitle => 'Mottagaren kan använda det du skickar';

  @override
  String get dmClipBadge => 'Klipp';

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
  String get dmClipChecking => 'Kollar att klippet är filmat med Divine…';

  @override
  String get dmClipNotVerified =>
      'Vi kunde inte bekräfta att det är filmat med Divine-kameran, så det lades inte till i dina klipp.';

  @override
  String get dmClipCheckUnavailable =>
      'Det går inte att kolla klippet just nu. Försök igen om en stund.';

  @override
  String get dmPendingVideoWaiting => 'Väntar…';

  @override
  String get dmPendingVideoPreparing => 'Förbereder…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'Laddar upp $percent';
  }

  @override
  String get dmPendingVideoSending => 'Skickar…';

  @override
  String get dmPendingVideoRemove => 'Ta bort';

  @override
  String dmPendingVideoSemantics(String percent) {
    return 'Skickar video, $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics => 'Videon kunde inte skickas';

  @override
  String get dmClipNotVerifiedWarning =>
      'Vi kunde inte bekräfta att klippet är filmat med Divine-kameran, så mottagaren kan inte lägga till det i sina klipp.';

  @override
  String get dmClipSendAnyway => 'Skicka ändå';

  @override
  String get dmClipNotVerifiedOutcome =>
      'Ett klipp kunde inte bekräftas. Öppna chatten för att skicka det ändå.';

  @override
  String get dmPendingClipNotVerifiedSemantics =>
      'Klippet har inte skickats än';

  @override
  String get dmAttachReuseNotice =>
      'Det du skickar kan mottagaren lägga till i sina klipp och publicera, och du krediteras.';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$sent av $total klipp skickade. Resten gick inte iväg.',
      one: '$sent av $total klipp skickat. Resten gick inte iväg.',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => 'Spara video';

  @override
  String get shareSheetAddToClips => 'Lägg till i klipp';

  @override
  String get shareSheetNameClipTitle => 'Namnge det här klippet';

  @override
  String get shareSheetNameClipSubtitle =>
      'Välj ett namn du känner igen i ditt bibliotek.';

  @override
  String get shareSheetClipTitleLabel => 'Klippets titel';

  @override
  String get shareSheetSaveClip => 'Spara klipp';

  @override
  String shareSheetSavedClipToClips(String title) {
    return 'Sparade \"$title\" till klipp';
  }

  @override
  String get shareSheetUntitledClip => 'Namnlöst klipp';

  @override
  String get shareSheetAddToClipsFailed => 'Kunde inte lägga till i klipp';

  @override
  String get remixBlockedByCreator =>
      'Den här kreatören tillåter inte remixer.';

  @override
  String get remixConsentCheckFailed =>
      'Kunde inte kontrollera om videon får remixas. Försök igen.';

  @override
  String get remixStartFailed => 'Kunde inte starta remixen. Försök igen.';

  @override
  String get remixNoCameraProofTitle => 'Kamerabevis saknas';

  @override
  String get remixNoCameraProofBody =>
      'Vi hittade inget C2PA-bevis på att den här videon är filmad med Divine-kameran. Utan det beviset kan du inte remixa videon eller lägga till den i dina klipp.';

  @override
  String get libraryClipNoCameraProof =>
      'Vi hittade inget C2PA-bevis på att det här klippet är filmat med Divine-kameran. Utan det beviset kan du inte använda klippet. Det finns kvar i ditt bibliotek.';

  @override
  String get libraryClipsNoCameraProof =>
      'Vi hittade inget C2PA-bevis på att några av de här klippen är filmade med Divine-kameran. Vi tog bort dem från ditt urval. De finns kvar i ditt bibliotek.';

  @override
  String get remixSettingSaveFailed =>
      'Det gick inte att uppdatera din remixinställning. Försök igen.';

  @override
  String get remixSettingAllowTitle => 'Låt andra remixa mina videor';

  @override
  String get remixSettingAllowSubtitle =>
      'Andra kan använda dina videor som klipp i sina egna inlägg.';

  @override
  String videoMetadataClipCreditRow(String name) {
    return 'Använder ett klipp från $name';
  }

  @override
  String get metadataRemixAction => 'Remixa';

  @override
  String get remixWebAppNudge => 'Remixa gör du i Divine-appen.';

  @override
  String get remixWebGetTheApp => 'Hämta appen';

  @override
  String get metadataRemixesLabel => 'Remixar';

  @override
  String get metadataReportRemix => 'Rapportera den här remixen';

  @override
  String get shareSheetAddToList => 'Lägg till i lista';

  @override
  String get shareSheetCopy => 'Kopiera';

  @override
  String get shareSheetShareVia => 'Dela via';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'Händelse-JSON';

  @override
  String get shareSheetEventId => 'Händelse-ID';

  @override
  String get shareSheetMoreActions => 'Fler åtgärder';

  @override
  String get shareSheetCrosspost => 'Korsposta';

  @override
  String get crosspostSheetTitle => 'Korsposta den här videon';

  @override
  String get crosspostSheetSubtitle =>
      'Skicka den till dina anslutna plattformar. Publicering kan ta några minuter.';

  @override
  String get crosspostStarted =>
      'Publicerar på andra plattformar i bakgrunden.';

  @override
  String get crosspostSubmit => 'Korsposta';

  @override
  String get crosspostStatusQueued => 'I kö';

  @override
  String get crosspostStatusUploading => 'Laddar upp';

  @override
  String get crosspostStatusProcessing => 'Bearbetar';

  @override
  String get crosspostStatusPosted => 'Publicerad';

  @override
  String get crosspostStatusFailed => 'Misslyckades';

  @override
  String get crosspostStatusSkipped => 'Överhoppad';

  @override
  String get crosspostStatusNeedsReauth => 'Behöver återanslutas';

  @override
  String get crosspostViewPost => 'Visa inlägg';

  @override
  String crosspostReconnectPrompt(String platform) {
    return 'Återanslut $platform i korspostningsinställningarna för att fortsätta publicera.';
  }

  @override
  String get crosspostReconnect => 'Återanslut';

  @override
  String get crosspostErrorNotOwner => 'Bara dina egna videor kan korspostas.';

  @override
  String get crosspostErrorNotEligible => 'Den här videon kan inte korspostas.';

  @override
  String get crosspostErrorNotConnected => 'Den plattformen är inte ansluten.';

  @override
  String get crosspostErrorUnauthorized =>
      'Återanslut ditt konto och försök sedan igen.';

  @override
  String get crosspostErrorNetwork =>
      'Kunde inte nå korspostningstjänsten. Försök igen om en stund.';

  @override
  String get crosspostFailedGeneric => 'Korspostningen misslyckades.';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform: $reason';
  }

  @override
  String get crosspostStillWorking =>
      'Jobbar fortfarande. Du kan stänga det här – publiceringen fortsätter i bakgrunden.';

  @override
  String get crosspostDone => 'Klar';

  @override
  String get watermarkDownloadSavedToCameraRoll => 'Sparad i kamerarullen';

  @override
  String get watermarkDownloadShare => 'Dela';

  @override
  String get watermarkDownloadDone => 'Klar';

  @override
  String get watermarkDownloadPhotosAccessNeeded => 'Fotoåtkomst behövs';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      'För att spara videor, tillåt fotoåtkomst i Inställningar.';

  @override
  String get watermarkDownloadOpenSettings => 'Öppna inställningar';

  @override
  String get watermarkDownloadNotNow => 'Inte nu';

  @override
  String get watermarkDownloadFailed => 'Nedladdning misslyckades';

  @override
  String get watermarkDownloadDismiss => 'Avfärda';

  @override
  String get watermarkDownloadStageDownloading => 'Laddar ner video';

  @override
  String get watermarkDownloadStageWatermarking => 'Lägger till vattenmärke';

  @override
  String get watermarkDownloadStageSaving => 'Sparar i kamerarullen';

  @override
  String get watermarkDownloadStageDownloadingDesc =>
      'Hämtar videon från nätverket...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'Lägger till Divine-vattenmärket...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'Sparar den vattenmärkta videon i din kamerarulle...';

  @override
  String get instagramStoryShareOpening => 'Öppnar Instagram';

  @override
  String get instagramStoryShareFailed =>
      'Det gick inte att dela till Instagram';

  @override
  String get shareMenuBookmarks => 'Bokmärken';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    return '$count följsamlingar tillgängliga';
  }

  @override
  String get peopleListsAddToList => 'Lägg till i lista';

  @override
  String get peopleListsEmptyTitle => 'Inga listor än';

  @override
  String get peopleListsEmptySubtitle =>
      'Skapa en lista för att börja gruppera personer.';

  @override
  String get peopleListsNewListTitle => 'Ny lista';

  @override
  String get peopleListsRouteTitle => 'Personlista';

  @override
  String get peopleListsListNameLabel => 'Listnamn';

  @override
  String get peopleListsListNameHint => 'Nära vänner';

  @override
  String get peopleListsCreateButton => 'Skapa';

  @override
  String get peopleListsAddPeopleTitle => 'Lägg till personer';

  @override
  String get peopleListsAddPeopleTooltip => 'Lägg till personer';

  @override
  String get peopleListsAddPeopleSemanticLabel => 'Lägg till personer i listan';

  @override
  String get peopleListsListNotFoundTitle => 'Listan hittades inte';

  @override
  String get peopleListsListNotFoundSubtitle =>
      'Listan hittades inte. Den kan ha tagits bort.';

  @override
  String get peopleListsListDeletedSubtitle =>
      'Den här listan kan ha tagits bort.';

  @override
  String get peopleListsNoPeopleTitle => 'Inga personer i den här listan';

  @override
  String get peopleListsNoPeopleSubtitle =>
      'Lägg till personer för att komma igång';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'Inga videor än';

  @override
  String get peopleListsNoVideosSubtitle =>
      'Videor från listmedlemmar visas här';

  @override
  String get peopleListsFailedToLoadVideos =>
      'Det gick inte att läsa in videor';

  @override
  String get peopleListsVideoNotAvailable => 'Video ej tillgänglig';

  @override
  String get peopleListsErrorLoadingVideos => 'Fel vid inläsning av videor';

  @override
  String get peopleListsNoPeopleToAdd =>
      'Inga personer tillgängliga att lägga till.';

  @override
  String peopleListsAddToListName(String name) {
    return 'Lägg till i $name';
  }

  @override
  String get peopleListsAddPeopleError =>
      'Det gick inte att läsa in personer. Försök igen.';

  @override
  String get peopleListsAddPeopleRetry => 'Försök igen';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'I $count listor',
      one: 'I 1 lista',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return 'Ta bort $name?';
  }

  @override
  String get peopleListsRemoveConfirmBody =>
      'De kommer att tas bort från den här listan.';

  @override
  String get peopleListsRemove => 'Ta bort';

  @override
  String peopleListsRemovedFromList(String name) {
    return '$name borttagen från listan';
  }

  @override
  String get peopleListsUndo => 'Ångra';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return 'Profil för $name. Håll intryckt för att ta bort.';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return 'Visa profil för $name';
  }

  @override
  String get shareMenuEditVideo => 'Redigera video';

  @override
  String get shareMenuDeleteVideo => 'Ta bort video';

  @override
  String shareMenuVideoCount(int count) {
    return '$count videor';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'Det här tar bort videon permanent från Divine. Den kan fortfarande visas i Nostr-klienter från tredje part som använder andra reler.';

  @override
  String get shareMenuCancel => 'Avbryt';

  @override
  String get shareMenuDelete => 'Ta bort';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      'Borttagningen är inte redo än. Försök igen om en stund.';

  @override
  String get shareMenuDeleteFailedNotOwner =>
      'Du kan bara ta bort dina egna videor.';

  @override
  String get shareMenuDeleteFailedNotAuthenticated =>
      'Logga in igen och försök ta bort.';

  @override
  String get shareMenuDeleteFailedCouldNotSign =>
      'Kunde inte signera borttagningsbegäran. Försök igen.';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'Relät accepterade inte den här raderingsbegäran. Försök igen om en stund.';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'Kunde inte nå relät. Kontrollera anslutningen och försök igen.';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      'Raderad. Alla reläer bekräftade inte, så den kan fortfarande dyka upp i andra appar.';

  @override
  String get shareMenuDeleteFailedGeneric =>
      'Kunde inte ta bort den här videon. Försök igen.';

  @override
  String get shareMenuUpdate => 'Uppdatera';

  @override
  String get shareMenuChangeCover => 'Byt omslag';

  @override
  String get shareMenuVideoUpdated => 'Videon uppdaterades';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count inbjudningar till medarbetare skickades inte.',
      one: '1 inbjudan till medarbetare skickades inte.',
    );
    return 'Videon uppdaterades, men $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated =>
      'Logga in igen och försök sedan på nytt.';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      'Den här videon har ingen spelbar källa och kan inte redigeras.';

  @override
  String get videoUpdateErrorCouldNotSign =>
      'Kunde inte signera ändringen. Försök igen.';

  @override
  String get videoUpdateErrorPublishRejected =>
      'Relät accepterade inte ändringen. Försök igen om en stund.';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'Videon har ändrats på en annan enhet och har nu för många taggar eller samarbetspartner. Öppna den igen och ta bort några.';

  @override
  String get videoUpdateErrorGeneric =>
      'Kunde inte uppdatera videon. Försök igen.';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => 'Ta bort video?';

  @override
  String get shareMenuDeleteCleanupInProgress => 'Tar bort videon…';

  @override
  String get shareMenuDeleteCleanupConfirmed => 'Videon har raderats.';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      'Videon har tagits bort. Det kan ta en stund innan den försvinner överallt.';

  @override
  String get shareMenuDeleteCleanupFailed =>
      'Videon har tagits bort. Vissa kopior kan fortfarande vara tillgängliga.';

  @override
  String get authSessionExpired => 'Din session har löpt ut. Logga in igen.';

  @override
  String get authAccountRestoreFailed =>
      'Vi kunde inte låsa upp det kontot på den här enheten. Logga in igen.';

  @override
  String get authSignInFailed => 'Kunde inte logga in. Försök igen.';

  @override
  String get webAuthNotSupportedSecureMode =>
      'Webbautentisering stöds inte i säkert läge. Använd mobilappen för säker nyckelhantering.';

  @override
  String get webAuthEnterBunkerUri => 'Ange en bunker-URI';

  @override
  String get webAuthConnectTitle => 'Anslut till Divine';

  @override
  String get webAuthChooseMethod =>
      'Välj din föredragna Nostr-autentiseringsmetod';

  @override
  String get webAuthBrowserExtension => 'Webbläsartillägg';

  @override
  String get webAuthRecommended => 'REKOMMENDERAS';

  @override
  String get webAuthNsecBunker => 'nsec bunker';

  @override
  String get webAuthConnectRemoteSigner => 'Anslut till en fjärrsigner';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'Klistra in från urklipp';

  @override
  String get webAuthConnectToBunker => 'Anslut till bunker';

  @override
  String get webAuthNewToNostr => 'Ny på Nostr?';

  @override
  String get webAuthNostrHelp =>
      'Installera ett webbläsartillägg som Alby eller nos2x för enklaste upplevelsen, eller använd nsec bunker för säker fjärrsignering.';

  @override
  String get soundsTitle => 'Ljud';

  @override
  String get soundsSearchHint => 'Sök ljud...';

  @override
  String get soundsSearchResults => 'Sökresultat';

  @override
  String get soundsNoSoundsFound => 'Inga ljud hittades';

  @override
  String get soundsNoSoundsFoundDescription => 'Testa en annan sökterm';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ljud hittades',
      one: '$count ljud hittades',
      zero: 'Inga ljud hittades',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'Sparat i Ljud';

  @override
  String get soundsAlreadySavedToLibrary => 'Finns redan i Ljud';

  @override
  String get soundsSavedEmptyTitle => 'Inga sparade ljud ännu';

  @override
  String get soundsSavedEmptyDescription =>
      'Öppna ljudet i en video och tryck på Spara för att ha det här.';

  @override
  String get soundsAddSound => 'Lägg till ljud';

  @override
  String get soundsAddSoundHint => 'Importera en fil eller spela in ett eget';

  @override
  String get soundsAddSharePublicly => 'Dela offentligt';

  @override
  String get soundsAddPromptDescription =>
      'Välj en ljudfil eller spela in ett ljud. Behåll det privat i Mina ljud eller dela det så att alla på Divine kan använda det.';

  @override
  String get soundsRecordAction => 'Spela in ett ljud';

  @override
  String get soundsRecordAgainAction => 'Spela in igen';

  @override
  String soundsRecordingTitle(String dateTime) {
    return 'Inspelning $dateTime';
  }

  @override
  String get soundsRecordPermissionBody =>
      'Tillåt åtkomst till mikrofonen för att spela in ett ljud.';

  @override
  String get soundsRecordFailed => 'Kunde inte spela in. Försök igen.';

  @override
  String get soundsShareTitleRequiredHint =>
      'Ge ditt ljud en titel för att dela det.';

  @override
  String get soundsShareCoverLabel => 'Omslag';

  @override
  String get soundsShareCoverDescription =>
      'Valfritt. Andra ser det bredvid ditt ljud när de väljer ett.';

  @override
  String get soundsShareCoverAdd => 'Lägg till omslag';

  @override
  String get soundsShareCoverReplace => 'Byt ut';

  @override
  String get soundsShareCoverRemove => 'Ta bort omslaget';

  @override
  String get soundsShareCoverSheetTitle => 'Ljudets omslag';

  @override
  String get soundsImportUnsupportedFormat =>
      'Den filtypen stöds inte. Testa MP3, M4A, AAC, WAV eller FLAC.';

  @override
  String get soundsImportUnreadable => 'Ljudfilen kunde inte läsas.';

  @override
  String get soundsAddSilent =>
      'Det hörs ingenting i det här ljudet, så det kan inte läggas till.';

  @override
  String get soundsImportAccountChanged =>
      'Du bytte konto, så ljudet lades inte till.';

  @override
  String get soundsRemoveSavedSound => 'Ta bort ljud';

  @override
  String get savedSoundSaveAction => 'Spara';

  @override
  String get savedSoundPausePreviewAction => 'Pausa förhandsvisningen';

  @override
  String get savedSoundResumePreviewAction => 'Återuppta förhandslyssning';

  @override
  String get savedSoundDetailsSheetTitle => 'Ljuddetaljer';

  @override
  String get savedSoundRemoveConfirmTitle => 'Ta bort det här ljudet?';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'Det försvinner från ditt bibliotek, men du kan spara det igen från vilken video som helst som använder det.';

  @override
  String get soundsRemovedFromLibrary => 'Borttaget från Ljud';

  @override
  String get soundsSaveFailed => 'Kunde inte spara det ljudet. Försök igen.';

  @override
  String get soundsRemoveFailed =>
      'Kunde inte ta bort det ljudet. Försök igen.';

  @override
  String get soundSyncStatusFailed =>
      'Kunde inte synka dina ljud. Vi försöker igen.';

  @override
  String get soundSyncStatusLocked =>
      'Det går inte att låsa upp ditt synkade bibliotek på den här enheten.';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileMoreOptions => 'Fler alternativ';

  @override
  String profileBlockedUser(String name) {
    return 'Blockerade $name';
  }

  @override
  String profileUnblockedUser(String name) {
    return 'Avblockerade $name';
  }

  @override
  String profileUnfollowedUser(String name) {
    return 'Slutade följa $name';
  }

  @override
  String get profileVideosLoadFailedTitle => 'Kunde inte läsa in dina videor';

  @override
  String get profileVideosLoadFailedOtherTitle => 'Kunde inte läsa in videor';

  @override
  String get profileVideosLoadFailedSubtitle =>
      'Kontrollera din anslutning och försök igen.';

  @override
  String get profileVideosLoadFailedRetry => 'Försök igen';

  @override
  String get profileFeedLoadMoreError =>
      'Kunde inte läsa in fler videor. Dra för att uppdatera.';

  @override
  String get notificationsTabAll => 'Alla';

  @override
  String get notificationsTabLikes => 'Gillamarkeringar';

  @override
  String get notificationsTabComments => 'Kommentarer';

  @override
  String get notificationsTabFollows => 'Följare';

  @override
  String get notificationsTabReposts => 'Återpubliceringar';

  @override
  String get notificationsFailedToLoad => 'Kunde inte läsa in aviseringar';

  @override
  String get notificationsRetry => 'Försök igen';

  @override
  String get notificationsRefreshError =>
      'Kunde inte uppdatera — visar tillgängliga';

  @override
  String get notificationsUnreadPrefix => 'Oläst avisering';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count olästa aviseringar',
      one: '1 oläst avisering',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return 'Visa ${displayName}s profil';
  }

  @override
  String get notificationsViewProfilesSemanticLabel => 'Visa profiler';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return 'Videominiatyr för $title';
  }

  @override
  String get notificationsVideoThumbnail => 'Videominiatyr';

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
  String get notificationsVideoUnavailable => 'Videon är otillgänglig';

  @override
  String get feedFailedToLoadVideos => 'Kunde inte läsa in videor';

  @override
  String get feedRetry => 'Försök igen';

  @override
  String get feedNoFollowedUsers =>
      'Inga följda användare.\nFölj någon för att se deras videor här.';

  @override
  String get feedModeForYou => 'För dig';

  @override
  String get feedModeNew => 'Nytt';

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
  String get feedModeFollowing => 'Följer';

  @override
  String get feedModeClassics => 'Klassiker';

  @override
  String feedModeSemanticLabel(String label) {
    return 'Flödesläge: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return 'Videoförfattare: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => 'Skapares avatar';

  @override
  String get userAvatarLabel => 'Profilavatar';

  @override
  String userAvatarNamedLabel(String name) {
    return '${name}s avatar';
  }

  @override
  String get feedFilteredTitle => 'Inga videor kvar att visa';

  @override
  String get feedHiddenCamera =>
      'Du ser bara videor som vi har kunnat bekräfta är inspelade med en kamera. För de här videorna gick det inte att bekräfta.';

  @override
  String get feedHiddenHost =>
      'Du ser bara videor som Divine är värd för. De här videorna finns på andra servrar.';

  @override
  String get feedHiddenShape =>
      'Du ser bara kvadratiska videor. De här har ett annat format.';

  @override
  String get feedHiddenLabels =>
      'Innehålls- och säkerhetsfilter har dolt videor här.';

  @override
  String get feedHiddenBlocked =>
      'Blockeringar eller tystningar har dolt videor här.';

  @override
  String get feedHiddenUnavailable =>
      'De här videorna är inte längre tillgängliga eller går inte att spela upp på den här enheten. Prova ett annat flöde.';

  @override
  String get feedReviewSettings => 'Granska inställningar';

  @override
  String get feedForYouEmpty =>
      'Ditt För dig-flöde är tomt.\nUtforska videor och följ kreatörer för att forma det.';

  @override
  String get feedFollowingNothingNew =>
      'Inget nytt från personer du följer.\nHitta fler kreatörer du gillar och följ dem.';

  @override
  String get feedFollowingAllSeen =>
      'Du är ikapp.\nDu har sett alla videor från personer du följer.';

  @override
  String get feedFollowingShowSeen => 'Se dem igen';

  @override
  String get feedLatestEmpty => 'Inga nya videor än.\nTitta in igen snart.';

  @override
  String get feedClassicEmpty => 'Inga klassiker än.\nTitta in igen snart.';

  @override
  String get feedExploreVideos => 'Upptäck videor';

  @override
  String get feedLoadingMore => 'Läser in fler videor…';

  @override
  String get feedRefreshed => 'Flödet har uppdaterats';

  @override
  String get uploadUploadingVideo => 'Laddar upp video';

  @override
  String get postPublishConfirmationTitle => 'Publicerad till din profil';

  @override
  String get postPublishConfirmationView => 'Visa';

  @override
  String get postPublishConfirmationShare => 'Dela';

  @override
  String get postPublishConfirmationThumbnailLabel =>
      'Miniatyr av videon du precis publicerade';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return 'Skicka den här loopen till $platforms också?';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return 'Posta en gång, syns på $platform också.';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return 'Skickas automatiskt till $platforms.';
  }

  @override
  String get userSearchNoResults => 'Inga användare hittades';

  @override
  String get userPickerFilterByNameHint => 'Filtrera efter namn...';

  @override
  String get userPickerSearchByNameHint => 'Sök efter namn...';

  @override
  String get userPickerClearSearchSemantics => 'Rensa sökning';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$name har redan lagts till';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return 'Välj $name';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return 'Ta bort $name';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'Ditt crew finns där ute';

  @override
  String get userPickerEmptyFollowListBody =>
      'Följ personer du vibbar med. När de följer tillbaka kan ni samarbeta.';

  @override
  String get userPickerGoBack => 'Gå tillbaka';

  @override
  String get userPickerTypeNameToSearch => 'Skriv ett namn för att söka';

  @override
  String get userPickerUnavailable =>
      'Användarsökning är inte tillgänglig. Försök igen senare.';

  @override
  String get userPickerSearchFailedTryAgain =>
      'Sökningen misslyckades. Försök igen.';

  @override
  String get forgotPasswordTitle => 'Återställ lösenord';

  @override
  String get forgotPasswordDescription =>
      'Ange din e-postadress så skickar vi en länk för att återställa ditt lösenord.';

  @override
  String get forgotPasswordEmailLabel => 'E-postadress';

  @override
  String get forgotPasswordCancel => 'Avbryt';

  @override
  String get forgotPasswordSendLink => 'E-posta återställningslänk';

  @override
  String get ageVerificationContentWarning => 'Innehållsvarning';

  @override
  String get ageVerificationTitle => 'Åldersverifiering';

  @override
  String get ageVerificationAdultDescription =>
      'Det här innehållet har flaggats som potentiellt innehållande vuxenmaterial. Du måste vara 18 eller äldre för att se det.';

  @override
  String get ageVerificationCreationDescription =>
      'För att använda kameran och skapa innehåll måste du vara minst 16 år gammal.';

  @override
  String get ageVerificationAdultQuestion => 'Är du 18 år eller äldre?';

  @override
  String get ageVerificationCreationQuestion => 'Är du 16 år eller äldre?';

  @override
  String get ageVerificationNo => 'Nej';

  @override
  String get ageVerificationYes => 'Ja';

  @override
  String get navHome => 'Hem';

  @override
  String get navExplore => 'Upptäck';

  @override
  String get navInbox => 'Inkorg';

  @override
  String get navProfile => 'Profil';

  @override
  String get navProfileLongPressHint => 'Rapportera en bugg';

  @override
  String get navMyProfile => 'Min profil';

  @override
  String get navNotifications => 'Aviseringar';

  @override
  String get navOpenCamera => 'Öppna kamera';

  @override
  String get navExploreClassics => 'Klassiker';

  @override
  String get navExploreTrending => 'Trendar';

  @override
  String get navExploreForYou => 'För dig';

  @override
  String get navExploreLists => 'Listor';

  @override
  String get routeErrorTitle => 'Fel';

  @override
  String get routeInvalidHashtag => 'Ogiltig hashtag';

  @override
  String get routeInvalidConversationId => 'Ogiltigt konversations-ID';

  @override
  String get routeInvalidRequestId => 'Ogiltigt förfrågans-ID';

  @override
  String get routeInvalidListId => 'Ogiltigt list-ID';

  @override
  String get routeInvalidUserId => 'Ogiltigt användar-ID';

  @override
  String get routeInvalidVideoId => 'Ogiltigt video-ID';

  @override
  String get routeInvalidSoundId => 'Ogiltigt ljud-ID';

  @override
  String get routeInvalidQuestion => 'Ogiltig frågelänk';

  @override
  String get routeInvalidCategory => 'Ogiltig kategori';

  @override
  String get routeNoVideosToDisplay => 'Inga videor att visa';

  @override
  String get routeGoHome => 'Till startsidan';

  @override
  String get routeInvalidProfileId => 'Ogiltigt profil-ID';

  @override
  String get routeUnknownPath => 'Den sidan finns inte i appen.';

  @override
  String get routeDefaultListName => 'Lista';

  @override
  String get supportTitle => 'Supportcenter';

  @override
  String get supportContactSupport => 'Kontakta support';

  @override
  String get supportAppealEmailSubject => 'Överklagande av kontobeslut';

  @override
  String get supportAppealEmailBody =>
      'Jag vill att ni omprövar beslutet om mitt konto.\n\nMitt användarnamn (valfritt)\n\nVad som hände';

  @override
  String get supportContactSupportSubtitle =>
      'Starta en konversation eller visa tidigare meddelanden';

  @override
  String get supportReportBug => 'Rapportera en bugg';

  @override
  String get supportReportBugSubtitle => 'Tekniska problem med appen';

  @override
  String get supportRequestFeature => 'Begär en funktion';

  @override
  String get supportRequestFeatureSubtitle =>
      'Föreslå en förbättring eller ny funktion';

  @override
  String get supportSaveLogs => 'Spara loggar';

  @override
  String get supportSaveLogsSubtitle =>
      'Exportera loggar till fil för manuell sändning';

  @override
  String get supportClearLogs => 'Rensa loggar';

  @override
  String get supportClearLogsSubtitle => 'Rensa insamlade loggar och börja om';

  @override
  String get supportClearLogsConfirmTitle => 'Rensa insamlade loggar?';

  @override
  String get supportClearLogsConfirmButton => 'Rensa';

  @override
  String get supportLogsCleared => 'Loggar rensade';

  @override
  String get supportFaq => 'FAQ';

  @override
  String get supportFaqSubtitle => 'Vanliga frågor och svar';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle =>
      'Hjälper föräldrar och tonåringar att bygga sunda vanor online';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle => 'Så hanterar vi konton utifrån ålder';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle => 'Läs om verifiering och äkthet';

  @override
  String get supportLoginRequired => 'Logga in för att kontakta supporten';

  @override
  String get supportExportingLogs => 'Exporterar loggar...';

  @override
  String get supportExportLogsFailed => 'Kunde inte exportera loggar';

  @override
  String get supportNoLogsToExport =>
      'Inga loggar ännu — de börjar om varje gång appen startas. Återskapa problemet och kom sedan tillbaka utan att starta om appen.';

  @override
  String get supportExportLogsUnconfirmed =>
      'Loggar överlämnade. Kolla appen du delade dem till.';

  @override
  String supportLogsSavedTo(String path) {
    return 'Loggar sparade i $path';
  }

  @override
  String get supportRevealLogsAction => 'Visa i mapp';

  @override
  String get supportCouldNotOpenMessages =>
      'Kunde inte öppna supportmeddelanden';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return 'Kunde inte öppna $pageName';
  }

  @override
  String get reportWhyReporting => 'Varför rapporterar du det här innehållet?';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Divine agerar på innehållsrapporter inom 24 timmar genom att ta bort innehållet och stänga av användaren som tillhandahöll det felaktiga innehållet.';

  @override
  String get reportPrivateNotice =>
      'Den här rapporten går privat till modereringsteamet på Divine. Den publiceras inte.';

  @override
  String get reportIncludeMessageTitle => 'Ta med det här meddelandet';

  @override
  String get reportIncludeMessageDescription =>
      'Modereringsteamet på Divine får se det. Det förblir privat och publiceras inte.';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'Meddelandet är för långt för att tas med. Avmarkera ”$optionTitle” och försök igen.';
  }

  @override
  String get reportDetailsTooLong =>
      'Dina detaljer är för långa för att skickas. Korta ner dem och försök igen.';

  @override
  String get reportBlockUser => 'Blockera den här användaren';

  @override
  String get reportCancel => 'Avbryt';

  @override
  String get reportSubmit => 'Rapportera';

  @override
  String get reportSelectReason =>
      'Välj en anledning för att rapportera det här innehållet';

  @override
  String get reportOtherRequiresDetails =>
      'Beskriv problemet när du väljer Övrigt';

  @override
  String get reportDetailsRequired => 'Beskriv problemet';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      'Endast text – foton och GIF-bilder kan inte bifogas här.';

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
  String get reportReasonSpam => 'Skräppost eller ovälkommet innehåll';

  @override
  String get reportReasonSpamSubtitle => 'Oönskat eller repetitivt innehåll';

  @override
  String get reportReasonImpersonation => 'Utger sig för någon annan';

  @override
  String get reportReasonImpersonationSubtitle =>
      'Utger sig för att vara någon annan';

  @override
  String get reportReasonHarassment => 'Trakasserier, mobbning eller hot';

  @override
  String get reportReasonHarassmentSubtitle =>
      'Skadliga och oönskade svar eller omnämnanden';

  @override
  String get reportReasonViolence => 'Våldsamt eller extremistiskt innehåll';

  @override
  String get reportReasonViolenceSubtitle =>
      'Våldsamt, extremistiskt eller skadligt innehåll';

  @override
  String get reportReasonSexualContent => 'Sexuellt eller vuxeninnehåll';

  @override
  String get reportReasonSexualContentSubtitle =>
      'Nakenhet, porr eller explicit innehåll';

  @override
  String get reportReasonCopyright => 'Upphovsrättsbrott';

  @override
  String get reportReasonCopyrightSubtitle =>
      'Otillåten användning av immateriella rättigheter';

  @override
  String get reportReasonFalseInfo => 'Felaktig information';

  @override
  String get reportReasonFalseInfoSubtitle =>
      'Vilseledande eller falska påståenden';

  @override
  String get reportReasonChildSafety => 'Brott mot barns säkerhet';

  @override
  String get reportReasonChildSafetySubtitle =>
      'Allmänna farhågor om minderårigas säkerhet';

  @override
  String get reportReasonCsam => 'Sexuella övergrepp mot barn';

  @override
  String get reportReasonCsamSubtitle =>
      'Innehåll som skildrar sexuella övergrepp mot minderåriga';

  @override
  String get reportReasonUnderageUser => 'Användaren verkar vara under 16';

  @override
  String get reportReasonUnderageUserSubtitle =>
      'Kontoinnehavaren verkar vara minderårig';

  @override
  String get reportReasonAiGenerated => 'AI-genererat innehåll';

  @override
  String get reportReasonAiGeneratedSubtitle =>
      'Misstänkt AI-genererat innehåll';

  @override
  String get reportReasonOther => 'Annat policybrott';

  @override
  String get reportReasonOtherSubtitle => 'Överträdelser som inte listas ovan';

  @override
  String get reportFailed => 'Kunde inte rapportera innehåll. Försök igen.';

  @override
  String get reportReceivedTitle => 'Anmälan sparad';

  @override
  String get reportReceivedThankYou =>
      'Tack för att du hjälper till att hålla Divine säkert.';

  @override
  String get reportReceivedReviewNotice =>
      'Vi skickar den automatiskt när du är ansluten. Vårt team granskar din rapport och vidtar lämpliga åtgärder. Du kan få uppdateringar via direktmeddelande.';

  @override
  String get reportContactModeration => 'Meddela modereringsteamet';

  @override
  String get reportLearnMoreAt => 'Läs mer på';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => 'Stäng';

  @override
  String listVideoCount(int count) {
    return '$count videor';
  }

  @override
  String listByAuthor(String name) {
    return 'av $name';
  }

  @override
  String get listDone => 'Klar';

  @override
  String get listErrorLoading => 'Fel vid inläsning av listor';

  @override
  String get listCreateNewList => 'Skapa ny lista';

  @override
  String get listTypeSheetTitle => 'Ny lista';

  @override
  String get listTypeVideoList => 'Videolista';

  @override
  String get listTypePeopleList => 'Personlista';

  @override
  String get listNewPeopleList => 'Ny personlista';

  @override
  String get listNameLabel => 'Listnamn';

  @override
  String get listDescriptionLabel => 'Beskrivning (valfritt)';

  @override
  String get listPrivateListSubtitle =>
      'Videorna förblir privata. Namn, beskrivning, taggar och omslag förblir synliga.';

  @override
  String get listVisibilityPublic => 'Offentlig';

  @override
  String get listVisibilityPrivate => 'Privat';

  @override
  String get profileListsEmpty =>
      'Inga listor än. Skapa en för looparna du vill hålla ihop.';

  @override
  String get seriesCoverLabel => 'Omslag';

  @override
  String get seriesCoverPickerTitle => 'Välj ett omslag';

  @override
  String get seriesEditInfoAction => 'Redigera serieinfo';

  @override
  String get seriesNameLabel => 'Serienamn';

  @override
  String get seriesMakePublicSubtitle => 'Låt andra se den här serien';

  @override
  String get seriesSaveVideoAction => 'Spara som en video';

  @override
  String get seriesSaveVideoBody =>
      'Alla dina avsnitt efter varandra, i en video.';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return 'Just nu är bara $available av $total avsnitt tillgängliga. De andra kommer inte med i videon.';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'Laddar ner avsnitt: $done av $total';
  }

  @override
  String get seriesSaveVideoJoining => 'Sätter ihop dina avsnitt';

  @override
  String get seriesSaveVideoKeepOpen => 'Håll Divine öppet tills det är klart.';

  @override
  String get seriesSaveVideoDownloadFailed =>
      'Det gick inte att ladda ner alla avsnitt. Kolla anslutningen och försök igen.';

  @override
  String get seriesSaveVideoFailed =>
      'Det gick inte att spara din serie som en video. Försök igen.';

  @override
  String get seriesEditVideoAction => 'Redigera innan du sparar';

  @override
  String get seriesEditVideoPreparing => 'Förbereder dina avsnitt';

  @override
  String get seriesEditVideoFailed =>
      'Det gick inte att öppna din serie i redigeraren. Försök igen.';

  @override
  String get seriesDeleteAction => 'Ta bort serie';

  @override
  String get seriesDeleteConfirmTitle => 'Ta bort serien?';

  @override
  String get seriesDeleteConfirmBody =>
      'Detta tar bort serien från relerna. Videorna i serien tas inte bort.';

  @override
  String get seriesDeleteFailed => 'Kunde inte ta bort serien';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      'När du sparar tas omslaget du valde bort. Bara du kan se avsnittslistan. Namn, beskrivning och taggar förblir synliga.';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      'När du sparar tas omslaget du valde bort. Avsnittslistan krypteras så att bara du kan se den. Namn, beskrivning och taggar förblir synliga, och redan delade kopior kan finnas kvar.';

  @override
  String get seriesEditTitle => 'Redigera serien';

  @override
  String get listEditTitle => 'Redigera lista';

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
  String get listShareButton => 'Dela';

  @override
  String get listManageButton => 'Hantera';

  @override
  String get peopleListsManagePeopleButton => 'Hantera personer';

  @override
  String get listShareFailed => 'Kunde inte dela listan. Försök igen.';

  @override
  String get listSave => 'Spara';

  @override
  String get listContinue => 'Fortsätt';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed => 'Kunde inte uppdatera listan. Försök igen.';

  @override
  String get listMakePrivateTitle => 'Göra listan privat?';

  @override
  String get listMakePrivateWarning =>
      'Videorna krypteras så att bara du kan se dem. Namn, beskrivning, taggar och omslag förblir synliga, och redan delade kopior kan finnas kvar.';

  @override
  String get listMakePublicTitle => 'Göra listan offentlig?';

  @override
  String get listMakePublicWarning =>
      'Alla med länken kan se listan och dess videor.';

  @override
  String listShareSubject(String name) {
    return '$name på Divine';
  }

  @override
  String get listCreate => 'Skapa';

  @override
  String get listCreateFailed => 'Kunde inte skapa listan';

  @override
  String get keyManagementTitle => 'Nostr-nycklar';

  @override
  String get keyManagementWhatAreKeys => 'Vad är Nostr-nycklar?';

  @override
  String get keyManagementExplanation =>
      'Din Nostr-identitet är ett kryptografiskt nyckelpar:\n\n• Din publika nyckel (npub) är som ditt användarnamn – dela den fritt\n• Din privata nyckel (nsec) är som ditt lösenord – håll den hemlig!\n\nDin nsec låter dig nå ditt konto i vilken Nostr-app som helst.';

  @override
  String get keyManagementImportTitle => 'Importera befintlig nyckel';

  @override
  String get keyManagementImportSubtitle =>
      'Har du redan ett Nostr-konto? Klistra in din privata nyckel (nsec) för att nå det här.';

  @override
  String get keyManagementImportButton => 'Importera nyckel';

  @override
  String get keyManagementImportWarning =>
      'Detta ersätter din nuvarande nyckel!';

  @override
  String get keyManagementBackupTitle => 'Säkerhetskopiera din nyckel';

  @override
  String get keyManagementBackupSubtitle =>
      'Spara din privata nyckel (nsec) för att använda ditt konto i andra Nostr-appar.';

  @override
  String get keyManagementCopyNsec => 'Kopiera min privata nyckel (nsec)';

  @override
  String get keyManagementNeverShare => 'Dela aldrig din nsec med någon!';

  @override
  String get keyManagementKeycastRemoteSigning =>
      'Din nyckel finns hos Divines inloggningstjänst, inte på den här enheten. Bekräfta ditt lösenord så hämtar vi den.';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      'Din nyckel förvaras av Divines inloggningstjänst. Ange kontots lösenord så hämtar vi den.';

  @override
  String get keyManagementKeycastCopyKey => 'Kopiera nyckel';

  @override
  String get keyManagementKeycastCopyBlocked =>
      'Din enhet blockerade kopieringen, så din nyckel hamnade inte i urklipp.';

  @override
  String get keyManagementKeycastWrongPassword =>
      'Lösenordet stämmer inte. Försök igen.';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      'För många försök. Stäng det här och börja om.';

  @override
  String get keyManagementKeycastRateLimited =>
      'För många nyckelförfrågningar. Vänta några minuter och försök igen.';

  @override
  String get keyManagementKeycastSignInAgain =>
      'Din session har gått ut. Logga in igen för att kopiera nyckeln.';

  @override
  String get keyManagementKeycastEmailUnverified =>
      'Bekräfta din e-postadress innan du kopierar nyckeln.';

  @override
  String get keyManagementKeycastDenied =>
      'Divine sköter nycklarna för det här kontot, så de kan inte kopieras här.';

  @override
  String get keyManagementKeycastNoKey =>
      'Det finns ingen nyckel registrerad för det här kontot.';

  @override
  String get keyManagementKeycastGenericFailure =>
      'Inloggningstjänsten kunde inte nås. Försök igen.';

  @override
  String get keyManagementRestrictedTitle => 'Dina nycklar hanteras av Divine';

  @override
  String get keyManagementRestrictedBody =>
      'För att hålla ditt konto säkert går det inte att säkerhetskopiera nyckeln eller importera en annan nyckel här.';

  @override
  String get keyManagementPasteKey => 'Klistra in din privata nyckel';

  @override
  String get keyManagementInvalidFormat =>
      'Ogiltigt nyckelformat. Måste börja med \"nsec1\"';

  @override
  String get keyManagementConfirmImportTitle => 'Importera den här nyckeln?';

  @override
  String get keyManagementConfirmImportBody =>
      'Detta ersätter din nuvarande identitet med den importerade.\n\nDin nuvarande nyckel går förlorad om du inte säkerhetskopierade den först.';

  @override
  String get keyManagementImportConfirm => 'Importera';

  @override
  String get keyManagementImportSuccess => 'Nyckeln importerades!';

  @override
  String get keyManagementImportFailed =>
      'Kunde inte importera nyckeln. Försök igen.';

  @override
  String get keyManagementExportSuccess =>
      'Privat nyckel kopierad till urklipp!\n\nFörvara den på ett säkert ställe.';

  @override
  String get keyManagementExportFailed =>
      'Kunde inte exportera nyckeln. Försök igen.';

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
  String get keyManagementYourPublicKeyLabel => 'Din publika nyckel (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => 'Kopiera publik nyckel';

  @override
  String get keyManagementPublicKeyCopied => 'Publik nyckel kopierad';

  @override
  String get saveOriginalSavedToCameraRoll => 'Sparad i kamerarullen';

  @override
  String get saveOriginalShare => 'Dela';

  @override
  String get saveOriginalDone => 'Klar';

  @override
  String get saveOriginalPhotosAccessNeeded => 'Fotoåtkomst behövs';

  @override
  String get saveOriginalPhotosAccessMessage =>
      'För att spara videor, tillåt fotoåtkomst i Inställningar.';

  @override
  String get saveOriginalOpenSettings => 'Öppna inställningar';

  @override
  String get saveOriginalNotNow => 'Inte nu';

  @override
  String get saveOriginalDownloadFailed => 'Nedladdning misslyckades';

  @override
  String get saveOriginalDismiss => 'Avfärda';

  @override
  String get saveOriginalDownloadingVideo => 'Laddar ner video';

  @override
  String get saveOriginalSavingToCameraRoll => 'Sparar i kamerarullen';

  @override
  String get saveOriginalFetchingVideo => 'Hämtar videon från nätverket...';

  @override
  String get saveOriginalSavingVideo =>
      'Sparar originalvideon i din kamerarulle...';

  @override
  String get soundTitle => 'Ljud';

  @override
  String get soundOriginalSound => 'Originalljud';

  @override
  String get soundSourceVideo => 'Källvideo';

  @override
  String get soundNoVideosYet => 'Inga videor än';

  @override
  String get soundBeFirstToUse => 'Var först med att använda det här ljudet!';

  @override
  String get soundFailedToLoadVideos => 'Kunde inte läsa in videor';

  @override
  String get soundRetry => 'Försök igen';

  @override
  String get soundVideosUnavailable => 'Videor otillgängliga';

  @override
  String get soundCouldNotLoadDetails => 'Kunde inte läsa in videodetaljer';

  @override
  String get soundPreview => 'Förhandsvisning';

  @override
  String get soundStop => 'Stoppa';

  @override
  String get soundUseSound => 'Använd ljud';

  @override
  String get soundNoVideoCount => 'Inga videor än';

  @override
  String get soundOneVideo => '1 video';

  @override
  String soundVideoCount(int count) {
    return '$count videor';
  }

  @override
  String get soundUnableToPreview =>
      'Kan inte förhandsvisa ljud – inget ljud tillgängligt';

  @override
  String get soundPreviewFailed =>
      'Kunde inte spela förhandsvisning. Försök igen.';

  @override
  String get soundViewSource => 'Visa källa';

  @override
  String get soundCreditEdited => 'redigerad';

  @override
  String get soundCloseTooltip => 'Stäng';

  @override
  String get legalTitle => 'Juridik';

  @override
  String get legalTermsOfService => 'Användarvillkor';

  @override
  String get legalTermsOfServiceSubtitle => 'Användningsvillkor';

  @override
  String get legalPrivacyPolicy => 'Integritetspolicy';

  @override
  String get legalPrivacyPolicySubtitle => 'Hur vi hanterar dina data';

  @override
  String get legalSafetyStandards => 'Säkerhetsstandarder';

  @override
  String get legalSafetyStandardsSubtitle => 'Communityriktlinjer och säkerhet';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => 'Upphovsrätt och borttagningspolicy';

  @override
  String get legalOpenSourceLicenses => 'Öppen källkod-licenser';

  @override
  String get legalOpenSourceLicensesSubtitle =>
      'Tillskrivningar till tredjepartspaket';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return 'Kunde inte öppna $pageName';
  }

  @override
  String get categoryAction => 'Action';

  @override
  String get categoryAdventure => 'Äventyr';

  @override
  String get categoryAnimals => 'Djur';

  @override
  String get categoryAnimation => 'Animation';

  @override
  String get categoryArchitecture => 'Arkitektur';

  @override
  String get categoryArt => 'Konst';

  @override
  String get categoryAutomotive => 'Bilar';

  @override
  String get categoryAwardShow => 'Prisutdelning';

  @override
  String get categoryAwards => 'Priser';

  @override
  String get categoryBaseball => 'Baseball';

  @override
  String get categoryBasketball => 'Basket';

  @override
  String get categoryBeauty => 'Skönhet';

  @override
  String get categoryBeverage => 'Dryck';

  @override
  String get categoryCars => 'Bilar';

  @override
  String get categoryCelebration => 'Firande';

  @override
  String get categoryCelebrities => 'Kändisar';

  @override
  String get categoryCelebrity => 'Kändis';

  @override
  String get categoryCityscape => 'Stadsbild';

  @override
  String get categoryComedy => 'Komedi';

  @override
  String get categoryConcert => 'Konsert';

  @override
  String get categoryCooking => 'Matlagning';

  @override
  String get categoryCostume => 'Kostym';

  @override
  String get categoryCrafts => 'Hantverk';

  @override
  String get categoryCrime => 'Brott';

  @override
  String get categoryCulture => 'Kultur';

  @override
  String get categoryDance => 'Dans';

  @override
  String get categoryDiy => 'Gör det själv';

  @override
  String get categoryDrama => 'Drama';

  @override
  String get categoryEducation => 'Utbildning';

  @override
  String get categoryEmotional => 'Känslosam';

  @override
  String get categoryEmotions => 'Känslor';

  @override
  String get categoryEntertainment => 'Underhållning';

  @override
  String get categoryEvent => 'Event';

  @override
  String get categoryFamily => 'Familj';

  @override
  String get categoryFans => 'Fans';

  @override
  String get categoryFantasy => 'Fantasy';

  @override
  String get categoryFashion => 'Mode';

  @override
  String get categoryFestival => 'Festival';

  @override
  String get categoryFilm => 'Film';

  @override
  String get categoryFitness => 'Träning';

  @override
  String get categoryFood => 'Mat';

  @override
  String get categoryFootball => 'Amerikansk fotboll';

  @override
  String get categoryFurniture => 'Möbler';

  @override
  String get categoryGaming => 'Gaming';

  @override
  String get categoryGolf => 'Golf';

  @override
  String get categoryGrooming => 'Skötsel';

  @override
  String get categoryGuitar => 'Gitarr';

  @override
  String get categoryHalloween => 'Halloween';

  @override
  String get categoryHealth => 'Hälsa';

  @override
  String get categoryHockey => 'Hockey';

  @override
  String get categoryHoliday => 'Semester';

  @override
  String get categoryHome => 'Hem';

  @override
  String get categoryHomeImprovement => 'Renovering';

  @override
  String get categoryHorror => 'Skräck';

  @override
  String get categoryHospital => 'Sjukhus';

  @override
  String get categoryHumor => 'Humor';

  @override
  String get categoryInteriorDesign => 'Inredning';

  @override
  String get categoryInterview => 'Intervju';

  @override
  String get categoryKids => 'Barn';

  @override
  String get categoryLifestyle => 'Livsstil';

  @override
  String get categoryMagic => 'Magi';

  @override
  String get categoryMakeup => 'Smink';

  @override
  String get categoryMedical => 'Medicin';

  @override
  String get categoryMusic => 'Musik';

  @override
  String get categoryMystery => 'Mysterium';

  @override
  String get categoryNature => 'Natur';

  @override
  String get categoryNews => 'Nyheter';

  @override
  String get categoryOutdoor => 'Utomhus';

  @override
  String get categoryParty => 'Fest';

  @override
  String get categoryPeople => 'Människor';

  @override
  String get categoryPerformance => 'Uppträdande';

  @override
  String get categoryPets => 'Husdjur';

  @override
  String get categoryPolitics => 'Politik';

  @override
  String get categoryPrank => 'Skämt';

  @override
  String get categoryPranks => 'Skämt';

  @override
  String get categoryRealityShow => 'Reality-show';

  @override
  String get categoryRelationship => 'Relation';

  @override
  String get categoryRelationships => 'Relationer';

  @override
  String get categoryRomance => 'Romantik';

  @override
  String get categorySchool => 'Skola';

  @override
  String get categoryScienceFiction => 'Science fiction';

  @override
  String get categorySelfie => 'Selfie';

  @override
  String get categoryShopping => 'Shopping';

  @override
  String get categorySkateboarding => 'Skateboard';

  @override
  String get categorySkincare => 'Hudvård';

  @override
  String get categorySoccer => 'Fotboll';

  @override
  String get categorySocialGathering => 'Sammankomst';

  @override
  String get categorySocialMedia => 'Sociala medier';

  @override
  String get categorySports => 'Sport';

  @override
  String get categoryTalkShow => 'Talkshow';

  @override
  String get categoryTech => 'Tech';

  @override
  String get categoryTechnology => 'Teknologi';

  @override
  String get categoryTelevision => 'TV';

  @override
  String get categoryToys => 'Leksaker';

  @override
  String get categoryTransportation => 'Transport';

  @override
  String get categoryTravel => 'Resor';

  @override
  String get categoryUrban => 'Urbant';

  @override
  String get categoryViolence => 'Våld';

  @override
  String get categoryVlog => 'Vlogg';

  @override
  String get categoryVlogging => 'Vloggning';

  @override
  String get categoryWrestling => 'Brottning';

  @override
  String get profileSetupUploadStaged =>
      'Uppladdad — tryck på Spara för att tillämpa';

  @override
  String inboxBlockedUser(String displayName) {
    return '$displayName blockerad';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return '$displayName avblockerad';
  }

  @override
  String get inboxRemovedConversation => 'Konversation borttagen';

  @override
  String get inboxRestorePausedTitle =>
      'Vissa chattar har inte återställts klart';

  @override
  String get conversationRestorePausedTitle =>
      'Den här chatten har inte återställts klart';

  @override
  String get inboxRestoreRetryAction => 'Försök igen';

  @override
  String get inboxRestoringMessages => 'Återställer dina meddelanden…';

  @override
  String get inboxEmptyTitle => 'Inga meddelanden än';

  @override
  String get inboxEmptySubtitle => '+-knappen bits inte.';

  @override
  String get inboxLoadErrorTitle => 'Meddelandena kunde inte laddas';

  @override
  String get inboxLoadErrorSubtitle => 'Kolla din anslutning och försök igen.';

  @override
  String get inboxFilterAll => 'Alla';

  @override
  String get inboxFilterUnread => 'Olästa';

  @override
  String get dmBlockedThreadTitle => 'Du blockerade det här kontot';

  @override
  String get dmBlockedThreadBody =>
      'Meddelandena stannar kvar så att du kan läsa dem eller ta en skärmbild. Häv blockeringen för att svara.';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return 'Du blockerade $name';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Du blockerade $count personer här',
      one: 'Du blockerade $count person här',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'Meddelandena stannar kvar så att du kan läsa dem eller ta en skärmbild. Häv blockeringen via deras profil för att svara.';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Deras meddelanden är dolda här. De kan fortfarande se det du skickar.',
      one: 'Den här personens meddelanden är dolda här. Personen kan fortfarande se det du skickar.',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Starta en ny chatt utan dem',
      one: 'Ny chatt utan den här personen',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => 'Dolt meddelande';

  @override
  String get dmHiddenMessageShowAction => 'Visa';

  @override
  String get dmUnresolvedThreadTitle =>
      'Det gick inte att läsa in den här konversationen';

  @override
  String get dmUnresolvedThreadBody =>
      'Gå tillbaka och öppna den igen. Du kan svara så snart den har laddats.';

  @override
  String get inboxFilterBlocked => 'Blockerade';

  @override
  String get inboxBlockedEmptyTitle => 'Inga blockerade chattar';

  @override
  String get inboxBlockedEmptySubtitle => 'Konton du blockerar visas här.';

  @override
  String get inboxBlockedNoMessages => 'Inga meddelanden';

  @override
  String get inboxUnreadEmptyTitle => 'Du är helt ikapp';

  @override
  String get inboxUnreadEmptySubtitle => 'Inga olästa meddelanden just nu.';

  @override
  String get inboxSearchHint => 'Sök meddelanden';

  @override
  String get inboxSupportRowTitle => 'Divine-moderering';

  @override
  String get inboxSupportRowSubtitle =>
      'Buggar, moderering, kontofrågor – vi lyssnar.';

  @override
  String get inboxSearchEmptyTitle => 'Inga träffar';

  @override
  String get inboxSearchEmptySubtitle => 'Prova ett annat namn eller ord.';

  @override
  String inboxActionReport(String displayName) {
    return 'Rapportera $displayName';
  }

  @override
  String inboxActionBlock(String displayName) {
    return 'Blockera $displayName';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return 'Avblockera $displayName';
  }

  @override
  String get inboxActionRemove => 'Ta bort konversation';

  @override
  String get inboxRemoveConfirmTitle => 'Ta bort konversation?';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return 'Det här tar bort din konversation med $displayName från din inkorg. Om personen skriver till dig igen startar en ny konversation.';
  }

  @override
  String get inboxRemoveConfirmConfirm => 'Ta bort';

  @override
  String get inboxCollabInviteCardTitle => 'Inbjudan att samarbeta';

  @override
  String get inboxCollabInviteCardUntitledVideo => 'Video utan titel';

  @override
  String get clickableTextViewVideoLink => 'Visa video';

  @override
  String get messageExternalLinkDialogTitle => 'Öppna extern länk?';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'Den här länken går till en extern webbplats och kanske inte är säker:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => 'Öppna';

  @override
  String get inboxCollabInviteCoPostButton => 'Sampublicera';

  @override
  String get inboxCollabInviteNotMineButton => 'Inte min';

  @override
  String get inboxCollabInvitePreviewTitle => 'Inbjudan att sampublicera';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return 'Inbjudan att sampublicera från $displayName';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      'Sampublicering lägger till den här videon på din tidslinje som ett samarbete.';

  @override
  String get inboxCollabInviteAcceptedStatus => 'Accepterad';

  @override
  String get inboxCollabInviteIgnoredStatus => 'Ignorerad';

  @override
  String get inboxCollabInviteAcceptError =>
      'Det gick inte att acceptera. Försök igen.';

  @override
  String get inboxCollabInviteSentStatus => 'Inbjudan skickad';

  @override
  String get inboxSharedVideoPreview => 'Delade en video';

  @override
  String get inboxFileMessageFile => 'Fil';

  @override
  String get inboxFileMessagePhoto => 'Foto';

  @override
  String get inboxFileMessageUnopenable => 'Divine kan inte öppna det här än.';

  @override
  String get inboxFilePreviewFile => 'Skickade en fil';

  @override
  String get inboxFilePreviewPhoto => 'Skickade ett foto';

  @override
  String get inboxFilePreviewVideo => 'Skickade en video';

  @override
  String get inboxFilePreviewAudio => 'Skickade ett ljudmeddelande';

  @override
  String get inboxVoiceMessageLabel => 'Röstmeddelande';

  @override
  String get inboxVoiceMessagePlay => 'Spela upp röstmeddelandet';

  @override
  String get inboxVoiceMessagePause => 'Pausa röstmeddelandet';

  @override
  String get inboxVoiceMessageLoading => 'Läser in röstmeddelandet';

  @override
  String get inboxVoiceMessagePosition => 'Position i röstmeddelandet';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$position av $duration';
  }

  @override
  String get inboxVoiceMessageFailed =>
      'Det gick inte att läsa in röstmeddelandet. Tryck på spela upp för att försöka igen.';

  @override
  String get inboxVoiceMessageGone =>
      'Det här röstmeddelandet är inte längre tillgängligt.';

  @override
  String get inboxVoiceMessageUnplayable =>
      'Det här röstmeddelandet kan inte spelas upp här.';

  @override
  String get inboxConversationCollabInvitePreview => 'Inbjudan att samarbeta';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return 'Du har bjudits in att samarbeta på $title: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return 'Du har bjudits in att samarbeta på en video: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count samarbetsinbjudningar skickades inte.',
      one: '1 samarbetsinbjudan skickades inte.',
    );
    return 'Videon publicerades, men $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      'Vi kunde inte se vem den här konversationen är med. Öppna den igen från inkorgen.';

  @override
  String get dmSendBlockedMessage =>
      'Du kan bara skicka meddelanden till officiella Divine-konton';

  @override
  String get dmSendBlockedRetiredMessage =>
      'Ingen läser den här konversationen. Skriv till Divine Moderation i stället.';

  @override
  String get dmDeleteRefusedMessage => 'Det gick inte att radera för alla.';

  @override
  String get dmDeleteRefusedDetails =>
      'Vissa personer kan fortfarande se det här meddelandet.';

  @override
  String get dmRetiredThreadClosedTitle => 'Den här konversationen är stängd.';

  @override
  String get dmFormerModerationAccountName => 'Tidigare modereringskonto';

  @override
  String get dmNoteToSelfName => 'Jag';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'Det här meddelandet från Divine Moderation kan inte tas bort.';

  @override
  String get dmRetiredThreadClosedBody =>
      'Vi har flyttat Divine Moderation till ett nytt konto. Det här kontot läser ingen längre.';

  @override
  String get dmRetiredThreadOpenSupport => 'Skriv till Divine Moderation';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'Meddelandet kunde inte skickas';

  @override
  String get dmResendFailedMessage => 'Kunde fortfarande inte skickas';

  @override
  String get dmSendFailedSubtitle => 'Skicka det igen nu, eller sluta försöka.';

  @override
  String get dmSendFailedRetry => 'Försök igen';

  @override
  String get dmSendPartialMessage =>
      'Skickat, men inte synkat till dina andra enheter';

  @override
  String get dmConversationLoadError =>
      'Det gick inte att läsa in meddelandena';

  @override
  String get dmConversationTyping => 'Skriver…';

  @override
  String get dmMessageInputHint => 'Säg något…';

  @override
  String get dmMessageBubbleSentHint => 'Skickat meddelande';

  @override
  String get dmMessageBubbleReceivedHint => 'Mottaget meddelande';

  @override
  String get dmMessageBubbleLongPressHint => 'Meddelandeåtgärder';

  @override
  String get dmMessageBubbleFailedTapHint =>
      'Skicka om eller radera det här meddelandet';

  @override
  String get dmMessageActionCopyText => 'Kopiera text';

  @override
  String get dmMessageActionCopyVideoUrl => 'Kopiera video-URL';

  @override
  String get dmMessageActionDeleteForEveryone => 'Ta bort för alla';

  @override
  String get dmMessageActionReport => 'Rapportera';

  @override
  String get dmMessageActionRetrySend => 'Skicka igen';

  @override
  String get dmMessageActionCancelSend => 'Sluta försöka';

  @override
  String get dmReactionAddCustomA11yLabel => 'Lägg till egen emojireaktion';

  @override
  String dmReelReplyComposerHint(String name) {
    return 'Meddela $name…';
  }

  @override
  String get dmReelReplyComposerHintSelf => 'Svara dig själv…';

  @override
  String get dmReelReplyComposerSemanticLabel => 'Svara på den här reelen';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'Svarade på din fråga: $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return 'Du svarade: $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => 'Svara med en video';

  @override
  String get dmReelReplyViewChat => 'Visa chatt';

  @override
  String get dmReelReplySentAnnouncement => 'Svar skickat';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return 'Reagerade $emoji';
  }

  @override
  String get dmReelReplyFailed => 'Det gick inte att skicka';

  @override
  String get dmReelReplyUnverified =>
      'Det gick inte att bekräfta att det skickades';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'Din reaktion: $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$name reagerade med $emoji';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'Skickar reaktion: $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return 'Din reaktion $emoji kunde inte skickas. Dubbeltryck för att försöka igen';
  }

  @override
  String get dmReactionChipRetryAnnouncement => 'Försöker med reaktionen igen';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      'Slutför borttagningen av din tidigare reaktion innan du lägger till en ny.';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'Reaktioner';

  @override
  String get dmReactionsViewA11yLabel => 'Se vilka som reagerat';

  @override
  String get dmReactionRemoveAction => 'Ta bort';

  @override
  String get dmReactionRetryAction => 'Försök igen';

  @override
  String get dmFormatBold => 'Fet';

  @override
  String get dmFormatItalic => 'Kursiv';

  @override
  String get dmFormatStrikethrough => 'Genomstruken';

  @override
  String get dmFormatCode => 'Kod';

  @override
  String get dmStatusFailed => 'Kunde inte skicka';

  @override
  String get dmStatusNotSentToEveryone => 'Inte skickat till alla';

  @override
  String get dmStatusNotSent => 'Inte skickat';

  @override
  String get inboxConversationActionsSheetLabel => 'Konversationsåtgärder';

  @override
  String inboxConversationTileLabel(String displayName) {
    return 'Konversation med $displayName';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return 'Oläst, konversation med $displayName';
  }

  @override
  String get inboxConversationTileLongPressHint => 'Visa konversationsåtgärder';

  @override
  String get exploreSearchHint => 'Sök...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '$count videor';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'Kunde inte uppdatera prenumerationen. Försök igen.';

  @override
  String get curatedListEmptyTitle => 'Inga videor i den här listan';

  @override
  String get curatedListEmptySubtitle =>
      'Lägg till några videor för att komma igång';

  @override
  String get curatedListLoadingVideos => 'Laddar videor...';

  @override
  String get curatedListFailedToLoad => 'Kunde inte ladda listan';

  @override
  String get curatedListVideoNotAvailable => 'Video inte tillgänglig';

  @override
  String get curatedListActionsTooltip => 'Liståtgärder';

  @override
  String get curatedListDeleteConfirmTitle => 'Ta bort lista?';

  @override
  String get curatedListDeleteConfirmBody =>
      'Detta tar bort listan från relerna. Videorna i listan tas inte bort.';

  @override
  String get curatedListDeletedSnack => 'Listan borttagen';

  @override
  String get curatedListDeleteFailed => 'Kunde inte ta bort listan';

  @override
  String get peopleListsActionsTooltip => 'Liståtgärder';

  @override
  String get listDeleteAction => 'Ta bort lista';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => 'Ta bort lista?';

  @override
  String get peopleListsDeleteConfirmBody =>
      'Detta tar bort listan för alla. Personerna i den slutar du inte följa.';

  @override
  String get peopleListsDeleteFailed => 'Kunde inte ta bort listan';

  @override
  String get commonRetry => 'Försök igen';

  @override
  String get commonSomethingWentWrong => 'Något gick fel';

  @override
  String get commonDelete => 'Radera';

  @override
  String get commonCancel => 'Avbryt';

  @override
  String get commonBack => 'Tillbaka';

  @override
  String get commonReload => 'Ladda om';

  @override
  String get commonClose => 'Stäng';

  @override
  String get commonNotNow => 'Inte nu';

  @override
  String get commonLoading => 'Läser in';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'Det gick inte att uppdatera omslaget. Försök igen.';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement => 'Omslag uppdaterat';

  @override
  String get videoMetadataC2paMissingTitle =>
      'Publicera utan innehållsuppgifter?';

  @override
  String get videoMetadataC2paMissingBody =>
      'Vi kunde inte lägga till innehållsuppgifter i den här videon. Generera om för att försöka igen, eller publicera som den är.';

  @override
  String get videoMetadataC2paMissingNote =>
      'Innehållsuppgifter kräver en internetanslutning.';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'Tjänsten för innehållsintyg svarade inte. Det beror inte på din anslutning.';

  @override
  String get videoMetadataC2paMissingRegenerate => 'Generera om';

  @override
  String get videoMetadataC2paMissingSkip => 'Hoppa över';

  @override
  String get videoMetadataC2paUnavailableTitle =>
      'Inga innehållsuppgifter i den här versionen';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'Den här versionen av Divine kan inte bädda in innehållsuppgifter i dina videor. Du kan ändå publicera dem som vanligt.';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'Installera Divine från Zapstore eller Google Play för att lägga till innehållsuppgifter.';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'Installera Divine från App Store för att lägga till innehållsuppgifter.';

  @override
  String get videoMetadataAnimatedStickersMissingTitle =>
      'Animationen laddades inte ner';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return 'Vi kunde inte ladda ner animationen för $names. Försök igen eller fortsätt med den stilla versionen.';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill =>
      'Använd stilla version';

  @override
  String get videoMetadataLooksMissingTitle => 'Effekten laddades inte ner';

  @override
  String get videoMetadataLooksMissingBody =>
      'Vi kunde inte ladda ner en effekt i den här videon. Försök igen eller fortsätt utan den.';

  @override
  String get videoMetadataLooksMissingLeaveOut => 'Fortsätt utan effekten';

  @override
  String get videoMetadataGenerationFailed => 'Genereringen misslyckades';

  @override
  String get videoMetadataTags => 'Taggar';

  @override
  String get videoMetadataExpiration => 'Utgångsdatum';

  @override
  String get videoMetadataExpirationNotExpire => 'Löper inte ut';

  @override
  String get videoMetadataExpirationOneDay => '1 dag';

  @override
  String get videoMetadataExpirationOneWeek => '1 vecka';

  @override
  String get videoMetadataExpirationOneMonth => '1 månad';

  @override
  String get videoMetadataExpirationOneYear => '1 år';

  @override
  String get videoMetadataExpirationOneDecade => '1 decennium';

  @override
  String get videoMetadataContentWarnings => 'Innehållsvarningar';

  @override
  String get videoEditorStickers => 'Klistermärken';

  @override
  String get trendingTitle => 'Trendande';

  @override
  String get libraryDeleteConfirm => 'Radera';

  @override
  String get libraryWebUnavailableHeadline => 'Biblioteket finns i mobilappen';

  @override
  String get libraryWebUnavailableDescription =>
      'Utkast och klipp sparas på enheten — öppna Divine i mobilen för att hantera dem.';

  @override
  String get librarySeriesGuideTitle => 'Så fungerar serier';

  @override
  String get librarySeriesIntro =>
      'En serie är en samling av dina videor som andra kan titta på i tur och ordning.';

  @override
  String get librarySeriesVisibility =>
      'Seriens namn och beskrivning är offentliga redan innan du lägger till det första avsnittet.';

  @override
  String get librarySeriesAddHelp =>
      'Välj dina publicerade videor i den ordning du vill att de ska spelas upp. Om du flyttar en video till en annan serie tas den bort från den första.';

  @override
  String get librarySeriesPostHelp =>
      'Välj en serie under ”Inläggsdetaljer”. Ett utkast blir ett avsnitt först när du publicerar det.';

  @override
  String get librarySeriesManageHelp =>
      'Tryck på en serie för att redigera uppgifterna om den. Om du tar bort ett avsnitt från en serie finns videon kvar på din profil.';

  @override
  String get librarySeriesOrderHelp =>
      'Dra i de sex prickarna bredvid ett avsnitt för att flytta det. Tryck sedan på bocken för att spara ändringarna. Den första videon är avsnitt 1.';

  @override
  String get librarySeriesSignIn =>
      'Logga in för att skapa och hantera serier.';

  @override
  String get librarySeriesEdit => 'Redigera serie';

  @override
  String get libraryNoDraftsForSeries => 'Inga utkast att lägga till';

  @override
  String get librarySeriesAddDrafts => 'Lägg till utkast';

  @override
  String get libraryTabDrafts => 'Utkast';

  @override
  String get libraryTabClips => 'Klipp';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => 'Från andra';

  @override
  String get libraryScheduledSectionTitle => 'Schemalagda';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return 'Går ut $time';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'Väntar på servern';

  @override
  String get libraryScheduledBadgeFailed => 'Gick inte ut';

  @override
  String get libraryScheduledBadgeUploading => 'Laddar upp';

  @override
  String get libraryScheduledRemoteTitle => 'Schemalagd på en annan enhet';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return 'Fler åtgärder för $title';
  }

  @override
  String get libraryScheduledActionReschedule => 'Ändra tid';

  @override
  String get libraryScheduledActionPublishNow => 'Publicera nu';

  @override
  String get libraryScheduledActionRetry => 'Försök igen';

  @override
  String get libraryScheduledActionCancel => 'Avbryt inlägget';

  @override
  String get libraryScheduledCancelTitle => 'Avbryta det här inlägget?';

  @override
  String get libraryScheduledCancelMessage =>
      'Det går tillbaka till dina utkast. Inget publiceras.';

  @override
  String get libraryScheduledCancelConfirm => 'Ja, avbryt';

  @override
  String get libraryScheduledCancelKeep => 'Behåll';

  @override
  String get libraryScheduledCancelledSnackbar =>
      'Avbrutet. Det ligger i dina utkast igen.';

  @override
  String get libraryScheduledRescheduledSnackbar =>
      'Flyttat till den nya tiden.';

  @override
  String get libraryScheduledPublishedNowSnackbar => 'Publicerat.';

  @override
  String get libraryScheduledRetryQueuedSnackbar => 'Försöker igen.';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar =>
      'För sent – det där gick redan ut.';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'Kunde inte nå relayn. Försök igen om en stund.';

  @override
  String get libraryScheduledActionFailedSnackbar =>
      'Det gick inte. Försök igen.';

  @override
  String get libraryDeleteSelectedClipsTooltip => 'Ta bort valda klipp';

  @override
  String get libraryCloseSemanticLabel => 'Stäng biblioteket';

  @override
  String get libraryStopSelectingClipsSemanticLabel => 'Sluta välja klipp';

  @override
  String get librarySelectClipsSemanticLabel => 'Välj klipp';

  @override
  String get libraryGridSizeLabel => 'Rutnätets storlek';

  @override
  String get libraryDisplayOptionsLabel => 'Sortering och rutnätsstorlek';

  @override
  String get libraryMoreActionsSemanticLabel => 'Fler biblioteksåtgärder';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kolumner',
      one: '1 kolumn',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'Välj';

  @override
  String get librarySortNewestCreation => 'Senast skapade';

  @override
  String get librarySortOldestCreation => 'Äldst skapade';

  @override
  String get librarySortLongestClip => 'Längsta klipp';

  @override
  String get librarySortShortestClip => 'Kortaste klipp';

  @override
  String get librarySortSquareFirst => 'Kvadratiska först';

  @override
  String get librarySortVerticalFirst => 'Vertikala först';

  @override
  String get libraryDeleteClipsWarning => 'Det går inte att ångra.';

  @override
  String get libraryPreparingVideo => 'Förbereder video...';

  @override
  String libraryCreateVideo(int count) {
    return 'Skapa video ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klipp',
      one: '1 klipp',
    );
    return '$_temp0 sparade i $destination';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return '$successCount sparade, $failureCount misslyckades';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return 'Det gick inte att spara till $destination';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return 'Behörighet nekad för $destination';
  }

  @override
  String get libraryGalleryImportLabel => 'Lägg till klipp från ditt galleri';

  @override
  String get libraryGalleryImportExplainerTitle => 'Hämta tillbaka dina klipp';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'Du kan bara hämta tillbaka klipp du har filmat med Divine-kameran. Vi verifierar varje klipp med C2PA först, så att inget annat hamnar bland dina klipp.';

  @override
  String get libraryGalleryImportExplainerButton => 'Välj klipp';

  @override
  String get libraryGalleryImportTitle => 'Lägg till från galleriet';

  @override
  String get libraryGalleryImportItemWaiting => 'Väntar…';

  @override
  String get libraryGalleryImportItemChecking => 'Kollar…';

  @override
  String get libraryGalleryImportItemAdded => 'Tillagt i dina klipp';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary =>
      'Finns redan bland dina klipp';

  @override
  String get libraryGalleryImportItemNotVerified =>
      'Kunde inte bekräfta att det är filmat med Divine';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      'Går inte att kolla just nu. Försök igen senare.';

  @override
  String get libraryGalleryImportDone => 'Klar';

  @override
  String get librarySaveSelectedClipsTooltip =>
      'Spara valda klipp i ditt galleri';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count klipp sparades utan sina bevis och kan därför inte komma tillbaka till dina klipp.',
      one: '1 klipp sparades utan sitt bevis och kan därför inte komma tillbaka till dina klipp.',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => 'Detaljer';

  @override
  String get libraryGallerySaveWarningTitle => 'Sparade utan bevis';

  @override
  String get libraryGallerySaveWarningIntro =>
      'Bara klipp med bevis på att de filmats med Divine kan komma tillbaka från ditt galleri. Kopiorna av de här klippen sparades utan det.';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'Beviset kunde inte läggas till just nu, kanske för att du var offline. Försök igen för att spara en kopia med bevis.';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'Stop motion-klipp består av foton, och de kan inte bära något bevis.';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'Den här versionen av Divine kan inte lägga till bevis i klipp.';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'Det här klippet har inget bevis, och Divine kan inte lägga till det i efterhand.';

  @override
  String get libraryGallerySaveWarningSavedWithProof => 'Sparat med bevis';

  @override
  String get libraryGallerySaveSigning => 'Lägger till bevis i dina klipp…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Sparar klipp $current av $total…',
      one: 'Sparar ditt klipp…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klipp borttagna',
      one: '1 klipp borttaget',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => 'Ångra';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: 'Raderas automatiskt om $daysLeft dagar',
      one: 'Raderas automatiskt i morgon',
      zero: 'Raderas automatiskt i dag',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts => 'Det gick inte att ladda utkast';

  @override
  String get libraryCouldNotLoadClips => 'Det gick inte att ladda klipp';

  @override
  String get libraryOpenErrorDescription =>
      'Något gick fel när biblioteket öppnades. Försök igen.';

  @override
  String get libraryNoDraftsYetTitle => 'Inga utkast än';

  @override
  String get libraryNoDraftsYetSubtitle =>
      'Videor du sparar som utkast visas här';

  @override
  String get libraryNoSavedClipsTitle => 'Inga sparade klipp än';

  @override
  String get libraryNoSavedClipsSubtitle =>
      'Här visas klipp från andra som du sparar.';

  @override
  String get libraryNoClipsYetTitle => 'Inga klipp än';

  @override
  String get libraryNoClipsYetSubtitle => 'Dina inspelade videoklipp visas här';

  @override
  String get libraryDraftDeletedSnackbar => 'Utkast borttaget';

  @override
  String get libraryDraftDeleteFailedSnackbar =>
      'Det gick inte att ta bort utkastet';

  @override
  String get libraryDraftDuplicatedSnackbar => 'Utkast duplicerat';

  @override
  String get libraryDraftDuplicateFailedSnackbar =>
      'Det gick inte att duplicera utkastet';

  @override
  String get libraryDraftInProgressBadge => 'Pågår';

  @override
  String get libraryDraftActionPost => 'Publicera';

  @override
  String get libraryDraftActionEdit => 'Redigera';

  @override
  String get libraryDraftActionDuplicate => 'Duplicera';

  @override
  String get libraryDraftActionConvertToClip => 'Gör om till klipp';

  @override
  String get libraryDraftConvertingToClip => 'Gör om till klipp...';

  @override
  String get libraryDraftConvertedToClipSnackbar =>
      'Utkastet har gjorts om till ett klipp';

  @override
  String get libraryDraftConvertToClipFailedSnackbar =>
      'Det gick inte att göra om utkastet';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'Texten och dekalerna i det här utkastet kunde inte förberedas. Öppna det i redigeraren och försök igen.';

  @override
  String get libraryDraftActionShare => 'Dela utkast';

  @override
  String libraryDraftShareConfirm(String name) {
    return 'Skicka ett redigerbart utkast till $name?';
  }

  @override
  String get libraryDraftShareNotice =>
      'Du delar originalklippen och redigeringshistoriken. Mottagaren kan se vad du har klippt bort, redigera sin kopia, publicera den eller skicka tillbaka den.';

  @override
  String get libraryDraftShareFailed => 'Det gick inte att skicka utkastet.';

  @override
  String get libraryDraftShareTooLarge =>
      'Utkastet är för stort för att skicka.';

  @override
  String get dmSharedDraft => 'Delat utkast';

  @override
  String get dmOpenDraft => 'Importera och redigera';

  @override
  String get dmDraftImportFailed => 'Det gick inte att importera utkastet.';

  @override
  String get libraryDraftSent => 'Utkastet skickades';

  @override
  String get libraryDraftActionDelete => 'Ta bort utkast';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title (kopia $number)';
  }

  @override
  String get libraryDeleteDraftTitle => 'Ta bort utkast';

  @override
  String libraryDeleteDraftMessage(String title) {
    return 'Vill du ta bort \"$title\"?';
  }

  @override
  String get libraryDeleteClipTitle => 'Ta bort klipp';

  @override
  String get libraryDeleteClipMessage => 'Vill du ta bort det här klippet?';

  @override
  String get libraryDeleteClipTrashNote =>
      'Klippet hamnar först i papperskorgen, så du kan fortfarande återställa det.';

  @override
  String libraryClipDuration(String seconds) {
    return '$seconds s';
  }

  @override
  String get libraryRecordVideo => 'Spela in video';

  @override
  String videoClipSemanticLabel(String duration) {
    return 'Videoklipp, $duration sekunder';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'Arkiverad. $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'Inte i ditt galleri än. $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'I ditt galleri utan innehållsuppgifter. $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'Stop motion-klipp, $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return 'Valt, nummer $position';
  }

  @override
  String get videoClipSemanticValueNotSelected => 'Inte valt';

  @override
  String get videoClipSemanticHintDisabled => 'Inaktiverat';

  @override
  String get videoClipSemanticHintSelect => 'Tryck för att välja';

  @override
  String get videoClipSemanticHintDeselect => 'Tryck för att avmarkera';

  @override
  String get videoClipSemanticHintPreview => 'Tryck för förhandsgranskning';

  @override
  String get routerInvalidCreator => 'Ogiltig skapare';

  @override
  String get routerInvalidHashtagRoute => 'Ogiltig hashtagrutt';

  @override
  String get categoryGalleryCouldNotLoadVideos => 'Kunde inte ladda videor';

  @override
  String get categoryGalleryNoVideosInCategory =>
      'Inga videor i den här kategorin';

  @override
  String get categoryGallerySortOptionsLabel =>
      'Sorteringsalternativ för kategori';

  @override
  String get categoryGallerySortHot => 'Hett';

  @override
  String get categoryGallerySortNew => 'Nytt';

  @override
  String get categoryGallerySortClassic => 'Klassiskt';

  @override
  String get categoryGallerySortForYou => 'För dig';

  @override
  String get categoriesCouldNotLoadCategories => 'Kunde inte ladda kategorier';

  @override
  String get categoriesNoCategoriesAvailable => 'Inga kategorier tillgängliga';

  @override
  String get notificationsEmptyTitle => 'Ingen aktivitet än';

  @override
  String get notificationsEmptySubtitle =>
      'När folk interagerar med ditt innehåll dyker det upp här';

  @override
  String get appsPermissionsTitle => 'Integrationsbehörigheter';

  @override
  String get appsPermissionsRevoke => 'Återkalla';

  @override
  String get appsPermissionsEmptyTitle =>
      'Inga sparade integrationsbehörigheter';

  @override
  String get appsPermissionsEmptySubtitle =>
      'Godkända integrationer dyker upp här efter att du sparat ett åtkomstgodkännande.';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appName vill ha ditt godkännande';
  }

  @override
  String get nostrAppPermissionDescription =>
      'Den här appen begär åtkomst genom Divines granskade sandlåda.';

  @override
  String get nostrAppPermissionOrigin => 'Ursprung';

  @override
  String get nostrAppPermissionMethod => 'Metod';

  @override
  String get nostrAppPermissionCapability => 'Funktion';

  @override
  String get nostrAppPermissionEventKind => 'Händelsetyp';

  @override
  String get nostrAppPermissionAllow => 'Tillåt';

  @override
  String get appsDetailDefaultTitle => 'Integrerad app';

  @override
  String get appsDetailNotFoundTitle => 'Integrationen hittades inte';

  @override
  String get appsDetailNotFoundSubtitle =>
      'Den här godkända integrationen är inte längre tillgänglig i Divine.';

  @override
  String get appsDetailHowItWorksTitle => 'Så fungerar det';

  @override
  String get appsDetailHowItWorksBody =>
      'Detta är en godkänd tredjepartsapp som körs inuti Divine. Divine beviljar bara granskade funktioner för den här integrationen och blockerar navigering utanför dess godkända ursprung.';

  @override
  String get appsDetailAboutTitle => 'Om';

  @override
  String get appsDetailPrimaryOriginTitle => 'Primärt ursprung';

  @override
  String get appsDetailApprovedOriginsTitle => 'Godkända ursprung';

  @override
  String get appsDetailCapabilitiesTitle => 'Tillgängliga funktioner';

  @override
  String get appsDetailAskBeforeTitle => 'Fråga innan';

  @override
  String get appsDetailOpenButton => 'Öppna integration';

  @override
  String get appsDetailNoneDeclared => 'Inga deklarerade än';

  @override
  String get appsDirectoryTitle => 'Integrerade appar';

  @override
  String get appsDirectoryIntroTitle => 'Godkända tredjepartsappar';

  @override
  String get appsDirectoryIntroBody =>
      'Godkända tredjepartsappar som körs inuti Divine';

  @override
  String get appsDirectoryErrorTitle => 'Kunde inte läsa in integrerade appar';

  @override
  String get appsDirectoryErrorSubtitle =>
      'Dra för att försöka med de godkända integrationerna igen.';

  @override
  String get appsDirectoryEmptyTitle => 'Inga godkända integrationer än';

  @override
  String get appsDirectoryEmptySubtitle =>
      'Godkända tredjepartsappar dyker upp här när Divine lägger till dem.';

  @override
  String get appsDirectoryRefresh => 'Uppdatera';

  @override
  String get appsDirectoryUnsupportedTitle =>
      'Integrerade appar körs i Divine mobil';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      'Godkända integrationer är bara tillgängliga på mobil för tillfället.';

  @override
  String get appsSandboxUnavailableTitle => 'Integrationen är inte tillgänglig';

  @override
  String get appsSandboxUnavailableBody =>
      'Öppna godkända integrationer från fliken Integrerade appar så att Divine kan tillämpa rätt åtkomstpolicy.';

  @override
  String get appsSandboxLoadingTitle => 'Läser in integration';

  @override
  String get appsSandboxLoadingSubtitle =>
      'Kontrollerar den godkända integrationen innan start.';

  @override
  String get appsSandboxBlockedTitle => 'Blockerad av säkerhetsskäl';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'Den här integrationen försökte lämna sitt godkända ursprung.\n\n$uri';
  }

  @override
  String get shareCopiedPostLink => 'Länk till inlägget kopierad till urklipp';

  @override
  String get shareCopiedEventJson =>
      'Nostr-händelsens JSON kopierad till urklipp';

  @override
  String get shareCopiedEventId => 'Nostr-händelsens ID kopierat till urklipp';

  @override
  String get authHeroTaglineAuthentic => 'Äkta ögonblick.';

  @override
  String get authHeroTaglineHuman => 'Mänsklig kreativitet.';

  @override
  String get keyImportFailedToImport =>
      'Kunde inte importera nyckel eller ansluta bunker';

  @override
  String get keyImportInvalidBunkerUrl => 'Ogiltig bunker-URL';

  @override
  String get keyImportInvalidFormat =>
      'Ogiltigt format. Använd nsec..., hex, ncryptsec1... eller bunker://...';

  @override
  String get keyImportInvalidNsecFormat =>
      'Ogiltigt nsec-format. Ska vara 63 tecken';

  @override
  String get keyImportKeyFieldLabel => 'Privat nyckel eller bunker-URL';

  @override
  String get keyImportKeyRequired => 'Ange din privata nyckel eller bunker-URL';

  @override
  String get keyImportPasswordRequired =>
      'Ange lösenordet för den här krypterade nyckeln';

  @override
  String get keyImportSecurityWarningBody =>
      'Dela aldrig din privata nyckel med någon. Nyckeln ger full åtkomst till din Nostr-identitet.';

  @override
  String get keyImportSecurityWarningTitle => 'Håll din privata nyckel säker!';

  @override
  String get keyImportSubtitle =>
      'Importera din befintliga Nostr-identitet med din privata nyckel eller en bunker-URL.';

  @override
  String get keyImportTitle => 'Importera din\nNostr-identitet';

  @override
  String get commentAuthorYouIndicator => 'Du';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return 'Visa ${name}s profil';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'Ta bort kommentar';

  @override
  String get commentOptionsEditSemanticLabel => 'Redigera kommentar';

  @override
  String get commentOptionsFlagContentLabel => 'Flagga innehåll';

  @override
  String get commentOptionsFlagContentSemanticLabel =>
      'Flagga det här innehållet';

  @override
  String get commentOptionsTitle => 'Alternativ';

  @override
  String get commentsEmptyClassicVineMessage =>
      'Vi jobbar fortfarande med att importera gamla kommentarer från arkivet. De är inte klara än.';

  @override
  String get commentsEmptyClassicVineTitle => 'Klassiska Vine';

  @override
  String get commentsInputEditingLabel => 'Redigerar';

  @override
  String get commentsInputSemanticHint => 'Lägg till en kommentar';

  @override
  String get commentsInputSemanticHintEdit => 'Redigera kommentar';

  @override
  String get commentsInputSemanticHintReply => 'Lägg till ett svar';

  @override
  String get commentsInputSemanticLabel => 'Kommentarsfält';

  @override
  String get commentsInputSemanticLabelEdit => 'Redigeringsfält';

  @override
  String get commentsInputSemanticLabelReply => 'Svarsfält';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return 'Visa profil för $displayName';
  }

  @override
  String get classicsEmptyDescription => 'Klassiker-arkivet läses in';

  @override
  String get classicsEmptyTitle => 'Inga klassiker hittades';

  @override
  String get classicsErrorTitle => 'Kunde inte läsa in Klassiker';

  @override
  String get classicsUnavailableDescription =>
      'Klassiker är bara tillgängliga när du är ansluten till Funnelcake-reler.';

  @override
  String get classicsUnavailableSettingsHint =>
      'Byt till en Funnelcake-aktiverad rel i Inställningar för att komma åt Klassiker-arkivet.';

  @override
  String get classicsUnavailableTitle => 'Klassiker är inte tillgängliga';

  @override
  String get hashtagFeedEmptySubtitle =>
      'Bli först med att publicera en video med den här hashtaggen!';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return 'Inga videor hittades för #$hashtag';
  }

  @override
  String get hashtagFeedLoadingSubtitle => 'Det kan ta en liten stund';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return 'Läser in videor om #$hashtag...';
  }

  @override
  String get hashtagInputHint => 'Lägg till hashtaggar... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle =>
      'Kom tillbaka senare för nytt innehåll';

  @override
  String get newDivinersTabEmptyTitle => 'Inga videor i Nya Diviners';

  @override
  String get latestVideosTabEmptyTitle => 'Inga videor i Senaste';

  @override
  String get popularVideosContextTitle => 'Populära videor';

  @override
  String get popularVideosEmptySubtitle =>
      'Kom tillbaka senare för nytt innehåll';

  @override
  String get popularVideosEmptyTitle => 'Inga videor i Populära videor';

  @override
  String get popularVideosErrorTitle => 'Kunde inte läsa in trendande videor';

  @override
  String get popularVideosFeedSourceLabel => 'Källa för populärt flöde';

  @override
  String get trendingHashtagsLoading => 'Läser in hashtaggar...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return 'Visa videor taggade med $hashtag';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return 'Videons skapare: $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return 'Videons beskrivning: $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'Divines vision är att ge dig ett verkligt algoritmiskt val. I stället för att vara låst till en enda svart låda-algoritm kommer du att kunna välja mellan flera rekommendationssätt:';

  @override
  String get forYouAlgorithmChoiceChronological =>
      'Kronologisk tidslinje från skapare du följer';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'Detta ger dig kontroll över din uppmärksamhet i stället för att lämna den till plattformen. Du bör veta hur ditt flöde kurateras och ha makten att ändra det när du vill.';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      'Community-skapade egna flöden för ämnen som musik, komedi eller konst';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed =>
      'Personligt \"För dig\"-flöde';

  @override
  String get forYouAlgorithmChoiceTitle => 'Din algoritm, ditt val';

  @override
  String get forYouAlgorithmChoiceTrending => 'Trendande och populärt innehåll';

  @override
  String get forYouAlgorithmCommentsDescription =>
      'Stark signal — du var engagerad nog att svara';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Divine uppmärksammar hur du interagerar med innehåll för att förstå vad du gillar. Varje gång du tittar på en video, ger den en reaktion, lämnar en kommentar eller återpublicerar den så noterar systemet det.';

  @override
  String get forYouAlgorithmHowItWorksTitle => 'Så fungerar det';

  @override
  String get forYouAlgorithmInteractionsIntro =>
      'Olika handlingar signalerar olika grader av intresse:';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'Om du inte har byggt upp någon tittarhistorik än visar vi en blandning av det som är populärt och trendar just nu tillsammans med senaste uppladdningar. Det ger dig en bra utgångspunkt för att utforska.';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      'När du tittar, gillar och engagerar dig i innehåll blir rekommendationerna gradvis mer personliga. Med tiden lyfter ditt För dig-flöde fram videor från skapare du kanske aldrig hade upptäckt på egen hand.';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'Ny på Divine?';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      'Vi bygger ett öppet system där utvecklare kan implementera sina egna algoritmer, och du kan välja vilka du vill använda — eller välja bort dem helt.';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'Öppen källkod och transparent';

  @override
  String get forYouAlgorithmReactionsDescription =>
      'Medelstark signal — ett snabbt sätt att visa uppskattning';

  @override
  String get forYouAlgorithmReactionsTitle => 'Reaktioner';

  @override
  String get forYouAlgorithmRepostsDescription =>
      'Starkaste signalen — att dela med dina följare är ett kraftfullt stöd';

  @override
  String get forYouAlgorithmSubtitle =>
      'Drivs av Gorse, en rekommendationsmotor med öppen källkod';

  @override
  String get forYouAlgorithmTitle => 'Divine-algoritmen';

  @override
  String get forYouAlgorithmViewsDescription =>
      'Svag signal — visar grundläggande intresse';

  @override
  String get forYouEmptyDescription =>
      'Titta på och gilla några videor för att få personliga rekommendationer.';

  @override
  String get forYouEmptyTitle => 'Inga rekommendationer än';

  @override
  String get forYouErrorTitle => 'Kunde inte läsa in rekommendationer';

  @override
  String get forYouUnavailableDescription =>
      'Personliga rekommendationer kräver anslutning till Funnelcake.';

  @override
  String get forYouUnavailableTitle => 'För dig är inte tillgängligt';

  @override
  String get inboxConversationOptionsLabel => 'Alternativ';

  @override
  String get inboxConversationViewProfileButton => 'Visa profil';

  @override
  String get inboxMessageRequestsEmpty => 'Inga meddelandeförfrågningar';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Meddelandeförfrågningar, $count olästa',
      one: 'Meddelandeförfrågningar, $count oläst',
      zero: 'Meddelandeförfrågningar',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'Meddelandeförfrågningar';

  @override
  String get inboxMessagesTab => 'Meddelanden';

  @override
  String inboxRequestTileLabel(String displayName) {
    return 'Meddelandeförfrågan från $displayName';
  }

  @override
  String get inboxRequestTileSubtitle => 'Skickade en meddelandeförfrågan';

  @override
  String get inboxRequestsMarkAllRead => 'Markera alla förfrågningar som lästa';

  @override
  String get inboxRequestsRemoveAll => 'Ta bort alla förfrågningar';

  @override
  String get messageRequestDeclineAndRemoveButton => 'Avböj och ta bort';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return 'Förfrågan från $displayName avvisad';
  }

  @override
  String get messageRequestLoadFailed =>
      'Kunde inte läsa in den här förfrågan.';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    return '$count följare';
  }

  @override
  String messageRequestVideosCount(int countValue, String count) {
    return '$count videor';
  }

  @override
  String messageRequestMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meddelanden',
      one: '1 meddelande',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'Visa meddelanden';

  @override
  String get messageRequestViewProfileButton => 'Visa profil';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayName vill skicka meddelanden till dig och har skickat $messageText.';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'Den här gruppen vill skicka meddelanden till dig och har skickat $messageText.';
  }

  @override
  String get messageRequestGroupMembersHeading => 'I den här gruppen';

  @override
  String get deleteAccountAccountChanged =>
      'Du bytte konto, så ingenting raderades. Öppna raderingen igen för kontot du vill ta bort.';

  @override
  String get deleteAccountConfirmDeletePrompt => 'Bekräfta genom att skriva:';

  @override
  String get deleteAccountConfirmUsernamePrompt =>
      'Bekräfta genom att skriva ditt användarnamn:';

  @override
  String get deleteAccountConfirmationHint => 'Skriv DELETE';

  @override
  String get deleteAccountConfirmationHintUsername => 'Skriv ditt användarnamn';

  @override
  String get deleteAccountDeleteAllContentButton => 'Ta bort allt innehåll';

  @override
  String get accountDeletionRecoveryTitle => 'Ditt konto tas bort';

  @override
  String get accountDeletionRecoveryBody =>
      'Vi kunde inte slutföra raderingen av ditt konto. Ditt användarnamn är reserverat åt dig och kan fortfarande återställas.';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername => 'Återställ mitt användarnamn';

  @override
  String get accountDeletionProcessingBody =>
      'Det kan ta upp till en dag att radera ditt konto. Du kan stänga appen eller använda ett annat konto medan vi slutför processen.';

  @override
  String get accountDeletionOverdueBody =>
      'Raderingen av ditt konto tar längre tid än den borde. Kontakta supporten så slutför vi den.';

  @override
  String get accountDeletionOtherAccountPending =>
      'Raderingen av ett annat konto behandlas fortfarande på den här enheten. Vänta tills den är klar innan du raderar det här kontot.';

  @override
  String get accountDeletionCancellingBody =>
      'Vi avbryter din radering. Kolla igen innan du lämnar den här skärmen.';

  @override
  String get accountDeletionRecoveryFailed =>
      'Vi kunde inte återställa ditt användarnamn än. Kontrollera anslutningen och försök igen.';

  @override
  String get accountDeletionUsernameRestored =>
      'Ditt användarnamn är återställt. Ditt konto raderades inte.';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      'Vi kunde inte kontrollera status för raderingen. Kontrollera anslutningen och försök igen.';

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
      'Kontoborttagning är inte tillgänglig just nu. Ingenting har tagits bort.';

  @override
  String get deleteAccountDeletionIncomplete =>
      'Vi kunde inte slutföra raderingen av ditt konto. Försök igen.';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ Slutgiltig bekräftelse';

  @override
  String get deleteAccountKeyDeletionWarning =>
      'Raderingsförfrågningar skickade, men dina nycklar kan finnas kvar på den här enheten. Gå till Inställningar → Nostr-nycklar → Ta bort nycklar för att försöka igen.';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      'Raderingsförfrågningar skickade och du är utloggad, men vissa lokala data kunde inte tas bort från den här enheten.';

  @override
  String get deleteAccountPreparingDeletion => 'Förbereder borttagning...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total händelser';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'Detta tar bort den lokala inloggningen för det här kontot från den här enheten. Det tar inte bort ditt Divine-konto eller din Nostr-identitet.\n\nDina utkast och klipp finns kvar sparade på den här enheten för det här kontot. Om det här är ditt sista lokala konto återgår du till inloggningsskärmen.';

  @override
  String get deleteAccountRemoveKeysConfirm => 'Ta bort från enheten';

  @override
  String get deleteAccountRemoveKeysTitle =>
      'Ta bort det här kontot från den här enheten?';

  @override
  String get deleteAccountReauthRequired =>
      'Logga in igen för att radera ditt konto. Inget har raderats än.';

  @override
  String get deleteAccountServerDeletionFailed =>
      'Raderingsförfrågningar för dina inlägg har skickats, men vi kunde inte slutföra raderingen av ditt konto. Försök igen om en stund.';

  @override
  String get deleteAccountSuccess =>
      'Ditt Divine-konto har tagits bort. Begäranden om att radera dina Nostr-inlägg har skickats, men vissa reläer, klienter eller cacheminnen kan behålla kopior.';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'Radering av kontot har begärts. Raderingen av vissa befintliga inlägg kunde inte bekräftas individuellt.';

  @override
  String get deleteAccountWarningBody =>
      'Det här skickar raderingsförfrågningar för ditt konto och innehåll, tar bort ditt Divine-konto när det går och loggar ut dig på den här enheten. Vissa reläer, klienter och sökindex kan behålla kopior. Andra inloggade enheter förblir aktiva tills du tar bort nycklarna där. Utkast och klipp som sparats på den här enheten för det här kontot raderas.';

  @override
  String get findPeopleNoContacts =>
      'Inga kontakter hittades.\nBörja följa personer för att se dem här.';

  @override
  String get geoBlockedCityLabel => 'Stad';

  @override
  String get geoBlockedCountryLabel => 'Land';

  @override
  String get geoBlockedDefaultReason =>
      'Tjänsten är inte tillgänglig i din region på grund av lokala regler.';

  @override
  String get geoBlockedLegalNotice =>
      'Vi respekterar dina lokala lagar och regler. Den här begränsningen baseras på platsen för din IP-adress.';

  @override
  String get geoBlockedRegionLabel => 'Region';

  @override
  String get geoBlockedTitle => 'Tjänsten är inte tillgänglig';

  @override
  String get uploadFailureSheetRetryingSnackbar => 'Försöker ladda upp igen…';

  @override
  String get uploadFailureSheetSaveToDraftsButton => 'Spara till utkast';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar => 'Sparat till utkast';

  @override
  String get uploadFailureSheetTitle => 'Uppladdningen misslyckades';

  @override
  String get uploadFailureSheetTryAgainButton => 'Försök igen';

  @override
  String get videoEditorAudioImportAudio => 'Importera ljud';

  @override
  String get videoEditorAudioImportFailed => 'Ljudimporten misslyckades.';

  @override
  String get publishErrorNotSignedIn => 'Logga in för att publicera videor.';

  @override
  String get publishErrorNoRetry => 'Ingen uppladdning att försöka igen med.';

  @override
  String get publishErrorNoInternet =>
      'Ingen internetanslutning. Kontrollera ditt wifi eller mobildata och försök igen.';

  @override
  String get publishErrorServerUnreachable =>
      'Kunde inte nå servern. Försök igen om en stund.';

  @override
  String get publishErrorTimeout =>
      'Uppladdningen tog för lång tid. Prova en starkare anslutning eller en mindre video.';

  @override
  String get publishErrorTls =>
      'Den säkra anslutningen misslyckades. Kontrollera ditt nätverk – offentligt wifi kan blockera uppladdningar.';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'Mediaservern ($serverName) är inte tillgänglig. Du kan välja en annan i dina inställningar.';
  }

  @override
  String get publishErrorFileTooLarge =>
      'Videofilen är för stor för servern. Prova att korta ner den eller sänka kvaliteten.';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'Mediaservern ($serverName) råkade ut för ett internt fel. Du kan välja en annan i dina inställningar.';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'Mediaservern ($serverName) är tillfälligt nere. Försök igen snart eller välj en annan i dina inställningar.';
  }

  @override
  String get publishErrorForbidden =>
      'Du har inte behörighet att ladda upp till den här servern.';

  @override
  String get publishErrorFileNotFound =>
      'Videofilen kunde inte hittas. Den kan ha raderats. Spela in på nytt och försök igen.';

  @override
  String get publishErrorLowStorage =>
      'Det finns inte tillräckligt med lagringsutrymme på enheten. Frigör utrymme och försök igen.';

  @override
  String get publishErrorThumbnailFailed =>
      'Videon laddades upp, men miniatyrbilden kunde inte skapas. Försök igen.';

  @override
  String get publishErrorNostrPublishFailed =>
      'Videon laddades upp men inlägget kunde inte publiceras. Kontrollera dina relinställningar och försök igen.';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      'Videon laddades upp men ljudet får inte återanvändas. Välj ett annat ljud för att posta.';

  @override
  String get publishErrorInterrupted =>
      'Uppladdningen avbröts. Vill du försöka igen?';

  @override
  String get publishErrorAccountChanged =>
      'Den här videon hör till ett annat konto. Byt tillbaka till det kontot för att posta den.';

  @override
  String get publishErrorScheduleRejected =>
      'Relayn kunde inte spara inlägget till senare. Välj en annan tid eller publicera det nu.';

  @override
  String get publishErrorGeneric => 'Något gick fel. Försök igen.';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'Det här avsnittet är uppe men finns inte i din serie än. Försök igen för att lägga till det.';

  @override
  String get publishErrorRateLimited =>
      'För många uppladdningar just nu. Vänta en stund och försök igen.';

  @override
  String get publishErrorUploadSessionExpired =>
      'Din uppladdningssession har gått ut. Försök igen.';

  @override
  String get publishErrorPermissionDenied =>
      'Divine har inte behörighet att ladda upp. Kontrollera appens behörigheter i dina inställningar och försök igen.';

  @override
  String get publishErrorOutOfMemory =>
      'Enheten har ont om minne. Stäng några appar och försök igen.';

  @override
  String get publishErrorOverlaysUnavailable =>
      'Texten och dekalerna i det här utkastet kunde inte förberedas. Öppna det i redigeraren och posta igen.';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'Ditt konto kan inte publicera ett frågeklistermärke, eftersom svaren kommer som privata meddelanden. Ta bort det och publicera sedan igen.';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'Ditt konto kan inte publicera ett evenemangsklistermärke. Ta bort det och publicera sedan igen.';

  @override
  String get publishErrorTooManyDetachedClips =>
      'Din enhet kan inte exportera så många lossade klipp på en gång. Lägg tillbaka några på tidslinjen och försök igen.';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'Din enhet kan inte exportera så många lossade klipp på en gång. Öppna utkastet i redigeraren, lägg tillbaka några på tidslinjen och posta igen.';

  @override
  String get publishErrorUnknownServer => 'Okänd server';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'Filter: $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return 'Inga resultat hittades för \"$query\"';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return 'Visa videor taggade med $tag';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'Ljud: $soundName av $creatorName. Tryck för att se ljuddetaljer.';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return 'Originalljud av $creatorName. Tryck för att använda det här ljudet.';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'Ljud: $soundName av $creatorName. Tryck för att se detaljer.';
  }

  @override
  String get soundDetailLoadError => 'Kunde inte läsa in ljud. Försök igen.';

  @override
  String get soundDetailNotFoundMessage => 'Det här ljudet kunde inte hittas';

  @override
  String get soundDetailNotFoundTitle => 'Ljudet hittades inte';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 $count loopar';
  }

  @override
  String get originalSoundUnavailableBody =>
      'Ljudet från den här videon är inte tillgängligt separat.';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'Originalljud – $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      'Den här personen postade en originalvine som Divine hittade i arkivet. Det är inte en verifieringsbadge för kontot.';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => 'Profilbock';

  @override
  String get profileBadgeCheckmarkBody =>
      'Divine ger den här bocken till teamets konton. Det är skilt från NIP-05, verifierade kontolänkar och OG Viner-status.';

  @override
  String get unfollowConfirmButton => 'Sluta följa';

  @override
  String get videoClipSaveFailed => 'Kunde inte spara klipp';

  @override
  String videoClipSaveTo(String destination) {
    return 'Spara till $destination';
  }

  @override
  String get videoClipDelete => 'Ta bort klipp';

  @override
  String get bugReportSendReport => 'Skicka rapport';

  @override
  String get supportSubjectRequiredLabel => 'Ämne *';

  @override
  String get supportPublicSubmissionTitle => 'Offentligt GitHub-inlägg';

  @override
  String get supportPublicSubmissionMessage =>
      'Det du skriver här publiceras på GitHub tillsammans med grundläggande enhetsinformation som din telefonmodell och appversion, så att teamet kan jobba med ärenden i våra offentliga arkiv. Ditt konto och appens diagnostikloggar förblir privata hos vårt supportteam. Ta inte med något du inte vill ska bli offentligt.';

  @override
  String get supportRequiredHelper => 'Obligatoriskt';

  @override
  String get supportFieldLimitReached =>
      'Det är maxlängden. Allt därutöver lades inte till.';

  @override
  String get bugReportSubjectHint => 'Kort sammanfattning av problemet';

  @override
  String get bugReportDescriptionRequiredLabel => 'Vad hände? *';

  @override
  String get bugReportDescriptionHint => 'Beskriv problemet du stötte på';

  @override
  String get bugReportStepsLabel => 'Steg för att återskapa';

  @override
  String get bugReportStepsHint => '1. Gå till...\n2. Tryck på...\n3. Se felet';

  @override
  String get bugReportExpectedBehaviorLabel => 'Förväntat beteende';

  @override
  String get bugReportExpectedBehaviorHint => 'Vad borde ha hänt istället?';

  @override
  String get bugReportDiagnosticsNotice =>
      'Enhetsinfo och loggar inkluderas automatiskt.';

  @override
  String get bugReportProfileHoldTip =>
      'Genväg: när fältet längst ned syns, håll inne din profilbild för att rapportera en bugg från vilken skärm som helst.';

  @override
  String get bugReportSuccessMessage =>
      'Tack! Vi har fått din rapport och använder den för att göra Divine bättre.';

  @override
  String get bugReportAttachImages => 'Bifoga bilder';

  @override
  String bugReportImagesCount(int count, int max) {
    return '$count av $max bilder valda';
  }

  @override
  String get bugReportRemoveImage => 'Ta bort bilden';

  @override
  String get bugReportUploadFailed =>
      'Vi kunde inte ladda upp den valda bilden. Försök igen eller skicka rapporten utan den.';

  @override
  String get bugReportSendFailed =>
      'Kunde inte skicka buggrapporten. Försök igen senare.';

  @override
  String get featureRequestSendRequest => 'Skicka önskemål';

  @override
  String get featureRequestSubjectHint => 'Kort sammanfattning av din idé';

  @override
  String get featureRequestDescriptionRequiredLabel => 'Vad önskar du? *';

  @override
  String get featureRequestDescriptionHint => 'Beskriv funktionen du vill ha';

  @override
  String get featureRequestUsefulnessLabel =>
      'Hur skulle detta vara användbart?';

  @override
  String get featureRequestUsefulnessHint =>
      'Förklara nyttan funktionen skulle ge';

  @override
  String get featureRequestWhenLabel => 'När skulle du använda det?';

  @override
  String get featureRequestWhenHint =>
      'Beskriv situationerna där detta skulle hjälpa';

  @override
  String get featureRequestSuccessMessage =>
      'Tack! Vi har fått ditt önskemål och kommer att granska det.';

  @override
  String get featureRequestSendFailed =>
      'Kunde inte skicka funktionsönskemålet. Försök igen senare.';

  @override
  String get notificationFollowBack => 'Följ tillbaka';

  @override
  String get followingTitle => 'Följer';

  @override
  String followingTitleForName(String displayName) {
    return '${displayName}s följer';
  }

  @override
  String get followingFailedToLoadList => 'Kunde inte ladda följer-listan';

  @override
  String get followingEmptyTitle => 'Följer ingen än';

  @override
  String get followersTitle => 'Följare';

  @override
  String followersTitleForName(String displayName) {
    return '${displayName}s följare';
  }

  @override
  String get followersFailedToLoadList => 'Kunde inte ladda följarlistan';

  @override
  String get followersEmptyTitle => 'Inga följare än';

  @override
  String get followersUpdateFollowFailed =>
      'Kunde inte uppdatera följstatus. Försök igen.';

  @override
  String get followersSortSemanticLabel => 'Sortera följare';

  @override
  String get followingSortSemanticLabel => 'Sortera följda';

  @override
  String get followSortTitle => 'Sortera efter';

  @override
  String get followSortSmart => 'Smart';

  @override
  String get followSortNewest => 'Nyaste först';

  @override
  String get followSortOldest => 'Äldsta först';

  @override
  String get newMessageTitle => 'Nytt meddelande';

  @override
  String get newMessageFindPeople => 'Hitta personer';

  @override
  String get newMessageNoContacts =>
      'Inga kontakter hittades.\nFölj personer för att se dem här.';

  @override
  String get newMessageNoUsersFound => 'Inga användare hittades';

  @override
  String get newMessageNewGroup => 'Ny grupp';

  @override
  String get newMessageStartChat => 'Starta chatt';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Det är max: $count personer, inklusive dig.',
      one: 'Det är max: $count person, inklusive dig.',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'Konto ej tillgängligt';

  @override
  String get userNotAvailableBody =>
      'Det här kontot är inte tillgängligt just nu.';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings =>
      'Kunde inte spara inställningarna. Försök igen.';

  @override
  String get blossomValidServerUrl =>
      'Ange en giltig server-URL (t.ex. https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'Blossom-inställningar sparade';

  @override
  String get blossomSaveTooltip => 'Spara';

  @override
  String get blossomAboutTitle => 'Om Blossom';

  @override
  String get blossomAboutDescription =>
      'Blossom är ett decentraliserat protokoll för medialagring som låter dig ladda upp videor till valfri kompatibel server. Som standard laddas videor upp till Divines Blossom-server. Aktivera alternativet nedan för att använda en egen server istället.';

  @override
  String get blossomUseCustomServer => 'Använd egen Blossom-server';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      'Videor laddas upp till din egen Blossom-server';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      'Dina videor laddas just nu upp till Divines Blossom-server';

  @override
  String get blossomCustomServerUrl => 'URL till egen Blossom-server';

  @override
  String get blossomCustomServerHelper =>
      'Ange URL:en till din egen Blossom-server';

  @override
  String get blossomPopularServers => 'Populära Blossom-servrar';

  @override
  String get blossomServerUrlMustUseHttps =>
      'URL till Blossom-server måste använda https://';

  @override
  String get blueskyFailedToUpdateCrosspost =>
      'Kunde inte uppdatera crosspost-inställningen';

  @override
  String get blueskySignInRequired =>
      'Logga in för att hantera Bluesky-inställningar';

  @override
  String get blueskyPublishVideos => 'Publicera videor till Bluesky';

  @override
  String get blueskyEnabledSubtitle => 'Dina videor publiceras till Bluesky';

  @override
  String get blueskyDisabledSubtitle =>
      'Dina videor publiceras inte till Bluesky';

  @override
  String get blueskyBackfillDisclosureTitle =>
      'Dina tidigare videor publiceras också';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'När du slår på detta börjar Divine skicka dina äldre videor till Bluesky, äldst först, utan att stressa dagsgränsen.';

  @override
  String get blueskyHandle => 'Bluesky-handtag';

  @override
  String get blueskyDid => 'Bluesky-DID';

  @override
  String get blueskyStatus => 'Status';

  @override
  String get blueskyStatusReady => 'Konto provisionerat och klart';

  @override
  String get blueskyStatusPending => 'Konto provisioneras...';

  @override
  String get blueskyStatusFailed => 'Kontoprovisionering misslyckades';

  @override
  String get blueskyStatusDisabled => 'Konto inaktiverat';

  @override
  String get blueskyStatusNotLinked => 'Inget Bluesky-konto kopplat';

  @override
  String get blueskyUsernameRequired =>
      'Skapa ett divine.video-handtag innan du publicerar på Bluesky';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'Publicering på Bluesky kräver ett registrerat handtag i formen användarnamn.divine.video.';

  @override
  String get blueskyUsernameSyncPending =>
      'Ditt Divine-handtag är registrerat. Vi kopplar det till Bluesky – försök igen om en stund.';

  @override
  String get blueskyStatusUnavailableRetry =>
      'Vi kunde inte kontrollera ditt Divine-handtag. Försök igen.';

  @override
  String get blueskySetUpHandle => 'Skapa';

  @override
  String get blueskyTemporarilyUnavailable =>
      'Publicering på Bluesky är tillfälligt otillgänglig. Försök igen.';

  @override
  String get searchSomethingWentWrong => 'Något gick fel';

  @override
  String get searchTryAgain => 'Försök igen';

  @override
  String get searchForLists => 'Sök efter listor';

  @override
  String get searchFindCuratedVideoLists => 'Hitta kurerade videolistor';

  @override
  String get searchEnterQuery => 'Skriv en sökterm';

  @override
  String get searchDiscoverSomethingInteresting => 'Upptäck något intressant';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'Personer';

  @override
  String get searchPeopleLoadingLabel => 'Läser in personresultat';

  @override
  String get searchTagsSectionHeader => 'Taggar';

  @override
  String get searchTagsLoadingLabel => 'Läser in taggresultat';

  @override
  String get searchVideosSectionHeader => 'Videor';

  @override
  String get searchVideosLoadingLabel => 'Läser in videoresultat';

  @override
  String get searchVideosSortOptionsLabel => 'Sortera videoresultat';

  @override
  String get searchVideosSortTrending => 'Hett';

  @override
  String get searchVideosSortLoops => 'Flest loopar';

  @override
  String get searchVideosSortEngagement => 'Mest engagemang';

  @override
  String get searchVideosSortRecent => 'Senaste';

  @override
  String get searchListsSectionHeader => 'Listor';

  @override
  String get searchListsLoadingLabel => 'Laddar listresultat';

  @override
  String get cameraAgeRestriction =>
      'Du måste vara 16 år eller äldre för att skapa innehåll';

  @override
  String get keyImportInsecureBunkerRelay =>
      'Bunker-rel måste använda wss:// (ws:// tillåts endast för localhost)';

  @override
  String get timeNow => 'nu';

  @override
  String timeShortMinutes(int count) {
    return '${count}min';
  }

  @override
  String timeShortHours(int count) {
    return '${count}t';
  }

  @override
  String timeShortDays(int count) {
    return '${count}d';
  }

  @override
  String timeShortWeeks(int count) {
    return '${count}v';
  }

  @override
  String timeShortMonths(int count) {
    return '${count}må';
  }

  @override
  String timeShortYears(int count) {
    return '$countå';
  }

  @override
  String get timeVerboseNow => 'Nu';

  @override
  String timeAgo(String time) {
    return '$time sedan';
  }

  @override
  String get timeToday => 'Idag';

  @override
  String get timeYesterday => 'Igår';

  @override
  String get timeJustNow => 'nyss';

  @override
  String timeMinutesAgo(int count) {
    return '${count}min sedan';
  }

  @override
  String timeHoursAgo(int count) {
    return '${count}t sedan';
  }

  @override
  String timeDaysAgo(int count) {
    return '${count}d sedan';
  }

  @override
  String get draftTimeJustNow => 'Nyss';

  @override
  String get contentLabelNudity => 'Nakenhet';

  @override
  String get contentLabelSexualContent => 'Sexuellt innehåll';

  @override
  String get contentLabelPornography => 'Pornografi';

  @override
  String get contentLabelGraphicMedia => 'Grafiskt innehåll';

  @override
  String get contentLabelViolence => 'Våld';

  @override
  String get contentLabelSelfHarm => 'Självskada/Självmord';

  @override
  String get contentLabelDrugUse => 'Droganvändning';

  @override
  String get contentLabelAlcohol => 'Alkohol';

  @override
  String get contentLabelTobacco => 'Tobak/Rökning';

  @override
  String get contentLabelGambling => 'Spelande';

  @override
  String get contentLabelProfanity => 'Svordomar';

  @override
  String get contentLabelHateSpeech => 'Hatretorik';

  @override
  String get contentLabelHarassment => 'Trakasserier';

  @override
  String get contentLabelFlashingLights => 'Blinkande ljus';

  @override
  String get contentLabelAiGenerated => 'AI-genererat';

  @override
  String get contentLabelDeepfake => 'Deepfake';

  @override
  String get contentLabelSpam => 'Spam';

  @override
  String get contentLabelScam => 'Bedrägeri';

  @override
  String get contentLabelSpoiler => 'Spoiler';

  @override
  String get contentLabelMisleading => 'Vilseledande';

  @override
  String get contentLabelSensitiveContent => 'Känsligt innehåll';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorName gillade din video';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName gillade en video som du är taggad i';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorName gillade din kommentar';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorName gillade din kommentar';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorName kommenterade din video';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorName började följa dig';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorName nämnde dig';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorName delade din video';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorName publicerade en ny vine';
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
      other: '$count av dina vines',
      one: 'din vine',
    );
    return '$actorName lade till $_temp0 i $listName';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorName svarade på din kommentar';
  }

  @override
  String get notificationAndConnector => 'och';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count till',
      one: '1 till',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => 'Du har en ny uppdatering';

  @override
  String get commentReplyToPrefix => 'Sv:';

  @override
  String get commentsErrorLoadFailed => 'Kunde inte läsa in kommentarer';

  @override
  String get commentsErrorNotAuthenticatedComment =>
      'Logga in för att kommentera';

  @override
  String get commentsErrorPostCommentFailed =>
      'Kunde inte publicera kommentaren';

  @override
  String get commentsErrorPostReplyFailed => 'Kunde inte publicera svaret';

  @override
  String get commentsErrorEditFailed => 'Kunde inte redigera kommentaren';

  @override
  String get commentsErrorNotAuthenticatedInteract =>
      'Logga in för att vara med';

  @override
  String get commentsErrorVoteFailed => 'Kunde inte rösta på kommentaren';

  @override
  String get commentsErrorBlockFailed => 'Kunde inte blockera användaren';

  @override
  String get commentsErrorDeleteFailed => 'Kunde inte radera kommentaren';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kommentarer',
      one: '$count kommentar',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nya',
      one: '$count ny',
    );
    return '$_temp0';
  }

  @override
  String get commentsVideoReplyPending => 'Publicerar…';

  @override
  String get commentsVideoReplyPendingSemanticLabel =>
      'Ditt videosvar publiceras';

  @override
  String get commentsSortRecent => 'Senaste';

  @override
  String get commentsSortTop => 'Bästa';

  @override
  String get commentsSortSemanticLabel => 'Sortering av kommentarer';

  @override
  String get commentsHiddenToggleSemanticLabel => 'Visa dolda kommentarer';

  @override
  String get commentsHiddenNotice =>
      'Kreatören har dolt de här kommentarerna med flit.';

  @override
  String get commentsHiddenNoticeOwner =>
      'Du har dolt de här kommentarerna i Divine. Andra appar och webbplatser kan fortfarande visa dem, så rapportera allt som är skadligt.';

  @override
  String get commentHiddenReportPrompt =>
      'Vill du rapportera kommentaren också?';

  @override
  String get commentHiddenReportAction => 'Rapportera';

  @override
  String get commentHiddenByCreator => 'Dold av kreatören';

  @override
  String get commentHiddenByYou => 'Dold av dig';

  @override
  String get commentOptionsHideLabel => 'Dölj kommentar';

  @override
  String get commentOptionsHideSemanticLabel =>
      'Dölj den här kommentaren på din video';

  @override
  String get commentOptionsShowLabel => 'Visa kommentar';

  @override
  String get commentOptionsShowSemanticLabel =>
      'Visa den här kommentaren på din video igen';

  @override
  String get commentsErrorModerationFailed =>
      'Det gick inte att uppdatera de dolda kommentarerna. Försök igen.';

  @override
  String get commentReply => 'Svara';

  @override
  String get commentReplySemanticLabel => 'Svara på kommentaren';

  @override
  String get commentUpvoteLabel => 'Rösta upp kommentaren';

  @override
  String get commentRemoveUpvoteLabel => 'Ta bort upprösten';

  @override
  String get commentDownvoteLabel => 'Rösta ner kommentaren';

  @override
  String get commentRemoveDownvoteLabel => 'Ta bort nerrösten';

  @override
  String get commentsInputHint => 'Lägg till kommentar...';

  @override
  String get commentsInputHintEdit => 'Redigera kommentar...';

  @override
  String get commentsEmptyTitle => 'Inga kommentarer än';

  @override
  String get commentsEmptySubtitle => 'Dra igång festen!';

  @override
  String get draftUntitled => 'Namnlös';

  @override
  String get contentWarningNone => 'Ingen';

  @override
  String get textBackgroundNone => 'Ingen';

  @override
  String get textBackgroundSolid => 'Heltäckande';

  @override
  String get textBackgroundHighlight => 'Markering';

  @override
  String get textBackgroundTransparent => 'Transparent';

  @override
  String get textAlignLeft => 'Vänster';

  @override
  String get textAlignRight => 'Höger';

  @override
  String get textAlignCenter => 'Centrera';

  @override
  String get cameraPermissionWebUnsupportedTitle =>
      'Kameran stöds inte på webben än';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'Kamerainspelning och videoinspelning är ännu inte tillgängliga i webbversionen.';

  @override
  String get cameraPermissionBackToFeed => 'Tillbaka till flödet';

  @override
  String get cameraCouldNotStart => 'Det gick inte att starta kameran';

  @override
  String get cameraNotAllowedOnMac =>
      'Divine spelar bara in med kameran i din Mac eller med din iPhone.\nOm du har en MacBook, öppna locket. Lägg annars din iPhone nära och försök igen.';

  @override
  String get cameraUnsupportedPlatform =>
      'Kameran är inte tillgänglig på den här plattformen än.\nDu kan fortfarande bläddra och titta på videor.';

  @override
  String get cameraPermissionErrorTitle => 'Behörighetsfel';

  @override
  String get cameraPermissionErrorDescription =>
      'Något gick fel när behörigheterna kontrollerades.';

  @override
  String get cameraPermissionRetry => 'Försök igen';

  @override
  String get cameraPermissionAllowAccessTitle =>
      'Tillåt åtkomst till kamera och mikrofon';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'Detta låter dig spela in och redigera videor direkt i appen, inget mer.';

  @override
  String get cameraPermissionGoToSettings => 'Gå till inställningar';

  @override
  String get videoRecorderWhySixSecondsTitle => 'Varför sex sekunder?';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      'Snabba klipp skapar utrymme för spontanitet. Formatet på 6 sekunder hjälper dig att fånga äkta ögonblick när de händer.';

  @override
  String get videoRecorderWhySixSecondsButton => 'Jag fattar!';

  @override
  String get videoRecorderUploadTitle => 'Varför ingen uppladdning?';

  @override
  String get videoRecorderUploadBody =>
      'Det du ser på Divine är gjort av människor: rått och fångat i stunden. Till skillnad från plattformar som tillåter starkt producerade eller AI-genererade uppladdningar prioriterar vi äktheten i kamera-direkt-upplevelsen.';

  @override
  String get videoRecorderUploadBodyDetail =>
      'Genom att behålla skapandet i appen kan vi bättre garantera att innehållet är äkta och oredigerat. Vi öppnar inte upp för uppladdningar från externt galleri just nu, för att skydda den äktheten och hålla vår community fri från syntetiskt innehåll i största möjliga mån.';

  @override
  String get videoRecorderUploadBodyCta =>
      'Byt till Capture eller Classic för att filma något äkta.';

  @override
  String get videoRecorderUploadLearnMore =>
      'Läs om hur verifieringen fungerar';

  @override
  String get videoRecorderAutosaveFoundTitle =>
      'Vi hittade ett pågående arbete';

  @override
  String get videoRecorderAutosaveFoundSubtitle =>
      'Vill du fortsätta där du slutade?';

  @override
  String get videoRecorderAutosaveContinueButton => 'Ja, fortsätt';

  @override
  String get videoRecorderAutosaveDiscardButton => 'Nej, starta en ny video';

  @override
  String get videoRecorderAutosaveRestoreFailure =>
      'Det gick inte att återställa ditt utkast';

  @override
  String get videoRecorderStopRecordingTooltip => 'Stoppa inspelning';

  @override
  String get videoRecorderStartRecordingTooltip => 'Starta inspelning';

  @override
  String get videoRecorderRecordingTapToStopLabel =>
      'Spelar in. Tryck var som helst för att stoppa';

  @override
  String get videoRecorderTapToStartLabel =>
      'Tryck var som helst för att starta inspelningen';

  @override
  String get videoRecorderDeleteLastClipLabel => 'Ta bort senaste klippet';

  @override
  String get videoRecorderSwitchCameraLabel => 'Byt kamera';

  @override
  String get videoRecorderToggleDualCameraLabel =>
      'Spela in med båda kamerorna';

  @override
  String get videoRecorderDualCameraSwapLabel => 'Byt plats på kamerorna';

  @override
  String get videoRecorderDualCameraShapeHint =>
      'Växla mellan stående och kvadratiskt';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return 'Zooma till $zoom×';
  }

  @override
  String get videoRecorderToggleGridLabel => 'Växla rutnät';

  @override
  String get videoRecorderSoundLockedHint =>
      'Dina klipp är synkade till det här ljudet. Radera dem för att välja ett annat.';

  @override
  String get videoRecorderClipDeletedMessage =>
      'Klipp flyttat till papperskorgen';

  @override
  String get videoRecorderClipUndoLabel => 'Ångra';

  @override
  String get libraryTrashEmptyTitle => 'Papperskorgen är tom';

  @override
  String get libraryTrashEmptySubtitle =>
      'Borttagna klipp finns kvar här i 30 dagar innan de tas bort permanent.';

  @override
  String get libraryTrashRestoreLabel => 'Återställ';

  @override
  String get libraryTrashDeleteNowLabel => 'Ta bort nu';

  @override
  String get libraryTrashEmptyAllLabel => 'Töm papperskorgen';

  @override
  String get libraryTrashDeleteConfirmTitle => 'Radera klippet nu?';

  @override
  String get libraryTrashDeleteConfirmMessage =>
      'Detta tar bort klippet från papperskorgen direkt.';

  @override
  String get libraryTrashEmptyConfirmTitle => 'Töm papperskorgen?';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klipp',
      one: '1 klipp',
    );
    return 'Detta raderar $_temp0 permanent från papperskorgen direkt.';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klipp har återställts',
      one: 'Klippet har återställts',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klipp har raderats permanent',
      one: 'Klippet har raderats permanent',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => 'Stäng videoinspelaren';

  @override
  String get videoRecorderContinueToEditorLabel =>
      'Fortsätt till videoredigeraren';

  @override
  String get videoRecorderCameraPreviewLabel => 'Kameraförhandsvisning';

  @override
  String get videoRecorderCameraPreviewFocusHint => 'Fokusera kameran';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return 'Byt till läget $mode';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      'Det gick inte att skapa videon. Försök igen.';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bilder kvar',
      one: '1 bild kvar',
      zero: 'Inga bilder kvar',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'Växla blixt';

  @override
  String get videoRecorderCycleTimerLabel => 'Växla timer';

  @override
  String get videoRecorderToggleAspectRatioLabel => 'Växla bildförhållande';

  @override
  String get videoRecorderRailFlashLabel => 'Blixt';

  @override
  String get videoRecorderRailFlipLabel => 'Vänd';

  @override
  String get videoRecorderRailAspectRatioLabel => 'Bildförhållande';

  @override
  String get videoRecorderRailTimerLabel => 'Timer';

  @override
  String get videoRecorderRailGhostFrameLabel => 'Spökram';

  @override
  String get videoRecorderGhostFrameOff => 'Av';

  @override
  String get videoRecorderGhostFrameLastTake => 'Senaste tagning';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      'Se var din senaste tagning slutade och fortsätt precis där.';

  @override
  String get videoRecorderGhostFrameLoopStart => 'Loopens början';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      'Se videons första bildruta och sluta på den för en sömlös loop.';

  @override
  String get videoRecorderRailDualCameraLabel => 'Dubbelkamera';

  @override
  String get videoRecorderRailShowOptionsLabel => 'Visa kameraalternativ';

  @override
  String get videoRecorderRailHideOptionsLabel => 'Dölj kameraalternativ';

  @override
  String get videoRecorderOpenCameraSettingsLabel =>
      'Öppna kamerainställningar';

  @override
  String get videoRecorderRailCameraSettingsLabel => 'Inställningar';

  @override
  String get videoRecorderCameraSettingsTitle => 'Kamerainställningar';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => 'Sökare';

  @override
  String get videoRecorderCameraSettingsGridLabel => 'Rutnät';

  @override
  String get videoRecorderCameraSettingsGridHint =>
      'Visar linjer som delar bilden i tredjedelar';

  @override
  String get videoRecorderCameraSettingsGridThirds => 'Tredelat';

  @override
  String get videoRecorderCameraSettingsGridHalves => 'Tvådelat';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      'Visar linjer genom mitten för delad skärm';

  @override
  String get videoRecorderCameraSettingsGridQuarters => 'Fyrdelat';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint =>
      'Visar linjer som delar bilden i fjärdedelar';

  @override
  String get videoRecorderCameraSettingsGridSquares => 'Rutor';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint =>
      'Visar ett tätt rutnät med små rutor';

  @override
  String get videoRecorderCameraSettingsLevelLabel => 'Vattenpass';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'Visar en linje som blir grön när kameran är rak';

  @override
  String get videoRecorderCameraSettingsExposureSection => 'Exponering';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => 'Ljusstyrka';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel => 'Lås exponering';

  @override
  String get videoRecorderCameraSettingsExposureLockHint =>
      'Håller ljusstyrkan lika från klipp till klipp';

  @override
  String get videoRecorderCameraSettingsLowLightLabel => 'Svagljusförstärkning';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      'Gör mörka scener ljusare, men videon kan hacka där';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => 'Slowmotion';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => 'Normal hastighet';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => 'Halv hastighet';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter => 'Kvarts hastighet';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth =>
      'Åttondels hastighet';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed i $fps fps, utan ljud';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      'Inte tillgängligt medan ljud är tillagt';

  @override
  String get videoRecorderCameraSettingsModeAuto => 'Auto';

  @override
  String get videoRecorderCameraSettingsModeManual => 'Manuellt';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel =>
      'Manuell exponering';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'Ställ in ISO och slutartid själv. Ljusstyrka, svagljusförstärkning och automatisk blixt stängs av.';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => 'Slutartid';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '1/$denominator sekund';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'Fokus';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel => 'Lås fokus';

  @override
  String get videoRecorderCameraSettingsFocusLockHint =>
      'Håller fokus på nuvarande avstånd';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel => 'Manuell fokus';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'Ställ in fokus själv. Skarpa kanter lyser rött medan du drar.';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => 'Avstånd';

  @override
  String get videoRecorderCameraSettingsFocusNear => 'Nära';

  @override
  String get videoRecorderCameraSettingsFocusFar => 'Långt';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection => 'Vitbalans';

  @override
  String get videoRecorderCameraSettingsLightLabel => 'Ljus';

  @override
  String get videoRecorderWhiteBalanceAuto => 'Auto';

  @override
  String get videoRecorderWhiteBalanceIncandescent => 'Glödlampa';

  @override
  String get videoRecorderWhiteBalanceFluorescent => 'Lysrör';

  @override
  String get videoRecorderWhiteBalanceDaylight => 'Dagsljus';

  @override
  String get videoRecorderWhiteBalanceCloudy => 'Molnigt';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel =>
      'Lås vitbalans';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'Håller färgerna lika från klipp till klipp';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      'Bara med Auto';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'Manuell vitbalans';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      'Ställ in färgtemperatur och färgton själv.';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'Stil';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'Syns i redigeraren, inte i sökaren';

  @override
  String get videoRecorderFilterOriginal => 'Original';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => 'Visa filter';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      'Välj ett filter vid inspelningsknappen eller svep över sökaren';

  @override
  String get videoRecorderNextFilterAction => 'Nästa filter';

  @override
  String get videoRecorderPreviousFilterAction => 'Föregående filter';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'Filter: $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'Mikrofon';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => 'Automatiskt';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'Kameran väljer mikrofonen';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'Telefonens mikrofon';

  @override
  String get videoRecorderMicrophoneWired => 'Sladd';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'Bluetooth';

  @override
  String get videoRecorderMicrophoneBluetoothHint =>
      'Bluetooth, spelar in med lägre kvalitet';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'Återställ allt';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'Exponering, fokus och vitbalans går tillbaka till auto när du vänder kameran eller stänger den.';

  @override
  String get videoRecorderStabilizationLabel => 'Stabilisering';

  @override
  String get videoRecorderStabilizationModeOff => 'Av';

  @override
  String get videoRecorderStabilizationModeStandard => 'Standard';

  @override
  String get videoRecorderStabilizationModeCinematic => 'Filmisk';

  @override
  String get videoRecorderStabilizationModeCinematicExtended =>
      'Filmisk utökad';

  @override
  String get videoRecorderStabilizationModePreviewOptimized =>
      'Förhandsoptimerad';

  @override
  String get videoRecorderStabilizationModeLowLatency => 'Låg latens';

  @override
  String get videoRecorderStabilizationModeAuto => 'Auto';

  @override
  String get videoRecorderFlashValueOff => 'Av';

  @override
  String get videoRecorderFlashValueOn => 'På';

  @override
  String get videoRecorderFlashValueAuto => 'Auto';

  @override
  String get videoRecorderTimerValueOff => 'Av';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3 sekunder';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5 sekunder';

  @override
  String get videoRecorderTimerValueTenSeconds => '10 sekunder';

  @override
  String get videoRecorderAspectRatioValueSquare => 'Kvadratisk';

  @override
  String get videoRecorderAspectRatioValueVertical => 'Stående';

  @override
  String get videoRecorderCameraValueFront => 'Främre kamera';

  @override
  String get videoRecorderCameraValueBack => 'Bakre kamera';

  @override
  String get videoRecorderLibraryEmptyLabel => 'Klippbibliotek, inga klipp';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'Öppna klippbibliotek, $clipCount klipp',
      one: 'Öppna klippbibliotek, 1 klipp',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'Öppna stop motion-bibliotek, $frameCount bildrutor',
      one: 'Öppna stop motion-bibliotek, 1 bildruta',
      zero: 'Öppna stop motion-bibliotek',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'Kamera';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'Öppna kamera';

  @override
  String get videoEditorLibraryLabel => 'Bibliotek';

  @override
  String get videoEditorTextLabel => 'Text';

  @override
  String get videoEditorDrawLabel => 'Rita';

  @override
  String get videoEditorCensorLabel => 'Censurera';

  @override
  String get videoEditorBlurLabel => 'Sudda';

  @override
  String get videoEditorFilterLabel => 'Filter';

  @override
  String get videoEditorTuneLabel => 'Justera';

  @override
  String get videoEditorEffectsLabel => 'Effekter';

  @override
  String get videoEditorOpenEffectsSemanticLabel => 'Öppna effekteditor';

  @override
  String get videoEditorEffectNone => 'Ingen';

  @override
  String get videoEditorEffectGlitch => 'Glitch';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => 'Pixla';

  @override
  String get videoEditorEffectRgbSplit => 'RGB-delning';

  @override
  String get videoEditorEffectTvStatic => 'Brus';

  @override
  String get videoEditorEffectPixelPulse => 'Pixelpuls';

  @override
  String get videoEditorEffectOldFilm => 'Gammal film';

  @override
  String get videoEditorEffectStrobe => 'Stroboskop';

  @override
  String get videoEditorEffectNegativeFlash => 'Negativblixt';

  @override
  String get videoEditorEffectVignette => 'Vinjett';

  @override
  String get videoEditorEffectBlockGlitch => 'Blockglitch';

  @override
  String get videoEditorEffectFilmGrain => 'Filmkorn';

  @override
  String get videoEditorEffectSignalInterference => 'Störningar';

  @override
  String get videoEditorEffectCrt => 'CRT';

  @override
  String get videoEditorEffectShake => 'Skak';

  @override
  String get videoEditorEffectZoomPulse => 'Zoompuls';

  @override
  String get videoEditorEffectMirror => 'Spegel';

  @override
  String get videoEditorEffectKaleidoscope => 'Kalejdoskop';

  @override
  String get videoEditorEffectSplitScreen => 'Delad skärm';

  @override
  String get videoEditorEffectWave => 'Våg';

  @override
  String get videoEditorEffectGlow => 'Glöd';

  @override
  String get videoEditorEffectEcho => 'Eko';

  @override
  String get videoEditorEffectTimeSplit => 'Tidsdelning';

  @override
  String get videoEditorEffectTimeMirror => 'Tidsspegel';

  @override
  String get videoEditorEffectLenticular => 'Vippbild';

  @override
  String get videoEditorEffectLongExposure => 'Lång exponering';

  @override
  String get videoEditorEffectMotionOnly => 'Bara rörelse';

  @override
  String get videoEditorEffectStutter => 'Hackig';

  @override
  String get videoEditorEffectTimeWarp => 'Tidsförvrängning';

  @override
  String get videoEditorEffectCloneTrail => 'Klonspår';

  @override
  String get videoEditorEffectTapeRewind => 'Bandspolning';

  @override
  String get videoEditorEffectDatamosh => 'Datamosh';

  @override
  String get videoEditorEffectPixelSort => 'Pixelsortering';

  @override
  String get videoEditorEffectDeepFried => 'Deep Fried';

  @override
  String get videoEditorEffectPixelStretch => 'Pixelsträckning';

  @override
  String get videoEditorEffectFisheye => 'Fisköga';

  @override
  String get videoEditorEffectPinch => 'Nyp';

  @override
  String get videoEditorEffectDrops => 'Droppar';

  @override
  String get videoEditorEffectLightLeak => 'Ljusläcka';

  @override
  String get videoEditorEffectLightRays => 'Ljusstrålar';

  @override
  String get videoEditorEffectAnamorphic => 'Anamorfisk';

  @override
  String get videoEditorEffectPrism => 'Prisma';

  @override
  String get videoEditorEffectWindowLight => 'Fönsterljus';

  @override
  String get videoEditorEffectSpotlight => 'Strålkastare';

  @override
  String get videoEditorEffectDisco => 'Disco';

  @override
  String get videoEditorEffectLaser => 'Laser';

  @override
  String get videoEditorEffectLightning => 'Blixt';

  @override
  String get videoEditorEffectLensFlare => 'Linsreflex';

  @override
  String get videoEditorEffectPoliceLights => 'Blåljus';

  @override
  String get videoEditorEffectAurora => 'Norrsken';

  @override
  String get videoEditorEffectFirelight => 'Eldsken';

  @override
  String get videoEditorEffectBlackLight => 'Svartljus';

  @override
  String get videoEditorEffectInstantPhoto => 'Direktbild';

  @override
  String get videoEditorEffectWebcam => 'Webbkamera 2005';

  @override
  String get videoEditorEffectBrokenScreen => 'Trasig skärm';

  @override
  String get videoEditorEffectDigitalRain => 'Digitalt regn';

  @override
  String get videoEditorEffectChalkboard => 'Svart tavla';

  @override
  String get videoEditorEffectUnderwater => 'Under vatten';

  @override
  String get videoEditorEffectBlackHole => 'Svart hål';

  @override
  String get videoEditorEffectInsectEye => 'Insektsöga';

  @override
  String get videoEditorEffectStarGlint => 'Stjärnglans';

  @override
  String get videoEditorEffectTilt3d => '3D-lutning';

  @override
  String get videoEditorEffectFrozenWindow => 'Hängt fönster';

  @override
  String get videoEditorEffectPixelDust => 'Pixeldamm';

  @override
  String get videoEditorEffectRobotVision => 'Robotsyn';

  @override
  String get videoEditorEffectKnitted => 'Stickat';

  @override
  String get videoEditorEffectLineRelief => 'Linjerelief';

  @override
  String get videoEditorEffectFunhouseMirror => 'Skrattspegel';

  @override
  String get videoEditorEffectMirrorLake => 'Spegelsjö';

  @override
  String get videoEditorEffectFrost => 'Isrosor';

  @override
  String get videoEditorEffectNeonFrame => 'Neonram';

  @override
  String get videoEditorEffectPassingCar => 'Förbipasserande bil';

  @override
  String get videoEditorEffectPhotoRain => 'Fotoregn';

  @override
  String get videoEditorEffectScratchArt => 'Skrapkonst';

  @override
  String get videoEditorEffectVinyl => 'Vinylskiva';

  @override
  String get videoEditorEffectSandstorm => 'Sandstorm';

  @override
  String get videoEditorEffectSnow => 'Snö';

  @override
  String get videoEditorEffectConfetti => 'Konfetti';

  @override
  String get videoEditorEffectHearts => 'Hjärtan';

  @override
  String get videoEditorEffectSparkles => 'Gnistor';

  @override
  String get videoEditorEffectRain => 'Regn';

  @override
  String get videoEditorEffectLeaves => 'Löv';

  @override
  String get videoEditorEffectBlossoms => 'Kronblad';

  @override
  String get videoEditorEffectBubbles => 'Bubblor';

  @override
  String get videoEditorEffectBokeh => 'Bokeh';

  @override
  String get videoEditorEffectMusicNotes => 'Noter';

  @override
  String get videoEditorEffectStars => 'Stjärnor';

  @override
  String get videoEditorEffectFireflies => 'Eldflugor';

  @override
  String get videoEditorEffectEmbers => 'Eldgnistor';

  @override
  String get videoEditorEffectMoney => 'Pengar';

  @override
  String get videoEditorEffectBalloons => 'Ballonger';

  @override
  String get videoEditorEffectEmojiRain => 'Emojiregn';

  @override
  String get videoEditorEffectFireworks => 'Fyrverkerier';

  @override
  String get videoEditorEffectFog => 'Dimma';

  @override
  String get videoEditorEffectButterflies => 'Fjärilar';

  @override
  String get videoEditorEffectFlames => 'Lågor';

  @override
  String get videoEditorEffectShootingStars => 'Stjärnfall';

  @override
  String get videoEditorEffectPaperPlanes => 'Pappersflygplan';

  @override
  String get videoEditorEffectStreamers => 'Serpentiner';

  @override
  String get videoEditorEffectDandelions => 'Maskrosor';

  @override
  String get videoEditorEffectBats => 'Fladdermöss';

  @override
  String get videoEditorEffectStarFlight => 'Stjärnfärd';

  @override
  String get videoEditorEffectColorPowder => 'Färgpulver';

  @override
  String get videoEditorEffectTiltShift => 'Tilt-shift';

  @override
  String get videoEditorEffectZoomBlur => 'Zoomoskärpa';

  @override
  String get videoEditorEffectSpinBlur => 'Rotationsoskärpa';

  @override
  String get videoEditorEffectHandheldSway => 'Handhållen kamera';

  @override
  String get videoEditorEffectSpeedLines => 'Fartlinjer';

  @override
  String get videoEditorEffectShockwave => 'Tryckvåg';

  @override
  String get videoEditorEffectSubwoofer => 'Subwoofer';

  @override
  String get videoEditorEffectHeartbeat => 'Hjärtslag';

  @override
  String get videoEditorEffectSlowZoom => 'Långsam zoom';

  @override
  String get videoEditorEffectPlasma => 'Plasma';

  @override
  String get videoEditorEffectEnergyWave => 'Energivåg';

  @override
  String get videoEditorEffectSmokeBurst => 'Rökexplosion';

  @override
  String get videoEditorEffectComic => 'Serie';

  @override
  String get videoEditorEffectSwirl => 'Virvel';

  @override
  String get videoEditorEffectRipple => 'Krusning';

  @override
  String get videoEditorEffectFlutedGlass => 'Räfflat glas';

  @override
  String get videoEditorEffectFrostedGlass => 'Frostat glas';

  @override
  String get videoEditorEffectTunnel => 'Tunnel';

  @override
  String get videoEditorEffectSpiralTunnel => 'Spiraltunnel';

  @override
  String get videoEditorEffectHeatHaze => 'Värmedallring';

  @override
  String get videoEditorEffectShatteredGlass => 'Krossat glas';

  @override
  String get videoEditorEffectTinyPlanet => 'Liten planet';

  @override
  String get videoEditorEffectEightBit => '8-bitars';

  @override
  String get videoEditorEffectAnaglyph => '3D-glasögon';

  @override
  String get videoEditorEffectCamcorder => 'Videokamera';

  @override
  String get videoEditorEffectHandheld => 'Handkonsolskärm';

  @override
  String get videoEditorEffectFilmBurn => 'Bränd film';

  @override
  String get videoEditorEffectLedWall => 'LED-vägg';

  @override
  String get videoEditorEffectCctv => 'Övervakningskamera';

  @override
  String get videoEditorEffectRiso => 'Risotryck';

  @override
  String get videoEditorEffectPopArt => 'Popkonst';

  @override
  String get videoEditorEffectPaperCut => 'Pappersklipp';

  @override
  String get videoEditorEffectCrossStitch => 'Korsstygn';

  @override
  String get videoEditorEffectBricks => 'Byggklossar';

  @override
  String get videoEditorEffectWatercolor => 'Akvarell';

  @override
  String get videoEditorEffectOilPaint => 'Oljemålning';

  @override
  String get videoEditorEffectPencilSketch => 'Blyertsskiss';

  @override
  String get videoEditorEffectNeonEdges => 'Neonkanter';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => 'Glasmålning';

  @override
  String get videoEditorEffectThermal => 'Värmekamera';

  @override
  String get videoEditorEffectNightVision => 'Mörkerseende';

  @override
  String get videoEditorEffectXRay => 'Röntgen';

  @override
  String get videoEditorEffectHologram => 'Hologram';

  @override
  String get videoEditorEffectEmboss => 'Relief';

  @override
  String get videoEditorEffectBlueprint => 'Ritning';

  @override
  String get videoEditorEffectTealOrange => 'Teal & Orange';

  @override
  String get videoEditorEffectWarmFilm => 'Varm film';

  @override
  String get videoEditorEffectSlideFilm => 'Diafilm';

  @override
  String get videoEditorEffectCoolFilm => 'Kall film';

  @override
  String get videoEditorEffectMatte => 'Matt';

  @override
  String get videoEditorEffectBleachBypass => 'Bleach bypass';

  @override
  String get videoEditorEffectCrossProcess => 'Korsframkallning';

  @override
  String get videoEditorEffectGoldenHour => 'Gyllene timmen';

  @override
  String get videoEditorEffectMoonlight => 'Månsken';

  @override
  String get videoEditorEffectSilver => 'Silver';

  @override
  String get videoEditorEffectInfrared => 'Infrarött';

  @override
  String get videoEditorEffectHorror => 'Skräck';

  @override
  String get videoEditorEffectColorSplash => 'Färgaccent';

  @override
  String get videoEditorEffectCyberpunk => 'Cyberpunk';

  @override
  String get videoEditorEffectVaporwave => 'Vaporwave';

  @override
  String get videoEditorEffectRainbowCycle => 'Regnbågscykel';

  @override
  String get videoEditorEffectCategoryRetro => 'Retro';

  @override
  String get videoEditorEffectCategoryArt => 'Konst';

  @override
  String get videoEditorEffectCategoryGlitch => 'Glitch';

  @override
  String get videoEditorEffectCategoryDistort => 'Förvrängning';

  @override
  String get videoEditorEffectCategoryLight => 'Ljus';

  @override
  String get videoEditorEffectCategoryMotion => 'Rörelse';

  @override
  String get videoEditorEffectCategoryTime => 'Tid';

  @override
  String get videoEditorEffectCategoryParticles => 'Partiklar';

  @override
  String get videoEditorEffectCategoryLooks => 'Looks';

  @override
  String get videoEditorEffectCategoryIntro => 'Intro';

  @override
  String get videoEditorEffectCategoryOutro => 'Outro';

  @override
  String get videoEditorEffectCategoryFavorites => 'Favoriter';

  @override
  String get videoEditorEffectCategoryOnVideo => 'I den här videon';

  @override
  String get videoEditorEffectCategoryRecent => 'Senaste';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return 'Lägg till $effect i favoriter';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return 'Ta bort $effect från favoriter';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return '$effect har lagts till i favoriter';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return '$effect har tagits bort från favoriter';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      'Dina favoriter kunde inte uppdateras. Försök igen.';

  @override
  String get videoEditorEffectShapeFadeColor => 'Toningsfärg, svart till vit';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'Kantens mjukhet';

  @override
  String get videoEditorEffectShapeCinemaBars => 'Antal band';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'Antal veck';

  @override
  String get videoEditorEffectShapeFocusBlur => 'Oskärpans styrka';

  @override
  String get videoEditorEffectShapeTvGlow => 'Glödens storlek';

  @override
  String get videoEditorEffectShapeCountdownWear => 'Filmslitage';

  @override
  String get videoEditorEffectShapeGlitchBlocks =>
      'Blockform, kvadrater till remsor';

  @override
  String get videoEditorEffectShapePixelateSize => 'Pixelstorlek';

  @override
  String get videoEditorEffectShapeShutterBlades => 'Antal lameller';

  @override
  String get videoEditorEffectShapeBlindsSlats => 'Antal lameller';

  @override
  String get videoEditorEffectShapeInkDrops => 'Antal bläckdroppar';

  @override
  String get videoEditorEffectShapeZipperTeeth => 'Tändernas storlek';

  @override
  String get videoEditorEffectShapeFogDensity => 'Immans täthet';

  @override
  String get videoEditorEffectShapeWipes => 'Antal torkningar';

  @override
  String get videoEditorEffectShapeFlakeSize => 'Flingornas storlek';

  @override
  String get videoEditorEffectShapeCoinSize => 'Myntets storlek';

  @override
  String get videoEditorEffectShapeBalloonSize => 'Ballongernas storlek';

  @override
  String get videoEditorEffectShapeCloudSize => 'Molnens storlek';

  @override
  String get videoEditorEffectShapePetalSize => 'Kronbladens storlek';

  @override
  String get videoEditorEffectFadeIn => 'Tona in';

  @override
  String get videoEditorEffectFadeOut => 'Tona ut';

  @override
  String get videoEditorEffectCircleOpen => 'Cirkel öppnas';

  @override
  String get videoEditorEffectCircleClose => 'Cirkel stängs';

  @override
  String get videoEditorEffectCinemaOpen => 'Bio öppnas';

  @override
  String get videoEditorEffectCinemaClose => 'Bio stängs';

  @override
  String get videoEditorEffectCurtainOpen => 'Ridån öppnas';

  @override
  String get videoEditorEffectCurtainClose => 'Ridån stängs';

  @override
  String get videoEditorEffectFocusIn => 'Skärpa in';

  @override
  String get videoEditorEffectFocusOut => 'Skärpa ut';

  @override
  String get videoEditorEffectTvOn => 'Tv på';

  @override
  String get videoEditorEffectTvOff => 'Tv av';

  @override
  String get videoEditorEffectCountdown => 'Nedräkning';

  @override
  String get videoEditorEffectGlitchIn => 'Glitch in';

  @override
  String get videoEditorEffectGlitchOut => 'Glitch ut';

  @override
  String get videoEditorEffectPixelateIn => 'Pixla in';

  @override
  String get videoEditorEffectPixelateOut => 'Pixla ut';

  @override
  String get videoEditorEffectShutterOpen => 'Slutaren öppnas';

  @override
  String get videoEditorEffectShutterClose => 'Slutaren stängs';

  @override
  String get videoEditorEffectBlindsOpen => 'Persiennen öppnas';

  @override
  String get videoEditorEffectBlindsClose => 'Persiennen stängs';

  @override
  String get videoEditorEffectEyesOpen => 'Ögonen öppnas';

  @override
  String get videoEditorEffectEyesClose => 'Ögonen stängs';

  @override
  String get videoEditorEffectInkIn => 'Bläck in';

  @override
  String get videoEditorEffectInkOut => 'Bläck ut';

  @override
  String get videoEditorEffectZipperOpen => 'Dragkedjan öppnas';

  @override
  String get videoEditorEffectZipperClose => 'Dragkedjan stängs';

  @override
  String get videoEditorEffectBurnIn => 'Bränns fram';

  @override
  String get videoEditorEffectBurnOut => 'Bränns bort';

  @override
  String get videoEditorEffectFoggyGlass => 'Immig ruta';

  @override
  String get videoEditorEffectFoggedUp => 'Rutan immar igen';

  @override
  String get videoEditorEffectSnowWiper => 'Vindrutetorkare';

  @override
  String get videoEditorEffectSnowedIn => 'Insnöad';

  @override
  String get videoEditorEffectDayNight => 'Dag och natt';

  @override
  String get videoEditorEffectFourSeasons => 'Fyra årstider';

  @override
  String get videoEditorEffectCube => 'Kub';

  @override
  String get videoEditorEffectBurningMotion => 'Brinnande rörelse';

  @override
  String get videoEditorEffectEmojiMosaic => 'Emojimosaik';

  @override
  String get videoEditorEffectSandDrawing => 'Sandteckning';

  @override
  String get videoEditorEffectSnowCover => 'Snötäcke';

  @override
  String get videoEditorEffectSparkler => 'Tomtebloss';

  @override
  String get videoEditorEffectGhosts => 'Spöken';

  @override
  String get videoEditorEffectEndlessZoom => 'Oändlig zoom';

  @override
  String get videoEditorEffectZoetrope => 'Zoetrop';

  @override
  String get videoEditorEffectDoodleNotebook => 'Klotterblock';

  @override
  String get videoEditorEffectHeartBokeh => 'Hjärtbokeh';

  @override
  String get videoEditorEffectConfettiCannon => 'Konfettikanon';

  @override
  String get videoEditorEffectScratchOff => 'Skrapa fram';

  @override
  String get videoEditorEffectScratchCard => 'Skraplott';

  @override
  String get videoEditorEffectBalloonsAway => 'Ballonger lyfter';

  @override
  String get videoEditorEffectBalloonWall => 'Ballongvägg';

  @override
  String get videoEditorEffectCloudsPart => 'Molnen skingras';

  @override
  String get videoEditorEffectCloudsClose => 'Molnen sluts';

  @override
  String get videoEditorEffectPetalsAway => 'Bortblåsta kronblad';

  @override
  String get videoEditorEffectRosePetals => 'Rosenblad';

  @override
  String get videoEditorFilterCategoryNatural => 'Naturlig';

  @override
  String get videoEditorFilterCategoryVibrant => 'Färgstark';

  @override
  String get videoEditorFilterCategoryWarm => 'Varm';

  @override
  String get videoEditorFilterCategoryCool => 'Kall';

  @override
  String get videoEditorFilterCategoryVintage => 'Vintage';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'Svartvitt';

  @override
  String get videoEditorFilterCategoryTints => 'Toner';

  @override
  String get videoEditorEffectSearchHint => 'Sök effekter';

  @override
  String get videoEditorEffectSearchNoResults =>
      'Inga effekter hittades. Prova ett annat ord.';

  @override
  String get videoEditorFilterSearchHint => 'Sök filter';

  @override
  String get videoEditorFilterSearchNoResults =>
      'Inga filter hittades. Prova ett annat ord.';

  @override
  String get videoEditorPickerSearchClose => 'Stäng sökningen';

  @override
  String get videoEditorFilterSettingsOpen => 'Filterinställningar';

  @override
  String get videoEditorFilterLightTitle => 'Ljus';

  @override
  String get videoEditorFilterLightReset => 'Återställ ljus';

  @override
  String get videoEditorFilterColorReset => 'Återställ färg';

  @override
  String get videoEditorFilterOverlayTitle => 'Överlägg';

  @override
  String get videoEditorFilterOverlayReset => 'Återställ överlägg';

  @override
  String get videoEditorFilterCastTitle => 'Färgstick';

  @override
  String get videoEditorFilterCastReset => 'Återställ färgstick';

  @override
  String get videoEditorFilterBalanceTitle => 'Färgbalans';

  @override
  String get videoEditorFilterBalanceReset => 'Återställ färgbalans';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => 'Antal';

  @override
  String get videoEditorDropsSizeLabel => 'Storlek';

  @override
  String get videoEditorDropsSpeedLabel => 'Hastighet';

  @override
  String get videoEditorDropsFrostLabel => 'Frost';

  @override
  String get videoEditorDropsFringesLabel => 'Färgkanter';

  @override
  String get videoEditorDropsShuffle => 'Blanda';

  @override
  String get videoEditorEffectsTimeReplaced =>
      'En Tid-effekt eller Datamosh i taget. Två tillsammans skulle se annorlunda ut efter exporten, så vi har ersatt den andra här.';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      'En Tid-effekt eller Datamosh i taget. Två tillsammans skulle se annorlunda ut efter exporten.';

  @override
  String get videoEditorEffectsOnBeat => 'I takt';

  @override
  String get videoEditorEffectsOnBeatFinding => 'Letar efter takten…';

  @override
  String get videoEditorEffectsOnBeatNoBeat =>
      'Ingen jämn takt i det här ljudet';

  @override
  String get videoEditorEffectsOnBeatNoSound =>
      'Lägg till musik eller slå på ljudet i ett klipp';

  @override
  String get videoEditorEffectsFollowSound => 'Följ ljudet';

  @override
  String get videoEditorEffectsFollowSoundOff => 'Av';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'Allt';

  @override
  String get videoEditorEffectsFollowSoundBass => 'Bas';

  @override
  String get videoEditorEffectsFollowSoundMids => 'Mellanregister';

  @override
  String get videoEditorEffectsFollowSoundHighs => 'Diskant';

  @override
  String get videoEditorEffectsFollowSoundListening => 'Lyssnar på ljudet…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'Ljudet gick inte att läsa, så effekten ligger kvar som den är';

  @override
  String get videoEditorEffectSettingsOpen => 'Effektinställningar';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return 'Inställningar: $effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds s';
  }

  @override
  String get videoEditorEffectHitDuration => 'Längd';

  @override
  String get videoEditorEffectHitRepeat => 'Upprepa';

  @override
  String get videoEditorEffectHitOnce =>
      'En gång, där effekten börjar på tidslinjen';

  @override
  String get videoEditorEffectHitInterval => 'Intervall';

  @override
  String get videoEditorEffectLookTitle => 'Utseende';

  @override
  String get videoEditorEffectHitHorizontal => 'Horisontell position';

  @override
  String get videoEditorEffectHitVertical => 'Vertikal position';

  @override
  String get videoEditorEffectHitReach => 'Räckvidd';

  @override
  String get videoEditorEffectHitShake => 'Skakning';

  @override
  String get videoEditorEffectHitPunch => 'Zoomstöt';

  @override
  String get videoEditorEffectLookReset => 'Återställ utseende';

  @override
  String get videoEditorEffectTimingTitle => 'Timing';

  @override
  String get videoEditorEffectTimingReset => 'Återställ timing';

  @override
  String get videoEditorEffectMotionTitle => 'Rörelse';

  @override
  String get videoEditorEffectMotionReset => 'Återställ rörelse';

  @override
  String get videoEditorEffectSettingFocus => 'Fokus';

  @override
  String get videoEditorEffectSettingWidth => 'Bredd';

  @override
  String get videoEditorEffectSettingDirection => 'Riktning';

  @override
  String get videoEditorEffectSettingHorizontal => 'Vågrät';

  @override
  String get videoEditorEffectSettingVertical => 'Lodrät';

  @override
  String get videoEditorEffectSettingClockwise => 'Medurs';

  @override
  String get videoEditorEffectSettingAnticlockwise => 'Moturs';

  @override
  String get videoEditorEffectSettingZoomIn => 'Zooma in';

  @override
  String get videoEditorEffectSettingZoomOut => 'Zooma ut';

  @override
  String get videoEditorEffectSettingSpacing => 'Avstånd';

  @override
  String get videoEditorEffectSettingAngle => 'Vinkel';

  @override
  String get videoEditorEffectSettingHue => 'Nyans';

  @override
  String get videoEditorEffectSettingLength => 'Längd';

  @override
  String get videoEditorEffectSettingSensitivity => 'Känslighet';

  @override
  String get videoEditorEffectSettingPosition => 'Position';

  @override
  String get videoEditorEffectSettingWind => 'Vind';

  @override
  String get videoEditorEffectSettingDotSize => 'Punktstorlek';

  @override
  String get videoEditorEffectSettingOutline => 'Kontur';

  @override
  String get videoEditorEffectSettingDepth => 'Djup';

  @override
  String get videoEditorEffectSettingLevels => 'Nivåer';

  @override
  String get videoEditorEffectSettingPixelSize => 'Pixelstorlek';

  @override
  String get videoEditorEffectSettingOffset => 'Förskjutning';

  @override
  String get videoEditorEffectSettingBrushSize => 'Penselstorlek';

  @override
  String get videoEditorEffectSettingDensity => 'Täthet';

  @override
  String get videoEditorEffectSettingGrain => 'Korn';

  @override
  String get videoEditorEffectSettingGrid => 'Rutnät';

  @override
  String get videoEditorEffectSettingLayers => 'Lager';

  @override
  String get videoEditorEffectSettingShadow => 'Skugga';

  @override
  String get videoEditorEffectSettingFirstInk => 'Första färgen';

  @override
  String get videoEditorEffectSettingSecondInk => 'Andra färgen';

  @override
  String get videoEditorEffectSettingLeftLight => 'Vänster ljus';

  @override
  String get videoEditorEffectSettingRightLight => 'Höger ljus';

  @override
  String get videoEditorEffectSettingColors => 'Färger';

  @override
  String get videoEditorEffectSettingOriginalColors => 'Original';

  @override
  String get videoEditorEffectSettingSingleColor => 'En färg';

  @override
  String get videoEditorEffectSettingDelay => 'Fördröjning';

  @override
  String get videoEditorEffectSettingDown => 'Nedåt';

  @override
  String get videoEditorEffectSettingUp => 'Uppåt';

  @override
  String get videoEditorEffectSettingRight => 'Åt höger';

  @override
  String get videoEditorEffectSettingLeft => 'Åt vänster';

  @override
  String get videoEditorEffectSettingFrequency => 'Frekvens';

  @override
  String get videoEditorEffectSettingDistance => 'Avstånd';

  @override
  String get videoEditorEffectSettingScanlines => 'Bildlinjer';

  @override
  String get videoEditorEffectSettingGrainSize => 'Kornstorlek';

  @override
  String get videoEditorEffectSettingSepia => 'Sepia';

  @override
  String get videoEditorEffectSettingFlicker => 'Flimmer';

  @override
  String get videoEditorEffectSettingGlow => 'Glöd';

  @override
  String get videoEditorEffectSettingVignette => 'Vinjett';

  @override
  String get videoEditorEffectSettingTempo => 'Tempo';

  @override
  String get videoEditorEffectSettingWavelength => 'Våglängd';

  @override
  String get videoEditorEffectSettingRecLight => 'Blinkande REC';

  @override
  String get videoEditorEffectSettingDateStamp => 'Datumstämpel';

  @override
  String get videoEditorEffectSettingDate => 'Datum';

  @override
  String get videoEditorEffectSettingDateFormat => 'Format';

  @override
  String get videoEditorEffectSettingTime => 'Tid';

  @override
  String get videoEditorEffectSettingLightShade => 'Ljus nyans';

  @override
  String get videoEditorEffectSettingDarkShade => 'Mörk nyans';

  @override
  String get videoEditorEffectSettingRange => 'Omfång';

  @override
  String get videoEditorEffectSettingSoftness => 'Mjukhet';

  @override
  String get videoEditorEffectSettingShape => 'Form';

  @override
  String get videoEditorEffectSettingLoop => 'Oändlighet';

  @override
  String get videoEditorEffectSettingEmoji => 'Emoji';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'Fler emojier';

  @override
  String get videoEditorEffectSettingRoll => 'Lutning';

  @override
  String get videoEditorEffectSettingStrength => 'Styrka';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect i takt';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel => 'Öppna justeringsredigeraren';

  @override
  String get videoEditorTuneBrightness => 'Ljusstyrka';

  @override
  String get videoEditorTuneContrast => 'Kontrast';

  @override
  String get videoEditorTuneSaturation => 'Mättnad';

  @override
  String get videoEditorTuneExposure => 'Exponering';

  @override
  String get videoEditorTuneHue => 'Nyans';

  @override
  String get videoEditorTuneTemperature => 'Temperatur';

  @override
  String get videoEditorTuneTint => 'Färgton';

  @override
  String get videoEditorTuneFade => 'Uttoning';

  @override
  String get videoEditorTuneHighlights => 'Högdagrar';

  @override
  String get videoEditorTuneShadows => 'Skuggor';

  @override
  String get videoEditorTuneVibrance => 'Lyster';

  @override
  String get videoEditorTuneSharpen => 'Skärpa';

  @override
  String get videoEditorTuneColor => 'Färg';

  @override
  String get videoEditorTuneCurve => 'Kurva';

  @override
  String get videoEditorTuneLightness => 'Luminans';

  @override
  String get videoEditorTuneColorRed => 'Röd';

  @override
  String get videoEditorTuneColorOrange => 'Orange';

  @override
  String get videoEditorTuneColorYellow => 'Gul';

  @override
  String get videoEditorTuneColorGreen => 'Grön';

  @override
  String get videoEditorTuneColorAqua => 'Turkos';

  @override
  String get videoEditorTuneColorBlue => 'Blå';

  @override
  String get videoEditorTuneColorPurple => 'Lila';

  @override
  String get videoEditorTuneColorMagenta => 'Magenta';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => 'Svärta';

  @override
  String get videoEditorTuneCurveMidtones => 'Mellantoner';

  @override
  String get videoEditorTuneCurveWhites => 'Vithet';

  @override
  String get videoEditorTuneChanged => 'Ändrad';

  @override
  String get videoEditorAudioLabel => 'Ljud';

  @override
  String get videoEditorAddTitle => 'Lägg till';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'Öppna bibliotek';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'Öppna ljudredigerare';

  @override
  String get videoEditorCaptionsLabel => 'Undertexter';

  @override
  String get videoEditorOpenCaptionsSemanticLabel =>
      'Öppna undertextredigeraren';

  @override
  String get videoEditorCaptionsStyleTab => 'Stil';

  @override
  String get videoEditorCaptionsCcOnly => 'Bara CC';

  @override
  String get videoEditorCaptionsCcOnlyHint =>
      'Tittare kan slå på och av undertexterna.';

  @override
  String get videoEditorCaptionsBurnedInHint =>
      'Undertexterna är en del av videon och syns alltid.';

  @override
  String get videoEditorCaptionsCueStart => 'Start';

  @override
  String get videoEditorCaptionsCueEnd => 'Slut';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel => 'Position i videon';

  @override
  String get videoEditorCaptionsPresetCustom => 'Egen';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'Egen stil';

  @override
  String get videoEditorCaptionsCustomApply => 'Använd';

  @override
  String get videoEditorCaptionsCustomFont => 'Typsnitt';

  @override
  String get videoEditorCaptionsCustomTextColor => 'Textfärg';

  @override
  String get videoEditorCaptionsCustomBackground => 'Bakgrund';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => 'Bakgrundsfärg';

  @override
  String get videoEditorCaptionsCustomHighlightColor => 'Markeringsfärg';

  @override
  String get videoEditorCaptionsCustomAnimation => 'Animation';

  @override
  String get videoEditorCaptionsAnimationNone => 'Ingen';

  @override
  String get videoEditorCaptionsAnimationFade => 'Tona';

  @override
  String get videoEditorCaptionsAnimationPop => 'Pop';

  @override
  String get videoEditorCaptionsAnimationSpring => 'Fjäder';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'Karaoke';

  @override
  String get videoEditorCaptionsEditTitle => 'Undertexter';

  @override
  String get videoEditorCaptionsGeneratingTitle => 'Lyssnar…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle =>
      'Vi gör undertextförslag av ditt ljud.';

  @override
  String get videoEditorCaptionsReadyAnnouncement => 'Undertexterna är klara';

  @override
  String get videoEditorCaptionsNoSpeechTitle => 'Vi hörde inget tal';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle =>
      'Du kan ändå skriva undertexterna själv.';

  @override
  String get videoEditorCaptionsUnavailableTitle =>
      'Taligenkänning är inte tillgängligt på den här enheten';

  @override
  String get videoEditorCaptionsUnavailableSubtitle =>
      'Du kan skriva undertexterna själv.';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle =>
      'Taligenkänning är inte tillåtet';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      'Aktivera det i Inställningar eller skriv undertexterna själv.';

  @override
  String get videoEditorCaptionsFailedTitle =>
      'Transkriberingen fungerade inte den här gången';

  @override
  String get videoEditorCaptionsFailedSubtitle =>
      'Du kan skriva undertexterna själv.';

  @override
  String get videoEditorCaptionsStartEmptyButton => 'Skriv undertexterna själv';

  @override
  String get videoEditorCaptionsAddCue => 'Lägg till undertext';

  @override
  String get videoEditorCaptionsCueTextHint => 'Undertextens text';

  @override
  String get videoEditorCaptionsDeleteTrack => 'Ta bort alla undertexter';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle =>
      'Ta bort undertexterna?';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'All text och timing försvinner.';

  @override
  String get videoEditorCaptionsCloseSemanticLabel =>
      'Stäng undertextredigeraren';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => 'Bekräfta undertexter';

  @override
  String get videoEditorCaptionsPresetTitle => 'Undertextstil';

  @override
  String get videoEditorCaptionsPresetSaved => 'Sparade';

  @override
  String get videoEditorCaptionsSavedStylesTitle => 'Sparade stilar';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent => 'Spara aktuell stil';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'Inget sparat än. Sätt ihop en egen stil, spara den här och använd looken i nästa video.';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed =>
      'Det gick inte att läsa in dina sparade stilar.';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'Stilens namn';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'Spara stil';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => 'Spara';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle => 'Byt namn på stil';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => 'Byt namn';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return 'Ta bort ”$name”?';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'Undertexter som redan använder stilen behåller sin look.';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return 'Använd $name';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return 'Fler alternativ för $name';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return 'Dra för att flytta $name';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return 'Sparad som ”$name”';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed =>
      'Det gick inte att spara stilen.';

  @override
  String get videoEditorTitleStylesLabel => 'Stilar';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel =>
      'Sparade stilar för den här texten';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'Inget sparat än. Ge texten den look du vill ha, spara den här och använd den i nästa video.';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'Text som redan använder stilen behåller sin look.';

  @override
  String get videoEditorEffectStylesTitle => 'Effektstilar';

  @override
  String get videoEditorEffectStylesReadyMade => 'Färdiga';

  @override
  String get videoEditorEffectStyleHomeVideo => 'Hemvideo';

  @override
  String get videoEditorEffectStyleSilentMovie => 'Stumfilm';

  @override
  String get videoEditorEffectStyleDaydream => 'Dagdröm';

  @override
  String get videoEditorEffectStyleSummerEvening => 'Sommarkväll';

  @override
  String get videoEditorEffectStyleClubNight => 'Klubbnatt';

  @override
  String get videoEditorEffectStyleNeonRain => 'Neonregn';

  @override
  String get videoEditorEffectStyleHauntedNight => 'Spöknatt';

  @override
  String get videoEditorEffectStyleComicAction => 'Serieaction';

  @override
  String get videoEditorEffectStylesSaveCurrent =>
      'Spara den här videons effekter';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'När du använder en stil ersätts videons effekter. Med Ångra får du tillbaka dem.';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'Lägg först till en effekt i den här videon och spara sedan looken här.';

  @override
  String get videoEditorEffectStylesEmpty =>
      'Inget sparat än. Spara din mix av effekter här och ge nästa video samma look med ett tryck.';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'Videor som redan använder stilen behåller sina effekter.';

  @override
  String get videoEditorCaptionsPresetClassic => 'Klassisk';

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
  String get videoEditorCaptionsPresetHeadline => 'Rubrik';

  @override
  String get videoEditorCaptionsPresetTypewriter => 'Skrivmaskin';

  @override
  String get videoEditorCaptionsPresetMarker => 'Märkpenna';

  @override
  String get videoEditorCaptionsPresetScript => 'Kalligrafi';

  @override
  String get videoEditorCaptionsPresetRetro => 'Retro';

  @override
  String get videoEditorCaptionsPresetElegant => 'Elegant';

  @override
  String get videoEditorCaptionsPresetBubble => 'Bubbla';

  @override
  String get videoEditorCaptionsPresetNeon => 'Neon';

  @override
  String get videoEditorCaptionsPresetBold => 'Fet';

  @override
  String get videoEditorCaptionsPresetDreamy => 'Drömsk';

  @override
  String get videoEditorCaptionsPresetOcean => 'Ocean';

  @override
  String get videoEditorCaptionsPresetSunny => 'Solig';

  @override
  String get videoEditorCaptionsPresetHandwritten => 'Handskriven';

  @override
  String get videoEditorCaptionsPresetSerif => 'Serif';

  @override
  String get videoEditorCaptionsPresetStamp => 'Stämpel';

  @override
  String get videoEditorCaptionsPresetOutline => 'Kontur';

  @override
  String get videoEditorCaptionsPresetSpotlight => 'Strålkastare';

  @override
  String get videoEditorCaptionsPresetHype => 'Hype';

  @override
  String get videoEditorCaptionsPresetMinimal => 'Minimal';

  @override
  String get videoEditorCaptionsPresetHighlighter => 'Överstrykning';

  @override
  String get videoEditorCaptionsPresetGlow => 'Glöd';

  @override
  String get videoEditorCaptionsPresetComic => 'Serie';

  @override
  String get videoEditorCaptionsPresetCandy => 'Godis';

  @override
  String get videoEditorCaptionsPresetArcade => 'Arkad';

  @override
  String get videoEditorCaptionsPresetCinema => 'Bio';

  @override
  String get videoEditorCaptionsPresetWordBox => 'Ordruta';

  @override
  String get videoEditorCaptionsPresetWordPop => 'Ord-pop';

  @override
  String get videoEditorCaptionsPresetSingAlong => 'Allsång';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'Teleprompter';

  @override
  String get videoEditorCaptionsPresetOneWord => 'Ett ord';

  @override
  String get videoEditorCaptionsPresetTyping => 'Skriver';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'Biogul';

  @override
  String get videoEditorCaptionsPresetTerminal => 'Terminal';

  @override
  String get videoEditorOpenTextSemanticLabel => 'Öppna textredigerare';

  @override
  String get videoEditorOpenDrawSemanticLabel => 'Öppna ritredigerare';

  @override
  String get videoEditorOpenBlurSemanticLabel =>
      'Sudda ut eller pixla en del av videon';

  @override
  String get videoEditorOpenFilterSemanticLabel => 'Öppna filtereditor';

  @override
  String get videoEditorOpenStickerSemanticLabel =>
      'Öppna klistermärkesredigerare';

  @override
  String get videoEditorAudioVisualizerLabel => 'Visualiserare';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      'Lägg till en visualiserare som rör sig med ljudet';

  @override
  String get videoEditorAudioVisualizerColorLabel => 'Visualiserarens färg';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'Staplar';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'Spegel';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'Våg';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'Cirkel';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'Röst';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'Block';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'Blobb';

  @override
  String get videoEditorAudioVisualizerAdd => 'Lägg till visualiserare';

  @override
  String get videoEditorAudioVisualizerDensityLabel => 'Täthet';

  @override
  String get videoEditorAudioVisualizerDensityFewer => 'Färre';

  @override
  String get videoEditorAudioVisualizerDensityMore => 'Fler';

  @override
  String get videoEditorAudioVisualizerReactionLabel => 'Reaktion';

  @override
  String get videoEditorAudioVisualizerReactionCalm => 'Lugn';

  @override
  String get videoEditorAudioVisualizerReactionLively => 'Livlig';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'Stapelbredd';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => 'Smal';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => 'Bred';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'Exempelbeat';

  @override
  String get videoEditorSaveDraftTitle => 'Spara ditt utkast?';

  @override
  String get videoEditorSaveDraftSubtitle =>
      'Spara dina redigeringar till senare, eller kasta dem och lämna redigeraren.';

  @override
  String get videoEditorSaveDraftButton => 'Spara utkast';

  @override
  String get videoEditorDiscardChangesButton => 'Kasta ändringar';

  @override
  String get videoEditorKeepEditingButton => 'Fortsätt redigera';

  @override
  String get videoEditorDeleteLayerDropZone => 'Släppzon för att ta bort lager';

  @override
  String get videoEditorReleaseToDeleteLayer => 'Släpp för att ta bort lager';

  @override
  String get videoEditorDoneLabel => 'Klar';

  @override
  String get videoEditorPlayPauseSemanticLabel => 'Spela upp eller pausa video';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return 'Ogiltig delningsposition. Båda klippen måste vara minst $minDurationMs ms långa.';
  }

  @override
  String get videoEditorSaveSelectedClip => 'Spara valt klipp';

  @override
  String get videoEditorSaveClip => 'Spara klipp';

  @override
  String get videoEditorClipSavedSuccess => 'Klipp sparat i bibliotek';

  @override
  String get videoEditorClipSaveFailed => 'Det gick inte att spara klipp';

  @override
  String get videoEditorColorPickerSemanticLabel => 'Färgväljare';

  @override
  String get videoEditorUndoSemanticLabel => 'Ångra';

  @override
  String get videoEditorRedoSemanticLabel => 'Gör om';

  @override
  String get videoEditorTextColorSemanticLabel => 'Textfärg';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'Textjustering';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'Textbakgrund';

  @override
  String get videoEditorTextDontWrap => 'Bryt inte rader';

  @override
  String get videoEditorTextWrapAtEdges => 'Radbryt vid kanterna';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'Textstil';

  @override
  String get videoEditorTextOutline => 'Kontur';

  @override
  String get videoEditorTextOutlineThickness => 'Konturtjocklek';

  @override
  String get videoEditorTextOutlineColor => 'Konturfärg';

  @override
  String get videoEditorTextShadow => 'Skugga';

  @override
  String get videoEditorTextShadowStrength => 'Skuggstyrka';

  @override
  String get videoEditorTextShadowColor => 'Skuggfärg';

  @override
  String get videoEditorTextLook => 'Effekt';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'Glans';

  @override
  String get videoEditorTextLookHollow => 'Ihålig';

  @override
  String get videoEditorTextLookChrome => 'Krom';

  @override
  String get videoEditorTextLookBreathe => 'Andas';

  @override
  String get videoEditorTextLookEclipse => 'Förmörkelse';

  @override
  String get videoEditorTextLookOnFire => 'I lågor';

  @override
  String get videoEditorTextLookGold => 'Guld';

  @override
  String get videoEditorTextLookFillUp => 'Fyllning';

  @override
  String get videoEditorTextLookDrip => 'Droppande';

  @override
  String get videoEditorTextLookPixel => 'Pixel';

  @override
  String get videoEditorTextLookJelly => 'Gelé';

  @override
  String get videoEditorTextLookZoomTrail => 'Zoomspår';

  @override
  String get videoEditorTextLookSnowedIn => 'Insnöad';

  @override
  String get videoEditorTextLookDancing => 'Dansande';

  @override
  String get videoEditorTextLookScramble => 'Omkastad';

  @override
  String get videoEditorTextLookLava => 'Lava';

  @override
  String get videoEditorTextLookCodeRain => 'Kodregn';

  @override
  String get videoEditorTextLookSplitFlap => 'Klapptavla';

  @override
  String get videoEditorTextLookEarthquake => 'Jordbävning';

  @override
  String get videoEditorTextLookShatter => 'Skärvor';

  @override
  String get videoEditorTextLookCoinFlip => 'Slant';

  @override
  String get videoEditorTextLookDomino => 'Domino';

  @override
  String get videoEditorTextLookOnStrings => 'På trådar';

  @override
  String get videoEditorTextLookRansomNote => 'Hotbrev';

  @override
  String get videoEditorTextLookMagnifier => 'Lupp';

  @override
  String get videoEditorTextLookLeopard => 'Leopard';

  @override
  String get videoEditorTextLookDiscoBall => 'Discokula';

  @override
  String get videoEditorTextLookSprayPaint => 'Sprejfärg';

  @override
  String get videoEditorTextLookSynthwave => 'Synthwave';

  @override
  String get videoEditorTextLookTumble => 'Tumlande';

  @override
  String get videoEditorTextLookBlownAway => 'Bortblåst';

  @override
  String get videoEditorTextLookGooglyEyes => 'Rullögon';

  @override
  String get videoEditorTextLookLittleLegs => 'Små ben';

  @override
  String get videoEditorTextLookRedacted => 'Censurerat';

  @override
  String get videoEditorTextLookClouds => 'Moln';

  @override
  String get videoEditorTextLookWordTiles => 'Bokstavsbrickor';

  @override
  String get videoEditorTextLookSparkler => 'Tomtebloss';

  @override
  String get videoEditorTextLookContourLines => 'Höjdkurvor';

  @override
  String get videoEditorTextLookSlotMachine => 'Enarmad bandit';

  @override
  String get videoEditorTextLookPopcorn => 'Popcorn';

  @override
  String get videoEditorTextLookWhirlwind => 'Virvelvind';

  @override
  String get videoEditorTextLookParachutes => 'Fallskärmar';

  @override
  String get videoEditorTextLookStrength => 'Effektstyrka';

  @override
  String get videoEditorTextLineHeight => 'Radhöjd';

  @override
  String get videoEditorTextLetterSpacing => 'Teckenavstånd';

  @override
  String get videoEditorTextBold => 'Fet';

  @override
  String get videoEditorTextItalic => 'Kursiv';

  @override
  String get videoEditorTextUnderline => 'Understruken';

  @override
  String get videoEditorTextStrikethrough => 'Genomstruken';

  @override
  String get videoEditorTextUppercase => 'Versaler';

  @override
  String get videoEditorTextCurve => 'Böjning';

  @override
  String get videoEditorTextStyleFormat => 'Format';

  @override
  String get videoEditorTextThickness => 'Tjocklek';

  @override
  String get videoEditorTextStrength => 'Styrka';

  @override
  String get videoEditorTextStyleInUse => 'Används';

  @override
  String get videoEditorTextFillSolid => 'Enfärgad';

  @override
  String get videoEditorTextFillGradient => 'Övertoning';

  @override
  String get videoEditorTextGradientPresets => 'Förinställningar';

  @override
  String get videoEditorTextGradientColors => 'Färger';

  @override
  String get videoEditorTextGradientAddColor => 'Lägg till färg';

  @override
  String get videoEditorTextGradientRemoveColor => 'Ta bort sista färgen';

  @override
  String get videoEditorTextGradientSunset => 'Solnedgång';

  @override
  String get videoEditorTextGradientOcean => 'Hav';

  @override
  String get videoEditorTextGradientRainbow => 'Regnbåge';

  @override
  String get videoEditorTextGradientMint => 'Mint';

  @override
  String get videoEditorTextGradientCandy => 'Godis';

  @override
  String get videoEditorTextGradientAurora => 'Norrsken';

  @override
  String get videoEditorTextGradientLeftToRight => 'Från vänster till höger';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight =>
      'Från övre vänstra till nedre högra hörnet';

  @override
  String get videoEditorTextGradientTopToBottom => 'Uppifrån och ned';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft =>
      'Från övre högra till nedre vänstra hörnet';

  @override
  String get videoEditorTextGradientRightToLeft => 'Från höger till vänster';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft =>
      'Från nedre högra till övre vänstra hörnet';

  @override
  String get videoEditorTextGradientBottomToTop => 'Nedifrån och upp';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight =>
      'Från nedre vänstra till övre högra hörnet';

  @override
  String get videoEditorFontSemanticLabel => 'Typsnitt';

  @override
  String get videoEditorFontCategorySans => 'Sans serif';

  @override
  String get videoEditorFontCategoryHeadline => 'Rubriker';

  @override
  String get videoEditorFontCategoryScript => 'Skrivstil och handskrift';

  @override
  String get videoEditorFontCategorySerif => 'Serif';

  @override
  String get videoEditorFontCategoryEffect => 'Kontur och effekt';

  @override
  String get videoEditorFontCategoryMono => 'Mono och tech';

  @override
  String get videoEditorFontCategoryThemed => 'Teman';

  @override
  String get videoEditorFontCategoryOtherScripts => 'Andra skriftsystem';

  @override
  String get videoEditorStickerCategoryParty => 'Fest och musik';

  @override
  String get videoEditorStickerCategoryHands => 'Händer och ansikten';

  @override
  String get videoEditorStickerCategoryRetro => 'Retro och teknik';

  @override
  String get videoEditorStickerCategoryTravel => 'Sport och resor';

  @override
  String get videoEditorStickerCategorySigns => 'Skyltar';

  @override
  String get videoEditorStickerCategoryEveryday => 'Vardag och skönhet';

  @override
  String get videoEditorNoStickersFound => 'Inga stickers hittades';

  @override
  String get videoEditorNoStickersAvailable => 'Inga stickers tillgängliga';

  @override
  String get videoEditorFailedLoadStickers =>
      'Det gick inte att ladda stickers';

  @override
  String get videoEditorVoiceOverLabel => 'Voice-over';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return 'Inspelning $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel => 'Spela in en voice-over';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel => 'Starta inspelning';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => 'Stoppa inspelning';

  @override
  String get videoEditorVoiceOverHint =>
      'Tryck för att spela in. Lägg till hur många tagningar du vill.';

  @override
  String get videoEditorCensorHint => 'Dra över det du vill dölja.';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count inspelningar',
      one: '1 inspelning',
      zero: 'Inga inspelningar än',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => 'Ta bort senaste inspelningen';

  @override
  String get videoEditorVoiceOverPermissionTitle => 'Mikrofonåtkomst krävs';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'Tillåt åtkomst till mikrofonen för att spela in en voice-over.';

  @override
  String get videoEditorVoiceOverOpenSettings => 'Öppna inställningar';

  @override
  String get videoEditorVoiceOverRecordingStarted => 'Inspelning startad';

  @override
  String get videoEditorVoiceOverRecordingSaved => 'Inspelning sparad';

  @override
  String get videoEditorVoiceOverTooLong =>
      'Inspelningen är längre än din video';

  @override
  String get videoEditorPlaySemanticLabel => 'Spela';

  @override
  String get videoEditorPauseSemanticLabel => 'Pausa';

  @override
  String get videoEditorVolumeSemanticLabel => 'Justera volym';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return 'Volym $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => 'Dra för att justera';

  @override
  String get videoEditorDetachLabel => 'Lossa';

  @override
  String get videoEditorDetachSemanticLabel =>
      'Lossa valt klipp från tidslinjen';

  @override
  String get videoEditorDetachTitle => 'Lossa klipp';

  @override
  String get videoEditorDetachDescription =>
      'Klippet flyttas till ytan, där du kan placera det var du vill. Vad tar dess plats på tidslinjen?';

  @override
  String get videoEditorDetachReplaceRemove => 'Inget';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'Slut luckan – allt efter börjar tidigare.';

  @override
  String get videoEditorDetachReplaceColor => 'Färg';

  @override
  String get videoEditorDetachReplaceColorDetail =>
      'Håller en enfärgad yta lika länge som klippet varade.';

  @override
  String get videoEditorDetachReplaceImage => 'Foto';

  @override
  String get videoEditorDetachReplaceImageDetail =>
      'Ta ett foto som håller platsen.';

  @override
  String get videoEditorDetachedClipLabel => 'Lossat klipp';

  @override
  String get videoEditorDetachProgressLabel => 'Kopplar loss klippet …';

  @override
  String get videoEditorDetachFailed =>
      'Det gick inte att lossa klippet. Din tidslinje är oförändrad.';

  @override
  String get videoEditorFreezeFrameLabel => 'Frys';

  @override
  String get videoEditorFreezeFrameSemanticLabel =>
      'Frys bildrutan under uppspelningshuvudet';

  @override
  String get videoEditorFreezeFrameProgressLabel => 'Fryser bildrutan …';

  @override
  String get videoEditorFreezeFrameFailed =>
      'Det gick inte att frysa bildrutan. Din tidslinje är oförändrad.';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'Flytta uppspelningshuvudet till det valda klippet för att frysa en bildruta.';

  @override
  String get videoEditorDetachImagePickFailed =>
      'Det gick inte att läsa in fotot.';

  @override
  String get videoEditorReattachLabel => 'Lägg tillbaka';

  @override
  String get videoEditorReattachSemanticLabel =>
      'Lägg tillbaka valt klipp på tidslinjen';

  @override
  String get videoEditorBackdropLabel => 'Bakgrund';

  @override
  String get videoEditorBackdropSemanticLabel =>
      'Ändra bakgrunden som håller platsen';

  @override
  String get videoEditorBackdropTitle => 'Ändra bakgrund';

  @override
  String get videoEditorBackdropDescription =>
      'Platsen håller en stillbild lika länge som klippet du lossade varade. Vad ska den visa?';

  @override
  String get videoEditorBackdropColorDetail =>
      'Välj en enfärgad yta, eller justera den som finns.';

  @override
  String get videoEditorBackdropImageDetail =>
      'Ta ett nytt foto som håller platsen.';

  @override
  String get videoEditorBackdropProgressLabel => 'Ändrar bakgrunden …';

  @override
  String get videoEditorBackdropFailed =>
      'Det gick inte att ändra bakgrunden. Platsen har kvar den förra.';

  @override
  String get videoEditorChromaKeyLabel => 'Färgmask';

  @override
  String get videoEditorChromaKeyTitle => 'Färgmask';

  @override
  String get videoEditorChromaKeySemanticLabel =>
      'Ställ in en färgmask för det här klippet';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel =>
      'Ignorera ändringarna av färgmasken';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel => 'Använd färgmasken';

  @override
  String get videoEditorOpacityLabel => 'Opacitet';

  @override
  String get videoEditorOpacitySemanticLabel =>
      'Ställ in hur genomskinligt det valda lagret är';

  @override
  String get videoEditorBlendLabel => 'Blanda';

  @override
  String get videoEditorBlendSemanticLabel =>
      'Blanda det valda lagret med videon under';

  @override
  String get videoEditorBlendModeNormal => 'Normal';

  @override
  String get videoEditorBlendModeMultiply => 'Multiplicera';

  @override
  String get videoEditorBlendModeScreen => 'Raster';

  @override
  String get videoEditorBlendModeOverlay => 'Täcka över';

  @override
  String get videoEditorBlendModeSoftLight => 'Mjukt ljus';

  @override
  String get videoEditorBlendModeDarken => 'Mörkare';

  @override
  String get videoEditorBlendModeLighten => 'Ljusare';

  @override
  String get videoEditorBlendModeAdd => 'Addera';

  @override
  String get videoEditorBlendModeDifference => 'Differens';

  @override
  String get videoEditorShapeMaskLabel => 'Formmask';

  @override
  String get videoEditorShapeMaskSemanticLabel =>
      'Visa det markerade objektet inuti en form';

  @override
  String get videoEditorShapeMaskHint =>
      'Dra för att flytta formen. Nyp för att ändra storlek på den eller vrida den, eller dra i ett handtag för att sträcka ut den.';

  @override
  String get videoEditorShapeMaskNone => 'Ingen';

  @override
  String get videoEditorShapeMaskCustom => 'Egen';

  @override
  String get videoEditorShapeMaskDrawHint =>
      'Tryck för att sätta ut punkter runt området.';

  @override
  String get videoEditorShapeMaskCloseHint =>
      'Tryck på den första punkten för att stänga formen.';

  @override
  String get videoEditorShapeMaskPointsHint =>
      'Dra i en punkt för att flytta den. Dra i en liten cirkel för att lägga till en punkt.';

  @override
  String get videoEditorShapeMaskDeletePoint => 'Ta bort punkt';

  @override
  String get videoEditorShapeMaskCircle => 'Cirkel';

  @override
  String get videoEditorShapeMaskRectangle => 'Rektangel';

  @override
  String get videoEditorShapeMaskHeart => 'Hjärta';

  @override
  String get videoEditorShapeMaskStar => 'Stjärna';

  @override
  String get videoEditorShapeMaskTriangle => 'Triangel';

  @override
  String get videoEditorShapeMaskDiamond => 'Romb';

  @override
  String get videoEditorShapeMaskHexagon => 'Hexagon';

  @override
  String get videoEditorShapeMaskSpeechBubble => 'Pratbubbla';

  @override
  String get videoEditorShapeMaskLinear => 'Linjär';

  @override
  String get videoEditorShapeMaskInvert => 'Invertera';

  @override
  String get videoEditorShapeMaskSoftnessLabel => 'Mjukhet';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'Skarp';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'Mjuk';

  @override
  String get videoEditorShapeMaskCornersLabel => 'Hörn';

  @override
  String get videoEditorShapeMaskCornersSquare => 'Raka';

  @override
  String get videoEditorShapeMaskCornersRound => 'Rundade';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'Lägg till en nyckelbildruta, flytta uppspelningshuvudet och öppna sedan masken igen för att flytta, skala, vrida eller mjuka upp formen. Den glider från nyckelbildruta till nyckelbildruta.';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel =>
      'Redigera formmaskens nyckelbildrutor';

  @override
  String get videoEditorShapeMaskBackgroundLabel => 'Bakgrund';

  @override
  String get videoEditorChromaKeyAutoDetect => 'Hitta automatiskt';

  @override
  String get videoEditorChromaKeyPresetGreen => 'Grön';

  @override
  String get videoEditorChromaKeyPresetBlue => 'Blå';

  @override
  String get videoEditorChromaKeyScreenColorLabel => 'Färg att maskera';

  @override
  String get videoEditorChromaKeyAmountLabel => 'Styrka';

  @override
  String get videoEditorChromaKeyAmountHint =>
      'Hur mycket av den maskerade färgen som försvinner';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'Mjuk kant';

  @override
  String get videoEditorChromaKeyEdgeHint =>
      'Mjukar upp urklippet så att hår inte blir taggigt';

  @override
  String get videoEditorChromaKeySpillLabel => 'Ta bort färgstick';

  @override
  String get videoEditorChromaKeySpillHint =>
      'Tar bort den maskerade färgens färgstick från ditt motiv';

  @override
  String get videoEditorChromaKeyFineTune => 'Finjustering';

  @override
  String get videoEditorChromaKeyBackgroundLabel => 'Ersätt med';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'Inget';

  @override
  String get videoEditorChromaKeyBackgroundBlack => 'Svart';

  @override
  String get videoEditorChromaKeyBackgroundColor => 'Färg';

  @override
  String get videoEditorChromaKeyBackgroundImage => 'Foto';

  @override
  String get videoEditorChromaKeyBackgroundVideo => 'Klipp';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      'Det som ligger bakom klippet syns igenom.';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      'Vill du byta bakgrund? En stark färg eller en jämnt belyst vit vägg fungerar, så länge den fyller hela bilden och du inte har den färgen på dig.';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      'Hittade ingen jämn färg längs bildens kanter. Välj färgen för hand i stället.';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'Det tog för lång tid att läsa klippet. Prova Hitta automatiskt igen, eller välj färgen för hand.';

  @override
  String get videoEditorChromaKeyTapToPick => 'Tryck på färgen du vill ta bort';

  @override
  String get videoEditorChromaKeyDetecting => 'Letar efter färgen att ta bort…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'Välj ett klipp';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'Ditt bibliotek är tomt. Spara ett klipp först, sedan kan du använda det som bakgrund.';

  @override
  String get videoEditorChromaKeyImagePickFailed =>
      'Det gick inte att läsa in bilden.';

  @override
  String get videoEditorChromaKeyRemove => 'Ta bort färgmasken';

  @override
  String get videoEditorChromaKeyFailed =>
      'Det gick inte att använda färgmasken. Ditt klipp är oförändrat.';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'Det gick inte att ta bort färgmasken. Ditt klipp är oförändrat.';

  @override
  String get videoEditorChromaKeyApplying => 'Använder färgmasken …';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'Den här enheten kan inte visa förhandsvisningen live. Dina inställningar gäller ändå vid export.';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'Klipp $index';
  }

  @override
  String get videoEditorDeleteLabel => 'Ta bort';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel =>
      'Ta bort valt objekt';

  @override
  String get videoEditorStopMotionFramesPerImageLabel => 'Bildrutor per bild';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bildrutor',
      one: '1 bildruta',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => 'Bildrutor';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    return '$count bildrutor per bild';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'Stop motion-bild $position av $total';
  }

  @override
  String get videoEditorEditLabel => 'Redigera';

  @override
  String get videoEditorEditSelectedItemSemanticLabel => 'Redigera valt objekt';

  @override
  String get videoEditorDuplicateLabel => 'Duplicera';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel =>
      'Duplicera valt objekt';

  @override
  String get videoEditorCombineLabel => 'Kombinera';

  @override
  String get videoEditorSeparateLabel => 'Separera';

  @override
  String get videoEditorSeparateDrawingSemanticLabel =>
      'Separera teckningen i enskilda drag';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      'Kombinera valda teckningar till ett lager';

  @override
  String get videoEditorSplitLabel => 'Dela';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel => 'Dela valt klipp';

  @override
  String get videoEditorExtractAudioLabel => 'Extrahera ljud';

  @override
  String get videoEditorClipAudioTitle => 'Klippljud';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'Extrahera ljud från klipp och tysta originalet';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      'Kan inte extrahera ljud: klippet är inte tillgängligt lokalt.';

  @override
  String get videoEditorExtractAudioFailed =>
      'Kunde inte extrahera ljud. Försök igen.';

  @override
  String get videoEditorSpeedLabel => 'Hastighet';

  @override
  String get videoEditorSetClipSpeedSemanticLabel =>
      'Ange uppspelningshastighet för valt klipp';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel =>
      'Ange uppspelningshastighet för valt ljud';

  @override
  String get videoEditorReverseLabel => 'Baklänges';

  @override
  String get videoEditorReverseClipSemanticLabel =>
      'Aktivera eller inaktivera omvänd uppspelning för valt klipp';

  @override
  String get videoEditorReverseProgressLabel =>
      'Ett ögonblick, vi vänder ditt klipp baklänges';

  @override
  String get videoEditorTransformLabel => 'Transformera';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      'Beskär, rotera eller vänd det valda klippet';

  @override
  String get videoEditorTransformProgressLabel =>
      'Ett ögonblick, vi transformerar ditt klipp';

  @override
  String get videoEditorTransformFailed =>
      'Det gick inte att transformera klippet. Försök igen.';

  @override
  String get videoEditorTransformNoLocalFile =>
      'Kan inte transformera: klippet är inte tillgängligt lokalt.';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      'Beskär, rotera eller spegelvänd markerad bildruta';

  @override
  String get videoEditorTransformFrameProgressLabel =>
      'Ett ögonblick, vi transformerar din bildruta';

  @override
  String get videoEditorTransformFrameFailed =>
      'Det gick inte att transformera bildrutan. Försök igen.';

  @override
  String get videoEditorTransformRotateLabel => 'Rotera';

  @override
  String get videoEditorTransformFlipLabel => 'Vänd';

  @override
  String get videoEditorTransformResetLabel => 'Återställ';

  @override
  String get videoEditorTransformApplySemanticLabel =>
      'Tillämpa transformering';

  @override
  String get videoEditorTransformCancelSemanticLabel => 'Avbryt transformering';

  @override
  String get videoEditorTransformPlayLabel => 'Spela';

  @override
  String get videoEditorTransformPauseLabel => 'Pausa';

  @override
  String get videoEditorReverseNoLocalFile =>
      'Kan inte vända baklänges: klippet är inte tillgängligt lokalt.';

  @override
  String get videoEditorReverseFailed =>
      'Kunde inte vända klippet baklänges. Försök igen.';

  @override
  String get videoEditorBoomerangLabel => 'Bumerang';

  @override
  String get videoEditorBoomerangClipSemanticLabel =>
      'Aktivera eller inaktivera bumerang för valt klipp';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      'Gör de markerade klippen till en bumerang';

  @override
  String get videoEditorBoomerangProgressLabel =>
      'Ett ögonblick, vi gör din bumerang';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'En bumerang spelar upp materialet två gånger. Korta det till $seconds s eller mindre först.';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'Kan inte göra en bumerang: klippet är inte tillgängligt lokalt.';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      'Originalmaterialet finns inte längre, så klippet förblir en bumerang.';

  @override
  String get videoEditorBoomerangFailed =>
      'Kunde inte göra en bumerang. Försök igen.';

  @override
  String get videoEditorStabilizeLabel => 'Stabilisera';

  @override
  String get videoEditorStabilizeSemanticLabel =>
      'Aktivera eller inaktivera stabilisering för valt klipp';

  @override
  String get videoEditorStabilizeProgressLabel =>
      'Ett ögonblick, vi stabiliserar ditt klipp';

  @override
  String get videoEditorStabilizeZoomHint =>
      'Zoomar in lite så att bilden hålls stadig.';

  @override
  String get videoEditorUnstabilizeProgressLabel =>
      'Ett ögonblick, vi tar tillbaka originalet';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      'Kan inte stabilisera: klippet är inte tillgängligt lokalt.';

  @override
  String get videoEditorStabilizeFailed =>
      'Kunde inte stabilisera klippet. Försök igen.';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      'Originalmaterialet finns inte längre, så klippet förblir stabiliserat.';

  @override
  String get videoEditorUnstabilizeFailed =>
      'Kunde inte stänga av stabiliseringen. Försök igen.';

  @override
  String get videoEditorSpeedSheetTitle => 'Klipphastighet';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'Ljudhastighet';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return 'Hastighet $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => 'Konstant';

  @override
  String get videoEditorSpeedModeCurve => 'Kurva';

  @override
  String get videoEditorSpeedSmoothTitle => 'Mjuk slow motion';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'Blandar bildrutor så att slow motion flyter. Snabba rörelser kan lämna spökbilder.';

  @override
  String get videoEditorSpeedSmoothUnavailable =>
      'Gör klippet långsammare än 1× för att jämna ut det.';

  @override
  String get videoEditorSpeedCurveCustom => 'Egen';

  @override
  String get videoEditorSpeedCurveMontage => 'Montage';

  @override
  String get videoEditorSpeedCurveHero => 'Hjälte';

  @override
  String get videoEditorSpeedCurveBullet => 'Bullet time';

  @override
  String get videoEditorSpeedCurveFlashIn => 'Snabb start';

  @override
  String get videoEditorSpeedCurveFlashOut => 'Snabbt slut';

  @override
  String get videoEditorSpeedCurveHint =>
      'Dra en punkt uppåt för snabbare, nedåt för långsammare';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return 'Hastighetspunkt $index av $total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return 'Spelar i $seconds s';
  }

  @override
  String get videoEditorFadeLabel => 'Toning';

  @override
  String get videoEditorFadeSoundSemanticLabel =>
      'Ange intoning och uttoning för valt ljud';

  @override
  String get videoEditorFadeEffectSemanticLabel =>
      'Ange intoning och uttoning för vald effekt';

  @override
  String get videoEditorFadeSheetTitle => 'Intoning och uttoning';

  @override
  String get videoEditorFadeInLabel => 'Intoning';

  @override
  String get videoEditorFadeOutLabel => 'Uttoning';

  @override
  String get videoEditorDuckingLabel => 'Ducking';

  @override
  String get videoEditorDuckingSemanticLabel =>
      'Sänk valt ljud medan någon pratar';

  @override
  String get videoEditorFitClipsLabel => 'Anpassa klipp';

  @override
  String get videoEditorFitClipsSemanticLabel =>
      'Anpassa klippen efter det här ljudet';

  @override
  String get videoEditorUnlockClipsSemanticLabel =>
      'Lås upp klippen från det här ljudet';

  @override
  String get videoEditorClipsFitToSound =>
      'Klippen passar ljudet. Trimmar du ett anpassar sig de andra.';

  @override
  String get videoEditorClipsUnlockedFromSound =>
      'Klippen är upplåsta från ljudet.';

  @override
  String get videoEditorClipsCannotFitSound =>
      'För många klipp för det här ljudet.';

  @override
  String get videoEditorSoundLockedSemanticLabel =>
      'Klippen är låsta till det här ljudet';

  @override
  String get videoEditorDuckingSheetTitle => 'Plats för röster';

  @override
  String get videoEditorDuckingSwitchLabel => 'Sänk medan någon pratar';

  @override
  String get videoEditorDuckingDescription =>
      'Blir tystare när voice-overn pratar och kommer tillbaka efteråt.';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'Spela in en voice-over så blir ljudet tystare när du pratar.';

  @override
  String get videoEditorDuckingStrengthLabel => 'Hur mycket tystare';

  @override
  String get videoEditorVoiceEffectLabel => 'Röst';

  @override
  String get videoEditorVoiceEffectSemanticLabel =>
      'Lägg till en rösteffekt på det valda ljudet';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'Rösteffekter';

  @override
  String get videoEditorVoiceEffectOriginal => 'Original';

  @override
  String get videoEditorVoiceEffectHighPitch => 'Helium';

  @override
  String get videoEditorVoiceEffectLowPitch => 'Djup';

  @override
  String get videoEditorVoiceEffectRobot => 'Robot';

  @override
  String get videoEditorVoiceEffectEcho => 'Eko';

  @override
  String get videoEditorVoiceEffectReverb => 'Reverb';

  @override
  String get videoEditorVoiceEffectTelephone => 'Telefon';

  @override
  String get videoEditorVoiceEffectMegaphone => 'Megafon';

  @override
  String get videoEditorVoiceEffectUnderwater => 'Under vatten';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'Slowed + reverb';

  @override
  String get videoEditorVoiceEffectPitch => 'Tonhöjd';

  @override
  String get videoEditorVoiceEffectOriginalDescription =>
      'Precis som det spelades in';

  @override
  String get videoEditorVoiceEffectHighPitchDescription => 'Ljust och pipigt';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => 'Mörkt och mäktigt';

  @override
  String get videoEditorVoiceEffectRobotDescription =>
      'Entonigt och metalliskt';

  @override
  String get videoEditorVoiceEffectEchoDescription =>
      'Studsar tillbaka om och om igen';

  @override
  String get videoEditorVoiceEffectReverbDescription =>
      'Klingar som i en stor sal';

  @override
  String get videoEditorVoiceEffectTelephoneDescription =>
      'Tunt, som i en gammal telefon';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription => 'Högt och raspigt';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription =>
      'Dämpat och svajigt';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription =>
      'Långsamt, mörkt och drömskt';

  @override
  String get videoEditorVoiceEffectLessNoise => 'Mindre brus';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'Tar bort brus, fläktar och rumsljud';

  @override
  String get videoEditorVoiceEffectApplying => 'Lägger på rösteffekt';

  @override
  String get videoEditorVoiceEffectFailed =>
      'Det gick inte att ändra rösten. Försök igen.';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel =>
      'Ändra bas, mellanregister och diskant för det valda klippet';

  @override
  String get videoEditorEqualizerSoundSemanticLabel =>
      'Ändra bas, mellanregister och diskant för det valda ljudet';

  @override
  String get videoEditorEqualizerSheetTitle => 'Equalizer';

  @override
  String get videoEditorEqualizerVoice => 'Tydlig röst';

  @override
  String get videoEditorEqualizerBassy => 'Mer bas';

  @override
  String get videoEditorEqualizerBright => 'Ljusare';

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
  String get videoEditorEqualizerCurveHint => 'Dra en punkt uppåt eller nedåt';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return 'Sänk $frequency';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return 'Höj $frequency';
  }

  @override
  String get videoEditorTransitionSheetTitle => 'Övergång';

  @override
  String get videoEditorTransitionNone => 'Ingen';

  @override
  String get videoEditorTransitionDissolve => 'Övertoning';

  @override
  String get videoEditorTransitionFadeToBlack => 'Tona till svart';

  @override
  String get videoEditorTransitionFadeToWhite => 'Tona till vitt';

  @override
  String get videoEditorTransitionSlide => 'Glidning';

  @override
  String get videoEditorTransitionPush => 'Putta';

  @override
  String get videoEditorTransitionWipe => 'Svep';

  @override
  String get videoEditorTransitionZoomIn => 'Zooma in';

  @override
  String get videoEditorTransitionZoomOut => 'Zooma ut';

  @override
  String get videoEditorTransitionSpin => 'Snurra';

  @override
  String get videoEditorTransitionWhipPan => 'Snabbpanorering';

  @override
  String get videoEditorTransitionBlur => 'Sudda';

  @override
  String get videoEditorTransitionGlitch => 'Glitch';

  @override
  String get videoEditorTransitionFlash => 'Blixt';

  @override
  String get videoEditorTransitionIris => 'Iris';

  @override
  String get videoEditorTransitionStretch => 'Sträcka';

  @override
  String get videoEditorTransitionLightLeak => 'Ljusläcka';

  @override
  String get videoEditorTransitionClockWipe => 'Klocksvep';

  @override
  String get videoEditorTransitionDiagonalWipe => 'Diagonalt svep';

  @override
  String get videoEditorTransitionFlip => 'Vänd';

  @override
  String get videoEditorTransitionCube => 'Kub';

  @override
  String get videoEditorTransitionInk => 'Bläck';

  @override
  String get videoEditorTransitionGlass => 'Krossat glas';

  @override
  String get videoEditorTransitionWave => 'Vattenvåg';

  @override
  String get videoEditorTransitionSmoke => 'Rök';

  @override
  String get videoEditorTransitionButtonSemanticLabel => 'Redigera övergång';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'Loopövergång';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel =>
      'Redigera loopövergång';

  @override
  String get videoEditorTransitionDuration => 'Längd';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      'Förkortad så att den inte överlappar den intilliggande övergången.';

  @override
  String get videoEditorTransitionCurve => 'Kurva';

  @override
  String get videoEditorTransitionDirection => 'Riktning';

  @override
  String get videoEditorTransitionDirectionLeft => 'Vänster';

  @override
  String get videoEditorTransitionDirectionRight => 'Höger';

  @override
  String get videoEditorTransitionDirectionUp => 'Upp';

  @override
  String get videoEditorTransitionDirectionDown => 'Ned';

  @override
  String get videoEditorTransitionDirectionUpLeft => 'Upp till vänster';

  @override
  String get videoEditorTransitionDirectionUpRight => 'Upp till höger';

  @override
  String get videoEditorTransitionDirectionDownLeft => 'Ned till vänster';

  @override
  String get videoEditorTransitionDirectionDownRight => 'Ned till höger';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return 'Animeringskurva $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'Animering';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel =>
      'Redigera lageranimering';

  @override
  String get videoEditorKeyframeAdd => 'Lägg till nyckelbildruta';

  @override
  String get videoEditorKeyframeRemove => 'Ta bort nyckelbildruta';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return 'Gå till nyckelbildrutan vid $time';
  }

  @override
  String get videoEditorKeyframesLabel => 'Nyckelbildrutor';

  @override
  String get videoEditorKeyframesButtonSemanticLabel =>
      'Redigera lagrets nyckelbildrutor';

  @override
  String get videoEditorKeyframesHint =>
      'Lägg till en nyckelbildruta, flytta uppspelningshuvudet och flytta, skala eller vrid sedan lagret. Det glider från nyckelbildruta till nyckelbildruta.';

  @override
  String get videoEditorClipKeyframesHint =>
      'Lägg till en nyckelbildruta, flytta uppspelningshuvudet och dra, zooma eller vrid sedan videon. Den glider från nyckelbildruta till nyckelbildruta.';

  @override
  String get videoEditorClipKeyframesSemanticLabel =>
      'Panorera, zooma och vrid klippet';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel =>
      'Uppspelningshuvud i klippet';

  @override
  String get videoEditorTrackLabel => 'Följ';

  @override
  String get videoEditorTrackButtonSemanticLabel =>
      'Låt lagret följa något som rör sig';

  @override
  String get videoEditorTrackRegionHint => 'Rama in det som det här ska följa';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel =>
      'Ändra ramens storlek';

  @override
  String get videoEditorTrackStartSemanticLabel => 'Börja följa';

  @override
  String get videoEditorTrackProgressLabel => 'Följer det genom klippet…';

  @override
  String get videoEditorTrackUnavailable =>
      'Följning fungerar inte på det här klippet.';

  @override
  String get videoEditorTrackNotFollowed =>
      'Det gick inte att följa. Rama in något med fler detaljer.';

  @override
  String get videoEditorTrackFailed =>
      'Följningen fungerade inte. Försök igen.';

  @override
  String get videoEditorTrackLostPartway =>
      'Tappade bort det på vägen. Lagret står still därifrån.';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      'Låt effekten följa något som rör sig';

  @override
  String get videoEditorTrackEffectLostPartway =>
      'Tappade bort det på vägen. Effekten står still därifrån.';

  @override
  String get videoEditorEffectFollowsFramed => 'Följer det du ramade in';

  @override
  String get videoEditorEffectStopFollowing => 'Sluta följa';

  @override
  String get videoEditorLoopLabel => 'Justera loop';

  @override
  String get videoEditorLoopSemanticLabel => 'Justera loop';

  @override
  String get videoEditorLoopAlreadySmooth => 'Den loopar redan mjukt.';

  @override
  String get videoEditorLoopFailed =>
      'Det gick inte att kolla loopen. Försök igen.';

  @override
  String get videoEditorLoopUnavailableTitle =>
      'Den här loopen går inte att justera';

  @override
  String get videoEditorLoopUnavailableBody =>
      'Justera loop matchar slutet av din video med början, så att den upprepas utan ett synligt hopp.';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'Här skiljer sig den sista bilden för mycket från den första. Det fungerar bäst när videon slutar som den började.';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'Det behövs vanliga videoklipp, utan övergångar, hastighetskurvor, masker, nyckelbildrutor, foton eller stop motion.';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return 'Det fungerar bara för videor på upp till $seconds sekunder.';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      'Din senaste ändring bearbetas fortfarande. Försök igen om en stund.';

  @override
  String get videoEditorKeyframeEffect => 'Effekt';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return 'Rörelse från nyckelbildruta $from till $to';
  }

  @override
  String get videoEditorLayerAnimationEnter => 'In';

  @override
  String get videoEditorLayerAnimationLeave => 'Ut';

  @override
  String get videoEditorLayerAnimationFade => 'Toning';

  @override
  String get videoEditorLayerAnimationScale => 'Skala';

  @override
  String get videoEditorLayerAnimationScaleFrom => 'Skala från';

  @override
  String get videoEditorLayerAnimationZoom => 'Zoom';

  @override
  String get videoEditorLayerAnimationLoop => 'Loop';

  @override
  String get videoEditorLayerAnimationWiggle => 'Vicka';

  @override
  String get videoEditorLayerAnimationBounce => 'Studs';

  @override
  String get videoEditorLayerAnimationTypewriter => 'Skrivmaskin';

  @override
  String get videoEditorLayerAnimationWordByWord => 'Ord för ord';

  @override
  String get videoEditorLayerAnimationDrawOn => 'Drag för drag';

  @override
  String get videoEditorLayerAnimationPulse => 'Puls';

  @override
  String get videoEditorLayerAnimationPulseTo => 'Krymp till';

  @override
  String get videoEditorLayerAnimationWiggleAngle => 'Lutning';

  @override
  String get videoEditorLayerAnimationBounceHeight => 'Höjd';

  @override
  String get videoEditorLayerAnimationFlipSideways => 'I sidled';

  @override
  String get videoEditorLayerAnimationFlipOver => 'Uppifrån och ned';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'Egen punkt';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'Tryck på videon där den ska glida in ifrån';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'Tryck på videon där den ska glida ut till';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel =>
      'Avsluta redigering av tidslinje';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel =>
      'Spela förhandsvisning';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel =>
      'Pausa förhandsvisning';

  @override
  String get videoEditorAudioUntitledSound => 'Namnlöst ljud';

  @override
  String get videoEditorAudioUseSound => 'Använd';

  @override
  String get videoEditorAudioOpenSoundDetails => 'Öppna ljuddetaljer';

  @override
  String get videoEditorAudioFileMissing =>
      'Ljudfilen finns inte kvar på enheten';

  @override
  String get videoEditorAudioUntitled => 'Namnlös';

  @override
  String get videoEditorAudioAddAudio => 'Lägg till ljud';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle => 'Inga ljud tillgängliga';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'Ljud visas här när skapare delar ljud';

  @override
  String get videoEditorAudioFailedToLoadTitle =>
      'Det gick inte att ladda ljud';

  @override
  String get videoEditorAudioSegmentInstruction =>
      'Välj ljudsegmentet för din video';

  @override
  String get videoEditorAudioSnapToBeat => 'Fäst i takt';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count slag',
      one: '1 slag',
    );
    return '$seconds s · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'Looplängd';

  @override
  String get videoEditorAudioCategoryCommunity => 'Gemenskap';

  @override
  String get videoEditorAudioCategoryMySounds => 'Mina ljud';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => 'Ljudeffekter';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => 'Suddverktyg';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => 'Markeringsverktyg';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => 'Pennverktyg';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'Neonverktyg';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'Regnbågsverktyg';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel => 'Kalligrafiverktyg';

  @override
  String get videoEditorTimelineLabel => 'Tidslinje';

  @override
  String get videoEditorVideoLabel => 'Video';

  @override
  String get videoEditorFeedPreviewContent =>
      'Undvik att placera innehåll bakom dessa områden.';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine Original';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return 'Vi kunde inte ladda ner animationen för $names.';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'Vi kunde inte ladda ner en effekt i den här videon. Förhandsvisningen spelas utan den.';

  @override
  String get videoEditorLookBlocked =>
      'En effekt i den här videon finns inte längre och visas inte.';

  @override
  String get videoEditorEffectUnsupported =>
      'En effekt i den här videon fungerar inte på den här enheten och visas inte.';

  @override
  String get videoEditorStickersStill => 'Stilla';

  @override
  String get videoEditorStickersAnimated => 'Animerade';

  @override
  String get videoEditorStickersModeSemanticLabel =>
      'Stilla eller animerade klistermärken';

  @override
  String get videoEditorStickerSearchHint => 'Sök stickers...';

  @override
  String get videoEditorInfoStickersTitle => 'Info';

  @override
  String get videoEditorSocialStickersTitle => 'Socialt';

  @override
  String get videoEditorSocialStickerMention => 'Omnämnande';

  @override
  String get videoEditorSocialStickerHashtag => 'Hashtagg';

  @override
  String get videoEditorSocialStickerSoundCredit => 'Ljud';

  @override
  String get videoEditorSocialStickerMentionSample => 'dittnamn';

  @override
  String get videoEditorSocialStickerHashtagSample => 'hashtagg';

  @override
  String get videoEditorSocialStickerChoosePerson => 'Välj någon';

  @override
  String get videoEditorSocialStickerMentionNote =>
      'Personen nämns i ditt inlägg och får en avisering.';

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
      other: '+$count till',
      one: '+$count till',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'Elsa';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'Leo';

  @override
  String get videoEditorSocialStickerCrewAdd => 'Lägg till någon';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return 'Ta bort $name';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return 'Dra för att flytta $name';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum =>
      'Lägg till minst två personer.';

  @override
  String get videoEditorSocialStickerCrewFull =>
      'Fler personer får inte plats på ett klistermärke.';

  @override
  String get videoEditorSocialStickerCrewNote =>
      'Alla på den nämns i ditt inlägg och får en avisering.';

  @override
  String get videoEditorSocialStickerHashtagHint => 'Skriv en hashtagg';

  @override
  String get videoEditorSocialStickerHashtagNote =>
      'Läggs också till bland ditt inläggs hashtaggar.';

  @override
  String get videoEditorSocialStickerLyricHint => 'En rad låttext (valfritt)';

  @override
  String get videoEditorSocialStickerLink => 'Länk';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'Webbadress';

  @override
  String get videoEditorSocialStickerLinkTitleHint => 'Titel (valfritt)';

  @override
  String get videoEditorSocialStickerLinkNote =>
      'Adressen läggs till i ditt inlägg.';

  @override
  String get videoEditorSocialStickerLinkInvalid =>
      'Det är inte en webbadress än.';

  @override
  String get videoEditorSocialStickerPlaylist => 'Spellista';

  @override
  String get videoEditorSocialStickerPlaylistSample => 'Alla mina recept';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'Titel';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      'Välj en av dina offentliga listor. Tittare trycker på klistermärket för att öppna den.';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      'Inga offentliga listor än. Listor du gör offentliga i din profil visas här.';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      'Tittare ser inte privata listor. Gör en offentlig i din profil för att välja den här.';

  @override
  String get videoEditorSocialStickerChallenge => 'Utmaning';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      'Tittare trycker på den för att öppna utmaningen och vara med.';

  @override
  String get videoEditorInteractiveStickersTitle => 'Interaktiva';

  @override
  String get videoEditorSocialStickerCountdown => 'Nedräkning';

  @override
  String get videoEditorSocialStickerCountdownSample => 'Sommar';

  @override
  String get videoEditorSocialStickerCountdownTitleHint =>
      'Vad räknar du ner till?';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      'Tittare ser hur lång tid som är kvar och kan ställa in en påminnelse.';

  @override
  String get videoEditorSocialStickerCountdownOver =>
      'Det ögonblicket har passerat. Välj ett nytt.';

  @override
  String get videoEditorSocialStickerRsvp => 'Jag är med';

  @override
  String get videoEditorSocialStickerRsvpSample => 'Skatesession';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => 'Vad händer?';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      'Tittare kan säga att de är med och får en påminnelse när det börjar.';

  @override
  String get videoEditorSocialStickerReply => 'Svar';

  @override
  String get videoEditorSocialStickerReplyNote =>
      'Tittare trycker på den för att se vad du svarar på.';

  @override
  String get videoEditorSocialStickerPoll => 'Omröstning';

  @override
  String get videoEditorSocialStickerQuiz => 'Quiz';

  @override
  String get videoEditorSocialStickerSlider => 'Reglage';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => 'Vilken?';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'Ja';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'Nej';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion =>
      'Vine lanserades år…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion =>
      'Hur hungrig är du?';

  @override
  String get videoEditorSocialStickerPollQuestionHint => 'Ställ en fråga';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return 'Svar $number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return 'Ta bort svar $number';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return 'Markera svar $number som rätt';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => 'Lägg till svar';

  @override
  String get videoEditorSocialStickerPollNote =>
      'Tittarna ser resultatet när de har röstat. Röster är offentliga.';

  @override
  String get videoEditorSocialStickerQuizNote =>
      'Bocka för rätt svar. Tittarna ser det när de har valt ett.';

  @override
  String get videoEditorSocialStickerSliderNote =>
      'Tittarna drar emojin för att svara och ser var den hamnar i snitt.';

  @override
  String get videoEditorSocialStickerQuestion => 'Fråga';

  @override
  String get videoEditorSocialStickerAddYours => 'Din tur';

  @override
  String get videoEditorSocialStickerReplies => 'Svar';

  @override
  String get videoEditorSocialStickerQuestionSample =>
      'Fråga mig vad som helst';

  @override
  String get videoEditorSocialStickerAddYoursSample =>
      'Visa din skrivbordssetup';

  @override
  String get videoEditorSocialStickerRepliesSample => 'Svara med en video';

  @override
  String get videoEditorSocialStickerQuestionHint => 'Din fråga';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint => 'Vad ska folk visa?';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'Hashtagg';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'Titel';

  @override
  String get videoEditorSocialStickerQuestionNote =>
      'Svaren kommer till dig som privata meddelanden.';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      'Tittarna svarar med en egen video. Varje svar får den här hashtaggen och länkar tillbaka till din video.';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'Visar vilka som har svarat på den här videon med en video. Tittarna trycker på den för att se svaren.';

  @override
  String get videoEditorSocialStickerAudienceTitle => 'Vem kan svara';

  @override
  String get videoEditorSocialStickerAudienceEveryone => 'Alla';

  @override
  String get videoEditorSocialStickerAudienceFollowing => 'Vänner';

  @override
  String get videoEditorSocialStickerAudienceCreator => 'Bara jag';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'Bara personer du följer kan vara med. Alla andra ser klistermärket så fort någon har varit med.';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'Klistermärket visar bara videosvar från personer du följer. Alla andra ser det så fort någon av dem har svarat.';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      'Bara du kan vara med. Ingen annan ser klistermärket förrän du har varit med.';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'Klistermärket visar bara dina egna videosvar. Ingen annan ser det förrän du har svarat.';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      'Klistermärket stannar i den här rutan så att tittarna kan trycka på det';

  @override
  String get videoEditorSocialStickerSoundNote => 'Not';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'Vinylskiva';

  @override
  String get videoEditorSocialStickerSoundCassette => 'Kassett';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'Equalizer';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'Spelare';

  @override
  String get videoEditorInfoStickerTime => 'Tid';

  @override
  String get videoEditorInfoStickerDate => 'Datum';

  @override
  String get videoEditorInfoStickerLocation => 'Plats';

  @override
  String get videoEditorInfoStickerWeather => 'Väder';

  @override
  String get videoEditorInfoStickerAltitude => 'Höjd';

  @override
  String get videoEditorInfoStickerBattery => 'Batteri';

  @override
  String get videoEditorInfoStickerStyleLight => 'Ljus';

  @override
  String get videoEditorInfoStickerStyleDark => 'Mörk';

  @override
  String get videoEditorInfoStickerStyleBrand => 'Grön';

  @override
  String get videoEditorInfoStickerStyleOutline => 'Kontur';

  @override
  String get videoEditorInfoStickerStyleDigital => 'Digital';

  @override
  String get videoEditorInfoStickerStyleAnalog => 'Analog';

  @override
  String get videoEditorInfoStickerStyleGlass => 'Glas';

  @override
  String get videoEditorInfoStickerStyleHighlight => 'Gul';

  @override
  String get videoEditorInfoStickerStyleNeon => 'Neon';

  @override
  String get videoEditorInfoStickerStylePlain => 'Enkel';

  @override
  String get videoEditorInfoStickerChangePlace => 'Byt plats';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'Platssökning är inte tillgänglig på den här enheten.';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return 'Inspelning · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return 'Nu · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return 'Idag · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => 'Dagräknare';

  @override
  String get videoEditorInfoStickerSun => 'Sol';

  @override
  String get videoEditorInfoStickerMoon => 'Måne';

  @override
  String get videoEditorInfoStickerRecTimer => 'REC-timer';

  @override
  String get videoEditorInfoStickerStyleFilm => 'Film';

  @override
  String get videoEditorInfoStickerStyleCamcorder => 'Videokamera';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return 'Dag $day';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return 'Dag $day av $total';
  }

  @override
  String get videoEditorInfoStickerDayLabel => 'Dag';

  @override
  String get videoEditorInfoStickerDayTotalLabel => 'Antal dagar (valfritt)';

  @override
  String get videoEditorInfoStickerSymbolPin => 'Nål';

  @override
  String get videoEditorInfoStickerSymbolFlag => 'Flagga';

  @override
  String get videoEditorInfoStickerSymbolGlobe => 'Jordglob';

  @override
  String get videoEditorInfoStickerSymbolMap => 'Karta';

  @override
  String get videoEditorInfoStickerMoonNew => 'Nymåne';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => 'Tilltagande skära';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => 'Första kvarteret';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => 'Tilltagande måne';

  @override
  String get videoEditorInfoStickerMoonFull => 'Fullmåne';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => 'Avtagande måne';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => 'Sista kvarteret';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => 'Avtagande skära';

  @override
  String get videoEditorInfoStickerPlaceSearchHint =>
      'Sök efter en stad eller plats';

  @override
  String get videoEditorInfoStickerPlaceNoResults => 'Inga platser hittades';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      'Det gick inte att söka efter platser. Försök igen.';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      'Bara platsens namn hamnar i din video, aldrig din exakta position.';

  @override
  String get videoEditorInfoStickerLoading => 'Laddar…';

  @override
  String get videoEditorInfoStickerLoadFailed =>
      'Det gick inte att ladda. Försök igen.';

  @override
  String get videoEditorInfoStickerMetAttribution => 'Data från MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      'Det finns inget väder för äldre videor, så det här är vädret just nu.';

  @override
  String get videoEditorInfoStickerWeatherSunny => 'Soligt';

  @override
  String get videoEditorInfoStickerWeatherClearNight => 'Klar natt';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy => 'Halvklart';

  @override
  String get videoEditorInfoStickerWeatherCloudy => 'Mulet';

  @override
  String get videoEditorInfoStickerWeatherFog => 'Dimma';

  @override
  String get videoEditorInfoStickerWeatherRain => 'Regn';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'Skurar';

  @override
  String get videoEditorInfoStickerWeatherSnow => 'Snö';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => 'Åska';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote =>
      'Tiderna visas i mobilens tidszon.';

  @override
  String get videoEditorInfoStickerTemperatureLabel => 'Temperatur';

  @override
  String get videoEditorInfoStickerUnitLabel => 'Enhet';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'Batterinivå';

  @override
  String get videoEditorInfoStickerAdd => 'Lägg till sticker';

  @override
  String get videoEditorSelectFontSemanticLabel => 'Välj typsnitt';

  @override
  String get videoEditorFontUnknown => 'Okänt';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      'Uppspelningshuvudet måste vara inom det valda klippet för att dela.';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => 'Trimma start';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => 'Trimma slut';

  @override
  String get videoEditorTimelineTrimClipHint =>
      'Dra handtagen för att justera klippets längd';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return 'Drar klipp $index';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return 'Klipp $index av $total, $duration sekunder';
  }

  @override
  String get videoEditorTimelineClipReorderHint => 'Håll ned för att ordna om';

  @override
  String get videoEditorTimelineClipMoveLeft => 'Flytta vänster';

  @override
  String get videoEditorTimelineClipMoveRight => 'Flytta höger';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'Klipp $index av $total, markerat';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'Klipp $index av $total, inte markerat';
  }

  @override
  String get videoEditorMultiSelectLabel => 'Markera';

  @override
  String get videoEditorMultiSelectSemanticLabel => 'Markera flera klipp';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => 'Slutför markering';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klipp markerade',
      one: '1 klipp markerat',
      zero: 'Inga klipp markerade',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel =>
      'Klar med att välja teckningar';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel =>
      'Ta bort valda teckningar';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count teckningar valda',
      one: '1 teckning vald',
      zero: 'Inga teckningar valda',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel =>
      'Klar med att välja klistermärken';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel =>
      'Ta bort valda klistermärken';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klistermärken valda',
      one: '1 klistermärke valt',
      zero: 'Inga klistermärken valda',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      'Kombinera valda klistermärken till ett lager';

  @override
  String get videoEditorCopyStyleLabel => 'Kopiera stil';

  @override
  String get videoEditorPasteStyleLabel => 'Klistra in stil';

  @override
  String get videoEditorCopyClipStyleSemanticLabel =>
      'Kopiera det här klippets stil';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel =>
      'Kopiera det här lagrets stil';

  @override
  String get videoEditorPasteClipStyleSemanticLabel =>
      'Klistra in den kopierade stilen på det här klippet';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel =>
      'Klistra in den kopierade stilen på det här lagret';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'Klistra in den kopierade stilen på de markerade klippen';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'Klistra in den kopierade stilen på de valda lagren';

  @override
  String get videoEditorStyleCopied => 'Stil kopierad';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Det gick inte att klistra in färgmasken på $count klipp. Resten av stilen är på plats.',
      one: 'Det gick inte att klistra in färgmasken på 1 klipp. Resten av stilen är på plats.',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lager valda',
      one: '1 lager valt',
      zero: 'Inga lager valda',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel =>
      'Ta bort valda lager';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel =>
      'Klar med att välja lager';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel => 'Välj flera lager';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klistermärken',
      one: '1 klistermärke',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => 'Slå samman';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel =>
      'Slå samman markerade klipp';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel =>
      'Ta bort markerade klipp';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel =>
      'Ta bort markerade bildrutor';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel =>
      'Vänd markerade bildrutor';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel =>
      'Duplicera markerade bildrutor';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return 'Din video måste vara minst ${seconds}s – ta några bildrutor till.';
  }

  @override
  String get videoEditorMergeProgressLabel =>
      'Ett ögonblick, vi slår samman dina klipp';

  @override
  String get videoEditorMergeFailed =>
      'Det gick inte att slå samman klippen. Försök igen.';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      'Ett ögonblick, vi gör ett klipp av dina bilder';

  @override
  String get videoEditorLibraryImportFailed =>
      'Det gick inte att göra ett klipp av bilderna. Din tidslinje är oförändrad.';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      'Ett ögonblick, vi gör bilder av ditt klipp';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'Det gick inte att göra bilder av klippet. Din tidslinje är oförändrad.';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      'Det gick inte att hitta bilderna. Din tidslinje är oförändrad.';

  @override
  String get videoEditorTimelineLongPressToDragHint => 'Håll ned för att dra';

  @override
  String get videoEditorVideoTimelineSemanticLabel => 'Videotidslinje';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '${minutes}m ${seconds}s';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName, vald';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel => 'Stäng färgväljare';

  @override
  String get videoEditorPickColorTitle => 'Välj färg';

  @override
  String get videoEditorConfirmColorSemanticLabel => 'Bekräfta färg';

  @override
  String get videoEditorEyedropperSemanticLabel => 'Välj en färg från videon';

  @override
  String get videoEditorEyedropperHint => 'Tryck och dra för att välja en färg';

  @override
  String get videoEditorEyedropperCancelSemanticLabel => 'Sluta välja färg';

  @override
  String get videoEditorHueSemanticLabel => 'Nyans';

  @override
  String get videoEditorLevelSemanticLabel => 'Nivå';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'Penselstorlek';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel =>
      'Animationsinställningar';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'Animation';

  @override
  String get videoEditorDrawFrameModeLabel => 'Rita bildruta för bildruta';

  @override
  String get videoEditorDrawFrameModeDescription =>
      'Varje teckning syns en kort stund, sedan tar nästa över, som i ett blädderblock.';

  @override
  String get videoEditorDrawFrameLengthLabel => 'Bildrutans längd';

  @override
  String get videoEditorDrawFrameLengthToEnd => 'Till slutet';

  @override
  String get videoEditorDrawOnionSkinLabel => 'Visa tidigare bildrutor';

  @override
  String get videoEditorDrawOnionSkinOff => 'Av';

  @override
  String videoEditorDrawOptionSemanticLabel(String setting, String value) {
    return '$setting: $value';
  }

  @override
  String videoEditorDrawFrameIndicator(String current, String total) {
    return 'Bildruta $current/$total';
  }

  @override
  String videoEditorDrawFrameIndicatorSemanticLabel(
    String current,
    String total,
  ) {
    return 'Bildruta $current av $total';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => 'Föregående bildruta';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => 'Nästa bildruta';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel =>
      'Stäng inläggsdetaljer';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel => 'Stäng hjälpdialog';

  @override
  String get videoMetadataGotItButton => 'Jag fattar!';

  @override
  String get videoMetadataLimitReachedWarning =>
      'Gränsen på 64KB är nådd. Ta bort innehåll för att fortsätta.';

  @override
  String get videoMetadataExpirationLabel => 'Utgång';

  @override
  String get videoMetadataSelectExpirationSemanticLabel => 'Välj utgångstid';

  @override
  String get videoMetadataScheduleLabel => 'Publiceringstid';

  @override
  String get videoMetadataSelectScheduleSemanticLabel => 'Välj publiceringstid';

  @override
  String get videoMetadataScheduleNow => 'Nu';

  @override
  String videoMetadataScheduleTonight(String time) {
    return 'I kväll kl. $time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return 'I morgon kl. $time';
  }

  @override
  String get videoMetadataSchedulePickDateTime => 'Välj datum och tid';

  @override
  String get videoMetadataSchedulePickerTitle => 'När ska det gå ut?';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Lämna minst $minutes minuter.',
      one: 'Lämna minst $minutes minut.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Det är mer än $days dagar bort. Välj något tidigare.',
      one: 'Det är mer än $days dag bort. Välj något tidigare.',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => 'Schemalägg';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'Schemalägger videon till $time';
  }

  @override
  String get videoAudienceLabel => 'Målgrupp';

  @override
  String get videoAudienceEveryone => 'Alla';

  @override
  String get videoAudienceOnlyMe => 'Bara jag';

  @override
  String get videoAudienceLocalHelp =>
      'Sparas i Utkast bara på den här enheten. Välj Alla för att publicera.';

  @override
  String get videoAudiencePrivateHelp =>
      'Laddar upp videon, men bara du kan se den på Divine. Du kan göra den offentlig senare.';

  @override
  String get privateVideoUploaded =>
      'Din video är uppladdad och bara du kan se den. På din profil har den ett lås.';

  @override
  String get privateVideoHideTitle => 'Göra videon privat?';

  @override
  String get privateVideoHideMessage =>
      'Den försvinner från flöden, sökning och din offentliga profil på Divine. Gillamarkeringar, kommentarer och loopar sparas och kommer tillbaka om du gör den offentlig igen. Kopior utanför Divine, eller som andra har sparat, kan ligga kvar online.';

  @override
  String get privateVideoHideConfirm => 'Gör privat';

  @override
  String get privateVideoHidden =>
      'Nu är det bara du som ser videon på Divine. På din profil har den ett hänglås.';

  @override
  String get privateVideoHiddenLinkWorks =>
      'Videon är dold på Divine nu, men filen går fortfarande att öppna med direktlänken.';

  @override
  String get privateVideoFileOpenTitle => 'Videofilen är fortfarande öppen';

  @override
  String get privateVideoFileOpenMessage =>
      'Inlägget är dolt, men filen går fortfarande att spela med direktlänken.';

  @override
  String get privateVideoNotFullyHiddenTitle =>
      'Den här videon är kanske inte helt dold';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'Andra kan kanske fortfarande se den, eller öppna filen med direktlänken. Om det inte hjälper att försöka igen, vänta några minuter.';

  @override
  String get privateVideoChangeFailed =>
      'Det gick inte att ändra vem som kan se videon. Försök igen.';

  @override
  String get privateVideoLimitReached =>
      'Du har nått gränsen för privata videor. Gör en offentlig först.';

  @override
  String get privateVideoNotOnDivine =>
      'Divine har inte den här videon, så den går inte att dölja. Om du precis har lagt upp den, försök igen om några minuter.';

  @override
  String get privateVideoShowTitle => 'Göra videon offentlig?';

  @override
  String get privateVideoShowMessage =>
      'Alla kan se den igen, med gillamarkeringar, kommentarer och loopar. Det kan ta upp till 10 minuter innan den syns överallt.';

  @override
  String get privateVideoPostMessage =>
      'Den läggs upp nu, och alla kan se den.';

  @override
  String get privateVideoShowConfirm => 'Gör offentlig';

  @override
  String get privateVideoPublicAgain =>
      'Din video är offentlig igen. Det kan ta upp till 10 minuter innan den syns överallt.';

  @override
  String get privateVideoNotice => 'Bara du kan se den här videon på Divine.';

  @override
  String get privateVideoNotFound =>
      'Det här är inte en av dina privata videor.';

  @override
  String get profilePrivateLabel => 'Privat';

  @override
  String get profilePrivateLoadFailed =>
      'Det gick inte att ladda dina privata videor';

  @override
  String get videoMetadataTitleLabel => 'Titel';

  @override
  String get videoMetadataDescriptionLabel => 'Beskrivning';

  @override
  String get videoMetadataTagsLabel => 'Taggar';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return 'Ta bort tagg $tag';
  }

  @override
  String get videoMetadataContentWarningLabel => 'Innehållsvarning';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel =>
      'Välj innehållsvarningar';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'Välj allt som gäller för ditt innehåll';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'Förblir på: din video har en blinkande effekt';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'Förblir på: din video blinkar snabbt';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      'Kontrollerar om din video blinkar…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'Förblir på: kunde inte kontrollera om din video blinkar';

  @override
  String get videoMetadataFlashingNoticeTitle =>
      'Vi har lagt till en varning för blinkande ljus';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'Din video blinkar tillräckligt snabbt för att kunna påverka personer som är känsliga för blinkande ljus.';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      'Låt andra spara och återanvända videons ljud.';

  @override
  String get videoMetadataVideoReuseTitle => 'Låt andra använda den här videon';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      'De kan lägga till den i sina klipp och publicera den, och du krediteras.';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'Ljudets licens tillåter inte återanvändning.';

  @override
  String get publishAudioReuseDegradedWarning =>
      'Din video är uppe, men ljudet publicerades inte. Redigera videon för att dela ljudet.';

  @override
  String get videoMetadataCollaboratorsLabel => 'Samarbetspartners';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel =>
      'Lägg till samarbetspartner';

  @override
  String get videoMetadataMutualFollowersSearchText => 'Ömsesidiga följare';

  @override
  String get videoMetadataInspiredByLabel => 'Inspirerad av';

  @override
  String get videoMetadataSetInspiredBySemanticLabel => 'Ange inspirerad av';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'Den här skaparen kan inte refereras.';

  @override
  String get videoMetadataPostDetailsTitle => 'Inläggsdetaljer';

  @override
  String get videoMetadataSavedToLibrarySnackbar => 'Sparad i bibliotek';

  @override
  String get videoMetadataFailedToSaveSnackbar => 'Det gick inte att spara';

  @override
  String get videoMetadataGoToLibraryButton => 'Gå till bibliotek';

  @override
  String get videoMetadataSaveForLaterSemanticLabel =>
      'Knapp spara till senare';

  @override
  String get videoMetadataSavingVideoHint => 'Sparar video...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return 'Spara video till utkast och $destination';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return 'Spara videon som utkast. Ingen renderad video ännu, så ingen kopia läggs till i $destination.';
  }

  @override
  String get videoMetadataSaveForLaterButton => 'Spara till senare';

  @override
  String get videoMetadataPostSemanticLabel => 'Knapp publicera';

  @override
  String get videoMetadataPublishVideoHint => 'Publicera video i flödet';

  @override
  String get videoMetadataPostingVideoHint => 'Din video görs i ordning';

  @override
  String get videoMetadataShareReplyToFeedTitle => 'Dela också i mitt flöde';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'Av betyder att den här videon bara stannar i kommentarstråden.';

  @override
  String get videoMetadataFormNotReadyHint =>
      'Fyll i formuläret för att aktivera';

  @override
  String get videoMetadataPostButton => 'Publicera';

  @override
  String get videoMetadataOpenPreviewSemanticLabel =>
      'Öppna förhandsgranskningsskärm för inlägg';

  @override
  String get videoMetadataShareTitle => 'Dela';

  @override
  String get videoMetadataVideoDetailsSubtitle => 'Videodetaljer';

  @override
  String get videoMetadataClassicDoneButton => 'Klar';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => 'Spela förhandsvisning';

  @override
  String get videoMetadataPausePreviewSemanticLabel => 'Pausa förhandsvisning';

  @override
  String get videoMetadataClosePreviewSemanticLabel =>
      'Stäng videoförhandsvisning';

  @override
  String get videoMetadataRemoveSemanticLabel => 'Ta bort';

  @override
  String get fullscreenFeedRemovedMessage => 'Video borttagen';

  @override
  String get fullscreenFeedEmptyMessage =>
      'Det finns inget mer att spela upp här';

  @override
  String get settingsBadgesTitle => 'Märken';

  @override
  String get settingsBadgesSubtitle =>
      'Acceptera utmärkelser och kolla status på utfärdade märken.';

  @override
  String get badgesTitle => 'Märken';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'Följ gemenskapen';

  @override
  String get badgeSubscribedAction => 'Följer gemenskapen';

  @override
  String get badgeAcceptedHoldersTitle => 'Personer i den här gemenskapen';

  @override
  String get badgeSubscriptionLoadError =>
      'Det gick inte att läsa in dina märkprenumerationer. Försök igen.';

  @override
  String get badgesLoadError => 'Kunde inte ladda märken';

  @override
  String get badgesUpdateError => 'Kunde inte uppdatera märke';

  @override
  String get badgesAwardedEmptyTitle => 'Inga märkesutmärkelser än';

  @override
  String get badgesAwardedEmptySubtitle =>
      'När någon tilldelar dig ett Nostr-märke landar det här.';

  @override
  String get badgesStatusAccepted => 'Accepterat';

  @override
  String get badgesStatusNotAccepted => 'Inte accepterat';

  @override
  String get badgesActionRemove => 'Ta bort';

  @override
  String get badgesActionAccept => 'Acceptera';

  @override
  String get badgesActionReject => 'Avvisa';

  @override
  String get badgesIssuedEmptyTitle => 'Inga utfärdade märken än';

  @override
  String get badgesIssuedEmptySubtitle =>
      'Märken du utfärdar visar acceptansstatus här.';

  @override
  String get badgesIssuedNoRecipients =>
      'Inga mottagare hittades för den här utmärkelsen.';

  @override
  String get badgesRecipientAcceptedStatus => 'Accepterat av mottagare';

  @override
  String get badgesRecipientWaitingStatus => 'Väntar på mottagare';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dolda ($count)',
      one: 'Dold (1)',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => 'Återställ';

  @override
  String get badgesHiddenSnackbar => 'Badge dold';

  @override
  String get badgesHiddenSnackbarUndo => 'Ångra';

  @override
  String get badgesTabAwarded => 'Mottagna';

  @override
  String get badgesTabCreated => 'Skapade';

  @override
  String get badgesTabIssued => 'Utdelade';

  @override
  String get badgesCreateAction => 'Ny badge';

  @override
  String get badgesCreatedEmptyTitle => 'Inga badges gjorda än';

  @override
  String get badgesCreatedEmptySubtitle =>
      'Gör en och ge den till någon som förtjänar den.';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Utdelad till $count personer',
      one: 'Utdelad till 1 person',
      zero: 'Inte utdelad än',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'Ny badge';

  @override
  String get badgeEditorEditTitle => 'Redigera badge';

  @override
  String get badgeEditorNameLabel => 'Namn';

  @override
  String get badgeEditorNameHint => 'Scenstjälaren';

  @override
  String get badgeEditorIdentifierLabel => 'Identifierare';

  @override
  String get badgeEditorIdentifierHelp =>
      'Den ingår i badgens adress, så den ligger fast när badgen väl finns.';

  @override
  String get badgeEditorIdentifierTaken =>
      'Du har redan en badge med den här identifieraren. Redigera den i stället — att publicera här skulle ersätta den.';

  @override
  String get badgeEditorIdentifierRequired =>
      'Varje badge behöver en identifierare — skriv en själv om namnet inte fyllde i den.';

  @override
  String get badgeEditorDescriptionLabel => 'Beskrivning';

  @override
  String get badgeEditorDescriptionHint =>
      'Till den som stjäl showen med en enda loop.';

  @override
  String get badgeEditorArtworkLabel => 'Bild';

  @override
  String get badgeEditorArtworkAdd => 'Lägg till bild';

  @override
  String get badgeEditorArtworkReplace => 'Byt ut';

  @override
  String get badgeEditorArtworkError => 'Bilden kunde inte laddas upp';

  @override
  String get badgeEditorArtworkRequired => 'Varje badge behöver en bild.';

  @override
  String get badgeEditorArtworkRemove => 'Ta bort bilden';

  @override
  String get badgeEditorArtworkSheetTitle => 'Badgebild';

  @override
  String get badgeDetailDeleteAction => 'Ta bort badge';

  @override
  String get badgeDetailDeleteTitle => 'Ta bort den här badgen?';

  @override
  String get badgeDetailDeleteBody =>
      'Det här ber reläerna släppa badgen och alla utdelningar du gjort. Reläer kan neka, och den som fäst den behåller den på sin profil tills den tas bort.';

  @override
  String get badgeDetailDeleteConfirm => 'Ta bort';

  @override
  String get badgeEditorSaveAction => 'Publicera badge';

  @override
  String get badgeEditorSaveError => 'Badgen kunde inte publiceras';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays svarade inte, så en publicering kan skriva över en badge som vi inte kan se. Inget har publicerats. Försök igen eller ta bort de relerna.',
      one:
          '$relays svarade inte, så en publicering kan skriva över en badge som vi inte kan se. Inget har publicerats. Försök igen eller ta bort den relen.',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'Divines rel svarade inte, så en publicering kan skriva över en badge som vi inte kan se. Inget har publicerats. Försök igen om en stund.';

  @override
  String get badgeEditorRelaysUnreachable =>
      'Vi kunde inte nå någon av dina reler, så inget har publicerats. Kolla anslutningen och försök igen.';

  @override
  String get badgeEditorDefinitionMissing =>
      'Den här badgen finns inte längre på dina reler, så det finns inget att uppdatera. Den kan ha tagits bort i en annan app.';

  @override
  String get relaysManageAction => 'Hantera reler';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays svarade inte, så inget ändrades. Försök igen eller ta bort de relerna.',
      one:
          '$relays svarade inte, så inget ändrades. Försök igen eller ta bort den relen.',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'Divines rel svarade inte, så inget ändrades. Försök igen om en stund.';

  @override
  String get relaysUnreachableNothingChanged =>
      'Vi kunde inte nå någon av dina reler, så inget ändrades. Kolla anslutningen och försök igen.';

  @override
  String get badgeEditorLoadError => 'Den här badgen kunde inte laddas';

  @override
  String get badgeDetailTitle => 'Badge';

  @override
  String get badgeDetailMadeBy => 'Skapad av';

  @override
  String get badgeDetailWatchSeriesAction => 'Se serien med höjdpunkter';

  @override
  String get badgeDetailRecipientsTitle => 'Utdelad till';

  @override
  String get badgeDetailNoRecipients => 'Ingen har den här än.';

  @override
  String get badgeDetailAwardAction => 'Dela ut den här badgen';

  @override
  String get badgeDetailEditAction => 'Redigera badge';

  @override
  String get badgeDetailShareAction => 'Dela';

  @override
  String badgeDetailShareMessage(String link) {
    return 'Kolla in den här badgen på Divine: $link';
  }

  @override
  String get badgeDetailRevokeAction => 'Ta tillbaka badgen';

  @override
  String get badgeDetailRevokeTitle => 'Ta tillbaka den här badgen?';

  @override
  String get badgeDetailRevokeBody =>
      'Det här ber reläerna släppa utdelningen du gjorde till den här personen. Reläer kan neka, och om badgen redan är fäst ligger den kvar på profilen tills personen tar bort den. Hen får inget besked oavsett.';

  @override
  String get badgeDetailRevokeSelfBody =>
      'Det här ber reläerna släppa utdelningen du gjorde till dig själv och tar bort badgen från din profil. Nekar reläerna borttagningen händer ingenting.';

  @override
  String get badgeDetailRevokeConfirm => 'Ta tillbaka';

  @override
  String get badgeDetailRevokeSuccess => 'Badgen är tillbakatagen';

  @override
  String get badgeDetailBlockClaimantsAction =>
      'Blockera alla med den här badgen';

  @override
  String get badgeDetailBlockClaimantsTitle =>
      'Blockera alla med den här badgen';

  @override
  String get badgeDetailBlockClaimantsLoadError =>
      'Kunde inte ladda vilka som har den här badgen';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle =>
      'Ingen har den här badgen just nu';

  @override
  String get badgeDetailBlockClaimantsEmptyBody =>
      'Vi hittade ingen att blockera just nu.';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Blockera $count konton?',
      one: 'Blockera 1 konto?',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Det här blockerar de $count konton som har den här badgen just nu. Deras inlägg visas inte i dina flöden och de meddelas inte.',
      one: 'Det här blockerar kontot som har den här badgen just nu. Deras inlägg visas inte i dina flöden och de meddelas inte.',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Blockera $count konton',
      one: 'Blockera 1 konto',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => 'Blockera framtida innehavare';

  @override
  String get badgeAutoBlockHelp =>
      'Enheten letar efter nya innehavare när du återvänder. Blockeringar synkas mellan enheter. Befintliga blockeringar kvarstår om du stänger av detta under Säkerhet.';

  @override
  String get badgeAutoBlockEnabled =>
      'Automatisk blockering är på för den här badgen.';

  @override
  String get badgeDetailBlockClaimantsSuccess => 'Konton med badgen blockerade';

  @override
  String get badgeDetailBlockClaimantsFailure =>
      'Kunde inte blockera kontona med badgen';

  @override
  String get badgeDetailLoadError => 'Den här badgen kunde inte laddas';

  @override
  String get badgeDetailMissing => 'Vi hittar inte badgen på något relä.';

  @override
  String get badgeDetailActionError => 'Det gick inte';

  @override
  String get badgeAwardTitle => 'Dela ut badge';

  @override
  String get badgeAwardPickAction => 'Välj personer';

  @override
  String get badgeAwardManualLabel => 'Eller klistra in nycklar';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => 'Välj minst en person.';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dela ut till $count personer',
      one: 'Dela ut till 1 person',
      zero: 'Dela ut badge',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => 'Dela ut';

  @override
  String get badgeAwardToProfileAwarded => 'Utdelad';

  @override
  String get badgeAwardToProfileSuccess => 'Badge utdelad';

  @override
  String get profileBadgeAwardedBy => 'Utdelad av';

  @override
  String get profileBadgeRecipients => 'Mottagare';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '+$count till';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return 'Märket $name';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => 'Märke';

  @override
  String get profileBadgeFooterBody =>
      'Märken är små utmärkelser som vem som helst kan skapa på Nostr. Ge ett till en vän, en kreatör eller någon som gjorde din dag.';

  @override
  String get profileBadgeFooterLink => 'Gör din egen badge';

  @override
  String get minorAccountReviewWelcomePageTitle => 'Familjeguide';

  @override
  String get minorAccountReviewWelcomeTitle => 'Inte 16 än? Det är okej.';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle => 'Vi behöver ett steg till';

  @override
  String get minorAccountReviewModerationBody =>
      'Vi ombads titta närmare på det här kontot eftersom det kan tillhöra någon under 16 år. Det här flödet håller nästa steg privata och pekar dig mot rätt väg för din ålder.';

  @override
  String get minorAccountReviewRulesTitle => 'Reglerna är inte lika överallt';

  @override
  String get minorAccountReviewRulesBody =>
      'Olika länder och regioner ser olika på tonåringars användning av sociala medier. Därför ber vi familjer att sakta ner, kolla fakta och välja nästa steg tillsammans.';

  @override
  String get minorAccountReviewApproachTitle => 'Så tänker Divine';

  @override
  String get minorAccountReviewApproachBody =>
      'Vi tror att sunda tekniska vanor kommer av att pausa, reflektera och rikta om uppmärksamheten mot bättre saker – inte av att spionera på barn eller göra föräldrar till vakter. Forskningen håller med.';

  @override
  String get minorAccountReviewLearnMoreTitle => 'Mer för familjer';

  @override
  String get minorAccountReviewKidsPolicyCta => 'Läs Divines barnpolicy';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      'Besök Divines familjeguide för praktiska tips, samtalsverktyg och material som hjälper tonåringar att använda sociala medier tryggare.';

  @override
  String get minorAccountReviewFamilyResourcesCta =>
      'Hämta familjeguider och tips';

  @override
  String get minorAccountReviewFooter =>
      'Om du är 16 eller äldre och hamnade här av misstag, kontakta Divines support så att en riktig människa kan titta på det.';

  @override
  String get minorAccountReviewTitle => 'Kontogranskning';

  @override
  String get minorAccountReviewCheckingStatusTitle =>
      'Kontrollerar kontostatus...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'Vänta medan vi bekräftar kontots nuvarande granskningsstatus.';

  @override
  String get minorAccountReviewDefaultTitle => 'Kontogranskning krävs';

  @override
  String get minorAccountReviewDefaultBody =>
      'Vi behöver granska det här kontot innan det kan använda Divine som vanligt.';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'Ärende-ID: $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'Ärende-ID';

  @override
  String get minorAccountReviewRestrictionsTitle =>
      'Vad som är begränsat just nu';

  @override
  String get minorAccountReviewRestrictionPosting =>
      'Att posta och publicera är pausat';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'Kommentarer, gillningar, reposter och följningar är pausade';

  @override
  String get minorAccountReviewRestrictionMessaging =>
      'Att starta och svara på vanliga meddelanden är pausat';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'Support och ditt modereringsmeddelande är fortfarande tillgängliga';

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
      'Öppna modereringsmeddelandet';

  @override
  String get minorAccountReviewOpenReviewPage => 'Öppna granskningssidan';

  @override
  String get minorAccountReviewCheckAgain => 'Kontrollera igen';

  @override
  String get minorAccountReviewLogOut => 'Logga ut';

  @override
  String get minorAccountReviewNextStepTitle => 'Nästa steg';

  @override
  String get minorAccountReviewNextStepBody =>
      'Öppna supportcentret eller ditt modereringsmeddelande om du behöver hjälp med granskningen.';

  @override
  String get minorAccountReviewInProgressTitle => 'Granskning pågår';

  @override
  String get minorAccountReviewInProgressBody =>
      'Vi har det vi behöver för tillfället. Vårt team går igenom ärendet innan kontot får tillbaka normal åtkomst.';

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
  String get minorAccountReviewUnder13Title => 'Konton under 13 år';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'Om det här kontot tillhör någon under 13 måste en förälder eller vårdnadshavare mejla $supportEmail och ange ärende-ID.';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle =>
      'Vi kan inte ge dig ett konto än';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine är inte byggt för barn under 13, och reglerna för sociala medier runt om i världen binder våra händer.\n\nMycket på internet pressar dig att ljuga för att få det du vill ha, och det avskyr vi. Det är fel läxa för livet, och den tänker vi inte lära ut här.';

  @override
  String get minorAccountReviewUnder13FamilyTitle =>
      'Vad din familj kan göra i stället';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      'En förälder eller vårdnadshavare kan ha kontot och sköta postandet – och du får absolut vara med i videorna. Vi vill att familjer får njuta av Divine på det sätt som passar dem.';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => 'När du fyller 13';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'Beroende på reglerna där du bor kan du kanske komma tillbaka och ansöka om ett eget konto. Är du då mellan 13 och 15 behöver du samtycke från en förälder eller vårdnadshavare.';

  @override
  String get minorAccountReviewUnder13HonestyTitle =>
      'Varför vi inte säger åt dig att bara klicka tillbaka';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'Mycket av internet är byggt för att belöna folk som säger vad som helst för att ta sig igenom grinden. Vi tycker inte att det är bra. Visst, du skulle kunna gå tillbaka och säga att du är äldre än du är, men det vore inte ärligt, och vi tänker inte lära dig att ljuga för att få som du vill.';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      'Vi försöker hjälpa unga att använda Divine på sätt som är hälsosamma och positiva för dem och för människorna omkring dem. Vi måste också följa lagar som skiljer sig åt på olika platser. Så om du är under 13 är svaret att du inte kan ha ett eget konto i dag.';

  @override
  String get minorAccountReviewParentSupportInstructions =>
      'Supportinstruktioner för föräldrar';

  @override
  String get minorAccountReviewErrorTitle =>
      'Vi kunde inte läsa in status för din kontogranskning.';

  @override
  String get minorAccountReviewErrorBody => 'Försök igen om en stund.';

  @override
  String get minorAccountReviewTryAgain => 'Försök igen';

  @override
  String get minorAccountReviewBackToReview =>
      'Tillbaka till kontogranskningen';

  @override
  String get minorAccountReviewUnder13SupportTitle => 'Föräldrasupport';

  @override
  String get minorAccountReviewUnder13Heading =>
      'En förälder eller vårdnadshavare måste kontakta Divine';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      'För konton som sannolikt tillhör någon under 13 är nästa steg att en förälder eller vårdnadshavare hör av sig via mejl.';

  @override
  String get minorAccountReviewSupportEmailLabel => 'Supportmejl';

  @override
  String get minorAccountReviewCopySupportEmail => 'Kopiera supportmejlen';

  @override
  String get minorAccountReviewSupportEmailCopied => 'Supportmejlen kopierad';

  @override
  String get minorAccountReviewCopyCaseId => 'Kopiera ärende-ID';

  @override
  String get minorAccountReviewCaseIdCopied => 'Ärende-ID kopierat';

  @override
  String get minorAccountReviewUnavailable => 'Otillgängligt';

  @override
  String get minorAccountReviewUnder13Instructions =>
      'Be föräldern eller vårdnadshavaren ange ärende-ID och förklara att de kontaktar Divine om den här kontogranskningen.';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return 'Kontogranskning för under 13 år, ärende $caseId';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'Hej Divine-support,\n\njag är förälder eller vårdnadshavare till ett barn under 13 år och hör av mig om kontogranskningsärende $caseId.\n\nTack.';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle =>
      'Simulering av kontogranskning för minderårig';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => 'Nuvarande status';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return 'Begränsat ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'Aktivt';

  @override
  String get devOptionsMinorReviewStateLoading => 'Läser in...';

  @override
  String get devOptionsMinorReviewStateError => 'Fel vid inläsning av status';

  @override
  String get devOptionsMinorReviewClearTitle =>
      'Rensa simuleringsöverstyrningen';

  @override
  String get devOptionsMinorReviewClearSubtitle =>
      'Använd backend eller standardläget aktivt igen';

  @override
  String get devOptionsMinorReviewTeenTitle =>
      'Simulera granskningsärende 13–15';

  @override
  String get devOptionsMinorReviewTeenSubtitle =>
      'Begränsat konto med väg för föräldrakontakt';

  @override
  String get devOptionsMinorReviewUnder13Title =>
      'Simulera supportärende under 13';

  @override
  String get devOptionsMinorReviewUnder13Subtitle =>
      'Begränsat konto med instruktioner enbart via förälderns mejl';

  @override
  String get devOptionsMinorReviewClearedToast =>
      'Simuleringen av kontogranskning för minderårig rensad';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      'Simulerat supportärende under 13 aktiverat';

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
      'Simulering av skyddad minderårig';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => 'Nuvarande status';

  @override
  String get devOptionsProtectedMinorStateProtected =>
      'Skyddad minderårig (13–15)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => 'Inte skyddad';

  @override
  String get devOptionsProtectedMinorStateLoading => 'Läser in…';

  @override
  String get devOptionsProtectedMinorStateError => 'Fel vid läsning av status';

  @override
  String get devOptionsProtectedMinorOverrideNone =>
      'Ingen överstyrning (verkligt kontoläge)';

  @override
  String get devOptionsProtectedMinorOverrideProtected =>
      'Överstyrning: tvingat skyddad';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected =>
      'Överstyrning: tvingat inte skyddad';

  @override
  String get devOptionsProtectedMinorSimulateTitle =>
      'Simulera skyddad minderårig (13–15)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      'Tvinga läget skyddad minderårig för att testa skydden i #175/#176';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle =>
      'Simulera myndig person';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      'Tvinga inte skyddad (ett uttryckligt nej, till skillnad från ingen överstyrning)';

  @override
  String get devOptionsProtectedMinorClearTitle => 'Rensa överstyrningen';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'Gå tillbaka till det verkliga kontoläget från Keycast';

  @override
  String get devOptionsProtectedMinorEnabledToast =>
      'Läget skyddad minderårig tvingat på';

  @override
  String get devOptionsProtectedMinorNonMinorToast =>
      'Läget skyddad minderårig tvingat av';

  @override
  String get devOptionsProtectedMinorClearedToast =>
      'Överstyrningen för skyddad minderårig rensad';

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
  String get commentsRecordVideoButtonLabel => 'Spela in videokommentar';

  @override
  String get commentsOpenVideoLabel => 'Öppna videokommentar';

  @override
  String get commentsMuteVideoReplyLabel => 'Tysta videosvar';

  @override
  String get commentsUnmuteVideoReplyLabel => 'Slå på ljud för videosvar';

  @override
  String get commentsOpenReplyParentLabel => 'Öppna videon som detta svarar på';

  @override
  String get commentsReplyParentSectionTitle => 'Som svar på';

  @override
  String commentsReplyParentLabel(String target) {
    return 'Svar på $target';
  }

  @override
  String get commentsReplyParentFallbackLabel => 'Svar på video';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return 'Verifierat $platform-konto: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => 'Verifierade konton';

  @override
  String get profileEditGetVerifiedCta => 'Verifiera dig';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'Koppla dina sociala medier-konton så folk vet att det är du.';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'Besök webbplatsen: $url';
  }

  @override
  String get profileCouldNotOpenWebsite => 'Kunde inte öppna webbplatsen';

  @override
  String get videoMetadataEditCoverTitle => 'Redigera omslag';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel =>
      'Ignorera omslagsändringar';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      'Använd vald bildruta som videoomslag';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'Sök igenom videon för att välja omslagsbild';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return 'Avsnitt $number av $count';
  }

  @override
  String get videoEditorSeriesAddCut => 'Klipp här';

  @override
  String get videoEditorSeriesRemoveCut => 'Ta bort klippunkt';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return 'Klipp mellan avsnitt $first och avsnitt $second';
  }

  @override
  String get videoRecorderSixtySecondsMode => '60s-serie';

  @override
  String get videoRecorderSixtySecondsTitle => 'En minut, i avsnitt';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'Divine-videor är högst 6,3 sekunder, så din minut klipps i avsnitt som publiceras i ordning som en serie. Vill du klippa annorlunda? Flytta eller lägg till klipp i redigeraren.';

  @override
  String get videoMetadataTagsPickerSearchHint => 'Sök eller lägg till taggar';

  @override
  String get videoMetadataTagsPickerEmptyHint =>
      'Lägg till taggar så att andra hittar din video';

  @override
  String get videoMetadataTagsPickerNoResults => 'Inga matchande taggar';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Hashtaggar kan vara upp till $max tecken.',
      one: 'Hashtaggar kan vara upp till $max tecken.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Du kan lägga till upp till $max hashtaggar.',
      one: 'Du kan lägga till upp till $max hashtagg.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Du kan lägga till upp till $max hashtaggar.',
      one: 'Du kan lägga till upp till $max hashtagg.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ta bort $count för att få plats.',
      one: 'Ta bort en för att få plats.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$count av $max tecken',
      one: '$count av $max tecken',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return 'Lägg till ”#$tag”';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag, från ett klistermärke i din video';
  }

  @override
  String get authUnder16Prefix => 'Inte 16 än? Det är okej. ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'Här är varför';

  @override
  String get generalSettingsHoldToRecord => 'Håll inne för att spela in';

  @override
  String get generalSettingsHoldToRecordSubtitle =>
      'Inspelning startar när du håller inne och stannar när du släpper';

  @override
  String get settingsBackUpRecordings =>
      'Säkerhetskopiera inspelningar till galleriet';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      'Sparar en kopia av varje ny inspelning i ditt galleri. Andra appar och fotosäkerhetskopior i molnet kan se den där.';

  @override
  String get settingsMirrorFrontCamera => 'Spegelvänd främre kamera';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      'Sparar klipp från den främre kameran så som förhandsvisningen visar dem. Text i bilden blir spegelvänd.';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videor publicerade till din profil',
      one: 'Videon publicerad till din profil',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'Skicka meddelande';

  @override
  String get emojiPickerSearchHint => 'Sök';

  @override
  String get emojiCategoryRecent => 'Senaste';

  @override
  String get emojiCategorySmileys => 'Smileys och personer';

  @override
  String get emojiCategoryAnimals => 'Djur och natur';

  @override
  String get emojiCategoryFood => 'Mat och dryck';

  @override
  String get emojiCategoryActivities => 'Aktiviteter';

  @override
  String get emojiCategoryTravel => 'Resor och platser';

  @override
  String get emojiCategoryObjects => 'Objekt';

  @override
  String get emojiCategorySymbols => 'Symboler';

  @override
  String get emojiCategoryFlags => 'Flaggor';

  @override
  String get videoEditorMarkerLabel => 'Markör';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel =>
      'Lägg till tidslinjemarkör';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel =>
      'Ta bort tidslinjemarkör';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      'Ta bort markör vid spelhuvudet';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => 'Radera markör?';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'Detta tar bort markören från tidslinjen. Din redigering behålls.';

  @override
  String get videoEditorVolumeLongPressHint => 'Tysta eller slå på alla spår';

  @override
  String get videoEditorSplitFailed => 'Delning misslyckades. Försök igen.';

  @override
  String get videoEditEditSubtitles => 'Redigera undertexter';

  @override
  String get subtitleEditorTitle => 'Redigera undertexter';

  @override
  String get subtitleEditorSave => 'Spara';

  @override
  String get subtitleEditorProcessing =>
      'Undertexter genereras fortfarande. Kom tillbaka om en stund.';

  @override
  String get subtitleEditorNoSpeech =>
      'Inget tal hittades i den här videon, så det finns inget att texta.';

  @override
  String get subtitleEditorWriteOwn => 'Skriv dem själv';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'Den här videon har redan undertexter. Om du skriver nya ersätts de gamla när du sparar.';

  @override
  String get subtitleEditorAddCue => 'Lägg till en rad';

  @override
  String get subtitleEditorRemoveCue => 'Ta bort den här raden';

  @override
  String get subtitleEditorPreviewUnavailable =>
      'Videon går inte att spela upp just nu, men du kan ändå fixa undertexterna.';

  @override
  String get subtitleEditorPlayPreview => 'Spela upp videon';

  @override
  String get subtitleEditorPausePreview => 'Pausa videon';

  @override
  String get subtitleEditorInvalidHint =>
      'Varje rad behöver text och ett slut efter sin start.';

  @override
  String get subtitleEditorLoadError =>
      'Kunde inte läsa in undertexter. Försök igen.';

  @override
  String get subtitleEditorSaveSuccess => 'Undertexter uppdaterade';

  @override
  String get subtitleEditorSaveError =>
      'Kunde inte spara undertexter. Försök igen.';

  @override
  String get subtitleEditorRetry => 'Försök igen';

  @override
  String get subtitleEditorCueHint => 'Textningstext';

  @override
  String get imageCropEditorRotateLabel => 'Rotera';

  @override
  String get imageCropEditorFlipLabel => 'Vänd';

  @override
  String get imageCropEditorResetLabel => 'Återställ';

  @override
  String get imageCropEditorCloseSemanticLabel => 'Avbryt beskärning';

  @override
  String get imageCropEditorDoneSemanticLabel => 'Använd beskärning';

  @override
  String get imageCropEditorProcessing => 'Tillämpar beskärning…';

  @override
  String get backgroundUploadNotificationTitle => 'Laddar upp video';

  @override
  String get monetizationSettingsTitle => 'Stöd till kreatörer';

  @override
  String get monetizationSettingsSubtitle =>
      'Lägg till länkar för dricks och prenumeration';

  @override
  String get monetizationSettingsIntroTitle => 'Bara externa länkar';

  @override
  String get monetizationSettingsIntroBody =>
      'Lägg till destinationer som du själv styr över. Divine hanterar aldrig betalningen och låser inte upp innehåll i appen via de här länkarna.';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aktiva länkar på din profil',
      one: '1 aktiv länk på din profil',
    );
    return '$_temp0';
  }

  @override
  String get monetizationSettingsTipSection => 'Skicka dricks';

  @override
  String get monetizationSettingsSubscriptionSection => 'Prenumerera / stötta';

  @override
  String get monetizationSettingsSave => 'Spara stödlänkar';

  @override
  String get monetizationSettingsSaving => 'Sparar...';

  @override
  String get monetizationSettingsSaved => 'Stödlänkarna uppdaterade';

  @override
  String get monetizationSettingsSaveFailed =>
      'Kunde inte spara stödlänkarna. Kontrollera anslutningen och försök igen.';

  @override
  String get monetizationSettingsErrorEmpty =>
      'Lägg till ett handtag eller en URL.';

  @override
  String get monetizationSettingsErrorInvalid => 'Den länken ser inte rätt ut.';

  @override
  String get monetizationSettingsErrorWrongProvider =>
      'Använd en länk för den här tjänsten.';

  @override
  String get monetizationSettingsHintCashApp => '\$cashtag eller cash.app-länk';

  @override
  String get monetizationSettingsHintPayPal => 'PayPal.me-handtag eller länk';

  @override
  String get monetizationSettingsHintVenmo => 'Venmo-handtag eller länk';

  @override
  String get monetizationSettingsHintPatreon => 'Patreon-handtag eller länk';

  @override
  String get monetizationSettingsHintSubstack => 'Substack-domän eller länk';

  @override
  String get monetizationSettingsHintMedium => 'Medium-handtag eller länk';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'Open Collective-slug eller länk';

  @override
  String get profileSupportSheetTitle => 'Stötta den här kreatören';

  @override
  String get profileSupportSheetBody =>
      'De här länkarna öppnas utanför Divine. Inget här låser upp innehåll i appen.';

  @override
  String get profileSupportTipSection => 'Skicka dricks';

  @override
  String get profileSupportSubscriptionSection => 'Prenumerera / stötta';

  @override
  String get profileSupportButtonLabel => 'Stötta';

  @override
  String get monetizationTipsSettingsTitle => 'Dricks';

  @override
  String get monetizationTipsSettingsSubtitle =>
      'Lägg till valfria dricks-länkar';

  @override
  String get monetizationTipsSettingsIntroTitle => 'Bara frivillig dricks';

  @override
  String get monetizationTipsSettingsIntroBody =>
      'Dricks är frivilliga gåvor mellan användare. De låser inte upp innehåll, prenumerationer, funktioner, ranking, synlighet eller åtkomst i Divine.';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aktiva dricks-länkar på din profil',
      one: '1 aktiv dricks-länk på din profil',
    );
    return '$_temp0';
  }

  @override
  String get monetizationTipsSettingsSave => 'Spara dricks-länkar';

  @override
  String get monetizationTipsSettingsSaved => 'Dricks-länkarna uppdaterade';

  @override
  String get profileTipButtonLabel => 'Dricks';

  @override
  String get profileTipSheetTitle => 'Ge dricks till den här kreatören';

  @override
  String get profileTipSheetBody =>
      'Dricks-länkar öppnas utanför Divine. De är frivilliga och låser inte upp innehåll, prenumerationer, funktioner eller åtkomst i Divine.';

  @override
  String get settingsStorageTitle => 'Lagring';

  @override
  String get settingsStorageUsedByDivine => 'Används av Divine';

  @override
  String get settingsStorageCacheLegend => 'Cache';

  @override
  String get settingsStorageOtherLegend => 'Andra appar och system';

  @override
  String get settingsStorageFreeLegend => 'Ledigt utrymme';

  @override
  String get settingsStorageFreeUpSpace => 'Frigör utrymme';

  @override
  String settingsStorageFreeUpButton(String size) {
    return 'Frigör $size';
  }

  @override
  String get settingsStorageFreeUpHint => 'Dina klipp och utkast finns kvar.';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return 'Frigöra $size?';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'Det här tar bort cachade videor, miniatyrer och filer som inget klipp eller utkast använder längre. Dina klipp och utkast finns kvar.';

  @override
  String get settingsStorageFreeUpConfirmAction => 'Frigör';

  @override
  String settingsStorageFreedUp(String size) {
    return '$size frigjort';
  }

  @override
  String get settingsStorageVideoCacheTitle => 'Videocache';

  @override
  String get settingsStorageVideoCacheDescription =>
      'Videor du tittar på sparas en stund så att de startar direkt nästa gång.';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return 'Automatiskt, upp till $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return 'Upp till $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => 'Åtgärda problem';

  @override
  String get settingsStorageFixProblemsSubtitle =>
      'Kontrollera dina klipp eller återställ appdata';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klipp kan inte spelas upp',
      one: '$count klipp kan inte spelas upp',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle =>
      'Videofilen saknas. Tryck för att ta bort.';

  @override
  String settingsStorageTrashTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count borttagna klipp',
      one: '$count borttaget klipp',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'Tar fortfarande upp $size. Tryck för att tömma papperskorgen.';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'Här ingår klipp från dina andra konton på den här enheten.';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count inspelningar finns inte i ditt bibliotek',
      one: '$count inspelning finns inte i ditt bibliotek',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '$size används. Tryck för att radera.';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Radera $count inspelningar?',
      one: 'Radera $count inspelning?',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Inget klipp eller utkast använder de här inspelningarna, men de är fortfarande dina videor. Att radera dem frigör $size. Det går inte att ångra.',
      one:
          'Inget klipp eller utkast använder den här inspelningen, men den är fortfarande din video. Att radera den frigör $size. Det går inte att ångra.',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => 'Inspelningar raderade';

  @override
  String get settingsStorageChecking => 'Kontrollerar…';

  @override
  String get settingsStorageMeasuring => 'Beräknar…';

  @override
  String get settingsStorageContentSectionTitle => 'Dina klipp och utkast';

  @override
  String get settingsStorageLibraryDescription =>
      'Sök efter trasiga klipp vars videofil saknas.';

  @override
  String get settingsStorageScanButton => 'Kontrollera bibliotek';

  @override
  String get settingsStorageLibraryHealthy => 'Inga trasiga klipp hittades';

  @override
  String get settingsStorageBrokenClipsRemoved => 'Trasiga klipp borttagna';

  @override
  String get settingsStorageError => 'Något gick fel';

  @override
  String get settingsStorageMaxVideoCacheLabel => 'Maximal videocache';

  @override
  String get settingsStorageAutoCacheTitle => 'Anpassa storleken automatiskt';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'Krymper när din telefon fylls för att hjälpa till att hålla lagringsutrymme ledigt.';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return 'Använder upp till $size för videor';
  }

  @override
  String get settingsStorageAutoCacheLowSpace =>
      'Mindre än vanligt eftersom din telefon har ont om utrymme';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ $count videor';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle =>
      'Ta bort trasiga klipp?';

  @override
  String get settingsStorageRepairDescription =>
      'Om appen kraschar eller beter sig konstigt brukar en återställning av lokala data lösa det. Dina klipp och utkast finns kvar.';

  @override
  String get settingsStorageRepairButton => 'Återställ appdata';

  @override
  String get settingsStorageRepairConfirmTitle => 'Återställa appdata?';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'Det här raderar cachad flödesdata och tillfälliga filer. Dina klipp, utkast, inställningar och inloggning finns kvar, men du måste starta om appen efteråt.';

  @override
  String settingsStorageRepairFootprint(String size) {
    return '$size tas bort';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'Återställ';

  @override
  String get settingsStorageRepairInProgress => 'Återställer…';

  @override
  String get settingsStorageRepairSuccess =>
      'Klart — starta om appen för att slutföra.';

  @override
  String get settingsStorageRepairFailure =>
      'Kunde inte återställa allt. Försök igen efter en omstart.';

  @override
  String get nostrSettingsSignatureVerification => 'Signaturverifiering';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'Välj när Divine kontrollerar signaturer för relay-händelser. Händelse-ID:n valideras alltid först.';

  @override
  String get nostrSettingsSignatureVerificationAll => 'Alla relays';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      'Säkrast. Verifiera signaturen för varje relay-händelse.';

  @override
  String get nostrSettingsSignatureVerificationUntrusted =>
      'Ej betrodda relays';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      'Hoppa över kontroller för relays som redan finns i din konfigurerade pool.';

  @override
  String get nostrSettingsSignatureVerificationNonDivine =>
      'Icke-Divine-relays';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'Lita på Divine-relays, verifiera resten.';

  @override
  String get settingsCrosspostingTitle => 'Korspostning';

  @override
  String get settingsCrosspostingSubtitle =>
      'Dela dina videor till andra plattformar';

  @override
  String get crosspostingSignInRequired =>
      'Logga in med Divine för att hantera korspostning';

  @override
  String get crosspostingLoadFailed =>
      'Det gick inte att läsa in dina korspostningsinställningar';

  @override
  String get crosspostingNoPlatforms =>
      'Inga korspostningsplattformar är tillgängliga just nu';

  @override
  String get crosspostingRetry => 'Försök igen';

  @override
  String get crosspostingNotConnected => 'Inte ansluten';

  @override
  String get crosspostingConnected => 'Ansluten';

  @override
  String get crosspostingNeedsReconnect => 'Behöver återanslutas';

  @override
  String get crosspostingConnect => 'Anslut';

  @override
  String get crosspostingReconnect => 'Återanslut';

  @override
  String get crosspostingDisconnect => 'Koppla från';

  @override
  String get crosspostingModeOff => 'Av';

  @override
  String get crosspostingModeManual => 'Manuellt';

  @override
  String get crosspostingModeManualSubtitle => 'Du väljer för varje video';

  @override
  String get crosspostingModeAutomatic => 'Automatiskt';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'Framtida videor postas automatiskt — bara videor du publicerar efter att du slagit på det här';

  @override
  String get crosspostingNotConnectedError =>
      'Anslut den här plattformen först för att ändra hur den postar.';

  @override
  String get crosspostingGenericError => 'Något gick fel. Försök igen.';

  @override
  String get crosspostingCallbackTimeoutError =>
      'Vi hörde aldrig något från inloggningssidan. Om du blev klar där, uppdatera — ditt konto kan redan vara länkat.';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return '$platform anslutet';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return 'Det gick inte att ansluta $platform';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return 'Anslutningen avbröts på $platform';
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
      'Supportrar får extra klistermärkespaket för videor och chattar.';

  @override
  String get supporterJoinLabel => 'Bli supporter';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name är $badge';
  }

  @override
  String get supporterLightboxBadge => 'Divine-supporter';

  @override
  String get supporterLightboxBody =>
      'Stöttar den oberoende appen för ett öppnare, mer kreativt internet.';

  @override
  String get supporterLightboxBenefitIndependent =>
      'Hjälper Divine att förbli oberoende';

  @override
  String get supporterLightboxBenefitFeatures =>
      'Stöttar spännande nya funktioner';

  @override
  String get supporterLightboxBenefitCommunity =>
      'Driver en mer kreativ community';

  @override
  String get supporterLightboxMaybeLater => 'Kanske senare';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Divine-supportrar';

  @override
  String get supporterTileSubtitle =>
      'Stöd Divine med en valfri prenumeration.';

  @override
  String get supporterHeroTitle => 'Håll Divine igång';

  @override
  String get supporterActiveBadge =>
      'Du är Divine-supporter. Tack för att du håller det här igång.';

  @override
  String get supporterPreparingCheckout => 'Förbereder betalning…';

  @override
  String get supporterPurchasePending => 'Ditt köp väntar på godkännande.';

  @override
  String get supporterPurchaseConfirming => 'Bekräftar ditt stöd…';

  @override
  String get supporterStoreChecking => 'Kollar butiken…';

  @override
  String get supporterUnavailable =>
      'Supporter-prenumerationer är inte tillgängliga här just nu.';

  @override
  String get supporterStoreNotInThisBuild =>
      'I den här versionen av Divine går medlemskap via Google Play eller App Store. Fler sätt att stötta Divine är på väg.';

  @override
  String get supporterPricePerMonth => 'per månad';

  @override
  String get supporterPricePerYear => 'per år';

  @override
  String supporterSavePercent(String percent) {
    return 'Spara $percent';
  }

  @override
  String get supporterRestorePurchases => 'Återställ köp';

  @override
  String get supporterTermsOfUse => 'Användarvillkor';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'Planerna förnyas automatiskt till det visade priset tills du säger upp dem. Säg upp när som helst i prenumerationsinställningarna i App Store, minst 24 timmar före nästa förnyelse.';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'Planerna förnyas automatiskt till det visade priset tills du säger upp dem. Säg upp när som helst i prenumerationsinställningarna i Google Play, minst 24 timmar före nästa förnyelse.';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'Divine Confirmation ingår i supporterabonnemanget. När du har blivit supporter, säg upp ditt separata abonnemang på Divine Confirmation i inställningarna för App Store så att du slipper betala för båda.';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'Divine Confirmation ingår i supporterabonnemanget. När du har blivit supporter, säg upp ditt separata abonnemang på Divine Confirmation i inställningarna för Google Play så att du slipper betala för båda.';

  @override
  String get supporterDismissError => 'Stäng felmeddelandet';

  @override
  String get supporterErrorStoreUnavailable =>
      'Butiken är inte tillgänglig på den här enheten.';

  @override
  String get supporterErrorPurchaseFailed =>
      'Köpet slutfördes inte. Du har inte debiterats.';

  @override
  String get supporterErrorOfferChanged =>
      'Priset eller erbjudandet ändrades innan du betalade. Du har inte debiterats. Kolla planerna och försök igen.';

  @override
  String get supporterErrorPurchasePending => 'Ditt köp väntar på godkännande.';

  @override
  String get supporterErrorRestoreFailed =>
      'Ingen supporter-prenumeration hittades att återställa.';

  @override
  String get supporterErrorOwnershipConflict =>
      'Det här köpet tillhör ett annat Divine-konto.';

  @override
  String get supporterErrorVerificationUnavailable =>
      'Divine kunde inte bekräfta supporterstatus just nu.';

  @override
  String get supporterErrorUnknown => 'Något gick fel. Försök igen.';

  @override
  String get profileNotifyBellOff => 'Meddela om nya vines';

  @override
  String get profileNotifyBellOn => 'Sluta meddela om nya vines';

  @override
  String get profileNotifyUpdateFailed => 'Kunde inte sparas. Försök igen?';

  @override
  String get savedSoundYourLabel => 'Din etikett';

  @override
  String get savedSoundAddHashtags => 'Lägg till hashtaggar';

  @override
  String get savedSoundDeviceOnly => 'Sparat på den här enheten';

  @override
  String get savedSoundDetailsRetry =>
      'Kunde inte spara de uppgifterna. Tryck för att försöka igen.';

  @override
  String get savedSoundFallbackTitle => 'Sparat ljud';

  @override
  String get savedSoundPreviewAction => 'Lyssna på ljudet';

  @override
  String get savedSoundEditAction => 'Redigera ljudets uppgifter';

  @override
  String get savedSoundRemoveAction => 'Ta bort sparat ljud';

  @override
  String get savedSoundOpenAction => 'Öppna ljudet';

  @override
  String get savedSoundReuseUnavailable =>
      'Kan inte längre användas i nya videor';

  @override
  String get savedSoundClearHashtagFilter => 'Rensa hashtaggfiltret';

  @override
  String get soundAllowRemix => 'Låt andra remixa det här ljudet';

  @override
  String get soundReuseUnavailable =>
      'Det här ljudet går inte att remixa just nu.';

  @override
  String get soundPublicCredit => 'Offentlig ljudkreditering';

  @override
  String get soundCreditRequired =>
      'Lägg till offentlig ljudkreditering innan du postar.';

  @override
  String get soundSharedAs => 'Delat som';

  @override
  String get soundOwnWork => 'Jag gjorde det här ljudet';

  @override
  String soundCreatorBy(String creator) {
    return 'Av $creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return 'Delat av $publisher';
  }

  @override
  String get soundRemixingAllowed => 'Remixning tillåten';

  @override
  String get soundCreditOnly => 'Endast kreditering';

  @override
  String get soundCreditTitleLabel => 'Ljudets titel';

  @override
  String get soundCreditCreatorLabel => 'Skapare';

  @override
  String get soundCreditSourceUrlLabel => 'Käll-URL';

  @override
  String get soundCreditPublicHashtagsLabel => 'Offentliga hashtaggar';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel => 'Avbryt taggval';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel =>
      'Använd valda taggar';

  @override
  String get userPickerCancelSemanticLabel => 'Avbryt användarval';

  @override
  String get userPickerConfirmSemanticLabel => 'Bekräfta valda användare';

  @override
  String get userPickerClearSelectionSemanticLabel => 'Rensa användarval';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'Avbryt val av innehållsvarningar';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      'Använd valda innehållsvarningar';

  @override
  String get videoEditorCloseEditorSemanticLabel => 'Stäng videoredigeraren';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel =>
      'Fortsätt till inläggsinformation';

  @override
  String get videoEditorWatermarkLabel => 'Vattenmärke';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return 'Ignorera ändringar i $tool';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return 'Tillämpa ändringar i $tool';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => 'Ta bort ljud';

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
  String get verifyTitle => 'Verifierade konton';

  @override
  String get verifySignedOutMessage => 'Logga in för att länka dina konton.';

  @override
  String get verifyIntro =>
      'Länka konton du redan har, så syns det att det verkligen är du.';

  @override
  String get verifyLoadFailed => 'Kunde inte ladda dina länkar.';

  @override
  String get verifyRetry => 'Försök igen';

  @override
  String get verifyLinkedSectionTitle => 'Länkade';

  @override
  String get verifyVerifierUnreachable =>
      'Verifieraren gick inte att nå, så allt visas som okontrollerat.';

  @override
  String get verifyAddSectionTitle => 'Lägg till ett konto';

  @override
  String get verifyAllPlatformsLinked => 'Du har länkat allt vi stöder.';

  @override
  String get verifyStatusVerified => 'Verifierat';

  @override
  String get verifyStatusUnverified => 'Inte verifierat';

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
      'Få en bekräftelsebock på din profil som visar dina länkade konton. Länka konton genom att logga in på dem.';

  @override
  String get verifyConfirmationIncludedTitle => 'Det här ingår';

  @override
  String get verifyConfirmationIncludedCheckmark =>
      'Bekräftelsebock på din profil';

  @override
  String get verifyConfirmationIncludedSignIn =>
      'Länka konton genom att logga in';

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
  String get verifyGetConfirmation => 'Skaffa Divine Confirmation';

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
    return 'Ta bort länken till $platform-kontot $identity';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return 'Ta bort länken till $platform?';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identity visas inte längre på din profil. Du kan länka kontot igen senare, men då behöver du logga in på nytt eller posta ett nytt bevis.';
  }

  @override
  String get verifyUnlinkConfirmCta => 'Ta bort länken';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return 'Länka ditt $platform-konto';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => 'Ett tryck';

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
    return 'Logga in på $platform så sköter vi resten. Inget publiceras.';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return 'Fortsätt med $platform';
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
  String get verifyConnectProofTitle => 'Eller posta ett bevis';

  @override
  String get verifyConnectProofExplainer =>
      'Posta din npub på ditt konto och klistra sedan in länken till inlägget.';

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
  String get verifyNpubLabel => 'Din npub';

  @override
  String get verifyCopyNpubSemanticLabel => 'Kopiera din npub';

  @override
  String get verifyNpubCopied => 'npub kopierad';

  @override
  String get verifyIdentityLabel => 'Kontonamn';

  @override
  String get verifyProofLabel => 'Länk till ditt inlägg';

  @override
  String get verifyConnectProofCta => 'Kolla och länka';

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
      'Nådde inte verifieraren. Försök igen om en stund.';

  @override
  String get verifyErrorOauthFailed => 'Det gick inte igenom. Testa igen.';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => 'Fyll i ditt handle först.';

  @override
  String get verifyErrorPublishFailed =>
      'Verifierat, men ingen relä tog emot uppdateringen. Försök igen.';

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
      'Inloggning med ett tryck är inte uppsatt för den här än. Använd beviset nedan.';

  @override
  String get verifyConnectProofExplainerGithub =>
      'Skapa en publik gist med din npub i första filen och klistra in gist-länken.';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'Posta din npub i en Discord-kanal som vår bot kan läsa och klistra in meddelandelänken. En serverinbjudan bevisar ingenting.';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'Tweeta din npub från det kontot och klistra in länken till tweeten.';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'Posta din npub från det kontot och klistra in länken. Kontonamnet behöver instansen — mastodon.social/@example, inte bara example.';

  @override
  String get verifyConnectProofExplainerTelegram =>
      'Det är kanalen som länkas, inte ditt Telegram-konto. Den behöver först en publik länk (Telegram gör nya kanaler privata). Posta din npub där och klistra in meddelandelänken.';

  @override
  String get verifyConnectProofExplainerBluesky =>
      'Loggade du in ovanför? Då behövs inget mer. Annars postar du din npub och klistrar in länken till inlägget.';

  @override
  String get verifyConnectProofExplainerTiktok =>
      'Skriv din npub i en videotext och klistra in länken till videon.';

  @override
  String get verifyConnectProofExplainerYoutube =>
      'Skriv din npub i en videobeskrivning och klistra in länken till videon.';

  @override
  String verifyLinkedConfirmation(String platform) {
    return '$platform är länkat.';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'Det där är en privat kanal eller en inbjudan. Ge kanalen en publik länk och klistra sedan in meddelandelänken.';

  @override
  String get verifyErrorRemoveFailed =>
      'Kunde inte ta bort länken. Försök igen.';

  @override
  String get verifyErrorLinksUnreadable =>
      'Vi kunde inte läsa dina nuvarande länkar, så inget ändrades. Kolla anslutningen och försök igen.';

  @override
  String get verifyChannelLabel => 'Kanalnamn';

  @override
  String get verifyHowItWorksTitle => 'Hur funkar det?';

  @override
  String get verifyHowItWorksIntro =>
      'Tänk på det som ett handslag mellan två konton:';

  @override
  String get verifyHowItWorksYourSide =>
      'Din Divine-profil säger: ”Jag är @example på Twitter.”';

  @override
  String get verifyHowItWorksOtherSide =>
      'Ditt Twitter-konto bekräftar: ”Ja, den Divine-profilen är min.”';

  @override
  String get verifyHowItWorksBothSides =>
      'Vi kollar båda sidorna. Stämmer de är du verifierad. Ingen kan fejka det – namn och bild går att kopiera, att posta från ditt riktiga konto gör det inte.';

  @override
  String get verifyHowItWorksOwnership =>
      'Länkarna ligger på din egen Nostr-identitet, så du kan ta bort dem härifrån när du vill.';

  @override
  String get generalSettingsSectionIdentity => 'Identitet';

  @override
  String get libraryFilterAll => 'Alla';

  @override
  String get libraryFilterArchive => 'Arkiv';

  @override
  String get libraryFilterDeleted => 'Borttagna';

  @override
  String get libraryCategoryNewChipLabel => 'Ny';

  @override
  String get libraryCategoryCreateSemanticLabel => 'Skapa en kategori';

  @override
  String get libraryCategoryCreateTitle => 'Ny kategori';

  @override
  String get libraryCategoryCreateAction => 'Skapa';

  @override
  String get libraryCategoryRenameTitle => 'Byt namn på kategorin';

  @override
  String get libraryCategoryRenameAction => 'Byt namn';

  @override
  String get libraryCategoryDeleteAction => 'Ta bort kategorin';

  @override
  String get libraryCategoryNameLabel => 'Kategorins namn';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return 'Ta bort ”$name”?';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'Dina klipp blir kvar. De flyttas bara tillbaka till Alla.';

  @override
  String get libraryCategoryManageSemanticLabel =>
      'Byt namn på eller ta bort den här kategorin';

  @override
  String get libraryCategoryMoveTitle => 'Flytta till';

  @override
  String get libraryCategoryMoveNone => 'Ingen kategori';

  @override
  String get libraryCategoryMoveNewCategory => 'Ny kategori';

  @override
  String get libraryArchiveAction => 'Arkivera';

  @override
  String get libraryUnarchiveAction => 'Avarkivera';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Behåll i de här kategorierna?',
      one: 'Behåll i den här kategorin?',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return 'Behåll i $name';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed => 'Behåll i kategorierna';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return 'Ta bort från $name';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed =>
      'Ta bort från kategorierna';

  @override
  String get libraryMoveSelectedClipsTooltip => 'Flytta valda klipp';

  @override
  String get libraryCategoryEmptyTitle => 'Inget här än';

  @override
  String get libraryCategoryEmptySubtitle =>
      'Välj några klipp och flytta dem till den här kategorin.';

  @override
  String get libraryArchiveEmptyTitle => 'Inget arkiverat';

  @override
  String get libraryArchiveEmptySubtitle =>
      'Arkiverade klipp väntar här, utanför ditt vanliga bibliotek.';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klipp flyttade till $name',
      one: '1 klipp flyttat till $name',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klipp borta från sin kategori',
      one: '1 klipp borta från sin kategori',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klipp arkiverade',
      one: '1 klipp arkiverat',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klipp tillbaka i biblioteket',
      one: '1 klipp tillbaka i biblioteket',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'Byt e-post';

  @override
  String get accountSettingsChangeEmailSubtitle =>
      'Flytta kontot till en annan adress';

  @override
  String get accountSettingsChangePassword => 'Byt lösenord';

  @override
  String get accountSettingsChangePasswordSubtitle =>
      'Välj ett nytt lösenord för inloggning';

  @override
  String get accountCredentialsNeedsSignIn =>
      'Din session tog slut. Logga in igen för att göra ändringen.';

  @override
  String get accountCredentialsPasswordNotSet =>
      'Du loggade in med Google eller Apple, så du har inget lösenord än. Vi kan mejla dig en länk så att du kan skapa ett.';

  @override
  String get accountCredentialsPasswordSetupSend => 'Mejla mig en länk';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'Kolla din mejl efter en länk för att skapa ditt lösenord.';

  @override
  String get accountCredentialsRateLimited =>
      'För många försök. Vänta några minuter.';

  @override
  String get accountCredentialsNetwork =>
      'Vi nådde inte Divine. Kolla din uppkoppling och försök igen.';

  @override
  String get accountCredentialsUnknown => 'Det gick inte. Försök igen.';

  @override
  String get changePasswordSubtitle =>
      'Skriv ditt nuvarande lösenord och välj sedan ett nytt.';

  @override
  String get changePasswordCurrentLabel => 'Nuvarande lösenord';

  @override
  String get changePasswordWrongCurrent =>
      'Det är inte ditt nuvarande lösenord.';

  @override
  String get changePasswordSuccess => 'Lösenordet är ändrat.';

  @override
  String get changeEmailSubtitle =>
      'Vi skickar en länk till din nya adress. Om du redan har en e-postadress på kontot skickar vi en länk dit också.';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'På ditt konto: $email';
  }

  @override
  String get changeEmailNewLabel => 'Ny e-post';

  @override
  String get changeEmailPasswordLabel => 'Ditt lösenord';

  @override
  String get changeEmailSameAsCurrent => 'Det är redan din e-postadress.';

  @override
  String get changeEmailWrongPassword => 'Det är inte ditt lösenord.';

  @override
  String get changeEmailSubmit => 'Begär bekräftelse';

  @override
  String get changeEmailSentTitle => 'Kolla din e-post';

  @override
  String changeEmailSentMessage(String email) {
    return 'Öppna länken som kom till $email. Om du redan har en e-postadress på kontot, öppna länken där också.';
  }

  @override
  String get changeEmailSentExpiry =>
      'Varje länk upphör att gälla efter 24 timmar.';

  @override
  String get changeEmailSentDone => 'Okej';

  @override
  String searchUserVideoCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount videor',
      one: '$formattedCount video',
    );
    return '$_temp0';
  }

  @override
  String get socialProofMutual => 'Ömsesidigt';

  @override
  String get socialProofFollowsYou => 'Följer dig';

  @override
  String get socialProofYouFollow => 'Du följer';

  @override
  String socialProofFollowerCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount följare',
      one: '$formattedCount följare',
    );
    return '$_temp0';
  }

  @override
  String get feedOutageMessage =>
      'Videor laddas inte just nu.\nDet är vårt fel, inte ditt – vi jobbar på det.';

  @override
  String get feedOfflineMessage =>
      'Du är offline.\nKolla din anslutning och försök igen.';

  @override
  String get dbFailureTitle => 'kunde inte låsa upp din lokala databas';

  @override
  String get dbFailureAdviceResettable =>
      'En omstart löser inte det här. Att återställa den lokala databasen nedan ger Divine en ren start — ditt konto finns kvar.';

  @override
  String get dbFailureAdviceRestart =>
      'Starta om Divine när du har låst upp din enhet. Om det fortsätter, uppdatera appen eller kontakta supporten.';

  @override
  String get dbFailureAdviceHotJournal =>
      'Försök att starta om Divine en gång. Om det fortsätter, uppdatera appen eller kontakta supporten. Dina lokala data finns fortfarande kvar.';

  @override
  String dbFailureDiagnostic(String code) {
    return 'Diagnostik: $code';
  }

  @override
  String get dbFailureCloseApp => 'stäng Divine';

  @override
  String get dbFailureResetAction => 'återställ lokal databas';

  @override
  String get dbFailureConfirmTitle => 'återställa din lokala databas?';

  @override
  String get dbFailureConfirmBody =>
      'Ditt konto finns kvar. Utkast och klipp som sparats på den här enheten raderas — meddelanden och flöden hämtas tillbaka från nätverket.';

  @override
  String get dbFailureResetConfirm => 'återställ lokal databas nu';

  @override
  String get dbFailureCancel => 'avbryt';

  @override
  String get dbFailureResetFailed =>
      'Det fungerade inte. Stäng Divine och försök igen.';

  @override
  String get dbFailureResetDoneTitle => 'lokal databas återställd';

  @override
  String get dbFailureResetDoneBody =>
      'Stäng Divine och öppna det igen — nästa start skapar en ny lokal databas.';

  @override
  String get authSignInOptionsInfo => 'Om inloggningsalternativ';

  @override
  String get authShowPassword => 'Visa lösenord';

  @override
  String get authHidePassword => 'Dölj lösenord';

  @override
  String get followUserSemanticLabel => 'Följ användare';

  @override
  String get unfollowUserSemanticLabel => 'Sluta följa användare';

  @override
  String get commentsLoadingSemanticLabel => 'Läser in kommentarer';

  @override
  String get analyticsWindowAll => 'Alla';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'Följ användare $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'Sluta följa användare $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price / månad';
  }

  @override
  String supporterTierAnnualLabel(String title, String price) {
    return '$title — $price / år';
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
  String get updateGentleTitle => 'En ny uppdatering';

  @override
  String updateGentleBody(String version) {
    return 'Version $version är här';
  }

  @override
  String get updateModerateTitle =>
      'Det finns en uppdatering sedan du kollade senast';

  @override
  String get updateUrgentTitle => 'Du saknar viktiga korrigeringar';

  @override
  String get requiredUpdateTitle => 'Dags att uppdatera Divine';

  @override
  String get requiredUpdateBody =>
      'Den här versionen har ett problem som gör att vi inte kan låta den vara igång. Uppdatera för att fortsätta. Dina utkast och klipp finns kvar på den här enheten.';

  @override
  String get requiredUpdateUnavailableTitle =>
      'Den här versionen går inte att använda längre';

  @override
  String get requiredUpdateUnavailableBody =>
      'Den har ett problem som gör att vi inte kan låta den vara igång, och vi hittar ingen uppdatering för den här enheten än. Försök igen senare eller kontakta supporten. Ta inte bort appen, då förlorar du dina utkast och klipp.';

  @override
  String get updateNotNow => 'Inte nu';

  @override
  String get updateAction => 'Uppdatera';

  @override
  String get announcementViewContest => 'Visa tävlingen';

  @override
  String get featuredFeedUnavailable =>
      'Det här utvalda flödet är inte längre tillgängligt.';

  @override
  String updateNewIn(String version) {
    return 'Nytt i $version:';
  }

  @override
  String get settingsUpdateAvailable => 'Uppdatering tillgänglig';

  @override
  String get soundUploadChooseFile => 'Välj en ljudfil';

  @override
  String get soundUploadSupportedFormats => 'AAC, M4A, MP3, WAV eller FLAC';

  @override
  String get soundUploadChangeFile => 'Byt';

  @override
  String get soundUploadReuseNotice =>
      'Vem som helst på Divine kan använda det här ljudet i sina videor. Du krediteras varje gång.';

  @override
  String get soundUploadShareAction => 'Dela ljud';

  @override
  String get soundUploadShared => 'Ditt ljud är live och sparat i Ljud.';

  @override
  String get soundUploadFailed => 'Kunde inte dela det ljudet. Försök igen.';

  @override
  String get soundUploadSignInFirst => 'Logga in för att dela ett ljud.';

  @override
  String get soundUploadAccountRestricted =>
      'Ditt konto är begränsat, så det här ljudet kunde inte delas.';

  @override
  String get savedSoundDeleteConfirmTitle => 'Ta bort det här ljudet?';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'Det är ditt, så det försvinner från Divines ljudlistor och krediteringar för alla. Själva ljudfilen finns kvar på sin länk tills vidare, och videor som redan använder det behåller sitt ljud.';

  @override
  String get savedSoundDeleteForEveryone => 'Ta bort för alla';

  @override
  String get savedSoundRemoveLocallyOnly => 'Ta bara bort det från Ljud';

  @override
  String get savedSoundDeleted => 'Ljudet är borttaget';

  @override
  String get savedSoundDeleteFailed =>
      'Kunde inte ta bort det ljudet. Försök igen.';

  @override
  String get savedSoundDeleteFailedNotOwner =>
      'Du kan bara ta bort ljud som du själv har delat.';

  @override
  String get audioPickerTypeGroup => 'Ljud';

  @override
  String get soundUploadRetrySaveAction => 'Försök spara i Ljud igen';

  @override
  String get crosspostingBenefitTitle => 'Ta med dina loopar överallt';

  @override
  String get crosspostingBenefitBody =>
      'Publicera en gång på Divine, dela direkt till Instagram. Dina människor är redan där — gå och möt dem. Varje loop du skickar bär med sig en liten länk hem, så nästa kreatör också hittar oss.';

  @override
  String crosspostingBenefitConnect(String platform) {
    return 'Anslut $platform';
  }

  @override
  String get crosspostingAutoTitle => 'Ställ in en gång';

  @override
  String crosspostingAutoBody(String platform) {
    return 'Varje ny loop du publicerar går till $platform åt dig — utan extra tryck. Gäller bara loopar du publicerar efter att du slår på det här.';
  }

  @override
  String get crosspostingAutoEnable => 'Slå på automatiskt';

  @override
  String get settingsAccountTitle => 'Konto';

  @override
  String get settingsWhatYouSeeTitle => 'Det du ser';

  @override
  String get settingsCreateShareTitle => 'Skapa och dela';

  @override
  String get settingsPrivacySafetyTitle => 'Integritet och säkerhet';

  @override
  String get settingsAppPreferencesTitle => 'Appinställningar';

  @override
  String get settingsConnectionsTitle => 'Anslutningar';

  @override
  String get settingsHelpAboutTitle => 'Hjälp och om Divine';

  @override
  String get settingsCreatorToolsSection => 'Verktyg för kreatörer';

  @override
  String get settingsNostrNetworkSection => 'Nostr-nätverk';

  @override
  String get settingsAboutDivineSection => 'Om Divine';

  @override
  String get settingsAdvancedSection => 'Avancerat';

  @override
  String get settingsAccountSubtitle =>
      'Inloggning, identitet, nycklar och kontodata';

  @override
  String get settingsWhatYouSeeSubtitle =>
      'Språk, undertexter, videolayout och filter';

  @override
  String get settingsCreateShareSubtitle =>
      'Inspelning, publicering och verktyg för kreatörer';

  @override
  String get settingsPrivacySafetySubtitle =>
      'Användningsdata, moderering och blockerade konton';

  @override
  String get settingsAppPreferencesSubtitle =>
      'Utseende, språk, lagring och avancerade alternativ';

  @override
  String get settingsConnectionsSubtitle =>
      'Appar, reläer, medieservrar och behörigheter';

  @override
  String get settingsHelpAboutSubtitle =>
      'Support, juridisk information och appdetaljer';

  @override
  String get settingsDiscordTitle => 'Gå med i vår Discord-server';

  @override
  String get settingsDiscordSubtitle =>
      'Prata med Divine-teamet och communityn';

  @override
  String get settingsDiscordOpenError => 'Det gick inte att öppna Discord';

  @override
  String listLoopsCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted loopar',
      one: '$formatted loop',
    );
    return '$_temp0';
  }

  @override
  String peopleListsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personer',
      one: '$count person',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count medlemmar',
      one: '$count medlem',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'Visa alla';

  @override
  String get peopleListsLoadFailed => 'Kunde inte läsa in den här listan.';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'Lägg till personer i en lista så hamnar deras senaste videor i ett flöde som alla kan titta på.';

  @override
  String get peopleListsPublicNotice =>
      'Den här listan är offentlig. Alla kan se dess namn, beskrivning och personerna i den.';

  @override
  String get peopleListsPeopleLabel => 'Personer';

  @override
  String get peopleListsPeopleNone => 'Inga personer tillagda';

  @override
  String get peopleListsSessionChanged =>
      'Ditt konto eller din åtkomst till listan har ändrats. Öppna sidan igen för att fortsätta.';

  @override
  String get listMemberNamesSeparator => ', ';

  @override
  String listCardSemanticLabel(String name, String visibility, String count) {
    String _temp0 = intl.Intl.selectLogic(
      visibility,
      {
        'private': '$name, Privat, $count',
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
          'Återanslut dessa konton i korspostningsinställningarna för att fortsätta publicera: $platforms.',
      one:
          'Återanslut $platforms i korspostningsinställningarna för att fortsätta publicera.',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => 'Maskinöversatt';

  @override
  String get ideasNeedIdeas => 'Behöver du idéer?';

  @override
  String get ideasHide => 'Dölj idéer';

  @override
  String get ideasFromVideo => 'Från min video';

  @override
  String get ideasSurprise => 'Överraska mig';

  @override
  String get ideasPrepare => 'Förbered förslag på enheten';

  @override
  String get ideasUnavailable =>
      'Videoidéer är inte tillgängliga just nu. Prova Överraska mig.';

  @override
  String get ideasSourceVideo => 'Baserat på din video';

  @override
  String get ideasSourceTranscript => 'Baserat på din transkription';

  @override
  String get ideasSourcePremade => 'Lite inspiration';

  @override
  String get ideasUseBoth => 'Använd båda';

  @override
  String get ideasMore => 'Fler idéer';

  @override
  String get ideasGenerateTranscript => 'Skapa transkription';

  @override
  String get ideasEditTranscript => 'Redigera transkription';

  @override
  String get ideasTranscript => 'Transkription för idéer';

  @override
  String get ideasTranscriptionNotice =>
      'Transkriptionen använder Divines tjänst, med enheten som reserv. Textförslag stannar på din telefon. Detta lägger inte till undertexter i ditt inlägg.';

  @override
  String get ideasApplied => 'Idé tillagd. Gör den till din.';

  @override
  String get ideasUndo => 'Ångra';

  @override
  String get ideasTitleOne => 'Ett litet ögonblick';

  @override
  String get ideasDescriptionOne => 'Kände för att dela det här.';

  @override
  String get ideasTitleTwo => 'Nu kör vi';

  @override
  String get ideasDescriptionTwo => 'En liten bit av min dag.';

  @override
  String get ideasTitleThree => 'För loopen';

  @override
  String get ideasDescriptionThree => 'Ett ögonblick att spara.';

  @override
  String get ideasTitleFour => 'Jag gjorde det här';

  @override
  String get ideasDescriptionFour => 'En liten grej från mig.';

  @override
  String get ideasTitleFive => 'Ingen stor förklaring';

  @override
  String get ideasDescriptionFive => 'Ville bara dela.';

  @override
  String get ideasTitleSix => 'Lite av idag';

  @override
  String get ideasDescriptionSix => 'Lämnar det här.';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rum, $displayCount olästa meddelanden',
      one: 'Rum, $displayCount oläst meddelande',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Olästa: $displayCount',
      one: 'Oläst: $displayCount',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount olästa meddelanden',
      one: '$displayCount oläst meddelande',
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
      other: '$displayCount personer',
      one: '$displayCount person',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount meddelanden',
      one: '$displayCount meddelande',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => 'Senaste 24 timmarna';

  @override
  String get messagesRoomLoading => 'Kollar aktiviteten…';

  @override
  String get messagesRoomLoadFailed => 'Det gick inte att läsa in aktiviteten.';

  @override
  String get messagesRoomEmpty => 'Inga meddelanden på sistone. Säg hej.';

  @override
  String get messagesDirect => 'Direkt';

  @override
  String get messagesRooms => 'Rum';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'Rum ($badge)';
  }

  @override
  String get messagesPublicTestRooms => 'Offentliga testrum';

  @override
  String get messagesPublicTestDisclosure =>
      'Dessa testrum är offentliga. Alla med åtkomst kan läsa dina meddelanden.';

  @override
  String get messagesNoRooms => 'Inga rum ännu';

  @override
  String get messagesRoomConnectionError =>
      'Det går inte att nå det här rummet. Kontrollera din anslutning och försök igen.';

  @override
  String get followedHashtagsTitle => 'Hashtaggar du följer';

  @override
  String get manageHashtags => 'Hantera hashtaggar';

  @override
  String get followedHashtagsEmpty =>
      'Följ en hashtagg på dess sida för att hitta den här.';

  @override
  String get soundRequestAction => 'Be om det här ljudet';

  @override
  String get soundRequestTitle => 'Någon vill använda ditt ljud';

  @override
  String get soundRequestDescription =>
      'Tillåt återanvändning av ljudet i den här videon så att alla kan remixa med det.';

  @override
  String get soundRequestEnable => 'Tillåt återanvändning av ljud';

  @override
  String get soundRequestSent => 'Ljud efterfrågat';

  @override
  String get soundReadyTitle => 'Ljudet du bad om är klart';

  @override
  String get soundReadyDescription =>
      'Använd det i din nästa video eller spara det i ditt ljudbibliotek.';

  @override
  String get soundReadyUse => 'Använd det här ljudet';

  @override
  String get soundReadySave => 'Spara i Mina ljud';

  @override
  String get soundRequestSaved => 'Sparat';

  @override
  String get inboxRequestsMarkAllReadShort => 'Markera alla som lästa';

  @override
  String get inboxRequestsDismissed => 'Undanlagda';

  @override
  String get inboxRequestsDismissedEmpty => 'Inget undanlagt';

  @override
  String get inboxRequestDismiss => 'Lägg åt sidan';

  @override
  String get inboxRequestRestore => 'Återställ';

  @override
  String get inboxThreadMarkRead => 'Markera som läst';

  @override
  String get inboxThreadMarkedRead => 'Markerat som läst';

  @override
  String get videoEditorLayoutLabel => 'Layout';

  @override
  String get videoEditorOpenLayoutSemanticLabel => 'Ordna klipp i delad skärm';

  @override
  String get videoEditorMakeSquareLabel => 'Kvadratisk';

  @override
  String get videoEditorMakeVerticalLabel => 'Stående';

  @override
  String get videoEditorMakeSquareSemanticLabel => 'Gör videon kvadratisk';

  @override
  String get videoEditorMakeVerticalSemanticLabel => 'Gör videon stående';

  @override
  String get videoEditorMadeSquareAnnouncement => 'Videon är nu kvadratisk';

  @override
  String get videoEditorMadeVerticalAnnouncement => 'Videon är nu stående';

  @override
  String get videoEditorLayoutTitle => 'Layout';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'Stäng layouten';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'Placera layouten';

  @override
  String get videoEditorLayoutPresetSideBySide => 'Sida vid sida';

  @override
  String get videoEditorLayoutPresetStacked => 'Staplade';

  @override
  String get videoEditorLayoutPresetThreeStacked => 'Tre rader';

  @override
  String get videoEditorLayoutPresetOneOverTwo => 'En över två';

  @override
  String get videoEditorLayoutPresetGrid => 'Rutnät med fyra';

  @override
  String get videoEditorLayoutPresetThreeColumns => 'Tre sida vid sida';

  @override
  String get videoEditorLayoutPresetTwoOverOne => 'Två över en';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => 'En bredvid två';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => 'Två bredvid en';

  @override
  String get videoEditorLayoutPresetOneOverThree => 'En över tre';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft =>
      'Bild i bild, uppe till vänster';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      'Bild i bild, uppe till höger';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      'Bild i bild, nere till vänster';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      'Bild i bild, nere till höger';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide => 'Snett sida vid sida';

  @override
  String get videoEditorLayoutPresetSlantedStacked => 'Snett staplade';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked => 'Tre sneda rader';

  @override
  String get videoEditorLayoutPresetFourColumns => 'Fyra sida vid sida';

  @override
  String get videoEditorLayoutPresetFourStacked => 'Fyra rader';

  @override
  String get videoEditorLayoutPresetThreeOverOne => 'Tre över en';

  @override
  String get videoEditorLayoutPresetOneBesideThree => 'En bredvid tre';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => 'Tre bredvid en';

  @override
  String get videoEditorLayoutPresetCircleTopLeft =>
      'Runt fönster, uppe till vänster';

  @override
  String get videoEditorLayoutPresetCircleTopRight =>
      'Runt fönster, uppe till höger';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft =>
      'Runt fönster, nere till vänster';

  @override
  String get videoEditorLayoutPresetCircleBottomRight =>
      'Runt fönster, nere till höger';

  @override
  String get videoEditorLayoutPresetTwoCircles => 'Två runda fönster';

  @override
  String get videoEditorLayoutPresetThreeCircles => 'Tre runda fönster';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'Ruta $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'Ruta $number, tom';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel => 'Byt ut klippet i rutan';

  @override
  String get videoEditorLayoutRemoveClipLabel => 'Ta bort klippet från rutan';

  @override
  String get videoEditorLayoutGapLabel => 'Mellanrum';

  @override
  String get videoEditorLayoutBorderColorLabel => 'Kantfärg';

  @override
  String get videoEditorLayoutApplying => 'Ordnar din layout …';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'Steg $step av $count';
  }

  @override
  String get videoEditorLayoutFailed =>
      'Det gick inte att placera layouten. Försök igen.';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      'Alla klipp fick inte plats – alla rutor är fulla.';

  @override
  String userRowPosted(String time) {
    return 'Publicerat $time';
  }

  @override
  String get inboxActionLeaveGroup => 'Lämna gruppen';

  @override
  String get inboxGroupMemberNamesSeparator => ', ';

  @override
  String get inboxGroupMembers => 'Gruppmedlemmar';

  @override
  String get inboxRenameGroup => 'Byt namn på gruppen';

  @override
  String get inboxGroupNameLabel => 'Gruppnamn';

  @override
  String get inboxRenameGroupSave => 'Spara';

  @override
  String get inboxRenameGroupFailed =>
      'Det gick inte att byta namn på gruppen. Försök igen.';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'Du bytte namn på gruppen till ”$name”';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender bytte namn på gruppen till ”$name”';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'Gruppen heter nu ”$name”';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => 'Lämna gruppen?';

  @override
  String get inboxLeaveGroupConfirmBody =>
      'Den försvinner från din inkorg och nya meddelanden tar inte tillbaka den. Skriv i den igen för att gå med på nytt. De andra får inget besked.';

  @override
  String get inboxLeaveGroupConfirmConfirm => 'Lämna';

  @override
  String get inboxLeftGroup => 'Du lämnade gruppen';

  @override
  String get listPrivateConversionTooLarge =>
      'Den här listan är för stor för att göras privat. Ta bort några videor först. Dina ändringar finns kvar här och har inte sparats än.';

  @override
  String get listsDiscoveryLoadingLabel => 'Läser in listor';

  @override
  String get listsDiscoveryEmpty =>
      'Inga listor dök upp den här gången. Dra för att uppdatera.';

  @override
  String get listSearchPeopleUnavailable =>
      'Personlistor är inte tillgängliga just nu.';

  @override
  String get listSearchVideosUnavailable =>
      'Videolistor är inte tillgängliga just nu.';

  @override
  String get authAccountCleanupFailed =>
      'Det gick inte att rensa det förra kontots data. Försök igen.';

  @override
  String get peopleListsAddPeopleSearchHint => 'Sök personer';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return 'Ta bort $name från listan';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      'Kunde inte uppdatera listan. Försök igen.';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return 'Lägg till $name i listan';
  }

  @override
  String get listMakePublicLabel => 'Gör offentlig';

  @override
  String get listMakePublicSubtitle => 'Låt andra se den här listan';

  @override
  String get listVideoNotAdded =>
      'Din lista skapades, men den här videon lades inte till.';

  @override
  String get listPrivateCollaboratorsWarning =>
      'Om du gör den här listan privat tas även dess medskapare bort.';

  @override
  String get listVideoPendingSync =>
      'Din lista och video är sparade här. Videon väntar på synkronisering.';

  @override
  String get listRetrySync => 'Synkronisera nu';

  @override
  String get listRelayBlocked =>
      'Reläet avvisade ändringen. Dina ändringar finns sparade på den här enheten.';

  @override
  String get listConflictNotice =>
      'Den här listan har ändrats någon annanstans. Dina lokala ändringar är fortfarande sparade här.';

  @override
  String get listUseLatestVersion => 'Använd senaste synkroniserade listan';

  @override
  String get listDiscardDraftConfirmation =>
      'Det här tar bort dina lokala ändringar och ersätter dem med den senaste synkroniserade listan.';

  @override
  String get listDiscardLocalEdits => 'Kasta lokala ändringar';

  @override
  String get listPermissionsUnconfirmed =>
      'Det gick inte att bekräfta ändringen. Försök igen.';

  @override
  String get listRecoveryPending =>
      'Den här listan har ändringar som väntar på synkronisering.';

  @override
  String get listPermissionsRecoveryPending =>
      'Din ändring har godkänts. Tryck på Synkronisera nu för att slutföra sparandet. Redigering är pausad tills dess.';

  @override
  String get listRecoveryReadOnly =>
      'Vissa sparade ändringar i videolistor behöver återställas. Du kan visa videolistor, men redigeringen är pausad.';

  @override
  String get listAddToLists => 'Lägg till i listor';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'Ditt konto håller på att raderas, men vi kunde inte slutföra utloggningen. Försök igen.';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'Ditt Divine-konto har tagits bort, men du är fortfarande inloggad på den här enheten. Försök igen.';

  @override
  String get videoEditorLoopRepairSmoothed => 'Loopen är mjukare';

  @override
  String get videoEditorLoopRepairProgress => 'Justerar din loop…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'Loopen är mjukare. Tog bort $seconds s.';
  }

  @override
  String get notificationFromDivine => 'Från Divine';

  @override
  String get announcementUnavailable =>
      'Det här meddelandet är inte längre tillgängligt.';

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
  String get creatorHighlightLabel => 'Din höjdpunkt för dagen';

  @override
  String creatorHighlightCreatedToday(int count) {
    return 'Videor du har skapat i dag: $count.';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return 'Kreativa dagar den här veckan: $count. Fortsätt så.';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Totalt antal visningar hittills för videorna du publicerade den här veckan: $countString.';
  }

  @override
  String get creatorHighlightTopVideo =>
      'Den mest sedda av dina videor från den här veckan';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Visningar hittills: $countString och det fortsätter.';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Gilla-markeringar hittills på videorna du publicerade den här veckan: $countString.';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Kommentarer hittills på videorna du publicerade den här veckan: $countString.';
  }

  @override
  String get creatorHighlightAnalytics => 'Se din statistik';

  @override
  String get creatorHighlightInvite => 'Ta med dina vänner';

  @override
  String get inviteFriendsTitle => 'Ta med dina vänner';

  @override
  String get inviteFriendsMessageLabel => 'Ditt meddelande';

  @override
  String get inviteFriendsDefaultMessage =>
      'Minns du Vine? Det är tillbaka och de har förbjudit AI!';

  @override
  String inviteFriendsLinkNote(String url) {
    return 'Din länk läggs till i slutet: $url';
  }

  @override
  String get inviteFriendsShare => 'Dela';

  @override
  String get inviteFriendsShareFailed =>
      'Det gick inte att öppna delning. Försök igen.';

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
      'Vi gör en video tillsammans! Öppna Divine, gå med i mitt rum och filma din del.';

  @override
  String get collabRoomJoinDmBody =>
      'Jag är med! Längtar efter att filma min del.';

  @override
  String get collabRoomDeclineDmBody => 'Kan inte den här gången. Ha kul!';

  @override
  String get collabRoomLeaveDmBody => 'Jag lämnade vårt videorum.';

  @override
  String get collabRoomStartedDmBody =>
      'Vi filmar! Öppna Divine och filma din del.';

  @override
  String get collabRoomPostedDmBody =>
      'Vår video är ute! Tack för att du var med.';

  @override
  String get collabRoomCancelledDmBody => 'Jag ställde in vårt videorum.';

  @override
  String get collabRoomUpdatedDmBody =>
      'Något har ändrats i vårt videorum. Öppna Divine och kolla.';

  @override
  String get collabRoomCameraMode => 'Tillsammans';

  @override
  String get collabRoomTitle => 'Gör det tillsammans';

  @override
  String get collabRoomMissing => 'Det här rummet finns inte längre.';

  @override
  String get collabRoomYou => 'Du';

  @override
  String get collabRoomHost => 'Värd';

  @override
  String get collabRoomStatusInvited => 'Inbjuden';

  @override
  String get collabRoomStatusJoined => 'Med';

  @override
  String get collabRoomStatusPartIn => 'Del klar';

  @override
  String get collabRoomStatusDeclined => 'Kan inte';

  @override
  String get collabRoomStatusLeft => 'Lämnade';

  @override
  String get collabRoomStatusRemoved => 'Inte med den här gången';

  @override
  String get collabRoomPickLayout => 'Välj en layout';

  @override
  String get collabRoomStartButton => 'Börja filma';

  @override
  String get collabRoomStartHint =>
      'Börja när någon har gått med. Den som inte gått med då står över den här gången.';

  @override
  String get collabRoomWaitingForHost =>
      'Väntar på att värden ska börja filma.';

  @override
  String get collabRoomJoinButton => 'Gå med';

  @override
  String get collabRoomLeaveButton => 'Lämna rummet';

  @override
  String get collabRoomFilmPartButton => 'Filma min del';

  @override
  String get collabRoomRefilmPartButton => 'Filma igen';

  @override
  String get collabRoomFilmHint =>
      'Alla filmar sin egen del. Den beskärs till formen på din ruta.';

  @override
  String get collabRoomComposeButton => 'Sätt ihop';

  @override
  String get collabRoomComposeWaiting => 'Väntar på allas delar.';

  @override
  String get collabRoomSoundHint =>
      'Tryck på en del för att använda dess ljud.';

  @override
  String get collabRoomSoundSemanticLabel => 'Använd ljudet från den här delen';

  @override
  String get collabRoomRemoveMember => 'Ta bort';

  @override
  String get collabRoomCancelButton => 'Ställ in';

  @override
  String get collabRoomCancelConfirmTitle => 'Ställa in den här videon?';

  @override
  String get collabRoomCancelConfirmBody => 'Rummet stängs för alla.';

  @override
  String get collabRoomPickNewLayout =>
      'Någon är borta. Välj en layout för de som är kvar.';

  @override
  String get collabRoomPickLayoutForAll =>
      'Någon har anslutit. Välj en layout för alla.';

  @override
  String get collabRoomComposing => 'Sätter ihop…';

  @override
  String get collabRoomComposeFailed =>
      'Det gick inte att sätta ihop videon. Försök igen.';

  @override
  String get collabRoomPosted => 'Videon är ute. Snyggt jobbat, allihop!';

  @override
  String get collabRoomCancelled => 'Det här rummet ställdes in.';

  @override
  String get collabRoomActionFailed =>
      'Det gick inte igenom. Kolla din anslutning och försök igen.';

  @override
  String get collabRoomRemovedYou => 'Du är inte med den här gången.';

  @override
  String get collabRoomDeclinedYou => 'Du tackade nej till den här.';

  @override
  String get collabRoomPartSent => 'Din del är klar. Värden sätter ihop allt.';

  @override
  String get collabRoomPartTitle => 'Din del';

  @override
  String get collabRoomPartRendering => 'Gör i ordning din del…';

  @override
  String get collabRoomPartRenderFailed =>
      'Det gick inte att göra i ordning din del.';

  @override
  String get collabRoomPartSendButton => 'Skicka min del';

  @override
  String collabRoomPartUploading(String progress) {
    return 'Laddar upp din del… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'Uppladdad. Redo att skicka.';

  @override
  String get collabRoomInviteAgain => 'Bjud in igen';

  @override
  String get collabRoomLeaveConfirmTitle => 'Lämna rummet?';

  @override
  String get collabRoomLeaveConfirmBody => 'Bara värden kan bjuda in dig igen.';

  @override
  String get collabRoomPartSendFailed =>
      'Det gick inte att skicka din del. Försök igen.';

  @override
  String get collabRoomLobbyTitle => 'Gör en video tillsammans';

  @override
  String get collabRoomLobbyBody =>
      'Bjud in upp till 3 vänner. Alla filmar sin egen del, och allt blir en video med delad skärm.';

  @override
  String get collabRoomLobbyBodyShort =>
      'Upp till 3 vänner. En video med delad skärm.';

  @override
  String get collabRoomLobbyInvite => 'Bjud in vänner';

  @override
  String get collabRoomInvitePickerTitle => 'Vilka är med?';

  @override
  String get collabRoomTileHosting => 'Ditt rum';

  @override
  String get collabRoomTileGuest => 'En väns rum';

  @override
  String collabRoomTileOwner(String name) {
    return 'Rum: $name';
  }

  @override
  String get collabRoomTileInvited => 'Du är inbjuden';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'Delar filmas · $done av $total';
  }

  @override
  String get collabRoomPhaseLobby => 'Väntar på att folk ska gå med';

  @override
  String get collabRoomPhaseReady => 'Redo att filma';

  @override
  String get collabRoomPhaseWaitingForHost =>
      'Väntar på att värden ska börja filma';

  @override
  String get collabRoomCreateFailed =>
      'Det gick inte att skicka inbjudningarna. Försök igen.';

  @override
  String get collabRoomInviteCardTitle => 'Vi gör en video tillsammans';

  @override
  String get collabRoomInviteCardBody =>
      'Gå med i rummet, så filmar alla sin egen del.';

  @override
  String get collabRoomOpenButton => 'Öppna rummet';

  @override
  String get collabRoomCallMute => 'Stäng av mikrofonen';

  @override
  String get collabRoomCallUnmute => 'Slå på mikrofonen';

  @override
  String get collabRoomCallCameraOn => 'Slå på kameran';

  @override
  String get collabRoomCallCameraOff => 'Stäng av kameran';

  @override
  String get collabRoomCallConnecting => 'Ansluter samtalet…';

  @override
  String get collabRoomCallFailed =>
      'Det gick inte att starta samtalet. Kolla att Divine får använda mikrofonen.';

  @override
  String get collabRoomCallUnreachable =>
      'Det gick inte att nå de andra. Kolla din anslutning och försök igen.';

  @override
  String get collabRoomCallJoin => 'Gå med i samtalet';

  @override
  String get collabRoomCallCameraFailed => 'Det gick inte att slå på kameran.';

  @override
  String get collabRoomCallMuted => 'Avstängd mikrofon';

  @override
  String get collabRoomSwapSeatHint =>
      'Tryck på två platser i layouten för att byta dem.';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'Byt den här platsen';

  @override
  String get collabRoomArrangementSideBySide => 'Sida vid sida';

  @override
  String get collabRoomArrangementSeries => 'Efter varandra';

  @override
  String get collabRoomPartLengthLabel => 'Varje del';

  @override
  String get collabRoomSwapOrderHint =>
      'Tryck på två delar för att byta ordning på dem.';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'Alla filmar sin egen del, upp till $seconds s. Delarna spelas efter varandra.';
  }

  @override
  String get collabRoomSeriesReadyHint => 'Alla delar är klara. Sätt ihop dem!';

  @override
  String get badgeDiscoveryTitle => 'Märken för människor samman';

  @override
  String get badgeDiscoveryBody =>
      'Alla kan skapa och dela ut märken. Du väljer vilka som visas på din profil. Utforska ett märke för att lära känna gemenskapen och följa människorna där.';

  @override
  String get badgeDiscoveryMyBadges => 'Mina märken';

  @override
  String get badgeDiscoveryEmpty =>
      'Inga gemenskaper hittades än. Dra nedåt för att försöka igen.';

  @override
  String get badgeCommunityFollowHint =>
      'Lägger till gemenskapens videor i ditt Följer-flöde. Följ personer var för sig.';

  @override
  String get badgeOfficialLabel => 'Officiellt';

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
    return 'Läs mer på $website';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return 'Videor från $badgeName';
  }

  @override
  String get menuBarEdit => 'Redigera';

  @override
  String get menuBarUndo => 'Ångra';

  @override
  String get menuBarRedo => 'Gör om';

  @override
  String get menuBarCut => 'Klipp ut';

  @override
  String get menuBarCopy => 'Kopiera';

  @override
  String get menuBarPaste => 'Klistra in';

  @override
  String get menuBarSelectAll => 'Markera allt';

  @override
  String get menuBarView => 'Innehåll';

  @override
  String get menuBarVideo => 'Video';

  @override
  String get menuBarPreviousVideo => 'Föregående video';

  @override
  String get menuBarNextVideo => 'Nästa video';

  @override
  String get menuBarPlayPause => 'Spela upp/pausa';

  @override
  String get menuBarMute => 'Stäng av ljudet';

  @override
  String get menuBarUnmute => 'Slå på ljudet';

  @override
  String get menuBarWindow => 'Fönster';

  @override
  String get menuBarHelp => 'Hjälp';

  @override
  String get emailConfirmationTitle => 'Bekräfta din e-post';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return 'Vi har skickat en länk till $email. Tryck på den för att låsa upp meddelanden och se till att du alltid kan ta dig tillbaka in på ditt konto.';
  }

  @override
  String get emailConfirmationResendButton => 'Skicka mejlet igen';

  @override
  String emailConfirmationNotice(String email) {
    return 'Du är inne! Kolla $email för att bekräfta ditt konto.';
  }

  @override
  String get emailConfirmationResendSent =>
      'Bekräftelse begärd. Kolla din inkorg.';

  @override
  String get emailConfirmationResendFailed =>
      'Det gick inte att skicka. Försök igen om en stund.';

  @override
  String get emailConfirmationMessagesTitle =>
      'Bekräfta din e-post för att börja skicka meddelanden';

  @override
  String emailConfirmationMessagesBody(String email) {
    return 'Tryck på länken vi skickade till $email. Sen är meddelandena dina.';
  }

  @override
  String get emailConfirmationCheckInbox =>
      'Leta efter bekräftelselänken i din inkorg.';

  @override
  String get emailConfirmationDone =>
      'E-post bekräftad. Meddelanden är upplåsta.';

  @override
  String get emailConfirmationLinkConfirmed => 'E-post bekräftad.';

  @override
  String get emailConfirmationAddEmailTitle => 'Lägg till e-post';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      'Ditt konto har ingen e-post just nu. Lägg till en e-postadress så att du alltid kan ta dig tillbaka in.';

  @override
  String get emailConfirmationAddEmailButton => 'Lägg till e-post';

  @override
  String get emailConfirmationSendBlocked =>
      'Bekräfta din e-post för att skicka meddelanden.';

  @override
  String get emailConfirmationCapReached =>
      'Det är timgränsen för nya konton. Bekräfta din e-post för att ta bort den.';

  @override
  String get findPeopleTitle => 'Hitta personer';

  @override
  String get findPeopleDescription =>
      'Följ aktiva kreatörer och återställda Vine-arkiv.';

  @override
  String get findPeopleSuggested => 'Föreslaget för dig';

  @override
  String get findPeopleArchive => 'Återställt Vine-arkiv';

  @override
  String get findPeopleEmpty =>
      'Inga fler förslag just nu. Prova att söka efter någon.';

  @override
  String get findPeopleDismiss => 'Dölj förslaget';

  @override
  String get findPeopleLoadMore => 'Ladda fler';

  @override
  String get findPeopleContinueWatching => 'Fortsätt titta';

  @override
  String get settingsSearchHint => 'Sök i inställningar';

  @override
  String get settingsSearchNoResults =>
      'Inga inställningar hittades. Prova ett annat ord.';

  @override
  String get settingsSearchTextSizeKeywords =>
      'teckenstorlek typsnitt zooma förstora förminska större mindre bokstäver tillgänglighet';

  @override
  String get settingsSearchAppearanceKeywords =>
      'tema mörkt läge ljust läge färger';

  @override
  String get libraryBackupTitle => 'Säkerhetskopia av biblioteket';

  @override
  String get settingsStorageBackupDescription =>
      'Flytta dina klipp och utkast till en annan enhet. Deras innehållsuppgifter följer med.';

  @override
  String get settingsStorageBackupButton => 'Säkerhetskopiera eller återställ';

  @override
  String get libraryBackupIntro =>
      'Spara dina klipp och utkast i en fil och återställ den på en annan enhet. Innehållsuppgifterna stannar kvar hos dina klipp.';

  @override
  String get libraryBackupEncryptionNote =>
      'Filen är krypterad. Bara ditt konto kan öppna den.';

  @override
  String get libraryBackupBackUpButton => 'Säkerhetskopiera biblioteket';

  @override
  String get libraryBackupRestoreButton => 'Återställ från säkerhetskopia';

  @override
  String get libraryBackupPreparing => 'Förbereder ditt bibliotek…';

  @override
  String get libraryBackupWriting => 'Sparar säkerhetskopian…';

  @override
  String get libraryBackupReading => 'Öppnar säkerhetskopian…';

  @override
  String get libraryBackupRestoring => 'Återställer biblioteket…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done av $total';
  }

  @override
  String get libraryBackupKeepOpen => 'Håll Divine öppen tills det är klart.';

  @override
  String get libraryBackupSavedTitle => 'Säkerhetskopian sparades';

  @override
  String get libraryBackupRestoredTitle => 'Biblioteket återställdes';

  @override
  String get libraryBackupSizeLabel => 'Storlek';

  @override
  String get libraryBackupLeftOutTitle => 'Några klipp lämnas utanför';

  @override
  String get libraryBackupLeftOutIntro =>
      'En säkerhetskopia innehåller bara klipp med innehållsuppgifter och utkast där alla klipp har dem, så att allt den återställer fortfarande visar att det spelats in med Divine. De här kan inte komma med:';

  @override
  String get libraryBackupLeftOutLabel => 'Utelämnade klipp';

  @override
  String get libraryBackupBackUpRestButton => 'Säkerhetskopiera resten';

  @override
  String get libraryBackupNothingLeft =>
      'Inget kan komma med i en säkerhetskopia än.';

  @override
  String get libraryBackupLeftOutMissingFootage =>
      'Dess videofil finns inte längre på den här enheten.';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      'Dess innehållsuppgifter kunde inte läggas till just nu, kanske för att du är offline. Säkerhetskopiera igen senare för att ta med det.';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'Den här versionen av Divine kan inte lägga till innehållsuppgifter.';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'Stop motion-klipp består av foton, och de kan inte bära innehållsuppgifter.';

  @override
  String get libraryBackupLeftOutNoProof =>
      'Det saknar innehållsuppgifter, och Divine kan inte lägga till dem i efterhand.';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'Dess innehållsuppgifter bekräftar inte att det spelats in med Divine.';

  @override
  String get libraryBackupLeftOutDraftsLabel => 'Utelämnade utkast';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'Ett av dess klipp finns inte längre på den här enheten.';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'Innehållsuppgifter kunde inte läggas till i ett av dess klipp just nu, kanske för att du är offline. Säkerhetskopiera igen senare för att ta med det.';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'Ett av dess klipp saknar innehållsuppgifter, och Divine kan inte lägga till dem i efterhand.';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'Innehållsuppgifterna i ett av dess klipp bekräftar inte att det spelats in med Divine.';

  @override
  String get libraryBackupAlreadyHereLabel => 'Finns redan på den här enheten';

  @override
  String get libraryBackupUnreadableLabel =>
      'Hoppades över, gick inte att läsa';

  @override
  String get libraryBackupUnprovenLabel =>
      'Hoppades över, saknar giltiga innehållsuppgifter';

  @override
  String get libraryBackupDoneButton => 'Klar';

  @override
  String get libraryBackupUnavailable =>
      'Ditt konto är inte redo än. Försök igen om en stund.';

  @override
  String get libraryBackupNothingToBackUp =>
      'Det finns inget att säkerhetskopiera än.';

  @override
  String get libraryBackupSignerFailed =>
      'Det gick inte att nå ditt kontos nyckel. Kontrollera anslutningen och försök igen.';

  @override
  String get libraryBackupCheckUnavailable =>
      'Det gick inte att kontrollera innehållsuppgifterna. Anslut till internet och försök igen.';

  @override
  String get libraryBackupWrongAccount =>
      'Den här säkerhetskopian hör till ett annat konto. Logga in med det kontot för att återställa den.';

  @override
  String get libraryBackupNotABackup =>
      'Den här filen är ingen säkerhetskopia från Divine.';

  @override
  String get libraryBackupNewerVersion =>
      'Den här säkerhetskopian kommer från en nyare version av Divine. Uppdatera appen och försök igen.';

  @override
  String get libraryBackupDamaged =>
      'Den här säkerhetskopian är skadad. Inget återställdes.';

  @override
  String get libraryBackupStorageFailed =>
      'Det gick inte att läsa eller skriva filen. Kontrollera att det finns tillräckligt med utrymme och försök igen.';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'Inställningar för NSFW-innehåll hanteras på divine.video.';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'Den här videon är åldersbegränsad. Hantera inställningar för vuxeninnehåll på divine.video.';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' Divine har nolltolerans mot stötande innehåll och kränkande användare.';

  @override
  String get cameraTipsOpenLabel => '6-sekunderstips';

  @override
  String get cameraTipsSheetTitle => '6-sekunderstips';

  @override
  String get cameraTipsAttribution => 'Guider av @howtodivine';

  @override
  String get cameraTipsRecommendedSection => 'För det här verktyget';

  @override
  String get cameraTipsMoreSection => 'Fler 6-sekunderstips';

  @override
  String get cameraTipsAllSection => 'Se 6-sekundersguider';

  @override
  String get cameraTipsLoadErrorTitle => 'Kunde inte läsa in videoguider';

  @override
  String get cameraTipsLoadErrorRetry => 'Försök igen';

  @override
  String get cameraTipsEmptyMessage =>
      'Titta in snart igen för nya 6-sekundersguider från @howtodivine.';

  @override
  String get cameraTipsPlayVideoLabel => 'Spela upp guide';

  @override
  String get cameraTipsPauseVideoLabel => 'Pausa guide';

  @override
  String get cameraTipsClosePlayerLabel => 'Stäng guidespelaren';

  @override
  String get cameraTipsFullscreenLabel => 'Se guiden i helskärm';

  @override
  String get cameraTipsExitFullscreenLabel => 'Avsluta helskärm';

  @override
  String get cameraTipsLoadingLabel => 'Läser in guider';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return 'Musik: $work av $author';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'Upphovsperson';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$author på $source';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'Licens';

  @override
  String get cameraTipsCreditEdited => 'Redigerad för den här guiden';

  @override
  String get cameraTipsVideoUnavailable =>
      'Förhandsvisning är inte tillgänglig just nu';

  @override
  String get cameraTipsQuickTipCapture =>
      'Tryck eller håll in avtryckaren för klipp upp till 6 sekunder och finjustera i redigeraren.';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'Tryck på avtryckaren för att ta en bildruta i taget och bygga en loopande animation.';

  @override
  String get cameraTipsQuickTipTogether =>
      'Bjud in vänner för att filma en 6-sekundersloop i delad skärm tillsammans.';

  @override
  String get cameraTipsQuickTipClassic =>
      'Tryck och håll var som helst på den kvadratiska förhandsvisningen för direkta 6-sekundersloopar.';

  @override
  String get cameraTipsQuickTipUpload =>
      'Varje Divine-video filmas i appen för att hålla flödet mänskligt skapat.';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'Trimma klipp, lägg till ljud, rita eller lägg på klistermärken — ditt utkast är tryggt medan du utforskar.';

  @override
  String get cameraTipsQuickTipEditorText =>
      'Styla textlager och dra dem var som helst på bilden.';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      'Rita direkt på videon, markera ögonblick eller täck över områden du vill dölja.';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'Lägg till omnämnanden, uppmaningar eller svarsklistermärken så andra kan haka på din loop.';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      'Lägg på musik, egna ljud eller berättarröst och tajma dem med dina klipp.';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'Ordna klipp i delad skärm eller frigör klipp som flytande överlägg.';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'Kombinera visuella effekter, filter eller färgjusteringar för en egen stil på din loop.';

  @override
  String get videoRecorderShutterHintCapture =>
      'Tryck eller håll för att filma';

  @override
  String get videoRecorderShutterHintStopMotion =>
      'Tryck för att ta en bildruta';

  @override
  String get videoRecorderShutterHintClassic =>
      'Tryck och håll var som helst för att filma';

  @override
  String get walletTitle => 'Plånbok';

  @override
  String get walletSettingsSubtitle => 'Cashu-ecash och Zaps';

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
      'Plånboken är inte tillgänglig för det här kontot.';

  @override
  String get walletApprovalNeededTitle => 'Godkänn plånboksinställning';

  @override
  String get walletApprovalNeededBody =>
      'Din signerare behöver behörighet för att konfigurera din Cashu-plånbok.';

  @override
  String get walletApprovalNeededAction => 'Försök igen';

  @override
  String get walletPendingRecoveryNotice =>
      'Kontrollerar en tidigare betalning i bakgrunden. Uppdatera om ditt saldo verkar ofullständigt.';

  @override
  String get walletRefreshTooltip => 'Uppdatera plånbok';

  @override
  String get walletDepositAction => 'Sätt in';

  @override
  String get walletWithdrawAction => 'Ta ut';

  @override
  String get walletReceiveTokenAction => 'Ta emot token';

  @override
  String get walletSendTokenAction => 'Skicka token';

  @override
  String get walletDepositTitle => 'Sätt in via Lightning';

  @override
  String get walletAmountSatsLabel => 'Belopp (sats)';

  @override
  String get walletCreateInvoiceAction => 'Skapa faktura';

  @override
  String get walletInvoiceReadyTitle => 'Lightning-faktura';

  @override
  String get walletCopyInvoiceAction => 'Kopiera faktura';

  @override
  String get walletInvoiceCopied => 'Faktura kopierad till urklipp';

  @override
  String get walletCheckPaymentAction => 'Kontrollera betalning';

  @override
  String get walletDismissAction => 'Stäng';

  @override
  String get walletWithdrawTitle => 'Betala Lightning-faktura';

  @override
  String get walletInvoiceInputLabel => 'BOLT11-faktura';

  @override
  String get walletPayInvoiceAction => 'Betala faktura';

  @override
  String get walletReceiveTokenTitle => 'Lös in Cashu-token';

  @override
  String get walletTokenInputLabel => 'Cashu-token (cashuB...)';

  @override
  String get walletRedeemAction => 'Lös in';

  @override
  String get walletSendTokenTitle => 'Skapa Cashu-token';

  @override
  String get walletExportTokenAction => 'Skapa token';

  @override
  String get walletExportedTokenTitle => 'Cashu-token redo';

  @override
  String get walletCopyTokenAction => 'Kopiera token';

  @override
  String get walletTokenCopied => 'Token kopierad till urklipp';

  @override
  String get walletLightningAddressCopied => 'Lightning-adress kopierad';

  @override
  String get walletMintsSectionTitle => 'Mints';

  @override
  String get walletNoMintsConfigured => 'Inga mints konfigurerade än.';

  @override
  String get walletAddMintAction => 'Lägg till mint';

  @override
  String get walletAddMintTitle => 'Lägg till Cashu-mint';

  @override
  String get walletMintUrlLabel => 'Mint-URL';

  @override
  String get walletHistorySectionTitle => 'Senaste aktivitet';

  @override
  String get walletHistoryEmpty => 'Ingen plånboksaktivitet än.';

  @override
  String get walletHistoryReceived => 'Mottaget';

  @override
  String get walletHistorySent => 'Skickat';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lade till $count sats i din plånbok',
      one: 'Lade till $count sat i din plånbok',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'Fakturan är inte betald än. Betala fakturan och kontrollera igen.';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Löste in $count sats',
      one: 'Löste in $count sat',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Skapade en token på $count sats',
      one: 'Skapade en token på $count sat',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Betalade $count sats',
      one: 'Betalade $count sat',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending =>
      'Betalningen väntar på bekräftelse.';

  @override
  String get walletFeedbackWithdrawUncertain =>
      'Betalningsstatus är osäker — medlen kan fortfarande vara på väg. Uppdatera plånboken innan du försöker igen.';

  @override
  String get walletFeedbackMintAdded => 'Mint tillagd';

  @override
  String get walletPaymentInsufficientBalance =>
      'Du har inte tillräckligt med sats för beloppet och avgifterna.';

  @override
  String get zapRecipientWalletUnavailable =>
      'Den här personen kan inte ta emot Zaps.';

  @override
  String get walletGenericError => 'Plånboksåtgärden misslyckades';

  @override
  String get walletNotReadyError =>
      'Plånboken är inte redo än. Öppna Plånbok i Inställningar för att slutföra konfigurationen.';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return 'Zappa $recipient';
  }

  @override
  String get zapSheetTitleFallback => 'Skicka en Zap';

  @override
  String get zapCustomAmountLabel => 'Eget belopp (sats)';

  @override
  String get zapCommentLabel => 'Meddelande (kan bli offentligt)';

  @override
  String zapSendButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zappa $count sats',
      one: 'Zappa $count sat',
    );
    return '$_temp0';
  }

  @override
  String get zapInsufficientBalance =>
      'Otillräckligt saldo. Sätt in sats via Lightning för att fortsätta.';

  @override
  String get zapAddSatsAction => 'Lägg till sats via Lightning';

  @override
  String get zapSendingLabel => 'Skickar Zap...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zappade $count sats',
      one: 'Zappade $count sat',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap väntar på bekräftelse';

  @override
  String get zapUncertainTitle => 'Zap-status osäker';

  @override
  String get zapUncertainBody =>
      'Betalningen kan fortfarande vara på väg. Försök inte igen blint — uppdatera plånboken först.';

  @override
  String get zapFailedTitle => 'Zap misslyckades';

  @override
  String get zapDoneAction => 'Klar';

  @override
  String get zapRetryAction => 'Försök igen';

  @override
  String get zapCancelAction => 'Avbryt';

  @override
  String get walletPaymentSendingDisabled =>
      'Att skicka Zaps är inaktiverat för det här kontot.';

  @override
  String get walletPaymentInvalidInput =>
      'Kontrollera fakturan eller tokenet och försök igen.';

  @override
  String get walletDeleteAccountBlockedTitle =>
      'Flytta dina plånboksmedel först';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'Din plånbok innehåller fortfarande ecash-sats. Ta ut eller exportera ditt saldo innan du raderar det här kontot — raderade signeringsnycklar kan inte återställas.';

  @override
  String get walletDeleteAccountBlockedPending =>
      'En plånboksbetalning håller fortfarande på att slutföras i bakgrunden. Öppna plånboken och uppdatera tills den är klar innan du raderar det här kontot.';

  @override
  String get walletDeleteAccountBlockedExport =>
      'Du har ett exporterat Cashu-token som ännu inte har lösts in. Kontrollera dess status eller ta tillbaka det innan du raderar det här kontot.';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'Det finns en lokal plånboksfil på den här enheten, men dess krypteringsnyckel kunde inte läsas. Kontrollera din plånbok innan du raderar det här kontot.';

  @override
  String get walletOpenWalletAction => 'Öppna plånbok';

  @override
  String get walletCustodyDisclosure =>
      'Ecash-saldon hålls av din Cashu-mint, inte av Divine. Divine kan inte återställa medel om en mint stänger ner eller slutar lösa in tokens.';

  @override
  String get walletWithdrawOnlyNotice =>
      'Att skicka Zaps och nya insättningar är inaktiverade för det här kontot. Du kan fortfarande ta ut eller exportera ditt återstående saldo.';

  @override
  String get walletTakeBackTokenAction => 'Ta tillbaka';

  @override
  String get walletReviewPaymentAction => 'Granska betalning';

  @override
  String get walletReviewTokenAction => 'Granska token';

  @override
  String get walletPreviewAmountLabel => 'Belopp';

  @override
  String get walletWithdrawFeeReserveLabel => 'Max avgiftsreserv';

  @override
  String get walletPreviewMintLabel => 'Mint';

  @override
  String get walletEditInputAction => 'Redigera';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'Det här tokenet kommer från en okänd mint ($mintHost). Lös bara in tokens från mints du litar på.';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'Du har en aktiv Lightning-insättningsfaktura som ännu inte har löpt ut. Öppna plånboken och kontrollera betalningen innan du raderar det här kontot.';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Din plånbok innehåller fortfarande $count sats. Ta ut eller exportera ditt saldo innan du raderar det här kontot — raderade signeringsnycklar kan inte återställas.',
      one:
          'Din plånbok innehåller fortfarande $count sat. Ta ut eller exportera ditt saldo innan du raderar det här kontot — raderade signeringsnycklar kan inte återställas.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'Radera ändå';

  @override
  String get walletDeleteAccountForfeitTitle =>
      'Förlora plånboksmedel permanent?';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'Att radera det här kontot tar permanent bort dess signeringsnycklar. Eventuellt återstående ecash-saldo eller pågående betalning går förlorad för alltid och kan inte återställas av Divine.';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Att radera det här kontot tar permanent bort dess signeringsnycklar. Dina återstående $count sats går förlorade för alltid och kan inte återställas av Divine.',
      one:
          'Att radera det här kontot tar permanent bort dess signeringsnycklar. Din återstående $count sat går förlorad för alltid och kan inte återställas av Divine.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction =>
      'Radera och förlora medel';

  @override
  String get yearInReviewTitle => '2026 i loopar';

  @override
  String get yearInReviewUnavailable =>
      'Din årssammanfattning är inte tillgänglig.';

  @override
  String yearInReviewThrough(String date) {
    return 'Till och med $date';
  }

  @override
  String get yearInReviewIncludeStats => 'Visa min statistik';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mina $countString mest gillade videor',
      one: 'Min mest gillade video',
    );
    return '$_temp0';
  }

  @override
  String get yearInReviewTagline => 'Vi ses i nästa loop.';

  @override
  String get yearInReviewPreview => 'Skapa min årssammanfattning';

  @override
  String get yearInReviewSharePost => 'Dela inlägget';

  @override
  String get yearInReviewPublicPost =>
      'Alla kan titta på och dela det här inlägget.';

  @override
  String get yearInReviewPost => 'Publicera på Divine';

  @override
  String get yearInReviewCommunity => 'Divines år i loopar';

  @override
  String get yearInReviewPosts => 'Videor jag la upp';

  @override
  String yearInReviewApproximateValue(String count) {
    return '≈$count';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return 'Personer som tittat sedan $date';
  }

  @override
  String get yearInReviewClipsUnavailable =>
      'Några videor var inte tillgängliga och utelämnades ur sammanfattningen.';

  @override
  String get watchHistoryTitle => 'Visningshistorik';

  @override
  String get watchHistorySettingsSubtitle =>
      'Videor du har tittat på på den här enheten';

  @override
  String get watchHistoryEmptyTitle => 'Inget tittat på än';

  @override
  String get watchHistoryEmptyMessage =>
      'Videor du tittar på dyker upp här, så att du hittar dem igen.';

  @override
  String get watchHistoryClearLabel => 'Rensa visningshistorik';

  @override
  String get watchHistoryClearConfirmTitle => 'Rensa din visningshistorik?';

  @override
  String get watchHistoryClearConfirmMessage =>
      'Den tas bort från den här enheten och det går inte att ångra. Videor du redan har sett kan dyka upp i dina flöden igen.';

  @override
  String get watchHistoryClearConfirmButton => 'Rensa';

  @override
  String get watchHistoryClearFailed =>
      'Det gick inte att rensa din visningshistorik. Försök igen.';

  @override
  String get desktopRailActivity => 'Aktivitet';

  @override
  String get desktopRailLibrary => 'Bibliotek';

  @override
  String get desktopRailCreate => 'Skapa';

  @override
  String get desktopToggleAutoAdvance => 'Automatisk fortsättning';

  @override
  String get desktopToggleReactions => 'Reaktioner';

  @override
  String get desktopAboutMadeWith => 'Gjord med';

  @override
  String get desktopProvenanceVerified => 'Verifierad';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'Inspelad med Divines kamera och signerad på enheten.';

  @override
  String get desktopProvenanceHowWeVerify => 'Så verifierar vi';

  @override
  String get desktopMenuComment => 'Kommentera';

  @override
  String get desktopCopyLink => 'Kopiera länk';

  @override
  String get desktopShareTitle => 'Dela loopen';

  @override
  String get desktopShareSendTo => 'Skicka till';

  @override
  String get desktopShareSaveToLibrary => 'Spara i biblioteket';

  @override
  String get desktopShareEscToClose => 'Esc för att stänga';

  @override
  String get desktopCreatorLatestLoops => 'Senaste looparna';

  @override
  String get desktopCreatorOpenProfile => 'Öppna profilen';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return 'Följs av $name';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return 'Följs av $first och $second';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return 'Följs av $first, $second och $count till';
  }

  @override
  String get profileConfirmedBadgeTitle => 'Bekräftad profil';

  @override
  String get profileConfirmedBadgeSemanticHint =>
      'Se hur den här profilen är bekräftad';

  @override
  String get profileConfirmedSheetSubtitle =>
      'Den här profilen har bekräftat kontroll över kontona nedan.';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'Divine Confirmation bekräftar kontroll över länkade konton, inte juridisk identitet.';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return 'Öppna $platform-profilen för $identity';
  }

  @override
  String get profileLinkedAccountsHeading => 'Länkade konton';
}
