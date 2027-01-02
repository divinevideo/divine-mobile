// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Dutch Flemish (`nl`).
class AppLocalizationsNl extends AppLocalizations {
  AppLocalizationsNl([String locale = 'nl']) : super(locale);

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
  String get homeNewCreator => 'Nieuwe maker';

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
    return 'Overschakelen naar $account om dit bericht te openen?';
  }

  @override
  String get notificationSettingsDirectMessages => 'Privéberichten';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      'Toon een melding zonder de naam van de afzender of de tekst van het bericht.';

  @override
  String get dmNotificationMessageUnavailable =>
      'Dit bericht is niet beschikbaar.';

  @override
  String get devOptionsClipRecovery => 'Clipherstel';

  @override
  String get devOptionsClipRecoveryDescription =>
      'Vindt opnamen die onder een ander account staan en videobestanden waarnaar geen enkel item meer verwijst.';

  @override
  String get devOptionsClipRecoveryScan => 'Scannen';

  @override
  String get devOptionsClipRecoveryFailure => 'Clipherstel mislukt';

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
      other: '$drafts concepten',
      one: '$drafts concept',
    );
    return 'Nu zichtbaar: $_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts =>
      'Verborgen onder andere accounts';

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
      other: '$drafts concepten',
      one: '$drafts concept',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'Naar dit account verplaatsen';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return 'Bestanden zonder verwijzing: $count ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => 'Herstellen in bibliotheek';

  @override
  String get devOptionsClipRecoveryEmpty => 'Niets te herstellen';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips hersteld',
      one: '$count clip hersteld',
    );
    return '$_temp0';
  }

  @override
  String get devOptionsClipRecoveryCopied => 'Herstelrapport gekopieerd';

  @override
  String get devOptionsStorageFootprint => 'Opslaggebruik';

  @override
  String get devOptionsStorageFootprintDescription =>
      'Elke map waarin de app schrijft. Cache wissen maakt daar maar een deel van vrij.';

  @override
  String get devOptionsStorageFootprintMeasure => 'Meten';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return 'Totaal: $size';
  }

  @override
  String get devOptionsStorageFootprintCopied => 'Opslagrapport gekopieerd';

  @override
  String get devOptionsStorageFootprintFailure => 'Kan opslag niet meten';

  @override
  String get feedTuningMoreLabel => 'Meer zoals dit';

  @override
  String get feedTuningLessLabel => 'Minder zoals dit';

  @override
  String get feedTuningUndo => 'Ongedaan maken';

  @override
  String get dmMessageBubbleVideoReplyHint => 'Verwezen video openen';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => 'Instellingen';

  @override
  String get settingsSecureAccount => 'Beveilig je account';

  @override
  String get settingsSessionExpired => 'Sessie verlopen';

  @override
  String get settingsSessionExpiredSubtitle =>
      'Log opnieuw in om volledige toegang te herstellen';

  @override
  String get settingsAccountRestoreFailed => 'Account herstellen mislukt';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'We konden dat account niet ontgrendelen op dit apparaat. Er opnieuw op inloggen betekent uitloggen bij het account waar je nu op zit.';

  @override
  String get settingsCreatorAnalytics => 'Creator-statistieken';

  @override
  String get settingsSupportCenter => 'Supportcentrum';

  @override
  String get settingsNotifications => 'Meldingen';

  @override
  String get settingsBlueskyPublishing => 'Bluesky-publicatie';

  @override
  String get settingsBlueskyPublishingSubtitle =>
      'Beheer crossposting naar Bluesky';

  @override
  String get settingsNostrSettings => 'Nostr-instellingen';

  @override
  String get settingsIntegratedApps => 'Geïntegreerde apps';

  @override
  String get settingsIntegratedAppsSubtitle =>
      'Goedgekeurde externe apps die binnen Divine draaien';

  @override
  String get settingsExperimentalFeatures => 'Experimentele functies';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      'Tweaks die soms haperen—probeer ze als je nieuwsgierig bent.';

  @override
  String get settingsLegal => 'Juridisch';

  @override
  String get settingsIntegrationPermissions => 'Integratierechten';

  @override
  String get settingsIntegrationPermissionsSubtitle =>
      'Bekijk en trek onthouden integratiegoedkeuringen in';

  @override
  String settingsVersion(String version) {
    return 'Versie $version';
  }

  @override
  String get settingsVersionEmpty => 'Versie';

  @override
  String get settingsDeveloperModeAlreadyEnabled =>
      'Ontwikkelaarsmodus is al ingeschakeld';

  @override
  String get settingsDeveloperModeEnabled => 'Ontwikkelaarsmodus ingeschakeld!';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    return 'Nog $count keer tikken om ontwikkelaarsmodus in te schakelen';
  }

  @override
  String get settingsShareDivine => 'Deel Divine met je vrienden';

  @override
  String get settingsSwitchAccount => 'Wissel van account';

  @override
  String get settingsAddAnotherAccount => 'Nog een account toevoegen';

  @override
  String get settingsAccountSwitchFailed =>
      'Kan niet van account wisselen. Probeer het opnieuw.';

  @override
  String get settingsUnsavedDraftsTitle => 'Niet-opgeslagen concepten';

  @override
  String get settingsUploadInProgressTitle => 'Upload bezig';

  @override
  String settingsUploadInProgressMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'worden nog $count video\'s',
      one: 'wordt nog $count video',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'je video\'s blijven als concepten',
      one: 'je video blijft als concept',
    );
    return 'Er $_temp0 geüpload. Van account wisselen stopt de upload — $_temp1 in dit account.';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count niet-opgeslagen concepten',
      one: '1 niet-opgeslagen concept',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'je concepten',
      one: 'je concept',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ze',
      one: 'het',
    );
    return 'Je hebt $_temp0. Als je van account wisselt blijven $_temp1 bewaard, maar misschien wil je $_temp2 eerst publiceren of nakijken.';
  }

  @override
  String get settingsCancel => 'Annuleren';

  @override
  String get settingsSwitchAnyway => 'Toch wisselen';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'De sessie van dat account is verlopen. Er opnieuw op inloggen betekent uitloggen bij het account waar je nu op zit.';

  @override
  String get settingsAppVersionLabel => 'App-versie';

  @override
  String get settingsAppLanguage => 'App-taal';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (standaard op apparaat)';
  }

  @override
  String get settingsAppLanguageTitle => 'App-taal';

  @override
  String get settingsAppLanguageDescription =>
      'Kies de taal voor de app-interface';

  @override
  String get settingsAppLanguageUseDeviceLanguage => 'Gebruik apparaattaal';

  @override
  String get settingsGeneralTitle => 'Algemene instellingen';

  @override
  String get settingsContentSafetyTitle => 'Inhoud & veiligheid';

  @override
  String get settingsPrivacySubtitle => 'Kies welke gebruiksgegevens je deelt';

  @override
  String get privacySettingsAnalyticsSection => 'Statistieken';

  @override
  String get privacySettingsShareUsage => 'Gebruiksgegevens delen';

  @override
  String get privacySettingsShareUsageSubtitle =>
      'Helpt ons te zien wat mensen echt gebruiken. Zet je het uit, dan worden wachtende gegevens op dit apparaat verwijderd. Crashrapporten worden nog wel verstuurd, zodat we bugs kunnen oplossen.';

  @override
  String get privacySettingsSaveFailed =>
      'We konden dit niet opslaan. Gebruiksgegevens blijven voorlopig uit.';

  @override
  String get privacySettingsMessagesSection => 'Berichten';

  @override
  String get privacySettingsTypingIndicators => 'Typindicatoren';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      'Zie wanneer iemand aan het typen is naar jou. Zodra een update Divine dit laat delen, zien zij ook wanneer jij typt.';

  @override
  String get privacySettingsTypingSaveFailed =>
      'We konden dit niet opslaan. De typindicatoren blijven zoals ze waren.';

  @override
  String get generalSettingsSectionIntegrations => 'Integraties';

  @override
  String get generalSettingsSectionViewing => 'Bekijken';

  @override
  String get generalSettingsSectionCreating => 'Maken';

  @override
  String get generalSettingsSectionApp => 'App';

  @override
  String get appearanceSettingsTitle => 'Weergave';

  @override
  String get appearanceSettingsSubtitle =>
      'Kies hoe Divine eruitziet op dit apparaat';

  @override
  String get appearanceSettingsSystem => 'Systeemstandaard';

  @override
  String get appearanceSettingsLight => 'Licht';

  @override
  String get appearanceSettingsDark => 'Donker';

  @override
  String get appearanceSettingsTextSize => 'Tekstgrootte';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle =>
      'Volgt de tekstgrootte van je apparaat';

  @override
  String get appearanceSettingsTextSizeSmall => 'Klein';

  @override
  String get appearanceSettingsTextSizeMedium => 'Normaal';

  @override
  String get appearanceSettingsTextSizeLarge => 'Groot';

  @override
  String get appearanceSettingsTextSizeExtraLarge => 'Extra groot';

  @override
  String get generalSettingsClosedCaptions => 'Ondertiteling';

  @override
  String get generalSettingsClosedCaptionsSubtitle =>
      'Toon ondertiteling als video\'s die hebben';

  @override
  String get generalSettingsVideoShapeSquareOnly => 'Alleen vierkante video\'s';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'Hou feeds in het klassieke vierkante formaat';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'loops',
      one: 'loop',
    );
    return '$compactCount $_temp0 aller tijden';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '$compactCount aller tijden';
  }

  @override
  String get generalSettingsShowTotalLoops => 'Totaal aantal loops tonen';

  @override
  String get generalSettingsShowTotalLoopsSubtitle =>
      'Het aantal loops van alle video\'s van de maker';

  @override
  String get generalSettingsShowVideoLoops => 'Loops van de video tonen';

  @override
  String get generalSettingsShowVideoLoopsSubtitle =>
      'Hoe vaak de video die je bekijkt zich heeft herhaald';

  @override
  String get generalSettingsShowPublishedDate => 'Publicatiedatum tonen';

  @override
  String get generalSettingsShowPublishedDateSubtitle =>
      'Wanneer de video die je bekijkt is gepubliceerd';

  @override
  String get contentPreferencesTitle => 'Inhoudsvoorkeuren';

  @override
  String get contentPreferencesContentFilters => 'Inhoudsfilters';

  @override
  String get contentPreferencesContentFiltersSubtitle =>
      'Beheer filters voor inhoudswaarschuwingen';

  @override
  String get contentPreferencesContentLanguage => 'Inhoudstaal';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (standaard op apparaat)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      'Tag je video\'s met een taal zodat kijkers inhoud kunnen filteren.';

  @override
  String get contentPreferencesUseDeviceLanguage =>
      'Gebruik apparaattaal (standaard)';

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
      'Maak mijn audio beschikbaar voor hergebruik';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'Als dit aanstaat kunnen anderen audio uit je video\'s gebruiken';

  @override
  String get contentPreferencesMusicMode => 'Muziekmodus';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      'Zet de ruisonderdrukking uit die instrumenten platslaat. Beter voor muziek, ruwer voor stemmen.';

  @override
  String get contentPreferencesAccountLabels => 'Accountlabels';

  @override
  String get contentPreferencesAccountLabelsEmpty => 'Label je eigen inhoud';

  @override
  String get contentPreferencesAccountContentLabels =>
      'Inhoudslabels voor account';

  @override
  String get contentPreferencesClearAll => 'Alles wissen';

  @override
  String get contentPreferencesSelectAllThatApply =>
      'Selecteer alles wat op jouw account van toepassing is';

  @override
  String get contentPreferencesDoneNoLabels => 'Klaar (geen labels)';

  @override
  String contentPreferencesDoneCount(int count) {
    return 'Klaar ($count geselecteerd)';
  }

  @override
  String get contentFiltersAdultContent => 'Inhoud voor volwassenen';

  @override
  String get contentFiltersViolenceGore => 'GEWELD & BLOED';

  @override
  String get contentFiltersSubstances => 'Middelen';

  @override
  String get contentFiltersOther => 'Overig';

  @override
  String get contentFiltersShow => 'Tonen';

  @override
  String get contentFiltersWarn => 'Waarschuwen';

  @override
  String get contentFiltersFilterOut => 'Eruit filteren';

  @override
  String get contentFiltersShowDescription => 'Speelt gewoon af';

  @override
  String get contentFiltersWarnDescription => 'Vraagt het je eerst';

  @override
  String get contentFiltersFilterOutDescription => 'Verschijnt nooit';

  @override
  String get contentFiltersAgeGateTitle =>
      'Bevestig dat je 18 jaar of ouder bent';

  @override
  String get contentFiltersAgeGateBody =>
      'Dit ontgrendelt de filters met een slotje.';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return '$settingsPage openen';
  }

  @override
  String get profileBlockedAccountNotAvailable =>
      'Dit account is niet beschikbaar';

  @override
  String get profileInvalidId => 'Ongeldige profiel-ID';

  @override
  String profileShareSubject(String displayName) {
    return '$displayName op Divine';
  }

  @override
  String get profileShareFailed =>
      'Profiel delen mislukt. Probeer het opnieuw.';

  @override
  String get profileShowLessForYou =>
      'Minder van dit account tonen in Voor jou';

  @override
  String get profileRestoreForYou =>
      'Dit account weer normaal tonen in Voor jou';

  @override
  String get profileCopyPublicKey => 'Publieke sleutel kopiëren (npub)';

  @override
  String get profileGetEmbedCode => 'Embedcode ophalen';

  @override
  String get profilePublicKeyCopied =>
      'Publieke sleutel gekopieerd naar klembord';

  @override
  String get profileEmbedCodeCopied => 'Embedcode gekopieerd naar klembord';

  @override
  String get profileMoreTooltip => 'Meer';

  @override
  String get profileMoreSemanticLabel => 'Meer opties';

  @override
  String get profileAvatarLightboxBarrierLabel => 'Avatar sluiten';

  @override
  String get profileAvatarLightboxCloseSemanticLabel =>
      'Avatarvoorbeeld sluiten';

  @override
  String get profileFollowingLabel => 'Volgend';

  @override
  String get profileFollowLabel => 'Volgen';

  @override
  String get profileBlockedLabel => 'Geblokkeerd';

  @override
  String get profileFollowersLabel => 'Volgers';

  @override
  String get profileFollowingStatLabel => 'Volgend';

  @override
  String get profileVideosLabel => 'Video\'s';

  @override
  String get profileCollabsLabel => 'Collabs';

  @override
  String get profileLikedLabel => 'Leuk gevonden';

  @override
  String get profileRepostsLabel => 'Reposts';

  @override
  String get profileListsLabel => 'Lijsten';

  @override
  String get profileCommentsLabel => 'Reacties';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count uitnodigingen voor samenwerking moeten nog verzonden worden',
      one: '1 uitnodiging voor samenwerking moet nog verzonden worden',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      'We hebben de uitnodiging in de wachtrij gezet. Probeer het hier opnieuw.';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return 'Voor \"$title\". Probeer het hier opnieuw.';
  }

  @override
  String get profileCollaboratorInviteRetryAction => 'Opnieuw proberen';

  @override
  String get profileCollaboratorInviteRetryingAction =>
      'Bezig met opnieuw proberen';

  @override
  String get profileSaveFailedTitle =>
      'Je profielwijzigingen zijn niet verstuurd';

  @override
  String get profileSaveFailedDetail =>
      'We hebben ze bewaard. Probeer het opnieuw om ze nu te versturen.';

  @override
  String get profileSaveRetryAction => 'Opnieuw proberen';

  @override
  String get profileSaveRetryingAction => 'Bezig met opnieuw proberen';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays gaven geen antwoord, dus we kunnen niet nagaan of er nieuwere wijzigingen in je profiel zijn. Probeer het nog eens of verwijder die relays.',
      one:
          '$relays gaf geen antwoord, dus we kunnen niet nagaan of er nieuwere wijzigingen in je profiel zijn. Probeer het nog eens of verwijder die relay.',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'De relay van Divine gaf geen antwoord, dus we kunnen niet nagaan of er nieuwere wijzigingen in je profiel zijn. Probeer het zo nog eens.';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      'Opnieuw proberen van samenwerkingsuitnodiging is nu niet beschikbaar.';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count samenwerkingsuitnodigingen moeten nog verzonden worden.',
      one: '1 samenwerkingsuitnodiging moet nog verzonden worden.',
      zero: 'Samenwerkingsuitnodigingen verzonden.',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count samenwerkers kunnen geen uitnodigingen ontvangen.',
      one: '1 samenwerker kan geen uitnodigingen ontvangen.',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    return '$count gebruikers';
  }

  @override
  String profileBlockTitle(String displayName) {
    return '$displayName blokkeren?';
  }

  @override
  String get profileBlockExplanation => 'Als je iemand blokkeert:';

  @override
  String get profileBlockBulletHidePosts =>
      'Hun posts verschijnen niet meer in jouw feeds.';

  @override
  String get profileBlockBulletCantView =>
      'Ze kunnen jouw profiel niet bekijken, je niet volgen en je posts niet zien.';

  @override
  String get profileBlockBulletNoNotify => 'Ze krijgen hiervan geen melding.';

  @override
  String get profileBlockBulletYouCanView =>
      'Jij kunt hun profiel nog wel bekijken.';

  @override
  String profileBlockConfirmButton(String displayName) {
    return '$displayName blokkeren';
  }

  @override
  String get profileCancelButton => 'Annuleren';

  @override
  String get profileLearnMore => 'Meer info';

  @override
  String profileUnblockTitle(String displayName) {
    return '$displayName deblokkeren?';
  }

  @override
  String get profileUnblockExplanation => 'Als je deze gebruiker deblokkeert:';

  @override
  String get profileUnblockBulletShowPosts =>
      'Hun posts verschijnen weer in jouw feeds.';

  @override
  String get profileUnblockBulletCanView =>
      'Ze kunnen jouw profiel bekijken, je volgen en je posts zien.';

  @override
  String get profileUnblockBulletNoNotify => 'Ze krijgen hiervan geen melding.';

  @override
  String get profileLearnMoreAt => 'Meer info op ';

  @override
  String get profileUnblockButton => 'Deblokkeren';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return '$displayName ontvolgen';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return '$displayName blokkeren';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return '$displayName deblokkeren';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return '$displayName rapporteren';
  }

  @override
  String get profileCardAwardBadge => 'Een badge uitreiken';

  @override
  String get profileCardUnwatched => 'Video’s die je nog niet hebt bekeken';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return '$displayName een badge uitreiken';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return '$displayName aan een lijst toevoegen';
  }

  @override
  String get profileNoCollabsTitle => 'Nog geen samenwerkingen';

  @override
  String get profileCollabsOwnEmpty =>
      'Video\'s waar je aan meewerkt verschijnen hier';

  @override
  String get profileCollabsOtherEmpty =>
      'Video\'s waar zij aan meewerken verschijnen hier';

  @override
  String get profileErrorLoadingCollabs =>
      'Fout bij laden van samenwerkingsvideo\'s';

  @override
  String get profileNoSavedVideosTitle => 'Nog niets bewaard';

  @override
  String get profileSavedOwnEmpty =>
      'Bookmark video\'s vanuit het deelmenu en ze duiken hier op.';

  @override
  String get profileErrorLoadingSaved => 'Fout bij laden van bewaarde video\'s';

  @override
  String get profileSavedPrivateItemsLocked =>
      'Je privébladwijzers konden niet worden ontgrendeld, dus er kunnen er een paar ontbreken. Trek omlaag om het nog eens te proberen.';

  @override
  String get profileNoCommentsOwnTitle => 'Nog geen reacties';

  @override
  String get profileNoCommentsOtherTitle => 'Geen reacties';

  @override
  String get profileCommentsOwnEmpty =>
      'Je reacties en antwoorden verschijnen hier';

  @override
  String get profileCommentsOtherEmpty =>
      'Hun reacties en antwoorden verschijnen hier';

  @override
  String get profileErrorLoadingComments => 'Fout bij laden van reacties';

  @override
  String get profileVideoRepliesSection => 'Videoreacties';

  @override
  String get profileCommentsSection => 'Reacties';

  @override
  String get profileEditLabel => 'Bewerken';

  @override
  String get profileLibraryLabel => 'Bibliotheek';

  @override
  String get profileNoLikedVideosTitle => 'Nog geen gelikete video\'s';

  @override
  String get profileLikedOwnEmpty => 'Video\'s die je liket verschijnen hier';

  @override
  String get profileLikedOtherEmpty =>
      'Video\'s die zij liken verschijnen hier';

  @override
  String get profileErrorLoadingLiked => 'Fout bij laden van gelikete video\'s';

  @override
  String get profileNoRepostsTitle => 'Nog geen reposts';

  @override
  String get profileRepostsOwnEmpty =>
      'Video\'s die je repost verschijnen hier';

  @override
  String get profileRepostsOtherEmpty =>
      'Video\'s die zij reposten verschijnen hier';

  @override
  String get profileErrorLoadingReposts => 'Fout bij laden van reposts';

  @override
  String get profileNoVideosTitle => 'Nog geen video\'s';

  @override
  String get profileVideoSearchLabel => 'Video\'s zoeken';

  @override
  String get profileVideoSearchOwnTitle => 'Je video\'s doorzoeken';

  @override
  String profileVideoSearchTitle(String name) {
    return 'Video\'s van $name doorzoeken';
  }

  @override
  String get profileVideoSearchSubtitle =>
      'Vind elke video op titel, beschrijving of hashtags.';

  @override
  String get profileNoVideosOwnSubtitle =>
      'Deel je eerste video om hem hier te zien';

  @override
  String get profileNoVideosOtherSubtitle =>
      'Deze gebruiker heeft nog geen video\'s gedeeld';

  @override
  String profileVideoThumbnailLabel(int number) {
    return 'Videominiatuur $number';
  }

  @override
  String get profileVideoPinnedValue => 'Vastgepind';

  @override
  String get profilePinSuccess => 'Bovenaan je profiel vastgepind.';

  @override
  String get profileUnpinSuccess => 'Losgemaakt. Weer op zijn gewone plek.';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Je kunt maximaal $count video\'s vastpinnen. Maak er een los om ruimte te maken.',
      one: 'Je kunt $count video vastpinnen. Maak hem los om ruimte te maken.',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      'Kan het netwerk niet bereiken. Controleer je verbinding en probeer het opnieuw.';

  @override
  String get profilePinFailed =>
      'Die video kon niet worden vastgepind. Probeer het opnieuw.';

  @override
  String get profileUnpinFailed =>
      'Die video kon niet worden losgemaakt. Probeer het opnieuw.';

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
  String get profileShowMore => 'Meer weergeven';

  @override
  String get profileShowLess => 'Minder weergeven';

  @override
  String get dmMessageDisplayLimitReached =>
      'De rest van dit bericht wordt niet weergegeven.';

  @override
  String get profileCompleteYourProfile => 'Maak je profiel af';

  @override
  String get profileCompleteSubtitle =>
      'Voeg je naam, bio en foto toe om te beginnen';

  @override
  String get profilePleaseTryAgain => 'Probeer het opnieuw';

  @override
  String get profileSecureYourAccount => 'Beveilig je account';

  @override
  String get profileSecureSubtitle =>
      'Voeg e-mail & wachtwoord toe om je account op elk apparaat te herstellen';

  @override
  String get profileRetryButton => 'Opnieuw proberen';

  @override
  String get profileSessionExpired => 'Sessie verlopen';

  @override
  String get profileSignInToRestore =>
      'Log opnieuw in om volledige toegang te herstellen';

  @override
  String get profileSignInButton => 'Inloggen';

  @override
  String get profileMaybeLaterLabel => 'Misschien later';

  @override
  String get profileSecurePrimaryButton => 'E-mail & wachtwoord toevoegen';

  @override
  String get profileCompletePrimaryButton => 'Werk je profiel bij';

  @override
  String get profileLoopsLabel => 'Loops';

  @override
  String get profileLikesLabel => 'Likes';

  @override
  String get profileMyLibraryLabel => 'Mijn bibliotheek';

  @override
  String get profileMessageLabel => 'Bericht';

  @override
  String get profileShareLabel => 'Profiel delen';

  @override
  String get profileDeletedAccountName => 'Verwijderd account';

  @override
  String get inboxActionReportVanishedAccount => 'Dit account rapporteren';

  @override
  String get inboxActionBlockVanishedAccount => 'Dit account blokkeren';

  @override
  String get inboxActionUnblockVanishedAccount => 'Dit account deblokkeren';

  @override
  String get inboxBlockedVanishedAccount => 'Dit account is geblokkeerd';

  @override
  String get inboxUnblockedVanishedAccount => 'Dit account is gedeblokkeerd';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'Hiermee verwijder je het gesprek uit je inbox. Als deze persoon je weer een bericht stuurt, begint er een nieuw gesprek.';

  @override
  String get inboxConversationDeletedAccountSubtitle =>
      'Dit account is verwijderd';

  @override
  String get profileUserFallback => 'gebruiker';

  @override
  String get profileLinkCopied => 'Profiellink gekopieerd';

  @override
  String get profileSetupEditProfileTitle => 'Profiel bewerken';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'Stel je profiel in voordat je een NIP-05-adres toevoegt.';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'Profiel maken';

  @override
  String get profileSetupBackLabel => 'Terug';

  @override
  String get profileSetupAboutNostr => 'Over Nostr';

  @override
  String get profileSetupProfilePublished => 'Profiel succesvol gepubliceerd!';

  @override
  String get profileSetupUnsavedChangesTitle => 'Wijzigingen opslaan?';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      'Sla je wijzigingen op voordat je weggaat, of gooi ze weg en ga verder.';

  @override
  String get profileSetupUnsavedChangesSaveButton => 'Wijzigingen opslaan';

  @override
  String get profileSetupUnsavedChangesDiscardButton => 'Wijzigingen weggooien';

  @override
  String get profileSetupUnsavedChangesKeepButton => 'Verder bewerken';

  @override
  String get profileSetupCreateNewProfile => 'Nieuw profiel aanmaken?';

  @override
  String get profileSetupNoExistingProfile =>
      'We vonden geen bestaand profiel op je relays. Publiceren maakt een nieuw profiel aan. Doorgaan?';

  @override
  String get profileSetupPublishButton => 'Publiceren';

  @override
  String get profileSetupUsernameTaken =>
      'Deze gebruikersnaam is net bezet. Kies een andere.';

  @override
  String get profileSetupClaimFailed =>
      'Gebruikersnaam claimen mislukt. Probeer het opnieuw.';

  @override
  String get profileSetupPublishFailed =>
      'Profiel publiceren mislukt. Probeer het opnieuw.';

  @override
  String get profileSetupNoRelaysConnected =>
      'Kan het netwerk niet bereiken. Controleer je verbinding en probeer het opnieuw.';

  @override
  String get profileSetupDisplayNameLabel => 'Weergavenaam';

  @override
  String get profileSetupDisplayNameRequired => 'Voer een weergavenaam in';

  @override
  String get profileSetupBioLabel => 'Bio (optioneel)';

  @override
  String get profileSetupWebsiteLabel => 'Website (optioneel)';

  @override
  String get profileSetupPublicKeyLabel => 'Publieke sleutel (npub)';

  @override
  String get profileSetupUsernameLabel => 'Gebruikersnaam (optioneel)';

  @override
  String get profileSetupUsernameHelper =>
      'Hou het bij a-z, cijfers en koppeltekens: dit wordt je webadres, jouwnaam.divine.video. Spaties en symbolen mogen wel bij \"Weergavenaam\".';

  @override
  String get profileSetupSaveButton => 'Opslaan';

  @override
  String get profileSetupSavingButton => 'Opslaan...';

  @override
  String get profileSetupImageUrlTitle => 'Afbeeldings-URL toevoegen';

  @override
  String get profileSetupImageSelectionFailed =>
      'Afbeelding kiezen mislukt. Plak hieronder een afbeeldings-URL.';

  @override
  String get profileSetupImagesTypeGroup => 'afbeeldingen';

  @override
  String get cameraPickErrorPermissionDenied =>
      'Cameratoegang staat uit. Zet het aan in Instellingen om een foto te maken.';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'Cameratoegang is niet toegestaan op dit apparaat.';

  @override
  String get cameraPickErrorBusy =>
      'De kiezer is al open. Sluit hem en probeer het opnieuw.';

  @override
  String get cameraPickErrorGeneric =>
      'De camera kon niet geopend worden. Probeer het opnieuw.';

  @override
  String get profileSetupGotItButton => 'Begrepen';

  @override
  String get profileSetupUploadFailedGeneric =>
      'Uploaden van afbeelding mislukt. Probeer het later opnieuw.';

  @override
  String get profileSetupUploadNetworkError =>
      'Netwerkfout: check je internetverbinding en probeer opnieuw.';

  @override
  String get profileSetupUploadAuthError =>
      'Authenticatiefout: log uit en weer in.';

  @override
  String get profileSetupUploadFileTooLarge =>
      'Bestand te groot: kies een kleinere afbeelding (max 10 MB).';

  @override
  String get profileSetupUploadServerError =>
      'Uploaden van afbeelding mislukt. Onze servers zijn tijdelijk niet beschikbaar. Probeer het zo opnieuw.';

  @override
  String get profileSetupBannerClearButton => 'Banner wissen';

  @override
  String get profileSetupBannerChangeColor => 'Bannerkleur';

  @override
  String get profileSetupChangeBannerTitle => 'Banner wijzigen';

  @override
  String get profileSetupBannerColorPickerTitle => 'Bannerkleur wijzigen';

  @override
  String get profileSetupBannerColorCustom => 'Aangepast';

  @override
  String get profileSetupBannerColorNone => 'Geen kleur';

  @override
  String get profileSetupBannerColorLime => 'Limoen';

  @override
  String get profileSetupBannerColorYellow => 'Geel';

  @override
  String get profileSetupBannerColorViolet => 'Violet';

  @override
  String get profileSetupBannerColorPink => 'Roze';

  @override
  String get profileSetupBannerColorOrange => 'Oranje';

  @override
  String get profileSetupBannerColorPurple => 'Paars';

  @override
  String get profileSetupAvatarClearButton => 'Foto verwijderen';

  @override
  String get profileSetupImageTakePhoto => 'Foto maken';

  @override
  String get profileSetupImageUploadFromCameraRoll => 'Uploaden uit de fotorol';

  @override
  String get profileSetupImagePasteLink => 'Afbeeldingslink plakken';

  @override
  String get profileSetupEditAvatarLabel => 'Profielfoto bewerken';

  @override
  String get profileSetupEditBannerLabel => 'Banner bewerken';

  @override
  String get profileSetupUsernameChecking => 'Beschikbaarheid controleren...';

  @override
  String get profileSetupUsernameAvailable => 'Gebruikersnaam beschikbaar!';

  @override
  String get profileSetupUsernameTakenIndicator =>
      'Gebruikersnaam al in gebruik';

  @override
  String get profileSetupUsernameReserved => 'Gebruikersnaam is gereserveerd';

  @override
  String get profileSetupContactSupport => 'Neem contact op met support';

  @override
  String get profileSetupCheckAgain => 'Opnieuw controleren';

  @override
  String get profileSetupUsernameBurned =>
      'Deze gebruikersnaam is niet meer beschikbaar';

  @override
  String get profileSetupUsernameInvalidFormat =>
      'Alleen a-z, cijfers en koppeltekens zijn toegestaan';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'De gebruikersnaam mag niet met een koppelteken beginnen of eindigen';

  @override
  String get profileSetupUsernameInvalidLength =>
      'Gebruikersnaam moet 3-63 tekens zijn';

  @override
  String get profileSetupUsernameNetworkError =>
      'Beschikbaarheid checken mislukt. Probeer opnieuw.';

  @override
  String get profileSetupUsernameInvalidFormatGeneric =>
      'Ongeldig formaat voor gebruikersnaam';

  @override
  String get profileSetupUsernameCheckFailed =>
      'Beschikbaarheid checken mislukt';

  @override
  String get profileSetupUsernameReservedTitle => 'Gebruikersnaam gereserveerd';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return 'De naam $username is gereserveerd. Vertel ons waarom hij van jou zou moeten zijn.';
  }

  @override
  String get profileSetupUsernameReservedHint =>
      'Bijv. het is mijn merknaam, artiestennaam, enz.';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      'Al contact opgenomen met support? Tik op \"Opnieuw controleren\" om te zien of hij aan jou is toegewezen.';

  @override
  String get profileSetupSupportRequestSent =>
      'Supportverzoek verzonden! We nemen snel contact op.';

  @override
  String get profileSetupCouldntOpenEmail =>
      'E-mail openen mislukt. Stuur naar: names@divine.video';

  @override
  String get profileSetupSendRequest => 'Verzoek versturen';

  @override
  String get profileSetupUseOwnNip05 => 'Gebruik je eigen NIP-05-adres';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'Een naam als jij@jouwdomein.nl die naar je Nostr-account verwijst. Geen eigen domein? Sla dit over: je divine.video-gebruikersnaam is al genoeg.';

  @override
  String get profileSetupNip05AddressLabel => 'NIP-05-adres';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'Ongeldig NIP-05-formaat (bijv. naam@domein.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'Gebruik het gebruikersnaamveld hierboven voor divine.video';

  @override
  String get nostrSettingsNip05Address => 'NIP-05-adres';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'Gebruik je divine.video-gebruikersnaam, of laat je handle wijzen naar een NIP-05-adres op een domein dat je zelf beheert.';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'NIP-05 opslaan';

  @override
  String get nostrSettingsNip05Saved => 'NIP-05 opgeslagen';

  @override
  String get nostrSettingsNip05SaveFailed =>
      'NIP-05 kon niet worden opgeslagen. Probeer het opnieuw.';

  @override
  String get profileSetupNip05ConfirmTitle => 'Je eigen NIP-05 gebruiken?';

  @override
  String get profileSetupNip05ConfirmBody =>
      'NIP-05 koppelt een naam als jij@jouwdomein.nl aan je Nostr-identiteit. Je moet het domein beheren en een verificatiebestand op het juiste pad zetten. Klopt er iets niet, dan vinden mensen je niet meer en verdwijnt je geverifieerde handle. Ga alleen verder als je dit al hebt ingesteld.';

  @override
  String get profileSetupNip05ConfirmContinue => 'Doorgaan';

  @override
  String get profileSetupNip05ConfirmCancel => 'Annuleren';

  @override
  String get profileSetupProfilePicturePreview => 'Voorbeeld profielfoto';

  @override
  String get nostrInfoIntroBuiltOn => 'Divine is gebouwd op Nostr,';

  @override
  String get nostrInfoIntroDescription =>
      ' een censuurbestendig open protocol waarmee mensen online kunnen communiceren zonder afhankelijk te zijn van één bedrijf of platform. ';

  @override
  String get nostrInfoIntroIdentity =>
      'Als je je aanmeldt bij Divine krijg je een nieuwe Nostr-identiteit.';

  @override
  String get nostrInfoOwnership =>
      'Met Nostr heb je je eigen inhoud, identiteit en sociale graaf in handen, die je in veel apps kunt gebruiken. Resultaat: meer keuze, minder lock-in en een gezonder, veerkrachtiger sociaal internet.';

  @override
  String get nostrInfoLingo => 'Nostr-jargon:';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      ' Je publieke Nostr-adres. Veilig om te delen: anderen kunnen je zo vinden, volgen of berichten sturen in Nostr-apps.';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      ' Je privésleutel en eigendomsbewijs. Hij geeft volledige controle over je Nostr-identiteit, dus ';

  @override
  String get nostrInfoNsecWarning => 'houd hem altijd geheim!';

  @override
  String get nostrInfoUsernameLabel => 'Nostr-gebruikersnaam (NIP-05-adres):';

  @override
  String get nostrInfoUsernameDescription =>
      ' Een menselijk leesbare naam (zoals @naam.divine.video) die naar je npub verwijst. Het maakt je Nostr-identiteit makkelijker te herkennen en verifiëren, vergelijkbaar met een e-mailadres.';

  @override
  String get nostrInfoLearnMoreAt => 'Meer info op ';

  @override
  String get nostrInfoGotIt => 'Begrepen!';

  @override
  String get videoGridRefreshLabel => 'Zoeken naar meer video\'s';

  @override
  String get videoGridOptionsTitle => 'Video-opties';

  @override
  String get videoGridEditVideo => 'Video bewerken';

  @override
  String get videoGridPinVideo => 'Video vastpinnen';

  @override
  String get videoGridUnpinVideo => 'Video losmaken';

  @override
  String get videoGridDeleteVideo => 'Video verwijderen';

  @override
  String get videoGridDeletingContent => 'Inhoud verwijderen...';

  @override
  String get exploreTabFeatured => 'Uitgelicht';

  @override
  String get exploreTabClassics => 'Klassiekers';

  @override
  String get exploreTabLatest => 'Recent';

  @override
  String get exploreTabNew => 'Nieuw';

  @override
  String get exploreTabNewDiviners => 'Nieuwe Diviners';

  @override
  String get exploreTabPopular => 'Populair';

  @override
  String get exploreTabCategories => 'Categorieën';

  @override
  String get exploreTabForYou => 'Voor jou';

  @override
  String get exploreTabLists => 'Lijsten';

  @override
  String get exploreTabIntegratedApps => 'Geïntegreerde apps';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return 'Gesponsord door $sponsor';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name, gesponsord';
  }

  @override
  String get featuredTabEmpty => 'Hier staat nog niets. Kom binnenkort terug.';

  @override
  String get featuredTabLoadFailed => 'Deze collectie kon niet worden geladen.';

  @override
  String get featuredTabRetry => 'Probeer opnieuw';

  @override
  String get exploreNoVideosAvailable => 'Geen video\'s beschikbaar';

  @override
  String get exploreErrorLoadingLists =>
      'Fout bij laden van lijsten. Probeer het opnieuw.';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nieuwe video\'\'s',
      one: '1 nieuwe video',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => 'Video afspelen';

  @override
  String get videoPlayerMute => 'Video dempen';

  @override
  String get videoPlayerUnmute => 'Videogeluid inschakelen';

  @override
  String get videoPlayerTapHint =>
      'Tik om af te spelen of te pauzeren. Dubbel tikken om te liken.';

  @override
  String get videoSettingsMenuOpen => 'Afspeelinstellingen openen';

  @override
  String get videoSettingsMenuClose => 'Afspeelinstellingen sluiten';

  @override
  String get videoSettingsCaptionsEnable => 'Ondertiteling inschakelen';

  @override
  String get videoSettingsCaptionsDisable => 'Ondertiteling uitschakelen';

  @override
  String get videoSettingsAutoAdvanceOn => 'Automatisch doorgaan aan';

  @override
  String get videoSettingsAutoAdvanceOff => 'Automatisch doorgaan uit';

  @override
  String get videoSettingsCaptionsOn => 'Ondertiteling aan';

  @override
  String get videoSettingsCaptionsOff => 'Ondertiteling uit';

  @override
  String get videoSettingsReactionsOn => 'Reacties aan';

  @override
  String get videoSettingsReactionsOff => 'Reacties uit';

  @override
  String get videoSettingsReactionsEnable => 'Reacties tonen';

  @override
  String get videoSettingsReactionsDisable => 'Reacties verbergen';

  @override
  String get feedReactionDismiss => 'Reactie verbergen';

  @override
  String get feedReactionOpenComment => 'Openen in reacties';

  @override
  String get contentWarningLabel => 'Inhoudswaarschuwing';

  @override
  String get contentWarningNudity => 'Naaktheid';

  @override
  String get contentWarningSexualContent => 'Seksuele inhoud';

  @override
  String get contentWarningPornography => 'Pornografie';

  @override
  String get contentWarningGraphicMedia => 'Expliciete media';

  @override
  String get contentWarningViolence => 'Geweld';

  @override
  String get contentWarningSelfHarm => 'Zelfbeschadiging';

  @override
  String get contentWarningDrugUse => 'Drugsgebruik';

  @override
  String get contentWarningAlcohol => 'Alcohol';

  @override
  String get contentWarningTobacco => 'Tabak';

  @override
  String get contentWarningGambling => 'Gokken';

  @override
  String get contentWarningProfanity => 'Grof taalgebruik';

  @override
  String get contentWarningFlashingLights => 'Flitslichten';

  @override
  String get contentWarningAiGenerated => 'AI-gegenereerd';

  @override
  String get contentWarningSpoiler => 'Spoiler';

  @override
  String get contentWarningSensitiveContent => 'Gevoelige inhoud';

  @override
  String get contentWarningDescNudity =>
      'Bevat naaktheid of gedeeltelijke naaktheid';

  @override
  String get contentWarningDescSexual => 'Bevat seksuele inhoud';

  @override
  String get contentWarningDescPorn => 'Bevat expliciete pornografische inhoud';

  @override
  String get contentWarningDescGraphicMedia =>
      'Bevat expliciete of verontrustende beelden';

  @override
  String get contentWarningDescViolence => 'Bevat gewelddadige inhoud';

  @override
  String get contentWarningDescSelfHarm =>
      'Bevat verwijzingen naar zelfbeschadiging';

  @override
  String get contentWarningDescDrugs => 'Bevat drugsgerelateerde inhoud';

  @override
  String get contentWarningDescAlcohol => 'Bevat alcoholgerelateerde inhoud';

  @override
  String get contentWarningDescTobacco => 'Bevat tabaksgerelateerde inhoud';

  @override
  String get contentWarningDescGambling => 'Bevat gokgerelateerde inhoud';

  @override
  String get contentWarningDescProfanity => 'Bevat grof taalgebruik';

  @override
  String get contentWarningDescFlashingLights =>
      'Bevat flitslichten (waarschuwing voor lichtgevoeligheid)';

  @override
  String get contentWarningDescAiGenerated =>
      'Deze inhoud is door AI gegenereerd';

  @override
  String get contentWarningDescSpoiler => 'Bevat spoilers';

  @override
  String get contentWarningDescContentWarning =>
      'De maker heeft dit als gevoelig gemarkeerd';

  @override
  String get contentWarningDescDefault =>
      'De maker heeft deze inhoud gemarkeerd';

  @override
  String get contentWarningDetailsTitle => 'Inhoudswaarschuwingen';

  @override
  String get contentWarningDetailsSubtitle =>
      'De maker heeft deze labels toegepast:';

  @override
  String get contentWarningManageFilters => 'Inhoudsfilters beheren';

  @override
  String get contentWarningViewAnyway => 'Toch bekijken';

  @override
  String get contentWarningReportContentTooltip => 'Inhoud rapporteren';

  @override
  String get contentWarningBlockUserTooltip => 'Gebruiker blokkeren';

  @override
  String get contentWarningBlockedTitle => 'Inhoud geblokkeerd';

  @override
  String get contentWarningBlockedPolicy =>
      'Deze inhoud is geblokkeerd vanwege schending van het beleid.';

  @override
  String get contentWarningNoticeTitle => 'Inhoudsmelding';

  @override
  String get contentWarningPotentiallyHarmfulTitle =>
      'Mogelijk schadelijke inhoud';

  @override
  String get contentWarningView => 'Bekijken';

  @override
  String get contentWarningReportAction => 'Rapporteren';

  @override
  String get contentWarningHideAllLikeThis => 'Verberg alle inhoud zoals deze';

  @override
  String get contentWarningNoFilterYet =>
      'Nog geen opgeslagen filter voor deze waarschuwing.';

  @override
  String get contentWarningHiddenConfirmation =>
      'Vanaf nu verbergen we posts zoals deze.';

  @override
  String get communitySuggestTitle => 'Help dit te classificeren';

  @override
  String get communitySuggestSubtitle =>
      'Mist er een inhoudswaarschuwing? Je suggestie is openbaar, ondertekend en kan niet worden teruggenomen.';

  @override
  String get communitySuggestSubmit => 'Voorstellen';

  @override
  String get communitySuggestSuccess => 'Bedankt. Je suggestie is verstuurd.';

  @override
  String get communitySuggestFailure =>
      'Je suggestie kon niet worden verstuurd. Probeer het opnieuw.';

  @override
  String get communitySuggestAlready => 'Je hebt dit al voorgesteld';

  @override
  String get videoErrorNotFound => 'Video niet gevonden';

  @override
  String get videoErrorPlayback => 'Fout bij afspelen video';

  @override
  String get videoErrorAgeRestricted => 'Leeftijdsbeperkte inhoud';

  @override
  String get videoErrorUnavailable => 'Video niet beschikbaar';

  @override
  String get videoErrorUnavailableBody => 'Deze video is nu niet beschikbaar.';

  @override
  String get videoErrorRetry => 'Opnieuw';

  @override
  String get videoErrorContentRestricted => 'Inhoud beperkt';

  @override
  String get videoErrorContentRestrictedBody =>
      'Deze video is verwijderd omdat hij onze contentregels overtrad.';

  @override
  String get videoErrorVerifyAgeBody =>
      'Verifieer je leeftijd om deze video te bekijken.';

  @override
  String get videoErrorSkip => 'Overslaan';

  @override
  String get videoErrorVerifyAgeButton => 'Leeftijd verifiëren';

  @override
  String get videoErrorVerifyAgeFailed =>
      'We konden je leeftijd niet verifiëren. Probeer het opnieuw.';

  @override
  String get videoErrorPlaybackStartFailed =>
      'We konden deze video niet starten. Probeer het opnieuw.';

  @override
  String get videoErrorAdultContentLocked =>
      'Deze video is alleen beschikbaar voor volwassenen.';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      'Verificatie duurde te lang. Controleer je verbinding of probeer het straks opnieuw.';

  @override
  String get videoErrorAdultContentHiddenTitle =>
      'Inhoud voor volwassenen staat uit';

  @override
  String get videoErrorAdultContentHiddenBody =>
      'Zet het aan in je inhoudsfilters om deze video te bekijken.';

  @override
  String get videoErrorAdultContentHiddenAction => 'Inhoudsfilters openen';

  @override
  String get videoDetailLoadError => 'Video laden mislukt';

  @override
  String get videoDetailLoadErrorBody =>
      'Er ging onderweg iets mis. Probeer het nog eens.';

  @override
  String get videoDetailNotFoundBody =>
      'Misschien is hij verwijderd, buiten bereik, of verborgen door je instellingen.';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'Je lokale gegevens zijn beschadigd';

  @override
  String get databaseCorruptionBody =>
      'Sluit Divine en open het opnieuw — we repareren het automatisch. We redden wat we kunnen van je concepten en clips, de rest laadt opnieuw.';

  @override
  String get databaseCorruptionCloseButton => 'Divine sluiten';

  @override
  String get videoDetailContextTitle => 'Gedeelde video';

  @override
  String get videoDetailCloseSemanticLabel => 'Videospeler sluiten';

  @override
  String get videoFollowButtonFollow => 'Volgen';

  @override
  String get audioAttributionOriginalSound => 'Origineel geluid';

  @override
  String get audioAttributionUnavailableSound => 'Geluid niet beschikbaar';

  @override
  String videoCollaboratorWithOne(String name) {
    return 'met @$name';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return 'met @$name +$count';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count samenwerkers',
      one: '1 samenwerker',
    );
    return '$_temp0. Tik om het profiel te bekijken.';
  }

  @override
  String get videoCollaboratorPendingDecoration => 'In afwachting';

  @override
  String get videoCollaboratorPendingSemanticLabel =>
      'Samenwerker in afwachting';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pending in afwachting)';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name. Tik om het profiel te bekijken.';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag. Tik om video\'s met deze hashtag te bekijken.';
  }

  @override
  String get listAttributionFallback => 'Lijst';

  @override
  String get shareVideoLabel => 'Video delen';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return 'Kon niet naar $recipientName worden verzonden';
  }

  @override
  String get shareFailedToSend => 'Video versturen mislukt';

  @override
  String get shareAddedToBookmarks => 'Toegevoegd aan bladwijzers';

  @override
  String get shareRemovedFromBookmarks => 'Verwijderd uit bladwijzers';

  @override
  String get shareFailedToAddBookmark => 'Bladwijzer toevoegen mislukt';

  @override
  String get shareFailedToRemoveBookmark =>
      'Verwijderen uit bladwijzers mislukt';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      'Je privébladwijzers konden niet worden ontgrendeld, dus er is niets veranderd. Probeer het zo nog eens.';

  @override
  String get shareActionFailed => 'Actie mislukt';

  @override
  String get shareWithTitle => 'Delen met';

  @override
  String get shareFindPeople => 'Mensen zoeken';

  @override
  String get shareFindPeopleMultiline => 'Mensen\nzoeken';

  @override
  String get shareDeliveryFailed => 'Verzenden is nog niet gelukt';

  @override
  String shareDeliveryHeld(String name) {
    return 'Wordt verzonden zodra $name bereikbaar is';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => 'Verzonden';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return '$name geselecteerd';
  }

  @override
  String shareRecipientSendTo(String name) {
    return 'Versturen naar $name';
  }

  @override
  String get shareRecipientGestureHint =>
      'Tik om te versturen. Houd ingedrukt om een bericht toe te voegen.';

  @override
  String get shareMessageHint => 'Voeg optioneel een bericht toe...';

  @override
  String get videoActionUnlike => 'Like verwijderen';

  @override
  String get videoActionLike => 'Video liken';

  @override
  String get videoActionAutoLabel => 'Auto';

  @override
  String get videoActionLikeLabel => 'Liken';

  @override
  String get videoActionRepostLabel => 'Repost';

  @override
  String get videoActionShareLabel => 'Delen';

  @override
  String get videoActionReportLabel => 'Rapporteren';

  @override
  String get videoActionReport => 'Video rapporteren';

  @override
  String get videoActionSave => 'Video opslaan';

  @override
  String get videoActionEdit => 'Video bewerken';

  @override
  String get videoActionAboutLabel => 'Over';

  @override
  String get videoActionEnableAutoAdvance => 'Automatisch doorgaan inschakelen';

  @override
  String get videoActionDisableAutoAdvance =>
      'Automatisch doorgaan uitschakelen';

  @override
  String get videoActionRemoveRepost => 'Repost verwijderen';

  @override
  String get videoActionRepost => 'Video reposten';

  @override
  String get videoActionViewComments => 'Reacties bekijken';

  @override
  String get videoActionMoreOptions => 'Meer opties';

  @override
  String get videoEngagementLikersTitle => 'Geliket door';

  @override
  String get videoEngagementRepostersTitle => 'Gerepost door';

  @override
  String get videoEngagementLikersEmpty => 'Nog geen likes';

  @override
  String get videoEngagementRepostersEmpty => 'Nog geen reposts';

  @override
  String get videoEngagementLoadFailed => 'Kon die lijst niet laden';

  @override
  String get videoEngagementListIncomplete => 'Kon niet iedereen laden';

  @override
  String get videoOverlayOpenMetadataFromTitle => 'Videodetails openen';

  @override
  String get videoOverlayOpenMetadataFromDescription => 'Videodetails openen';

  @override
  String get videoOverlayCommentBarHint => 'Reactie toevoegen...';

  @override
  String get videoOverlayCommentBarSemanticLabel => 'Een reactie toevoegen';

  @override
  String get videoOverlayCommentBarSendLabel => 'Reactie verzenden';

  @override
  String get videoOverlayCommentPostedSnackbar => 'Reactie geplaatst';

  @override
  String get videoOverlayCommentPostFailedSnackbar =>
      'Reactie plaatsen mislukt';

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
  String get metadataBadgeNotDivine => 'Niet Divine';

  @override
  String get metadataBadgeHumanMade => 'Door mensen gemaakt';

  @override
  String get metadataSoundsLabel => 'Geluiden';

  @override
  String get metadataLinksLabel => 'Links';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'Linksticker, opent $url';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'Playliststicker, opent $title';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'Challengesticker, opent $title';
  }

  @override
  String get videoStickerMentionSemanticLabel =>
      'Vermeldingssticker, opent het profiel';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'Hashtagsticker, opent #$hashtag';
  }

  @override
  String get videoStickerSoundSemanticLabel =>
      'Geluidssticker, opent het geluid';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return 'Locatiesticker, opent $place in een kaart';
  }

  @override
  String get videoStickerCountdownSemanticLabel =>
      'Aftelsticker, zet een herinnering';

  @override
  String get videoStickerReplySemanticLabel =>
      'Antwoordsticker, opent waarop deze video reageert';

  @override
  String get videoStickerCrewSemanticLabel =>
      'Crewsticker, toont wie er in deze video zit';

  @override
  String get videoStickerCrewSheetTitle => 'In deze video';

  @override
  String get videoStickerCrewSheetEmpty => 'Niemand om hier te tonen.';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dagen',
      one: '$count dag',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet =>
      'Herinnering gezet. We laten het je weten als het zover is.';

  @override
  String get videoStickerCountdownReminderRemoved => 'Herinnering verwijderd.';

  @override
  String get videoStickerCountdownOver => 'Dit aftellen is voorbij.';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'Zet meldingen voor Divine aan om de herinnering te krijgen.';

  @override
  String get videoStickerCountdownReminderBody =>
      'Het is zover! Het aftellen dat je hebt bewaard is net afgelopen.';

  @override
  String get videoStickerRsvpButton => 'Ik ben erbij';

  @override
  String get videoStickerRsvpGoingButton => 'Je bent erbij';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zijn erbij',
      one: '$count is erbij',
      zero: 'Nog niemand',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count zijn erbij';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return 'Ik ben erbij: $title';
  }

  @override
  String get videoStickerRsvpSignIn =>
      'Log in om te laten weten dat je erbij bent.';

  @override
  String get videoStickerRsvpUnavailable =>
      'Meedoen aan events is niet beschikbaar voor je account.';

  @override
  String get videoStickerRsvpFailed =>
      'Dat is niet aangekomen. Probeer het opnieuw.';

  @override
  String get videoStickerRsvpJoined =>
      'Je bent erbij! We herinneren je eraan als het begint.';

  @override
  String get videoStickerRsvpReminderBody =>
      'Het begint nu. Je zei dat je erbij bent.';

  @override
  String get videoStickerQuizRightAnswer => 'Goed antwoord';

  @override
  String get videoStickerQuizWrongAnswer => 'Fout antwoord';

  @override
  String get videoStickerPollSignInToVote => 'Log in om te stemmen.';

  @override
  String get videoStickerPollNotReady =>
      'Nog aan het verbinden. Probeer het zo opnieuw.';

  @override
  String get videoStickerPollVoteFailed =>
      'Je stem is niet aangekomen. Probeer het opnieuw.';

  @override
  String get videoStickerPollVotesArePublic =>
      'Stemmen zijn openbaar. Iedereen kan zien wat je gekozen hebt.';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stemmen',
      one: '1 stem',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => 'Tik om te antwoorden';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return 'Antwoorden: $question';
  }

  @override
  String get videoStickerAddYoursButton => 'Jouw beurt';

  @override
  String get videoStickerAddYoursWatchSeries => 'Bekijk de serie';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'Bekijk de serie: $prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return 'Afl. $episode van $total';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return 'Serie $seriesName, aflevering $episode van $total';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return 'Afl. $episode';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return 'Aflevering $episode';
  }

  @override
  String get seriesStripLabel => 'Afleveringen';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return 'Aflevering $episode, bekeken';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return 'Aflevering $episode, speelt af';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return 'Aflevering $episode, nog niet bekeken';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return 'Aflevering $episode, nieuw';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return 'Aflevering $episode, niet beschikbaar';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted afleveringen',
      one: '$formatted aflevering',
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
  String get seriesSheetSeriesPage => 'Seriepagina';

  @override
  String get seriesSheetPlaying => 'Speelt af';

  @override
  String get seriesSheetNew => 'Nieuw';

  @override
  String get seriesStripShowAllEpisodes => 'Alle afleveringen tonen';

  @override
  String seriesStartNudgeMessage(String episode) {
    return 'Begin je bij aflevering $episode?';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return 'Begin bij afl. $first';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return 'Krijg een melding als aflevering $episode uitkomt';
  }

  @override
  String get seriesNotifyBellSubscribed =>
      'We laten het je weten als er nieuwe afleveringen uitkomen.';

  @override
  String get seriesShelfTitle => 'Series';

  @override
  String get seriesShelfSeeAll => 'Alles bekijken';

  @override
  String seriesShelfProgress(String episode, String total) {
    return 'Tot afl. $episode van $total';
  }

  @override
  String get seriesShelfEmpty => 'Nog geen series';

  @override
  String get exploreTabSeries => 'Series';

  @override
  String get seriesDiscoveryEmptyTitle => 'Nog geen series';

  @override
  String get seriesDiscoveryEmptyBody =>
      'Zodra makers afleveringen gaan posten, verschijnen hun series hier.';

  @override
  String get seriesDiscoveryErrorTitle => 'Series konden niet worden geladen';

  @override
  String get seriesDiscoveryErrorBody =>
      'Controleer je verbinding en probeer het opnieuw.';

  @override
  String get seriesDiscoveryRetry => 'Opnieuw proberen';

  @override
  String get seriesDiscoveryLoadingLabel => 'Series laden';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return 'Aflevering $episode, hierna';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status: $title';
  }

  @override
  String get videoSeriesNotCreated =>
      'Je serie kon niet worden gemaakt. Controleer je verbinding en probeer het opnieuw.';

  @override
  String get videoSeriesPartTooShort =>
      'Zorg dat elke aflevering minstens een halve seconde duurt voordat je publiceert.';

  @override
  String get videoSeriesScheduled =>
      'Een 60s-serie gaat meteen online, dus die kan geen plaatstijd hebben. Zet de plaatstijd op ‘Nu’.';

  @override
  String get videoMetadataSeriesLabel => 'Serie';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'Kies een serie';

  @override
  String get videoMetadataSeriesNone => 'Geen';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · verschijnt als afl. $episode';
  }

  @override
  String get videoMetadataSeriesUnnamed => 'Serie zonder titel';

  @override
  String get videoSeriesPickerTitle => 'Toevoegen aan serie';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count afleveringen',
      one: '$count aflevering',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'deze video wordt afl. $episode';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return 'zou afl. $episode worden';
  }

  @override
  String get videoSeriesPickerNoSeries => 'Geen serie';

  @override
  String get seriesAddEpisodesAction => 'Afleveringen toevoegen';

  @override
  String get seriesAddEpisodesHint =>
      'Tik op de video\'s in de volgorde waarin je ze wilt laten afspelen.';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count afleveringen toevoegen',
      one: '$count aflevering toevoegen',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count afleveringen toegevoegd',
      one: '$count aflevering toegevoegd',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count video\'s konden niet worden toegevoegd. Probeer het opnieuw.',
      one: '$count video kon niet worden toegevoegd. Probeer het opnieuw.',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => 'Geen andere video\'s om toe te voegen';

  @override
  String get seriesCreateNext => 'Volgende';

  @override
  String get seriesCreateSkip => 'Overslaan';

  @override
  String get seriesCreateEmptyTitle => 'Later afleveringen toevoegen?';

  @override
  String get seriesCreateEmptyBody =>
      'Lege series verschijnen niet in Ontdekken of op je openbare profiel. Iedereen met de link kan ze openen.';

  @override
  String get seriesManageEpisodesTitle => 'Afleveringen beheren';

  @override
  String get seriesManageEpisodesEmpty => 'Geen afleveringen meer';

  @override
  String get seriesManageEpisodesSuccess => 'Afleveringen bijgewerkt';

  @override
  String get seriesManageEpisodesFailure =>
      'Je wijzigingen opslaan is mislukt. Probeer het opnieuw.';

  @override
  String seriesEpisodePosted(String date) {
    return 'Geplaatst op $date';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return 'Aflevering $episode weghalen';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return 'Aflevering $episode weghalen?';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody =>
      'Hij verdwijnt uit de serie zodra je opslaat. De video zelf wordt niet verwijderd.';

  @override
  String get seriesRemoveEpisodeConfirmButton => 'Weghalen';

  @override
  String get seriesMoveEpisodesTitle => 'Naar deze serie verplaatsen?';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count video\'s zijn afleveringen van een andere serie. Die verdwijnen daar.',
      one:
          '$count video is een aflevering van een andere serie. Die verdwijnt daar.',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => 'Verplaatsen';

  @override
  String get videoSeriesNewSeries => 'Nieuwe serie';

  @override
  String get videoSeriesNameLabel => 'Naam van de serie';

  @override
  String get videoSeriesEpisodeTagsLabel => 'Afleveringtags';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      'Nieuwe afleveringen beginnen met deze tags. Je kunt ze per post nog aanpassen.';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count doen mee',
      one: '$count doet mee',
      zero: 'Wees de eerste',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count doen mee';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel => 'Bekijk wie meedoet';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'Jouw beurt: $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reacties',
      one: '$count reactie',
      zero: 'Nog geen reacties',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '$count reacties';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bekijk $count videoreacties',
      one: 'Bekijk $count videoreactie',
      zero: 'Videoreacties, nog geen',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return 'Bekijk $count videoreacties';
  }

  @override
  String get videoStickerQuestionSignIn => 'Log in om te antwoorden.';

  @override
  String get videoStickerQuestionUnavailable =>
      'Vragen beantwoorden is niet beschikbaar voor je account.';

  @override
  String get videoStickerQuestionAnswerTitle => 'Antwoorden';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'Jouw antwoord';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return 'Alleen $name ziet je antwoord. Misschien wordt het gedeeld in een video, zonder je naam.';
  }

  @override
  String get videoStickerQuestionAnswerSend => 'Verzenden';

  @override
  String get videoStickerQuestionAnswerSent => 'Antwoord verzonden.';

  @override
  String get videoStickerQuestionAnswerTooLong =>
      'Dat antwoord is te lang om te verzenden.';

  @override
  String get videoStickerQuestionAnswerFailed =>
      'Je antwoord is niet aangekomen. Probeer het opnieuw.';

  @override
  String get videoStickerAddYoursSignIn => 'Log in om mee te doen.';

  @override
  String get videoStickerRepliesManageTitle => 'Videoreacties';

  @override
  String get videoStickerRepliesEmpty => 'Nog geen videoreacties.';

  @override
  String get videoStickerRepliesLoadFailed =>
      'De reacties konden niet worden geladen.';

  @override
  String get videoStickerRepliesRetry => 'Opnieuw proberen';

  @override
  String get videoStickerRepliesPin => 'Vastpinnen';

  @override
  String get videoStickerRepliesUnpin => 'Losmaken';

  @override
  String get videoStickerRepliesHide => 'Verbergen';

  @override
  String get videoStickerRepliesShow => 'Tonen';

  @override
  String get videoStickerRepliesPinned => 'Vastgepind';

  @override
  String get videoStickerRepliesHidden => 'Verborgen';

  @override
  String get videoStickerRepliesSaveFailed =>
      'Kon niet opslaan. Probeer het opnieuw.';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return 'Bekijk de reactie van $name';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'Deze link opent buiten Divine. Controleer het adres voordat je verdergaat.';

  @override
  String get metadataOriginalSound => 'Origineel geluid';

  @override
  String get metadataVerificationLabel => 'Verificatie';

  @override
  String get metadataDeviceAttestation => 'Apparaatattestatie';

  @override
  String get metadataPgpSignature => 'PGP-handtekening';

  @override
  String get metadataC2paCredentials => 'C2PA Content Credentials';

  @override
  String get metadataProofManifest => 'Proof-manifest';

  @override
  String get metadataVerificationInfoTooltip => 'Wat betekenen deze controles?';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle => 'Wat deze controles betekenen';

  @override
  String get metadataVerificationInfoIntro =>
      'Een vinkje betekent dat dit deel van het bewijs de controle heeft doorstaan.';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'Een geldige apparaatattestatie kan aantonen dat de echte Divine-app dit bestand heeft verwerkt. Dat laat niet zien hoe de beelden zijn gefilmd.';

  @override
  String get metadataVerificationInfoPgpSignature =>
      'Een geldige PGP-handtekening helpt vast te stellen dat de voltooide video sinds het ondertekenen niet is veranderd.';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      'Een herkomstbewijs volgens de industriestandaard dat in het bestand meereist — zo kunnen ook andere apps dan Divine het controleren.';

  @override
  String get metadataVerificationInfoProofManifest =>
      'Het ProofMode-record dat met de video is gepubliceerd: de vingerafdruk van het bestand en de bewijzen die erbij horen.';

  @override
  String get metadataVerificationInfoFootnote =>
      'Ontbreekt er een vinkje? Dan konden we dat deel niet bevestigen. Dat betekent niet dat de video nep is.';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return 'Meer weten op $url';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check: controle geslaagd';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check: niet bevestigd';
  }

  @override
  String get metadataCreatorLabel => 'Maker';

  @override
  String get metadataCollaboratorsLabel => 'Samenwerkers';

  @override
  String get metadataInspiredByLabel => 'Geïnspireerd door';

  @override
  String get metadataRepostedByLabel => 'Gerepost door';

  @override
  String get metadataInListsLabel => 'In lijsten';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count meer',
      one: '+$count meer',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'Alles bekijken';

  @override
  String get videoListsTitle => 'Lijsten met deze video';

  @override
  String get videoListsEmpty => 'Geen openbare lijsten gevonden';

  @override
  String get videoListsIncomplete =>
      'De laatst bijgewerkte lijsten worden getoond.';

  @override
  String metadataMoreReposters(int count) {
    return '+$count meer';
  }

  @override
  String metadataLoopsLabel(int count) {
    return 'Loops';
  }

  @override
  String get metadataLikesLabel => 'Likes';

  @override
  String get metadataCommentsLabel => 'Reacties';

  @override
  String get metadataRepostsLabel => 'Reposts';

  @override
  String get metadataVineStatsLabel => 'Op Vine';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops loops · $likes likes · $comments reacties · $reposts reposts';
  }

  @override
  String get metadataDivineStatsLabel => 'Op Divine';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views weergaven · $likes likes · $comments reacties · $reposts reposts';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes likes · $comments reacties · $reposts reposts';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return 'Geplaatst op $date';
  }

  @override
  String get devOptionsTitle => 'Ontwikkelaarsopties';

  @override
  String get devOptionsDisableDeveloperMode =>
      'Ontwikkelaarsmodus uitschakelen';

  @override
  String get devOptionsDisableDeveloperModeSubtitle =>
      'Ontwikkelaarsopties verbergen in instellingen';

  @override
  String get devOptionsDisableDeveloperModeToast =>
      'Ontwikkelaarsmodus uitgeschakeld';

  @override
  String get devOptionsShorebirdTitle => 'Shorebird-patches';

  @override
  String get devOptionsShorebirdPatchLabel => 'Actieve patch';

  @override
  String get devOptionsShorebirdNoPatch => 'Geen patch geïnstalleerd';

  @override
  String get devOptionsShorebirdUnavailable => 'Niet beschikbaar in deze build';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'Patches werken alleen in een build die met shorebird release is gemaakt.';

  @override
  String get devOptionsShorebirdLoading => 'Patchstatus lezen…';

  @override
  String get devOptionsShorebirdNotChecked =>
      'Stagingtrack nog niet gecontroleerd.';

  @override
  String get devOptionsShorebirdCheck => 'Stagingtrack controleren';

  @override
  String get devOptionsShorebirdApply => 'Stagingpatch toepassen';

  @override
  String get devOptionsShorebirdUseStable => 'Terug naar stabiele updates';

  @override
  String get devOptionsShorebirdChecking => 'Stagingtrack controleren…';

  @override
  String get devOptionsShorebirdUpdateAvailable =>
      'Er staat een stagingpatch klaar.';

  @override
  String get devOptionsShorebirdUpToDate =>
      'Geen stagingpatch voor deze versie.';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'Gedownload. Start de app opnieuw om hem te laden.';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'Er staat een terugdraaiing klaar. Start opnieuw om terug te gaan naar de basisversie.';

  @override
  String get devOptionsShorebirdApplying => 'Downloaden en installeren…';

  @override
  String get devOptionsShorebirdApplied =>
      'Geïnstalleerd. Start de app opnieuw om hem te laden.';

  @override
  String get devOptionsShorebirdUnchanged =>
      'Er is niets geïnstalleerd. Controleer de stagingtrack en probeer opnieuw.';

  @override
  String get devOptionsShorebirdSelectingStableTrack =>
      'Stabiel kanaal selecteren…';

  @override
  String get devOptionsShorebirdStableRestored =>
      'Stabiel kanaal geselecteerd. Start de app opnieuw om op een stabiele patch te controleren.';

  @override
  String get devOptionsShorebirdFailure =>
      'Dat werkte niet. Bekijk de logs voor details.';

  @override
  String get devOptionsPageLoadTimes => 'Laadtijden per pagina';

  @override
  String get devOptionsNoPageLoads =>
      'Nog geen paginaladingen geregistreerd.\nNavigeer door de app om timingdata te zien.';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return 'Zichtbaar: ${visibleMs}ms  |  Data: ${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => 'Traagste schermen';

  @override
  String get devOptionsVideoPlaybackFormat => 'Videoformaat voor afspelen';

  @override
  String get devOptionsSwitchEnvironmentTitle => 'Omgeving wisselen?';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return 'Wisselen naar $envName?\n\nDit wist cached videodata en verbindt opnieuw met de nieuwe relay.';
  }

  @override
  String get devOptionsCancel => 'Annuleren';

  @override
  String get devOptionsSwitch => 'Wisselen';

  @override
  String devOptionsSwitchedTo(String envName) {
    return 'Gewisseld naar $envName';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return 'Gewisseld naar $formatName — cache gewist';
  }

  @override
  String get featureFlagTitle => 'Feature flags';

  @override
  String get featureFlagResetAllTooltip =>
      'Alle flags terugzetten naar standaard';

  @override
  String get featureFlagError => 'Fout';

  @override
  String get relaySettingsTitle => 'Relays';

  @override
  String get relaySettingsInfoTitle =>
      'Divine is een open systeem — jij beheert je verbindingen';

  @override
  String get relaySettingsInfoDescription =>
      'Deze relays verspreiden jouw inhoud over het gedecentraliseerde Nostr-netwerk. Je kunt relays naar wens toevoegen of verwijderen.';

  @override
  String get relaySettingsLearnMoreNostr => 'Meer over Nostr →';

  @override
  String get relaySettingsFindPublicRelays =>
      'Vind publieke relays op nostr.co.uk →';

  @override
  String get relaySettingsAppNotFunctional => 'App niet functioneel';

  @override
  String get relaySettingsRequiresRelay =>
      'Divine heeft minstens één relay nodig om video\'s te laden, inhoud te posten en data te synchroniseren.';

  @override
  String get relaySettingsRestoreDefaultRelay => 'Standaardrelay herstellen';

  @override
  String get relaySettingsAddCustomRelay => 'Eigen relay toevoegen';

  @override
  String get relaySettingsAddRelay => 'Relay toevoegen';

  @override
  String get relaySettingsRetry => 'Opnieuw';

  @override
  String get relaySettingsNoStats => 'Nog geen statistieken beschikbaar';

  @override
  String get relaySettingsConnection => 'Verbinding';

  @override
  String get relaySettingsConnected => 'Verbonden';

  @override
  String get relaySettingsDisconnected => 'Verbinding verbroken';

  @override
  String get relaySettingsSessionDuration => 'Sessieduur';

  @override
  String get relaySettingsLastConnected => 'Laatst verbonden';

  @override
  String get relaySettingsDisconnectedLabel => 'Verbinding verbroken';

  @override
  String get relaySettingsReason => 'Reden';

  @override
  String get relaySettingsActiveSubscriptions => 'Actieve abonnementen';

  @override
  String get relaySettingsTotalSubscriptions => 'Totaal abonnementen';

  @override
  String get relaySettingsEventsReceived => 'Ontvangen events';

  @override
  String get relaySettingsEventsSent => 'Verzonden events';

  @override
  String get relaySettingsRequestsThisSession => 'Verzoeken deze sessie';

  @override
  String get relaySettingsFailedRequests => 'Mislukte verzoeken';

  @override
  String get relaySettingsLoadingRelayInfo => 'Relay-info laden...';

  @override
  String get relaySettingsAboutRelay => 'Over relay';

  @override
  String get relaySettingsSupportedNips => 'Ondersteunde NIPs';

  @override
  String get relaySettingsSoftware => 'Software';

  @override
  String get relaySettingsViewWebsite => 'Website bekijken';

  @override
  String get relaySettingsRemoveRelayTitle => 'Relay verwijderen?';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return 'Weet je zeker dat je deze relay wilt verwijderen?\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle =>
      'Divine-relay verwijderen?';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'Als je Divines relay verwijdert, gaat de app-ervaring achteruit. Video\'s, posten en synchroniseren worden mogelijk minder betrouwbaar. Doe dit alleen als je ervaring hebt met Nostr.\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'Relay verwijderen';

  @override
  String get relaySettingsCancel => 'Annuleren';

  @override
  String get relaySettingsRemove => 'Verwijderen';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'Relay verwijderd: $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay => 'Relay verwijderen mislukt';

  @override
  String get relaySettingsForcingReconnection =>
      'Relay opnieuw verbinden forceren...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    return 'Verbonden met $count relay(s)!';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      'Verbinden met relays mislukt. Check je netwerkverbinding.';

  @override
  String get relaySettingsStillConnecting =>
      'Verbinden met relays is nog bezig. Geef het even de tijd.';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'Op dit apparaat opgeslagen. We synchroniseren het met je account zodra publiceren weer werkt.';

  @override
  String get relaySettingsAddRelayTitle => 'Relay toevoegen';

  @override
  String get relaySettingsAddRelayPrompt =>
      'Voer de WebSocket-URL in van de relay die je wilt toevoegen:';

  @override
  String get relaySettingsBrowsePublicRelays =>
      'Bekijk publieke relays op nostr.co.uk';

  @override
  String get relaySettingsAdd => 'Toevoegen';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'Relay toegevoegd: $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'Relay toevoegen mislukt. Check de URL en probeer opnieuw.';

  @override
  String get relaySettingsInvalidUrl =>
      'Relay-URL moet beginnen met wss:// of ws://';

  @override
  String get relaySettingsInsecureUrl =>
      'Relay-URL moet wss:// gebruiken (ws:// is alleen toegestaan voor localhost)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return 'Standaardrelay hersteld: $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      'Standaardrelay herstellen mislukt. Check je netwerkverbinding.';

  @override
  String get relaySettingsCouldNotOpenBrowser => 'Browser openen mislukt';

  @override
  String get relaySettingsFailedToOpenLink => 'Link openen mislukt';

  @override
  String get relaySettingsExternalRelay => 'Externe relay';

  @override
  String get relaySettingsNotConnected => 'Niet verbonden';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return '$duration geleden verbroken';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    return '$count abonnementen';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '$count gebeurtenissen';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return '$duration geleden';
  }

  @override
  String get nostrSettingsIntro =>
      'Divine gebruikt het Nostr-protocol voor decentraal publiceren. Je inhoud staat op relays die jij kiest, en je sleutels zijn je identiteit.';

  @override
  String get nostrSettingsSectionNetwork => 'Netwerk';

  @override
  String get nostrSettingsSectionAccount => 'Account';

  @override
  String get nostrSettingsSectionDangerZone => 'Gevarenzone';

  @override
  String get nostrSettingsRelays => 'Relays';

  @override
  String get nostrSettingsRelaysSubtitle => 'Beheer Nostr-relayverbindingen';

  @override
  String get nostrSettingsRelayDiagnostics => 'Relaydiagnostiek';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle =>
      'Debug relayverbinding en netwerkproblemen';

  @override
  String get nostrSettingsMediaServers => 'Mediaservers';

  @override
  String get nostrSettingsMediaServersSubtitle =>
      'Configureer Blossom-uploadservers';

  @override
  String get settingsDeveloperOptions => 'Ontwikkelaarsopties';

  @override
  String get settingsDeveloperOptionsSubtitle =>
      'Omgevingswisselaar en debug-instellingen';

  @override
  String get nostrSettingsKeyManagement => 'Sleutelbeheer';

  @override
  String get nostrSettingsKeyManagementSubtitle =>
      'Exporteer, back-up en herstel je Nostr-sleutels';

  @override
  String get nostrSettingsClientAttribution => 'Clienttoeschrijving';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      'Voeg een Divine-clienttag toe aan events die je publiceert, zodat andere Nostr-apps ze correct kunnen toeschrijven. Zonder die tag wegen je meldingen minder zwaar als onze moderators ze bekijken. Lijsten die je zonder die tag opslaat, verschijnen niet bij Ontdekken.';

  @override
  String get nostrSettingsMoveAccount => 'Verplaats je account';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'Download je archief en verplaats je berichten en video\'s naar een andere relay of mediaserver.';

  @override
  String get nostrSettingsRemoveKeys => 'Sleutels van apparaat verwijderen';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'Verwijder je privésleutel alleen van dit apparaat. Je inhoud blijft op relays staan, maar je hebt je nsec-back-up nodig om weer bij je account te komen.';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'Dit account kon niet van dit apparaat verwijderd worden. Probeer het opnieuw.';

  @override
  String get nostrSettingsDeleteAccount => 'Account en data verwijderen';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'Stuurt verwijderverzoeken voor je content en meldt je op dit apparaat af. Relays, clients, zoekindexen en andere aangemelde apparaten kunnen kopieën bewaren.';

  @override
  String get relayDiagnosticTitle => 'Relay-diagnostiek';

  @override
  String get relayDiagnosticRefreshTooltip => 'Diagnostiek vernieuwen';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return 'Laatste vernieuwing: $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'Relay-status';

  @override
  String get relayDiagnosticInitialized => 'Geïnitialiseerd';

  @override
  String get relayDiagnosticReady => 'Klaar';

  @override
  String get relayDiagnosticNotInitialized => 'Niet geïnitialiseerd';

  @override
  String get relayDiagnosticDatabaseEvents => 'Database-events';

  @override
  String get relayDiagnosticActiveSubscriptions => 'Actieve abonnementen';

  @override
  String get relayDiagnosticExternalRelays => 'Externe relays';

  @override
  String get relayDiagnosticConfigured => 'Geconfigureerd';

  @override
  String relayDiagnosticRelayCount(int count) {
    return '$count relay(s)';
  }

  @override
  String get relayDiagnosticConnectedLabel => 'Verbonden';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => 'Video-events';

  @override
  String get relayDiagnosticHomeFeed => 'Home-feed';

  @override
  String relayDiagnosticVideosCount(int count) {
    return '$count video\'s';
  }

  @override
  String get relayDiagnosticDiscovery => 'Ontdekken';

  @override
  String get relayDiagnosticLoading => 'Laden';

  @override
  String get relayDiagnosticYes => 'Ja';

  @override
  String get relayDiagnosticNo => 'Nee';

  @override
  String get relayDiagnosticTestDirectQuery => 'Directe query testen';

  @override
  String get relayDiagnosticNetworkConnectivity => 'Netwerkverbinding';

  @override
  String get relayDiagnosticRunNetworkTest => 'Netwerktest uitvoeren';

  @override
  String get relayDiagnosticBlossomServer => 'Blossom-server';

  @override
  String get relayDiagnosticTestAllEndpoints => 'Alle endpoints testen';

  @override
  String get relayDiagnosticStatus => 'Status';

  @override
  String get relayDiagnosticUrl => 'URL';

  @override
  String get relayDiagnosticError => 'Fout';

  @override
  String get relayDiagnosticFunnelCakeApi => 'FunnelCake API';

  @override
  String get relayDiagnosticBaseUrl => 'Basis-URL';

  @override
  String get relayDiagnosticSummary => 'Samenvatting';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount OK (gem. ${avgMs}ms)';
  }

  @override
  String get relayDiagnosticRetestAll => 'Alles opnieuw testen';

  @override
  String get relayDiagnosticRetrying => 'Opnieuw proberen...';

  @override
  String get relayDiagnosticRetryConnection => 'Verbinding opnieuw proberen';

  @override
  String get relayDiagnosticTroubleshooting => 'Probleemoplossing';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• Groene status = verbonden en werkend\n• Rode status = verbinding mislukt\n• Als de netwerktest faalt, check je internetverbinding\n• Als relays geconfigureerd zijn maar niet verbonden, tik op \"Verbinding opnieuw proberen\"\n• Maak een screenshot van dit scherm voor debugging';

  @override
  String get relayDiagnosticAllEndpointsHealthy =>
      'Alle REST-endpoints gezond!';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      'Sommige REST-endpoints faalden — zie details hierboven';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    return '$count video-events gevonden in database';
  }

  @override
  String get relayDiagnosticQueryFailed =>
      'Query mislukt. Probeer het opnieuw.';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    return 'Verbonden met $count relay(s)!';
  }

  @override
  String get relayDiagnosticFailedToConnect => 'Verbinden met relays mislukt';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      'Verbinding opnieuw proberen mislukt. Probeer het opnieuw.';

  @override
  String get relayDiagnosticConnectedAuthenticated =>
      'Verbonden & geauthenticeerd';

  @override
  String get relayDiagnosticConnectedOnly => 'Verbonden';

  @override
  String get relayDiagnosticNotConnected => 'Niet verbonden';

  @override
  String get relayDiagnosticNoRelaysConfigured => 'Geen relays geconfigureerd';

  @override
  String get relayDiagnosticFailed => 'Mislukt';

  @override
  String get notificationSettingsTitle => 'Meldingen';

  @override
  String get notificationSettingsResetTooltip => 'Terug naar standaard';

  @override
  String get notificationSettingsDelivery => 'Bezorging';

  @override
  String get notificationSettingsDeliveryInstant => 'Direct';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      'Elke melding, zodra het gebeurt';

  @override
  String get notificationSettingsDeliverySummarized => 'Samengevat';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      'Minder pings: we bundelen likes en reposts en blijven \'s nachts stil';

  @override
  String get notificationSettingsTypes => 'Soorten meldingen';

  @override
  String get notificationSettingsLikes => 'Likes';

  @override
  String get notificationSettingsLikesSubtitle =>
      'Wanneer iemand je video\'s liket';

  @override
  String get notificationSettingsComments => 'Reacties';

  @override
  String get notificationSettingsCommentsSubtitle =>
      'Wanneer iemand op je video\'s reageert';

  @override
  String get notificationSettingsFollows => 'Volgers';

  @override
  String get notificationSettingsFollowsSubtitle => 'Wanneer iemand je volgt';

  @override
  String get notificationSettingsMentions => 'Vermeldingen';

  @override
  String get notificationSettingsMentionsSubtitle => 'Wanneer je wordt genoemd';

  @override
  String get notificationSettingsReposts => 'Reposts';

  @override
  String get notificationSettingsRepostsSubtitle =>
      'Wanneer iemand je video\'s repost';

  @override
  String get notificationSettingsNewPosts => 'Nieuwe vines';

  @override
  String get notificationSettingsNewPostsSubtitle =>
      'Wanneer iemand die je volgt post';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle =>
      'Toon activiteit van je nieuwe post op het toegangsscherm';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      'Weergaven, likes en reacties van het eerste uur van je post';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'Live Activities staan uit voor Divine in de iPhone-instellingen';

  @override
  String get notificationSettingsActions => 'Acties';

  @override
  String get notificationSettingsMarkAllAsRead => 'Alles als gelezen markeren';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle =>
      'Markeer alle meldingen als gelezen';

  @override
  String get notificationSettingsAllMarkedAsRead =>
      'Alle meldingen als gelezen gemarkeerd';

  @override
  String get notificationSettingsMarkAllAsReadFailed =>
      'Alles als gelezen markeren mislukt';

  @override
  String get notificationSettingsResetToDefaults =>
      'Instellingen teruggezet naar standaard';

  @override
  String get notificationSettingsAbout => 'Over meldingen';

  @override
  String get notificationSettingsAboutDescription =>
      'Meldingen werken via het Nostr-protocol. Realtime updates hangen af van je verbinding met Nostr-relays. Sommige meldingen kunnen vertraging hebben.';

  @override
  String get safetySettingsShowDivineHostedOnly =>
      'Alleen op Divine gehoste video\'s tonen';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      'Verberg video\'s die bij andere mediahosts staan';

  @override
  String get safetySettingsModeration => 'Moderatie';

  @override
  String get safetySettingsBlockedUsers => 'Geblokkeerde gebruikers';

  @override
  String get safetySettingsAgeVerification => 'Leeftijdsverificatie';

  @override
  String get safetySettingsAgeConfirmation =>
      'Ik bevestig dat ik 18 jaar of ouder ben';

  @override
  String get safetySettingsAgeRequired =>
      'Vereist om inhoud voor volwassenen te bekijken';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'Ontgrendelt de filters voor alcohol, tabak, drugs, grof taalgebruik en gokken. Instellingen voor NSFW-inhoud worden beheerd op divine.video.';

  @override
  String get safetySettingsAgeLockedForMinor => 'Vergrendeld voor je account';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'Je account is nog niet bevestigd, dus deze instelling staat in de wacht.';

  @override
  String get safetySettingsAgeCheckTryAgain => 'Opnieuw proberen';

  @override
  String get safetySettingsAgeCheckInProgress => 'Controleren...';

  @override
  String get safetySettingsAgeCheckFailed =>
      'Je account kan nu niet worden gecheckt. Probeer het zo nog eens.';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle =>
      'Officiële moderatieservice (standaard aan)';

  @override
  String get safetySettingsPeopleIFollow => 'Mensen die ik volg';

  @override
  String get safetySettingsPeopleIFollowSubtitle =>
      'Abonneer je op labels van mensen die je volgt';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler => 'Eigen labeler toevoegen';

  @override
  String get safetySettingsAddCustomLabelerHint => 'Voer npub in...';

  @override
  String get safetySettingsAddCustomLabelerListTitle =>
      'Eigen labeler toevoegen';

  @override
  String get safetySettingsRemoveLabeler => 'Labeler verwijderen';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle => 'Voer npub-adres in';

  @override
  String get safetySettingsNoBlockedUsers => 'Geen geblokkeerde gebruikers';

  @override
  String get safetySettingsUnblock => 'Deblokkeren';

  @override
  String get safetySettingsUserUnblocked => 'Gebruiker gedeblokkeerd';

  @override
  String get safetySettingsCancel => 'Annuleren';

  @override
  String get safetySettingsAdd => 'Toevoegen';

  @override
  String get analyticsTitle => 'Creator-statistieken';

  @override
  String get analyticsDiagnosticsTooltip => 'Diagnostiek';

  @override
  String get analyticsDiagnosticsSemanticLabel => 'Diagnostiek omschakelen';

  @override
  String get analyticsRetry => 'Opnieuw';

  @override
  String get analyticsUnableToLoad => 'Statistieken laden lukt niet.';

  @override
  String get analyticsServerUnavailable =>
      'Creator-statistieken hebben serverproblemen. Probeer het zo nog eens.';

  @override
  String get analyticsConnectionIssue =>
      'Creator-statistieken konden geen verbinding maken. Controleer je verbinding en probeer het opnieuw.';

  @override
  String get analyticsSignInRequired =>
      'Log in om creator-statistieken te bekijken.';

  @override
  String get analyticsViewDataUnavailable =>
      'Weergaven zijn nu niet beschikbaar vanuit de relay voor deze posts. Likes/reacties/reposts-metrics kloppen nog wel.';

  @override
  String get analyticsViewDataTitle => 'Weergavedata';

  @override
  String get analyticsOlderVideosMissing =>
      'Alleen je nieuwste video\'s zijn hier meegeteld. De oudere zijn niet geladen.';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return 'Bijgewerkt $time • Scores gebruiken likes, reacties, reposts en views/loops van Funnelcake als beschikbaar.';
  }

  @override
  String get analyticsVideos => 'Video\'s';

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
  String get analyticsViews => 'Weergaven';

  @override
  String get analyticsUniqueViewers => 'Unieke kijkers';

  @override
  String get analyticsInteractions => 'Interacties';

  @override
  String get analyticsEngagement => 'Betrokkenheid';

  @override
  String get analyticsFollowers => 'Volgers';

  @override
  String get analyticsAvgPerPost => 'Gem./post';

  @override
  String get analyticsInteractionMix => 'Interactiemix';

  @override
  String get analyticsLikes => 'Likes';

  @override
  String get analyticsComments => 'Reacties';

  @override
  String get analyticsReposts => 'Reposts';

  @override
  String get analyticsPerformanceHighlights => 'Prestatie-hoogtepunten';

  @override
  String get analyticsMostViewed => 'Meest bekeken';

  @override
  String get analyticsMostDiscussed => 'Meest besproken';

  @override
  String get analyticsMostReposted => 'Meest gerepost';

  @override
  String get analyticsNoVideosYet => 'Nog geen video\'s';

  @override
  String get analyticsViewDataUnavailableShort =>
      'Weergavedata niet beschikbaar';

  @override
  String analyticsViewsCount(int countValue, String count) {
    return '$count weergaven';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    return '$count reacties';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '$count reposts';
  }

  @override
  String get analyticsTopContent => 'Top-inhoud';

  @override
  String get analyticsPublishPrompt =>
      'Publiceer een paar video\'s om de ranglijst te zien.';

  @override
  String get analyticsYourSounds => 'Jouw sounds';

  @override
  String get analyticsYourSoundsExplainer =>
      'Video\'s die elk van je sounds gebruiken, sinds het begin. Meest gebruikt eerst.';

  @override
  String get analyticsYourSoundsEmpty =>
      'Nog geen sounds. Upload er een of maak je audio beschikbaar voor hergebruik, en kijk hoe ver hij komt.';

  @override
  String get analyticsEngagementRateExplainer =>
      'Rechts het % = betrokkenheidsratio (interacties gedeeld door weergaven).';

  @override
  String get analyticsEngagementRateNoViews =>
      'Betrokkenheidsratio heeft weergavedata nodig; waarden tonen N.v.t. tot er weergaven beschikbaar zijn.';

  @override
  String get analyticsEngagementLabel => 'Betrokkenheid';

  @override
  String get analyticsViewsUnavailable => 'weergaven niet beschikbaar';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '$count interacties';
  }

  @override
  String get analyticsPostAnalytics => 'Post-statistieken';

  @override
  String get analyticsOpenPost => 'Post openen';

  @override
  String get analyticsStatsOnTheirWay => 'Statistieken zijn onderweg';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Nog geen weergaven · $minutes min. online',
      one: 'Nog geen weergaven · $minutes min. online',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats =>
      'We kunnen geen statistieken voor deze post vinden';

  @override
  String get analyticsViewPost => 'Post bekijken';

  @override
  String get analyticsStopLiveActivity =>
      'Activiteit op toegangsscherm stoppen';

  @override
  String get analyticsRecentDailyInteractions =>
      'Recente dagelijkse interacties';

  @override
  String get analyticsNoActivityYet => 'Nog geen activiteit in dit bereik.';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'Interacties = likes + reacties + reposts op postdatum.';

  @override
  String get analyticsDailyBarExplainer =>
      'Balklengte is relatief tot je hoogste dag in dit venster.';

  @override
  String get analyticsAudienceSnapshot => 'Publieksoverzicht';

  @override
  String analyticsFollowersCount(String count) {
    return 'Volgers: $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return 'Volgend: $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'Publieksbron/geo/tijd-overzichten komen zodra Funnelcake publieksanalytics-endpoints toevoegt.';

  @override
  String get analyticsSocialCountsInfoLabel => 'Over je aantal volgers';

  @override
  String get analyticsSocialCountsInfoTitle => 'Over je aantal volgers';

  @override
  String get analyticsFollowerCountsBody =>
      'Je aantal volgers toont de mensen die je op Divine volgen.';

  @override
  String get analyticsSocialCountsLearnMore => 'Meer weten';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return 'Meer weten op $url';
  }

  @override
  String get analyticsRetention => 'Retentie';

  @override
  String get analyticsRetentionWithViews =>
      'Retentiecurve en kijktijd-overzicht verschijnen zodra per-seconde/per-bucket-retentie binnenkomt van Funnelcake.';

  @override
  String get analyticsRetentionWithoutViews =>
      'Retentiedata niet beschikbaar tot weergave- en kijktijd-analytics binnenkomen van Funnelcake.';

  @override
  String get analyticsDiagnostics => 'Diagnostiek';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return 'Totaal video\'s: $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return 'Met weergaven: $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return 'Zonder weergaven: $count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return 'Gehydrateerd (bulk): $count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return 'Gehydrateerd (/views): $count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return 'Bronnen: $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return 'Mislukte bronnen: $sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => 'Fixture-data gebruiken';

  @override
  String get analyticsNa => 'N.v.t.';

  @override
  String get authCreateNewAccount => 'Nieuw Divine-account aanmaken';

  @override
  String get authCreateNewAccountShort => 'Nieuw account maken';

  @override
  String get authSignInDifferentAccount => 'Inloggen met een ander account';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'Deze sleutel is al gekoppeld aan een Divine-account. Log in met je e-mailadres om het te herstellen.';

  @override
  String get authUseAnotherAccount => 'Een ander account gebruiken';

  @override
  String authContinueAs(String displayName) {
    return 'Doorgaan als $displayName';
  }

  @override
  String get authRecoveryDraftsOwner =>
      'Je concepten en clips zijn opgeslagen voor dit account';

  @override
  String get authRecoveryOtherAccountWarning =>
      'Hier inloggen verbergt die concepten en clips';

  @override
  String get authWatchClassicsAsGuest => 'Bekijk klassiekers als gast';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => 'Servicevoorwaarden';

  @override
  String get authPrivacyPolicy => 'Privacybeleid';

  @override
  String get authTermsAnd => ', en ';

  @override
  String get authSafetyStandards => 'Veiligheidsstandaarden';

  @override
  String get authAmberNotInstalled => 'Amber-app is niet geïnstalleerd';

  @override
  String get authAmberConnectionFailed => 'Verbinden met Amber mislukt';

  @override
  String get authPasswordResetSent =>
      'Als er een account bestaat met dat e-mailadres, is er een link verstuurd om je wachtwoord te resetten.';

  @override
  String get authSignInTitle => 'Inloggen';

  @override
  String get authEmailLabel => 'E-mail';

  @override
  String get authPasswordLabel => 'Wachtwoord';

  @override
  String get authConfirmPasswordLabel => 'Wachtwoord bevestigen';

  @override
  String get authEmailRequired => 'E-mail is verplicht';

  @override
  String get authEmailInvalid => 'Voer een geldig e-mailadres in';

  @override
  String get authPasswordRequired => 'Wachtwoord is verplicht';

  @override
  String get authConfirmPasswordRequired => 'Bevestig je wachtwoord';

  @override
  String get authPasswordsDoNotMatch => 'Wachtwoorden komen niet overeen';

  @override
  String get authForgotPassword => 'Wachtwoord vergeten?';

  @override
  String get authImportNostrKey => 'Nostr-sleutel importeren';

  @override
  String get authConnectSignerApp => 'Verbinden met een signer-app';

  @override
  String get authSignInWithAmber => 'Inloggen met Amber';

  @override
  String get authSignInWithBrowserExtension => 'Aanmelden met browserextensie';

  @override
  String get authNip07ConnectionFailed =>
      'Kan geen verbinding maken met je browserextensie.';

  @override
  String get authNip07ExtensionNotFound =>
      'Geen browserextensie gevonden. Installeer Alby, nos2x of een andere NIP-07-compatibele extensie.';

  @override
  String get authSignInOptionsTitle => 'Inlogopties';

  @override
  String get authInfoEmailPasswordTitle => 'E-mail & wachtwoord';

  @override
  String get authInfoEmailPasswordDescription =>
      'Log in met je Divine-account. Als je geregistreerd bent met e-mail en wachtwoord, gebruik die dan hier.';

  @override
  String get authInfoImportNostrKeyDescription =>
      'Heb je al een Nostr-identiteit? Importeer je nsec privésleutel uit een andere client.';

  @override
  String get authInfoSignerAppTitle => 'Signer-app';

  @override
  String get authInfoSignerAppDescription =>
      'Verbind met een NIP-46-compatibele remote signer zoals nsecBunker voor extra sleutelbeveiliging.';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      'Gebruik de Amber signer-app op Android om je Nostr-sleutels veilig te beheren.';

  @override
  String get authInfoBrowserExtensionTitle => 'Browserextensie';

  @override
  String get authInfoBrowserExtensionDescription =>
      'Meld je aan met een NIP-07-browserextensie zoals Alby of nos2x. Je sleutels blijven in de extensie — Divine ziet ze nooit.';

  @override
  String get authSignInErrorInvalidCredentials =>
      'Verkeerd e-mailadres of wachtwoord. Probeer het opnieuw.';

  @override
  String get authSignInErrorEmailNotVerified =>
      'Verifieer je e-mail voordat je inlogt — check je inbox voor de link.';

  @override
  String get authSignInErrorInvalidEmail =>
      'Dat lijkt geen geldig e-mailadres.';

  @override
  String get authSignInErrorNetwork =>
      'Kan de server niet bereiken. Controleer je verbinding en probeer het opnieuw.';

  @override
  String get authSignInErrorGeneric => 'Er ging iets mis. Probeer het opnieuw.';

  @override
  String get authContinueWithApple => 'Doorgaan met Apple';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple => 'Doorgaan met Google of Apple';

  @override
  String get authContinueWithGoogle => 'Doorgaan met Google';

  @override
  String get authContinueWithNostr => 'Doorgaan met Nostr';

  @override
  String get authSocialSignInUnavailable =>
      'Deze inlogoptie is niet beschikbaar op dit apparaat.';

  @override
  String get authSocialMailboxCodeTitle => 'Check je e-mail';

  @override
  String get authSocialMailboxCodeBody =>
      'We hebben je net een code gemaild om te bevestigen dat dit adres van jou is. Vul hem in om het inloggen af te ronden. Hij is 5 minuten geldig.';

  @override
  String get authSocialMailboxCodeLabel => 'Code';

  @override
  String get authSocialMailboxCodeSubmit => 'Doorgaan';

  @override
  String get authSocialMailboxCodeInvalid =>
      'Die code klopt niet of is verlopen. Controleer hem, of ga terug en begin opnieuw.';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'Er bestaat al een Divine-account met dit e-mailadres. Log in met je e-mail en wachtwoord.';

  @override
  String get authSocialSignInEmailMissing =>
      'We hebben je e-mail nodig om je account aan te maken. Deel hem bij het inloggen, of gebruik e-mail en wachtwoord.';

  @override
  String get authSocialSignInEmailNotVerified =>
      'Dit e-mailadres is nog niet geverifieerd. Verifieer het eerst bij Google of Apple en probeer het daarna opnieuw.';

  @override
  String get authSignInOptionsHintPrefix =>
      'Weet je niet meer hoe je de vorige keer inlogde? ';

  @override
  String get authSignInOptionsHintCta => 'Bekijk alle inlogopties';

  @override
  String get authCreateAccountTitle => 'Account aanmaken';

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
  String get authContinueWithEmail => 'Doorgaan met e-mail';

  @override
  String get authSkipConfirmTitle => 'Account zonder back-up';

  @override
  String get authSkipConfirmRecommendEmail =>
      'Als je dit apparaat kwijtraakt of je app- of browsergegevens wist, kun je voorgoed de toegang tot je account verliezen.';

  @override
  String get authRecoveryReminder =>
      'Zolang je toegang hebt tot dit apparaat, kun je in de instellingen een e-mailadres en wachtwoord toevoegen.';

  @override
  String get authAddEmailPassword => 'E-mail & wachtwoord toevoegen';

  @override
  String get authUseThisDeviceOnly => 'Alleen dit apparaat gebruiken';

  @override
  String get authCompleteRegistration => 'Maak je registratie af';

  @override
  String get authVerifying => 'Verifiëren...';

  @override
  String get authVerificationLinkSent =>
      'We hebben een verificatielink gestuurd naar:';

  @override
  String get authClickVerificationLink =>
      'Klik op de link in je e-mail om\nje registratie af te ronden.';

  @override
  String get authPleaseWaitVerifying =>
      'Even geduld terwijl we je e-mail verifiëren...';

  @override
  String get authWaitingForVerification => 'Wachten op verificatie';

  @override
  String get authOpenEmailApp => 'E-mail-app openen';

  @override
  String get authVerificationPinPrompt =>
      'Of voer de 6-cijferige code uit je e-mail in';

  @override
  String get authVerificationPinFieldLabel => '6-cijferige code';

  @override
  String get authVerificationPinSubmit => 'Code verifiëren';

  @override
  String get authVerificationResendPrompt => 'Niets ontvangen?';

  @override
  String get authVerificationResend => 'Opnieuw versturen';

  @override
  String authVerificationResendCooldown(String time) {
    return 'Opnieuw versturen over $time';
  }

  @override
  String get authVerificationResendFailed =>
      'We konden de e-mail niet opnieuw versturen. Probeer het opnieuw.';

  @override
  String get authVerificationResendExpired =>
      'Die aanmelding is verlopen. Begin opnieuw voor een verse code.';

  @override
  String get authVerificationResendUnavailable =>
      'Opnieuw versturen kan nu niet. Gebruik de 6-cijferige code uit de e-mail die we al hebben gestuurd.';

  @override
  String get authVerificationPollingStopped =>
      'We controleren niet meer voor je. Vul de 6-cijferige code uit je e-mail in om het inloggen af te ronden.';

  @override
  String get authWelcomeToDivine => 'Welkom bij Divine!';

  @override
  String get authEmailVerified => 'Je e-mailadres is geverifieerd.';

  @override
  String get authSigningYouIn => 'Je wordt ingelogd';

  @override
  String get authErrorTitle => 'Oei.';

  @override
  String get authVerificationFailed =>
      'We konden je e-mail niet verifiëren.\nProbeer het opnieuw.';

  @override
  String get authStartOver => 'Opnieuw beginnen';

  @override
  String get authEmailVerifiedLogin =>
      'E-mail geverifieerd! Log in om door te gaan.';

  @override
  String get authVerificationLinkExpired =>
      'Deze verificatielink is niet meer geldig.';

  @override
  String get authVerificationConnectionError =>
      'E-mail verifiëren lukt niet. Check je verbinding en probeer opnieuw.';

  @override
  String get authTryAgain => 'Opnieuw proberen';

  @override
  String get authContactSupport => 'Contact met support';

  @override
  String authCouldNotOpenEmail(String email) {
    return '$email openen lukt niet';
  }

  @override
  String get authGeneratingConnection => 'Verbinding genereren...';

  @override
  String get authConnectedAuthenticating => 'Verbonden! Authenticeren...';

  @override
  String get authConnectionTimedOut => 'Verbinding duurde te lang';

  @override
  String get authApproveConnection =>
      'Zorg dat je de verbinding in je signer-app hebt goedgekeurd.';

  @override
  String get authConnectionCancelled => 'Verbinding geannuleerd';

  @override
  String get authConnectionCancelledMessage => 'De verbinding is geannuleerd.';

  @override
  String get authConnectionFailed => 'Verbinding mislukt';

  @override
  String get authUnknownError => 'Er is een onbekende fout opgetreden.';

  @override
  String get authNostrConnectStartFailed =>
      'De signer-app is niet bereikbaar. Controleer je verbinding en probeer het opnieuw.';

  @override
  String get authNostrConnectInvalidSession =>
      'Deze verbindingslink is niet meer geldig. Start een nieuwe.';

  @override
  String get authNostrConnectSetupFailed =>
      'Bijna gelukt — we konden het inloggen niet afronden. Probeer het opnieuw.';

  @override
  String get authUrlCopied => 'URL gekopieerd naar klembord';

  @override
  String get authConnectToDivine => 'Verbinden met Divine';

  @override
  String get authPasteBunkerUrl => 'Plak bunker:// URL';

  @override
  String get authBunkerUrlHint => 'bunker:// URL';

  @override
  String get authInvalidBunkerUrl =>
      'Ongeldige bunker-URL. Moet beginnen met bunker://';

  @override
  String get authScanSignerApp => 'Scan met je\nsigner-app om te verbinden.';

  @override
  String authWaitingForConnection(int seconds) {
    return 'Wachten op verbinding... ${seconds}s';
  }

  @override
  String get authCopyUrl => 'URL kopiëren';

  @override
  String get authShare => 'Delen';

  @override
  String get authAddBunker => 'Bunker toevoegen';

  @override
  String get authCompatibleSignerApps => 'Compatibele signer-apps';

  @override
  String get authFailedToConnect => 'Verbinden mislukt';

  @override
  String get authResetPasswordTitle => 'Wachtwoord resetten';

  @override
  String get authResetPasswordSubtitle =>
      'Voer je nieuwe wachtwoord in. Minimaal 8 tekens.';

  @override
  String get authNewPasswordLabel => 'Nieuw wachtwoord';

  @override
  String get authConfirmNewPasswordLabel => 'Nieuw wachtwoord bevestigen';

  @override
  String get authPasswordTooShort => 'Wachtwoord moet minstens 8 tekens zijn';

  @override
  String get authPasswordTooWeak =>
      'Dat wachtwoord is te makkelijk te raden. Gebruik minstens 8 tekens en vermijd veelgebruikte wachtwoorden.';

  @override
  String get authPasswordResetSuccess => 'Wachtwoord gereset. Log in.';

  @override
  String get authPasswordResetFailed => 'Wachtwoord resetten mislukt';

  @override
  String get authUnexpectedError =>
      'Er is een onverwachte fout opgetreden. Probeer het opnieuw.';

  @override
  String get authUpdatePassword => 'Wachtwoord bijwerken';

  @override
  String get authSecureAccountTitle => 'Account beveiligen';

  @override
  String get authUnableToAccessKeys =>
      'Toegang tot je sleutels mislukt. Probeer het opnieuw.';

  @override
  String get authRegistrationFailed => 'Registratie mislukt';

  @override
  String get authRegistrationComplete =>
      'Registratie voltooid. Check je e-mail.';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail => 'Resetmail versturen mislukt.';

  @override
  String get authSending => 'Versturen...';

  @override
  String get authSignInButton => 'Inloggen';

  @override
  String get authVerificationErrorTimeout =>
      'Verificatie duurde te lang. Probeer opnieuw te registreren.';

  @override
  String get authVerificationErrorMissingCode =>
      'Verificatie mislukt — autorisatiecode ontbreekt.';

  @override
  String get authVerificationErrorPollFailed =>
      'Verificatie mislukt. Probeer het opnieuw.';

  @override
  String get authVerificationErrorNetworkExchange =>
      'Netwerkfout tijdens inloggen. Probeer het opnieuw.';

  @override
  String get authVerificationErrorOAuthExchange =>
      'Verificatie mislukt. Probeer opnieuw te registreren.';

  @override
  String get authVerificationErrorSignInFailed =>
      'Inloggen mislukt. Probeer handmatig in te loggen.';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'Dit e-mailadres is al geregistreerd. Log in plaats daarvan in.';

  @override
  String get authVerificationErrorPinInvalid =>
      'Die code klopt niet. Controleer hem en probeer het opnieuw.';

  @override
  String get authVerificationErrorPinExpired =>
      'Die code is verlopen. Tik op Opnieuw versturen voor een nieuwe.';

  @override
  String get authVerificationErrorPinLocked =>
      'Te veel pogingen. Tik op Opnieuw versturen voor een nieuwe code.';

  @override
  String get authVerificationErrorPinFailed =>
      'We konden die code niet verifiëren. Probeer het opnieuw.';

  @override
  String get authVerificationErrorPinUnavailable =>
      'Een code invoeren is nu niet beschikbaar. Tik op de link in je e-mail, of verstuur opnieuw voor een nieuwe.';

  @override
  String get shareSheetSave => 'Opslaan';

  @override
  String get shareSheetRemoveFromSaved => 'Verwijder bladwijzer';

  @override
  String get shareSheetSaveToGallery => 'Opslaan in galerij';

  @override
  String get shareSheetSaveWithWatermark => 'Opslaan met watermerk';

  @override
  String get dmVideoUnavailable => 'Video kon niet worden geopend';

  @override
  String get dmVideoSent => 'Video verzonden';

  @override
  String get dmVideoSendFailed => 'Video kon niet worden verzonden';

  @override
  String get dmVideoSendConnectionLost =>
      'Je verbinding viel weg tijdens het verzenden. Probeer het opnieuw.';

  @override
  String get dmDraftSendConnectionLost =>
      'Je verbinding viel weg tijdens het verzenden van het concept. Probeer het opnieuw.';

  @override
  String get dmVideoSendServerError =>
      'Onze server liep even vast. Probeer het zo opnieuw.';

  @override
  String get dmDraftSendServerError =>
      'Onze server liep even vast bij het verzenden van het concept. Probeer het zo opnieuw.';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'Deze video is te groot om te versturen. Kies er een onder de $maxMegabytes MB';
  }

  @override
  String get dmAttachClipFromLibrary => 'Clip uit je bibliotheek';

  @override
  String get dmAttachVideoFromGallery => 'Video uit je galerij';

  @override
  String get dmAttachDraftFromLibrary => 'Concept uit je bibliotheek';

  @override
  String get dmDraftPickerTitle => 'Concept toevoegen';

  @override
  String get dmComposerShowEmoji => 'Emoji tonen';

  @override
  String get dmComposerShowKeyboard => 'Toetsenbord tonen';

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
  String get dmAttachRecordVideo => 'Video opnemen';

  @override
  String get dmComposerAttachmentVideo => 'Video';

  @override
  String get dmComposerAttachmentDraft => 'Concept';

  @override
  String get dmAttachSticker => 'Sticker toevoegen';

  @override
  String get dmSticker => 'Sticker';

  @override
  String dmStickerLabel(String name) {
    return 'Sticker: $name';
  }

  @override
  String get dmShareNoticeTitle => 'De ander kan gebruiken wat je stuurt';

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
  String get dmClipChecking => 'We checken of deze clip met Divine is gefilmd…';

  @override
  String get dmClipNotVerified =>
      'We konden niet bevestigen dat dit met de Divine-camera is gefilmd, dus het staat niet bij je clips.';

  @override
  String get dmClipCheckUnavailable =>
      'Deze clip kan nu niet worden gecheckt. Probeer het zo nog eens.';

  @override
  String get dmPendingVideoWaiting => 'Wachten…';

  @override
  String get dmPendingVideoPreparing => 'Voorbereiden…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'Uploaden $percent';
  }

  @override
  String get dmPendingVideoSending => 'Versturen…';

  @override
  String get dmPendingVideoRemove => 'Verwijderen';

  @override
  String dmPendingVideoSemantics(String percent) {
    return 'Video versturen, $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics => 'Video kon niet worden verstuurd';

  @override
  String get dmClipNotVerifiedWarning =>
      'We konden niet bevestigen dat deze clip met de Divine-camera is gefilmd, dus de ander kan hem niet aan de eigen clips toevoegen.';

  @override
  String get dmClipSendAnyway => 'Toch versturen';

  @override
  String get dmClipNotVerifiedOutcome =>
      'Een clip kon niet worden bevestigd. Open de chat om hem toch te versturen.';

  @override
  String get dmPendingClipNotVerifiedSemantics => 'Clip nog niet verstuurd';

  @override
  String get dmAttachReuseNotice =>
      'Wat je stuurt, kan de ander aan de eigen clips toevoegen en posten, met vermelding van jou.';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$sent van $total clips verstuurd. De rest is niet verstuurd.',
      one: '$sent van $total clip verstuurd. De rest is niet verstuurd.',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => 'Video opslaan';

  @override
  String get shareSheetAddToClips => 'Toevoegen aan clips';

  @override
  String get shareSheetNameClipTitle => 'Geef deze clip een naam';

  @override
  String get shareSheetNameClipSubtitle =>
      'Kies een naam die je herkent in je bibliotheek.';

  @override
  String get shareSheetClipTitleLabel => 'Cliptitel';

  @override
  String get shareSheetSaveClip => 'Clip opslaan';

  @override
  String shareSheetSavedClipToClips(String title) {
    return '\"$title\" opgeslagen bij clips';
  }

  @override
  String get shareSheetUntitledClip => 'Naamloze clip';

  @override
  String get shareSheetAddToClipsFailed => 'Kon niet toevoegen aan clips';

  @override
  String get remixBlockedByCreator => 'Deze maker staat geen remixes toe.';

  @override
  String get remixConsentCheckFailed =>
      'We konden niet controleren of deze video geremixt mag worden. Probeer het opnieuw.';

  @override
  String get remixStartFailed =>
      'We konden de remix niet starten. Probeer het opnieuw.';

  @override
  String get remixNoCameraProofTitle => 'Camerabewijs ontbreekt';

  @override
  String get remixNoCameraProofBody =>
      'We hebben geen C2PA-bewijs gevonden dat deze video met de Divine-camera is gefilmd. Zonder dat bewijs kun je de video niet remixen of aan je clips toevoegen.';

  @override
  String get libraryClipNoCameraProof =>
      'We hebben geen C2PA-bewijs gevonden dat deze clip met de Divine-camera is gefilmd. Zonder dat bewijs kun je de clip niet gebruiken. De clip blijft in je bibliotheek.';

  @override
  String get libraryClipsNoCameraProof =>
      'We hebben geen C2PA-bewijs gevonden dat sommige van deze clips met de Divine-camera zijn gefilmd. We hebben ze uit je selectie gehaald. Ze blijven in je bibliotheek.';

  @override
  String get remixSettingSaveFailed =>
      'Je remixinstelling kon niet worden bijgewerkt. Probeer het opnieuw.';

  @override
  String get remixSettingAllowTitle => 'Laat anderen mijn video\'s remixen';

  @override
  String get remixSettingAllowSubtitle =>
      'Anderen kunnen je video\'s als clips in hun eigen posts gebruiken.';

  @override
  String videoMetadataClipCreditRow(String name) {
    return 'Gebruikt een clip van $name';
  }

  @override
  String get metadataRemixAction => 'Remixen';

  @override
  String get remixWebAppNudge => 'Remixen doe je in de Divine-app.';

  @override
  String get remixWebGetTheApp => 'Download de app';

  @override
  String get metadataRemixesLabel => 'Remixes';

  @override
  String get metadataReportRemix => 'Deze remix rapporteren';

  @override
  String get shareSheetAddToList => 'Toevoegen aan lijst';

  @override
  String get shareSheetCopy => 'Kopiëren';

  @override
  String get shareSheetShareVia => 'Delen via';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'Event-JSON';

  @override
  String get shareSheetEventId => 'Event-ID';

  @override
  String get shareSheetMoreActions => 'Meer acties';

  @override
  String get shareSheetCrosspost => 'Crossposten';

  @override
  String get crosspostSheetTitle => 'Deze video crossposten';

  @override
  String get crosspostSheetSubtitle =>
      'Stuur \'m naar je gekoppelde platforms. Het posten kan een paar minuten duren.';

  @override
  String get crosspostStarted =>
      'Je video wordt op de achtergrond op andere platforms geplaatst.';

  @override
  String get crosspostSubmit => 'Crossposten';

  @override
  String get crosspostStatusQueued => 'In de wachtrij';

  @override
  String get crosspostStatusUploading => 'Uploaden';

  @override
  String get crosspostStatusProcessing => 'Verwerken';

  @override
  String get crosspostStatusPosted => 'Geplaatst';

  @override
  String get crosspostStatusFailed => 'Mislukt';

  @override
  String get crosspostStatusSkipped => 'Overgeslagen';

  @override
  String get crosspostStatusNeedsReauth => 'Opnieuw verbinden nodig';

  @override
  String get crosspostViewPost => 'Post bekijken';

  @override
  String crosspostReconnectPrompt(String platform) {
    return 'Verbind $platform opnieuw in de crosspost-instellingen om te blijven posten.';
  }

  @override
  String get crosspostReconnect => 'Opnieuw verbinden';

  @override
  String get crosspostErrorNotOwner =>
      'Je kunt alleen je eigen video\'s crossposten.';

  @override
  String get crosspostErrorNotEligible =>
      'Deze video komt niet in aanmerking voor crossposting.';

  @override
  String get crosspostErrorNotConnected => 'Dat platform is niet gekoppeld.';

  @override
  String get crosspostErrorUnauthorized =>
      'Verbind je account opnieuw en probeer het nog eens.';

  @override
  String get crosspostErrorNetwork =>
      'Kan de crossposter niet bereiken. Probeer het zo opnieuw.';

  @override
  String get crosspostFailedGeneric => 'Crossposten mislukt.';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform: $reason';
  }

  @override
  String get crosspostStillWorking =>
      'Nog bezig. Je kunt dit sluiten — het posten gaat op de achtergrond door.';

  @override
  String get crosspostDone => 'Klaar';

  @override
  String get watermarkDownloadSavedToCameraRoll => 'Opgeslagen in camerarol';

  @override
  String get watermarkDownloadShare => 'Delen';

  @override
  String get watermarkDownloadDone => 'Klaar';

  @override
  String get watermarkDownloadPhotosAccessNeeded => 'Toegang tot Foto\'s nodig';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      'Om video\'s op te slaan, geef je in Instellingen toegang tot Foto\'s.';

  @override
  String get watermarkDownloadOpenSettings => 'Instellingen openen';

  @override
  String get watermarkDownloadNotNow => 'Niet nu';

  @override
  String get watermarkDownloadFailed => 'Download mislukt';

  @override
  String get watermarkDownloadDismiss => 'Sluiten';

  @override
  String get watermarkDownloadStageDownloading => 'Video downloaden';

  @override
  String get watermarkDownloadStageWatermarking => 'Watermerk toevoegen';

  @override
  String get watermarkDownloadStageSaving => 'Opslaan in camerarol';

  @override
  String get watermarkDownloadStageDownloadingDesc =>
      'Video ophalen van het netwerk...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'Het Divine-watermerk toepassen...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'De video met watermerk in je camerarol opslaan...';

  @override
  String get instagramStoryShareOpening => 'Instagram openen';

  @override
  String get instagramStoryShareFailed => 'Delen op Instagram mislukt';

  @override
  String get shareMenuBookmarks => 'Bladwijzers';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    return '$count volgsets beschikbaar';
  }

  @override
  String get peopleListsAddToList => 'Toevoegen aan lijst';

  @override
  String get peopleListsEmptyTitle => 'Nog geen lijsten';

  @override
  String get peopleListsEmptySubtitle =>
      'Maak een lijst om mensen te groeperen.';

  @override
  String get peopleListsNewListTitle => 'Nieuwe lijst';

  @override
  String get peopleListsRouteTitle => 'Personenlijst';

  @override
  String get peopleListsListNameLabel => 'Lijstnaam';

  @override
  String get peopleListsListNameHint => 'Goede vrienden';

  @override
  String get peopleListsCreateButton => 'Aanmaken';

  @override
  String get peopleListsAddPeopleTitle => 'Mensen toevoegen';

  @override
  String get peopleListsAddPeopleTooltip => 'Mensen toevoegen';

  @override
  String get peopleListsAddPeopleSemanticLabel => 'Mensen aan lijst toevoegen';

  @override
  String get peopleListsListNotFoundTitle => 'Lijst niet gevonden';

  @override
  String get peopleListsListNotFoundSubtitle =>
      'Lijst niet gevonden. Mogelijk is deze verwijderd.';

  @override
  String get peopleListsListDeletedSubtitle =>
      'Deze lijst is mogelijk verwijderd.';

  @override
  String get peopleListsNoPeopleTitle => 'Geen mensen in deze lijst';

  @override
  String get peopleListsNoPeopleSubtitle => 'Voeg mensen toe om te beginnen';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'Nog geen video\'s';

  @override
  String get peopleListsNoVideosSubtitle =>
      'Video\'s van lijstleden verschijnen hier';

  @override
  String get peopleListsFailedToLoadVideos => 'Video\'s laden mislukt';

  @override
  String get peopleListsVideoNotAvailable => 'Video niet beschikbaar';

  @override
  String get peopleListsErrorLoadingVideos => 'Fout bij laden van video\'s';

  @override
  String get peopleListsNoPeopleToAdd =>
      'Geen mensen beschikbaar om toe te voegen.';

  @override
  String peopleListsAddToListName(String name) {
    return 'Toevoegen aan $name';
  }

  @override
  String get peopleListsAddPeopleError =>
      'Kon mensen niet laden. Probeer het opnieuw.';

  @override
  String get peopleListsAddPeopleRetry => 'Opnieuw proberen';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count lijsten',
      one: 'In 1 lijst',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return '$name verwijderen?';
  }

  @override
  String get peopleListsRemoveConfirmBody =>
      'Ze worden uit deze lijst verwijderd.';

  @override
  String get peopleListsRemove => 'Verwijderen';

  @override
  String peopleListsRemovedFromList(String name) {
    return '$name verwijderd uit lijst';
  }

  @override
  String get peopleListsUndo => 'Ongedaan maken';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return 'Profiel van $name. Lang indrukken om te verwijderen.';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return 'Profiel van $name bekijken';
  }

  @override
  String get shareMenuEditVideo => 'Video bewerken';

  @override
  String get shareMenuDeleteVideo => 'Video verwijderen';

  @override
  String shareMenuVideoCount(int count) {
    return '$count video\'s';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'Hiermee wordt deze video permanent uit Divine verwijderd. Hij kan nog steeds verschijnen in Nostr-clients van derden die andere relays gebruiken.';

  @override
  String get shareMenuCancel => 'Annuleren';

  @override
  String get shareMenuDelete => 'Verwijderen';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      'Verwijderen is nog niet klaar. Probeer het zo meteen opnieuw.';

  @override
  String get shareMenuDeleteFailedNotOwner =>
      'Je kunt alleen je eigen video\'s verwijderen.';

  @override
  String get shareMenuDeleteFailedNotAuthenticated =>
      'Log opnieuw in en probeer te verwijderen.';

  @override
  String get shareMenuDeleteFailedCouldNotSign =>
      'Kon het verwijderverzoek niet ondertekenen. Probeer opnieuw.';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'De relay accepteerde dit verwijderverzoek niet. Probeer het zo nog eens.';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'De relay was niet bereikbaar. Controleer je verbinding en probeer het opnieuw.';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      'Verwijderd. Niet elke relay heeft bevestigd, dus hij kan nog in andere apps opduiken.';

  @override
  String get shareMenuDeleteFailedGeneric =>
      'Kon deze video niet verwijderen. Probeer opnieuw.';

  @override
  String get shareMenuUpdate => 'Bijwerken';

  @override
  String get shareMenuChangeCover => 'Cover wijzigen';

  @override
  String get shareMenuVideoUpdated => 'Video succesvol bijgewerkt';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count uitnodigingen voor medewerkers zijn niet verzonden.',
      one: '1 uitnodiging voor medewerker is niet verzonden.',
    );
    return 'Video bijgewerkt, maar $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated =>
      'Log opnieuw in en probeer het dan nog eens.';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      'Deze video heeft geen afspeelbare bron en kan niet worden bewerkt.';

  @override
  String get videoUpdateErrorCouldNotSign =>
      'De wijziging kon niet ondertekend worden. Probeer het opnieuw.';

  @override
  String get videoUpdateErrorPublishRejected =>
      'De relay accepteerde de wijziging niet. Probeer het zo nog eens.';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'Deze video is op een ander apparaat gewijzigd en heeft nu te veel tags of samenwerkers. Open hem opnieuw en verwijder er een paar.';

  @override
  String get videoUpdateErrorGeneric =>
      'Deze video kon niet bijgewerkt worden. Probeer het opnieuw.';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => 'Video verwijderen?';

  @override
  String get shareMenuDeleteCleanupInProgress => 'Video verwijderen…';

  @override
  String get shareMenuDeleteCleanupConfirmed => 'Video verwijderd.';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      'Video verwijderd. Het kan even duren voordat die overal verdwenen is.';

  @override
  String get shareMenuDeleteCleanupFailed =>
      'Video verwijderd. Sommige kopieën zijn mogelijk nog beschikbaar.';

  @override
  String get authSessionExpired => 'Je sessie is verlopen. Log opnieuw in.';

  @override
  String get authAccountRestoreFailed =>
      'We konden dat account niet ontgrendelen op dit apparaat. Log opnieuw in.';

  @override
  String get authSignInFailed => 'Inloggen mislukt. Probeer het opnieuw.';

  @override
  String get webAuthNotSupportedSecureMode =>
      'Webauthenticatie wordt niet ondersteund in veilige modus. Gebruik de mobiele app voor veilig sleutelbeheer.';

  @override
  String get webAuthEnterBunkerUri => 'Voer een bunker-URI in';

  @override
  String get webAuthConnectTitle => 'Verbinden met Divine';

  @override
  String get webAuthChooseMethod =>
      'Kies je voorkeursmethode voor Nostr-authenticatie';

  @override
  String get webAuthBrowserExtension => 'Browserextensie';

  @override
  String get webAuthRecommended => 'AANBEVOLEN';

  @override
  String get webAuthNsecBunker => 'nsec bunker';

  @override
  String get webAuthConnectRemoteSigner => 'Verbinden met een remote signer';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'Plakken uit klembord';

  @override
  String get webAuthConnectToBunker => 'Verbinden met Bunker';

  @override
  String get webAuthNewToNostr => 'Nieuw op Nostr?';

  @override
  String get webAuthNostrHelp =>
      'Installeer een browserextensie zoals Alby of nos2x voor de makkelijkste ervaring, of gebruik nsec bunker voor veilig remote signen.';

  @override
  String get soundsTitle => 'Geluiden';

  @override
  String get soundsSearchHint => 'Zoek geluiden...';

  @override
  String get soundsSearchResults => 'Zoekresultaten';

  @override
  String get soundsNoSoundsFound => 'Geen geluiden gevonden';

  @override
  String get soundsNoSoundsFoundDescription => 'Probeer een andere zoekterm';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count geluiden gevonden',
      one: '$count geluid gevonden',
      zero: 'Geen geluiden gevonden',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'Opgeslagen in Sounds';

  @override
  String get soundsAlreadySavedToLibrary => 'Al in Sounds';

  @override
  String get soundsSavedEmptyTitle => 'Nog geen opgeslagen sounds';

  @override
  String get soundsSavedEmptyDescription =>
      'Open het geluid van een video en tik op Opslaan om het hier te bewaren.';

  @override
  String get soundsAddSound => 'Sound toevoegen';

  @override
  String get soundsAddSoundHint => 'Importeer een bestand of neem er een op';

  @override
  String get soundsAddSharePublicly => 'Openbaar delen';

  @override
  String get soundsAddPromptDescription =>
      'Kies een audiobestand of neem een sound op. Houd het privé in Mijn sounds of deel het zodat iedereen op Divine het kan gebruiken.';

  @override
  String get soundsRecordAction => 'Sound opnemen';

  @override
  String get soundsRecordAgainAction => 'Opnieuw opnemen';

  @override
  String soundsRecordingTitle(String dateTime) {
    return 'Opname $dateTime';
  }

  @override
  String get soundsRecordPermissionBody =>
      'Geef toegang tot de microfoon om een sound op te nemen.';

  @override
  String get soundsRecordFailed => 'Opnemen is mislukt. Probeer het opnieuw.';

  @override
  String get soundsShareTitleRequiredHint =>
      'Geef je sound een titel om hem te delen.';

  @override
  String get soundsShareCoverLabel => 'Cover';

  @override
  String get soundsShareCoverDescription =>
      'Optioneel. Mensen zien hem naast je geluid als ze er een kiezen.';

  @override
  String get soundsShareCoverAdd => 'Cover toevoegen';

  @override
  String get soundsShareCoverReplace => 'Vervangen';

  @override
  String get soundsShareCoverRemove => 'Cover verwijderen';

  @override
  String get soundsShareCoverSheetTitle => 'Geluidscover';

  @override
  String get soundsImportUnsupportedFormat =>
      'Dit bestandstype wordt niet ondersteund. Probeer MP3, M4A, AAC, WAV of FLAC.';

  @override
  String get soundsImportUnreadable =>
      'Dit audiobestand kon niet worden gelezen.';

  @override
  String get soundsAddSilent =>
      'In dit geluid is niets te horen, dus het kan niet worden toegevoegd.';

  @override
  String get soundsImportAccountChanged =>
      'Je bent van account gewisseld, dus deze sound is niet toegevoegd.';

  @override
  String get soundsRemoveSavedSound => 'Sound verwijderen';

  @override
  String get savedSoundSaveAction => 'Opslaan';

  @override
  String get savedSoundPausePreviewAction => 'Voorbeeld pauzeren';

  @override
  String get savedSoundResumePreviewAction => 'Voorbeeld hervatten';

  @override
  String get savedSoundDetailsSheetTitle => 'Geluidsdetails';

  @override
  String get savedSoundRemoveConfirmTitle => 'Dit geluid verwijderen?';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'Het verdwijnt uit je bibliotheek, maar je kunt het opnieuw opslaan vanuit elke video die het gebruikt.';

  @override
  String get soundsRemovedFromLibrary => 'Verwijderd uit Sounds';

  @override
  String get soundsSaveFailed =>
      'Dat geluid kon niet worden opgeslagen. Probeer het opnieuw.';

  @override
  String get soundsRemoveFailed =>
      'Dat geluid kon niet worden verwijderd. Probeer het opnieuw.';

  @override
  String get soundSyncStatusFailed =>
      'Je sounds konden niet worden gesynchroniseerd. We proberen het opnieuw.';

  @override
  String get soundSyncStatusLocked =>
      'Je gesynchroniseerde bibliotheek kan op dit apparaat niet worden ontgrendeld.';

  @override
  String get profileTitle => 'Profiel';

  @override
  String get profileMoreOptions => 'Meer opties';

  @override
  String profileBlockedUser(String name) {
    return '$name geblokkeerd';
  }

  @override
  String profileUnblockedUser(String name) {
    return '$name gedeblokkeerd';
  }

  @override
  String profileUnfollowedUser(String name) {
    return '$name ontvolgd';
  }

  @override
  String get profileVideosLoadFailedTitle =>
      'Je video\'s konden niet worden geladen';

  @override
  String get profileVideosLoadFailedOtherTitle =>
      'Video\'s konden niet worden geladen';

  @override
  String get profileVideosLoadFailedSubtitle =>
      'Controleer je verbinding en probeer het opnieuw.';

  @override
  String get profileVideosLoadFailedRetry => 'Opnieuw proberen';

  @override
  String get profileFeedLoadMoreError =>
      'Meer video\'s konden niet worden geladen. Trek omlaag om te vernieuwen.';

  @override
  String get notificationsTabAll => 'Alles';

  @override
  String get notificationsTabLikes => 'Likes';

  @override
  String get notificationsTabComments => 'Reacties';

  @override
  String get notificationsTabFollows => 'Volgers';

  @override
  String get notificationsTabReposts => 'Reposts';

  @override
  String get notificationsFailedToLoad => 'Meldingen laden mislukt';

  @override
  String get notificationsRetry => 'Opnieuw';

  @override
  String get notificationsRefreshError =>
      'Vernieuwen mislukt — toont beschikbare items';

  @override
  String get notificationsUnreadPrefix => 'Ongelezen melding';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ongelezen meldingen',
      one: '1 ongelezen melding',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return 'Profiel van $displayName bekijken';
  }

  @override
  String get notificationsViewProfilesSemanticLabel => 'Profielen bekijken';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return 'Videominiatuur van $title';
  }

  @override
  String get notificationsVideoThumbnail => 'Videominiatuur';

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
  String get notificationsVideoUnavailable => 'Video niet beschikbaar';

  @override
  String get feedFailedToLoadVideos => 'Video\'s laden mislukt';

  @override
  String get feedRetry => 'Opnieuw';

  @override
  String get feedNoFollowedUsers =>
      'Geen gevolgde gebruikers.\nVolg iemand om hun video\'s hier te zien.';

  @override
  String get feedModeForYou => 'Voor jou';

  @override
  String get feedModeNew => 'Nieuw';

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
  String get feedModeFollowing => 'Volgend';

  @override
  String get feedModeClassics => 'Klassiekers';

  @override
  String feedModeSemanticLabel(String label) {
    return 'Feedmodus: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return 'Video-auteur: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => 'Avatar van maker';

  @override
  String get userAvatarLabel => 'Profielavatar';

  @override
  String userAvatarNamedLabel(String name) {
    return 'Avatar van $name';
  }

  @override
  String get feedFilteredTitle => 'Geen video\'s meer om te tonen';

  @override
  String get feedHiddenCamera =>
      'Je ziet alleen video\'s waarvan we konden bevestigen dat ze met een camera zijn opgenomen. Bij deze video\'s lukte dat niet.';

  @override
  String get feedHiddenHost =>
      'Je ziet alleen video\'s die Divine host. Deze video\'s worden ergens anders gehost.';

  @override
  String get feedHiddenShape =>
      'Je ziet alleen vierkante video\'s. Deze video\'s hebben een ander formaat.';

  @override
  String get feedHiddenLabels =>
      'Content- en veiligheidsfilters hebben hier video\'s verborgen.';

  @override
  String get feedHiddenBlocked =>
      'Door blokkeringen of dempingen zijn hier video\'s verborgen.';

  @override
  String get feedHiddenUnavailable =>
      'Deze video\'s zijn niet meer beschikbaar of kunnen niet op dit apparaat worden afgespeeld. Probeer een andere feed.';

  @override
  String get feedReviewSettings => 'Instellingen bekijken';

  @override
  String get feedForYouEmpty =>
      'Je Voor jou-feed is leeg.\nVerken video\'s en volg makers om hem vorm te geven.';

  @override
  String get feedFollowingNothingNew =>
      'Niets nieuws van mensen die je volgt.\nVind meer makers die je leuk vindt en volg ze.';

  @override
  String get feedFollowingAllSeen =>
      'Je bent helemaal bij.\nJe hebt alle video\'s gezien van mensen die je volgt.';

  @override
  String get feedFollowingShowSeen => 'Opnieuw bekijken';

  @override
  String get feedLatestEmpty =>
      'Nog geen nieuwe video\'s.\nKom binnenkort terug.';

  @override
  String get feedClassicEmpty => 'Nog geen klassiekers.\nKom binnenkort terug.';

  @override
  String get feedExploreVideos => 'Video\'s verkennen';

  @override
  String get feedLoadingMore => 'Meer video\'s laden…';

  @override
  String get feedRefreshed => 'Feed vernieuwd';

  @override
  String get uploadUploadingVideo => 'Video uploaden';

  @override
  String get postPublishConfirmationTitle => 'Gepubliceerd op je profiel';

  @override
  String get postPublishConfirmationView => 'Bekijken';

  @override
  String get postPublishConfirmationShare => 'Delen';

  @override
  String get postPublishConfirmationThumbnailLabel =>
      'Miniatuur van de video die je zojuist hebt gepubliceerd';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return 'Deze loop ook naar $platforms sturen?';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return 'Eén keer posten, ook verschijnen op $platform.';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return 'Gaat automatisch naar $platforms.';
  }

  @override
  String get userSearchNoResults => 'Geen gebruikers gevonden';

  @override
  String get userPickerFilterByNameHint => 'Filteren op naam...';

  @override
  String get userPickerSearchByNameHint => 'Zoeken op naam...';

  @override
  String get userPickerClearSearchSemantics => 'Zoekopdracht wissen';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$name al toegevoegd';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return 'Selecteer $name';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return '$name verwijderen';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'Je crew is daarbuiten';

  @override
  String get userPickerEmptyFollowListBody =>
      'Volg mensen met wie je klikt. Als ze je terugvolgen, kunnen jullie samenwerken.';

  @override
  String get userPickerGoBack => 'Ga terug';

  @override
  String get userPickerTypeNameToSearch => 'Typ een naam om te zoeken';

  @override
  String get userPickerUnavailable =>
      'Zoeken naar gebruikers is niet beschikbaar. Probeer het later opnieuw.';

  @override
  String get userPickerSearchFailedTryAgain =>
      'Zoeken is mislukt. Probeer het opnieuw.';

  @override
  String get forgotPasswordTitle => 'Wachtwoord resetten';

  @override
  String get forgotPasswordDescription =>
      'Voer je e-mailadres in en we sturen je een link om je wachtwoord te resetten.';

  @override
  String get forgotPasswordEmailLabel => 'E-mailadres';

  @override
  String get forgotPasswordCancel => 'Annuleren';

  @override
  String get forgotPasswordSendLink => 'Resetlink e-mailen';

  @override
  String get ageVerificationContentWarning => 'Inhoudswaarschuwing';

  @override
  String get ageVerificationTitle => 'Leeftijdsverificatie';

  @override
  String get ageVerificationAdultDescription =>
      'Deze inhoud is gemarkeerd als mogelijk materiaal voor volwassenen. Je moet 18 of ouder zijn om het te bekijken.';

  @override
  String get ageVerificationCreationDescription =>
      'Om de camera te gebruiken en inhoud te maken moet je minstens 16 zijn.';

  @override
  String get ageVerificationAdultQuestion => 'Ben je 18 jaar of ouder?';

  @override
  String get ageVerificationCreationQuestion => 'Ben je 16 jaar of ouder?';

  @override
  String get ageVerificationNo => 'Nee';

  @override
  String get ageVerificationYes => 'Ja';

  @override
  String get navHome => 'Home';

  @override
  String get navExplore => 'Ontdekken';

  @override
  String get navInbox => 'Inbox';

  @override
  String get navProfile => 'Profiel';

  @override
  String get navProfileLongPressHint => 'melden dat er een bug is';

  @override
  String get navMyProfile => 'Mijn profiel';

  @override
  String get navNotifications => 'Meldingen';

  @override
  String get navOpenCamera => 'Camera openen';

  @override
  String get navExploreClassics => 'Klassiekers';

  @override
  String get navExploreTrending => 'Trending';

  @override
  String get navExploreForYou => 'Voor jou';

  @override
  String get navExploreLists => 'Lijsten';

  @override
  String get routeErrorTitle => 'Fout';

  @override
  String get routeInvalidHashtag => 'Ongeldige hashtag';

  @override
  String get routeInvalidConversationId => 'Ongeldige gesprek-ID';

  @override
  String get routeInvalidRequestId => 'Ongeldige verzoek-ID';

  @override
  String get routeInvalidListId => 'Ongeldige lijst-ID';

  @override
  String get routeInvalidUserId => 'Ongeldige gebruikers-ID';

  @override
  String get routeInvalidVideoId => 'Ongeldige video-ID';

  @override
  String get routeInvalidSoundId => 'Ongeldige geluid-ID';

  @override
  String get routeInvalidQuestion => 'Ongeldige vraaglink';

  @override
  String get routeInvalidCategory => 'Ongeldige categorie';

  @override
  String get routeNoVideosToDisplay => 'Geen video\'s om weer te geven';

  @override
  String get routeGoHome => 'Naar home';

  @override
  String get routeInvalidProfileId => 'Ongeldige profiel-ID';

  @override
  String get routeUnknownPath => 'Die pagina zit niet in de app.';

  @override
  String get routeDefaultListName => 'Lijst';

  @override
  String get supportTitle => 'Supportcentrum';

  @override
  String get supportContactSupport => 'Contact met support';

  @override
  String get supportAppealEmailSubject => 'Bezwaar tegen accountbesluit';

  @override
  String get supportAppealEmailBody =>
      'Willen jullie de beslissing over mijn account herzien?\n\nMijn gebruikersnaam (optioneel)\n\nWat er is gebeurd';

  @override
  String get supportContactSupportSubtitle =>
      'Start een gesprek of bekijk eerdere berichten';

  @override
  String get supportReportBug => 'Bug melden';

  @override
  String get supportReportBugSubtitle => 'Technische problemen met de app';

  @override
  String get supportRequestFeature => 'Functie aanvragen';

  @override
  String get supportRequestFeatureSubtitle =>
      'Stel een verbetering of nieuwe functie voor';

  @override
  String get supportSaveLogs => 'Logs opslaan';

  @override
  String get supportSaveLogsSubtitle =>
      'Exporteer logs naar bestand om handmatig te versturen';

  @override
  String get supportClearLogs => 'Logs wissen';

  @override
  String get supportClearLogsSubtitle =>
      'Wis vastgelegde logs en begin opnieuw';

  @override
  String get supportClearLogsConfirmTitle => 'Vastgelegde logs wissen?';

  @override
  String get supportClearLogsConfirmButton => 'Wissen';

  @override
  String get supportLogsCleared => 'Logs gewist';

  @override
  String get supportFaq => 'Veelgestelde vragen';

  @override
  String get supportFaqSubtitle => 'Veelgestelde vragen & antwoorden';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle =>
      'Ouders en tieners helpen gezonde online gewoonten op te bouwen';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle => 'Hoe we accounts per leeftijd behandelen';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle =>
      'Leer over verificatie en authenticiteit';

  @override
  String get supportLoginRequired =>
      'Log in om contact op te nemen met support';

  @override
  String get supportExportingLogs => 'Logs exporteren...';

  @override
  String get supportExportLogsFailed => 'Logs exporteren mislukt';

  @override
  String get supportNoLogsToExport =>
      'Nog geen logs — ze beginnen bij elke appstart opnieuw. Doe na wat het probleem veroorzaakte en kom dan terug zonder de app opnieuw te starten.';

  @override
  String get supportExportLogsUnconfirmed =>
      'Logs doorgegeven. Kijk in de app waarmee je ze hebt gedeeld.';

  @override
  String supportLogsSavedTo(String path) {
    return 'Logs opgeslagen in $path';
  }

  @override
  String get supportRevealLogsAction => 'Tonen in map';

  @override
  String get supportCouldNotOpenMessages => 'Supportberichten openen mislukt';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return '$pageName openen mislukt';
  }

  @override
  String get reportWhyReporting => 'Waarom meld je deze inhoud?';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Divine handelt binnen 24 uur op meldingen van inhoud door de inhoud te verwijderen en de gebruiker die de schendende inhoud plaatste eruit te zetten.';

  @override
  String get reportPrivateNotice =>
      'Deze melding gaat privé naar het moderatieteam van Divine. Ze wordt niet openbaar geplaatst.';

  @override
  String get reportIncludeMessageTitle => 'Dit bericht meesturen';

  @override
  String get reportIncludeMessageDescription =>
      'Het moderatieteam van Divine krijgt het te zien. Het blijft privé en wordt niet openbaar geplaatst.';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'Dit bericht is te lang om mee te sturen. Vink ‘$optionTitle’ uit en probeer het opnieuw.';
  }

  @override
  String get reportDetailsTooLong =>
      'Je details zijn te lang om te versturen. Maak ze korter en probeer het opnieuw.';

  @override
  String get reportBlockUser => 'Deze gebruiker blokkeren';

  @override
  String get reportCancel => 'Annuleren';

  @override
  String get reportSubmit => 'Melden';

  @override
  String get reportSelectReason =>
      'Selecteer een reden om deze inhoud te melden';

  @override
  String get reportOtherRequiresDetails =>
      'Beschrijf het probleem als je Overig kiest';

  @override
  String get reportDetailsRequired => 'Beschrijf het probleem';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      'Alleen tekst — je kunt hier geen foto\'s of GIF\'s toevoegen.';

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
  String get reportReasonSpam => 'Spam of ongewenste inhoud';

  @override
  String get reportReasonSpamSubtitle => 'Ongewenste of repetitieve content';

  @override
  String get reportReasonImpersonation => 'Identiteitsmisbruik';

  @override
  String get reportReasonImpersonationSubtitle =>
      'Doet zich voor als iemand anders';

  @override
  String get reportReasonHarassment => 'Intimidatie, pesten of bedreigingen';

  @override
  String get reportReasonHarassmentSubtitle =>
      'Schadelijke en ongewenste reacties of vermeldingen';

  @override
  String get reportReasonViolence => 'Gewelddadige of extremistische inhoud';

  @override
  String get reportReasonViolenceSubtitle =>
      'Gewelddadige, extremistische of schadelijke content';

  @override
  String get reportReasonSexualContent =>
      'Seksuele inhoud of inhoud voor volwassenen';

  @override
  String get reportReasonSexualContentSubtitle =>
      'Naaktheid, porno of expliciete content';

  @override
  String get reportReasonCopyright => 'Auteursrechtschending';

  @override
  String get reportReasonCopyrightSubtitle =>
      'Ongeoorloofd gebruik van intellectueel eigendom';

  @override
  String get reportReasonFalseInfo => 'Valse informatie';

  @override
  String get reportReasonFalseInfoSubtitle =>
      'Misleidende of onware beweringen';

  @override
  String get reportReasonChildSafety => 'Schending van kinderveiligheid';

  @override
  String get reportReasonChildSafetySubtitle =>
      'Algemene zorgen over de veiligheid van minderjarigen';

  @override
  String get reportReasonCsam => 'Seksueel kindermisbruik';

  @override
  String get reportReasonCsamSubtitle =>
      'Content die seksueel misbruik van minderjarigen toont';

  @override
  String get reportReasonUnderageUser => 'Gebruiker lijkt jonger dan 16';

  @override
  String get reportReasonUnderageUserSubtitle =>
      'Accounthouder lijkt minderjarig';

  @override
  String get reportReasonAiGenerated => 'AI-gegenereerde inhoud';

  @override
  String get reportReasonAiGeneratedSubtitle =>
      'Vermoedelijk door AI gegenereerde content';

  @override
  String get reportReasonOther => 'Andere beleidsschending';

  @override
  String get reportReasonOtherSubtitle =>
      'Overtredingen die hierboven niet staan';

  @override
  String get reportFailed => 'Inhoud melden mislukt. Probeer het opnieuw.';

  @override
  String get reportReceivedTitle => 'Melding opgeslagen';

  @override
  String get reportReceivedThankYou =>
      'Bedankt dat je helpt Divine veilig te houden.';

  @override
  String get reportReceivedReviewNotice =>
      'We versturen die automatisch zodra je verbinding hebt. Ons team bekijkt je melding en onderneemt passende actie. Je kunt updates ontvangen via directe berichten.';

  @override
  String get reportContactModeration => 'Stuur het moderatieteam een bericht';

  @override
  String get reportLearnMoreAt => 'Meer info op';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => 'Sluiten';

  @override
  String listVideoCount(int count) {
    return '$count video\'s';
  }

  @override
  String listByAuthor(String name) {
    return 'door $name';
  }

  @override
  String get listDone => 'Klaar';

  @override
  String get listErrorLoading => 'Fout bij laden van lijsten';

  @override
  String get listCreateNewList => 'Nieuwe lijst maken';

  @override
  String get listTypeSheetTitle => 'Nieuwe lijst';

  @override
  String get listTypeVideoList => 'Videolijst';

  @override
  String get listTypePeopleList => 'Personenlijst';

  @override
  String get listNewPeopleList => 'Nieuwe personenlijst';

  @override
  String get listNameLabel => 'Lijstnaam';

  @override
  String get listDescriptionLabel => 'Beschrijving (optioneel)';

  @override
  String get listPrivateListSubtitle =>
      'Video\'s blijven privé. Naam, beschrijving, tags en omslag blijven zichtbaar.';

  @override
  String get listVisibilityPublic => 'Openbaar';

  @override
  String get listVisibilityPrivate => 'Privé';

  @override
  String get profileListsEmpty =>
      'Nog geen lijsten. Maak er een voor de loops die je bij elkaar wilt houden.';

  @override
  String get seriesCoverLabel => 'Cover';

  @override
  String get seriesCoverPickerTitle => 'Kies een cover';

  @override
  String get seriesEditInfoAction => 'Serie-info bewerken';

  @override
  String get seriesNameLabel => 'Serienaam';

  @override
  String get seriesMakePublicSubtitle => 'Laat anderen deze serie zien';

  @override
  String get seriesSaveVideoAction => 'Opslaan als één video';

  @override
  String get seriesSaveVideoBody =>
      'Al je afleveringen achter elkaar, in één video.';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return 'Er zijn nu maar $available van de $total afleveringen beschikbaar. De andere komen niet in de video.';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'Afleveringen downloaden: $done van $total';
  }

  @override
  String get seriesSaveVideoJoining => 'Je afleveringen worden samengevoegd';

  @override
  String get seriesSaveVideoKeepOpen => 'Houd Divine open tot het klaar is.';

  @override
  String get seriesSaveVideoDownloadFailed =>
      'Niet alle afleveringen konden worden gedownload. Controleer je verbinding en probeer het opnieuw.';

  @override
  String get seriesSaveVideoFailed =>
      'Je serie als één video opslaan is mislukt. Probeer het opnieuw.';

  @override
  String get seriesEditVideoAction => 'Bewerken voor het opslaan';

  @override
  String get seriesEditVideoPreparing => 'Je afleveringen worden voorbereid';

  @override
  String get seriesEditVideoFailed =>
      'Je serie openen in de editor is mislukt. Probeer het opnieuw.';

  @override
  String get seriesDeleteAction => 'Serie verwijderen';

  @override
  String get seriesDeleteConfirmTitle => 'Serie verwijderen?';

  @override
  String get seriesDeleteConfirmBody =>
      'Hiermee wordt de serie van de relays verwijderd. Video\'s in de serie worden niet verwijderd.';

  @override
  String get seriesDeleteFailed => 'Serie verwijderen mislukt';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      'Als je opslaat, verdwijnt je gekozen cover. Alleen jij kunt de lijst met afleveringen zien. Naam, beschrijving en tags blijven zichtbaar.';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      'Als je opslaat, verdwijnt je gekozen cover. De lijst met afleveringen wordt versleuteld zodat alleen jij die kunt zien. Naam, beschrijving en tags blijven zichtbaar, en al gedeelde kopieën kunnen blijven bestaan.';

  @override
  String get seriesEditTitle => 'Serie bewerken';

  @override
  String get listEditTitle => 'Lijst bewerken';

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
  String get listShareButton => 'Delen';

  @override
  String get listManageButton => 'Beheren';

  @override
  String get peopleListsManagePeopleButton => 'Mensen beheren';

  @override
  String get listShareFailed =>
      'Kon deze lijst niet delen. Probeer het opnieuw.';

  @override
  String get listSave => 'Opslaan';

  @override
  String get listContinue => 'Doorgaan';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed =>
      'Kon deze lijst niet bijwerken. Probeer het opnieuw.';

  @override
  String get listMakePrivateTitle => 'Deze lijst privé maken?';

  @override
  String get listMakePrivateWarning =>
      'De video\'s worden versleuteld, zodat alleen jij ze kunt zien. Naam, beschrijving, tags en omslag blijven zichtbaar, en al gedeelde kopieën kunnen blijven bestaan.';

  @override
  String get listMakePublicTitle => 'Deze lijst openbaar maken?';

  @override
  String get listMakePublicWarning =>
      'Iedereen met de link kan deze lijst en de video\'s erin zien.';

  @override
  String listShareSubject(String name) {
    return '$name op Divine';
  }

  @override
  String get listCreate => 'Maken';

  @override
  String get listCreateFailed => 'Lijst maken mislukt';

  @override
  String get keyManagementTitle => 'Nostr-sleutels';

  @override
  String get keyManagementWhatAreKeys => 'Wat zijn Nostr-sleutels?';

  @override
  String get keyManagementExplanation =>
      'Je Nostr-identiteit is een cryptografisch sleutelpaar:\n\n• Je publieke sleutel (npub) is als je gebruikersnaam — deel hem gerust\n• Je privésleutel (nsec) is als je wachtwoord — houd hem geheim!\n\nJe nsec geeft je toegang tot je account in elke Nostr-app.';

  @override
  String get keyManagementImportTitle => 'Bestaande sleutel importeren';

  @override
  String get keyManagementImportSubtitle =>
      'Heb je al een Nostr-account? Plak je privésleutel (nsec) om er hier toegang toe te krijgen.';

  @override
  String get keyManagementImportButton => 'Sleutel importeren';

  @override
  String get keyManagementImportWarning => 'Dit vervangt je huidige sleutel!';

  @override
  String get keyManagementBackupTitle => 'Maak een back-up van je sleutel';

  @override
  String get keyManagementBackupSubtitle =>
      'Sla je privésleutel (nsec) op om je account in andere Nostr-apps te gebruiken.';

  @override
  String get keyManagementCopyNsec => 'Mijn privésleutel kopiëren (nsec)';

  @override
  String get keyManagementNeverShare => 'Deel je nsec nooit met iemand!';

  @override
  String get keyManagementKeycastRemoteSigning =>
      'Je sleutel staat bij de inlogservice van Divine, niet op dit apparaat. Bevestig je wachtwoord en we halen hem op.';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      'Je sleutel wordt bewaard door de inlogservice van Divine. Voer het wachtwoord van je account in en we halen hem op.';

  @override
  String get keyManagementKeycastCopyKey => 'Sleutel kopiëren';

  @override
  String get keyManagementKeycastCopyBlocked =>
      'Je apparaat blokkeerde het kopiëren, dus je sleutel is niet op het klembord beland.';

  @override
  String get keyManagementKeycastWrongPassword =>
      'Dat wachtwoord klopt niet. Probeer het opnieuw.';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      'Te veel pogingen. Sluit dit en begin opnieuw.';

  @override
  String get keyManagementKeycastRateLimited =>
      'Te veel sleutelverzoeken. Wacht een paar minuten en probeer het opnieuw.';

  @override
  String get keyManagementKeycastSignInAgain =>
      'Je sessie is verlopen. Meld je opnieuw aan om je sleutel te kopiëren.';

  @override
  String get keyManagementKeycastEmailUnverified =>
      'Bevestig je e-mailadres voordat je je sleutel kopieert.';

  @override
  String get keyManagementKeycastDenied =>
      'Divine beheert de sleutels van dit account, dus ze kunnen hier niet worden gekopieerd.';

  @override
  String get keyManagementKeycastNoKey =>
      'Voor dit account staat geen sleutel geregistreerd.';

  @override
  String get keyManagementKeycastGenericFailure =>
      'De inlogservice was niet bereikbaar. Probeer het opnieuw.';

  @override
  String get keyManagementRestrictedTitle =>
      'Je sleutels worden beheerd door Divine';

  @override
  String get keyManagementRestrictedBody =>
      'Om je account veilig te houden zijn sleutelback-up en het importeren van een andere sleutel hier niet beschikbaar.';

  @override
  String get keyManagementPasteKey => 'Plak je privésleutel';

  @override
  String get keyManagementInvalidFormat =>
      'Ongeldig sleutelformaat. Moet beginnen met \"nsec1\"';

  @override
  String get keyManagementConfirmImportTitle => 'Deze sleutel importeren?';

  @override
  String get keyManagementConfirmImportBody =>
      'Dit vervangt je huidige identiteit door de geïmporteerde.\n\nJe huidige sleutel is weg tenzij je eerst een back-up hebt gemaakt.';

  @override
  String get keyManagementImportConfirm => 'Importeren';

  @override
  String get keyManagementImportSuccess => 'Sleutel succesvol geïmporteerd!';

  @override
  String get keyManagementImportFailed =>
      'Sleutel importeren mislukt. Probeer het opnieuw.';

  @override
  String get keyManagementExportSuccess =>
      'Privésleutel gekopieerd naar klembord!\n\nBewaar hem ergens veilig.';

  @override
  String get keyManagementExportFailed =>
      'Sleutel exporteren mislukt. Probeer het opnieuw.';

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
  String get keyManagementYourPublicKeyLabel => 'Je publieke sleutel (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => 'Publieke sleutel kopiëren';

  @override
  String get keyManagementPublicKeyCopied => 'Publieke sleutel gekopieerd';

  @override
  String get saveOriginalSavedToCameraRoll => 'Opgeslagen in camerarol';

  @override
  String get saveOriginalShare => 'Delen';

  @override
  String get saveOriginalDone => 'Klaar';

  @override
  String get saveOriginalPhotosAccessNeeded => 'Toegang tot Foto\'s nodig';

  @override
  String get saveOriginalPhotosAccessMessage =>
      'Om video\'s op te slaan, geef je in Instellingen toegang tot Foto\'s.';

  @override
  String get saveOriginalOpenSettings => 'Instellingen openen';

  @override
  String get saveOriginalNotNow => 'Niet nu';

  @override
  String get saveOriginalDownloadFailed => 'Download mislukt';

  @override
  String get saveOriginalDismiss => 'Sluiten';

  @override
  String get saveOriginalDownloadingVideo => 'Video downloaden';

  @override
  String get saveOriginalSavingToCameraRoll => 'Opslaan in camerarol';

  @override
  String get saveOriginalFetchingVideo => 'Video ophalen van het netwerk...';

  @override
  String get saveOriginalSavingVideo =>
      'Originele video in je camerarol opslaan...';

  @override
  String get soundTitle => 'Geluid';

  @override
  String get soundOriginalSound => 'Origineel geluid';

  @override
  String get soundSourceVideo => 'Bronvideo';

  @override
  String get soundNoVideosYet => 'Nog geen video\'s';

  @override
  String get soundBeFirstToUse => 'Wees de eerste die dit geluid gebruikt!';

  @override
  String get soundFailedToLoadVideos => 'Video\'s laden mislukt';

  @override
  String get soundRetry => 'Opnieuw';

  @override
  String get soundVideosUnavailable => 'Video\'s niet beschikbaar';

  @override
  String get soundCouldNotLoadDetails => 'Videodetails laden mislukt';

  @override
  String get soundPreview => 'Voorbeluisteren';

  @override
  String get soundStop => 'Stoppen';

  @override
  String get soundUseSound => 'Geluid gebruiken';

  @override
  String get soundNoVideoCount => 'Nog geen video\'s';

  @override
  String get soundOneVideo => '1 video';

  @override
  String soundVideoCount(int count) {
    return '$count video\'s';
  }

  @override
  String get soundUnableToPreview =>
      'Geluid voorbeluisteren lukt niet — geen audio beschikbaar';

  @override
  String get soundPreviewFailed =>
      'Voorbeluistering afspelen mislukt. Probeer het opnieuw.';

  @override
  String get soundViewSource => 'Bron bekijken';

  @override
  String get soundCreditEdited => 'bewerkt';

  @override
  String get soundCloseTooltip => 'Sluiten';

  @override
  String get legalTitle => 'Juridisch';

  @override
  String get legalTermsOfService => 'Servicevoorwaarden';

  @override
  String get legalTermsOfServiceSubtitle => 'Gebruiksvoorwaarden en -condities';

  @override
  String get legalPrivacyPolicy => 'Privacybeleid';

  @override
  String get legalPrivacyPolicySubtitle => 'Hoe we met je data omgaan';

  @override
  String get legalSafetyStandards => 'Veiligheidsstandaarden';

  @override
  String get legalSafetyStandardsSubtitle =>
      'Communityrichtlijnen en veiligheid';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => 'Auteursrecht- en verwijderbeleid';

  @override
  String get legalOpenSourceLicenses => 'Open source-licenties';

  @override
  String get legalOpenSourceLicensesSubtitle =>
      'Attributies van externe packages';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return '$pageName openen mislukt';
  }

  @override
  String get categoryAction => 'Actie';

  @override
  String get categoryAdventure => 'Avontuur';

  @override
  String get categoryAnimals => 'Dieren';

  @override
  String get categoryAnimation => 'Animatie';

  @override
  String get categoryArchitecture => 'Architectuur';

  @override
  String get categoryArt => 'Kunst';

  @override
  String get categoryAutomotive => 'Auto\'s';

  @override
  String get categoryAwardShow => 'Awardshow';

  @override
  String get categoryAwards => 'Awards';

  @override
  String get categoryBaseball => 'Honkbal';

  @override
  String get categoryBasketball => 'Basketbal';

  @override
  String get categoryBeauty => 'Beauty';

  @override
  String get categoryBeverage => 'Drank';

  @override
  String get categoryCars => 'Auto\'s';

  @override
  String get categoryCelebration => 'Feest';

  @override
  String get categoryCelebrities => 'Beroemdheden';

  @override
  String get categoryCelebrity => 'Beroemdheid';

  @override
  String get categoryCityscape => 'Stadsgezicht';

  @override
  String get categoryComedy => 'Comedy';

  @override
  String get categoryConcert => 'Concert';

  @override
  String get categoryCooking => 'Koken';

  @override
  String get categoryCostume => 'Kostuum';

  @override
  String get categoryCrafts => 'Knutselen';

  @override
  String get categoryCrime => 'Misdaad';

  @override
  String get categoryCulture => 'Cultuur';

  @override
  String get categoryDance => 'Dans';

  @override
  String get categoryDiy => 'Zelf doen';

  @override
  String get categoryDrama => 'Drama';

  @override
  String get categoryEducation => 'Onderwijs';

  @override
  String get categoryEmotional => 'Emotioneel';

  @override
  String get categoryEmotions => 'Emoties';

  @override
  String get categoryEntertainment => 'Entertainment';

  @override
  String get categoryEvent => 'Event';

  @override
  String get categoryFamily => 'Familie';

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
  String get categoryFitness => 'Fitness';

  @override
  String get categoryFood => 'Eten';

  @override
  String get categoryFootball => 'Football';

  @override
  String get categoryFurniture => 'Meubels';

  @override
  String get categoryGaming => 'Gaming';

  @override
  String get categoryGolf => 'Golf';

  @override
  String get categoryGrooming => 'Verzorging';

  @override
  String get categoryGuitar => 'Gitaar';

  @override
  String get categoryHalloween => 'Halloween';

  @override
  String get categoryHealth => 'Gezondheid';

  @override
  String get categoryHockey => 'Hockey';

  @override
  String get categoryHoliday => 'Vakantie';

  @override
  String get categoryHome => 'Thuis';

  @override
  String get categoryHomeImprovement => 'Klussen';

  @override
  String get categoryHorror => 'Horror';

  @override
  String get categoryHospital => 'Ziekenhuis';

  @override
  String get categoryHumor => 'Humor';

  @override
  String get categoryInteriorDesign => 'Interieur';

  @override
  String get categoryInterview => 'Interview';

  @override
  String get categoryKids => 'Kids';

  @override
  String get categoryLifestyle => 'Lifestyle';

  @override
  String get categoryMagic => 'Magie';

  @override
  String get categoryMakeup => 'Make-up';

  @override
  String get categoryMedical => 'Medisch';

  @override
  String get categoryMusic => 'Muziek';

  @override
  String get categoryMystery => 'Mysterie';

  @override
  String get categoryNature => 'Natuur';

  @override
  String get categoryNews => 'Nieuws';

  @override
  String get categoryOutdoor => 'Buiten';

  @override
  String get categoryParty => 'Feest';

  @override
  String get categoryPeople => 'Mensen';

  @override
  String get categoryPerformance => 'Optreden';

  @override
  String get categoryPets => 'Huisdieren';

  @override
  String get categoryPolitics => 'Politiek';

  @override
  String get categoryPrank => 'Grap';

  @override
  String get categoryPranks => 'Grappen';

  @override
  String get categoryRealityShow => 'Realityshow';

  @override
  String get categoryRelationship => 'Relatie';

  @override
  String get categoryRelationships => 'Relaties';

  @override
  String get categoryRomance => 'Romantiek';

  @override
  String get categorySchool => 'School';

  @override
  String get categoryScienceFiction => 'Sciencefiction';

  @override
  String get categorySelfie => 'Selfie';

  @override
  String get categoryShopping => 'Winkelen';

  @override
  String get categorySkateboarding => 'Skateboarden';

  @override
  String get categorySkincare => 'Huidverzorging';

  @override
  String get categorySoccer => 'Voetbal';

  @override
  String get categorySocialGathering => 'Samenkomst';

  @override
  String get categorySocialMedia => 'Social media';

  @override
  String get categorySports => 'Sport';

  @override
  String get categoryTalkShow => 'Talkshow';

  @override
  String get categoryTech => 'Tech';

  @override
  String get categoryTechnology => 'Technologie';

  @override
  String get categoryTelevision => 'Televisie';

  @override
  String get categoryToys => 'Speelgoed';

  @override
  String get categoryTransportation => 'Vervoer';

  @override
  String get categoryTravel => 'Reizen';

  @override
  String get categoryUrban => 'Urban';

  @override
  String get categoryViolence => 'Geweld';

  @override
  String get categoryVlog => 'Vlog';

  @override
  String get categoryVlogging => 'Vloggen';

  @override
  String get categoryWrestling => 'Worstelen';

  @override
  String get profileSetupUploadStaged =>
      'Geüpload — tik op Opslaan om toe te passen';

  @override
  String inboxBlockedUser(String displayName) {
    return '$displayName geblokkeerd';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return '$displayName gedeblokkeerd';
  }

  @override
  String get inboxRemovedConversation => 'Gesprek verwijderd';

  @override
  String get inboxRestorePausedTitle => 'Sommige chats zijn nog niet hersteld';

  @override
  String get conversationRestorePausedTitle => 'Deze chat is nog niet hersteld';

  @override
  String get inboxRestoreRetryAction => 'Opnieuw proberen';

  @override
  String get inboxRestoringMessages => 'Je berichten worden hersteld…';

  @override
  String get inboxEmptyTitle => 'Nog geen berichten';

  @override
  String get inboxEmptySubtitle => 'Die +-knop bijt niet.';

  @override
  String get inboxLoadErrorTitle => 'Berichten zijn niet geladen';

  @override
  String get inboxLoadErrorSubtitle =>
      'Check je verbinding en probeer het opnieuw.';

  @override
  String get inboxFilterAll => 'Alles';

  @override
  String get inboxFilterUnread => 'Ongelezen';

  @override
  String get dmBlockedThreadTitle => 'Je hebt dit account geblokkeerd';

  @override
  String get dmBlockedThreadBody =>
      'Berichten blijven hier staan zodat je ze kunt lezen of er een screenshot van kunt maken. Deblokkeer om te reageren.';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return 'Je hebt $name geblokkeerd';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Je hebt hier $count mensen geblokkeerd',
      one: 'Je hebt hier $count persoon geblokkeerd',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'Berichten blijven hier staan zodat je ze kunt lezen of er een screenshot van kunt maken. Deblokkeer via hun profiel om te reageren.';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hun berichten zijn hier verborgen. Ze zien nog steeds wat je stuurt.',
      one: 'De berichten van deze persoon zijn hier verborgen. Die ziet nog steeds wat je stuurt.',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nieuwe chat starten zonder hen',
      one: 'Nieuwe chat zonder deze persoon',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => 'Verborgen bericht';

  @override
  String get dmHiddenMessageShowAction => 'Tonen';

  @override
  String get dmUnresolvedThreadTitle => 'Dit gesprek kon niet worden geladen';

  @override
  String get dmUnresolvedThreadBody =>
      'Ga terug en open het opnieuw. Je kunt reageren zodra het geladen is.';

  @override
  String get inboxFilterBlocked => 'Geblokkeerd';

  @override
  String get inboxBlockedEmptyTitle => 'Geen geblokkeerde chats';

  @override
  String get inboxBlockedEmptySubtitle =>
      'Accounts die je blokkeert verschijnen hier.';

  @override
  String get inboxBlockedNoMessages => 'Geen berichten';

  @override
  String get inboxUnreadEmptyTitle => 'Je bent helemaal bij';

  @override
  String get inboxUnreadEmptySubtitle =>
      'Geen ongelezen berichten op dit moment.';

  @override
  String get inboxSearchHint => 'Berichten zoeken';

  @override
  String get inboxSupportRowTitle => 'Divine-moderatie';

  @override
  String get inboxSupportRowSubtitle =>
      'Bugs, moderatie, accountzaken — we luisteren.';

  @override
  String get inboxSearchEmptyTitle => 'Geen resultaten';

  @override
  String get inboxSearchEmptySubtitle =>
      'Probeer een andere naam of een ander woord.';

  @override
  String inboxActionReport(String displayName) {
    return '$displayName rapporteren';
  }

  @override
  String inboxActionBlock(String displayName) {
    return '$displayName blokkeren';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return '$displayName deblokkeren';
  }

  @override
  String get inboxActionRemove => 'Gesprek verwijderen';

  @override
  String get inboxRemoveConfirmTitle => 'Gesprek verwijderen?';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return 'Hiermee verwijder je je gesprek met $displayName uit je inbox. Als deze persoon je weer een bericht stuurt, begint er een nieuw gesprek.';
  }

  @override
  String get inboxRemoveConfirmConfirm => 'Verwijderen';

  @override
  String get inboxCollabInviteCardTitle => 'Uitnodiging om samen te werken';

  @override
  String get inboxCollabInviteCardUntitledVideo => 'Video zonder titel';

  @override
  String get clickableTextViewVideoLink => 'Video bekijken';

  @override
  String get messageExternalLinkDialogTitle => 'Externe link openen?';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'Deze link gaat naar een externe site en is mogelijk niet veilig:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => 'Openen';

  @override
  String get inboxCollabInviteCoPostButton => 'Samen plaatsen';

  @override
  String get inboxCollabInviteNotMineButton => 'Niet van mij';

  @override
  String get inboxCollabInvitePreviewTitle =>
      'Uitnodiging om samen te plaatsen';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return 'Uitnodiging om samen te plaatsen van $displayName';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      'Samen plaatsen voegt deze video als samenwerking toe aan je tijdlijn.';

  @override
  String get inboxCollabInviteAcceptedStatus => 'Geaccepteerd';

  @override
  String get inboxCollabInviteIgnoredStatus => 'Genegeerd';

  @override
  String get inboxCollabInviteAcceptError =>
      'Accepteren is niet gelukt. Probeer het opnieuw.';

  @override
  String get inboxCollabInviteSentStatus => 'Uitnodiging verzonden';

  @override
  String get inboxSharedVideoPreview => 'Heeft een video gedeeld';

  @override
  String get inboxFileMessageFile => 'Bestand';

  @override
  String get inboxFileMessagePhoto => 'Foto';

  @override
  String get inboxFileMessageUnopenable => 'Divine kan dit nog niet openen.';

  @override
  String get inboxFilePreviewFile => 'Heeft een bestand gestuurd';

  @override
  String get inboxFilePreviewPhoto => 'Heeft een foto gestuurd';

  @override
  String get inboxFilePreviewVideo => 'Heeft een video gestuurd';

  @override
  String get inboxFilePreviewAudio => 'Heeft een audiobericht gestuurd';

  @override
  String get inboxVoiceMessageLabel => 'Spraakbericht';

  @override
  String get inboxVoiceMessagePlay => 'Spraakbericht afspelen';

  @override
  String get inboxVoiceMessagePause => 'Spraakbericht pauzeren';

  @override
  String get inboxVoiceMessageLoading => 'Spraakbericht wordt geladen';

  @override
  String get inboxVoiceMessagePosition => 'Positie in het spraakbericht';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$position van $duration';
  }

  @override
  String get inboxVoiceMessageFailed =>
      'Dit spraakbericht kon niet worden geladen. Tik op afspelen om het opnieuw te proberen.';

  @override
  String get inboxVoiceMessageGone =>
      'Dit spraakbericht is niet meer beschikbaar.';

  @override
  String get inboxVoiceMessageUnplayable =>
      'Dit spraakbericht kan hier niet worden afgespeeld.';

  @override
  String get inboxConversationCollabInvitePreview =>
      'Uitnodiging om samen te werken';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return 'Je bent uitgenodigd om samen te werken aan $title: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return 'Je bent uitgenodigd om samen te werken aan een video: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count samenwerkingsuitnodigingen zijn niet verzonden.',
      one: '1 samenwerkingsuitnodiging is niet verzonden.',
    );
    return 'Video geplaatst, maar $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      'We konden niet zien met wie dit gesprek is. Open het opnieuw vanuit je inbox.';

  @override
  String get dmSendBlockedMessage =>
      'Je kunt alleen officiële Divine-accounts een bericht sturen';

  @override
  String get dmSendBlockedRetiredMessage =>
      'Niemand leest dit gesprek. Stuur in plaats daarvan een bericht naar Divine Moderation.';

  @override
  String get dmDeleteRefusedMessage =>
      'Verwijderen voor iedereen is niet gelukt.';

  @override
  String get dmDeleteRefusedDetails =>
      'Sommige mensen kunnen dit bericht mogelijk nog zien.';

  @override
  String get dmRetiredThreadClosedTitle => 'Dit gesprek is gesloten.';

  @override
  String get dmFormerModerationAccountName => 'Voormalig moderatieaccount';

  @override
  String get dmNoteToSelfName => 'Ik';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'Deze melding van Divine Moderation kan niet worden verwijderd.';

  @override
  String get dmRetiredThreadClosedBody =>
      'We hebben Divine Moderation naar een nieuw account verplaatst. Dit account leest niemand meer.';

  @override
  String get dmRetiredThreadOpenSupport =>
      'Bericht sturen naar Divine Moderation';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'Bericht kon niet worden verzonden';

  @override
  String get dmResendFailedMessage => 'Kon nog steeds niet worden verzonden';

  @override
  String get dmSendFailedSubtitle =>
      'Verstuur het nu opnieuw, of stop met proberen.';

  @override
  String get dmSendFailedRetry => 'Opnieuw';

  @override
  String get dmSendPartialMessage =>
      'Verzonden, maar niet gesynchroniseerd met je andere apparaten';

  @override
  String get dmConversationLoadError => 'Berichten konden niet worden geladen';

  @override
  String get dmConversationTyping => 'Aan het typen…';

  @override
  String get dmMessageInputHint => 'Zeg iets…';

  @override
  String get dmMessageBubbleSentHint => 'Verzonden bericht';

  @override
  String get dmMessageBubbleReceivedHint => 'Ontvangen bericht';

  @override
  String get dmMessageBubbleLongPressHint => 'Berichtacties';

  @override
  String get dmMessageBubbleFailedTapHint =>
      'Bericht opnieuw verzenden of verwijderen';

  @override
  String get dmMessageActionCopyText => 'Tekst kopiëren';

  @override
  String get dmMessageActionCopyVideoUrl => 'Video-URL kopiëren';

  @override
  String get dmMessageActionDeleteForEveryone => 'Voor iedereen verwijderen';

  @override
  String get dmMessageActionReport => 'Melden';

  @override
  String get dmMessageActionRetrySend => 'Opnieuw sturen';

  @override
  String get dmMessageActionCancelSend => 'Stoppen met proberen';

  @override
  String get dmReactionAddCustomA11yLabel => 'Eigen emoji-reactie toevoegen';

  @override
  String dmReelReplyComposerHint(String name) {
    return 'Bericht aan $name…';
  }

  @override
  String get dmReelReplyComposerHintSelf => 'Jezelf beantwoorden…';

  @override
  String get dmReelReplyComposerSemanticLabel => 'Reageer op deze reel';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'Heeft je vraag beantwoord: $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return 'Je hebt geantwoord: $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => 'Antwoord met een video';

  @override
  String get dmReelReplyViewChat => 'Chat bekijken';

  @override
  String get dmReelReplySentAnnouncement => 'Antwoord verzonden';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return 'Gereageerd met $emoji';
  }

  @override
  String get dmReelReplyFailed => 'Verzenden mislukt';

  @override
  String get dmReelReplyUnverified => 'Verzenden niet bevestigd';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'Jouw reactie: $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$name reageerde met $emoji';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'Reactie versturen: $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return 'Je reactie $emoji kon niet worden verstuurd. Dubbeltik om het opnieuw te proberen';
  }

  @override
  String get dmReactionChipRetryAnnouncement => 'Reactie opnieuw proberen';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      'Voltooi eerst het verwijderen van je vorige reactie voordat je een andere toevoegt.';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'Reacties';

  @override
  String get dmReactionsViewA11yLabel => 'Bekijk wie heeft gereageerd';

  @override
  String get dmReactionRemoveAction => 'Verwijderen';

  @override
  String get dmReactionRetryAction => 'Opnieuw proberen';

  @override
  String get dmFormatBold => 'Vet';

  @override
  String get dmFormatItalic => 'Cursief';

  @override
  String get dmFormatStrikethrough => 'Doorgestreept';

  @override
  String get dmFormatCode => 'Code';

  @override
  String get dmStatusFailed => 'Versturen mislukt';

  @override
  String get dmStatusNotSentToEveryone => 'Niet naar iedereen verstuurd';

  @override
  String get dmStatusNotSent => 'Niet verstuurd';

  @override
  String get inboxConversationActionsSheetLabel => 'Gespreksacties';

  @override
  String inboxConversationTileLabel(String displayName) {
    return 'Gesprek met $displayName';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return 'Ongelezen, Gesprek met $displayName';
  }

  @override
  String get inboxConversationTileLongPressHint => 'Gespreksacties tonen';

  @override
  String get exploreSearchHint => 'Zoeken...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '$count video\'s';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'Abonnement bijwerken mislukt. Probeer het opnieuw.';

  @override
  String get curatedListEmptyTitle => 'Geen video\'s in deze lijst';

  @override
  String get curatedListEmptySubtitle => 'Voeg wat video\'s toe om te beginnen';

  @override
  String get curatedListLoadingVideos => 'Video\'s laden...';

  @override
  String get curatedListFailedToLoad => 'Lijst laden mislukt';

  @override
  String get curatedListVideoNotAvailable => 'Video niet beschikbaar';

  @override
  String get curatedListActionsTooltip => 'Lijstacties';

  @override
  String get curatedListDeleteConfirmTitle => 'Lijst verwijderen?';

  @override
  String get curatedListDeleteConfirmBody =>
      'Hiermee wordt de lijst van de relays verwijderd. Video\'s in de lijst worden niet verwijderd.';

  @override
  String get curatedListDeletedSnack => 'Lijst verwijderd';

  @override
  String get curatedListDeleteFailed => 'Lijst verwijderen mislukt';

  @override
  String get peopleListsActionsTooltip => 'Lijstacties';

  @override
  String get listDeleteAction => 'Lijst verwijderen';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => 'Lijst verwijderen?';

  @override
  String get peopleListsDeleteConfirmBody =>
      'Hiermee wordt de lijst voor iedereen verwijderd. De mensen erin worden niet ontvolgd.';

  @override
  String get peopleListsDeleteFailed => 'Lijst verwijderen mislukt';

  @override
  String get commonRetry => 'Opnieuw proberen';

  @override
  String get commonSomethingWentWrong => 'Er ging iets mis';

  @override
  String get commonDelete => 'Verwijderen';

  @override
  String get commonCancel => 'Annuleren';

  @override
  String get commonBack => 'Terug';

  @override
  String get commonReload => 'Opnieuw laden';

  @override
  String get commonClose => 'Sluiten';

  @override
  String get commonNotNow => 'Niet nu';

  @override
  String get commonLoading => 'Laden';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'Kan de cover niet bijwerken. Probeer het opnieuw.';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement => 'Omslag bijgewerkt';

  @override
  String get videoMetadataC2paMissingTitle =>
      'Plaatsen zonder content credentials?';

  @override
  String get videoMetadataC2paMissingBody =>
      'We konden geen content credentials aan deze video toevoegen. Genereer opnieuw om het nog eens te proberen, of plaats hem zo.';

  @override
  String get videoMetadataC2paMissingNote =>
      'Content credentials hebben een internetverbinding nodig.';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'De dienst voor contentcredentials gaf geen antwoord. Het ligt niet aan je verbinding.';

  @override
  String get videoMetadataC2paMissingRegenerate => 'Opnieuw genereren';

  @override
  String get videoMetadataC2paMissingSkip => 'Overslaan';

  @override
  String get videoMetadataC2paUnavailableTitle =>
      'Geen content credentials in deze versie';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'Deze versie van Divine kan geen content credentials in je video\'s insluiten. Je kunt ze nog steeds gewoon plaatsen.';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'Installeer Divine via Zapstore of Google Play om content credentials toe te voegen.';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'Installeer Divine via de App Store om content credentials toe te voegen.';

  @override
  String get videoMetadataAnimatedStickersMissingTitle =>
      'Animatie niet gedownload';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return 'We konden de animatie voor $names niet downloaden. Probeer het opnieuw of ga verder met de statische versie.';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill =>
      'Statische versie gebruiken';

  @override
  String get videoMetadataLooksMissingTitle => 'Effect niet gedownload';

  @override
  String get videoMetadataLooksMissingBody =>
      'We konden een effect in deze video niet downloaden. Probeer het opnieuw of ga verder zonder.';

  @override
  String get videoMetadataLooksMissingLeaveOut => 'Verdergaan zonder effect';

  @override
  String get videoMetadataGenerationFailed => 'Genereren mislukt';

  @override
  String get videoMetadataTags => 'Tags';

  @override
  String get videoMetadataExpiration => 'Vervaldatum';

  @override
  String get videoMetadataExpirationNotExpire => 'Verloopt niet';

  @override
  String get videoMetadataExpirationOneDay => '1 dag';

  @override
  String get videoMetadataExpirationOneWeek => '1 week';

  @override
  String get videoMetadataExpirationOneMonth => '1 maand';

  @override
  String get videoMetadataExpirationOneYear => '1 jaar';

  @override
  String get videoMetadataExpirationOneDecade => '1 decennium';

  @override
  String get videoMetadataContentWarnings => 'Inhoudswaarschuwingen';

  @override
  String get videoEditorStickers => 'Stickers';

  @override
  String get trendingTitle => 'Trending';

  @override
  String get libraryDeleteConfirm => 'Verwijderen';

  @override
  String get libraryWebUnavailableHeadline =>
      'Bibliotheek is beschikbaar in de mobiele app';

  @override
  String get libraryWebUnavailableDescription =>
      'Concepten en clips worden op je apparaat opgeslagen. Open Divine op je telefoon om ze te beheren.';

  @override
  String get librarySeriesGuideTitle => 'Hoe series werken';

  @override
  String get librarySeriesIntro =>
      'Een serie is een verzameling van je video’s die anderen op volgorde kunnen bekijken.';

  @override
  String get librarySeriesVisibility =>
      'De naam en beschrijving van je serie zijn al openbaar voordat je de eerste aflevering toevoegt.';

  @override
  String get librarySeriesAddHelp =>
      'Kies de video’s die je al hebt geplaatst in de volgorde waarin je ze wilt laten afspelen. Als je een video naar een andere serie verplaatst, verdwijnt die uit de eerste serie.';

  @override
  String get librarySeriesPostHelp =>
      'Kies een serie bij ‘Berichtdetails’. Een concept wordt pas een aflevering als je het plaatst.';

  @override
  String get librarySeriesManageHelp =>
      'Tik op een serie om de details te bewerken. Als je een aflevering uit een serie haalt, blijft de video op je profiel staan.';

  @override
  String get librarySeriesOrderHelp =>
      'Versleep de zes stippen naast een aflevering om die te verplaatsen. Tik daarna op het vinkje om je wijzigingen op te slaan. De eerste video is aflevering 1.';

  @override
  String get librarySeriesSignIn => 'Log in om series te maken en te beheren.';

  @override
  String get librarySeriesEdit => 'Serie bewerken';

  @override
  String get libraryNoDraftsForSeries => 'Geen concepten om toe te voegen';

  @override
  String get librarySeriesAddDrafts => 'Concepten toevoegen';

  @override
  String get libraryTabDrafts => 'Concepten';

  @override
  String get libraryTabClips => 'Clips';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => 'Van anderen';

  @override
  String get libraryScheduledSectionTitle => 'Gepland';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return 'Gaat online $time';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'Wacht op server';

  @override
  String get libraryScheduledBadgeFailed => 'Niet geplaatst';

  @override
  String get libraryScheduledBadgeUploading => 'Uploaden';

  @override
  String get libraryScheduledRemoteTitle => 'Gepland op een ander apparaat';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return 'Meer acties voor $title';
  }

  @override
  String get libraryScheduledActionReschedule => 'Tijd wijzigen';

  @override
  String get libraryScheduledActionPublishNow => 'Nu plaatsen';

  @override
  String get libraryScheduledActionRetry => 'Opnieuw proberen';

  @override
  String get libraryScheduledActionCancel => 'Post annuleren';

  @override
  String get libraryScheduledCancelTitle => 'Deze post annuleren?';

  @override
  String get libraryScheduledCancelMessage =>
      'Hij gaat terug naar je concepten. Er wordt niets geplaatst.';

  @override
  String get libraryScheduledCancelConfirm => 'Ja, annuleren';

  @override
  String get libraryScheduledCancelKeep => 'Laten staan';

  @override
  String get libraryScheduledCancelledSnackbar =>
      'Geannuleerd. Hij staat weer bij je concepten.';

  @override
  String get libraryScheduledRescheduledSnackbar =>
      'Verplaatst naar de nieuwe tijd.';

  @override
  String get libraryScheduledPublishedNowSnackbar => 'Geplaatst.';

  @override
  String get libraryScheduledRetryQueuedSnackbar => 'We proberen het opnieuw.';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar =>
      'Te laat, die is al online.';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'Relay niet bereikbaar. Probeer het zo nog eens.';

  @override
  String get libraryScheduledActionFailedSnackbar =>
      'Dat werkte niet. Probeer het opnieuw.';

  @override
  String get libraryDeleteSelectedClipsTooltip =>
      'Geselecteerde clips verwijderen';

  @override
  String get libraryCloseSemanticLabel => 'Bibliotheek sluiten';

  @override
  String get libraryStopSelectingClipsSemanticLabel =>
      'Stoppen met clips selecteren';

  @override
  String get librarySelectClipsSemanticLabel => 'Clips selecteren';

  @override
  String get libraryGridSizeLabel => 'Rastergrootte';

  @override
  String get libraryDisplayOptionsLabel => 'Sortering en rastergrootte';

  @override
  String get libraryMoreActionsSemanticLabel => 'Meer bibliotheekacties';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kolommen',
      one: '1 kolom',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'Selecteren';

  @override
  String get librarySortNewestCreation => 'Nieuwst aangemaakt';

  @override
  String get librarySortOldestCreation => 'Oudst aangemaakt';

  @override
  String get librarySortLongestClip => 'Langste clip';

  @override
  String get librarySortShortestClip => 'Kortste clip';

  @override
  String get librarySortSquareFirst => 'Vierkant eerst';

  @override
  String get librarySortVerticalFirst => 'Verticaal eerst';

  @override
  String get libraryDeleteClipsWarning =>
      'Dit kan niet ongedaan worden gemaakt.';

  @override
  String get libraryPreparingVideo => 'Video voorbereiden...';

  @override
  String libraryCreateVideo(int count) {
    return 'Video maken ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips',
      one: '1 clip',
    );
    return '$_temp0 opgeslagen in $destination';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return '$successCount opgeslagen, $failureCount mislukt';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return 'Opslaan bij $destination mislukt';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return 'Toestemming geweigerd voor $destination';
  }

  @override
  String get libraryGalleryImportLabel => 'Clips uit je galerij toevoegen';

  @override
  String get libraryGalleryImportExplainerTitle => 'Haal je clips terug';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'Je kunt alleen clips terughalen die je met de Divine-camera hebt gefilmd. We controleren ze eerst allemaal met C2PA, zodat er niets anders bij je clips komt.';

  @override
  String get libraryGalleryImportExplainerButton => 'Clips kiezen';

  @override
  String get libraryGalleryImportTitle => 'Toevoegen uit galerij';

  @override
  String get libraryGalleryImportItemWaiting => 'Wacht…';

  @override
  String get libraryGalleryImportItemChecking => 'Bezig met checken…';

  @override
  String get libraryGalleryImportItemAdded => 'Toegevoegd aan je clips';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary =>
      'Staat al bij je clips';

  @override
  String get libraryGalleryImportItemNotVerified =>
      'Kon niet bevestigen dat dit met Divine is gefilmd';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      'Kan nu niet worden gecheckt. Probeer het later nog eens.';

  @override
  String get libraryGalleryImportDone => 'Klaar';

  @override
  String get librarySaveSelectedClipsTooltip =>
      'Geselecteerde clips opslaan in je galerij';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count clips zijn zonder bewijs opgeslagen, dus die kunnen niet terug naar je clips.',
      one: '1 clip is zonder bewijs opgeslagen, dus die kan niet terug naar je clips.',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => 'Details';

  @override
  String get libraryGallerySaveWarningTitle => 'Zonder bewijs opgeslagen';

  @override
  String get libraryGallerySaveWarningIntro =>
      'Alleen clips met bewijs dat ze met Divine zijn gefilmd, kunnen terugkomen uit je galerij. De kopieën van deze clips zijn zonder dat bewijs opgeslagen.';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'Het bewijs kon nu niet worden toegevoegd, misschien omdat je offline was. Probeer het nog eens om een kopie met bewijs op te slaan.';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'Stopmotionclips bestaan uit foto\'s, en die kunnen geen bewijs dragen.';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'Deze versie van Divine kan geen bewijs aan clips toevoegen.';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'Deze clip heeft geen bewijs, en Divine kan het achteraf niet toevoegen.';

  @override
  String get libraryGallerySaveWarningSavedWithProof => 'Opgeslagen met bewijs';

  @override
  String get libraryGallerySaveSigning =>
      'Bewijs wordt aan je clips toegevoegd…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Clip $current van $total wordt opgeslagen…',
      one: 'Je clip wordt opgeslagen…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips verwijderd',
      one: '1 clip verwijderd',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => 'Ongedaan maken';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: 'Wordt over $daysLeft dagen automatisch verwijderd',
      one: 'Wordt morgen automatisch verwijderd',
      zero: 'Wordt vandaag automatisch verwijderd',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts =>
      'Concepten konden niet worden geladen';

  @override
  String get libraryCouldNotLoadClips => 'Clips konden niet worden geladen';

  @override
  String get libraryOpenErrorDescription =>
      'Er ging iets mis bij het openen van je bibliotheek. Probeer het opnieuw.';

  @override
  String get libraryNoDraftsYetTitle => 'Nog geen concepten';

  @override
  String get libraryNoDraftsYetSubtitle =>
      'Video\'\'s die je als concept opslaat, verschijnen hier';

  @override
  String get libraryNoSavedClipsTitle => 'Nog geen opgeslagen clips';

  @override
  String get libraryNoSavedClipsSubtitle =>
      'Clips van anderen die je opslaat, verschijnen hier.';

  @override
  String get libraryNoClipsYetTitle => 'Nog geen clips';

  @override
  String get libraryNoClipsYetSubtitle =>
      'Je opgenomen videoclips verschijnen hier';

  @override
  String get libraryDraftDeletedSnackbar => 'Concept verwijderd';

  @override
  String get libraryDraftDeleteFailedSnackbar => 'Concept verwijderen mislukt';

  @override
  String get libraryDraftDuplicatedSnackbar => 'Concept gedupliceerd';

  @override
  String get libraryDraftDuplicateFailedSnackbar =>
      'Concept dupliceren mislukt';

  @override
  String get libraryDraftInProgressBadge => 'Bezig';

  @override
  String get libraryDraftActionPost => 'Plaatsen';

  @override
  String get libraryDraftActionEdit => 'Bewerken';

  @override
  String get libraryDraftActionDuplicate => 'Dupliceren';

  @override
  String get libraryDraftActionConvertToClip => 'Omzetten naar clip';

  @override
  String get libraryDraftConvertingToClip => 'Omzetten naar clip...';

  @override
  String get libraryDraftConvertedToClipSnackbar => 'Concept omgezet naar clip';

  @override
  String get libraryDraftConvertToClipFailedSnackbar =>
      'Concept omzetten mislukt';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'De tekst en stickers van dit concept konden niet worden voorbereid. Open het in de editor en probeer het opnieuw.';

  @override
  String get libraryDraftActionShare => 'Concept delen';

  @override
  String libraryDraftShareConfirm(String name) {
    return 'Een bewerkbaar concept naar $name sturen?';
  }

  @override
  String get libraryDraftShareNotice =>
      'Je deelt de originele clips en de bewerkingsgeschiedenis. De ontvanger kan zien wat je hebt weggeknipt en kan de eigen kopie bewerken, plaatsen of terugsturen.';

  @override
  String get libraryDraftShareFailed =>
      'Het concept kon niet worden verstuurd.';

  @override
  String get libraryDraftShareTooLarge =>
      'Het concept is te groot om te versturen.';

  @override
  String get dmSharedDraft => 'Gedeeld concept';

  @override
  String get dmOpenDraft => 'Importeren en bewerken';

  @override
  String get dmDraftImportFailed => 'Het concept kon niet worden geïmporteerd.';

  @override
  String get libraryDraftSent => 'Concept verstuurd';

  @override
  String get libraryDraftActionDelete => 'Concept verwijderen';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title (kopie $number)';
  }

  @override
  String get libraryDeleteDraftTitle => 'Concept verwijderen';

  @override
  String libraryDeleteDraftMessage(String title) {
    return 'Weet je zeker dat je \"$title\" wilt verwijderen?';
  }

  @override
  String get libraryDeleteClipTitle => 'Clip verwijderen';

  @override
  String get libraryDeleteClipMessage =>
      'Weet je zeker dat je deze clip wilt verwijderen?';

  @override
  String get libraryDeleteClipTrashNote =>
      'De clip gaat eerst naar de prullenbak, dus je kunt hem nog terugzetten.';

  @override
  String libraryClipDuration(String seconds) {
    return '${seconds}s';
  }

  @override
  String get libraryRecordVideo => 'Video opnemen';

  @override
  String videoClipSemanticLabel(String duration) {
    return 'Videoclip, $duration seconden';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'Gearchiveerd. $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'Nog niet in je galerij. $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'In je galerij zonder content credentials. $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'Stop-motionclip, $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return 'Geselecteerd, nummer $position';
  }

  @override
  String get videoClipSemanticValueNotSelected => 'Niet geselecteerd';

  @override
  String get videoClipSemanticHintDisabled => 'Uitgeschakeld';

  @override
  String get videoClipSemanticHintSelect => 'Tik om te selecteren';

  @override
  String get videoClipSemanticHintDeselect => 'Tik om te deselecteren';

  @override
  String get videoClipSemanticHintPreview => 'Tik voor voorbeeld';

  @override
  String get routerInvalidCreator => 'Ongeldige maker';

  @override
  String get routerInvalidHashtagRoute => 'Ongeldige hashtagroute';

  @override
  String get categoryGalleryCouldNotLoadVideos =>
      'Video\'s konden niet worden geladen';

  @override
  String get categoryGalleryNoVideosInCategory =>
      'Geen video\'s in deze categorie';

  @override
  String get categoryGallerySortOptionsLabel => 'Sorteeropties categorie';

  @override
  String get categoryGallerySortHot => 'Populair';

  @override
  String get categoryGallerySortNew => 'Nieuw';

  @override
  String get categoryGallerySortClassic => 'Klassiek';

  @override
  String get categoryGallerySortForYou => 'Voor jou';

  @override
  String get categoriesCouldNotLoadCategories =>
      'Categorieën konden niet worden geladen';

  @override
  String get categoriesNoCategoriesAvailable => 'Geen categorieën beschikbaar';

  @override
  String get notificationsEmptyTitle => 'Nog geen activiteit';

  @override
  String get notificationsEmptySubtitle =>
      'Wanneer mensen reageren op je inhoud, zie je het hier';

  @override
  String get appsPermissionsTitle => 'Integratierechten';

  @override
  String get appsPermissionsRevoke => 'Intrekken';

  @override
  String get appsPermissionsEmptyTitle => 'Geen opgeslagen integratierechten';

  @override
  String get appsPermissionsEmptySubtitle =>
      'Goedgekeurde integraties verschijnen hier nadat je een toegangsgoedkeuring onthoudt.';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appName vraagt jouw goedkeuring';
  }

  @override
  String get nostrAppPermissionDescription =>
      'Deze app vraagt toegang via Divine\'s gecontroleerde sandbox.';

  @override
  String get nostrAppPermissionOrigin => 'Oorsprong';

  @override
  String get nostrAppPermissionMethod => 'Methode';

  @override
  String get nostrAppPermissionCapability => 'Bevoegdheid';

  @override
  String get nostrAppPermissionEventKind => 'Event-kind';

  @override
  String get nostrAppPermissionAllow => 'Toestaan';

  @override
  String get appsDetailDefaultTitle => 'Geïntegreerde app';

  @override
  String get appsDetailNotFoundTitle => 'Integratie niet gevonden';

  @override
  String get appsDetailNotFoundSubtitle =>
      'Deze goedgekeurde integratie is niet meer beschikbaar in Divine.';

  @override
  String get appsDetailHowItWorksTitle => 'Hoe het werkt';

  @override
  String get appsDetailHowItWorksBody =>
      'Dit is een goedgekeurde externe app die binnen Divine draait. Divine verleent alleen beoordeelde functies aan deze integratie en blokkeert navigatie buiten de goedgekeurde origins.';

  @override
  String get appsDetailAboutTitle => 'Over';

  @override
  String get appsDetailPrimaryOriginTitle => 'Primaire origin';

  @override
  String get appsDetailApprovedOriginsTitle => 'Goedgekeurde origins';

  @override
  String get appsDetailCapabilitiesTitle => 'Beschikbare functies';

  @override
  String get appsDetailAskBeforeTitle => 'Vraag vooraf';

  @override
  String get appsDetailOpenButton => 'Integratie openen';

  @override
  String get appsDetailNoneDeclared => 'Nog niets opgegeven';

  @override
  String get appsDirectoryTitle => 'Geïntegreerde apps';

  @override
  String get appsDirectoryIntroTitle => 'Goedgekeurde externe apps';

  @override
  String get appsDirectoryIntroBody =>
      'Goedgekeurde externe apps die binnen Divine draaien';

  @override
  String get appsDirectoryErrorTitle => 'Geïntegreerde apps laden mislukt';

  @override
  String get appsDirectoryErrorSubtitle =>
      'Trek om de goedgekeurde integraties opnieuw te proberen.';

  @override
  String get appsDirectoryEmptyTitle => 'Nog geen goedgekeurde integraties';

  @override
  String get appsDirectoryEmptySubtitle =>
      'Goedgekeurde externe apps verschijnen hier zodra Divine ze toevoegt.';

  @override
  String get appsDirectoryRefresh => 'Vernieuwen';

  @override
  String get appsDirectoryUnsupportedTitle =>
      'Geïntegreerde apps draaien in Divine mobiel';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      'Goedgekeurde integraties zijn voorlopig alleen op mobiel beschikbaar.';

  @override
  String get appsSandboxUnavailableTitle => 'Integratie niet beschikbaar';

  @override
  String get appsSandboxUnavailableBody =>
      'Open goedgekeurde integraties via het tabblad Geïntegreerde apps, zodat Divine het juiste toegangsbeleid kan toepassen.';

  @override
  String get appsSandboxLoadingTitle => 'Integratie laden';

  @override
  String get appsSandboxLoadingSubtitle =>
      'De goedgekeurde integratie wordt gecontroleerd voor het starten.';

  @override
  String get appsSandboxBlockedTitle => 'Geblokkeerd voor de veiligheid';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'Deze integratie probeerde zijn goedgekeurde origin te verlaten.\n\n$uri';
  }

  @override
  String get shareCopiedPostLink => 'Link naar post gekopieerd naar klembord';

  @override
  String get shareCopiedEventJson =>
      'Nostr-event-JSON gekopieerd naar klembord';

  @override
  String get shareCopiedEventId => 'Nostr-event-ID gekopieerd naar klembord';

  @override
  String get authHeroTaglineAuthentic => 'Authentieke momenten.';

  @override
  String get authHeroTaglineHuman => 'Menselijke creativiteit.';

  @override
  String get keyImportFailedToImport =>
      'Sleutel importeren of bunker verbinden mislukt';

  @override
  String get keyImportInvalidBunkerUrl => 'Ongeldige bunker-URL';

  @override
  String get keyImportInvalidFormat =>
      'Ongeldig formaat. Gebruik nsec..., hex, ncryptsec1... of bunker://...';

  @override
  String get keyImportInvalidNsecFormat =>
      'Ongeldig nsec-formaat. Moet 63 tekens zijn';

  @override
  String get keyImportKeyFieldLabel => 'Privésleutel of bunker-URL';

  @override
  String get keyImportKeyRequired => 'Voer je privésleutel of bunker-URL in';

  @override
  String get keyImportPasswordRequired =>
      'Voer het wachtwoord voor deze versleutelde sleutel in';

  @override
  String get keyImportSecurityWarningBody =>
      'Deel je privésleutel nooit met iemand. Deze sleutel geeft volledige toegang tot je Nostr-identiteit.';

  @override
  String get keyImportSecurityWarningTitle => 'Houd je privésleutel veilig!';

  @override
  String get keyImportSubtitle =>
      'Importeer je bestaande Nostr-identiteit met je privésleutel of een bunker-URL.';

  @override
  String get keyImportTitle => 'Importeer je\nNostr-identiteit';

  @override
  String get commentAuthorYouIndicator => 'Jij';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return 'Profiel van $name bekijken';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'Reactie verwijderen';

  @override
  String get commentOptionsEditSemanticLabel => 'Reactie bewerken';

  @override
  String get commentOptionsFlagContentLabel => 'Inhoud markeren';

  @override
  String get commentOptionsFlagContentSemanticLabel => 'Deze inhoud markeren';

  @override
  String get commentOptionsTitle => 'Opties';

  @override
  String get commentsEmptyClassicVineMessage =>
      'We werken nog aan het importeren van oude reacties uit het archief. Ze zijn nog niet klaar.';

  @override
  String get commentsEmptyClassicVineTitle => 'Classic Vine';

  @override
  String get commentsInputEditingLabel => 'Bewerken';

  @override
  String get commentsInputSemanticHint => 'Een reactie toevoegen';

  @override
  String get commentsInputSemanticHintEdit => 'Reactie bewerken';

  @override
  String get commentsInputSemanticHintReply => 'Een antwoord toevoegen';

  @override
  String get commentsInputSemanticLabel => 'Reactieveld';

  @override
  String get commentsInputSemanticLabelEdit => 'Bewerkveld';

  @override
  String get commentsInputSemanticLabelReply => 'Antwoordveld';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return 'Profiel van $displayName bekijken';
  }

  @override
  String get classicsEmptyDescription =>
      'Het Klassiekers-archief wordt geladen';

  @override
  String get classicsEmptyTitle => 'Geen Klassiekers gevonden';

  @override
  String get classicsErrorTitle => 'Klassiekers laden mislukt';

  @override
  String get classicsUnavailableDescription =>
      'Klassiekers zijn alleen beschikbaar wanneer je verbonden bent met Funnelcake-relays.';

  @override
  String get classicsUnavailableSettingsHint =>
      'Schakel in Instellingen over naar een relay met Funnelcake om toegang te krijgen tot het Klassiekers-archief.';

  @override
  String get classicsUnavailableTitle => 'Klassiekers niet beschikbaar';

  @override
  String get hashtagFeedEmptySubtitle =>
      'Wees de eerste die een video met deze hashtag plaatst!';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return 'Geen video\'s gevonden voor #$hashtag';
  }

  @override
  String get hashtagFeedLoadingSubtitle => 'Dit kan even duren';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return 'Video\'s over #$hashtag laden...';
  }

  @override
  String get hashtagInputHint => 'Hashtags toevoegen... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle => 'Kom later terug voor nieuwe inhoud';

  @override
  String get newDivinersTabEmptyTitle => 'Geen video\'s bij Nieuwe Diviners';

  @override
  String get latestVideosTabEmptyTitle => 'Geen video\'s bij Recent';

  @override
  String get popularVideosContextTitle => 'Populaire video\'s';

  @override
  String get popularVideosEmptySubtitle => 'Kom later terug voor nieuwe inhoud';

  @override
  String get popularVideosEmptyTitle => 'Geen video\'s bij Populaire video\'s';

  @override
  String get popularVideosErrorTitle => 'Trending video\'s laden mislukt';

  @override
  String get popularVideosFeedSourceLabel => 'Bron van populaire feed';

  @override
  String get trendingHashtagsLoading => 'Hashtags laden...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return 'Video\'s getagd met $hashtag bekijken';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return 'Video-auteur: $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return 'Videobeschrijving: $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'Divine\'s visie is om jou echte keuze in algoritmes te geven. In plaats van vast te zitten aan één blackbox-algoritme kun je kiezen uit meerdere aanbevelingsmethoden:';

  @override
  String get forYouAlgorithmChoiceChronological =>
      'Chronologische tijdlijn van makers die je volgt';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'Zo houd jij de controle over je aandacht in plaats van dat je die aan het platform overlaat. Je hoort te weten hoe je feed wordt samengesteld en de macht te hebben om dit te veranderen wanneer je maar wilt.';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      'Door de community gemaakte aangepaste feeds voor onderwerpen als muziek, comedy of kunst';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed =>
      'Gepersonaliseerde \"Voor jou\"-feed';

  @override
  String get forYouAlgorithmChoiceTitle => 'Jouw algoritme, jouw keuze';

  @override
  String get forYouAlgorithmChoiceTrending => 'Trending en populaire inhoud';

  @override
  String get forYouAlgorithmCommentsDescription =>
      'Sterk signaal — je was betrokken genoeg om te reageren';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Divine let op hoe je met inhoud omgaat om te begrijpen waar je van geniet. Telkens wanneer je een video bekijkt, er een reactie op geeft, een opmerking plaatst of hem repost, houdt het systeem dat bij.';

  @override
  String get forYouAlgorithmHowItWorksTitle => 'Hoe het werkt';

  @override
  String get forYouAlgorithmInteractionsIntro =>
      'Verschillende acties duiden op verschillende niveaus van interesse:';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'Als je nog geen kijkgeschiedenis hebt opgebouwd, tonen we een mix van wat momenteel populair is en trending, naast recente uploads. Dit geeft je een mooi startpunt om te ontdekken.';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      'Naarmate je meer kijkt, liket en met inhoud omgaat, worden aanbevelingen geleidelijk persoonlijker. Na verloop van tijd toont je Voor jou-feed video\'s van makers die je op eigen kracht misschien nooit had ontdekt.';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'Nieuw bij Divine?';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      'We bouwen een open systeem waarin ontwikkelaars hun eigen algoritmes kunnen bouwen, en jij kiest welke je gebruikt — of je haakt helemaal af.';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'Opensource en transparant';

  @override
  String get forYouAlgorithmReactionsDescription =>
      'Gemiddeld signaal — een snelle manier om waardering te tonen';

  @override
  String get forYouAlgorithmReactionsTitle => 'Reacties';

  @override
  String get forYouAlgorithmRepostsDescription =>
      'Sterkste signaal — delen met je volgers is een krachtige aanbeveling';

  @override
  String get forYouAlgorithmSubtitle =>
      'Mogelijk gemaakt door Gorse, een opensource-aanbevelingsengine';

  @override
  String get forYouAlgorithmTitle => 'Het Divine-algoritme';

  @override
  String get forYouAlgorithmViewsDescription =>
      'Zwak signaal — duidt op basisinteresse';

  @override
  String get forYouEmptyDescription =>
      'Bekijk en like een paar video\'s om persoonlijke aanbevelingen te krijgen.';

  @override
  String get forYouEmptyTitle => 'Nog geen aanbevelingen';

  @override
  String get forYouErrorTitle => 'Aanbevelingen laden mislukt';

  @override
  String get forYouUnavailableDescription =>
      'Persoonlijke aanbevelingen vereisen een verbinding met Funnelcake.';

  @override
  String get forYouUnavailableTitle => 'Voor jou niet beschikbaar';

  @override
  String get inboxConversationOptionsLabel => 'Opties';

  @override
  String get inboxConversationViewProfileButton => 'Profiel bekijken';

  @override
  String get inboxMessageRequestsEmpty => 'Geen berichtverzoeken';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Berichtverzoeken, $count ongelezen',
      one: 'Berichtverzoeken, $count ongelezen',
      zero: 'Berichtverzoeken',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'Berichtverzoeken';

  @override
  String get inboxMessagesTab => 'Berichten';

  @override
  String inboxRequestTileLabel(String displayName) {
    return 'Berichtverzoek van $displayName';
  }

  @override
  String get inboxRequestTileSubtitle => 'Heeft een berichtverzoek gestuurd';

  @override
  String get inboxRequestsMarkAllRead => 'Alle verzoeken als gelezen markeren';

  @override
  String get inboxRequestsRemoveAll => 'Alle verzoeken verwijderen';

  @override
  String get messageRequestDeclineAndRemoveButton => 'Weigeren en verwijderen';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return 'Verzoek van $displayName geweigerd';
  }

  @override
  String get messageRequestLoadFailed =>
      'Dit berichtverzoek kon niet worden geladen.';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    return '$count volgers';
  }

  @override
  String messageRequestVideosCount(int countValue, String count) {
    return '$count video\'s';
  }

  @override
  String messageRequestMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count berichten',
      one: '1 bericht',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'Berichten bekijken';

  @override
  String get messageRequestViewProfileButton => 'Profiel bekijken';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayName wil je een bericht sturen en heeft $messageText gestuurd.';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'Deze groep wil je een bericht sturen en heeft $messageText gestuurd.';
  }

  @override
  String get messageRequestGroupMembersHeading => 'In deze groep';

  @override
  String get deleteAccountAccountChanged =>
      'Je bent van account gewisseld, dus er is niets verwijderd. Open de verwijdering opnieuw voor het account dat je wilt verwijderen.';

  @override
  String get deleteAccountConfirmDeletePrompt => 'Typ ter bevestiging:';

  @override
  String get deleteAccountConfirmUsernamePrompt =>
      'Typ ter bevestiging je gebruikersnaam:';

  @override
  String get deleteAccountConfirmationHint => 'Typ DELETE';

  @override
  String get deleteAccountConfirmationHintUsername => 'Typ je gebruikersnaam';

  @override
  String get deleteAccountDeleteAllContentButton => 'Alle inhoud verwijderen';

  @override
  String get accountDeletionRecoveryTitle => 'Je account wordt verwijderd';

  @override
  String get accountDeletionRecoveryBody =>
      'We konden je account niet volledig verwijderen. Je gebruikersnaam is voor je gereserveerd en kan nog worden teruggezet.';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername =>
      'Mijn gebruikersnaam terugzetten';

  @override
  String get accountDeletionProcessingBody =>
      'Het verwijderen van je account kan tot een dag duren. Je kunt de app sluiten of een ander account gebruiken terwijl wij dit afronden.';

  @override
  String get accountDeletionOverdueBody =>
      'Het verwijderen van je account duurt langer dan verwacht. Neem contact op met support, dan ronden wij het af.';

  @override
  String get accountDeletionOtherAccountPending =>
      'De verwijdering van een ander account wordt nog verwerkt op dit apparaat. Wacht tot die is afgerond voordat je dit account verwijdert.';

  @override
  String get accountDeletionCancellingBody =>
      'We annuleren je verwijderverzoek. Controleer het opnieuw voordat je dit scherm verlaat.';

  @override
  String get accountDeletionRecoveryFailed =>
      'We konden je gebruikersnaam nog niet terugzetten. Controleer je verbinding en probeer het opnieuw.';

  @override
  String get accountDeletionUsernameRestored =>
      'Je gebruikersnaam is teruggezet. Je account is niet verwijderd.';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      'We konden de status van je verwijdering niet controleren. Controleer je verbinding en probeer het opnieuw.';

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
      'Je account kan op dit moment niet worden verwijderd. Er is niets verwijderd.';

  @override
  String get deleteAccountDeletionIncomplete =>
      'We konden je account niet volledig verwijderen. Probeer het opnieuw.';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ Laatste bevestiging';

  @override
  String get deleteAccountKeyDeletionWarning =>
      'Verwijderverzoeken verstuurd, maar je sleutels zijn mogelijk niet volledig van dit apparaat verwijderd. Ga naar Instellingen → Nostr-sleutels → Sleutels verwijderen om het opnieuw te proberen.';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      'Verwijderverzoeken verstuurd en je bent afgemeld, maar sommige lokale gegevens konden niet van dit apparaat worden verwijderd.';

  @override
  String get deleteAccountPreparingDeletion => 'Verwijdering voorbereiden...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total events';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'Hiermee wordt de lokale login voor dit account van dit apparaat verwijderd. Je Divine-account of Nostr-identiteit wordt hierdoor niet verwijderd.\n\nJe concepten en clips blijven voor dit account op dit apparaat bewaard. Als dit je laatste lokale account is, keer je terug naar het inlogscherm.';

  @override
  String get deleteAccountRemoveKeysConfirm => 'Van apparaat verwijderen';

  @override
  String get deleteAccountRemoveKeysTitle =>
      'Dit account van dit apparaat verwijderen?';

  @override
  String get deleteAccountReauthRequired =>
      'Log opnieuw in om je account te verwijderen. Er is nog niets verwijderd.';

  @override
  String get deleteAccountServerDeletionFailed =>
      'Verwijderverzoeken voor je posts zijn verstuurd, maar we konden je account niet volledig verwijderen. Probeer het straks opnieuw.';

  @override
  String get deleteAccountSuccess =>
      'Je Divine-account is verwijderd. Voor je Nostr-posts zijn verwijderverzoeken verstuurd, maar sommige relays, clients of caches bewaren mogelijk kopieën.';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'Accountverwijdering aangevraagd. Voor sommige bestaande posts kon de verwijdering niet afzonderlijk worden bevestigd.';

  @override
  String get deleteAccountWarningBody =>
      'Dit stuurt verwijderverzoeken voor je account en content, verwijdert je Divine-account waar mogelijk en meldt je op dit apparaat af. Sommige relays, clients en zoekindexen kunnen kopieën bewaren. Andere aangemelde apparaten blijven actief totdat je daar de sleutels verwijdert. Concepten en clips die voor dit account op dit apparaat zijn opgeslagen, worden verwijderd.';

  @override
  String get findPeopleNoContacts =>
      'Geen contacten gevonden.\nBegin mensen te volgen om ze hier te zien.';

  @override
  String get geoBlockedCityLabel => 'Stad';

  @override
  String get geoBlockedCountryLabel => 'Land';

  @override
  String get geoBlockedDefaultReason =>
      'Deze dienst is niet beschikbaar in jouw regio vanwege lokale regelgeving.';

  @override
  String get geoBlockedLegalNotice =>
      'We respecteren je lokale wetten en regels. Deze beperking is gebaseerd op de locatie van je IP-adres.';

  @override
  String get geoBlockedRegionLabel => 'Regio';

  @override
  String get geoBlockedTitle => 'Dienst niet beschikbaar';

  @override
  String get uploadFailureSheetRetryingSnackbar => 'Upload opnieuw proberen…';

  @override
  String get uploadFailureSheetSaveToDraftsButton => 'Opslaan als concept';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar =>
      'Opgeslagen als concept';

  @override
  String get uploadFailureSheetTitle => 'Upload mislukt';

  @override
  String get uploadFailureSheetTryAgainButton => 'Opnieuw proberen';

  @override
  String get videoEditorAudioImportAudio => 'Audio importeren';

  @override
  String get videoEditorAudioImportFailed => 'Audio importeren mislukt.';

  @override
  String get publishErrorNotSignedIn => 'Log in om video\'s te publiceren.';

  @override
  String get publishErrorNoRetry => 'Geen upload om opnieuw te proberen.';

  @override
  String get publishErrorNoInternet =>
      'Geen internetverbinding. Controleer je wifi of mobiele data en probeer het opnieuw.';

  @override
  String get publishErrorServerUnreachable =>
      'Kan de server niet bereiken. Probeer het zo opnieuw.';

  @override
  String get publishErrorTimeout =>
      'De upload duurde te lang. Probeer een sterkere verbinding of een kleinere video.';

  @override
  String get publishErrorTls =>
      'Beveiligde verbinding mislukt. Controleer je netwerk — openbare wifi kan uploads blokkeren.';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'De mediaserver ($serverName) is niet beschikbaar. Je kunt een andere kiezen in je instellingen.';
  }

  @override
  String get publishErrorFileTooLarge =>
      'Het videobestand is te groot voor de server. Knip het in of verlaag de kwaliteit.';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'De mediaserver ($serverName) had een interne fout. Je kunt een andere kiezen in je instellingen.';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'De mediaserver ($serverName) is tijdelijk uit de lucht. Probeer het zo opnieuw of kies een andere in je instellingen.';
  }

  @override
  String get publishErrorForbidden =>
      'Je hebt geen toestemming om naar deze server te uploaden.';

  @override
  String get publishErrorFileNotFound =>
      'Het videobestand is niet gevonden. Misschien is het verwijderd. Neem opnieuw op en probeer het nog eens.';

  @override
  String get publishErrorLowStorage =>
      'Niet genoeg opslag op je apparaat. Maak wat ruimte vrij en probeer het opnieuw.';

  @override
  String get publishErrorThumbnailFailed =>
      'De video is geüpload, maar de thumbnail kon niet worden voorbereid. Probeer het opnieuw.';

  @override
  String get publishErrorNostrPublishFailed =>
      'De video is geüpload, maar de post kon niet worden gepubliceerd. Controleer je relay-instellingen en probeer het opnieuw.';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      'De video is geüpload, maar de sound mag niet hergebruikt worden. Kies een andere sound om te posten.';

  @override
  String get publishErrorInterrupted =>
      'Deze upload is onderbroken. Wil je het opnieuw proberen?';

  @override
  String get publishErrorAccountChanged =>
      'Deze video hoort bij een ander account. Ga terug naar dat account om hem te posten.';

  @override
  String get publishErrorScheduleRejected =>
      'De relay kon deze post niet bewaren voor later. Kies een andere tijd of plaats hem nu.';

  @override
  String get publishErrorGeneric => 'Er ging iets mis. Probeer het opnieuw.';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'Deze aflevering staat online, maar zit nog niet in je serie. Probeer het opnieuw om hem toe te voegen.';

  @override
  String get publishErrorRateLimited =>
      'Te veel uploads op dit moment. Wacht even en probeer het opnieuw.';

  @override
  String get publishErrorUploadSessionExpired =>
      'Je uploadsessie is verlopen. Probeer het opnieuw.';

  @override
  String get publishErrorPermissionDenied =>
      'Divine heeft geen toestemming om te uploaden. Controleer de app-rechten in je instellingen en probeer het opnieuw.';

  @override
  String get publishErrorOutOfMemory =>
      'Je apparaat heeft weinig werkgeheugen. Sluit een paar apps en probeer het opnieuw.';

  @override
  String get publishErrorOverlaysUnavailable =>
      'De tekst en stickers van dit concept konden niet worden voorbereid. Open het in de editor en post opnieuw.';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'Je account kan geen vraagsticker plaatsen, omdat de antwoorden als privéberichten binnenkomen. Verwijder hem en plaats daarna opnieuw.';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'Je account kan geen eventsticker plaatsen. Verwijder hem en plaats daarna opnieuw.';

  @override
  String get publishErrorTooManyDetachedClips =>
      'Je apparaat kan niet zoveel losgemaakte clips tegelijk exporteren. Zet er een paar terug op de tijdlijn en probeer het opnieuw.';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'Je apparaat kan niet zoveel losgemaakte clips tegelijk exporteren. Open het concept in de editor, zet er een paar terug op de tijdlijn en post opnieuw.';

  @override
  String get publishErrorUnknownServer => 'Onbekende server';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'Filter: $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return 'Geen resultaten gevonden voor \"$query\"';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return 'Video\'s getagd met $tag bekijken';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'Geluid: $soundName van $creatorName. Tik om geluidsdetails te bekijken.';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return 'Origineel geluid van $creatorName. Tik om dit geluid te gebruiken.';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'Geluid: $soundName van $creatorName. Tik om details te bekijken.';
  }

  @override
  String get soundDetailLoadError =>
      'Geluid laden mislukt. Probeer het opnieuw.';

  @override
  String get soundDetailNotFoundMessage =>
      'Dit geluid kon niet worden gevonden';

  @override
  String get soundDetailNotFoundTitle => 'Geluid niet gevonden';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 $count loops';
  }

  @override
  String get originalSoundUnavailableBody =>
      'Audio van deze video is niet afzonderlijk beschikbaar.';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'Origineel geluid - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      'Deze persoon plaatste een originele Vine die Divine in het archief vond. Dit is geen verificatiebadge voor het account.';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => 'Profielvinkje';

  @override
  String get profileBadgeCheckmarkBody =>
      'Divine geeft dit vinkje aan teamaccounts. Dat staat los van NIP-05, geverifieerde accountlinks en de OG Viner-status.';

  @override
  String get unfollowConfirmButton => 'Ontvolgen';

  @override
  String get videoClipSaveFailed => 'Clip opslaan mislukt';

  @override
  String videoClipSaveTo(String destination) {
    return 'Opslaan bij $destination';
  }

  @override
  String get videoClipDelete => 'Clip verwijderen';

  @override
  String get bugReportSendReport => 'Rapport verzenden';

  @override
  String get supportSubjectRequiredLabel => 'Onderwerp *';

  @override
  String get supportPublicSubmissionTitle => 'Openbaar GitHub-bericht';

  @override
  String get supportPublicSubmissionMessage =>
      'Wat je hier schrijft, wordt samen met basisgegevens over je apparaat, zoals het model van je telefoon en de appversie, op GitHub geplaatst, zodat het team in onze openbare repositories aan de problemen kan werken. Je account en de diagnostische logs van de app blijven privé bij ons supportteam. Zet er niets in wat je niet openbaar wilt maken.';

  @override
  String get supportRequiredHelper => 'Verplicht';

  @override
  String get supportFieldLimitReached =>
      'Dat is de maximale lengte. Alles daarna is niet toegevoegd.';

  @override
  String get bugReportSubjectHint => 'Korte samenvatting van het probleem';

  @override
  String get bugReportDescriptionRequiredLabel => 'Wat is er gebeurd? *';

  @override
  String get bugReportDescriptionHint =>
      'Beschrijf het probleem dat je tegenkwam';

  @override
  String get bugReportStepsLabel => 'Stappen om te reproduceren';

  @override
  String get bugReportStepsHint => '1. Ga naar...\n2. Tik op...\n3. Zie fout';

  @override
  String get bugReportExpectedBehaviorLabel => 'Verwacht gedrag';

  @override
  String get bugReportExpectedBehaviorHint => 'Wat had er moeten gebeuren?';

  @override
  String get bugReportDiagnosticsNotice =>
      'Apparaatinfo en logs worden automatisch meegestuurd.';

  @override
  String get bugReportProfileHoldTip =>
      'Snelkoppeling: als de balk onderaan zichtbaar is, houd je je profielfoto ingedrukt om vanaf elk scherm een bug te melden.';

  @override
  String get bugReportSuccessMessage =>
      'Dank je! We hebben je rapport ontvangen en gebruiken het om Divine beter te maken.';

  @override
  String get bugReportAttachImages => 'Afbeeldingen toevoegen';

  @override
  String bugReportImagesCount(int count, int max) {
    return '$count van $max afbeeldingen geselecteerd';
  }

  @override
  String get bugReportRemoveImage => 'Afbeelding verwijderen';

  @override
  String get bugReportUploadFailed =>
      'We konden de gekozen afbeelding niet uploaden. Probeer het opnieuw of stuur de melding zonder.';

  @override
  String get bugReportSendFailed =>
      'Bugrapport verzenden mislukt. Probeer het later opnieuw.';

  @override
  String get featureRequestSendRequest => 'Verzoek verzenden';

  @override
  String get featureRequestSubjectHint => 'Korte samenvatting van je idee';

  @override
  String get featureRequestDescriptionRequiredLabel => 'Wat zou je willen? *';

  @override
  String get featureRequestDescriptionHint =>
      'Beschrijf de functie die je wilt';

  @override
  String get featureRequestUsefulnessLabel => 'Hoe zou dit nuttig zijn?';

  @override
  String get featureRequestUsefulnessHint =>
      'Leg uit welk voordeel deze functie zou bieden';

  @override
  String get featureRequestWhenLabel => 'Wanneer zou je dit gebruiken?';

  @override
  String get featureRequestWhenHint =>
      'Beschrijf de situaties waarin dit zou helpen';

  @override
  String get featureRequestSuccessMessage =>
      'Dank je! We hebben je functieverzoek ontvangen en zullen het bekijken.';

  @override
  String get featureRequestSendFailed =>
      'Functieverzoek verzenden mislukt. Probeer het later opnieuw.';

  @override
  String get notificationFollowBack => 'Terugvolgen';

  @override
  String get followingTitle => 'Volgend';

  @override
  String followingTitleForName(String displayName) {
    return 'Volgers van $displayName';
  }

  @override
  String get followingFailedToLoadList => 'Volglijst kon niet worden geladen';

  @override
  String get followingEmptyTitle => 'Volgt nog niemand';

  @override
  String get followersTitle => 'Volgers';

  @override
  String followersTitleForName(String displayName) {
    return 'Volgers van $displayName';
  }

  @override
  String get followersFailedToLoadList => 'Volgerlijst kon niet worden geladen';

  @override
  String get followersEmptyTitle => 'Nog geen volgers';

  @override
  String get followersUpdateFollowFailed =>
      'Volgstatus bijwerken mislukt. Probeer het opnieuw.';

  @override
  String get followersSortSemanticLabel => 'Volgers sorteren';

  @override
  String get followingSortSemanticLabel => 'Gevolgden sorteren';

  @override
  String get followSortTitle => 'Sorteren op';

  @override
  String get followSortSmart => 'Slim';

  @override
  String get followSortNewest => 'Nieuwste eerst';

  @override
  String get followSortOldest => 'Oudste eerst';

  @override
  String get newMessageTitle => 'Nieuw bericht';

  @override
  String get newMessageFindPeople => 'Mensen zoeken';

  @override
  String get newMessageNoContacts =>
      'Geen contacten gevonden.\nVolg mensen om ze hier te zien.';

  @override
  String get newMessageNoUsersFound => 'Geen gebruikers gevonden';

  @override
  String get newMessageNewGroup => 'Nieuwe groep';

  @override
  String get newMessageStartChat => 'Chat starten';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dat is het maximum: $count mensen, jij meegerekend.',
      one: 'Dat is het maximum: $count persoon, jij meegerekend.',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'Account niet beschikbaar';

  @override
  String get userNotAvailableBody =>
      'Dit account is op dit moment niet beschikbaar.';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings =>
      'Instellingen opslaan mislukt. Probeer het opnieuw.';

  @override
  String get blossomValidServerUrl =>
      'Voer een geldige server-URL in (bijv. https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'Blossom-instellingen opgeslagen';

  @override
  String get blossomSaveTooltip => 'Opslaan';

  @override
  String get blossomAboutTitle => 'Over Blossom';

  @override
  String get blossomAboutDescription =>
      'Blossom is een gedecentraliseerd protocol voor mediaopslag waarmee je video\'s kunt uploaden naar elke compatibele server. Standaard worden video\'s geüpload naar Divine\'s Blossom-server. Schakel de optie hieronder in om een eigen server te gebruiken.';

  @override
  String get blossomUseCustomServer => 'Eigen Blossom-server gebruiken';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      'Video\'s worden geüpload naar je eigen Blossom-server';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      'Je video\'s worden momenteel geüpload naar Divine\'s Blossom-server';

  @override
  String get blossomCustomServerUrl => 'URL eigen Blossom-server';

  @override
  String get blossomCustomServerHelper =>
      'Voer de URL in van je eigen Blossom-server';

  @override
  String get blossomPopularServers => 'Populaire Blossom-servers';

  @override
  String get blossomServerUrlMustUseHttps =>
      'Blossom-server-URL moet https:// gebruiken';

  @override
  String get blueskyFailedToUpdateCrosspost =>
      'Crosspost-instelling bijwerken mislukt';

  @override
  String get blueskySignInRequired =>
      'Log in om Bluesky-instellingen te beheren';

  @override
  String get blueskyPublishVideos => 'Video\'s publiceren naar Bluesky';

  @override
  String get blueskyEnabledSubtitle =>
      'Je video\'s worden gepubliceerd naar Bluesky';

  @override
  String get blueskyDisabledSubtitle =>
      'Je video\'s worden niet gepubliceerd naar Bluesky';

  @override
  String get blueskyBackfillDisclosureTitle =>
      'Je eerdere video’s worden ook geplaatst';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'Als je dit aanzet, stuurt Divine je oudere video’s naar Bluesky, de oudste eerst, zonder de daglimiet te forceren.';

  @override
  String get blueskyHandle => 'Bluesky-handle';

  @override
  String get blueskyDid => 'Bluesky-DID';

  @override
  String get blueskyStatus => 'Status';

  @override
  String get blueskyStatusReady => 'Account aangemaakt en klaar';

  @override
  String get blueskyStatusPending => 'Account wordt aangemaakt...';

  @override
  String get blueskyStatusFailed => 'Account aanmaken mislukt';

  @override
  String get blueskyStatusDisabled => 'Account uitgeschakeld';

  @override
  String get blueskyStatusNotLinked => 'Geen Bluesky-account gekoppeld';

  @override
  String get blueskyUsernameRequired =>
      'Stel een divine.video-handle in voordat je op Bluesky publiceert';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'Publiceren op Bluesky vraagt om een geclaimde handle gebruikersnaam.divine.video.';

  @override
  String get blueskyUsernameSyncPending =>
      'Je Divine-handle is geclaimd. We koppelen hem aan Bluesky – probeer het zo nog eens.';

  @override
  String get blueskyStatusUnavailableRetry =>
      'We konden je Divine-handle niet controleren. Probeer het opnieuw.';

  @override
  String get blueskySetUpHandle => 'Instellen';

  @override
  String get blueskyTemporarilyUnavailable =>
      'Publiceren op Bluesky is tijdelijk niet beschikbaar. Probeer het opnieuw.';

  @override
  String get searchSomethingWentWrong => 'Er ging iets mis';

  @override
  String get searchTryAgain => 'Opnieuw proberen';

  @override
  String get searchForLists => 'Zoek naar lijsten';

  @override
  String get searchFindCuratedVideoLists => 'Vind samengestelde videolijsten';

  @override
  String get searchEnterQuery => 'Voer een zoekopdracht in';

  @override
  String get searchDiscoverSomethingInteresting => 'Ontdek iets interessants';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'Mensen';

  @override
  String get searchPeopleLoadingLabel => 'Resultaten voor mensen laden';

  @override
  String get searchTagsSectionHeader => 'Tags';

  @override
  String get searchTagsLoadingLabel => 'Resultaten voor tags laden';

  @override
  String get searchVideosSectionHeader => 'Video\'s';

  @override
  String get searchVideosLoadingLabel => 'Resultaten voor video\'s laden';

  @override
  String get searchVideosSortOptionsLabel => 'Videoresultaten sorteren';

  @override
  String get searchVideosSortTrending => 'Hot';

  @override
  String get searchVideosSortLoops => 'Meeste loops';

  @override
  String get searchVideosSortEngagement => 'Meeste interactie';

  @override
  String get searchVideosSortRecent => 'Recent';

  @override
  String get searchListsSectionHeader => 'Lijsten';

  @override
  String get searchListsLoadingLabel => 'Lijstresultaten laden';

  @override
  String get cameraAgeRestriction =>
      'Je moet 16 jaar of ouder zijn om content te maken';

  @override
  String get keyImportInsecureBunkerRelay =>
      'Bunker-relay moet wss:// gebruiken (ws:// is alleen toegestaan voor localhost)';

  @override
  String get timeNow => 'nu';

  @override
  String timeShortMinutes(int count) {
    return '${count}min';
  }

  @override
  String timeShortHours(int count) {
    return '${count}u';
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
    return '${count}ma';
  }

  @override
  String timeShortYears(int count) {
    return '${count}j';
  }

  @override
  String get timeVerboseNow => 'Nu';

  @override
  String timeAgo(String time) {
    return '$time geleden';
  }

  @override
  String get timeToday => 'Vandaag';

  @override
  String get timeYesterday => 'Gisteren';

  @override
  String get timeJustNow => 'zojuist';

  @override
  String timeMinutesAgo(int count) {
    return '${count}min geleden';
  }

  @override
  String timeHoursAgo(int count) {
    return '${count}u geleden';
  }

  @override
  String timeDaysAgo(int count) {
    return '${count}d geleden';
  }

  @override
  String get draftTimeJustNow => 'Zojuist';

  @override
  String get contentLabelNudity => 'Naaktheid';

  @override
  String get contentLabelSexualContent => 'Seksuele inhoud';

  @override
  String get contentLabelPornography => 'Pornografie';

  @override
  String get contentLabelGraphicMedia => 'Schokkende media';

  @override
  String get contentLabelViolence => 'Geweld';

  @override
  String get contentLabelSelfHarm => 'Zelfbeschadiging/Suïcide';

  @override
  String get contentLabelDrugUse => 'Drugsgebruik';

  @override
  String get contentLabelAlcohol => 'Alcohol';

  @override
  String get contentLabelTobacco => 'Tabak/Roken';

  @override
  String get contentLabelGambling => 'Gokken';

  @override
  String get contentLabelProfanity => 'Grof taalgebruik';

  @override
  String get contentLabelHateSpeech => 'Haatspraak';

  @override
  String get contentLabelHarassment => 'Intimidatie';

  @override
  String get contentLabelFlashingLights => 'Flitsende lichten';

  @override
  String get contentLabelAiGenerated => 'AI-gegenereerd';

  @override
  String get contentLabelDeepfake => 'Deepfake';

  @override
  String get contentLabelSpam => 'Spam';

  @override
  String get contentLabelScam => 'Oplichting/Fraude';

  @override
  String get contentLabelSpoiler => 'Spoiler';

  @override
  String get contentLabelMisleading => 'Misleidend';

  @override
  String get contentLabelSensitiveContent => 'Gevoelige inhoud';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorName vond je video leuk';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName vond een video leuk waarin je getagd bent';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorName vonden je reactie leuk';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorName vond je reactie leuk';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorName heeft op je video gereageerd';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorName volgt je nu';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorName heeft je genoemd';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorName heeft je video gedeeld';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorName heeft een nieuwe vine gepost';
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
      other: '$count van jouw vines',
      one: 'jouw vine',
    );
    return '$actorName heeft $_temp0 toegevoegd aan $listName';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorName heeft op je reactie gereageerd';
  }

  @override
  String get notificationAndConnector => 'en';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anderen',
      one: '1 ander',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => 'Je hebt een nieuwe update';

  @override
  String get commentReplyToPrefix => 'Re:';

  @override
  String get commentsErrorLoadFailed => 'Reacties konden niet worden geladen';

  @override
  String get commentsErrorNotAuthenticatedComment => 'Log in om te reageren';

  @override
  String get commentsErrorPostCommentFailed =>
      'Reactie kon niet worden geplaatst';

  @override
  String get commentsErrorPostReplyFailed =>
      'Antwoord kon niet worden geplaatst';

  @override
  String get commentsErrorEditFailed => 'Reactie kon niet worden bewerkt';

  @override
  String get commentsErrorNotAuthenticatedInteract => 'Log in om mee te doen';

  @override
  String get commentsErrorVoteFailed => 'Stemmen op de reactie is mislukt';

  @override
  String get commentsErrorBlockFailed =>
      'Gebruiker kon niet worden geblokkeerd';

  @override
  String get commentsErrorDeleteFailed => 'Reactie kon niet worden verwijderd';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reacties',
      one: '$count reactie',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    return '$count nieuw';
  }

  @override
  String get commentsVideoReplyPending => 'Plaatsen…';

  @override
  String get commentsVideoReplyPendingSemanticLabel =>
      'Je videoreactie wordt geplaatst';

  @override
  String get commentsSortRecent => 'Recent';

  @override
  String get commentsSortTop => 'Top';

  @override
  String get commentsSortSemanticLabel => 'Sortering van reacties';

  @override
  String get commentsHiddenToggleSemanticLabel => 'Verborgen reacties tonen';

  @override
  String get commentsHiddenNotice =>
      'De maker heeft deze reacties bewust verborgen.';

  @override
  String get commentsHiddenNoticeOwner =>
      'Je hebt deze reacties in Divine verborgen. Andere apps en sites kunnen ze nog tonen, dus meld alles wat schadelijk is.';

  @override
  String get commentHiddenReportPrompt => 'Wil je deze reactie ook melden?';

  @override
  String get commentHiddenReportAction => 'Melden';

  @override
  String get commentHiddenByCreator => 'Verborgen door de maker';

  @override
  String get commentHiddenByYou => 'Verborgen door jou';

  @override
  String get commentOptionsHideLabel => 'Reactie verbergen';

  @override
  String get commentOptionsHideSemanticLabel =>
      'Deze reactie op je video verbergen';

  @override
  String get commentOptionsShowLabel => 'Reactie tonen';

  @override
  String get commentOptionsShowSemanticLabel =>
      'Deze reactie op je video weer tonen';

  @override
  String get commentsErrorModerationFailed =>
      'De verborgen reacties konden niet worden bijgewerkt. Probeer het opnieuw.';

  @override
  String get commentReply => 'Antwoorden';

  @override
  String get commentReplySemanticLabel => 'Op reactie antwoorden';

  @override
  String get commentUpvoteLabel => 'Reactie omhoog stemmen';

  @override
  String get commentRemoveUpvoteLabel => 'Stem omhoog intrekken';

  @override
  String get commentDownvoteLabel => 'Reactie omlaag stemmen';

  @override
  String get commentRemoveDownvoteLabel => 'Stem omlaag intrekken';

  @override
  String get commentsInputHint => 'Reactie toevoegen...';

  @override
  String get commentsInputHintEdit => 'Reactie bewerken...';

  @override
  String get commentsEmptyTitle => 'Nog geen reacties';

  @override
  String get commentsEmptySubtitle => 'Zet jij het feest in gang!';

  @override
  String get draftUntitled => 'Naamloos';

  @override
  String get contentWarningNone => 'Geen';

  @override
  String get textBackgroundNone => 'Geen';

  @override
  String get textBackgroundSolid => 'Dekkend';

  @override
  String get textBackgroundHighlight => 'Markering';

  @override
  String get textBackgroundTransparent => 'Transparant';

  @override
  String get textAlignLeft => 'Links';

  @override
  String get textAlignRight => 'Rechts';

  @override
  String get textAlignCenter => 'Gecentreerd';

  @override
  String get cameraPermissionWebUnsupportedTitle =>
      'Camera wordt nog niet ondersteund op het web';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'Camerabeelden opnemen en video opnemen zijn nog niet beschikbaar in de webversie.';

  @override
  String get cameraPermissionBackToFeed => 'Terug naar feed';

  @override
  String get cameraCouldNotStart => 'Camera kon niet worden gestart';

  @override
  String get cameraNotAllowedOnMac =>
      'Divine neemt alleen op met de camera van je Mac of met je iPhone.\nHeb je een MacBook, klap hem dan open. Zo niet, leg je iPhone in de buurt en probeer het opnieuw.';

  @override
  String get cameraUnsupportedPlatform =>
      'De camera is nog niet beschikbaar op dit platform.\nJe kunt nog steeds video’s bekijken.';

  @override
  String get cameraPermissionErrorTitle => 'Machtigingsfout';

  @override
  String get cameraPermissionErrorDescription =>
      'Er is iets misgegaan bij het controleren van machtigingen.';

  @override
  String get cameraPermissionRetry => 'Opnieuw proberen';

  @override
  String get cameraPermissionAllowAccessTitle =>
      'Toegang tot camera en microfoon toestaan';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'Hiermee kun je video\'s rechtstreeks in de app opnemen en bewerken, verder niets.';

  @override
  String get cameraPermissionGoToSettings => 'Naar instellingen';

  @override
  String get videoRecorderWhySixSecondsTitle => 'Waarom zes seconden?';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      'Korte clips geven ruimte aan spontaniteit. Het 6-secondenformaat helpt je om authentieke momenten vast te leggen terwijl ze gebeuren.';

  @override
  String get videoRecorderWhySixSecondsButton => 'Begrepen!';

  @override
  String get videoRecorderUploadTitle => 'Waarom geen upload?';

  @override
  String get videoRecorderUploadBody =>
      'Wat je op Divine ziet, is door mensen gemaakt: rauw en op het moment vastgelegd. In tegenstelling tot platforms die zwaar geproduceerde of door AI gegenereerde uploads toestaan, geven we prioriteit aan de authenticiteit van de camera-directe ervaring.';

  @override
  String get videoRecorderUploadBodyDetail =>
      'Door creatie binnen de app te houden, kunnen we beter garanderen dat content echt en onbewerkt is. We openen op dit moment geen externe galerij-uploads om die echtheid te beschermen en onze community zoveel mogelijk vrij te houden van synthetische content.';

  @override
  String get videoRecorderUploadBodyCta =>
      'Schakel over naar Capture of Classic om iets echts op te nemen.';

  @override
  String get videoRecorderUploadLearnMore => 'Ontdek hoe verificatie werkt';

  @override
  String get videoRecorderAutosaveFoundTitle =>
      'We hebben werk in uitvoering gevonden';

  @override
  String get videoRecorderAutosaveFoundSubtitle =>
      'Wil je doorgaan waar je was gebleven?';

  @override
  String get videoRecorderAutosaveContinueButton => 'Ja, doorgaan';

  @override
  String get videoRecorderAutosaveDiscardButton =>
      'Nee, start een nieuwe video';

  @override
  String get videoRecorderAutosaveRestoreFailure =>
      'Je concept kon niet worden hersteld';

  @override
  String get videoRecorderStopRecordingTooltip => 'Opname stoppen';

  @override
  String get videoRecorderStartRecordingTooltip => 'Opname starten';

  @override
  String get videoRecorderRecordingTapToStopLabel =>
      'Bezig met opnemen. Tik ergens om te stoppen';

  @override
  String get videoRecorderTapToStartLabel =>
      'Tik ergens om de opname te starten';

  @override
  String get videoRecorderDeleteLastClipLabel => 'Laatste clip verwijderen';

  @override
  String get videoRecorderSwitchCameraLabel => 'Camera wisselen';

  @override
  String get videoRecorderToggleDualCameraLabel =>
      'Opnemen met beide camera\'s';

  @override
  String get videoRecorderDualCameraSwapLabel => 'Camera\'s omwisselen';

  @override
  String get videoRecorderDualCameraShapeHint =>
      'Wisselen tussen staand en vierkant';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return 'Zoomen naar $zoom×';
  }

  @override
  String get videoRecorderToggleGridLabel => 'Raster in-/uitschakelen';

  @override
  String get videoRecorderSoundLockedHint =>
      'Je clips lopen synchroon met deze sound. Verwijder ze om een andere te kiezen.';

  @override
  String get videoRecorderClipDeletedMessage =>
      'Clip naar prullenbak verplaatst';

  @override
  String get videoRecorderClipUndoLabel => 'Ongedaan maken';

  @override
  String get libraryTrashEmptyTitle => 'Prullenbak is leeg';

  @override
  String get libraryTrashEmptySubtitle =>
      'Verwijderde clips blijven hier 30 dagen voordat ze definitief worden verwijderd.';

  @override
  String get libraryTrashRestoreLabel => 'Herstellen';

  @override
  String get libraryTrashDeleteNowLabel => 'Nu verwijderen';

  @override
  String get libraryTrashEmptyAllLabel => 'Prullenbak legen';

  @override
  String get libraryTrashDeleteConfirmTitle => 'Clip nu verwijderen?';

  @override
  String get libraryTrashDeleteConfirmMessage =>
      'Hiermee wordt de clip meteen uit de prullenbak verwijderd.';

  @override
  String get libraryTrashEmptyConfirmTitle => 'Prullenbak legen?';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips',
      one: '1 clip',
    );
    return 'Hiermee worden $_temp0 meteen definitief uit de prullenbak verwijderd.';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips hersteld',
      one: 'Clip hersteld',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips definitief verwijderd',
      one: 'Clip definitief verwijderd',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => 'Videorecorder sluiten';

  @override
  String get videoRecorderContinueToEditorLabel => 'Doorgaan naar video-editor';

  @override
  String get videoRecorderCameraPreviewLabel => 'Cameravoorbeeld';

  @override
  String get videoRecorderCameraPreviewFocusHint => 'Camera scherpstellen';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return 'Overschakelen naar de modus $mode';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      'Kan de video niet maken. Probeer het opnieuw.';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nog $count opnames over',
      one: 'Nog 1 opname over',
      zero: 'Geen opnames meer over',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'Flitser in-/uitschakelen';

  @override
  String get videoRecorderCycleTimerLabel => 'Timer wisselen';

  @override
  String get videoRecorderToggleAspectRatioLabel => 'Beeldverhouding wisselen';

  @override
  String get videoRecorderRailFlashLabel => 'Flitser';

  @override
  String get videoRecorderRailFlipLabel => 'Omdraaien';

  @override
  String get videoRecorderRailAspectRatioLabel => 'Beeldverhouding';

  @override
  String get videoRecorderRailTimerLabel => 'Timer';

  @override
  String get videoRecorderRailGhostFrameLabel => 'Spookframe';

  @override
  String get videoRecorderGhostFrameOff => 'Uit';

  @override
  String get videoRecorderGhostFrameLastTake => 'Laatste opname';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      'Zie waar je laatste opname eindigde en ga precies daar verder.';

  @override
  String get videoRecorderGhostFrameLoopStart => 'Begin van de loop';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      'Zie het eerste beeld van je video en eindig erop voor een naadloze loop.';

  @override
  String get videoRecorderRailDualCameraLabel => 'Twee camera\'s';

  @override
  String get videoRecorderRailShowOptionsLabel => 'Camera-opties tonen';

  @override
  String get videoRecorderRailHideOptionsLabel => 'Camera-opties verbergen';

  @override
  String get videoRecorderOpenCameraSettingsLabel =>
      'Camera-instellingen openen';

  @override
  String get videoRecorderRailCameraSettingsLabel => 'Instellingen';

  @override
  String get videoRecorderCameraSettingsTitle => 'Camera-instellingen';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => 'Zoeker';

  @override
  String get videoRecorderCameraSettingsGridLabel => 'Raster';

  @override
  String get videoRecorderCameraSettingsGridHint =>
      'Toont lijnen die het beeld in drieën verdelen';

  @override
  String get videoRecorderCameraSettingsGridThirds => 'Derden';

  @override
  String get videoRecorderCameraSettingsGridHalves => 'Helften';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      'Toont lijnen door het midden voor gesplitste schermen';

  @override
  String get videoRecorderCameraSettingsGridQuarters => 'Kwarten';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint =>
      'Toont lijnen die het beeld in vieren verdelen';

  @override
  String get videoRecorderCameraSettingsGridSquares => 'Ruitjes';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint =>
      'Toont een fijn raster van kleine ruitjes';

  @override
  String get videoRecorderCameraSettingsLevelLabel => 'Waterpas';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'Toont een lijn die groen wordt als de camera recht staat';

  @override
  String get videoRecorderCameraSettingsExposureSection => 'Belichting';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => 'Helderheid';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel =>
      'Belichting vergrendelen';

  @override
  String get videoRecorderCameraSettingsExposureLockHint =>
      'Houdt de helderheid gelijk van clip tot clip';

  @override
  String get videoRecorderCameraSettingsLowLightLabel =>
      'Boost bij weinig licht';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      'Maakt donkere scènes lichter, maar de video kan daar haperen';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => 'Slow motion';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => 'Normale snelheid';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => 'Halve snelheid';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter => 'Kwart snelheid';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth => 'Achtste snelheid';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed met $fps fps, zonder geluid';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      'Niet beschikbaar zolang er audio is toegevoegd';

  @override
  String get videoRecorderCameraSettingsModeAuto => 'Auto';

  @override
  String get videoRecorderCameraSettingsModeManual => 'Handmatig';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel =>
      'Handmatige belichting';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'Stel ISO en sluitertijd zelf in. Helderheid, boost bij weinig licht en automatische flitser gaan uit.';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => 'Sluitertijd';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '1/$denominator seconde';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'Focus';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel => 'Focus vergrendelen';

  @override
  String get videoRecorderCameraSettingsFocusLockHint =>
      'Houdt de focus op de huidige afstand';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel => 'Handmatige focus';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'Stel de focus zelf in. Scherpe randen lichten rood op terwijl je sleept.';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => 'Afstand';

  @override
  String get videoRecorderCameraSettingsFocusNear => 'Dichtbij';

  @override
  String get videoRecorderCameraSettingsFocusFar => 'Ver';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection => 'Witbalans';

  @override
  String get videoRecorderCameraSettingsLightLabel => 'Licht';

  @override
  String get videoRecorderWhiteBalanceAuto => 'Automatisch';

  @override
  String get videoRecorderWhiteBalanceIncandescent => 'Gloeilamp';

  @override
  String get videoRecorderWhiteBalanceFluorescent => 'TL-licht';

  @override
  String get videoRecorderWhiteBalanceDaylight => 'Daglicht';

  @override
  String get videoRecorderWhiteBalanceCloudy => 'Bewolkt';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel =>
      'Witbalans vergrendelen';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'Houdt de kleuren gelijk van clip tot clip';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      'Alleen met Automatisch';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'Handmatige witbalans';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      'Stel kleurtemperatuur en kleurtint zelf in.';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'Look';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'Zichtbaar in de editor, niet in de zoeker';

  @override
  String get videoRecorderFilterOriginal => 'Origineel';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => 'Filters tonen';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      'Kies een filter naast de opnameknop of swipe over de zoeker';

  @override
  String get videoRecorderNextFilterAction => 'Volgende filter';

  @override
  String get videoRecorderPreviousFilterAction => 'Vorige filter';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'Filter: $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'Microfoon';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => 'Automatisch';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'De camera kiest de microfoon';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'Telefoonmicrofoon';

  @override
  String get videoRecorderMicrophoneWired => 'Bedraad';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'Bluetooth';

  @override
  String get videoRecorderMicrophoneBluetoothHint =>
      'Bluetooth, neemt op in lagere kwaliteit';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'Alles resetten';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'Belichting, focus en witbalans gaan terug naar automatisch als je de camera omdraait of sluit.';

  @override
  String get videoRecorderStabilizationLabel => 'Stabilisatie';

  @override
  String get videoRecorderStabilizationModeOff => 'Uit';

  @override
  String get videoRecorderStabilizationModeStandard => 'Standaard';

  @override
  String get videoRecorderStabilizationModeCinematic => 'Cinematisch';

  @override
  String get videoRecorderStabilizationModeCinematicExtended =>
      'Cinematisch uitgebreid';

  @override
  String get videoRecorderStabilizationModePreviewOptimized =>
      'Voorbeeld-geoptimaliseerd';

  @override
  String get videoRecorderStabilizationModeLowLatency => 'Lage latentie';

  @override
  String get videoRecorderStabilizationModeAuto => 'Automatisch';

  @override
  String get videoRecorderFlashValueOff => 'Uit';

  @override
  String get videoRecorderFlashValueOn => 'Aan';

  @override
  String get videoRecorderFlashValueAuto => 'Automatisch';

  @override
  String get videoRecorderTimerValueOff => 'Uit';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3 seconden';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5 seconden';

  @override
  String get videoRecorderTimerValueTenSeconds => '10 seconden';

  @override
  String get videoRecorderAspectRatioValueSquare => 'Vierkant';

  @override
  String get videoRecorderAspectRatioValueVertical => 'Verticaal';

  @override
  String get videoRecorderCameraValueFront => 'Frontcamera';

  @override
  String get videoRecorderCameraValueBack => 'Achtercamera';

  @override
  String get videoRecorderLibraryEmptyLabel => 'Clipbibliotheek, geen clips';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'Clipbibliotheek openen, $clipCount clips',
      one: 'Clipbibliotheek openen, 1 clip',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'Stop-motion-bibliotheek openen, $frameCount frames',
      one: 'Stop-motion-bibliotheek openen, 1 frame',
      zero: 'Stop-motion-bibliotheek openen',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'Camera';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'Camera openen';

  @override
  String get videoEditorLibraryLabel => 'Bibliotheek';

  @override
  String get videoEditorTextLabel => 'Tekst';

  @override
  String get videoEditorDrawLabel => 'Tekenen';

  @override
  String get videoEditorCensorLabel => 'Censureren';

  @override
  String get videoEditorBlurLabel => 'Vervagen';

  @override
  String get videoEditorFilterLabel => 'Filter';

  @override
  String get videoEditorTuneLabel => 'Aanpassen';

  @override
  String get videoEditorEffectsLabel => 'Effecten';

  @override
  String get videoEditorOpenEffectsSemanticLabel => 'Effecteditor openen';

  @override
  String get videoEditorEffectNone => 'Geen';

  @override
  String get videoEditorEffectGlitch => 'Glitch';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => 'Pixeleren';

  @override
  String get videoEditorEffectRgbSplit => 'RGB-splitsing';

  @override
  String get videoEditorEffectTvStatic => 'Ruis';

  @override
  String get videoEditorEffectPixelPulse => 'Pixelpuls';

  @override
  String get videoEditorEffectOldFilm => 'Oude film';

  @override
  String get videoEditorEffectStrobe => 'Stroboscoop';

  @override
  String get videoEditorEffectNegativeFlash => 'Negatiefflits';

  @override
  String get videoEditorEffectVignette => 'Vignet';

  @override
  String get videoEditorEffectBlockGlitch => 'Blokglitch';

  @override
  String get videoEditorEffectFilmGrain => 'Filmkorrel';

  @override
  String get videoEditorEffectSignalInterference => 'Storing';

  @override
  String get videoEditorEffectCrt => 'CRT';

  @override
  String get videoEditorEffectShake => 'Schudden';

  @override
  String get videoEditorEffectZoomPulse => 'Zoompuls';

  @override
  String get videoEditorEffectMirror => 'Spiegel';

  @override
  String get videoEditorEffectKaleidoscope => 'Caleidoscoop';

  @override
  String get videoEditorEffectSplitScreen => 'Gesplitst scherm';

  @override
  String get videoEditorEffectWave => 'Golf';

  @override
  String get videoEditorEffectGlow => 'Gloed';

  @override
  String get videoEditorEffectEcho => 'Echo';

  @override
  String get videoEditorEffectTimeSplit => 'Tijdsplitsing';

  @override
  String get videoEditorEffectTimeMirror => 'Tijdspiegel';

  @override
  String get videoEditorEffectLenticular => 'Kantelkaart';

  @override
  String get videoEditorEffectLongExposure => 'Lange sluitertijd';

  @override
  String get videoEditorEffectMotionOnly => 'Alleen beweging';

  @override
  String get videoEditorEffectStutter => 'Haperen';

  @override
  String get videoEditorEffectTimeWarp => 'Tijdvervorming';

  @override
  String get videoEditorEffectCloneTrail => 'Klonenspoor';

  @override
  String get videoEditorEffectTapeRewind => 'Band terugspoelen';

  @override
  String get videoEditorEffectDatamosh => 'Datamosh';

  @override
  String get videoEditorEffectPixelSort => 'Pixelsortering';

  @override
  String get videoEditorEffectDeepFried => 'Deep Fried';

  @override
  String get videoEditorEffectPixelStretch => 'Pixeluitrekking';

  @override
  String get videoEditorEffectFisheye => 'Visoog';

  @override
  String get videoEditorEffectPinch => 'Knijpen';

  @override
  String get videoEditorEffectDrops => 'Druppels';

  @override
  String get videoEditorEffectLightLeak => 'Lichtlek';

  @override
  String get videoEditorEffectLightRays => 'Lichtstralen';

  @override
  String get videoEditorEffectAnamorphic => 'Anamorf';

  @override
  String get videoEditorEffectPrism => 'Prisma';

  @override
  String get videoEditorEffectWindowLight => 'Raamlicht';

  @override
  String get videoEditorEffectSpotlight => 'Schijnwerper';

  @override
  String get videoEditorEffectDisco => 'Disco';

  @override
  String get videoEditorEffectLaser => 'Laser';

  @override
  String get videoEditorEffectLightning => 'Bliksem';

  @override
  String get videoEditorEffectLensFlare => 'Lensflare';

  @override
  String get videoEditorEffectPoliceLights => 'Zwaailichten';

  @override
  String get videoEditorEffectAurora => 'Noorderlicht';

  @override
  String get videoEditorEffectFirelight => 'Vuurgloed';

  @override
  String get videoEditorEffectBlackLight => 'Blacklight';

  @override
  String get videoEditorEffectInstantPhoto => 'Instantfoto';

  @override
  String get videoEditorEffectWebcam => 'Webcam 2005';

  @override
  String get videoEditorEffectBrokenScreen => 'Kapot scherm';

  @override
  String get videoEditorEffectDigitalRain => 'Digitale regen';

  @override
  String get videoEditorEffectChalkboard => 'Schoolbord';

  @override
  String get videoEditorEffectUnderwater => 'Onder water';

  @override
  String get videoEditorEffectBlackHole => 'Zwart gat';

  @override
  String get videoEditorEffectInsectEye => 'Insectenoog';

  @override
  String get videoEditorEffectStarGlint => 'Sterschittering';

  @override
  String get videoEditorEffectTilt3d => '3D-kanteling';

  @override
  String get videoEditorEffectFrozenWindow => 'Vastgelopen venster';

  @override
  String get videoEditorEffectPixelDust => 'Pixelstof';

  @override
  String get videoEditorEffectRobotVision => 'Robotblik';

  @override
  String get videoEditorEffectKnitted => 'Gebreid';

  @override
  String get videoEditorEffectLineRelief => 'Lijnreliëf';

  @override
  String get videoEditorEffectFunhouseMirror => 'Lachspiegel';

  @override
  String get videoEditorEffectMirrorLake => 'Spiegelmeer';

  @override
  String get videoEditorEffectFrost => 'IJsbloemen';

  @override
  String get videoEditorEffectNeonFrame => 'Neonlijst';

  @override
  String get videoEditorEffectPassingCar => 'Passerende auto';

  @override
  String get videoEditorEffectPhotoRain => 'Fotoregen';

  @override
  String get videoEditorEffectScratchArt => 'Kraskunst';

  @override
  String get videoEditorEffectVinyl => 'Vinylplaat';

  @override
  String get videoEditorEffectSandstorm => 'Zandstorm';

  @override
  String get videoEditorEffectSnow => 'Sneeuw';

  @override
  String get videoEditorEffectConfetti => 'Confetti';

  @override
  String get videoEditorEffectHearts => 'Hartjes';

  @override
  String get videoEditorEffectSparkles => 'Glinstering';

  @override
  String get videoEditorEffectRain => 'Regen';

  @override
  String get videoEditorEffectLeaves => 'Bladeren';

  @override
  String get videoEditorEffectBlossoms => 'Bloesem';

  @override
  String get videoEditorEffectBubbles => 'Bellen';

  @override
  String get videoEditorEffectBokeh => 'Bokeh';

  @override
  String get videoEditorEffectMusicNotes => 'Muzieknoten';

  @override
  String get videoEditorEffectStars => 'Sterren';

  @override
  String get videoEditorEffectFireflies => 'Vuurvliegjes';

  @override
  String get videoEditorEffectEmbers => 'Sintels';

  @override
  String get videoEditorEffectMoney => 'Geld';

  @override
  String get videoEditorEffectBalloons => 'Ballonnen';

  @override
  String get videoEditorEffectEmojiRain => 'Emoji-regen';

  @override
  String get videoEditorEffectFireworks => 'Vuurwerk';

  @override
  String get videoEditorEffectFog => 'Mist';

  @override
  String get videoEditorEffectButterflies => 'Vlinders';

  @override
  String get videoEditorEffectFlames => 'Vlammen';

  @override
  String get videoEditorEffectShootingStars => 'Vallende sterren';

  @override
  String get videoEditorEffectPaperPlanes => 'Papieren vliegtuigjes';

  @override
  String get videoEditorEffectStreamers => 'Serpentines';

  @override
  String get videoEditorEffectDandelions => 'Paardenbloemen';

  @override
  String get videoEditorEffectBats => 'Vleermuizen';

  @override
  String get videoEditorEffectStarFlight => 'Sterrenvlucht';

  @override
  String get videoEditorEffectColorPowder => 'Kleurpoeder';

  @override
  String get videoEditorEffectTiltShift => 'Tilt-shift';

  @override
  String get videoEditorEffectZoomBlur => 'Zoomvervaging';

  @override
  String get videoEditorEffectSpinBlur => 'Draaivervaging';

  @override
  String get videoEditorEffectHandheldSway => 'Handcamera';

  @override
  String get videoEditorEffectSpeedLines => 'Snelheidslijnen';

  @override
  String get videoEditorEffectShockwave => 'Schokgolf';

  @override
  String get videoEditorEffectSubwoofer => 'Subwoofer';

  @override
  String get videoEditorEffectHeartbeat => 'Hartslag';

  @override
  String get videoEditorEffectSlowZoom => 'Langzame zoom';

  @override
  String get videoEditorEffectPlasma => 'Plasma';

  @override
  String get videoEditorEffectEnergyWave => 'Energiegolf';

  @override
  String get videoEditorEffectSmokeBurst => 'Rookexplosie';

  @override
  String get videoEditorEffectComic => 'Strip';

  @override
  String get videoEditorEffectSwirl => 'Draaikolk';

  @override
  String get videoEditorEffectRipple => 'Rimpeling';

  @override
  String get videoEditorEffectFlutedGlass => 'Ribbelglas';

  @override
  String get videoEditorEffectFrostedGlass => 'Matglas';

  @override
  String get videoEditorEffectTunnel => 'Tunnel';

  @override
  String get videoEditorEffectSpiralTunnel => 'Spiraaltunnel';

  @override
  String get videoEditorEffectHeatHaze => 'Hittetrilling';

  @override
  String get videoEditorEffectShatteredGlass => 'Gebroken glas';

  @override
  String get videoEditorEffectTinyPlanet => 'Kleine planeet';

  @override
  String get videoEditorEffectEightBit => '8-bit';

  @override
  String get videoEditorEffectAnaglyph => '3D-bril';

  @override
  String get videoEditorEffectCamcorder => 'Camcorder';

  @override
  String get videoEditorEffectHandheld => 'Handheld-scherm';

  @override
  String get videoEditorEffectFilmBurn => 'Filmbrand';

  @override
  String get videoEditorEffectLedWall => 'LED-wand';

  @override
  String get videoEditorEffectCctv => 'Beveiligingscamera';

  @override
  String get videoEditorEffectRiso => 'Risoprint';

  @override
  String get videoEditorEffectPopArt => 'Popart';

  @override
  String get videoEditorEffectPaperCut => 'Papierknipwerk';

  @override
  String get videoEditorEffectCrossStitch => 'Kruissteek';

  @override
  String get videoEditorEffectBricks => 'Bouwsteentjes';

  @override
  String get videoEditorEffectWatercolor => 'Aquarel';

  @override
  String get videoEditorEffectOilPaint => 'Olieverf';

  @override
  String get videoEditorEffectPencilSketch => 'Potloodschets';

  @override
  String get videoEditorEffectNeonEdges => 'Neonranden';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => 'Glas-in-lood';

  @override
  String get videoEditorEffectThermal => 'Warmtebeeld';

  @override
  String get videoEditorEffectNightVision => 'Nachtzicht';

  @override
  String get videoEditorEffectXRay => 'Röntgen';

  @override
  String get videoEditorEffectHologram => 'Hologram';

  @override
  String get videoEditorEffectEmboss => 'Reliëf';

  @override
  String get videoEditorEffectBlueprint => 'Blauwdruk';

  @override
  String get videoEditorEffectTealOrange => 'Teal & Orange';

  @override
  String get videoEditorEffectWarmFilm => 'Warme film';

  @override
  String get videoEditorEffectSlideFilm => 'Diafilm';

  @override
  String get videoEditorEffectCoolFilm => 'Koele film';

  @override
  String get videoEditorEffectMatte => 'Mat';

  @override
  String get videoEditorEffectBleachBypass => 'Bleach bypass';

  @override
  String get videoEditorEffectCrossProcess => 'Crossprocessing';

  @override
  String get videoEditorEffectGoldenHour => 'Gouden uur';

  @override
  String get videoEditorEffectMoonlight => 'Maanlicht';

  @override
  String get videoEditorEffectSilver => 'Zilver';

  @override
  String get videoEditorEffectInfrared => 'Infrarood';

  @override
  String get videoEditorEffectHorror => 'Horror';

  @override
  String get videoEditorEffectColorSplash => 'Kleuraccent';

  @override
  String get videoEditorEffectCyberpunk => 'Cyberpunk';

  @override
  String get videoEditorEffectVaporwave => 'Vaporwave';

  @override
  String get videoEditorEffectRainbowCycle => 'Regenboogcyclus';

  @override
  String get videoEditorEffectCategoryRetro => 'Retro';

  @override
  String get videoEditorEffectCategoryArt => 'Kunst';

  @override
  String get videoEditorEffectCategoryGlitch => 'Glitch';

  @override
  String get videoEditorEffectCategoryDistort => 'Vervorming';

  @override
  String get videoEditorEffectCategoryLight => 'Licht';

  @override
  String get videoEditorEffectCategoryMotion => 'Beweging';

  @override
  String get videoEditorEffectCategoryTime => 'Tijd';

  @override
  String get videoEditorEffectCategoryParticles => 'Deeltjes';

  @override
  String get videoEditorEffectCategoryLooks => 'Looks';

  @override
  String get videoEditorEffectCategoryIntro => 'Intro';

  @override
  String get videoEditorEffectCategoryOutro => 'Outro';

  @override
  String get videoEditorEffectCategoryFavorites => 'Favorieten';

  @override
  String get videoEditorEffectCategoryOnVideo => 'In deze video';

  @override
  String get videoEditorEffectCategoryRecent => 'Recent';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return '$effect toevoegen aan favorieten';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return '$effect verwijderen uit favorieten';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return '$effect toegevoegd aan favorieten';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return '$effect verwijderd uit favorieten';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      'Je favorieten konden niet worden bijgewerkt. Probeer het opnieuw.';

  @override
  String get videoEditorEffectShapeFadeColor => 'Faderkleur, zwart tot wit';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'Zachtheid van de rand';

  @override
  String get videoEditorEffectShapeCinemaBars => 'Aantal balken';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'Aantal plooien';

  @override
  String get videoEditorEffectShapeFocusBlur => 'Sterkte van de vervaging';

  @override
  String get videoEditorEffectShapeTvGlow => 'Grootte van de gloed';

  @override
  String get videoEditorEffectShapeCountdownWear => 'Slijtage van de film';

  @override
  String get videoEditorEffectShapeGlitchBlocks =>
      'Blokvorm, vierkanten tot stroken';

  @override
  String get videoEditorEffectShapePixelateSize => 'Pixelgrootte';

  @override
  String get videoEditorEffectShapeShutterBlades => 'Aantal lamellen';

  @override
  String get videoEditorEffectShapeBlindsSlats => 'Aantal lamellen';

  @override
  String get videoEditorEffectShapeInkDrops => 'Aantal inktdruppels';

  @override
  String get videoEditorEffectShapeZipperTeeth => 'Grootte van de tandjes';

  @override
  String get videoEditorEffectShapeFogDensity => 'Dichtheid van de wasem';

  @override
  String get videoEditorEffectShapeWipes => 'Aantal wisbewegingen';

  @override
  String get videoEditorEffectShapeFlakeSize => 'Grootte van de vlokken';

  @override
  String get videoEditorEffectShapeCoinSize => 'Grootte van de munt';

  @override
  String get videoEditorEffectShapeBalloonSize => 'Grootte van de ballonnen';

  @override
  String get videoEditorEffectShapeCloudSize => 'Grootte van de wolken';

  @override
  String get videoEditorEffectShapePetalSize => 'Grootte van de blaadjes';

  @override
  String get videoEditorEffectFadeIn => 'Infaden';

  @override
  String get videoEditorEffectFadeOut => 'Uitfaden';

  @override
  String get videoEditorEffectCircleOpen => 'Cirkel open';

  @override
  String get videoEditorEffectCircleClose => 'Cirkel dicht';

  @override
  String get videoEditorEffectCinemaOpen => 'Bioscoop open';

  @override
  String get videoEditorEffectCinemaClose => 'Bioscoop dicht';

  @override
  String get videoEditorEffectCurtainOpen => 'Gordijn open';

  @override
  String get videoEditorEffectCurtainClose => 'Gordijn dicht';

  @override
  String get videoEditorEffectFocusIn => 'Scherpstellen';

  @override
  String get videoEditorEffectFocusOut => 'Vervagen';

  @override
  String get videoEditorEffectTvOn => 'Tv aan';

  @override
  String get videoEditorEffectTvOff => 'Tv uit';

  @override
  String get videoEditorEffectCountdown => 'Aftellen';

  @override
  String get videoEditorEffectGlitchIn => 'Glitch in';

  @override
  String get videoEditorEffectGlitchOut => 'Glitch uit';

  @override
  String get videoEditorEffectPixelateIn => 'Pixels in';

  @override
  String get videoEditorEffectPixelateOut => 'Pixels uit';

  @override
  String get videoEditorEffectShutterOpen => 'Sluiter open';

  @override
  String get videoEditorEffectShutterClose => 'Sluiter dicht';

  @override
  String get videoEditorEffectBlindsOpen => 'Jaloezie open';

  @override
  String get videoEditorEffectBlindsClose => 'Jaloezie dicht';

  @override
  String get videoEditorEffectEyesOpen => 'Ogen open';

  @override
  String get videoEditorEffectEyesClose => 'Ogen dicht';

  @override
  String get videoEditorEffectInkIn => 'Inkt in';

  @override
  String get videoEditorEffectInkOut => 'Inkt uit';

  @override
  String get videoEditorEffectZipperOpen => 'Rits open';

  @override
  String get videoEditorEffectZipperClose => 'Rits dicht';

  @override
  String get videoEditorEffectBurnIn => 'Inbranden';

  @override
  String get videoEditorEffectBurnOut => 'Uitbranden';

  @override
  String get videoEditorEffectFoggyGlass => 'Beslagen ruit';

  @override
  String get videoEditorEffectFoggedUp => 'Ruit beslaat';

  @override
  String get videoEditorEffectSnowWiper => 'Ruitenwisser';

  @override
  String get videoEditorEffectSnowedIn => 'Ingesneeuwd';

  @override
  String get videoEditorEffectDayNight => 'Dag en nacht';

  @override
  String get videoEditorEffectFourSeasons => 'Vier seizoenen';

  @override
  String get videoEditorEffectCube => 'Kubus';

  @override
  String get videoEditorEffectBurningMotion => 'Brandende beweging';

  @override
  String get videoEditorEffectEmojiMosaic => 'Emoji-mozaïek';

  @override
  String get videoEditorEffectSandDrawing => 'Zandtekening';

  @override
  String get videoEditorEffectSnowCover => 'Sneeuwdek';

  @override
  String get videoEditorEffectSparkler => 'Sterretje';

  @override
  String get videoEditorEffectGhosts => 'Spoken';

  @override
  String get videoEditorEffectEndlessZoom => 'Eindeloze zoom';

  @override
  String get videoEditorEffectZoetrope => 'Zoötroop';

  @override
  String get videoEditorEffectDoodleNotebook => 'Krabbelschrift';

  @override
  String get videoEditorEffectHeartBokeh => 'Hartjesbokeh';

  @override
  String get videoEditorEffectConfettiCannon => 'Confettikanon';

  @override
  String get videoEditorEffectScratchOff => 'Openkrassen';

  @override
  String get videoEditorEffectScratchCard => 'Kraslot';

  @override
  String get videoEditorEffectBalloonsAway => 'Ballonnen weg';

  @override
  String get videoEditorEffectBalloonWall => 'Ballonnenmuur';

  @override
  String get videoEditorEffectCloudsPart => 'Wolken open';

  @override
  String get videoEditorEffectCloudsClose => 'Wolken dicht';

  @override
  String get videoEditorEffectPetalsAway => 'Blaadjes waaien weg';

  @override
  String get videoEditorEffectRosePetals => 'Rozenblaadjes';

  @override
  String get videoEditorFilterCategoryNatural => 'Natuurlijk';

  @override
  String get videoEditorFilterCategoryVibrant => 'Levendig';

  @override
  String get videoEditorFilterCategoryWarm => 'Warm';

  @override
  String get videoEditorFilterCategoryCool => 'Koel';

  @override
  String get videoEditorFilterCategoryVintage => 'Vintage';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'Zwart-wit';

  @override
  String get videoEditorFilterCategoryTints => 'Tinten';

  @override
  String get videoEditorEffectSearchHint => 'Effecten zoeken';

  @override
  String get videoEditorEffectSearchNoResults =>
      'Geen effecten gevonden. Probeer een ander woord.';

  @override
  String get videoEditorFilterSearchHint => 'Filters zoeken';

  @override
  String get videoEditorFilterSearchNoResults =>
      'Geen filters gevonden. Probeer een ander woord.';

  @override
  String get videoEditorPickerSearchClose => 'Zoeken sluiten';

  @override
  String get videoEditorFilterSettingsOpen => 'Filterinstellingen';

  @override
  String get videoEditorFilterLightTitle => 'Licht';

  @override
  String get videoEditorFilterLightReset => 'Licht herstellen';

  @override
  String get videoEditorFilterColorReset => 'Kleur herstellen';

  @override
  String get videoEditorFilterOverlayTitle => 'Overlay';

  @override
  String get videoEditorFilterOverlayReset => 'Overlay herstellen';

  @override
  String get videoEditorFilterCastTitle => 'Kleurzweem';

  @override
  String get videoEditorFilterCastReset => 'Kleurzweem herstellen';

  @override
  String get videoEditorFilterBalanceTitle => 'Kleurbalans';

  @override
  String get videoEditorFilterBalanceReset => 'Kleurbalans herstellen';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => 'Aantal';

  @override
  String get videoEditorDropsSizeLabel => 'Grootte';

  @override
  String get videoEditorDropsSpeedLabel => 'Snelheid';

  @override
  String get videoEditorDropsFrostLabel => 'Matglas';

  @override
  String get videoEditorDropsFringesLabel => 'Kleurranden';

  @override
  String get videoEditorDropsShuffle => 'Husselen';

  @override
  String get videoEditorEffectsTimeReplaced =>
      'Eén Tijd-effect of Datamosh tegelijk. Twee samen zien er na het exporteren anders uit, dus hebben we het andere hier vervangen.';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      'Eén Tijd-effect of Datamosh tegelijk. Twee samen zien er na het exporteren anders uit.';

  @override
  String get videoEditorEffectsOnBeat => 'Op de beat';

  @override
  String get videoEditorEffectsOnBeatFinding => 'Beat zoeken…';

  @override
  String get videoEditorEffectsOnBeatNoBeat => 'Geen vaste beat in dit geluid';

  @override
  String get videoEditorEffectsOnBeatNoSound =>
      'Voeg muziek toe of zet het geluid van een clip aan';

  @override
  String get videoEditorEffectsFollowSound => 'Het geluid volgen';

  @override
  String get videoEditorEffectsFollowSoundOff => 'Uit';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'Alles';

  @override
  String get videoEditorEffectsFollowSoundBass => 'Bas';

  @override
  String get videoEditorEffectsFollowSoundMids => 'Middentonen';

  @override
  String get videoEditorEffectsFollowSoundHighs => 'Hoge tonen';

  @override
  String get videoEditorEffectsFollowSoundListening => 'Geluid beluisteren…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'Het geluid kon niet worden gelezen, dus het effect blijft gelijk';

  @override
  String get videoEditorEffectSettingsOpen => 'Effectinstellingen';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return 'Instellingen: $effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds s';
  }

  @override
  String get videoEditorEffectHitDuration => 'Duur';

  @override
  String get videoEditorEffectHitRepeat => 'Herhalen';

  @override
  String get videoEditorEffectHitOnce =>
      'Eén keer, waar het effect op de tijdlijn begint';

  @override
  String get videoEditorEffectHitInterval => 'Interval';

  @override
  String get videoEditorEffectLookTitle => 'Uiterlijk';

  @override
  String get videoEditorEffectHitHorizontal => 'Horizontale positie';

  @override
  String get videoEditorEffectHitVertical => 'Verticale positie';

  @override
  String get videoEditorEffectHitReach => 'Bereik';

  @override
  String get videoEditorEffectHitShake => 'Schudden';

  @override
  String get videoEditorEffectHitPunch => 'Zoomstoot';

  @override
  String get videoEditorEffectLookReset => 'Uiterlijk herstellen';

  @override
  String get videoEditorEffectTimingTitle => 'Timing';

  @override
  String get videoEditorEffectTimingReset => 'Timing herstellen';

  @override
  String get videoEditorEffectMotionTitle => 'Beweging';

  @override
  String get videoEditorEffectMotionReset => 'Beweging herstellen';

  @override
  String get videoEditorEffectSettingFocus => 'Focus';

  @override
  String get videoEditorEffectSettingWidth => 'Breedte';

  @override
  String get videoEditorEffectSettingDirection => 'Richting';

  @override
  String get videoEditorEffectSettingHorizontal => 'Horizontaal';

  @override
  String get videoEditorEffectSettingVertical => 'Verticaal';

  @override
  String get videoEditorEffectSettingClockwise => 'Met de klok mee';

  @override
  String get videoEditorEffectSettingAnticlockwise => 'Tegen de klok in';

  @override
  String get videoEditorEffectSettingZoomIn => 'Inzoomen';

  @override
  String get videoEditorEffectSettingZoomOut => 'Uitzoomen';

  @override
  String get videoEditorEffectSettingSpacing => 'Afstand';

  @override
  String get videoEditorEffectSettingAngle => 'Hoek';

  @override
  String get videoEditorEffectSettingHue => 'Tint';

  @override
  String get videoEditorEffectSettingLength => 'Lengte';

  @override
  String get videoEditorEffectSettingSensitivity => 'Gevoeligheid';

  @override
  String get videoEditorEffectSettingPosition => 'Positie';

  @override
  String get videoEditorEffectSettingWind => 'Wind';

  @override
  String get videoEditorEffectSettingDotSize => 'Puntgrootte';

  @override
  String get videoEditorEffectSettingOutline => 'Omtrek';

  @override
  String get videoEditorEffectSettingDepth => 'Diepte';

  @override
  String get videoEditorEffectSettingLevels => 'Niveaus';

  @override
  String get videoEditorEffectSettingPixelSize => 'Pixelgrootte';

  @override
  String get videoEditorEffectSettingOffset => 'Verschuiving';

  @override
  String get videoEditorEffectSettingBrushSize => 'Penseelgrootte';

  @override
  String get videoEditorEffectSettingDensity => 'Dichtheid';

  @override
  String get videoEditorEffectSettingGrain => 'Korrel';

  @override
  String get videoEditorEffectSettingGrid => 'Raster';

  @override
  String get videoEditorEffectSettingLayers => 'Lagen';

  @override
  String get videoEditorEffectSettingShadow => 'Schaduw';

  @override
  String get videoEditorEffectSettingFirstInk => 'Eerste inkt';

  @override
  String get videoEditorEffectSettingSecondInk => 'Tweede inkt';

  @override
  String get videoEditorEffectSettingLeftLight => 'Linkerlicht';

  @override
  String get videoEditorEffectSettingRightLight => 'Rechterlicht';

  @override
  String get videoEditorEffectSettingColors => 'Kleuren';

  @override
  String get videoEditorEffectSettingOriginalColors => 'Origineel';

  @override
  String get videoEditorEffectSettingSingleColor => 'Eén kleur';

  @override
  String get videoEditorEffectSettingDelay => 'Vertraging';

  @override
  String get videoEditorEffectSettingDown => 'Omlaag';

  @override
  String get videoEditorEffectSettingUp => 'Omhoog';

  @override
  String get videoEditorEffectSettingRight => 'Naar rechts';

  @override
  String get videoEditorEffectSettingLeft => 'Naar links';

  @override
  String get videoEditorEffectSettingFrequency => 'Frequentie';

  @override
  String get videoEditorEffectSettingDistance => 'Afstand';

  @override
  String get videoEditorEffectSettingScanlines => 'Scanlijnen';

  @override
  String get videoEditorEffectSettingGrainSize => 'Korrelgrootte';

  @override
  String get videoEditorEffectSettingSepia => 'Sepia';

  @override
  String get videoEditorEffectSettingFlicker => 'Flikkering';

  @override
  String get videoEditorEffectSettingGlow => 'Gloed';

  @override
  String get videoEditorEffectSettingVignette => 'Vignet';

  @override
  String get videoEditorEffectSettingTempo => 'Tempo';

  @override
  String get videoEditorEffectSettingWavelength => 'Golflengte';

  @override
  String get videoEditorEffectSettingRecLight => 'Knipperend REC';

  @override
  String get videoEditorEffectSettingDateStamp => 'Datumstempel';

  @override
  String get videoEditorEffectSettingDate => 'Datum';

  @override
  String get videoEditorEffectSettingDateFormat => 'Notatie';

  @override
  String get videoEditorEffectSettingTime => 'Tijd';

  @override
  String get videoEditorEffectSettingLightShade => 'Lichte tint';

  @override
  String get videoEditorEffectSettingDarkShade => 'Donkere tint';

  @override
  String get videoEditorEffectSettingRange => 'Bereik';

  @override
  String get videoEditorEffectSettingSoftness => 'Zachtheid';

  @override
  String get videoEditorEffectSettingShape => 'Vorm';

  @override
  String get videoEditorEffectSettingLoop => 'Oneindig';

  @override
  String get videoEditorEffectSettingEmoji => 'Emoji';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'Meer emoji\'s';

  @override
  String get videoEditorEffectSettingRoll => 'Kanteling';

  @override
  String get videoEditorEffectSettingStrength => 'Sterkte';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect op de beat';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel => 'Aanpassingseditor openen';

  @override
  String get videoEditorTuneBrightness => 'Helderheid';

  @override
  String get videoEditorTuneContrast => 'Contrast';

  @override
  String get videoEditorTuneSaturation => 'Verzadiging';

  @override
  String get videoEditorTuneExposure => 'Belichting';

  @override
  String get videoEditorTuneHue => 'Tint';

  @override
  String get videoEditorTuneTemperature => 'Temperatuur';

  @override
  String get videoEditorTuneTint => 'Kleurtint';

  @override
  String get videoEditorTuneFade => 'Vervagen';

  @override
  String get videoEditorTuneHighlights => 'Hooglichten';

  @override
  String get videoEditorTuneShadows => 'Schaduwen';

  @override
  String get videoEditorTuneVibrance => 'Levendigheid';

  @override
  String get videoEditorTuneSharpen => 'Scherpte';

  @override
  String get videoEditorTuneColor => 'Kleur';

  @override
  String get videoEditorTuneCurve => 'Curve';

  @override
  String get videoEditorTuneLightness => 'Luminantie';

  @override
  String get videoEditorTuneColorRed => 'Rood';

  @override
  String get videoEditorTuneColorOrange => 'Oranje';

  @override
  String get videoEditorTuneColorYellow => 'Geel';

  @override
  String get videoEditorTuneColorGreen => 'Groen';

  @override
  String get videoEditorTuneColorAqua => 'Aqua';

  @override
  String get videoEditorTuneColorBlue => 'Blauw';

  @override
  String get videoEditorTuneColorPurple => 'Paars';

  @override
  String get videoEditorTuneColorMagenta => 'Magenta';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => 'Zwarten';

  @override
  String get videoEditorTuneCurveMidtones => 'Middentonen';

  @override
  String get videoEditorTuneCurveWhites => 'Witten';

  @override
  String get videoEditorTuneChanged => 'Gewijzigd';

  @override
  String get videoEditorAudioLabel => 'Audio';

  @override
  String get videoEditorAddTitle => 'Toevoegen';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'Bibliotheek openen';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'Audio-editor openen';

  @override
  String get videoEditorCaptionsLabel => 'Ondertitels';

  @override
  String get videoEditorOpenCaptionsSemanticLabel => 'Ondertiteleditor openen';

  @override
  String get videoEditorCaptionsStyleTab => 'Stijl';

  @override
  String get videoEditorCaptionsCcOnly => 'Alleen CC';

  @override
  String get videoEditorCaptionsCcOnlyHint =>
      'Kijkers kunnen de ondertitels aan- en uitzetten.';

  @override
  String get videoEditorCaptionsBurnedInHint =>
      'De ondertitels zitten vast in de video en zijn altijd zichtbaar.';

  @override
  String get videoEditorCaptionsCueStart => 'Begin';

  @override
  String get videoEditorCaptionsCueEnd => 'Einde';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel => 'Positie in de video';

  @override
  String get videoEditorCaptionsPresetCustom => 'Eigen';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'Eigen stijl';

  @override
  String get videoEditorCaptionsCustomApply => 'Toepassen';

  @override
  String get videoEditorCaptionsCustomFont => 'Lettertype';

  @override
  String get videoEditorCaptionsCustomTextColor => 'Tekstkleur';

  @override
  String get videoEditorCaptionsCustomBackground => 'Achtergrond';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => 'Achtergrondkleur';

  @override
  String get videoEditorCaptionsCustomHighlightColor => 'Markeerkleur';

  @override
  String get videoEditorCaptionsCustomAnimation => 'Animatie';

  @override
  String get videoEditorCaptionsAnimationNone => 'Geen';

  @override
  String get videoEditorCaptionsAnimationFade => 'Vervagen';

  @override
  String get videoEditorCaptionsAnimationPop => 'Pop';

  @override
  String get videoEditorCaptionsAnimationSpring => 'Veer';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'Karaoke';

  @override
  String get videoEditorCaptionsEditTitle => 'Ondertitels';

  @override
  String get videoEditorCaptionsGeneratingTitle => 'We luisteren…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle =>
      'We maken ondertitelsuggesties van je audio.';

  @override
  String get videoEditorCaptionsReadyAnnouncement =>
      'De ondertitels zijn klaar';

  @override
  String get videoEditorCaptionsNoSpeechTitle => 'We hoorden geen spraak';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle =>
      'Je kunt de ondertitels alsnog zelf schrijven.';

  @override
  String get videoEditorCaptionsUnavailableTitle =>
      'Spraakherkenning is niet beschikbaar op dit apparaat';

  @override
  String get videoEditorCaptionsUnavailableSubtitle =>
      'Je kunt de ondertitels zelf schrijven.';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle =>
      'Spraakherkenning is niet toegestaan';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      'Zet het aan in Instellingen of schrijf de ondertitels zelf.';

  @override
  String get videoEditorCaptionsFailedTitle =>
      'De transcriptie is deze keer niet gelukt';

  @override
  String get videoEditorCaptionsFailedSubtitle =>
      'Je kunt de ondertitels zelf schrijven.';

  @override
  String get videoEditorCaptionsStartEmptyButton =>
      'Zelf ondertitels schrijven';

  @override
  String get videoEditorCaptionsAddCue => 'Ondertitel toevoegen';

  @override
  String get videoEditorCaptionsCueTextHint => 'Ondertiteltekst';

  @override
  String get videoEditorCaptionsDeleteTrack => 'Alle ondertitels verwijderen';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle =>
      'Ondertitels verwijderen?';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'Alle tekst en timing gaan verloren.';

  @override
  String get videoEditorCaptionsCloseSemanticLabel =>
      'Ondertiteleditor sluiten';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => 'Ondertitels bevestigen';

  @override
  String get videoEditorCaptionsPresetTitle => 'Ondertitelstijl';

  @override
  String get videoEditorCaptionsPresetSaved => 'Opgeslagen';

  @override
  String get videoEditorCaptionsSavedStylesTitle => 'Opgeslagen stijlen';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent =>
      'Huidige stijl opslaan';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'Nog niets opgeslagen. Stel een eigen stijl samen, sla hem hier op en gebruik de look in je volgende video opnieuw.';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed =>
      'Je opgeslagen stijlen konden niet worden geladen.';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'Naam van de stijl';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'Stijl opslaan';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => 'Opslaan';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle => 'Stijl hernoemen';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => 'Hernoemen';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return '‘$name’ verwijderen?';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'Ondertitels die deze stijl al gebruiken, houden hun look.';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return '$name toepassen';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return 'Meer opties voor $name';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return 'Sleep om $name te verplaatsen';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return 'Opgeslagen als ‘$name’';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed =>
      'De stijl kon niet worden opgeslagen.';

  @override
  String get videoEditorTitleStylesLabel => 'Stijlen';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel =>
      'Opgeslagen stijlen voor deze tekst';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'Nog niets opgeslagen. Geef je tekst de look die je wilt, sla hem hier op en gebruik hem in je volgende video opnieuw.';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'Tekst die deze stijl al gebruikt, houdt zijn look.';

  @override
  String get videoEditorEffectStylesTitle => 'Effectstijlen';

  @override
  String get videoEditorEffectStylesReadyMade => 'Kant-en-klaar';

  @override
  String get videoEditorEffectStyleHomeVideo => 'Homevideo';

  @override
  String get videoEditorEffectStyleSilentMovie => 'Stomme film';

  @override
  String get videoEditorEffectStyleDaydream => 'Dagdroom';

  @override
  String get videoEditorEffectStyleSummerEvening => 'Zomeravond';

  @override
  String get videoEditorEffectStyleClubNight => 'Clubnacht';

  @override
  String get videoEditorEffectStyleNeonRain => 'Neonregen';

  @override
  String get videoEditorEffectStyleHauntedNight => 'Spookuur';

  @override
  String get videoEditorEffectStyleComicAction => 'Stripactie';

  @override
  String get videoEditorEffectStylesSaveCurrent =>
      'Effecten van deze video opslaan';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'Een stijl toepassen vervangt de effecten van deze video. Met Ongedaan maken krijg je ze terug.';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'Voeg eerst een effect toe aan deze video en sla de look dan hier op.';

  @override
  String get videoEditorEffectStylesEmpty =>
      'Nog niets opgeslagen. Sla hier je mix van effecten op en geef je volgende video met één tik dezelfde look.';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'Video\'s die deze stijl al gebruiken, houden hun effecten.';

  @override
  String get videoEditorCaptionsPresetClassic => 'Klassiek';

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
  String get videoEditorCaptionsPresetHeadline => 'Kop';

  @override
  String get videoEditorCaptionsPresetTypewriter => 'Typemachine';

  @override
  String get videoEditorCaptionsPresetMarker => 'Marker';

  @override
  String get videoEditorCaptionsPresetScript => 'Kalligrafie';

  @override
  String get videoEditorCaptionsPresetRetro => 'Retro';

  @override
  String get videoEditorCaptionsPresetElegant => 'Elegant';

  @override
  String get videoEditorCaptionsPresetBubble => 'Bubbel';

  @override
  String get videoEditorCaptionsPresetNeon => 'Neon';

  @override
  String get videoEditorCaptionsPresetBold => 'Vet';

  @override
  String get videoEditorCaptionsPresetDreamy => 'Dromerig';

  @override
  String get videoEditorCaptionsPresetOcean => 'Oceaan';

  @override
  String get videoEditorCaptionsPresetSunny => 'Zonnig';

  @override
  String get videoEditorCaptionsPresetHandwritten => 'Handschrift';

  @override
  String get videoEditorCaptionsPresetSerif => 'Serif';

  @override
  String get videoEditorCaptionsPresetStamp => 'Stempel';

  @override
  String get videoEditorCaptionsPresetOutline => 'Contour';

  @override
  String get videoEditorCaptionsPresetSpotlight => 'Spotlight';

  @override
  String get videoEditorCaptionsPresetHype => 'Hype';

  @override
  String get videoEditorCaptionsPresetMinimal => 'Minimaal';

  @override
  String get videoEditorCaptionsPresetHighlighter => 'Markeerstift';

  @override
  String get videoEditorCaptionsPresetGlow => 'Gloed';

  @override
  String get videoEditorCaptionsPresetComic => 'Strip';

  @override
  String get videoEditorCaptionsPresetCandy => 'Snoep';

  @override
  String get videoEditorCaptionsPresetArcade => 'Arcade';

  @override
  String get videoEditorCaptionsPresetCinema => 'Bioscoop';

  @override
  String get videoEditorCaptionsPresetWordBox => 'Woordvak';

  @override
  String get videoEditorCaptionsPresetWordPop => 'Woord-pop';

  @override
  String get videoEditorCaptionsPresetSingAlong => 'Meezingen';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'Autocue';

  @override
  String get videoEditorCaptionsPresetOneWord => 'Eén woord';

  @override
  String get videoEditorCaptionsPresetTyping => 'Typen';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'Bioscoopgeel';

  @override
  String get videoEditorCaptionsPresetTerminal => 'Terminal';

  @override
  String get videoEditorOpenTextSemanticLabel => 'Teksteditor openen';

  @override
  String get videoEditorOpenDrawSemanticLabel => 'Tekeneditor openen';

  @override
  String get videoEditorOpenBlurSemanticLabel =>
      'Een deel van de video vervagen of pixeleren';

  @override
  String get videoEditorOpenFilterSemanticLabel => 'Filtereditor openen';

  @override
  String get videoEditorOpenStickerSemanticLabel => 'Stickereditor openen';

  @override
  String get videoEditorAudioVisualizerLabel => 'Visualizer';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      'Voeg een visualizer toe die meebeweegt met het geluid';

  @override
  String get videoEditorAudioVisualizerColorLabel => 'Kleur van de visualizer';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'Balken';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'Spiegel';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'Golf';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'Cirkel';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'Stem';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'Blokken';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'Blob';

  @override
  String get videoEditorAudioVisualizerAdd => 'Visualizer toevoegen';

  @override
  String get videoEditorAudioVisualizerDensityLabel => 'Dichtheid';

  @override
  String get videoEditorAudioVisualizerDensityFewer => 'Minder';

  @override
  String get videoEditorAudioVisualizerDensityMore => 'Meer';

  @override
  String get videoEditorAudioVisualizerReactionLabel => 'Reactie';

  @override
  String get videoEditorAudioVisualizerReactionCalm => 'Rustig';

  @override
  String get videoEditorAudioVisualizerReactionLively => 'Levendig';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'Balkbreedte';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => 'Smal';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => 'Breed';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'Voorbeeldbeat';

  @override
  String get videoEditorSaveDraftTitle => 'Je concept opslaan?';

  @override
  String get videoEditorSaveDraftSubtitle =>
      'Bewaar je bewerkingen voor later, of verwerp ze en verlaat de editor.';

  @override
  String get videoEditorSaveDraftButton => 'Concept opslaan';

  @override
  String get videoEditorDiscardChangesButton => 'Wijzigingen verwerpen';

  @override
  String get videoEditorKeepEditingButton => 'Doorgaan met bewerken';

  @override
  String get videoEditorDeleteLayerDropZone =>
      'Sleepzone om laag te verwijderen';

  @override
  String get videoEditorReleaseToDeleteLayer =>
      'Loslaten om laag te verwijderen';

  @override
  String get videoEditorDoneLabel => 'Gereed';

  @override
  String get videoEditorPlayPauseSemanticLabel => 'Video afspelen of pauzeren';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return 'Ongeldige splitpositie. Beide clips moeten minimaal $minDurationMs ms lang zijn.';
  }

  @override
  String get videoEditorSaveSelectedClip => 'Geselecteerde clip opslaan';

  @override
  String get videoEditorSaveClip => 'Clip opslaan';

  @override
  String get videoEditorClipSavedSuccess => 'Clip opgeslagen in bibliotheek';

  @override
  String get videoEditorClipSaveFailed => 'Clip opslaan mislukt';

  @override
  String get videoEditorColorPickerSemanticLabel => 'Kleurkiezer';

  @override
  String get videoEditorUndoSemanticLabel => 'Ongedaan maken';

  @override
  String get videoEditorRedoSemanticLabel => 'Opnieuw';

  @override
  String get videoEditorTextColorSemanticLabel => 'Tekstkleur';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'Tekstuitlijning';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'Tekstachtergrond';

  @override
  String get videoEditorTextDontWrap => 'Niet afbreken';

  @override
  String get videoEditorTextWrapAtEdges => 'Afbreken bij de rand';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'Tekststijl';

  @override
  String get videoEditorTextOutline => 'Contour';

  @override
  String get videoEditorTextOutlineThickness => 'Contourdikte';

  @override
  String get videoEditorTextOutlineColor => 'Contourkleur';

  @override
  String get videoEditorTextShadow => 'Schaduw';

  @override
  String get videoEditorTextShadowStrength => 'Schaduwsterkte';

  @override
  String get videoEditorTextShadowColor => 'Schaduwkleur';

  @override
  String get videoEditorTextLook => 'Effect';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'Glans';

  @override
  String get videoEditorTextLookHollow => 'Hol';

  @override
  String get videoEditorTextLookChrome => 'Chroom';

  @override
  String get videoEditorTextLookBreathe => 'Ademen';

  @override
  String get videoEditorTextLookEclipse => 'Eclips';

  @override
  String get videoEditorTextLookOnFire => 'In vlammen';

  @override
  String get videoEditorTextLookGold => 'Goud';

  @override
  String get videoEditorTextLookFillUp => 'Vollopen';

  @override
  String get videoEditorTextLookDrip => 'Druipend';

  @override
  String get videoEditorTextLookPixel => 'Pixel';

  @override
  String get videoEditorTextLookJelly => 'Gelei';

  @override
  String get videoEditorTextLookZoomTrail => 'Zoomspoor';

  @override
  String get videoEditorTextLookSnowedIn => 'Ingesneeuwd';

  @override
  String get videoEditorTextLookDancing => 'Dansend';

  @override
  String get videoEditorTextLookScramble => 'Ontcijferen';

  @override
  String get videoEditorTextLookLava => 'Lava';

  @override
  String get videoEditorTextLookCodeRain => 'Coderegen';

  @override
  String get videoEditorTextLookSplitFlap => 'Klapbord';

  @override
  String get videoEditorTextLookEarthquake => 'Aardbeving';

  @override
  String get videoEditorTextLookShatter => 'Scherven';

  @override
  String get videoEditorTextLookCoinFlip => 'Muntworp';

  @override
  String get videoEditorTextLookDomino => 'Domino';

  @override
  String get videoEditorTextLookOnStrings => 'Aan touw';

  @override
  String get videoEditorTextLookRansomNote => 'Dreigbrief';

  @override
  String get videoEditorTextLookMagnifier => 'Loep';

  @override
  String get videoEditorTextLookLeopard => 'Luipaard';

  @override
  String get videoEditorTextLookDiscoBall => 'Discobal';

  @override
  String get videoEditorTextLookSprayPaint => 'Spuitverf';

  @override
  String get videoEditorTextLookSynthwave => 'Synthwave';

  @override
  String get videoEditorTextLookTumble => 'Tuimelend';

  @override
  String get videoEditorTextLookBlownAway => 'Weggewaaid';

  @override
  String get videoEditorTextLookGooglyEyes => 'Wiebeloogjes';

  @override
  String get videoEditorTextLookLittleLegs => 'Beentjes';

  @override
  String get videoEditorTextLookRedacted => 'Zwartgelakt';

  @override
  String get videoEditorTextLookClouds => 'Wolken';

  @override
  String get videoEditorTextLookWordTiles => 'Letterblokjes';

  @override
  String get videoEditorTextLookSparkler => 'Sterretje';

  @override
  String get videoEditorTextLookContourLines => 'Hoogtelijnen';

  @override
  String get videoEditorTextLookSlotMachine => 'Gokkast';

  @override
  String get videoEditorTextLookPopcorn => 'Popcorn';

  @override
  String get videoEditorTextLookWhirlwind => 'Wervelwind';

  @override
  String get videoEditorTextLookParachutes => 'Parachutes';

  @override
  String get videoEditorTextLookStrength => 'Effectsterkte';

  @override
  String get videoEditorTextLineHeight => 'Regelhoogte';

  @override
  String get videoEditorTextLetterSpacing => 'Letterafstand';

  @override
  String get videoEditorTextBold => 'Vet';

  @override
  String get videoEditorTextItalic => 'Cursief';

  @override
  String get videoEditorTextUnderline => 'Onderstrepen';

  @override
  String get videoEditorTextStrikethrough => 'Doorhalen';

  @override
  String get videoEditorTextUppercase => 'Hoofdletters';

  @override
  String get videoEditorTextCurve => 'Kromming';

  @override
  String get videoEditorTextStyleFormat => 'Opmaak';

  @override
  String get videoEditorTextThickness => 'Dikte';

  @override
  String get videoEditorTextStrength => 'Sterkte';

  @override
  String get videoEditorTextStyleInUse => 'In gebruik';

  @override
  String get videoEditorTextFillSolid => 'Effen';

  @override
  String get videoEditorTextFillGradient => 'Verloop';

  @override
  String get videoEditorTextGradientPresets => 'Voorinstellingen';

  @override
  String get videoEditorTextGradientColors => 'Kleuren';

  @override
  String get videoEditorTextGradientAddColor => 'Kleur toevoegen';

  @override
  String get videoEditorTextGradientRemoveColor => 'Laatste kleur verwijderen';

  @override
  String get videoEditorTextGradientSunset => 'Zonsondergang';

  @override
  String get videoEditorTextGradientOcean => 'Oceaan';

  @override
  String get videoEditorTextGradientRainbow => 'Regenboog';

  @override
  String get videoEditorTextGradientMint => 'Munt';

  @override
  String get videoEditorTextGradientCandy => 'Snoep';

  @override
  String get videoEditorTextGradientAurora => 'Noorderlicht';

  @override
  String get videoEditorTextGradientLeftToRight => 'Van links naar rechts';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight =>
      'Van linksboven naar rechtsonder';

  @override
  String get videoEditorTextGradientTopToBottom => 'Van boven naar beneden';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft =>
      'Van rechtsboven naar linksonder';

  @override
  String get videoEditorTextGradientRightToLeft => 'Van rechts naar links';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft =>
      'Van rechtsonder naar linksboven';

  @override
  String get videoEditorTextGradientBottomToTop => 'Van beneden naar boven';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight =>
      'Van linksonder naar rechtsboven';

  @override
  String get videoEditorFontSemanticLabel => 'Lettertype';

  @override
  String get videoEditorFontCategorySans => 'Schreefloos';

  @override
  String get videoEditorFontCategoryHeadline => 'Koppen';

  @override
  String get videoEditorFontCategoryScript => 'Schrijf- en handschrift';

  @override
  String get videoEditorFontCategorySerif => 'Schreef';

  @override
  String get videoEditorFontCategoryEffect => 'Contour en effect';

  @override
  String get videoEditorFontCategoryMono => 'Mono en tech';

  @override
  String get videoEditorFontCategoryThemed => 'Thema';

  @override
  String get videoEditorFontCategoryOtherScripts => 'Andere schriften';

  @override
  String get videoEditorStickerCategoryParty => 'Feest en muziek';

  @override
  String get videoEditorStickerCategoryHands => 'Handen en gezichten';

  @override
  String get videoEditorStickerCategoryRetro => 'Retro en tech';

  @override
  String get videoEditorStickerCategoryTravel => 'Sport en reizen';

  @override
  String get videoEditorStickerCategorySigns => 'Borden';

  @override
  String get videoEditorStickerCategoryEveryday => 'Dagelijks en beauty';

  @override
  String get videoEditorNoStickersFound => 'Geen stickers gevonden';

  @override
  String get videoEditorNoStickersAvailable => 'Geen stickers beschikbaar';

  @override
  String get videoEditorFailedLoadStickers => 'Stickers laden mislukt';

  @override
  String get videoEditorVoiceOverLabel => 'Voice-over';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return 'Opname $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel => 'Een voice-over opnemen';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel => 'Opname starten';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => 'Opname stoppen';

  @override
  String get videoEditorVoiceOverHint =>
      'Tik om op te nemen. Voeg zoveel opnames toe als je wilt.';

  @override
  String get videoEditorCensorHint => 'Sleep over wat je wilt verbergen.';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opnames',
      one: '1 opname',
      zero: 'Nog geen opnames',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => 'Laatste opname verwijderen';

  @override
  String get videoEditorVoiceOverPermissionTitle => 'Microfoontoegang vereist';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'Geef toegang tot de microfoon om een voice-over op te nemen.';

  @override
  String get videoEditorVoiceOverOpenSettings => 'Instellingen openen';

  @override
  String get videoEditorVoiceOverRecordingStarted => 'Opname gestart';

  @override
  String get videoEditorVoiceOverRecordingSaved => 'Opname opgeslagen';

  @override
  String get videoEditorVoiceOverTooLong => 'Opname is langer dan je video';

  @override
  String get videoEditorPlaySemanticLabel => 'Afspelen';

  @override
  String get videoEditorPauseSemanticLabel => 'Pauzeren';

  @override
  String get videoEditorVolumeSemanticLabel => 'Volume aanpassen';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return 'Volume $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => 'Schuif om aan te passen';

  @override
  String get videoEditorDetachLabel => 'Losmaken';

  @override
  String get videoEditorDetachSemanticLabel =>
      'Geselecteerde clip losmaken van de tijdlijn';

  @override
  String get videoEditorDetachTitle => 'Clip losmaken';

  @override
  String get videoEditorDetachDescription =>
      'De clip gaat naar het canvas, waar je hem overal kunt neerzetten. Wat komt er op de tijdlijn voor in de plaats?';

  @override
  String get videoEditorDetachReplaceRemove => 'Niets';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'Gat dichten – alles erna begint eerder.';

  @override
  String get videoEditorDetachReplaceColor => 'Kleur';

  @override
  String get videoEditorDetachReplaceColorDetail =>
      'Houdt een effen kleur vast zolang de clip duurde.';

  @override
  String get videoEditorDetachReplaceImage => 'Foto';

  @override
  String get videoEditorDetachReplaceImageDetail =>
      'Maak een foto die zijn plek inneemt.';

  @override
  String get videoEditorDetachedClipLabel => 'Losgemaakte clip';

  @override
  String get videoEditorDetachProgressLabel => 'Clip wordt losgemaakt…';

  @override
  String get videoEditorDetachFailed =>
      'Kon die clip niet losmaken. Je tijdlijn blijft ongewijzigd.';

  @override
  String get videoEditorFreezeFrameLabel => 'Bevriezen';

  @override
  String get videoEditorFreezeFrameSemanticLabel =>
      'Frame onder de afspeelkop bevriezen';

  @override
  String get videoEditorFreezeFrameProgressLabel => 'Frame wordt bevroren…';

  @override
  String get videoEditorFreezeFrameFailed =>
      'Kon dat frame niet bevriezen. Je tijdlijn blijft ongewijzigd.';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'Zet de afspeelkop op de geselecteerde clip om een frame te bevriezen.';

  @override
  String get videoEditorDetachImagePickFailed => 'Kon die foto niet laden.';

  @override
  String get videoEditorReattachLabel => 'Terugzetten';

  @override
  String get videoEditorReattachSemanticLabel =>
      'Geselecteerde clip terugzetten op de tijdlijn';

  @override
  String get videoEditorBackdropLabel => 'Achtergrond';

  @override
  String get videoEditorBackdropSemanticLabel =>
      'De achtergrond van deze plek wijzigen';

  @override
  String get videoEditorBackdropTitle => 'Achtergrond wijzigen';

  @override
  String get videoEditorBackdropDescription =>
      'Deze plek houdt een stilstaand beeld vast zolang de losgemaakte clip duurde. Wat moet het laten zien?';

  @override
  String get videoEditorBackdropColorDetail =>
      'Kies een effen kleur, of pas de huidige aan.';

  @override
  String get videoEditorBackdropImageDetail =>
      'Maak een nieuwe foto die de plek vasthoudt.';

  @override
  String get videoEditorBackdropProgressLabel => 'Achtergrond wordt gewijzigd…';

  @override
  String get videoEditorBackdropFailed =>
      'Kon die achtergrond niet wijzigen. De plek houdt de vorige.';

  @override
  String get videoEditorChromaKeyLabel => 'Kleurmasker';

  @override
  String get videoEditorChromaKeyTitle => 'Kleurmasker';

  @override
  String get videoEditorChromaKeySemanticLabel =>
      'Kleurmasker voor deze clip instellen';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel =>
      'Kleurmaskerwijzigingen verwerpen';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel => 'Kleurmasker toepassen';

  @override
  String get videoEditorOpacityLabel => 'Dekking';

  @override
  String get videoEditorOpacitySemanticLabel =>
      'Instellen hoe doorzichtig de geselecteerde laag is';

  @override
  String get videoEditorBlendLabel => 'Overvloeien';

  @override
  String get videoEditorBlendSemanticLabel =>
      'Laat de geselecteerde laag overvloeien met de video eronder';

  @override
  String get videoEditorBlendModeNormal => 'Normaal';

  @override
  String get videoEditorBlendModeMultiply => 'Vermenigvuldigen';

  @override
  String get videoEditorBlendModeScreen => 'Bleken';

  @override
  String get videoEditorBlendModeOverlay => 'Bedekken';

  @override
  String get videoEditorBlendModeSoftLight => 'Zacht licht';

  @override
  String get videoEditorBlendModeDarken => 'Donkerder';

  @override
  String get videoEditorBlendModeLighten => 'Lichter';

  @override
  String get videoEditorBlendModeAdd => 'Optellen';

  @override
  String get videoEditorBlendModeDifference => 'Verschil';

  @override
  String get videoEditorShapeMaskLabel => 'Vormmasker';

  @override
  String get videoEditorShapeMaskSemanticLabel =>
      'Toon het geselecteerde item in een vorm';

  @override
  String get videoEditorShapeMaskHint =>
      'Sleep om de vorm te verplaatsen. Knijp om hem te vergroten, te verkleinen of te draaien, of sleep aan een greep om hem uit te rekken.';

  @override
  String get videoEditorShapeMaskNone => 'Geen';

  @override
  String get videoEditorShapeMaskCustom => 'Eigen';

  @override
  String get videoEditorShapeMaskDrawHint =>
      'Tik om punten rond het gebied te zetten.';

  @override
  String get videoEditorShapeMaskCloseHint =>
      'Tik op het eerste punt om de vorm te sluiten.';

  @override
  String get videoEditorShapeMaskPointsHint =>
      'Sleep een punt om het te verplaatsen. Sleep een klein rondje om een punt toe te voegen.';

  @override
  String get videoEditorShapeMaskDeletePoint => 'Punt verwijderen';

  @override
  String get videoEditorShapeMaskCircle => 'Cirkel';

  @override
  String get videoEditorShapeMaskRectangle => 'Rechthoek';

  @override
  String get videoEditorShapeMaskHeart => 'Hart';

  @override
  String get videoEditorShapeMaskStar => 'Ster';

  @override
  String get videoEditorShapeMaskTriangle => 'Driehoek';

  @override
  String get videoEditorShapeMaskDiamond => 'Ruit';

  @override
  String get videoEditorShapeMaskHexagon => 'Zeshoek';

  @override
  String get videoEditorShapeMaskSpeechBubble => 'Ballon';

  @override
  String get videoEditorShapeMaskLinear => 'Lineair';

  @override
  String get videoEditorShapeMaskInvert => 'Omkeren';

  @override
  String get videoEditorShapeMaskSoftnessLabel => 'Zachtheid';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'Scherp';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'Zacht';

  @override
  String get videoEditorShapeMaskCornersLabel => 'Hoeken';

  @override
  String get videoEditorShapeMaskCornersSquare => 'Recht';

  @override
  String get videoEditorShapeMaskCornersRound => 'Rond';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'Voeg een keyframe toe, verplaats de afspeelkop en open dan het masker opnieuw om de vorm te verschuiven, te schalen, te draaien of zachter te maken. Die glijdt van keyframe naar keyframe.';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel =>
      'Keyframes van het vormmasker bewerken';

  @override
  String get videoEditorShapeMaskBackgroundLabel => 'Achtergrond';

  @override
  String get videoEditorChromaKeyAutoDetect => 'Automatisch detecteren';

  @override
  String get videoEditorChromaKeyPresetGreen => 'Groen';

  @override
  String get videoEditorChromaKeyPresetBlue => 'Blauw';

  @override
  String get videoEditorChromaKeyScreenColorLabel => 'Te maskeren kleur';

  @override
  String get videoEditorChromaKeyAmountLabel => 'Sterkte';

  @override
  String get videoEditorChromaKeyAmountHint =>
      'Hoeveel van de gemaskeerde kleur verdwijnt';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'Zachte rand';

  @override
  String get videoEditorChromaKeyEdgeHint =>
      'Maakt de uitsnede zachter zodat haar niet rafelt';

  @override
  String get videoEditorChromaKeySpillLabel => 'Kleurzweem weghalen';

  @override
  String get videoEditorChromaKeySpillHint =>
      'Haalt de zweem van de gemaskeerde kleur van je onderwerp af';

  @override
  String get videoEditorChromaKeyFineTune => 'Fijnafstelling';

  @override
  String get videoEditorChromaKeyBackgroundLabel => 'Vervangen door';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'Niets';

  @override
  String get videoEditorChromaKeyBackgroundBlack => 'Zwart';

  @override
  String get videoEditorChromaKeyBackgroundColor => 'Kleur';

  @override
  String get videoEditorChromaKeyBackgroundImage => 'Foto';

  @override
  String get videoEditorChromaKeyBackgroundVideo => 'Clip';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      'Wat achter de clip zit, schijnt erdoorheen.';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      'Wil je je achtergrond vervangen? Een felle kleur of een gelijkmatig verlichte witte muur werkt, zolang die het hele beeld vult en je die kleur niet draagt.';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      'Geen egale kleur gevonden langs de randen van het beeld. Kies de kleur liever zelf.';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'Het lezen van de clip duurde te lang. Probeer Automatisch detecteren opnieuw, of kies de kleur zelf.';

  @override
  String get videoEditorChromaKeyTapToPick => 'Tik op de kleur die weg moet';

  @override
  String get videoEditorChromaKeyDetecting => 'Kleur wordt gezocht…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'Kies een clip';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'Je bibliotheek is leeg. Bewaar eerst een clip en gebruik die dan als achtergrond.';

  @override
  String get videoEditorChromaKeyImagePickFailed =>
      'Kon die afbeelding niet laden.';

  @override
  String get videoEditorChromaKeyRemove => 'Kleurmasker verwijderen';

  @override
  String get videoEditorChromaKeyFailed =>
      'Kon het kleurmasker niet toepassen. Je clip blijft ongewijzigd.';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'Kon het kleurmasker niet verwijderen. Je clip blijft ongewijzigd.';

  @override
  String get videoEditorChromaKeyApplying => 'Kleurmasker wordt toegepast…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'Dit toestel kan de live voorbeeldweergave niet tonen. Je instellingen gelden nog steeds bij het exporteren.';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'Clip $index';
  }

  @override
  String get videoEditorDeleteLabel => 'Verwijderen';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel =>
      'Geselecteerd item verwijderen';

  @override
  String get videoEditorStopMotionFramesPerImageLabel => 'Frames per beeld';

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
    return '$count frames per beeld';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'Stop-motion-beeld $position van $total';
  }

  @override
  String get videoEditorEditLabel => 'Bewerken';

  @override
  String get videoEditorEditSelectedItemSemanticLabel =>
      'Geselecteerd item bewerken';

  @override
  String get videoEditorDuplicateLabel => 'Dupliceren';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel =>
      'Geselecteerd item dupliceren';

  @override
  String get videoEditorCombineLabel => 'Combineren';

  @override
  String get videoEditorSeparateLabel => 'Scheiden';

  @override
  String get videoEditorSeparateDrawingSemanticLabel =>
      'Tekening in losse streken scheiden';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      'Geselecteerde tekeningen samenvoegen tot één laag';

  @override
  String get videoEditorSplitLabel => 'Splitsen';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel =>
      'Geselecteerde clip splitsen';

  @override
  String get videoEditorExtractAudioLabel => 'Audio extraheren';

  @override
  String get videoEditorClipAudioTitle => 'Clip-audio';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'Audio uit clip extraheren en origineel dempen';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      'Kan audio niet extraheren: clip is niet lokaal beschikbaar.';

  @override
  String get videoEditorExtractAudioFailed =>
      'Kon audio niet extraheren. Probeer het opnieuw.';

  @override
  String get videoEditorSpeedLabel => 'Snelheid';

  @override
  String get videoEditorSetClipSpeedSemanticLabel =>
      'Afspeelsnelheid voor geselecteerd clip instellen';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel =>
      'Afspeelsnelheid voor geselecteerd geluid instellen';

  @override
  String get videoEditorReverseLabel => 'Omgekeerd';

  @override
  String get videoEditorReverseClipSemanticLabel =>
      'Omgekeerde weergave voor geselecteerde clip in-/uitschakelen';

  @override
  String get videoEditorReverseProgressLabel =>
      'Een moment, we draaien je clip om';

  @override
  String get videoEditorTransformLabel => 'Transformeren';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      'Geselecteerde clip bijsnijden, draaien of spiegelen';

  @override
  String get videoEditorTransformProgressLabel =>
      'Een moment, we transformeren je clip';

  @override
  String get videoEditorTransformFailed =>
      'Kan clip niet transformeren. Probeer het opnieuw.';

  @override
  String get videoEditorTransformNoLocalFile =>
      'Transformeren niet mogelijk: clip is niet lokaal beschikbaar.';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      'Geselecteerd frame bijsnijden, draaien of spiegelen';

  @override
  String get videoEditorTransformFrameProgressLabel =>
      'Momentje, we transformeren je frame';

  @override
  String get videoEditorTransformFrameFailed =>
      'Frame kon niet worden getransformeerd. Probeer het opnieuw.';

  @override
  String get videoEditorTransformRotateLabel => 'Draaien';

  @override
  String get videoEditorTransformFlipLabel => 'Spiegelen';

  @override
  String get videoEditorTransformResetLabel => 'Resetten';

  @override
  String get videoEditorTransformApplySemanticLabel =>
      'Transformatie toepassen';

  @override
  String get videoEditorTransformCancelSemanticLabel =>
      'Transformatie annuleren';

  @override
  String get videoEditorTransformPlayLabel => 'Afspelen';

  @override
  String get videoEditorTransformPauseLabel => 'Pauze';

  @override
  String get videoEditorReverseNoLocalFile =>
      'Kan niet omdraaien: clip is niet lokaal beschikbaar.';

  @override
  String get videoEditorReverseFailed =>
      'Kon clip niet omdraaien. Probeer het opnieuw.';

  @override
  String get videoEditorBoomerangLabel => 'Boomerang';

  @override
  String get videoEditorBoomerangClipSemanticLabel =>
      'Boomerang voor geselecteerde clip in-/uitschakelen';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      'Geselecteerde clips samen tot één boomerang maken';

  @override
  String get videoEditorBoomerangProgressLabel =>
      'Een moment, we maken je boomerang';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'Een boomerang speelt je beelden twee keer af. Kort ze eerst in tot $seconds s of minder.';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'Kan geen boomerang maken: clip is niet lokaal beschikbaar.';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      'Het originele beeldmateriaal is er niet meer, dus deze clip blijft een boomerang.';

  @override
  String get videoEditorBoomerangFailed =>
      'Kon geen boomerang maken. Probeer het opnieuw.';

  @override
  String get videoEditorStabilizeLabel => 'Stabiliseren';

  @override
  String get videoEditorStabilizeSemanticLabel =>
      'Stabilisatie voor geselecteerde clip in-/uitschakelen';

  @override
  String get videoEditorStabilizeProgressLabel =>
      'Een moment, we stabiliseren je clip';

  @override
  String get videoEditorStabilizeZoomHint =>
      'Zoomt iets in om het beeld stil te houden.';

  @override
  String get videoEditorUnstabilizeProgressLabel =>
      'Een moment, we halen het origineel terug';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      'Kan niet stabiliseren: clip is niet lokaal beschikbaar.';

  @override
  String get videoEditorStabilizeFailed =>
      'Kon clip niet stabiliseren. Probeer het opnieuw.';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      'Het originele beeldmateriaal is er niet meer, dus deze clip blijft gestabiliseerd.';

  @override
  String get videoEditorUnstabilizeFailed =>
      'Kon stabilisatie niet uitzetten. Probeer het opnieuw.';

  @override
  String get videoEditorSpeedSheetTitle => 'Clipsnelheid';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'Geluidssnelheid';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return 'Snelheid $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => 'Constant';

  @override
  String get videoEditorSpeedModeCurve => 'Curve';

  @override
  String get videoEditorSpeedSmoothTitle => 'Vloeiende slow motion';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'Mengt beelden zodat slow motion vloeit. Snelle bewegingen kunnen spookbeelden geven.';

  @override
  String get videoEditorSpeedSmoothUnavailable =>
      'Maak de clip trager dan 1× om hem vloeiend te maken.';

  @override
  String get videoEditorSpeedCurveCustom => 'Eigen';

  @override
  String get videoEditorSpeedCurveMontage => 'Montage';

  @override
  String get videoEditorSpeedCurveHero => 'Held';

  @override
  String get videoEditorSpeedCurveBullet => 'Bullet time';

  @override
  String get videoEditorSpeedCurveFlashIn => 'Snel erin';

  @override
  String get videoEditorSpeedCurveFlashOut => 'Snel eruit';

  @override
  String get videoEditorSpeedCurveHint =>
      'Sleep een punt omhoog om te versnellen, omlaag om te vertragen';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return 'Snelheidspunt $index van $total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return 'Duurt $seconds s';
  }

  @override
  String get videoEditorFadeLabel => 'Faden';

  @override
  String get videoEditorFadeSoundSemanticLabel =>
      'In- en uitfaden voor geselecteerd geluid instellen';

  @override
  String get videoEditorFadeEffectSemanticLabel =>
      'In- en uitfaden voor geselecteerd effect instellen';

  @override
  String get videoEditorFadeSheetTitle => 'In- en uitfaden';

  @override
  String get videoEditorFadeInLabel => 'Infaden';

  @override
  String get videoEditorFadeOutLabel => 'Uitfaden';

  @override
  String get videoEditorDuckingLabel => 'Ducking';

  @override
  String get videoEditorDuckingSemanticLabel =>
      'Geselecteerd geluid zachter zetten terwijl iemand praat';

  @override
  String get videoEditorFitClipsLabel => 'Clips passend maken';

  @override
  String get videoEditorFitClipsSemanticLabel =>
      'Clips passend maken op dit geluid';

  @override
  String get videoEditorUnlockClipsSemanticLabel =>
      'Clips loskoppelen van dit geluid';

  @override
  String get videoEditorClipsFitToSound =>
      'De clips passen op het geluid. Trim je er één, dan passen de andere zich aan.';

  @override
  String get videoEditorClipsUnlockedFromSound =>
      'Clips losgekoppeld van het geluid.';

  @override
  String get videoEditorClipsCannotFitSound => 'Te veel clips voor dit geluid.';

  @override
  String get videoEditorSoundLockedSemanticLabel =>
      'Clips gekoppeld aan dit geluid';

  @override
  String get videoEditorDuckingSheetTitle => 'Ruimte voor stemmen';

  @override
  String get videoEditorDuckingSwitchLabel => 'Zachter terwijl iemand praat';

  @override
  String get videoEditorDuckingDescription =>
      'Wordt zachter zodra de voice-over praat en komt daarna terug.';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'Neem een voice-over op en dit geluid wordt zachter zodra je praat.';

  @override
  String get videoEditorDuckingStrengthLabel => 'Hoeveel zachter';

  @override
  String get videoEditorVoiceEffectLabel => 'Stem';

  @override
  String get videoEditorVoiceEffectSemanticLabel =>
      'Voeg een stemeffect toe aan het geselecteerde geluid';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'Stemeffecten';

  @override
  String get videoEditorVoiceEffectOriginal => 'Origineel';

  @override
  String get videoEditorVoiceEffectHighPitch => 'Helium';

  @override
  String get videoEditorVoiceEffectLowPitch => 'Diep';

  @override
  String get videoEditorVoiceEffectRobot => 'Robot';

  @override
  String get videoEditorVoiceEffectEcho => 'Echo';

  @override
  String get videoEditorVoiceEffectReverb => 'Galm';

  @override
  String get videoEditorVoiceEffectTelephone => 'Telefoon';

  @override
  String get videoEditorVoiceEffectMegaphone => 'Megafoon';

  @override
  String get videoEditorVoiceEffectUnderwater => 'Onder water';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'Slowed + reverb';

  @override
  String get videoEditorVoiceEffectPitch => 'Toonhoogte';

  @override
  String get videoEditorVoiceEffectOriginalDescription =>
      'Precies zoals opgenomen';

  @override
  String get videoEditorVoiceEffectHighPitchDescription => 'Hoog en piepend';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => 'Laag en machtig';

  @override
  String get videoEditorVoiceEffectRobotDescription => 'Vlak en metaalachtig';

  @override
  String get videoEditorVoiceEffectEchoDescription =>
      'Kaatst steeds weer terug';

  @override
  String get videoEditorVoiceEffectReverbDescription =>
      'Galmt na als in een grote zaal';

  @override
  String get videoEditorVoiceEffectTelephoneDescription =>
      'Dun, als door een oude telefoon';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription => 'Hard en krassend';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription => 'Dof en golvend';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription =>
      'Traag, laag en dromerig';

  @override
  String get videoEditorVoiceEffectLessNoise => 'Minder ruis';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'Haalt geruis, ventilatoren en kamergeluid weg';

  @override
  String get videoEditorVoiceEffectApplying => 'Stemeffect toepassen';

  @override
  String get videoEditorVoiceEffectFailed =>
      'Stem kon niet worden veranderd. Probeer het opnieuw.';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel =>
      'Wijzig de lage, middelste en hoge tonen van de geselecteerde clip';

  @override
  String get videoEditorEqualizerSoundSemanticLabel =>
      'Wijzig de lage, middelste en hoge tonen van het geselecteerde geluid';

  @override
  String get videoEditorEqualizerSheetTitle => 'Equalizer';

  @override
  String get videoEditorEqualizerVoice => 'Heldere stem';

  @override
  String get videoEditorEqualizerBassy => 'Meer bas';

  @override
  String get videoEditorEqualizerBright => 'Helderder';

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
  String get videoEditorEqualizerCurveHint => 'Sleep een punt omhoog of omlaag';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return '$frequency verlagen';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return '$frequency verhogen';
  }

  @override
  String get videoEditorTransitionSheetTitle => 'Overgang';

  @override
  String get videoEditorTransitionNone => 'Geen';

  @override
  String get videoEditorTransitionDissolve => 'Vervloeien';

  @override
  String get videoEditorTransitionFadeToBlack => 'Vervagen naar zwart';

  @override
  String get videoEditorTransitionFadeToWhite => 'Vervagen naar wit';

  @override
  String get videoEditorTransitionSlide => 'Schuiven';

  @override
  String get videoEditorTransitionPush => 'Duwen';

  @override
  String get videoEditorTransitionWipe => 'Vegen';

  @override
  String get videoEditorTransitionZoomIn => 'Inzoomen';

  @override
  String get videoEditorTransitionZoomOut => 'Uitzoomen';

  @override
  String get videoEditorTransitionSpin => 'Draaien';

  @override
  String get videoEditorTransitionWhipPan => 'Snelle pan';

  @override
  String get videoEditorTransitionBlur => 'Vervagen';

  @override
  String get videoEditorTransitionGlitch => 'Glitch';

  @override
  String get videoEditorTransitionFlash => 'Flits';

  @override
  String get videoEditorTransitionIris => 'Iris';

  @override
  String get videoEditorTransitionStretch => 'Uitrekken';

  @override
  String get videoEditorTransitionLightLeak => 'Lichtlek';

  @override
  String get videoEditorTransitionClockWipe => 'Klokvegen';

  @override
  String get videoEditorTransitionDiagonalWipe => 'Diagonaal vegen';

  @override
  String get videoEditorTransitionFlip => 'Omslaan';

  @override
  String get videoEditorTransitionCube => 'Kubus';

  @override
  String get videoEditorTransitionInk => 'Inkt';

  @override
  String get videoEditorTransitionGlass => 'Gebroken glas';

  @override
  String get videoEditorTransitionWave => 'Watergolf';

  @override
  String get videoEditorTransitionSmoke => 'Rook';

  @override
  String get videoEditorTransitionButtonSemanticLabel => 'Overgang bewerken';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'Loop-overgang';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel =>
      'Loop-overgang bewerken';

  @override
  String get videoEditorTransitionDuration => 'Duur';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      'Ingekort zodat deze niet overlapt met de aangrenzende overgang.';

  @override
  String get videoEditorTransitionCurve => 'Curve';

  @override
  String get videoEditorTransitionDirection => 'Richting';

  @override
  String get videoEditorTransitionDirectionLeft => 'Links';

  @override
  String get videoEditorTransitionDirectionRight => 'Rechts';

  @override
  String get videoEditorTransitionDirectionUp => 'Omhoog';

  @override
  String get videoEditorTransitionDirectionDown => 'Omlaag';

  @override
  String get videoEditorTransitionDirectionUpLeft => 'Linksboven';

  @override
  String get videoEditorTransitionDirectionUpRight => 'Rechtsboven';

  @override
  String get videoEditorTransitionDirectionDownLeft => 'Linksonder';

  @override
  String get videoEditorTransitionDirectionDownRight => 'Rechtsonder';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return 'Animatiecurve $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'Animatie';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel =>
      'Laaganimatie bewerken';

  @override
  String get videoEditorKeyframeAdd => 'Keyframe toevoegen';

  @override
  String get videoEditorKeyframeRemove => 'Keyframe verwijderen';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return 'Naar keyframe op $time';
  }

  @override
  String get videoEditorKeyframesLabel => 'Keyframes';

  @override
  String get videoEditorKeyframesButtonSemanticLabel =>
      'Keyframes van de laag bewerken';

  @override
  String get videoEditorKeyframesHint =>
      'Voeg een keyframe toe, verplaats de afspeelkop en verschuif, schaal of draai dan de laag. Die glijdt van keyframe naar keyframe.';

  @override
  String get videoEditorClipKeyframesHint =>
      'Voeg een keyframe toe, verplaats de afspeelkop en sleep, zoom of draai dan de video. Die glijdt van keyframe naar keyframe.';

  @override
  String get videoEditorClipKeyframesSemanticLabel =>
      'Clip pannen, zoomen en draaien';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel =>
      'Afspeelkop in de clip';

  @override
  String get videoEditorTrackLabel => 'Volgen';

  @override
  String get videoEditorTrackButtonSemanticLabel =>
      'Laat de laag iets volgen dat beweegt';

  @override
  String get videoEditorTrackRegionHint => 'Kader in wat dit moet volgen';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel =>
      'Kader vergroten of verkleinen';

  @override
  String get videoEditorTrackStartSemanticLabel => 'Volgen starten';

  @override
  String get videoEditorTrackProgressLabel => 'Volgt het door de clip…';

  @override
  String get videoEditorTrackUnavailable => 'Volgen werkt niet op deze clip.';

  @override
  String get videoEditorTrackNotFollowed =>
      'Dat lukte niet om te volgen. Kader iets in met meer details.';

  @override
  String get videoEditorTrackFailed =>
      'Volgen is niet gelukt. Probeer het opnieuw.';

  @override
  String get videoEditorTrackLostPartway =>
      'Halverwege uit het oog verloren. Vanaf daar staat de laag stil.';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      'Laat het effect iets volgen dat beweegt';

  @override
  String get videoEditorTrackEffectLostPartway =>
      'Halverwege uit het oog verloren. Vanaf daar staat het effect stil.';

  @override
  String get videoEditorEffectFollowsFramed => 'Volgt wat je hebt ingekaderd';

  @override
  String get videoEditorEffectStopFollowing => 'Niet meer volgen';

  @override
  String get videoEditorLoopLabel => 'Loop uitlijnen';

  @override
  String get videoEditorLoopSemanticLabel => 'Loop uitlijnen';

  @override
  String get videoEditorLoopAlreadySmooth => 'Deze loopt al vloeiend rond.';

  @override
  String get videoEditorLoopFailed =>
      'Loop controleren is niet gelukt. Probeer het opnieuw.';

  @override
  String get videoEditorLoopUnavailableTitle =>
      'Deze loop kan niet worden uitgelijnd';

  @override
  String get videoEditorLoopUnavailableBody =>
      'Loop uitlijnen laat het einde van je video aansluiten op het begin, zodat hij zonder zichtbare sprong herhaalt.';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'Hier verschilt het laatste beeld te veel van het eerste. Het werkt het best als de video eindigt zoals hij begon.';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'Hiervoor zijn gewone videoclips nodig, zonder overgangen, snelheidscurves, maskers, keyframes, foto\'s of stop-motion.';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return 'Dit werkt alleen voor video\'s tot $seconds seconden.';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      'Je laatste bewerking wordt nog verwerkt. Probeer het zo opnieuw.';

  @override
  String get videoEditorKeyframeEffect => 'Effect';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return 'Beweging van keyframe $from naar $to';
  }

  @override
  String get videoEditorLayerAnimationEnter => 'Ingang';

  @override
  String get videoEditorLayerAnimationLeave => 'Uitgang';

  @override
  String get videoEditorLayerAnimationFade => 'Vervagen';

  @override
  String get videoEditorLayerAnimationScale => 'Schaal';

  @override
  String get videoEditorLayerAnimationScaleFrom => 'Schalen vanaf';

  @override
  String get videoEditorLayerAnimationZoom => 'Zoom';

  @override
  String get videoEditorLayerAnimationLoop => 'Lus';

  @override
  String get videoEditorLayerAnimationWiggle => 'Wiebelen';

  @override
  String get videoEditorLayerAnimationBounce => 'Stuiteren';

  @override
  String get videoEditorLayerAnimationTypewriter => 'Typemachine';

  @override
  String get videoEditorLayerAnimationWordByWord => 'Woord voor woord';

  @override
  String get videoEditorLayerAnimationDrawOn => 'Lijn voor lijn';

  @override
  String get videoEditorLayerAnimationPulse => 'Pulseren';

  @override
  String get videoEditorLayerAnimationPulseTo => 'Krimpen tot';

  @override
  String get videoEditorLayerAnimationWiggleAngle => 'Kanteling';

  @override
  String get videoEditorLayerAnimationBounceHeight => 'Hoogte';

  @override
  String get videoEditorLayerAnimationFlipSideways => 'Zijwaarts';

  @override
  String get videoEditorLayerAnimationFlipOver => 'Van boven naar onder';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'Eigen punt';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'Tik op de video waar dit vandaan moet schuiven';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'Tik op de video waar dit naartoe moet schuiven';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel =>
      'Bewerken van tijdlijn voltooien';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel => 'Voorbeeld afspelen';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel => 'Voorbeeld pauzeren';

  @override
  String get videoEditorAudioUntitledSound => 'Naamloos geluid';

  @override
  String get videoEditorAudioUseSound => 'Gebruiken';

  @override
  String get videoEditorAudioOpenSoundDetails => 'Geluidsdetails openen';

  @override
  String get videoEditorAudioFileMissing =>
      'Audiobestand staat niet meer op dit apparaat';

  @override
  String get videoEditorAudioUntitled => 'Naamloos';

  @override
  String get videoEditorAudioAddAudio => 'Audio toevoegen';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle =>
      'Geen geluiden beschikbaar';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'Geluiden verschijnen hier wanneer creators audio delen';

  @override
  String get videoEditorAudioFailedToLoadTitle => 'Geluiden laden mislukt';

  @override
  String get videoEditorAudioSegmentInstruction =>
      'Selecteer het audiofragment voor je video';

  @override
  String get videoEditorAudioSnapToBeat => 'Uitlijnen op de beat';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tellen',
      one: '1 tel',
    );
    return '$seconds s · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'Looplengte';

  @override
  String get videoEditorAudioCategoryCommunity => 'Gemeenschap';

  @override
  String get videoEditorAudioCategoryMySounds => 'Mijn sounds';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => 'Effecten';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => 'Gumgereedschap';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => 'Markeergereedschap';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => 'Potloodgereedschap';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'Neongereedschap';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'Regenbooggereedschap';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel =>
      'Kalligrafiegereedschap';

  @override
  String get videoEditorTimelineLabel => 'Tijdlijn';

  @override
  String get videoEditorVideoLabel => 'Video';

  @override
  String get videoEditorFeedPreviewContent =>
      'Plaats geen content achter deze gebieden.';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine Originelen';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return 'We konden de animatie voor $names niet downloaden.';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'We konden een effect in deze video niet downloaden. Het voorbeeld speelt zonder.';

  @override
  String get videoEditorLookBlocked =>
      'Een effect in deze video is niet meer beschikbaar en wordt niet meer getoond.';

  @override
  String get videoEditorEffectUnsupported =>
      'Een effect in deze video werkt niet op dit apparaat en wordt niet getoond.';

  @override
  String get videoEditorStickersStill => 'Statisch';

  @override
  String get videoEditorStickersAnimated => 'Geanimeerd';

  @override
  String get videoEditorStickersModeSemanticLabel =>
      'Statische of geanimeerde stickers';

  @override
  String get videoEditorStickerSearchHint => 'Stickers zoeken...';

  @override
  String get videoEditorInfoStickersTitle => 'Info';

  @override
  String get videoEditorSocialStickersTitle => 'Sociaal';

  @override
  String get videoEditorSocialStickerMention => 'Vermelding';

  @override
  String get videoEditorSocialStickerHashtag => 'Hashtag';

  @override
  String get videoEditorSocialStickerSoundCredit => 'Geluid';

  @override
  String get videoEditorSocialStickerMentionSample => 'jouwnaam';

  @override
  String get videoEditorSocialStickerHashtagSample => 'hashtag';

  @override
  String get videoEditorSocialStickerChoosePerson => 'Kies iemand';

  @override
  String get videoEditorSocialStickerMentionNote =>
      'Diegene wordt vermeld in je post en krijgt een melding.';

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
      other: '+$count anderen',
      one: '+$count andere',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'Emma';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'Daan';

  @override
  String get videoEditorSocialStickerCrewAdd => 'Iemand toevoegen';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return '$name verwijderen';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return 'Sleep om $name te verplaatsen';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum =>
      'Voeg minstens twee mensen toe.';

  @override
  String get videoEditorSocialStickerCrewFull =>
      'Meer mensen passen niet op één sticker.';

  @override
  String get videoEditorSocialStickerCrewNote =>
      'Iedereen erop wordt vermeld in je post en krijgt een melding.';

  @override
  String get videoEditorSocialStickerHashtagHint => 'Typ een hashtag';

  @override
  String get videoEditorSocialStickerHashtagNote =>
      'Wordt ook toegevoegd aan de hashtags van je post.';

  @override
  String get videoEditorSocialStickerLyricHint =>
      'Een regel songtekst (optioneel)';

  @override
  String get videoEditorSocialStickerLink => 'Link';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'Webadres';

  @override
  String get videoEditorSocialStickerLinkTitleHint => 'Titel (optioneel)';

  @override
  String get videoEditorSocialStickerLinkNote =>
      'Het adres wordt aan je post toegevoegd.';

  @override
  String get videoEditorSocialStickerLinkInvalid => 'Dat is nog geen webadres.';

  @override
  String get videoEditorSocialStickerPlaylist => 'Playlist';

  @override
  String get videoEditorSocialStickerPlaylistSample => 'Al mijn recepten';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'Titel';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      'Kies een van je openbare lijsten. Kijkers tikken op de sticker om hem te openen.';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      'Nog geen openbare lijsten. Lijsten die je op je profiel openbaar maakt, verschijnen hier.';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      'Kijkers zien geen privélijsten. Maak er een openbaar op je profiel om hem hier te kiezen.';

  @override
  String get videoEditorSocialStickerChallenge => 'Challenge';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      'Kijkers tikken erop om de challenge te openen en mee te doen.';

  @override
  String get videoEditorInteractiveStickersTitle => 'Interactief';

  @override
  String get videoEditorSocialStickerCountdown => 'Aftellen';

  @override
  String get videoEditorSocialStickerCountdownSample => 'Zomer';

  @override
  String get videoEditorSocialStickerCountdownTitleHint =>
      'Waar tel je naartoe af?';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      'Kijkers zien hoeveel tijd er nog is en kunnen een herinnering zetten.';

  @override
  String get videoEditorSocialStickerCountdownOver =>
      'Dat moment is voorbij. Kies een nieuw.';

  @override
  String get videoEditorSocialStickerRsvp => 'Ik ben erbij';

  @override
  String get videoEditorSocialStickerRsvpSample => 'Skatesessie';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => 'Wat gaat er gebeuren?';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      'Kijkers kunnen laten weten dat ze erbij zijn en krijgen een herinnering als het begint.';

  @override
  String get videoEditorSocialStickerReply => 'Antwoord';

  @override
  String get videoEditorSocialStickerReplyNote =>
      'Kijkers tikken erop om te zien waarop je reageert.';

  @override
  String get videoEditorSocialStickerPoll => 'Poll';

  @override
  String get videoEditorSocialStickerQuiz => 'Quiz';

  @override
  String get videoEditorSocialStickerSlider => 'Slider';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => 'Welke?';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'Ja';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'Nee';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion => 'Vine startte in…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion =>
      'Hoeveel honger heb je?';

  @override
  String get videoEditorSocialStickerPollQuestionHint => 'Stel een vraag';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return 'Antwoord $number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return 'Antwoord $number verwijderen';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return 'Antwoord $number als juiste markeren';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => 'Antwoord toevoegen';

  @override
  String get videoEditorSocialStickerPollNote =>
      'Kijkers zien de uitslag zodra ze gestemd hebben. Stemmen zijn openbaar.';

  @override
  String get videoEditorSocialStickerQuizNote =>
      'Vink het juiste antwoord aan. Kijkers zien het zodra ze er een kiezen.';

  @override
  String get videoEditorSocialStickerSliderNote =>
      'Kijkers slepen de emoji om te antwoorden en zien waar die gemiddeld uitkomt.';

  @override
  String get videoEditorSocialStickerQuestion => 'Vraag';

  @override
  String get videoEditorSocialStickerAddYours => 'Jouw beurt';

  @override
  String get videoEditorSocialStickerReplies => 'Reacties';

  @override
  String get videoEditorSocialStickerQuestionSample => 'Vraag me alles';

  @override
  String get videoEditorSocialStickerAddYoursSample =>
      'Laat je bureausetup zien';

  @override
  String get videoEditorSocialStickerRepliesSample => 'Reageer met een video';

  @override
  String get videoEditorSocialStickerQuestionHint => 'Jouw vraag';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint =>
      'Wat moeten mensen laten zien?';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'Hashtag';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'Titel';

  @override
  String get videoEditorSocialStickerQuestionNote =>
      'Antwoorden komen bij jou binnen als privéberichten.';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      'Kijkers antwoorden met een eigen video. Elk antwoord krijgt deze hashtag en linkt terug naar jouw video.';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'Laat zien wie met een video op deze video heeft gereageerd. Kijkers tikken erop om de reacties te bekijken.';

  @override
  String get videoEditorSocialStickerAudienceTitle => 'Wie kan antwoorden';

  @override
  String get videoEditorSocialStickerAudienceEveryone => 'Iedereen';

  @override
  String get videoEditorSocialStickerAudienceFollowing => 'Vrienden';

  @override
  String get videoEditorSocialStickerAudienceCreator => 'Alleen ik';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'Alleen mensen die je volgt kunnen meedoen. Alle anderen zien de sticker zodra iemand heeft meegedaan.';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'De sticker toont alleen videoreacties van mensen die je volgt. Alle anderen zien hem zodra een van hen heeft gereageerd.';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      'Alleen jij kunt meedoen. Niemand anders ziet de sticker tot je hebt meegedaan.';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'De sticker toont alleen je eigen videoreacties. Niemand anders ziet hem tot je hebt gereageerd.';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      'Deze sticker blijft in dit kader zodat kijkers erop kunnen tikken';

  @override
  String get videoEditorSocialStickerSoundNote => 'Noot';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'Plaat';

  @override
  String get videoEditorSocialStickerSoundCassette => 'Cassette';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'Equalizer';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'Speler';

  @override
  String get videoEditorInfoStickerTime => 'Tijd';

  @override
  String get videoEditorInfoStickerDate => 'Datum';

  @override
  String get videoEditorInfoStickerLocation => 'Locatie';

  @override
  String get videoEditorInfoStickerWeather => 'Weer';

  @override
  String get videoEditorInfoStickerAltitude => 'Hoogte';

  @override
  String get videoEditorInfoStickerBattery => 'Batterij';

  @override
  String get videoEditorInfoStickerStyleLight => 'Licht';

  @override
  String get videoEditorInfoStickerStyleDark => 'Donker';

  @override
  String get videoEditorInfoStickerStyleBrand => 'Groen';

  @override
  String get videoEditorInfoStickerStyleOutline => 'Omlijning';

  @override
  String get videoEditorInfoStickerStyleDigital => 'Digitaal';

  @override
  String get videoEditorInfoStickerStyleAnalog => 'Analoog';

  @override
  String get videoEditorInfoStickerStyleGlass => 'Glas';

  @override
  String get videoEditorInfoStickerStyleHighlight => 'Geel';

  @override
  String get videoEditorInfoStickerStyleNeon => 'Neon';

  @override
  String get videoEditorInfoStickerStylePlain => 'Simpel';

  @override
  String get videoEditorInfoStickerChangePlace => 'Plek wijzigen';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'Plaatsen zoeken is niet beschikbaar op dit apparaat.';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return 'Opname · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return 'Nu · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return 'Vandaag · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => 'Dagteller';

  @override
  String get videoEditorInfoStickerSun => 'Zon';

  @override
  String get videoEditorInfoStickerMoon => 'Maan';

  @override
  String get videoEditorInfoStickerRecTimer => 'REC-timer';

  @override
  String get videoEditorInfoStickerStyleFilm => 'Film';

  @override
  String get videoEditorInfoStickerStyleCamcorder => 'Camcorder';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return 'Dag $day';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return 'Dag $day van $total';
  }

  @override
  String get videoEditorInfoStickerDayLabel => 'Dag';

  @override
  String get videoEditorInfoStickerDayTotalLabel => 'Aantal dagen (optioneel)';

  @override
  String get videoEditorInfoStickerSymbolPin => 'Speld';

  @override
  String get videoEditorInfoStickerSymbolFlag => 'Vlag';

  @override
  String get videoEditorInfoStickerSymbolGlobe => 'Wereldbol';

  @override
  String get videoEditorInfoStickerSymbolMap => 'Kaart';

  @override
  String get videoEditorInfoStickerMoonNew => 'Nieuwe maan';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => 'Wassende sikkel';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => 'Eerste kwartier';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => 'Wassende maan';

  @override
  String get videoEditorInfoStickerMoonFull => 'Volle maan';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => 'Afnemende maan';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => 'Laatste kwartier';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => 'Afnemende sikkel';

  @override
  String get videoEditorInfoStickerPlaceSearchHint => 'Zoek een stad of plek';

  @override
  String get videoEditorInfoStickerPlaceNoResults => 'Geen plekken gevonden';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      'Plekken zoeken lukte niet. Probeer het opnieuw.';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      'Alleen de naam van de plek komt in je video, nooit je exacte locatie.';

  @override
  String get videoEditorInfoStickerLoading => 'Laden…';

  @override
  String get videoEditorInfoStickerLoadFailed =>
      'Laden lukte niet. Probeer het opnieuw.';

  @override
  String get videoEditorInfoStickerMetAttribution => 'Gegevens van MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      'Voor oudere video\'s is er geen weer, dus dit is het weer van nu.';

  @override
  String get videoEditorInfoStickerWeatherSunny => 'Zonnig';

  @override
  String get videoEditorInfoStickerWeatherClearNight => 'Heldere nacht';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy => 'Half bewolkt';

  @override
  String get videoEditorInfoStickerWeatherCloudy => 'Bewolkt';

  @override
  String get videoEditorInfoStickerWeatherFog => 'Mist';

  @override
  String get videoEditorInfoStickerWeatherRain => 'Regen';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'Buien';

  @override
  String get videoEditorInfoStickerWeatherSnow => 'Sneeuw';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => 'Onweer';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote =>
      'De tijden staan in de tijdzone van je telefoon.';

  @override
  String get videoEditorInfoStickerTemperatureLabel => 'Temperatuur';

  @override
  String get videoEditorInfoStickerUnitLabel => 'Eenheid';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'Batterijniveau';

  @override
  String get videoEditorInfoStickerAdd => 'Sticker toevoegen';

  @override
  String get videoEditorSelectFontSemanticLabel => 'Lettertype selecteren';

  @override
  String get videoEditorFontUnknown => 'Onbekend';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      'De afspeelkop moet binnen de geselecteerde clip staan om te splitsen.';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => 'Begin bijsnijden';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => 'Einde bijsnijden';

  @override
  String get videoEditorTimelineTrimClipHint =>
      'Sleep de handgrepen om de clipduur aan te passen';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return 'Clip $index slepen';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return 'Clip $index van $total, $duration seconden';
  }

  @override
  String get videoEditorTimelineClipReorderHint =>
      'Lang indrukken om te slepen';

  @override
  String get videoEditorTimelineClipMoveLeft => 'Naar links verplaatsen';

  @override
  String get videoEditorTimelineClipMoveRight => 'Naar rechts verplaatsen';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'Clip $index van $total, geselecteerd';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'Clip $index van $total, niet geselecteerd';
  }

  @override
  String get videoEditorMultiSelectLabel => 'Selecteren';

  @override
  String get videoEditorMultiSelectSemanticLabel => 'Meerdere clips selecteren';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => 'Selectie voltooien';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips geselecteerd',
      one: '1 clip geselecteerd',
      zero: 'Geen clips geselecteerd',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel =>
      'Klaar met tekeningen selecteren';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel =>
      'Geselecteerde tekeningen verwijderen';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tekeningen geselecteerd',
      one: '1 tekening geselecteerd',
      zero: 'Geen tekeningen geselecteerd',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel =>
      'Klaar met stickers selecteren';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel =>
      'Geselecteerde stickers verwijderen';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stickers geselecteerd',
      one: '1 sticker geselecteerd',
      zero: 'Geen stickers geselecteerd',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      'Geselecteerde stickers samenvoegen tot één laag';

  @override
  String get videoEditorCopyStyleLabel => 'Stijl kopiëren';

  @override
  String get videoEditorPasteStyleLabel => 'Stijl plakken';

  @override
  String get videoEditorCopyClipStyleSemanticLabel =>
      'Stijl van deze clip kopiëren';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel =>
      'Stijl van deze laag kopiëren';

  @override
  String get videoEditorPasteClipStyleSemanticLabel =>
      'Gekopieerde stijl op deze clip plakken';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel =>
      'Gekopieerde stijl op deze laag plakken';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'Gekopieerde stijl op de geselecteerde clips plakken';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'Gekopieerde stijl op de geselecteerde lagen plakken';

  @override
  String get videoEditorStyleCopied => 'Stijl gekopieerd';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Kon het kleurmasker niet op $count clips plakken. De rest van de stijl staat erop.',
      one: 'Kon het kleurmasker niet op 1 clip plakken. De rest van de stijl staat erop.',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagen geselecteerd',
      one: '1 laag geselecteerd',
      zero: 'Geen lagen geselecteerd',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel =>
      'Geselecteerde lagen verwijderen';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel =>
      'Klaar met lagen selecteren';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel =>
      'Meerdere lagen selecteren';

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
  String get videoEditorMergeLabel => 'Samenvoegen';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel =>
      'Geselecteerde clips samenvoegen';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel =>
      'Geselecteerde clips verwijderen';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel =>
      'Geselecteerde frames verwijderen';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel =>
      'Geselecteerde frames omkeren';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel =>
      'Geselecteerde frames dupliceren';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return 'Je video moet minstens ${seconds}s duren – leg nog een paar frames vast.';
  }

  @override
  String get videoEditorMergeProgressLabel =>
      'Een moment, we voegen je clips samen';

  @override
  String get videoEditorMergeFailed =>
      'Kan clips niet samenvoegen. Probeer het opnieuw.';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      'Een moment, we maken van je foto\'s een clip';

  @override
  String get videoEditorLibraryImportFailed =>
      'Kon van die foto\'s geen clip maken. Je tijdlijn blijft ongewijzigd.';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      'Een moment, we maken van je clip foto\'s';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'Kon van die clip geen foto\'s maken. Je tijdlijn blijft ongewijzigd.';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      'Kon die foto\'s niet vinden. Je tijdlijn blijft ongewijzigd.';

  @override
  String get videoEditorTimelineLongPressToDragHint =>
      'Lang indrukken om te slepen';

  @override
  String get videoEditorVideoTimelineSemanticLabel => 'Videotijdlijn';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '${minutes}m ${seconds}s';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName, geselecteerd';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel => 'Kleurkiezer sluiten';

  @override
  String get videoEditorPickColorTitle => 'Kleur kiezen';

  @override
  String get videoEditorConfirmColorSemanticLabel => 'Kleur bevestigen';

  @override
  String get videoEditorEyedropperSemanticLabel =>
      'Kies een kleur uit de video';

  @override
  String get videoEditorEyedropperHint => 'Tik en sleep om een kleur te kiezen';

  @override
  String get videoEditorEyedropperCancelSemanticLabel =>
      'Stoppen met kleur kiezen';

  @override
  String get videoEditorHueSemanticLabel => 'Tint';

  @override
  String get videoEditorLevelSemanticLabel => 'Niveau';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'Penseelgrootte';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel =>
      'Animatie-instellingen';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'Animatie';

  @override
  String get videoEditorDrawFrameModeLabel => 'Frame voor frame tekenen';

  @override
  String get videoEditorDrawFrameModeDescription =>
      'Elke tekening is even te zien, daarna neemt de volgende het over, net als een flipboekje.';

  @override
  String get videoEditorDrawFrameLengthLabel => 'Framelengte';

  @override
  String get videoEditorDrawFrameLengthToEnd => 'Tot het einde';

  @override
  String get videoEditorDrawOnionSkinLabel => 'Vorige frames tonen';

  @override
  String get videoEditorDrawOnionSkinOff => 'Uit';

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
    return 'Frame $current van $total';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => 'Vorig frame';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => 'Volgend frame';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel =>
      'Berichtdetails sluiten';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel =>
      'Helpdialoog sluiten';

  @override
  String get videoMetadataGotItButton => 'Begrepen!';

  @override
  String get videoMetadataLimitReachedWarning =>
      'Limiet van 64KB bereikt. Verwijder wat inhoud om door te gaan.';

  @override
  String get videoMetadataExpirationLabel => 'Vervaldatum';

  @override
  String get videoMetadataSelectExpirationSemanticLabel =>
      'Vervaltijd selecteren';

  @override
  String get videoMetadataScheduleLabel => 'Plaatstijd';

  @override
  String get videoMetadataSelectScheduleSemanticLabel => 'Plaatstijd kiezen';

  @override
  String get videoMetadataScheduleNow => 'Nu';

  @override
  String videoMetadataScheduleTonight(String time) {
    return 'Vanavond om $time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return 'Morgen om $time';
  }

  @override
  String get videoMetadataSchedulePickDateTime => 'Datum en tijd kiezen';

  @override
  String get videoMetadataSchedulePickerTitle => 'Wanneer moet hij online?';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Houd minstens $minutes minuten aan.',
      one: 'Houd minstens $minutes minuut aan.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Dat is meer dan $days dagen vooruit. Kies iets eerder.',
      one: 'Dat is meer dan $days dag vooruit. Kies iets eerder.',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => 'Inplannen';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'Plant deze video in voor $time';
  }

  @override
  String get videoAudienceLabel => 'Publiek';

  @override
  String get videoAudienceEveryone => 'Iedereen';

  @override
  String get videoAudienceOnlyMe => 'Alleen ik';

  @override
  String get videoAudienceLocalHelp =>
      'Wordt alleen op dit apparaat opgeslagen in Concepten. Kies Iedereen om te plaatsen.';

  @override
  String get videoAudiencePrivateHelp =>
      'Uploadt de video, maar alleen jij kunt hem op Divine zien. Je kunt hem later openbaar maken.';

  @override
  String get privateVideoUploaded =>
      'Je video is geüpload en alleen jij kunt hem zien. Op je profiel heeft hij een slotje.';

  @override
  String get privateVideoHideTitle => 'Deze video privé maken?';

  @override
  String get privateVideoHideMessage =>
      'Hij verdwijnt op Divine uit feeds, zoekresultaten en je openbare profiel. Likes, reacties en loops blijven bewaard en komen terug als je hem weer openbaar maakt. Kopieën buiten Divine, of die mensen hebben opgeslagen, kunnen online blijven.';

  @override
  String get privateVideoHideConfirm => 'Privé maken';

  @override
  String get privateVideoHidden =>
      'Alleen jij ziet deze video nu nog op Divine. Op je profiel staat er een slotje bij.';

  @override
  String get privateVideoHiddenLinkWorks =>
      'De video is nu verborgen op Divine, maar het bestand gaat nog open via de directe link.';

  @override
  String get privateVideoFileOpenTitle => 'Het videobestand is nog open';

  @override
  String get privateVideoFileOpenMessage =>
      'Het bericht is verborgen, maar het bestand is nog af te spelen via de directe link.';

  @override
  String get privateVideoNotFullyHiddenTitle =>
      'Deze video is misschien niet helemaal verborgen';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'Anderen kunnen hem misschien nog zien, of het bestand openen via de directe link. Helpt opnieuw proberen niet? Wacht dan een paar minuten.';

  @override
  String get privateVideoChangeFailed =>
      'Wijzigen wie deze video kan zien is niet gelukt. Probeer het opnieuw.';

  @override
  String get privateVideoLimitReached =>
      'Je hebt de limiet voor privévideo\'s bereikt. Maak er eerst een openbaar.';

  @override
  String get privateVideoNotOnDivine =>
      'Divine heeft deze video niet, dus hij kan niet worden verborgen. Heb je hem net geplaatst? Probeer het over een paar minuten opnieuw.';

  @override
  String get privateVideoShowTitle => 'Deze video openbaar maken?';

  @override
  String get privateVideoShowMessage =>
      'Iedereen kan hem weer zien, met likes, reacties en loops. Het kan tot 10 minuten duren voor hij overal verschijnt.';

  @override
  String get privateVideoPostMessage =>
      'Hij wordt nu geplaatst, en iedereen kan hem zien.';

  @override
  String get privateVideoShowConfirm => 'Openbaar maken';

  @override
  String get privateVideoPublicAgain =>
      'Je video is weer openbaar. Het kan tot 10 minuten duren voor hij overal verschijnt.';

  @override
  String get privateVideoNotice => 'Alleen jij ziet deze video op Divine.';

  @override
  String get privateVideoNotFound => 'Dit is niet een van je privévideo\'s.';

  @override
  String get profilePrivateLabel => 'Privé';

  @override
  String get profilePrivateLoadFailed =>
      'Je privévideo\'s laden is niet gelukt';

  @override
  String get videoMetadataTitleLabel => 'Titel';

  @override
  String get videoMetadataDescriptionLabel => 'Beschrijving';

  @override
  String get videoMetadataTagsLabel => 'Tags';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return 'Tag $tag verwijderen';
  }

  @override
  String get videoMetadataContentWarningLabel => 'Inhoudswaarschuwing';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel =>
      'Inhoudswaarschuwingen selecteren';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'Selecteer alles wat van toepassing is op je inhoud';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'Blijft aan: je video heeft een knipperend effect';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'Blijft aan: je video knippert snel';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      'Je video wordt gecontroleerd op flitsen…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'Blijft aan: je video kon niet op flitsen worden gecontroleerd';

  @override
  String get videoMetadataFlashingNoticeTitle =>
      'We hebben een waarschuwing voor flitsende lichten toegevoegd';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'Je video knippert zo snel dat mensen die gevoelig zijn voor flitsend licht er last van kunnen krijgen.';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      'Laat anderen de audio van deze video opslaan en hergebruiken.';

  @override
  String get videoMetadataVideoReuseTitle =>
      'Laat anderen deze video gebruiken';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      'Ze kunnen hem aan hun clips toevoegen en posten, met vermelding van jou.';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'De licentie van dit geluid staat hergebruik niet toe.';

  @override
  String get publishAudioReuseDegradedWarning =>
      'Je video staat online, maar het geluid is niet gepubliceerd. Bewerk de video om het te delen.';

  @override
  String get videoMetadataCollaboratorsLabel => 'Samenwerkers';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel =>
      'Samenwerker toevoegen';

  @override
  String get videoMetadataMutualFollowersSearchText => 'Wederzijdse volgers';

  @override
  String get videoMetadataInspiredByLabel => 'Geinspireerd door';

  @override
  String get videoMetadataSetInspiredBySemanticLabel =>
      'Geinspireerd door instellen';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'Naar deze creator kan niet worden verwezen.';

  @override
  String get videoMetadataPostDetailsTitle => 'Berichtdetails';

  @override
  String get videoMetadataSavedToLibrarySnackbar => 'Opgeslagen in bibliotheek';

  @override
  String get videoMetadataFailedToSaveSnackbar => 'Opslaan mislukt';

  @override
  String get videoMetadataGoToLibraryButton => 'Naar bibliotheek';

  @override
  String get videoMetadataSaveForLaterSemanticLabel =>
      'Knop opslaan voor later';

  @override
  String get videoMetadataSavingVideoHint => 'Video opslaan...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return 'Video opslaan in concepten en $destination';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return 'Video opslaan in concepten. Nog geen gerenderde video, dus geen kopie in $destination.';
  }

  @override
  String get videoMetadataSaveForLaterButton => 'Opslaan voor later';

  @override
  String get videoMetadataPostSemanticLabel => 'Knop plaatsen';

  @override
  String get videoMetadataPublishVideoHint => 'Video publiceren naar feed';

  @override
  String get videoMetadataPostingVideoHint => 'Je video wordt klaargemaakt';

  @override
  String get videoMetadataShareReplyToFeedTitle => 'Ook delen in mijn feed';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'Uit laat deze video alleen in de reactiethread staan.';

  @override
  String get videoMetadataFormNotReadyHint =>
      'Vul het formulier in om in te schakelen';

  @override
  String get videoMetadataPostButton => 'Plaatsen';

  @override
  String get videoMetadataOpenPreviewSemanticLabel =>
      'Scherm met berichtvoorbeeld openen';

  @override
  String get videoMetadataShareTitle => 'Delen';

  @override
  String get videoMetadataVideoDetailsSubtitle => 'Videodetails';

  @override
  String get videoMetadataClassicDoneButton => 'Gereed';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => 'Voorbeeld afspelen';

  @override
  String get videoMetadataPausePreviewSemanticLabel => 'Voorbeeld pauzeren';

  @override
  String get videoMetadataClosePreviewSemanticLabel => 'Videovoorbeeld sluiten';

  @override
  String get videoMetadataRemoveSemanticLabel => 'Verwijderen';

  @override
  String get fullscreenFeedRemovedMessage => 'Video verwijderd';

  @override
  String get fullscreenFeedEmptyMessage => 'Hier is niets meer om af te spelen';

  @override
  String get settingsBadgesTitle => 'Badges';

  @override
  String get settingsBadgesSubtitle =>
      'Accepteer onderscheidingen en bekijk de status van uitgereikte badges.';

  @override
  String get badgesTitle => 'Badges';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'Community volgen';

  @override
  String get badgeSubscribedAction => 'Je volgt deze community';

  @override
  String get badgeAcceptedHoldersTitle => 'Mensen in deze community';

  @override
  String get badgeSubscriptionLoadError =>
      'Je badge-abonnementen konden niet worden geladen. Probeer het opnieuw.';

  @override
  String get badgesLoadError => 'Badges konden niet geladen worden';

  @override
  String get badgesUpdateError => 'Badge kon niet bijgewerkt worden';

  @override
  String get badgesAwardedEmptyTitle => 'Nog geen badges toegekend';

  @override
  String get badgesAwardedEmptySubtitle =>
      'Wanneer iemand je een Nostr-badge toekent, landt die hier.';

  @override
  String get badgesStatusAccepted => 'Geaccepteerd';

  @override
  String get badgesStatusNotAccepted => 'Niet geaccepteerd';

  @override
  String get badgesActionRemove => 'Verwijderen';

  @override
  String get badgesActionAccept => 'Accepteren';

  @override
  String get badgesActionReject => 'Weigeren';

  @override
  String get badgesIssuedEmptyTitle => 'Nog geen uitgereikte badges';

  @override
  String get badgesIssuedEmptySubtitle =>
      'Badges die je uitreikt tonen hier hun acceptatiestatus.';

  @override
  String get badgesIssuedNoRecipients =>
      'Geen ontvangers gevonden voor deze toekenning.';

  @override
  String get badgesRecipientAcceptedStatus => 'Geaccepteerd door ontvanger';

  @override
  String get badgesRecipientWaitingStatus => 'Wacht op ontvanger';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Verborgen ($count)',
      one: 'Verborgen (1)',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => 'Herstellen';

  @override
  String get badgesHiddenSnackbar => 'Badge verborgen';

  @override
  String get badgesHiddenSnackbarUndo => 'Ongedaan maken';

  @override
  String get badgesTabAwarded => 'Ontvangen';

  @override
  String get badgesTabCreated => 'Gemaakt';

  @override
  String get badgesTabIssued => 'Uitgereikt';

  @override
  String get badgesCreateAction => 'Nieuwe badge';

  @override
  String get badgesCreatedEmptyTitle => 'Nog geen badges gemaakt';

  @override
  String get badgesCreatedEmptySubtitle =>
      'Maak er een en geef hem aan iemand die het verdient.';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Uitgereikt aan $count personen',
      one: 'Uitgereikt aan 1 persoon',
      zero: 'Nog niet uitgereikt',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'Nieuwe badge';

  @override
  String get badgeEditorEditTitle => 'Badge bewerken';

  @override
  String get badgeEditorNameLabel => 'Naam';

  @override
  String get badgeEditorNameHint => 'Scènedief';

  @override
  String get badgeEditorIdentifierLabel => 'Identificatie';

  @override
  String get badgeEditorIdentifierHelp =>
      'Onderdeel van het adres van de badge, dus die ligt vast zodra de badge bestaat.';

  @override
  String get badgeEditorIdentifierTaken =>
      'Je hebt al een badge met deze identificatie. Bewerk die — hier publiceren zou hem vervangen.';

  @override
  String get badgeEditorIdentifierRequired =>
      'Elke badge heeft een identificatie nodig — typ er zelf een als de naam er geen invulde.';

  @override
  String get badgeEditorDescriptionLabel => 'Omschrijving';

  @override
  String get badgeEditorDescriptionHint =>
      'Voor wie de show steelt met één perfecte loop.';

  @override
  String get badgeEditorArtworkLabel => 'Artwork';

  @override
  String get badgeEditorArtworkAdd => 'Artwork toevoegen';

  @override
  String get badgeEditorArtworkReplace => 'Vervangen';

  @override
  String get badgeEditorArtworkError =>
      'Die afbeelding kon niet worden geüpload';

  @override
  String get badgeEditorArtworkRequired => 'Elke badge heeft artwork nodig.';

  @override
  String get badgeEditorArtworkRemove => 'Artwork verwijderen';

  @override
  String get badgeEditorArtworkSheetTitle => 'Badge-artwork';

  @override
  String get badgeDetailDeleteAction => 'Badge verwijderen';

  @override
  String get badgeDetailDeleteTitle => 'Deze badge verwijderen?';

  @override
  String get badgeDetailDeleteBody =>
      'Dit vraagt relays om de badge en alle uitreikingen ervan te laten vallen. Relays mogen weigeren, en wie hem heeft vastgezet houdt hem op zijn profiel tot hij hem zelf weghaalt.';

  @override
  String get badgeDetailDeleteConfirm => 'Verwijderen';

  @override
  String get badgeEditorSaveAction => 'Badge publiceren';

  @override
  String get badgeEditorSaveError => 'De badge kon niet worden gepubliceerd';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays gaven geen antwoord, dus publiceren kan een badge overschrijven die we niet kunnen zien. Er is niets gepubliceerd. Probeer het nog eens of verwijder die relays.',
      one:
          '$relays gaf geen antwoord, dus publiceren kan een badge overschrijven die we niet kunnen zien. Er is niets gepubliceerd. Probeer het nog eens of verwijder die relay.',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'De relay van Divine gaf geen antwoord, dus publiceren kan een badge overschrijven die we niet kunnen zien. Er is niets gepubliceerd. Probeer het zo nog eens.';

  @override
  String get badgeEditorRelaysUnreachable =>
      'Geen van je relays was bereikbaar, dus er is niets gepubliceerd. Controleer je verbinding en probeer het nog eens.';

  @override
  String get badgeEditorDefinitionMissing =>
      'Deze badge staat niet meer op je relays, dus er valt niets bij te werken. Misschien is hij in een andere app verwijderd.';

  @override
  String get relaysManageAction => 'Relays beheren';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays gaven geen antwoord, dus er is niets gewijzigd. Probeer het nog eens of verwijder die relays.',
      one:
          '$relays gaf geen antwoord, dus er is niets gewijzigd. Probeer het nog eens of verwijder die relay.',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'De relay van Divine gaf geen antwoord, dus er is niets gewijzigd. Probeer het zo nog eens.';

  @override
  String get relaysUnreachableNothingChanged =>
      'Geen van je relays was bereikbaar, dus er is niets gewijzigd. Controleer je verbinding en probeer het nog eens.';

  @override
  String get badgeEditorLoadError => 'Deze badge kon niet worden geladen';

  @override
  String get badgeDetailTitle => 'Badge';

  @override
  String get badgeDetailMadeBy => 'Gemaakt door';

  @override
  String get badgeDetailWatchSeriesAction => 'Bekijk de hoogtepuntenserie';

  @override
  String get badgeDetailRecipientsTitle => 'Uitgereikt aan';

  @override
  String get badgeDetailNoRecipients => 'Niemand heeft deze nog.';

  @override
  String get badgeDetailAwardAction => 'Deze badge uitreiken';

  @override
  String get badgeDetailEditAction => 'Badge bewerken';

  @override
  String get badgeDetailShareAction => 'Delen';

  @override
  String badgeDetailShareMessage(String link) {
    return 'Kijk naar deze badge op Divine: $link';
  }

  @override
  String get badgeDetailRevokeAction => 'Badge terugnemen';

  @override
  String get badgeDetailRevokeTitle => 'Deze badge terugnemen?';

  @override
  String get badgeDetailRevokeBody =>
      'Dit vraagt relays om de uitreiking aan deze persoon te laten vallen. Relays mogen weigeren, en als de badge al is vastgezet, blijft hij op het profiel staan tot die hem zelf weghaalt. Hoe dan ook krijgt diegene geen bericht.';

  @override
  String get badgeDetailRevokeSelfBody =>
      'Dit vraagt relays om de uitreiking aan jezelf te laten vallen en haalt de badge van je profiel. Weigeren de relays de verwijdering, dan verandert er niets.';

  @override
  String get badgeDetailRevokeConfirm => 'Terugnemen';

  @override
  String get badgeDetailRevokeSuccess => 'Badge teruggenomen';

  @override
  String get badgeDetailBlockClaimantsAction =>
      'Iedereen met deze badge blokkeren';

  @override
  String get badgeDetailBlockClaimantsTitle =>
      'Iedereen met deze badge blokkeren';

  @override
  String get badgeDetailBlockClaimantsLoadError =>
      'Kan niet laden wie deze badge heeft';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle =>
      'Niemand heeft deze badge op dit moment';

  @override
  String get badgeDetailBlockClaimantsEmptyBody =>
      'We vonden nu niemand om te blokkeren.';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count accounts blokkeren?',
      one: '1 account blokkeren?',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Dit blokkeert de $count accounts die deze badge nu hebben. Hun posts verschijnen niet meer in jouw feeds en ze krijgen hiervan geen melding.',
      one: 'Dit blokkeert het account dat deze badge nu heeft. Hun posts verschijnen niet meer in jouw feeds en ze krijgen hiervan geen melding.',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count accounts blokkeren',
      one: '1 account blokkeren',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => 'Nieuwe houders blokkeren';

  @override
  String get badgeAutoBlockHelp =>
      'Dit apparaat controleert bij terugkomst wie de badge heeft geaccepteerd. Blokkades worden gesynchroniseerd tussen apparaten. Als je dit uitschakelt bij Veiligheid, blijven bestaande blokkades staan.';

  @override
  String get badgeAutoBlockEnabled =>
      'Automatisch blokkeren staat aan voor deze badge.';

  @override
  String get badgeDetailBlockClaimantsSuccess =>
      'Accounts met de badge geblokkeerd';

  @override
  String get badgeDetailBlockClaimantsFailure =>
      'Kan de accounts met deze badge niet blokkeren';

  @override
  String get badgeDetailLoadError => 'Deze badge kon niet worden geladen';

  @override
  String get badgeDetailMissing => 'We vinden deze badge op geen enkele relay.';

  @override
  String get badgeDetailActionError => 'Dat is niet gelukt';

  @override
  String get badgeAwardTitle => 'Badge uitreiken';

  @override
  String get badgeAwardPickAction => 'Mensen kiezen';

  @override
  String get badgeAwardManualLabel => 'Of plak sleutels';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => 'Kies minstens één persoon.';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Uitreiken aan $count personen',
      one: 'Uitreiken aan 1 persoon',
      zero: 'Badge uitreiken',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => 'Uitreiken';

  @override
  String get badgeAwardToProfileAwarded => 'Uitgereikt';

  @override
  String get badgeAwardToProfileSuccess => 'Badge uitgereikt';

  @override
  String get profileBadgeAwardedBy => 'Uitgereikt door';

  @override
  String get profileBadgeRecipients => 'Ontvangers';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '+$count meer';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return 'Badge $name';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => 'Badge';

  @override
  String get profileBadgeFooterBody =>
      'Badges zijn kleine onderscheidingen die iedereen op Nostr kan maken. Geef er een aan een vriend, een creator of iemand die je dag goedmaakte.';

  @override
  String get profileBadgeFooterLink => 'Maak je eigen badge';

  @override
  String get minorAccountReviewWelcomePageTitle => 'Gezinsgids';

  @override
  String get minorAccountReviewWelcomeTitle => 'Nog geen 16? Geen probleem.';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle =>
      'We hebben nog één stap nodig';

  @override
  String get minorAccountReviewModerationBody =>
      'We zijn gevraagd dit account beter te bekijken, omdat het van iemand onder de 16 kan zijn. Deze route houdt de volgende stappen privé en wijst je het pad dat bij jouw leeftijd past.';

  @override
  String get minorAccountReviewRulesTitle =>
      'De regels zijn niet overal hetzelfde';

  @override
  String get minorAccountReviewRulesBody =>
      'Landen en regio\'s gaan verschillend om met tieners op sociale media. Daarom vragen we gezinnen om even rustig aan te doen, de feiten te checken en samen de volgende stap te kiezen.';

  @override
  String get minorAccountReviewApproachTitle => 'Hoe Divine erover denkt';

  @override
  String get minorAccountReviewApproachBody =>
      'Wij denken dat gezonde techgewoontes ontstaan door te pauzeren, na te denken en je aandacht naar betere dingen te verleggen – niet door kinderen te bespioneren of ouders tot toezichthouders te maken. Onderzoek wijst dezelfde kant op.';

  @override
  String get minorAccountReviewLearnMoreTitle => 'Meer voor gezinnen';

  @override
  String get minorAccountReviewKidsPolicyCta =>
      'Lees het kinderbeleid van Divine';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      'Bekijk de gezinsgids van Divine voor praktische tips, gesprekshulpmiddelen en materiaal waarmee tieners sociale media veiliger gebruiken.';

  @override
  String get minorAccountReviewFamilyResourcesCta =>
      'Bekijk gezinsgidsen en tips';

  @override
  String get minorAccountReviewFooter =>
      'Ben je 16 of ouder en hier per ongeluk beland? Neem contact op met Divine-support, dan kijkt een echt mens ernaar.';

  @override
  String get minorAccountReviewTitle => 'Accountbeoordeling';

  @override
  String get minorAccountReviewCheckingStatusTitle =>
      'Accountstatus controleren...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'Even wachten terwijl we de huidige beoordelingsstatus van dit account bevestigen.';

  @override
  String get minorAccountReviewDefaultTitle => 'Accountbeoordeling nodig';

  @override
  String get minorAccountReviewDefaultBody =>
      'We moeten dit account beoordelen voordat het Divine normaal kan gebruiken.';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'Zaaknummer: $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'Zaaknummer';

  @override
  String get minorAccountReviewRestrictionsTitle => 'Wat nu beperkt is';

  @override
  String get minorAccountReviewRestrictionPosting =>
      'Posten en publiceren staat op pauze';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'Reacties, likes, reposts en volgen staan op pauze';

  @override
  String get minorAccountReviewRestrictionMessaging =>
      'Gewone berichten starten of beantwoorden staat op pauze';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'Support en je moderatiebericht blijven beschikbaar';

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
      'Moderatiebericht openen';

  @override
  String get minorAccountReviewOpenReviewPage => 'Beoordelingspagina openen';

  @override
  String get minorAccountReviewCheckAgain => 'Opnieuw controleren';

  @override
  String get minorAccountReviewLogOut => 'Uitloggen';

  @override
  String get minorAccountReviewNextStepTitle => 'Volgende stap';

  @override
  String get minorAccountReviewNextStepBody =>
      'Open het supportcentrum of je moderatiebericht als je hulp nodig hebt bij deze beoordeling.';

  @override
  String get minorAccountReviewInProgressTitle => 'Beoordeling loopt';

  @override
  String get minorAccountReviewInProgressBody =>
      'Voorlopig hebben we wat we nodig hebben. Ons team bekijkt deze zaak voordat het account weer normaal toegang krijgt.';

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
  String get minorAccountReviewUnder13Title => 'Accounts onder de 13';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'Als dit account van iemand onder de 13 is, moet een ouder of voogd mailen naar $supportEmail met vermelding van het zaaknummer.';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle =>
      'We kunnen je nog geen account geven';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine is niet gemaakt voor kinderen onder de 13, en de regels voor sociale media wereldwijd binden ons de handen.\n\nVeel dingen op internet duwen je richting liegen om te krijgen wat je wilt, en daar hebben we een hekel aan. Dat is de verkeerde les voor het leven, en die gaan we je hier niet leren.';

  @override
  String get minorAccountReviewUnder13FamilyTitle =>
      'Wat je gezin in plaats daarvan kan doen';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      'Een ouder of voogd kan het account beheren en posten, en jij mag natuurlijk gewoon in de video\'s staan. We willen dat gezinnen van Divine genieten op de manier die bij hen past.';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => 'Als je 13 wordt';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'Afhankelijk van de regels waar je woont kun je dan misschien terugkomen en een eigen account aanvragen. Ben je dan tussen de 13 en 15, dan heb je toestemming van een ouder of voogd nodig.';

  @override
  String get minorAccountReviewUnder13HonestyTitle =>
      'Waarom we je niet vertellen om gewoon terug te klikken';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'Een groot deel van internet is zo opgezet dat mensen worden beloond voor het zeggen van wat hen door de poort krijgt. Wij vinden dat niet oké. Ja, je zou terug kunnen gaan en zeggen dat je ouder bent dan je bent, maar dat zou niet eerlijk zijn, en we gaan je niet aanleren om te liegen om je zin te krijgen.';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      'We proberen jongeren te helpen Divine te gebruiken op manieren die gezond en positief zijn voor henzelf en de mensen om hen heen. We moeten ons ook houden aan wetten die per plek verschillen. Dus als je jonger dan 13 bent, is het antwoord dat je vandaag nog geen eigen account kunt hebben.';

  @override
  String get minorAccountReviewParentSupportInstructions =>
      'Supportinstructies voor ouders';

  @override
  String get minorAccountReviewErrorTitle =>
      'We konden de beoordelingsstatus van je account niet laden.';

  @override
  String get minorAccountReviewErrorBody => 'Probeer het zo nog eens.';

  @override
  String get minorAccountReviewTryAgain => 'Probeer opnieuw';

  @override
  String get minorAccountReviewBackToReview =>
      'Terug naar de accountbeoordeling';

  @override
  String get minorAccountReviewUnder13SupportTitle => 'Support voor ouders';

  @override
  String get minorAccountReviewUnder13Heading =>
      'Een ouder of voogd moet contact opnemen met Divine';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      'Bij accounts die waarschijnlijk van iemand onder de 13 zijn, is de volgende stap contact per e-mail door een ouder of voogd.';

  @override
  String get minorAccountReviewSupportEmailLabel => 'E-mailadres van support';

  @override
  String get minorAccountReviewCopySupportEmail =>
      'E-mailadres van support kopiëren';

  @override
  String get minorAccountReviewSupportEmailCopied =>
      'E-mailadres van support gekopieerd';

  @override
  String get minorAccountReviewCopyCaseId => 'Zaaknummer kopiëren';

  @override
  String get minorAccountReviewCaseIdCopied => 'Zaaknummer gekopieerd';

  @override
  String get minorAccountReviewUnavailable => 'Niet beschikbaar';

  @override
  String get minorAccountReviewUnder13Instructions =>
      'Vraag de ouder of voogd om het zaaknummer te vermelden en uit te leggen dat het over deze accountbeoordeling gaat.';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return 'Accountbeoordeling onder de 13 voor zaak $caseId';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'Hallo Divine-support,\n\nik ben de ouder of voogd van een kind onder de 13 en neem contact op over accountbeoordelingszaak $caseId.\n\nBedankt.';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle =>
      'Simulatie accountbeoordeling minderjarige';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => 'Huidige status';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return 'Beperkt ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'Actief';

  @override
  String get devOptionsMinorReviewStateLoading => 'Laden...';

  @override
  String get devOptionsMinorReviewStateError =>
      'Fout bij het laden van de status';

  @override
  String get devOptionsMinorReviewClearTitle =>
      'Simulatie-overschrijving wissen';

  @override
  String get devOptionsMinorReviewClearSubtitle =>
      'Weer de backend of de standaard actieve status gebruiken';

  @override
  String get devOptionsMinorReviewTeenTitle =>
      'Beoordelingszaak 13-15 simuleren';

  @override
  String get devOptionsMinorReviewTeenSubtitle =>
      'Beperkt account met route voor oudercontact';

  @override
  String get devOptionsMinorReviewUnder13Title =>
      'Supportzaak onder de 13 simuleren';

  @override
  String get devOptionsMinorReviewUnder13Subtitle =>
      'Beperkt account met instructies alleen via e-mail van de ouder';

  @override
  String get devOptionsMinorReviewClearedToast =>
      'Simulatie accountbeoordeling minderjarige gewist';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      'Gesimuleerde supportzaak onder de 13 ingeschakeld';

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
      'Simulatie beschermde minderjarige';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => 'Huidige status';

  @override
  String get devOptionsProtectedMinorStateProtected =>
      'Beschermde minderjarige (13-15)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => 'Niet beschermd';

  @override
  String get devOptionsProtectedMinorStateLoading => 'Laden…';

  @override
  String get devOptionsProtectedMinorStateError =>
      'Fout bij het lezen van de status';

  @override
  String get devOptionsProtectedMinorOverrideNone =>
      'Geen overschrijving (echte accountstatus)';

  @override
  String get devOptionsProtectedMinorOverrideProtected =>
      'Overschrijving: beschermd afgedwongen';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected =>
      'Overschrijving: niet beschermd afgedwongen';

  @override
  String get devOptionsProtectedMinorSimulateTitle =>
      'Beschermde minderjarige simuleren (13-15)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      'Dwing de status beschermde minderjarige af om de beveiligingen #175/#176 te testen';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle =>
      'Meerderjarige simuleren';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      'Dwing niet beschermd af (een expliciet nee, anders dan geen overschrijving)';

  @override
  String get devOptionsProtectedMinorClearTitle => 'Overschrijving wissen';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'Terug naar de echte accountstatus vanuit Keycast';

  @override
  String get devOptionsProtectedMinorEnabledToast =>
      'Status beschermde minderjarige afgedwongen';

  @override
  String get devOptionsProtectedMinorNonMinorToast =>
      'Status beschermde minderjarige uitgezet';

  @override
  String get devOptionsProtectedMinorClearedToast =>
      'Overschrijving beschermde minderjarige gewist';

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
  String get commentsRecordVideoButtonLabel => 'Videoreactie opnemen';

  @override
  String get commentsOpenVideoLabel => 'Videoreactie openen';

  @override
  String get commentsMuteVideoReplyLabel => 'Videoreactie dempen';

  @override
  String get commentsUnmuteVideoReplyLabel =>
      'Dempen van videoreactie opheffen';

  @override
  String get commentsOpenReplyParentLabel => 'Video openen waarop dit reageert';

  @override
  String get commentsReplyParentSectionTitle => 'Als reactie op';

  @override
  String commentsReplyParentLabel(String target) {
    return 'Reactie op $target';
  }

  @override
  String get commentsReplyParentFallbackLabel => 'Reactie op video';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return 'Geverifieerd $platform-account: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => 'Geverifieerde accounts';

  @override
  String get profileEditGetVerifiedCta => 'Laat je verifiëren';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'Koppel je social-media-accounts zodat mensen weten dat jij het bent.';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'Website bezoeken: $url';
  }

  @override
  String get profileCouldNotOpenWebsite => 'Website kon niet worden geopend';

  @override
  String get videoMetadataEditCoverTitle => 'Omslag bewerken';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel =>
      'Wijzigingen aan omslag negeren';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      'Geselecteerd frame als video-omslag gebruiken';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'Door video scrollen om omslagframe te selecteren';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return 'Aflevering $number van $count';
  }

  @override
  String get videoEditorSeriesAddCut => 'Hier knippen';

  @override
  String get videoEditorSeriesRemoveCut => 'Knip verwijderen';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return 'Knip tussen aflevering $first en aflevering $second';
  }

  @override
  String get videoRecorderSixtySecondsMode => '60s-serie';

  @override
  String get videoRecorderSixtySecondsTitle => 'Een minuut, in afleveringen';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'Divine-video’s duren maximaal 6,3 seconden, dus je minuut wordt geknipt in afleveringen die op volgorde als serie verschijnen. Liever anders knippen? Verschuif of voeg knippen toe in de editor.';

  @override
  String get videoMetadataTagsPickerSearchHint => 'Tags zoeken of toevoegen';

  @override
  String get videoMetadataTagsPickerEmptyHint =>
      'Voeg tags toe zodat anderen je video ontdekken';

  @override
  String get videoMetadataTagsPickerNoResults => 'Geen overeenkomende tags';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Hashtags mogen maximaal $max tekens lang zijn.',
      one: 'Hashtags mogen maximaal $max teken lang zijn.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Je kunt maximaal $max hashtags toevoegen.',
      one: 'Je kunt maximaal $max hashtag toevoegen.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Je kunt maximaal $max hashtags toevoegen.',
      one: 'Je kunt maximaal $max hashtag toevoegen.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Verwijder er $count om ruimte te maken.',
      one: 'Verwijder er een om ruimte te maken.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$count van $max tekens',
      one: '$count van $max teken',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return '«#$tag» toevoegen';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag, van een sticker in je video';
  }

  @override
  String get authUnder16Prefix => 'Nog geen 16? Dat geeft niet. ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'Dit is waarom';

  @override
  String get generalSettingsHoldToRecord => 'Ingedrukt houden om op te nemen';

  @override
  String get generalSettingsHoldToRecordSubtitle =>
      'Opname start wanneer je ingedrukt houdt en stopt wanneer je loslaat';

  @override
  String get settingsBackUpRecordings => 'Opnames back-uppen naar je galerij';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      'Zet een kopie van elke nieuwe opname in je galerij. Andere apps en fotoback-ups in de cloud kunnen die daar zien.';

  @override
  String get settingsMirrorFrontCamera => 'Frontcamera spiegelen';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      'Slaat clips van de frontcamera op zoals de preview ze laat zien. Tekst in beeld staat dan in spiegelschrift.';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos gepubliceerd op je profiel',
      one: 'Video gepubliceerd op je profiel',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'Bericht versturen';

  @override
  String get emojiPickerSearchHint => 'Zoeken';

  @override
  String get emojiCategoryRecent => 'Recent';

  @override
  String get emojiCategorySmileys => 'Smileys en mensen';

  @override
  String get emojiCategoryAnimals => 'Dieren en natuur';

  @override
  String get emojiCategoryFood => 'Eten en drinken';

  @override
  String get emojiCategoryActivities => 'Activiteiten';

  @override
  String get emojiCategoryTravel => 'Reizen en plaatsen';

  @override
  String get emojiCategoryObjects => 'Objecten';

  @override
  String get emojiCategorySymbols => 'Symbolen';

  @override
  String get emojiCategoryFlags => 'Vlaggen';

  @override
  String get videoEditorMarkerLabel => 'Markering';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel =>
      'Tijdlijnmarkering toevoegen';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel =>
      'Tijdlijnmarkering verwijderen';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      'Markering bij de afspeelkop verwijderen';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => 'Markering verwijderen?';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'Dit verwijdert de markering uit de tijdlijn. Je bewerking blijft intact.';

  @override
  String get videoEditorVolumeLongPressHint =>
      'Alle tracks dempen of hervatten';

  @override
  String get videoEditorSplitFailed => 'Splitsen mislukt. Probeer het opnieuw.';

  @override
  String get videoEditEditSubtitles => 'Ondertitels bewerken';

  @override
  String get subtitleEditorTitle => 'Ondertitels bewerken';

  @override
  String get subtitleEditorSave => 'Opslaan';

  @override
  String get subtitleEditorProcessing =>
      'Ondertitels worden nog gegenereerd. Kom zo terug.';

  @override
  String get subtitleEditorNoSpeech =>
      'Er is geen spraak gevonden in deze video, dus er valt niets te ondertitelen.';

  @override
  String get subtitleEditorWriteOwn => 'Schrijf ze zelf';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'Deze video heeft al ondertitels. Als je nieuwe schrijft, worden de oude bij het opslaan vervangen.';

  @override
  String get subtitleEditorAddCue => 'Regel toevoegen';

  @override
  String get subtitleEditorRemoveCue => 'Deze regel verwijderen';

  @override
  String get subtitleEditorPreviewUnavailable =>
      'De video kan nu niet worden afgespeeld, maar je kunt de ondertitels nog steeds aanpassen.';

  @override
  String get subtitleEditorPlayPreview => 'Video afspelen';

  @override
  String get subtitleEditorPausePreview => 'Video pauzeren';

  @override
  String get subtitleEditorInvalidHint =>
      'Elke regel heeft tekst nodig en een einde na de start.';

  @override
  String get subtitleEditorLoadError =>
      'Ondertitels laden mislukt. Probeer het opnieuw.';

  @override
  String get subtitleEditorSaveSuccess => 'Ondertitels bijgewerkt';

  @override
  String get subtitleEditorSaveError =>
      'Ondertitels opslaan mislukt. Probeer het opnieuw.';

  @override
  String get subtitleEditorRetry => 'Opnieuw proberen';

  @override
  String get subtitleEditorCueHint => 'Ondertiteltekst';

  @override
  String get imageCropEditorRotateLabel => 'Draaien';

  @override
  String get imageCropEditorFlipLabel => 'Spiegelen';

  @override
  String get imageCropEditorResetLabel => 'Resetten';

  @override
  String get imageCropEditorCloseSemanticLabel => 'Bijsnijden annuleren';

  @override
  String get imageCropEditorDoneSemanticLabel => 'Bijsnijden toepassen';

  @override
  String get imageCropEditorProcessing => 'Bijsnijden toepassen…';

  @override
  String get backgroundUploadNotificationTitle => 'Video uploaden';

  @override
  String get monetizationSettingsTitle => 'Steun voor creators';

  @override
  String get monetizationSettingsSubtitle =>
      'Voeg links voor fooien en abonnementen toe';

  @override
  String get monetizationSettingsIntroTitle => 'Alleen externe links';

  @override
  String get monetizationSettingsIntroBody =>
      'Voeg bestemmingen toe die je zelf beheert. Divine verwerkt de betaling nooit en ontgrendelt via deze links geen content in de app.';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actieve links op je profiel',
      one: '1 actieve link op je profiel',
    );
    return '$_temp0';
  }

  @override
  String get monetizationSettingsTipSection => 'Fooi sturen';

  @override
  String get monetizationSettingsSubscriptionSection => 'Abonneren / steunen';

  @override
  String get monetizationSettingsSave => 'Steunlinks opslaan';

  @override
  String get monetizationSettingsSaving => 'Opslaan...';

  @override
  String get monetizationSettingsSaved => 'Steunlinks bijgewerkt';

  @override
  String get monetizationSettingsSaveFailed =>
      'Steunlinks konden niet worden opgeslagen. Controleer je verbinding en probeer het opnieuw.';

  @override
  String get monetizationSettingsErrorEmpty => 'Voeg een handle of URL toe.';

  @override
  String get monetizationSettingsErrorInvalid =>
      'Die link ziet er niet goed uit.';

  @override
  String get monetizationSettingsErrorWrongProvider =>
      'Gebruik een link van deze dienst.';

  @override
  String get monetizationSettingsHintCashApp => '\$cashtag of cash.app-link';

  @override
  String get monetizationSettingsHintPayPal => 'PayPal.me-handle of link';

  @override
  String get monetizationSettingsHintVenmo => 'Venmo-handle of link';

  @override
  String get monetizationSettingsHintPatreon => 'Patreon-handle of link';

  @override
  String get monetizationSettingsHintSubstack => 'Substack-domein of link';

  @override
  String get monetizationSettingsHintMedium => 'Medium-handle of link';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'Open Collective-slug of link';

  @override
  String get profileSupportSheetTitle => 'Steun deze creator';

  @override
  String get profileSupportSheetBody =>
      'Deze links openen buiten Divine. Niets hiervan ontgrendelt content in de app.';

  @override
  String get profileSupportTipSection => 'Fooi sturen';

  @override
  String get profileSupportSubscriptionSection => 'Abonneren / steunen';

  @override
  String get profileSupportButtonLabel => 'Steunen';

  @override
  String get monetizationTipsSettingsTitle => 'Fooien';

  @override
  String get monetizationTipsSettingsSubtitle => 'Voeg optionele fooilinks toe';

  @override
  String get monetizationTipsSettingsIntroTitle => 'Alleen optionele fooien';

  @override
  String get monetizationTipsSettingsIntroBody =>
      'Fooien zijn optionele cadeautjes tussen mensen. Ze ontgrendelen geen content, abonnementen, functies, ranking, zichtbaarheid of toegang in Divine.';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actieve fooilinks op je profiel',
      one: '1 actieve fooilink op je profiel',
    );
    return '$_temp0';
  }

  @override
  String get monetizationTipsSettingsSave => 'Fooilinks opslaan';

  @override
  String get monetizationTipsSettingsSaved => 'Fooilinks bijgewerkt';

  @override
  String get profileTipButtonLabel => 'Fooi';

  @override
  String get profileTipSheetTitle => 'Geef deze creator een fooi';

  @override
  String get profileTipSheetBody =>
      'Fooilinks openen buiten Divine. Ze zijn optioneel en ontgrendelen geen content, abonnementen, functies of toegang in Divine.';

  @override
  String get settingsStorageTitle => 'Opslag';

  @override
  String get settingsStorageUsedByDivine => 'Gebruikt door Divine';

  @override
  String get settingsStorageCacheLegend => 'Cache';

  @override
  String get settingsStorageOtherLegend => 'Andere apps en systeem';

  @override
  String get settingsStorageFreeLegend => 'Vrije ruimte';

  @override
  String get settingsStorageFreeUpSpace => 'Ruimte vrijmaken';

  @override
  String settingsStorageFreeUpButton(String size) {
    return '$size vrijmaken';
  }

  @override
  String get settingsStorageFreeUpHint =>
      'Je clips en concepten blijven bewaard.';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return '$size vrijmaken?';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'Hiermee worden gecachete video\'s, miniaturen en bestanden verwijderd die geen clip of concept meer gebruikt. Je clips en concepten blijven bewaard.';

  @override
  String get settingsStorageFreeUpConfirmAction => 'Vrijmaken';

  @override
  String settingsStorageFreedUp(String size) {
    return '$size vrijgemaakt';
  }

  @override
  String get settingsStorageVideoCacheTitle => 'Videocache';

  @override
  String get settingsStorageVideoCacheDescription =>
      'Video\'s die je bekijkt worden een tijdje bewaard, zodat ze de volgende keer meteen starten.';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return 'Automatisch, tot $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return 'Tot $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => 'Problemen oplossen';

  @override
  String get settingsStorageFixProblemsSubtitle =>
      'Controleer je clips of reset app-gegevens';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips kunnen niet worden afgespeeld',
      one: '$count clip kan niet worden afgespeeld',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle =>
      'Het videobestand ontbreekt. Tik om te verwijderen.';

  @override
  String settingsStorageTrashTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count verwijderde clips',
      one: '$count verwijderde clip',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'Nog $size in gebruik. Tik om de prullenbak te legen.';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'Hieronder vallen ook clips van je andere accounts op dit apparaat.';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opnames staan niet in je bibliotheek',
      one: '$count opname staat niet in je bibliotheek',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '$size in gebruik. Tik om te verwijderen.';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opnames verwijderen?',
      one: '$count opname verwijderen?',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Geen clip of concept gebruikt deze opnames, maar het zijn nog steeds je video\'s. Verwijderen maakt $size vrij. Dit kan niet ongedaan worden gemaakt.',
      one:
          'Geen clip of concept gebruikt deze opname, maar het is nog steeds je video. Verwijderen maakt $size vrij. Dit kan niet ongedaan worden gemaakt.',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => 'Opnames verwijderd';

  @override
  String get settingsStorageChecking => 'Controleren…';

  @override
  String get settingsStorageMeasuring => 'Berekenen…';

  @override
  String get settingsStorageContentSectionTitle => 'Je clips en concepten';

  @override
  String get settingsStorageLibraryDescription =>
      'Controleer op kapotte clips waarvan het videobestand ontbreekt.';

  @override
  String get settingsStorageScanButton => 'Bibliotheek controleren';

  @override
  String get settingsStorageLibraryHealthy => 'Geen kapotte clips gevonden';

  @override
  String get settingsStorageBrokenClipsRemoved => 'Kapotte clips verwijderd';

  @override
  String get settingsStorageError => 'Er ging iets mis';

  @override
  String get settingsStorageMaxVideoCacheLabel => 'Maximale videocache';

  @override
  String get settingsStorageAutoCacheTitle => 'Grootte automatisch aanpassen';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'Krimpt als je telefoon voller raakt om opslagruimte vrij te helpen houden.';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return 'Tot $size voor video\'s';
  }

  @override
  String get settingsStorageAutoCacheLowSpace =>
      'Kleiner dan normaal omdat je telefoon bijna vol is';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ $count video\'s';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle =>
      'Kapotte clips verwijderen?';

  @override
  String get settingsStorageRepairDescription =>
      'Als de app blijft crashen of raar doet, helpt het meestal om de lokale gegevens te resetten. Je clips en concepten blijven staan.';

  @override
  String get settingsStorageRepairButton => 'App-gegevens resetten';

  @override
  String get settingsStorageRepairConfirmTitle => 'App-gegevens resetten?';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'Dit wist gecachte feedgegevens en tijdelijke bestanden. Je clips, concepten, instellingen en aanmelding blijven, maar je moet de app daarna opnieuw starten.';

  @override
  String settingsStorageRepairFootprint(String size) {
    return '$size wordt verwijderd';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'Resetten';

  @override
  String get settingsStorageRepairInProgress => 'Bezig met resetten…';

  @override
  String get settingsStorageRepairSuccess =>
      'Klaar — start de app opnieuw om af te ronden.';

  @override
  String get settingsStorageRepairFailure =>
      'Kon niet alles resetten. Probeer het opnieuw na een herstart.';

  @override
  String get nostrSettingsSignatureVerification => 'Handtekeningverificatie';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'Kies wanneer Divine handtekeningen van relay-events controleert. Event-ID\'s worden altijd eerst gevalideerd.';

  @override
  String get nostrSettingsSignatureVerificationAll => 'Alle relays';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      'Veiligst. Verifieer elke handtekening van een relay-event.';

  @override
  String get nostrSettingsSignatureVerificationUntrusted =>
      'Niet-vertrouwde relays';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      'Sla controles over voor relays die al in je geconfigureerde pool staan.';

  @override
  String get nostrSettingsSignatureVerificationNonDivine =>
      'Niet-Divine-relays';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'Vertrouw Divine-relays, verifieer de rest.';

  @override
  String get settingsCrosspostingTitle => 'Crossposten';

  @override
  String get settingsCrosspostingSubtitle =>
      'Deel je video’s op andere platforms';

  @override
  String get crosspostingSignInRequired =>
      'Log in met Divine om crossposten te beheren';

  @override
  String get crosspostingLoadFailed =>
      'Je crosspost-instellingen konden niet geladen worden';

  @override
  String get crosspostingNoPlatforms =>
      'Er zijn nu geen crosspost-platforms beschikbaar';

  @override
  String get crosspostingRetry => 'Opnieuw proberen';

  @override
  String get crosspostingNotConnected => 'Niet verbonden';

  @override
  String get crosspostingConnected => 'Verbonden';

  @override
  String get crosspostingNeedsReconnect => 'Moet opnieuw gekoppeld worden';

  @override
  String get crosspostingConnect => 'Verbinden';

  @override
  String get crosspostingReconnect => 'Opnieuw verbinden';

  @override
  String get crosspostingDisconnect => 'Loskoppelen';

  @override
  String get crosspostingModeOff => 'Uit';

  @override
  String get crosspostingModeManual => 'Handmatig';

  @override
  String get crosspostingModeManualSubtitle => 'Jij kiest per video';

  @override
  String get crosspostingModeAutomatic => 'Automatisch';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'Toekomstige video’s worden automatisch gepost — alleen video’s die je publiceert nadat je dit aanzet';

  @override
  String get crosspostingNotConnectedError =>
      'Koppel dit platform eerst om te wijzigen hoe het post.';

  @override
  String get crosspostingGenericError =>
      'Er ging iets mis. Probeer het opnieuw.';

  @override
  String get crosspostingCallbackTimeoutError =>
      'We hebben nooit iets teruggehoord van de inlogpagina. Als je daar klaar was, ververs dan — je account is misschien al gekoppeld.';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return '$platform verbonden';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return 'Kon $platform niet verbinden';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return 'De verbinding is geannuleerd op $platform';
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
      'Supporters krijgen extra stickerpakketten voor video\'s en chats.';

  @override
  String get supporterJoinLabel => 'Word supporter';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name is een $badge';
  }

  @override
  String get supporterLightboxBadge => 'Divine-supporter';

  @override
  String get supporterLightboxBody =>
      'Steunt de onafhankelijke app voor een opener, creatiever internet.';

  @override
  String get supporterLightboxBenefitIndependent =>
      'Houdt Divine onafhankelijk';

  @override
  String get supporterLightboxBenefitFeatures => 'Steunt gave nieuwe functies';

  @override
  String get supporterLightboxBenefitCommunity =>
      'Voedt een creatievere community';

  @override
  String get supporterLightboxMaybeLater => 'Misschien later';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Divine-supporters';

  @override
  String get supporterTileSubtitle =>
      'Steun Divine met een optioneel abonnement.';

  @override
  String get supporterHeroTitle => 'Houd Divine draaiende';

  @override
  String get supporterActiveBadge =>
      'Je bent een Divine-supporter. Bedankt dat je dit laat doorgaan.';

  @override
  String get supporterPreparingCheckout => 'Betaling voorbereiden…';

  @override
  String get supporterPurchasePending => 'Je aankoop wacht op goedkeuring.';

  @override
  String get supporterPurchaseConfirming => 'Je steun wordt bevestigd…';

  @override
  String get supporterStoreChecking => 'De store wordt gecontroleerd…';

  @override
  String get supporterUnavailable =>
      'Supporter-abonnementen zijn hier nu niet beschikbaar.';

  @override
  String get supporterStoreNotInThisBuild =>
      'In deze versie van Divine lopen lidmaatschappen via Google Play of de App Store. Andere manieren om Divine te steunen komen eraan.';

  @override
  String get supporterPricePerMonth => 'per maand';

  @override
  String get supporterPricePerYear => 'per jaar';

  @override
  String supporterSavePercent(String percent) {
    return 'Bespaar $percent';
  }

  @override
  String get supporterRestorePurchases => 'Aankopen herstellen';

  @override
  String get supporterTermsOfUse => 'Gebruiksvoorwaarden';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'Abonnementen worden automatisch verlengd tegen de getoonde prijs totdat je opzegt. Je kunt altijd opzeggen via je abonnementsinstellingen in de App Store, minstens 24 uur voor de volgende verlenging.';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'Abonnementen worden automatisch verlengd tegen de getoonde prijs totdat je opzegt. Je kunt altijd opzeggen via je abonnementsinstellingen in Google Play, minstens 24 uur voor de volgende verlenging.';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'Bij je Supporter-abonnement zit Divine Confirmation inbegrepen. Zeg na je overstap naar Supporter je aparte abonnement op Divine Confirmation op in de instellingen van App Store, zodat je niet voor beide betaalt.';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'Bij je Supporter-abonnement zit Divine Confirmation inbegrepen. Zeg na je overstap naar Supporter je aparte abonnement op Divine Confirmation op in de instellingen van Google Play, zodat je niet voor beide betaalt.';

  @override
  String get supporterDismissError => 'Fout negeren';

  @override
  String get supporterErrorStoreUnavailable =>
      'De store is niet beschikbaar op dit apparaat.';

  @override
  String get supporterErrorPurchaseFailed =>
      'De aankoop is niet voltooid. Er is niets in rekening gebracht.';

  @override
  String get supporterErrorOfferChanged =>
      'De prijs of aanbieding is veranderd voordat je betaalde. Er is niets in rekening gebracht. Bekijk de abonnementen en probeer het opnieuw.';

  @override
  String get supporterErrorPurchasePending =>
      'Je aankoop wacht op goedkeuring.';

  @override
  String get supporterErrorRestoreFailed =>
      'Geen supporter-abonnement gevonden om te herstellen.';

  @override
  String get supporterErrorOwnershipConflict =>
      'Deze aankoop hoort bij een ander Divine-account.';

  @override
  String get supporterErrorVerificationUnavailable =>
      'Divine kon je supporterstatus nu niet bevestigen.';

  @override
  String get supporterErrorUnknown => 'Er ging iets mis. Probeer het opnieuw.';

  @override
  String get profileNotifyBellOff => 'Melden bij nieuwe vines';

  @override
  String get profileNotifyBellOn => 'Niet meer melden bij nieuwe vines';

  @override
  String get profileNotifyUpdateFailed => 'Kon niet opslaan. Opnieuw proberen?';

  @override
  String get savedSoundYourLabel => 'Jouw label';

  @override
  String get savedSoundAddHashtags => 'Hashtags toevoegen';

  @override
  String get savedSoundDeviceOnly => 'Opgeslagen op dit apparaat';

  @override
  String get savedSoundDetailsRetry =>
      'Die gegevens konden niet worden opgeslagen. Tik om opnieuw te proberen.';

  @override
  String get savedSoundFallbackTitle => 'Opgeslagen geluid';

  @override
  String get savedSoundPreviewAction => 'Geluid beluisteren';

  @override
  String get savedSoundEditAction => 'Geluidsgegevens bewerken';

  @override
  String get savedSoundRemoveAction => 'Opgeslagen geluid verwijderen';

  @override
  String get savedSoundOpenAction => 'Geluid openen';

  @override
  String get savedSoundReuseUnavailable =>
      'Kan niet meer in nieuwe video\'s worden gebruikt';

  @override
  String get savedSoundClearHashtagFilter => 'Hashtagfilter wissen';

  @override
  String get soundAllowRemix => 'Laat anderen dit geluid remixen';

  @override
  String get soundReuseUnavailable => 'Dit geluid kan nu niet worden geremixt.';

  @override
  String get soundPublicCredit => 'Openbare geluidsvermelding';

  @override
  String get soundCreditRequired =>
      'Voeg een openbare geluidsvermelding toe voordat je post.';

  @override
  String get soundSharedAs => 'Gedeeld als';

  @override
  String get soundOwnWork => 'Dit geluid heb ik gemaakt';

  @override
  String soundCreatorBy(String creator) {
    return 'Door $creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return 'Gedeeld door $publisher';
  }

  @override
  String get soundRemixingAllowed => 'Remixen toegestaan';

  @override
  String get soundCreditOnly => 'Alleen vermelding';

  @override
  String get soundCreditTitleLabel => 'Titel van het geluid';

  @override
  String get soundCreditCreatorLabel => 'Maker';

  @override
  String get soundCreditSourceUrlLabel => 'Bron-URL';

  @override
  String get soundCreditPublicHashtagsLabel => 'Openbare hashtags';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel =>
      'Tagselectie annuleren';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel =>
      'Geselecteerde tags toepassen';

  @override
  String get userPickerCancelSemanticLabel => 'Gebruikersselectie annuleren';

  @override
  String get userPickerConfirmSemanticLabel =>
      'Geselecteerde gebruikers bevestigen';

  @override
  String get userPickerClearSelectionSemanticLabel =>
      'Gebruikersselectie wissen';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'Selectie van inhoudswaarschuwingen annuleren';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      'Geselecteerde inhoudswaarschuwingen toepassen';

  @override
  String get videoEditorCloseEditorSemanticLabel => 'Video-editor sluiten';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel =>
      'Doorgaan naar berichtdetails';

  @override
  String get videoEditorWatermarkLabel => 'Watermerk';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return 'Wijzigingen in $tool negeren';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return 'Wijzigingen in $tool toepassen';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => 'Audio verwijderen';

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
  String get verifyTitle => 'Geverifieerde accounts';

  @override
  String get verifySignedOutMessage => 'Log in om je accounts te koppelen.';

  @override
  String get verifyIntro =>
      'Koppel accounts die je al hebt, zodat iedereen ziet dat jij het echt bent.';

  @override
  String get verifyLoadFailed => 'Je koppelingen konden niet worden geladen.';

  @override
  String get verifyRetry => 'Opnieuw proberen';

  @override
  String get verifyLinkedSectionTitle => 'Gekoppeld';

  @override
  String get verifyVerifierUnreachable =>
      'De verifier was niet bereikbaar, dus alles staat op ongecontroleerd.';

  @override
  String get verifyAddSectionTitle => 'Account toevoegen';

  @override
  String get verifyAllPlatformsLinked =>
      'Je hebt alles gekoppeld wat we ondersteunen.';

  @override
  String get verifyStatusVerified => 'Geverifieerd';

  @override
  String get verifyStatusUnverified => 'Niet geverifieerd';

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
      'Krijg een bevestigingsvinkje op je profiel dat je gekoppelde accounts laat zien. Koppel accounts door erop in te loggen.';

  @override
  String get verifyConfirmationIncludedTitle => 'Wat je krijgt';

  @override
  String get verifyConfirmationIncludedCheckmark =>
      'Bevestigingsvinkje op je profiel';

  @override
  String get verifyConfirmationIncludedSignIn =>
      'Accounts koppelen door in te loggen';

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
  String get verifyGetConfirmation => 'Neem Divine Confirmation';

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
    return '$platform-account $identity ontkoppelen';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return '$platform ontkoppelen?';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identity wordt niet meer op je profiel getoond. Je kunt het later opnieuw koppelen, maar dan moet je opnieuw inloggen of een nieuw bewijs posten.';
  }

  @override
  String get verifyUnlinkConfirmCta => 'Ontkoppelen';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return 'Je $platform-account koppelen';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => 'Eén tik';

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
    return 'Log in bij $platform, de rest doen wij. Er wordt niets gepost.';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return 'Doorgaan met $platform';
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
  String get verifyConnectProofTitle => 'Of post een bewijs';

  @override
  String get verifyConnectProofExplainer =>
      'Post je npub op je account en plak daarna de link naar die post.';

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
  String get verifyNpubLabel => 'Je npub';

  @override
  String get verifyCopyNpubSemanticLabel => 'Je npub kopiëren';

  @override
  String get verifyNpubCopied => 'npub gekopieerd';

  @override
  String get verifyIdentityLabel => 'Accountnaam';

  @override
  String get verifyProofLabel => 'Link naar je post';

  @override
  String get verifyConnectProofCta => 'Controleren en koppelen';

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
      'Verifier niet bereikbaar. Probeer het zo nog eens.';

  @override
  String get verifyErrorOauthFailed =>
      'Dat ging niet door. Probeer het nog eens.';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => 'Vul eerst je handle in.';

  @override
  String get verifyErrorPublishFailed =>
      'Geverifieerd, maar geen enkele relay nam de update aan. Probeer het nog eens.';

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
      'Inloggen met één tik is hier nog niet ingesteld. Gebruik het bewijs hieronder.';

  @override
  String get verifyConnectProofExplainerGithub =>
      'Maak een openbare gist met je npub in het eerste bestand en plak de gist-link.';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'Post je npub in een Discord-kanaal dat onze bot kan lezen en plak de berichtlink. Een serveruitnodiging bewijst niets.';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'Tweet je npub vanaf dat account en plak de link naar de tweet.';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'Post je npub vanaf dat account en plak de link. De accountnaam heeft de instantie nodig — mastodon.social/@example, niet alleen example.';

  @override
  String get verifyConnectProofExplainerTelegram =>
      'Het kanaal wordt gekoppeld, niet je Telegram-account. Het heeft eerst een openbare link nodig (Telegram maakt nieuwe kanalen privé). Post je npub daar en plak de berichtlink.';

  @override
  String get verifyConnectProofExplainerBluesky =>
      'Hierboven ingelogd? Dan hoeft er niets meer. Zo niet, post je npub en plak de link naar die post.';

  @override
  String get verifyConnectProofExplainerTiktok =>
      'Zet je npub in een videobijschrift en plak de link naar die video.';

  @override
  String get verifyConnectProofExplainerYoutube =>
      'Zet je npub in een videobeschrijving en plak de link naar die video.';

  @override
  String verifyLinkedConfirmation(String platform) {
    return '$platform is gekoppeld.';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'Dat is een privékanaal of een uitnodiging. Geef het kanaal een openbare link en plak dan de berichtlink.';

  @override
  String get verifyErrorRemoveFailed =>
      'Ontkoppelen lukte niet. Probeer het nog eens.';

  @override
  String get verifyErrorLinksUnreadable =>
      'We konden je huidige koppelingen niet lezen, dus er is niets gewijzigd. Controleer je verbinding en probeer het nog eens.';

  @override
  String get verifyChannelLabel => 'Kanaalnaam';

  @override
  String get verifyHowItWorksTitle => 'Hoe werkt het?';

  @override
  String get verifyHowItWorksIntro =>
      'Zie het als een handdruk tussen twee accounts:';

  @override
  String get verifyHowItWorksYourSide =>
      'Je Divine-profiel zegt: “Ik ben @example op Twitter.”';

  @override
  String get verifyHowItWorksOtherSide =>
      'Je Twitter-account bevestigt: “Ja, dat Divine-profiel is van mij.”';

  @override
  String get verifyHowItWorksBothSides =>
      'We checken beide kanten. Komt het overeen, dan ben je geverifieerd. Namaken kan niet: je naam en foto zijn te kopiëren, posten vanaf je echte account niet.';

  @override
  String get verifyHowItWorksOwnership =>
      'De koppelingen staan op je eigen Nostr-identiteit, dus je haalt ze hier weg wanneer je wilt.';

  @override
  String get generalSettingsSectionIdentity => 'Identiteit';

  @override
  String get libraryFilterAll => 'Alles';

  @override
  String get libraryFilterArchive => 'Archief';

  @override
  String get libraryFilterDeleted => 'Verwijderd';

  @override
  String get libraryCategoryNewChipLabel => 'Nieuw';

  @override
  String get libraryCategoryCreateSemanticLabel => 'Een categorie maken';

  @override
  String get libraryCategoryCreateTitle => 'Nieuwe categorie';

  @override
  String get libraryCategoryCreateAction => 'Maken';

  @override
  String get libraryCategoryRenameTitle => 'Categorie hernoemen';

  @override
  String get libraryCategoryRenameAction => 'Hernoemen';

  @override
  String get libraryCategoryDeleteAction => 'Categorie verwijderen';

  @override
  String get libraryCategoryNameLabel => 'Naam van de categorie';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return '‘$name’ verwijderen?';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'Je clips blijven gewoon staan. Ze gaan alleen terug naar Alles.';

  @override
  String get libraryCategoryManageSemanticLabel =>
      'Deze categorie hernoemen of verwijderen';

  @override
  String get libraryCategoryMoveTitle => 'Verplaatsen naar';

  @override
  String get libraryCategoryMoveNone => 'Geen categorie';

  @override
  String get libraryCategoryMoveNewCategory => 'Nieuwe categorie';

  @override
  String get libraryArchiveAction => 'Archiveren';

  @override
  String get libraryUnarchiveAction => 'Uit archief halen';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In deze categorieën houden?',
      one: 'In deze categorie houden?',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return 'In $name houden';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed =>
      'In hun categorieën houden';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return 'Uit $name verwijderen';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed =>
      'Uit hun categorieën verwijderen';

  @override
  String get libraryMoveSelectedClipsTooltip =>
      'Geselecteerde clips verplaatsen';

  @override
  String get libraryCategoryEmptyTitle => 'Hier staat nog niets';

  @override
  String get libraryCategoryEmptySubtitle =>
      'Selecteer een paar clips en verplaats ze naar deze categorie.';

  @override
  String get libraryArchiveEmptyTitle => 'Niets gearchiveerd';

  @override
  String get libraryArchiveEmptySubtitle =>
      'Gearchiveerde clips wachten hier, buiten je hoofdbibliotheek.';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips verplaatst naar $name',
      one: '1 clip verplaatst naar $name',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips uit hun categorie gehaald',
      one: '1 clip uit de categorie gehaald',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips gearchiveerd',
      one: '1 clip gearchiveerd',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips terug in je bibliotheek',
      one: '1 clip terug in je bibliotheek',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'E-mail wijzigen';

  @override
  String get accountSettingsChangeEmailSubtitle =>
      'Verplaats je account naar een ander adres';

  @override
  String get accountSettingsChangePassword => 'Wachtwoord wijzigen';

  @override
  String get accountSettingsChangePasswordSubtitle =>
      'Kies een nieuw wachtwoord om in te loggen';

  @override
  String get accountCredentialsNeedsSignIn =>
      'Je sessie is verlopen. Log opnieuw in om dit te wijzigen.';

  @override
  String get accountCredentialsPasswordNotSet =>
      'Je bent ingelogd met Google of Apple, dus je hebt nog geen wachtwoord. We kunnen je een link mailen om er een in te stellen.';

  @override
  String get accountCredentialsPasswordSetupSend => 'Mail me een link';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'Check je mail voor een link om je wachtwoord in te stellen.';

  @override
  String get accountCredentialsRateLimited =>
      'Te veel pogingen. Wacht een paar minuten.';

  @override
  String get accountCredentialsNetwork =>
      'We konden Divine niet bereiken. Check je verbinding en probeer het opnieuw.';

  @override
  String get accountCredentialsUnknown =>
      'Dat werkte niet. Probeer het opnieuw.';

  @override
  String get changePasswordSubtitle =>
      'Typ je huidige wachtwoord en kies daarna een nieuw.';

  @override
  String get changePasswordCurrentLabel => 'Huidig wachtwoord';

  @override
  String get changePasswordWrongCurrent => 'Dat is niet je huidige wachtwoord.';

  @override
  String get changePasswordSuccess => 'Wachtwoord gewijzigd.';

  @override
  String get changeEmailSubtitle =>
      'We sturen een link naar je nieuwe e-mailadres. Als er al een e-mailadres aan je account is gekoppeld, sturen we daar ook een link naartoe.';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'Op je account: $email';
  }

  @override
  String get changeEmailNewLabel => 'Nieuw e-mailadres';

  @override
  String get changeEmailPasswordLabel => 'Je wachtwoord';

  @override
  String get changeEmailSameAsCurrent => 'Dat is al je e-mailadres.';

  @override
  String get changeEmailWrongPassword => 'Dat is niet je wachtwoord.';

  @override
  String get changeEmailSubmit => 'Bevestiging aanvragen';

  @override
  String get changeEmailSentTitle => 'Check je e-mail';

  @override
  String changeEmailSentMessage(String email) {
    return 'Open de link die je op $email hebt ontvangen. Als er al een e-mailadres aan je account is gekoppeld, open dan ook de link die je daar hebt ontvangen.';
  }

  @override
  String get changeEmailSentExpiry => 'Elke link verloopt na 24 uur.';

  @override
  String get changeEmailSentDone => 'Duidelijk';

  @override
  String searchUserVideoCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount video\'\'s',
      one: '$formattedCount video',
    );
    return '$_temp0';
  }

  @override
  String get socialProofMutual => 'Wederzijds';

  @override
  String get socialProofFollowsYou => 'Volgt jou';

  @override
  String get socialProofYouFollow => 'Jij volgt';

  @override
  String socialProofFollowerCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount volgers',
      one: '$formattedCount volger',
    );
    return '$_temp0';
  }

  @override
  String get feedOutageMessage =>
      'Er laden nu geen video\'s.\nHet ligt aan ons, niet aan jou — we zijn ermee bezig.';

  @override
  String get feedOfflineMessage =>
      'Je bent offline.\nControleer je verbinding en probeer het opnieuw.';

  @override
  String get dbFailureTitle => 'kan je lokale database niet ontgrendelen';

  @override
  String get dbFailureAdviceResettable =>
      'Opnieuw opstarten lost dit niet op. De lokale database hieronder resetten geeft Divine een schone start — je account blijft behouden.';

  @override
  String get dbFailureAdviceRestart =>
      'Start Divine opnieuw nadat je je apparaat hebt ontgrendeld. Blijft dit gebeuren, werk de app dan bij of neem contact op met support.';

  @override
  String get dbFailureAdviceHotJournal =>
      'Probeer Divine één keer opnieuw te starten. Als dit blijft gebeuren, werk de app dan bij of neem contact op met support. Je lokale gegevens zijn er nog.';

  @override
  String dbFailureDiagnostic(String code) {
    return 'Diagnose: $code';
  }

  @override
  String get dbFailureCloseApp => 'Divine sluiten';

  @override
  String get dbFailureResetAction => 'lokale database resetten';

  @override
  String get dbFailureConfirmTitle => 'je lokale database resetten?';

  @override
  String get dbFailureConfirmBody =>
      'Je account blijft behouden. Concepten en clips die op dit apparaat zijn opgeslagen worden verwijderd — berichten en feeds komen terug van het netwerk.';

  @override
  String get dbFailureResetConfirm => 'lokale database nu resetten';

  @override
  String get dbFailureCancel => 'annuleren';

  @override
  String get dbFailureResetFailed =>
      'Dat werkte niet. Sluit Divine en probeer het opnieuw.';

  @override
  String get dbFailureResetDoneTitle => 'lokale database gereset';

  @override
  String get dbFailureResetDoneBody =>
      'Sluit Divine en open het opnieuw — bij de volgende start wordt een nieuwe lokale database aangemaakt.';

  @override
  String get authSignInOptionsInfo => 'Over aanmeldopties';

  @override
  String get authShowPassword => 'Wachtwoord tonen';

  @override
  String get authHidePassword => 'Wachtwoord verbergen';

  @override
  String get followUserSemanticLabel => 'Gebruiker volgen';

  @override
  String get unfollowUserSemanticLabel => 'Gebruiker ontvolgen';

  @override
  String get commentsLoadingSemanticLabel => 'Reacties laden';

  @override
  String get analyticsWindowAll => 'Alles';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'Gebruiker volgen $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'Gebruiker ontvolgen $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price / maand';
  }

  @override
  String supporterTierAnnualLabel(String title, String price) {
    return '$title — $price / jaar';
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
  String get updateGentleTitle => 'Een nieuwe update';

  @override
  String updateGentleBody(String version) {
    return 'Versie $version is er';
  }

  @override
  String get updateModerateTitle =>
      'Er is een update sinds je laatste controle';

  @override
  String get updateUrgentTitle => 'Je mist belangrijke oplossingen';

  @override
  String get requiredUpdateTitle => 'Tijd om Divine bij te werken';

  @override
  String get requiredUpdateBody =>
      'Deze versie heeft een probleem waarmee we haar niet kunnen laten doordraaien. Werk bij om verder te gaan. Je concepten en clips blijven op dit apparaat.';

  @override
  String get requiredUpdateUnavailableTitle => 'Deze versie werkt niet meer';

  @override
  String get requiredUpdateUnavailableBody =>
      'Ze heeft een probleem waarmee we haar niet kunnen laten doordraaien, en we vinden nog geen update voor dit apparaat. Probeer het later opnieuw of neem contact op met support. Verwijder de app niet, anders ben je je concepten en clips kwijt.';

  @override
  String get updateNotNow => 'Niet nu';

  @override
  String get updateAction => 'Bijwerken';

  @override
  String get announcementViewContest => 'Wedstrijd bekijken';

  @override
  String get featuredFeedUnavailable =>
      'Deze uitgelichte feed is niet meer beschikbaar.';

  @override
  String updateNewIn(String version) {
    return 'Nieuw in $version:';
  }

  @override
  String get settingsUpdateAvailable => 'Update beschikbaar';

  @override
  String get soundUploadChooseFile => 'Audiobestand kiezen';

  @override
  String get soundUploadSupportedFormats => 'AAC, M4A, MP3, WAV of FLAC';

  @override
  String get soundUploadChangeFile => 'Wijzigen';

  @override
  String get soundUploadReuseNotice =>
      'Iedereen op Divine kan dit geluid in z\'n video\'s gebruiken. Jij krijgt elke keer de credits.';

  @override
  String get soundUploadShareAction => 'Sound delen';

  @override
  String get soundUploadShared =>
      'Je sound staat online en is opgeslagen in Sounds.';

  @override
  String get soundUploadFailed =>
      'Dat geluid kon niet worden gedeeld. Probeer het opnieuw.';

  @override
  String get soundUploadSignInFirst => 'Log in om een sound te delen.';

  @override
  String get soundUploadAccountRestricted =>
      'Je account is beperkt, dus dit geluid kon niet worden gedeeld.';

  @override
  String get savedSoundDeleteConfirmTitle => 'Dit geluid verwijderen?';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'Het is van jou, dus het verdwijnt voor iedereen uit de soundlijsten en credits op Divine. Het audiobestand zelf blijft voorlopig op zijn link staan, en video\'s die het al gebruiken houden hun audio.';

  @override
  String get savedSoundDeleteForEveryone => 'Voor iedereen verwijderen';

  @override
  String get savedSoundRemoveLocallyOnly => 'Alleen uit Sounds halen';

  @override
  String get savedSoundDeleted => 'Sound verwijderd';

  @override
  String get savedSoundDeleteFailed =>
      'Dat geluid kon niet worden verwijderd. Probeer het opnieuw.';

  @override
  String get savedSoundDeleteFailedNotOwner =>
      'Je kunt alleen sounds verwijderen die je zelf hebt gedeeld.';

  @override
  String get audioPickerTypeGroup => 'Audio';

  @override
  String get soundUploadRetrySaveAction => 'Opnieuw in Sounds opslaan';

  @override
  String get crosspostingBenefitTitle => 'Neem je loops overal mee naartoe';

  @override
  String get crosspostingBenefitBody =>
      'Post één keer op Divine, deel direct naar Instagram. Je mensen zijn er al — ga ze ontmoeten. Elke loop die je stuurt draagt een kleine link naar huis, zodat de volgende creator ons ook vindt.';

  @override
  String crosspostingBenefitConnect(String platform) {
    return '$platform verbinden';
  }

  @override
  String get crosspostingAutoTitle => 'Eén keer instellen';

  @override
  String crosspostingAutoBody(String platform) {
    return 'Elke nieuwe loop die je post gaat voor jou naar $platform — zonder extra tikken. Geldt alleen voor loops die je publiceert nadat je dit aanzet.';
  }

  @override
  String get crosspostingAutoEnable => 'Automatisch aanzetten';

  @override
  String get settingsAccountTitle => 'Account';

  @override
  String get settingsWhatYouSeeTitle => 'Wat je ziet';

  @override
  String get settingsCreateShareTitle => 'Maken en delen';

  @override
  String get settingsPrivacySafetyTitle => 'Privacy en veiligheid';

  @override
  String get settingsAppPreferencesTitle => 'Appvoorkeuren';

  @override
  String get settingsConnectionsTitle => 'Verbindingen';

  @override
  String get settingsHelpAboutTitle => 'Hulp en over Divine';

  @override
  String get settingsCreatorToolsSection => 'Tools voor makers';

  @override
  String get settingsNostrNetworkSection => 'Nostr-netwerk';

  @override
  String get settingsAboutDivineSection => 'Over Divine';

  @override
  String get settingsAdvancedSection => 'Geavanceerd';

  @override
  String get settingsAccountSubtitle =>
      'Inloggen, identiteit, sleutels en accountgegevens';

  @override
  String get settingsWhatYouSeeSubtitle =>
      'Taal, ondertiteling, video-indeling en filters';

  @override
  String get settingsCreateShareSubtitle =>
      'Opnemen, publiceren en tools voor makers';

  @override
  String get settingsPrivacySafetySubtitle =>
      'Gebruiksgegevens, moderatie en geblokkeerde accounts';

  @override
  String get settingsAppPreferencesSubtitle =>
      'Weergave, taal, opslag en geavanceerde opties';

  @override
  String get settingsConnectionsSubtitle =>
      'Apps, relays, mediaservers en machtigingen';

  @override
  String get settingsHelpAboutSubtitle =>
      'Ondersteuning, juridische informatie en appgegevens';

  @override
  String get settingsDiscordTitle => 'Word lid van onze Discord-server';

  @override
  String get settingsDiscordSubtitle =>
      'Praat met het team en de community van Divine';

  @override
  String get settingsDiscordOpenError => 'Discord kon niet worden geopend';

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
      other: '$count personen',
      one: '$count persoon',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count leden',
      one: '$count lid',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'Alles bekijken';

  @override
  String get peopleListsLoadFailed => 'Kon deze lijst niet laden.';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'Zet mensen op een lijst en hun nieuwste video\'s komen samen in één feed die iedereen kan bekijken.';

  @override
  String get peopleListsPublicNotice =>
      'Deze lijst is openbaar. Iedereen kan de naam, beschrijving en personen in de lijst zien.';

  @override
  String get peopleListsPeopleLabel => 'Personen';

  @override
  String get peopleListsPeopleNone => 'Geen personen toegevoegd';

  @override
  String get peopleListsSessionChanged =>
      'Je account of toegang tot de lijst is gewijzigd. Open deze pagina opnieuw om verder te gaan.';

  @override
  String get listMemberNamesSeparator => ', ';

  @override
  String listCardSemanticLabel(String name, String visibility, String count) {
    String _temp0 = intl.Intl.selectLogic(
      visibility,
      {
        'private': '$name, Privé, $count',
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
          'Verbind deze accounts opnieuw in de crosspost-instellingen om te blijven posten: $platforms.',
      one:
          'Verbind $platforms opnieuw in de crosspost-instellingen om te blijven posten.',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => 'Automatisch vertaald';

  @override
  String get ideasNeedIdeas => 'Ideeën nodig?';

  @override
  String get ideasHide => 'Ideeën verbergen';

  @override
  String get ideasFromVideo => 'Uit mijn video';

  @override
  String get ideasSurprise => 'Verras me';

  @override
  String get ideasPrepare => 'Suggesties op het apparaat voorbereiden';

  @override
  String get ideasUnavailable =>
      'Video-ideeën zijn nu niet beschikbaar. Probeer Verras me.';

  @override
  String get ideasSourceVideo => 'Gebaseerd op je video';

  @override
  String get ideasSourceTranscript => 'Gebaseerd op je transcript';

  @override
  String get ideasSourcePremade => 'Een beetje inspiratie';

  @override
  String get ideasUseBoth => 'Beide gebruiken';

  @override
  String get ideasMore => 'Meer ideeën';

  @override
  String get ideasGenerateTranscript => 'Transcript maken';

  @override
  String get ideasEditTranscript => 'Transcript bewerken';

  @override
  String get ideasTranscript => 'Transcript voor ideeën';

  @override
  String get ideasTranscriptionNotice =>
      'Transcriptie gebruikt de dienst van Divine, met verwerking op het apparaat als alternatief. Tekstsuggesties blijven op je telefoon. Dit voegt geen ondertitels toe aan je bericht.';

  @override
  String get ideasApplied => 'Idee toegevoegd. Maak het van jou.';

  @override
  String get ideasUndo => 'Ongedaan maken';

  @override
  String get ideasTitleOne => 'Een klein moment';

  @override
  String get ideasDescriptionOne => 'Dit wilde ik delen.';

  @override
  String get ideasTitleTwo => 'Daar gaan we';

  @override
  String get ideasDescriptionTwo => 'Een klein stukje van mijn dag.';

  @override
  String get ideasTitleThree => 'Voor in de loop';

  @override
  String get ideasDescriptionThree => 'Een moment om te bewaren.';

  @override
  String get ideasTitleFour => 'Zelf gemaakt';

  @override
  String get ideasDescriptionFour => 'Een kleinigheid van mij.';

  @override
  String get ideasTitleFive => 'Geen grote uitleg';

  @override
  String get ideasDescriptionFive => 'Wilde het gewoon delen.';

  @override
  String get ideasTitleSix => 'Een beetje van vandaag';

  @override
  String get ideasDescriptionSix => 'Dit laat ik hier achter.';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Kamers, $displayCount ongelezen berichten',
      one: 'Kamers, $displayCount ongelezen bericht',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount nieuw',
      one: '$displayCount nieuw',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount ongelezen berichten',
      one: '$displayCount ongelezen bericht',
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
      other: '$displayCount personen',
      one: '$displayCount persoon',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount berichten',
      one: '$displayCount bericht',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => 'Afgelopen 24 uur';

  @override
  String get messagesRoomLoading => 'Activiteit bekijken…';

  @override
  String get messagesRoomLoadFailed => 'De activiteit kon niet worden geladen.';

  @override
  String get messagesRoomEmpty => 'Geen recente berichten. Zeg eens hallo.';

  @override
  String get messagesDirect => 'Direct';

  @override
  String get messagesRooms => 'Kamers';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'Kamers ($badge)';
  }

  @override
  String get messagesPublicTestRooms => 'Openbare testkamers';

  @override
  String get messagesPublicTestDisclosure =>
      'Deze testkamers zijn openbaar. Iedereen met toegang kan je berichten lezen.';

  @override
  String get messagesNoRooms => 'Nog geen kamers';

  @override
  String get messagesRoomConnectionError =>
      'Kan deze kamer niet bereiken. Controleer je verbinding en probeer het opnieuw.';

  @override
  String get followedHashtagsTitle => 'Gevolgde hashtags';

  @override
  String get manageHashtags => 'Hashtags beheren';

  @override
  String get followedHashtagsEmpty =>
      'Volg een hashtag op de bijbehorende pagina om die hier te vinden.';

  @override
  String get soundRequestAction => 'Dit geluid aanvragen';

  @override
  String get soundRequestTitle => 'Iemand wil je geluid gebruiken';

  @override
  String get soundRequestDescription =>
      'Sta hergebruik van het geluid van deze video toe, zodat iedereen ermee kan remixen.';

  @override
  String get soundRequestEnable => 'Hergebruik van geluid toestaan';

  @override
  String get soundRequestSent => 'Geluid aangevraagd';

  @override
  String get soundReadyTitle => 'Je aangevraagde geluid is klaar';

  @override
  String get soundReadyDescription =>
      'Gebruik het in je volgende video of sla het op in je geluidsbibliotheek.';

  @override
  String get soundReadyUse => 'Dit geluid gebruiken';

  @override
  String get soundReadySave => 'Opslaan in Mijn geluiden';

  @override
  String get soundRequestSaved => 'Opgeslagen';

  @override
  String get inboxRequestsMarkAllReadShort => 'Alles als gelezen markeren';

  @override
  String get inboxRequestsDismissed => 'Weggelegd';

  @override
  String get inboxRequestsDismissedEmpty => 'Geen weggelegde gesprekken';

  @override
  String get inboxRequestDismiss => 'Wegleggen';

  @override
  String get inboxRequestRestore => 'Terugzetten';

  @override
  String get inboxThreadMarkRead => 'Als gelezen markeren';

  @override
  String get inboxThreadMarkedRead => 'Als gelezen gemarkeerd';

  @override
  String get videoEditorLayoutLabel => 'Lay-out';

  @override
  String get videoEditorOpenLayoutSemanticLabel =>
      'Clips in een gesplitst scherm zetten';

  @override
  String get videoEditorMakeSquareLabel => 'Vierkant';

  @override
  String get videoEditorMakeVerticalLabel => 'Verticaal';

  @override
  String get videoEditorMakeSquareSemanticLabel => 'Video vierkant maken';

  @override
  String get videoEditorMakeVerticalSemanticLabel => 'Video verticaal maken';

  @override
  String get videoEditorMadeSquareAnnouncement => 'De video is nu vierkant';

  @override
  String get videoEditorMadeVerticalAnnouncement => 'De video is nu verticaal';

  @override
  String get videoEditorLayoutTitle => 'Lay-out';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'Lay-out sluiten';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'Lay-out plaatsen';

  @override
  String get videoEditorLayoutPresetSideBySide => 'Naast elkaar';

  @override
  String get videoEditorLayoutPresetStacked => 'Boven elkaar';

  @override
  String get videoEditorLayoutPresetThreeStacked => 'Drie rijen';

  @override
  String get videoEditorLayoutPresetOneOverTwo => 'Eén boven twee';

  @override
  String get videoEditorLayoutPresetGrid => 'Raster van vier';

  @override
  String get videoEditorLayoutPresetThreeColumns => 'Drie naast elkaar';

  @override
  String get videoEditorLayoutPresetTwoOverOne => 'Twee boven één';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => 'Eén naast twee';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => 'Twee naast één';

  @override
  String get videoEditorLayoutPresetOneOverThree => 'Eén boven drie';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft =>
      'Beeld-in-beeld, linksboven';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      'Beeld-in-beeld, rechtsboven';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      'Beeld-in-beeld, linksonder';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      'Beeld-in-beeld, rechtsonder';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide => 'Schuin naast elkaar';

  @override
  String get videoEditorLayoutPresetSlantedStacked => 'Schuin boven elkaar';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked => 'Drie schuine rijen';

  @override
  String get videoEditorLayoutPresetFourColumns => 'Vier naast elkaar';

  @override
  String get videoEditorLayoutPresetFourStacked => 'Vier rijen';

  @override
  String get videoEditorLayoutPresetThreeOverOne => 'Drie boven één';

  @override
  String get videoEditorLayoutPresetOneBesideThree => 'Eén naast drie';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => 'Drie naast één';

  @override
  String get videoEditorLayoutPresetCircleTopLeft => 'Rond venster, linksboven';

  @override
  String get videoEditorLayoutPresetCircleTopRight =>
      'Rond venster, rechtsboven';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft =>
      'Rond venster, linksonder';

  @override
  String get videoEditorLayoutPresetCircleBottomRight =>
      'Rond venster, rechtsonder';

  @override
  String get videoEditorLayoutPresetTwoCircles => 'Twee ronde vensters';

  @override
  String get videoEditorLayoutPresetThreeCircles => 'Drie ronde vensters';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'Vak $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'Vak $number, leeg';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel => 'Clip in het vak vervangen';

  @override
  String get videoEditorLayoutRemoveClipLabel => 'Clip uit het vak halen';

  @override
  String get videoEditorLayoutGapLabel => 'Tussenruimte';

  @override
  String get videoEditorLayoutBorderColorLabel => 'Randkleur';

  @override
  String get videoEditorLayoutApplying => 'Je lay-out wordt geplaatst…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'Stap $step van $count';
  }

  @override
  String get videoEditorLayoutFailed =>
      'Kon de lay-out niet plaatsen. Probeer het nog eens.';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      'Niet alle clips pasten: alle vakken zijn vol.';

  @override
  String userRowPosted(String time) {
    return 'Geplaatst $time';
  }

  @override
  String get inboxActionLeaveGroup => 'Groep verlaten';

  @override
  String get inboxGroupMemberNamesSeparator => ', ';

  @override
  String get inboxGroupMembers => 'Groepsleden';

  @override
  String get inboxRenameGroup => 'Groep hernoemen';

  @override
  String get inboxGroupNameLabel => 'Groepsnaam';

  @override
  String get inboxRenameGroupSave => 'Opslaan';

  @override
  String get inboxRenameGroupFailed =>
      'De groep kon niet worden hernoemd. Probeer het opnieuw.';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'Je hebt de groep hernoemd naar ‘$name’';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender heeft de groep hernoemd naar ‘$name’';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'De groep heet nu ‘$name’';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => 'Groep verlaten?';

  @override
  String get inboxLeaveGroupConfirmBody =>
      'Hij verdwijnt uit je inbox en nieuwe berichten brengen hem niet terug. Schrijf er opnieuw in om weer mee te doen. De anderen krijgen geen melding.';

  @override
  String get inboxLeaveGroupConfirmConfirm => 'Verlaten';

  @override
  String get inboxLeftGroup => 'Je hebt de groep verlaten';

  @override
  String get listPrivateConversionTooLarge =>
      'Deze lijst is te groot om privé te maken. Verwijder eerst een paar video’s. Je wijzigingen blijven hier staan en zijn nog niet opgeslagen.';

  @override
  String get listsDiscoveryLoadingLabel => 'Lijsten laden';

  @override
  String get listsDiscoveryEmpty =>
      'Er doken deze keer geen lijsten op. Trek omlaag om te vernieuwen.';

  @override
  String get listSearchPeopleUnavailable =>
      'Personenlijsten zijn momenteel niet beschikbaar.';

  @override
  String get listSearchVideosUnavailable =>
      'Videolijsten zijn momenteel niet beschikbaar.';

  @override
  String get authAccountCleanupFailed =>
      'De gegevens van het vorige account konden niet worden gewist. Probeer het opnieuw.';

  @override
  String get peopleListsAddPeopleSearchHint => 'Mensen zoeken';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return '$name uit lijst verwijderen';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      'Kon de lijst niet bijwerken. Probeer het opnieuw.';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return '$name aan lijst toevoegen';
  }

  @override
  String get listMakePublicLabel => 'Openbaar maken';

  @override
  String get listMakePublicSubtitle => 'Laat anderen deze lijst zien';

  @override
  String get listVideoNotAdded =>
      'Je lijst is gemaakt, maar deze video is niet toegevoegd.';

  @override
  String get listPrivateCollaboratorsWarning =>
      'Als je deze lijst privé maakt, worden ook de bijdragers verwijderd.';

  @override
  String get listVideoPendingSync =>
      'Je lijst en video zijn hier opgeslagen. De video wacht op synchronisatie.';

  @override
  String get listRetrySync => 'Nu synchroniseren';

  @override
  String get listRelayBlocked =>
      'De relay heeft deze wijziging geweigerd. Je wijzigingen zijn op dit apparaat opgeslagen.';

  @override
  String get listConflictNotice =>
      'Deze lijst is ergens anders gewijzigd. Je lokale wijzigingen zijn hier nog opgeslagen.';

  @override
  String get listUseLatestVersion =>
      'Nieuwste gesynchroniseerde lijst gebruiken';

  @override
  String get listDiscardDraftConfirmation =>
      'Hiermee worden je lokale wijzigingen verworpen en vervangen door de nieuwste gesynchroniseerde lijst.';

  @override
  String get listDiscardLocalEdits => 'Lokale wijzigingen verwerpen';

  @override
  String get listPermissionsUnconfirmed =>
      'Deze wijziging kon niet worden bevestigd. Probeer het opnieuw.';

  @override
  String get listRecoveryPending =>
      'Deze lijst heeft wijzigingen die nog gesynchroniseerd moeten worden.';

  @override
  String get listPermissionsRecoveryPending =>
      'Je wijziging is geaccepteerd. Tik op Nu synchroniseren om het opslaan af te ronden. Bewerken is tot die tijd gepauzeerd.';

  @override
  String get listRecoveryReadOnly =>
      'Sommige opgeslagen wijzigingen in videolijsten moeten worden hersteld. Je kunt videolijsten bekijken, maar bewerken is gepauzeerd.';

  @override
  String get listAddToLists => 'Toevoegen aan lijsten';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'Je account wordt verwijderd, maar we konden je niet volledig uitloggen. Probeer het opnieuw.';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'Je Divine-account is verwijderd, maar je bent nog ingelogd op dit apparaat. Probeer het opnieuw.';

  @override
  String get videoEditorLoopRepairSmoothed => 'Loop verbeterd';

  @override
  String get videoEditorLoopRepairProgress => 'Je loop wordt uitgelijnd…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'Loop verbeterd. $seconds s verwijderd.';
  }

  @override
  String get notificationFromDivine => 'Van Divine';

  @override
  String get announcementUnavailable =>
      'Deze aankondiging is niet meer beschikbaar.';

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
  String get creatorHighlightLabel => 'Je hoogtepunt van vandaag';

  @override
  String creatorHighlightCreatedToday(int count) {
    return 'Video’s die je vandaag hebt gemaakt: $count.';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return 'Creatieve dagen deze week: $count. Ga zo door.';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Totaal aantal weergaven tot nu toe van video’s die je deze week hebt geplaatst: $countString.';
  }

  @override
  String get creatorHighlightTopVideo =>
      'De meest bekeken van je video’s die je deze week hebt geplaatst';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Weergaven tot nu toe: $countString, en de teller loopt.';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Totaal aantal likes tot nu toe op video’s die je deze week hebt geplaatst: $countString.';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Totaal aantal reacties tot nu toe op video’s die je deze week hebt geplaatst: $countString.';
  }

  @override
  String get creatorHighlightAnalytics => 'Bekijk je statistieken';

  @override
  String get creatorHighlightInvite => 'Neem je vrienden mee';

  @override
  String get inviteFriendsTitle => 'Neem je vrienden mee';

  @override
  String get inviteFriendsMessageLabel => 'Je bericht';

  @override
  String get inviteFriendsDefaultMessage =>
      'Ken je Vine nog? Het is terug en ze hebben AI verboden!';

  @override
  String inviteFriendsLinkNote(String url) {
    return 'Je link wordt aan het eind toegevoegd: $url';
  }

  @override
  String get inviteFriendsShare => 'Delen';

  @override
  String get inviteFriendsShareFailed =>
      'Delen kon niet worden geopend. Probeer het opnieuw.';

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
      'Laten we samen een video maken! Open Divine, kom in mijn ruimte en film jouw deel.';

  @override
  String get collabRoomJoinDmBody =>
      'Ik doe mee! Kan niet wachten om mijn deel te filmen.';

  @override
  String get collabRoomDeclineDmBody => 'Deze keer niet. Veel plezier!';

  @override
  String get collabRoomLeaveDmBody => 'Ik heb onze videoruimte verlaten.';

  @override
  String get collabRoomStartedDmBody =>
      'We filmen! Open Divine en film jouw deel.';

  @override
  String get collabRoomPostedDmBody =>
      'Onze video staat online! Bedankt dat je erbij was.';

  @override
  String get collabRoomCancelledDmBody => 'Ik heb onze videoruimte afgeblazen.';

  @override
  String get collabRoomUpdatedDmBody =>
      'Er is iets veranderd in onze videoruimte. Open Divine om te kijken.';

  @override
  String get collabRoomCameraMode => 'Samen';

  @override
  String get collabRoomTitle => 'Samen maken';

  @override
  String get collabRoomMissing => 'Deze ruimte bestaat niet meer.';

  @override
  String get collabRoomYou => 'Jij';

  @override
  String get collabRoomHost => 'Host';

  @override
  String get collabRoomStatusInvited => 'Uitgenodigd';

  @override
  String get collabRoomStatusJoined => 'Erbij';

  @override
  String get collabRoomStatusPartIn => 'Deel binnen';

  @override
  String get collabRoomStatusDeclined => 'Kan niet';

  @override
  String get collabRoomStatusLeft => 'Vertrokken';

  @override
  String get collabRoomStatusRemoved => 'Niet bij deze';

  @override
  String get collabRoomPickLayout => 'Kies een indeling';

  @override
  String get collabRoomStartButton => 'Begin met filmen';

  @override
  String get collabRoomStartHint =>
      'Begin zodra iemand meedoet. Wie dan nog niet meedoet, slaat deze over.';

  @override
  String get collabRoomWaitingForHost =>
      'Wachten tot de host begint met filmen.';

  @override
  String get collabRoomJoinButton => 'Meedoen';

  @override
  String get collabRoomLeaveButton => 'Ruimte verlaten';

  @override
  String get collabRoomFilmPartButton => 'Mijn deel filmen';

  @override
  String get collabRoomRefilmPartButton => 'Opnieuw filmen';

  @override
  String get collabRoomFilmHint =>
      'Iedereen filmt een eigen deel. Het wordt bijgesneden tot de vorm van jouw vak.';

  @override
  String get collabRoomComposeButton => 'Samenvoegen';

  @override
  String get collabRoomComposeWaiting => 'Wachten op ieders deel.';

  @override
  String get collabRoomSoundHint =>
      'Tik op een deel om het geluid ervan te gebruiken.';

  @override
  String get collabRoomSoundSemanticLabel => 'Geluid van dit deel gebruiken';

  @override
  String get collabRoomRemoveMember => 'Verwijderen';

  @override
  String get collabRoomCancelButton => 'Afblazen';

  @override
  String get collabRoomCancelConfirmTitle => 'Deze video afblazen?';

  @override
  String get collabRoomCancelConfirmBody => 'De ruimte sluit voor iedereen.';

  @override
  String get collabRoomPickNewLayout =>
      'Iemand is weg. Kies een indeling voor wie er nog is.';

  @override
  String get collabRoomPickLayoutForAll =>
      'Er is iemand bijgekomen. Kies een indeling voor iedereen.';

  @override
  String get collabRoomComposing => 'Samenvoegen…';

  @override
  String get collabRoomComposeFailed =>
      'De video kon niet worden samengevoegd. Probeer het opnieuw.';

  @override
  String get collabRoomPosted =>
      'Deze video staat online. Goed gedaan, allemaal!';

  @override
  String get collabRoomCancelled => 'Deze ruimte is afgeblazen.';

  @override
  String get collabRoomActionFailed =>
      'Dat lukte niet. Check je verbinding en probeer het opnieuw.';

  @override
  String get collabRoomRemovedYou => 'Je doet niet mee aan deze.';

  @override
  String get collabRoomDeclinedYou => 'Je hebt deze afgeslagen.';

  @override
  String get collabRoomPartSent =>
      'Je deel is binnen. De host voegt alles samen.';

  @override
  String get collabRoomPartTitle => 'Jouw deel';

  @override
  String get collabRoomPartRendering => 'Je deel wordt klaargemaakt…';

  @override
  String get collabRoomPartRenderFailed =>
      'Je deel kon niet worden klaargemaakt.';

  @override
  String get collabRoomPartSendButton => 'Mijn deel sturen';

  @override
  String collabRoomPartUploading(String progress) {
    return 'Je deel wordt geüpload… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'Geüpload. Klaar om te versturen.';

  @override
  String get collabRoomInviteAgain => 'Opnieuw uitnodigen';

  @override
  String get collabRoomLeaveConfirmTitle => 'Deze ruimte verlaten?';

  @override
  String get collabRoomLeaveConfirmBody =>
      'Alleen de host kan je opnieuw uitnodigen.';

  @override
  String get collabRoomPartSendFailed =>
      'Je deel kon niet worden verstuurd. Probeer het opnieuw.';

  @override
  String get collabRoomLobbyTitle => 'Samen een video maken';

  @override
  String get collabRoomLobbyBody =>
      'Nodig tot 3 vrienden uit. Iedereen filmt een eigen deel, en alles komt samen in één splitscreenvideo.';

  @override
  String get collabRoomLobbyBodyShort =>
      'Tot 3 vrienden. Eén splitscreenvideo.';

  @override
  String get collabRoomLobbyInvite => 'Vrienden uitnodigen';

  @override
  String get collabRoomInvitePickerTitle => 'Wie doet mee?';

  @override
  String get collabRoomTileHosting => 'Jouw ruimte';

  @override
  String get collabRoomTileGuest => 'Ruimte van een vriend';

  @override
  String collabRoomTileOwner(String name) {
    return 'Ruimte van $name';
  }

  @override
  String get collabRoomTileInvited => 'Je bent uitgenodigd';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'Delen worden gefilmd · $done van $total';
  }

  @override
  String get collabRoomPhaseLobby => 'Wachten tot mensen meedoen';

  @override
  String get collabRoomPhaseReady => 'Klaar om te filmen';

  @override
  String get collabRoomPhaseWaitingForHost =>
      'Wachten tot de host begint met filmen';

  @override
  String get collabRoomCreateFailed =>
      'De uitnodigingen konden niet worden verstuurd. Probeer het opnieuw.';

  @override
  String get collabRoomInviteCardTitle => 'Laten we samen een video maken';

  @override
  String get collabRoomInviteCardBody =>
      'Kom in de ruimte, en iedereen filmt een eigen deel.';

  @override
  String get collabRoomOpenButton => 'Ruimte openen';

  @override
  String get collabRoomCallMute => 'Dempen';

  @override
  String get collabRoomCallUnmute => 'Dempen opheffen';

  @override
  String get collabRoomCallCameraOn => 'Camera aan';

  @override
  String get collabRoomCallCameraOff => 'Camera uit';

  @override
  String get collabRoomCallConnecting => 'Je gesprek wordt verbonden…';

  @override
  String get collabRoomCallFailed =>
      'Het gesprek kon niet starten. Check of Divine je microfoon mag gebruiken.';

  @override
  String get collabRoomCallUnreachable =>
      'De anderen zijn niet bereikbaar. Check je verbinding en probeer het opnieuw.';

  @override
  String get collabRoomCallJoin => 'Doe mee aan het gesprek';

  @override
  String get collabRoomCallCameraFailed => 'Je camera kon niet aan.';

  @override
  String get collabRoomCallMuted => 'Gedempt';

  @override
  String get collabRoomSwapSeatHint =>
      'Tik op twee plekken in de indeling om ze te wisselen.';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'Deze plek wisselen';

  @override
  String get collabRoomArrangementSideBySide => 'Naast elkaar';

  @override
  String get collabRoomArrangementSeries => 'Na elkaar';

  @override
  String get collabRoomPartLengthLabel => 'Elk deel';

  @override
  String get collabRoomSwapOrderHint =>
      'Tik op twee delen om hun volgorde te wisselen.';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'Iedereen filmt een eigen deel, tot $seconds s. De delen spelen na elkaar af.';
  }

  @override
  String get collabRoomSeriesReadyHint =>
      'Alle delen zijn binnen. Voeg ze samen!';

  @override
  String get badgeDiscoveryTitle => 'Badges brengen mensen samen';

  @override
  String get badgeDiscoveryBody =>
      'Iedereen kan badges maken en uitreiken. Jij kiest welke op je profiel staan. Ontdek een badge, leer de community kennen en volg de mensen erin.';

  @override
  String get badgeDiscoveryMyBadges => 'Mijn badges';

  @override
  String get badgeDiscoveryEmpty =>
      'Nog geen communities gevonden. Trek omlaag om het opnieuw te proberen.';

  @override
  String get badgeCommunityFollowHint =>
      'Voegt communityvideo’s toe aan je Volgend-feed. Volg mensen afzonderlijk.';

  @override
  String get badgeOfficialLabel => 'Officieel';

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
    return 'Meer informatie op $website';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return 'Video’s van $badgeName';
  }

  @override
  String get menuBarEdit => 'Wijzig';

  @override
  String get menuBarUndo => 'Herstel';

  @override
  String get menuBarRedo => 'Opnieuw';

  @override
  String get menuBarCut => 'Knip';

  @override
  String get menuBarCopy => 'Kopieer';

  @override
  String get menuBarPaste => 'Plak';

  @override
  String get menuBarSelectAll => 'Selecteer alles';

  @override
  String get menuBarView => 'Weergave';

  @override
  String get menuBarVideo => 'Video';

  @override
  String get menuBarPreviousVideo => 'Vorige video';

  @override
  String get menuBarNextVideo => 'Volgende video';

  @override
  String get menuBarPlayPause => 'Afspelen/pauzeren';

  @override
  String get menuBarMute => 'Dempen';

  @override
  String get menuBarUnmute => 'Geluid inschakelen';

  @override
  String get menuBarWindow => 'Venster';

  @override
  String get menuBarHelp => 'Help';

  @override
  String get emailConfirmationTitle => 'Bevestig je e-mail';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return 'We hebben een link gestuurd naar $email. Tik erop om berichten te ontgrendelen en zorg dat je altijd weer in je account komt.';
  }

  @override
  String get emailConfirmationResendButton => 'E-mail opnieuw versturen';

  @override
  String emailConfirmationNotice(String email) {
    return 'Je bent binnen! Check $email om je account te bevestigen.';
  }

  @override
  String get emailConfirmationResendSent =>
      'Bevestiging aangevraagd. Check je inbox.';

  @override
  String get emailConfirmationResendFailed =>
      'Versturen lukte niet. Probeer het zo nog eens.';

  @override
  String get emailConfirmationMessagesTitle =>
      'Bevestig je e-mail om berichten te sturen';

  @override
  String emailConfirmationMessagesBody(String email) {
    return 'Tik op de link die we naar $email hebben gestuurd. Dan zijn berichten helemaal van jou.';
  }

  @override
  String get emailConfirmationCheckInbox =>
      'Kijk in je inbox voor de bevestigingslink.';

  @override
  String get emailConfirmationDone =>
      'E-mail bevestigd. Berichten zijn ontgrendeld.';

  @override
  String get emailConfirmationLinkConfirmed => 'E-mail bevestigd.';

  @override
  String get emailConfirmationAddEmailTitle => 'Voeg een e-mail toe';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      'Je account heeft nu geen e-mail. Voeg er een toe, zodat je altijd weer in je account komt.';

  @override
  String get emailConfirmationAddEmailButton => 'E-mail toevoegen';

  @override
  String get emailConfirmationSendBlocked =>
      'Bevestig je e-mail om berichten te sturen.';

  @override
  String get emailConfirmationCapReached =>
      'Dat is de limiet per uur voor nieuwe accounts. Bevestig je e-mail om die op te heffen.';

  @override
  String get findPeopleTitle => 'Mensen vinden';

  @override
  String get findPeopleDescription =>
      'Volg actieve makers en herstelde Vine-archieven.';

  @override
  String get findPeopleSuggested => 'Voorgesteld voor jou';

  @override
  String get findPeopleArchive => 'Hersteld Vine-archief';

  @override
  String get findPeopleEmpty =>
      'Momenteel geen verdere suggesties. Zoek eens naar iemand.';

  @override
  String get findPeopleDismiss => 'Suggestie verbergen';

  @override
  String get findPeopleLoadMore => 'Meer laden';

  @override
  String get findPeopleContinueWatching => 'Verder kijken';

  @override
  String get settingsSearchHint => 'Instellingen doorzoeken';

  @override
  String get settingsSearchNoResults =>
      'Geen instellingen gevonden. Probeer een ander woord.';

  @override
  String get settingsSearchTextSizeKeywords =>
      'lettergrootte lettertype zoom vergroten verkleinen grotere kleinere letters toegankelijkheid';

  @override
  String get settingsSearchAppearanceKeywords =>
      'thema donkere modus lichte modus kleuren';

  @override
  String get libraryBackupTitle => 'Back-up van bibliotheek';

  @override
  String get settingsStorageBackupDescription =>
      'Zet je clips en concepten over naar een ander apparaat. Hun content credentials gaan mee.';

  @override
  String get settingsStorageBackupButton => 'Back-up maken of terugzetten';

  @override
  String get libraryBackupIntro =>
      'Bewaar je clips en concepten in één bestand en zet het terug op een ander apparaat. De content credentials blijven bij je clips.';

  @override
  String get libraryBackupEncryptionNote =>
      'Het bestand is versleuteld. Alleen jouw account kan het openen.';

  @override
  String get libraryBackupBackUpButton => 'Back-up van bibliotheek maken';

  @override
  String get libraryBackupRestoreButton => 'Terugzetten uit back-up';

  @override
  String get libraryBackupPreparing => 'Je bibliotheek wordt klaargezet…';

  @override
  String get libraryBackupWriting => 'Back-up opslaan…';

  @override
  String get libraryBackupReading => 'Back-up openen…';

  @override
  String get libraryBackupRestoring => 'Bibliotheek terugzetten…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done van $total';
  }

  @override
  String get libraryBackupKeepOpen => 'Houd Divine open tot het klaar is.';

  @override
  String get libraryBackupSavedTitle => 'Back-up opgeslagen';

  @override
  String get libraryBackupRestoredTitle => 'Bibliotheek teruggezet';

  @override
  String get libraryBackupSizeLabel => 'Grootte';

  @override
  String get libraryBackupLeftOutTitle => 'Sommige clips blijven buiten';

  @override
  String get libraryBackupLeftOutIntro =>
      'Een back-up bevat alleen clips met content credentials en concepten waarvan alle clips ze hebben, zodat alles wat teruggezet wordt nog steeds bewijst dat het met Divine is gefilmd. Deze kunnen er niet in:';

  @override
  String get libraryBackupLeftOutLabel => 'Weggelaten clips';

  @override
  String get libraryBackupBackUpRestButton => 'Back-up van de rest maken';

  @override
  String get libraryBackupNothingLeft => 'Nog niets kan in een back-up.';

  @override
  String get libraryBackupLeftOutMissingFootage =>
      'Het videobestand staat niet meer op dit apparaat.';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      'De content credentials konden nu niet worden toegevoegd, misschien omdat je offline bent. Maak later opnieuw een back-up om hem mee te nemen.';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'Deze versie van Divine kan geen content credentials toevoegen.';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'Stopmotionclips bestaan uit foto\'s, en die kunnen geen content credentials dragen.';

  @override
  String get libraryBackupLeftOutNoProof =>
      'Hij heeft geen content credentials, en Divine kan ze achteraf niet toevoegen.';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'De content credentials bevestigen niet dat hij met Divine is gefilmd.';

  @override
  String get libraryBackupLeftOutDraftsLabel => 'Weggelaten concepten';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'Een van de clips staat niet meer op dit apparaat.';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'De content credentials van een van de clips konden nu niet worden toegevoegd, misschien omdat je offline bent. Maak later opnieuw een back-up om het concept mee te nemen.';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'Een van de clips heeft geen content credentials, en Divine kan ze achteraf niet toevoegen.';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'De content credentials van een van de clips bevestigen niet dat hij met Divine is gefilmd.';

  @override
  String get libraryBackupAlreadyHereLabel => 'Al op dit apparaat';

  @override
  String get libraryBackupUnreadableLabel => 'Overgeslagen, niet leesbaar';

  @override
  String get libraryBackupUnprovenLabel =>
      'Overgeslagen, geen geldige content credentials';

  @override
  String get libraryBackupDoneButton => 'Klaar';

  @override
  String get libraryBackupUnavailable =>
      'Je account is nog niet klaar. Probeer het zo opnieuw.';

  @override
  String get libraryBackupNothingToBackUp =>
      'Er is nog niets om te back-uppen.';

  @override
  String get libraryBackupSignerFailed =>
      'De sleutel van je account is niet bereikbaar. Controleer je verbinding en probeer het opnieuw.';

  @override
  String get libraryBackupCheckUnavailable =>
      'De content credentials konden niet worden gecontroleerd. Maak verbinding met internet en probeer het opnieuw.';

  @override
  String get libraryBackupWrongAccount =>
      'Deze back-up hoort bij een ander account. Log in met dat account om hem terug te zetten.';

  @override
  String get libraryBackupNotABackup => 'Dit bestand is geen Divine-back-up.';

  @override
  String get libraryBackupNewerVersion =>
      'Deze back-up komt uit een nieuwere versie van Divine. Werk de app bij en probeer het opnieuw.';

  @override
  String get libraryBackupDamaged =>
      'Deze back-up is beschadigd. Er is niets teruggezet.';

  @override
  String get libraryBackupStorageFailed =>
      'Het bestand kon niet worden gelezen of geschreven. Controleer of er genoeg ruimte is en probeer het opnieuw.';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'Instellingen voor NSFW-inhoud worden beheerd op divine.video.';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'Deze video heeft een leeftijdsbeperking. Beheer instellingen voor inhoud voor volwassenen op divine.video.';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' Divine tolereert geen aanstootgevende inhoud of grensoverschrijdende gebruikers.';

  @override
  String get cameraTipsOpenLabel => 'Tips van 6 seconden';

  @override
  String get cameraTipsSheetTitle => 'Tips van 6 seconden';

  @override
  String get cameraTipsAttribution => 'Tutorials door @howtodivine';

  @override
  String get cameraTipsRecommendedSection => 'Voor deze tool';

  @override
  String get cameraTipsMoreSection => 'Meer tips van 6 seconden';

  @override
  String get cameraTipsAllSection => 'Bekijk tutorials van 6 seconden';

  @override
  String get cameraTipsLoadErrorTitle => 'Kon videotutorials niet laden';

  @override
  String get cameraTipsLoadErrorRetry => 'Opnieuw proberen';

  @override
  String get cameraTipsEmptyMessage =>
      'Kom binnenkort terug voor nieuwe tutorials van 6 seconden van @howtodivine.';

  @override
  String get cameraTipsPlayVideoLabel => 'Tutorial afspelen';

  @override
  String get cameraTipsPauseVideoLabel => 'Tutorial pauzeren';

  @override
  String get cameraTipsClosePlayerLabel => 'Tutorialspeler sluiten';

  @override
  String get cameraTipsFullscreenLabel => 'Tutorial schermvullend bekijken';

  @override
  String get cameraTipsExitFullscreenLabel => 'Volledig scherm sluiten';

  @override
  String get cameraTipsLoadingLabel => 'Tutorials laden';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return 'Muziek: $work van $author';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'Maker';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$author op $source';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'Licentie';

  @override
  String get cameraTipsCreditEdited => 'Bewerkt voor deze tutorial';

  @override
  String get cameraTipsVideoUnavailable => 'Voorbeeld nu niet beschikbaar';

  @override
  String get cameraTipsQuickTipCapture =>
      'Tik of houd de sluiter vast om clips tot 6 seconden te filmen en werk ze af in de editor.';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'Tik op de sluiter om beeld voor beeld een herhalende animatie te maken.';

  @override
  String get cameraTipsQuickTipTogether =>
      'Nodig vrienden uit om samen een split-screen loop van 6 seconden te filmen.';

  @override
  String get cameraTipsQuickTipClassic =>
      'Tik en houd overal op het vierkante voorbeeld vast voor directe loops van 6 seconden.';

  @override
  String get cameraTipsQuickTipUpload =>
      'Elke Divine-video wordt in de app gefilmd zodat de feed echt door mensen gemaakt blijft.';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'Knip clips, voeg geluiden toe, teken of plaats stickers — je concept blijft veilig terwijl je ontdekt.';

  @override
  String get cameraTipsQuickTipEditorText =>
      'Geef tekst-overlays stijl en sleep ze naar elke plek in je beeld.';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      'Teken direct over je video, licht momenten uit of bedek delen die je wilt verbergen.';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'Voeg vermeldingen, prompts of antwoordstickers toe zodat anderen kunnen meedoen met je loop.';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      'Combineer muziek, eigen geluiden of voice-over en stem ze af op je clips.';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'Zet clips in een split-screen lay-out of maak clips los als zwevende overlays.';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'Stapel effecten, filters of kleuraanpassingen om je loop een eigen uitstraling te geven.';

  @override
  String get videoRecorderShutterHintCapture => 'Tik of houd vast om te filmen';

  @override
  String get videoRecorderShutterHintStopMotion =>
      'Tik om een beeld vast te leggen';

  @override
  String get videoRecorderShutterHintClassic =>
      'Tik & houd overal vast om te filmen';

  @override
  String get walletTitle => 'Portemonnee';

  @override
  String get walletSettingsSubtitle => 'Cashu-ecash en Zaps';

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
      'Portemonnee is niet beschikbaar voor dit account.';

  @override
  String get walletApprovalNeededTitle => 'Portemonnee-instelling goedkeuren';

  @override
  String get walletApprovalNeededBody =>
      'Je signer heeft toestemming nodig om je Cashu-portemonnee in te stellen.';

  @override
  String get walletApprovalNeededAction => 'Opnieuw proberen';

  @override
  String get walletPendingRecoveryNotice =>
      'Eerdere betaling wordt op de achtergrond gecontroleerd. Vernieuw als je saldo onvolledig lijkt.';

  @override
  String get walletRefreshTooltip => 'Portemonnee vernieuwen';

  @override
  String get walletDepositAction => 'Storten';

  @override
  String get walletWithdrawAction => 'Opnemen';

  @override
  String get walletReceiveTokenAction => 'Token ontvangen';

  @override
  String get walletSendTokenAction => 'Token versturen';

  @override
  String get walletDepositTitle => 'Storten via Lightning';

  @override
  String get walletAmountSatsLabel => 'Bedrag (sats)';

  @override
  String get walletCreateInvoiceAction => 'Factuur maken';

  @override
  String get walletInvoiceReadyTitle => 'Lightning-factuur';

  @override
  String get walletCopyInvoiceAction => 'Factuur kopiëren';

  @override
  String get walletInvoiceCopied => 'Factuur gekopieerd naar klembord';

  @override
  String get walletCheckPaymentAction => 'Betaling controleren';

  @override
  String get walletDismissAction => 'Sluiten';

  @override
  String get walletWithdrawTitle => 'Lightning-factuur betalen';

  @override
  String get walletInvoiceInputLabel => 'BOLT11-factuur';

  @override
  String get walletPayInvoiceAction => 'Factuur betalen';

  @override
  String get walletReceiveTokenTitle => 'Cashu-token verzilveren';

  @override
  String get walletTokenInputLabel => 'Cashu-token (cashuB...)';

  @override
  String get walletRedeemAction => 'Verzilveren';

  @override
  String get walletSendTokenTitle => 'Cashu-token maken';

  @override
  String get walletExportTokenAction => 'Token maken';

  @override
  String get walletExportedTokenTitle => 'Cashu-token gereed';

  @override
  String get walletCopyTokenAction => 'Token kopiëren';

  @override
  String get walletTokenCopied => 'Token gekopieerd naar klembord';

  @override
  String get walletLightningAddressCopied => 'Lightning-adres gekopieerd';

  @override
  String get walletMintsSectionTitle => 'Mints';

  @override
  String get walletNoMintsConfigured => 'Nog geen mints ingesteld.';

  @override
  String get walletAddMintAction => 'Mint toevoegen';

  @override
  String get walletAddMintTitle => 'Cashu-mint toevoegen';

  @override
  String get walletMintUrlLabel => 'Mint-URL';

  @override
  String get walletHistorySectionTitle => 'Recente activiteit';

  @override
  String get walletHistoryEmpty => 'Nog geen portemonnee-activiteit.';

  @override
  String get walletHistoryReceived => 'Ontvangen';

  @override
  String get walletHistorySent => 'Verzonden';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats toegevoegd aan je portemonnee',
      one: '$count sat toegevoegd aan je portemonnee',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'Factuur is nog niet betaald. Betaal de factuur en controleer opnieuw.';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats verzilverd',
      one: '$count sat verzilverd',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Token van $count sats gemaakt',
      one: 'Token van $count sat gemaakt',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats betaald',
      one: '$count sat betaald',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending => 'Betaling wacht op bevestiging.';

  @override
  String get walletFeedbackWithdrawUncertain =>
      'Betalingsstatus is onzeker — het bedrag kan nog onderweg zijn. Vernieuw je portemonnee voordat je het opnieuw probeert.';

  @override
  String get walletFeedbackMintAdded => 'Mint toegevoegd';

  @override
  String get walletPaymentInsufficientBalance =>
      'Je hebt te weinig sats voor het bedrag en de kosten.';

  @override
  String get zapRecipientWalletUnavailable =>
      'Deze persoon kan geen Zaps ontvangen.';

  @override
  String get walletGenericError => 'Portemonnee-bewerking mislukt';

  @override
  String get walletNotReadyError =>
      'Portemonnee is nog niet klaar. Open Portemonnee in Instellingen om de installatie af te ronden.';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return 'Zap $recipient';
  }

  @override
  String get zapSheetTitleFallback => 'Stuur een Zap';

  @override
  String get zapCustomAmountLabel => 'Aangepast bedrag (sats)';

  @override
  String get zapCommentLabel => 'Bericht (kan openbaar zijn)';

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
      'Onvoldoende saldo. Stort sats via Lightning om door te gaan.';

  @override
  String get zapAddSatsAction => 'Sats toevoegen via Lightning';

  @override
  String get zapSendingLabel => 'Zap versturen...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats gezapt',
      one: '$count sat gezapt',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap wacht op bevestiging';

  @override
  String get zapUncertainTitle => 'Zap-status onzeker';

  @override
  String get zapUncertainBody =>
      'Deze betaling kan nog onderweg zijn. Probeer niet blind opnieuw — vernieuw eerst je portemonnee.';

  @override
  String get zapFailedTitle => 'Zap mislukt';

  @override
  String get zapDoneAction => 'Klaar';

  @override
  String get zapRetryAction => 'Opnieuw proberen';

  @override
  String get zapCancelAction => 'Annuleren';

  @override
  String get walletPaymentSendingDisabled =>
      'Zaps verzenden is uitgeschakeld voor dit account.';

  @override
  String get walletPaymentInvalidInput =>
      'Controleer de factuur of token en probeer het opnieuw.';

  @override
  String get walletDeleteAccountBlockedTitle =>
      'Verplaats eerst je wallet-saldo';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'Je wallet bevat nog ecash-sats. Neem je saldo op of exporteer het voordat je dit account verwijdert — verwijderde ondertekeningssleutels kunnen niet worden hersteld.';

  @override
  String get walletDeleteAccountBlockedPending =>
      'Een wallet-betaling wordt nog op de achtergrond afgerond. Open je wallet en vernieuw tot deze klaar is voordat je dit account verwijdert.';

  @override
  String get walletDeleteAccountBlockedExport =>
      'Je hebt een geëxporteerde Cashu-token die nog niet is opgeëist. Controleer de status of neem hem terug voordat je dit account verwijdert.';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'Er staat een lokaal wallet-bestand op dit apparaat, maar de versleutelingssleutel kon niet worden gelezen. Controleer je wallet voordat je dit account verwijdert.';

  @override
  String get walletOpenWalletAction => 'Wallet openen';

  @override
  String get walletCustodyDisclosure =>
      'Ecash-saldi worden bewaard door je Cashu-mint, niet door Divine. Divine kan geen tegoeden herstellen als een mint sluit of stopt met het inwisselen van tokens.';

  @override
  String get walletWithdrawOnlyNotice =>
      'Zaps verzenden en nieuwe stortingen zijn uitgeschakeld voor dit account. Je kunt je resterende saldo nog steeds opnemen of exporteren.';

  @override
  String get walletTakeBackTokenAction => 'Terugnemen';

  @override
  String get walletReviewPaymentAction => 'Betaling controleren';

  @override
  String get walletReviewTokenAction => 'Token controleren';

  @override
  String get walletPreviewAmountLabel => 'Bedrag';

  @override
  String get walletWithdrawFeeReserveLabel => 'Max. kostenreserve';

  @override
  String get walletPreviewMintLabel => 'Mint';

  @override
  String get walletEditInputAction => 'Bewerken';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'Deze token komt van een onbekende mint ($mintHost). Wissel alleen tokens in van mints die je vertrouwt.';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'Je hebt een actieve Lightning-stortingsfactuur die nog niet is verlopen. Open je wallet en controleer de betaling voordat je dit account verwijdert.';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Je wallet bevat nog $count sats. Neem je saldo op of exporteer het voordat je dit account verwijdert — verwijderde ondertekeningssleutels kunnen niet worden hersteld.',
      one:
          'Je wallet bevat nog $count sat. Neem je saldo op of exporteer het voordat je dit account verwijdert — verwijderde ondertekeningssleutels kunnen niet worden hersteld.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'Toch verwijderen';

  @override
  String get walletDeleteAccountForfeitTitle =>
      'Wallet-tegoed definitief verliezen?';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'Als je dit account verwijdert, worden de ondertekeningssleutels definitief gewist. Elk resterend ecash-saldo of elke openstaande betaling gaat voor altijd verloren en kan niet door Divine worden hersteld.';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Als je dit account verwijdert, worden de ondertekeningssleutels definitief gewist. Je resterende $count sats gaan voor altijd verloren en kunnen niet door Divine worden hersteld.',
      one:
          'Als je dit account verwijdert, worden de ondertekeningssleutels definitief gewist. Je resterende $count sat gaat voor altijd verloren en kan niet door Divine worden hersteld.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction =>
      'Verwijderen en tegoed verliezen';

  @override
  String get yearInReviewTitle => '2026 in loops';

  @override
  String get yearInReviewUnavailable => 'Je jaaroverzicht is niet beschikbaar.';

  @override
  String yearInReviewThrough(String date) {
    return 'Tot en met $date';
  }

  @override
  String get yearInReviewIncludeStats => 'Mijn cijfers tonen';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mijn $countString video’s met de meeste likes',
      one: 'Mijn video met de meeste likes',
    );
    return '$_temp0';
  }

  @override
  String get yearInReviewTagline => 'Tot in de volgende loop.';

  @override
  String get yearInReviewPreview => 'Mijn jaaroverzicht maken';

  @override
  String get yearInReviewSharePost => 'Bericht delen';

  @override
  String get yearInReviewPublicPost =>
      'Iedereen kan dit bericht bekijken en delen.';

  @override
  String get yearInReviewPost => 'Plaatsen op Divine';

  @override
  String get yearInReviewCommunity => 'Het jaar van Divine in loops';

  @override
  String get yearInReviewPosts => 'Video’s die ik plaatste';

  @override
  String yearInReviewApproximateValue(String count) {
    return '≈$count';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return 'Mensen die sinds $date keken';
  }

  @override
  String get yearInReviewClipsUnavailable =>
      'Sommige video’s waren niet beschikbaar en zijn weggelaten uit dit jaaroverzicht.';

  @override
  String get watchHistoryTitle => 'Kijkgeschiedenis';

  @override
  String get watchHistorySettingsSubtitle =>
      'Video\'s die je op dit apparaat hebt bekeken';

  @override
  String get watchHistoryEmptyTitle => 'Nog niets bekeken';

  @override
  String get watchHistoryEmptyMessage =>
      'Video\'s die je bekijkt verschijnen hier, zodat je ze terugvindt.';

  @override
  String get watchHistoryClearLabel => 'Kijkgeschiedenis wissen';

  @override
  String get watchHistoryClearConfirmTitle => 'Je kijkgeschiedenis wissen?';

  @override
  String get watchHistoryClearConfirmMessage =>
      'Die wordt van dit apparaat verwijderd en dat kun je niet ongedaan maken. Video\'s die je al hebt gezien, kunnen weer in je feeds opduiken.';

  @override
  String get watchHistoryClearConfirmButton => 'Wissen';

  @override
  String get watchHistoryClearFailed =>
      'Je kijkgeschiedenis kon niet worden gewist. Probeer het opnieuw.';

  @override
  String get desktopRailActivity => 'Activiteit';

  @override
  String get desktopRailLibrary => 'Bibliotheek';

  @override
  String get desktopRailCreate => 'Maken';

  @override
  String get desktopToggleAutoAdvance => 'Automatisch doorgaan';

  @override
  String get desktopToggleReactions => 'Reacties';

  @override
  String get desktopAboutMadeWith => 'Gemaakt met';

  @override
  String get desktopProvenanceVerified => 'Geverifieerd';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'Opgenomen met de Divine-camera en ondertekend op het apparaat.';

  @override
  String get desktopProvenanceHowWeVerify => 'Hoe we verifiëren';

  @override
  String get desktopMenuComment => 'Reageren';

  @override
  String get desktopCopyLink => 'Link kopiëren';

  @override
  String get desktopShareTitle => 'Loop delen';

  @override
  String get desktopShareSendTo => 'Sturen naar';

  @override
  String get desktopShareSaveToLibrary => 'Opslaan in bibliotheek';

  @override
  String get desktopShareEscToClose => 'Esc om te sluiten';

  @override
  String get desktopCreatorLatestLoops => 'Nieuwste loops';

  @override
  String get desktopCreatorOpenProfile => 'Profiel openen';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return 'Gevolgd door $name';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return 'Gevolgd door $first en $second';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return 'Gevolgd door $first, $second en nog $count';
  }

  @override
  String get profileConfirmedBadgeTitle => 'Bevestigd profiel';

  @override
  String get profileConfirmedBadgeSemanticHint =>
      'Bekijk hoe dit profiel is bevestigd';

  @override
  String get profileConfirmedSheetSubtitle =>
      'Dit profiel heeft de controle over de onderstaande accounts bevestigd.';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'Divine Confirmation bevestigt controle over gekoppelde accounts, niet de wettelijke identiteit.';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return 'Open $platform-profiel voor $identity';
  }

  @override
  String get profileLinkedAccountsHeading => 'Gekoppelde accounts';
}
